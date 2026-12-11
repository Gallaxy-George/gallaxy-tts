# Privacy

Gallaxy TTS does not include analytics, advertising, crash-reporting SDKs, or
other built-in telemetry.

## Text and speech providers

Kokoro is the only active speech provider. Text is synthesized locally on the
user's Mac. The app ignores legacy cloud-provider preferences and does not read
cloud credentials or send narration text to a cloud speech service.

## Clipboard and selected text

The app reads the clipboard when you request Play, Paste and Speak, or Speak Clipboard. There is no launch preview or background clipboard polling. The clip tray holds up to eight played clips in memory, up to 16,000 characters each. Closing the drawer preserves the tray. Quitting clears it.

Startup does not request Accessibility permission. Reading selected text through
the selection shortcut requires macOS Accessibility permission. The app uses
that permission when the user asks it to read the current selection. Its global
shortcut is registered with macOS as one specific key combination; the app does
not install a general system-wide keyboard event monitor.

## Credentials and temporary files

Credentials saved by older versions remain untouched in macOS Keychain; this
Kokoro-only version does not load, migrate, or delete them.

The persistent worker receives text through a local pipe. It creates temporary audio and caption files. Captions are deleted when read or discarded. Audio is removed after playback, cancellation or failure. The older one-shot helper also creates a temporary text file and removes it after synthesis.

## Network access

Setup downloads the Python packages, English language pack and model assets. The persistent worker uses cached assets offline, including during background warmup. The one-shot helper used by setup can fetch missing assets. No narration text is sent to a Gallaxy TTS server.

## Questions and security reports

See [SECURITY.md](SECURITY.md) for the private vulnerability-reporting process,
or contact [support@gallaxyenterprises.com](mailto:support@gallaxyenterprises.com).
