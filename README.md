<picture>
  <source media="(prefers-color-scheme: dark)" srcset="docs/readme/header-dark.svg">
  <img src="docs/readme/header-light.svg" alt="Gaffer. Your iPhone serves its SSD to your Mac" width="100%">
</picture>

<p align="center">
<img alt="Status" src="https://img.shields.io/badge/status-under%20construction-A67400?labelColor=232227">
<img alt="Platforms" src="https://img.shields.io/badge/platforms-iOS%20%7C%20macOS-A67400?labelColor=232227">
<img alt="Swift" src="https://img.shields.io/badge/swift-6-F05138?labelColor=232227&logo=swift&logoColor=white">
<img alt="License" src="https://img.shields.io/badge/license-all%20rights%20reserved-62626a?labelColor=232227">
</p>

<p align="center">
Gaffer turns your iPhone into a bridge for the SSD plugged into it.<br>
Your Mac mounts the SSD over the network, so you edit straight from it and keep your Mac's disk free.
</p>

<p align="center">
<a href="#-features">Features</a> · <a href="#-getting-started">Getting started</a> · <a href="#-documentation">Documentation</a> · <a href="#-license">License</a>
</p>

## <picture><source media="(prefers-color-scheme: dark)" srcset="docs/readme/mark-dark.svg"><img src="docs/readme/mark-light.svg" alt="" width="24"></picture> Status

Under construction. Not on the App Store yet.

| | |
| --- | --- |
| Platforms | iOS 26 and macOS 26 |
| Built with | SwiftUI, an NFSv3 server on the iPhone, ActivityKit |
| Made for | Shooting on another camera, keeping the footage on an SSD, and editing on a Mac |

## <picture><source media="(prefers-color-scheme: dark)" srcset="docs/readme/mark-dark.svg"><img src="docs/readme/mark-light.svg" alt="" width="24"></picture> Features

- **The SSD stays on the iPhone.** The iPhone serves the Gaffer folder on the SSD over NFSv3, only to the paired Mac.
- **Pair once.** The first Mac pairs with a code, over Personal Hotspot or Wi-Fi.
- **A Live Activity with Stop.** The bridge shows on the Lock Screen while it runs, and stops from there.
- **The Mac side in the menu bar.** The Mac app mounts the SSD at `~/GafferSSD`.
- **A Resolve project ready on the SSD.** "Prepare Resolve project" puts the cache, gallery, proxies and renders on the SSD, so Claude Code can drive the edit without filling the Mac.

## <picture><source media="(prefers-color-scheme: dark)" srcset="docs/readme/mark-dark.svg"><img src="docs/readme/mark-light.svg" alt="" width="24"></picture> Getting started

1. Open `Gaffer.xcworkspace` in Xcode.
2. Run the `Production` scheme for the app, or `GafferKitTests` for the package tests.
3. Before a commit, run the checks:

```sh
scripts/format.sh
scripts/lint.sh
scripts/build.sh Debug
scripts/test.sh
```

## <picture><source media="(prefers-color-scheme: dark)" srcset="docs/readme/mark-dark.svg"><img src="docs/readme/mark-light.svg" alt="" width="24"></picture> Documentation

| Document | What it holds |
| --- | --- |
| [Brief](docs/brief.md) | The problem, the audience and the promise |
| [Roadmap](docs/roadmap.md) | The phases up to 1.0 |
| [Decisions](docs/adr/README.md) | Architecture decision records; [ADR 0007](docs/adr/0007-the-app-is-only-the-bridge.md) explains why the app is only the bridge |
| [Changes](spdd/README.md) | Analyses, canvases and reviews |
| [Architecture](docs/architecture.md) | Modules and how they talk |
| [Agents](AGENTS.md) | Rules for coding agents |

The documents in `docs/`, `admin/` and `bridge/` are in English. The change history in `spdd/`, the research and evidence records in `docs/` and the agent rules stay in Portuguese, as they were written.

## <picture><source media="(prefers-color-scheme: dark)" srcset="docs/readme/mark-dark.svg"><img src="docs/readme/mark-light.svg" alt="" width="24"></picture> License

No license yet. All rights reserved.

<picture>
  <source media="(prefers-color-scheme: dark)" srcset="docs/readme/footer-dark.svg">
  <img src="docs/readme/footer-light.svg" alt="byescaleira" width="100%">
</picture>

<p align="center"><sub>Part of <a href="https://byescaleira.com">byescaleira</a></sub></p>
