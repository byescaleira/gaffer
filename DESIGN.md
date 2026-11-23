# DESIGN.md: byescaleira

Este é o contrato visual da byescaleira para agentes e ferramentas que desenham telas (Claude Code, Open Design, o `ux-designer`). Ele é gerado de `design-system/tokens.json` no repositório byescaleira-workspace. Não o edite no projeto: o valor muda no workspace, e o `bin/design-system sync` traz a cópia nova.

## Overview

- **Nativo Apple primeiro.** Nos apps, o fundo e as linhas são os do sistema; na web, o fundo frio do Enxame (`--background`) e cartões (`--row`) por cima, sem sombra. A estrutura é do sistema operacional, e a personalidade vem da tipografia e da cor com significado.
- **Uma marca só.** Todos os produtos usam o magenta (`--tint`) como cor de ação; não há cor de identidade por produto (ADR 0009). O resto é este sistema.
- **A HIG vem antes de qualquer token** nos apps: `List`, `Form`, folhas, barra de abas e vidro do sistema.

## Colors

| Variável | Claro | Escuro | HC claro | HC escuro | Uso |
| --- | --- | --- | --- | --- | --- |
| `--background` | `#f4f3f8` | `#08080c` |  |  | Fundo da página na web, frio e quase neutro. Os apps Apple usam o fundo do sistema. |
| `--row` | `#ffffff` | `#16161d` |  |  | Cartões e grupos sobre o fundo, sem sombra. |
| `--elevated` | `#fdfdff` | `#22222a` |  |  | Superfície acima do cartão: folha, menu e popover. |
| `--label` | `#0b0b10` | `#f4f3f8` |  |  | Texto principal. |
| `--secondary` | `#5e5e6a` | `#9a9aa8` |  |  | Texto secundário, legendas e metadados. |
| `--separator` | `rgba(60, 60, 67, 0.18)` | `rgba(84, 84, 88, 0.6)` |  |  | Fio entre linhas e a borda da barra. |
| `--fill` | `rgba(120, 120, 128, 0.12)` | `rgba(118, 118, 128, 0.24)` |  |  | Botão secundário e pílulas neutras. |
| `--on-color` | `#ffffff` | `#000000` |  |  | Texto e ícone sobre uma cor cheia: branco no claro, preto no escuro. |
| `--on-tint` | `#ffffff` | `#000000` |  |  | Texto do botão principal sobre o magenta. |
| `--night` | `#08080c` | `#16161d` |  |  | Faixa escura de destaque, uma por página. |
| `--night-label` | `#f4f3f8` | `#f4f3f8` |  |  | Texto na faixa. |
| `--night-secondary` | `#9a9aa8` | `#9a9aa8` |  |  | Texto secundário na faixa. |
| `--night-separator` | `rgba(84, 84, 88, 0.6)` | `rgba(84, 84, 88, 0.6)` |  |  | Fio na faixa. |
| `--night-tint` | `#ff6a84` | `#ff6a84` |  |  | Destaque da marca na faixa. |
| `--night-on-tint` | `#000000` | `#000000` |  |  | Texto do botão principal na faixa. |
| `--night-on-color` | `#000000` | `#000000` |  |  | Ícone sobre cor cheia na faixa. |
| `--night-fill` | `rgba(255, 255, 255, 0.16)` | `rgba(255, 255, 255, 0.16)` |  |  | Botão secundário na faixa. |
| `--night-positive` | `#51daa7` | `#51daa7` |  |  | Positivo na faixa. |
| `--night-warning` | `#fea754` | `#fea754` |  |  | Atenção na faixa. |
| `--tint` | `#cc134f` | `#ff6a84` | `#a4043c` | `#ff9eaa` | A marca: link, foco, botão principal. Igual em todos os produtos. |
| `--cyan` | `#037a84` | `#2ad5e5` | `#055b63` | `#4ae9f9` | A segunda voz: informação, dica e destaque secundário, em pouca área. |
| `--positive` | `#067f5c` | `#51daa7` | `#045d42` | `#68eeba` | Positivo, em uso, concluído. |
| `--negative` | `#bd3403` | `#fe7550` | `#982700` | `#ffa289` | Negativo, estouro, apagar. Laranja-avermelhado, longe do magenta da marca. |
| `--warning` | `#a45e02` | `#fea754` | `#7b4501` | `#ffc38f` | Atenção. |
| `--pro` | `#8c6a05` | `#f9c647` | `#684e00` | `#ffd986` | Tudo que é pago: o ouro do Pro. |
| `--info` | `var(--cyan)` | `var(--cyan)` | | | Alias de --cyan. A segunda voz: informação, dica e destaque secundário, em pouca área. |

Depreciadas, saem na 3.0.0: `--retro-mustard` → `--warning`, `--retro-orange` → `--negative`, `--retro-rust` → `--negative`, `--retro-olive` → `--positive`, `--retro-teal` → `--cyan`, `--retro-denim` → `--cyan`, `--retro-plum` → `--tint`, `--retro-brown` → `--pro`, `--retro-cream` → `--neutral-2`.

Regras:
- **Cor só para significado.** `--tint` é o magenta da marca (link, foco, botão principal). `--cyan` (com o alias `--info`) é a segunda voz, em pouca área. Positivo é `--positive`, negativo `--negative` (laranja-avermelhado, nunca o magenta), atenção `--warning` e tudo que é pago `--pro` (ouro).
- **Marca e negativo nunca se confundem:** o build mede a distância entre `--tint` e `--negative` em OKLab e reprova abaixo de 0,07.
- **Contraste aumentado:** cada papel tem a variante HC, com 7:1, usada com `prefers-contrast: more` na web e com Aumentar contraste no app.
- **A cor nunca é o único sinal.** O estado vai também em texto ou ícone.
- **O contraste é medido, nunca estimado:** texto com pelo menos 4,5:1 em cada fundo e em cada tema, ícone sobre cor cheia com 3:1. A tabela medida está na skill `design-system`, `references/tokens.md`.
- **Chip só sobre `--row`.** O fundo do chip fica a 6% no claro e 12% no escuro na web, e a 20% no app.

## Typography

- `--font-body`: `system-ui, -apple-system, BlinkMacSystemFont, "Helvetica Neue", Arial, sans-serif`
- `--font-emphasis`: `"Bricolage Grotesque", var(--font-body)` (pesos 200 800, largura 75% 100%)

| Estilo | Família | Tamanho | Peso | Uso |
| --- | --- | --- | --- | --- |
| `body` | sistema | 17px | 400 | Todo texto corrido, na fonte do sistema (SF Pro nos aparelhos Apple). |
| `brand` | Bricolage Grotesque | 20px | 700 | O nome ao lado do ícone na barra (bs-brand). |
| `button` | Bricolage Grotesque | 17px | 700 | Rótulo do botão principal e do secundário (bs-button). |
| `button-small` | Bricolage Grotesque | 15px | 700 | Rótulo do botão pequeno (bs-button small). |
| `chip` | sistema | 13px | 700 | Texto do chip de estado (bs-chip). |

Regras:
- **Corpo na fonte do sistema** (SF Pro nos aparelhos Apple), sem servir a SF por `@font-face`.
- **Bricolage Grotesque só na ênfase:** títulos, marca, botões e números em destaque. Os títulos grandes usam 800, largura 92% e -0,035em.
- **Nunca SF arredondada, condensada, mono ou black, nem uma terceira fonte.** No app, a Bricolage vai em `.ttf`; na web, em `.woff2`.

## Spacing and radius

| Variável | Valor | Uso |
| --- | --- | --- |
| `--space-hairline` | 2px | Espaço; no app, .spaceHairline. |
| `--space-2xs` | 4px | Espaço; no app, .space2XS. |
| `--space-xs` | 6px | Espaço; no app, .spaceXS. |
| `--space-s` | 8px | Espaço; no app, .spaceS. |
| `--space-m` | 12px | Espaço; no app, .spaceM. |
| `--space-l` | 16px | Espaço; no app, .spaceL. |
| `--space-inset` | 20px | Espaço; no app, .spaceInset. |
| `--space-xl` | 24px | Espaço; no app, .spaceXL. |
| `--space-2xl` | 32px | Espaço; no app, .space2XL. |
| `--space-3xl` | 48px | Espaço só da web (entre seções). |
| `--space-section` | 120px | Espaço só da web (entre seções). |
| `--radius-s` | 8px | Raio; no app, .radiusS. |
| `--radius-m` | 16px | Raio; no app, .radiusM. |
| `--radius-l` | 22px | Raio; no app, .radiusL. |
| `--radius-group` | 28px | Grupo de linhas: 28 na web, 26 no app (.radiusGroup). |
| `--radius-pill` | 999px | Pílula: botões e chips. |
| `--target` | 44px | Alvo mínimo de toque e de clique. |
| `--button-height` | 50px | Altura do botão principal. |
| `--page` | 1180px | Largura máxima da página. |
| `--readable` | 680px | Largura máxima do texto corrido. |
| `--nav-height` | 56px | Altura mínima da barra. |

Regras:
- **Espaço, raio e tamanho só por token**, nunca valor solto.
- **Alvo de toque e de clique de pelo menos 44**, e o botão principal com 50.
- **O raio do grupo é 26 no app e 28 na web.**

## Components

- **Web:** os componentes `bs-*` (`bs-nav`, `bs-brand`, `bs-button`, `bs-chip`, `bs-card`, `bs-group` com `bs-row`, `bs-badge`, `bs-night`), com a anatomia na skill `design-system`, `references/components.md`.
- **Apps Apple:** os componentes do design system do app (`primaryButton()`, `Chip`, `SymbolBadge`, `EmptyStateView`, `GuideSheet`, `ProgressBar`) e as receitas de tela da skill `byescaleira-sdd` (`screen-recipes.md`, `design-components.md`).
- **Os estados de cada tela** (vazio, carregando, erro, sem permissão, offline) seguem o `ux.md` da skill `sdd`.

## Do and don't

- **Faça:** uma ação principal por tela; prévias reais com os componentes do app; lista contínua em `List` (app) ou lista plana (web e macOS).
- **Faça:** respeite Reduzir movimento. O movimento é opcional e cancelável, anima só `transform` e `opacity`, e o conteúdo aparece sem animação.
- **Faça:** o vidro (Liquid Glass) só na camada de controles, como a barra. Nunca no conteúdo.
- **Não faça:** gradiente, roxo, brilho, fundo escuro permanente, pílula acima do título, palavra do título em outra cor, sombra em cartão, anel de progresso, número ou depoimento inventado.
- **Não faça:** cor de papel como decoração nem `--retro-*`, que estão depreciadas e saem na 3.0.0. Para fundo, borda e estado, use as escalas `--brand-*`, `--cyan-*` e `--neutral-*`.

## Platforms

| Plataforma | O que muda |
| --- | --- |
| Web | Fundo frio do Enxame, componentes `bs-*`, chips a 6% e 12%, raio do grupo 28, fonte em woff2, lista plana |
| iPhone e iPad | Fundo e linhas do sistema, papéis em Swift (`Color.enxameTint` e os outros, com Aumentar contraste) no `GafferDesignSystem`, chips a 20%, raio do grupo 26, grupo inset |
| Mac | Lista plana, `Form .grouped`, comandos na barra de menus |
| visionOS e Apple TV | Vidro do sistema; na TV, só consumo de conteúdo e foco visível |

## Sources

- O design system no Open Design: o pacote `user:byescaleira`, gerado em `design-system/opendesign/byescaleira/` e instalado com `bin/design-system opendesign install`.
- A skill `design-system` do workspace: os princípios, os componentes, a web, a marca e os tokens medidos.
- A skill `byescaleira-sdd`: `design-tokens.md`, `design-components.md`, `screen-recipes.md`, `adaptive-layout.md` e `accessibility.md`.
- A skill `sdd`: o `ux.md`, com os estados e os fluxos.
