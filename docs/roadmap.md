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
| 1 | Ponte com o Mac: o iPhone serve o SSD externo ao Mac por NFSv3 (pareamento com o primeiro Mac, Hotspot pessoal ou Wi-Fi, Live Activity com Parar); o app do Mac monta em `~/GafferSSD` e prepara o projeto do Resolve com cache, galeria, proxies e renders no SSD, para o Claude Code editar pelo MCP sem ocupar o disco do Mac | Servidor NFSv3 + MOUNT (portado do Postal, PST-046), `BGContinuedProcessingTask`, ActivityKit, app do Mac (`mount_nfs`, fora da Mac App Store a confirmar) | M | `GAF-002` | em andamento |
| 2 | Loja: compra, onboarding, ajuda contextual, site e envio | StoreKit, guias, `app-store-release.md` | M | `GAF-003` | a desenhar |

Em 2026-12-03 o Gaffer passou a ser só a ponte ([ADR 0007](adr/0007-the-app-is-only-the-bridge.md)): a gravação é no Osmo Pocket 3 em D-Log M, e as fases de câmera (captura, o Gaffer, look, foto RAW, formatos de rede e guia do Pocket 3) saíram. A fase 1 (`GAF-001`) foi feita e removida; o código fica na tag `camera-last`.

## Depois da 1.0

- Widgets e controles (WidgetKit), App Intents, notificações, assinatura (StoreKit), onboarding, conforme `references/` da skill `byescaleira-sdd`.
