#!/usr/bin/env bash
# Install the Phytium D3000M GPU/VPU/DC driver package (FTG340 + FTV310 + FTD330).
# The package's postinst builds its kernel modules with DKMS and marks a reboot
# as required.
set -euo pipefail

HERE="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd)"
PKG="phytium-d3000m-gpu-drivers"
DEB="$HERE/${PKG}_1.1.24.4_arm64.deb"
KVER="$(uname -r)"

usage() {
    cat <<EOF
Usage: sudo ./install.sh

Installs $DEB for the running kernel and builds the FTG340 GPU, FTV310 VPU
and FTD330 display controller modules with DKMS. dkms and the kernel headers
for $KVER are required; this script installs them with apt if they are missing.
A reboot is required to activate the drivers.
EOF
}

case "${1:-}" in
    -h|--help) usage; exit 0 ;;
    "") ;;
    *) echo "Unknown option: $1" >&2; usage; exit 2 ;;
esac

if [ "$(id -u)" -ne 0 ]; then
    echo "ERROR: run as root: sudo $0" >&2
    exit 1
fi

if [ ! -f "$DEB" ]; then
    echo "ERROR: $DEB not found." >&2
    exit 1
fi

if [ "$(uname -m)" != "aarch64" ]; then
    echo "ERROR: this package is for arm64/aarch64; this machine is $(uname -m)." >&2
    exit 1
fi

if ! command -v apt-get >/dev/null 2>&1; then
    echo "ERROR: apt-get not found; this installer targets Ubuntu/Debian." >&2
    exit 1
fi

need_install=()
if ! command -v dkms >/dev/null 2>&1; then
    need_install+=(dkms)
fi
if [ ! -d "/lib/modules/$KVER/build" ]; then
    need_install+=("linux-headers-$KVER")
fi

if [ "${#need_install[@]}" -gt 0 ]; then
    echo "Installing prerequisites: ${need_install[*]}"
    if ! DEBIAN_FRONTEND=noninteractive apt-get update ||
       ! DEBIAN_FRONTEND=noninteractive apt-get install -y "${need_install[@]}"; then
        echo "ERROR: could not install ${need_install[*]}." >&2
        echo "Install them manually, then run this script again." >&2
        exit 1
    fi
fi

echo "Installing $PKG ..."
DEBIAN_FRONTEND=noninteractive apt-get install -y "$DEB"

echo
echo "DKMS status:"
dkms status | grep -E 'phytium-d3000m' || true

echo
echo "Installed $PKG."
echo "A reboot is required: sudo reboot"
echo "After reboot check:"
echo "  ls /sys/class/backlight/     # expect phytium_bl0"
echo "  ls /dev/dri/                 # expect renderD128 / renderD129"
echo "  lsmod | grep -E 'ftg340|ftv310|ftd330'"
