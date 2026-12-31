# Butt Linux Repository Rules (`AGENTS.md`)

## Workflow Guardrails
- **Plain-English explanations:** Explain technical changes clearly and concisely without unnecessary jargon.
- **Plan before acting:** Always present a reviewable plan and wait for explicit user approval before editing/creating repository files, committing, pushing, or triggering GitHub Actions workflows.
- **Commit attribution:** Author commits made by Antigravity as `Google Antigravity <noreply@antigravity.google>` (configured in local `.git/config`) and always include the repository owner as co-author at the end of every commit message:
  ```text
  Co-authored-by: itslucious <60580905+itslucious@users.noreply.github.com>
  ```
  *(Do not use `antigravity@google.com`, which maps to an unrelated GitHub account.)*

## Edition-Specific Hard Rules
1. **ThinkPad USB Edition (`recipes/recipe.yml`, `files/usb/`):**
   - Never touch the host ThinkPad's internal Windows SSD, UEFI `BootOrder` / NVRAM boot entries (`fbx64.efi` / `BOOTX64.CSV` removed, `bootloader-update.service` masked), BIOS firmware (`fwupd` masked), or BIOS/RTC hardware clock (`rtcsync` disabled, `/etc/adjtime` set to `LOCAL`).
   - Prioritize minimizing writes to the slow (7.3 MB/s seq write) 128 GB USB flash drive (volatile RAM logs, dirty writeback tuning, manual-only `uupd.timer` disabled).
   - Keep image name `my-custom-linux-build-extra-words` so existing ThinkPad USB deployments update seamlessly via `ujust butt-stuff`.
2. **ASUS ROG Strix G16 SSD Edition (`recipes/rog-laptop.yml`, `files/rog/`):**
   - Base on `ghcr.io/ublue-os/bluefin-nvidia-open:stable` for Intel i7-13650HX + NVIDIA RTX 4060 (`G614JV-AS73`), 100% Linux (no dual-boot, no LUKS, no auto-login).
   - Never install deprecated `supergfxctl` (keep `asusctl` + `asusctl-rog-gui` only for stability and reliable HDMI bed-TV wake).
   - Preserve mouse-only on-screen keyboard support across GDM login, Firefox, Brave, and `butt-linux-osk-button@butt-linux`.
   - Keep automatic updates (`uupd.timer`) and `fwupd` enabled alongside `ujust butt-stuff`.
   - Use WireGuard (`wireguard-tools`), not Tailscale; do not add LocalSend.
3. **Shared Core (`recipes/common/`, `files/system/`):**
   - Keep `type: signing` strictly last and `type: initramfs` second-to-last in `recipes/common/shared-finalize.yml`.
   - Keep `type: systemd` strictly AFTER all `default-flatpaks` modules in every recipe so `system-flatpak-setup.timer` and `user-flatpak-setup.timer` stay disabled in favor of the online-only NetworkManager hook.
   - Keep `localsearch-3` RAM/CPU guardrail and `index-removable-devices=false`.
