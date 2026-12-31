#!/usr/bin/env bash
set -euo pipefail

MARKER="${HOME}/.config/butt-linux-rog-setup-done"
if [[ -f "${MARKER}" ]]; then
  exit 0
fi

# 1. Configure Brave Flatpak for native Wayland + text-input-v3 (on-screen keyboard auto-popup)
BRAVE_CFG_DIR="${HOME}/.var/app/com.brave.Browser/config"
BRAVE_FLAGS="${BRAVE_CFG_DIR}/brave-flags.conf"
mkdir -p "${BRAVE_CFG_DIR}"
touch "${BRAVE_FLAGS}"
for flag in \
  "--ozone-platform-hint=auto" \
  "--enable-wayland-ime" \
  "--wayland-text-input-version=3"; do
  if ! grep -qxF "${flag}" "${BRAVE_FLAGS}"; then
    printf '%s\n' "${flag}" >> "${BRAVE_FLAGS}"
  fi
done

# 2. Enable the 1-click top-bar On-Screen Keyboard button extension (retry while Shell initializes)
OSK_EXT="butt-linux-osk-button@butt-linux"
ENABLED_OK=0
for _ in $(seq 1 15); do
  sleep 2
  INSTALLED=$(gnome-extensions list 2>/dev/null || true)
  if grep -qx "${OSK_EXT}" <<< "${INSTALLED}"; then
    gnome-extensions enable "${OSK_EXT}" >/dev/null 2>&1 || true
    if gnome-extensions list --enabled 2>/dev/null | grep -qx "${OSK_EXT}"; then
      ENABLED_OK=1
      break
    fi
  fi
done

if [[ "${ENABLED_OK}" -eq 1 ]]; then
  mkdir -p "${HOME}/.config"
  touch "${MARKER}"
fi
