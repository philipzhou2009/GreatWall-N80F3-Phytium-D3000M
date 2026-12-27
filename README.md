# GreatWall-N80F3-Phytium-D3000M

Linux fixes and optional setup for the Great Wall N80F3 laptop (Phytium
D3000M, arm64, kernel `6.6.0.6.6-d3000m-v13`, Ubuntu 24.04): **backlight
control**, **brightness hotkeys**, **GPU acceleration**, and **Chinese input
(Rime on IBus) with offline voice input and horizontal candidates**.

Ubuntu 24.04 下长城 N80F3（飞腾 D3000M，arm64，内核
`6.6.0.6.6-d3000m-v13`）的修复与可选配置：**屏幕亮度控制**、**亮度快捷键**、
**GPU 硬件加速**，以及**中文输入法（Rime，IBus）、离线语音输入和横排候选词**。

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

### C. 中文输入法（可选） / C. Chinese input (optional)

此项与上面的显示驱动无关，可单独安装。This is independent of the display
options above.

```bash
cd chinese-input && ./install.sh   # 普通用户运行 / run as normal user
```

脚本会安装 Rime 中文输入法（IBus）、离线中文语音输入，并默认把候选词设为
**横排**；用 `rime-candidates vertical` 可以切回竖排。详见
[chinese-input/README.md](chinese-input/README.md)。

Installs Rime on IBus, offline Chinese voice dictation, and **horizontal**
candidates by default; `rime-candidates vertical` switches to vertical. See
[chinese-input/README.md](chinese-input/README.md).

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

中文输入：按 `Super+Space` 选择 **Chinese (Rime)**，输入拼音；
`rime-candidates status` 应显示 `horizontal = true`。
Chinese input: press `Super+Space`, choose **Chinese (Rime)** and type pinyin;
`rime-candidates status` should show `horizontal = true`.

## 当前限制 / Known limitations

- 使用 `gpu-drivers/` 的硬件加速时，部分 GTK4 / Electron / JetBrains 应用可能出现文字或控件花屏；当前定位在飞腾 FTG340 用户态驱动（UMD 1.3.1）。
  With `gpu-drivers/`, some GTK4 / Electron / JetBrains apps can show corrupted text or controls; the issue is currently located in the vendor FTG340 userspace driver (UMD 1.3.1).
- 不要全局设置未公开的 UMD/驱动参数。已测试 `ftg340 compression=0 fastClear=0`、`VIV_DISABLE_DEC400=1`、`VIV_GBM_ENABLE_ASYNC=0`：均不能解决，且可能造成 GPU hang 或 GNOME 会话无法正常使用。
  Do not set undocumented UMD/driver options globally: the options above did not help and can cause a GPU hang or a broken GNOME session.
- 如果不需要 3D 加速，改用 [`backlight/`](backlight/)（软件渲染）可避开该问题，代价是性能下降；否则需要等厂商修复 UMD。
  If 3D acceleration is not needed, use [`backlight/`](backlight/) (software rendering) instead; otherwise wait for a fixed vendor UMD.
- 语音输入在 GNOME Wayland 下只把文字复制到剪贴板，不会自动粘贴（X11 下会自动粘贴）；在目标窗口按 `Ctrl+V` 即可。
  On GNOME Wayland, voice dictation only copies the text to the clipboard instead of auto-pasting (it pastes automatically on X11); press `Ctrl+V` in the target window.

## 详细说明 / Details

- [docs/DETAILS.md](docs/DETAILS.md) — 故障原因、安装顺序、卸载、内核升级、已知问题、许可
  (root cause, install order, uninstall, kernel updates, known issues, licensing)
- [backlight/README.md](backlight/README.md)
- [brightness-keys/README.md](brightness-keys/README.md)
- [gpu-drivers/README.md](gpu-drivers/README.md)
- [chinese-input/README.md](chinese-input/README.md)
