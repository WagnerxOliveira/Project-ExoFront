# 🦴 Engenharia de Esqueleto 2.5D/3D, Movimentação Procedural e Programação Dinâmica `O(1)` — Nyx-Phage & Enxame Phage-Omega (`v5.0.0+25`)

> **Módulos de Referência:**
> - [`lib/src/game/render3d/phage_omega_skeleton_rig.dart`](../lib/src/game/render3d/phage_omega_skeleton_rig.dart)
> - [`lib/src/game/render3d/iso_volumetric_primitives.dart`](../lib/src/game/render3d/iso_volumetric_primitives.dart)
> - [`lib/src/game/render3d/units_3d_models.dart`](../lib/src/game/render3d/units_3d_models.dart)
> - [`lib/src/game/render3d/structures_3d_models.dart`](../lib/src/game/render3d/structures_3d_models.dart)

Este documento detalha a arquitetura de **Rigging Esquelético Topológico (`Rig3D`)**, a biomecânica procedural `360°` de cada entidade da facção **Enxame Consciente Phage-Omega (`FactionId.phageVirus`)** e a demonstração formal de **Programação Dinâmica (`O(1)` em tabelas periódicas e cache de espaço de poses + `O(B)` bottom-up sem recursão)** que sustenta `60–144 FPS` Zero-GC em Android ARM64, iOS e WebAssembly sem tocar nos invariantes determinísticos `Fix32` (`Q16.16`) de `packages/exofront_core`.

---

## 1. Hierarquia Óssea Topológica (`Bone Trees` em `Mermaid`)

Todo esqueleto em `PhageOmegaSkeletonRig` é codificado em vetores planos `Int32List` / `Float64List` sob o **Invariante Topológico Estrito**:

$$\text{parentIndex}[0] = -1 \quad \land \quad \forall b \in \{1, \dots, B - 1\}:\; 0 \le \text{parentIndex}[b] < b$$

### 1.1 Esqueleto de `37` Ossos de Nyx-Phage (`nyxSovereignRig` — `Solo`, `Montado` e `Supremo`)

```mermaid
graph TD
    B0["0: Pelvis (Root)"] --> B1["1: Spine"]
    B1 --> B2["2: Thorax (DNA Chamber)"]
    B2 --> B3["3: NeckCollar"]
    B3 --> B4["4: Head (Diamond V-Visor)"]
    B4 --> B5["5: OmegaHalo (Ω Supremo)"]

    B0 --> B6["6: HipL"] --> B7["7: KneeL"] --> B8["8: BootL"]
    B0 --> B9["9: HipR"] --> B10["10: KneeR"] --> B11["11: BootR"]

    B2 --> B12["12: ShoulderL"] --> B13["13: ElbowL"] --> B14["14: HandL"]
    B2 --> B15["15: ShoulderR"] --> B16["16: ElbowR"] --> B17["17: HandR"]

    B2 --> T0["18..21: Tentacle UL (4 Bones)"]
    B1 --> T1["22..25: Tentacle LL (4 Bones)"]
    B2 --> T2["26..29: Tentacle UR (4 Bones)"]
    B1 --> T3["30..33: Tentacle LR (4 Bones)"]

    B17 --> S34["34: ScytheButt"] --> S35["35: ScytheHub"] --> S36["36: ScytheApex"]
```

- **Compartilhamento de Subproblemas DP:** `Pelvis (0)` alimenta simultaneamente `Spine (1)`, `HipL (6)` e `HipR (9)`; `Spine (1)` alimenta `Thorax (2)` e os 2 tentáculos inferiores (`22`, `30`); `Thorax (2)` alimenta o pescoço/elmo (`3..5`), ambos os braços (`12`, `15`) e os 2 tentáculos superiores (`18`, `26`). Nenhum ancestral é recalculado.

### 1.2 Esqueletos Especializados do Arsenal Phage-Omega

```mermaid
graph LR
    subgraph mnt_virus ["Serpente Quântica Helicoide (11 Ossos)"]
        S0["0: SaddleCoil1"] --> S1["1: NeckCoil0"] --> S2["2: ViperSkull"] --> S3["3: LowerJawFang"]
        S1 --> S4["4: PectoralFinL"]
        S1 --> S5["5: PectoralFinR"]
        S0 --> S6["6..9: DoubleHelixCoils 2..5"] --> S10["10: CyberStinger"]
    end

    subgraph bld_virus ["Vetor Replicante Cápside-Alfa (24 Ossos)"]
        P0["0: BasalPlate"] --> P1["1: ContractileSheath"] --> P2["2: CervicalCollar"] --> P3["3: IcosahedralCapsid (DNA)"]
        P0 --> P4["4: SyringeBarrel"] --> P5["5: SyringeNeedle"]
        P0 --> P6["6..23: 6 Arachnid Legs × 3 Joints (Coxa -> HighKnee -> Tip)"]
    end
```

```mermaid
graph LR
    subgraph mon_virus ["Aberração Polimórfica Phage-X (20 Ossos)"]
        M0["0: PelvisHub"] --> M1["1: HunchedThorax"] --> M2["2: XenoSkull + OralTendrils"]
        M0 --> M3["3..5: DigitigradeLegL"]
        M0 --> M6["6..8: DigitigradeLegR"]
        M1 --> M9["9..11: MantisScytheArmL"]
        M1 --> M12["12..14: MantisScytheArmR"]
        M1 --> M15["15..17: 3 Bioluminescent Dorsal Sacs"]
        M1 --> M18["18..19: 6 Whipping Dorsal Tentacles"]
    end

    subgraph mac_wep ["Separacão Chassi yaw vs Torreta turretYaw"]
        K0["0: HullRoot (yaw)"] --> K1["1..2: Tracks L/R"]
        K0 --> K3["3..4: Translucent Vats L/R"]
        K0 --> K5["5: TurretHub (turretYaw)"] --> K6["6..9: TwinCheeks & RecoilCannons"]
    end
```

---

## 2. Biomecânica Procedural e Ordenação `Painter's Algorithm` em `360°`

| Entidade | Cinemática de Repouso, Marcha, Voo e Ataque | Regra Estrita de Profundidade `360°` (Zero *Z-Popping*) |
| :--- | :--- | :--- |
| **`hero_virus` (Solo)** | Passada bípede *contrapposto* (`swingLift`, `strideForward`, `kneeFlex`) com oscilação pélvica de dupla frequência (`pelvisBob`), torção escapular oposta (`torsoCounterTwist`), pulso de energia nas mãos e propagação de onda viajante em `S` nos 4 tentáculos dorsais (`whipWave[0..3]`). | Perna distante (`farSide`) $\to$ Perna próxima (`nearSide`) $\to$ Tentáculos com `depthWy < 0` $\to$ Braço distante $\to$ Torso/DNA $\to$ Tentáculos com `depthWy >= 0` $\to$ Elmo/Visor `V` $\to$ Braço próximo. |
| **`hero_virus` (Montado)** | Coxas e grevas flexionadas sobre o nó cervical `SaddleCoil1` da Serpente em voo (`flyingHeroBaseAltitude = 13.0`), cercadas pelo vórtice orbital ciano-turquesa e partículas rotativas. | Arco traseiro do vórtice $\to$ Serpente (sem cabeça quando `sin(yaw) >= 0`) $\to$ Pernas da Soberana $\to$ Cabeça da Serpente (se `sin(yaw) >= 0`) $\to$ Torso/Tentáculos/Elmo da Soberana $\to$ Partículas frontais. |
| **`hero_virus` (Supremo)** | Empunhadura diagonal de duas mãos (`HandL` na seção frontal-inferior, `HandR` na seção traseira-superior da haste helicoidal), tentáculos expandidos (`1.08×`) e Halo Holográfico `Ω` com serifas horizontais e ponteiros cardeais. | Se `sin(yaw) >= 0` (frente): Halo `Ω` desenha **atrás** do torso/elmo e a Foice desenha **à frente** do peito. Se `sin(yaw) < 0` (costas): a Foice desenha **antes** do torso e o Halo `Ω` desenha **à frente** da nuca! |
| **`mnt_virus`** | Dupla-hélice aberta de `6` bobinas (`helixSin`, `helixCos`) sem núcleo opaco obstruindo os pares de bases `|||`, barbatanas dorsais/peitorais ondulantes (`finFlutter`) e chicote caudal (`whipWave[3]`). | Se `sin(yaw) >= 0`: Ferrão caudal $\to$ Bobinas `5..0` (fita mais distante antes da fita mais próxima por `(lyA * cos(yaw))`) $\to$ Cabeça de víbora. Invertido exatamente para `sin(yaw) < 0`. |
| **`bld_virus`** | Marcha hexápode em **trípode alternado** (`{0, 2, 4}` em fase $\theta$, `{1, 3, 5}` em $\theta + \pi$) com joelhos altos magenta (`tripodLift`, `tripodReach`), curso assimétrico do êmbolo da seringa ventral (`plungerStroke`) e rotação da dupla-hélice interna da cápside. | Ordenação exata `sortScratchByDepthAsc(6)` por `sin(la)`: pernas com `wy < 0` $\to$ seringa (se `s < 0`) $\to$ prato basal + bainha contrátil + cápside translúcida $\to$ seringa (se `s >= 0`) $\to$ pernas com `wy >= 0`. |
| **`mon_virus`** | Passada predadora digitígrada de junta reversa (`digitigradeStride`, `digitigradeHockLift`), golpe alternado das foices serrilhadas (`scytheSlash`), respiração sistólica/diastólica das 3 bolsas dorsais (`sacPulse`) e 6 tentáculos dorsais (`whipWave`). | Tentáculos `wy < 0` $\to$ Perna/Foice `farSide` $\to$ Bolsas `wy < 0` $\to$ Crânio (se `s < 0`) $\to$ Tórax nervurado $\to$ Crânio (se `s >= 0`) $\to$ Bolsas `wy >= 0` $\to$ Tentáculos `wy >= 0` $\to$ Perna/Foice `nearSide`. |
| **`mac_virus`** | Suspensão harmônica das esteiras (`trackSuspension`), convecção contínua de bolhas magenta-ciano nas 2 cubas verticais (`vatBubbleRise`) e recuo hidráulico alternado dos 2 canhões paralelos (`recoilKick`) em `turretYaw` independente. | Esteira/saia `farTrackSign` $\to$ Chassi $\to$ Esteira/saia `nearTrackSign` (com 4 rodas) $\to$ Ordem longitudinal `s >= -0.15` entre Cubas traseiras (`farVat -> nearVat`) e Torreta (`farCheek -> Domo -> nearCheek`). |
| **`air_virus`** | Altitude `airUnitBaseAltitude` (`18.0`) + oscilação senoidal, pós-combustores gêmeos pulsantes e dispersão turbulenta de névoa nanoviral `Nuvem-Negra` na popa. | Se `s >= 0`: Trilha `Nuvem-Negra` + Pós-combustores $\to$ Asa delta/estabilizador `farSide` $\to$ Fuselagem/Cabine $\to$ Asa delta/estabilizador `nearSide`. Invertido quando `s < 0`. |
| **`ult_virus`** | Levitação harmônica + rotação da dupla-hélice aberta de `8` segmentos com anéis de contenção perpendiculares e faiscamento na lâmina crescente. | Anel orbital externo $\to$ Lâmina crescente (se `s < 0`) $\to$ Crista bifurcada + Anéis perpendiculares + Haste dupla-hélice $\to$ Lâmina crescente (se `s >= 0`). |
| **`bas_virus`, `rea_virus`, `str_crystal_virus`, `wep_virus`** | `bas_virus`: raízes ondulantes (`whipWave`) + rotação geodésica; `rea_virus`: 4 plumas ascendentes (`vatBubbleRise`); `str_crystal_virus`: levitação do cristal bicolor entre 4 garras; `wep_virus`: recuo radial sequencial das 6 ampolas-seringas (`recoilKick`) em `turretYaw` `360°`. | Todas as sub-partes periféricas (6 patas/câmaras de `bas_virus`, 4 garras de `str_crystal_virus`, torres/muros Norte$\to$Sul de `rea_virus` e 6 seringas de `wep_virus`) são ordenadas `back-to-front` por coordenada de tela `Y`. |

---

## 3. Demonstração Formal de Complexidade Algorítmica & Programação Dinâmica

### 3.1 Pré-Computação Tabular Periódica & Ondas Viajantes DP (`O(1)` Consulta, Zero-GC)
Seja $N = 256$ a discretização do círculo unitário $[0, 2\pi)$. Na inicialização estática de `PhageOmegaSkeletonRig`:
1. Cada uma das **16 curvas harmônicas e biomecânicas** é tabulada uma única vez em `Float64List(256)` (`2 KB` por tabela, contígua em cache L1).
2. A propagação da onda chicoteante multi-segmento `whipWave` ($4 \times 256$ floats) é construída **bottom-up por Programação Dinâmica** reutilizando a fatia defasada do segmento pai:

$$W[0, q] = \sin\!\left(\frac{2\pi q}{256}\right), \qquad W[s, q] = 1.14 \cdot W\!\left[s - 1,\; (q - \Delta q) \bmod 256\right] + 0.22 \sin\!\left(\frac{4\pi q}{256} - 0.92 s\right)$$

3. Em tempo de renderização, `sampleLut(lut, radians)` e `sampleWhipWave(seg, radians)` executam indexação bit-a-bit `(fl.toInt() & 255)` e `(i0 + 1) & 255` com interpolação linear:
   - **Complexidade de Tempo:** **`O(1)` estrito** ($\approx 6$ instruções aritméticas/bit-a-bit, zero chamadas `math.sin`/`math.cos` nos laços internos).
   - **Continuidade Periódica Exata:** Como `256` divide exatamente o período $2\pi$ sob máscara `& 255`, vale $f(0) = f(2\pi) = f(2k\pi)$ para todo $k \in \mathbb{Z}$, eliminando qualquer salto visual em rotações ou ciclos longos.
   - **Complexidade de Memória por Frame:** **`O(1)` / Zero-GC** (`0` bytes alocados no heap).

### 3.2 Forward Kinematics em Árvore Topológica via Programação Dinâmica Bottom-Up (`O(B)`)
Em uma implementação ingênua sem memoização, projetar cada extremidade foliar de uma árvore óssea de profundidade $D$ recomputando a cadeia até a raiz custa $O(B \cdot D)$ e gera quadros de pilha recursivos.

Em `PhageOmegaSkeletonRig.solveForwardKinematicsDp`:
- Como `0 <= parentIndex[b] < b`, quando o laço iterativo visita o osso $b$, o estado global do pai $p = \text{parentIndex}[b]$ **já está resolvido e memoizado** em `modelX[p], modelY[p], modelZ[p]`:

$$\mathbf{M}[b] = \begin{cases} (0, 0, z_{\text{alt}}) + \mathbf{L}[0], & b = 0 \\ \mathbf{M}[\text{parent}[b]] + \mathbf{L}[b], & 1 \le b < B \end{cases}$$

- No mesmo passe único $b = 0 \dots B-1$, projetam-se `screenX[b]`, `screenY[b]` e `depthWy[b]`:
  - **Complexidade de Tempo:** **`O(B)` estrito** em passe único linear ($B \le 37$), sem recursão e sem recomputação de ancestrais compartilhados.
  - **Complexidade Espacial Auxiliar:** **`O(1)`** sobre buffers estáticos pré-alocados (`maxBones = 48`).

### 3.3 Memoização Multidimensional do Espaço de Poses em `ui.Picture` (`O(1)` Melhor Caso)
Mesmo sendo `O(B)` rápido, redesenhar dezenas de unidades Phage-Omega idênticas a `144 Hz` seria sub-ótimo se cada instância regravasse primitivos vetoriais. Por isso, o espaço contínuo de poses é quantizado e empacotado em um inteiro *unboxed* de **52 bits** (`Iso3D.packModelKey` / `PhageOmegaSkeletonRig.packPoseCacheKey`, 100% exato em VM 64-bit e WebAssembly/JS `< 2^53`):

| Campo na Chave de 52 Bits | Bits | Cardinalidade | Papel no Espaço de Poses |
| :--- | :---: | :---: | :--- |
| `specCode` | `10` | `1..1023` | Identificador internado `O(1)` da entidade (`hero_virus`, `mon_virus`, etc.) |
| `radiusPx` | `9` | `4..511` | Raio em pixels na escala corrente da câmera |
| `yawQ` | `5` | `32` ângulos | Orientação do chassi/corpo em `360°` ($\Delta\theta = 11.25^\circ$) |
| `turretQ` | `5` | `32` ângulos | Orientação independente da torreta (`mac_virus`, `wep_virus`) |
| `animQ` | `4` | `16` fases | Fase cinemática quantizada do ciclo esquelético DP |
| `flags` | `5` | `32` estados | `isMoving`, `heroMounted`, `heroHasUltimate`, `abilityReady`, `shadow` |
| `shieldQ` + `dmgQ` + `slotPhase` + `paletteCode` | `14` | — | Estado de escudo, avaria estrutural, defasagem e paleta |

- **Melhor Caso (Cache Hit em `_modelPictureCache`):** **`O(1)` estrito** — `drawCachedHit3D` executa `canvas.translate` + `1` chamada nativa `canvas.drawPicture(pic)`, pulando 100% do cálculo FK e da tesselação de `Path`!
- **Pior Caso (Cache Miss):** **`O(B + P)`** onde $B$ é o número de ossos e $P$ o número constante de primitivos daquela unidade, gravado uma vez em `ui.PictureRecorder` dentro de `_modelRecordBounds` (`±512px`) e reaproveitado nos frames subsequentes.
- **Ordenação Global de Cena (`ExoFrontFlameGame` & `SovereignLiveBackdrop`):** **`O(V)`** via *256-Bucket Y-Partition + Ciura-Shell Intra-Bucket Sort* Zero-GC sobre as $V$ entidades visíveis no viewport.

### 3.4 Isolamento Total do Determinismo `Fix32` (`packages/exofront_core`)
- `PhageOmegaSkeletonRig` reside exclusivamente na camada cliente visual (`lib/src/game/render3d/`).
- Nenhuma variável visual (`visualTime`, `animQ`, `screenX`, `_modelPictureCache`) cruza para `packages/exofront_core`.
- O núcleo de simulação ECS permanece 100% em aritmética inteira determinística `Fix32` (`Q16.16`), preservando bit a bit `stateHashHex` e `catalog.checksumHex == 'b1f361fa'` entre Android ARM64, iOS e WebAssembly.

---

## 🔗 Documentos Relacionados
- [Enciclopédia Oficial: Nyx-Phage & Enxame Consciente Phage-Omega (`NYX_PHAGE_CHARACTER_AND_TROOPS.md`)](./NYX_PHAGE_CHARACTER_AND_TROOPS.md)
- [Arquitetura Geral de Software, ECS & Flow Fields (`ARCHITECTURE.md`)](./ARCHITECTURE.md)
- [Catálogo Técnico 3D — 83 Entidades (`GAME_OBJECTS_CATALOG.md`)](./GAME_OBJECTS_CATALOG.md)
