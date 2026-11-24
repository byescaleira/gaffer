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
| 1 | Captura de cinema: Apple Log 2 em ProRes 422 HQ no SSD, 25 e 50 fps, obturador sem cintilação pela rede elétrica, exposição e balanço travados ao gravar, Camera Control grava e para, checagem de SSD, espaço e temperatura antes do take | AVFoundation, `AVExternalStorageDevice`, `AVCaptureControl` | M | `GAF-001` | a desenhar |
| 2 | Ponte com o Mac: o iPhone serve o SSD externo ao Mac por NFSv3 (pareamento com o primeiro Mac, Hotspot pessoal ou Wi-Fi, Live Activity com Parar); o app do Mac monta em `~/GafferSSD` e prepara o projeto do Resolve com cache, galeria, proxies e renders no SSD, para o Claude Code editar pelo MCP sem ocupar o disco do Mac | Servidor NFSv3 + MOUNT (portado do Postal, PST-046), `BGContinuedProcessingTask`, ActivityKit, app do Mac (`mount_nfs`, fora da Mac App Store a confirmar) | M | `GAF-002` | a desenhar |
| 3 | O Gaffer: leitura da cena e preset automático, com o nome do que escolheu na tela, toque no assunto, dial de ±1 EV, sugestão antes de aplicar e histerese | Medição do `AVCaptureDevice`, histograma, Vision como desempate | M | `GAF-003` | a desenhar |
| 4 | O look: prévia com o look de cinema e uma cópia leve com o look; o original segue em Log | Core Image ou Metal, LUT | M | `GAF-004` | a desenhar |
| 5 | Foto RAW com o mesmo preset (ProRAW ou Bayer RAW) | `AVCapturePhotoOutput` | M | `GAF-005` | a desenhar |
| 6 | Formatos de rede: uma gravação entregue em 16:9, 4:5 e 9:16 seguindo o assunto | Vision (sujeito), AVFoundation export | M | `GAF-006` | a desenhar |
| 7 | Guia do Pocket 3: o Gaffer lê a cena e mostra os ajustes da segunda câmera | Reusa a fase 2 | S/M | `GAF-007` | a desenhar |
| 8 | Loja: compra, onboarding, ajuda contextual, site e envio | StoreKit, guias, `app-store-release.md` | M | `GAF-008` | a desenhar |

Antes da fase 1, o desenho: o app inteiro no canvas do OpenDesign (`~/Design/gaffer`, páginas 01 a 09, uma por fase), no dobrável (fechado, aberto e meio aberto) e no iPhone 18, aprovado antes do código. A Ponte com o Mac entrou como fase 2 por decisão do Rafael em 24/11, porque a edição acontece no Mac durante a viagem.

A fase 1 é definida com o usuário: análise em `spdd/analysis/` (com a crítica antes de desenhar telas), REASONS Canvas em `spdd/prompt/` aprovado antes do código, geração operação por operação e o fechamento em `spdd/README.md` depois do merge.

## Depois da 1.0

- Widgets e controles (WidgetKit), App Intents, notificações, assinatura (StoreKit), onboarding, conforme `references/` da skill `byescaleira-sdd`.
