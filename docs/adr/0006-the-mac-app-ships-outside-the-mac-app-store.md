# 0006. The Mac app ships outside the Mac App Store

- **Estado:** Proposto. A distribuição se decide na fase 8 (loja); até lá o app do Mac de desenvolvimento roda sem App Sandbox para poder montar o SSD
- **Data:** 2026-11-24
- **Mudança:** [`GAF-002`](../../spdd/prompt/GAF-002-202611241725-[Feat]-bridge-mac-bridge.md)

## Contexto

O lado Mac da ponte monta o SSD por `mount_nfs`. Um app no App Sandbox não pode executar `mount_nfs`, e o NetFS dentro do sandbox não prova que monta NFSv3 sem cache e sem prompt.

## Decisão

- O app do Mac sai do App Sandbox e é distribuído com Developer ID, notarizado, fora da Mac App Store.
- O app do iPhone segue na App Store.

## Consequências

- O Mac monta sem sudo e sem cache.
- A distribuição do Mac é por download (site ou TestFlight do Mac não se aplica), com atualização própria.
- Se a Mac App Store vier a importar, estudar NetFS num ADR novo.

## Alternativas consideradas

- **Mac App Store com NetFS:** não provado.
- **Só instruções de terminal, sem app do Mac:** perde o pareamento, o selo do disco e o Resolve.
