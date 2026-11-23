# Backlog

O que falta, por prioridade. Itens concluídos saem daqui; o motivo das decisões fica em [adr/](adr/README.md).

## Antes de distribuir

- **[P1] Definir o produto.** Analisar a primeira feature real (`/byescaleira-workspace:spdd-analysis`, `GAF-001`), escrever o canvas e, com o ok dele, substituir o exemplo `Item`.
- **[P1] Ícone próprio.** Trocar `GafferIcon.icon` pelo ícone do app e rodar `scripts/icons.sh`.
- **[P1] Links do Sobre.** Preencher `GafferAppStoreID`, `GafferSupportEmail`, `GafferHelpURL`, `GafferPrivacyURL`, `GafferTermsURL` e `GafferWebsiteURL` no `Info.plist`.
- **[P2] Container e App Group.** Criar `iCloud.gaffer` e conferir `group.com.byescaleira` no portal da Apple antes do primeiro build assinado.
