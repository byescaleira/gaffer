# Site and Gaffer on the Web

The public site at `gaffer.byescaleira.com` (landing, privacy, terms, support) and Gaffer on the Web at `/app`: a **read-only** version of the app on a computer, paired with the iPhone by QR code. The iPhone builds a summary, encrypts it for that browser and sends it through a minimal bridge on the VPS that stores a packet it cannot open. Full recipe in the `byescaleira-sdd` skill (`launch-site-and-support.md` and `web-companion.md`); the panel that pauses the bridge and writes the flags is in `docs/admin.md`.

## Where each piece lives

| Path | What it is |
| --- | --- |
| `site/index.html`, `site/style.css`, `site/app.js` | Sales landing with the app's design system in CSS (tokens, light and dark palette, devices in CSS, Lottie recolored by layer name, intro and cycle by markers, poster with `prefers-reduced-motion`) |
| `site/i18n.js`, `site/i18n/<idioma>.json` | `?locale=` first, then the browser, then English; one JSON per language with the HTML keys |
| `site/privacy.html`, `site/terms.html`, `site/support.html` | Legal and support pages, translated, with the line "the English version prevails" outside English |
| `site/link.html`, `site/.well-known/apple-app-site-association` | Universal link `/link` and the page for people who do not have the app |
| `site/llms.txt` | Summary of the app in Markdown for agents and AI search engines, with the links to the main pages |
| `site/app.html`, `site/web*.js`, `site/web.css` | Gaffer on the Web: QR, cipher v2, desktop panel |
| `site/animations/*.json` | The same animations as `scripts/animations/` |
| `bridge/` | Node 22 bridge with no dependencies (`bridge/README.md`) |
| `scripts/site-server.mjs` | Site and bridge in the same process at `127.0.0.1:4173` (`site` preview in `.claude/launch.json`) |
| `scripts/site-i18n.py` | `extract` generates `en.json` from the HTML; `check` verifies the 10 languages |
| `scripts/web-vector.mjs` | Generates `docs/web-test-vector-v2.json` with fixed keys |

## What to change before publishing

The template ships with generic texts that are true for the skeleton (Home, Settings, items, iCloud, no account). Before publishing, the landing has to sell **this** app:

1. **Hero:** benefit title (`home.hero.title`), supporting line (`home.hero.lead`) and the price note (`home.hero.footnote`).
2. **Mockups:** iPhone, Mac, iPad and browser reproduce real app screens with the catalog texts (`mock.*`). Change them when the screens change.
3. **Number strip** (`home.values.*`), **tabbed explorer** (`home.tabs.*` and one panel per feature with the right animation), **comparison** (`home.versus.*`, with the real alternatives), **tips** from the app's guides (`home.tips.*`), **Free × Pro** equal to the paywall (`home.pricing.*`), **frequently asked questions** (`home.faq.*`) and **closing call** (`home.closing.*`).
4. **Remove what the app does not have:** with no subscription, take out the Pro block from the hero, pricing, terms and support; without Gaffer on the Web, take out the link at the top, the `#web` section, the policy item and the `/app` page. Never advertise a platform, feature or testimonial that does not exist.
5. **Privacy:** each network exit of the app gets an item in `privacy.network.*` before going to the store.
6. **App Store:** the buttons point to `https://apps.apple.com/app/id<AppStoreID>`; the same id goes in `GafferAppStoreID` in `Info.plist`.
7. **Icons:** `site/assets/icon.png`, `icon-dark.png` and `favicon.png` come from the template icon; after `scripts/icons.sh`, copy the PNGs from `GafferKit/Sources/GafferResource/Assets/Media.xcassets/AppIcon/GafferIcon.imageset/` and generate the favicon with `sips -Z 64`.
8. **`site/llms.txt`:** the same summary as the landing in plain Markdown (what the app does, platforms, price, privacy and links), in English. It changes together with the hero, pricing and policy; never advertise there what the app does not have.

New text on the site requires the 10 translations in the same commit: edit the English HTML, run `python3 scripts/site-i18n.py extract`, translate the other nine JSON files and check with `python3 scripts/site-i18n.py check`.

## How the person uses the web

1. On the computer, `/app` shows a QR code and "Waiting for your iPhone…".
2. The iPhone reads the QR through the Camera (universal link `https://gaffer.byescaleira.com/link?s=…&k=…`) or in Settings › Gaffer on the Web › Scan QR Code. The app asks whether it may show the data on this computer.
3. Within 2 seconds the page swaps the QR for the panel. Nothing is typed.
4. While the session is valid (24 hours), the app resends when the data changes and the page fetches the new version every 30 seconds.
5. "Disconnect" in the app deletes the packet on the bridge; "Sign out" on the page deletes the browser key and goes back to the QR.

## Encryption (version 2)

- **Page:** Web Crypto ECDH P-256 pair, non-exportable private key in IndexedDB (`gaffer-web`), 16-byte session ID (base64url). The QR carries `https://gaffer.byescaleira.com/link?s=<sessão>&k=<chave pública bruta>`.
- **App:** ephemeral ECDH P-256 pair per session; secret = x coordinate.
- **Key:** `HKDF-SHA256(segredo, sal = bytes da sessão, info = "gaffer-web:v2", 32 bytes)`.
- **Cipher:** AES-256-GCM, 12-byte nonce on each send, AAD = UTF-8 of the session ID; packet `{"v":2,"appKey","nonce","ciphertext"}` in base64.
- **Owner:** 32-byte `ownerToken` per session; the bridge keeps only the SHA-256.
- **Shared vector:** `docs/web-test-vector-v2.json`, generated by `node scripts/web-vector.mjs` (`bin/new-app` already runs it). Read by `site/web-crypto.test.mjs` and by the Swift test of the `GafferWeb` target. If the cipher changes: raise the `v` and the `info`, generate the vector again.

## Summary contract

The app encrypts a JSON with ordered keys. The summary's `v` is `1` and only gains new fields. Everything except `v` is optional: the page hides what is missing. **The web never recalculates anything:** the numbers and the ready-made texts (`title`, `label`, `detail`) come from the app, already translated in the summary's `locale`; the rest of the page follows its own `?locale=`.

```json
{
  "v": 1,
  "generatedAt": "2026-10-18T09:41:00Z",
  "locale": "en-US",
  "currency": "USD",
  "profile": { "name": "Dana", "initials": "DT", "color": "teal" },
  "period": { "start": "2026-10-01", "end": "2026-10-31", "today": "2026-10-17", "title": "October 2026" },
  "status": { "label": "On track", "tone": "positive" },
  "metrics": [ { "title": "Done", "value": 0.58, "format": "percent", "ratio": 0.58, "elapsed": 0.55, "tone": "positive", "detail": "7 of 12" } ],
  "daily": { "goal": 1, "format": "number", "points": [ { "date": "2026-10-01", "value": 1 } ] },
  "history": [ { "month": "2026-09", "value": 14 } ],
  "highlights": [ { "title": "Most active day", "value": "Tuesday", "detail": "2 items on average" } ],
  "groups": [ { "name": "Ideas", "symbol": "lightbulb", "color": "mustard", "value": 5, "target": 8, "format": "number" } ],
  "items": [ { "date": "2026-10-17", "title": "First idea", "group": { "name": "Ideas", "color": "mustard" }, "tags": ["Home"], "status": { "label": "Open", "tone": "warning" }, "value": 12.5, "format": "currency" } ],
  "upcoming": [ { "title": "Weekend plan", "date": "2026-10-20", "detail": "Plans", "color": "teal" } ]
}
```

- `format`: `number`, `percent` (0–1), `currency` (in the currency of `currency`) or text when the value is a string.
- `tone`: `positive`, `warning`, `negative` or `neutral` (a `neutral` item appears struck through, like canceled); colors by the palette names (`olive`, `rust`, `mustard`, `teal`, `denim`, `plum`, `brown`, `orange`).
- `metrics`: up to 4 KPIs at the top; `ratio` draws the bar and `elapsed` the period mark.
- `groups`: bars of `value` over `target` and the stacked share bar; without `groups`, the tab disappears.
- `items`: the table with search (title, group, tags), filter by `status.label` and by group, sorting by date or `value`; up to 300, the most recent.
- A section with no data is left out, never empty or zeroed. Scales equal to the app's.
- When specializing the app, rename `items`, `groups` and the navigation texts (`navItems`, `navGroups` in `site/web-strings.js`) to the domain, and keep the vector and the tests on both sides up to date.

## The bridge

`bridge/server.mjs` on `127.0.0.1:3110`, published by Caddy at `https://gaffer.byescaleira.com/bridge/` (`handle /bridge/*`). Everything in memory, owner by hash, 24 h, per-IP limits, CORS only for the site, pause `503 {"error":"paused"}`, internal control port `3111` only on the Docker network `gaffer-control` with `BRIDGE_ADMIN_TOKEN`. Details and runbook in `bridge/README.md`.

## In the app (to do when the feature comes in)

- Service target `GafferWeb` (link, cipher, packet, summary, bridge client, sessions in the Keychain) and a screen in `FeatureSettings/Web`, only on iPhone and iPad.
- Remote flag `web` (`FeatureFlag.web`, default on) and the `GafferWebBridgeURL` and `GafferWebsiteURL` keys in `Info.plist`.
- Entitlement `com.apple.developer.associated-domains` with `applinks:gaffer.byescaleira.com`.
- Swift test of the vector (`GafferKit/Tests/GafferWebTests/WebVector.swift`) reading `docs/web-test-vector-v2.json`.

## Local development and verification

- `node scripts/site-server.mjs` (or the `site` preview) serves the site and the bridge at `http://127.0.0.1:4173`; `/`, `/app`, `/link`, `/privacy` and `/bridge/health` respond as in production.
- `node --test bridge/server.test.mjs site/web-crypto.test.mjs` and `python3 scripts/site-i18n.py check` before each commit that touches the site or the bridge.
- End to end only on the physical iPhone: QR through the Camera and through the app, resend when data changes, expired session, "Disconnect", two browsers and a paused bridge.

## Publish

```sh
rsync -av --exclude '*.test.mjs' --exclude _upload site/ root@<vps>:/opt/gaffer-site/public/
curl -sI https://gaffer.byescaleira.com/.well-known/apple-app-site-association
```

The `apple-app-site-association` answers `200`, with no redirect, as long as there is a store version with `applinks:`.

## Privacy

With the feature on, a summary leaves the device end-to-end encrypted for the browser whose QR the iPhone read, stays up to 24 hours on the bridge and only opens in that browser. The App Store label stays "Data Not Collected".
