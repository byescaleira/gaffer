# 0006. The Mac app ships outside the Mac App Store

- **Status:** Proposed. Distribution is decided in phase 8 (store); until then the development Mac app runs without App Sandbox so it can mount the SSD
- **Date:** 2026-11-24
- **Change:** [`GAF-002`](../../spdd/prompt/GAF-002-202611241725-[Feat]-bridge-mac-bridge.md)

## Context

The Mac side of the bridge mounts the SSD with `mount_nfs`. An app in the App Sandbox cannot run `mount_nfs`, and NetFS inside the sandbox does not prove it mounts NFSv3 without cache and without a prompt.

## Decision

- The Mac app leaves the App Sandbox and is distributed with Developer ID, notarized, outside the Mac App Store.
- The iPhone app stays on the App Store.

## Consequences

- The Mac mounts without sudo and without cache.
- Mac distribution is by download (site; TestFlight for Mac does not apply), with its own update.
- If the Mac App Store ever matters, study NetFS in a new ADR.

## Alternatives considered

- **Mac App Store with NetFS:** not proven.
- **Only terminal instructions, no Mac app:** loses the pairing, the disk badge and Resolve.
