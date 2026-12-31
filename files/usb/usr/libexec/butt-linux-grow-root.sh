#!/usr/bin/env bash
set -euo pipefail

MARKER="/var/lib/butt-linux-root-grown"
if [[ -f "${MARKER}" ]]; then
  exit 0
fi

# Detect the exact partition backing the booted OS root (never touches other drives)
ROOT_MOUNT="/sysroot"
if ! findmnt -n "${ROOT_MOUNT}" >/dev/null 2>&1; then
  ROOT_MOUNT="/"
fi

RAW_SOURCE=$(findmnt -n -o SOURCE "${ROOT_MOUNT}")
ROOT_DEV="${RAW_SOURCE%%\[*}"
FSTYPE=$(findmnt -n -o FSTYPE "${ROOT_MOUNT}")

if [[ -z "${ROOT_DEV}" || ! -b "${ROOT_DEV}" ]]; then
  echo "butt-linux-grow-root: could not resolve block device for ${ROOT_MOUNT} (got '${ROOT_DEV}')"
  exit 1
fi

read -r DISK PARTNUM < <(lsblk -no PKNAME,PARTN "${ROOT_DEV}")
if [[ -z "${DISK}" || -z "${PARTNUM}" ]]; then
  echo "butt-linux-grow-root: could not determine parent disk/partition for ${ROOT_DEV}"
  exit 1
fi

echo "butt-linux-grow-root: expanding /dev/${DISK} partition ${PARTNUM} (${ROOT_DEV}, ${FSTYPE})..."

set +e
growpart "/dev/${DISK}" "${PARTNUM}"
GP_RC=$?
set -e

# growpart returns 0 on grow, 1 on NOCHANGE (already max size), 2+ on real error
if [[ "${GP_RC}" -ne 0 && "${GP_RC}" -ne 1 ]]; then
  echo "butt-linux-grow-root: growpart failed with exit code ${GP_RC}"
  exit "${GP_RC}"
fi

# Atomic/bootc systems mount /sysroot read-only; temporarily remount rw for online resize
REMOUNTED=0
if findmnt -n -o OPTIONS "${ROOT_MOUNT}" | grep -qw ro; then
  mount --options-mode ignore -o remount,rw "${ROOT_MOUNT}" || mount -o remount,rw "${ROOT_MOUNT}"
  REMOUNTED=1
fi
trap 'if [[ ${REMOUNTED} -eq 1 ]]; then mount --options-mode ignore -o remount,ro "${ROOT_MOUNT}" || mount -o remount,ro "${ROOT_MOUNT}" || true; fi' EXIT

case "${FSTYPE}" in
  ext4|ext3|ext2)
    resize2fs "${ROOT_DEV}"
    ;;
  btrfs)
    btrfs filesystem resize max "${ROOT_MOUNT}"
    ;;
  xfs)
    xfs_growfs "${ROOT_MOUNT}"
    ;;
  *)
    echo "butt-linux-grow-root: unsupported filesystem '${FSTYPE}', skipping fs resize"
    exit 1
    ;;
esac

mkdir -p "$(dirname "${MARKER}")"
touch "${MARKER}"
echo "butt-linux-grow-root: root partition expansion complete."
