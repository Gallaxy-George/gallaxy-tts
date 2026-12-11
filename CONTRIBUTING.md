# Contributing

## Local setup

Follow the [agent prompt or manual setup](README.md). Run `./scripts/quickstart.sh` from the repository root for the voice, offline tests and app. For a build without launching, add `--prepare`. To work on the interface alone, use `./scripts/build_app.sh`.

Do not commit generated apps, downloaded model weights, local Python runtimes, backups, logs, or API keys. The `.gitignore` file is set up to keep those out of Git.

## Pull requests

Before opening a PR, run these checks. The last one opens an isolated widget and speaks a test sentence. The audit requires `uvx` and source validation requires `rg`.

```bash
scripts/validate_source.sh
scripts/audit_dependencies.sh
scripts/test_app.sh
scripts/test_captions.sh
scripts/test_launch.sh
```

If you changed packaging or releases, include a local package check.

```bash
scripts/package_release.sh
```
