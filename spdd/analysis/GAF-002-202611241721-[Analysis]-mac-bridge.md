# SPDD Analysis: GAF-002 · Ponte com o Mac

## Original Requirement

O pedido do Rafael, em 2026-11-24:

> é muito importante que esse app faça ponte do ssd com o mac, para editarmos com o claude code no mac e todos os arquivos ficarem no ssd que vai estar conectado no iphone. isso para não ocupar memória no mac enquanto editamos via davinci resolve mcp

No mesmo dia ele colocou a ponte como fase 2 do roadmap ("Fase 2") e pediu para seguir sem testar a fase 1 no aparelho ("vamos seguir").

O desenho aprovado fica no canvas `~/Design/gaffer`, página **03 · Ponte com o Mac**, com estes quadros:

| Quadro | Assunto |
| --- | --- |
| MAC-01 | Ligar e parear |
| MAC-02 | Rede |
| MAC-03 | App do Mac |
| MAC-04 e MAC-04b | Preparar o Resolve e o caminho dos arquivos |
| MAC-05 | Durante a edição |
| MAC-06 | Erros |

Critérios de aceite:
1. O iPhone serve a pasta do Gaffer no SSD ao Mac, e o Mac monta em `~/GafferSSD` sem cache no disco.
2. Só o Mac pareado entra. O pareamento mostra o mesmo código de 6 dígitos nos dois aparelhos e é confirmado no iPhone.
3. O app do Mac encontra o iPhone, pareia, monta, mostra o espaço do SSD, a velocidade e os takes, e mostra "Nada fica no disco do Mac" com quanto o disco mudou.
4. "Preparar projeto do Resolve" cria no SSD as pastas de cache, galeria, proxies, renders e backups, e mostra os ajustes do Resolve.
5. A ponte segue com a tela bloqueada. A Live Activity mostra o Mac, a velocidade e o botão Parar.
6. Durante um take, a ponte pausa. O Mac espera, sem desmontar.
7. Os erros têm saída:
   - a conexão que cai;
   - o SSD que sai;
   - um Mac desconhecido;
   - a rede que isola os aparelhos.

## Domain Concept Identification

### Existing Concepts

- **Servidor do Postal** (`PostalShare`, entregue no PST-046 em 19/11, ADR 0051 do repositório schengen, branch `origin/development`).
  - NFSv3 e MOUNT numa porta TCP, a 2049, em `RPC`, `XDR`, `NFSProgram` (+Files e +Directory), `MountProgram`, `ShareHandles`, `ShareRouter`, `ShareServer`, `TransferMeter`, `ShareAddresses` e `FileIO`.
  - Tem um harness e testes de protocolo e de segurança: `NFSProgramTests`, `RPCCredentialTests`, `ShareSafetyTests` e `ShareClient`.
  - Medidas: 83 MB/s de leitura no hotspot, Resolve renderizando no SSD e o disco do Mac sem crescer.
- **Lado do app no Postal:** `FeatureStorage/Share*` (o model, a tela e o rastreio da Live Activity), `ShareActivity`, `StopSharingIntent` e `PostalWidgets/ShareLiveActivity`.
- **Gaffer depois da fase 1:**
  - o `CameraEngine`, que diz quando o take começa e termina;
  - o `ssdIdentity`;
  - os takes em `A00N/` com o `.json` `gaffer.take.v1`;
  - os Ajustes de captura;
  - `RecordsOnIPhoneView` e `SettingsWindowRoot` no Mac;
  - o alvo do Mac com App Sandbox ligado.
- **Desenho:** os geradores `~/Design/gaffer/sistema/geradores/gaf_ponte.py` e `gaf_camera.py`, que já põem a linha "Ponte com o Mac" no grupo SSD dos Ajustes.

### New Concepts Required

- **`GafferShare`:** o servidor portado do Postal, com dois acréscimos:
  - a pausa durante o take, respondendo `NFS3ERR_JUKEBOX` para o Mac tentar de novo;
  - a lista de Macs pareados, em vez de "o primeiro que chega".
- **Pareamento** (`BridgePairing`): o iPhone anuncia `_gaffer-bridge._tcp` por Bonjour com um canal de controle. O Mac se apresenta com nome e identificador. Os dois mostram o mesmo código de 6 dígitos, derivado das duas chaves. O iPhone confirma com Permitir ou Recusar. O Mac permitido fica salvo, e o endereço dele é o único que o NFS aceita.
- **Estado da ponte** (`BridgeState`): desligada, procurando o Mac, pareando, ligada, pausada no take ou parada, com o motivo.
- **Live Activity da ponte:** a primeira extensão de widget do Gaffer, com Parar.
- **Gaffer para Mac** (`FeatureBridgeMac`): o item na barra de menus e a janela.
  - Descobre e pareia.
  - Monta com `mount_nfs -o vers=3,tcp,nolocks,locallocks,rsize=1048576` em `~/GafferSSD`.
  - Mostra o espaço, a velocidade e os takes por rolo, que lê dos `.json`.
  - Mede quanto o disco do Mac mudou desde a montagem.
  - "Abrir no Finder" e "Preparar projeto do Resolve".
- **Projeto do Resolve no SSD:** a pasta `Resolve/` com `Cache`, `Gallery`, `Proxies`, `Renders` e `Backups`, mais a lista de ajustes do Resolve com os caminhos exatos.

### Key Business Rules

- **Porta e montagem:**
  - Uma porta TCP só, a 2049, para NFSv3 e MOUNT.
  - Leitura de 1 MB por chamada.
  - Um fragmento acima de 4 MB fecha a conexão.
  - Até 64 chamadas em andamento por conexão.
- **Pasta servida:** só a pasta do Gaffer no SSD (a raiz dos rolos).
  - `..` na raiz fica na raiz.
  - Nomes com `/` ou `\0` são recusados.
  - Não há links simbólicos.
  - Toda pasta-mãe passa por `realpath` dentro da raiz.
  - Os arquivos abrem com `O_NOFOLLOW`.
  - Tudo isso já está no PST-046.
- **Quem entra:**
  - Só um Mac pareado por vez.
  - Loopback nunca.
  - O endereço do Mac aparece no iPhone.
- **Código de pareamento:** 6 dígitos, válidos por 2 min.
- **Take:**
  - Ao começar, a ponte responde `NFS3ERR_JUKEBOX` a toda chamada.
  - Ao parar, volta.
  - Uma chamada já em andamento termina.
- **SSD que sai:** o servidor para em até 2 s.
- **Atualizações:**
  - O medidor roda 1 vez por segundo.
  - A Live Activity atualiza no máximo a cada 2 s.
  - O uso do SSD é medido no máximo a cada 10 s.
- **Velocidade:** o ProRes 422 HQ 4K a 25 fps lê cerca de 74 MB/s. O teste de rede marca essa linha.

## Strategic Approach

### Solution Direction

1. **Portar o servidor provado do Postal** para um alvo `GafferShare`, com os mesmos testes de protocolo e de segurança. Muda só o nome e entram a pausa do take e a lista de Macs pareados.
2. **No iPhone:**
   - a ponte mora em Ajustes › SSD › Ponte com o Mac, com um model próprio e a Live Activity numa extensão nova;
   - a câmera avisa a ponte quando o take começa e termina.
3. **No Mac**, o app deixa de ser só "grava no iPhone":
   - vira um item na barra de menus com uma janela nativa;
   - encontra o iPhone, pareia por código, monta o SSD, mostra o que importa e prepara o projeto do Resolve no próprio SSD.
4. **O pareamento** troca o "primeiro que chega" do Postal por um canal de controle curto com o código de 6 dígitos. O NFS continua sem senha, mas só aceita o endereço do Mac pareado.

### Experience Map

O mapa de experiência desta fase é a página 03 do canvas de design, aprovada por Rafael em 24/11 ("Aprovo, segue"). As telas e os estados estão nos quadros MAC-01 a MAC-06 e na Ficha MAC.

Por pedido de velocidade do Rafael ("precisamos agilizar o desenvolvimento"), esta análise não roda o agente de UX outra vez. Os estados do canvas viram linhas da definição de pronto no REASONS Canvas. Os pontos que os quadros deixaram em aberto ficam assim:

| Ponto em aberto | Decisão |
| --- | --- |
| A ponte liga sozinha quando o SSD conecta? | Não: a ponte só liga à mão |
| "Usar o Hotspot" ganha guia? | Sim, uma guia de 2 passos |
| Um segundo Mac pode entrar? | Sim, pareado à parte, mas um por vez |
| TLS no canal de controle? | Não: o código de 6 dígitos basta nesta fase |

### Key Design Decisions

| Decisão | Escolha | Trade-off | Porta |
| --- | --- | --- | --- |
| Servidor | Portar o `PostalShare` como `GafferShare`, sem mudar o protocolo | Provado no aparelho e no Resolve; duas cópias evoluem separadas | reversível |
| Quem entra | Pareamento com código de 6 dígitos confirmado no iPhone; NFS só para o endereço pareado | Mais seguro que o "primeiro que chega" do Postal; um canal de controle a mais | veto |
| Distribuição do app do Mac | Fora da Mac App Store, com Developer ID e sem App Sandbox no Mac, porque `mount_nfs` não roda dentro do sandbox | O Mac monta sem sudo e sem cache; perde a Mac App Store para o Mac (o iPhone segue na App Store) | pergunta |
| Live Activity | Extensão de widget nova, só com a atividade da ponte | Parar da tela bloqueada; a primeira extensão do app | veto |
| Take com a ponte ligada | Pausa com `NFS3ERR_JUKEBOX` durante o take | Nenhum quadro perdido no ProRes; o Resolve espera o take acabar | veto |
| Projeto do Resolve | O app do Mac cria as pastas no SSD e mostra os ajustes; não abre nem configura o Resolve | Simples e seguro; o Claude aponta o Resolve pelo MCP com os caminhos certos | reversível |
| Nome da montagem | `~/GafferSSD` | Igual ao Postal (`~/PostalSSD`), sem conflito | reversível |

### Alternatives Considered

- **WebDAV:** enche o Mac com cache (medido em 18/11).
- **SMB:** o macOS pede usuário e senha, e seria uma dependência grande no iOS.
- **Só o primeiro Mac, sem código:** o Postal fez assim. O desenho aprovado pede o código, e numa rede compartilhada ele fecha o risco maior.
- **NetFS dentro do sandbox:** não prova que monta NFSv3 sem cache e sem prompt. Fica para estudar se a Mac App Store vier a importar.

## Risk & Gap Analysis

| Critério de aceite | Coberto pela direção? | Lacuna ou risco |
| --- | --- | --- |
| 1. Servir e montar sem cache | sim | Provado no Postal; falta repetir no Gaffer |
| 2. Pareamento por código | sim | Canal novo; precisa de testes do protocolo de controle |
| 3. App do Mac | sim | Fora do sandbox, depende da decisão de distribuição |
| 4. Preparar o Resolve | sim | Os caminhos dos ajustes do Resolve vêm do SDK; a pasta de proxies e os backups ficam à mão na interface |
| 5. Tela bloqueada e Live Activity | parcial | O `BGContinuedProcessingTask` foi feito para tarefas com fim; o iOS pode encerrar horas de servidor. O app avisa e pede para ligar de novo |
| 6. Pausa no take | sim | — |
| 7. Erros | sim | — |

- **Riscos:**
  - **Tempo em segundo plano.** Mitigação: o aviso e o religar com um toque. A tela não apaga com o app aberto.
  - **NFSv3 sem cifra.** Mitigação: o pareamento, o endereço fixado, o Hotspot recomendado e o Parar.
  - **exFAT sem inode estável.** Mitigação: os handles persistentes do Postal (`handles.json`).
  - **Os arquivos `._*` e `.DS_Store` do macOS.** Mitigação: o app do Mac monta com `nobrowse` e com `noappledouble`, se o `mount_nfs` aceitar, a conferir.
  - **Banda e energia numa porta USB-C só.** Mitigação: o teste de velocidade e o aviso de bateria.
- **Lacunas:** a decisão de distribuição do app do Mac. É a única pergunta desta análise.
- **Quebra:** nenhuma, porque o app não está publicado.
  - O alvo do Mac perde o App Sandbox, se a decisão for Developer ID.
  - O `RecordsOnIPhoneView` do Mac dá lugar ao app da ponte.
  - O visionOS não muda.
