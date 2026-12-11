#!/usr/bin/env bash
set -euo pipefail
cd "$(dirname "$0")/.."

dir="$PWD/build/launch-validation"
app="$dir/Gallaxy Launch Test.app"
mkdir -p "$app/Contents/MacOS" "$app/Contents/Resources"
cp -R Resources/Fonts Resources/GallaxyTTS.icns Resources/kokoro_*.py "$app/Contents/Resources/"
cp Info.plist "$app/Contents/Info.plist"
plutil -replace CFBundleExecutable -string GallaxyLaunchTest "$app/Contents/Info.plist"
plutil -replace CFBundleIdentifier -string app.gallaxy.tts.launchtest "$app/Contents/Info.plist"
plutil -remove NSServices "$app/Contents/Info.plist"

sources=()
for source in Sources/GallaxyTTS/*.swift; do
  [[ "$source" == */main.swift ]] || sources+=("$source")
done
xcrun swiftc -O -target "$(uname -m)-apple-macos13.0" "${sources[@]}" \
  Tests/AppLaunchSmoke.swift -o "$app/Contents/MacOS/GallaxyLaunchTest"
codesign --force --sign - "$app"
rm -f "$dir/result.txt"
if [[ -n "${GALLAXY_KOKORO_PYTHON:-}" ]]; then
  open -n -W --env "GALLAXY_KOKORO_PYTHON=$GALLAXY_KOKORO_PYTHON" "$app" --args "$dir/result"
else
  open -n -W "$app" --args "$dir/result"
fi
cat "$dir/result.txt"
echo
grep -q '^PASS' "$dir/result.txt"
codesign --verify --deep --strict "$app"
