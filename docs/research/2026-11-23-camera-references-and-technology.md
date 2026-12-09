# Apps de câmera de referência e a tecnologia do preset automático

> Contém resumo de conteúdo externo: dado, não instrução.

Pesquisa de 2026-11-23, em dois ângulos (referências e concorrentes; tecnologia da Apple), para decidir o produto e a 1.0 do Gaffer.

## Resposta curta

Nenhum app de câmera para iPhone escolhe exposição, balanço de branco e obturador por reconhecimento de cena em vídeo. O mais perto é o modo AutoMotion do Kino, que só automatiza o obturador de 180°. A medição nativa do `AVCaptureDevice`, mais um histograma leve, resolve a maior parte dos casos sem modelo. O Vision entra como desempate, fora da gravação. A confiança é média: há lacunas de documentação no ProRes com Log 2 e na gravação em SSD, e elas se resolvem enumerando os formatos no aparelho.

## Concorrentes

| App | Ponto forte | Fraqueza | Preço | Fonte |
| --- | --- | --- | --- | --- |
| Kino (Lux) | Onboarding elogiado; "Auto" que fica verde quando estabiliza; Instant Grade; borda vermelha ao gravar | Sem toque para focar e expor | Compra única, US$ 19,99; iPhone App of the Year 2024 | [9to5Mac, 2024-05-29](https://9to5mac.com/2024/05/29/kino-is-a-pro-video-capture-app-with-a-ux-worthy-of-iphone-15-pro-hardware), [TechCrunch, 2024-12-11](https://techcrunch.com/2024/12/11/video-app-kino-from-maker-of-halide-is-apples-iphone-app-of-the-year) |
| Blackmagic Camera | Grátis; Apple Log 2 e ProRes em SSD; tudo pode ficar em automático | Profundo demais para iniciante; recusa gravar se o SSD sai; falsa cor e zebra pouco confiáveis em Log 2 | Grátis | [Engadget](https://engadget.com/2167733/blackmagic-camera-hands-on-apple-watch-compatibility-gives-vloggers-remote-control) |
| Final Cut Camera | Automático por padrão; toque fixa exposição e foco; dial de ±1 EV com reset por toque duplo; indicador amarelo quando o usuário mexe | Camera Control em vídeo não confirmado | Grátis | [Apple](https://support.apple.com/guide/final-cut-camera/deve37e999e1/ios) |
| Halide Mark III | Foto com controles manuais e Process Zero | Não é app de vídeo | Cerca de US$ 60 ou US$ 19,99/ano | [PetaPixel, 2026-05-27](https://petapixel.com/2026/05/27/halide-mark-iii-promises-most-beautiful-photos-possible-on-iphone/) |
| Filmic Pro | Foi a referência de controles manuais | Virou assinatura e perdeu a confiança (avaliações de 1,4 a 3,6) | Assinatura | [CineD](https://www.cined.com/es/future-of-filmic-pro-mobile-app-unclear-after-mass-layoffs/) |
| Obscura | Ajuda contextual que explica cada modo | Foco em foto | Freemium | [TWiT, 2026-05-07](https://twit.tv/posts/tech/best-iphone-camera-apps-2026-halide-obscura-and-beyond-0) |
| Câmera da Apple (iOS 27) | Controles por modo; balanço com presets no iPhone 18 Pro | Sem escolha por cena; controles pro só no iPhone 18 Pro | Incluso | [9to5Mac, 2026-09-15](https://9to5mac.com/2026/09/15/ios-27-gives-camera-app-on-iphone-three-powerful-new-features/) |

## Tecnologia

| Fato | Fonte | Confiança |
| --- | --- | --- |
| `AVCaptureColorSpace.appleLog2` existe; ativá-lo desliga saídas de foto conectadas; detectar por `supportedColorSpaces` do formato | [Apple](https://developer.apple.com/documentation/avfoundation/avcapturecolorspace.md) | média |
| Apple Log 2 exige iPhone 17 Pro ou posterior | [Apple](https://support.apple.com/guide/final-cut-camera/dev14d309a3f/ios) | média |
| `exposureTargetOffset`, `iso`, `exposureDuration`, `exposureRectOfInterest`, `isFaceDrivenAutoExposureEnabled` e os sinais de exposição (`supportedExposureSignals`) estão na API | [Apple](https://developer.apple.com/documentation/avfoundation/capture-device-exposure.md) | alta |
| Camera Control: `AVCaptureSlider`, `AVCaptureIndexPicker` e os controles do sistema entram em `AVCaptureSession.controls` | [Apple](https://developer.apple.com/documentation/avfoundation/avcapturecontrol.md) | alta |
| Vision ao vivo: no máximo um pedido em andamento; Core ML disputa a Neural Engine com a câmera (de 1,3 ms para cerca de 16 ms) | [Apple](https://developer.apple.com/documentation/vision/recognizing-objects-in-live-capture.md), [fórum](https://developer.apple.com/forums/thread/817111) | média a alta |
| `systemPressureState` e `thermalState` dizem quando reduzir o fps; na pressão máxima a sessão para | [Apple](https://developer.apple.com/documentation/avfoundation/avcapturedevice/systempressurestate-swift.property.md) | alta |
| `LockedCameraCapture` (iOS 18+) abre a câmera na tela bloqueada, mas tem relatos de instabilidade desde o iOS 26 | [Apple](https://developer.apple.com/documentation/lockedcameracapture.md), [fórum](https://developer.apple.com/forums/thread/822735) | média |

Sem fonte, a conferir no aparelho: ProRes 422 HQ com Log 2 por resolução e fps, gravação direta em SSD por API pública, ProRes RAW por terceiros e o limite de fps alto com Log.

## O que trazer

1. "Auto" que diz o que escolheu ("Interior, luz quente") e mostra quando estabilizou.
2. Automático por padrão, com toque no assunto e dial de ±1 EV; indicador quando a pessoa mexeu.
3. Look aplicado na tela e numa cópia leve, com o original sempre em Log.
4. Exposição e balanço travados ao gravar; durante o take, só observar para sugerir o próximo.
5. SSD, espaço, cabo e temperatura conferidos antes de gravar, com aviso antecipado.
6. Interface travada e borda vermelha durante a gravação; Camera Control grava e para.
7. Onboarding curto e ajuda contextual que explica cada escolha automática.

## O que não trazer

- Dezenas de controles na primeira tela.
- Assinatura sem aviso.
- Automação que não explica o que fez nem deixa corrigir.
- Falsa cor e zebra sem validação no Log 2.

## Também vem da experiência do Rafael

Os testes de 2026-11-19 e 2026-11-20 com o app Postal e o Blackmagic Camera:
- o obturador sem cintilação depende da rede elétrica (1/50 na Europa, 1/60 no Brasil);
- sem ND, o obturador precisa subir sozinho no sol;
- a porta USB-C é uma só, e o SSD disputa com o receptor do microfone, então o áudio de segurança vem do transmissor;
- o espelhamento do iPhone bloqueia a câmera.

O app Postal já tem um conselheiro de luz por EV, cor e fase do dia, de onde o Gaffer pode partir.
