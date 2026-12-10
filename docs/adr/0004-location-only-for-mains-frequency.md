# 0004. Location only for the mains frequency

- **Status:** Void since [0007](0007-the-app-is-only-the-bridge.md)
- **Date:** 2026-11-24
- **Change:** [`GAF-001`](../../spdd/prompt/GAF-001-202611240855-[Feat]-camera-cinema-capture.md)

## Context

A flicker-free shutter depends on the power grid: 50 Hz or 60 Hz. The time zone gets almost every country right. Japan is the exception: east 50 Hz, west 60 Hz, in the same time zone. Rafael chose location on 2026-11-24.

## Decision

- Ask for location "while using the app" on first launch, with a guide that says what it is for.
- Use a reduced-precision reading, only for the power grid, computed on the device, without reverse geocoding (no coordinate leaves the iPhone).
- In Japan: longitude from 138.5° E gives 50 Hz; below that, 60 Hz.
- Outside Japan: the time zone decides. 60 Hz in the Americas, except the 50 Hz list inherited from Postal. 60 Hz also in Seoul, Taipei, Manila, Riyadh and Honolulu. The rest is 50 Hz.
- Location denied: the time zone applies. 50 Hz and 60 Hz stay at hand in Settings.
- Location never goes into the take, nor into a log, nor leaves the device.

## Consequences

- The privacy label stays "Data Not Collected".
- `Info.plist` gains `NSLocationWhenInUseUsageDescription` in the 10 languages.

## Alternatives considered

- **Only the time zone:** no new data, but it gets western Japan wrong.
- **Reverse geocoding:** gets the prefecture right, but sends the coordinate out of the device.
