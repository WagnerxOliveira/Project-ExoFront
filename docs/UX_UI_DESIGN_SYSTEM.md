# UX, UI, Retratos 3D, Ergonomia Multiplataforma e Identidade Visual (`v4.2.0+12`)

> Guia visual e ergonômico oficial de **TERRAVEIN: SOVEREIGNS OF 3021 (`v4.2.0+12`)**, detalhando o brasão **TerraVein Crest**, a paleta das 6 facções soberanas, os retratos volumétricos 3D ao vivo, os controles híbridos (Navegador e Celular), o Minimapa Tático com alertas `⚡` e o botão discreto de atualização.

**Navegação rápida:** [Voltar ao README](../README.md) • [Retrato 3D (`model_3d_preview_widget.dart`)](../lib/src/ui/widgets/model_3d_preview_widget.dart) • [Minimapa Tático (`tactical_minimap.dart`)](../lib/src/ui/widgets/tactical_minimap.dart) • [Tutorial Mobile](./MOBILE_INSTALL_AND_UPDATES.md)

---

## 1. Identidade Visual, Command Deck com Gameplay Ao Vivo (`O(1)`) & Retratos Volumétricos 3D

- **Brasão Oficial (`terravein_crest_1024.png`):** Presente nos ícones nativos Android, iOS e PWA, tela de abertura e barra superior do Command Deck.
- **Command Deck Assimétrico & 6 Teatros de Gameplay Ao Vivo ([`sovereign_live_backdrop.dart`](../lib/src/ui/widgets/sovereign_live_backdrop.dart)):** Na Tela Inicial ([`main_menu_screen.dart`](../lib/src/ui/main_menu_screen.dart)), alternar entre qualquer um dos 6 Soberanos (por toque, clique ou teclas `1–6` e `←`/`→`) troca instantaneamente em **`O(1)`** para uma batalha 3D ao vivo jogando com o Soberano escolhido (montado em sua Montaria 3D, empunhando a Arma Suprema, com 3+ Cristais plugados e Poder Volumétrico ativo) sob iluminação e partículas exclusivas de seu bioma (*Alvorada Helioprisma*, *Singularidade Ciano-Titânio*, *Forja Termo-Valquíria*, *Nebulosa Dimensional de Veyr*, *Selva Bioluminescente Primordial* e *Eclipse Bio-Quântico Phage-Ω*), hibernando automaticamente a `0%` de CPU ao abrir a `BattleScreen`.
- **Retratos 3D Rotativos ao Vivo (`Model3DPreviewWidget`):** Inspirado nos consoles clássicos de *Outlive*, toda entidade selecionada no campo de batalha, na vitrine interativa de 8 slots 3D do Command Deck ou entre as **83 entidades do Códice Soberano** exibe seu modelo volumétrico 3D em rotação contínua Zero-GC (`CustomPainter(repaint: phaseListenable)`) sobre pedestal holográfico.

---

## 2. Paleta Oficial Sci-Fi 3021 & Cores dos 6 Soberanos

| Token / Facção | Primária | Acento | Uso na Interface e Modelagem 3D |
| :--- | :---: | :---: | :--- |
| `bgVoid` / `bgPanel` / `bgCard` | `#060D16` | `#0B1726` / `#112338` | Fundo espacial profundo e painéis táticos translúcidos. |
| `solarHuman` (*Aurélio Vance*) | `#00E5FF` | `#FACC15` | Torres brancas/ouro, domos fotônicos e feixes solares. |
| `axiomMachine` (*AXIOM-0*) | `#38BDF8` | `#E2E8F0` | Titânio escuro, runas neon ciano e esferas de cromo. |
| `chromeCyborg` (*Valéria Kross*) | `#FF3D71` | `#FB923C` | Aço industrial, fornalhas em brasa e chamas termobáricas. |
| `astralAlien` (*Zha'Kael*) | `#A855F7` | `#22D3EE` | Cromo-violeta dimensional, cilindros de plasma e quasar. |
| `gaiaMonster` (*Krag'Mora*) | `#10B981` | `#84CC16` | Carapaças quitinosas vivas e bioluminescência esmeralda. |
| `phageVirus` (*Nyx-Phage*) | `#EC4899` | `#14B8A6` | Cápsides nanovirais magenta-turquesa e névoas bio-quânticas. |

---

## 3. Matriz Completa de Controles: Navegador vs. Celular

| Ação Tática | No Navegador (Mouse + Teclado) | No Celular (Android & iOS Touch) |
| :--- | :--- | :--- |
| **Seleção Individual / Esquadrão** | Clique esquerdo / Arrastar caixa com botão esquerdo | Toque simples / Arrastar com **1 dedo** no modo `Selecionar` |
| **Mover / Plugar Cristal / Atacar / Rally** | **Clique direito** contextual sobre chão, Santuário de Cristal ou inimigo | Alternar `Mover` ou `Atacar (A)` na barra inferior e tocar no mapa (ou tocar direto no alvo) |
| **Construção 3D (`Cristal`, `Base`, `Usina`, `Arma`)** | Tecla **`B`** → escolher estrutura 3D → clicar em terreno/Santuário válido | Botão **`Construir (B)`** → escolher estrutura → tocar no local válido |
| **Treino / Forja Rápida (`1–6`)** | Teclas **`1..6`** (ou botões da barra inferior) | Botões rápidos de Montaria, Construtor, Monstro, Tank, Nave e Arma Suprema |
| **Poder Único do Soberano / Selecionar Herói** | Tecla **`Q`** (Poder) • Tecla **`H`** (Selecionar Soberano) | Botão **`⚡ Poder (Q)`** e botão **`👑 Soberano`** na barra inferior |
| **Grupos de Controle (`1–4`)** | **`Ctrl + 1..4`** grava esquadrão • **`1..4`** seleciona/centraliza | **Toque longo** em `G1..G4` grava • **Toque simples** seleciona/centraliza |
| **Minimapa Tático com Alertas `⚡`** | Clique/arraste esquerdo move câmera; clique direito move tropa | Toque ou arraste sobre o **Minimapa Tático** no canto superior esquerdo |
| **Câmera, Zoom, Som e Pausa** | Setas + Scroll • **`M`** (Som) • **`P`** (Pausa) | Arrastar com **2 dedos** + **Pinça** • Ícones de música e pausa no topo |

---

## 4. Orientação Paisagem Automática & Atualização Discreta em 1 Toque

- **Modo Paisagem Automático:** Força `sensorLandscape` + `immersiveSticky` nativamente em Android/iOS, `Fullscreen + Orientation Lock` na Web e Guarda Tática no Safari iOS, mantendo zero *overflow* em alturas compactas (`360px–430px`).
- **Botão Discreto de Atualização (`discrete_update_badge.dart`):** Integrado no topo direito da barra de comando principal, exibe **`Atualizar v4.2.0`** quando há nova versão em `public.app_releases` ou GitHub Releases e valida o `SHA-256` *fail-closed* antes de acionar o instalador.
