# Gaffer brief

One page with the problem, the audience, the promise, the store name and the alternatives. Decisions that come from here live in [adr/](adr/README.md). Research in [research/2026-11-23-camera-references-and-technology.md](research/2026-11-23-camera-references-and-technology.md).

## Problem

People who want the trip to look like a movie do not know which ISO, shutter and white balance to pick for each light. People who film on the iPhone in Log find out in editing that the light changed, the balance drifted and the image flickered under the lamp.

## Audience

People who film trips, vlogs and life with an iPhone 17 Pro or newer and want cinema-looking images without studying cameras: beginner and intermediate creators, couples documenting their trip, people who already have an SSD and a wireless microphone. Out of scope are people who want full manual control in every scene (Blackmagic Camera serves them) and people who only record in regular HDR.

## Positioning

Gaffer is the gaffer of your iPhone: it reads the scene and picks the exposure, the balance and the shutter for you.

- **Point and record.** The scene is recognized on the device and the right preset goes in by itself, with the name of what was chosen on screen.
- **Never in the middle of the take.** When recording, everything locks; the original stays in Apple Log 2 with ProRes, on the SSD.
- **Edit on the Mac straight from the SSD.** The iPhone serves the SSD to the Mac over the network; Resolve and Claude Code work on the files with nothing left on the Mac's disk.
- **One recording, all formats.** Video and RAW photo with the same preset, delivered in 16:9, 4:5 and 9:16 following the subject, plus the guide for the second camera (DJI Osmo Pocket 3).

## Store name

| Language | Name | Subtitle |
| --- | --- | --- |
| en | Gaffer: Cinema Camera | Point, shoot, it reads the light |
| pt-BR | Gaffer: Câmera de Cinema | Aponte e grave, ele lê a luz |

The other 8 languages come in the store phase, within the 30-character limit.

## Competitors

| Alternative | What it does well | Where Gaffer wins |
| --- | --- | --- |
| No app (iPhone Camera) | Opens instantly, automatic | Records in Log with the cinema look and locks the exposure on the take |
| Kino | Look applied while recording, automatic 180° shutter | Picks exposure and balance from the scene, not just the shutter |
| Blackmagic Camera | All the controls, free | One simple screen; does not require knowing ISO or Kelvin |
| Final Cut Camera | Automatic with touch and an exposure dial | Knows the scene, the power grid and the SSD; delivers the network formats |
| Filmic Pro | Well-known manual controls | Fair and transparent purchase, no surprise subscription |

## Business and platforms

- **Model:** paid on the App Store. One-time purchase or subscription is left for the store phase; the research points to a one-time purchase (Kino, US$ 19.99) as the most trusted path.
- **1.0 platforms:** iPhone 17 Pro or newer, including the foldable. On Mac, Gaffer is the Mac side of the Bridge with the Mac: it mounts the SSD served by the iPhone to edit in DaVinci Resolve with Claude Code without taking up the Mac's disk. visionOS shows only that Gaffer records on the iPhone.
