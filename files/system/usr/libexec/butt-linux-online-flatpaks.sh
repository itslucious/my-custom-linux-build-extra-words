#!/usr/bin/env bash
set -euo pipefail

MARKER="/var/lib/butt-linux/flatpaks-initialized"
CONFIG="/usr/share/bluebuild/default-flatpaks/configuration.yaml"
NU_BIN="/usr/libexec/bluebuild/nu/nu"

if [[ -f "${MARKER}" ]]; then
  exit 0
fi

missing_default_flatpaks() {
  if [[ ! -f "${CONFIG}" || ! -x "${NU_BIN}" ]]; then
    return 0
  fi

  local expected installed app app_id
  expected=$("${NU_BIN}" -c "open '${CONFIG}' | where scope == system | get install | flatten | uniq | str join (char nl)" 2>/dev/null || true)
  if [[ -z "${expected}" ]]; then
    return 0
  fi

  installed=$(flatpak list --system --app --columns=application 2>/dev/null || true)
  while IFS= read -r app; do
    [[ -z "${app}" ]] && continue
    app_id="${app%%//*}"
    if ! grep -qxF "${app_id}" <<< "${installed}"; then
      echo "${app}"
    fi
  done <<< "${expected}"
}

if [[ -z "$(missing_default_flatpaks)" ]]; then
  mkdir -p "$(dirname "${MARKER}")"
  touch "${MARKER}"
  exit 0
fi

# Exit silently while offline so systemd never enters a failed state
curl -fsSL --head --connect-timeout 5 --max-time 10 https://dl.flathub.org/repo/flathub.flatpakrepo >/dev/null 2>&1 || exit 0

/usr/libexec/bluebuild/default-flatpaks/system-flatpak-setup

if flatpak preinstall --help >/dev/null 2>&1; then
  flatpak preinstall -y || true
fi

if [[ -z "$(missing_default_flatpaks)" ]]; then
  mkdir -p "$(dirname "${MARKER}")"
  touch "${MARKER}"
fi
