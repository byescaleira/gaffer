# 0005. The iPhone serves the SSD to the Mac

- **Estado:** Aceito (canvas do GAF-002, "Pode gerar", 24/11)
- **Data:** 2026-11-24
- **Mudança:** [`GAF-002`](../../spdd/prompt/GAF-002-202611241725-[Feat]-bridge-mac-bridge.md)

## Contexto

O SSD fica na porta do iPhone, e a edição acontece no Mac, no DaVinci Resolve dirigido pelo Claude Code. O Mac não pode guardar a mídia nem o cache. No Postal (PST-046, ADR 0051 de lá), o NFSv3 foi medido: sem cache no Mac, 83 MB/s pelo hotspot, e o Resolve renderizando no SSD pela rede.

## Decisão

- O iPhone serve só a pasta do Gaffer no SSD, por NFSv3 e MOUNT numa porta TCP, a 2049, com o servidor portado do Postal e sem dependência.
- Só um Mac pareado por vez.
  - O pareamento é por um canal de controle Bonjour (`_gaffer-bridge._tcp`), com um código de 6 dígitos que aparece nos dois aparelhos e é confirmado no iPhone.
  - O NFS aceita só o endereço do Mac pareado.
- A ponte pausa durante o take (`NFS3ERR_JUKEBOX`).

## Consequências

- O Mac edita sem crescer o próprio disco.
- O NFSv3 não tem cifra: a defesa é o pareamento, o endereço fixo, o hotspot e o Parar.
- O iOS pode encerrar a tarefa contínua; o app avisa.

## Alternativas consideradas

- **WebDAV:** enche o Mac com cache.
- **SMB:** usuário e senha, e uma dependência grande.
- **O primeiro Mac que chega, sem código** (Postal): fraco numa rede compartilhada.
