#!/usr/bin/env bash
set -euo pipefail

MARKER_DIR="/var/lib/butt-linux"
MARKER="${MARKER_DIR}/grub-res-done"
GRUB_DIR="/boot/grub2"
USER_CFG="${GRUB_DIR}/user.cfg"
BEGIN_TAG="# BEGIN BUTT LINUX GRUB RES"
END_TAG="# END BUTT LINUX GRUB RES"

if [[ -f "${MARKER}" ]]; then
  exit 0
fi

if [[ ! -d "${GRUB_DIR}" ]]; then
  exit 0
fi

detect_res() {
  local pattern="$1"
  local status_file mode_file mode
  for status_file in ${pattern}; do
    [[ -f "${status_file}" ]] || continue
    if [[ "$(cat "${status_file}" 2>/dev/null || true)" != "connected" ]]; then
      continue
    fi
    mode_file="$(dirname "${status_file}")/modes"
    [[ -f "${mode_file}" ]] || continue
    mode="$(head -n 1 "${mode_file}" 2>/dev/null || true)"
    if [[ "${mode}" =~ ^[0-9]{3,5}x[0-9]{3,5}$ ]]; then
      printf '%s\n' "${mode}"
      return 0
    fi
  done
  return 1
}

RES=""
for _ in $(seq 1 15); do
  if RES="$(detect_res '/sys/class/drm/card*-eDP-*/status')"; then
    break
  fi
  sleep 1
done

if [[ -z "${RES}" ]]; then
  RES="$(detect_res '/sys/class/drm/card*-*/status' || true)"
fi

if [[ -n "${RES}" ]]; then
  TARGET_GFXMODE="${RES},auto"
else
  TARGET_GFXMODE="auto"
fi

# Skip writing if /boot/grub2/user.cfg already sets the matching gfxmode and gfxterm
if [[ -f "${USER_CFG}" ]] \
  && grep -Eq "^[[:space:]]*set[[:space:]]+gfxmode=[\"']?${TARGET_GFXMODE}[\"']?[[:space:]]*$" "${USER_CFG}" \
  && grep -Eq '^[[:space:]]*terminal_output[[:space:]]+gfxterm[[:space:]]*$' "${USER_CFG}"; then
  mkdir -p "${MARKER_DIR}"
  touch "${MARKER}"
  exit 0
fi

TMP_CFG="$(mktemp "${GRUB_DIR}/.user.cfg.XXXXXX")"
trap 'rm -f "${TMP_CFG}"' EXIT

if [[ -f "${USER_CFG}" ]]; then
  awk -v b="${BEGIN_TAG}" -v e="${END_TAG}" '
    $0 == b { skip = 1; next }
    $0 == e { skip = 0; next }
    !skip { print }
  ' "${USER_CFG}" > "${TMP_CFG}"
  if [[ -s "${TMP_CFG}" ]]; then
    printf '\n' >> "${TMP_CFG}"
  fi
fi

cat <<EOF >> "${TMP_CFG}"
${BEGIN_TAG}
insmod all_video
insmod gfxterm
if [ -f \$prefix/fonts/unicode.pf2 ]; then
  loadfont \$prefix/fonts/unicode.pf2
fi
set gfxmode=${TARGET_GFXMODE}
set gfxpayload=keep
terminal_output gfxterm
${END_TAG}
EOF

chmod 0644 "${TMP_CFG}"
mv "${TMP_CFG}" "${USER_CFG}"

mkdir -p "${MARKER_DIR}"
touch "${MARKER}"
