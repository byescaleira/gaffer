# Roadmap

O que o Gaffer vai ganhar, por fase. Cada fase diz o que entrega, a tecnologia e o tamanho; os pré-requisitos técnicos ficam no [backlog.md](backlog.md) e cada fase vira uma ou mais mudanças em [spdd/](../spdd/README.md), cada uma com análise, canvas e ID próprios.

## Como dimensionar

- **S:** uma sessão; uma mudança pequena, sem dado novo nem tela nova (ajuste, texto, flag, integração já pronta no template). Vai direto ao código, sem análise nem canvas.
- **M:** uma tela ou entidade nova com testes, sem migração delicada. Análise e canvas, com o ok do usuário no canvas antes do código.
- **L:** dado novo com migração, serviço externo, plataforma nova ou fluxo inteiro. Fase L que puder ser dividida vira duas fases M; a que não puder vira histórias (`spdd-story`) e segue como M, com um canvas por história.
- **Mantenha a 1.0 com até ~8 fases.** Passou disso, corte escopo para depois da 1.0 antes de começar; o template já traz a base (fase 0) pronta, então não refaça o que ele entrega.

## Fases

| Fase | Entrega | Tecnologia | Tamanho | Mudança | Estado |
| --- | --- | --- | --- | --- | --- |
| 0 | Base: estrutura por feature, design system, Ajustes (Aparência, Idioma, Guias, Sobre), guias com Lottie, flags, deep links, dez idiomas, lint, scripts, CI, site, ponte e admin | Template `byescaleira-workspace` | S | nenhuma | pronta |
| 1 | Primeira feature real, no lugar do exemplo `Item` | _a definir_ | _S/M/L_ | _`GAF-001`_ | _a definir_ |
| _N_ | _..._ | _..._ | _S/M/L_ | _..._ | _..._ |

A fase 1 é definida com o usuário: análise em `spdd/analysis/` (com a crítica antes de desenhar telas), REASONS Canvas em `spdd/prompt/` aprovado antes do código, geração operação por operação e o fechamento em `spdd/README.md` depois do merge.

## Depois da 1.0

- Widgets e controles (WidgetKit), App Intents, notificações, assinatura (StoreKit), onboarding, conforme `references/` da skill `byescaleira-sdd`.
