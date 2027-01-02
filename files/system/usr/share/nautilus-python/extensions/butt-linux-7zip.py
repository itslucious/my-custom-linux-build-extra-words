"""Butt Linux 7-Zip context menu extension for GNOME Files (Nautilus 4.x)."""

import os
import re
import subprocess
import tempfile
import threading
import time

import gi

for _ver in ("4.1", "4.0"):
    try:
        gi.require_version("Nautilus", _ver)
        break
    except ValueError:
        continue

from gi.repository import GObject, Nautilus  # noqa: E402

SEVEN_ZIP_BIN = "/usr/bin/7zz"
PEAZIP_APP_ID = "io.github.peazip.PeaZip"

COMPOUND_EXTS = (
    ".tar.gz",
    ".tar.bz2",
    ".tar.xz",
    ".tar.zst",
    ".tar.lz4",
    ".tar.lzma",
)

SINGLE_EXTS = (
    ".7z",
    ".zip",
    ".rar",
    ".tar",
    ".tgz",
    ".tbz2",
    ".txz",
    ".tzst",
    ".gz",
    ".bz2",
    ".xz",
    ".zst",
    ".iso",
    ".cab",
    ".wim",
    ".cbz",
    ".cbr",
    ".arj",
    ".lzh",
    ".lzma",
    ".dmg",
    ".pkg",
    ".cpio",
)

SPLIT_NUM_RE = re.compile(r"\.[0-9]{3}$", re.IGNORECASE)
SPLIT_RAR_RE = re.compile(r"\.part([0-9]+)\.rar$", re.IGNORECASE)
PASSWORD_ERR_RE = re.compile(
    r"wrong password|encrypted|enter password|can not open encrypted",
    re.IGNORECASE,
)


def is_archive_name(filename: str) -> bool:
    """Return True if filename looks like an archive or split archive volume."""
    lower = filename.lower()
    if SPLIT_NUM_RE.search(lower) or SPLIT_RAR_RE.search(lower):
        return True
    return lower.endswith(COMPOUND_EXTS) or lower.endswith(SINGLE_EXTS)


def resolve_first_volume(path: str) -> str:
    """Map a later split volume (e.g. .7z.002 or .part2.rar) to its first part if present."""
    directory = os.path.dirname(path)
    basename = os.path.basename(path)

    m_num = SPLIT_NUM_RE.search(basename)
    if m_num:
        part_num = m_num.group(0)[1:]
        if part_num != "001":
            first_name = basename[: m_num.start()] + ".001"
            first_path = os.path.join(directory, first_name)
            if os.path.isfile(first_path):
                return first_path
        return path

    m_rar = SPLIT_RAR_RE.search(basename)
    if m_rar:
        digits = m_rar.group(1)
        if int(digits) != 1:
            prefix = basename[: m_rar.start()]
            ext = basename[m_rar.end() - 4 :]  # preserve .rar/.RAR casing
            candidates = [f"{prefix}.part{'1'.zfill(len(digits))}{ext}"]
            for w in (1, 2, 3):
                cand = f"{prefix}.part{'1'.zfill(w)}{ext}"
                if cand not in candidates:
                    candidates.append(cand)
            for cand in candidates:
                first_path = os.path.join(directory, cand)
                if os.path.isfile(first_path):
                    return first_path
        return path

    return path


def archive_folder_stem(path: str) -> str:
    """Strip split volume suffixes and archive extensions to pick a clean folder name."""
    name = os.path.basename(path)
    original = name

    m_rar = SPLIT_RAR_RE.search(name)
    if m_rar:
        name = name[: m_rar.start()]
    else:
        m_num = SPLIT_NUM_RE.search(name)
        if m_num:
            name = name[: m_num.start()]
        lower = name.lower()
        for ext in COMPOUND_EXTS + SINGLE_EXTS:
            if lower.endswith(ext):
                name = name[: -len(ext)]
                break

    if not name or name == original:
        return f"{original}_extracted"
    return name


def _compress_target_stem(paths: list[str]) -> str:
    if len(paths) == 1:
        single = paths[0]
        base = os.path.basename(single.rstrip(os.sep))
        if os.path.isdir(single):
            return base or "archive"
        stem, _ = os.path.splitext(base)
        return stem or base or "archive"
    parent = os.path.dirname(paths[0].rstrip(os.sep))
    return os.path.basename(parent.rstrip(os.sep)) or "archive"


def _notify(title: str, body: str) -> None:
    try:
        subprocess.Popen(
            ["notify-send", "-a", "7-Zip", "-i", "package-x-generic", title, body],
            stdout=subprocess.DEVNULL,
            stderr=subprocess.DEVNULL,
        )
    except OSError:
        pass


def _show_dialog(kind: str, title: str, text: str) -> None:
    try:
        subprocess.run(
            ["zenity", f"--{kind}", "--title", title, "--no-markup", "--text", text],
            stdout=subprocess.DEVNULL,
            stderr=subprocess.DEVNULL,
            check=False,
        )
    except OSError:
        pass


def _prompt_password(archive_name: str, attempt: int) -> str | None:
    prompt = f"Enter password for {archive_name}:"
    if attempt > 1:
        prompt = f"Incorrect password. Try again for {archive_name}:"
    try:
        res = subprocess.run(
            [
                "zenity",
                "--password",
                "--title",
                f"7-Zip — {prompt}",
            ],
            capture_output=True,
            text=True,
            check=False,
        )
    except OSError:
        return None
    if res.returncode != 0:
        return None
    return res.stdout.rstrip("\n")


def _run_7z_with_progress(
    cmd: list[str],
    progress_text: str,
    cwd: str | None = None,
) -> tuple[int, str, bool]:
    """Run a 7zz command with a cancellable zenity progress dialog.

    Returns (returncode, combined_output, cancelled).
    """
    zenity_proc = None
    try:
        zenity_proc = subprocess.Popen(
            [
                "zenity",
                "--progress",
                "--pulsate",
                "--auto-close",
                "--title",
                "7-Zip",
                "--no-markup",
                "--text",
                progress_text,
            ],
            stdin=subprocess.PIPE,
            stdout=subprocess.DEVNULL,
            stderr=subprocess.DEVNULL,
        )
        if zenity_proc.stdin:
            try:
                zenity_proc.stdin.write(b"# Working...\n")
                zenity_proc.stdin.flush()
            except BrokenPipeError:
                pass
    except OSError:
        zenity_proc = None

    cancelled = False
    with tempfile.TemporaryFile(mode="w+b") as log_file:
        proc = subprocess.Popen(
            cmd,
            cwd=cwd,
            stdin=subprocess.DEVNULL,
            stdout=log_file,
            stderr=subprocess.STDOUT,
        )
        while proc.poll() is None:
            if zenity_proc is not None and zenity_proc.poll() is not None:
                cancelled = True
                proc.terminate()
                try:
                    proc.wait(timeout=3)
                except subprocess.TimeoutExpired:
                    proc.kill()
                    proc.wait()
                break
            time.sleep(0.15)

        rc = proc.returncode
        log_file.seek(0)
        output = log_file.read().decode("utf-8", errors="replace")

    if zenity_proc is not None and zenity_proc.poll() is None:
        if zenity_proc.stdin:
            try:
                zenity_proc.stdin.write(b"100\n")
                zenity_proc.stdin.close()
            except BrokenPipeError:
                pass
        try:
            zenity_proc.wait(timeout=2)
        except subprocess.TimeoutExpired:
            zenity_proc.terminate()

    return rc, output, cancelled


def _trim_error(output: str) -> str:
    lines = [line.strip() for line in output.splitlines() if line.strip()]
    tail = "\n".join(lines[-12:]) if lines else "7-Zip exited with an unknown error."
    return tail[:1200]


def _extract_worker(archive_path: str, dest_dir: str) -> None:
    archive_name = os.path.basename(archive_path)
    try:
        os.makedirs(dest_dir, exist_ok=True)
    except OSError as exc:
        _show_dialog("error", "7-Zip Error", f"Could not create folder:\n{dest_dir}\n\n{exc}")
        return

    password = ""
    for attempt in range(4):
        cmd = [SEVEN_ZIP_BIN, "x", "-y", "-bd", f"-p{password}", f"-o{dest_dir}", "--", archive_path]
        rc, output, cancelled = _run_7z_with_progress(
            cmd,
            f"Extracting {archive_name}...",
        )
        if cancelled:
            return
        if rc == 0:
            _notify("Extraction complete", f"Extracted {archive_name} to {dest_dir}")
            return
        if PASSWORD_ERR_RE.search(output) and attempt < 3:
            pw = _prompt_password(archive_name, attempt + 1)
            if pw is None:
                return
            password = pw
            continue
        _show_dialog(
            "error",
            "7-Zip Error",
            f"Failed to extract {archive_name}:\n\n{_trim_error(output)}",
        )
        return


def _extract_choose_worker(archive_path: str) -> None:
    parent = os.path.dirname(archive_path)
    try:
        res = subprocess.run(
            [
                "zenity",
                "--file-selection",
                "--directory",
                "--title",
                "Extract with 7-Zip to...",
                f"--filename={parent}/",
            ],
            capture_output=True,
            text=True,
            check=False,
        )
    except OSError as exc:
        _show_dialog("error", "7-Zip Error", f"Could not open folder picker:\n{exc}")
        return
    if res.returncode != 0:
        return
    chosen = res.stdout.strip()
    if chosen:
        _extract_worker(archive_path, chosen)


def _open_peazip_worker(archive_path: str) -> None:
    chk = subprocess.run(
        ["flatpak", "info", PEAZIP_APP_ID],
        stdout=subprocess.DEVNULL,
        stderr=subprocess.DEVNULL,
        check=False,
    )
    if chk.returncode != 0:
        _show_dialog(
            "info",
            "PeaZip Not Installed Yet",
            "PeaZip is not installed yet.\n\nRun `ujust setup-apps` or `ujust butt-stuff` in Terminal to install it.",
        )
        return
    try:
        subprocess.Popen(
            ["flatpak", "run", PEAZIP_APP_ID, archive_path],
            stdin=subprocess.DEVNULL,
            stdout=subprocess.DEVNULL,
            stderr=subprocess.DEVNULL,
            start_new_session=True,
        )
    except OSError as exc:
        _show_dialog("error", "7-Zip Error", f"Could not launch PeaZip:\n{exc}")


def _compress_worker(paths: list[str], fmt: str, out_path: str) -> None:
    parent = os.path.dirname(paths[0].rstrip(os.sep))
    rel_names = [os.path.basename(p.rstrip(os.sep)) for p in paths]
    out_name = os.path.basename(out_path)
    cmd = [SEVEN_ZIP_BIN, "a", "-y", "-bd", f"-t{fmt}", out_path, "--", *rel_names]
    rc, output, cancelled = _run_7z_with_progress(cmd, f"Creating {out_name}...", cwd=parent)
    if cancelled:
        return
    if rc == 0:
        _notify("Archive created", f"Created {out_name} in {parent}")
    else:
        _show_dialog(
            "error",
            "7-Zip Error",
            f"Failed to create {out_name}:\n\n{_trim_error(output)}",
        )


def _spawn(target, *args) -> None:
    t = threading.Thread(target=target, args=args, daemon=True)
    t.start()


def _local_path(file_info) -> str | None:
    if file_info.get_uri_scheme() != "file":
        return None
    loc = file_info.get_location()
    if loc is None:
        return None
    return loc.get_path()


class ButtLinux7ZipExtension(GObject.GObject, Nautilus.MenuProvider):
    """Add Windows-style 7-Zip submenu to GNOME Files."""

    def get_background_items(self, *args):
        return []

    def get_file_items(self, *args):
        files = args[-1]
        if not files:
            return []

        paths: list[str] = []
        for fi in files:
            p = _local_path(fi)
            if p is None:
                return []
            paths.append(p)

        if not paths:
            return []

        submenu = Nautilus.Menu()

        if len(paths) == 1 and not os.path.isdir(paths[0]) and is_archive_name(paths[0]):
            resolved = resolve_first_volume(paths[0])
            parent = os.path.dirname(resolved)
            stem = archive_folder_stem(resolved)

            open_item = Nautilus.MenuItem(
                name="ButtLinux7Zip::OpenPeaZip",
                label="Open Archive (PeaZip)",
                tip="Open and browse this archive in PeaZip",
            )
            open_item.connect("activate", lambda _m, a=resolved: _spawn(_open_peazip_worker, a))
            submenu.append_item(open_item)

            here_item = Nautilus.MenuItem(
                name="ButtLinux7Zip::ExtractHere",
                label="Extract Here",
                tip="Extract archive contents into the current folder",
            )
            here_item.connect("activate", lambda _m, a=resolved, d=parent: _spawn(_extract_worker, a, d))
            submenu.append_item(here_item)

            sub_dest = os.path.join(parent, stem)
            to_folder_item = Nautilus.MenuItem(
                name="ButtLinux7Zip::ExtractToFolder",
                label=f'Extract to "{stem}/"',
                tip=f"Extract archive contents into {stem}/",
            )
            to_folder_item.connect(
                "activate",
                lambda _m, a=resolved, d=sub_dest: _spawn(_extract_worker, a, d),
            )
            submenu.append_item(to_folder_item)

            choose_item = Nautilus.MenuItem(
                name="ButtLinux7Zip::ExtractToChoose",
                label="Extract to...",
                tip="Choose a destination folder",
            )
            choose_item.connect("activate", lambda _m, a=resolved: _spawn(_extract_choose_worker, a))
            submenu.append_item(choose_item)

        parents = {os.path.dirname(p.rstrip(os.sep)) for p in paths}
        if len(parents) == 1:
            parent = next(iter(parents))
            target_stem = _compress_target_stem(paths)

            for fmt in ("7z", "zip"):
                out_name = f"{target_stem}.{fmt}"
                out_path = os.path.join(parent, out_name)
                add_item = Nautilus.MenuItem(
                    name=f"ButtLinux7Zip::Add{fmt.upper()}",
                    label=f'Add to "{out_name}"',
                    tip=f"Compress selected item(s) into {out_name}",
                )
                add_item.connect(
                    "activate",
                    lambda _m, ps=list(paths), f=fmt, op=out_path: _spawn(_compress_worker, ps, f, op),
                )
                submenu.append_item(add_item)

        top_item = Nautilus.MenuItem(
            name="ButtLinux7Zip::Submenu",
            label="7-Zip",
            tip="7-Zip archive actions",
        )
        top_item.set_submenu(submenu)
        return [top_item]
