# Security

## API keys

Gallaxy TTS uses local Kokoro speech and needs no API key. The active app does not read or migrate credentials from older builds. Never include credentials in a setup prompt, commit or issue.

## Clipboard data

Clipboard access happens when you ask the app to play or paste text. The clip tray holds played clips in memory for the current session. See [Privacy](PRIVACY.md) for details.

## Reporting a vulnerability

Please do not open a public issue for a suspected vulnerability or exposed
credential. Use GitHub's **Security > Advisories > Report a vulnerability**
flow for this repository so the report and any fix can be coordinated
privately.

If private vulnerability reporting is unavailable, email
[support@gallaxyenterprises.com](mailto:support@gallaxyenterprises.com) with
`SECURITY` in the subject line. Do not include live credentials; revoke an
exposed credential with its provider immediately.

The current `main` branch is supported. Security fixes are released from the
latest version only.

## Before publishing

Run these checks before pushing a public release:

```bash
scripts/validate_source.sh
scripts/audit_public_release.sh
scripts/audit_dependencies.sh
```

If a real secret ever appears in Git history, revoke it at the provider first, then rewrite history before publishing.
