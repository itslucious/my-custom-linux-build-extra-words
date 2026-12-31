#!/usr/bin/env bash
set -euo pipefail

MARKER="${HOME}/.config/butt-linux-terminal-dark-applied"
if [[ -f "${MARKER}" ]]; then
  exit 0
fi

# 1. Update existing Ghostty user config away from Bluefin's Light-Mode Catppuccin Latte
GHOSTTY_CFG="${HOME}/.config/ghostty/config.ghostty"
if [[ -f "${GHOSTTY_CFG}" ]] && grep -q 'light:Catppuccin Latte' "${GHOSTTY_CFG}"; then
  sed -i 's/^[[:space:]]*theme[[:space:]]*=.*light:Catppuccin Latte.*/# & (disabled by Butt Linux for classic dark terminal)/' "${GHOSTTY_CFG}"
  if grep -Eq '^[[:space:]]*window-theme[[:space:]]*=' "${GHOSTTY_CFG}"; then
    sed -i 's/^[[:space:]]*window-theme[[:space:]]*=.*/window-theme = dark/' "${GHOSTTY_CFG}"
  else
    printf '\nwindow-theme = dark\n' >> "${GHOSTTY_CFG}"
  fi
  if ! grep -Eq '^[[:space:]]*background[[:space:]]*=' "${GHOSTTY_CFG}"; then
    printf 'background = 1e1e1e\n' >> "${GHOSTTY_CFG}"
  fi
  if ! grep -Eq '^[[:space:]]*foreground[[:space:]]*=' "${GHOSTTY_CFG}"; then
    printf 'foreground = e6e6e6\n' >> "${GHOSTTY_CFG}"
  fi
fi

# 2. Update Ptyxis to classic dark GNOME palette if Ptyxis schema is present
if command -v gsettings >/dev/null 2>&1 && gsettings list-schemas 2>/dev/null | grep -qx 'org.gnome.Ptyxis'; then
  gsettings set org.gnome.Ptyxis interface-style 'dark' >/dev/null 2>&1 || true
  PROF_UUID=$(gsettings get org.gnome.Ptyxis default-profile-uuid 2>/dev/null | tr -d "'" || true)
  if [[ -n "${PROF_UUID}" ]]; then
    CUR_PAL=$(gsettings get "org.gnome.Ptyxis.Profile:/org/gnome/Ptyxis/Profiles/${PROF_UUID}/" palette 2>/dev/null | tr -d "'" || true)
    if [[ "${CUR_PAL}" == "catppuccin-dynamic" || -z "${CUR_PAL}" ]]; then
      gsettings set "org.gnome.Ptyxis.Profile:/org/gnome/Ptyxis/Profiles/${PROF_UUID}/" palette 'gnome' >/dev/null 2>&1 || true
    fi
  fi
fi

mkdir -p "${HOME}/.config"
touch "${MARKER}"
