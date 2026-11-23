# 0001. Registrar decisões em ADRs

- **Estado:** Aceito
- **Data:** 2026-11-23
- **Mudança:** nenhuma

## Contexto

O Gaffer nasceu do template do plugin `byescaleira-workspace`, que trazia um único `docs/decisions.md` em ordem cronológica. Num arquivo único, as decisões se misturam, ficam longas e não dizem quais ainda valem; agentes sem contexto precisam ler tudo para achar a regra atual. O repositório segue o SPDD: cada mudança tem a análise e o REASONS Canvas em `spdd/`, que dizem o que o código faz e por quê naquela mudança; a decisão que vale além de uma mudança precisa de um lugar próprio, estável e com estado.

## Decisão

- Registre cada decisão de arquitetura, dados, dependências, plataforma, monetização ou exceção da auditoria num ADR em `docs/adr/NNNN-<titulo>.md`, a partir do modelo [0000-template.md](0000-template.md), e acrescente a linha no [índice](README.md).
- Um ADR por decisão, curto, em pt-BR, com título de arquivo em inglês.
- ADR aceito não é reescrito: quando a decisão muda, um ADR novo o substitui e o antigo ganha o estado **Substituído por NNNN**.
- O `docs/decisions.md` fica como histórico do que foi decidido antes deste ADR e não recebe entradas novas.

## Consequências

- Cada decisão tem um link estável, citável em análises, canvases (seção Approach), commits e revisões.
- O estado de cada decisão (Proposto, Aceito, Substituído) fica explícito; o ADR nasce Proposto com o canvas e vira Aceito com o ok do canvas.
- Toda mudança com decisão que vale além dela inclui o ADR no mesmo commit; a revisão contra o canvas (`spdd-code-review`) confere isso.

## Alternativas consideradas

- **Continuar só com `docs/decisions.md`:** simples, mas mistura decisões vivas e substituídas e cresce sem índice.
- **Decisões só nas mensagens de commit ou nos canvases:** ficam presas a uma mudança, somem do caminho de quem lê o código e não têm estado.
