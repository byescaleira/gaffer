# 0007. The app is only the bridge

- **Estado:** Aceito
- **Data:** 2026-12-03
- **Mudança:** [`GAF-002`](../../spdd/prompt/GAF-002-202611241725-[Feat]-bridge-mac-bridge.md)

## Contexto

O Gaffer nasceu como câmera de cinema no iPhone (GAF-001) com a ponte do SSD para o Mac como fase 2 (GAF-002). Na viagem, o Rafael grava só com o Osmo Pocket 3 em D-Log M. A câmera do iPhone deixou de ser usada; a ponte que serve o SSD ao Mac para editar continua sendo o que importa. Decisão do Rafael em 2026-12-03: "Só a ponte", removendo o código da câmera com uma tag para recuperar.

## Decisão

- O Gaffer é só a ponte: no iPhone, a raiz é a tela da ponte com os Ajustes; no Mac, o lado Mac da ponte; no visionOS, os Ajustes.
- Saem os targets `GafferCapture` e `FeatureCamera`, seus testes, a raiz da câmera, a localização para a rede elétrica e as permissões de câmera, microfone e localização.
- A ponte detecta o SSD sozinha, por `AVExternalStorageDeviceDiscoverySession`, sem depender do motor da câmera.
- O código da câmera fica recuperável pela tag local `camera-last` (commit `f46b917`).

## Consequências

- O app pede menos permissões e tem menos código para manter.
- A ponte deixa de pausar durante um take, porque não há mais take no iPhone.
- Substitui o [ADR 0002](0002-camera-is-the-root-on-iphone.md); os ADRs [0003](0003-take-sidecar-json.md) e [0004](0004-location-only-for-mains-frequency.md) ficam sem efeito.
- As fases de câmera do roadmap (1 e 3 a 7) saem; `GAF-001` fica como histórico.

## Alternativas consideradas

- **Manter a câmera escondida:** código e permissões sem uso, que a revisão da loja questionaria.
- **Mover a câmera para outro repositório:** ninguém vai usá-la agora; a tag basta para recuperar.
