# 🌌 Dossiê Oficial Soberano — Zha'Kael & Conclave Astral de Veyr (`astralAlien`)

> **Documento Canônico de Personagem, Lore, Galeria Isolada, Atlas HD `2.5D` & Engenharia Tática (`v5.0.0+25`)**  
> **Facção:** `FactionId.astralAlien` • **Conclave Astral de Veyr**  
> **Classe Soberana:** *Soberano Dimensional (Alienígena — Civilização Extraterrestre de Áuriga)*  
> **Lema Oficial:** *"As Estrelas Reivindicam Este Berço Quântico."*  
> **Grito de Guerra (`pt-BR`):** *"As estrelas reclamam este mundo — marchemos pelo cosmos!"* (`voicePitch: 0.86` • `voiceRate: 0.96`)  
> **Paleta Canônica:** Violeta Quasar (`#A855F7`) • Ciano de Dobra (`#22D3EE`) • Magenta Estelar (`#D946EF`) • Índigo Abissal (`#312E81`)  
> **Catálogo Determinístico:** `v4.4.0` • Checksum FNV-1a `#b1f361fa` (`83` Entidades)

**Navegação rápida:** [Portal Principal (`README.md`)](../README.md) • [Tratado de Esqueleto 3D & Programação Dinâmica (`ZHA_KAEL_SKELETAL_KINEMATICS_AND_DP.md`)](./ZHA_KAEL_SKELETAL_KINEMATICS_AND_DP.md) • [Bíblia da Terra 3021 (`EARTH_3021_LORE.md`)](./EARTH_3021_LORE.md) • [Dossiê do Vale (`SINGULARITY_VALLEY_NEXUS.md`)](./SINGULARITY_VALLEY_NEXUS.md) • [Catálogo 3D (`GAME_OBJECTS_CATALOG.md`)](./GAME_OBJECTS_CATALOG.md)

![Prancha HD In-Engine v5.0.0 — Zha'Kael & Conclave Astral de Veyr](./assets/sovereigns_hd/plate_alien.png)

---

## 📜 1. Crônica Completa de Zha'Kael & O Colapso de Áuriga

Há quatrocentos anos terrestres (`~2621`), nos confins luminosos da constelação de **Áuriga**, a civilização milenar de **Veyr** atingiu o ápice da engenharia gravitacional — e pagou o preço supremo da ousadia cósmica. Quando o núcleo estelar que banhava seu planeta-capital entrou em colapso hipercrítico e se comprimiu numa **estrela de nêutrons** de densidade incomensurável, os oceanos violetas e os pináculos de cristal de Veyr foram rasgados pela maré relativística em questão de horas.

**Zha'Kael**, último *Hierarca Estelar* e *Tecelão-Mor de Pináculos*, recusou-se a abandonar seu povo à aniquilação. Selando um fragmento estabilizado da própria estrela de nêutrons recém-nascida no centro de sua couraça cerimonial, Zha'Kael converteu os templos orbitais do Conclave em gigantescas **Arcas de Dobra**, colocando bilhões de cidadãos estelares em estase quântica. Durante quatro séculos de silêncio abissal pelo Braço de Órion, a frota exilada vagou sem encontrar um único mundo cuja crosta suportasse a tensão termoquântica necessária para abrir uma ponte dimensional permanente.

Tudo mudou em **3019**. Os sensores noosféricos das Arcas captaram, a anos-luz de distância, o fulgor inconfundível do planeta **Terra**: sob suas florestas bioluminescentes e bacias hiper-cristalinas pulsavam as **Veias de Tecnologia (*TerraVeins*)**, entrelaçando as três correntes primordiais — **azul-ciano**, **verde-esmeralda** e **amarelo-solar**. Pela primeira vez em quatrocentos anos, Zha'Kael contemplou uma malha supercondutora planetária viva capaz de sustentar a **Ancoragem de Nova Veyr**.

### 1.1. Filosofia e Estratégia da Ancoragem de Nova Veyr
Ao contrário das hordas virais ou dos compiladores frios de silício, **Zha'Kael não deseja destruir a majestade da Terra de 3021, mas transmutá-la**:
- Ao cravar **Cristais Astrais de Quasar (`str_crystal_alien`)** nos **13 Santuários de Nódulo (`res_terravein_node`)** do *[Vale da Singularidade Viva (`terra_3021_nexus`)](./SINGULARITY_VALLEY_NEXUS.md)* — especialmente sobre o **13º Alvéolo Central `Cor-Nexus` em `(32, 21)`** —, o Conclave sintoniza a frequência das *TerraVeins* à assinatura harmônica de Áuriga.
- Cada Pináculo erguido projeta o **Véu Dimensional**, envolvendo tropas, bestas do vácuo e cruzadores estelares em escudos defletores de regeneração contínua enquanto prepara a abertura do **Grande Portal de Áuriga** para despertar bilhões de exilados em estase e proclamar a Terra como o **Novo Trono Cósmico de Veyr**.

> *"Quatro séculos carregamos um sol morto no peito e bilhões de sonhos congelados no vácuo. As estrelas reclamam este mundo — marchemos pelo cosmos!"*  
> — **Zha'Kael, Hierarca Estelar de Veyr**

---

## 👑 2. Galeria e Anatomia dos 3 Estados Morfológicos de Zha'Kael (`hero_alien`)

No motor determinístico `exofront_core` e no pipeline volumétrico `render3d` ([`units_3d_models.dart`](../lib/src/game/render3d/units_3d_models.dart) + [`astral_skeletal_kinematics_dp.dart`](../lib/src/game/render3d/astral_skeletal_kinematics_dp.dart)), **Zha'Kael** evolui em tempo real através de **3 estados morfológicos tridimensionais** conforme sua facção conquista Cristais de Energia no mapa:

| 1. Estado Solo (`0+💎`) | 2. Estado Montado (`1+💎`) | 3. Estado Supremo (`3+💎`) |
| :---: | :---: | :---: |
| ![Zha'Kael Estado Solo](../REFERENCIAS/personagens_e_tropas/Zha_Kael_personagem/isolados/01_zhakael_estado_solo.png) | ![Zha'Kael Estado Montado](../REFERENCIAS/personagens_e_tropas/Zha_Kael_personagem/isolados/02_zhakael_estado_montado.png) | ![Zha'Kael Estado Supremo](../REFERENCIAS/personagens_e_tropas/Zha_Kael_personagem/isolados/03_zhakael_estado_supremo.png) |
| **Levitação Psíquica sobre Anel Rúnico** | **Trono Neural sobre *Arraia Nebulosa-X*** | **Empunhando *Cetro "Estrela de Veyr"*** |

### 2.1. Anatomia 3D e Progressão Real de Atributos em Partida

| Atributo / Mecânica | 1. Estado Solo (`hero_alien` Base) | 2. Estado Montado (`+ mnt_alien` em `1+💎`) | 3. Estado Supremo Montado (`+ ult_alien` em `3+💎`) |
| :--- | :--- | :--- | :--- |
| **Condição de Ativação** | Início da partida / Recriação (`0+💎`) | Zha'Kael invoca `mnt_alien` (`155` Mana, `1+💎`) | Zha'Kael forja `ult_alien` (`380` Mana, `3+💎`) |
| **HP Máximo (`maxHp`)** | `920` | `920` | **`1.370`** (`+450 HP` permanentes) |
| **Escudo Dimensional (`maxShield`)** | `640` | **`860`** (`+220 Escudo` de comunhão neural) | **`1.210`** (`+570 Escudo` acumulado; `990` se solo) |
| **Blindagem (`armor`) & EHP Bruto** | `2` • **`1.560 EHP`** | `2` • **`1.780 EHP`** | `2` • **`2.580 EHP`** (`2.360 EHP` se solo) |
| **Domínio de Locomoção** | Terrestre (Levitação Psíquica Baixa) | **Voo Livre Aéreo (`isFlying: true`, `Z = 13.0`)** | **Voo Livre Aéreo (`isFlying: true`, `Z = 13.0`)** |
| **Velocidade de Movimento** | `3.650` (`3.65 cél./s`) | **`5.292`** (`5.292 cél./s` • **`+45%`**) | **`5.292`** (`5.292 cél./s` • **`+45%`**) |
| **Dano por Disparo (`attackDamage`)** | `48` (`prj_std_alien`) | `48` (`prj_std_alien`) | **`134`** (`prj_ult_alien` — Feixes Duplos Quasar) |
| **Cadência (`attackCooldownTicks`)** | `13` ticks (`0.65s`) • **`73.85 DPS`** | `13` ticks (`0.65s`) • **`73.85 DPS`** | **`12` ticks (`0.60s`)** • **`223.33 DPS`** |
| **Alcance de Ataque** | `7.100` (**`7.10 cél.`**) | `7.100` (**`7.10 cél.`**) | **`9.600`** (**`9.60 cél.`**) |
| **Raio de Impacto (`splashRadius`)** | `900` (**`0.90 cél.`**) | `900` (**`0.90 cél.`**) | **`2.550`** (**`2.55 cél.`**) |
| **Alcance de Visão (`sightRange`)** | `9.200` (**`9.20 cél.`**) | `9.200` (**`9.20 cél.`**) | **`10.000`** (**`10.00 cél.`**) |
| **Efeito Extra na Invocação/Forja** | Constrói estruturas e lidera tropas | Acopla Zha'Kael ao Trono Neural **e** materializa uma *Arraia Nebulosa-X* autônoma | Substitui o ataque básico por `ult_alien` e ativa **Sobrecarga Estelar** na habilidade ativa |

#### Detalhes Anatômicos Esculpidos em `render3d`:
1. **Estado Solo (`01_zhakael_estado_solo.png`):** Levitação psíquica cadenciada sobre anel rúnico dimensional; pernas digitígradas articuladas em 4 segmentos (`Coxa -> Joelho -> Canela Reversa -> Tarso com 3 Garras`) em cromo-índigo; manto cerimonial bipartido obsidiana-violeta com faixas frontais (*stole*), tabardo pontiagudo de debrum ciano luminoso (`#22D3EE`) e atraso de fase fluido (*secondary cloth lag*); peitoral escultural com **Núcleo de Estrela de Nêutrons** branco-magenta-violeta radiante; **Ombreiras em Crescente Flutuantes** com oscilação magnética independente; braços articulados com manoplas ciano e mãos de 4 garras; crânio alongado índigo-lavanda com cristas laterais, olhos ciano e **Halo Estelar Triplo** concêntrico coroado pelos **3 ponteiros radiais superiores (`11h`, `12h`, `1h`)**.
2. **Estado Montado (`02_zhakael_estado_montado.png`):** Zha'Kael sentado em postura imperial sobre o **Trono Neural Dorsal** (encosto alto curvo em obsidiana-cromo e dois apoios laterais prateados com condutos neurais ciano) acoplado ao dorso da *Arraia Celeste Nebulosa-X* em altitude `Iso3D.flyingHeroBaseAltitude = 13.0`, projetando sombra terrestre deslocada em `Z = 0` via `renderAirborneGroundShadow3D`.
3. **Estado Supremo (`03_zhakael_estado_supremo.png`):** Zha'Kael (a pé ou montado) empunhando diagonalmente o monumental **Cetro de Quasar "Estrela de Veyr"** — ponteira cônica inferior, haste longa cromo-violeta, anel nodal mediano inclinado, berço em crescente, **3 anéis giroscópicos rotativos aninhados** cercando a singularidade estelar fulgurante e ponteira focalizadora no ápice — com oclusão *Painter's Algorithm* exata atrás e à frente do torso em todos os `32` ângulos `yawQ`.

### 2.2. Ficha Técnica Base de `hero_alien` (*Zha'Kael*)
| Parâmetro (`game_objects.json`) | Valor Canônico | Interpretação em Jogo (`20 Hz`) |
| :--- | :--- | :--- |
| **ID / Categoria** | `hero_alien` / `commander` | Soberano Construtor e Comandante de Campo |
| **HP / Escudo / Blindagem** | `920` / `640` / `2` | **`1.560 EHP`** base (maior escudo nativo entre todos os 6 Soberanos) |
| **Dano / Cooldown / DPS** | `48` / `13` ticks (`0.65s`) | **`73.85 DPS`** em área curta (`0.90 cél.`) |
| **Alcance / Splash / Visão** | `7.10 cél.` / `0.90 cél.` / `9.20 cél.` | Controle de zona de médio-longo alcance |
| **Velocidade / Raio de Colisão** | `3.65 cél./s` / `0.72 cél.` | `3650 milliCells/s` • `720 milliCells` |
| **Custo de Mana / Cristais / Sup.** | `300` Mana / `0💎` / `2` Sup. | Tempo de invocação/recriação: `80` ticks (`4.0s`) |
| **Constrói (`buildsIds`)** | `str_crystal_alien`, `bas_alien`, `rea_alien`, `wep_alien` | Pluga Cristais e ergue toda a infraestrutura dimensional |
| **Materializa (`producesIds`)** | `mnt_alien`, `mon_alien`, `mac_alien`, `air_alien`, `ult_alien` | Invoca tropas de elite, montaria e forja a Arma Suprema |
| **Regras de Negócio** | `RN-001`, `RN-003`, `RN-008`, `RN-010` | Determinismo Lockstep `Fix32` integral |

---

## ⚡ 3. Poderes Soberanos Detalhados (Fórmulas Exatas de `simulation_world.dart`)

### 3.1. Habilidade Ativa — **Tempestade Astral de Áuriga** (`alien_quasar_tempest`)
Ao erguer o olhar para Áuriga, Zha'Kael rasga o tecido orbital sobre um raio de **`5.5 células` (`5500 milliCells`)**, projetando a Mandala do Grande Portal de Áuriga no solo, o Domo 3D do Véu Dimensional e uma chuva de `6` colunas de quasar.

Seja $C = \min(\text{Cristais Astrais Plugados}, 4) \in \{0, 1, 2, 3, 4\}$ o bônus escalonado de *Ancoragem* (limitado a `4` Cristais para paridade competitiva *Zero Pay-to-Win*) e $U \in \{0, 1\}$ o indicador de posse do **Cetro de Quasar "Estrela de Veyr"** (`heroUltimateEquipped != 0`):

$$\text{Recarga} = 260\text{ ticks} = 13.0\text{ segundos}$$

$$\text{Escudo Restaurado (Aliados Concluídos)} = 240 + 25 \cdot C + 50 \cdot U$$

$$\text{HP Restaurado (Aliados Concluídos)} = 80 + 12 \cdot C + 25 \cdot U$$

$$\text{Dano Astral (Inimigos no Raio)} = 148 + 12 \cdot C + 36 \cdot U$$

$$\Delta\text{Cooldown Inimigo (Compressão Gravitacional)} = +18 + 3 \cdot C\text{ ticks}\quad (\text{inimigos com }\texttt{underConstruction == 0})$$

#### Tabela de Escalonamento por Cristais e Sobrecarga Suprema:
| Estado de Ressonância | $C$ | $U$ | Cura de Escudo Aliado | Cura de HP Aliado | Dano em Área (`5.5 cél.`) | Compressão Gravitacional (Atraso de Tiro Inimigo) |
| :--- | :-: | :-: | :---: | :---: | :---: | :---: |
| **0 Cristais (Pulso Inicial)** | `0` | `0` | `+240` | `+80` | `148` | `+18` ticks (`+0.90s`) |
| **1 Cristal Plugado** | `1` | `0` | `+265` | `+92` | `160` | `+21` ticks (`+1.05s`) |
| **2 Cristais Plugados** | `2` | `0` | `+290` | `+104` | `172` | `+24` ticks (`+1.20s`) |
| **3 Cristais (Sem Cetro)** | `3` | `0` | `+315` | `+116` | `184` | `+27` ticks (`+1.35s`) |
| **3 Cristais + Estrela de Veyr** | `3` | `1` | **`+365`** | **`+141`** | **`220`** | **`+27` ticks (`+1.35s`)** |
| **4+ Cristais + Estrela de Veyr (Teto)** | `4` | `1` | **`+390`** | **`+153`** | **`232`** | **`+30` ticks (`+1.50s`)** |

---

### 3.2. Passiva Soberana — **Véu Dimensional & Ancoragem de Nova Veyr**
Aplicada deterministicamente a cada ciclo de economia (`4 Hz`) e pulso passivo (`1 Hz` / a cada `20` ticks) em [`simulation_world.dart`](../packages/exofront_core/lib/src/ecs/simulation_world.dart):

1. **Ancoragem Econômica de Nova Veyr (`+1 Mana/s` por Cristal):** Enquanto Zha'Kael estiver vivo (`heroAlive == true`) e houver $K > 0$ Cristais Astrais concluídos, a facção recebe **`+K Mana/s`** adicionais (`15 Mana/s` efetivos por `str_crystal_alien` em vez de `14 Mana/s`).
2. **Malha Defletora Global (`2.33x` Regeneração Basal):** Toda unidade e estrutura concluída do Conclave com `maxShield > 0` regenera **`+7 Escudo/s`** em qualquer ponto do mapa (contra `+3 Escudo/s` basais das demais facções).
3. **Aura de Ressonância Astral (`6.5 cél.` -> `11 Escudo/s`):** Qualquer aliado concluído posicionado a até **`6.5 células` (`6500 milliCells`)** de **Zha'Kael (`hero_alien`)** ou de qualquer **Cristal Astral de Quasar (`str_crystal_alien`)** concluído recebe **`+4 Escudo/s`** extras, atingindo **`11 Escudo/s`** contínuos sem custo de Mana!

---

## 🛸 4. Catálogo Individual Completo — Tropas, Estruturas, Artefato e Projéteis

---

### 4.1. `bld_alien` • Tecelão Astral Acólito-9

<div align="center">
  <img src="../REFERENCIAS/personagens_e_tropas/Zha_Kael_personagem/isolados/04_bld_alien_tecelao_astral_acolito_9.png" alt="bld_alien — Tecelão Astral Acólito-9" width="320" />
</div>

- **História e Origem no Conclave de Veyr:** Sondas arquitetônicas semi-sencientes salvas dos estaleiros orbitais de Áuriga. Cada *Acólito-9* abriga um cristal lógico refrator atrás de sua grande lente óptica ciano, protegido por dois escudos curvos verticais em crescente `( o )`.
- **Papel Tático, Mecânicas e Sinergias:** Construtor especializado de alta mobilidade (`3.80 cél./s`) com **3 braços mecânicos multi-articulados** resolvidos por Cinemática Inversa Analítica de 2 Ossos (`2-Bone IK`) que tecem cristais, novas bases, reatores e pilares defensivos, além de **materializar diretamente em campo** *Leviatãs*, *Trípodes* e *Cruzadores* para reforço avançado junto aos Santuários!

| Atributo (`bld_alien`) | Valor Canônico | Detalhamento |
| :--- | :--- | :--- |
| **Categoria / Tier** | `harvester` • Requer **`1+💎`** | Custo: **`100` Mana** • Suprimento: **`1`** |
| **HP / Escudo / Blindagem / EHP** | `420` / `120` / `1` / **`540 EHP`** | Regenera `7–11 Escudo/s` pelo *Véu Dimensional* |
| **Dano / Cooldown / DPS** | `14` / `18` ticks (`0.90s`) / **`15.56 DPS`** | Projétil: `prj_std_alien` (Splash: `0`) |
| **Alcance / Visão / Velocidade** | `3.50 cél.` / `6.80 cél.` / **`3.80 cél./s`** | Colisão: `0.48 cél.` • Cap. Coleta: `20` |
| **Tempo de Construção** | `36` ticks (**`1.80s`**) | Criado por `bas_alien` e `rea_alien` |
| **Constrói / Produz** | Constrói: `str_crystal_alien`, `bas_alien`, `rea_alien`, `wep_alien` | Produz: `mon_alien`, `mac_alien`, `air_alien` (`RN-002`, `RN-004`) |

---

### 4.2. `mnt_alien` • Arraia Celeste Nebulosa-X

<div align="center">
  <img src="../REFERENCIAS/personagens_e_tropas/Zha_Kael_personagem/isolados/05_mnt_alien_arraia_celeste_nebulosa_x.png" alt="mnt_alien — Arraia Celeste Nebulosa-X" width="420" />
</div>

- **História e Origem no Conclave de Veyr:** Criaturas bio-astrais nativas das camadas superiores de gás ionizado de Áuriga. Suas asas em arco manta carregam poeira nebular estelar e nervuras bioluminescentes ciano capazes de surfar gradientes gravitacionais sem esforço.
- **Papel Tático, Mecânicas e Sinergias:** Montaria aérea suprema (`isFlying: true`, **`5.90 cél./s`** — a unidade mais veloz do Conclave!). Quando invocada por Zha'Kael (`1+💎`), **acopla instantaneamente o Hierarca ao Trono Neural Dorsal** (`+220 Escudo`, voo livre e `+45%` de velocidade ao Soberano) **e** gera simultaneamente uma *Arraia Nebulosa-X* autônoma para caçar construtores, flanquear artilharias e cruzar as bacias hiper-cristalinas do Vale.

| Atributo (`mnt_alien`) | Valor Canônico | Detalhamento |
| :--- | :--- | :--- |
| **Categoria / Tier** | `mount` (`isFlying: true`) • Requer **`1+💎`** | Custo: **`155` Mana** • Suprimento: **`2`** |
| **HP / Escudo / Blindagem / EHP** | `510` / `350` / `2` / **`860 EHP`** | Escudo espesso de recarga rápida (`7–11/s`) |
| **Dano / Cooldown / DPS** | `35` / `12` ticks (`0.60s`) / **`58.33 DPS`** | Projétil: `prj_std_alien` (Splash: `0`) |
| **Alcance / Visão / Velocidade** | `5.20 cél.` / `8.80 cél.` / **`5.90 cél./s`** | Colisão: `0.58 cél.` • Altitude `Z = 14.0` |
| **Tempo de Construção** | `48` ticks (**`2.40s`**) | Invocada exclusivamente por `hero_alien` (`RN-006`) |

---

### 4.3. `mon_alien` • Leviatã do Vácuo Estelar

<div align="center">
  <img src="../REFERENCIAS/personagens_e_tropas/Zha_Kael_personagem/isolados/06_mon_alien_leviata_do_vacuo_estelar.png" alt="mon_alien — Leviatã do Vácuo Estelar" width="420" />
</div>

- **História e Origem no Conclave de Veyr:** Predadores artrópodes-serpentinos domesticados nos cinturões de asteroides congelados ao redor das Arcas de Dobra. Suas sete placas dorsais quitino-cristalinas refratam radiação cósmica em espinhos ciano incandescentes.
- **Papel Tático, Mecânicas e Sinergias:** Tropa de linha de frente e escaramuça territorial em `1+💎` (`790 EHP` por apenas `145` Mana!). Combina alcance superior aos monstros rivais (`5.80 cél.`) com escudo regenerativo (`310`), permitindo trocas positivas repetidas(*hit-and-regen*) próximo aos Cristais Astrais (`11 Escudo/s`).

| Atributo (`mon_alien`) | Valor Canônico | Detalhamento |
| :--- | :--- | :--- |
| **Categoria / Tier** | `monster` (Levitação Baixa) • Requer **`1+💎`** | Custo: **`145` Mana** • Suprimento: **`2`** |
| **HP / Escudo / Blindagem / EHP** | `480` / `310` / `2` / **`790 EHP`** | Levitação `Z = 8.0` + escudo esférico 3D |
| **Dano / Cooldown / DPS** | `37` / `14` ticks (`0.70s`) / **`52.86 DPS`** | Projétil: `prj_std_alien` (Splash: `0`) |
| **Alcance / Visão / Velocidade** | `5.80 cél.` / `7.40 cél.` / **`3.60 cél./s`** | Colisão: `0.56 cél.` |
| **Tempo de Construção** | `44` ticks (**`2.20s`**) | Criado por `hero_alien`, `bas_alien` e `bld_alien` (`RN-007`) |

---

### 4.4. `mac_alien` • Trípode Gravitacional Arconte-Veyr

<div align="center">
  <img src="../REFERENCIAS/personagens_e_tropas/Zha_Kael_personagem/isolados/07_mac_alien_tripode_gravitacional_arconte_veyr.png" alt="mac_alien — Trípode Gravitacional Arconte-Veyr" width="310" />
</div>

- **História e Origem no Conclave de Veyr:** Colosso biomecânico de cerco inspirado nos antigos guardiões imperiais de Veyr. Caminha sobre três pernas esguias articuladas em fase `120°`, sustentando uma cúpula horizontal em crescente com giro independente de **`360°` (`turretYaw`)**, Olho Óptico de Quasar e canhões gêmeos inferiores de antimatéria.
- **Papel Tático, Mecânicas e Sinergias:** Artilharia pesada de ruptura em `2+💎`. Possui o maior escudo entre todas as máquinas pesadas do jogo (`460 Escudo` + `860 HP` = **`1.320 EHP`**, `armor: 3`), longo alcance de cerco (**`8.50 cél.`**) e devastador dano em área (`82` de dano num raio de **`2.15 cél.`**), varrendo formações compactas e torres inimigas fora do alcance de retaliação.

| Atributo (`mac_alien`) | Valor Canônico | Detalhamento |
| :--- | :--- | :--- |
| **Categoria / Tier** | `machine` (Torreta `360°`) • Requer **`2+💎`** | Custo: **`240` Mana** • Suprimento: **`3`** |
| **HP / Escudo / Blindagem / EHP** | `860` / `460` / `3` / **`1.320 EHP`** | Maior escudo entre os Tanks Pesados das 6 facções |
| **Dano / Cooldown / DPS** | `82` / `22` ticks (`1.10s`) / **`74.55 DPS`** | Splash em área ampla: **`2.15 cél.`** (`2150 milliCells`) |
| **Alcance / Visão / Velocidade** | **`8.50 cél.`** / `8.60 cél.` / `2.70 cél./s` | Colisão: `0.76 cél.` • Projétil: `prj_std_alien` |
| **Tempo de Construção** | `64` ticks (**`3.20s`**) | Criado por `hero_alien`, `bas_alien`, `rea_alien` e `bld_alien` (`RN-007`, `RN-009`) |

---

### 4.5. `air_alien` • Cruzador de Dobra Áuriga-IX

<div align="center">
  <img src="../REFERENCIAS/personagens_e_tropas/Zha_Kael_personagem/isolados/08_air_alien_cruzador_de_dobra_auriga_ix.png" alt="air_alien — Cruzador de Dobra Áuriga-IX" width="440" />
</div>

- **História e Origem no Conclave de Veyr:** Belonave capital de escolta das Arcas de Dobra, esculpida em duplo crescente com mandíbulas proeiras em foice, espinha dorsal de comando elevada, naceles gêmeas de dobra e propulsor iônico esférico incandescente na popa.
- **Papel Tático, Mecânicas e Sinergias:** Supremacia aérea pesada em `2+💎` (`isFlying: true`). Alia velocidade de interceptação (`5.50 cél./s`), ampla visão aérea (`9.40 cél.`), **`1.020 EHP`** (`590 HP` + `430 Escudo` — o maior escudo aéreo do jogo!) e salvas de antimatéria em área (`60` de dano a cada `0.75s` = **`80.00 DPS`**, splash `1.25 cél.`). Em conjunto com Zha'Kael montado na *Arraia*, forma uma esquadra aérea virtualmente imortal sob a *Tempestade Astral de Áuriga*.

| Atributo (`air_alien`) | Valor Canônico | Detalhamento |
| :--- | :--- | :--- |
| **Categoria / Tier** | `aircraft` (`isFlying: true`) • Requer **`2+💎`** | Custo: **`215` Mana** • Suprimento: **`3`** |
| **HP / Escudo / Blindagem / EHP** | `590` / `430` / `2` / **`1.020 EHP`** | Altitude `Z = 18.0` + escudo defletor esférico 3D |
| **Dano / Cooldown / DPS** | `60` / `15` ticks (`0.75s`) / **`80.00 DPS`** | Splash aéreo/terrestre: **`1.25 cél.`** (`1250 milliCells`) |
| **Alcance / Visão / Velocidade** | `7.60 cél.` / **`9.40 cél.`** / **`5.50 cél./s`** | Colisão: `0.64 cél.` • Projétil: `prj_std_alien` |
| **Tempo de Construção** | `56` ticks (**`2.80s`**) | Criado por `hero_alien`, `bas_alien`, `rea_alien` e `bld_alien` (`RN-007`, `RN-009`) |

---

### 4.6. `ult_alien` • Cetro de Quasar "Estrela de Veyr"

<div align="center">
  <img src="../REFERENCIAS/personagens_e_tropas/Zha_Kael_personagem/isolados/09_ult_alien_cetro_de_quasar_estrela_de_veyr.png" alt="ult_alien — Cetro de Quasar Estrela de Veyr" width="280" />
</div>

- **História e Origem no Conclave de Veyr:** Relíquia soberana suprema do Conclave, forjada apenas quando `3+` Cristais Astrais estabilizam uma fração viva do quasar primordial de Áuriga dentro de **três anéis giroscópicos de contenção gravitacional** e pontas emissoras cônicas.
- **Papel Tático, Mecânicas e Sinergias:** Arma Suprema única da facção (`RN-010`, limite de `1` ativa/na fila por equipe). Ao concluir sua forja (`76` ticks = `3.80s`), funde-se diretamente às mãos de Zha'Kael, concedendo **`+450 HP`**, **`+350 Escudo`**, visão máxima de **`10.00 cél.`**, alcance colossal de **`9.60 cél.`**, **`223.33 DPS`** em área massiva de **`2.55 cél.`** (`prj_ult_alien`) e desbloqueando a **Sobrecarga Estelar** (`+50 Escudo`, `+25 HP`, `+36 Dano`) na *Tempestade Astral de Áuriga*!

| Atributo (`ult_alien`) | Valor Canônico | Detalhamento |
| :--- | :--- | :--- |
| **Categoria / Tier** | `ultimateWeapon` • Requer **`3+💎`** | Custo: **`380` Mana** • Suprimento: **`0`** (`1` por equipe) |
| **Bônus Vital Concedido ao Herói** | **`+450 HP`** / **`+350 Escudo`** / `armor: 2` | Eleva Zha'Kael montado a **`1.370 HP + 1.210 Escudo = 2.580 EHP`** |
| **Dano / Cooldown / DPS** | **`134`** / `12` ticks (`0.60s`) / **`223.33 DPS`** | Projétil exclusivo: `prj_ult_alien` (`18.5 cél./s`) |
| **Alcance / Splash / Visão** | **`9.60 cél.`** / **`2.55 cél.`** / **`10.00 cél.`** | Colisão autônoma/vitrine: `0.50 cél.` |
| **Tempo de Forja** | `76` ticks (**`3.80s`**) | Forjado exclusivamente por `hero_alien` (`RN-010`) |

---

### 4.7. `bas_alien` • Pináculo Dimensional Zênite-Veyr

<div align="center">
  <img src="../REFERENCIAS/personagens_e_tropas/Zha_Kael_personagem/isolados/10_bas_alien_pinaculo_dimensional_zenite_veyr.png" alt="bas_alien — Pináculo Dimensional Zênite-Veyr" width="330" />
</div>

- **História e Origem no Conclave de Veyr:** Âncora arquitetônica principal de Nova Veyr. Quatro gigantescos contrafortes curvos em crescente prateado-violeta convergem sobre um vórtice espiral intergaláctico, sustentando a agulha central envolta por três anéis dimensionais em precessão.
- **Papel Tático, Mecânicas e Sinergias:** Cidadela Soberana (`isMainBase: true`, `isResourceDropoff: true`). Gera **`+6 Mana/s`** basais, fornece **`+16` de suprimento**, possui defesa própria (`26` de dano, alcance `6.50 cél.`), produz todas as unidades de combate e construtores, e permite **recriar Zha'Kael (`hero_alien`)** caso o Soberano tombe em batalha.

| Atributo (`bas_alien`) | Valor Canônico | Detalhamento |
| :--- | :--- | :--- |
| **Categoria / Tier** | `structure` (`isMainBase: true`) • Requer **`0💎`** | Custo: **`320` Mana** • Suprimento Provido: **`+16`** |
| **HP / Escudo / Blindagem / EHP** | `1.850` / `420` / `4` / **`2.270 EHP`** | Geração basal: **`+6 Mana/s`** |
| **Dano / Cooldown / DPS** | `26` / `18` ticks (`0.90s`) / **`28.89 DPS`** | Alcance: `6.50 cél.` • Projétil: `prj_std_alien` |
| **Visão / Raio de Colisão** | `9.80 cél.` / `1.55 cél.` | Tempo de construção: `110` ticks (**`5.50s`**) |
| **Produz (`producesIds`)** | `bld_alien`, `mon_alien`, `mac_alien`, `air_alien`, `hero_alien` | Regras: `RN-002`, `RN-004` |

---

### 4.8. `rea_alien` • Matriz Anelar de Plasma-Veyr

<div align="center">
  <img src="../REFERENCIAS/personagens_e_tropas/Zha_Kael_personagem/isolados/11_rea_alien_matriz_anelar_de_plasma_veyr.png" alt="rea_alien — Matriz Anelar de Plasma-Veyr" width="330" />
</div>

- **História e Origem no Conclave de Veyr:** Usina-hangar decagonal que condensa a Mana terrestre em seis colunas cilíndricas translúcidas de plasma violeta-magenta e ciano interligadas por uma viga anelar elevada.
- **Papel Tático, Mecânicas e Sinergias:** Acelerador econômico e industrial de meio de jogo (`1+💎`). Gera **`+9 Mana/s`**, expande **`+10` de suprimento**, atua como ponto de entrega de recursos (`isResourceDropoff: true`), defende o perímetro (`20` de dano) e funciona como **estaleiro avançado** para produzir simultaneamente *Tecelões Acólito-9*, *Trípodes Arconte-Veyr* e *Cruzadores Áuriga-IX*!

| Atributo (`rea_alien`) | Valor Canônico | Detalhamento |
| :--- | :--- | :--- |
| **Categoria / Tier** | `structure` (Usina-Hangar) • Requer **`1+💎`** | Custo: **`195` Mana** • Suprimento Provido: **`+10`** |
| **HP / Escudo / Blindagem / EHP** | `1.320` / `320` / `3` / **`1.640 EHP`** | Geração contínua: **`+9 Mana/s`** |
| **Dano / Cooldown / DPS** | `20` / `20` ticks (`1.00s`) / **`20.00 DPS`** | Alcance: `6.00 cél.` • Projétil: `prj_std_alien` |
| **Visão / Raio de Colisão** | `8.80 cél.` / `1.32 cél.` | Tempo de construção: `70` ticks (**`3.50s`**) |
| **Produz (`producesIds`)** | `bld_alien`, `mac_alien`, `air_alien` | Regras: `RN-002`, `RN-004` |

---

### 4.9. `str_crystal_alien` • Cristal Astral de Quasar

<div align="center">
  <img src="../REFERENCIAS/personagens_e_tropas/Zha_Kael_personagem/isolados/12_str_crystal_alien_cristal_astral_de_quasar.png" alt="str_crystal_alien — Cristal Astral de Quasar" width="270" />
</div>

- **História e Origem no Conclave de Veyr:** Soquete trípode de ancoragem dimensional cravado diretamente sobre um Santuário das *TerraVeins* (`res_terravein_node`), mantendo em levitação magnética um octaedro de quasar cercado por fragmentos satélites em órbita.
- **Papel Tático, Mecânicas e Sinergias:** Coração econômico, tecnológico e defensivo do Conclave (`isEnergyCrystal: true`):
  1. Canaliza **`+14 Mana/s`** (`+15 Mana/s` com Zha'Kael vivo pela *Ancoragem de Nova Veyr*);
  2. Fornece **`+6` de suprimento** e eleva o Nível de Ressonância (`1+💎`, `2+💎`, `3+💎`);
  3. Emite a **Aura do Véu Dimensional (`6.5 cél.`)**, elevando a regeneração de escudos aliados próximos para **`11 Escudo/s`**;
  4. Amplifica diretamente os valores de cura, dano e *Compressão Gravitacional* da **Tempestade Astral de Áuriga** (até `4` Cristais)!

| Atributo (`str_crystal_alien`) | Valor Canônico | Detalhamento |
| :--- | :--- | :--- |
| **Categoria / Tier** | `structure` (`isEnergyCrystal: true`) • Requer **`0💎`** | Custo: **`110` Mana** • Suprimento Provido: **`+6`** |
| **HP / Escudo / Blindagem / EHP** | `820` / `260` / `2` / **`1.080 EHP`** | Fluxo de Mana: **`+14 Mana/s`** (`+15/s` c/ Zha'Kael vivo) |
| **Aura Emitida** | Raio **`6.50 cél.`** (`Véu Dimensional`) | Concede **`11 Escudo/s`** totais a aliados concluídos no raio |
| **Visão / Raio de Colisão** | `7.60 cél.` / `1.05 cél.` | Tempo de construção: `46` ticks (**`2.30s`**) (`RN-001`, `RN-002`) |

---

### 4.10. `wep_alien` • Pilar de Dobra Prisma-Vazio

<div align="center">
  <img src="../REFERENCIAS/personagens_e_tropas/Zha_Kael_personagem/isolados/13_wep_alien_pilar_de_dobra_prisma_vazio.png" alt="wep_alien — Pilar de Dobra Prisma-Vazio" width="260" />
</div>

- **História e Origem no Conclave de Veyr:** Obelisco defensivo escalonado em prata-índigo com canais condutores ciano e berço giratório `360°` (`turretYaw`), onde duas pontas cônicas opostas comprimem um Prisma-Vazio octaédrico para disparar pulsos refratores em área.
- **Papel Tático, Mecânicas e Sinergias:** Sentinela antiaérea e terrestre em `1+💎`. Posicionado ao lado de um `str_crystal_alien`, o *Pilar Prisma-Vazio* (`1.020 EHP`, `armor: 3`) regenera **`11 Escudo/s`** continuamente pela aura do Cristal, fornece **`+2` de suprimento** extra e pune enxames terrestres ou naves inimigas com **`60.00 DPS`** em área (`0.95 cél.`) a `7.80 cél.` de distância!

| Atributo (`wep_alien`) | Valor Canônico | Detalhamento |
| :--- | :--- | :--- |
| **Categoria / Tier** | `structure` (Defesa `360°`) • Requer **`1+💎`** | Custo: **`135` Mana** • Suprimento Provido: **`+2`** |
| **HP / Escudo / Blindagem / EHP** | `780` / `240` / `3` / **`1.020 EHP`** | Regenera `11 Escudo/s` quando junto a um Cristal Astral |
| **Dano / Cooldown / DPS** | `42` / `14` ticks (`0.70s`) / **`60.00 DPS`** | Alcance: **`7.80 cél.`** • Splash: **`0.95 cél.`** |
| **Visão / Raio de Colisão** | `8.50 cél.` / `0.98 cél.` | Tempo de construção: `46` ticks (**`2.30s`**) (`RN-004`) |

---

### 4.11. Municiamento Energético — Projéteis Canônicos (`prj_std_alien` & `prj_ult_alien`)

| ID | Nome Oficial | Velocidade (`milliCells/s`) | Raio de Colisão | Emissores & Assinatura Visual (`vfx_3d_models.dart`) | Regras |
| :--- | :--- | :---: | :---: | :--- | :---: |
| `prj_std_alien` | **Pulso de Antimatéria Astral** | `16.000` (**`16.0 cél./s`**) | `0.15 cél.` | Disparado por `hero_alien` (Solo/Montado), `bas_alien`, `rea_alien`, `bld_alien`, `mnt_alien`, `mon_alien`, `mac_alien`, `air_alien` e `wep_alien`. Pulso violeta-ciano com cauda de dobra (ou feixes duplos contínuos em disparos *splash*) e núcleo branco-estelar. | `RN-005` |
| `prj_ult_alien` | **Disparo Supremo Quasar "Estrela de Veyr"** | `18.500` (**`18.5 cél./s`**) | `0.30 cél.` | Disparado exclusivamente por Zha'Kael no **Estado Supremo (`ult_alien`)**. Feixes duplos contínuos de quasar (halo violeta + manto ciano/âmbar + filamento branco) com coluna zenital de colapso gravitacional cacheada em `O(1)` (`specCode: 924`). | `RN-005`, `RN-010` |

---

## 📊 5. Matriz Resumo de Balanceamento e Economia do Conclave (`astralAlien`)

| ID | Entidade | Tier | Mana | Sup. (`Custo / +Prov`) | Build (`s`) | HP | Escudo | Blind. | EHP | Alcance | DPS (`20 Hz`) |
| :--- | :--- | :-: | :-: | :-: | :-: | :-: | :-: | :-: | :-: | :-: | :-: |
| `hero_alien` | **Zha'Kael (Base -> Supremo Montado)** | `0 -> 3💎` | `300` | `2 / 0` | `4.00s` | `920 -> 1370` | `640 -> 1210` | `2` | `1560 -> 2580` | `7.1 -> 9.6` | `73.85 -> 223.33` |
| `bas_alien` | **Pináculo Dimensional Zênite-Veyr** | `0💎` | `320` | `0 / +16` | `5.50s` | `1850` | `420` | `4` | `2270` | `6.50` | `28.89` (`+6 Mana/s`) |
| `str_crystal_alien` | **Cristal Astral de Quasar** | `0💎` | `110` | `0 / +6` | `2.30s` | `820` | `260` | `2` | `1080` | — | `+14–15 Mana/s` |
| `bld_alien` | **Tecelão Astral Acólito-9** | `1+💎` | `100` | `1 / 0` | `1.80s` | `420` | `120` | `1` | `540` | `3.50` | `15.56` |
| `rea_alien` | **Matriz Anelar de Plasma-Veyr** | `1+💎` | `195` | `0 / +10` | `3.50s` | `1320` | `320` | `3` | `1640` | `6.00` | `20.00` (`+9 Mana/s`) |
| `wep_alien` | **Pilar de Dobra Prisma-Vazio** | `1+💎` | `135` | `0 / +2` | `2.30s` | `780` | `240` | `3` | `1020` | `7.80` | `60.00` |
| `mnt_alien` | **Arraia Celeste Nebulosa-X** | `1+💎` | `155` | `2 / 0` | `2.40s` | `510` | `350` | `2` | `860` | `5.20` | `58.33` |
| `mon_alien` | **Leviatã do Vácuo Estelar** | `1+💎` | `145` | `2 / 0` | `2.20s` | `480` | `310` | `2` | `790` | `5.80` | `52.86` |
| `mac_alien` | **Trípode Gravitacional Arconte-Veyr** | `2+💎` | `240` | `3 / 0` | `3.20s` | `860` | `460` | `3` | `1320` | `8.50` | `74.55` |
| `air_alien` | **Cruzador de Dobra Áuriga-IX** | `2+💎` | `215` | `3 / 0` | `2.80s` | `590` | `430` | `2` | `1020` | `7.60` | `80.00` |
| `ult_alien` | **Cetro de Quasar "Estrela de Veyr"** | `3+💎` | `380` | `0 / 0` | `3.80s` | `+450` | `+350` | `2` | `+800` | `9.60` | `223.33` |

---

## 🔗 Documentos Relacionados
- [Portal Principal (`README.md`)](../README.md)
- [Tratado de Esqueleto 3D, Movimentação Fluida, Complexidade `O(1)` e Programação Dinâmica (`ZHA_KAEL_SKELETAL_KINEMATICS_AND_DP.md`)](./ZHA_KAEL_SKELETAL_KINEMATICS_AND_DP.md)
- [Bíblia Histórica da Terra em 3021 (`EARTH_3021_LORE.md`)](./EARTH_3021_LORE.md)
- [Dossiê Canônico do Vale da Singularidade Viva (`SINGULARITY_VALLEY_NEXUS.md`)](./SINGULARITY_VALLEY_NEXUS.md)
- [Catálogo Técnico 3D — 83 Entidades (`GAME_OBJECTS_CATALOG.md`)](./GAME_OBJECTS_CATALOG.md)
- [Arquitetura de Software, ECS & `render3d` (`ARCHITECTURE.md`)](./ARCHITECTURE.md)

---

## Expansão de Arsenal, +3 Novas Construções & Fichas Ilustradas (`v5.6.0+33`)

### +3 Novas Construções Geradoras de Tropas Desbloqueadas por Cristais — Conclave Astral de Veyr (Zha'Kael)
![Novas Construções Geradoras de Tropas — Conclave Astral de Veyr (Zha'Kael)](./assets/arsenal/structures_v560_alien.png)

### Fichas Ilustradas de Todas as Tropas (HP, Escudo, Dano, Disparo & Poderes `[W][E][R]`)
![Fichas Ilustradas das Tropas — Conclave Astral de Veyr (Zha'Kael)](./assets/arsenal/troop_cards_v560_alien.png)

### Progressão de Danos por HP & Estado Permanente no Mapa (`0 HP`)
![Matriz de Danos por HP — Conclave Astral de Veyr (Zha'Kael)](./assets/destruction/hp_damage_matrix_alien.png)

---

## Muro Defensivo Exclusivo (`v5.7.0+34`) — Velo Cristalino de Veyr (`wal_alien`)

- **Atributos Canônicos:** `44 Mana • 460 HP • 260 Escudo • Armadura 4` (`0 Cristais` necessários • atalho `[B]` → `[G]` • segure `Shift` para cerco contínuo).
- **Arquitetura 3D & Colisão:** Obeliscos cromo-violeta interligados por membrana de luz sólida gravitacional magenta-ciano. Auto-conecta visualmente com muros adjacentes e bloqueia unidades terrestres inimigas em `Fix32`.
- **5 Fases de Destruição por HP:** `100%–75%` Íntegro → `74%–50%` Fissurado → `49%–25%` Rompido (fumaça) → `24%–1%` Crítico (chamas) → `0%` Ruína.

![Os 6 Muros Defensivos Exclusivos — v5.7.0](./assets/sovereign_walls_v570.png)

![Fases Progressivas de Destruição dos Muros por HP — v5.7.0](./assets/sovereign_walls_damage_stages_v570.png)


---

## 🎬 Evolução Blender `3.6.23` 3D PBR & Cinemática `60–144 FPS` (`v5.9.0+37`)

- **Pipeline 3D Oficial:** [`tool/blender_build_sovereign_heroes_v590.py`](../tool/blender_build_sovereign_heroes_v590.py) → [`assets/atlases/heroes_v590/hero_alien_sheet.png`](../assets/atlases/heroes_v590/hero_alien_sheet.png) (`15×8 @ 128px` EEVEE PBR RGBA) com halo estelar triplo, ombreiras crescentes flutuantes, núcleo estrela-de-nêutrons e manto cerimonial bipartido.
- **Locomoção, Construção & `[Q]`:** Deslizamento gravitacional acoplado ao deslocamento real (`ds`), canalização psíquica dual-arm (`Hand.L`/`Hand.R`) e ascensão astral `[Q]` em 4 estágios.
- **Prancha de Auditoria Visual (`v5.9.0+37`):** ![Auditoria Blender 3D Soberanos v5.9.0](./assets/sovereign_heroes_blender_360_and_actions_v590.png)

---

## Atualização `v6.0.0+38` — Novas Super-Armas, Dragões Apex Blender 3D & 4 Vozes de Estúdio de Zha'Kael

- **Muro (`wal_alien`)**, **Artilharia Bimodal (`wep_alien_auriga_zenith`)** e **Super-Arma Subterrânea `1/1 MAX` (`ult_alien_veyr_neutron_core`)** disponíveis diretamente em `bld_alien` e `hero_alien` via `TacticalArsenalWindow`.
- **2 Dragões Apex Exclusivos** invocáveis pelo Soberano `hero_alien`: **`spc_alien_nebula_dragon`** (Laser Vermelho Carmesim `#FF1744`, recargas `[W][E][R]` `14s/20s/26s`) e **`spc_alien_quasar_serpent`** (Meteoros de Fogo Quasar Preto & Roxo `#090414`/`#9333EA`, recargas `[W][E][R]` `12s/18s/24s`).
- **4 Clipes de Voz de Estúdio (`pt-BR`, EBU R128 `-16 LUFS`)** integrados em `TacticalAudioService`.

| ID | Nome | Cristais | Mana | HP / Escudo | Dano | Alcance |
|---|---|---:|---:|---:|---:|---:|
| `wep_alien_auriga_zenith` | **Pináculo Estelar Zenital "Áuriga-V"** | 2💎 | 420 | 2100 / 650 | 185 | 15.5 cél. |
| `ult_alien_veyr_neutron_core` | **ULTIMATE: Matriz de Nêutrons "Veyr-Ω"** | 1💎 | 650 | 3200 / 900 | 0 | 95.0 cél. |
| `spc_alien_nebula_dragon` | **Draco-Astral "Nebulosa-IV"** | 2💎 | 340 | 1350 / 480 | 64 | 7.6 cél. |
| `spc_alien_quasar_serpent` | **Leviatã Alado "Quasar-III"** | 3💎 | 380 | 1520 / 560 | 86 | 8.2 cél. |

![Prancha Blender 3.6.23 — v6.0.0+38](./assets/v600_weapons_dragons_and_emergence_audit.png)

---

## Atualização `v6.1.0+39` — Remodelagem 3D Blender `3.6.23` (`bar_alien`, `fac_alien`, `hng_alien`) & Muralha `wal_alien` `1×1` Colada (Zha'Kael)

As 3 construções produtoras desbloqueadas por Cristais de **Zha'Kael** (`bar_alien`, `fac_alien` e `hng_alien`) foram totalmente esculpidas e renderizadas em **Blender `3.6.23` EEVEE PBR** (estados *Idle* e *Ativo Produzindo*), integradas via `V610BlenderProducersRenderer` no mapa, ícones da matriz `Hold-[B]`, Menu Inicial e Códice. A muralha `wal_alien` agora encaixa-se **colada a `1` célula de distância** (`minClear = 0.92 cél.`) com fusão contínua em 8 direções e pintura por arraste.

![Quartel, Fábrica e Hangar Blender 3.6.23 — Zha'Kael](./assets/arsenal/structures_v560_alien.png)
