# GAF-001 · Captura de cinema

## Requirements

Quem filma com o iPhone quer imagem de cinema sem estudar câmera. O Gaffer abre direto no visor e mostra a leitura da luz em números grandes. Ele grava em Apple Log 2 com ProRes no SSD e trava tudo no take. Antes de gravar, confere o que pode fazer o take falhar e avisa um motivo por vez. O valor é nunca perder um take por cintilação, por SSD ou por calor, e ter os números de cada take para a edição no Mac.

**Escopo:** a câmera de vídeo (CAM-01 sem a Luz), a conferência antes do take (CAM-03), os Ajustes (CAM-04), a primeira abertura e os erros (CAM-05), o `.json` de cada take e o estado "só no iPhone" do Mac e do visionOS.

**Fica de fora:**

| O que | Onde entra |
| --- | --- |
| A Ponte com o Mac (servir o SSD ao Mac) e o app do Mac | fase 2 |
| A escolha automática de luz pela cena, a Luz, "A luz mudou" e o nome da luz na faixa | fase 3 |
| O look na tela | fase 4 |
| A foto | fase 5 |
| Os formatos de rede | fase 6 |
| O guia do Pocket 3 | fase 7 |
| A loja | fase 8 |
| Apagar ou mover takes | backlog |

Os textos abaixo estão em inglês, como aparecem no app (língua primária). A tradução em pt-BR e nos outros 8 idiomas vem do catálogo.

Definição de pronto:

**CAM-01 · Câmera**
- **Given** câmera e localização autorizadas, SSD com 412 GB livres, localização em Lisboa, perfil padrão **When** a câmera abre **Then**:
  - a faixa mostra o chip "AUTO", o texto "Auto exposure" e as leituras "SHUTTER", "ISO" e "COLOR", com "1/50", o ISO atual e os kelvin atuais;
  - aparecem a agulha do medidor e o histograma de 64 faixas;
  - as focais "13", "24", "48", "100" e "200" ficam embaixo do visor, com "24" marcada;
  - o perfil é ProRes 422 HQ, Apple Log 2, 3840 × 2160, 25 fps.
- **Given** a sessão começou e nenhuma leitura de exposição chegou **When** passa menos de 1 s **Then** nada muda na faixa. **When** passa 1 s **Then** o chip vira "READING" e cada leitura que falta mostra "—" até o valor chegar, uma independente da outra (`CameraPhase.reading`).
- **Given** `CameraPhase.ready` **When** a pessoa toca no assunto e arrasta a régua para +0,3 **Then**:
  - o ponto de exposição vai para o toque e o viés fica em +0,3 EV;
  - o chip vira "AUTO +0.3", na cor ciano.

  **When** toca duas vezes no visor **Then** o viés volta a 0 e o chip volta a "AUTO".
- **Given** `CameraPhase.ready` **When** a pessoa toca no disparo ou clica o Camera Control **Then**:
  - a gravação começa em até 1 s, com a borda magenta de 3 pt no visor;
  - as leituras ganham o cadeado;
  - focais, régua, engrenagem e Vídeo|Foto ficam desabilitados;
  - ISO, obturador, kelvin, viés, lente e cadência ficam iguais aos do início até parar.
- **Given** um take em andamento **When** a pessoa toca no disparo ou clica de novo **Then**:
  - o arquivo fecha como `A001_C001.mov`, com `A001_C001.json` ao lado no SSD;
  - o último take aparece na coluna;
  - exposição e balanço voltam ao automático.
- **Given** rede de 50 Hz **Then** o obturador é 1/50 a 24 e 25 fps e 1/100 na câmera lenta de 50 fps.
- **Given** rede de 60 Hz **Then** o obturador é 1/60 a 24 e 30 fps e 1/120 na câmera lenta de 60 fps.
- **Given** sol forte com o ISO no mínimo e a exposição 0,5 stop ou mais acima do alvo **When** a câmera mede **Then** o obturador sobe em passos até no máximo 1/8000, antes de qualquer outra mudança (`ExposureDecision`).
- **Given** a primeira vez no dia que um SSD novo é conectado (identidade diferente da última) **When** o primeiro take grava **Then** o rolo sobe para `A002` e o clipe volta a `C001`.
- **Given** um take no SSD **When** o SSD é desconectado **Then**:
  - o arquivo fecha e o take até ali fica salvo;
  - a faixa mostra "The SSD came off mid-take", com "Take saved up to 00:01:12" e a ação "Record on iPhone".
- **Given** um take em andamento **When** o `thermalState` vira `.critical` ou o `systemPressureState` vira `.critical` **Then** a gravação para sozinha, o take fica salvo e a faixa mostra "The iPhone got too hot", com "Take saved. Let it cool down."
- **Given** um take em andamento **When** o arquivo chega ao `maxRecordedFileSize` (espaço livre menos 1 GB) **Then** o take fecha, fica salvo e a faixa mostra "Low space".
- **Given** um iPhone com Camera Control **When** a pessoa faz o toque leve **Then** abre o seletor de focais do sistema com 13, 24, 48, 100 e 200 mm. **When** aperta um botão de volume **Then** a gravação começa ou para, como no clique.

**CAM-03 · Antes de gravar**
- **Given** tudo certo **When** a câmera fica pronta **Then**:
  - a faixa mostra o chip "READY TO RECORD";
  - no Duo aberto, a lista "Before recording" mostra "SSD" com "412 GB · 1 h 33", "Audio" com "OK", "Temperature" com "Normal", "Battery" com a porcentagem e "Mains" com "50 Hz".
- **Given** nenhum SSD **When** a câmera fica pronta **Then** a faixa mostra "Connect the SSD", com "Without it, ProRes HQ records on the iPhone: about N min fit." e a ação "Record on iPhone". **When** a pessoa toca na ação **Then**:
  - o destino vira o iPhone e o aviso some;
  - a câmera lenta de 50 ou 60 fps fica desabilitada se o formato não existir sem SSD.
- **Given** SSD com menos de 10 min no perfil atual **When** a câmera fica pronta **Then** a faixa mostra "9 min left on the SSD", com a ação "Use ProRes 422". **When** a pessoa toca **Then** o codec vira ProRes 422 e o tempo é recalculado (cerca de 1,5×).
- **Given** menos de 1 min no destino **When** a pessoa toca no disparo **Then** nada grava, e a faixa mostra "No space left to record".
- **Given** `thermalState` `.serious` **When** a câmera está pronta **Then** a faixa mostra "The iPhone is hot", com a ação "Got it". **When** a pessoa toca **Then** o aviso recolhe num chip "HOT", que volta a ser aviso se o estado piorar.
- **Given** sem SSD e `thermalState` `.serious` ao mesmo tempo **Then** só "Connect the SSD" aparece. **When** o SSD conecta **Then** "The iPhone is hot" aparece.

  A ordem é: permissão > sem SSD > pouco espaço > quente > sem áudio.
- **Given** uma verificação que ainda não respondeu (bateria, áudio ou SSD) **When** passa menos de 1 s **Then** nada muda. **When** passa 1 s **Then** a linha mostra "—" com o motivo ("Checking…"), e as outras seguem.
- **Given** microfone negado **When** a pessoa grava **Then**:
  - o take grava sem áudio;
  - a faixa mostra o chip "NO AUDIO";
  - a linha "Audio" diz "No access" e "Open Settings" abre os Ajustes do iPhone.
- **Given** acesso ao armazenamento externo negado **When** a câmera fica pronta **Then** a faixa mostra "SSD access is off", com a ação "Open Settings", e a gravação segue no iPhone.

**CAM-04 · Ajustes**
- **Given** a câmera pronta **When** a pessoa toca na engrenagem **Then** abre a folha "Settings" com quatro grupos:
  - "Recording": "Format" com "ProRes 422 HQ", "Color" com "Apple Log 2", "Resolution" com "4K", "Frame rate" com "25 fps" e "Slow motion" com "50 fps";
  - "Light": "Mains frequency" com "Automatic · 50 Hz";
  - "Camera Control": "Click" com "Record and stop" e "Light press" com "Focal length";
  - "App": "Appearance", "Language", "Guides" e "About".

  Cada grupo tem o rodapé do canvas de design.
- **Given** a folha aberta **When** a pessoa troca "Format" para "ProRes 422" **Then** o valor salva na hora e continua salvo depois de reabrir o app.
- **Given** a folha aberta **When** a pessoa abre "Mains frequency" **Then** vê "Automatic", "50 Hz" e "60 Hz", com a marca em "Automatic" e o rodapé "Now: 50 Hz. Shutter 1/50 at 25 fps, 1/100 in slow motion."
- **Given** localização em Osaka **Then** "Automatic" resolve 60 Hz. **Given** Tóquio **Then** resolve 50 Hz.
- **Given** localização negada **When** a pessoa abre "Mains frequency" **Then** o rodapé diz "Using your time zone. Allow location in Settings for the exact grid." e "50 Hz" e "60 Hz" continuam escolhíveis.
- **Given** nenhum SSD **When** a pessoa abre "Slow motion" **Then** a opção que o aparelho não tem sem SSD aparece desabilitada, com o rodapé "Slow motion in ProRes needs the SSD."

**CAM-05 · Primeira abertura e erros**
- **Given** a primeira abertura **When** o app abre **Then**:
  - aparece a guia "Gaffer needs the camera", com o botão único "Continue", que abre o alerta do sistema;
  - depois aparece a guia "Where you are", com "Continue", que abre o alerta de localização.
- **Given** o primeiro toque no disparo **Then** a guia "Gaffer records sound" com "Continue" aparece antes do alerta do microfone.
- **Given** a abertura com menos de 1 s de preparo **Then** só a `SplashScreen` do template aparece. Com mais de 1 s, o chip "READING".
- **Given** câmera negada **When** o app abre **Then** a tela "No camera access" diz "Allow the camera for Gaffer in iPhone Settings.", com "Open iPhone Settings" e "See guides", sem alerta repetido.
- **Given** um aparelho sem `appleLog2` em nenhum formato **When** o app abre **Then** a tela "Needs iPhone 17 Pro" diz "Gaffer records in Apple Log 2, available on iPhone 17 Pro or later.", com "See guides".
- **Given** nenhum take ainda **Then** o lugar do último take fica vazio, sem miniatura e com o rótulo de acessibilidade "No takes yet". O toque não faz nada.

**Plataformas e dados**
- **Given** o Mac ou o visionOS **When** o app abre **Then** a raiz mostra "Gaffer records on iPhone", com "Open Settings" e "See guides", sem câmera.
- **Given** um take terminado **Then** o `.json` tem `"format": "gaffer.take.v1"` e os campos do ADR 0003, com os valores travados no início do take. Ele não tem latitude, longitude nem nome de lugar.

## Entities

```mermaid
classDiagram
  class MainsFrequency {
    <<enum>>
    hz50
    hz60
    init(timeZone)
    init(latitude, longitude, timeZone)
  }
  class MainsSource {
    <<enum>>
    location
    timeZone
    manual
  }
  class ProResCodec {
    <<enum>>
    hq
    standard
    lt
    megabitsPerSecond4K30
  }
  class FrameRate {
    <<enum>>
    fps24
    fps25
    fps30
    slowMotion
  }
  class RecordingProfile {
    ProResCodec codec
    FrameRate frameRate
    Bool slowMotion
    Int width
    Int height
    bytesPerSecond()
  }
  class ShutterRule {
    denominator(mains, frameRate, slowMotion) Int
  }
  class ExposureDecision {
    Float iso
    Int shutterDenominator
    Float offsetStops
  }
  class RecordingDestination {
    <<enum>>
    externalSSD
    iPhone
  }
  class StorageStatus {
    RecordingDestination destination
    Int64 freeBytes
    minutesLeft(profile) Int
  }
  class PreflightInput {
    CameraAuthorization camera
    Bool microphoneAllowed
    Bool externalStorageAllowed
    StorageStatus? storage
    ThermalLevel thermal
    Bool audioSignal
  }
  class PreflightNotice {
    <<enum>>
    permission
    noSSD
    lowSpace
    noSpace
    hot
    noAudio
    ssdRemovedMidTake
    tooHotStopped
    priority Int
  }
  class MeterReading {
    Int? shutterDenominator
    Float? iso
    Int? kelvin
    Float? targetOffset
    Float[64] histogram
  }
  class Lens {
    <<enum>>
    mm13
    mm24
    mm48
    mm100
    mm200
  }
  class LockedSettings {
    Float iso
    Int shutterDenominator
    Int kelvin
    Float tint
    Float exposureBias
    Lens lens
  }
  class TakeName {
    Int reel
    Int clip
    String fileStem
  }
  class TakeSidecar {
    String format
    TakeName name
    Date startedAt
    Double durationSeconds
    String device
    RecordingProfile profile
    LockedSettings locked
    MainsFrequency mains
    MainsSource mainsSource
    Bool audio
  }
  class CameraEngine {
    <<protocol>>
  }
  class CameraModel {
    CameraPhase phase
    MeterReading reading
    PreflightNotice? notice
  }
  RecordingProfile --> ProResCodec
  RecordingProfile --> FrameRate
  ShutterRule ..> MainsFrequency
  ShutterRule ..> RecordingProfile
  StorageStatus --> RecordingDestination
  PreflightInput --> StorageStatus
  TakeSidecar --> TakeName
  TakeSidecar --> LockedSettings
  TakeSidecar --> RecordingProfile
  LockedSettings --> Lens
  CameraModel --> CameraEngine
  CameraModel --> PreflightNotice
  CameraModel --> MeterReading
```

As entidades:

- **`MainsFrequency`:** portada do Postal.
  - Ganha a regra do Japão por longitude (a partir de 138,5° E, 50 Hz) e Riade em 60 Hz.
  - `MainsSource` diz de onde veio o valor.
- **`ProResCodec`, `FrameRate` e `RecordingProfile`:** descrevem o perfil.
  - A taxa de dados vem do Apple ProRes White Paper (4K a 29,97 fps): HQ 707 Mb/s, 422 471 Mb/s, LT 328 Mb/s.
  - A taxa escala linearmente pela cadência.
  - A cadência padrão é 25 fps em 50 Hz e 30 fps em 60 Hz.
- **`ShutterRule`:** dá o denominador do obturador sem cintilação. É função pura.
- **`ExposureDecision`:** portada do Postal sem o conselho de ND. Fica só a subida automática do obturador.
- **`StorageStatus`:** calcula quantos minutos cabem num perfil. `PreflightInput` e `PreflightNotice` escolhem um aviso por prioridade.
- **`MeterReading`:** o que a faixa mostra. Cada campo é opcional, para o estado parcial.
- **`Lens`, `LockedSettings`, `TakeName` e `TakeSidecar`:** o take e o seu `.json` versionado (ADR 0003).
- **`CameraEngine`:** protocolo com `AVCameraEngine` e `FakeCameraEngine`.
- **`CameraModel`:** `@MainActor @Observable`, com `CameraPhase` (`reading`, `ready`, `adjusting`, `recording`, `unavailable`).

Nenhuma entidade `@Model` nova. Sai a `ItemEntity` do `GafferSchema`; o app nunca foi publicado, então não há dado de ninguém nem migração (ADR 0002).

## Approach

1. **Estratégia da solução.** A câmera vira a raiz do app no iPhone.
   - O código de captura provado no Postal é portado para o target `GafferCapture`, atrás do protocolo `CameraEngine`.
   - Toda regra que dá para testar sem câmera fica pura no `GafferDomain`: rede elétrica, obturador, taxa e tempo, avisos, nome e `.json` do take, histograma.
   - O `CameraModel`, em `FeatureCamera`, junta o motor e as regras e expõe o estado que a tela desenha.
   - A tela segue a página 02 do canvas de design (`~/Design/gaffer`), aprovada em 24/11, com a crítica do mapa de experiência aplicada.
   - Na fase 1, a faixa mostra "Auto exposure" no lugar do nome da luz.
2. **Decisões.**

   | Decisão | Por quê | Descartado | ADR ou fonte |
   | --- | --- | --- | --- |
   | Câmera como raiz; Mac e visionOS em "Gaffer records on iPhone" | Abre no visor, como as referências | Manter as abas | ADR 0002 |
   | `.json` por take (`gaffer.take.v1`) | Decisão do Rafael; o Mac lê sem o app | Só os metadados do `.mov` | ADR 0003 |
   | Localização só para a rede elétrica | Decisão do Rafael; resolve o Japão sem geocodificação | Só o fuso; a geocodificação reversa | ADR 0004 |
   | `AVCaptureMovieFileOutput` com URL do `AVExternalStorageDevice` e `maxRecordedFileSize` | Caminho provado no Postal com o iPhone 17 Pro Max | `AVAssetWriter`, que fica para a fase 4 se o look pedir | Postal, `CaptureController+Recording` |
   | Imagem do visor em Log, com o chip "LOG" | O look é a fase 4 | — | roadmap |
   | Focais 13, 24, 48, 100 e 200 mm | Preferência registrada do usuário | — | preferência do usuário |
   | Camera Control: `AVCaptureEventInteraction` para o clique e os volumes; `AVCaptureIndexPicker` para as focais | API do sistema | — | Apple, `AVCaptureControl` |

   Referências, do relatório de 2026-11-23: o toque duplo que volta ao auto e o indicador de ajuste vêm do Final Cut Camera; a borda de gravação e o "Auto" que estabiliza vêm do Kino. O caso do Blackmagic Camera, que perde o take quando o SSD sai, mostra o que evitar.

   Versões de design recusadas: a Chamada e a Claquete (página 99 do canvas de design). A crítica do mapa foi respondida assim:
   - o nome da luz, "A luz mudou", a zebra e "Escolha automática" saíram desta fase;
   - o calor fica laranja e só vira vermelho no crítico;
   - o espaço saiu da faixa;
   - os itens do App entraram nos Ajustes;
   - a CAM-05 cobre a primeira abertura e os erros.
3. **Tratamento de erros.** Todo erro mostra um aviso na faixa, com uma ação, e preserva o take.

   | Erro | O que acontece |
   | --- | --- |
   | O motor não configura um formato com Log 2 | `CameraPhase.unavailable`, na tela "Needs iPhone 17 Pro" |
   | O SSD sai no meio do take | O arquivo fecha pelo delegate de fim de gravação, o take fica, aparece o aviso `ssdRemovedMidTake` |
   | Calor ou pressão crítica | Para, salva, aviso `tooHotStopped` |
   | Disco quase cheio | `maxRecordedFileSize` = espaço livre − 1 GB |
   | Falha ao escrever o `.json` | O `.mov` fica, o erro vai para o log sem dado da pessoa, e a próxima abertura tenta reescrever a partir dos valores guardados em memória enquanto o app vive |
   | Permissões negadas | Seguem a ordem de avisos |
4. **Riscos.**
   - **Formatos com Log 2, ProRes HQ e 50/60 fps sem SSD.** Mitigação: o motor lista `device.formats` e desabilita o que não existe, com o motivo.
   - **Uma porta USB-C para o SSD e o microfone.** Mitigação: o aviso "NO AUDIO" e a linha "Audio".
   - **Calor.** Mitigação: aviso sério e parada segura.
   - **A gravação real só se prova no iPhone físico.** Mitigação: o `FakeCameraEngine` cobre a lógica e as telas no simulador; o roteiro manual no iPhone 17 Pro Max cobre o resto.

## Structure

**Targets e dependências.** A regra é que features não se importam umas às outras.
- **`GafferDomain`:** ganha a pasta `Capture` e não depende de nada novo.
- **`GafferCapture`** (novo): depende de `GafferDomain` e usa AVFoundation e CoreLocation. O código de câmera fica dentro de `#if os(iOS)`. No Mac e no visionOS, só o `FakeCameraEngine` e o protocolo compilam.
- **`FeatureCamera`** (novo): depende de `GafferDomain`, `GafferDesignSystem`, `FeatureCore` e `GafferCapture`.
- **`FeatureSettings`:** ganha os grupos de gravação, rede elétrica e Camera Control. Lê e grava as preferências por `CaptureSettings` em `FeatureCore`, sem importar `FeatureCamera`.
- **`AppShell`:** troca a raiz e passa a depender de `FeatureCamera`. Saem `FeatureHome` e a dependência dele.

**Árvore de arquivos criados e alterados:**

- **`GafferKit/Package.swift`:** os targets `GafferCapture` e `FeatureCamera`, os testes `GafferCaptureTests` e `FeatureCameraTests`; saem `FeatureHome` e `FeatureHomeTests`.
- **`GafferKit/Sources/GafferDomain/Capture/`:**
  - `MainsFrequency.swift`
  - `RecordingProfile.swift`, com `ProResCodec` e `FrameRate`
  - `ShutterRule.swift`
  - `ExposureDecision.swift`
  - `StorageStatus.swift`
  - `Preflight.swift`, com `PreflightInput` e `PreflightNotice`
  - `MeterReading.swift`, com o histograma
  - `Lens.swift`
  - `Take.swift`, com `TakeName`, `LockedSettings` e `TakeSidecar`
- **`GafferKit/Sources/GafferCapture/`:**
  - `CameraEngine.swift`
  - `FakeCameraEngine.swift`
  - `AVCameraEngine.swift`
  - `AVCameraEngine+Format.swift`
  - `AVCameraEngine+Recording.swift`
  - `AVCameraEngine+Storage.swift`
  - `AVCameraEngine+Monitoring.swift`
  - `AVCameraEngine+Controls.swift`
  - `MainsLocator.swift`
  - `CameraPreviewView.swift`
- **`GafferKit/Sources/FeatureCore/Capture/CaptureSettings.swift`:** as preferências salvas: codec, cadência, câmera lenta, rede manual.
- **`GafferKit/Sources/FeatureCamera/`:**
  - `CameraModel.swift`
  - `CameraModel+Preflight.swift`
  - `CameraModel+Recording.swift`
  - `CameraModel+Meter.swift`
  - `CameraScreen.swift`
  - `CameraBand.swift`
  - `MeterView.swift`
  - `HistogramView.swift`
  - `FocalRow.swift`
  - `ExposureRuler.swift`
  - `CameraColumn.swift`
  - `PreflightList.swift`
  - `PermissionGuides.swift`
  - `CameraUnavailableView.swift`
  - `RecordsOnIPhoneView.swift`
- **`GafferKit/Sources/FeatureSettings/`:** `CaptureSection.swift`, `MainsFrequencyScreen.swift`, `CameraControlSection.swift`, e a lista dos Ajustes atualizada.
- **`GafferKit/Sources/AppShell/`:** `MainScreen.swift` (raiz por plataforma), `GafferServices.swift` (sem o repositório de `Item`), `DeepLinks.swift` (sem rotas de `Item`).
- **Saem:**
  - `GafferKit/Sources/FeatureHome/` e o teste dele;
  - `GafferDomain/Entities/Item.swift`, `GafferDomain/Repositories/ItemRepository.swift`, `GafferData/Repositories/SwiftDataItemRepository.swift` e a `ItemEntity` do `GafferSchema`;
  - os dados de `Item` do `ShowcaseData`;
  - `Gaffer/Gaffer/NewItemIntent.swift` e o atalho em `AppShortcuts.xcstrings`.
- **Ficam como estão:** `AppSection` mantém só `settings` para o Mac e o visionOS. O `Info.plist` e o `InfoPlist.xcstrings` ganham as descrições de câmera, microfone e localização.
- **Testes:** `GafferDomainTests/Capture/*Tests.swift`, `GafferCaptureTests/FakeCameraEngineTests.swift` e `FeatureCameraTests/CameraModel*Tests.swift`.

## Operations

1. **`MainsFrequency`** (domínio):
   - Porte do Postal, com `init(timeZone:)` igual ao original mais `Asia/Riyadh` em 60 Hz.
   - `init(latitude:longitude:timeZone:)`: com `timeZone` `Asia/Tokyo`, longitude ≥ 138,5 dá `hz50` e menor dá `hz60`; fora disso, cai no `init(timeZone:)`.
   - `flickerFreeShutterDenominator` devolve 50 ou 60.

   Verificação: `scripts/test.sh --affected` (Lisboa 50, São Paulo 60, Buenos Aires 50, Riade 60, Tóquio 50, Osaka 60).
2. [P] **`ProResCodec`, `FrameRate` e `RecordingProfile`** (domínio):
   - `megabitsPerSecond4K30`: 707, 471 ou 328.
   - `RecordingProfile.bytesPerSecond()` = Mb/s × (fps / 29,97) × 125 000.
   - `FrameRate.default(for: MainsFrequency)`: 25 em 50 Hz, 30 em 60 Hz.
   - `slowMotionFramesPerSecond` = 2 × base, e 48 para 24.

   Cobre: a taxa de 4,4 GB/min do HQ a 25 fps.
3. **`ShutterRule.denominator(mains:frameRate:slowMotion:)`:**
   - devolve a rede (50 ou 60) na cadência base e o dobro na câmera lenta;
   - 24 fps segue a rede.

   Depende de: 1, 2. Verificação: testes com as oito combinações da definição de pronto.
4. [P] **`ExposureDecision`:** porte do Postal sem `ExposureAdvice.needsNDFilter` nem `ndFactor`. `decide(requiredISO:minimumISO:maximumISO:baseShutterDenominator:)` sobe o obturador até 1/8000 quando o ISO mínimo ainda sobra 0,5 stop ou mais. Verificação: os testes do Postal adaptados.
5. [P] **`StorageStatus.minutesLeft(profile:)`** = `freeBytes / bytesPerSecond / 60`, arredondado para baixo. Depende de: 2. Verificação: 412 GB em HQ a 25 fps dá 93 min.
6. **`Preflight`:** `PreflightNotice.current(for: PreflightInput, acknowledgedHot: Bool) -> PreflightNotice?`.
   - A prioridade é: permissão > `noSSD` > `lowSpace` (menos de 10 min) > `hot` (`.serious`, a menos que já reconhecido) > `noAudio`.
   - `noSpace` (menos de 1 min) bloqueia o disparo.
   - `ssdRemovedMidTake` e `tooHotStopped` vêm de eventos e vencem tudo até a pessoa tocar na ação.

   Depende de: 5. Verificação: a tabela de combinações da definição de pronto CAM-03.
7. [P] **`MeterReading` e o histograma:** `Histogram.bins(luma: [UInt8], count: 64) -> [Float]`, normalizado para 0…1 pelo maior valor. Verificação: testes com uma rampa e uma imagem chapada.
8. [P] **`Lens`, `TakeName` e `TakeSidecar`:**
   - `TakeName.next(after:driveChanged:)` sobe o rolo num SSD novo e o clipe a cada take.
   - `fileStem` é `A%03d_C%03d`.
   - `TakeSidecar` é `Codable`, com `format = "gaffer.take.v1"`, os campos do ADR 0003, datas ISO 8601 com fuso e chaves em camelCase.

   Verificação: um teste de codificação contra o JSON esperado e um teste que confirma que não há chave de localização.
9. **`CameraEngine` e `FakeCameraEngine`** (`GafferCapture`):
   - O protocolo tem `authorization()`, `prepare(profile:mains:lens:)`, `readings() -> AsyncStream<MeterReading>`, `events() -> AsyncStream<CameraEvent>` (`ssdConnected`, `ssdRemoved`, `thermal`, `pressure`, `recordingFinished`), `setExposurePoint(_:)`, `setExposureBias(_:)`, `select(lens:)`, `startRecording(name:destination:) async throws -> LockedSettings`, `stopRecording() async throws -> TakeResult` e `storage() -> StorageStatus?`.
   - O falso gera leituras fixas, um preview com a cena do canvas de design e eventos disparados pelos testes.

   Depende de: 1–8. Verificação: `FakeCameraEngineTests`.
10. **`AVCameraEngine`** (iOS), portando o `CaptureController` do Postal:
    - Formato: o primeiro de `device.formats` com `.appleLog2` em `supportedColorSpaces`, 3840 × 2160 e a cadência pedida.
    - Saída: `AVCaptureMovieFileOutput` com codec `.proRes422HQ`, `.proRes422` ou `.proRes422LT` e áudio LPCM a 48 kHz.
    - SSD: `AVExternalStorageDeviceDiscoverySession`, autorização e `nextAvailableURLs(withPathExtensions: ["mov"])`. O `.json` vai com o mesmo nome base, ao lado.
    - Trava: no início, `setExposureModeCustom` com a duração 1/denominador e o ISO atual, e `setWhiteBalanceModeLocked` com os ganhos atuais. A lente e a cadência ficam bloqueadas. No fim, volta ao `.continuousAutoExposure` e ao `.continuousAutoWhiteBalance`.
    - `maxRecordedFileSize` = espaço livre − 1 GB.
    - Monitoramento: `thermalState` e `systemPressureState` (KVO).
    - Controles: `AVCaptureEventInteraction` (primário, secundário e volumes) e `AVCaptureIndexPicker` com as focais.

    Depende de: 9. Verificação: `scripts/build.sh Debug ios` e o roteiro no iPhone físico (operação 16).
11. [P] **`MainsLocator`:**
    - `CLLocationManager` com `desiredAccuracy = kCLLocationAccuracyReduced`, uma leitura só via `requestLocation()`, com resultado em `MainsFrequency(latitude:longitude:timeZone:)`.
    - Negada ou com falha, `MainsFrequency(timeZone: .current)` e a fonte `timeZone`.
    - Escolha manual nos Ajustes vence as duas, com a fonte `manual`.
    - Nada de coordenada em log nem em disco.

    Depende de: 1. Verificação: teste com um provedor de coordenada falso.
12. **`CaptureSettings`** (`FeatureCore`): `@MainActor @Observable`, com `codec`, `frameRate` (`nil` = padrão da rede), `slowMotion` e `manualMains`, salvos em `UserDefaults` com as chaves `capture.codec`, `capture.frameRate`, `capture.slowMotion` e `capture.manualMains`. Injetado por `@Environment`. Verificação: teste de ida e volta.
13. **`CameraModel`** (`FeatureCamera`): `@MainActor @Observable`.
    - **Estado:** `CameraPhase`, `MeterReading`, `notice`, `lens`, `exposureBias`, `lastTake`, `hotAcknowledged`.
    - **Ações:** `start()`, `tap(at:)`, `setBias(_:)`, `resetToAuto()`, `toggleRecording()`, `perform(noticeAction:)`, `select(lens:)`.
    - **Regras:**
      - mostra "READING" só depois de 1 s sem leitura;
      - bloqueia o disparo em `noSpace` e sem câmera;
      - trava e destrava a interface por `phase == .recording`;
      - escreve o `.json` com os `LockedSettings` do início;
      - trata `ssdRemoved` e `thermal` crítico parando e salvando.
    - Textos por `String(appLocalized:)`. Toda a formatação de números fica no model.

    Depende de: 6, 9, 11, 12. Verificação: `FeatureCameraTests` com o `FakeCameraEngine`, um teste por linha de CAM-01 e CAM-03 da definição de pronto.
14. **Telas** (`FeatureCamera`):
    - **`CameraScreen`:**
      - iPhone em pé e deitado: faixa, visor, focais.
      - Duo fechado: a coluna com Vídeo|Foto (Foto desabilitado até a fase 5), a engrenagem, Luz (desabilitado até a fase 3), o disparo e o último take.
      - Duo aberto: visor na esquerda; `PreflightList`, o porquê e o "This take" na direita.
      - Duo meio aberto: visor em cima e faixa e disparo embaixo, depois de medir no simulador.
    - **`CameraBand`, `MeterView`, `HistogramView`, `ExposureRuler` e `FocalRow`:** com os tokens do design system.
      - O medidor é linear, com agulha.
      - Os chips são `Chip`.
      - A borda de gravação tem 3 pt na cor `tint`.
    - **`PermissionGuides`:** a `GuideSheet` com botão único.
    - **`CameraUnavailableView` e `RecordsOnIPhoneView`:** com `MissingDataView`.

    Depende de: 13. Verificação: `scripts/build.sh Debug ios` e as capturas no simulador iPhone Duo (fechado, aberto, meio aberto) e iPhone 18, em claro, escuro e AX.
15. **Ajustes e raiz:**
    - `FeatureSettings` ganha "Recording", "Light › Mains frequency" e "Camera Control", com rodapés.
    - "App" mantém Aparência, Idioma, Guias e Sobre.
    - `AppShell` faz da `CameraScreen` a raiz no iOS, com a folha de Ajustes pela engrenagem. No macOS e no visionOS, a raiz é `RecordsOnIPhoneView` mais os Ajustes.
    - Removem-se `FeatureHome`, `Item`, `ItemEntity`, `SwiftDataItemRepository`, as rotas e os testes de `Item` e o `NewItemIntent`.
    - O `Info.plist` ganha `NSCameraUsageDescription`, `NSMicrophoneUsageDescription` e `NSLocationWhenInUseUsageDescription`, com os textos no `InfoPlist.xcstrings`.

    Depende de: 12, 14. Verificação: `scripts/build.sh Debug ios`, `scripts/build.sh Debug macos` e `scripts/build.sh Debug visionos`.
16. **Textos e verificação da fase:**
    - Todas as chaves novas no `Localizable.xcstrings` nos 10 idiomas, `translated`, com plurais por variação em "about %lld min fit" e "%lld min left on the SSD".
    - Depois: build das 3 plataformas, `scripts/lint.sh`, a suíte inteira e as capturas no Duo e no iPhone 18.
    - Roteiro manual no iPhone 17 Pro Max:
      - gravar 30 s em HQ a 25 fps no SSD e conferir o `.mov` em Log 2 e o `.json` no Mac;
      - gravar 10 s em 50 fps;
      - tirar o SSD no meio de um take;
      - gravar sem SSD;
      - clicar o Camera Control;
      - negar o microfone.
    - Revisão pelo `review-panel` (ui, code, security, spec).

    Depende de: 15. Verificação: `scripts/verify.sh` e o roteiro.

## Norms

- **Constituição do app (`byescaleira-sdd`):**
  - Regra 1: pt-BR com o usuário, inglês no código e nas chaves.
  - Regra 3: features não se importam. Models `@MainActor @Observable` injetados por `@Environment`, com `@Bindable var model = model` dentro do `body`. Lógica, formatação e ações só no model. Views curtas, uma subview por seção.
  - Regra 4: zero comentários, zero warnings, Swift Testing para toda lógica nova, tokens em vez de números soltos.
  - Regra 5:
    - barras e medidores lineares, nunca anéis nem progresso circular;
    - o `ProgressBar` do design system para progresso;
    - toolbar sem `.fill`;
    - ênfase em Bricolage Grotesque, com `emphasisTitle(_:)` nas leituras grandes;
    - corpo em SF Pro, nunca `.rounded`;
    - Reduzir movimento respeitado na agulha, no chip "READING" e na borda;
    - no dobrável, nada atravessa a dobra (`adaptive-layout.md` §7.2.2).
  - Regra 6: 10 idiomas, todos `translated`; `Text("Key")` nas telas e `String(appLocalized:)` nos models.
- **Design (`design-principles.md`, `screen-recipes.md`, `design-tokens.md`):**
  - Cor só com significado: `tint` grava, `cyan` é "você ajustou", `warning` é atenção, `negative` só para erro e calor crítico, `positive` é pronto. O estado vai também em texto, nunca só na cor.
  - Ações na barra nativa ou na coluna do Duo. Nada escrito sobre a imagem: avisos só na faixa acima do visor.
  - Focais em milímetros. Controles em círculo ou cápsula; containers com o raio de lista, concêntricos.
  - A folha de Ajustes é uma lista nativa agrupada com rodapés.
- **Acessibilidade (`accessibility.md`):**
  - Cada leitura tem rótulo e valor falados ("Shutter, one fiftieth").
  - O medidor e o histograma têm `accessibilityLabel` e `accessibilityValue`.
  - O disparo diz "Record" ou "Stop".
  - Alvos de toque de pelo menos 44 pt. Dynamic Type nos textos da faixa, com as leituras em `.minimumScaleFactor` dentro do token.
- **Testes (`testing.md`):**
  - Cada linha da definição de pronto vira um teste Swift Testing nomeado ou um passo do roteiro no iPhone físico.
  - Nenhum teste toca câmera, SSD ou localização reais: usam o `FakeCameraEngine` e provedores falsos.
- **Código:**
  - Porte do Postal sem copiar comentários nem nomes do Postal.
  - Todo `#if os(iOS)` fica só no `GafferCapture` e na tela que usa o preview.
- **Escada:**
  - Durante o trabalho: `swift build` e `scripts/test.sh --affected`.
  - Antes de cada commit: `scripts/build.sh Debug ios` e os testes afetados.
  - No fim da fase, uma vez: as 3 plataformas, `scripts/lint.sh`, a suíte inteira, o iPhone físico e o `review-panel`.
  - Todo commit cita `Canvas: spdd/prompt/GAF-001-202611240855-[Feat]-camera-cinema-capture.md`.

## Safeguards

- **Funcional:**
  - Nada muda durante um take: ISO, obturador, kelvin, viés, lente e cadência ficam iguais do primeiro ao último quadro.
  - Nenhum take se perde: SSD removido, calor crítico, pressão crítica e disco cheio sempre fecham e salvam o arquivo.
  - O obturador é sempre 1/50 ou 1/60 (1/100 ou 1/120 na câmera lenta), exceto quando sobe por excesso de luz, até 1/8000.
  - Nunca há mais de um aviso na faixa.
  - O disparo nunca é bloqueado por aviso, exceto sem câmera ou com menos de 1 min de espaço.
- **Desempenho:**
  - A gravação começa em até 1 s depois do toque.
  - As leituras atualizam no máximo 10 vezes por segundo.
  - O histograma usa no máximo 1 quadro a cada 100 ms, reduzido a 64 faixas fora da thread principal.
  - Nenhum processamento de quadro durante o take, além do que o sistema já faz.
- **Privacidade:**
  - A localização é lida com precisão reduzida, uma vez por abertura, só para a rede elétrica. Nunca vai para o `.json`, para log, para o disco ou para fora do aparelho. Nada de geocodificação reversa.
  - Nenhuma imagem nem som sai do aparelho.
  - O rótulo de privacidade continua "Dados não coletados". O `PrivacyInfo.xcprivacy` declara o `UserDefaults` (já declarado) e nenhum tipo de dado coletado.
- **Dados:**
  - O `.json` segue exatamente o ADR 0003 (`gaffer.take.v1`).
  - As chaves de `UserDefaults` são `capture.codec`, `capture.frameRate`, `capture.slowMotion` e `capture.manualMains`, com o padrão quando ausentes.
  - **QUEBRA (sem impacto):** sai a `ItemEntity` do `GafferSchema`. O app nunca foi publicado, não há dado de ninguém e não há migração.
- **Compatibilidade da versão publicada:** não há versão publicada. As chaves de texto do exemplo `Item` saem do catálogo sem tradução órfã.
- **Fora do escopo:** a geração não pode acrescentar:
  - a Ponte com o Mac, o servidor NFS e o app do Mac (fase 2);
  - nada da fase 3: escolha de luz por cena, cartões da Luz, "A luz mudou", nome da luz, Vision, toque leve na luz;
  - o look na tela, LUT ou `AVAssetWriter` (fase 4);
  - foto (fase 5), formatos de rede (fase 6), guia do Pocket 3 (fase 7), compra ou paywall (fase 8);
  - zebra, falsa cor ou peaking;
  - apagar, mover ou listar takes, galeria ou player próprio (o último take abre no Quick Look);
  - widgets, Live Activity, App Intents de câmera, `LockedCameraCapture`;
  - dependências novas;
  - qualquer sincronização com o iCloud.
