#!/usr/bin/env bash
set -euo pipefail

cd "$(dirname "$0")/.."
app="$PWD/build/Gallaxy TTS.app"
runtime="${KOKORO_RUNTIME_DIR:-$HOME/Library/Application Support/Gallaxy TTS/KokoroRuntime/MLX}"
python="$runtime/venv/bin/python"
mode="${1:---open}"
case "$mode" in
  --open|--prepare) ;;
  *) echo "Usage: $0 [--open|--prepare]" >&2; exit 2 ;;
esac

if ! xcrun --find swiftc >/dev/null 2>&1; then
  echo "Install Apple Command Line Tools with xcode-select --install and try again." >&2
  exit 1
fi
if [[ "$(uname -m)" != arm64 || "$(sw_vers -productVersion | cut -d. -f1)" -lt 14 ]]; then
  echo "Gallaxy TTS playback needs an Apple Silicon Mac running macOS 14 or later." >&2
  exit 1
fi
if pgrep -x "Gallaxy TTS" >/dev/null; then
  echo "Gallaxy TTS is already running. Quit it before rebuilding or updating its voice." >&2
  exit 1
fi

# Exercise the actual offline worker, including the English pipeline and captions.
# Reuse a healthy installation even if the original installer is no longer on PATH.
check_voice() {
  [[ -x "$python" ]] || return 1
  "$python" -B - <<'PYTHON' || return 1
from importlib.metadata import PackageNotFoundError, version
from pathlib import Path
import re

lock = Path("config/kokoro-requirements.lock").read_text()
try:
    for name, pin in re.findall(r"^([\w.-]+)==([^\s]+)", lock, re.MULTILINE):
        if version(name) != pin:
            raise SystemExit(1)
except PackageNotFoundError:
    raise SystemExit(1)
PYTHON
  "$python" -B Tests/smoke_kokoro.py
}

if ! check_voice; then
  echo "Setting up the local Kokoro voice. The first run downloads Python packages and model files."
  ./scripts/download_kokoro_assets.sh
  check_voice
fi
./scripts/build_app.sh
if [[ "$mode" == --open ]]; then
  if [[ -n "${KOKORO_RUNTIME_DIR:-}" ]]; then
    open --env "GALLAXY_KOKORO_PYTHON=$python" "$app"
  else
    open "$app"
  fi
  echo "In Gallaxy TTS, press Command-V to hear copied text."
fi
