#!/bin/zsh
set -euo pipefail

cd "$(dirname "$0")"
built="$PWD/build/Gallaxy TTS.app"
installed="$HOME/Applications/Gallaxy TTS.app"
service="app.gallaxy.tts.local - Speak Selection with Gallaxy TTS - speakSelection"

# A matching installation needs no copy, service refresh, Python check or build.
if [[ -x "$installed/Contents/MacOS/Gallaxy TTS" && -d "$built" ]] &&
   diff -qr "$built" "$installed" >/dev/null &&
   [[ -z "$(find Sources Resources scripts config Info.plist -type f ! -name '*.pyc' -newer "$built/Contents/MacOS/Gallaxy TTS" -print -quit)" ]]; then
  open "$installed"
  exit 0
fi

./scripts/quickstart.sh --prepare
mkdir -p "$HOME/Applications"
stage="$(mktemp -d "$HOME/Applications/Gallaxy TTS staging.XXXXXXXX")"
ditto "$built" "$stage/Gallaxy TTS.app"
codesign --verify --deep --strict "$stage/Gallaxy TTS.app"
if [[ -e "$installed" ]]; then
  backup="$(mktemp -d "$HOME/Applications/Gallaxy TTS backup.XXXXXXXX")"
  mv "$installed" "$backup/"
  echo "Previous copy saved in $backup"
fi
if ! mv "$stage/Gallaxy TTS.app" "$installed"; then
  [[ -z "${backup:-}" ]] || mv "$backup/Gallaxy TTS.app" "$installed"
  exit 1
fi
rmdir "$stage"

/System/Library/Frameworks/CoreServices.framework/Frameworks/LaunchServices.framework/Support/lsregister -f "$installed" || true
defaults write pbs NSServicesStatus -dict-add "$service" '{enabled_context_menu = 1; enabled_services_menu = 1;}' || true
/System/Library/CoreServices/pbs -flush || true
open "$installed"
echo "Installed in ~/Applications. Copy some text, then press Command-V in Gallaxy TTS."
