# Roadmap

What Gaffer will gain, by phase. Each phase says what it delivers, the technology and the size; technical prerequisites are in [backlog.md](backlog.md) and each phase becomes one or more changes in [spdd/](../spdd/README.md), each with its own analysis, canvas and ID.

## How to size

- **S:** one session; a small change, with no new data or new screen (adjustment, text, flag, integration already ready in the template). Goes straight to code, with no analysis or canvas.
- **M:** a new screen or entity with tests, without a delicate migration. Analysis and canvas, with the user's ok on the canvas before code.
- **L:** new data with migration, external service, new platform or a whole flow. An L phase that can be split becomes two M phases; one that cannot becomes stories (`spdd-story`) and proceeds as M, with one canvas per story.
- **Keep 1.0 to about 8 phases.** Past that, cut scope to after 1.0 before starting; the template already brings the base (phase 0) ready, so do not redo what it delivers.

## Phases

| Phase | Delivers | Technology | Size | Change | Status |
| --- | --- | --- | --- | --- | --- |
| 0 | Base: structure by feature, design system, Settings (Appearance, Language, Guides, About), guides with Lottie, flags, deep links, ten languages, lint, scripts, CI, site, bridge and admin | `byescaleira-workspace` template | S | none | done |
| 1 | Bridge with the Mac: the iPhone serves the external SSD to the Mac over NFSv3 (pairing with the first Mac, Personal Hotspot or Wi-Fi, Live Activity with Stop); the Mac app mounts at `~/GafferSSD` and prepares the Resolve project with cache, gallery, proxies and renders on the SSD, for Claude Code to edit through MCP without taking up the Mac's disk | NFSv3 + MOUNT server (ported from Postal, PST-046), `BGContinuedProcessingTask`, ActivityKit, Mac app (`mount_nfs`, outside the Mac App Store to be confirmed) | M | `GAF-002` | in progress |
| 2 | Store: purchase, onboarding, contextual help, site and submission | StoreKit, guides, `app-store-release.md` | M | `GAF-003` | to be designed |

On 2026-12-03 Gaffer became only the bridge ([ADR 0007](adr/0007-the-app-is-only-the-bridge.md)): recording is on the Osmo Pocket 3 in D-Log M, and the camera phases (capture, the gaffer, look, RAW photo, network formats and Pocket 3 guide) went out. Phase 1 (`GAF-001`) was done and removed; the code stays at the `camera-last` tag.

## After 1.0

- Widgets and controls (WidgetKit), App Intents, notifications, subscription (StoreKit), onboarding, according to the `references/` of the `byescaleira-sdd` skill.
