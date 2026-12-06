# Esqueleto Cinemático 2.5D/3D, Movimentação `60–144 FPS`, Complexidade `O(1)` e Programação Dinâmica — Legião Cromo-Valquíria (`chromeCyborg` • `v5.0.0+25`)

> **Módulo de Engenharia:** [`lib/src/game/render3d/cyborg_skeletal_rig_3d.dart`](../lib/src/game/render3d/cyborg_skeletal_rig_3d.dart)
> **Integração 3D & Cliente:** [`units_3d_models.dart`](../lib/src/game/render3d/units_3d_models.dart) • [`structures_3d_models.dart`](../lib/src/game/render3d/structures_3d_models.dart) • [`vfx_3d_models.dart`](../lib/src/game/render3d/vfx_3d_models.dart) • [`exofront_flame_game.dart`](../lib/src/game/exofront_flame_game.dart)
> **Núcleo Determinístico Intocado:** [`packages/exofront_core/lib/src/pathfinding/flow_field.dart`](../packages/exofront_core/lib/src/pathfinding/flow_field.dart) • [`simulation_world.dart`](../packages/exofront_core/lib/src/ecs/simulation_world.dart)
> **Dossiê Narrativo & Catálogo:** [`CHROME_VALKYRIE_DOSSIER.md`](./CHROME_VALKYRIE_DOSSIER.md) • [`ARCHITECTURE.md`](./ARCHITECTURE.md)

---

## 1. Arquitetura Hierárquica dos Esqueletos Articulados (`CyborgRigId`)

Todos os **13 arquétipos cinemáticos** de `chromeCyborg` (os 3 estados morfológicos de **Valéria Kross** + as 10 tropas, armas e estruturas ativas) obedecem estritamente à ordenação topológica $\text{parent}(b) < b, \forall b > 0$, garantindo que qualquer transformação ancestral já esteja resolvida antes de seus filhos na tabela plana de Programação Dinâmica.

### 1.1. Árvore Óssea de **Valéria Kross** (`heroSolo`, `heroMounted`, `heroSupreme` — 27 Ossos)

```mermaid
flowchart TD
    P0["0: PelvisRoot (Ancora Z + Oscilacao de Passo/Sela)"]
    P0 --> T1["1: TorsoSpine (Inclinacao Adrenal / Sela / Alabarda)"]
    P0 --> HTL["12: HipThrusterL (Jato Conico Laranja-Solar)"]
    P0 --> HTR["13: HipThrusterR (Jato Conico Laranja-Solar)"]
    P0 --> HL["21: HipL"] --> KL["22: KneeCapL"] --> BL["23: AnkleBootL / Acoplamento Flanco L"]
    P0 --> HR["24: HipR"] --> KR["25: KneeCapR"] --> BR["26: AnkleBootR / Acoplamento Flanco R"]

    T1 --> CFC["2: ChestForgeCore (Reator Cardiaco Esterno)"]
    T1 --> NWH["3: NeckWingedHelm (Elmo Visor-V + Aletas)"]
    T1 --> WML["4: WingMountL"] --> WBL0["5: WingBladeL0"] --> WBL1["6: WingBladeL1"] --> WBL2["7: WingBladeL2"]
    T1 --> WMR["8: WingMountR"] --> WBR0["9: WingBladeR0"] --> WBR1["10: WingBladeR1"] --> WBR2["11: WingBladeR2"]
    T1 --> SL["14: ShoulderL (Nodulo Rubro)"] --> EL["15: ElbowL"] --> FCL["16: ForearmTwinCannonL / Pega Frontal"]
    T1 --> SR["17: ShoulderR (Nodulo Rubro)"] --> ER["18: ElbowR"] --> FCR["19: ForearmTwinCannonR / Pega Traseira"]
    T1 --> THP["20: TwoHandedPolearmGrip (Alabarda Ragnarok-Prime)"]
```

### 1.2. Árvores Ósseas das Tropas e Máquinas (`bld_cyborg`, `mnt_cyborg`, `mon_cyborg`, `mac_cyborg`, `air_cyborg`)

```mermaid
flowchart LR
    subgraph Vulcano7 ["bld_cyborg — Vulcano-7 (10 Ossos)"]
      VC["0: Chassis8x8"] --> VA["1..4: BogieAxles[0..3]"]
      VC --> VM["5: MoltenCrucibleBed"]
      VC --> VCB["6: CraneTurretBase"] --> VBO["7: CraneBoom"] --> VFO["8: CraneForearm"] --> VDP["9: DualPincerClaw"]
    end

    subgraph FenrirV8 ["mnt_cyborg — Fenrir-V8 (20 Ossos)"]
      FS["0: LupineSpine"] --> FV8["1: DorsalV8Block (8 Tubos)"]
      FS --> FN["2: Neck"] --> FSK["3: Skull"] --> FMD["4: ArticulatedMandible"]
      FS --> FT0["5: SegmentedTail0"] --> FT1["6: SegmentedTail1"] --> FT2["7: SegmentedTail2"]
      FS --> FL["8..19: 4x (Shoulder/Hip -> Knee/Hock -> ThreeClawPaw)"]
    end
```

```mermaid
flowchart LR
    subgraph Quimera ["mon_cyborg — Quimera Cromo-Carniceira (18 Ossos)"]
      QT["0: PredatorThorax"] --> QSK["1: PredatorSkull"]
      QT --> QFC["2: ShoulderFlameCannon (Jato + Recuo)"]
      QT --> QFA["3..6: ForeArmL/R -> TripleFireClawsL/R"]
      QT --> QHL["7..10: DigitigradeHindLegL/R -> HindClawFootL/R"]
      QT --> QS0["11: ScorpionTailSeg0"] --> QS1["12: Seg1"] --> QS2["13: Seg2"] --> QS3["14: Seg3"] --> QS4["15: Seg4"] --> QS5["16: Seg5"] --> QST["17: IncandescentStinger"]
    end

    subgraph Centuriao ["mac_cyborg — Centurião-Valkyr (17 Ossos)"]
      MP["0: PelvisGyro (yaw)"] --> MLL["1..4: HipL -> ReverseKneeL -> AnkleL -> ThreeToeFootL"]
      MP --> MLR["5..8: HipR -> ReverseKneeR -> AnkleR -> ThreeToeFootR"]
      MP --> MUT["9: UpperTorsoTurret (turretYaw 360)"]
      MUT --> MFC["10: ForwardCanopy"]
      MUT --> MMP["11..12: ShoulderMissilePodL/R (2x3 Ogivas)"]
      MUT --> MGA["13..16: UpperArmL/R -> RotaryGatlingArmL/R"]
    end
```

### 1.3. Aeronave Coaxial e Estruturas Ativas (`air_cyborg`, `ult_cyborg`, `wep_cyborg`, `rea_cyborg`, `str_crystal_cyborg`, `bas_cyborg`)

```mermaid
flowchart TD
    subgraph Gunship ["air_cyborg — Valquíria-H (8 Ossos)"]
      GF["0: TandemFuselage (Pitch + Bank)"] --> GCC["1: ChinAutocannon"]
      GF --> GSW["2..3: StubWingL/R (Misseis)"]
      GF --> GTH["4: TwinTailH (Deriva Dupla H)"]
      GF --> GCM["5: CoaxialMast"] --> GUR["6: UpperRotor4Blades (+w)"]
      GCM --> GLR["7: LowerCounterRotor4Blades (-w)"]
    end

    subgraph Estruturas ["Estruturas Ativas & Artefato"]
      WP["wep_cyborg: Pedestal -> TurretRing 360 -> GatlingL/R + CentralDrum + SamPodL/R"]
      RE["rea_cyborg: OctagonalDeck -> RadarMast -> ParabolicDish (Giro 360) + TankA/B"]
      CR["str_crystal_cyborg: ThermalWell -> ArachnidClaws[0..3] + RubyOctahedron -> GyroRings X"]
      BA["bas_cyborg: BastionFoundation -> Smokestacks[0..2] + ArterialSilos[0..3] + FurnaceMaw"]
    end
```

---

## 2. Especificação Biomecânica de Movimentação Cinematográfica

1. **Valéria Kross (`hero_cyborg`):**
   - **Marcha Adrenal (Estado Solo):** Ciclo Hermite suavizado $H(t) = 3t^2 - 2t^3$ para elevação plantar das grevas cromadas (`KneeCapL/R` → `AnkleBootL/R`), inclinação frontal agressiva de `TorsoSpine` (`0.10 rad`), oscilação simétrica oposta dos canhões duplos de antebraço, propagação harmônica nas **6 lâminas dorsais** e pulsação de `3ω` nos **2 jatos cônicos dos quadris**.
   - **Cavalgada Tática (Estado Montado):** Valéria acopla `HipL/R` → `KneeCapL/R` aos flancos blindados do *Fenrir-V8* (`Z = 0`), absorvendo em fase `2ω` a suspensão da espinha lupina enquanto a cabeça do lobo e a cavaleira alternam prioridade de pintura conforme $\sin(\text{yaw})$.
   - **Postura de Ruptura (Estado Supremo):** Empunhadura diagonal bimanual (`ShoulderL/R` → `ElbowL/R` convergem sobre a haste de `TwoHandedPolearmGrip`), mantendo os **2 anéis giroscópicos incandescentes** ortogonais ao vetor da haste em todos os 32 ângulos.
2. **Tecno-Forjador Vulcano-7 (`bld_cyborg`):** Oscilação independente de suspensão nos 4 eixos `BogieAxle0..3` (`8×8`), pulsação térmica do magma amarelo-laranja no cadinho traseiro e varredura articulada de 4 elos do guindaste dorsal com abertura/fechamento da pinça dupla sobre o metal líquido.
3. **Lobo Blindado Fenrir-V8 (`mnt_cyborg`):** Trote/galope diagonal quadrúpede (`(FL, HR)` em fase `0`, `(FR, HL)` em fase `π`), vibração harmônica de alta frequência (`6ω`) no bloco V8 dorsal de 8 escapamentos, abertura feroz da mandíbula térmica e chicoteio em 3 segmentos da cauda mecânica.
4. **Quimera Cromo-Carniceira (`mon_cyborg`):** Golpe alternado das 3 garras longas incandescentes (`TripleFireClawsL/R`), recuo + jato de fogo do canhão lança-chamas dorsal e **onda progressiva chicoteante nos 6 segmentos da cauda escorpiônica (`ScorpionTailSeg0..5` → `IncandescentStinger`)** arqueada sobre o dorso.
5. **Mecha Assaltante Centurião-Valkyr (`mac_cyborg`):** Passada pesada com transferência de massa (`-0.045|\cos 2\phi|`) nas pernas digitígradas de **joelho reverso** orientadas em `yaw`, desacopladas do tronco giratório `360°` (`turretYaw`) com recuo alternado dos dois braços Gatling.
6. **Gunship Rotor-Duplo Valquíria-H (`air_cyborg`):** Inclinação frontal de ataque (*pitch* `+0.06 rad`), rolagem lateral suave (*bank*) e contra-rotação coaxial (`+3ω` e `-3ω`) dos dois rotores de 4 pás de pontas laranjas.
7. **Estruturas Ativas (`wep_cyborg`, `rea_cyborg`, `str_crystal_cyborg`, `bas_cyborg`):** Recuo alternado de alta cadência nos feixes Gatling de `wep_cyborg`; rotação azimutal contínua da parabólica inclinada em `rea_cyborg`; ancoragem pulsante das 4 garras aracnídeas e precessão cruzada em `X` dos anéis de plasma em `str_crystal_cyborg`; pulsação defasada dos 4 silos arteriais rubros e das plumas das 3 chaminés norte em `bas_cyborg`.

---

## 3. Formulação Matemática da Programação Dinâmica Bottom-Up e Prova de Complexidade `O(1)`

### 3.1. Subproblemas Sobrepostos & Subestrutura Ótima (`CyborgKinematicDpTable`)

Em uma cadeia cinemática profunda de $k$ elos (como os 7 nós da cauda escorpiônica da *Quimera* ou os 5 nós `Pelvis → Torso → WingMount → Blade0 → Blade1 → Blade2` de *Valéria*), uma avaliação recursiva ingênua recalcula todas as rotações e translações ancestrais para cada osso folha em $\mathcal{O}(B^2)$ no pior caso.

`CyborgKinematicDpTable` resolve ambos os níveis por **Programação Dinâmica Tabular Bottom-Up** em memória contígua `Float64List`:

1. **Recorrência DP de Propagação de Onda Amortecida (`_waveMemo`):**
   Para fase quantizada $p \in \{0, \dots, P-1\}$ ($P = 64$, $\phi_p = \frac{2\pi p}{P}$):
   $$W[0, p] = A_0 \sin(\phi_p)$$
   $$W[k, p] = \gamma \cdot W\big[k - 1, (p - \Delta p) \bmod P\big] + \beta \sin(2\phi_p - 0.55k), \quad k \ge 1$$
   Cada segmento $k$ consulta em $\mathcal{O}(1)$ o estado retardado já tabulado do segmento $k-1$.

2. **Recorrência DP de Cinemática Direta Hierárquica (`_table`):**
   Percorrendo os ossos em ordem topológica estrita $b = 0, 1, \dots, B-1$ com $u = \text{parent}(b) < b$:
   $$\theta_y^{\text{global}}[b, p] = \theta_y^{\text{global}}[u, p] + \theta_y^{\text{local}}[b, p], \qquad \theta_z^{\text{global}}[b, p] = \theta_z^{\text{global}}[u, p] + \theta_z^{\text{local}}[b, p]$$
   $$\mathbf{g}[b, p] = \mathbf{g}[u, p] + \mathbf{R}_z\!\big(\theta_z^{\text{global}}[u, p]\big)\,\mathbf{R}_y\!\big(\theta_y^{\text{global}}[u, p]\big)\,\big(\mathbf{r}_b + \Delta\mathbf{l}[b, p]\big)$$
   O endereço plano de qualquer osso $(r, p, b)$ no buffer estático `Float64List(13 × 64 × 28 × 6 = 139.776)` é resolvido por indexação aritmética direta sem desvios:
   $$\text{offset}(r, p, b) = \big((r \cdot 64 + (p \mathbin{\&} 63)) \cdot 28 + b\big) \cdot 6 \implies \mathcal{O}(1)\text{ estrito!}$$

### 3.2. Sinergia com a Programação Dinâmica de Bellman no Pathfinding (`FlowFieldGrid`)

No motor determinístico `packages/exofront_core`, a movimentação de esquadrões inteiros resolve a equação de otimalidade de Bellman sobre a grade `64×42` usando `FlowFieldScratch` Zero-GC:
$$I(x, y) = \min_{(dx, dy) \in \mathcal{N}_8} \Big\{ I(x + dx, y + dy) + \text{cost}(x, y) \cdot w(dx, dy) \Big\}, \quad I(\text{goal}) = 0$$
Uma vez tabulado o campo de direções em `Fix32` (`Q16.16`), cada unidade da Legião Cromo-Valquíria consulta seu vetor de marcha `FlowFieldGrid.lookupDirection(worldX, worldY)` em **`O(1)` estrito**, enquanto `ExoFrontFlameGame` interpola suavemente `(prevPosRaw → posRaw)` e `(_visualYaw, _visualTurretYaw)` em `60–144 FPS` exclusivamente no cliente!

### 3.3. Tabela Comparativa de Complexidade de Tempo, Espaço e Alocações (GC)

| Subsistema / Operação | Abordagem Ingênua | Nossa Arquitetura DP / Data-Oriented | Melhor Caso | Pior Caso (*Cache Miss*) | Alocações Heap / Frame |
| :--- | :--- | :--- | :---: | :---: | :---: |
| **Consulta de Junta Esquelética 3D** | Recursão por árvore + `Matrix4` | `CyborgKinematicDpTable` (`Float64List`) | **`O(1)`** | **`O(1)`** | **`0` bytes (Zero-GC)** |
| **Interpolação Contínua Sub-Fase** | Reavaliação trigonométrica recursiva | `solveContinuousPoseInto` (`sharedScratchPose`) | **`O(1)`** | **`O(B)`** ($B \le 27$) | **`0` bytes (Zero-GC)** |
| **Renderização de Modelo 3D (`Iso3D`)** | Re-projeção completa todo frame | `packModelKey` (52 bits) + `drawCachedHit3D` | **`O(1)`** | **`O(B)`** | **`0` bytes (Zero-GC)** |
| **Direção de Marcha por Unidade** | `A*` individual por unidade/tick | Bellman DP `FlowFieldGrid.lookupDirection` | **`O(1)`** | **`O(|V|)`** (1× por ordem) | **`0` bytes (Zero-GC)** |
| **Consulta de Colisão / Aura `6.5 cél.`** | Varredura quadrática `O(E²)` | Grade Espacial Uniforme (`_cellHead`/`_cellNext`) | **`O(1)`** | **`O(k)`** local | **`0` bytes (Zero-GC)** |
| **Ordenação Painter's Algorithm 3D** | `List.sort` com *closures* `O(V log V)` | `256` *Buckets* Y + Ciura-Shell em `Int32List` | **`O(V)`** | **`O(V log V)`** | **`0` bytes (Zero-GC)** |

---

## 4. Invariante de Determinismo Multiplataforma (`Fix32` Q16.16)

1. **Isolamento Total de Estado:** Nenhum campo de `CyborgKinematicDpTable`, `_prevPosXRaw`, `_prevPosYRaw`, `_visualYaw` ou `_modelPictureCache` é lido ou escrito por `packages/exofront_core`.
2. **Paridade Bit-a-Bit:** `SimulationWorld` permanece 100% em inteiros `Fix32` (`Q16.16`), preservando o checksum canônico do catálogo (`4.4.0|b1f361fa|83`), o `stateHashHex` FNV-1a a cada tick e a reprodutibilidade determinística exata entre **Android ARM64**, **iOS** e **WebAssembly (Vercel)** em partidas Lockstep e `MatchReplay`.
