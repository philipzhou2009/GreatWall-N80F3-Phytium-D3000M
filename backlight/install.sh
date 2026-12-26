#!/usr/bin/env bash
# Install the Phytium D3000M FTD330 display controller driver.
# This driver is what creates /sys/class/backlight/phytium_blN on this board.
set -euo pipefail

MODULE_NAME="ftd330-drm-dc"
HERE="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd)"
MODULE_FILE="$HERE/$MODULE_NAME.ko"
LOAD_NOW=0

usage() {
    cat <<EOF
Usage: sudo ./install.sh [--now]

Installs $MODULE_NAME.ko for the running kernel, runs depmod and enables
automatic loading at boot. With --now the module is also loaded immediately
(this can blank or change the display on a live X/Wayland session; a reboot
is the safer choice).
EOF
}

while [ "$#" -gt 0 ]; do
    case "$1" in
        --now) LOAD_NOW=1 ;;
        -h|--help) usage; exit 0 ;;
        *) echo "Unknown option: $1" >&2; usage; exit 2 ;;
    esac
    shift
done

if [ "$(id -u)" -ne 0 ]; then
    echo "ERROR: run as root: sudo $0 $*" >&2
    exit 1
fi

if [ ! -f "$MODULE_FILE" ]; then
    echo "ERROR: $MODULE_FILE not found." >&2
    echo "Build it first: ./build.sh" >&2
    exit 1
fi

KVER="$(uname -r)"
MOD_KVER="$(modinfo -F vermagic "$MODULE_FILE" | awk '{print $1}')"
if [ "$MOD_KVER" != "$KVER" ]; then
    echo "ERROR: the module in $MODULE_FILE was built for $MOD_KVER," >&2
    echo "but the running kernel is $KVER." >&2
    echo "Reboot into $MOD_KVER, or run ./build.sh for the current kernel." >&2
    exit 1
fi

# The module depends on these DRM helpers. They may be modules or built in.
for m in drm drm_kms_helper drm_display_helper; do
    if ! modinfo -k "$KVER" "$m" >/dev/null 2>&1; then
        echo "WARNING: kernel module '$m' for $KVER was not found as a module." >&2
        echo "         (It may be built in. modprobe will resolve the real dependency.)" >&2
    fi
done

if ! ls /sys/bus/acpi/devices/PHYT0057:* >/dev/null 2>&1; then
    echo "WARNING: no ACPI device with HID PHYT0057 was found." >&2
    echo "         This driver is for the Phytium D3000M FTD330 display controller." >&2
fi

install -d /lib/modules/"$KVER"/extra
install -m 0644 "$MODULE_FILE" /lib/modules/"$KVER"/extra/"$MODULE_NAME".ko
depmod -a "$KVER"

install -d /etc/modules-load.d
printf '%s\n' "$MODULE_NAME" > /etc/modules-load.d/"$MODULE_NAME".conf

echo "Installed $MODULE_NAME.ko for $KVER."
echo "Autoload enabled: /etc/modules-load.d/$MODULE_NAME.conf"

if [ "$LOAD_NOW" -eq 1 ]; then
    echo "Loading module now ..."
    if ! modprobe "$MODULE_NAME"; then
        echo "ERROR: modprobe failed. See: dmesg | tail -50" >&2
        exit 1
    fi
    sleep 2
    shopt -s nullglob
    bls=(/sys/class/backlight/phytium_bl*)
    if [ "${#bls[@]}" -gt 0 ]; then
        echo "Backlight device(s):"
        printf '  %s\n' "${bls[@]}"
    else
        echo "WARNING: the module loaded but no phytium_bl* device appeared yet." >&2
        echo "Check: dmesg | grep -i -E 'ftd330|phytium|backlight'" >&2
    fi
else
    echo "Reboot to activate: sudo reboot"
    echo "After reboot check: ls /sys/class/backlight/"
fi
