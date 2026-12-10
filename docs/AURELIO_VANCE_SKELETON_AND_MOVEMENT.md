# 🦴 Arquitetura do Esqueleto 3D, Cinemática & Programação Dinâmica (`O(1)` / Zero-GC) — Aurélio Vance (`solarHuman`)

> **Tratado Técnico Oficial de Rigging Procedural, Locomoção 2.5D/3D (`HdIsometricAtlasRenderer`) e Interpolação Sub-Tick `20 Hz -> 60–144 FPS` (`v5.0.0+25`)**  
> **Módulos de Código:** [`solar_skeletal_rig.dart`](../lib/src/game/render3d/solar_skeletal_rig.dart) • [`units_3d_models.dart`](../lib/src/game/render3d/units_3d_models.dart) • [`structures_3d_models.dart`](../lib/src/game/render3d/structures_3d_models.dart) • [`exofront_flame_game.dart`](../lib/src/game/exofront_flame_game.dart) • [`sovereign_live_backdrop.dart`](../lib/src/ui/widgets/sovereign_live_backdrop.dart)  
> **Navegação Rápida:** [Portal Principal (`README.md`)](../README.md) • [Dossiê de Aurélio Vance (`AURELIO_VANCE_DOSSIER.md`)](./AURELIO_VANCE_DOSSIER.md) • [Arquitetura Geral (`ARCHITECTURE.md`)](./ARCHITECTURE.md)

---

## 1. Visão Arquitetural: Rigging Cinemático Desacoplado de `Fix32` (`Q16.16`)

Para sustentar batalhas com `170+` entidades volumétricas simultâneas a `60–144 FPS` em Android ARM64, iOS e WebAssembly sem comprometer um único bit do determinismo `Fix32` (`Q16.16`) nem do hash `SimulationWorld.stateHashHex`, o subsistema cinemático da **Ordem Noosférica Helioprisma (`solarHuman`)** opera sobre três invariantes estritas:

1. **Isolamento Total da Simulação:** `packages/exofront_core` avança a `20 Hz` exatos em ponto fixo `Fix32`; toda cinemática de ossos, ondas de manto/asas, recuo amortecido e interpolação sub-tick vive exclusivamente na camada cliente (`lib/src/game/render3d/solar_skeletal_rig.dart`).
2. **Programação Dinâmica Bottom-Up + Memoização Tabular `O(1)`:** Ciclos periódicos acoplados (marcha bípede com contato de solo, pêndulo duplo do manto fotônico, onda aeroelástica de 3 elos nas asas, suspensão 6×6 e curva amortecida de recuo) são resolvidos uma única vez em `Float64List` contíguo com fechamento periódico exato $S[N] = S[0]$.
3. **Propagação Topológica de Cinemática Direta (*Forward Kinematics* DP) Zero-GC:** Cada esqueleto armazena seus ossos em ordem topológica estrita (`parentIndices[i] < i`), resolvendo coordenadas locais 3D `(lx, ly, lz)` e projeção dimétrica 2D `(screenX, screenY)` numa única varredura linear sobre buffers `Float64List` estáticos pré-alocados, compatível com chaves inteiras de 52 bits (`Iso3D.packModelKey`).

---

## 2. Hierarquias de Ossos (*Topological Bone Trees*) — Diagramas Mermaid

### 2.1. `SolarArchonRig` (`hero_solar` — Estados Solo, Montado e Supremo • 27 Ossos)

```mermaid
flowchart TD
    P["0: root_pelvis"] --> T["1: spine_thorax"]
    T --> H["2: neck_head"]
    H --> C["3: noospheric_crown"]

    T --> CL["4: clavicle_L"]
    CL --> SL["5: shoulder_L"]
    SL --> EL["6: elbow_L"]
    EL --> GL["7: gauntlet_L"]

    T --> CR["8: clavicle_R"]
    CR --> SR["9: shoulder_R"]
    SR --> ER["10: elbow_R"]
    ER --> GR["11: gauntlet_R"]
    GR --> LANCE["12: alvorada_lance_rig"]
    LANCE --> OH["13: omega_halo (Singularidade Ω)"]
    LANCE --> GC["14: gyro_core (Anéis Giroscópicos)"]
    GC --> PT["15: plasma_tip (Lâmina Solar)"]

    P --> HL["16: hip_L"]
    HL --> KL["17: knee_L"]
    KL --> AL["18: ankle_greave_L"]

    P --> HR["19: hip_R"]
    HR --> KR["20: knee_R"]
    KR --> AR["21: ankle_greave_R"]

    T --> CA["22: cape_anchor"]
    CA --> CML["23: cape_mid_L"]
    CML --> CHL["24: cape_hem_L"]
    CA --> CMR["25: cape_mid_R"]
    CMR --> CHR["26: cape_hem_R"]
```

### 2.2. `SolarGriffinRig` (`mnt_solar` & `hero_solar` Montado • 25 Ossos)

```mermaid
flowchart LR
    TC["0: thorax_core"] --> TS["1: throne_saddle (Trono de Luz)"]
    TC --> NB["2: neck_base"] --> EHB["3: eagle_head_beak"]

    TC --> WSL["4: wing_shoulder_L"] --> WCL["5: wing_carpal_L"] --> WPL["6: wing_primaries_L"]
    TC --> WSR["7: wing_shoulder_R"] --> WCR["8: wing_carpal_R"] --> WPR["9: wing_primaries_R"]

    TC --> SRL["10: sec_wing_root_L"] --> STL["11: sec_wing_tip_L"]
    TC --> SRR["12: sec_wing_root_R"] --> STR["13: sec_wing_tip_R"]

    TC --> FHL["14: fore_talon_hip_L"] --> FCL["15: fore_talon_claw_L"]
    TC --> FHR["16: fore_talon_hip_R"] --> FCR["17: fore_talon_claw_R"]

    TC --> HHL["18: hind_leg_hip_L"] --> HPL["19: hind_leg_paw_L"]
    TC --> HHR["20: hind_leg_hip_R"] --> HPR["21: hind_leg_paw_R"]

    TC --> TB["22: tail_base"] --> TM["23: tail_mid"] --> TP["24: tail_plume"]
```

### 2.3. Tropas, Máquinas, Aeronaves & Estruturas Cinéticas (`solarHuman`)

```mermaid
flowchart TD
    subgraph Engineer["LumenEngineerRig (bld_solar • 10 Ossos)"]
        CH6["0: chassis_6x6"] --> CAB["1: panoramic_cab"]
        CH6 --> AXF["2: axle_front_wheels"]
        CH6 --> AXM["3: axle_mid_wheels"]
        CH6 --> AXR["4: axle_rear_wheels"]
        CH6 --> CAP["5: rear_capacitor_pods"]
        CH6 --> CTM["6: crane_turret_mount"] --> CBM["7: crane_boom"] --> CFA["8: crane_forearm"] --> SGR["9: synaptic_gripper"]
    end

    subgraph Seraph["SeraphimRig (mon_solar • 19 Ossos)"]
        AP["0: astral_pelvis"] --> HT["1: humanoid_torso"] --> HH["2: head_halo"]
        HT --> ARL["3..6: arm_L/R -> forearm_hand_L/R"]
        AP --> LGL["7..10: leg_L/R -> shin_foot_L/R"]
        HT --> W6["11..16: wing_pair_upper/mid/lower_L/R (6 Asas)"]
        HT --> OPH["17..18: ophanim_ring_A & ophanim_ring_B"]
    end

    subgraph SiegeAndAir["PrismTitanTankRig (mac_solar) & HeliosInterceptorRig (air_solar)"]
        HULL["0: tracked_hull"] --> BOG["1..2: bogie_rollers_L/R"]
        HULL --> TUR["3: turret_ring (360° turretYaw)"]
        TUR --> CBAR["4: central_crystal_barrel_recoil"]
        TUR --> DUAL["5: dual_siege_cannons_recoil"]

        DFUS["0: delta_fuselage"] --> CAN["1..2: canard_fins_L/R"]
        DFUS --> RUD["3..4: twin_rudders_L/R"]
        DFUS --> AFT["5..6: afterburner_nozzles_L/R"]
    end

    subgraph RelicAndArch["AlvoradaRelicRig (ult_solar) & Rigs Arquitetônicos"]
        SNX["0: singularity_nexus"] --> ASH["1: axial_shaft"] --> GYR["2..6: gyro_ring_inner/mid/outer + spearhead + pommel"]
        PLB["0: plinth_base (wep_solar)"] --> TOB["1: tapered_obelisk"] --> PYR["2..4: pyramidion + focus_lens_eye + orbital_ring_360"]
        TVA["0: terravein_anchor (str_crystal_solar)"] --> TRP["1..5: tripod_claw_A/B/C + emitter_collar + levitating_octahedron"]
    end
```

---

## 3. Formulação Matemática da Locomoção e Programação Dinâmica (`SolarDpKinematics`)

### 3.1. Tabelas Periódicas DP com Fechamento Exato em $S^1$ ($S[N] = S[0]$)

Discretizamos o domínio angular cíclico $\theta \in [0, 2\pi)$ em $N = 64$ subintervalos uniformes ($\Delta\theta = 2\pi / 64$), alocando cada canal $c \in \{0, \dots, 11\}$ num bloco contíguo de `phaseStride = 65` floats dentro de `SolarDpKinematics.dpTable` (`12 × 65 = 780` `float64`, apenas `6,24 KB` em cache L1!):

1. **Marcha Bípede Contraposta sem Penetração de Solo (`chStrideFootX`, `chStrideKneeZ`):**
   - O avanço longitudinal do pé combina harmônicos de impulsão $u_x(\theta) = \sin\theta + 0{,}14\sin(2\theta)$, enquanto a elevação vertical da fase de balanço impõe restrição unilateral de contato no solo $u_z(\theta) = \max(0, \cos(\theta - 0{,}42\pi))^2$.
   - A suavização $C^2$ periódica é resolvida via operador de recorrência simétrica sobre o anel $\mathbb{Z}_{64}$:
     $$S^{(p+1)}[k] = (1 - 2w)\,S^{(p)}[k] + w\left(S^{(p)}[(k-1) \bmod 64] + S^{(p)}[(k+1) \bmod 64]\right)$$
     seguida da sentinela de fronteira $S[64] = S[0]$, permitindo interpolação piecewise-linear em **`O(1)`** sem ramificações de módulo na leitura.

2. **Cadeia Pendular de 2 Elos do Manto Fotônico (`chCapeMidWave -> chCapeHemWhip`) e Onda Aeroelástica de 3 Elos das Asas (`chWingShoulder -> chWingCarpal -> chWingFeatherTip`):**
   - Cada elo filho reutiliza a solução tabulada do elo pai através da recorrência de transição de estado amortecida sobre $S^1$:
     $$x_{\text{child}}[k] = \alpha\,x_{\text{child}}[k-1] + (1 - \alpha)\,g\,x_{\text{parent}}[k]$$
     relaxada em 3 voltas completas sobre $k \in [0, 63]$ até convergência exata do regime periódico estacionário ($|x[64] - x[0]| < 10^{-15}$).
   - No **Grifo Fotônico (`mnt_solar`)**, isso produz o atraso natural entre ombro dourado, articulação carpal e chicote das penas primárias ciano-brancas; no **Serafim (`mon_solar`)**, alimenta os 3 pares de asas defasados em onda harmônica enquanto os anéis *Ophanim* executam precessão 3D em dois semi-arcos (`frontHalf: false` atrás do torso humanoide e `frontHalf: true` à frente).

3. **Suspensão 6×6 Defasada e Guindaste Robótico 3-DOF (`bld_solar`):**
   - Os 3 eixos (`axle_front`, `axle_mid`, `axle_rear`) consultam os canais `7, 8, 9` defasados em $2\pi/3$ (`120°`), transmitindo a média amortecida ao chassi principal enquanto `crane_boom -> crane_forearm -> synaptic_gripper` percorrem o arco de soldagem molecular (`chCraneBoom`, `chCraneForearm`).

4. **Envelope DP de Recuo Amortecido de 2ª Ordem (`recoilDpTable` — `mac_solar`, `hero_solar`, `wep_solar`):**
   - O recuo axial do **Cilindro Refrator de Cristal Ciano** (`central_crystal_barrel_recoil`), dos canhões duplos de cerco (`dual_siege_cannons_recoil`), da *Lança Alvorada-Ω* e da lente focalizadora do *Obelisco Hélio-Sentinela* é pré-resolvido por recorrência harmônica sub/criticamente amortecida em $M = 32$ passos:
     $$R[0] = 0,\quad R[1] = 1,\quad R[k] = \max\!\big(0,\; c_1 R[k-1] - c_2 R[k-2]\big)\cdot\left(1 - \frac{k}{M}\right)$$
     consultado em **`O(1)`** via `SolarDpKinematics.lookupRecoilO1(progress)` e quantizado nos 2 bits livres de `shieldQ` dentro da chave inteira de 52 bits de `Iso3D.packModelKey`.

### 3.2. Propagação FK em Ordem Topológica (`solveFkTopological`)

Dado que todo `SolarTopologicalSkeleton` satisfaz a invariante $\text{parent}[0] = -1$ e $\text{parent}[i] < i$ ($\forall i \ge 1$), a cinemática direta 3D e a projeção axonométrica dimétrica (`tiltY = 0.64`, `zScale = 0.88`) são resolvidas num único laço sem pilha de recursão:

$$\mathbf{p}_i = \begin{cases} (0, 0, z_{\text{alt}}) + r\,(\mathbf{r}_0 + \Delta\mathbf{d}_0), & i = 0 \\ \mathbf{p}_{\text{parent}[i]} + r\,(\mathbf{r}_i + \Delta\mathbf{d}_i), & i \ge 1 \end{cases}$$

$$\begin{aligned}
x_{\text{screen}}(i) &= c_x + \big(p_{i,x}\cos\psi - p_{i,y}\sin\psi\big) \\
y_{\text{screen}}(i) &= c_y + \big(p_{i,x}\sin\psi + p_{i,y}\cos\psi\big)\cdot\text{tiltY} - p_{i,z}\cdot\text{zScale}
\end{aligned}$$

---

## 4. Interpolação Cinemática Sub-Tick `20 Hz -> 60–144 FPS`

Em [`ExoFrontFlameGame`](../lib/src/game/exofront_flame_game.dart) e [`SovereignLiveBackdrop`](../lib/src/ui/widgets/sovereign_live_backdrop.dart):

1. Imediatamente antes de cada `world.stepTick()` (`\Delta t_{\text{sim}} = 0{,}05\text{ s}`), o cliente grava nos arrays planos pré-alocados `(prevPosX, prevPosY, prevYaw, trackedEntityId)` o estado anterior de cada slot ativo `0 .. activeHighWaterSlot`.
2. Em cada frame VSync (`60 Hz`, `90 Hz`, `120 Hz` ou `144 Hz`), calcula-se a fração sub-tick:
   $$\alpha = \text{clamp}\!\left(\frac{\text{accumulator}}{\Delta t_{\text{sim}}},\; 0{,}0,\; 1{,}0\right)$$
3. Sempre que `trackedEntityId[slot] == world.entityIds[slot]` (e $|\Delta\mathbf{x}| \le 3{,}0$ células, garantindo *snap* instantâneo no primeiro frame de spawn ou reciclagem de slot):
   $$\mathbf{x}_{\text{render}}(\alpha) = \mathbf{x}_{\text{prev}} + \alpha\,(\mathbf{x}_{\text{cur}} - \mathbf{x}_{\text{prev}})$$
   $$\psi_{\text{render}}(\alpha) = \psi_{\text{prev}} + \alpha\,\Delta\psi_{\text{shortest}}(\psi_{\text{prev}}, \psi_{\text{cur}}), \quad \Delta\psi_{\text{shortest}} = \big((\psi_{\text{cur}} - \psi_{\text{prev}} + \pi) \bmod 2\pi\big) - \pi \in [-\pi, \pi)$$
4. Quando `world.cooldownTicks[slot] > 0`, a janela pós-disparo `ticksSinceShot = (attackCooldownTicks - cooldownTicks) + alpha` aciona suavemente `recoilProgress` nos primeiros `6` ticks (`300 ms`), sem jamais tocar ou mutar `SimulationWorld`.

---

## 5. Análise Formal de Complexidade Algorítmica e Memória

| Operação / Estágio | Melhor Caso | Caso Médio / Pior Caso por Frame | Alocações na Heap (GC) |
| :--- | :---: | :---: | :---: |
| **Consulta Tabular DP (`lookupPeriodicO1` / `lookupRecoilO1`)** | **`O(1)`** | **`O(1)`** (indexação aritmética direta em `Float64List`) | **`0 bytes`** |
| **Hit no Cache Display-List (`Iso3D.drawCachedHit3D` 52-bit)** | **`O(1)`** | **`O(1)`** (`translate` + `drawPicture` na GPU) | **`0 bytes`** |
| **Propagação FK Topológica (`solveFkTopological` em cache miss)** | **`O(1)`** ($B \le 27$ constante) | **`O(B)`** estritamente linear no nº fixo de ossos | **`0 bytes`** |
| **Interpolação Sub-Tick & Ordenação Painter 256-Buckets** | **`O(1)`** (câmera vazia / *early-exit*) | **`O(V)`** estrito sobre entidades visíveis no *frustum* | **`0 bytes`** |
| **Impacto no Determinismo `Fix32` / `stateHashHex`** | **`0` mutações** | **`100%` bit-exato** entre Android ARM64, iOS e WasmGC | — |

---

## 6. Rigging Blender `3.6.23` AAA (`v6.7.0+45` — `SOLO • hero_solar`, `54 + 13 = 67` Ossos)

Para eliminar a silhueta provisória em `SOLO • hero_solar` mantendo `100%` intocados o catálogo `6.5.0|eb81e3c9|149`, o motor `exofront_core` (`Fix32`) e os outros `5` Soberanos, [`tool/blender_build_hero_solar_aurelio_vance.py`](../tool/blender_build_hero_solar_aurelio_vance.py) define a armadura `Armature_Hero_Solar_V670` com **54 ossos de deformação + 13 ossos de controle = 67 ossos**:

1. **54 Ossos de Deformação (`SPEC_DEFORM_BONES`):**
   - **Coluna & Cabeça (`7`):** `bone_pelvis`, `bone_spine_01..03`, `bone_chest`, `bone_neck`, `bone_head`.
   - **Cintura Escapular & Braços (`8`):** `bone_clavicle_L/R`, `bone_upper_arm_L/R`, `bone_forearm_L/R`, `bone_hand_L/R`.
   - **Dedos Articulados `5×2` por Mão (`20`):** `bone_thumb_01..02_L/R`, `bone_index_01..02_L/R`, `bone_middle_01..02_L/R`, `bone_ring_01..02_L/R`, `bone_pinky_01..02_L/R`.
   - **Membros Inferiores (`10`):** `bone_thigh_L/R`, `bone_knee_guard_L/R` (driver `COPY_ROTATION` `50%` de `bone_shin_L/R`), `bone_shin_L/R`, `bone_foot_L/R`, `bone_toe_L/R`.
   - **Cadeia Única do Manto Fotônico (`9`):** `cape_01..03_L`, `cape_01..03_C`, `cape_01..03_R` sobre malha contínua `30×28` com `maxCapePenetrationMeters = 0.0`.
2. **13 Ossos de Controle & Coroa (`SPEC_CONTROL_BONES`):**
   - `bone_root_ground` (pivô de solo `Z = 0.00m`), `crown_master` (parenteado a `bone_root_ground`, com `LIMIT_ROTATION` `±8°` em local X/Z e giro livre em local Y correspondente ao eixo `+Z` mundial + rastreamento dinâmico em `bone_head.tail` a `+0.194m` de folga, enquanto `Mesh_Hero_Solar_Crown` segue rígida via `CHILD_OF` em `crown_master`), `bone_pauldron_L/R` (`COPY_ROTATION` `50%` de `bone_upper_arm_L/R`), `ik_hand_L/R`, `pole_elbow_L/R`, `ik_foot_L/R`, `pole_knee_L/R` e `ctrl_chest_pivot`.
3. **Limites Biomecânicos (ROM), *Hover Kinematics* & Atlas Runtime Zero-GC:**
   - **ROM:** `bone_neck`/`bone_head` (`Pitch ±45°`, `Yaw ±60°`, `Roll ±15°`), `bone_upper_arm_L/R` (`rx/rz ±155°`, `ry ±125°`), `bone_forearm_L/R` (`rx/rz ±135°`, `ry ±60°`), `bone_shin_L/R` (`rx ±140°`) e `bone_foot_L/R` (`Pitch ±35°`, `Yaw/Roll ±15°`).
   - **Atlas Duplo GPU-Safe & [`V670HeroSolarRenderer`](../lib/src/game/render3d/v670_hero_solar_renderer.dart):** `160` quadros (`8` direções × `20` poses: `4` Hover Idle + `6` Hover Glide + `2` Primary Attack + `4` Dual-Arm Build + `4` `[Q]` Cast) em `hero_solar_v670_loco_sheet.png` (`2560×2048`, `1.483.584 B`) + `hero_solar_v670_action_sheet.png` (`2560×2048`, `1.549.637 B`), com atualização síncrona dos soquetes `Hand.L/R`, `Crown`, `Core` e `CapeTail` e pool de `40` brasas solares em tempo `O(1)`.

![Prancha Turnaround & Rigging Blender 3.6.23 — Aurélio Vance SOLO hero_solar (v6.7.0+45)](./assets/hero_solar_aurelio_vance_v670_turnaround_sheet.png)
