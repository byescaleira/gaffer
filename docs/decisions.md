# Decisions (history)

History of the decisions made before the ADRs, in order. This file receives no new entries: each new decision becomes an ADR in [adr/](adr/README.md) ([0001](adr/0001-record-architecture-decisions.md) explains why). The entries below stay in force until an ADR supersedes them.

## 2026-11-23: creation of Gaffer

- **Structure from the `byescaleira-sdd` template.** Thin Xcode project with a synchronized folder, `GafferKit` package with one target per feature (`FeatureHome`, `FeatureGuides`, `FeatureSettings`), `FeatureCore` for what is shared and `AppShell` as the only point that knows them all. It is Cashly's shape, so every new app comes out the same.
- **iOS, iPadOS, macOS and visionOS 27** with the same code, Swift 6 and `ENABLE_DEBUG_DYLIB = NO` (App Intents register in Debug).
- **Data in SwiftData with CloudKit** in the `iCloud.gaffer` container, off in the simulator, in its own `Gaffer.store` file in the app's Application Support; the `group.com.byescaleira` App Group is shared with the other apps and is kept only for the portrait and the widgets' `UserDefaults`.
- **Full design system** copied from Cashly, with tokens required by lint; no circular rings, toolbar without `.fill`, emphasis in Bricolage Grotesque and body in SF Pro (in place of `.fontDesign(.rounded)`, since 2026-10-26).
- **Ten languages** (en, pt-BR, es, de, fr, it, ja, ko, zh-Hans, ru) in a single catalog, all translated.
- **`Item` as a vertical example** (domain, data, Home, editor and tests) to show the full path; it is replaced by the first real entity.
- **No widget, subscription or onboarding at the start.** They come in when the product asks, following the skill's references (`platform-integrations.md`, `monetization.md`, `onboarding-and-guides.md`).
- **Store-ready from the start.** Forced update (`AppRelease` in CloudKit's public database, `AppUpdateModel`, `UpdateHoldModel`, blocking screen with Update and Export data, `app-release.json` cache; see `force-update.md`), what's new in Settings › About (`ReleaseNote`, `WhatsNewScreen`), showcase mode `-gaffer.developer.showcase YES` only in Debug, CloudKit schema initializer (`-GafferInitializeCloudSchema`, only on the device) and the "New Item" shortcut with the phrases in `AppShortcuts.xcstrings`.
- **Store prepared, no subscription code.** `Gaffer.storekit` with the "Gaffer Pro" group (monthly and annual, annual at level 1, 7 days free) tied to the `Production` scheme; `Sandbox` scheme without it; `GafferStoreTests` target hosted by the app, with the `StoreKit` plan, checking the catalog (`scripts/store-test.sh`). `FeatureStore` comes in following `monetization.md`.
- **UI tests in XCTest** in the `GafferUITests` target (`nonisolated` isolation, the only place without Swift Testing), with one launch test; `scripts/ui-test.sh`.
- **`scripts/audit.sh` skips** while the package does not have the `GafferAudit` executable (recipe in `tooling-and-ci.md`).
- **Audit exceptions (`.byescaleira-sdd.json › allow`).** `literal-color` holds in `GafferDesignSystem`, where the colors are defined, and in `GafferDesignSystemTests`, which tests `Color(hex:)` with color strings; `foreign-localization` holds in `GafferDomain/Localization`, which implements `String(appLocalized:)`.
