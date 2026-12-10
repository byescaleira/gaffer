# DESIGN.md: byescaleira

This is byescaleira's visual contract for agents and tools that design screens (Claude Code, Open Design, the `ux-designer`). It is generated from `design-system/tokens.json` in the byescaleira-workspace repository. Do not edit it in the project: the value changes in the workspace, and `bin/design-system sync` brings the new copy.

## Overview

- **Apple native first.** In the apps, the background and lines are the system's; on the web, the Enxame cool background (`--background`) with cards (`--row`) on top, no shadow. The structure comes from the operating system, and the personality comes from the typography and from color with meaning.
- **One brand only.** All products use magenta (`--tint`) as the action color; there is no identity color per product (ADR 0009). The rest is this system.
- **The HIG comes before any token** in the apps: `List`, `Form`, sheets, tab bar and system glass.

## Colors

| Variable | Light | Dark | HC light | HC dark | Use |
| --- | --- | --- | --- | --- | --- |
| `--background` | `#f4f3f8` | `#08080c` |  |  | Page background on the web, cool and almost neutral. The Apple apps use the system background. |
| `--row` | `#ffffff` | `#16161d` |  |  | Cards and groups on the background, no shadow. |
| `--elevated` | `#fdfdff` | `#22222a` |  |  | Surface above the card: sheet, menu and popover. |
| `--label` | `#0b0b10` | `#f4f3f8` |  |  | Main text. |
| `--secondary` | `#5e5e6a` | `#9a9aa8` |  |  | Secondary text, captions and metadata. |
| `--separator` | `rgba(60, 60, 67, 0.18)` | `rgba(84, 84, 88, 0.6)` |  |  | Line between rows and the bar's border. |
| `--fill` | `rgba(120, 120, 128, 0.12)` | `rgba(118, 118, 128, 0.24)` |  |  | Secondary button and neutral pills. |
| `--on-color` | `#ffffff` | `#000000` |  |  | Text and icon on a solid color: white in light, black in dark. |
| `--on-tint` | `#ffffff` | `#000000` |  |  | Text of the main button on magenta. |
| `--night` | `#08080c` | `#16161d` |  |  | Dark highlight band, one per page. |
| `--night-label` | `#f4f3f8` | `#f4f3f8` |  |  | Text on the band. |
| `--night-secondary` | `#9a9aa8` | `#9a9aa8` |  |  | Secondary text on the band. |
| `--night-separator` | `rgba(84, 84, 88, 0.6)` | `rgba(84, 84, 88, 0.6)` |  |  | Line on the band. |
| `--night-tint` | `#ff6a84` | `#ff6a84` |  |  | Brand highlight on the band. |
| `--night-on-tint` | `#000000` | `#000000` |  |  | Text of the main button on the band. |
| `--night-on-color` | `#000000` | `#000000` |  |  | Icon on a solid color on the band. |
| `--night-fill` | `rgba(255, 255, 255, 0.16)` | `rgba(255, 255, 255, 0.16)` |  |  | Secondary button on the band. |
| `--night-positive` | `#51daa7` | `#51daa7` |  |  | Positive on the band. |
| `--night-warning` | `#fea754` | `#fea754` |  |  | Warning on the band. |
| `--tint` | `#cc134f` | `#ff6a84` | `#a4043c` | `#ff9eaa` | The brand: link, focus, main button. The same in all products. |
| `--cyan` | `#037a84` | `#2ad5e5` | `#055b63` | `#4ae9f9` | The second voice: information, tip and secondary highlight, in a small area. |
| `--positive` | `#067f5c` | `#51daa7` | `#045d42` | `#68eeba` | Positive, in use, done. |
| `--negative` | `#bd3403` | `#fe7550` | `#982700` | `#ffa289` | Negative, overrun, delete. Reddish orange, far from the brand magenta. |
| `--warning` | `#a45e02` | `#fea754` | `#7b4501` | `#ffc38f` | Warning. |
| `--pro` | `#8c6a05` | `#f9c647` | `#684e00` | `#ffd986` | Everything that is paid: the gold of Pro. |
| `--info` | `var(--cyan)` | `var(--cyan)` | | | Alias of --cyan. The second voice: information, tip and secondary highlight, in a small area. |

Deprecated, removed in 3.0.0: `--retro-mustard` → `--warning`, `--retro-orange` → `--negative`, `--retro-rust` → `--negative`, `--retro-olive` → `--positive`, `--retro-teal` → `--cyan`, `--retro-denim` → `--cyan`, `--retro-plum` → `--tint`, `--retro-brown` → `--pro`, `--retro-cream` → `--neutral-2`.

Rules:
- **Color only for meaning.** `--tint` is the brand magenta (link, focus, main button). `--cyan` (with the alias `--info`) is the second voice, in a small area. Positive is `--positive`, negative is `--negative` (reddish orange, never magenta), warning is `--warning` and everything paid is `--pro` (gold).
- **Brand and negative are never confused:** the build measures the distance between `--tint` and `--negative` in OKLab and fails below 0.07.
- **Increased contrast:** each role has the HC variant, at 7:1, used with `prefers-contrast: more` on the web and with Increase Contrast in the app.
- **Color is never the only signal.** The state also goes in text or an icon.
- **Contrast is measured, never estimated:** text at least 4.5:1 on each background and in each theme, icon on a solid color at 3:1. The measured table is in the `design-system` skill, `references/tokens.md`.
- **Chip only on `--row`.** The chip background is at 6% in light and 12% in dark on the web, and at 20% in the app.

## Typography

- `--font-body`: `system-ui, -apple-system, BlinkMacSystemFont, "Helvetica Neue", Arial, sans-serif`
- `--font-emphasis`: `"Bricolage Grotesque", var(--font-body)` (weights 200 800, width 75% 100%)

| Style | Family | Size | Weight | Use |
| --- | --- | --- | --- | --- |
| `body` | system | 17px | 400 | All running text, in the system font (SF Pro on Apple devices). |
| `brand` | Bricolage Grotesque | 20px | 700 | The name next to the icon in the bar (bs-brand). |
| `button` | Bricolage Grotesque | 17px | 700 | Label of the main and secondary button (bs-button). |
| `button-small` | Bricolage Grotesque | 15px | 700 | Label of the small button (bs-button small). |
| `chip` | system | 13px | 700 | Text of the state chip (bs-chip). |

Rules:
- **Body in the system font** (SF Pro on Apple devices), without serving SF through `@font-face`.
- **Bricolage Grotesque only for emphasis:** titles, brand, buttons and highlighted numbers. Large titles use 800, width 92% and -0.035em.
- **Never rounded, condensed, mono or black SF, and no third font.** In the app, Bricolage goes in `.ttf`; on the web, in `.woff2`.

## Spacing and radius

| Variable | Value | Use |
| --- | --- | --- |
| `--space-hairline` | 2px | Space; in the app, .spaceHairline. |
| `--space-2xs` | 4px | Space; in the app, .space2XS. |
| `--space-xs` | 6px | Space; in the app, .spaceXS. |
| `--space-s` | 8px | Space; in the app, .spaceS. |
| `--space-m` | 12px | Space; in the app, .spaceM. |
| `--space-l` | 16px | Space; in the app, .spaceL. |
| `--space-inset` | 20px | Space; in the app, .spaceInset. |
| `--space-xl` | 24px | Space; in the app, .spaceXL. |
| `--space-2xl` | 32px | Space; in the app, .space2XL. |
| `--space-3xl` | 48px | Web-only space (between sections). |
| `--space-section` | 120px | Web-only space (between sections). |
| `--radius-s` | 8px | Radius; in the app, .radiusS. |
| `--radius-m` | 16px | Radius; in the app, .radiusM. |
| `--radius-l` | 22px | Radius; in the app, .radiusL. |
| `--radius-group` | 28px | Row group: 28 on the web, 26 in the app (.radiusGroup). |
| `--radius-pill` | 999px | Pill: buttons and chips. |
| `--target` | 44px | Minimum touch and click target. |
| `--button-height` | 50px | Height of the main button. |
| `--page` | 1180px | Maximum page width. |
| `--readable` | 680px | Maximum width of running text. |
| `--nav-height` | 56px | Minimum height of the bar. |

Rules:
- **Space, radius and size only through tokens**, never a loose value.
- **Touch and click target of at least 44**, and the main button at 50.
- **The group radius is 26 in the app and 28 on the web.**

## Components

- **Web:** the `bs-*` components (`bs-nav`, `bs-brand`, `bs-button`, `bs-chip`, `bs-card`, `bs-group` with `bs-row`, `bs-badge`, `bs-night`), with the anatomy in the `design-system` skill, `references/components.md`.
- **Apple apps:** the app's design system components (`primaryButton()`, `Chip`, `SymbolBadge`, `EmptyStateView`, `GuideSheet`, `ProgressBar`) and the screen recipes of the `byescaleira-sdd` skill (`screen-recipes.md`, `design-components.md`).
- **The states of each screen** (empty, loading, error, no permission, offline) follow the `ux.md` of the `sdd` skill.

## Do and don't

- **Do:** one main action per screen; real previews with the app's components; a continuous list in `List` (app) or a flat list (web and macOS).
- **Do:** respect Reduce Motion. Motion is optional and cancelable, animates only `transform` and `opacity`, and the content appears without animation.
- **Do:** glass (Liquid Glass) only on the controls layer, like the bar. Never on the content.
- **Don't:** gradient, purple, glow, permanent dark background, pill above the title, a title word in another color, shadow on a card, progress ring, invented number or testimonial.
- **Don't:** paper color as decoration or `--retro-*`, which are deprecated and removed in 3.0.0. For background, border and state, use the `--brand-*`, `--cyan-*` and `--neutral-*` scales.

## Platforms

| Platform | What changes |
| --- | --- |
| Web | Enxame cool background, `bs-*` components, chips at 6% and 12%, group radius 28, font in woff2, flat list |
| iPhone and iPad | System background and lines, roles in Swift (`Color.enxameTint` and the others, with Increase Contrast) in `GafferDesignSystem`, chips at 20%, group radius 26, inset group |
| Mac | Flat list, `Form .grouped`, commands in the menu bar |
| visionOS and Apple TV | System glass; on TV, only content consumption and visible focus |

## Sources

- The design system in Open Design: the `user:byescaleira` package, generated in `design-system/opendesign/byescaleira/` and installed with `bin/design-system opendesign install`.
- The workspace's `design-system` skill: the principles, the components, the web, the brand and the measured tokens.
- The `byescaleira-sdd` skill: `design-tokens.md`, `design-components.md`, `screen-recipes.md`, `adaptive-layout.md` and `accessibility.md`.
- The `sdd` skill: the `ux.md`, with the states and the flows.
