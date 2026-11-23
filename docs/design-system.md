# Design system

O `GafferDesignSystem` é o único lugar com valores visuais. As features usam só os tokens; número solto de espaçamento, raio, opacidade ou fonte nas features, no `AppShell` e no target do app é erro de lint (`design_token_*` em `.swiftlint.yml`). Os valores, componentes e regras completos estão na skill `byescaleira-sdd` (`references/design-tokens.md`, `design-components.md`, `motion-and-metal.md`, `adaptive-layout.md`).

## Tokens

| Grupo | Arquivo | Tokens |
| --- | --- | --- |
| Espaçamento | `Tokens/Spacing.swift` | `.spaceHairline` 2, `.space2XS` 4, `.spaceXS` 6, `.spaceS` 8, `.spaceM` 12, `.spaceL` 16, `.spaceInset` 20, `.spaceXL` 24, `.space2XL` 32 |
| Raio | `Tokens/Radius.swift` | `.radiusS` 8, `.radiusM` 16, `.radiusL` 22, `.radiusGroup` 26 |
| Opacidade | `Tokens/Opacity.swift` | `.opacityHidden` 0,02, `.opacityFill` 0,12, `.opacityTint` 0,2, `.opacitySoft` 0,35, `.opacityStrong` 0,8 |
| Tamanho | `Tokens/Size.swift` | `.badgeS` 28, `.badgeM` 36, `.badgeL` 44, `.badgeXL` 56, `.ring` 76, `.medallion` 112, `.barHeight` 10, `.rowHeight` 44 |
| Ícone | `Tokens/IconSize.swift` | `.icon(.xs/.s/.m/.l/.xl/.hero, weight:)` |
| Tipografia | `Tokens/Typography.swift`, `Tokens/Typography+Emphasis.swift` | `.amountHero`, `.amountTitle`, `.amountRow`, `.amountInput`, `.chipLabel`, `.rowTitle`, `.buttonLabel`, `.titleLarge`, `.titleMedium`, `.rowDetail`; ênfase em Bricolage Grotesque com `Font.emphasis(_:weight:)` |
| Trilhos | `Tokens/RailTokens.swift` | `.railListMargin` 16, `.railHeaderInset` 16, `.railRoom` 8 |

## Componentes que vieram do Fiscal

- `EdgeToEdgeRail` (`Layout/`): todo trilho ou carrossel horizontal vai de ponta a ponta da tela, com `.railSection()` na seção e `.railHeader()` no cabeçalho.
- `StatusCircle` (`Components/`): status de uma palavra (voto, turno, resultado) num círculo de tamanho fixo, tracejado quando ausente.
- `primaryButton()` (`Modifiers/ProminentButton.swift`): rótulo preto no escuro e branco no claro.
- Nada de `Picker` segmentado; filtros num `Menu` da toolbar com `badge` e `navigationSubtitle`; gráficos em Swift Charts.

## Cores

- Papéis do Enxame em `Styles/Color+Enxame.swift` (`Color.enxameTint`, `.enxameCyan`, `.enxamePositive`, `.enxameNegative`, `.enxameWarning`, `.enxamePro`), com claro, escuro e as variantes de contraste aumentado (7:1), conferidos contra o `tokens.json` pelo `build.mjs --check`.
- Todos os produtos usam o magenta da marca como `tint`; o Pro é ouro; os apps usam o fundo do sistema. O `appTint` padrão é o `enxameTint`, e a marca nunca faz o papel de negativo.
- Semânticas: `.positive`, `.negative`, `.warning`, `.info` (o ciano), `.pro`, `.companion`, `.disabled`.
- `Color.retro*` (`Styles/Color+Retro.swift`) é alias depreciado do papel equivalente e sai na 3.0.0 do design system; código novo não usa.
- Cor de destaque escolhida pela pessoa: `RetroColor` (26 cores) em `FeatureCore`, aplicada como `.tint` e `\.appTint`.

## Movimento e energia

`MotionBudget.isConstrained` (`Styles/MotionBudget.swift`) fica verdadeiro com o Modo Pouca Energia ou com o aparelho quente (`thermalState` sério ou crítico). Nesse estado, e com Reduzir movimento, nada repete: só o herói anima em loop no resto do tempo, e marcas e selos animam uma vez ao aparecer.

## Animações

Lottie de SF Symbols gerada por `scripts/animations.py` (sem fundo, camadas nomeadas pelos papéis do Enxame, 3 camadas por cena), embutida em `GafferResourceAnimation.swift` e tocada por `GafferAnimationView(_:isStill:)`: a entrada `intro` (quadros 0 a 45) uma vez, depois o ciclo `loop` (45 a 285) sem fim; com Reduzir movimento, `MotionBudget.isConstrained` ou `isStill`, o pôster (início do ciclo). O gerador para se o quadro 45 diferir do 285. Prévia em `scripts/animations-preview.html`; folha de quadros com `node scripts/animation-sheet.mjs <pasta>` e `animation-sheet.html`. Regras no manual `motion-and-lottie.md` §4.
