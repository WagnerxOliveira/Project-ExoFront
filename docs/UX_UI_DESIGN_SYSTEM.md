# UX, UI, Tipografia Offline AAA, Iconografia Vetorial `O(1)`, Console Soberano Centralizado e Controles (`v5.0.0+25`)

> Guia visual e ergonômico oficial de **TERRAVEIN: SOVEREIGNS OF 3021 (`v5.0.0+25`)**, detalhando a tipografia sci-fi offline (`Orbitron`, `Rajdhani`, `JetBrainsMono`), a wordmark metálico-prismática (`TerraVeinTitleWordmark`), os 6 Brasões Heráldicos Vetoriais (`SovereignCrestWidget`), os 24 Ícones Táticos Vetoriais (`TerraVeinIcon` / `TacticalIconBox`), o **Console Holográfico Octogonal Centralizado** com **Seletor de Dificuldade em 1 Toque**, o **Indicador de Fase Estratégica** no HUD de Batalha, a escala legível (`cellSize: 40px`, zoom `16..68px`), os controles híbridos e a atualização em 1 toque.

**Navegação rápida:** [Voltar ao README](../README.md) • [Dossiê do Vale (`SINGULARITY_VALLEY_NEXUS.md`)](./SINGULARITY_VALLEY_NEXUS.md) • [Dossiê AXIOM-0 (`AXIOM_0_DOSSIER_AND_TROOPS.md`)](./AXIOM_0_DOSSIER_AND_TROOPS.md) • [Esqueleto & DP AXIOM-0 (`AXIOM_0_SKELETON_AND_MOVEMENT.md`)](./AXIOM_0_SKELETON_AND_MOVEMENT.md) • [Wordmark (`terravein_title_wordmark.dart`)](../lib/src/ui/widgets/terravein_title_wordmark.dart) • [Ícones & Brasões (`terravein_icons.dart`)](../lib/src/ui/widgets/terravein_icons.dart) • [Retrato 3D (`model_3d_preview_widget.dart`)](../lib/src/ui/widgets/model_3d_preview_widget.dart) • [Minimapa Tático (`tactical_minimap.dart`)](../lib/src/ui/widgets/tactical_minimap.dart) • [Tutorial Mobile](./MOBILE_INSTALL_AND_UPDATES.md)

---

## 1. Sistema Tipográfico Offline AAA, Iconografia Vetorial `O(1)` & Console Soberano Centralizado

- **Tipografia Sci-Fi Empacotada Offline (`assets/fonts/`, Zero FOUT):** `Orbitron` (`w700`/`w900`) para a Wordmark Oficial, cabeçalhos de Soberanos e CTAs primários; `Rajdhani` (`w500`/`w600`/`w700`) com abertura generosa (`letterSpacing: 0.35–0.65`, `height: 1.38–1.44`) para cartões táticos, botões e diálogos; e `JetBrainsMono` (`w500`/`w700`, com cobertura nativa de `Ω`) para contadores de Mana/Suprimento, hashes determinísticos e atalhos `[1..6]`.
- **Wordmark Monumental (`TerraVeinTitleWordmark`):** Combina `Orbitron` (`w900`), chanfro profundo + halo da facção, `ShaderMask` metálico-prismático cacheado em **`O(1)`** e filamento sub-crustal vetorial das *TerraVeins* com nó cristalino facetado (`ui.Picture` Zero-GC), mantendo estritamente um único `Text('TERRAVEIN: SOVEREIGNS OF 3021')` acessível na árvore.
- **6 Brasões Heráldicos Vetoriais (`SovereignCrestWidget`) & 24 Ícones Táticos (`TerraVeinIcon` / `TacticalIconBox`):** Pré-gravados em `ui.Picture` com lookup **`O(1)`** e Zero-GC — *Coroa Helioprisma*, *Hexa-Tesseract*, *Cromo-Valquíria*, *Triskelion de Veyr*, *Brasão Dracônico Bio-Quitinoso* e *Capsídeo Quântico Phage-Ω*, além de micro-molduras chanfradas luminosas para as 6 categorias do arsenal, telemetria HUD e os 8 módulos da Doca de Modos.
- **Console Holográfico Octogonal Centralizado (`ChamferedHoloContainer`, `Alignment.center`, `maxWidth: 860px`) & 6 Teatros Panorâmicos Ao Vivo (`O(1)`):** O contêiner principal do Soberano ocupa o centro nobre da tela com chanfros de `45°`, vidro obsidiana multicamada, cantoneiras HUD, cabeçalho completo sem truncamento, estação 3D rotativa de 8 peças à esquerda e grade tática `2x3` à direita, enquanto o gameplay 3D ao vivo (`focalScreenX = 0.50`) circunda todo o perímetro da tela e hiberna a `0%` de CPU ao abrir a `BattleScreen`.
- **Retratos 3D Rotativos ao Vivo (`Model3DPreviewWidget`):** Inspirado nos consoles clássicos de *Outlive*, toda entidade selecionada no campo de batalha, no pedestal 3D do Console Central ou entre as **83 entidades do Códice Soberano** exibe seu modelo volumétrico 3D em rotação contínua Zero-GC (`CustomPainter(repaint: phaseListenable)`).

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
- **Seletor de Dificuldade em 1 Toque no Console Soberano (`MainMenuScreen`):** Barra compacta responsiva (`Key('difficulty_chip_<id>')`) acima do botão de partida com as 4 opções (*Construtor*, *Iniciado* [padrão], *Veterano*, *Demiurgo*), sincronizada ao modal de escaramuça e livre de *overflow* em `800×360` com `TextScaler 2.0x`.
- **Indicador de Fase Estratégica no HUD de Batalha (`BattleScreen`):** Pílula tática discreta (`Key('battle_strategic_phase_pill')`) na barra superior exibindo em tempo real *Pacto de Fundação* (com contagem regressiva da janela de paz), *Disputa de Santuários* ou *Guerra Soberana*, acompanhada de câmera tática legível (`cellSize = 40.0 px` / `32.0 px` compacto, faixa de zoom `16.0..68.0 px`) e Minimapa Tático com cache geracional `4 Hz`.
- **Botão Discreto de Atualização (`discrete_update_badge.dart`):** Integrado no topo direito da barra de comando principal, exibe **`Atualizar v5.0.0`** quando há nova versão em `public.app_releases` ou GitHub Releases e valida o `SHA-256` *fail-closed* antes de acionar o instalador.
