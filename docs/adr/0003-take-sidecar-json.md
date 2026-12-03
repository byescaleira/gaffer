# 0003. One versioned JSON sidecar per take

- **Estado:** Sem efeito desde [0007](0007-the-app-is-only-the-bridge.md)
- **Data:** 2026-11-24
- **Mudança:** [`GAF-001`](../../spdd/prompt/GAF-001-202611240855-[Feat]-camera-cinema-capture.md)

## Contexto

A edição acontece no Mac: o Claude monta e corrige a cor lendo o SSD. Os valores que o Gaffer travou no take (lente, ISO, obturador, kelvin, rede, perfil) são o que a correção de cor precisa, e não dá para tirá-los de forma confiável do `.mov`.

## Decisão

- Grave, ao lado de cada clipe, um `.json` com o mesmo nome (`A001_C003.mov` e `A001_C003.json`).
- O campo `format` vale `"gaffer.take.v1"`. Os campos são: `clip`, `reel`, `startedAt` (ISO 8601 com fuso), `durationSeconds`, `device`, `lensMillimeters`, `codec`, `colorSpace`, `width`, `height`, `framesPerSecond`, `slowMotion`, `shutterDenominator`, `iso`, `kelvin`, `tint`, `exposureBias`, `mainsHertz`, `mainsSource` (`location`, `timeZone` ou `manual`) e `audio`.
- Nunca grave a localização no arquivo.
- Campo novo entra sem quebrar o v1. Campo que muda de sentido cria o v2.
- Decisão do Rafael em 2026-11-24.

## Consequências

- O Mac lê o take sem o app.
- O formato vira um contrato público: muda só por ADR novo.

## Alternativas consideradas

- **Só os metadados do QuickTime no `.mov`:** mais difíceis de ler fora e limitados nas chaves.
