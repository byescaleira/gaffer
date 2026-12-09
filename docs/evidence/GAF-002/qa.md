# GAF-002 · QA da ponte com o Mac

Roteiro manual no iPhone 17 Pro Max físico com o Mac na mesma rede Wi‑Fi. App do branch `feature/bridge-only` (commit `4dc1de8`): só a ponte, sem a câmera ([ADR 0007](../../adr/0007-the-app-is-only-the-bridge.md)).

## 2026-12-03

| Passo | Resultado | Evidência |
| --- | --- | --- |
| O iPhone abre direto na tela da ponte, sem câmera | passou | Instalado pelo `scripts/device.sh` e aberto pelo Rafael |
| O SSD ligado ao iPhone é detectado sem o motor da câmera | passou | O interruptor "Serve to the Mac" ficou disponível |
| O Mac pareia e monta o SSD em `~/GafferSSD` | passou | `192.168.1.131:/gaffer on ~/GafferSSD (nfs)`, NFSv3 por TCP, `rsize` e `wsize` de 1 MB |
| O Mac lista o SSD inteiro, incluindo os vídeos do Osmo Pocket 3 | passou | 931 GiB no volume, 540 GiB livres; clipes `DJI_*_D.MP4` em HEVC 10 bits 4K |
| Leitura sequencial pelo Wi‑Fi | passou | 512 MB em 15,0 s: **35,9 MB/s** |
| Gravação sequencial pelo Wi‑Fi (arquivo temporário, apagado depois) | passou | 256 MB em 9,8 s: **27,4 MB/s** |

**Leitura dos números:** o maior clipe do Pocket 3 no SSD (4K, 23,976 fps, 44 min) tem 52 Mbit/s, cerca de 6,5 MB/s, segundo o `ffprobe`. O Wi‑Fi toca esse clipe com folga de uns 5×, e cabem duas ou três faixas ao mesmo tempo antes do cache do Resolve começar a disputar a banda. O Acesso Pessoal do iPhone ou o cabo devem dar mais; isso não foi medido nesta rodada.

## Não verificado nesta rodada

- O Acesso Pessoal e o cabo.
- Tirar o SSD ou o iPhone da rede com o volume montado. A montagem é `hard`, então o Finder e o Resolve podem travar até o iPhone voltar (pendência aberta da fase).
- A aba Takes e o teste de velocidade no app do Mac: eles leem só os JSON de take da câmera do Gaffer e ficam vazios com os clipes do Pocket 3.
- O projeto do Resolve com cache, galeria e renders no SSD.
