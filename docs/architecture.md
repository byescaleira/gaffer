# Architecture

Gaffer follows the standard architecture of Rafael's apps (`byescaleira-sdd` skill, `references/architecture.md`): a thin Xcode project that opens the database and hands the window to the `GafferKit` package, with one target per feature. Features do not import each other; they navigate by asking `Route` for a `AppShell`. `@MainActor @Observable` models reach the screens through the `Environment`.

## Repository

```text
gaffer/
├── Gaffer.xcworkspace          projeto + pacote; scheme compartilhado GafferKitTests
├── Gaffer/
│   ├── Gaffer.xcodeproj        target Gaffer (pasta sincronizada); scheme Production
│   └── Gaffer/                 GafferApp.swift, Info.plist, entitlements, Assets, GafferIcon.icon, Localizable.xcstrings
├── GafferKit/                  Package.swift, Sources/<Target>, Tests/<Target>Tests
├── scripts/                     build, lint, format, test, strings, icons, animations, simulator
├── ci_scripts/                  Xcode Cloud
├── spdd/                        README.md (índice), analysis/, prompt/ (canvases), review/, requirements/
└── docs/                        constitution, adr/, evidence/, este arquivo, design-system, backlog, roadmap
```

## Targets

| Target | Responsibility | Depends on |
| --- | --- | --- |
| `GafferDomain` | Capture rules (`Capture/`), values (`YearMonth`), `Repositories` (empty until the first entity), `GafferError`, `AppLanguage`/`String(appLocalized:)`, `RemoteFlag` | nothing |
| `GafferData` | `GafferDatabase` (SwiftData + CloudKit `iCloud.gaffer`, file `Gaffer.store` in the app's Application Support, never in the App Group), `GafferStore` (`@ModelActor`), versioned schema (empty until the first entity), `CloudKitFlagSource` | Domain |
| `GafferDesignSystem` | Tokens, styles, modifiers, layouts and components with no business rule | nothing |
| `GafferResource` | Icon preview and embedded Lottie animations (`GafferResourceAnimation`) | nothing |
| `FeatureCore` | `SessionModel`, navigation (`GafferNavigation`: Settings sheet and guide; `\.close`), `CaptureSettings`, `FeatureFlag`/`FeatureFlags`, guides (`Guide*`), `EmptyStateView`, `MonthPicker`, editor (`EditorStatus`, `EditorActions`, `editorLifecycle`), `errorAlert`, retro colors, `GafferAnimationView` | Domain, DesignSystem, Resource, Lottie |
| `FeatureGuides` | `GuideScreen` and the tutorial pages | Domain, DesignSystem, FeatureCore |
| `FeatureSettings` | Settings: Recording, Light, Camera Control, Appearance (theme, accent color), Language, Guides, About, Developer (flags) | Domain, DesignSystem, Resource, FeatureCore |
| `AppShell` | `GafferWindow` (creates `CaptureSettings` and, on iOS, the `CameraModel`), `MainScreen` (root per platform: camera on iOS, `RecordsOnIPhoneView` on Mac and visionOS), `LocatedMains`, `CameraDevice`, `SplashScreen`/`LaunchProgress`, `DeepLinks`, `GafferServices` | all the features |

The template's `Item` example left in GAF-001 ([ADR 0002](adr/0002-camera-is-the-root-on-iphone.md)); the camera is the root on iPhone and new screens come in as Settings items or sheets.

## Links

| Link | Opens |
| --- | --- |
| `gaffer://` (any other path) | The root (closes Settings) |
| `gaffer://settings` | Settings (sheet on iPhone, Settings window on Mac, stack on visionOS) |

## Recipe: new feature

Follow `references/architecture.md › Receita: adicionar uma feature` from the `byescaleira-sdd` skill: domain, data, `Feature<Nome>` target with model and screens, `Package.swift`, entry through Settings or a sheet, a flag if it is not ready, tests and `TestableReference` in the `GafferKitTests` scheme, texts in the 10 languages. The change starts with the analysis and the REASONS Canvas in `spdd/` (the user's ok before code), and lasting decisions, like the new target, become an ADR in `docs/adr/`.
