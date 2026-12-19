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
  <a href="https://github.com/l31-sm/ProjectDoze/issues">Bug reports</a>
  ·
  <a href="https://github.com/l31-sm/ProjectDoze/discussions">Discussions</a>
</p>

> [!WARNING]
> **ProjectDoze is experimental software.**
>
> This repository contains an unofficial community project and an actively developed device bring-up. It is not an official Samsung firmware, is not affiliated with Samsung, and is not an official release of UN1CA, K4_un1ca or MonsterROM.
>
> Do not assume that every feature listed by the upstream projects works on every ProjectDoze target. Device support, installation requirements and known issues must be checked against the relevant target documentation and release notes. Flashing custom firmware carries risks, including data loss or an unbootable device.

## About ProjectDoze

**ProjectDoze** is an unofficial fork of [K4_un1ca](https://github.com/kusti420/k4_un1ca), itself based on the [UN1CA](https://github.com/salvogiangri/UN1CA) Samsung custom-firmware build system.

The project focuses on adapting the One UI 9 porting work to the **Snapdragon Samsung Galaxy S22 Ultra (`b0q`)**. The initial working build was created by modifying **UN1CA 4.0**, using the **Galaxy S23 Ultra firmware base**; Galaxy S23 firmware components are also part of the donor/base work described for this port. The exact source firmware revisions and component mapping should be taken from the matching build configuration and release notes, not assumed from the device names alone.

The upstream One UI 9 work used by this development line originates from [MonsterROM](https://github.com/devcore94/MonsterROM). ProjectDoze brings together device-specific configuration, patches, modifications and build resources needed for its own development.

The goal is to explore a modern Samsung software experience on supported hardware while keeping the work reproducible, organized and open to community review.

### Project status

<sub>Development status: experimental / work in progress</sub>

- **Current device target in this repository:** `b0q` — Galaxy S22 Ultra Snapdragon.
- **Operating system:** One UI 9 based on Android 17.
- **Porting foundation:** UN1CA 4.0, adapted from the Galaxy S23 Ultra firmware base, with Galaxy S23 donor components where specified by the port.
- **Supported bootloader-unlockable model families reported for the initial Snapdragon build:** `SM-S908E`, `SM-S9080` and `SM-S908N`. Compatibility still depends on the exact model, bootloader state and firmware revision.
- **Build and device validation:** ongoing. Do not interpret the presence of a target or patch as proof that every variant or feature is stable.
- **Public release status:** check the repository's Releases page; source code commits are not necessarily installable releases.

Other Galaxy S22 variants are part of the broader project scope, but they should not be considered supported until their own device targets, firmware requirements and testing status are documented.

## Device target

| Device | Codename | Platform | Status in this repository |
|---|---|---|---|
| Samsung Galaxy S22 Ultra Snapdragon | `b0q` | Qualcomm Snapdragon 8 Gen 1 / SM8450 | Experimental port; initial testing reported on unlockable `SM-S908E`, `SM-S9080` and `SM-S908N` variants |

**Important:** `b0q` refers to the Snapdragon Galaxy S22 Ultra target. Do not use packages intended for Exynos variants or other device codenames. Always verify the exact model and target before attempting to build or install anything.

## Project components

The repository is organized around the upstream build system and ProjectDoze-specific work. Main areas include:

| Path | Purpose |
|---|---|
| `unica/` | Build-system modifications, patches, integrations and system customizations |
| `target/b0q/` | Device-specific target configuration for the Galaxy S22 Ultra Snapdragon |
| `prebuilts/` | Prebuilt tools and firmware-derived resources required by parts of the build process |
| `scripts/` | Helper scripts used by the project |
| `.github/` | Repository contribution and ownership configuration |

The exact contents may change as development progresses. Check the source tree and commit history for the current implementation. The ROM's donor firmware lineage includes Galaxy S23 and Galaxy S23 Ultra components, while the visual package includes Galaxy S25+ wallpapers.

## Features and inherited functionality

ProjectDoze builds on the feature set and infrastructure developed by UN1CA and its related projects. Depending on the selected base, device target, required proprietary components and current patches, the inherited feature set may include:

- Samsung One UI applications and framework integrations from the S23/S23 Ultra donor firmware lineage.
- Galaxy S25+ wallpapers and selected visual resources.
- Samsung customization and system-level modifications.
- Galaxy AI-related components where supported by the base firmware and device.
- Samsung DeX support where supported by the hardware and required components.
- System debloating and configurable package modifications.
- Additional CSC and regional features, depending on the firmware base.
- Performance, interface and usability adjustments.
- Build-time patches and modifications maintained in `unica/` and the device target.

This is an inherited/implemented feature overview, **not a guarantee that every item is currently functional in every ProjectDoze build**. Check target-specific documentation and testing reports before relying on a feature.

## Building

ProjectDoze uses the UN1CA/K4_un1ca build-system lineage. The build process may download, extract, patch and package firmware components, and it may require proprietary Samsung firmware files and other external dependencies.

Before building:

1. Read the upstream documentation and the scripts/configuration in this repository.
2. Verify that your build environment satisfies the requirements of the current upstream build system.
3. Use firmware and resources that match the exact target and required binary revision.
4. Review the target configuration under `target/b0q/`.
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

These are reports from an initial test build, not a promise about every later ProjectDoze revision. Functionality can change as patches, firmware components and device configurations evolve. Check the latest issue reports and release notes.

## Installation

There is no universal installation procedure for every device or build.

Only install a package when its release notes explicitly identify your exact device variant, firmware requirements, recovery requirements and installation procedure. Back up important data first. Never flash a `b0q` package to an Exynos device or to a different codename.

If no official ProjectDoze release and matching installation guide are available, treat the repository as source code for development—not as an end-user ROM download.

## Reporting bugs

Before opening an issue:

- Confirm that the issue is reproducible on the same ProjectDoze revision.
- Include the exact device model and codename.
- Include the firmware/build base and relevant version information.
- Describe what you expected and what actually happened.
- Attach relevant logs, with personal information, account data, tokens and other secrets removed.

Use [GitHub Issues](https://github.com/l31-sm/ProjectDoze/issues) for bug reports and [Discussions](https://github.com/l31-sm/ProjectDoze/discussions) for questions and development ideas.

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

- **[Salvo Giangreco](https://github.com/salvogiangri)** — original UN1CA project and build system.
- **[K4_un1ca contributors](https://github.com/kusti420/k4_un1ca)** — development and maintenance of the fork used as the direct starting point.
- **[devcore94 / MonsterROM](https://github.com/devcore94/MonsterROM)** — One UI 9 porting work used in this development lineage.
- **[KnoxPatch](https://github.com/salvogiangri/KnoxPatch)** — Knox-related compatibility work used by the test build.
- **[Samsung](https://www.samsung.com/)** — original firmware, software and device platform.
- **The wider Android community** — tools, documentation, patches, testing and research that make projects like this possible.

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
