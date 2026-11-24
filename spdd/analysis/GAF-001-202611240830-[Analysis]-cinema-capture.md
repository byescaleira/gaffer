# SPDD Analysis: GAF-001 · Captura de cinema

## Original Requirement

Fase 1 do [roadmap](../../docs/roadmap.md), com o pedido do Rafael em 2026-11-24 ("Aprovo, segue", depois de aprovar a página 02 do canvas de design):

> Captura de cinema: Apple Log 2 em ProRes 422 HQ no SSD, 25 e 50 fps, obturador sem cintilação pela rede elétrica, exposição e balanço travados ao gravar, Camera Control grava e para, checagem de SSD, espaço e temperatura antes do take.

O desenho aprovado está no canvas local `~/Design/gaffer`, página **02 · Câmera · Fotômetro**. Entram nesta fase:
- CAM-01 Câmera, sem a fileira de cartões da Luz;
- CAM-03 Antes de gravar;
- CAM-04 Ajustes.

A CAM-02 Luz e a escolha automática de luz pela cena são a fase 3 (`GAF-003`).

Critérios de aceite, do pedido, do brief e do canvas:
1. O vídeo grava em Apple Log 2, ProRes 422 HQ, 4K, no SSD externo.
2. Grava a 25 fps e a 50 fps, a câmera lenta 2×.
3. O obturador fica sem cintilação pela rede elétrica: 1/50 em 50 Hz e 1/60 em 60 Hz, o dobro na câmera lenta. A rede é automática, com escolha manual nos Ajustes.
4. Exposição, balanço e obturador travam ao gravar e soltam ao parar.
5. O clique do Camera Control grava e para; o toque leve troca a focal.
6. Antes do take, a câmera confere SSD, espaço, temperatura e áudio, com um aviso por vez na faixa acima do visor.
7. Sem SSD, a gravação continua possível no iPhone, e o aviso diz quanto cabe.
8. As telas CAM-01, CAM-03 e CAM-04 seguem o canvas no iPhone e no Duo fechado, aberto e meio aberto.

## Domain Concept Identification

### Existing Concepts

- **Template do workspace** (`GafferKit`):
  - `MainScreen` em `AppShell/MainScreen.swift`: hoje é a `TabView` com as seções do exemplo.
  - `FeatureSettings`: os Ajustes do template, com Aparência, Idioma, Guias e Sobre.
  - `GafferDesignSystem`: `Chip`, `ProgressBar`, `SegmentedBar`, os tokens Enxame e a Bricolage.
  - `RemoteFlag`.
  - O exemplo `Item`, com `ItemRepository`, `FeatureHome` e `SwiftDataItemRepository`. O backlog manda substituí-lo pela primeira feature real.
- **Código de câmera do Postal**, para portar e não para depender. Fica em `schengen/apps/apple/PostalKit/Sources`; ver o worktree `camera-scenarios` para a versão mais nova.
  - **Domínio:**
    - `MainsFrequency`: decide entre 50 e 60 Hz pelo fuso, com a lista de exceções das Américas.
    - `ExposureDecision`: calcula o ISO necessário e sobe o obturador sozinho quando falta ND.
    - `CaptureFormat` e `CaptureProfile`, com 25 e 50 fps.
  - **Captura:**
    - `CameraEngine` é o protocolo, `AVCameraEngine` usa o AVFoundation e `FakeCameraEngine` serve aos testes sem câmera.
    - `CaptureController` tem as extensões `+Configuration` (formato com `appleLog2`), `+Recording` (`AVCaptureMovieFileOutput` com `maxRecordedFileSize`), `+Monitoring` (`AVExternalStorageDevice`, `thermalState`) e `+Controls` (`AVCaptureControl`).
    - `AVCaptureEventInteraction` trata o clique físico. `CaptureStorageRules` guarda os limites de espaço.
  - O Postal gravou ProRes em Log no SSD do Rafael em novembro de 2026. Isso prova que o caminho funciona no iPhone 17 Pro Max.
- **Presets do Blackmagic** (`~/PostalSSD/Postal/Camera/Blackmagic`): a referência dos valores por ambiente. Entram na fase 3, não aqui.

### New Concepts Required

- **Perfil de gravação:**
  - codec: ProRes 422 HQ, 422 ou LT;
  - perfil de cor: sempre Apple Log 2;
  - resolução: 4K;
  - cadência base: 24, 25 ou 30 fps;
  - câmera lenta: 2× a cadência base.
- **Rede elétrica e obturador sem cintilação:**
  - a rede vem da localização, do fuso (quando a localização é negada) ou da escolha manual;
  - o obturador é 1/(rede) na cadência base e 1/(2 × rede) na câmera lenta;
  - no sol, sem ND, ele sobe sozinho.
- **Destino da gravação:** o SSD externo ou o iPhone, com o espaço e o tempo que cabe em cada perfil.
- **Conferência antes do take:** uma lista de verificações (permissões, SSD, espaço, temperatura, áudio) que gera um aviso por vez, por prioridade, com uma ação.
- **Trava do take:** ao gravar, exposição, balanço, obturador e lente ficam fixos. Ao parar, tudo volta ao automático.
- **Leitura do medidor:** obturador, ISO, temperatura em kelvin, desvio da exposição alvo e o histograma de luminância. É o que a faixa do Fotômetro mostra.
- **Take:** o clipe gravado.
  - Nome no padrão de câmera, `A001_C003.mov`: rolo e clipe.
  - Duração, tamanho, lente e os valores travados.
  - Um arquivo de metadados ao lado do clipe (ver as decisões).
- **Atalhos do Camera Control:** o clique grava e para; o toque leve abre a escolha de focal; os botões de volume também gravam.
- **Alvos novos no pacote:**
  - `GafferCapture`, só com AVFoundation e só no iOS;
  - `FeatureCamera`, com a tela e o model.

### Key Business Rules

- **Obturador:**
  - 25 fps em 50 Hz → 1/50; 30 fps em 60 Hz → 1/60; câmera lenta 50 fps → 1/100; 60 fps → 1/120.
  - 24 fps usa 1/50 em 50 Hz e 1/60 em 60 Hz.
  - Sem ND, no sol, o obturador sobe até 1/8000 antes de o ISO passar do mínimo (`ExposureDecision`, aprovada no Postal).
- **Cadência padrão por região:** 25 fps em 50 Hz e 30 fps em 60 Hz. O 24 é escolha manual.
- **Taxa de dados** (Apple ProRes White Paper; 4K 3840 × 2160, escala linear por fps a partir de 29,97):

  | Codec | Taxa a 25 fps | Por minuto | Em 412 GB |
  | --- | --- | --- | --- |
  | ProRes 422 HQ | cerca de 590 Mb/s | 4,4 GB | 1 h 33 |
  | ProRes 422 | cerca de 393 Mb/s | 2,9 GB | — |
  | ProRes 422 LT | cerca de 274 Mb/s | 2,0 GB | — |

  A câmera lenta a 50 fps dobra a taxa.
- **Avisos de espaço:**
  - "Pouco espaço" quando cabem menos de 10 min no perfil atual.
  - A gravação recusa começar abaixo de 1 min.
  - O `maxRecordedFileSize` fecha o arquivo antes de o disco encher.
- **Temperatura:**
  - Em `thermalState` sério, aparece o aviso "iPhone quente".
  - Em crítico, ou em `systemPressureState` crítico, a gravação para sozinha e salva o take.
- **Ordem dos avisos (um por vez):** permissão negada > sem SSD > pouco espaço > iPhone quente > áudio sem sinal.
- **Trava:**
  - Nada muda durante o take: exposição, balanço, obturador, lente e cadência.
  - A régua de ±1 EV e o toque no assunto só valem fora do take.
- **Focais do iPhone 17 Pro:** 13, 24, 48, 100 e 200 mm. O 48 é corte 2× do sensor de 24 mm; o 200 é corte 2× do tele de 100 mm.

## Strategic Approach

### Solution Direction

A câmera passa a ser a raiz do app no iPhone. Ela abre direto no visor, com a faixa do Fotômetro em cima, e os Ajustes vêm numa folha. O que já funcionou no Postal é portado para dois alvos novos:
- `GafferCapture`: sessão AVFoundation, Apple Log 2, ProRes, SSD, temperatura e Camera Control, atrás de um protocolo de motor de câmera com uma versão falsa para testes e simulador;
- `FeatureCamera`: a tela e o model, que decide os avisos, a trava e as leituras.

As regras puras ficam no domínio, testáveis com Swift Testing sem câmera: rede elétrica, obturador, taxa de dados, tempo que cabe, ordem dos avisos e nome do take. O Mac e o visionOS mostram que a câmera é só do iPhone, mas mantêm os Ajustes e as guias. A faixa mostra o automático do sistema com as leituras reais; a escolha de luz por cena chega na fase 3 sem mexer na trava nem na gravação.

### Experience Map

Feito pelo agente `ux-designer` e revisto pelo checklist de `ux.md`.

Fontes das citações:
- `canvas` = gerador `~/Design/gaffer/sistema/geradores/gaf_camera.py`;
- `research` = `docs/research/2026-11-23-camera-references-and-technology.md`.

Na revisão mudaram três coisas, todas marcadas com **(revisto)**:
- A rede elétrica vem da localização, com o fuso como reserva (decisão de 24/11).
- A ordem dos avisos ficou definida.
- Entraram regras que o agente deixou como "sem regra".

**Jornada**
- **Chega:** pelo ícone ou pelo clique do Camera Control. Widget, Atalho e Live Activity ficam para depois da 1.0 (`roadmap.md`).
- **Quer:** gravar um take em Log com a luz certa, sem saber de câmera.
- **Sai:** com o take em ProRes no SSD (ou no iPhone), o último take na coluna e a câmera pronta para o próximo.

**Fluxos**

| Fluxo | Passos | Cancelar · desfazer · destrutivo |
| --- | --- | --- |
| F1 Primeira abertura | (1) Pré-tela da câmera, "Continuar", alerta do sistema. (2) CAM-01 com o chip LENDO, depois AUTO. (3) No primeiro disparo, pré-tela e alerta do microfone. (4) Ao conectar o SSD, alerta do armazenamento externo. **(revisto, decisão de 24/11)** A localização é pedida na primeira abertura, logo depois da câmera, com uma pré-tela que diz para que serve: o obturador sem cintilação. | A pré-tela não tem saída (`ux.md` §2.6); quem nega segue para a câmera reduzida. Nada destrutivo. |
| F2 Gravar um take | (1) A faixa mostra "Pronto" ou um aviso. (2) Opcional: toque no assunto e régua de ±1 EV, com o chip ciano "AUTO +0,3". (3) Disparo ou clique do Camera Control: borda magenta e leituras com cadeado. (4) Disparo ou clique de novo: o take aparece na coluna. | Parar sempre salva o take. Toque duplo volta ao auto, mas só antes do take. Nada destrutivo. |
| F3 Aviso antes do take | (1) Um aviso na faixa. (2) A ação: "Gravar no iPhone", "Usar ProRes 422" ou "Entendi". | O aviso some sozinho quando o motivo some. O formato volta em CAM-04. |
| F4 Ajustes | Engrenagem, folha nativa, valor salvo na hora, X ou ✓. | Fechar a folha; voltar o valor. |

**Matriz de estados**

A nona coluna (Limite do Pro) não se aplica a nenhuma tela: o app é pago uma vez, sem portão (`brief.md`).

| Tela | Conteúdo | Parcial | Vazio | Carregando | Erro | Sem permissão | Offline ou sem iCloud | Limite do Pro |
| --- | --- | --- | --- | --- | --- | --- | --- | --- |
| CAM-01 Câmera | Faixa com chip, 3 leituras, agulha e histograma; visor; focais em mm; disparo; estados lendo, pronto, você ajusta e gravando (canvas; `ux.md` §2.1) | "—" nas leituras que faltam, com o chip LENDO (`ux.md` §2.2) | não se aplica: a tela é o visor | LENDO com a agulha andando; menos de 1 s não mostra nada (`ux.md` §2.4) | **(revisto)** Se o SSD sai ou o disco enche no meio do take, o arquivo fecha, o take até ali fica salvo e a faixa diz o que aconteceu (`ux.md` §2.5; research: o Blackmagic recusa gravar e perde o take) | Câmera negada: ver Primeira abertura | não se aplica: tudo local | não se aplica |
| CAM-03 Antes de gravar | "PRONTO PARA GRAVAR"; no Duo aberto, a lista com SSD, áudio, temperatura, bateria e rede elétrica (canvas) | A linha que não respondeu mostra "—" e o motivo (`ux.md` §2.2) | não se aplica: a lista é fixa | Mais de 1 s põe placeholder na linha (`ux.md` §2.4) | **(revisto)** Um aviso por vez, na ordem permissão > sem SSD > pouco espaço > quente > sem áudio, cada um com uma ação. "Entendi" no calor recolhe o aviso para um chip, que volta se piorar. No calor crítico, a gravação para e salva. | Microfone negado: grava sem áudio, com o chip "SEM ÁUDIO" e onde mudar. Armazenamento negado: grava no iPhone (`ux.md` §2.6) | não se aplica | não se aplica |
| CAM-04 Ajustes | Folha nativa com os grupos Gravação, Luz (só a rede elétrica nesta fase), Camera Control e **(revisto)** App (Aparência, Idioma, Guias, Sobre, da fase 0) | **(revisto)** A rede automática mostra a região que leu do fuso | não se aplica | não se aplica: leitura local | **(revisto)** Uma combinação que o aparelho não tem (por exemplo 50 fps sem SSD) aparece desabilitada, com o motivo no rodapé (`ux.md` §2.5) | **(revisto)** Localização negada: "Automática" usa o fuso e diz isso no rodapé; 50 e 60 Hz seguem à mão (`ux.md` §2.6) | não se aplica | não se aplica |
| Primeira abertura | Pré-telas da câmera e do microfone (`ux.md` §2.6, `onboarding-and-guides.md`) | Câmera ok e microfone negado: grava sem áudio | Último take vazio: estado vazio de primeiro uso (`ux.md` §2.3) | `SplashScreen` do template | Aparelho sem `appleLog2`: tela "O Gaffer precisa de um iPhone 17 Pro ou mais novo" (research) | Câmera negada: `MissingDataView` com onde mudar, sem insistir (`ux.md` §2.3) | não se aplica | não se aplica |

**Por plataforma**

| Plataforma | O que muda |
| --- | --- |
| iPhone em pé e deitado | Em pé, uma coluna. Deitado, a faixa fica estreita à direita (canvas `iphone_land`; `adaptive-layout.md`). |
| Duo fechado | A coluna de 84 pt é o painel: Vídeo|Foto e a engrenagem em cima; Luz, disparo e último take embaixo (constituição 5). Nesta fase, Foto e Luz aparecem desabilitados até as fases 2 e 4. |
| Duo aberto | Visor na página esquerda, a conferência e o porquê na direita; nada atravessa a dobra (constituição 5). |
| Duo meio aberto | A posição em pé na mesa é hipótese: medir no simulador antes do código (adaptive-layout §7.2.2). |
| Mac e visionOS | Um estado só, "O Gaffer grava no iPhone", com Ajustes e guias, sem formulário (`ux.md` §3). |

**Crítica dos desenhos.** Não existe versão atual; a crítica é sobre os desenhos do canvas.

Os ajustes abaixo vão para o canvas antes do código.
- O nome da luz ("Interior quente"), "A luz mudou" e "Trocar/Manter" são da fase 3. Na fase 1, a faixa mostra o chip AUTO e "Exposição automática".
- "Escolha automática" e a zebra saem dos Ajustes. A zebra volta só depois de validada no Log 2 (research).
- O toque leve do Camera Control troca só a focal.
- Calor: laranja no aviso sério e vermelho só no crítico, quando a gravação para (cor só com significado).
- O espaço do SSD sai da faixa e fica no aviso e na lista.
- Faltam no canvas: primeira abertura, câmera negada, aparelho sem Log 2 e "o SSD saiu no meio do take". Entram como CAM-05, mais estados novos em CAM-03.

Acertos: o toque duplo que volta ao auto e o indicador de ajuste (Final Cut Camera), e a borda de gravação (Kino).

**O que não sei**
- Se o Duo tem Camera Control, e onde ele fica com o aparelho aberto.
- Se a combinação Log 2, ProRes HQ, 4K e 50 fps existe no iPhone sem SSD. A lista de formatos só sai no aparelho.
- O que o último take abre. Proposta: a pré-visualização do sistema (Quick Look). Apagar take fica fora da fase 1.

### Key Design Decisions

| Decisão | Escolha | Trade-off | Porta |
| --- | --- | --- | --- |
| Raiz do app no iPhone | A câmera em tela cheia é a raiz; os Ajustes do template viram folha (CAM-04); sai a `TabView` do exemplo | Abre direto no que importa; perde o espaço de abas para coisas futuras, que podem voltar como itens dos Ajustes | veto |
| Exemplo `Item` do template | Remover `Item`, `ItemRepository`, `FeatureHome` e o `NewItemIntent` nesta fase | Limpa o app; a remoção mexe em muitos arquivos do template | veto |
| Saída de gravação | `AVCaptureMovieFileOutput` com URL do `AVExternalStorageDevice`, como no Postal | Caminho provado no aparelho; menos controle que o `AVAssetWriter`, que fica para a fase 4 (look) se for preciso | veto |
| Código do Postal | Portar (copiar e adaptar) para os alvos do Gaffer, citando a origem no PR | Repositórios independentes; duas cópias evoluem separadas | reversível |
| Imagem do visor nesta fase | Log plano com um chip "LOG"; o look de cinema na tela é a fase 4 | Fiel ao original e sem LUT de terceiros agora; a imagem parece lavada até a fase 4 | veto |
| Rede elétrica | **Decidido pelo Rafael (2026-11-24): pela localização.** Pedido de localização "durante o uso" na primeira abertura, com pré-tela; usada só para a rede e nunca gravada no take. Negada, cai para o fuso; 50 e 60 Hz à mão nos Ajustes | Resolve o Japão pela cidade; coleta um dado novo, que fica só no aparelho | pergunta |
| Metadados do take | **Decidido pelo Rafael (2026-11-24):** um arquivo `.json` versionado ao lado de cada clipe (`gaffer.take.v1`: perfil, lente, valores travados, rede, aparelho; sem localização) | A edição no Mac lê tudo sem abrir o app; vira um formato público que precisa de versão | pergunta |
| Sem SSD | Grava no iPhone (pasta do app, visível no app Arquivos), com o aviso do tempo que cabe | Nunca perde o take; mover para o SSD depois fica no backlog | veto |
| Cadência padrão | 25 fps em 50 Hz e 30 fps em 60 Hz, com 24 manual; câmera lenta sempre 2× | Padrão certo de cada país; muda o arquivo de quem filma em dois países | reversível |
| Codec padrão | ProRes 422 HQ, com 422 e LT nos Ajustes | Máxima qualidade; 4,4 GB por minuto | reversível |
| Mac e visionOS | Tela "O Gaffer grava no iPhone", com Ajustes e guias | Cumpre as plataformas do template sem fingir uma câmera | veto |
| Teste sem aparelho | `FakeCameraEngine` com a cena pintada do canvas, para o simulador e os testes de interface | Telas verificáveis no Duo do simulador; a gravação real só se prova no iPhone físico | reversível |
| Ordem dos avisos | Permissão > sem SSD > pouco espaço > quente > sem áudio, um por vez | Previsível; um aviso menor espera o maior sumir | reversível |
| Camera Control com aviso ativo | Grava mesmo assim, exceto sem permissão da câmera ou com menos de 1 min de espaço | Nunca perde o momento; o aviso de calor não impede | veto |
| Microfone negado | Grava sem áudio, com o chip "SEM ÁUDIO" | O take existe; sem som pode surpreender quem não viu o chip | veto |
| Rolo do take | O rolo (`A001`) sobe a cada SSD novo e o clipe a cada take, como nas câmeras de cinema | Nome conhecido na edição; dois SSDs no mesmo dia viram rolos diferentes | reversível |
| Ajustes do canvas antes do código | Aplicar a crítica do mapa e desenhar CAM-05 (primeira abertura e erros) | Mais um passo de desenho; evita escrever telas que mudam | veto |

### Alternatives Considered

- **Depender do pacote do Postal:** os repositórios são independentes e o Postal está arquivado como produto. Portar é mais simples que versionar um pacote compartilhado.
- **`AVAssetWriter` desde já:** dá controle de cada quadro, útil para o look na fase 4, mas reescreve o que já funciona. Fica para quando o look exigir.
- **Localização para a rede elétrica:** resolve o Japão, mas pede um dado novo da pessoa só para isso. O fuso acerta todo o resto.
- **Look de cinema já na fase 1:** antecipa a fase 4 e depende de escolher a LUT. Sem ela, o Fotômetro já mostra a exposição pelos números.
- **Manter as abas do template:** um app de câmera que abre numa lista atrasa o primeiro take, e as referências (Kino, Final Cut Camera, Blackmagic) abrem direto no visor.

## Risk & Gap Analysis

| Critério de aceite | Coberto pela direção? | Lacuna ou risco |
| --- | --- | --- |
| 1. Log 2, ProRes HQ, 4K, no SSD | sim | Os formatos com Log 2 e ProRes precisam ser listados no aparelho (`device.formats`); só o iPhone físico prova |
| 2. 25 e 50 fps | sim | 50 fps em Log com ProRes HQ em 4K exige SSD; no iPhone pode não existir o formato, e a câmera lenta some sem SSD |
| 3. Obturador sem cintilação | sim | A fronteira de 50/60 Hz no Japão precisa de uma regra por região (o rio Fuji e Itoigawa) |
| 4. Trava ao gravar | sim | — |
| 5. Camera Control | sim | O toque leve no vídeo nunca foi testado; o clique já funcionou no Postal |
| 6. Conferência com um aviso por vez | sim | O áudio sem sinal precisa de um limiar; o receptor USB do microfone disputa a porta com o SSD |
| 7. Sem SSD grava no iPhone | sim | Mover o take para o SSD depois fica no backlog |
| 8. Telas como no canvas, iPhone e Duo | parcial | A posição meio aberta em pé na mesa nunca foi medida no simulador; o canvas é hipótese até medir |

- **Riscos:**
  - **Calor e energia com ProRes HQ no SSD.** Mitigação: o aviso sério, a parada segura no crítico e a sugestão de ProRes 422.
  - **Uma porta USB-C só.** O SSD e o receptor do microfone dependem de um hub. Mitigação: o aviso de áudio e a guia do microfone sem fio (a gravação interna do transmissor como segurança).
  - **Permissão do armazenamento externo.** O pedido aparece no meio do primeiro uso. Mitigação: a conferência mostra o pedido antes do primeiro take.
  - **A verificação real precisa do iPhone 17 Pro Max do Rafael,** em viagem. Mitigação: o motor falso cobre telas e lógica; o aparelho fica só para a gravação.
- **Lacunas:**
  - O Japão: resolvido pela localização (decisão de 24/11). A tabela de cidades do Japão fica no canvas.
  - O formato do metadado do take: `.json` por take (decisão de 24/11). Os campos ficam no canvas.
  - Os nomes do rolo (`A001`): o rolo sobe por SSD novo ou por dia? Decido no canvas (porta reversível: rolo por SSD, como nas câmeras de cinema).
- **Quebra:** nenhuma. O app não tem versão publicada. Sai o exemplo `Item` do template, com o esquema SwiftData do exemplo, que ainda não tem dados de ninguém.
