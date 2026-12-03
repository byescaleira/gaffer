# 0002. Camera is the root on iPhone

- **Estado:** Substituído por [0007](0007-the-app-is-only-the-bridge.md)
- **Data:** 2026-11-24
- **Mudança:** [`GAF-001`](../../spdd/prompt/GAF-001-202611240855-[Feat]-camera-cinema-capture.md)

## Contexto

O template abre numa `TabView` com Início e Ajustes, e traz o exemplo `Item`. O Gaffer é um app de câmera: as referências (Kino, Final Cut Camera, Blackmagic Camera) abrem direto no visor. A câmera com Apple Log 2 só existe no iPhone 17 Pro ou mais novo. O Mac e o visionOS fazem parte do template.

## Decisão

- No iPhone, a raiz é a tela da câmera em tela cheia. Os Ajustes abrem numa folha pela engrenagem.
- No visionOS, a raiz é um estado só, "Gaffer records on iPhone", com os Ajustes e as guias. No Mac, o mesmo estado vale até a fase 2, quando o app do Mac vira o lado Mac da Ponte com o Mac (decisão de 24/11).
- A captura mora em dois targets novos: `GafferCapture` (AVFoundation, só iOS) e `FeatureCamera` (tela e model).
- O código vem portado do Postal, sem dependência entre os repositórios.
- Saem do template a `TabView` de seções, o `FeatureHome`, o `Item` (domínio, SwiftData, repositório) e o `NewItemIntent`.

## Consequências

- O primeiro take sai sem navegação.
- Telas futuras entram como itens dos Ajustes ou como folhas, não como abas.
- O `GafferSchema` perde a entidade do exemplo antes de existir dado de alguém.

## Alternativas consideradas

- **Manter as abas:** atrasa o primeiro take.
- **Depender do pacote do Postal:** acopla dois repositórios independentes.
