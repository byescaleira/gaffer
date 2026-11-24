# GAF-001 · QA

| Roteiro | Resultado | Evidência |
| --- | --- | --- |
| Primeira abertura no simulador (iPhone 18 Pro): guia de localização, alerta do sistema, câmera pronta | passou | `iphone18-ready-dark.png` |
| Câmera pronta: AUTO, 1/50 · 800 · 3200K, agulha, histograma, focais, disparo | passou | `iphone18-ready-dark.png`, `iphone18-ready-light.png` |
| Gravar e parar: REC, cadeados, borda magenta, controles apagados | passou | `iphone18-recording.png`, `iphone18-after-take.png` |
| Tamanho de texto de acessibilidade | passou depois da correção (focais numa linha, rótulos inteiros) | `iphone18-ready-ax.png` |
| Duo fechado, aberto e meio aberto; iPhone deitado | não executado: o Duo estava em uso por outra sessão; a matriz de testes de UI (`scripts/ui-matrix.sh`) ficou para depois, a pedido do Rafael | — |
| Gravar 30 s em ProRes HQ no SSD, 50 fps, tirar o SSD no take, sem SSD, Camera Control, microfone negado, `.json` no Mac | não executável aqui: só no iPhone 17 Pro Max | — |
| Testes automáticos | passou: 168 testes do pacote, lint 0 violações, builds iOS, macOS, visionOS e iPhone físico | — |
