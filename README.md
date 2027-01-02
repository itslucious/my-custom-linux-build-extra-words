# Butt Linux &nbsp; [![bluebuild build badge](https://github.com/itslucious/my-custom-linux-build-extra-words/actions/workflows/build.yml/badge.svg)](https://github.com/itslucious/my-custom-linux-build-extra-words/actions/workflows/build.yml)

Custom **Bluefin** atomic Linux images built with [BlueBuild](https://blue-build.org/) from a shared core (`recipes/common/`), tailored for two machines:

1. **ThinkPad USB Edition** (`recipes/recipe.yml` → `ghcr.io/itslucious/my-custom-linux-build-extra-words:latest`) — Portable USB OS for a **Lenovo ThinkPad P14s AMD** running directly off a **128 GB USB flash drive** (hands-off toward the internal Windows SSD and BIOS).
2. **ASUS ROG Strix G16 SSD Edition** (`recipes/rog-laptop.yml` → `ghcr.io/itslucious/butt-linux-rog:latest`) — Internal-SSD **Bluefin NVIDIA** OS for an **ASUS ROG Strix G16 (`G614JV-AS73`, Intel i7-13650HX + RTX 4060)** tuned for bed-TV YouTube (mouse-only) and travel gaming.

---

## Shared Core (Both Editions)
- **Branding & Desktop Polish:** Calico cat-butt logo across Settings → About, top-left menu, login screen, and `fastfetch`, calico **orange** system accent color, custom minimalist Light & Dark **Butt Linux** dynamic wallpapers, larger (`250×252 px`) white cat-face Plymouth boot splash (`rhgb quiet plymouth.ignore-serial-consoles`, `ShowDelay=0`), one-time GRUB resolution auto-match (`butt-linux-grub-res.service` → `/boot/grub2/user.cfg`), auto-hiding bottom dock (mouseover only by default; customizable in **Extension Manager → Dash to Dock**), Light Mode desktop with **always-dark classic terminal colors** (Ghostty & Ptyxis), fractional display scaling (`scale-monitor-framebuffer`), and AC lid-close/idle sleep disabled.
- **Smart Online Flatpaks:** Blind 30-second boot timers disabled; a NetworkManager hook (`90-butt-linux-flatpaks`) stays silent offline and installs default apps once online, backed by `ujust setup-apps` and `ujust butt-stuff`.
- **Apps & Extensions:** Firefox, Brave, VLC, Discord, Jellyfin Desktop, Steam, ProtonPlus, BudsLink, Mission Center, Ignition, XnView MP (native `.cbz` browsing), Flatseal, **PeaZip** (GUI archive manager), Ubuntu font, WireGuard (`wireguard-tools`), full official unstripped **7-Zip** (`7zz` / `7z` v26.07) with a Windows-style GNOME Files right-click menu (`Open Archive (PeaZip)`, `Extract Here`, `Extract to "<name>/"`, `Extract to...`, `Add to .7z/.zip` — including split `.7z.001`/`.002` and RAR5), and auto-enabled **Bluetooth Battery Meter** (pre-configured with BudsLink Companion & battery % text), Clipboard Indicator, Caffeine, and Tiling Shell.
- **Stability Guardrail:** GNOME's background file indexer (`localsearch-3`) is capped (`512 MB` RAM, `0` swap, `30%` CPU) with external/removable drive indexing turned off by default (toggleable anytime in **Settings → Search → Search Locations**), and `ibus-typing-booster` is removed so numbered word-completion popups never interfere with typing.
- **Custom `ujust` Helpers & Mouse Shortcuts:** `ujust bbl` / `butt-stuff` (plus **"Butt Linux BBL (Update)"** App Menu shortcut), `ujust setup-apps`, `ujust butt-check` / `health` (edition-aware), `ujust wipe` / `clean-usb` / `clean-disk`, `ujust back-it-up` (interactive rollback), `ujust bed-mode` / `game-mode` (plus 1-click App Menu shortcuts on ROG), `ujust grub-res`, `ujust meow`, `ujust install-antigravity`, `ujust setup-python`, and `ujust guide`.

---

## ThinkPad USB Edition (`recipe.yml`)
- **Base:** `ghcr.io/ublue-os/bluefin:stable`
- **USB & ThinkPad Safety:**
  - Expands root partition to fill the 128 GB USB on first bare-metal boot (`butt-linux-grow-root.service`)
  - Removes `fbx64.efi` / `BOOTX64.CSV` and masks `bootloader-update.service` so booting via `F12` never adds UEFI boot entries or changes `BootOrder`
  - Disables Chrony `rtcsync` and ships `LOCAL` `/etc/adjtime` so Linux never writes to the ThinkPad's BIOS/RTC clock
  - RAM-only logs (`Storage=volatile`), smooth writeback buffers (`16 MB` / `64 MB`), USB storage autosuspend disabled, manual updates (`uupd.timer` disabled), and `fwupd` masked

### First-Time USB Flash (From Windows)
1. Ensure **`bluebuild`** is green, then run **Actions → Build USB Raw Image → Run workflow** (`ext4`).
2. Download `butt-linux.raw.xz` directly (no extraction needed) and flash onto your 128 GB USB drive with **Rufus** or **balenaEtcher**.
3. On ThinkPads with Secure Boot on, enable **Security → Secure Boot → Allow Microsoft 3rd Party UEFI CA** in BIOS (safe with BitLocker off).
4. Boot via **`F12` → USB** and follow the auto-opened **Butt Linux Guide**.

---

## ASUS ROG Strix G16 SSD Edition (`rog-laptop.yml`)
- **Base:** `ghcr.io/ublue-os/bluefin-nvidia-open:stable` (NVIDIA open kernel modules for RTX 4060, suspend/resume VRAM preservation, reliable HDMI 2.1 output)
- **ASUS Controls (Stability-First):** `asusctl` + `asusctl-rog-gui` (`rog-control-center`) from `lukenukem/asus-linux` COPR with `asusd.service` enabled — **strictly no deprecated `supergfxctl`**
- **Mouse-Only Bed-TV On-Screen Keyboard:**
  - Enabled on GDM login/lock screens (`99-butt-linux-gdm-osk`)
  - Native Wayland override for Brave and `MOZ_ENABLE_WAYLAND=1` + `GNOME_ACCESSIBILITY=1` for Firefox (`ibus-typing-booster` removed so no numbered autocomplete popups appear)
  - Custom GNOME 51 **1-click top-bar Keyboard button** (`butt-linux-osk-button@butt-linux`: left-click shows/hides keyboard and resumes auto-popup without stealing cursor focus; right-click toggles auto-popup; stays visible and auto-pauses when typing on a real physical keyboard)
  - Built-in **GSConnect** support for pairing Android **KDE Connect** as a wireless phone keyboard/remote
- **SSD & Gaming Defaults:** Persistent logs, automatic background updates (`uupd.timer`) + `fwupd` enabled alongside `ujust butt-stuff`, and **Heroic Games Launcher** (`com.heroicgameslauncher.hgl`).

### First-Time SSD Install (Traditional ISO)
1. Ensure **`bluebuild`** is green, then run **Actions → Build ROG Laptop Installer ISO → Run workflow**.
2. Download **`butt-linux-rog.iso`** and flash it to an 8 GB+ USB stick (Fedora Media Writer, balenaEtcher, Impression, Rufus DD mode, or Ventoy).
3. Tap **`Esc`** at the ASUS logo and boot the USB. The installer pre-fills all settings and pauses only at **Installation Destination** so you can confirm wiping the internal SSD (Btrfs, no encryption by default — leave encryption unchecked if booting in bed without a physical keyboard). Once confirmed, it finishes and reboots automatically; remove the USB stick on reboot.

---

## Updating & Verification
Run `ujust butt-stuff` anytime for an interactive preview & update (also installs any missing default Flatpaks).

Both images are signed with [Sigstore](https://www.sigstore.dev/)'s [cosign](https://github.com/sigstore/cosign):
```bash
cosign verify --key cosign.pub ghcr.io/itslucious/my-custom-linux-build-extra-words
cosign verify --key cosign.pub ghcr.io/itslucious/butt-linux-rog
```

## Built With
Built collaboratively with **Google Antigravity** (powered by Gemini) on top of [Universal Blue / Bluefin](https://projectbluefin.io/) and [BlueBuild](https://blue-build.org/).
