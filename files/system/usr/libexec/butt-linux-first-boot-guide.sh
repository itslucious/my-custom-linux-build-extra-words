#!/usr/bin/env bash
set -euo pipefail

MARKER="${HOME}/.config/butt-linux-guide-shown"
if [[ -f "${MARKER}" ]]; then
  exit 0
fi

# Give the desktop a few seconds to finish settling on first login
sleep 4

if xdg-open /usr/share/butt-linux/GUIDE.txt >/dev/null 2>&1; then
  mkdir -p "${HOME}/.config"
  touch "${MARKER}"
fi
