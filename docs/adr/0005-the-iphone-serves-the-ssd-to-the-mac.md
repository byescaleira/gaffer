# 0005. The iPhone serves the SSD to the Mac

- **Status:** Accepted (GAF-002 canvas, "Can generate", 11-24)
- **Date:** 2026-11-24
- **Change:** [`GAF-002`](../../spdd/prompt/GAF-002-202611241725-[Feat]-bridge-mac-bridge.md)

## Context

The SSD sits on the iPhone's port, and editing happens on the Mac, in DaVinci Resolve driven by Claude Code. The Mac cannot keep the media or the cache. In Postal (PST-046, its ADR 0051), NFSv3 was measured: no cache on the Mac, 83 MB/s over the hotspot, and Resolve rendering on the SSD over the network.

## Decision

- The iPhone serves only the Gaffer folder on the SSD, over NFSv3 and MOUNT on a TCP port, at 2049, with the server ported from Postal and no dependency.
- Only one paired Mac at a time.
  - Pairing is over a Bonjour control channel (`_gaffer-bridge._tcp`), with a 6-digit code that appears on both devices and is confirmed on the iPhone.
  - NFS accepts only the paired Mac's address.
- The bridge pauses during the take (`NFS3ERR_JUKEBOX`).

## Consequences

- The Mac edits without growing its own disk.
- NFSv3 has no encryption: the defense is pairing, the fixed address, the hotspot and Stop.
- iOS may end the continuous task; the app warns.

## Alternatives considered

- **WebDAV:** fills the Mac with cache.
- **SMB:** username and password, and a large dependency.
- **The first Mac that arrives, no code** (Postal): weak on a shared network.
