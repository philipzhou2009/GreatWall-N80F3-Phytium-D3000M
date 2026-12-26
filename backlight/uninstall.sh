#!/usr/bin/env bash
# Remove the FTD330 display controller module for the running kernel.
set -euo pipefail

MODULE_NAME="ftd330-drm-dc"

if [ "$(id -u)" -ne 0 ]; then
    echo "ERROR: run as root: sudo $0" >&2
    exit 1
fi

KVER="$(uname -r)"
MOD_PATH="/lib/modules/$KVER/extra/$MODULE_NAME.ko"

if [ -e "$MOD_PATH" ]; then
    rm -f "$MOD_PATH"
    depmod -a "$KVER"
    echo "Removed $MOD_PATH"
else
    echo "Not installed for $KVER: $MOD_PATH"
fi

if [ -e "/etc/modules-load.d/$MODULE_NAME.conf" ]; then
    rm -f "/etc/modules-load.d/$MODULE_NAME.conf"
    echo "Removed /etc/modules-load.d/$MODULE_NAME.conf"
fi

if lsmod | grep -q "^${MODULE_NAME//-/_} "; then
    echo "The module is currently loaded. Reboot to unload it and return to efifb."
else
    echo "The module is not currently loaded."
fi
