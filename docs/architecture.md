# Arquitetura

O Gaffer segue a arquitetura padrão dos apps do Rafael (skill `byescaleira-sdd`, `references/architecture.md`): um projeto Xcode fino que abre o banco e entrega a janela ao pacote `GafferKit`, com um target por feature. As features não se importam; navegam pedindo uma `Route` ao `AppShell`. Models `@MainActor @Observable` chegam às telas pelo `Environment`.

## Repositório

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

| Target | Responsabilidade | Depende de |
| --- | --- | --- |
| `GafferDomain` | Regras de captura (`Capture/`), valores (`YearMonth`), `Repositories` (vazio até a primeira entidade), `GafferError`, `AppLanguage`/`String(appLocalized:)`, `RemoteFlag` | nada |
| `GafferData` | `GafferDatabase` (SwiftData + CloudKit `iCloud.gaffer`, arquivo `Gaffer.store` na Application Support do app, nunca no App Group), `GafferStore` (`@ModelActor`), schema versionado (vazio até a primeira entidade), `CloudKitFlagSource` | Domain |
| `GafferDesignSystem` | Tokens, estilos, modifiers, layouts e componentes sem regra de negócio | nada |
| `GafferResource` | Prévia do ícone e animações Lottie embutidas (`GafferResourceAnimation`) | nada |
| `FeatureCore` | `SessionModel`, navegação (`GafferNavigation`: folha de Ajustes e guia; `\.close`), `CaptureSettings`, `FeatureFlag`/`FeatureFlags`, guias (`Guide*`), `EmptyStateView`, `MonthPicker`, editor (`EditorStatus`, `EditorActions`, `editorLifecycle`), `errorAlert`, cores retrô, `GafferAnimationView` | Domain, DesignSystem, Resource, Lottie |
| `FeatureGuides` | `GuideScreen` e páginas dos tutoriais | Domain, DesignSystem, FeatureCore |
| `FeatureSettings` | Ajustes: Gravação, Luz, Camera Control, Aparência (tema, cor de destaque), Idioma, Guias, Sobre, Desenvolvedor (flags) | Domain, DesignSystem, Resource, FeatureCore |
| `AppShell` | `GafferWindow` (cria `CaptureSettings` e, no iOS, o `CameraModel`), `MainScreen` (raiz por plataforma: câmera no iOS, `RecordsOnIPhoneView` no Mac e no visionOS), `LocatedMains`, `CameraDevice`, `SplashScreen`/`LaunchProgress`, `DeepLinks`, `GafferServices` | todas as features |

O exemplo `Item` do template saiu na GAF-001 ([ADR 0002](adr/0002-camera-is-the-root-on-iphone.md)); a câmera é a raiz no iPhone e telas novas entram como itens dos Ajustes ou folhas.

## Links

| Link | Abre |
| --- | --- |
| `gaffer://` (qualquer outro caminho) | A raiz (fecha os Ajustes) |
| `gaffer://settings` | Ajustes (folha no iPhone, janela de Ajustes no Mac, pilha no visionOS) |

## Receita: nova feature

Siga `references/architecture.md › Receita: adicionar uma feature` da skill `byescaleira-sdd`: domínio, dados, target `Feature<Nome>` com model e telas, `Package.swift`, entrada pelos Ajustes ou por uma folha, flag se não estiver pronta, testes e `TestableReference` no scheme `GafferKitTests`, textos nos 10 idiomas. A mudança começa pela análise e pelo REASONS Canvas em `spdd/` (ok do usuário antes do código), e as decisões duradouras, como o target novo, viram ADR em `docs/adr/`.
