# 🦴 Tratado de Esqueleto 3D, Cinemática em Programação Dinâmica & Complexidade `O(1)` — Zha'Kael & Conclave Astral de Veyr (`astralAlien`)

> **Especificação de Engenharia Sênior — Rigging Hierárquico, `Tree-DP`, `2-Bone Analytic IK`, `HdIsometricAtlasRenderer` & Zero-GC (`v5.0.0+25`)**  
> **Módulo Fonte:** [`lib/src/game/render3d/astral_skeletal_kinematics_dp.dart`](../lib/src/game/render3d/astral_skeletal_kinematics_dp.dart)  
> **Consumidores Diretos:** [`units_3d_models.dart`](../lib/src/game/render3d/units_3d_models.dart) • [`structures_3d_models.dart`](../lib/src/game/render3d/structures_3d_models.dart) • [`model_3d_preview_widget.dart`](../lib/src/ui/widgets/model_3d_preview_widget.dart)  
> **Invariante Determinístico Preservado:** `packages/exofront_core` (`Fix32` Q16.16 • `stateHashHex` • `b1f361fa`) **100% intocado**

**Navegação rápida:** [Portal Principal (`README.md`)](../README.md) • [Dossiê Oficial de Zha'Kael (`ZHA_KAEL_CONCLAVE_VEYR.md`)](./ZHA_KAEL_CONCLAVE_VEYR.md) • [Arquitetura 3D & ECS (`ARCHITECTURE.md`)](./ARCHITECTURE.md) • [Bíblia da Terra 3021 (`EARTH_3021_LORE.md`)](./EARTH_3021_LORE.md)

---

## 1. Visão Geral da Arquitetura de Rigging & Programação Dinâmica

Para atingir fidelidade anatômica e arquitetônica absoluta à folha conceitual oficial (`REFERENCIAS/personagens_e_tropas/Zha_Kael_personagem/Zha_Kael_personagem_e_tropas.jpg`) mantendo `60–144 FPS` sustentados em batalhas com `170+` entidades simultâneas em celulares ARM64 e WebAssembly, o subsistema [`AstralSkeletalKinematicsDp`](../lib/src/game/render3d/astral_skeletal_kinematics_dp.dart) substitui cálculos trigonométricos redundantes em árvore por **Programação Dinâmica Bottom-Up sobre Árvores (`Tree-DP`) combinada com Tabulação Periódica Contígua (`N = 64` fases em `Float64List`)**.

```mermaid
flowchart LR
    subgraph Startup["Inicializacao Unica do Isolado (Tempo O(P * B_total), Zero-GC em Runtime)"]
        DAG["12 Arquetipos Osseos DAG\n(parentIndex < boneIndex)\n128 Ossos Totais"]
        IK["Solver Analitico 2-Bone IK\n(Lei dos Cossenos + Gram-Schmidt)\nbld_alien (3 bracos) & mac_alien (3 pernas)"]
        DP["Tabulacao Bottom-Up Tree-DP\nT_world[p][b] = T_world[p][parent(b)] (+) T_local(b, p)\nFloat64List Contigua (393.216 bytes)"]
        DAG --> DP
        IK --> DP
    end

    subgraph Runtime["Loop de Renderizacao 60-144 FPS (0 bytes Alocados no Heap)"]
        Key["Iso3D.packModelKey (52 bits)\nyawQ(32) + turretQ(32) + animQ(16)"]
        Hit{"Hit em\n_modelPictureCache?"}
        Fast["Replay O(1) Puro\ncanvas.drawPicture(pic)"]
        Query["Consulta Indexada O(1) Estrita\njointAtPhaseQ(arch, phaseQ, bone, field)"]
        Hermite["Interpolacao Cubica Periodica C1\nsampleContinuousJoint (Catmull-Rom O(1))"]
        Sort["Ordenacao 360 Painter (Y + Z)\n256-Bucket + Ciura-Shell O(V)"]

        Key --> Hit
        Hit -->|"Sim (Melhor Caso O(1))"| Fast
        Hit -->|"Miss Inicial"| Query
        Query --> Sort
        Hermite -.->|"Vitrine / Consultas Sub-Fase"| Sort
    end

    DP --> Query
    DP --> Hermite
```

---

## 2. Topologia Completa dos Esqueletos (`Bone Hierarchy`) — 12 Arquétipos (`128` Ossos)

Todo arquétipo $a \in \{0 \dots 11\}$ define uma ordenação topológica estrita `rigSpecs[a]` na qual a raiz ocupa o índice `0` (`parentIndex = -1`) e todo osso filho $b > 0$ satisfaz invariavelmente **`0 <= parentIndex < b`**.

### 2.1. `hierarchSolo` & `hierarchMounted` — Zha'Kael (`hero_alien` • Solo, Montado e Supremo • `24` Ossos cada)

```mermaid
graph TD
    B0["0: PelvisRoot / ThroneSeatRoot"] --> B1["1: SpineThorax (Nucleo Estrela de Neutrons)"]
    B0 --> B16["16: HipLeft"]
    B0 --> B20["20: HipRight"]
    B1 --> B2["2: CraniumHead"]
    B2 --> B3["3: StellarHalo (3 Aneis + Ponteiros 11h, 12h, 1h)"]
    B1 --> B4["4: MantleLeft (Cloth-Lag)"]
    B1 --> B5["5: MantleRight (Cloth-Lag)"]
    B1 --> B6["6: PauldronLeft (Crescente Mag-Float)"]
    B1 --> B7["7: PauldronRight (Crescente Mag-Float)"]
    B1 --> B8["8: ShoulderLeft"]
    B8 --> B9["9: ElbowLeft"]
    B9 --> B10["10: HandLeft (4 Garras)"]
    B1 --> B11["11: ShoulderRight"]
    B11 --> B12["12: ElbowRight"]
    B12 --> B13["13: HandRight (4 Garras)"]
    B13 --> B14["14: ScepterCollar (Anel Nodal)"]
    B14 --> B15["15: ScepterCrown (Estrela de Veyr + 3 Giroscopios)"]
    B16 --> B17["17: KneeLeft"]
    B17 --> B18["18: ReverseHockLeft (Canela Reversa)"]
    B18 --> B19["19: TarsusClawsLeft (3 Garras)"]
    B20 --> B21["21: KneeRight"]
    B21 --> B22["22: ReverseHockRight (Canela Reversa)"]
    B22 --> B23["23: TarsusClawsRight (3 Garras)"]
```

| Índice | Osso (`name`) | Pai | Offset Repouso Solo `(dx, dy, dz)` | Offset Repouso Montado `(dx, dy, dz)` | Dinâmica Harmônica / Defasagem $\Delta\phi$ |
| :-: | :--- | :-: | :---: | :---: | :--- |
| `0` | `PelvisRoot` / `ThroneSeatRoot` | `-1` | `(0.00, 0.00, 0.48)` | `(-0.06, 0.00, 0.46)` | Levitação psíquica $\pm 0.085r$ (`Solo`) / comunhão $\pm 0.04r$ (`Montado`) |
| `1` | `SpineThorax` | `0` | `(0.02, 0.00, 0.56)` | `(0.04, 0.00, 0.52)` | Arfagem respiratória $\pm 0.055\text{ rad}$ + torção sutil de yaw |
| `2` | `CraniumHead` | `1` | `(0.06, 0.00, 0.34)` | `(0.06, 0.00, 0.32)` | Contra-estabilização cervical $-0.4 \cdot \text{pitch}_{\text{spine}}$ |
| `3` | `StellarHalo` | `2` | `(-0.06, 0.00, 0.48)` | `(-0.06, 0.00, 0.46)` | Oscilação harmônica $2\phi$ em $Z$ + precessão suave de roll |
| `4..5` | `MantleLeft` / `MantleRight` | `1` | `(-0.24, ∓0.34, -0.10)` | `(-0.20, ∓0.32, -0.08)` | *Secondary cloth-lag* $\sin(2\phi - 0.85\text{ rad})$ |
| `6..7` | `PauldronLeft` / `PauldronRight` | `1` | `(-0.04, ∓0.86, 0.24)` | `(-0.04, ∓0.82, 0.22)` | Levitação magnética assíncrona ($\Delta\phi_L = -0.5$, $\Delta\phi_R = +0.7$) |
| `8..10` | `ShoulderL -> ElbowL -> HandL` | `1->8->9` | `(0.02,-0.58,0.12)` -> `(0.14,-0.20,-0.26)` -> `(0.24,-0.08,-0.24)` | Apoiado sobre braço esquerdo do Trono Neural | Canalização psíquica em antifase ($\Delta\phi = \pi$) |
| `11..13` | `ShoulderR -> ElbowR -> HandR` | `1->11->12` | `(0.02,0.58,0.12)` -> `(0.16,0.18,-0.24)` -> `(0.24,0.06,-0.18)` | Apoiado sobre braço direito do Trono Neural | Empunhadura estabilizada do Cetro de Quasar |
| `14..15` | `ScepterCollar -> ScepterCrown` | `13->14` | `(0.44,-0.06,0.32)` -> `(0.54,-0.08,0.42)` | `(0.44,-0.06,0.32)` -> `(0.54,-0.08,0.40)` | Precessão tri-axial $\phi, -2\phi, 3\phi$ + oclusão `wy` em `360°` |
| `16..19` | `HipL -> KneeL -> HockL -> FootL` | `0->16->17->18` | `(-0.02,-0.26,-0.04)` -> `(0.16,-0.04,-0.18)` -> `(-0.20,-0.02,-0.16)` -> `(0.12,0,-0.22)` | Postura sentada acoplada ao dorso da *Arraia* | Cadeia digitígrada reversa (`0 rad`) |
| `20..23` | `HipR -> KneeR -> HockR -> FootR` | `0->20->21->22` | Simétrico em $+Y$ (`+0.26`) | Simétrico em $+Y$ (`+0.24`) | Cadeia digitígrada reversa em antifase ($\Delta\phi = \pi$) |

---

### 2.2. Esqueletos das Tropas, Artefato e Estruturas (`weaverAcolyte` a `voidPrismPillar`)

| Arquétipo (`Entidade`) | Nº Ossos | Cadeia Topológica `Parent -> Child` | Modelo Matemático na Tabela DP |
| :--- | :-: | :--- | :--- |
| **`weaverAcolyte`** (`bld_alien`) | `11` | `0:CoreSphere` -> `1:WeaveFocus`, `2->3->4` (Braço Esq.), `5->6->7` (Braço Ventral), `8->9->10` (Braço Dir.) | **`2-Bone Analytic IK`** exato ($L_1 = 0.58r, L_2 = 0.56r$) com defasagem $2\pi/3$ entre as 3 pinças em crescente |
| **`celestialManta`** (`mnt_alien`) | `12` | `0:CarapaceSpine` -> `1:CephalicHead`, `2->3->4` (Asa Esq.), `5->6->7` (Asa Dir.), `8->9->10->11` (Cauda Chicote) | Onda viajante alar $\sin(2\phi - k \cdot 0.68)$ + acumulação serial de tangente nos 4 nós da cauda ($\Delta\phi = 0.72$) |
| **`voidLeviathan`** (`mon_alien`) | `10` | `0:HeadSeg0 -> 1:Seg1 -> 2:Seg2 -> 3:Seg3 -> 4:Seg4 -> 5:Seg5 -> 6:Seg6TailBase` -> `{7:Center, 8:Left, 9:Right}` | Onda serpentina viajante de **7 segmentos** ($\Delta\phi = 0.78$/seg) + cauda trifurcada + batimento metacronal ventral |
| **`archonTripod`** (`mac_alien`) | `11` | `0:GravityWellCore` -> `1->2->3` (Perna `0°`), `4->5->6` (Perna `120°`), `7->8->9` (Perna `240°`), `10:CrescentDomeTurret` | Marcha tri-pedal `120°` resolvida por **`2-Bone Analytic IK`** ($L_{\text{femur}} = 0.62r, L_{\text{tibia}} = 1.08r$) + torreta `360°` independente |
| **`aurigaCruiser`** (`air_alien`) | `7` | `0:CruiserHullRoot` -> `{1..2:ScytheMandibles, 3..4:WarpNacelles, 5:CommandSpine, 6:SternIonSphere}` | Rolagem dinâmica suave (*banking* $\pm 0.14\text{ rad}$), compensação de arfagem e pulsação iônica |
| **`quasarScepter`** (`ult_alien`) | `7` | `0:SingularityCore` -> `{1:Pommel, 2:NodeRing, 3:Cradle}`, `0 -> 4:GyroOuter -> 5:GyroMid -> 6:GyroInner` | Precessão giroscópica hierárquica aninhada de 3 anéis ortogonais em torno da singularidade |
| **`zenithPinnacle`** (`bas_alien`) | `5` | `0:TerraceRoot` -> `1:PortalVortex`, `0 -> 2:CollarRing -> 3:UpperGimbalA -> 4:UpperGimbalB` | Vórtice espiral $\phi$ + 3 anéis dimensionais inclinados acumulados no pináculo |
| **`plasmaRingMatrix`** (`rea_alien`) | `7` | `0:DecagonalVaultRoot` -> `1..6:PlasmaColumn0..5` | Onda harmônica rotativa $\sin(2\phi - k\pi/3)$ nas 6 colunas verticais de plasma violeta-ciano |
| **`quasarCrystalSocket`** (`str_crystal_alien`) | `5` | `0:TripodClampSocket` -> `1:QuasarOctahedron` -> `2..4:SatelliteShard0..2` | Levitação do cristal central + órbitas 3D defasadas em $120^\circ$ dos 3 fragmentos satélites |
| **`voidPrismPillar`** (`wep_alien`) | `5` | `0:SteppedObelisk` -> `1:RevolvingCradle` -> `{2:VoidPrism, 3:ConeLeft, 4:ConeRight}` | Levitação harmônica do Prisma-Vazio + recuo simétrico das pontas emissoras cônicas opostas |

---

## 3. Equações de Movimentação, `Tree-DP` e Cinemática Inversa Analítica

### 3.1. Recorrência Fundamental da Programação Dinâmica em Árvore (`Tree-DP`)
Para cada arquétipo $a$ e cada fase discreta $p \in \{0, 1, \dots, 63\}$ ($\phi_p = \frac{2\pi p}{64}$), os ossos são percorridos em ordem estritamente crescente $b = 0, 1, \dots, B_a - 1$. Como $\pi(b) = \text{parent}(b) < b$, o estado mundial do pai $T_{\text{world}}[p][\pi(b)]$ **já está memoizado** na tabela plana `Float64List` quando o filho $b$ é avaliado:

$$\mathbf{p}_{\text{world}}[p][b] = \mathbf{p}_{\text{world}}[p][\pi(b)] + R_z(\psi_{\pi}) \, R_y(\theta_{\pi}) \, R_x(\varphi_{\pi}) \, \Delta\mathbf{x}_{\text{local}}(b, \phi_p)$$

$$\boldsymbol{\Omega}_{\text{world}}[p][b] = \boldsymbol{\Omega}_{\text{world}}[p][\pi(b)] + \Delta\boldsymbol{\Omega}_{\text{local}}(b, \phi_p)$$

onde $(\varphi_\pi, \theta_\pi, \psi_\pi) = (\text{rx}, \text{ry}, \text{rz})$ são os ângulos acumulados de *roll*, *pitch* e *yaw* do osso pai. Subproblemas compartilhados (como o movimento do `SpineThorax` propagado simultaneamente para a cabeça, halo triplo, manto bipartido, ombreiras em crescente, dois braços e Cetro Supremo; ou cada segmento do *Leviatã* propagando deslocamento e tangente aos segmentos posteriores e à cauda trifurcada) são calculados **uma única vez por fase**.

### 3.2. Solver Analítico de Cinemática Inversa de 2 Ossos (`solveTwoBoneIk3D`)
Para os 3 braços tecelões de `bld_alien` e as 3 pernas biomecânicas de `mac_alien`, dados a junta raiz $\mathbf{S}$ (ombro/quadril já memoizado na tabela DP), o alvo $\mathbf{T}(\phi_p)$, os comprimentos ósseos $L_1, L_2$ e o vetor polar $\mathbf{p}$ do plano de flexão:

1. **Clamping de Alcance Euclidiano Invariante:**
   $$d = \text{clamp}\!\left(\|\mathbf{T} - \mathbf{S}\|_2,\; |L_1 - L_2| + 10^{-4},\; L_1 + L_2 - 10^{-4}\right), \quad \hat{\mathbf{u}} = \frac{\mathbf{T} - \mathbf{S}}{\|\mathbf{T} - \mathbf{S}\|_2}$$
2. **Ortogonalização de Gram-Schmidt do Plano de Flexão:**
   $$\mathbf{v}_\perp = \mathbf{p} - (\mathbf{p} \cdot \hat{\mathbf{u}})\hat{\mathbf{u}}, \quad \hat{\mathbf{v}} = \frac{\mathbf{v}_\perp}{\|\mathbf{v}_\perp\|_2}$$
3. **Solução Fechada pela Lei dos Cossenos (`O(1)`):**
   $$\cos\alpha = \text{clamp}\!\left(\frac{L_1^2 + d^2 - L_2^2}{2 L_1 d},\; -1,\; 1\right), \quad \sin\alpha = \sqrt{1 - \cos^2\alpha}$$
   $$\mathbf{M}_{\text{joelho/cotovelo}} = \mathbf{S} + (L_1 \cos\alpha)\hat{\mathbf{u}} + (L_1 \sin\alpha)\hat{\mathbf{v}}$$

Isso garante geometricamente $\|\mathbf{M} - \mathbf{S}\|_2 = L_1$ e $\|\mathbf{E} - \mathbf{M}\|_2 = L_2$ com erro numérico na casa de $10^{-15}$ (`IEEE-754 binary64`), eliminando qualquer deformação elástica (*bone stretching*) durante a marcha.

### 3.3. Interpolação Contínua Periódica $C^1$ (`Catmull-Rom Hermite`) & Cache `Iso3D.packModelKey`
- **No Campo de Batalha (`O(1)` Cache Hit):** `Units3DModels` e `Structures3DModels` quantizam `yawQ` (`0..31`), `turretQ` (`0..31`) e `animQ` (`0..15`) dentro da chave inteira *unboxed* de `52` bits `Iso3D.packModelKey`. Em *cache hit*, `Iso3D.drawCachedHit3D` executa apenas `canvas.translate` + `canvas.drawPicture(pic)` sem tocar sequer nos vértices; em *cache miss* inicial, `jointAtPhaseQ` lê diretamente a fase correspondente em `O(1)` para gravar a `ui.Picture`.
- **No Modo Contínuo Sub-Fase (`sampleContinuousJoint` a `60–144 FPS`):** Para qualquer fase real $\theta \in \mathbb{R}$, calcula-se $u = \text{frac}(\theta / 2\pi) \cdot 64$, $p_1 = \lfloor u \rfloor \ \& \ 63$, $t = u - \lfloor u \rfloor$, e os vizinhos cíclicos $p_0 = (p_1 - 1) \ \& \ 63$, $p_2 = (p_1 + 1) \ \& \ 63$, $p_3 = (p_1 + 2) \ \& \ 63$, avaliando o polinômio cúbico de Catmull-Rom:
  $$f(t) = \left(-\tfrac{1}{2}t^3 + t^2 - \tfrac{1}{2}t\right)y_{p_0} + \left(\tfrac{3}{2}t^3 - \tfrac{5}{2}t^2 + 1\right)y_{p_1} + \left(-\tfrac{3}{2}t^3 + 2t^2 + \tfrac{1}{2}t\right)y_{p_2} + \left(\tfrac{1}{2}t^3 - \tfrac{1}{2}t^2\right)y_{p_3}$$
  garantindo continuidade de posição ($C^0$) e velocidade tangencial ($C^1$) inclusive na costura periódica $63 \to 0$.

---

## 4. Prova Formal de Complexidade de Tempo, Espaço, Zero-GC e Determinismo

### Teorema 1 — Complexidade de Tempo no Melhor Caso `O(1)` e Caso Geral `O(V)`
1. **Acesso Cinemático por Junta (`O(1)` Estrito):** Dada uma tupla `(arch, phaseQ, boneIndex, field)`, o endereço físico em `_dpTable` é resolvido pela expressão aritmética fechada:
   $$\text{idx} = \text{base}[a] + (\text{phaseQ} \ \& \ 63) \cdot \text{stride}[a] + 6 \cdot b + f$$
   envolvendo apenas somas inteiras, uma máscara bit-a-bit `& 63` e `1` leitura em array contíguo `Float64List` -> **$\Theta(1)$ no melhor, médio e pior caso**.
2. **Renderização de Entidade no Melhor Caso (`O(1)`):** Quando `packedKey` está presente em `_modelPictureCache`, `Iso3D.drawCachedHit3D` despacha a *display list* nativa pré-gravada em `1` lookup de hash inteira + `1` chamada `drawPicture` -> **Melhor Caso `O(1)`**.
3. **Caso Geral no Viewport (`O(V)` Linear Estrito):** Mesmo em *cache miss* de rotação, o número de ossos por arquétipo é limitado superiormente por constante finita ($B_a \le 24$), logo a gravação de um modelo custa $O(B_a) = O(1)$. Com *frustum culling* ativo e ordenação de profundidade *Painter's Algorithm* em `256` *buckets* $Y$ + passe local Ciura-Shell, o custo total de frame sobre $V$ entidades visíveis é estritamente **$O(V)$**, sem nenhum laço quadrático $O(E^2)$.

### Teorema 2 — Complexidade de Espaço Fixa e Invariante Zero-GC (`0 bytes/frame`)
- Total de ossos tabulados nos `12` arquétipos:
  $$B_{\text{total}} = 24 + 24 + 11 + 12 + 10 + 11 + 7 + 7 + 5 + 7 + 5 + 5 = 128\text{ ossos}$$
- Tamanho exato da tabela contígua `_dpTable`:
  $$128\text{ ossos} \times 64\text{ fases} \times 6\text{ doubles} \times 8\text{ bytes} = 393.216\text{ bytes} \approx 384\text{ KiB}$$
- Todos os buffers auxiliares (`_archBaseOffset`, `_archPhaseStride`, `_archBoneCount`, `_ikScratch`, `Iso3D.scratchPath`, `Iso3D.fillPaint`) são estáticos e pré-alocados uma única vez. Tanto `jointAtPhaseQ` (retorno `double` *unboxed*) quanto `sampleContinuousJoint` (escrita *in-place* em `Float64List out6`) alocam **`0 bytes` no heap por frame**, eliminando pausas de *Garbage Collection* em `60–144 FPS`.

### Teorema 3 — Preservação Bit-a-Bit do Núcleo Determinístico (`Fix32` Q16.16)
- `packages/exofront_core` não importa nem referencia `render3d` ou `dart:ui`.
- Todas as posições lógicas (`posXRaw`, `posYRaw`), colisões, alcances, tempos de recarga, *Tempestade Astral de Áuriga* e *Véu Dimensional* continuam executando exclusivamente em inteiros determinísticos `Fix32` (`Q16.16`) a `20 Hz`, mantendo `stateHashHex` e `catalog.checksumHex = b1f361fa` **100% bit-idênticos** entre Android ARM64, iOS e WebAssembly.

---

## 🔗 Documentos Relacionados
- [Portal Principal (`README.md`)](../README.md)
- [Dossiê Oficial de Zha'Kael & Conclave Astral de Veyr (`ZHA_KAEL_CONCLAVE_VEYR.md`)](./ZHA_KAEL_CONCLAVE_VEYR.md)
- [Arquitetura Geral, ECS & `render3d` (`ARCHITECTURE.md`)](./ARCHITECTURE.md)
- [Catálogo Técnico 3D — 83 Entidades (`GAME_OBJECTS_CATALOG.md`)](./GAME_OBJECTS_CATALOG.md)
