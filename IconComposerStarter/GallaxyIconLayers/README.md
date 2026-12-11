# Gallaxy TTS icon layers

**Here to run the app?** Go to the [setup guide and agent prompt](../../README.md#give-this-to-your-coding-agent). From the repository root, run `./scripts/quickstart.sh`. The app already includes its icon. You can skip Icon Composer.

## Edit the icon

Open the [combined preview](combined-preview.svg) to see the intended result. In Icon Composer, import these SVGs as separate layers, from back to front.

| Layer | File |
| --- | --- |
| Background | [background.svg](background.svg) |
| Letter G | [g-mark.svg](g-mark.svg) |
| Red dot | [red-dot.svg](red-dot.svg) |

Keep the original 1024 × 1024 canvases aligned. Leave the combined preview out of the layer stack.

## Check an icon change

The [build script](../../scripts/build_app.sh) copies [GallaxyTTS.icns](../../Resources/GallaxyTTS.icns) into the app. Editing these SVGs alone leaves the built icon unchanged. To ship a new icon, export the finished artwork to that ICNS file, rebuild with `./scripts/build_app.sh`, then open `build/Gallaxy TTS.app` and check the Dock and menu-bar icons.
