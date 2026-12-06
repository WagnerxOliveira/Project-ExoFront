# 🦴 Tratado de Engenharia Esquelética 3D, Cinemática Procedural & Programação Dinâmica `O(1)` — AXIOM-0 & Arsenal Axiom-Zero (`axiomMachine`)

> **Especificação Algorítmica & Biomecânica Robótica Oficial (`v4.8.0+23`)**  
> **Módulos de Referência:** [`lib/src/game/render3d/axiom_skeletal_kinematics.dart`](../lib/src/game/render3d/axiom_skeletal_kinematics.dart) • [`lib/src/game/render3d/units_3d_models.dart`](../lib/src/game/render3d/units_3d_models.dart) • [`lib/src/game/render3d/structures_3d_models.dart`](../lib/src/game/render3d/structures_3d_models.dart) • [`lib/src/game/exofront_flame_game.dart`](../lib/src/game/exofront_flame_game.dart)  
> **Complexidade Garantida:** **`O(1)` no Melhor Caso e Caso Amortizado** • **Zero-GC** (`Float64List` / `Int8List` estáticos) • **`100%` Isolado de `SimulationWorld.stateHashHex` (`b1f361fa`)**

**Navegação rápida:** [Dossiê de AXIOM-0 & Arsenal (`AXIOM_0_DOSSIER_AND_TROOPS.md`)](./AXIOM_0_DOSSIER_AND_TROOPS.md) • [Portal Principal (`README.md`)](../README.md) • [Arquitetura 3D & ECS (`ARCHITECTURE.md`)](./ARCHITECTURE.md) • [Dossiê do Vale (`SINGULARITY_VALLEY_NEXUS.md`)](./SINGULARITY_VALLEY_NEXUS.md) • [Governança Permanente (`GOVERNANCE_PROMPT.md`)](./GOVERNANCE_PROMPT.md)

---

## 1. Visão Geral da Arquitetura Cinemática em Duas Camadas de Programação Dinâmica

Para animar a `60–144 FPS` centenas de mechas multi-articulados, enxames tetrápodes, colossos hexápodes e giroscópios 4D do *Domínio Soberano Axiom-Zero* sem gerar **um único byte de lixo no Garbage Collector (Zero-GC)** e sem jamais tocar a simulação determinística Lockstep (`Fix32` `Q16.16` a `20Hz`), [`axiom_skeletal_kinematics.dart`](../lib/src/game/render3d/axiom_skeletal_kinematics.dart) decompõe a cinemática 3D em **dois estágios puros de Programação Dinâmica**:

1. **Programação Dinâmica Nível 1 — Tabulação Periódica $C^2$ (`Float64List(64)`, Consulta `O(1)`):**  
   Na carga estática do módulo (`_initDpTables`), todos os `21` perfis cinemáticos harmônicos e de Hermite quíntico $H_5(t) = 6t^5 - 15t^4 + 10t^3$ ($H'_5(0)=H'_5(1)=0$ e $H''_5(0)=H''_5(1)=0$) são pré-computados por tabulação em `Float64List` contíguas de `phaseSteps = 64` amostras (`phaseMask = 63`). Qualquer consulta discreta indexa `idx & 63` em **`O(1)` estrito**, e qualquer amostragem sub-frame `sampleContinuous` interpola `idx0` e `(idx0 + 1) & 63` em **`O(1)`** com continuidade periódica exata em $[0, 2\pi)$.
2. **Programação Dinâmica Nível 2 — Forward Kinematics Bottom-Up sobre DAG Topológico (`Tree-DP`, `O(B) = O(1)`):**  
   Todos os `13` arquétipos esqueléticos (`AxiomRigArchetype`) possuem seus ossos numerados em ordem topológica estrita:
   $$\text{parent}[0] = -1, \qquad 0 \le \text{parent}[i] < i \quad \forall i \in \{1, \dots, B-1\}, \quad B \le \text{maxBones} = 28$$
   Graças a essa ordenação, `AxiomSkeletalRig.solvePoseDP` resolve a posição tridimensional local `(jx, jy, jz)` de cada junta em **uma única varredura linear iterativa `for (var i = 1; i < B; i++)`** lendo diretamente o estado ótimo já resolvido de `p = parent[i]` em `AxiomPoseBuffer` pré-alocado — **zero recursão na call stack, zero matrizes temporárias na heap e custo constante limitado por `B <= 28` (`O(1)`)**!

---

## 2. Diagramas `Mermaid` da Hierarquia Completa de Ossos (`Bone Trees`)

### 2.1. Soberano **AXIOM-0** (`hero_axiom`) — Os 3 Estados Morfológicos (`25`, `27` e `28` Ossos)

#### A) `AxiomRigArchetype.heroSolo` (`25` Ossos, `0..24`)
```mermaid
flowchart TD
    B0["0: RootGround (0, 0, 0)"] --> B1["1: Pelvis (+pelvisBobZ)"]
    B1 --> B2["2: AbdomenSpine"]
    B2 --> B3["3: ThoraxCore (+thoraxCounterYaw)"]
    B3 --> B4["4: SingularityHeart (Núcleo Ciano)"]
    B3 --> B5["5: NeckCollar"]
    B5 --> B6["6: CraniumVisor"]
    B6 --> B7["7: HaloTesseract4D (Anel + Hipercubo 4D)"]
    B3 --> B8["8: ShoulderR"]
    B8 --> B9["9: ElbowR"]
    B9 --> B10["10: WristHandR"]
    B3 --> B11["11: ShoulderL"]
    B11 --> B12["12: ElbowL"]
    B12 --> B13["13: WristHandL"]
    B3 --> B14["14: MantleWingUpperR"]
    B3 --> B15["15: MantleWingLowerR"]
    B3 --> B16["16: MantleWingUpperL"]
    B3 --> B17["17: MantleWingLowerL"]
    B1 --> B18["18: HipR"]
    B18 --> B19["19: KneeR"]
    B19 --> B20["20: AnkleFootR (Fase φ)"]
    B1 --> B21["21: HipL"]
    B21 --> B22["22: KneeL"]
    B22 --> B23["23: AnkleFootL (Fase φ + π)"]
    B3 --> B24["24: WeaponEmitterAnchor"]
```

#### B) `AxiomRigArchetype.heroMounted` (`27` Ossos, `0..26`) & `AxiomRigArchetype.heroSupremo` (`28` Ossos, `0..27`)
```mermaid
flowchart TD
    subgraph Montado["2. Estado Montado (heroMounted • 27 Ossos)"]
        M0["0: RootAirborne"] --> M1["1: SteedChassisCore (+hoverZ, +pitchTilt)"]
        M1 --> M2["2: SteedProwHead"]
        M1 --> M3["3: SteedTailStabilizer"]
        M1 --> M4["4: NacellePylonR -> 5: NacelleThrusterR"]
        M1 --> M6["6: NacellePylonL -> 7: NacelleThrusterL"]
        M1 --> M8["8: StirrupDeckR"] & M9["9: StirrupDeckL"]
        M1 --> M10["10: SaddlePelvis -> 11: RiderSpine -> 12: RiderThorax"]
        M12 --> M13["13: SingularityCore"] & M14["14: RiderHead -> 15: HaloTesseract4D"]
        M12 --> M16["16..19: 4x MantleRadiatorWings"]
        M12 --> M20["20: RiderArmR -> 21: YokeHandR"]
        M12 --> M22["22: RiderArmL -> 23: YokeHandL"]
        M10 --> M24["24: RiderKneeR"] & M25["25: RiderKneeL"]
        M1 --> M26["26: NeuralHandlebarYoke"]
    end

    subgraph Supremo["3. Estado Supremo Ω (heroSupremo • 28 Ossos)"]
        S0["0: RootGround -> 1: BracedPelvis -> 2: Spine -> 3: BracedThorax"]
        S3 --> S4["4: SingularityCore"] & S5["5..7: Neck -> Cranium -> HaloTesseract4D"]
        S3 --> S8["8: ShoulderR -> 9: ElbowR -> 10: RearGripHandR (Culatra)"]
        S3 --> S11["11: ShoulderL -> 12: ElbowL -> 13: ForegripHandL (Guarda-Mão)"]
        S3 --> S14["14..17: 4x MantleRadiators"]
        S0 --> S18["18..23: WideBracedLegs R & L"]
        S10 --> S24["24: KronosDrumBreech (-recoilX)"]
        S24 --> S25["25: KronosCyanCollar"]
        S25 --> S26["26: KronosQuadRailsCore (4 Trilhos)"]
        S26 --> S27["27: KronosHorizonVortexMuzzle (Vórtice Ω)"]
    end
```

---

### 2.2. Hierarquias Esqueléticas das Tropas Móveis (`bld_axiom`, `mnt_axiom`, `mon_axiom`, `mac_axiom`, `air_axiom`)

```mermaid
flowchart TD
    subgraph Drone["bld_axiom — Drone Arquimedes-X (13 Ossos)"]
        D0["0: RootHover"] --> D1["1: OctagonalHull (+dpDroneHoverZ)"]
        D1 --> D2["2: OpticLensFront"] & D3["3..4: Thrusters R/L"] & D5["5..6: VentralLasers R/L"]
        D1 --> D7["7: ManipShoulderR -> 8: ElbowR -> 9: PincerWristR"]
        D1 --> D10["10: ManipShoulderL -> 11: ElbowL -> 12: PincerWristL"]
    end

    subgraph Chaos["mon_axiom — Aracno-Chaos Polimórfico (24 Ossos • Marcha 2+2)"]
        C0["0: RootGround"] --> C1["1: CephalothoraxCarapace (+swayY)"]
        C1 --> C2["2: QuadOpticVisor"]
        C1 --> C3["3: GaussPodR -> 4: MuzzleR"] & C5["5: GaussPodL -> 6: MuzzleL"]
        C1 --> C7["7..10: LegFR (Coxa->Femur->Knee->Tarsus, Par A φ)"]
        C1 --> C11["11..14: LegRR (Coxa->Femur->Knee->Tarsus, Par B φ+π)"]
        C1 --> C15["15..18: LegFL (Coxa->Femur->Knee->Tarsus, Par B φ+π)"]
        C1 --> C19["19..22: LegRL (Coxa->Femur->Knee->Tarsus, Par A φ)"]
        C1 --> C23["23: VentralCore"]
    end

    subgraph Goliath["mac_axiom — Aniquilador Hexa-Goliath (26 Ossos • Trípode 3+3)"]
        G0["0: RootGround"] --> G1["1: HexPelvicRing"]
        G1 --> G2["2..19: 6x Legs (Hip->ShinPiston->PadFoot: Trípode A [R0,L1,R2] vs B [L0,R1,L2])"]
        G1 --> G20["20: TurretRingYaw (360° Independente)"]
        G20 --> G21["21: TurretHousing"]
        G21 --> G22["22..23: CapacitorBlocks R/L"] & G24["24..25: TwinRailgunBarrels R/L"]
    end

    subgraph Manta["air_axiom — Bombardeiro Manta Cálculo-Zero (11 Ossos)"]
        A0["0: RootAir"] --> A1["1: StealthDiamondFuselage (+liftZ)"]
        A1 --> A2["2: VVisorNose"] & A3["3..4: SweptWings R/L (+bankRoll)"]
        A1 --> A5["5..6: Wingtips R/L"] & A7["7..8: DorsalIntakes R/L"] & A9["9..10: IonPlumes R/L"]
    end
```

*(Nota: `mnt_axiom` isolado utiliza `AxiomRigArchetype.magLevSteed` de `11` ossos correspondentes ao subgrafo `0..9 + 26` do Corcel Mag-Lev acima.)*

---

### 2.3. Hierarquias Articuladas das Estruturas, Cristal e Relíquia (`ult_axiom`, `wep_axiom`, `bas_axiom`, `rea_axiom`, `str_crystal_axiom`)

```mermaid
flowchart TD
    subgraph Reliquia["ult_axiom — Artefato Kronos-Null (6 Ossos)"]
        U0["0: RootPedestal -> 1: SingularityCoreSphere"]
        U1 --> U2["2: GimbalRingOuter (+dpGimbalTiltA)"]
        U2 --> U3["3: GimbalRingMiddle (+dpGimbalTiltB)"]
        U3 --> U4["4: GimbalRingInner (+dpGimbalTiltC)"]
        U1 --> U5["5: HorizonRayEmitter"]
    end

    subgraph Estruturas["Infraestrutura Tesselada (wep / bas / rea / str_crystal)"]
        W0["wep_axiom (7 Ossos): OctagonalBunker -> CyanMoat -> TessellatedWell -> TurretYaw360 -> TwinGaussBarrels"]
        F0["bas_axiom (8 Ossos): SteppedBastion -> 3x ReactorSpheres (L/R/Front) -> 2x HazardRamps -> HoloPedestal -> Tesseract4D"]
        R0["rea_axiom (9 Ossos): XRunwayPad -> SphereL (c/ Dish) & SphereR -> 3x VoltaicArcNodes (+dpVoltaicArcJitter)"]
        X0["str_crystal_axiom (11 Ossos): 4x LowerStabilizerLegsX -> CentralSocket -> 4x UpperCollectorProngs -> Tesseract4D"]
    end
```

---

## 3. Biomecânica Robótica e Leis Físicas da Movimentação Procedural

1. **Marcha Bípede Pesada sem Deslizamento Plantar (`hero_axiom` Solo):**
   - Cada perna obedece a uma partição assimétrica de ciclo: **`55%` de fase de apoio firme no solo (`footLiftZ == 0`)** com varredura linear retrógrada e **`45%` de fase de balanço aéreo** com elevação em arco de Hermite $C^2$ (`dpHeroFootLiftZ`), acompanhada por oscilação dupla da pelve (`2φ`), contrarrotação torácica (`dpHeroThoraxCounterYaw`) em oposição aos quadris, pêndulo oposto dos braços e respiração térmica das `4` aletas do manto.
2. **Suspensão Mag-Lev & Absorção Articular (`hero_axiom` Montado & `mnt_axiom`):**
   - A sustentação eletromagnética combina dois harmônicos (`sin(φ) + 0.25 sin(2φ)`) em `dpMagLevHoverZ`, inclinação de arfagem (`pitchTilt`) proporcional ao estado de propulsão e compressão inversa nos joelhos do cavaleiro sobre os estribos, mantendo o centro de massa estabilizado.
3. **Empunhadura Dupla & Recuo Amortecido (`hero_axiom` Supremo Ω):**
   - O osso `24: KronosDrumBreech` propaga o recuo amortecido `dpSupremoRecoilX` para os `4` trilhos (`26`) e para o anel de vórtice (`27`), enquanto `RearGripHandR (10)` e `ForegripHandL (13)` acompanham solidariamente a culatra e o guarda-mão sem desconexão anatômica em nenhum dos `32` ângulos `yawQ`.
4. **Marcha Tetrápode Diagonal `2+2` (`mon_axiom` — Aracno-Chaos):**
   - **Par Diagonal A (`Frente-Direita + Trás-Esquerda`, fase $\phi$)** alterna em oposição exata de $\pi\text{ rad}$ (`+32` passos na LUT de `64` entradas) com o **Par Diagonal B (`Frente-Esquerda + Trás-Direita`, fase $\phi + \pi$)**. A carapaça inclina lateralmente (`swayY`) sobre a diagonal plantada.
5. **Marcha Hexápode em Trípode Alternado `3+3` (`mac_axiom` — Hexa-Goliath):**
   - **Trípode A (`R0, L1, R2`, fase $\phi$)** e **Trípode B (`L0, R1, L2`, fase $\phi + \pi$)** alternam ciclos `55%` solo / `45%` pistão elevado. Em **100% dos instantes $t \in [0, 2\pi)$**, pelo menos **3 sapatas hidráulicas permanecem cravadas em `Z = 0`**, formando um polígono estático de sustentação sob a torreta Railgun `360°` (`turretYaw` desacoplado do chassi!).
6. **Suavização Exponencial pelo Menor Arco no Cliente (`ExoFrontFlameGame`):**
   - Entre ticks discretos de `20Hz` (`50ms`), `ExoFrontFlameGame` mantém três vetores planos pré-alocados (`_visualYawEntityId`, `_visualYaw`, `_visualTurretYaw`) indexados em **`O(1)`** pelo slot ECS `i` e aplica `AxiomSkeletalRig.smoothAngleShortestArc(current, target, alpha)`:
     $$\Delta\theta = \operatorname{atan2}(\sin(\theta_{\text{alvo}} - \theta_{\text{atual}}), \cos(\theta_{\text{alvo}} - \theta_{\text{atual}})) \in [-\pi, +\pi]$$
     eliminando saltos angulares na fronteira $\pm\pi$ e entregando rotação sedosa a `60–144 FPS`.

---

## 4. Prova Formal de Subestrutura Ótima, Complexidade `O(1)` e Isolamento Determinístico

### Teorema 1 (Subestrutura Ótima do `Forward Kinematics Tree-DP`)
Seja $T = (V, E)$ a árvore esquelética enraizada em $v_0$ com $|V| = B \le 28$ ordenada topologicamente ($\text{parent}(v_i) = v_p \implies p < i$). A transformação afim acumulada no espaço do modelo $M(v_i)$ satisfaz a recorrência:
$$M(v_0) = L(v_0), \qquad M(v_i) = M(\text{parent}(v_i)) \oplus R_z(\psi_{\text{parent}(v_i)}) \cdot \Delta\mathbf{p}_i(\phi)$$
Como $p < i$, quando a iteração atinge o índice $i$, o subproblema ótimo $M(v_p)$ já está memoizado em `out.jx[p], out.jy[p], out.jz[p], out.jyaw[p]`. Logo, `solvePoseDP` computa a solução exata de todos os ossos sem recomputação de ancestrais.

### Teorema 2 (Complexidade Temporal `O(1)` e Espacial `O(1)` Zero-GC)
- **Tabulação Nível 1:** Cada leitura `table[idx & 63]` executa 1 operação bitwise + 1 acesso indexado em `Float64List` $\implies \Theta(1)$.
- **Tree-DP Nível 2:** Para qualquer unidade de `axiomMachine`, $B \le 28$ é uma constante estrita independente do número de entidades $E$ no mapa. O laço executa exatamente $B$ passos aritméticos sobre `AxiomPoseBuffer.shared` pré-alocado $\implies T_{\text{pose}} \le c \cdot 28 = O(1)$, com **alocação dinâmica de memória igual a `0 bytes/frame`**.
- **Cache Volumétrico no Combate Massivo:** `quantizedAnimSlot` mapeia a fase em `16` estados discretos (`animQ = 0..15`) empacotados na chave inteira de `Iso3D.packModelKey`, atingindo **`O(1)` no melhor caso** por reuso direto de `ui.Picture` pré-gravada!

### Teorema 3 (Invariante de Determinismo Lockstep `Fix32` / `b1f361fa`)
1. `axiom_skeletal_kinematics.dart` importa exclusivamente `dart:math` e `dart:typed_data`, sem qualquer referência a `DeterministicRng` ou aos arrays mutáveis de `SimulationWorld`.
2. Em `ExoFrontFlameGame`, `_visualYaw` e `_visualTurretYaw` apenas **leem** `world.facingXRaw[i]`, `world.facingYRaw[i]` e `world.targetEntityIds[i]` após `stepTick()`, jamais escrevendo de volta no ECS.
3. Portanto, `SimulationWorld.stateHashHex` e `catalog.checksumHex` (`b1f361fa`) permanecem **bit-a-bit idênticos** entre Android ARM64, iOS, Desktop e WebAssembly independentemente da taxa de quadros (`30`, `60`, `120` ou `144 FPS`).
