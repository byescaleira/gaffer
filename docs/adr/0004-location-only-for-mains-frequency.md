# 0004. Location only for the mains frequency

- **Estado:** Sem efeito desde [0007](0007-the-app-is-only-the-bridge.md)
- **Data:** 2026-11-24
- **Mudança:** [`GAF-001`](../../spdd/prompt/GAF-001-202611240855-[Feat]-camera-cinema-capture.md)

## Contexto

O obturador sem cintilação depende da rede elétrica: 50 Hz ou 60 Hz. O fuso acerta quase todos os países. O Japão é a exceção: leste 50 Hz, oeste 60 Hz, no mesmo fuso. O Rafael escolheu a localização em 2026-11-24.

## Decisão

- Peça a localização "durante o uso" na primeira abertura, com uma guia que diz para que serve.
- Use uma leitura de precisão reduzida, só para a rede elétrica, calculada no aparelho, sem geocodificação reversa (nenhuma coordenada sai do iPhone).
- No Japão: longitude a partir de 138,5° E dá 50 Hz; abaixo disso, 60 Hz.
- Fora do Japão: o fuso decide. 60 Hz nas Américas, exceto a lista de 50 Hz herdada do Postal. 60 Hz também em Seul, Taipé, Manila, Riade e Honolulu. O resto é 50 Hz.
- Localização negada: vale o fuso. 50 Hz e 60 Hz ficam à mão nos Ajustes.
- A localização nunca entra no take, nem em log, nem sai do aparelho.

## Consequências

- O rótulo de privacidade continua "Dados não coletados".
- O `Info.plist` ganha `NSLocationWhenInUseUsageDescription` nos 10 idiomas.

## Alternativas consideradas

- **Só o fuso:** sem dado novo, mas erra o oeste do Japão.
- **Geocodificação reversa:** acerta a província, mas manda a coordenada para fora do aparelho.
