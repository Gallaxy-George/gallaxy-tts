# Gallaxy TTS

Read text aloud on your Mac with a local English voice and live captions. Select text in another app and press **Option + Space**, or copy it and press **Command + V** in Gallaxy TTS. No account or API key is needed.

## Give this to your coding agent

> Set up Gallaxy TTS from https://github.com/Gallaxy-George/gallaxy-tts on this Mac. Use the existing checkout if there is one. Otherwise clone the repo. From its root, check the requirements below and run `./scripts/quickstart.sh`. Verify that the offline voice tests pass and the widget opens. Tell me where the app is and how to hear my first sentence. Leave existing apps, permissions and clipboard contents alone. If setup fails, report the first failing command and the fix.

## Set it up yourself

You need an **Apple Silicon Mac with macOS 14 or later**, Apple Command Line Tools and **Python 3.11** (recommended). The installer also accepts 3.12 and 3.13. The first setup needs internet access for the speech packages and model.

1. Run `xcrun --find swiftc` and `python3.11 --version` in Terminal. If Swift is missing, run `xcode-select --install` and finish the installer. For Python, use [Python for macOS](https://www.python.org/downloads/macos/) or `brew install python@3.11` if you use Homebrew.
2. Get the source. Skip this step if you already have the repository open in Terminal.

   ```sh
   git clone https://github.com/Gallaxy-George/gallaxy-tts.git
   cd gallaxy-tts
   ```

3. Run one command from the repository root.

   ```sh
   ./scripts/quickstart.sh
   ```

The script checks for a working local voice, installs it if needed, generates five short offline samples, checks their captions, builds the signed app and opens **build/Gallaxy TTS.app**. Look for `PASS` in Terminal. The samples are silent during setup.

**Hear your first sentence.** Copy “Gallaxy is ready to read.” Click the widget and press **Command + V**. You should hear the sentence and see its words on the display. You can request speech while the widget says **WARMING UP**.

**Next time**, open the app directly. You only need to run setup again to repair the voice or build updated source.

```sh
open "build/Gallaxy TTS.app"
```

Prefer an installed copy? Quit Gallaxy TTS and double-click [start.command](start.command) in Finder. It installs to `~/Applications/Gallaxy TTS.app`, backs up a previous copy before replacing it, enables the macOS Service and opens the app. Keep using the same copy so macOS can recognize its permissions.

## Use the widget

![Gallaxy TTS with the local voice drawer on the left, playback controls in the center and Hotkey settings on the right](docs/widget.png)

| What you want | What to do |
| --- | --- |
| Read a selection | Highlight text in another app and press **Option + Space**. Press again to stop. The first selection request may ask for Accessibility access. |
| Read copied text | Use **Edit → Paste and Speak** in Gallaxy TTS. **Play** also reads the clipboard, then tries the previous app’s selection if no text is available. |
| Read without Accessibility | Use **Command + V**, or select text and choose **Services → Speak Selection with Gallaxy TTS** in the source app. |
| Pause, resume or stop | Click **Pause** and then **Play** to resume, or **Stop** to end playback. The menu-bar icon also has **Stop Speaking**. |
| Change speed | Drag the slider between 0.75× and 1.60×. The captions follow playback. |
| Move, resize or pin | Drag the display, drag an edge or corner, or click the pin to keep the widget on top. |
| Replay or change the shortcut | Click the right arrow for **Clips** or **Hotkey**. Click the shortcut field, press a new combination and click **Save**. |
| Find the widget again | Click its Dock icon or choose **Show Widget** from the menu-bar icon. |

## If something goes wrong

- **Already running** — Quit Gallaxy TTS with **Command + Q** before rebuilding. Setup will leave a running app alone.
- **Python missing** — Use `PYTHON=/path/to/python3.11 ./scripts/quickstart.sh` to select an interpreter. The lock file requires Python 3.11 or later.
- **Kokoro unavailable** — Quit the app, connect to the internet and rerun `./scripts/quickstart.sh`. For a detailed installation log, run `./scripts/download_kokoro_assets.sh`. The app uses Kokoro only.
- **Shortcut does nothing** — Check **System Settings → Privacy & Security → Accessibility** for the copy you launched. Some apps do not expose their selection. Try copying the text and pressing **Command + V** in the widget, or choose another shortcut.
- **Service missing** — Run `start.command` and reopen the app you’re selecting text in.

## Local speech and privacy

Kokoro 82M runs through MLX Audio with the Bella voice. The app warms the voice from cached assets in the background. It does not monitor the clipboard or record audio. Played clips stay in memory for this session. Captions use the model’s predicted token timings and the audio playback clock. See [Privacy](PRIVACY.md) for temporary files and [Security](SECURITY.md) for private reports.

## For contributors and agents

The build uses Swift, AppKit and SwiftUI. Run the shell scripts from the repo root. No Xcode project or Swift package is needed.

| Command | Result |
| --- | --- |
| `./scripts/quickstart.sh --prepare` | Set up and verify the voice, then build without opening the app. |
| `./scripts/build_app.sh` | Compile and sign just the app. Playback still requires the voice setup. |
| `./scripts/validate_source.sh` | Check source and scripts. Requires ripgrep (`rg`). |
| `./scripts/test_app.sh` | Check startup state, permissions, selection and playback routing with a fake engine. |
| `./scripts/test_captions.sh` | Check playback, captions and punctuation. |
| `./scripts/test_launch.sh` | Open a separate test widget, exercise both drawers and pin, **play a short sentence aloud**, and check captions. Requires a graphical Mac session and the installed voice. |

The default voice runtime is in `~/Library/Application Support/Gallaxy TTS/KokoroRuntime/MLX/venv`. For an isolated environment, use `KOKORO_RUNTIME_DIR="$PWD/build/voice" ./scripts/quickstart.sh`. To reopen that build with the same environment, use `open --env "GALLAXY_KOKORO_PYTHON=$PWD/build/voice/venv/bin/python" "build/Gallaxy TTS.app"`.

The [package lock](config/kokoro-requirements.lock) pins Python dependencies with hashes. The [installer](scripts/download_kokoro_assets.sh) pins the English language pack and Kokoro snapshot. [Runtime compatibility](Resources/kokoro_runtime.py) includes a process-local workaround for [MLX Audio issue 803](https://github.com/Blaizzy/mlx-audio/issues/803). Keep generated apps, model weights, runtimes and credentials out of Git.

See [Contributing](CONTRIBUTING.md), [build compatibility](docs/BUILDING_ON_OLDER_MACOS.md), the [release guide](docs/RELEASE.md) and [icon layers](IconComposerStarter/GallaxyIconLayers/README.md).

Gallaxy TTS is a Gallaxy Enterprises project under the [MIT License](LICENSE). Bundled fonts retain their [SIL Open Font License](Resources/Fonts/OFL-1.1.txt). See [third-party notices](THIRD_PARTY_NOTICES.md). For help, contact [support@gallaxyenterprises.com](mailto:support@gallaxyenterprises.com).
