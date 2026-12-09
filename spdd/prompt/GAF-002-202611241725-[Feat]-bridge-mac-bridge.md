# GAF-002 · Ponte com o Mac

## Requirements

O SSD fica na porta do iPhone, e a edição acontece no Mac, com o Claude Code dirigindo o DaVinci Resolve. A ponte deixa o Mac editar direto do SSD, pela rede, sem guardar nada no disco do Mac. O iPhone serve a pasta do Gaffer no SSD por NFSv3, só para o Mac pareado. O app do Mac monta o SSD, mostra o que importa e prepara o projeto do Resolve no próprio SSD.

**Escopo:**
- a ponte no iPhone: Ajustes › SSD › Ponte com o Mac;
- o pareamento por código;
- a Live Activity com Parar;
- a pausa durante o take;
- o app do Mac: barra de menus e janela;
- o "Preparar projeto do Resolve";
- os erros da página 03 do canvas de design.

**Fica de fora:**
- abrir ou configurar o Resolve pelo app;
- uma ferramenta MCP nova;
- SMB, WebDAV e IPv6;
- TLS no canal de controle;
- ligar a ponte sozinha quando o SSD conecta;
- mover takes;
- tudo da fase 3 em diante.

Os textos estão em inglês, como aparecem no app, com tradução nos 10 idiomas.

Definição de pronto:

**MAC-01 · Ligar e parear (iPhone)**
- **Given** um SSD conectado com a pasta do Gaffer **When** a pessoa abre Ajustes › SSD › "Mac bridge" e liga "Serve to the Mac" **Then** o estado vira "Looking for your Mac". O iPhone anuncia `_gaffer-bridge._tcp` e abre a porta 2049.
- **Given** a ponte procurando **When** o app do Mac se apresenta **Then** o iPhone abre a guia "Allow this Mac?" com o nome do Mac, o endereço e o código de 6 dígitos (o mesmo que o Mac mostra), com "Allow" e "Decline".
- **Given** a guia aberta **When** a pessoa toca "Allow" **Then** o Mac fica salvo como pareado e o estado vira "Serving to <nome do Mac>", com o endereço, a velocidade e o total lido e escrito.
- **Given** um Mac pareado antes **When** ele volta **Then** entra sem guia.
- **Given** o código **When** passam 2 min sem resposta **Then** ele expira, e o Mac precisa pedir de novo.
- **Given** a ponte ligada **When** a pessoa desliga "Serve to the Mac" **Then** o servidor para, o Mac vê o SSD desmontar e o estado vira "Off".
- **Given** nenhum SSD **When** a pessoa abre a ponte **Then** "Serve to the Mac" fica desabilitado, com o rodapé "Connect the SSD to serve it to the Mac."

**MAC-02 · Rede**
- **Given** a ponte ligada **Then** a tela mostra a rede (Wi-Fi, "Personal Hotspot" ou cabo) e o botão "Test speed". O teste mede a leitura e a escrita numa barra linear com a marca de 74 MB/s ("ProRes HQ 4K 25").
- **Given** o Mac não encontra o iPhone por 30 s na mesma rede **Then** o iPhone mostra "Your network keeps devices apart", com "Use Personal Hotspot". A guia de 2 passos explica como ligar o hotspot e conectar o Mac.

**MAC-03 · App do Mac**
- **Given** o app do Mac aberto **Then** ele mora na barra de menus e tem uma janela nativa.
  - Sem iPhone, a janela mostra "Turn on Mac bridge on your iPhone".
  - Com o iPhone encontrado, mostra o nome do iPhone e "Pair".
- **Given** "Pair" **Then** o Mac mostra o mesmo código de 6 dígitos e espera o iPhone.
- **When** o iPhone permite **Then** o Mac monta o SSD em `~/GafferSSD` com `mount_nfs -o vers=3,tcp,nolocks,locallocks,rsize=1048576,wsize=1048576`, sem sudo.
  - A janela mostra o espaço livre do SSD, a velocidade, os takes por rolo (lidos dos `.json`) e "Open in Finder".
  - Mostra também o selo "Nothing stays on your Mac", com quanto o disco do Mac mudou desde a montagem ("0 bytes" quando nada mudou).
- **Given** o SSD montado **When** a pessoa toca "Disconnect" **Then** o Mac desmonta.
- **Given** o SSD montado **When** a conexão cai **Then** o Mac tenta remontar sozinho a cada 5 s por 2 min, mostrando "Reconnecting…".

**MAC-04 · Preparar o Resolve**
- **Given** o SSD montado **When** a pessoa toca "Prepare Resolve project" **Then**:
  - o Mac cria no SSD `Resolve/Cache`, `Resolve/Gallery`, `Resolve/Proxies`, `Resolve/Renders` e `Resolve/Backups` (sem apagar nada que exista);
  - mostra os ajustes do Resolve com os caminhos absolutos dentro de `~/GafferSSD/Resolve` e um botão "Copy settings".
- **Given** as pastas prontas **Then** o mesmo texto fica em `Resolve/README.txt` no SSD, para o Claude Code ler.

**MAC-05 · Durante a edição (iPhone)**
- **Given** a ponte ligada **Then** uma Live Activity mostra "Mac bridge", o nome do Mac, a velocidade e o total, com "Stop". "Stop" para a ponte. A atualização é no máximo a cada 2 s.
- **Given** a ponte ligada e o app aberto **Then** a tela não apaga.
- **Given** o app em segundo plano **Then** a tarefa contínua do iOS mantém a ponte. **When** o iOS a encerra **Then** a ponte para, e a Live Activity e o app mostram "The bridge stopped. Turn it on again."
- **Given** a ponte ligada **When** um take começa **Then** a ponte pausa. O servidor responde `NFS3ERR_JUKEBOX`, a tela mostra "Paused while recording", e o Mac espera sem desmontar.
- **When** o take para **Then** a ponte volta em até 1 s.

**MAC-06 · Erros**
- **Given** a ponte ligada **When** o SSD sai **Then** o servidor para em até 2 s e o iPhone mostra "The SSD came off. The Mac lost the drive."
- **Given** a ponte ligada **When** um Mac não pareado tenta montar **Then** ele é recusado (`MNT3ERR_ACCES`) e o iPhone mostra "A Mac at <endereço> tried to connect", com "Pair it" e "Ignore".
- **Given** um nome de arquivo com `/` ou `\0`, um `..` na raiz ou um link para fora da pasta **When** o Mac pede **Then** o servidor recusa e continua de pé. São os testes de segurança herdados do PST-046.

## Entities

```mermaid
classDiagram
  class BridgeState {
    <<enum>>
    off
    looking
    pairing(PairingRequest)
    serving(PairedMac)
    pausedForTake(PairedMac)
    stopped(BridgeStopReason)
  }
  class PairedMac {
    String id
    String name
    String address
    Date pairedAt
  }
  class PairingRequest {
    String macID
    String macName
    String address
    String code
    Date expiresAt
  }
  class BridgeStopReason {
    <<enum>>
    user
    ssdRemoved
    systemEnded
  }
  class ShareServer {
    start(root, allowed)
    pause()
    resume()
    stop()
  }
  class ShareMeter {
    Int64 bytesRead
    Int64 bytesWritten
    Double bytesPerSecond
  }
  class ResolveLayout {
    folders [String]
    settingsText(root) String
  }
  BridgeState --> PairedMac
  BridgeState --> PairingRequest
  ShareServer --> ShareMeter
```

Notas sobre as entidades:
- `BridgeState`, `PairedMac`, `PairingRequest`, `BridgeStopReason` e `ResolveLayout` são novos e ficam no `GafferDomain`.
- `ShareServer` e `ShareMeter` vêm do `PostalShare`, com `pause` e `resume` acrescentados.
- Os Macs pareados ficam salvos em `UserDefaults` (chave `bridge.pairedMacs`).
- Os handles do NFS ficam em `Application Support/GafferShare/handles.json`, fora do backup.
- Nenhuma entidade SwiftData.

## Approach

1. **Estratégia da solução.**
   - Portar o servidor provado do Postal e trocar o "primeiro Mac que chega" pelo pareamento com código.
   - Ligar a ponte aos eventos de take da câmera.
   - Transformar o alvo do Mac no lado Mac da ponte.
   - O desenho é a página 03 do canvas (`~/Design/gaffer`, gerador `gaf_ponte.py`), aprovada em 24/11.
2. **Decisões.**

   | Decisão | Por quê | ADR |
   | --- | --- | --- |
   | NFSv3 e MOUNT numa porta só, sem dependência, com pareamento por código | Medido no Postal: sem cache no Mac, 83 MB/s no hotspot e o Resolve renderizando no SSD | 0005 |
   | App do Mac fora da Mac App Store, com Developer ID e sem App Sandbox | O `mount_nfs` não roda no sandbox; é a pergunta da análise | 0006 |

   - **O código de pareamento** são os 6 primeiros dígitos decimais de um SHA-256 sobre as duas metades aleatórias, a do iPhone e a do Mac, trocadas no canal de controle. Os dois mostram o mesmo código sem que ele trafegue sozinho.
   - **O canal de controle** é um `NWListener` com Bonjour `_gaffer-bridge._tcp`, mensagens JSON curtas: `hello`, `code`, `allowed`, `declined` e `bye`.
   - **Referências** (relatório de pesquisa do Postal de 18/11 e ADR 0051 do Postal): WebDAV e SMB foram descartados, e o hotspot é o caminho de reserva.
3. **Tratamento de erros.** Cada erro do MAC-06 tem a sua tela e o seu texto.
   - O servidor nunca cai por uma chamada ruim: offset grande vira `NFS3ERR_INVAL`, e fragmento acima de 4 MB fecha a conexão.
   - O app do Mac trata o fim do `mount_nfs` pelo código de saída e mostra a mensagem.
4. **Riscos.**
   - Tempo em segundo plano: mitigado pelo aviso e pelo religar com um toque.
   - NFS sem cifra: mitigado pelo pareamento, pelo endereço fixo e pelo hotspot.
   - exFAT sem inode estável: mitigado pelos handles persistentes.
   - Os arquivos `._*` do macOS: mitigado pelo `noappledouble`, se o `mount_nfs` aceitar.

## Structure

**Alvos e dependências**
- **`GafferShare`** (novo, iOS e macOS): o servidor portado. Depende de Foundation, Network e Darwin.
- **`FeatureBridge`** (novo): o model e as telas da ponte no iPhone, e a guia de pareamento. Depende de `GafferDomain`, `GafferDesignSystem`, `FeatureCore` e `GafferShare`.
- **`FeatureBridgeMac`** (novo, só macOS): o model e as telas do app do Mac, a descoberta, o pareamento, a montagem e o Resolve. Depende de `GafferDomain`, `GafferDesignSystem` e `FeatureCore`.
- **`FeatureCamera`:** publica o início e o fim do take num `TakeActivity` do `FeatureCore`, sem importar `FeatureBridge`.
- **`AppShell`:** liga tudo.
  - No iOS, a linha "Mac bridge" entra nos Ajustes.
  - No macOS, a raiz é a janela da ponte, com o item na barra de menus.
- **`GafferWidgets`:** a primeira extensão de widget do app, com a Live Activity da ponte.

**Arquivos**
- `GafferKit/Sources/GafferShare/`: `RPC.swift`, `XDR.swift`, `NFSTypes.swift`, `NFSProgram.swift` (+Files, +Directory), `MountProgram.swift`, `ShareHandles.swift`, `ShareRouter.swift`, `ShareServer.swift`, `TransferMeter.swift`, `ShareAddresses.swift` e `FileIO.swift`, todos portados.
- `GafferKit/Sources/GafferDomain/Bridge/`: `BridgeState.swift`, `PairingCode.swift`, `ControlMessage.swift` e `ResolveLayout.swift`.
- `GafferKit/Sources/FeatureCore/Capture/TakeActivity.swift`.
- `GafferKit/Sources/FeatureBridge/`: `BridgeModel.swift`, `BridgeModel+Control.swift`, `BridgeScreen.swift`, `PairingGuide.swift`, `SpeedTest.swift`, `BridgeLiveActivity.swift` (os atributos) e `StopBridgeIntent.swift`.
- `GafferKit/Sources/FeatureBridgeMac/`: `MacBridgeModel.swift`, `MacBridgeModel+Mount.swift`, `BridgeBrowser.swift`, `MacBridgeWindow.swift`, `MenuBarContent.swift` e `ResolveSetupView.swift`.
- `Gaffer/GafferWidgets/`: a extensão nova com `BridgeActivityWidget.swift`.
- Testes:
  - `GafferShareTests`: os de protocolo e de segurança, portados, mais a pausa e a lista de pareados;
  - `GafferDomainTests/Bridge`: código, mensagens e o layout do Resolve;
  - `FeatureBridgeTests`: os estados do model;
  - `FeatureBridgeMacTests`: os argumentos de montagem, o diff do disco e o README do Resolve.

## Operations

1. **Portar o `GafferShare`** do `origin/development` do repositório schengen (`apps/apple/PostalKit/Sources/PostalShare`).
   - Renomeie os tipos de `Postal` para `Gaffer` e tire tudo que for do Postal.
   - Porte os testes de `PostalShareTests`.
   - Verificação: `swift test --filter GafferShareTests`.
2. **Pausa e pareados no servidor.**
   - `pause()` faz o servidor responder `NFS3ERR_JUKEBOX` a toda chamada nova, e `resume()` volta ao normal.
   - `allowed: Set<String>` lista os endereços aceitos no MOUNT e no NFS. Um endereço de fora recebe `MNT3ERR_ACCES` e dispara um evento `rejected(address)`.
   - Depende de: 1. Verificação: testes com o cliente de teste.
3. [P] **Domínio da ponte.** `BridgeState`, `PairedMac`, `PairingRequest` e `BridgeStopReason`.
   - `PairingCode.code(iPhoneHalf:macHalf:) -> String`: 6 dígitos com zero à esquerda.
   - `ControlMessage`: os 5 tipos, `Codable`, com `type` e campos.
   - `ResolveLayout`: as 5 pastas e `settingsText(root:)`.
   - Verificação: testes.
4. [P] **`TakeActivity`** no `FeatureCore`: `@Observable`, com `isRecording`. O `CameraModel` atualiza no início e no fim do take. Verificação: teste do `CameraModel`.
5. **`BridgeModel`** (iOS).
   - Ações: ligar e desligar, aceitar e recusar o pareamento, testar a velocidade, parar.
   - Estados e textos do MAC-01, MAC-02, MAC-05 e MAC-06.
   - O canal de controle com `NWListener` e Bonjour.
   - Os pareados em `UserDefaults`.
   - O `isIdleTimerDisabled` enquanto serve.
   - O `BGContinuedProcessingTask`.
   - Observa o `TakeActivity` para pausar e retomar.
   - Observa o SSD que sai: para em até 2 s.
   - Depende de: 2, 3, 4. Verificação: `swift test --filter FeatureBridgeTests`.
6. **Telas da ponte e Live Activity.**
   - `BridgeScreen` é uma lista nativa com o interruptor, o estado, o Mac, a rede, a velocidade e "Test speed".
   - `PairingGuide` é a `GuideSheet` com o código e Permitir/Recusar.
   - A extensão `GafferWidgets` traz a Live Activity com Parar, um `LiveActivityIntent` que para a ponte.
   - A linha "Mac bridge" entra em Ajustes › SSD.
   - Depende de: 5. Verificação: `scripts/build.sh Debug ios`.
7. **`MacBridgeModel`** (macOS).
   - `NWBrowser` com `_gaffer-bridge._tcp`.
   - Pareamento com o código.
   - Montagem por `Process` com `/sbin/mount_nfs` e os argumentos do Requirements, num `~/GafferSSD` criado se faltar.
   - Desmontagem com `/sbin/umount`.
   - Remontagem a cada 5 s por 2 min.
   - Espaço do SSD por `URLResourceValues`.
   - Takes pelos `.json`.
   - Disco do Mac: `volumeAvailableCapacityForImportantUsage` de `/` na montagem e agora.
   - `prepareResolve()` cria as pastas e o `README.txt`.
   - Depende de: 3. Verificação: `swift test --filter FeatureBridgeMacTests`.
8. **Telas do Mac.**
   - `MenuBarExtra` com o estado, "Open window", "Open in Finder" e "Disconnect".
   - Janela com `NavigationSplitView` nativa: na barra lateral o iPhone e o SSD; no detalhe, o estado, o selo, os takes e o Resolve.
   - `ResolveSetupView` com "Copy settings".
   - Settings do Mac pelo Cmd+vírgula.
   - O alvo do Mac sai do App Sandbox (ADR 0006).
   - Depende de: 7. Verificação: `scripts/build.sh Debug macos`.
9. **Textos e verificação.**
   - As chaves novas nos 10 idiomas.
   - Builds das 3 plataformas, lint e suíte.
   - No iPhone e no Mac, a rodada real: parear, montar, ler um take, preparar o Resolve, conferir o disco do Mac e tirar o SSD.
   - Depende de: 6, 8. Verificação: `scripts/lint.sh`, `swift test` e o roteiro.

## Norms

- **Constituição:**
  - features não se importam umas às outras;
  - models `@MainActor @Observable`;
  - lógica no model e views curtas;
  - zero comentários e zero warnings;
  - Swift Testing;
  - tokens do design system;
  - barras lineares, nunca anéis;
  - 10 idiomas `translated`;
  - nada atravessa a dobra do Duo.
- **Código portado:** sem nomes do Postal. Os testes de segurança vêm todos e não são enfraquecidos.
- **Mac nativo:** `MenuBarExtra`, `NavigationSplitView`, `Form(.grouped)` nos ajustes, menus com atalhos e a janela de Settings. Nada de interface de iPhone esticada.
- **Rede:** `Network.framework` (`NWListener`, `NWBrowser`, `NWConnection`), sem dependência nova.
- **Escada:**
  - durante o trabalho, `swift build` e `swift test --filter` do alvo;
  - antes de cada commit, o build da plataforma;
  - no fim, as 3 plataformas, o lint, a suíte e a rodada real.
- **Commits:** cada commit cita `Canvas: spdd/prompt/GAF-002-202611241725-[Feat]-bridge-mac-bridge.md`.

## Safeguards

- **Funcional:**
  - Nunca servir sem o SSD nem fora da pasta do Gaffer.
  - Nunca aceitar loopback nem um endereço não pareado.
  - Nunca mais de um Mac ao mesmo tempo.
  - Nunca servir durante um take: só `JUKEBOX`.
  - O SSD que sai para o servidor em até 2 s.
  - O app do Mac nunca apaga nada no SSD.
- **Desempenho:**
  - Leitura de 1 MB por chamada.
  - Fragmento acima de 4 MB fecha a conexão.
  - Até 64 chamadas por conexão.
  - O medidor roda 1 vez por segundo, a Live Activity no máximo a cada 2 s e o uso do SSD no máximo a cada 10 s, fora da main actor.
- **Privacidade e segurança:**
  - Nenhum endereço, nome de Mac ou caminho vai para log.
  - O código de pareamento não trafega sozinho e vale 2 min.
  - Os handles ficam fora do backup.
  - O rótulo de privacidade continua "Dados não coletados".
  - A ponte exige a permissão de rede local, com `NSLocalNetworkUsageDescription` e `NSBonjourServices` nos 10 idiomas.
- **Dados:** nenhum dado salvo muda.
  - Chaves novas: `bridge.pairedMacs` no iPhone e `bridge.pairedIPhone` no Mac.
  - **QUEBRA (sem impacto):** o alvo do Mac sai do App Sandbox. Não há versão publicada.
- **Fora do escopo:**
  - abrir ou configurar o Resolve;
  - uma ferramenta MCP nova;
  - SMB, WebDAV, IPv6 e TLS;
  - ligar sozinho;
  - mover takes;
  - qualquer mudança na câmera além de publicar o início e o fim do take;
  - dependência nova.
