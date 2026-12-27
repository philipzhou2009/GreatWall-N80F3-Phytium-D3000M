#!/usr/bin/env bash
#
# install.sh — Chinese input for GreatWall-N80F3-Phytium-D3000M
#
# Installs Simplified-Chinese typing (Rime on IBus), offline Chinese voice
# dictation (SenseVoice-Small via sherpa-onnx), and the rime-candidates helper.
# Candidate selection defaults to horizontal.
#
# Usage:
#   ./install.sh                 # Chinese keyboard + voice dictation
#   ./install.sh --ime-only      # keyboard only
#   ./install.sh --voice-only    # voice dictation only
#   ./install.sh --skip-apt      # assume apt packages are already installed
#   ./install.sh --help
#
# Run as your normal user; sudo is used for apt. Keep rime-candidates next to
# this script so it can be installed to ~/.local/bin.
#
# Why Rime: it is in the Ubuntu 24.04 archives for arm64/x86_64, open source,
# uses no network at runtime, and does not have to replace GNOME's input stack.
# Sogou and iFly Linux packages are commercial, primarily distributed for
# Kylin/UOS, and rely on their own input daemon; they are not a good fit here.
#
# After running:
#   * Press Super+Space (or use the top-right indicator) and pick "Chinese (Rime)".
#   * While typing, F4 (or Ctrl+`) lets you pick a Rime schema; the default is
#     luna_pinyin_simp (朙月拼音·简化字).
#   * Candidates are horizontal by default; switch with `rime-candidates
#     vertical` / `rime-candidates horizontal` (or `rime-candidates toggle`).
#   * Voice: press Super+Alt+V, speak Mandarin, press Super+Alt+V again.
#     The transcript is pasted into the focused window.

set -euo pipefail

log()  { printf '\n==> %s\n' "$*"; }
warn() { printf 'warning: %s\n' "$*" >&2; }
die()  { printf 'error: %s\n' "$*" >&2; exit 1; }

usage() {
  cat <<'EOF'
Usage: ./install.sh [options]

  (no option)   install Chinese keyboard (Rime on IBus), voice dictation and
                the horizontal/vertical candidate switcher
  --ime-only    install/configure the Chinese keyboard only
  --voice-only  install the offline voice dictation only
  --skip-apt    do not run apt (use when packages are already installed)
  -h, --help    show this help

Environment variables:
  VOICE_SHORTCUT     GNOME shortcut for voice dictation (default: <Super><Alt>v)
  VOICE_MODEL_URL    alternative download URL for the SenseVoice model tarball
  VOICE_LANG         language passed to SenseVoice (default: zh; "auto" detects)
  VOICE_NO_PASTE     set to 1 to copy the transcript without auto-pasting (X11)
EOF
}

DO_IME=1
DO_VOICE=1
SKIP_APT=0
while (($#)); do
  case "$1" in
    --ime-only)   DO_VOICE=0 ;;
    --voice-only) DO_IME=0 ;;
    --skip-apt)   SKIP_APT=1 ;;
    -h|--help)    usage; exit 0 ;;
    *)            usage >&2; die "Unknown option: $1" ;;
  esac
  shift
done
if (( ! DO_IME && ! DO_VOICE )); then
  die "Nothing to install (--ime-only and --voice-only used together)."
fi

if [[ ${EUID} -eq 0 ]]; then
  die "Run this as your normal desktop user (not root); it calls sudo when needed."
fi
[[ -n ${HOME:-} ]] || die "HOME is not set."
command -v apt-get >/dev/null 2>&1 || die "This script needs apt-get (Ubuntu/Debian)."
command -v python3 >/dev/null 2>&1 || die "python3 is required."

if [[ -r /etc/os-release ]]; then
  # shellcheck disable=SC1091
  . /etc/os-release
  case "${ID:-unknown}" in
    ubuntu|linuxmint|pop|debian) ;;
    *) warn "Developed for Ubuntu 24.04 GNOME; continuing on ${PRETTY_NAME:-unknown} anyway." ;;
  esac
fi

# ---------------------------------------------------------------- paths ----
DATA="${XDG_DATA_HOME:-$HOME/.local/share}/voice-input"
VENV_DIR="$DATA/venv"
MODEL_NAME="sherpa-onnx-sense-voice-zh-en-ja-ko-yue-int8-2024-07-17"
MODEL_DIR="$DATA/models/$MODEL_NAME"
MODEL_URL="${VOICE_MODEL_URL:-https://github.com/k2-fsa/sherpa-onnx/releases/download/asr-models/${MODEL_NAME}.tar.bz2}"
TRANSCRIBE="$DATA/transcribe.py"
VOICE_SCRIPT="$DATA/voice-dictate"
RIME_DIR="${XDG_CONFIG_HOME:-$HOME/.config}/ibus/rime"
SHORTCUT_BINDING="${VOICE_SHORTCUT:-<Super><Alt>v}"
HERE="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd)"
HELPER_SRC="$HERE/rime-candidates"
RIME_CANDIDATES="$HOME/.local/bin/rime-candidates"
WAYLAND=0
if [[ ${XDG_SESSION_TYPE:-} == wayland || -n ${WAYLAND_DISPLAY:-} ]]; then
  WAYLAND=1
fi

# ------------------------------------------------------------- packages ----
pkgs=(python3-gi)
if ((DO_IME)); then
  pkgs+=(ibus-rime rime-data-luna-pinyin librime-bin)
  if ! fc-list :lang=zh 2>/dev/null | grep -q .; then
    pkgs+=(fonts-noto-cjk)
  fi
fi
if ((DO_VOICE)); then
  pkgs+=(python3-venv xdotool xclip libnotify-bin alsa-utils)
  ((WAYLAND)) && pkgs+=(wl-clipboard)
fi

if ((!SKIP_APT)); then
  command -v sudo >/dev/null 2>&1 || die "sudo is required to install packages."
  log "Installing packages: ${pkgs[*]}"
  sudo -v || die "sudo authentication failed."
  sudo apt-get update -qq
  sudo env DEBIAN_FRONTEND=noninteractive apt-get install -y --no-install-recommends "${pkgs[@]}"
else
  log "Skipping apt package installation (--skip-apt)."
fi

# ------------------------------------------------------------- keyboard ----
install_ime() {
  log "Configuring Rime for IBus"
  if [[ ! -f /usr/share/ibus/component/rime.xml ]]; then
    die "ibus-rime is not installed (component file missing)."
  fi

  if [[ ! -f $HELPER_SRC ]]; then
    warn "rime-candidates not found next to install.sh; the candidate-list switcher will not be installed."
  else
    mkdir -p "$HOME/.local/bin"
    if install -m 0755 "$HELPER_SRC" "$RIME_CANDIDATES"; then
      log "Installed $RIME_CANDIDATES"
    else
      warn "Could not install $RIME_CANDIDATES."
    fi
  fi

  mkdir -p "$RIME_DIR"
  local cfg="$RIME_DIR/default.custom.yaml"
  if [[ -f $cfg ]] && grep -q 'luna_pinyin_simp' "$cfg"; then
    log "Rime already selects luna_pinyin_simp."
  else
    if [[ -f $cfg ]]; then
      local bak="$cfg.bak.$(date +%Y%m%d-%H%M%S)"
      cp -a "$cfg" "$bak"
      warn "Backed up your existing Rime config to $bak"
    fi
    cat > "$cfg" <<'YAML'
# Written by chinese-input/install.sh (GreatWall-N80F3-Phytium-D3000M)
# 朙月拼音·简化字 = Luna Pinyin, Simplified Chinese
patch:
  schema_list:
    - schema: luna_pinyin_simp
  menu/page_size: 9
YAML
  fi

  local candidates="$RIME_DIR/ibus_rime.custom.yaml"
  if [[ ! -f $candidates ]]; then
    cat > "$candidates" <<'YAML'
# ibus-rime 界面设置
# 候选词方向：true = 横排，false = 竖排
# 推荐用 rime-candidates 命令切换。
patch:
  style/horizontal: true
YAML
    log "Candidate list set to horizontal by default."
  elif grep -qE '^[[:space:]]*style/horizontal:' "$candidates"; then
    log "Keeping the existing candidate orientation in ibus_rime.custom.yaml."
  elif [[ -x $RIME_CANDIDATES ]]; then
    "$RIME_CANDIDATES" horizontal >/dev/null 2>&1 ||
      warn "Could not add style/horizontal to ibus_rime.custom.yaml."
  else
    warn "Existing ibus_rime.custom.yaml has no style/horizontal; add it manually."
  fi

  if command -v rime_deployer >/dev/null 2>&1; then
    log "Pre-building Rime dictionaries (can take up to a minute)…"
    if ! ( cd "$RIME_DIR" && rime_deployer --build "$RIME_DIR" /usr/share/rime-data ) >/dev/null 2>&1; then
      warn "Rime pre-build failed; Rime will build on first use instead."
    fi
    ( cd "$RIME_DIR" && rime_deployer --set-active-schema luna_pinyin_simp ) >/dev/null 2>&1 || true
  fi

  if pgrep -x ibus-daemon >/dev/null 2>&1; then
    log "Restarting IBus so it picks up the Rime engine…"
    timeout 10 ibus write-cache >/dev/null 2>&1 || true
    timeout 20 ibus restart >/dev/null 2>&1 || warn "Could not restart IBus automatically."
    sleep 1
  fi

  if command -v gsettings >/dev/null 2>&1 && python3 -c 'import gi' >/dev/null 2>&1; then
    python3 - <<'PY' || warn "Could not update GNOME input sources automatically."
from gi.repository import Gio, GLib

settings = Gio.Settings.new("org.gnome.desktop.input-sources")
sources = [tuple(item) for item in settings.get_value("sources").unpack()]
if ("ibus", "rime") not in sources:
    sources.append(("ibus", "rime"))
    settings.set_value("sources", GLib.Variant("a(ss)", sources))
    print("Added GNOME input source: Chinese (Rime)")
else:
    print("GNOME input source already present: Chinese (Rime)")
PY
  else
    warn "Add the input source manually: Settings → Keyboard → Input Sources → + → Chinese → Rime."
  fi

  # If Rime has already run, sync the user's orientation into the compiled
  # ibus_rime.yaml that the engine actually loads on startup.
  if [[ -x $RIME_CANDIDATES && -f $RIME_DIR/build/ibus_rime.yaml ]]; then
    "$RIME_CANDIDATES" apply >/dev/null 2>&1 ||
      warn "Could not apply the candidate orientation to Rime's compiled config."
  fi

  if ibus list-engine 2>/dev/null | grep -qE '^[[:space:]]*rime[[:space:]]'; then
    log "Rime is available in IBus."
  else
    warn "IBus does not list Rime yet; log out and back in, then choose Chinese (Rime)."
  fi
}

# ---------------------------------------------------------------- voice ----
write_voice_files() {
  mkdir -p "$DATA"
  cat > "$TRANSCRIBE" <<'PYEOF'
#!/usr/bin/env python3
"""Transcribe a 16 kHz mono, 16-bit WAV file with SenseVoice-Small.

Usage: python3 transcribe.py FILE.wav
Prints the recognized text on stdout. Set VOICE_LANG=auto to auto-detect the
language, or VOICE_LANG=en/yue/ja/ko to force one. VOICE_THREADS sets threads.
"""
import array
import os
import sys
import wave

BASE = os.path.dirname(os.path.abspath(__file__))
MODEL_DIR = os.environ.get(
    "VOICE_MODEL_DIR",
    os.path.join(
        BASE,
        "models",
        "sherpa-onnx-sense-voice-zh-en-ja-ko-yue-int8-2024-07-17",
    ),
)


def main() -> int:
    if len(sys.argv) != 2:
        print("usage: transcribe.py FILE.wav", file=sys.stderr)
        return 2
    try:
        sys.stdout.reconfigure(encoding="utf-8")
    except AttributeError:
        pass

    with wave.open(sys.argv[1], "rb") as wav:
        if wav.getnchannels() != 1 or wav.getsampwidth() != 2:
            print("expected mono 16-bit WAV", file=sys.stderr)
            return 2
        if wav.getframerate() != 16000:
            print(
                f"expected 16 kHz WAV, got {wav.getframerate()} Hz",
                file=sys.stderr,
            )
            return 2
        frames = wav.readframes(wav.getnframes())
    if not frames:
        return 0

    import sherpa_onnx

    lang = os.environ.get("VOICE_LANG", "zh").strip()
    if lang.lower() == "auto":
        lang = ""
    threads = min(max(int(os.environ.get("VOICE_THREADS", "4")), 1), 8)

    recognizer = sherpa_onnx.OfflineRecognizer.from_sense_voice(
        model=os.path.join(MODEL_DIR, "model.int8.onnx"),
        tokens=os.path.join(MODEL_DIR, "tokens.txt"),
        num_threads=threads,
        use_itn=True,
        language=lang,
        debug=False,
    )

    samples = array.array("h")
    samples.frombytes(frames)
    if sys.byteorder == "big":
        samples.byteswap()
    stream = recognizer.create_stream()
    stream.accept_waveform(16000, [sample / 32768.0 for sample in samples])
    recognizer.decode_stream(stream)
    sys.stdout.write(stream.result.text.strip())
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
PYEOF
  chmod 755 "$TRANSCRIBE"

  cat > "$VOICE_SCRIPT" <<'SHEOF'
#!/usr/bin/env bash
# Offline voice dictation for GNOME/X11 (SenseVoice-Small via sherpa-onnx).
#
#   voice-dictate                    toggle: start recording / stop and insert
#   voice-dictate transcribe F.wav   print the transcription of F.wav
#
# Set VOICE_NO_PASTE=1 to copy the text to the clipboard without pasting it.
set -u

SELF="$(readlink -f "${BASH_SOURCE[0]}" 2>/dev/null || printf '%s' "${BASH_SOURCE[0]}")"
DATA="$(cd "$(dirname "$SELF")" && pwd)"
PY="$DATA/venv/bin/python"
TRANSCRIBE="$DATA/transcribe.py"
LOG="$DATA/voice.log"
STATE_DIR="${XDG_RUNTIME_DIR:-/tmp}/voice-dictate-$(id -u)"
PIDFILE="$STATE_DIR/rec.pid"
WAV="$STATE_DIR/recording.wav"
LOCK="$STATE_DIR/lock"
mkdir -p "$STATE_DIR" 2>/dev/null || true
chmod 700 "$STATE_DIR" 2>/dev/null || true
export PATH="${PATH:-/usr/bin:/bin}:/usr/local/bin:/usr/bin:/bin"

notify() {
  if command -v notify-send >/dev/null 2>&1; then
    notify-send -a "Voice Input" "$@" >/dev/null 2>&1 || true
  fi
}

recording_pid() {
  local pid=""
  [ -f "$PIDFILE" ] && pid="$(cat "$PIDFILE" 2>/dev/null || true)"
  if [ -n "$pid" ] && kill -0 "$pid" 2>/dev/null; then
    printf '%s' "$pid"
  fi
}

start_recording() {
  if [ ! -x "$PY" ]; then
    notify -i dialog-error "Voice Input" "Voice input is not installed correctly."
    return 1
  fi
  if ! command -v arecord >/dev/null 2>&1; then
    notify -i dialog-error "Voice Input" "arecord not found (install alsa-utils)."
    return 1
  fi
  rm -f "$WAV"
  : > "$LOG"
  # Close the flock fd for the recorder: otherwise the long-lived arecord
  # process inherits it and every later hotkey press is ignored.
  # A non-interactive shell starts background jobs with SIGINT ignored, so reset
  # the signal first; otherwise "kill -INT" would not stop arecord cleanly.
  env --default-signal=INT,QUIT arecord -q -f S16_LE -r 16000 -c 1 -t wav "$WAV" 9>&- >>"$LOG" 2>&1 &
  local pid=$!
  printf '%s\n' "$pid" > "$PIDFILE"
  sleep 0.3
  if ! kill -0 "$pid" 2>/dev/null; then
    rm -f "$PIDFILE"
    notify -i dialog-error "Voice Input" "Could not open the microphone. Check your audio input device."
    return 1
  fi
  notify -i audio-input-microphone "Listening…" "Press Super+Alt+V again to stop"
}

stop_recording() {
  local pid took=0
  pid="$(recording_pid)"
  if [ -n "$pid" ]; then
    kill -INT "$pid" 2>/dev/null || true
    while kill -0 "$pid" 2>/dev/null && [ "$took" -lt 40 ]; do
      sleep 0.05
      took=$((took + 1))
    done
    if kill -0 "$pid" 2>/dev/null; then
      kill -TERM "$pid" 2>/dev/null || true
    fi
  fi
  rm -f "$PIDFILE"
}

insert_text() {
  local text="$1" preview
  preview="$text"
  if [ "${#preview}" -gt 80 ]; then
    preview="${preview:0:80}…"
  fi
  if [ -n "${WAYLAND_DISPLAY:-}" ] && command -v wl-copy >/dev/null 2>&1; then
    printf '%s' "$text" | wl-copy >>"$LOG" 2>&1 || true
    notify -i audio-input-microphone "Copied to clipboard" "Press Ctrl+V to paste: $preview"
    return
  fi
  if command -v xclip >/dev/null 2>&1; then
    printf '%s' "$text" | xclip -selection clipboard >>"$LOG" 2>&1 || true
  fi
  if [ "${VOICE_NO_PASTE:-0}" != "1" ] && [ -z "${WAYLAND_DISPLAY:-}" ] && command -v xdotool >/dev/null 2>&1; then
    sleep 0.3
    if xdotool key --clearmodifiers ctrl+v >>"$LOG" 2>&1; then
      notify -i audio-input-microphone "Inserted voice text" "$preview"
    else
      notify -i dialog-error "Could not paste" "The text is in the clipboard — press Ctrl+V."
    fi
  else
    notify -i audio-input-microphone "Copied to clipboard" "Press Ctrl+V to paste: $preview"
  fi
}

transcribe_and_insert() {
  local text="" rc=0
  if [ ! -s "$WAV" ]; then
    notify -i dialog-error "Voice Input" "No audio was recorded."
    return 1
  fi
  notify -i audio-input-microphone "Transcribing…"
  text="$("$PY" "$TRANSCRIBE" "$WAV" 2>>"$LOG")" || rc=$?
  if [ "$rc" -ne 0 ]; then
    notify -i dialog-error "Voice Input" "Transcription failed — see $LOG"
    return 1
  fi
  text="$(printf '%s' "$text" | sed -e 's/^[[:space:]]*//' -e 's/[[:space:]]*$//')"
  if [ -z "$text" ]; then
    notify -i dialog-error "Voice Input" "No speech was recognized."
    return 1
  fi
  printf '%s\n' "$text" >> "$DATA/transcript.log"
  insert_text "$text"
}

case "${1:-toggle}" in
  toggle)
    if command -v flock >/dev/null 2>&1; then
      exec 9>"$LOCK" || exit 0
      flock -n 9 || exit 0
    fi
    if [ -n "$(recording_pid)" ]; then
      stop_recording
      transcribe_and_insert
    else
      start_recording
    fi
    ;;
  transcribe)
    if [ $# -lt 2 ]; then
      echo "usage: voice-dictate transcribe FILE.wav" >&2
      exit 2
    fi
    "$PY" "$TRANSCRIBE" "$2"
    ;;
  *)
    echo "usage: voice-dictate [toggle|transcribe FILE.wav]" >&2
    exit 2
    ;;
esac
SHEOF
  chmod 755 "$VOICE_SCRIPT"

  mkdir -p "$HOME/.local/bin"
  if [[ -e $HOME/.local/bin/voice-dictate && ! -L $HOME/.local/bin/voice-dictate ]]; then
    warn "$HOME/.local/bin/voice-dictate exists and is not a symlink; leaving it alone."
  else
    ln -sfn "$VOICE_SCRIPT" "$HOME/.local/bin/voice-dictate"
  fi
}

register_shortcut() {
  if [[ ${XDG_CURRENT_DESKTOP:-} != *GNOME* ]]; then
    warn "Not a GNOME session. Add a shortcut manually to run: $VOICE_SCRIPT"
    return 0
  fi
  if ! command -v gsettings >/dev/null 2>&1 || ! python3 -c 'import gi' >/dev/null 2>&1; then
    warn "gsettings/python3-gi unavailable. Add a shortcut manually to run: $VOICE_SCRIPT"
    return 0
  fi
  if python3 - "$VOICE_SCRIPT" "$SHORTCUT_BINDING" <<'PY'
import sys

from gi.repository import Gio, GLib

command, binding = sys.argv[1], sys.argv[2]
schema = "org.gnome.settings-daemon.plugins.media-keys"
key_schema = "org.gnome.settings-daemon.plugins.media-keys.custom-keybinding"
base = "/org/gnome/settings-daemon/plugins/media-keys/custom-keybindings/"

settings = Gio.Settings.new(schema)
paths = [str(path) for path in settings.get_value("custom-keybindings").unpack()]
target = None
for path in paths:
    entry = Gio.Settings.new_with_path(key_schema, path)
    if entry.get_string("command") == command:
        target = path
        break

if target is None:
    index = 0
    while f"{base}custom{index}/" in paths:
        index += 1
    target = f"{base}custom{index}/"
    paths.append(target)
    settings.set_value("custom-keybindings", GLib.Variant("as", paths))

entry = Gio.Settings.new_with_path(key_schema, target)
entry.set_string("name", "Voice dictation (Chinese)")
entry.set_string("binding", binding)
entry.set_string("command", command)
print(target)
PY
  then
    log "Voice shortcut set to $SHORTCUT_BINDING"
    log "  (GNOME Settings → Keyboard → Keyboard Shortcuts → Custom if you want to change it.)"
  else
    warn "Could not register the voice shortcut; run $VOICE_SCRIPT manually or add it in Settings."
  fi
}

install_voice() {
  log "Installing offline voice dictation"
  if [[ ! -x $VENV_DIR/bin/python ]]; then
    log "Creating Python virtualenv in $VENV_DIR"
    python3 -m venv "$VENV_DIR" || die "Could not create the virtualenv. Install python3-venv and retry."
  fi

  log "Installing sherpa-onnx (speech recognition engine)…"
  if ! "$VENV_DIR/bin/python" -m pip install -q --disable-pip-version-check "sherpa-onnx==2.0.4"; then
    warn "Default PyPI failed; retrying with the Tsinghua PyPI mirror."
    "$VENV_DIR/bin/python" -m pip install -q --disable-pip-version-check \
      -i https://pypi.tuna.tsinghua.edu.cn/simple "sherpa-onnx==2.0.4" \
      || die "Could not install sherpa-onnx (check your network)."
  fi

  if [[ ! -f $MODEL_DIR/model.int8.onnx || ! -f $MODEL_DIR/tokens.txt ]]; then
    log "Downloading the SenseVoice model (~166 MB, once)…"
    mkdir -p "$DATA/models"
    python3 - "$MODEL_URL" "$MODEL_NAME" "$DATA/models" <<'PY'
import os
import shutil
import sys
import tarfile
import tempfile
import time
import urllib.request

url, name, root = sys.argv[1:4]
dest = os.path.join(root, name)
tmp = tempfile.mkdtemp(prefix="voice-model-", dir=root)
tarball = os.path.join(tmp, name + ".tar.bz2")
last = -1


def progress(blocks, block_size, total):
    global last
    if total <= 0:
        return
    pct = int(blocks * block_size * 100 / total)
    if pct >= last + 5:
        last = pct
        print(f"  downloading… {pct}%", file=sys.stderr, flush=True)


try:
    for attempt in range(1, 4):
        try:
            urllib.request.urlretrieve(url, tarball, progress)
            break
        except Exception as exc:  # noqa: BLE001
            print(f"download attempt {attempt} failed: {exc}", file=sys.stderr)
            if attempt == 3:
                print("Check your network, or set VOICE_MODEL_URL to a mirror.", file=sys.stderr)
                raise SystemExit(1)
            time.sleep(2)

    print("  extracting…", file=sys.stderr, flush=True)
    with tarfile.open(tarball, "r:bz2") as archive:
        try:
            archive.extractall(tmp, filter="data")
        except TypeError:  # Python < 3.12
            archive.extractall(tmp)
    src = os.path.join(tmp, name)
    if not os.path.isdir(src):
        raise SystemExit("unexpected archive layout: model directory not found")
    if os.path.isdir(dest):
        shutil.rmtree(dest)
    shutil.move(src, dest)
finally:
    shutil.rmtree(tmp, ignore_errors=True)
PY
    [[ -f $MODEL_DIR/model.int8.onnx ]] || die "Model setup failed."
  else
    log "SenseVoice model already present."
  fi

  write_voice_files
  register_shortcut
}

# ---------------------------------------------------------------- main -----
if ((DO_IME)); then
  install_ime
fi
if ((DO_VOICE)); then
  install_voice
fi

log "Done."
if ((DO_IME)); then
  cat <<EOF
Chinese typing:
  * Press Super+Space (top-right indicator) and choose "Chinese (Rime)".
  * First use may take a few seconds while Rime finishes building its dictionary.
  * Type pinyin, then Space/1-9 to select candidates. F4 (or Ctrl+\`) switches schema.
    Shift toggles Chinese/English. Default schema: 朙月拼音·简化字 (luna_pinyin_simp).
  * Candidates are horizontal by default. Switch with:
      rime-candidates vertical     # 竖排
      rime-candidates horizontal   # 横排
      rime-candidates status       # show the current setting
EOF
fi
if ((DO_VOICE)); then
  cat <<EOF
Voice dictation (offline, SenseVoice-Small):
  * Press ${SHORTCUT_BINDING} to start, speak, press it again to stop and insert.
  * Logs: $DATA/voice.log    Test: $DATA/voice-dictate transcribe FILE.wav
EOF
  cat <<'EOF'
  * On GNOME Wayland the text is copied to the clipboard instead of auto-pasted;
    press Ctrl+V in the target app.
EOF
fi
cat <<EOF
Uninstall:
  sudo apt remove ibus-rime librime-bin rime-data-luna-pinyin
  rm -rf "$DATA" "$HOME/.local/bin/voice-dictate" "$HOME/.local/bin/rime-candidates"
  rm -f "$RIME_DIR/ibus_rime.custom.yaml"
  (remove the custom "Voice dictation (Chinese)" shortcut in GNOME Settings)
EOF
