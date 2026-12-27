# 中文输入法（Rime）+ 离线语音输入 / Chinese input (Rime) + offline voice

在长城 N80F3（飞腾 D3000M，arm64，Ubuntu 24.04）上安装 Rime 中文输入法
（IBus）、离线中文语音输入，并默认使用**横排候选词**。安装后可用
`rime-candidates` 在横排和竖排之间切换。

Optional Chinese input for the Great Wall N80F3 (Phytium D3000M, arm64) on
Ubuntu 24.04: Rime on IBus, offline Chinese voice dictation, and **horizontal
candidates** by default. The `rime-candidates` helper switches candidates
between horizontal and vertical.

This package is independent of [`../backlight`](../backlight/),
[`../brightness-keys`](../brightness-keys/) and
[`../gpu-drivers`](../gpu-drivers/); it can be installed on its own.

## 已验证环境 / Tested on

- Great Wall N80F3, Phytium D3000M (arm64)
- Ubuntu 24.04.5 LTS, GNOME 46
- IBus 1.5.29, ibus-rime 1.5.0, librime 1.10.0
- Kernel `6.6.0.6.6-d3000m-v13`
- X11 and Wayland sessions (voice auto-paste is X11-only; see below)

## 目录内容 / Contents

- `install.sh` — 安装脚本（Rime、语音输入、`rime-candidates`）
  Installer (Rime, voice dictation, `rime-candidates`).
- `rime-candidates` — 候选词横竖切换工具，安装到 `~/.local/bin/rime-candidates`
  Candidate-list orientation helper, installed to `~/.local/bin/rime-candidates`.
- `README.md` — 本文件 / this file.

## 为什么用 Rime / Why Rime

Rime 在 Ubuntu 24.04 的 arm64 仓库中，直接接入 GNOME 已在使用的 IBus，开源，
输入时不需要联网。搜狗/讯飞的 Linux 版本是闭源的，主要面向麒麟/UOS，并带有
自己的输入法守护进程和联网功能，不适合这套系统。

Rime is in the Ubuntu 24.04 arm64 archive and plugs directly into the IBus that
GNOME is already using. It is open source and needs no network while typing.
Sogou and iFly Linux packages are proprietary, primarily distributed for
Kylin/UOS, and rely on their own input daemon and online features.

## 安装 / Install

在桌面会话的终端中以**普通用户**运行（不要加 `sudo`，脚本会在安装软件包时
自行调用 `sudo`）：

Run from a terminal in your desktop session as your **normal user** (do not
prefix it with `sudo`; the script invokes `sudo` itself for packages):

```bash
cd chinese-input
./install.sh
```

安装过程需要联网一次（apt 软件包、PyPI 上的 sherpa-onnx、约 166 MB 的
SenseVoice 模型）。装好后输入和语音识别都在本地完成。

The installation needs network access once (apt packages, sherpa-onnx from PyPI,
and a ~166 MB SenseVoice model). After that, typing and speech recognition run
locally.

只安装其中一部分 / install only one part:

```bash
./install.sh --ime-only      # 只装中文输入法 / Chinese keyboard only
./install.sh --voice-only    # 只装语音输入 / voice dictation only
./install.sh --help
```

脚本会安装/配置：

- `ibus-rime`、`rime-data-luna-pinyin`、`librime-bin`，并添加 GNOME 输入源
  “Chinese (Rime)”。
- 离线语音输入：`sherpa-onnx`（放在 `~/.local/share/voice-input/venv`）和
  SenseVoice-Small int8 模型。
- `rime-candidates` 到 `~/.local/bin/`。
- GNOME 自定义快捷键 `Super+Alt+V`（语音输入）。

The script sets up `ibus-rime` with the Luna Pinyin simplified-Chinese schema,
adds the GNOME "Chinese (Rime)" input source, installs an offline
`sherpa-onnx` + SenseVoice Python environment under
`~/.local/share/voice-input/`, installs `rime-candidates` into `~/.local/bin/`,
and registers the GNOME voice shortcut `Super+Alt+V`.

需要保持 `rime-candidates` 和 `install.sh` 在同一个目录，安装脚本会把它复制到
`~/.local/bin`。Keep `rime-candidates` next to `install.sh`; the installer copies
it to `~/.local/bin`.

## 中文输入 / Chinese typing

- 按 `Super+Space`，选择 **Chinese (Rime)**。
- 第一次切换过去时 Rime 可能要构建词典，稍等几秒。
- 输入拼音后用 `Space` 或数字 `1`–`9` 选词。
- 默认方案是 `luna_pinyin_simp`（朙月拼音·简化字）。
- `Shift` 切换中文/英文；`F4` 或 ``Ctrl+` `` 切换 Rime 方案。
- 如果列表里没有 Rime：注销重新登录，或在
  Settings → Keyboard → Input Sources 中手动添加 Chinese → Rime。

Press `Super+Space` and pick **Chinese (Rime)**. The first switch may take a few
seconds while Rime builds its dictionary. Type pinyin and use `Space` / `1`–`9`
to select; `Shift` toggles English; `F4` (or ``Ctrl+` ``) opens the schema
switcher. If Rime is missing from the list, log out and back in, or add
Chinese → Rime under Settings → Keyboard → Input Sources.

## 候选词横排 / 竖排 / Horizontal vs vertical candidates

候选词方向由 **ibus-rime 自己的配置**决定，不是 GNOME/IBus 的全局候选词设置。
安装脚本默认写入横排。用 `rime-candidates` 切换：

The candidate orientation is an ibus-rime setting, not a global GNOME/IBus
preference. The installer sets it to horizontal. Use `rime-candidates` to
switch:

```bash
rime-candidates horizontal   # 横排 (style/horizontal: true)
rime-candidates vertical     # 竖排 (style/horizontal: false)
rime-candidates toggle       # 在横排/竖排之间切换
rime-candidates status       # 查看当前设置
rime-candidates apply        # 应用手动修改过的 ibus_rime.custom.yaml
```

相关文件：

- 用户配置：`~/.config/ibus/rime/ibus_rime.custom.yaml`
  （`style/horizontal: true` 为横排，`false` 为竖排）
- Rime 编译缓存：`~/.config/ibus/rime/build/ibus_rime.yaml`

ibus-rime 启动时读取的是编译后的 `build/ibus_rime.yaml`，所以只改
`ibus_rime.custom.yaml` 并重启 IBus 不会生效。`rime-candidates` 会同时更新
两个文件并重启 IBus；如果手动编辑了 `ibus_rime.custom.yaml`，运行
`rime-candidates apply` 让它生效。

Files involved:

- User patch: `~/.config/ibus/rime/ibus_rime.custom.yaml`
  (`style/horizontal: true` = horizontal, `false` = vertical).
- Compiled cache read by the engine: `~/.config/ibus/rime/build/ibus_rime.yaml`.

Editing `ibus_rime.custom.yaml` and restarting IBus alone is not enough, because
the engine reads the compiled cache. `rime-candidates` updates both files and
restarts IBus; after a manual edit run `rime-candidates apply`.

## 语音输入 / Voice dictation

- 按 `Super+Alt+V` 开始录音，再按一次结束并插入文本。
- 完全离线：SenseVoice-Small（int8，2024-07-17），默认识别普通话；
  也支持英语、粤语、日语、韩语。
- X11 下会自动粘贴到当前窗口；GNOME Wayland 下只复制到剪贴板，
  请在目标窗口按 `Ctrl+V`。
- 每次识别都会重新加载模型，通常约 2 秒完成（识别本身约 0.2 秒）。
- 日志：`~/.local/share/voice-input/voice.log`
- 识别记录：`~/.local/share/voice-input/transcript.log`
- 测试已有 WAV：

```bash
~/.local/share/voice-input/voice-dictate transcribe test.wav
```

Press `Super+Alt+V` to start recording and press it again to stop and insert
the transcript. SenseVoice-Small runs fully offline and defaults to Mandarin;
it also supports English, Cantonese, Japanese and Korean. On X11 the text is
pasted into the focused window; on GNOME Wayland it is only copied to the
clipboard, so press `Ctrl+V` in the target app. Each dictation loads the model
and typically takes about 2 seconds. Logs are in
`~/.local/share/voice-input/voice.log` and transcripts are kept in
`~/.local/share/voice-input/transcript.log`.

安装时可用的环境变量 / Install-time environment variables:

- `VOICE_SHORTCUT` — GNOME 快捷键，默认 `<Super><Alt>v`
- `VOICE_MODEL_URL` — 替换 SenseVoice 模型下载地址
- `VOICE_NO_PASTE=1` — X11 下只复制到剪贴板，不自动粘贴
- `VOICE_LANG` — 识别语言，默认 `zh`；设为 `auto` 自动判断

GNOME 快捷键不会继承终端里的环境变量；`VOICE_SHORTCUT` 和
`VOICE_MODEL_URL` 在安装时生效，运行时的选项请直接修改快捷键命令或
`voice-dictate` 脚本。GNOME shortcuts do not inherit environment variables
from your terminal; `VOICE_SHORTCUT` and `VOICE_MODEL_URL` are read at install
time.

## 卸载 / Uninstall

```bash
sudo apt remove ibus-rime librime-bin rime-data-luna-pinyin
rm -rf ~/.local/share/voice-input
rm -f ~/.local/bin/voice-dictate ~/.local/bin/rime-candidates
rm -rf ~/.config/ibus/rime          # Rime 配置和用户词库，确认不需要再删
```

然后在 GNOME Settings 中删除：

- Keyboard → Keyboard Shortcuts → Custom → “Voice dictation (Chinese)”
- Keyboard → Input Sources 中的 Chinese (Rime)

Also remove the custom “Voice dictation (Chinese)” shortcut and the Chinese
(Rime) input source in GNOME Settings. Remove `~/.config/ibus/rime` only if you
do not want to keep Rime settings or user dictionaries.

## 故障排查 / Troubleshooting

- **没有 Rime 输入源**：确认 `ibus list-engine | grep rime` 有输出；注销并重新
  登录，或在 Settings → Keyboard → Input Sources 添加。
- **候选词仍然是竖排**：运行 `rime-candidates status`，应显示
  `style/horizontal = true` 和 `horizontal = true`；若不是，运行
  `rime-candidates horizontal`。如果刚改完没有变化，切换一次输入法或重新登录。
- **语音没有文字**：查看 `~/.local/share/voice-input/voice.log`；确认麦克风可用
  （`arecord -l`），然后用 `voice-dictate transcribe` 测一个已知 WAV。
- **Wayland 没有自动粘贴**：这是 GNOME Wayland 的限制，文本已经在剪贴板里，
  在目标窗口按 `Ctrl+V`。

- **Rime missing from the input list**: check `ibus list-engine | grep rime`,
  log out and back in, or add Chinese → Rime in GNOME Settings.
- **Candidates still vertical**: `rime-candidates status` should show
  `style/horizontal = true` and `horizontal = true`; if not, run
  `rime-candidates horizontal`. Switch input methods once or log in again if
  the window does not repaint immediately.
- **No voice text**: check `~/.local/share/voice-input/voice.log`, verify the
  microphone with `arecord -l`, and test `voice-dictate transcribe` with a known
  WAV file.
- **No auto-paste on Wayland**: GNOME Wayland does not allow the automatic
  paste; the text is in the clipboard, press `Ctrl+V` in the target window.
