# Architecture decisions (ADRs)

Each decision that shapes Gaffer beyond a single change gets a short record here: the context, what was decided, the consequences and the alternatives. Decisions from before the ADRs are in [decisions.md](../decisions.md), as history.

## When to write one

- Architecture, targets and the dependencies between them; a new external dependency.
- Data: schema, migration, CloudKit, backup, what leaves the device.
- Platform, minimum version, system integration, monetization.
- Lint or audit exception (`.byescaleira-sdd.json › allow`).
- Any rule that goes against the [constitution](../constitution.md) or the `byescaleira-sdd` skill (the constitution changes in the same commit).

## How to write one

1. Copy [0000-template.md](0000-template.md) to `NNNN-<titulo-em-kebab-case>.md`, with the next free four-digit number and the title in English.
2. Fill it in English, short: one decision per ADR.
3. Status: **Proposed** while it waits for the user (it is born together with the change's canvas, cited in Approach, and the **Change** line points to it); **Accepted** with the user's ok (the canvas's ok, when there is one); **Superseded by NNNN** when another ADR replaces it (the old one is not deleted or rewritten, it only gets the new status).
4. Add the line to the index below, in the same commit.

## Index

| ADR | Title | Status |
| --- | --- | --- |
| [0001](0001-record-architecture-decisions.md) | Record decisions in ADRs | Accepted |
| [0002](0002-camera-is-the-root-on-iphone.md) | Camera is the root on iPhone | Superseded by [0007](0007-the-app-is-only-the-bridge.md) |
| [0003](0003-take-sidecar-json.md) | One versioned JSON sidecar per take | Void ([0007](0007-the-app-is-only-the-bridge.md)) |
| [0004](0004-location-only-for-mains-frequency.md) | Location only for the mains frequency | Void ([0007](0007-the-app-is-only-the-bridge.md)) |
| [0005](0005-the-iphone-serves-the-ssd-to-the-mac.md) | The iPhone serves the SSD to the Mac | Accepted |
| [0006](0006-the-mac-app-ships-outside-the-mac-app-store.md) | The Mac app ships outside the Mac App Store | Proposed |
| [0007](0007-the-app-is-only-the-bridge.md) | The app is only the bridge | Accepted |
