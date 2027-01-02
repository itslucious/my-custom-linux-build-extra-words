#!/usr/bin/env bash
set -euo pipefail

MARKER="${HOME}/.config/butt-linux-extensions-v2-enabled"
if [[ -f "${MARKER}" ]]; then
  exit 0
fi

EXTENSIONS=(
  "clipboard-indicator@tudmotu.com"
  "caffeine@patapon.info"
  "tilingshell@ferrarodomenico.com"
  "Bluetooth-Battery-Meter@maniacx.github.com"
)

# Retry briefly while GNOME Shell finishes registering system extensions on first login
ALL_ENABLED=0
for _ in $(seq 1 15); do
  sleep 2
  INSTALLED=$(gnome-extensions list 2>/dev/null || true)
  if [[ -z "${INSTALLED}" ]]; then
    continue
  fi

  for ext in "${EXTENSIONS[@]}"; do
    if grep -qx "${ext}" <<< "${INSTALLED}"; then
      gnome-extensions enable "${ext}" >/dev/null 2>&1 || true
    fi
  done

  ENABLED=$(gnome-extensions list --enabled 2>/dev/null || true)
  MISSING=0
  for ext in "${EXTENSIONS[@]}"; do
    if ! grep -qx "${ext}" <<< "${ENABLED}"; then
      MISSING=1
      break
    fi
  done

  if [[ "${MISSING}" -eq 0 ]]; then
    ALL_ENABLED=1
    break
  fi
done

# Only mark complete when all extensions actually enabled; otherwise retry next login
if [[ "${ALL_ENABLED}" -eq 1 ]]; then
  mkdir -p "${HOME}/.config"
  touch "${MARKER}"
fi
