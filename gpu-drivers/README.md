# Phytium D3000M GPU drivers (`phytium-d3000m-gpu-drivers 1.1.24.4`)

## Purpose

Enables hardware graphics acceleration on the Great Wall N80F3 / Phytium D3000M
by installing the vendor package that provides:

- **FTG340 3D GPU** kernel module (`ftg340`, v1.1.10)
- **FTV310 VPU** video codec kernel module (`ftv310_vpu_driver`, v1.0.11)
- **FTD330 display controller** kernel module (`ftd330-drm-dc`, v1.1.18),
  which also registers the eDP backlight (`/sys/class/backlight/phytium_bl0`)
- userspace OpenGL / OpenGL ES / EGL / GLX / Vulkan / OpenCL drivers
  (UMD 1.3.1), the Xorg DDX driver, GBM backend, VA-API video driver, and the
  vendor EGL/Vulkan ICD configuration

Because the FTD330 DC module is included, this package also fixes the missing
backlight. **Do not install the standalone [`../backlight`](../backlight)
package at the same time**; its display driver would be shadowed by this
package's newer DKMS module. See the top-level [README](../README.md).

## Contents

- `phytium-d3000m-gpu-drivers_1.1.24.4_arm64.deb` — the unmodified Phytium
  vendor package (arm64, 8.7 MB).
- `install.sh` — checks/installs `dkms` and the running kernel's headers, then
  installs the `.deb` with apt.
- `SHA256SUMS` — SHA-256 of the `.deb`.

Inside the `.deb` the kernel module sources are installed under
`/usr/src/phytium-d3000mgpu-km-1.1.10/`,
`/usr/src/phytium-d3000mvpu-km-1.0.11/` and
`/usr/src/phytium-d3000mdc-km-1.1.18/`; the package's `postinst` builds them
with DKMS and enables autoloading. The userspace pieces are installed to
`/usr/lib/aarch64-linux-gnu/`, `/usr/lib/dri/` and
`/usr/lib/xorg/modules/drivers/`.

## Tested on

- Great Wall N80F3, Phytium D3000M (arm64)
- Ubuntu 24.04.5 LTS, kernel `6.6.0.6.6-d3000m-v13`
- DMI: `Great Wall` / `GW-XXXXXX-XXX` / V1.0
- GNOME Wayland session (the package also ships Xorg DDX support)

## Requirements

- arm64/aarch64 machine
- `dkms` (not listed as a package dependency, but required by the vendor
  `postinst` to build the kernel modules)
- matching kernel headers, `/lib/modules/$(uname -r)/build`, so DKMS can build
  the modules
- root privileges

`install.sh` installs missing requirements with apt.

## Install

```bash
cd gpu-drivers
sudo ./install.sh
sudo reboot
```

Or install manually:

```bash
sudo apt update
sudo apt install -y dkms
sudo apt install ./phytium-d3000m-gpu-drivers_1.1.24.4_arm64.deb
sudo reboot
```

The normal path is install + reboot. A reboot is required before the kernel
modules are used.

## Verify

```bash
uname -r                              # 6.6.0.6.6-d3000m-v13
lsmod | grep -E 'ftg340|ftv310|ftd330'
# ftg340, ftv310_vpu_driver, ftd330_drm_dc should be loaded

ls /dev/dri/                          # card0..card2, renderD128, renderD129
ls /sys/class/backlight/              # phytium_bl0

modinfo -F version ftg340             # 1.1.10
modinfo -F version ftd330_drm_dc      # 1.1.18
modinfo -F version ftv310_vpu_driver  # 1.0.11
modinfo -F filename ftd330_drm_dc     # .../updates/dkms/ftd330-drm-dc.ko
```

Graphics acceleration: open `chrome://gpu` (Chrome/Chromium) or run
`glxinfo -B` if `mesa-utils` is installed. On the tested machine Chrome
reported:

```text
GL_RENDERER : ANGLE (Phytium Technology Co. Ltd., Phytium FTG340, OpenGL ES 3.2 V1.3.1-0436b7)
Compositing / Rasterization / WebGL / WebGPU / Video Decode : Hardware accelerated
Video Encode : Software only
Vulkan       : Disabled
```

`glxinfo` is not installed by the package; installing `mesa-utils` is optional.
The `about:gpu` report is the verification used on this machine.

To set the backlight:

```bash
echo 100 | sudo tee /sys/class/backlight/phytium_bl0/brightness
```

## Uninstall

```bash
sudo apt remove phytium-d3000m-gpu-drivers
sudo reboot
```

The vendor `prerm` script removes the three DKMS modules and their autoload
entries, and the `postrm` script refreshes the initramfs and caches. If the
standalone `backlight/` package was installed earlier, it becomes the active
display driver again after the reboot. The brightness-key hwdb rule in
`../brightness-keys` is independent and can stay installed.

## Why `1.1.24.4` and not `1.1.24-ok0.1`?

An older package, `phytium-d3000m-gpu-driver_1.1.24-ok0.1_arm64.deb`, was
tried first. Its userland library `libGAL_ftg.so` references
`GLIBC_2.43`, but Ubuntu 24.04 provides `GLIBC 2.39`, so it cannot be used
here. The `1.1.24.4` package contains a build compatible with Ubuntu 24.04 and
was verified working on this machine. Use only the `.deb` in this directory.

## Notes

- The `.deb` internally identifies its payload as `1.1.24.2` (UOS 25 build)
  while the Debian package version is `1.1.24.4`; its changelog lists:
  dc_driver 1.1.18, gpu_driver 1.1.10, vpu_driver 1.0.11, d3000m-ddx 1.0.23,
  ftg340_umd 1.3.1, d3000m_vpu_um 1.0.28.
- The package installs `/etc/modules-load.d/phytium-{ftg340,ftv310_vpu_driver,ftd330-drm-dc}.conf`
  so the modules load at boot.
- The vendor package touches `/run/reboot-required`.
- On kernel updates, DKMS rebuilds the modules if `dkms` and the matching
  headers are installed. Keep them installed.
- The GPU userspace is proprietary vendor software. See `License.doc` inside
  the package (`/usr/share/doc/phytium-d3000m-gpu-drivers_1.1.24.2_uos25_aarch64/License.doc`)
  before redistributing the `.deb`.
