#!/usr/bin/env bash
# Map the Great Wall D3000M internal keyboard brightness keys.
set -euo pipefail

HERE="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd)"
HWDB_NAME="70-phytium-d3000m-brightness.hwdb"
HWDB_SRC="$HERE/$HWDB_NAME"
HWDB_DST="/etc/udev/hwdb.d/$HWDB_NAME"

if [ "$(id -u)" -ne 0 ]; then
    echo "ERROR: run as root: sudo $0" >&2
    exit 1
fi

if [ ! -f "$HWDB_SRC" ]; then
    echo "ERROR: $HWDB_SRC not found." >&2
    exit 1
fi

install -d /etc/udev/hwdb.d
install -m 0644 "$HWDB_SRC" "$HWDB_DST"

systemd-hwdb update

# Re-run the boot-style "add" event for the internal AT keyboard so the same
# hwdb/keyboard path used at boot is applied to the device already present in
# this boot.  Using --action=change did not always reach the AT keyboard.
ATKBD_NODE="$(readlink -f /dev/input/by-path/platform-i8042-serio-0-event-kbd 2>/dev/null || true)"
ATKBD_SYSFS=""
if [ -n "$ATKBD_NODE" ]; then
    ATKBD_SYSFS="$(readlink -f "/sys/class/input/$(basename "$ATKBD_NODE")" 2>/dev/null || true)"
fi
if [ -n "$ATKBD_SYSFS" ]; then
    udevadm trigger --action=add "$ATKBD_SYSFS"
else
    udevadm trigger --action=add --subsystem-match=input
fi
udevadm settle

MATCH="evdev:atkbd:$(cat /sys/class/dmi/id/modalias 2>/dev/null || true)"
if systemd-hwdb query "$MATCH" 2>/dev/null | grep -q 'KEYBOARD_KEY_c1=brightnessup'; then
    echo "hwdb rule matches this machine."
else
    echo "WARNING: the hwdb rule did not match this machine's DMI data." >&2
    echo "         Match query was: $MATCH" >&2
fi

# The console interface uses the raw scancodes e041/e043 (as printed by
# atkbd's "Use 'setkeycodes e043 ...'" message), not the compat c1/c3.
# Force /dev/console: when this script is started from a graphical terminal,
# the terminal is a pty and setkeycodes would try to use that pty instead of
# the real VT.  This only affects the current boot; the hwdb rule handles
# future boots.
if setkeycodes -C /dev/console e041 225 e043 224; then
    echo "Applied scancode mapping to the current console."
else
    echo "WARNING: could not apply with setkeycodes now." >&2
    echo "         Reboot once; the hwdb rule will be applied by udev at boot." >&2
fi

echo
echo "Installed $HWDB_DST"
echo "Test with the laptop's Fn+brightness keys."
echo "If brightness goes the wrong way, swap brightnessdown/brightnessup in"
echo "$HWDB_DST and rerun this script."
