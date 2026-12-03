# Decisões de arquitetura (ADRs)

Cada decisão que molda o Gaffer além de uma única mudança ganha um registro curto aqui: o contexto, o que foi decidido, as consequências e as alternativas. As decisões de antes dos ADRs estão em [decisions.md](../decisions.md), como histórico.

## Quando escrever

- Arquitetura, targets e dependências entre eles; dependência externa nova.
- Dados: schema, migração, CloudKit, backup, o que sai do aparelho.
- Plataforma, versão mínima, integração com o sistema, monetização.
- Exceção do lint ou da auditoria (`.byescaleira-sdd.json › allow`).
- Qualquer regra que contrarie a [constituição](../constitution.md) ou a skill `byescaleira-sdd` (a constituição muda no mesmo commit).

## Como escrever

1. Copie [0000-template.md](0000-template.md) para `NNNN-<titulo-em-kebab-case>.md`, com o próximo número livre de quatro dígitos e o título em inglês.
2. Preencha em pt-BR, curto: uma decisão por ADR.
3. Estado: **Proposto** enquanto espera o usuário (nasce junto com o canvas da mudança, citado em Approach, e a linha **Mudança** aponta para ele); **Aceito** com o ok (o do canvas, quando houver); **Substituído por NNNN** quando outro ADR o troca (o antigo não é apagado nem reescrito, só ganha o novo estado).
4. Acrescente a linha no índice abaixo, no mesmo commit.

## Índice

| ADR | Título | Estado |
| --- | --- | --- |
| [0001](0001-record-architecture-decisions.md) | Registrar decisões em ADRs | Aceito |
| [0002](0002-camera-is-the-root-on-iphone.md) | Camera is the root on iPhone | Substituído por [0007](0007-the-app-is-only-the-bridge.md) |
| [0003](0003-take-sidecar-json.md) | One versioned JSON sidecar per take | Sem efeito ([0007](0007-the-app-is-only-the-bridge.md)) |
| [0004](0004-location-only-for-mains-frequency.md) | Location only for the mains frequency | Sem efeito ([0007](0007-the-app-is-only-the-bridge.md)) |
| [0005](0005-the-iphone-serves-the-ssd-to-the-mac.md) | The iPhone serves the SSD to the Mac | Aceito |
| [0006](0006-the-mac-app-ships-outside-the-mac-app-store.md) | The Mac app ships outside the Mac App Store | Proposto |
| [0007](0007-the-app-is-only-the-bridge.md) | The app is only the bridge | Aceito |
