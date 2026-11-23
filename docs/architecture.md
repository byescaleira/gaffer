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
| `GafferDomain` | Entidades (`Item`), valores (`YearMonth`), protocolos de repositório, `GafferError`, `AppLanguage`/`String(appLocalized:)`, `RemoteFlag` | nada |
| `GafferData` | `GafferDatabase` (SwiftData + CloudKit `iCloud.gaffer`, arquivo `Gaffer.store` na Application Support do app, nunca no App Group), `GafferStore` (`@ModelActor`), entidades `@Model`, schema versionado, repositórios, `CloudKitFlagSource` | Domain |
| `GafferDesignSystem` | Tokens, estilos, modifiers, layouts e componentes sem regra de negócio | nada |
| `GafferResource` | Prévia do ícone e animações Lottie embutidas (`GafferResourceAnimation`) | nada |
| `FeatureCore` | `SessionModel`, navegação (`Route`, `AppSection`, `GafferNavigation`, `\.open`, `\.close`), `FeatureFlag`/`FeatureFlags`, guias (`Guide*`), `EmptyStateView`, `MonthPicker`, editor (`EditorStatus`, `EditorActions`, `editorLifecycle`), `errorAlert`, cores retrô, `GafferAnimationView` | Domain, DesignSystem, Resource, Lottie |
| `FeatureHome` | Início: herói, lista e estado vazio; editor de exemplo (`ItemEditorModel`) | Domain, DesignSystem, FeatureCore |
| `FeatureGuides` | `GuideScreen` e páginas dos tutoriais | Domain, DesignSystem, FeatureCore |
| `FeatureSettings` | Ajustes: Aparência (tema, cor de destaque), Idioma, Guias, Sobre, Desenvolvedor (flags) | Domain, DesignSystem, Resource, FeatureCore |
| `AppShell` | `GafferWindow`, `MainScreen`, `SectionStack`, `SectionScreen`, `RouteScreen`, `InspectorScreen`, `SplashScreen`/`LaunchProgress`, `DeepLinks`, `GafferServices` | todas as features |

`Item` é o exemplo vertical que nasce com o template (domínio → dados → feature → testes). Renomeie para a primeira entidade real ou remova quando ela existir.

## Links

| Link | Abre |
| --- | --- |
| `gaffer://home` | Início |
| `gaffer://items/new` | Editor de item novo |
| `gaffer://items/<id>` | Editor do item |
| `gaffer://settings` | Ajustes |

## Receita: nova feature

Siga `references/architecture.md › Receita: adicionar uma feature` da skill `byescaleira-sdd`: domínio, dados, target `Feature<Nome>` com model e telas, `Package.swift`, `Route`/`AppSection`, flag se não estiver pronta, testes e `TestableReference` no scheme `GafferKitTests`, textos nos 10 idiomas. A mudança começa pela análise e pelo REASONS Canvas em `spdd/` (ok do usuário antes do código), e as decisões duradouras, como o target novo, viram ADR em `docs/adr/`.
