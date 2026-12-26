#!/usr/bin/env bash
# Remove the D3000M keyboard brightness-key remap.
set -euo pipefail

HWDB_DST="/etc/udev/hwdb.d/70-phytium-d3000m-brightness.hwdb"

if [ "$(id -u)" -ne 0 ]; then
    echo "ERROR: run as root: sudo $0" >&2
    exit 1
fi

if [ -e "$HWDB_DST" ]; then
    rm -f "$HWDB_DST"
    systemd-hwdb update
    udevadm trigger --action=change --subsystem-match=input
    udevadm settle
    echo "Removed $HWDB_DST"
else
    echo "Not installed: $HWDB_DST"
fi

echo "The setkeycodes mapping used during this boot is cleared by a reboot."
