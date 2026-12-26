# Fix for missing backlight control on Phytium D3000M (Ubuntu 24.04)

This directory is the standalone backlight package of the
[GreatWall-N80F3-Phytium-D3000M](../README.md) repository. If you install the
[vendor GPU driver package](../gpu-drivers) instead, its newer FTD330 DC
driver provides the backlight as well; use one or the other, not both.

## What was wrong

On this machine:

- Kernel: `6.6.0.6.6-d3000m-v13`
- ACPI display devices:
  - `\_SB_.GPU0`  -> `PHYT0048` (GPU)
  - `\_SB_.VPU0`  -> `PHYT0049` (video codec)
  - `\_SB_.DCP0`  -> `PHYT0057` (display controller)
  - `\_SB_.EBT0`  -> `KLBT0001` (firmware backlight node)
- `/sys/class/backlight/` was empty.
- `/dev/dri` did not exist; the console was using the firmware `efifb`.

The installed kernel does contain the older in-tree Phytium display driver
(`phytium_dc_drm` / `phytium-dc-drm.ko`), but that driver only matches ACPI
HID `PHYT0015` (and the PCI IDs of the X100/PE220x GPU). It never binds to
`PHYT0057`, so on this D3000M board:

- no DRM/KMS device is created,
- no eDP backlight device is registered,
- the display stays on the firmware `efifb` and brightness cannot be changed.

The D3000M display controller is a different IP: Phytium **FTD330**. Its
out-of-tree driver is `ftd330-drm-dc.ko`. That driver matches `PHYT0057`
(`\_SB_.DCP0`) and, with `CONFIG_PHYTIUM_EDP_BL` and
`CONFIG_PHYTIUM_LANE_TRAIN`, registers the eDP backlight device as
`phytium_blN` (normally `/sys/class/backlight/phytium_bl0`). This driver is
not part of the installed kernel package. That is the missing piece.

## Contents

- `ftd330-drm-dc.ko` - the built display controller driver (v1.1.2), built
  against the `6.6.0.6.6-d3000m-v13` headers.
- `install.sh` - installs the module, runs `depmod` and enables autoload.
- `build.sh` - rebuilds the module for the running (or a specified) kernel.
- `uninstall.sh` - removes the module and the autoload entry.
- `src/dc_driver/` - unmodified Phytium D3000M DC driver source (GPL-2.0).
- `build.log` - log of the successful build.
- `SHA256SUMS` - SHA-256 of the built module.

## Install

```bash
cd backlight
sudo ./install.sh
sudo reboot
```

The normal path is install + reboot. Do not use `--now` on a live graphical
session: loading a DRM driver can blank or change the display.

After reboot:

```bash
uname -r                       # must be 6.6.0.6.6-d3000m-v13
ls /sys/class/backlight/       # expect phytium_bl0
cat /sys/class/backlight/phytium_bl*/max_brightness
sudo sh -c 'echo 40 > /sys/class/backlight/phytium_bl0/brightness'
```

The actual name may be `phytium_bl0`, `phytium_bl1`, ... depending on the
eDP port. Use the one that appears in `/sys/class/backlight/`. The GNOME
brightness slider should now work. The laptop's own brightness hotkeys also
need the mapping from [`../brightness-keys`](../brightness-keys).

Check that the driver is loaded:

```bash
lsmod | grep ftd330
dmesg | grep -i -E 'ftd330|phytium|backlight'
ls /sys/class/drm/
```

## If the screen goes black after reboot

Boot with `nomodeset` (edit the GRUB entry and add `nomodeset` to the `linux`
line), or boot the previous kernel, then:

```bash
sudo ./uninstall.sh
sudo reboot
```

That returns the system to the original efifb setup.

## Rebuild after a kernel update

The module is tied to the exact kernel version via `vermagic`. After
installing a new kernel:

```bash
sudo apt install build-essential linux-headers-$(uname -r)
cd backlight
./build.sh                     # build for the running kernel
sudo ./install.sh
sudo reboot
```

To build for a kernel that is not currently running:

```bash
./build.sh 6.6.0.6.6-d3000m-v13
```

The matching headers must be installed at `/lib/modules/<version>/build`.

## Notes

- This installs the display controller driver only. It is sufficient for
  modesetting and the backlight. The D3000M also has a separate 3D GPU
  (`ftg340`, ACPI `GPU0`/`PHYT0048`) and a video codec driver
  (`ftv310_vpu_driver`, `VPU0`/`PHYT0049`). Those are not required for
  brightness and remain unbound. If you want 3D/video acceleration, install
  the vendor package in [`../gpu-drivers`](../gpu-drivers) instead; it
  includes a newer FTD330 DC driver (v1.1.18) that also provides the
  backlight.
- `KLBT0001` (`\_SB_.EBT0`) is not a missing Linux driver. The FTD330
  display driver controls the eDP PWM backlight directly through the display
  controller; no separate KLBT driver is needed.
- The prebuilt module was built with Ubuntu 24.04's native GCC 13.3 against
  the installed 6.6.0.6.6-d3000m-v13 headers. The kernel itself was built
  with GCC 11.4. Module ABI compatibility is determined by `vermagic` and
  the kernel symbol CRCs, both of which match. This kernel has
  `CONFIG_MODULE_SIG` unset, so the unsigned module can load.
- The driver source is GPL-2.0, Copyright Phytium Technology Co., Ltd. See
  `NOTICE` for provenance.
