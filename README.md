<h1 align="center">
  <img loading="lazy" src="readme-res/banner.png" alt="ProjectDoze"/>
</h1>

<p align="center">
  <strong>An experimental One UI 9 bring-up for the Samsung Galaxy S22 family.</strong>
</p>

<p align="center">
  <a href="https://github.com/l31-sm/ProjectDoze"><img src="https://img.shields.io/github/license/l31-sm/ProjectDoze?style=for-the-badge&logo=github" alt="License"/></a>
  <a href="https://github.com/l31-sm/ProjectDoze/commits/projectdoze"><img src="https://img.shields.io/github/last-commit/l31-sm/ProjectDoze/projectdoze?style=for-the-badge" alt="Last commit"/></a>
  <a href="https://github.com/l31-sm/ProjectDoze/stargazers"><img src="https://img.shields.io/github/stars/l31-sm/ProjectDoze?style=for-the-badge&logo=github" alt="Stars"/></a>
  <a href="https://github.com/l31-sm/ProjectDoze/issues"><img src="https://img.shields.io/github/issues/l31-sm/ProjectDoze?style=for-the-badge" alt="Issues"/></a>
  <a href="https://github.com/l31-sm/ProjectDoze/pulls"><img src="https://img.shields.io/github/issues-pr/l31-sm/ProjectDoze?style=for-the-badge" alt="Pull requests"/></a>
</p>

<p align="center">
  <a href="https://github.com/l31-sm/ProjectDoze">Repository</a>
  ·
  <a href="#download">Download</a>
  ·
  <a href="#xda-threads">XDA threads</a>
  ·
  <a href="https://github.com/l31-sm/ProjectDoze/issues">Bug reports</a>
  ·
  <a href="https://github.com/l31-sm/ProjectDoze/discussions">Discussions</a>
</p>

> [!WARNING]
> **ProjectDoze is experimental software.**
>
> This repository contains an unofficial community project and actively developed device bring-ups. It is not official Samsung firmware, is not affiliated with Samsung, and is not an official release of UN1CA, K4_un1ca or MonsterROM.
>
> Do not assume that every feature listed by upstream projects works on every ProjectDoze target. Device support, installation requirements and known issues must be checked against the relevant target documentation and release notes. Flashing custom firmware carries risks, including data loss or an unbootable device.

## About ProjectDoze

**ProjectDoze** is an unofficial fork of [K4_un1ca](https://github.com/kusti420/k4_un1ca), itself based on the [UN1CA](https://github.com/salvogiangri/UN1CA) Samsung custom-firmware build system.

The project adapts the One UI 9 porting work across the **Snapdragon Samsung Galaxy S22 family**:

- **Galaxy S22 (`r0q`)**
- **Galaxy S22+ (`g0q`)**
- **Galaxy S22 Ultra (`b0q`)**

The initial working build was created by modifying **UN1CA 4.0**, using the **Galaxy S23 Ultra firmware base**. Galaxy S23 firmware components are also part of the donor/base work described for this port. The exact source firmware revisions and component mapping should be taken from the matching build configuration and release notes, not assumed from the device names alone.

The upstream One UI 9 work used by this development line originates from [MonsterROM](https://github.com/devcore94/MonsterROM). ProjectDoze brings together device-specific configuration, patches, modifications and build resources needed for its own development.

The goal is to explore a modern Samsung software experience on supported hardware while keeping the work reproducible, organized and open to community review.

### Project status

<sub>Development status: experimental / work in progress</sub>

- **Device targets:**
  - `r0q`: Galaxy S22 Snapdragon.
  - `g0q`: Galaxy S22+ Snapdragon.
  - `b0q`: Galaxy S22 Ultra Snapdragon.
- **Operating system:** One UI 9 based on Android 17.
- **Porting foundation:** UN1CA 4.0, adapted from the Galaxy S23 Ultra firmware base, with Galaxy S23 donor components where specified by the port.
- **`r0q` (Galaxy S22 Snapdragon):** publicly released and ready to download.
- **`g0q` (Galaxy S22+ Snapdragon):** ROM in development, but there is no tester with the device yet; no public download yet.
- **`b0q` (Galaxy S22 Ultra Snapdragon):** published port; development and validation continue.
- **Validation:** status and feature support are target-specific. A target's presence does not prove that every variant or feature is stable.
- **Public packages:** see the [Download](#download) section and the matching [XDA thread](#xda-threads) for your device; source commits are not necessarily installable releases.

## Device targets

| Device | Codename | Platform | ProjectDoze status |
|---|---|---|---|
| Samsung Galaxy S22 Snapdragon | `r0q` | Qualcomm Snapdragon 8 Gen 1 / SM8450 | Publicly released |
| Samsung Galaxy S22+ Snapdragon | `g0q` | Qualcomm Snapdragon 8 Gen 1 / SM8450 | In development; no tester yet, no public download yet |
| Samsung Galaxy S22 Ultra Snapdragon | `b0q` | Qualcomm Snapdragon 8 Gen 1 / SM8450 | Published port; ongoing development and validation |

**Important:** `r0q`, `g0q` and `b0q` are separate Snapdragon device targets. Use only the package and instructions matching the exact device codename and model. These targets do not cover Exynos variants.

## Download

<p align="center">
  <a href="https://xdaforums.com/t/rom-unofficial-android-17-one-ui-9-one-ui-9-on-the-galaxy-s22-snapdragon-no-longer-a-dream.4810922/"><img src="https://img.shields.io/badge/XDA-Galaxy_S22-orange?style=for-the-badge" alt="XDA Galaxy S22 thread"/></a>
  <a href="https://xdaforums.com/t/rom-unofficial-oneui-9-android-17-for-galaxy-s22-ultra-snapdragon.4810316/"><img src="https://img.shields.io/badge/XDA-Galaxy_S22_Ultra-orange?style=for-the-badge" alt="XDA Galaxy S22 Ultra thread"/></a>
  <a href="https://gofile.io/d/GNf9DI6k"><img src="https://img.shields.io/badge/Download-Gofile-blue?style=for-the-badge" alt="Download on Gofile"/></a>
  <a href="https://t.me/projectdozee"><img src="https://img.shields.io/badge/Telegram-Community-2CA5E0?style=for-the-badge&logo=telegram&logoColor=white" alt="Telegram community"/></a>
</p>

### Public builds

| Device | Codename | Status | File | Size | Download | XDA |
|---|---|---|---|---|---|---|
| Samsung Galaxy S22 Snapdragon | `r0q` | Publicly released | See the Gofile folder | - | [Gofile](https://gofile.io/d/GNf9DI6k) | [Thread](https://xdaforums.com/t/rom-unofficial-android-17-one-ui-9-one-ui-9-on-the-galaxy-s22-snapdragon-no-longer-a-dream.4810922/) |
| Samsung Galaxy S22+ Snapdragon | `g0q` | In development, no tester yet | No public package yet | - | - | - |
| Samsung Galaxy S22 Ultra Snapdragon | `b0q` | Published | `ProjectDoze-v1.0.0_b0q.zip` | 7.3 GB | [Gofile](https://gofile.io/d/GNf9DI6k) | [Thread](https://xdaforums.com/t/rom-unofficial-oneui-9-android-17-for-galaxy-s22-ultra-snapdragon.4810316/) |

- **Galaxy S22 Ultra (`b0q`) supported models:** SM-S908E, SM-S908U and SM-S908W.
- **Android / One UI:** Android 17 / One UI 9.
- **Galaxy S22 Ultra (`b0q`) v1.0.0 release date:** December 19, 2026.

> [!WARNING]
> Each package is only for its exact device codename. Do not flash an `r0q` package on `g0q` or `b0q`, do not flash a `b0q` package on `r0q` or `g0q`, and do not use any of these packages on Exynos variants.

### Galaxy S22+ (`g0q`) status

The Galaxy S22+ (`g0q`) ROM is in development, but there is no tester with the device yet. Because of that, there is no public `g0q` download yet and the build has not been confirmed on real hardware.

If you own a Snapdragon Galaxy S22+ (`g0q`) and want to help with testing, get in touch through [Telegram](https://t.me/projectdozee) or [GitHub Discussions](https://github.com/l31-sm/ProjectDoze/discussions). Do not flash the `r0q` or `b0q` packages on a `g0q` device.

### XDA threads

Installation instructions, screenshots, known issues, updates and bug reports are available in the XDA thread matching your device:

- **Galaxy S22 (`r0q`):** [[ROM][UNOFFICIAL][ANDROID 17][ONE UI 9] One UI 9 on the Galaxy S22 (Snapdragon) - No Longer a Dream!](https://xdaforums.com/t/rom-unofficial-android-17-one-ui-9-one-ui-9-on-the-galaxy-s22-snapdragon-no-longer-a-dream.4810922/)
- **Galaxy S22 Ultra (`b0q`):** [[ROM][UNOFFICIAL] OneUI 9 / Android 17 for Galaxy S22 Ultra Snapdragon](https://xdaforums.com/t/rom-unofficial-oneui-9-android-17-for-galaxy-s22-ultra-snapdragon.4810316/)

Read the complete installation instructions in the XDA thread for your exact device before flashing, including any required files mentioned there.

**Community:** [Telegram](https://t.me/projectdozee)

## Project components

The repository is organized around the upstream build system and ProjectDoze-specific work. Main areas include:

| Path | Purpose |
|---|---|
| `unica/` | Build-system modifications, patches, integrations and system customizations |
| `target/r0q/` | Galaxy S22 Snapdragon device-specific configuration |
| `target/g0q/` | Galaxy S22+ Snapdragon device-specific configuration |
| `target/b0q/` | Galaxy S22 Ultra Snapdragon device-specific configuration |
| `prebuilts/` | Prebuilt tools and firmware-derived resources required by parts of the build process |
| `scripts/` | Helper scripts used by the project |
| `.github/` | Repository contribution and ownership configuration |

The exact contents may change as development progresses. Check the source tree and commit history for the current implementation.

The ROM's donor firmware lineage includes Galaxy S23 and Galaxy S23 Ultra components, while the visual package includes Galaxy S25+ wallpapers.

## Features and inherited functionality

ProjectDoze builds on the feature set and infrastructure developed by UN1CA and its related projects.

Depending on the selected base, device target, required proprietary components and current patches, the inherited or integrated feature set may include:

- Samsung One UI applications and framework integrations from the Galaxy S23 / S23 Ultra donor firmware lineage.
- Galaxy S25+ wallpapers and selected visual resources.
- Galaxy AI and other Samsung software features.
- Samsung S Pen support.
- Knox Patch integration.
- Play Integrity Fix (PIF).
- Samsung customization and system-level modifications.
- Samsung DeX support where supported by the hardware and required components.
- System debloating and configurable package modifications.
- Additional CSC and regional features, depending on the firmware base.
- Performance, interface and usability adjustments.
- Build-time patches and modifications maintained in `unica/` and the device targets.

This is an overview of inherited and integrated functionality, **not a guarantee that every item is currently functional in every ProjectDoze build**. Check target-specific documentation and testing reports before relying on a feature.

## Building

ProjectDoze uses the UN1CA/K4_un1ca build-system lineage. The build process may download, extract, patch and package firmware components, and it may require proprietary Samsung firmware files and other external dependencies.

Before building:

1. Read the upstream documentation and the scripts/configuration in this repository.
2. Verify that your build environment satisfies the requirements of the current upstream build system.
3. Use firmware and resources that match the exact target and required binary revision.
4. Review the target configuration matching your device:
   - `target/r0q/`: Galaxy S22 Snapdragon.
   - `target/g0q/`: Galaxy S22+ Snapdragon.
   - `target/b0q/`: Galaxy S22 Ultra Snapdragon.
5. Check the repository's current issues and commit history for known build problems.

> [!NOTE]
> Build commands and required firmware revisions can change. No unverified one-size-fits-all command or firmware version is provided here. Follow the instructions maintained by the current project code and target documentation.

Useful upstream references:

- [UN1CA](https://github.com/salvogiangri/UN1CA)
- [K4_un1ca](https://github.com/kusti420/k4_un1ca)
- [MonsterROM](https://github.com/devcore94/MonsterROM)

## Compatibility and known issues

The initial public demonstration of the Snapdragon S22 Ultra One UI 9 port reported the following:

- One UI 9 / Android 17 successfully booted on the Snapdragon Galaxy S22 Ultra.
- Most tested functions were reported as working in that test build.
- **Stock Camera video recording:** reported not working in the normal camera mode; Pro Video was reported as a workaround.
- **Samsung Pass and Samsung Wallet:** reported not working because they perform deeper Knox state checks.
- **Secure Folder:** reported working in the test build with the relevant KnoxPatch setup.
- The port was reported to preserve bootloader-unlock capability on compatible/unlockable variants.

These are reports from an initial test build, not a promise about every later ProjectDoze revision or every device target. Functionality can change as patches, firmware components and device configurations evolve. Check the latest issue reports, release notes and the [XDA thread](#xda-threads) matching your device.

## Installation

There is no universal installation procedure for every device or build.

Only install a package when its release notes explicitly identify your exact device variant, firmware requirements, recovery requirements and installation procedure. Back up important data first.

**Never cross-flash between `r0q`, `g0q` and `b0q`.** Do not use these Snapdragon packages on Exynos devices.

For the Galaxy S22 (`r0q`) and Galaxy S22 Ultra (`b0q`) packages linked in the [Download](#download) section, follow the complete installation guide in the [XDA thread](#xda-threads) matching your exact device.

The Galaxy S22+ (`g0q`) ROM is still in development and has no tester yet, so there is no public `g0q` package to install. For any target without a public package linked in the Download section, treat this repository as source code for development, not as an end-user ROM download.

## Reporting bugs

Before opening an issue:

- Confirm that the issue is reproducible on the same ProjectDoze revision.
- Include the exact device model and codename.
- Include the firmware/build base and relevant version information.
- Describe what you expected and what actually happened.
- Attach relevant logs, with personal information, account data, tokens and other secrets removed.

Use [GitHub Issues](https://github.com/l31-sm/ProjectDoze/issues) for bug reports and [Discussions](https://github.com/l31-sm/ProjectDoze/discussions) for questions and development ideas. For the Galaxy S22 (`r0q`) and Galaxy S22 Ultra (`b0q`) builds, you can also report issues in the [XDA thread](#xda-threads) matching your device.

Do not report ProjectDoze-specific problems to the upstream UN1CA or K4_un1ca repositories unless the issue is independently reproducible there.

## Contributing

Contributions, testing reports, documentation improvements and technically useful issue reports are welcome.

- Keep changes focused and explain their purpose.
- Identify the target device when changing device-specific files.
- Preserve upstream attribution and license notices.
- Do not commit private credentials, private key material, personal data, or confidential device dumps.
- Before adding firmware-derived or proprietary binaries, verify that redistribution is permitted.
- Include logs or test evidence when claiming that a feature or fix works.

For substantial changes, open an issue or discussion first so the approach can be reviewed.

## Credits and acknowledgements

ProjectDoze would not exist without the work shared by the upstream projects and the Android development community.

- **[Salvo Giangreco](https://github.com/salvogiangri)**: original UN1CA project and build system.
- **[K4_un1ca contributors](https://github.com/kusti420/k4_un1ca)**: development and maintenance of the fork used as the direct starting point.
- **[devcore94 / MonsterROM](https://github.com/devcore94/MonsterROM)**: One UI 9 porting work used in this development lineage.
- **[KnoxPatch](https://github.com/salvogiangri/KnoxPatch)**: Knox-related compatibility work used by the test build.
- **[Samsung](https://www.samsung.com/)**: original firmware, software and device platform.
- **The wider Android community**: tools, documentation, patches, testing and research that make projects like this possible.

All upstream authors retain credit for their original work. ProjectDoze-specific changes are maintained in this repository.

## Licensing

ProjectDoze follows the licensing terms of its upstream code where applicable. The repository's `LICENSE` file is the authoritative license for the covered project code. Individual third-party tools, libraries, firmware components and prebuilt files may have separate licenses or redistribution restrictions.

- [GNU General Public License v3.0](LICENSE)
- [UN1CA](https://github.com/salvogiangri/UN1CA)
- [K4_un1ca](https://github.com/kusti420/k4_un1ca)

Samsung firmware, proprietary applications and other vendor components remain the property of their respective owners. Their presence in a local build environment does not automatically grant permission to redistribute them.

---

<p align="center">
  <strong>ProjectDoze</strong><br/>
  <sub>Unofficial. Experimental. Community-driven.</sub>
</p>
