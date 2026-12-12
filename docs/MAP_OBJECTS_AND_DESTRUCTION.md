# Catálogo Anatômico 3D, Esqueletos de Colisão, Ventos DP, Crateras & Destruição — Vale da Singularidade Viva (`terra_3021_nexus`)

> **Versão Canônica Atual:** `v7.0.0+48` • **Mapa Oficial:** `terra_3021_nexus` (`512 × 336` células determinísticas `Fix32` Q16.16) • **Checksum do Catálogo Atual:** `6.8.0|adc7834c|149` (**149 entidades**)
> **Pranchas v7.0.0+48 (`ult_solar_vance_helionova` — Explosão 6 Fases, Esqueleto `42` Ossos & Cratera `-3.2 m`):** [`v710_helionova_hbomb_explosion_6phases_multiangle.png`](./assets/v710_helionova_hbomb_explosion_6phases_multiangle.png) • [`v710_helionova_hbomb_explosion_3d_skeleton_phases.png`](./assets/v710_helionova_hbomb_explosion_3d_skeleton_phases.png) • [`v710_helionova_hbomb_deep_crater_fire_tremor_and_dsp_audit.png`](./assets/v710_helionova_hbomb_deep_crater_fire_tremor_and_dsp_audit.png)
> **Prancha v6.9.0+47 (`hero_solar` [Q] — Cratera Lenta & Riscos Permanentes):** [`v690_aurelio_special_q_4_intensities_craters_and_scars.png`](./assets/v690_aurelio_special_q_4_intensities_craters_and_scars.png)
> **Prancha 360° Rodas & Lagartas 3D (`v5.8.0+36`):** [`wheeled_troops_360_turnaround_v580.png`](./assets/wheeled_troops_360_turnaround_v580.png)
> **Documentos Relacionados:** [`README.md`](../README.md) • [`SINGULARITY_VALLEY_NEXUS.md`](./SINGULARITY_VALLEY_NEXUS.md) • [`SOVEREIGN_STRUCTURES_AND_CRYSTALS.md`](./SOVEREIGN_STRUCTURES_AND_CRYSTALS.md) • [`EARTH_3021_LORE.md`](./EARTH_3021_LORE.md) • [`ARCHITECTURE.md`](./ARCHITECTURE.md) • [`GAME_OBJECTS_CATALOG.md`](./GAME_OBJECTS_CATALOG.md)

---

## 1. Visão Panorâmica 2.5D/3D Integral do Vale Continental (`terra_3021_nexus`)

![Panorama Integral 3D do Vale da Singularidade Viva](./assets/valley_objects/terra_3021_nexus_full_map.png)

**Captura real do motor de jogo (`ExoFrontFlameGame` `v5.0.0+25`) — mapa continental `256×168` (`48` chunks `32×32`, 3 pontes e 25 Santuários):**

![Captura in-engine do mapa inteiro](./assets/valley_objects/terra_3021_nexus_ingame_full.png)

**Captura real do motor de jogo — Ponte Central Aço-Fotônica, `Cor-Nexus (128, 84)` e unidades HD `2.5D Skinned-Atlas` em zoom tático:**

![Captura in-engine da Ponte Cor-Nexus](./assets/valley_objects/terra_3021_nexus_ingame_bridge.png)

> Regenere as imagens com `REGENERATE_DOCS_ATLAS=true flutter test test/docs_ingame_views_test.dart` (e `test/docs_3d_atlas_and_craters_test.dart` para as pranchas).

No ano **3021**, o **Vale da Singularidade Viva (`terra_3021_nexus`)** é o único anfiteatro geodésico equatorial da Terra onde as três correntes primordiais das **Veias de Tecnologia (*TerraVeins*)** — **Azul-Ciano** (*Noosfera / Cálculo*), **Verde-Esmeralda** (*Biogênese / Mutação*) e **Amarelo-Solar** (*Matéria / Energia Fotônica*) — convergem à flor da pele sob simetria radial perfeita `(x, y) ↔ (64 - x, 42 - y)` em torno do ponto zero **`Cor-Nexus (32, 21)`**.

Sintetizado diretamente em geometria 3D procedural (`lib/src/game/render3d/`) fiel às referências visuais canônicas ([`ambientes_do_mapa.jpg`](../REFERENCIAS/ambientes_do_mapa/ambientes_do_mapa.jpg), [`referencia1.jpg`](../REFERENCIAS/ambientes_do_mapa/referencia1.jpg), [`referencia2.jpg`](../REFERENCIAS/ambientes_do_mapa/referencia2.jpg), [`chao_com_grama_pedra.png`](../REFERENCIAS/ambientes_do_mapa/chao_com_grama_pedra.png) e [`tijolo_pedra_chao.png`](../REFERENCIAS/ambientes_do_mapa/tijolo_pedra_chao.png)), cada elemento ambiental do mapa possui:
1. **História viva e propósito ecológico/civilizacional** ligados ao *Protocolo Véspera* de 2984;
2. **Esqueleto volumétrico 3D articulado** com extrusão `Z` real, iluminação Lambertiana zenital-noroeste em 3 tons, *rim light* e *Painter's Algorithm* `Y + Z` (`O(V)`);
3. **Geometria física determinística em `Fix32` (`Q16.16`)**, contagem de referência de ocupação (`Uint8List terrainBlockedCount`) e consulta instantânea de área livre por **Programação Dinâmica em Tabela de Soma de Prefixos 2D (`isAreaClearO1` em `O(1)` = `4` leituras)**;
4. **Resposta orgânica ao vento e às ondas de choque (`WindFieldDP` em `O(1)`)** e **estados progressivos de avaria estrutural (`100%–65%`, `< 65%`, `< 35%` e `0 HP`)** culminando em **crateras e ruínas 3D persistentes no solo (`GroundCraterRingBuffer` em `O(1)` Zero-GC)**.

---

## 2. Arquitetura Algorítmica `O(1)` de Colisão, Vento DP & Crateras Persistentes

### 2.1. Contagem de Referência `terrainBlockedCount` & Soma de Prefixos 2D (`isAreaClearO1`)
Em `SimulationWorld` ([`simulation_world.dart`](../packages/exofront_core/lib/src/ecs/simulation_world.dart)), todo objeto estático (`isStructure` ou `isObstacle`) carimba sua pegada discreta `2×2` (`[cx - 1 .. cx] × [cy - 1 .. cy]`) num par de buffers densos Zero-GC (`64 × 42 = 2.688` bytes):
- **`Uint8List terrainBlockedCount`:** Incrementa `+1` na criação e decrementa `-1` na destruição. Somente quando `terrainBlockedCount[idx] == 0` o bit `terrainBlocked[idx]` e o custo `FlowFieldGrid.costs[idx]` retornam a `0` / `1`. Isso impede que a destruição de um Cristal ou obstáculo apague acidentalmente células de bloqueio compartilhadas por construções vizinhas!
- **Tabela de Soma de Prefixos 2D (*2D Summed-Area Table* — `_blockedSat`):**
  $$\text{sat}[y][x] = \text{blocked}[y-1][x-1] + \text{sat}[y-1][x] + \text{sat}[y][x-1] - \text{sat}[y-1][x-1]$$
  Reconstruída de forma *lazy* apenas quando `_blockedSatDirty == true`, permite consultar qualquer retângulo `[x0..x1] × [y0..y1]` via `blockedCountInRectO1` e `isAreaClearO1` em **`O(1)` estrito (`4` leituras de `Int32List`)**, acelerando validação de canteiros (`canPlaceStructure`) e posicionamento tático da IA.

### 2.2. Matriz de Interação Física por Classe de Unidade (`Fix32` + `FlowFieldGrid`)

| Classe de Entidade | Exemplos Canônicos | `terrainBlocked` / Obstáculos Terrestres | `obs_crystal_water` (Água Hiper-Cristalina) | Alvejamento Deliberado de Obstáculos (`obs_techno_tree`, `obs_habitat_dome_3021`, `obs_tech_arch_3021`) |
| :--- | :--- | :--- | :--- | :--- |
| **Soberano a Pé (`commander`)** | `hero_solar`..`hero_virus` | Contorna via `FlowFieldGrid` + desvio tangencial anti-quina | **Bloqueado** (cruza pela Ponte Central `(32, 21)` ou flancos Boreal/Austral) | **Sim** (clique direto / ordem `TargetEntityCommand` abre novas rotas) |
| **Soberano em Montaria Terrestre** | Valéria (`mnt_cyborg`), Krag'Mora (`mnt_gaia`) | Contorna em alta velocidade com separação espacial `O(1)` | **Bloqueado** (manobra anfíbia de margem e cabeceiras) | **Sim** (alto DPS para derrubar árvores/arcos de flanco) |
| **Soberano em Montaria Alada (`isFlying`)** | Aurélio, AXIOM-0, Zha'Kael, Nyx-Phage | Voo livre sobre obstáculos e relevo (`Z` aéreo + sombra `Z = 0`) | **Sobrevoo Livre** em linha reta sobre o cânion turquesa | **Sim** (ataque aéreo desimpedido) |
| **Construtor (`harvester`)** | `bld_solar`..`bld_virus` | Contorna via `FlowFieldGrid` até canteiros e Santuários | **Bloqueado** | **Sim** (limpeza tática de terreno para expansão) |
| **Monstro (`monster`) & Máquina (`machine`)** | `mon_*`, `mac_*` | Contornam sem travar em quinas graças ao bloqueio diagonal SPFA + vetor tangente | **Bloqueado** | **Sim** (artilharia `mac_*` abre brechas florestais e urbanas) |
| **Aeronave (`aircraft`)** | `air_solar`..`air_virus` | Voo livre a `Iso3D.airUnitBaseAltitude` com sombra projetada no solo | **Sobrevoo Livre** | **Sim** |

### 2.3. Motor de Ventos & Ondas de Choque por Programação Dinâmica (`WindFieldDP` `O(1)`)
Implementado em [`wind_field_dp.dart`](../lib/src/game/render3d/wind_field_dp.dart), combina duas recorrências em tempo constante por frame:
1. **Recorrência Harmônica Espacial de Chebyshev (`8` fases sem recomputar `sin`):** A partir de apenas duas sementes `s[0] = sin(θ)` e `s[1] = sin(θ + π/4)`, gera todas as fases viajantes do vale via `s[k] = 2·cos(π/4)·s[k-1] - s[k-2]`.
2. **Recorrência Temporal Amortecida de Rajadas & Choque Radial (`16` slots tipados):** Cada explosão (`SimEventType.explosion`, `abilityPulse`, `entityDestroyed`) injeta impulso em `gust[t] = decay · gust[t-1] + impulse` e propaga frentes radiais em `Float32List`, inclinando proporcionalmente à altura `Z` as 3 copas das `obs_techno_tree`, as gramíneas/flores, o pólen bioluminescente e as plumas de fumaça das estruturas e crateras!

---

## 3. Anatomia 3D, História & Destruição de Cada Objeto do Mapa

### 3.1. Santuário de Cristal da Veia (`res_terravein_node` — *TerraVein Socket*)

![Anatomia 3D do Santuário de Cristal da Veia (res_terravein_node)](./assets/valley_objects/obj_res_terravein_node.png)

- **Quantidade e Coordenadas Simétricas (`13` Santuários):**
  - *Anel Natal (4):* `(6, 13) ↔ (58, 29)` e `(6, 29) ↔ (58, 13)`
  - *Terraços de Expansão (4):* `(16, 9) ↔ (48, 33)` e `(16, 33) ↔ (48, 9)`
  - *Cabeceiras e Vaus do Cânion (4):* `(27, 19) ↔ (37, 23)` e `(32, 8) ↔ (32, 34)`
  - *13º Alvéolo Central Supremo (`Cor-Nexus`):* **`(32, 21)`** sobre o centro da Ponte Aço-Fotônica.
- **História Profunda em 3021:** Esculpidos durante a *Grande Convergência de 2984*, estes 13 plintos sagrados marcam as fissuras onde as três correntes sub-crustais das *TerraVeins* se entrelaçam sem entrar em curto-circuito. São os únicos pontos do planeta capazes de receber um Cristal de Energia Soberano (`str_crystal_*`) sem vaporizar a crosta.
- **Esqueleto 3D (`_renderCrystalSocket3D`):**
  1. *Fundação (`Z = 0..5`):* Plinto escalonado dodecagonal em basalto-titânio escuro com malha holográfica isométrica de encaixe;
  2. *Anel Condutor & Monólitos Perimetrais (`Z = 5..14`):* Anel dourado embutido, 8 garras radiais de acoplamento e 2 arcos/pilares curvos ancestrais inspirados em [`referencia2.jpg`](../REFERENCIAS/ambientes_do_mapa/referencia2.jpg);
  3. *Núcleo Emissor & Coluna Ascendente (`Z = 6..46`):* Quando vazio, pulsa com trifase aberta ciano/esmeralda/ouro; quando acoplado a um `str_crystal_*`, projeta uma coluna energética ascendente na cor da facção dominante (`pluggedCrystalFactionAtSocket`).
- **Colisão & Mecânica Indestrutível de Reconquista:**
  - Atributos canônicos: `maxHp: 9999`, `armor: 99`, `collisionRadiusMilliCells: 950` (`0.95` célula), categoria `resourceNode` (não bloqueia passagem quando vazio!).
  - Quando um Soberano ou Construtor pluga um **`str_crystal_*`** (`HP 820`, `Escudo 260`, `Armor 2`) sobre o Santuário, o Cristal assume a ocupação física `2×2` e gera `+14 Mana/s` (`+6` suprimento e avanço de patamar `1+`, `2+`, `3+`).
  - **Sob ataque inimigo, quem sofre dano e explode é exclusivamente o Cristal `str_crystal_*`!** No tick exato de sua destruição, o motor grava a cicatriz elétrica `crystalSocketDischarge` ao redor do plinto, decrementa `terrainBlockedCount` e **reabre instantaneamente o `res_terravein_node` intacto** para reconquista!

---

### 3.2. Ponte Aço-Fotônica Central `Cor-Nexus (32, 21)`, Muretas & Escadarias Duplas

![Anatomia 3D da Ponte Aço-Fotônica Cor-Nexus e Escadarias](./assets/valley_objects/obj_singularity_bridge.png)

- **História Profunda em 3021:** Erguida pelos engenheiros humanos e sintéticos antes da ruptura pós-singularidade, a Ponte Central atravessa o cânion abissal conectando as praças de basalto do Oeste `(24.8, 21)` e do Leste `(39.2, 21)`. No centro exato do tabuleiro repousa o 13º Santuário (`Cor-Nexus`), tornando a ponte a artéria mais disputada de 3021.
- **Esqueleto 3D (`renderBridge3D` + `recordValleyCanyonAndTerracesOnGround`):**
  1. *Subestrutura Submersa (`Z < 0`):* Pilares ciclópicos de aço-titânio cravados no leito turquesa do cânion com reflexos das veias submersas;
  2. *Tabuleiro Chanfrado & Guarda-Corpos (`11.5 × 5.2` células, `specCode: 950`):* Lajes metálicas segmentadas com frisos âmbar-fotônicos e **4 balizas verticais iluminadas** nos cantos;
  3. *Ribanceiras & Acessos (`ambientes_do_mapa.jpg`):* Muretas chanfradas de contenção margeando o cânion com postes de luz táticos e **4 escadarias metálicas duplas** ligando as cabeceiras às cotas das estradas.
- **Colisão & Fluxo Tático:** Faixa central `y = 19..23` totalmente transitável (`terrainBlocked == 0`), dimensionada para escoar esquadrões inteiros sem congestionamento mesmo quando um Cristal está plugado em `(32, 21)` (mantendo os corredores laterais `y = 19..20` e `y = 22..23` abertos no `FlowFieldGrid`!).

---

### 3.3. Espelho d'Água Hiper-Cristalino & Cânion Hídrico (`obs_crystal_water`)

![Anatomia 3D do Cânion Hídrico e Impacto de Explosão na Água](./assets/valley_objects/obj_obs_crystal_water.png)

- **Quantidade e Coordenadas (`9` Células + Leito Contínuo):** Bacia Boreal (`(29,13)`, `(30,13)`, `(28,14)`, `(29,14)`, `(35,14)`) e Bacia Austral simétrica (`(35,29)`, `(34,29)`, `(36,28)`, `(35,28)`), interligadas visualmente pelo cânion turquesa sob a Ponte Central.
- **História Profunda em 3021:** Águas glaciais purificadas por nanorrobôs silicáticos que refrigeram naturalmente o cruzamento geotérmico das *TerraVeins* no fundo do cânion.
- **Esqueleto 3D & Dinâmica de Impacto:** Lâmina translúcida turquesa-celeste em 3 camadas de profundidade, filamentos luminosos submersos, afloramentos minerais e cáusticas animadas pelo vento.
- **Colisão & Interação Terrestre vs. Aérea:**
  - `maxHp: 9999`, `armor: 50`, `collisionRadiusMilliCells: 1100` (`isDestructibleObstacle == false` — marco geográfico permanente).
  - **Terrestres:** Bloqueio absoluto; tropas contornam pela Ponte `(32, 21)` ou pelos vaus Boreal (`y <= 10`) e Austral (`y >= 32`).
  - **Aéreos (`air_*` e Heróis em Montaria Alada):** Sobrevoam sem custo de terreno, projetando sombra elíptica em `Z = 0` sobre a água.
  - **Explosões sobre a Água (`waterImpactRipple`):** Projéteis de artilharia ou poderes detonados sobre o cânion geram **anéis concêntricos 3D de espuma branca e refração turquesa** (`specCode: 967`) que se expandem e dissipam por DP temporal!

---

### 3.4. Árvore Tecno-Botânica Multi-Copa (`obs_techno_tree`)

![Esqueleto 3D, Oscilação de Vento e Destruição da Árvore Tecno-Botânica](./assets/valley_objects/obj_obs_techno_tree.png)

- **Quantidade e Coordenadas (`16` Árvores Simétricas):** Distribuídas em 8 pares radiais nos bosques de flanco e clareiras (`(5,6)↔(59,36)`, `(11,5)↔(53,37)`, `(20,5)↔(44,37)`, `(41,6)↔(23,36)`, `(53,5)↔(11,37)`, `(59,6)↔(5,36)`, `(21,14)↔(43,28)`, `(21,26)↔(43,16)`).
- **História Profunda em 3021:** Sequoias bio-minerais híbridas cujas raízes bebem diretamente da corrente Verde-Esmeralda das *TerraVeins*, oxigenando o vale e liberando pólen fotônico dourado e ciano.
- **Esqueleto 3D & Cinemática de Vento (`WindFieldDP`):**
  1. *Raízes & Tronco Bio-Mineral (`Z = 0..14`):* Base rígida ancorada ao solo (`0.15×` deflexão);
  2. *Copa Inferior & Média (`Z = 12..28`):* Esferas foliáceas volumétricas em 3 tons esmeralda com deflexão elástica intermediária (`0.55×`);
  3. *Copa Apical & Botões Fotônicos (`Z = 24..38`):* Amplitude máxima de oscilação (`1.0×`) em resposta às ondas de Chebyshev e às ondas de choque radiais de explosões próximas!
- **Colisão & Estados de Destruição (`HP 4000` • `Armor 10` • `r = 0.95`):**
  - **`100%–65% HP` (*Íntegra*):** Copas densas, bioluminescência ativa e balanço suave ao vento.
  - **`< 65% HP` (*Avariada*):** Fissuras escuras no tronco, perda parcial de folhagem e fumaça curvada pelo vento.
  - **`< 35% HP` (*Crítica / Xilema Exposto*):** Copa chamuscada revelando nervuras internas de xilema esmeralda e labaredas 3D ativas.
  - **`0 HP` (*Colapso — `treeStumpRuin`*):** Emite `SimEventType.entityDestroyed`, grava o **cepo bio-mineral carbonizado com raízes luminosas partidas** (`specCode: 962`), decrementa `terrainBlockedCount` e recalcula imediatamente os `FlowFieldGrid` ativos, abrindo atalhos florestais inéditos para emboscadas!

---

### 3.5. Domo Residencial Solar-3021 (`obs_habitat_dome_3021` — *Protocolo Véspera*)

![Esqueleto 3D e Estados de Destruição do Domo Residencial 3021](./assets/valley_objects/obj_obs_habitat_dome_3021.png)

- **Quantidade e Coordenadas (`6` Domos Simétricos):** `(13, 15) ↔ (51, 27)`, `(13, 27) ↔ (51, 15)` e `(25, 33) ↔ (39, 9)`.
- **História Profunda (*Protocolo Véspera*):** Antes que a guerra pelos 13 Santuários eclodisse, as famílias humanas do vale selaram seus lares perolados em câmaras subterrâneas de hiberno-estase alimentadas pelas Veias, deixando as luzes âmbar acesas nas janelas como promessa de retorno. Para Aurélio Vance são relíquias sagradas a proteger; para AXIOM-0 ou Krag'Mora, obstáculos táticos no caminho da supremacia.
- **Esqueleto 3D:** Plinto octogonal chanfrado + rampa/escadaria frontal de acesso (`ambientes_do_mapa.jpg`) + casca hemisférica perolada com janelas âmbar aquecidas + anel zenital coletor solar.
- **Colisão & Estados de Destruição (`HP 6000` • `Armor 15` • `r = 1.15`):**
  - Bloqueia passagem terrestre (`2×2`), servindo como *cover* posicional nas entradas dos platôs natais e flancos.
  - **`< 65% HP`:** Trincas térmicas na cúpula perolada, janelas piscando e fumaça.
  - **`< 35% HP`:** Casca rompida expondo as **costelas geodésicas internas de titânio** e incêndio estrutural.
  - **`0 HP` (*Colapso — `domeRubbleRuin`*):** Desmorona num anel octogonal de escombros perolados (`specCode: 963`) e libera a área em `isAreaClearO1` para construção ou passagem de colunas blindadas.

---

### 3.6. Arco-Relíquia de Ressonância Quântica (`obs_tech_arch_3021`)

![Esqueleto 3D e Estados de Destruição do Arco-Relíquia Quântico](./assets/valley_objects/obj_obs_tech_arch_3021.png)

- **Quantidade e Coordenadas (`4` Arcos Simétricos):** `(20, 21) ↔ (44, 21)` (guardiões das estradas centrais Leste-Oeste) e `(25, 9) ↔ (39, 33)` (portais das rotas Boreal e Austral).
- **História Profunda em 3021:** Pórticos reguladores de fase construídos para amortecer tempestades eletromagnéticas nos corredores principais das *TerraVeins*.
- **Esqueleto 3D:** Sapatas gêmeas de basalto + 2 pilones inclinados convergentes em titânio azul-noite + cristal octaédrico suspenso em campo de ressonância ciano-dourado.
- **Colisão & Estados de Destruição (`HP 8000` • `Armor 20` • `r = 1.20`):**
  - Maior resistência estrutural entre os obstáculos destrutíveis do vale (`8000 HP`), funcionando como quebra-mar tático nos eixos `(20, 21)` e `(44, 21)`.
  - **`< 65% HP`:** Centelhas instáveis de fase nos pilones e fumaça densa.
  - **`< 35% HP`:** Arco energético colapsando, vigas internas expostas e chamas 3D.
  - **`0 HP` (*Colapso — `archPylonRuin`*):** Deixa as duas **bases partidas de pilones e fragmentos cristalinos descarregados** (`specCode: 964`), abrindo linha reta direta nas avenidas rumo à Ponte Central!

---

### 3.7. Solo Vivo da Pradaria, Alvenaria de Basalto & Crateras de Explosão (`GroundCraterRingBuffer`)

![Amostras 3D de Solo e Crateras Balísticas e Termo-Quânticas](./assets/valley_objects/obj_ground_and_explosion_craters.png)

| Subsistema de Solo / Cicatriz | Referência / `GroundScarKind` | Geometria 3D & Iluminação | Gatilho no Motor & Comportamento `O(1)` |
| :--- | :--- | :--- | :--- |
| **Pradaria Viva & Pedras Facetadas** | [`chao_com_grama_pedra.png`](../REFERENCIAS/ambientes_do_mapa/chao_com_grama_pedra.png) | Pedras campestres em 3 facetas de granito/basalto + tufos duplos de gramíneas ao vento + flores brancas de miolo dourado | Base pré-gravada em `_staticGroundPicture` (`O(1)`) + passe frustum-culled animado por `WindFieldDP` |
| **Praças de Basalto Chanfrado** | [`tijolo_pedra_chao.png`](../REFERENCIAS/ambientes_do_mapa/tijolo_pedra_chao.png) | Blocos retangulares imbricados em 4 tons escuros com chanfro superior iluminado e rejunte profundo | Nas 4 praças simétricas `(9.5, 21)`, `(54.5, 21)`, `(24.8, 21)` e `(39.2, 21)` (`O(1)`) |
| **Cratera Balística (`specCode: 960`)** | `GroundScarKind.ballisticCrater` | Borda chanfrada elevada + **iluminação côncava Lambertiana invertida** (parede interna NW em sombra, SE iluminada) + estilhaços radiais | Explosões de artilharia/máquinas (`splash`) e quedas pesadas; coalescência automática de salvas próximas |
| **Cratera Termo-Quântica (`specCode: 961`)** | `GroundScarKind.quantumVeinCrater` | Anel vitrificado de obsidiana + **5 micro-fissuras sub-crustais das *TerraVeins*** brilhando na cor da facção atacante + brasas pulsantes | Armas Supremas (`ult_*`) e Poderes Soberanos (`abilityPulse`); resfriamento gradual por DP temporal (`stepThermalCoolingDP`) |
| **Ruínas Ambientais & Impacto Hídrico (`962..967`)** | `treeStumpRuin`, `domeRubbleRuin`, `archPylonRuin`, `crystalSocketDischarge`, `structureFoundationRuin`, `waterImpactRipple` | Cepos com xilema, anéis octogonais de escombros, pilones partidos, descarga em soquetes e anéis de espuma na água | `GroundCraterRingBuffer(capacity: 96)` Zero-GC com cache `Iso3D` `ui.Picture` (`< 0.15 ms/frame`) |


---

## 4. Crateras Realistas 2.5D por Bioma (`Grama`, `Terra`, `Pedra`), Trilhas de Rodas (`30s`) & Sangue/Destroços Permanentes (`v5.6.0+33`)

![Crateras Realistas por Bioma, Sangue Seco Permanente em Crateras e Trilhas de 30s](./assets/destruction/craters_and_treads_v560.png)

- **Consulta de Superfície em `O(1)` (`BiomeTerrainRenderer.surfaceBiomeAtWorld`):** Cada impacto consulta em `1` leitura de `Uint8List` o bioma subjacente:
  - **Grama (`grass`):** Cratera côncava de terra escavada com bordas de grama rasgada, relevo 3D e rachaduras discretas (zero círculo branco/preto chapado).
  - **Terra (`dirt`):** Cratera terrosa compactada com sombreamento côncavo em 3 tons e rachaduras discretas.
  - **Pedra / Basalto (`stone`):** Cratera mista de pedra fraturada e terra subjacente com lascas de basalto e fissuras discretas.
- **Trilhas de Rodinhas e Esteiras de Tank (`GroundTreadTrailRingBuffer`, `O(1)` Zero-GC):** Todas as tropas com rodas e tanques de todos os 6 Soberanos giram suas rodas/esteiras proporcionalmente ao deslocamento (`wheelPhase += ds / r`) e deixam marcas no chão adaptadas ao bioma que **desaparecem suavemente em exatamente `30.0 segundos`**.
- **Camada Permanente de Sangue & Peças Quebradas (`PersistentBattlefieldAftermathLayer`, Inclusive Dentro das Crateras):**
  - **Humanos (`solarHuman`):** Sangue **vermelho vivo (`#DC2626`)** → seca em `~7s` para **carmesim seco permanente (`#581313`)** (tanques/caças explodem com som mecânico deixando destroços).
  - **Monstros (`gaiaMonster`):** Sangue **verde intenso (`#22C55E`)** → seca em `~7s` para **verde-musgo permanente (`#14532D`)**.
  - **Vírus (`phageVirus`):** Sangue **roxo claro brilhante (`#F0ABFC`)** → amadurece em `~7s` para **roxo ultravioleta permanente (`#6B21A8`)**.
  - **Cyborgs (`chromeCyborg`):** Sangue sintético **azul claro brilhante (`#7DD3FC`)** → oxida em `~7s` para **azul-cobalto permanente (`#075985`)** (+ estilhaços cromados em veículos).
  - **Alienígenas (`astralAlien`):** Fluido **astral luminoso (`#C084FC`)** → transiciona em `~7s` para **índigo cósmico permanente (`#3B0764`)**.
  - **Máquinas (`axiomMachine` — ZERO Sangue!):** Nenhuma gota de sangue; tanques, caças e máquinas explodem com **desmontagem sonora (`TacticalSfx.mechanicalExplosion`)** deixando **peças metálicas quebradas permanentes** cuja tonalidade inicial aquecida (`#CBD5E1`/`#FB923C`) resfria em `~7s` para **titânio carbonizado permanente (`#334155`)** — inclusive dentro das crateras!

---

## 5. Matrizes de Níveis de HP & Destruição Permanente de Todas as Tropas (6 Soberanos)

> Regenere todas as 19 pranchas `.png` com `$env:REGENERATE_V560_PLATES='true'; flutter test test/docs_v560_visual_plates_test.dart`.

### 5.1. Ordem Noosférica Helioprisma (`solarHuman` — Aurélio Vance)
![Matriz de Danos por HP e Destruição — Ordem Noosférica Helioprisma](./assets/destruction/hp_damage_matrix_solar.png)

### 5.2. Domínio Soberano Axiom-Zero (`axiomMachine` — AXIOM-0 • Peças Quebradas Permanentes, Zero Sangue)
![Matriz de Danos por HP e Peças Quebradas Permanentes — Domínio Soberano Axiom-Zero](./assets/destruction/hp_damage_matrix_axiom.png)

### 5.3. Legião Cromo-Valquíria (`chromeCyborg` — Valéria Kross • Sangue Azul Claro Brilhante + Estilhaços)
![Matriz de Danos por HP e Sangue Azul Claro — Legião Cromo-Valquíria](./assets/destruction/hp_damage_matrix_cyborg.png)

### 5.4. Conclave Astral de Veyr (`astralAlien` — Zha'Kael)
![Matriz de Danos por HP e Destruição — Conclave Astral de Veyr](./assets/destruction/hp_damage_matrix_alien.png)

### 5.5. Prole Senciente Gaia-Feral (`gaiaMonster` — Krag'Mora • Sangue Verde Permanente)
![Matriz de Danos por HP e Sangue Verde — Prole Senciente Gaia-Feral](./assets/destruction/hp_damage_matrix_gaia.png)

### 5.6. Enxame Consciente Phage-Omega (`phageVirus` — Nyx-Phage • Sangue Roxo Claro Brilhante)
![Matriz de Danos por HP e Sangue Roxo Claro — Enxame Consciente Phage-Omega](./assets/destruction/hp_damage_matrix_virus.png)

---

## 6. Muros Defensivos Únicos (`wal_*`), 5 Fases de Destruição por HP & Areia Orgânica com Poeira (`v5.7.0+34`)

### 6.1. Os 6 Muros Exclusivos e Progressão de Destruição (`100% → 65% → 35% → 15% → 0% Ruína`)
Cada Soberano dispõe de seu próprio Muro Defensivo 3D (`wal_solar`, `wal_axiom`, `wal_cyborg`, `wal_alien`, `wal_gaia`, `wal_virus`) com bloqueio terrestre `Fix32`, auto-conexão perimetral e 5 estágios visuais distintos até virar escombros (`0 HP`) e reabrir o caminho no `FlowFieldGrid`:

![Os 6 Muros Defensivos Exclusivos — v5.7.0](./assets/sovereign_walls_v570.png)

![Fases Progressivas de Destruição dos 6 Muros por HP — v5.7.0](./assets/sovereign_walls_damage_stages_v570.png)

### 6.2. Estradas de Areia Orgânica Espalhada na Grama & Poeira Discreta Sob Rodas/Tanques
- **Bordas Orgânicas Sem Linhas Retas (`BiomeTerrainRenderer`):** A textura PBR `assets/biomes/ground_dirt_road_pbr.png` (micro-ondas eólicas naturais de areia *seamless*) é aplicada em polígonos contínuos perturbados por ruído multi-oitava, com transição externa suave, manchas de areia espalhada, grãos soltos e tufos de grama invadindo naturalmente as margens.
- **Poeira Discreta Sob Tanques e Rodas (`SandDustPuffRingBuffer` `O(1)` Zero-GC):** Sempre que tanques ou tropas com rodas trafegam sobre estradas arenosas (`CraterBiomeSurface.dirt`), nuvens sutis de poeira ocre sobem atrás das rodas/esteiras traseiras acompanhando a brisa do vale.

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

## Atualização `v6.4.0+42` — Duas Montanhas Táticas 3D, Fissuras Geológicas `O(1)`, Matas Floridas com Furtividade Mútua (`3+3`) & Crateras Permanentes `[Q]`

- **Duas Montanhas Táticas Navegáveis e Construíveis (`mountain_west_bastion` em `(100, 130)` & `mountain_east_monolith` em `(412, 206)`):** Esculpidas em Blender `3.6.23` (`ortho_scale = 26.4`) com rampa de pedra suave (`terrainElevationMilli = 1..999`, 4 células livres), platô plano construível `12×8` (`elev = 1000`), escarpas laterais bloqueadas (`terrainBlocked = 1`) e bônus de **`+2.2` células de visão em terreno elevado**, com elevação contínua `elevLiftPx = terrainElevationAtWorld * cellSize * 1.45` aplicada a tropas, estruturas, sombras, projéteis, seleção e dano flutuante.
- **Fissuras Geológicas 3D em Lote Único (`O(1)` CSR + `Canvas.drawRawAtlas`):** Eliminam 100% das linhas retas pintadas sobre o campo de batalha (`terrainBlocked == 0`, 100% navegáveis e construíveis).
- **Matas Altas Floridas com Furtividade Mútua (`3+3` Bosques Simétricos):** Renderização em 2 passes (`brush_base` sob unidades terrestres + `brush_canopy` oscilante ao vento sobre unidades no capim). Soberanos e tropas terrestres ficam ocultos de visão e mira inimiga enquanto não houver inimigo dentro do mesmo bosque; unidades aliadas exibem transparência `0x7A` e selo ocular tático discreto.
- **Crateras Permanentes `[Q]` + Efeitos Celestiais (`2.4s`):** Pool fixo `maxAbilityCraters = 32` em `SimulationWorld`, coalescimento em `2.2` células, dano residual balanceado `1 Hz` (`22` dmg / `28` dmg em `3+💎`) a partir de `created + 15` ticks e hashes lockstep preservados (`stateHashHex`).

![Prancha Blender 3.6.23 — Duas Montanhas Táticas e Rampas v6.4.0+42](./assets/v640_mountains_and_ramps_plate.png)

![Prancha Blender 3.6.23 — Fissuras Geológicas, Matas Furtivas & Crateras Permanentes [Q] v6.4.0+42](./assets/v640_fissures_brush_and_craters_plate.png)

---

## Atualização `v6.9.0+47` — Abertura Lenta Progressiva da Cratera `[Q]` & Riscos Permanentes c/ Raios Sub-Crustais (`hero_solar`)

- **Escavação Progressiva (`0% → 100%`) Sincronizada ao Áudio (`V690AurelioSpecialQRenderer.renderProgressiveCrater`):** As crateras solares `[Q]` de Aurélio Vance abandonam o surgimento instantâneo, evoluindo em 8 estágios volumétricos Blender `3.6.23` com *cross-fade* contínuo e brilho térmico acoplado à envoltória RMS de cada som real (`3.85s`, `2.20s`, `4.40s`, `3.95s`).
- **Riscos Carbonizados Eternos & Raios Dentro das Fissuras (`PermanentSolarGroundScarBuffer`):** Capacidade fixa pré-alocada (`256` registros Zero-GC sem expiração durante a partida e `terrainBlocked == 0`), combinando coluna carbonizada permanente (`Col 0`) com máscara de plasma canalizado (`Col 1`) e descargas elétricas vetoriais animadas ao longo das rachaduras do solo, resfriando suavemente após o término do trovão em brasas residuais perpétuas.

![Prancha Blender 3.6.23 — Poder Especial [Q] de Aurélio Vance: Cratera Lenta & Riscos Permanentes v6.9.0+47](./assets/v690_aurelio_special_q_4_intensities_craters_and_scars.png)

---

## Atualização `v7.1.0+49` — Cratera Nuclear Navegável & Bomba H Monumental (Catálogo **`7.1.0|748feb0c|149`**)

- **Causa-raiz corrigida:** o *frustum culling* do cogumelo comparava coordenadas em **células** com um retângulo visível em **pixels** (cogumelo sempre descartado) e a faixa branca horizontal era um `drawRect` anamórfico de tela cheia. Agora o clarão é um gradiente **radial** (`ui.Gradient.radial` + `BlendMode.plus`, `HelionovaIgnitionGlareRenderer`) e o cogumelo é desenhado na **High-Altitude VFX Layer** (acima de terreno, cratera, construções, tropas e névoa) com `64` quadros Blender `3.6.23` (`HelionovaExplosionRig`, `42` ossos, 6 fases) em quadro de **`26,0 × 32,5` células** e onda de choque até **`32` células** (`V710HelionovaHBombRenderer`, [`tool/blender_build_helionova_h_bomb_3d_atlas.py`](../tool/blender_build_helionova_h_bomb_3d_atlas.py)). O **som existente da bomba foi preservado** (`helionova_nuclear_detonation_som.mp3`) e todo o visual segue sua LUT de envelope (pico de choque ≈ `4,8–4,94 s`); `0%` do áudio do vídeo de referência.
- **Dano de bomba de hidrogênio `Fix32` (inteiros):** raio total **`26,0` células** — Zona 1 (`≤ 8,5`) `2800`; Zona 2 (`8,5–17,5`) interpolação `2800 → 950` com empuxo radial `3,0 → 1,5` células; Zona 3 (`17,5–26`) `950 → 260` + drenagem de escudo; alvo a `30` células ileso. Ordem canônica por slot ascendente (`MatchReplay` bit-a-bit).
- **Cratera profunda navegável:** `R = 6,5` células, borda `+480`, paredes em terraços até a bacia a **`−3200` milli** (`terrainElevationMilliAtO1(cx, cy) == −3200`), `terrainBlocked = 0` (aliados, inimigos e o Soberano entram e saem), `canPlaceStructure` bloqueado em `r < 5,8`, subida a `0,88×` da velocidade, afundamento em Z das unidades, *Split-Rim* (crista traseira + frontal), ~`12%` de escurecimento e fogo sutil eterno (`12` quadros `drawAtlas`); dano residual `35` a cada `20` ticks em `r ≤ 5,5`.
- **Reticle de mira nuclear** rente ao terreno (externo `26`, interno `8,5`, cratera `6,5`, glifo, sem pontilhados) e tremor global `distanceFactor(d) = max(0,06, 1/(1+(d/45)^1,60))`, DSP espacial preservado (`−18,5 dB`, Biquad LPF `18000 → 235 Hz`).
![Blender 3.6.23 — Bomba H: 6 fases & multi-ângulos v7.1.0+49](./assets/v710_helionova_hbomb_explosion_6phases_multiangle.png)

![Zonas de dano, relevo da cratera & reticle v7.1.0+49](./assets/v710_helionova_hbomb_damage_zones_relief_and_reticle.png)
![Auditoria: cratera profunda, fogo eterno, tremor & DSP v7.1.0+49](./assets/v710_helionova_hbomb_deep_crater_fire_tremor_and_dsp_audit.png)

![Esqueleto 3D HelionovaExplosionRig v7.1.0+49](./assets/v710_helionova_hbomb_explosion_3d_skeleton_phases.png)

## Atualização `v7.0.0+48` — Explosão Termonuclear AAA `ULTIMATE: Reator Helionova Vance-Ω` (`ult_solar_vance_helionova`), Rigging `HelionovaExplosionRig` (`42` Ossos), Cratera `-3.2 m` c/ Fogo Eterno & DSP Espacial

- **Modelagem 3D Multi-Ângulos & Armature `42` Ossos no Blender `3.6.23` (`V710HelionovaHBombRenderer`):** Evolução volumétrica em 6 fases (`0.0s → 16.0s`) + 8 octantes azimutais (`0°..315°`) com duplo anel de Wilson e cúpula supersônica refrativa, guiada por `HelionovaExplosionRig` (`STRETCH_TO` + `COPY_LOCATION`) e sincronizada a `helionova_nuclear_detonation_som.mp3` (`Uint8List(128)`, `0%` áudio do vídeo mudo).
- **Cratera 3D Profunda Fixa (`-3.2 m`) & Fogo Sutil Eterno nas Fendas (`<800 K`):** Escavação progressiva em 3 degraus basálticos com *holdout* labial, loop contínuo eterno de `12` quadros em `Canvas.drawAtlas` Zero-GC (`t > 25s+`) e zona térmica determinística `Fix32` (`maxNuclearCraters = 8`, `terrainBlocked == 0`, `16` dano `1 Hz` após `+36` ticks em tropas terrestres inimigas, ignorando aeronaves e obras não iniciadas).
- **Tremor Sísmico Global Atenuado (`100% → 6%`) & Áudio DSP por Clique no Mapa:** `MapWideSeismicTremorController` atenua o tremor pela distância ao epicentro com atraso sísmico de propagação; clicar em qualquer região distante do mapa aciona `HelionovaSpatialDspController` (`tau = 55 ms`: volume `0 → -18.5 dB`, Biquad Low-Pass `18.000 Hz → 235 Hz`, Low-Shelf `85 Hz +3.5 dB` e camada sub-grave `0.94×`).

![Blender 3.6.23 — Explosão Nuclear 6 Fases & Multi-Ângulos v7.0.0+48](./assets/v710_helionova_hbomb_explosion_6phases_multiangle.png)

![Blender 3.6.23 — Esqueleto 3D HelionovaExplosionRig (42 Ossos) v7.0.0+48](./assets/v710_helionova_hbomb_explosion_3d_skeleton_phases.png)

![Cratera 3D Profunda (-3.2m), Fogo Sutil Eterno, Tremor & DSP Espacial v7.0.0+48](./assets/v710_helionova_hbomb_deep_crater_fire_tremor_and_dsp_audit.png)
