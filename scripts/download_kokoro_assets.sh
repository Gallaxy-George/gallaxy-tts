#!/usr/bin/env bash
set -euo pipefail

ROOT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
RUNTIME_DIR="${KOKORO_RUNTIME_DIR:-$HOME/Library/Application Support/Gallaxy TTS/KokoroRuntime/MLX}"
VENV_DIR="$RUNTIME_DIR/venv"
MODEL_ID="mlx-community/Kokoro-82M-bf16"
MODEL_REVISION="a71e4d38b236d968966a2002c4c895dbd12b1c3c"
LOCK_FILE="$ROOT_DIR/config/kokoro-requirements.lock"
SMOKE_TEXT="$ROOT_DIR/build/kokoro-smoke.txt"
SMOKE_WAV="$ROOT_DIR/build/kokoro-smoke.wav"

python_is_supported() {
  "$1" - <<'PY' >/dev/null 2>&1
import sys
raise SystemExit(0 if (3, 11) <= sys.version_info < (3, 14) else 1)
PY
}

choose_python() {
  if [ -n "${PYTHON:-}" ]; then
    if python_is_supported "$PYTHON"; then
      printf '%s\n' "$PYTHON"
      return 0
    fi
    echo "PYTHON must point to Python 3.11–3.13 for Kokoro MLX." >&2
    return 1
  fi

  for candidate in \
    python3.11 \
    python3.12 \
    python3.13 \
    python3 \
    /opt/homebrew/bin/python3.13 \
    /opt/homebrew/bin/python3.12 \
    /opt/homebrew/bin/python3.11 \
    /usr/local/bin/python3.12 \
    /usr/local/bin/python3.11
  do
    if command -v "$candidate" >/dev/null 2>&1 && python_is_supported "$candidate"; then
      command -v "$candidate"
      return 0
    fi
  done

  echo "Kokoro MLX requires Python 3.11–3.13. Install Python 3.11 or set PYTHON=/path/to/python." >&2
  return 1
}

if [ "$(uname -m)" != "arm64" ]; then
  echo "Kokoro MLX local speech requires Apple Silicon."
  exit 1
fi

MACOS_MAJOR="$(sw_vers -productVersion | cut -d. -f1)"
if [ "$MACOS_MAJOR" -lt 14 ]; then
  echo "The current secure Kokoro runtime requires macOS 14 or newer."
  echo "Kokoro is the only active voice; playback requires the supported runtime."
  exit 1
fi


mkdir -p "$RUNTIME_DIR" "$ROOT_DIR/build"

if [ -x "$VENV_DIR/bin/python" ] && ! python_is_supported "$VENV_DIR/bin/python"; then
  echo "Existing runtime needs Python 3.11–3.13. Move $VENV_DIR aside and retry." >&2
  exit 1
fi

if [ ! -x "$VENV_DIR/bin/python" ]; then
  PYTHON_BIN="$(choose_python)"
  echo "Creating Kokoro Python runtime..."
  "$PYTHON_BIN" -m venv "$VENV_DIR"
fi

echo "Installing MLX Audio TTS runtime..."
"$VENV_DIR/bin/python" -m pip install --upgrade \
  "pip==26.1.2" \
  "setuptools==84.1.0" \
  "wheel==0.47.0"
"$VENV_DIR/bin/python" -m pip install \
  --upgrade \
  --require-hashes \
  --requirement "$LOCK_FILE"
# Install the English model explicitly so Misaki never needs to run a
# downloader on the first app launch.
"$VENV_DIR/bin/python" -m pip install --no-deps \
  "https://github.com/explosion/spacy-models/releases/download/en_core_web_sm-3.8.0/en_core_web_sm-3.8.0-py3-none-any.whl#sha256=1932429db727d4bff3deed6b34cfc05df17794f4a52eeb26cf8928f7c1a0fb85"
"$VENV_DIR/bin/python" -m pip check

printf "Gallaxy TTS Kokoro local voice is ready.\n" > "$SMOKE_TEXT"

echo "Prefetching and testing $MODEL_ID..."
"$VENV_DIR/bin/python" "$ROOT_DIR/Resources/kokoro_synth.py" \
  --text-file "$SMOKE_TEXT" \
  --output "$SMOKE_WAV" \
  --model "$MODEL_ID" \
  --model-revision "$MODEL_REVISION" \
  --voice "af_bella" \
  --lang-code "a" \
  --speed "1.0"

echo "Kokoro assets are ready in $RUNTIME_DIR."
echo "Smoke test audio: $SMOKE_WAV"
