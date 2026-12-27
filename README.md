# Butt Linux &nbsp; [![bluebuild build badge](https://github.com/itslucious/my-custom-linux-build-extra-words/actions/workflows/build.yml/badge.svg)](https://github.com/itslucious/my-custom-linux-build-extra-words/actions/workflows/build.yml)

A portable, USB-optimized **Bluefin** OS image built with [BlueBuild](https://blue-build.org/) for a **Lenovo ThinkPad P14s AMD** running off a **128 GB USB flash drive**.

## Highlights
- **Base:** `ghcr.io/ublue-os/bluefin:stable` (AMD-ready, atomic `bootc` updates with automatic rollback)
- **USB & ThinkPad Safety:**
  - Automatically expands its root partition to fill the full 128 GB USB on first bare-metal boot (`butt-linux-grow-root.service`)
  - Removes `fbx64.efi` / `BOOTX64.CSV` (and places `grubx64.efi`, `grub.cfg`, and `bootuuid.cfg` in `\EFI\BOOT\`, with `bootloader-update.service` masked) so booting via `F12` never adds boot entries or changes your boot order
  - System logs kept in RAM (`Storage=volatile`), smooth kernel dirty writeback buffers (`16 MB` / `64 MB`), and USB storage autosuspend disabled
  - Plugged-in auto-sleep and lid-close sleep disabled (`HandleLidSwitchExternalPower=ignore`) so updates/downloads are never interrupted
  - Automatic background OS updates disabled (`uupd.timer`) — update on demand with `ujust butt-stuff`
  - Firmware/BIOS updater masked (`fwupd.service` & `fwupd-refresh.timer`) so Linux never touches laptop BIOS
- **Apps & Extensions:** Firefox, Brave, VLC, Discord, Jellyfin Desktop, Steam, ProtonPlus, BudsLink, Mission Center, Ignition, XnView MP (native `.cbz` folder browsing) + Bluefin's built-in Extension Manager & GNOME 80% Preserve Battery Health toggle, plus auto-enabled Clipboard Indicator, Caffeine, and Tiling Shell.
- **First-Boot Guide & Custom `ujust` Helpers:** Guide opens automatically on first login and stays pinned in the App Menu (**Butt Linux Guide**), plus `ujust butt-stuff`, `ujust health`, `ujust clean-usb`, `ujust install-antigravity`, `ujust setup-python`, and `ujust guide`.

## First-Time USB Flash (From Windows)
1. Ensure the **`bluebuild`** GitHub Actions workflow has completed green.
2. On GitHub, go to **Actions → Build USB Raw Image → Run workflow** (uses `ext4` by default).
3. Download the **`butt-linux.raw.xz`** artifact directly (no `.zip` extraction needed).
4. Flash `butt-linux.raw.xz` directly onto your 128 GB USB drive using **Rufus** or **balenaEtcher** (both decompress `.xz` automatically; at ~7.3 MB/s write speed, expect ~35–50 minutes for this one-time flash).
5. On ThinkPads with Secure Boot on, make sure **Security → Secure Boot → Allow Microsoft 3rd Party UEFI CA** is enabled in BIOS (with BitLocker off, this does not affect Windows).
6. Plug in the USB, press **`F12`** at startup, pick the USB drive, and complete the GNOME Welcome setup. Your internal Windows SSD stays untouched and no boot entries are added to your boot order.

## Updating Later
Open Terminal and run:
```bash
ujust butt-stuff
```
It previews pending OS (version/timestamp), Flatpak (versions & download sizes), and Homebrew updates first and asks for confirmation before downloading anything.

## Verification
Images are signed with [Sigstore](https://www.sigstore.dev/)'s [cosign](https://github.com/sigstore/cosign):
```bash
cosign verify --key cosign.pub ghcr.io/itslucious/my-custom-linux-build-extra-words
```
