#!/usr/bin/env bash
# Rebuild ftd330-drm-dc.ko for a kernel version.
#
# Usage: ./build.sh [kernel-version]
# Default kernel version: the currently running kernel.
set -euo pipefail

HERE="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd)"
SRC="$HERE/src/dc_driver"
KVER="${1:-$(uname -r)}"
KBUILD_DIR="/lib/modules/$KVER/build"

if [ ! -d "$KBUILD_DIR" ]; then
    echo "ERROR: kernel headers for $KVER not found at $KBUILD_DIR." >&2
    echo "Install them, for example: sudo apt install linux-headers-$KVER" >&2
    exit 1
fi

if ! command -v make >/dev/null 2>&1 || ! command -v gcc >/dev/null 2>&1; then
    echo "ERROR: make or gcc was not found. Install the build tools:" >&2
    echo "  sudo apt install build-essential linux-headers-$KVER" >&2
    exit 1
fi

if [ ! -f "$SRC/Makefile" ]; then
    echo "ERROR: driver source not found at $SRC." >&2
    exit 1
fi

echo "Building ftd330-drm-dc for $KVER (ARCH=arm64) ..."

# The driver's top-level Makefile selects the D3000M/FTD330 configuration when
# CONFIG_DRM_PHYTIUM is unset. The explicit values below mirror the vendor
# build and make sure the eDP backlight code (EDP_BL + LANE_TRAIN) is built in.
env -u CONFIG_DRM_PHYTIUM make -C "$SRC" -j"$(nproc)" \
    KERNEL_SRC="$KBUILD_DIR" ARCH=arm64 \
    CONFIG_PHYTIUM_CHIP_FTD330=y \
    CONFIG_PHYTIUM_DEC=y \
    CONFIG_PHYTIUM_MMU=y \
    CONFIG_PHYTIUM_NCC=y \
    CONFIG_PHYTIUM_CHANGE_PIXCLK=y \
    CONFIG_PHYTIUM_FBDEV_ON=y \
    CONFIG_PHYTIUM_LANE_TRAIN=y \
    CONFIG_PHYTIUM_POWER_OPERATION=y \
    CONFIG_PHYTIUM_EDP_BL=y \
    CONFIG_PHYTIUM_PSR=y \
    CONFIG_PHYTIUM_LOW_FPS=y \
    CONFIG_PHYTIUM_WRITEBACK=n \
    CONFIG_PHYTIUM_PCIE=n \
    CONFIG_PHYTIUM_VIRTUAL_DISPLAY=n \
    CONFIG_PHYTIUM_PSR_SF_UPDATE=n \
    modules 2>&1 | tee "$HERE/build.log"

KO="$SRC/phytium/ftd330-drm-dc.ko"
if [ ! -f "$KO" ]; then
    echo "ERROR: build finished but $KO was not produced." >&2
    exit 1
fi

install -m 0644 "$KO" "$HERE/ftd330-drm-dc.ko"
( cd "$HERE" && sha256sum ftd330-drm-dc.ko > SHA256SUMS )

echo "Updated $HERE/ftd330-drm-dc.ko"
modinfo -F vermagic "$HERE/ftd330-drm-dc.ko"
modinfo -F alias "$HERE/ftd330-drm-dc.ko" | grep -i '^acpi' || true
