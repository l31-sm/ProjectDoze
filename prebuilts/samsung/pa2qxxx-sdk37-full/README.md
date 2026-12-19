# Custom `pa2qxxx-sdk37-full` Prebuilts (One UI 9.0 / Android 17 - SDK 37)

> **Notice:** This directory is **not** part of the original upstream UN1CA repository.

## Origin & Purpose
These prebuilt binaries, APKs, permissions, and audio assets were manually extracted from an official **Samsung Galaxy S25+ (`SM-S936B` / `S936BXXSDDZJ1`) One UI 9.0 (Android 17 / SDK 37)** firmware dump.

- `prebuilts/samsung/pa2qxxx` is kept untouched for legacy SDK 36 consumers and `unica/mods/wallpaper`.
- `prebuilts/samsung/pa2qxxx-sdk37-full` is separated from `pa2qxxx-sdk37` so automated blob-bot updates (`SOURCES.json` / `.current`) do not overwrite this cohort.
- All `.odex`/`.vdex` (`oat/`) artifacts from the donor dump were excluded.
- SM8750 SNPE233 `.dlc` models from `etc/mediacontextanalyzer` were excluded because they target the Snapdragon 8 Elite Hexagon DSP and are incompatible with `SM8450` (`b0q`).
