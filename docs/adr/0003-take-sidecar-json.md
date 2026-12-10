# 0003. One versioned JSON sidecar per take

- **Status:** Void since [0007](0007-the-app-is-only-the-bridge.md)
- **Date:** 2026-11-24
- **Change:** [`GAF-001`](../../spdd/prompt/GAF-001-202611240855-[Feat]-camera-cinema-capture.md)

## Context

Editing happens on the Mac: Claude assembles and corrects the color by reading the SSD. The values Gaffer locked on the take (lens, ISO, shutter, kelvin, grid, profile) are what color correction needs, and they cannot be taken reliably from the `.mov`.

## Decision

- Write, next to each clip, a `.json` with the same name (`A001_C003.mov` and `A001_C003.json`).
- The `format` field is `"gaffer.take.v1"`. The fields are: `clip`, `reel`, `startedAt` (ISO 8601 with time zone), `durationSeconds`, `device`, `lensMillimeters`, `codec`, `colorSpace`, `width`, `height`, `framesPerSecond`, `slowMotion`, `shutterDenominator`, `iso`, `kelvin`, `tint`, `exposureBias`, `mainsHertz`, `mainsSource` (`location`, `timeZone` or `manual`) and `audio`.
- Never write the location into the file.
- A new field comes in without breaking v1. A field that changes meaning creates v2.
- Rafael's decision on 2026-11-24.

## Consequences

- The Mac reads the take without the app.
- The format becomes a public contract: it changes only by a new ADR.

## Alternatives considered

- **Only the QuickTime metadata in the `.mov`:** harder to read outside and limited in keys.
