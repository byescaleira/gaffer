# 0002. Camera is the root on iPhone

- **Status:** Superseded by [0007](0007-the-app-is-only-the-bridge.md)
- **Date:** 2026-11-24
- **Change:** [`GAF-001`](../../spdd/prompt/GAF-001-202611240855-[Feat]-camera-cinema-capture.md)

## Context

The template opens on a `TabView` with Home and Settings, and brings the `Item` example. Gaffer is a camera app: the references (Kino, Final Cut Camera, Blackmagic Camera) open straight into the viewfinder. The camera with Apple Log 2 only exists on iPhone 17 Pro or newer. Mac and visionOS are part of the template.

## Decision

- On iPhone, the root is the full-screen camera screen. Settings open in a sheet through the gear.
- On visionOS, the root is a single state, "Gaffer records on iPhone", with Settings and the guides. On Mac, the same state holds until phase 2, when the Mac app becomes the Mac side of the Bridge with the Mac (decision of 11-24).
- Capture lives in two new targets: `GafferCapture` (AVFoundation, iOS only) and `FeatureCamera` (screen and model).
- The code is ported from Postal, with no dependency between the repositories.
- Leaving the template: the `TabView` of sections, `FeatureHome`, `Item` (domain, SwiftData, repository) and `NewItemIntent`.

## Consequences

- The first take comes out without navigation.
- Future screens come in as Settings items or as sheets, not as tabs.
- `GafferSchema` loses the example entity before anyone's data exists.

## Alternatives considered

- **Keep the tabs:** delays the first take.
- **Depend on Postal's package:** couples two independent repositories.
