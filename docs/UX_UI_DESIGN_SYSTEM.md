# UX, UI, Ergonomia Multiplataforma e Identidade Visual Oficial

> Guia visual e ergonômico do **Project ExoFront (`v1.0.0+2`)**, detalhando o logo oficial **Exo-Vanguard Crest**, a paleta de alto contraste, os controles híbridos completos (Navegador e Celular), o Minimapa Tático e o botão discreto de atualização.

**Navegação rápida:** [Voltar ao README](../README.md) • [SVG Mestre do Logo (`exofront_logo.svg`)](../assets/branding/exofront_logo.svg) • [Minimapa Tático (`tactical_minimap.dart`)](../lib/src/ui/widgets/tactical_minimap.dart) • [Tutorial Mobile](./MOBILE_INSTALL_AND_UPDATES.md)

---

## 1. Logo Oficial do Aplicativo: "Exo-Vanguard Crest"

Para presença imediata na área de aplicativos do celular (Android e iOS) e no navegador:
- **Significado Visual:** Escudo octogonal orbital sobre o horizonte de *Kepler-442c*, asas da Vanguarda em formato de **"E"** e núcleo energético *Exo-Âmbar*.
- **Safe-Zone de 66% (`1024x1024`):** Zero cortes em máscaras redondas, *squircle* ou quadradas.
- **Cobertura Nativa Completa:** Android Adaptativo + Monocromático (Android 13+), iOS Opaco + Dark/Tinted (iOS 18+) e Web/PWA Maskable.

---

## 2. Paleta Oficial de Cores Sci-Fi

| Token | Código Hex | Uso na Interface e no Campo de Batalha |
| :--- | :---: | :--- |
| `bgVoid` | `#070B14` | Espaço profundo e economia de bateria em telas OLED. |
| `bgPanel` | `#0D1729` | Painéis táticos translúcidos do HUD e modais de campanha. |
| `bgCard` | `#13223B` | Cartões do Menu Principal, Códice de 30 Objetos e Replays. |
| `cyanTactical` | `#00E5FF` | Vanguarda Helion, seleção principal e *Sobrecarga Égide*. |
| `amberCore` | `#FFB800` | Suprimento, Pontos de Encontro (*Rally Points*) e badge discreto de atualização. |
| `synapseCrimson` | `#FF3D71` | Coletivo Synapse, modo *Atacar-Movendo* e alertas hostis. |
| `emeraldOk` | `#10B981` | Íon-Plasma, fantasma válido de construção livre e integridade `SHA-256`. |

---

## 3. Matriz Completa de Controles: Navegador vs. Celular

| Ação Tática | No Navegador (Mouse + Teclado) | No Celular (Android & iOS Touch) |
| :--- | :--- | :--- |
| **Seleção Individual / Esquadrão** | Clique esquerdo / Arrastar caixa com botão esquerdo | Toque simples / Arrastar com **1 dedo** no modo `Selecionar` |
| **Mover / Coletar / Atacar / Ponto de Encontro** | **Clique direito** contextual sobre chão, recurso, inimigo ou com estrutura selecionada | Alternar `Mover` ou `Atacar (A)` na barra inferior e tocar no mapa (ou tocar direto no alvo) |
| **Construção Livre de Estruturas** | Tecla **`B`** → escolher estrutura → clique em área verde | Botão **`Construir (B)`** → escolher estrutura → tocar no terreno verde |
| **Habilidade Suprema do Comandante** | Tecla **`Q`** | Botão luminoso **`⚡ Sobrecarga / Tempestade (Q)`** na barra inferior |
| **Grupos de Controle (`1–4`)** | **`Ctrl + 1..4`** grava esquadrão • **`1..4`** seleciona/centraliza | **Toque longo** em `G1..G4` grava • **Toque simples** seleciona/centraliza |
| **Selecionar Sonda / Operário** | Tecla **`W`** | Toque direto ou treino rápido na barra inferior |
| **Navegação Rápida por Minimapa** | Clique/arraste esquerdo move câmera; clique direito move tropa | Toque ou arraste sobre o **Minimapa Tático** no canto superior esquerdo |
| **Câmera, Zoom, Som e Pausa** | Setas + Scroll • **`M`** (Som) • **`P`** (Pausa) | Arrastar com **2 dedos** + **Pinça** • Ícones de volume e pausa no topo |

---

## 4. UX do Botão Discreto de Atualização

- Localizado exclusivamente no **canto superior direito do Menu Principal** ([`discrete_update_badge.dart`](../lib/src/ui/widgets/discrete_update_badge.dart)).
- Nunca interrompe partidas em andamento; exibe notas em português, tamanho do download e validação criptográfica `SHA-256` em 1 toque, com gaveta rolável adaptada à altura horizontal de celulares.

---

## 5. Arquitetura de Orientação Paisagem (Tela Virada Automaticamente — `RN-025`)

Um RTS tático com mapas horizontais (`48x32` a `60x40`) exige visão panorâmica lateral. Por isso, o [`ScreenOrientationService`](../lib/src/services/screen_orientation_service.dart) opera em 3 camadas coordenadas:
1. **Nativo Android (`sensorLandscape`) e iOS (`LandscapeLeft/Right`):** Assim que o jogo é aberto no celular, a tela vira automaticamente para a horizontal (em qualquer um dos dois lados) em modo `immersiveSticky` sem barras do sistema — mesmo se o usuário estiver com a rotação automática do telefone desativada.
2. **Navegador Mobile (`Fullscreen + Screen Orientation Lock API`):** Ao tocar para iniciar uma operação, o app solicita tela cheia e trava `landscape` via `dart:js_interop`. Em navegadores que não suportam trava automática por script (como o Safari iOS em aba comum), uma **Guarda Tática de Paisagem** pausa a partida e orienta o giro imediato do aparelho.
3. **Deck Panorâmico de 2 Colunas e Câmera Auto-Enquadrada:** Em telas horizontais compactas (`altura < 540px`), o Menu Principal organiza-se em duas colunas lado a lado sem necessidade de rolagem longa, e `ExoFrontFlameGame.onGameResize` ajusta automaticamente o zoom (`cellSize = 24`) e centraliza o QG assim que a rotação conclui.

---

## 6. Sequência de Abertura Cinemática, Attract Mode e Botão `START` (`RN-026`)

Projetada em [`opening_intro_screen.dart`](../lib/src/ui/opening_intro_screen.dart) + [`flutter_bootstrap.js`](../web/flutter_bootstrap.js) para entregar imersão digna dos clássicos RTS sem sacrificar velocidade:
1. **Zero-Flash Boot (`t = 0.0s`):** Splash nativo Android (`values-v31` + `launch_background.xml`), iOS (`LaunchScreen.storyboard`) e pré-loader SVG em `web/index.html` compartilham exatamente o fundo `#070B14` e o emblema **Exo-Vanguard Crest**, fundindo-se ao primeiro quadro do Flutter com crossfade suave.
2. **Renderização Procedural a 120 FPS (Zero GC):** Campo estelar em 3 camadas renderizado em lote via `canvas.drawPoints`, atmosfera luminosa de *Kepler-442c* com `RadialGradient`, cápsulas de pouso *Bastião MK-IV* e fendas sinápticas sem uso de `saveLayer` ou `MaskFilter.blur`.
3. **Attract Mode RTS em Tempo Real + Botão `START`:** Ao atingir a tela de título (ou tocar em `PULAR INTRO`), uma batalha real IA vs. IA roda ao vivo sob vinheta tática enquanto o botão energético **`START`** pulsa aguardando o comando — cujo toque já destrava o sintetizador de áudio e a trava de tela cheia horizontal em navegadores mobile.
