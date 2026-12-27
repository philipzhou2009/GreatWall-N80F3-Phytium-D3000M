# Details — GreatWall-N80F3-Phytium-D3000M

[← Back to README](../README.md)

Linux fixes for the **Great Wall N80F3** laptop based on the **Phytium D3000M**
SoC (arm64), tested on **Ubuntu 24.04.5 LTS** with the vendor kernel
`6.6.0.6.6-d3000m-v13`.

Repository: <https://github.com/philipzhou2009/GreatWall-N80F3-Phytium-D3000M>

Out of the box this machine has three problems:

1. **No backlight control.** `/sys/class/backlight/` is empty and the desktop
   brightness slider does nothing. The installed kernel's old in-tree Phytium
   driver only matches other SoCs/ACPI IDs, so it never binds to this board's
   display controller (`PHYT0057`, Phytium FTD330).
2. **Brightness hotkeys do nothing.** Even with a working backlight, the
   internal AT keyboard sends raw scancodes `e0 41` / `e0 43` that `atkbd`
   does not map to `KEY_BRIGHTNESSUP` / `KEY_BRIGHTNESSDOWN`.
3. **No 3D acceleration.** The GPU (`PHYT0048`, Phytium FTG340) and VPU
   (`PHYT0049`, FTV310) have no driver in the Ubuntu kernel, so the desktop
   falls back to software rendering.

This repository contains the fixes, packaged with installers, plus an optional
Chinese input package:

| Fix | Package | What it does |
| --- | --- | --- |
| Backlight | [`backlight/`](../backlight/) | Standalone Phytium FTD330 display controller driver (v1.1.2), prebuilt for `6.6.0.6.6-d3000m-v13`, with sources and build script. Provides `/sys/class/backlight/phytium_bl0`. |
| Brightness keys | [`brightness-keys/`](../brightness-keys/) | udev hwdb rule mapping the internal keyboard's `c1`/`c3` scancodes to brightness up/down. |
| 3D acceleration | [`gpu-drivers/`](../gpu-drivers/) | Phytium vendor package `phytium-d3000m-gpu-drivers 1.1.24.4` (FTG340 GPU + FTV310 VPU + FTD330 DC kernel modules, DKMS-built, plus EGL/GLES/Vulkan/OpenCL userspace). It also provides the backlight, via its own FTD330 DC driver. |
| Chinese input (optional) | [`chinese-input/`](../chinese-input/) | Rime on IBus, offline Chinese voice dictation (SenseVoice), and a horizontal/vertical candidate switcher. Not related to the display/GPU fixes. |

## Which package do you need?

- **If you install `gpu-drivers/`, do not also install `backlight/`.** The GPU
  package already includes a newer FTD330 DC driver (v1.1.18, built by DKMS)
  that registers the backlight device. If both are installed, the DKMS module
  in `/lib/modules/<ver>/updates/dkms/` wins over the standalone module in
  `/lib/modules/<ver>/extra/`, so the standalone one is simply unused.
- **If you only want the backlight** (no 3D acceleration), `backlight/` is the
  small, self-contained option.
- **`brightness-keys/` is needed on top of either display driver.** It only
  matters once a backlight device exists.

## Install

Run all commands from the repository root. All installers need root.

```bash
git clone https://github.com/philipzhou2009/GreatWall-N80F3-Phytium-D3000M.git
cd GreatWall-N80F3-Phytium-D3000M
```

### Option A — full GPU acceleration + backlight (recommended)

```bash
sudo apt update
sudo apt install -y dkms         # the GPU package builds its kernel modules with DKMS
cd gpu-drivers
sudo ./install.sh                # installs the package and rebuilds the modules
sudo reboot
```

Then map the brightness hotkeys:

```bash
cd /path/to/GreatWall-N80F3-Phytium-D3000M
cd brightness-keys
sudo ./install.sh
```

After the reboot check that the following exist:

```bash
ls /sys/class/backlight/         # phytium_bl0
ls /dev/dri/                     # card0 .. card2, renderD128, renderD129
lsmod | grep -E 'ftg340|ftv310|ftd330'
```

Expected versions after this path:

```text
ftg340          1.1.10
ftd330_drm_dc   1.1.18
ftv310_vpu_driver 1.0.11
```

3D acceleration can be checked in Chrome at `chrome://gpu`; the machine was
verified with `GL_RENDERER = ANGLE (Phytium Technology Co. Ltd., Phytium FTG340,
OpenGL ES 3.2 V1.3.1-0436b7)` and "Compositing / WebGL: Hardware accelerated".

### Option B — backlight only (no 3D acceleration)

```bash
cd backlight
sudo ./install.sh
sudo reboot
```

Then map the brightness hotkeys:

```bash
cd /path/to/GreatWall-N80F3-Phytium-D3000M
cd brightness-keys
sudo ./install.sh
```

Expected after this path:

```bash
ls /sys/class/backlight/         # phytium_bl0
modinfo -F version ftd330_drm_dc # 1.1.2
```

### Optional — Chinese input (Rime) + offline voice

Independent of the display options above. Run it as your normal user (the
installer calls `sudo` for apt itself):

```bash
cd chinese-input
./install.sh
```

This installs Rime on IBus, an offline SenseVoice voice-dictation environment
and the `rime-candidates` helper, and sets the candidate list to horizontal.
Press `Super+Space` for Chinese (Rime) and `Super+Alt+V` for voice input. See
[`chinese-input/README.md`](../chinese-input/README.md) for the candidate
orientation switcher and details.

## Install order

1. Install **one** display driver: `gpu-drivers/` (Option A) or `backlight/`
   (Option B). Both require a reboot to take effect.
2. Install `brightness-keys/` after the reboot so the backlight device is
   already present. The hwdb rule is applied by udev at boot; the installer
   also applies it to the current boot.

## Verify

```bash
# Kernel and OS
uname -r                                  # 6.6.0.6.6-d3000m-v13
ls /sys/class/backlight/                  # phytium_bl0
cat /sys/class/backlight/phytium_bl0/max_brightness   # 255

# Set the brightness manually (0..max_brightness)
echo 100 | sudo tee /sys/class/backlight/phytium_bl0/brightness
```

Brightness keys:

```bash
systemd-hwdb query "evdev:atkbd:$(cat /sys/class/dmi/id/modalias)"
# expect:
# KEYBOARD_KEY_c1=brightnessup
# KEYBOARD_KEY_c3=brightnessdown
```

Press Fn+brightness-up/down; the brightness should change and `dmesg` should
no longer log `Unknown key pressed ... code 0xc1/0xc3`.

## Uninstall / rollback

```bash
# from the repository root
sudo ./brightness-keys/uninstall.sh   # hwdb rule; reboot also clears the current-boot setkeycodes
sudo ./backlight/uninstall.sh         # standalone driver; reboot to unload it
```

For the GPU package:

```bash
sudo apt remove phytium-d3000m-gpu-drivers
sudo reboot
```

The vendor package's removal script uninstalls its DKMS modules and autoload
entries. If the standalone `backlight/` package was installed earlier, it
becomes the active display driver again after that reboot.

If the screen goes black after installing a display driver, boot with
`nomodeset` (edit the GRUB entry) or the previous kernel, then uninstall the
driver as above. The original firmware `efifb` setup is restored.

## Kernel updates

- **GPU package:** the kernel modules are managed by DKMS and are rebuilt
  automatically for a new kernel, provided the matching headers are installed
  (`linux-headers-$(uname -r)`). Keep `dkms` and the headers installed.
- **Standalone backlight package:** the shipped `ftd330-drm-dc.ko` is tied to
  exactly `6.6.0.6.6-d3000m-v13` via `vermagic`. After a kernel update rebuild
  and reinstall it:
  ```bash
  sudo apt install build-essential linux-headers-$(uname -r)
  cd backlight
  ./build.sh
  sudo ./install.sh
  sudo reboot
  ```
- **Brightness keys:** the hwdb rule is version-independent.

## Notes and known issues

- **Use GPU package 1.1.24.4, not 1.1.24-ok0.1.** The older
  `phytium-d3000m-gpu-driver_1.1.24-ok0.1_arm64.deb` was tried and rejected:
  its userland libraries (`libGAL_ftg.so`) require `GLIBC_2.43`, while Ubuntu
  24.04 provides `GLIBC 2.39`. The `1.1.24.4` package in `gpu-drivers/` works
  on Ubuntu 24.04.
- The GPU package is a vendor build (its payload is labelled UOS 25 /
  `1.1.24.2` in the package docs, with UMD version 1.3.1). It is included
  unmodified for convenience. The kernel module sources are shipped inside
  the `.deb` (`/usr/src/phytium-d3000m*-km-*`) and built locally by DKMS.
- The D3000M also has a `KLBT0001` ACPI backlight node (`\_SB_.EBT0`). No
  separate KLBT driver is needed: the FTD330 display driver drives the eDP PWM
  backlight directly.
- The external YICHIP wireless keyboard already sends standard
  `KEY_BRIGHTNESSUP` / `KEY_BRIGHTNESSDOWN` events, so the hwdb rule only
  targets the internal AT keyboard. See [`brightness-keys/README.md`](../brightness-keys/README.md).
- Chrome's `chrome://gpu` on the tested machine reported hardware-accelerated
  compositing, rasterization, WebGL, WebGPU and video decode, but **not** video
  encode (disabled by Chrome's driver blocklist) and Vulkan disabled.
- The tested machine's DMI data is `Great Wall` / `GW-XXXXXX-XXX` / V1.0,
  BIOS `长城BIOS V3.0`; the hwdb rule matches on `svnGreatWall*:pnGW-*`.
- Kernel module ABI compatibility is determined by `vermagic` and symbol CRCs.
  The standalone module was built with Ubuntu 24.04's GCC 13.3 against the
  vendor kernel headers built with GCC 11.4; this kernel has
  `CONFIG_MODULE_SIG` unset.
- Chinese voice dictation on GNOME Wayland copies the text to the clipboard
  instead of pasting it; press `Ctrl+V` in the target window. On X11 it pastes
  automatically.

## Licensing and provenance

- `backlight/src/dc_driver/` is the Phytium D3000M FTD330 display controller
  driver, Copyright (C) 2021-2025 Phytium Technology Co., Ltd., licensed under
  GPL-2.0. See [`backlight/NOTICE`](../backlight/NOTICE) for the exact source
  provenance. The prebuilt module and its source are distributed together.
- `gpu-drivers/phytium-d3000m-gpu-drivers_1.1.24.4_arm64.deb` is Phytium's
  vendor package. Its userland components are proprietary; see the
  `License.doc` inside the package. Check the vendor license before
  redistributing this binary.
- The helper scripts and documentation in this repository are provided to
  document and apply these fixes on this specific laptop model.
- `chinese-input/` installs third-party software at install time: ibus-rime
  (GPL-3.0-or-later), sherpa-onnx (Apache-2.0) and the SenseVoice model (see its
  upstream model card). None of those binaries are bundled in this repository;
  the directory contains only install scripts and documentation.
