# Building on older macOS versions

The widget has a macOS 13 deployment target. Speech requires Apple Silicon and macOS 14 or later. An Intel Mac or a Mac on Ventura can compile the interface but cannot run Kokoro. The app has no Apple speech fallback.

## Build just the interface

Install Apple Command Line Tools with `xcode-select --install`. Use the Swift toolchain from Xcode or Command Line Tools 15 or later. The retro glass controls use bundled styling and do not require the Tahoe SDK.

Run these commands from the repository root.

```sh
xcrun --find swiftc
xcrun --sdk macosx --show-sdk-version
./scripts/build_app.sh
open "build/Gallaxy TTS.app"
```

## Enable speech

On a supported Mac, quit the app, install Python 3.11 and run `./scripts/quickstart.sh`. See the [setup guide](../README.md#set-it-up-yourself) for details.
