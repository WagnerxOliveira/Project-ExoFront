# Esqueleto 2.5D/3D Articulado, Cinemática de Movimentação, Programação Dinâmica & Complexidade `O(1)` — Krag'Mora & Gaia-Feral (`gaiaMonster` • `v5.0.0+25`)

> **Módulo de Engenharia:** [`lib/src/game/render3d/gaia_feral_skeleton_rig.dart`](../lib/src/game/render3d/gaia_feral_skeleton_rig.dart)
> **Modeladores 3D & Vitrines Conectados:** [`units_3d_models.dart`](../lib/src/game/render3d/units_3d_models.dart) • [`structures_3d_models.dart`](../lib/src/game/render3d/structures_3d_models.dart) • [`vfx_3d_models.dart`](../lib/src/game/render3d/vfx_3d_models.dart) • [`model_3d_preview_widget.dart`](../lib/src/ui/widgets/model_3d_preview_widget.dart) • [`exofront_flame_game.dart`](../lib/src/game/exofront_flame_game.dart) • [`sovereign_live_backdrop.dart`](../lib/src/ui/widgets/sovereign_live_backdrop.dart)
> **Núcleo Determinístico Isolado (Intocado):** [`packages/exofront_core/lib/src/ecs/simulation_world.dart`](../packages/exofront_core/lib/src/ecs/simulation_world.dart) (`Fix32` Q16.16 • `catalog.checksumHex = b1f361fa`)
> **Dossiê Narrativo & Catálogo:** [`KRAG_MORA_DOSSIER.md`](./KRAG_MORA_DOSSIER.md) • [`ARCHITECTURE.md`](./ARCHITECTURE.md)

---

## 1. Arquitetura Hierárquica dos Esqueletos 3D (`GaiaRigArchetype`)

O motor [`GaiaFeralSkeletonRig`](../lib/src/game/render3d/gaia_feral_skeleton_rig.dart) modela os **9 arquétipos biomecânicos canônicos** da **Prole Senciente de Gaia-Feral (`FactionId.gaiaMonster`)**. Toda cadeia articular respeita estritamente a ordem topológica ancestral $\text{parent}(b) < b$, permitindo que a tabulação *bottom-up* resolva cada vértebra, fêmur, tíbia, tarso, costela e falange alar numa única passagem sem recursão em tempo de execução.

### 1.1. Árvore Óssea de **Krag'Mora** (`kragMoraBiped` & `kragMoraMounted` — Estados Solo, Montado e Supremo)

```mermaid
flowchart TD
    PR["0: PelvisRoot (chPelvisBobZ / chSaddleCoupledZ acoplado ao Behemoth)"]
    PR --> TS["1: LumbarThoraxSpine (chTorsoPitch, chTorsoRoll + Placas Abdominais Ambar)"]
    PR --> T0["2: CaudalVertebra0 (chTail0Y/Z)"] --> T1["3: CaudalVertebra1 (chTail1Y/Z)"] --> T2["4: CaudalVertebra2 (chTail2Y/Z)"] --> T3["5: CaudalVertebra3 + Cristas Serrilhadas (chTail3Y/Z)"]
    PR --> HL["6: OsteodermHipL (chLeftLegStrideX / IK Sela)"] --> KL["7: KneeHornL (chLeftKneeFlexZ / chIkKneeOutY)"] --> AL["8: TarsusAnkleL (chLeftLegLiftZ)"] --> CL["9: EmeraldThreeTalonsL (chLeftClawSplay)"]
    PR --> HR["10: OsteodermHipR (chRightLegStrideX / IK Sela)"] --> KR["11: KneeHornR (chRightKneeFlexZ / chIkKneeOutY)"] --> AR["12: TarsusAnkleR (chRightLegLiftZ)"] --> CR["13: EmeraldThreeTalonsR (chRightClawSplay)"]

    TS --> PC["14: ChitinChestCore (chChestBreath + Filamentos Dourados + Nucleo 3 TerraVeins)"]
    TS --> NK["15: DraconicSkull (chHeadPitchZ, chHeadYawY)"]
    NK --> JW["16: ArticulatedFangedJaw (chJawOpen)"]
    NK --> HNL["17: SweptEmeraldHornL"]
    NK --> HNR["18: SweptEmeraldHornR"]
    NK --> HLO["19: TelepathicSynapseHalo (chBioArcPulse)"]

    TS --> SL["20: AncestralPauldronL"] --> EL["21: OsteodermElbowL (chLeftArmSwingX, chLeftElbowZ)"] --> GL["22: EmeraldGauntletL + 3 Garras"]
    TS --> SR["23: AncestralPauldronR"] --> ER["24: OsteodermElbowR (chRightArmSwingX, chRightElbowZ)"] --> GR["25: GauntletR / Enxerto Simbiotico"]
    GR --> SC["26: SymbioticHeartChamber (Estado 3 Supremo: Camara Cardiaca + 3 Costelas + Cano Duplo chWeaponRecoil)"]
```

### 1.2. Árvores Ósseas das Tropas Móveis (`bld_gaia`, `mnt_gaia`, `mon_gaia`, `mac_gaia`, `air_gaia`)

```mermaid
flowchart LR
    subgraph LarvaMestre ["bld_gaia — Larva-Mestre (larvaHexapod)"]
      LC["0: CephalothoraxPronotum (chPelvisBobZ, chTorsoRoll)"]
      LC --> LMD["1..2: CurvedPincerMandibleL/R (chJawOpen)"]
      LC --> LA0["3: BiolumAbdomenSeg0 (chAbdSeg0)"] --> LA1["4: Seg1 (chAbdSeg1)"] --> LA2["5: Seg2 (chAbdSeg2)"]
      LC --> LTA["6..11: Tripode A {L0, R1, L2} (Coxa -> Femur-Joelho -> Tarso-Garra)"]
      LC --> LTB["12..17: Tripode B {R0, L1, R2} (Defasagem pi radianos)"]
    end

    subgraph Behemoth ["mnt_gaia — Behemoth Escama-Trovão (behemothQuadruped)"]
      BS["0: HeavyThoracicSpine (chPelvisBobZ, chDorsalSaddleZ, chDorsalPitch)"]
      BS --> BDP["1..4: ScalePlates + Cristais Ciano Voltaicos (chCrystalVoltaic)"]
      BS --> BHD["5: ArmoredShieldSkull (chHeadPitchZ, chHeadYawY)"] --> BJW["6: CheekHorns + Jaw"]
      BS --> BT0["7: TailSeg0"] --> BT1["8: TailSeg1"] --> BT2["9: TailSeg2"] --> BMC["10: SpikedThunderMaceClub (chTail3Y/Z)"]
      BS --> BQL["11..22: 4x Patas Colunares RL/FL/RR/FR (Hip -> KneeSpur -> Ankle -> 3 Claws)"]
    end
```

```mermaid
flowchart LR
    subgraph Carnifex ["mon_gaia — Carnifex Dracônico (carnifexTheropod)"]
      CP["0: PredatoryPelvis (chPelvisBobZ, chTorsoPitch)"]
      CP --> CT0["1: STail0"] --> CT1["2: STail1"] --> CT2["3: STail2"] --> CT3["4: STailTip (Defasagem lag=3 -> Curva S)"]
      CP --> CHL["5..12: 2x Pernas Digitigradas (Femur -> Knee -> HockTarso -> 3 Talons)"]
      CP --> CFA["13..18: 2x Bracos Cacadores (Shoulder -> Elbow -> 3 Garras Falciformes)"]
      CP --> CSK["19: RaptorDraconicSkull (chHeadYawY contra-fase)"] --> CMJ["20: ToothedAcidMaw (chJawOpen)"]
    end

    subgraph CarapacaTita ["mac_gaia — Carapaça-Titã (carapaceMortarQuad)"]
      MS["0: OctagonalAbyssalCarapace (chPelvisBobZ, yaw)"]
      MS --> MFL["1..6: Bolsas Bioluminescentes de Flanco (chChestBreath)"]
      MS --> MHD["7: TuskedFrontHead (Presas de Marfim)"]
      MS --> MQL["8..19: 4x Patas Atarracadas + Joelheiras Esmeralda"]
      MS --> MVC["20: VolcanicCollar360 (turretYaw, chCrystalVoltaic)"] --> MMB["21: RingedMortarTube (chWeaponRecoil)"]
    end
```

### 1.3. Árvore Óssea do Wyvern Alado e Arquitetura Viva (`air_gaia`, `wep_gaia`, `ult_gaia`, `bas_gaia`, `rea_gaia`, `str_crystal_gaia`)

```mermaid
flowchart TD
    subgraph Wyvern ["air_gaia — Wyvern Trovão-Verde (wyvernWinged)"]
      WT["0: AerialThorax (effAlt + chPelvisBobZ contra-elevacao)"]
      WT --> WNK["1: HornedNeck (chNeckWaveZ)"] --> WSK["2: LightningSkull"] --> WJW["3: ForkedLightningJaws (chJawOpen, chLightningSurge)"]
      WT --> WL["4..9: Asa Esquerda: Shoulder -> Elbow+HornClaw -> Wrist -> Phalanx0..2 (DP lag=2)"]
      WT --> WR["10..15: Asa Direita: Shoulder -> Elbow+HornClaw -> Wrist -> Phalanx0..2 (DP lag=2)"]
      WT --> WHT["16..17: PendulumHindTalonsL/R (chTalonTuckX, chTalonPendulumZ)"]
      WT --> WC0["18: Tail0"] --> WC1["19: Tail1"] --> WC2["20: Tail2"] --> WC3["21: FeatheredVoltCrest (chTail3Y/Z)"]
    end

    subgraph BioArquitetura ["Organismos Táticos & Bio-Estruturas (spitterSerpentStalk / symbioticHeartOrgan)"]
      WP["wep_gaia: 4x IvoryBaseClaws -> 3x GlobularAcidSacs (chRibWave0..1) -> SNeck[0..2] (turretYaw 360) -> HoodedRubyEyeHead + FangedJaws"]
      UL["ult_gaia: CrystallineMagmaHeart (lub-dub systole/diastole) -> 4x IvoryRibArches (chRibWave0..3) + TwinParallelBarrels (chBarrelLeft/RightRecoil)"]
      BA["bas_gaia: MossTerrace + 8x TerraVeinRoots -> CyanBioLagoon + LevitatingSporeOrb + CathedralHornRibs (chRibWave1)"]
      RE["rea_gaia: RibbedFoundation -> TwinEmeraldTunnelVaults (chRibWave0) + 3x JumpingBioelectricArcs"]
      CR["str_crystal_gaia: 4x ArchedIvoryRoots + UnderArcs (chBioArcPulse) -> BoneCalyx -> MultifacetedEmeraldCrystal"]
    end
```

---

## 2. Cinemática Biomecânica de Movimentação por Unidade

1. **Ciclo Assimétrico Terrestre $C^1$ (*Stance* vs *Swing* — `_evalAsymmetricStep`):**
   Diferente de senoides puras onde os pés patinam no chão metade do tempo, o passo terrestre normalizado $u \in [0, 1)$ é particionado pelo fator de apoio $\text{duty} \in (0, 1)$:
   - **Fase de Apoio (*Stance*, $u \in [0, \text{duty})$):** `footLiftZ = 0` (garras firmemente plantadas no solo `clawSplay = 1.0`), varredura propulsiva retrógrada de $+1 \to -1$ suavizada por polinômio cúbico de Hermite e flexão elástica de carga no joelho $\kappa(s) = 0.18 + 0.14\sin(\pi s)$.
   - **Fase Aérea (*Swing*, $u \in [\text{duty}, 1)$):** avanço suave $-1 \to +1$ via Hermite $3w^2 - 2w^3$, elevação parabólica suave $\text{footLiftZ}(w) = \sin^2(\pi w)$ (derivada nula no toque e na decolagem, garantindo continuidade $C^1$ sem solavancos!) e recolhimento das garras no ar.
2. **Krag'Mora Bípede (`kragMoraBiped`, $\text{duty} = 0.60$):** Passada pesada com oscilação pélvica de dupla frequência (`-cos(2θ) * 0.042`), contra-balanço contralateral dos braços (`leftArmSwingX = -0.62 * leftLegStrideX`) e chicoteio caudal de 4 vértebras.
3. **Acoplamento Montado sem Deslizamento (`kragMoraMounted` + IK Analítico 2-Segmentos):** Na fase $p$, Krag'Mora lê diretamente em `O(1)` o deslocamento dorsal `(chDorsalSaddleZ, chDorsalPitch)` já resolvido na tabela de `behemothQuadruped`, aplicando absorção secundária viscoelástica (`0.78·atual + 0.22·anterior`) e resolvendo a abertura lateral do joelho (`chIkKneeOutY`) pela **Lei dos Cossenos** fechada (`_solveTwoBoneKneeOutwardSplay`), com `clamp(minReach, maxReach)` garantido livre de `NaN`.
4. **Marcha Hexápode em Trípode Alternado (`larvaHexapod`, $\text{duty} = 0.56$):** As 6 patas de `bld_gaia` dividem-se nos dois trípodes biomecânicos reais dos insetos — **Trípode A `{L0, R1, L2}`** em fase $u_0$ e **Trípode B `{R0, L1, R2}`** em fase $u_0 + 0.50$ — mantendo sempre ao menos 3 patas apoiadas no solo enquanto a onda peristáltica percorre os 3 segmentos do abdômen bioluminescente.
5. **Marcha Quadrúpede Diagonal Pesada (`behemothQuadruped` $\text{duty} = 0.68$ & `carapaceMortarQuad` $\text{duty} = 0.72$):** Sequência lateral estável `RL(0.00) -> FL(0.25) -> RR(0.50) -> FR(0.75)` onde 3 patas sustentam o colosso na maior parte do ciclo; em `mac_gaia`, a cadeia DP propaga a onda vulcânica das bolsas laterais $\to$ gola incandescente $\to$ recuo axial do tubo de morteiro em `360°` (`turretYaw`).
6. **Corrida Digitígrada Terópode (`carnifexTheropod`, $\text{duty} = 0.52$):** Fator de apoio curto para impulsão elástica de velociraptor, tronco inclinado à frente, cabeça estabilizada em contra-fase (`headYawY = -0.35 * tail0Y`) e cauda longa com `phaseLag = 3` formando uma autêntica onda viajante em **curva S**.
7. **Batimento Alar Multi-Falange (`wyvernWinged`):** A cadeia `ombro(0) -> cotovelo(1) -> pulso(2) -> ponta(3)` propaga o batimento assimétrico (`sin(θ) + 0.18 sin(2θ)`) com atraso elástico `phaseLag = 2` e ganho distal `0.36`, fazendo o pulso e as 3 falanges dobrarem para cima no início do *downstroke* e chicotearem para baixo no fim do curso, enquanto o tórax sobe em reação aerodinâmica (`pelvisBobZ = -0.42 * shZ`).

---

## 3. Formulação Formal de Programação Dinâmica (*Bottom-Up Tabulation*) & Complexidade `O(1)`

### 3.1. Subproblemas Sobrepostos e Recorrência Viscoelástica Periódica

Nas cadeias axiais, caudais, costais e alares de comprimento $B$ discretizadas nas $P = 16$ fases canônicas de `Iso3D.packModelKey.animQ` ($p \in \{0, \dots, 15\}$), a deflexão de cada osso $b \in \{1, \dots, B-1\}$ depende tanto do osso pai imediato $b - 1$ na fase corrente e na fase atrasada $(p - \Delta) \bmod P$ quanto do amortecimento viscoelástico temporal $(p - 1) \bmod P$:

$$\text{DP}[p][b] = (1 - \gamma)\,(1 + g \cdot b)\Big(\alpha\,\text{DP}[p][b-1] + \beta\,\text{DP}[(p - \Delta) \bmod P][b-1]\Big) + \gamma\,\text{DP}[(p - 1) \bmod P][b]$$

Uma avaliação recursiva ingênua por quadro recalcularia ancestralmente ramos inteiros em $\mathcal{O}(2^B)$ por junta e alocaria vetores temporários no *heap*. Em [`GaiaFeralSkeletonRig._solveViscoelasticChainDP`](../lib/src/game/render3d/gaia_feral_skeleton_rig.dart), a recorrência é resolvida **uma única vez na carga estática** em ordem *bottom-up* ($b = 0 \to B-1$) com 4 varreduras cíclicas no anel módulo $P = 16$ (erro de fechamento periódico $< 10^{-14}$ entre `phase 15` e `phase 0`), gravando todos os resultados numa única `Float64List` contígua:

$$\underbrace{9 \text{ arquétipos}}_{\text{GaiaRigArchetype}} \times \underbrace{2 \text{ regimes}}_{\text{idle / moving}} \times \underbrace{16 \text{ fases}}_{P = 16} \times \underbrace{32 \text{ canais}}_{2^5 \text{ shift}} = 9.216 \text{ doubles} \; (73{,}7 \text{ KB planos, Zero-GC})$$

### 3.2. Prova de Complexidade de Tempo e Espaço em Tempo de Execução

| Operação no Pipeline `60–144 FPS` | Complexidade Melhor Caso | Complexidade Caso Comum / Pior Caso | Alocações por Frame (GC) |
| :--- | :---: | :---: | :---: |
| **Quantização de Fase (`phaseFromVisualTime`)** | **`O(1)`** (`1 mul + round + mask`) | **`O(1)`** | **`0 bytes`** |
| **Endereço Base da Pose (`poseBase`)** | **`O(1)`** (`shifts` inteiros `(arch << 5 \| mode << 4 \| p) << 5`) | **`O(1)`** | **`0 bytes`** |
| **Consulta de Junta / Canal (`GaiaFeralSkeletonRig.at`)** | **`O(1)`** (`1 add + 1 load` em `Float64List`) | **`O(1)`** | **`0 bytes`** |
| **Cache Display-List (`Iso3D.drawCachedHit3D`)** | **`O(1)`** (*hash hit* direto da `ui.Picture` já gravada na fase `animQ`) | **`O(B)`** apenas no 1º *miss* de uma nova tupla `(spec, yawQ, animQ, flags)` | **`0 bytes`** em regime |
| **Ordenação 360° de Membros (*Painter's Algorithm*)** | **`O(1)`** (`farSide -> corpo -> nearSide` e `cannonWy`) | **`O(1)`** por unidade + **`O(V)`** Ciura-Shell no teatro | **`0 bytes`** |

### 3.3. Invariante de Isolamento Determinístico (`Fix32` Q16.16 Intocado)

- `GaiaFeralSkeletonRig` reside exclusivamente em `lib/src/game/render3d/` e jamais é importado por `packages/exofront_core`.
- Toda simulação de combate, colisão, regeneração de *Florescimento Selvagem* (`6500 milli-cél.`), *Erupção Bio-Tectônica* e *Pathfinding* permanece 100% em inteiros determinísticos `Fix32` (`Q16.16`), preservando bit-a-bit `SimulationWorld.stateHashHex` e `catalog.checksumHex = b1f361fa` entre **Android ARM64**, **iOS** e **WebAssembly**.
