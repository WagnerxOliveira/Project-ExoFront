# UX, UI, Tipografia Offline AAA, Iconografia Vetorial `O(1)`, Console Tático Compacto (`v5.5.0+32`) e Controles

> Guia visual e ergonômico oficial de **TERRAVEIN: SOVEREIGNS OF 3021 (`v5.5.0+32`)**, detalhando a tipografia sci-fi offline (`Orbitron`, `Rajdhani`, `JetBrainsMono`), a wordmark metálico-prismática (`TerraVeinTitleWordmark`), os 6 Brasões Heráldicos Vetoriais (`SovereignCrestWidget`), os 24 Ícones Táticos Vetoriais (`TerraVeinIcon` / `TacticalIconBox`), o **Console Holográfico Octogonal Centralizado** da Tela Inicial, o **Console Tático Retangular Compacto Invertido (`TacticalCommandDeckHud`, `maxWidth: 980px`)** com botões `[A][S][B] | [1..6]` e **6 Quadradinhos HD Animados das Tropas no Topo**, **Escudo `O(1)` Anti-Edge-Scroll**, **Minimapa no Centro Inferior Exato (`X = 50%`)**, **Bússola Holográfica `N • E • S • W`**, **Cápsulas `ATK | ARMOR | RANGE` (`TacticalCombatStatsBar`)**, **Poderes de Teclado (`[Q]` + `[W]`, `[E]`, `[R]`)** e **Vozes Multi-Clipe Round-Robin `O(1)`**.

**Navegação rápida:** [Voltar ao README](../README.md) • [Dossiê do Vale (`SINGULARITY_VALLEY_NEXUS.md`)](./SINGULARITY_VALLEY_NEXUS.md) • [Dossiê AXIOM-0 (`AXIOM_0_DOSSIER_AND_TROOPS.md`)](./AXIOM_0_DOSSIER_AND_TROOPS.md) • [Esqueleto & DP AXIOM-0 (`AXIOM_0_SKELETON_AND_MOVEMENT.md`)](./AXIOM_0_SKELETON_AND_MOVEMENT.md) • [Wordmark (`terravein_title_wordmark.dart`)](../lib/src/ui/widgets/terravein_title_wordmark.dart) • [Ícones & Brasões (`terravein_icons.dart`)](../lib/src/ui/widgets/terravein_icons.dart) • [Console de Batalha (`tactical_command_deck_hud.dart`)](../lib/src/ui/widgets/tactical_command_deck_hud.dart) • [Minimapa Tático (`tactical_minimap.dart`)](../lib/src/ui/widgets/tactical_minimap.dart) • [Tutorial Mobile](./MOBILE_INSTALL_AND_UPDATES.md)

---

## 1. Sistema Tipográfico Offline AAA, Iconografia Vetorial `O(1)` & Console Soberano Centralizado

- **Tipografia Sci-Fi Empacotada Offline (`assets/fonts/`, Zero FOUT):** `Orbitron` (`w700`/`w900`) para a Wordmark Oficial, cabeçalhos de Soberanos e CTAs primários; `Rajdhani` (`w500`/`w600`/`w700`) com abertura generosa (`letterSpacing: 0.35–0.65`, `height: 1.38–1.44`) para cartões táticos, botões e diálogos; e `JetBrainsMono` (`w500`/`w700`, com cobertura nativa de `Ω`) para contadores de Mana/Suprimento, hashes determinísticos e atalhos `[1..6]`.
- **Wordmark Monumental (`TerraVeinTitleWordmark`):** Combina `Orbitron` (`w900`), chanfro profundo + halo da facção, `ShaderMask` metálico-prismático cacheado em **`O(1)`** e filamento sub-crustal vetorial das *TerraVeins* com nó cristalino facetado (`ui.Picture` Zero-GC), mantendo estritamente um único `Text('TERRAVEIN: SOVEREIGNS OF 3021')` acessível na árvore.
- **6 Brasões Heráldicos Vetoriais (`SovereignCrestWidget`) & 24 Ícones Táticos (`TerraVeinIcon` / `TacticalIconBox`):** Pré-gravados em `ui.Picture` com lookup **`O(1)`** e Zero-GC — *Coroa Helioprisma*, *Hexa-Tesseract*, *Cromo-Valquíria*, *Triskelion de Veyr*, *Brasão Dracônico Bio-Quitinoso* e *Capsídeo Quântico Phage-Ω*, além de micro-molduras chanfradas luminosas para as 6 categorias do arsenal, telemetria HUD e os 8 módulos da Doca de Modos.
- **Console Holográfico Octogonal Centralizado (`ChamferedHoloContainer`, `Alignment.center`, `maxWidth: 860px`) & 6 Teatros Panorâmicos Ao Vivo (`O(1)`):** O contêiner principal do Soberano ocupa o centro nobre da tela com chanfros de `45°`, vidro obsidiana multicamada, cantoneiras HUD, cabeçalho completo sem truncamento, estação 3D rotativa de 8 peças à esquerda e grade tática `2x3` à direita, enquanto o gameplay 3D ao vivo (`focalScreenX = 0.50`) circunda todo o perímetro da tela e hiberna a `0%` de CPU ao abrir a `BattleScreen`.
- **Console Tático Retangular Compacto de Batalha (`TacticalCommandDeckHud`, `Alignment.bottomCenter`, `maxWidth: 980px`) & Retratos Vivos `60–144 FPS` (`Zero-GC`):** Substitui a antiga barra larga por um console chanfrado simétrico (`[ Ala Esquerda W | Núcleo Central: Minimapa + G1..G4 | Ala Direita W ]`), liberando 100% do canto superior esquerdo e das laterais inferiores. A **Ala Esquerda** monitora permanentemente o Soberano (`LiveSovereignPortraitWidget` animado via `CustomPainter(repaint: portraitPhaseNotifier)` em `RepaintBoundary` sem `setState` por frame, barras vivas de Vida/Escudo com `+regen/s`, Dano/DPS/Blindagem/Alcance, barra dourada `[Q]` e teclas `[F][X] Construir (B) | [1..6]`), enquanto a **Ala Direita** exibe a tropa/estrutura focada (`LiveTroopHoloPortraitWidget` *Holo-Lit 3D*, subgrupos `[TAB]`, poderes `[E]`, `[R]`, `[T]` e grade inferior de 6 mini-retratos vivos do esquadrão).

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
| **Seleção Individual / Esquadrão** | Clique esquerdo / Arrastar caixa LMB • **Segurar Botão Direito em área vazia + arrastar** (sem unidade/Soberano selecionado) varre tropas aliadas & Soberano | Toque simples / Arrastar com **1 dedo** no modo `Selecionar` |
| **Mover / Plugar Cristal / Atacar / Rally** | **Clique direito** contextual sobre chão, Santuário de Cristal ou inimigo | Alternar `Mover` ou `Atacar (A)` na barra inferior e tocar no mapa (ou tocar direto no alvo) |
| **Construção 3D (`Cristal`, `Base`, `Usina`, `Arma`)** | Tecla **`B`** → atalhos **`Z`, `X`, `C`, `V`** (ou `Shift+1..4` / clique) → clicar em terreno/Santuário válido | Botão **`Construir (B)`** (no topo do console!) → escolher estrutura no popover → tocar no local válido |
| **Treino / Forja Rápida (`1–6`)** | Teclas **`1..6`** diretas (sempre acionam `[1] MNT` .. `[6] ULT ❖`, nunca bloqueadas por grupos!) | Slots `[1]..[6]` de Montaria, Construtor, Monstro, Tank, Nave e Arma Suprema `Ω` |
| **Poder Ativo do Soberano (`[Q]`) & Foco (`[H]`)** | Tecla **`Q`** (a qualquer momento!) • **`H`** trava/destrava câmera • **Clique `LMB` em área vazia solta `[H]` instantaneamente** | Barra dourada **`[Q] ⚡ Poder (Q)`** e retrato vivo / botão **`[H]`** na Ala Esquerda |
| **Poderes Táticos das Tropas (`[W]`, `[E]`, `[R]`) & `[TAB]`** | Teclas **`W`**, **`E`**, **`R`** (habilidades 1–3) • **`Tab`** (ciclar subtipo ou alternar Soberano ↔ Tropas com voz!) • **`Shift+Tab`** (construtor) | Botões **`[W]`**, **`[E]`**, **`[R]`**, badge **`[TAB]`** e grade superior de 6 quadradinhos HD das tropas na Ala Direita |
| **Grupos de Controle (`1–4`)** | **`Ctrl + 1..4`** grava esquadrão • **`Alt + 1..4`** / **`F1..F4`** (ou chips `1..4` / `G1..G4`) seleciona/centraliza | **Toque longo** em `G1..G4` grava • **Toque simples** seleciona/centraliza |
| **Minimapa Tático Central com Alertas `⚡`** | Clique/arraste esquerdo move câmera (`0ms`); clique direito move tropa | Toque ou arraste sobre o **Minimapa Tático** no **Centro Inferior** do console |
| **Câmera, Zoom, Tela Cheia, Som e Pausa** | **Setas Direcionais (`↑ ↓ ← →`)** / `Alt+WASD` / Bordas livres (com escudo `O(1)` sobre o HUD!) + Scroll • **`F11`** (Tela Cheia) • **`M`** (Som) • **`P`** (Pausa) | Arrastar com **2 dedos** + **Pinça** • Ícones de tela cheia, música e pausa no topo |

---

## 4. Orientação Paisagem Automática & Atualização Discreta em 1 Toque

- **Modo Paisagem Automático:** Força `sensorLandscape` + `immersiveSticky` nativamente em Android/iOS, `Fullscreen + Orientation Lock` na Web e Guarda Tática no Safari iOS, mantendo zero *overflow* em alturas compactas (`360px–430px`).
- **Seletor de Dificuldade em 1 Toque no Console Soberano (`MainMenuScreen`):** Barra compacta responsiva (`Key('difficulty_chip_<id>')`) acima do botão de partida com as 4 opções (*Construtor*, *Iniciado* [padrão], *Veterano*, *Demiurgo*), sincronizada ao modal de escaramuça e livre de *overflow* em `800×360` com `TextScaler 2.0x`.
- **Indicador de Fase Estratégica no HUD de Batalha (`BattleScreen`):** Pílula tática discreta (`Key('battle_strategic_phase_pill')`) na barra superior exibindo em tempo real *Pacto de Fundação* (com contagem regressiva da janela de paz), *Disputa de Santuários* ou *Guerra Soberana*, acompanhada de câmera tática legível (`cellSize = 40.0 px` / `32.0 px` compacto, faixa de zoom `16.0..68.0 px`) e Minimapa Tático com cache geracional `4 Hz`.
- **Botão Discreto de Atualização (`discrete_update_badge.dart`):** Integrado no topo direito da barra de comando principal, exibe **`Atualizar v5.5.0`** quando há nova versão em `public.app_releases` ou GitHub Releases e valida o `SHA-256` *fail-closed* antes de acionar o instalador.

---

## Atualização `v6.1.0+39` — Muros `1×1` Colados Sem Buracos, Matriz Holográfica `Hold-[B]` AAA & 18 Quartéis, Fábricas e Hangares em Blender `3.6.23`

- **Muralhas Contíguas `1×1` Sem Vãos (`SimulationWorld` + `SovereignWalls3DRenderer`):** Espaçamento mínimo ajustado de `1.35` → **`0.92` células** (`wall ↔ wall`) e `1.85` → **`1.35` células** (`wall ↔ estrutura`), bloqueando apenas sobreposição na mesma célula. Máscara `wallConnectMaskAtCellO1` em **`O(1)`** (`3×3` na grade espacial `_cellHead`, 8 direções), braços conectores volumétricos contínuos sem encolhimento `tiltY` no eixo N/S, preview fantasma conectado e **pintura contínua por arraste (Bresenham)**.
- **Mecânica `Hold-[B]` & `Construir (B)` Inerte ao Mouse:** No desktop, clicar com o mouse em `Construir (B)` não realiza ação alguma (`ui.PointerDeviceKind.touch` preservado apenas para toque puro mobile). Segurar a tecla `[B]` mantém a matriz aberta; clicar em qualquer construção fecha o menu imediatamente (`_suppressBuildMenuUntilKeyBRelease`) para posicionamento normal no mapa; soltar `[B]` ou perder foco da janela fecha o menu instantaneamente.
- **Matriz Holográfica Estruturada AAA (`TacticalArsenalWindow`):** Layout chanfrado em setores sem fileiras órfãs e sem corte vertical: **`I. Economia & Base` (3)** | **`II. Defesa & Muralhas` (3)** | **`III. Militar & Supremacia` (4)** + setores de tropas/invocações (`IV. Apoio, Montaria & Vanguarda` | `V. Blindados, Mechas & Aéreo` | `VI. Dragões Apex & Relíquia Ω`).
- **18 Quartéis (`bar_*`), Fábricas (`fac_*`) e Hangares (`hng_*`) em Blender `3.6.23` EEVEE PBR:** `36` frames (`Idle` + `Ativo`, `208×208 px` RGBA em `assets/atlases/v610/producers_v610_sheet.png`) pré-carregados em `O(1)` via `V610BlenderProducersRenderer`.

![Auditoria Visual v6.1.0+39 — 18 Edifícios Blender 3.6.23, Muros 1×1 Colados e Matriz Hold-[B]](./assets/v610_producers_walls_and_hold_b_matrix_audit.png)
---

## Atualização `v6.2.0+40` — Contingente até `99` Tropas, Relógio Analógico, Seleção Pura LMB + `Hold-[B]` Cooperativo, Áudio DSP & Míssil 3D `Helionova-Ω` + Dossiê Pós-Partida AAA

- **Escalonamento Estratégico até `99` Tropas & Fila FIFO `99`:** `SimulationWorld.maxTroopsPerTeam = 99` e `maxProdQueue = 98` (`1` em treino + `98` na fila; `Shift+Clique` enfileira/cancela `±5`). Teto inicial de `20` tropas por Cidadela (`+15` Usina, `+6` Quartel/Fábrica/Hangar, `+5` Cristal, máx. `99`) com manutenção determinística em 3 faixas (`01–35`: `100%`, `36–68`: `85%`, `69–99`: `70%` de eficiência de Mana/s). Catálogo determinístico preservado em `6.0.0|c0c621d8|149`.
- **Relógio Analógico Real Discreto (`TacticalAnalogClockWidget`):** Mostrador circular translúcido com ponteiros reais de hora, minuto e segundo (`DateTime.now()`) no canto superior direito, isolado em `RepaintBoundary` (`1 Hz`, zero rebuild global).
- **Seleção Pura LMB, `Hold-[B]` Contextual/Cooperativo & Fim do Travamento:** Clique esquerdo apenas seleciona (zero abertura automática de menu). Segurar `B` abre a matriz contextual do selecionado, incluindo grupos cooperativos puros (`Multi-Construtores` ou `Construtores + Soberano`), com despacho conjunto (`BuildStructureCommand.helperEntityIds`) e sinergia cooperativa de forja (`+20%..+60%`). Reset atômico `_cancelAllPendingPlacementAndTargetModes()` e *Smart Click-Through Selection Override* eliminam o travamento de `_touchMode == buildPlace`.
- **Áudio DSP Masterizado & VFX 3D Blender `3.6.23` de Aurélio Vance:** `assets/audio/sfx/mac_solar_colosso_prisma_shot.mp3` (`-14 LUFS`, transiente `0ms`) no disparo de `mac_solar` e `assets/audio/sfx/obelisco_helio_sentinela_impact.mp3` sincronizado `Δt = 0ms` no impacto do míssil guiado 3D (`44 ticks`) de `wep_solar_siege_colossus`. Atlas Blender `assets/atlases/v620/` (`solar_missile_v620_sheet.png` 8 frames + `helionova_explosion_v620_sheet.png` 16 frames em 4 estágios fiéis à prancha `Helionova-Ω`).
- **Dossiê Pós-Partida AAA, Som Limpo ao Encerrar & Download `.terravein.json`:** `PostMatchDossierOverlay` com comparativo de tempo, abatidas, dano causado, construções, cristais, tropas + características (`HP`/`ESC`/`ATK`/`ARM`/`ALC`), bloqueio idempotente `audio.onMatchConcluded` + `stopAllActiveSfxAndLoops()` + limpeza de `recentEvents` em `SimulationWorld.stepTick()`, e `MatchDownloadService` exportando `MatchReplay` íntegro + `matchMetrics`.

![Auditoria Visual v6.2.0+40 — Míssil 3D Blender, Explosão 4-Estágios Helionova-Ω, Relógio Analógico e Dossiê Pós-Partida](./assets/v620_helionova_missile_clock_and_postmatch_audit.png)


---

## Evolução `v6.3.0+41` — Nameplates & Escudo Acima da Coroa, Arraste `360°` em Área Vazia, Trava `[H]` Inteligente & Matriz Especial do Soberano

- **Nameplate + Escudo + Vida Acima da Silhueta 3D:** Cache Zero-GC `_overheadNamePainters` posicionado pela altura projetada real de cada Soberano, Dragão Apex, aeronave e tropa terrestre.
- **Arraste `360°` em Área Vazia & Câmera `[H]`:** Grab-and-Pan `1:1` em terreno livre (`isEmptyMapAreaForGrabPan`), seleção em grupo preservada a partir de unidades ou `Shift/Ctrl + Arraste`, e pílula interativa `Alvo [H]` na barra superior quando a câmera está presa.
- **Matriz `Hold-[B]` do Soberano:** Exibe exclusivamente os 3 setores de Construções (`I. Economia & Base`, `II. Defesa & Muralhas`, `III. Militar & Supremacia`) e o setor `IV. Tropas Especiais — Dragões Apex & Relíquia Ω`.

![Auditoria Visual v6.3.0+41 — Osteogênese 3D dos Dragões Apex, Névoa Sem Linhas & HUD Acima da Coroa](./assets/v630_dragon_bones_fog_and_overhead_hud_audit.png)

---

## Evolução `v6.4.0+42` — Tipografia `Orbitron`/`Rajdhani` Overhead, Dano Flutuante Zero-GC, Inspeção de Alcance & Dossiê Split-Screen com `Ver Gráficos`

- **Nameplates `Orbitron` (Soberanos/Estruturas) & `Rajdhani` Bold (Tropas):** Cache `O(1)` em `_overheadNamePainters` (6 variantes por entidade), selo chanfrado translúcido, barra segmentada de escudo/vida com indicador de dano retardado (`_hpLagRatio`) e selo ocular verde dentro das matas furtivas.
- **Números de Dano Flutuantes Zero-GC (`FloatingDamageNumberRingBuffer`):** Pool circular de `256` slots com atlas pré-rasterizado `Orbitron` em lote único `Canvas.drawRawAtlas(..., BlendMode.modulate)`, diferenciando dano de escudo (`#38BDF8`), tropa (`#F8FAFC`), golpe crítico `>= 80` (`#FACC15`) e estruturas/Soberanos (`#F87171`).
- **Inspeção Read-Only de Torres Inimigas & Anel de Alcance Real:** Clique esquerdo em torre defensiva aliada ou rival visível desenha círculo euclidiano exato (`ALCANCE X.X`) e exibe o chip tático *read-only* `enemy_tower_inspect_chip` isolado em `ValueListenableBuilder<HudTelemetry>`.
- **Dossiê Pós-Partida Split-Screen (`VITORIOSO` × `DERROTADO`) & Observatório `Ver Gráficos`:** Exibe os dois lados simultaneamente sem *overflow* (`1920×1080`, `1280×720`, `800×360`), inclui `DANO SOFRIDO`, seção **`ARMAS ESPECIAIS & PODER [Q]`** (`shotsFired` + `damageDealt`) e botão `Ver Gráficos` alternando para curvas temporais interativas com *scrubber* (`Dano Causado`, `Dano Sofrido`, `Mana`, `Tropas`, `Abates`, `Cristais`) e barras por pilar (`Soberano`, `Tropas`, `Defesas`, `Especiais`).

![Prancha Estruturas e Inspeção v6.4.0+42](./assets/v640_crystals_citadels_and_towers_plate.png)

---

## Evolução `v6.5.0+43` — Anel de Alcance Automático em Combate, Zona Crítica Tracejada & Glifo `CRIT` Empilhado (`bas_solar`)

- **Anel Euclidiano Automático de Alcance (`11.5` Células):** Para a Cidadela Noosférica Lumina (`bas_solar`), o perímetro luminoso `11.5` aparece automaticamente ao disparar (`1.8s` com *fade-in* `0.12s` e *fade-out* `0.55s`), permanece ativo durante seleção (acompanhado por sub-anel tracejado dourado discreto em **`7.5` células** delimitando a zona interna de `CRIT` garantido) e exibe contorno **carmesim-âmbar** (`ALCANCE 11.5`) quando inspecionada via LMB pelo adversário.
- **Atlas `Orbitron` Expandido (`18` Glifos) com `CRIT` Empilhado:** `FloatingDamageNumberRingBuffer` expandiu `_glyphChars` para `'0123456789-+!KCRIT'` mantendo lote único Zero-GC em `Canvas.drawRawAtlas`. Descargas padrão de `bas_solar` exibem **`-120`** em ciano-branco brilhante (`#7CF3FF`), e sobrecargas críticas exibem **`-135`** / **`-145`** em ouro-âmbar (`#FACC15`) com destaque elástico (`1.35× → 1.0×`) e o selo **`CRIT`** centralizado logo abaixo (`0.52×`), sem duplicação com `_detectFloatingDamageDeltas()`.
- **Ícone Dedicado `bas_solar_icon`:** Exibido em `V650SolarCitadelRenderer.drawIcon` no menu `Hold-[B]`, no Console Soberano, nos cartões táticos e na vitrine animada `Model3DPreviewWidget`.

![Prancha Técnica Cidadela Noosférica Lumina v6.5.0+43](./assets/v650_bas_solar_lumina_production_sheet.png)

---

## Evolução `v6.6.0+44` — Seleção por Varredura `RMB`, Destravamento `[H]` em Clique `LMB` no Vazio & `TacticalRangeDecalRenderer` (Zero Pontilhados)

1. **Seleção Contínua por Varredura `RMB` em Região Vazia (`RmbGestureMode.sweepSelect`):**
   - Travada deterministicamente no `onPointerDown` quando não há tropa móvel nem Soberano selecionado (`hasSelectedAlliedMobileOrHero == false`) e o clique inicia em terreno vazio (`isEmptyMapAreaForGrabPan`).
   - Interseção contínua segmento/cápsula Zero-GC captura em tempo real todas as tropas aliadas e o Soberano Principal tocados durante o arraste (`_rmbSweepVisitedSlot` bitmap plano `O(1)`), exibindo fita discreta translúcida (`12` vértices) e sem emitir `MoveUnitsCommand` até o próximo clique `RMB`. Com estrutura produtora previamente selecionada, toque curto `< 6px` preserva `SetRallyPointCommand` e arraste `>= 6px` promove para varredura de tropas.
2. **Destravamento Instantâneo `[H]` ao Clicar/Puxar `LMB` no Vazio:**
   - Clicar ou iniciar *grab-pan* com Botão Esquerdo em área vazia do mapa chama imediatamente `releaseCameraLock()` quando a câmera está presa no Soberano, tropa individual ou pelotão coeso, removendo o badge `Alvo [H]` no HUD e devolvendo a câmera livre.
3. **`TacticalRangeDecalRenderer` — Projeção Universal Ultra-Discreta Contínua (`100%` das 60 Construções dos 6 Soberanos):**
   - **Tolerância Zero ao Legado Poluído:** Removidos 100% dos arcos rotativos amarelos tracejados, sub-anel tracejado `7.5`, preenchimentos circulares pesados e caixas opacas `ALCANCE X.X`.
   - **Geometria `128`-Vértices Adaptativa ao Relevo (`O(1)` / Zero-GC):** Projeção horizontal `1:1` fiel ao raio euclidiano `Fix32`, deformada verticalmente por `terrainElevationMilliAtWorldO1` + crateras `[Q]`, traço contínuo `0.85–1.10px` (`alpha: 0.11–0.15` aliado / `0.13–0.16` inimigo `#E66771`) com micro-difusão Fresnel (`alpha: 0.03–0.048`), atenuação de encostas (`×0.80`) e *Fog of War* (`fogExplored` `60%` / `fogUnexplored` `0%`), rótulo sem moldura **`[ ALCANCE: X.X ]`** (`alpha: 0.42–0.44`) e renderização na camada de solo (`Step 2.85`) abaixo de todas as entidades 3D.

| Soberano / Estado | Core Hairline | Fringe Fresnel | Uso |
| :--- | :---: | :---: | :--- |
| `solarHuman` (*Aurélio Vance*) | `#66D9FF` | `#40B8D9` | Construções aliadas selecionadas / preview válido |
| `axiomMachine` (*AXIOM-0*) | `#5CE1E6` | `#38A3B8` | Construções aliadas selecionadas / preview válido |
| `chromeCyborg` (*Valéria Kross*) | `#73C7E6` | `#4D94B3` | Construções aliadas selecionadas / preview válido |
| `astralAlien` (*Zha'Kael*) | `#7AA8FF` | `#5678CC` | Construções aliadas selecionadas / preview válido |
| `gaiaMonster` (*Krag'Mora*) | `#5ED9B5` | `#3DA688` | Construções aliadas selecionadas / preview válido |
| `phageVirus` (*Nyx-Phage*) | `#59D4CC` | `#3B9E99` | Construções aliadas selecionadas / preview válido |
| Inspeção Inimiga / Bloqueado | `#E66771` | `#B34750` | Clique LMB *read-only* em construção rival / obra inválida |

![Auditoria Visual v6.6.0+44 — TacticalRangeDecalRenderer Ultra-Discreto Contínuo Adaptativo ao Relevo](./assets/v660_ultra_discreet_range_decal_audit.png)

---

## Evolução `v7.0.0+48` — Clarão Solar Atenuado (`0.78 → 0.08`), Tremor Sísmico Continental, Anel no Minimapa & Áudio DSP Interativo por Clique no Mapa (`ult_solar_vance_helionova`)

1. **Clarão Atmosférico Atenuado (`HelionovaFlashRenderer`):** Substitui o antigo teto fixo `0.42` por um pulso solar em *screen-space* calibrado pela distância ao epicentro (`0.78` em `d = 0` → `0.08` em `d >= 160` cél., decaimento exponencial até `1.80s`) com faixa anamórfica horizontal sutil.
2. **Tremor Sísmico Global Atenuado (`MapWideSeismicTremorController`) & Anel Sísmico no `TacticalMinimap`:** Vibração multi-harmônica `<= 16 px` + micro-rotação `<= 0.005 rad` governada por `distanceFactor(d)` (`100%` no epicentro, `~39%` em `55` cél., `~12%` em `140` cél., piso `>= 6%` nas bordas de `512×336`) + atraso sísmico `(d / 190)` e onda expansiva dourada no minimapa (`3.2s`).
3. **Foco Acústico Realista ao Clicar no Mapa (`HelionovaSpatialDspController`):** Clicar em qualquer região da viewport (`BattleScreen.onPointerDown` → `notifyMapViewportClicked`) ou saltar pelo minimapa move suavemente (`tau = 55 ms`) o ouvinte espacial da explosão ativa, atenuando o volume até `-18.5 dB`, filtrando altas frequências via Biquad Low-Pass (`18.000 Hz → 235 Hz`) e reforçando sub-graves (`85 Hz +3.5 dB` + camada `0.94×`).

![Auditoria Visual v7.0.0+48 — Cratera Profunda, Tremor por Distância & Curvas DSP](./assets/v710_helionova_hbomb_deep_crater_fire_tremor_and_dsp_audit.png)
