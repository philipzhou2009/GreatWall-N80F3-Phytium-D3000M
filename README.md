# GreatWall-N80F3-Phytium-D3000M

Linux fixes for the Great Wall N80F3 laptop (Phytium D3000M, arm64, kernel
`6.6.0.6.6-d3000m-v13`, Ubuntu 24.04): **backlight control**, **brightness
hotkeys**, and **GPU acceleration**.

Ubuntu 24.04 下长城 N80F3（飞腾 D3000M，arm64，内核
`6.6.0.6.6-d3000m-v13`）的修复：**屏幕亮度控制**、**亮度快捷键**、**GPU 硬件加速**。

## 快速开始 / Quick Start

显示驱动二选一，不要同时安装。GPU 包已自带新版 FTD330 显示驱动和背光。
Pick one display path — do not install both. The GPU package already includes
a newer FTD330 display driver and the backlight.

```bash
git clone https://github.com/philipzhou2009/GreatWall-N80F3-Phytium-D3000M.git
cd GreatWall-N80F3-Phytium-D3000M
```

### A. GPU 加速 + 背光（推荐） / GPU acceleration + backlight (recommended)

```bash
sudo apt update && sudo apt install -y dkms
cd gpu-drivers && sudo ./install.sh
sudo reboot

# 重启后 / after reboot
cd GreatWall-N80F3-Phytium-D3000M     # 仓库所在目录 / repo root
cd brightness-keys && sudo ./install.sh
```

### B. 仅背光 / Backlight only

```bash
cd backlight && sudo ./install.sh
sudo reboot

# 重启后 / after reboot
cd GreatWall-N80F3-Phytium-D3000M     # 仓库所在目录 / repo root
cd brightness-keys && sudo ./install.sh
```

## 验证 / Verify

```bash
ls /sys/class/backlight/                    # phytium_bl0
echo 100 | sudo tee /sys/class/backlight/phytium_bl0/brightness   # 0-255
ls /dev/dri/                                # GPU path: renderD128, renderD129
lsmod | grep -E 'ftg340|ftv310|ftd330'
systemd-hwdb query "evdev:atkbd:$(cat /sys/class/dmi/id/modalias)"
# KEYBOARD_KEY_c1=brightnessup
# KEYBOARD_KEY_c3=brightnessdown
```

GPU 加速：Chrome 打开 `chrome://gpu`，应显示 `Phytium FTG340` 且 WebGL 为硬件加速。
GPU acceleration: in Chrome at `chrome://gpu`, expect `Phytium FTG340` and
hardware-accelerated WebGL.

## 详细说明 / Details

- [docs/DETAILS.md](docs/DETAILS.md) — 故障原因、安装顺序、卸载、内核升级、已知问题、许可
  (root cause, install order, uninstall, kernel updates, known issues, licensing)
- [backlight/README.md](backlight/README.md)
- [brightness-keys/README.md](brightness-keys/README.md)
- [gpu-drivers/README.md](gpu-drivers/README.md)
