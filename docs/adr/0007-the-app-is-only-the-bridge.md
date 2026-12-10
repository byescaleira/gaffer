# 0007. The app is only the bridge

- **Status:** Accepted
- **Date:** 2026-12-03
- **Change:** [`GAF-002`](../../spdd/prompt/GAF-002-202611241725-[Feat]-bridge-mac-bridge.md)

## Context

Gaffer was born as a cinema camera on the iPhone (GAF-001) with the SSD bridge to the Mac as phase 2 (GAF-002). On the trip, Rafael records only with the Osmo Pocket 3 in D-Log M. The iPhone camera stopped being used; the bridge that serves the SSD to the Mac for editing is still what matters. Rafael's decision on 2026-12-03: "Only the bridge", removing the camera code with a tag to recover it.

## Decision

- Gaffer is only the bridge: on iPhone, the root is the bridge screen with Settings; on Mac, the Mac side of the bridge; on visionOS, Settings.
- Out go the `GafferCapture` and `FeatureCamera` targets, their tests, the camera root, location for the power grid and the camera, microphone and location permissions.
- The bridge detects the SSD on its own, through `AVExternalStorageDeviceDiscoverySession`, without depending on the camera engine.
- The camera code stays recoverable through the local tag `camera-last` (commit `f46b917`).

## Consequences

- The app asks for fewer permissions and has less code to maintain.
- The bridge stops pausing during a take, because there is no take on the iPhone anymore.
- It supersedes [ADR 0002](0002-camera-is-the-root-on-iphone.md); ADRs [0003](0003-take-sidecar-json.md) and [0004](0004-location-only-for-mains-frequency.md) become void.
- The camera phases of the roadmap (1 and 3 to 7) go out; `GAF-001` stays as history.

## Alternatives considered

- **Keep the camera hidden:** unused code and permissions, which the store review would question.
- **Move the camera to another repository:** nobody will use it now; the tag is enough to recover it.
