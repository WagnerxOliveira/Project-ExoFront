# Dossiê Oficial da Facção — Valéria Kross & Legião Cromo-Valquíria (`chromeCyborg` • `v5.0.0+25`)

> **Soberana:** Valéria Kross (*A Valquíria Biomecânica*)
> **Facção:** Legião Cromo-Valquíria (`chromeCyborg`)
> **Arquétipo:** Guerreiros Pós-Humanos Carne-Titânio + IA Bélica Adrenal
> **Paleta Oficial:** Carmesim Sináptico `#FF3D71` • Brasa de Forja `#FB923C` • Cromo Bélico `#CBD5E1` / `#E2E8F0`
> **Lema:** *"Sangue Quente, Aço Frio, Vitória Imortal."*
> **Grito de Guerra (`pt-BR`):** *"Sangue quente e aço frio — avancem sem piedade!"* (`voicePitch: 1.18`, `voiceRate: 1.08`)
> **Documentos Relacionados:** [Cinemática Esquelética 3D & Programação Dinâmica `O(1)`](./CHROME_VALKYRIE_KINEMATICS_AND_RIGGING.md) • [Bíblia da Terra 3021](./EARTH_3021_LORE.md) • [Catálogo Oficial `v4.4.0`](./GAME_OBJECTS_CATALOG.md) • [Vale da Singularidade Viva](./SINGULARITY_VALLEY_NEXUS.md)

![Prancha HD In-Engine v5.0.0 — Valéria Kross & Legião Cromo-Valquíria](./assets/sovereigns_hd/plate_cyborg.png)

![Prancha Oficial de Conceito — Valéria Kross & Legião Cromo-Valquíria](../REFERENCIAS/personagens_e_tropas/Cromo_Valquíria_personagem/Cromo_Valquíria_e_tropas.jpg)

---

## 1. História Completa & Psicologia Soberana de Valéria Kross

### 1.1. As Guerras Orbitais do Século XXIX e o Nascimento da Forja Viva

Nas **Guerras Orbitais do Cinturão Cislunar (2864–2898)**, esquadrões humanos de assalto sub-orbital foram lançados contra plataformas autônomas de defesa cinética no vácuo termal entre a Terra e os estaleiros de Lagrange. Comandante da 7ª Ala de Abordagem *Valquíria*, **Valéria Kross** sobreviveu à descompressão incandescente da Estação *Valkyr-9* após ter 68% de seu corpo dilacerado por estilhaços hipervelozes e radiação de plasma.

Diante do ultimato médico-militar de sua era — permanecer presa a um suporte biológico frágil ou transferir sua mente para um substrato puramente digital — Valéria recusou ambos os extremos:
- **A recusa à carne frágil:** O corpo biológico puro colapsa sob acelerações de `14 G`, sangra no vácuo e hesita diante do fogo termobárico.
- **A recusa ao silício estéril (`axiomMachine`):** Para Valéria, uma mente que apaga a dor, a fúria, o pulso cardíaco e a embriaguez da coragem como faz **AXIOM-0** não conquista a imortalidade — apenas assina o próprio óbito espiritual em forma de equação.

Nas fundições orbitais de Titânio-Carbono de Marte-Fobos, Valéria ordenou a construção do primeiro **Chassi Cromo-Valquíria**: uma coluna vertebral neuro-hidráulica revestida em **Cromo Bélico (`#CBD5E1`)**, irrigada não por óleo frio, mas por **sangue sintético oxigenado a alta pressão** aquecido por um **Reator Cardíaco Termo-Nuclear** cravado no esterno. Em seu córtex motor, ela selou um **pacto simbiótico visceral com IAs bélicas adrenais** — sub-mentes táticas que não suprimem a emoção humana, mas sincronizam descargas de adrenalina, endorfina sintética e cálculo balístico em microssegundos.

### 1.2. Psicologia Soberana e a *Soberania da Forja Viva* em 3021

Quando retornou à superfície rejuvenescida da Terra em **3021**, Valéria contemplou o **Vale da Singularidade Viva (`terra_3021_nexus`)** e suas três correntes sub-crustais (*TerraVeins* azul-ciano, verde-esmeralda e amarelo-solar) convergindo sob a Ponte Aço-Fotônica no **13º Alvéolo Central (`Cor-Nexus`)**.

Psicologicamente, Valéria Kross é uma **aristocrata marcial meritocrática**: despreza a covardia de retaguarda, lidera sempre na linha de ruptura e trata cada soldado, mecha e fera biomecânica de sua Legião como aço batido na mesma bigorna. Seu propósito planetário é a **Soberania da Forja Viva**: plugar os **Cristais Termo-Cromo Rubros (`str_crystal_cyborg`)** nos Santuários das *TerraVeins* para alimentar as Grandes Forjas de Ascensão, provando que o ápice evolutivo de 3021 pertence à fusão indissolúvel entre **paixão humana ardente e engenharia pesada indestrutível**.

---

## 2. Galeria e Análise dos 3 Estados Morfológicos de Valéria Kross (`hero_cyborg`)

| 1 — Estado Solo | 2 — Estado Montado (*Fenrir-V8*) | 3 — Estado Supremo (*Ragnarok-Prime*) |
| :---: | :---: | :---: |
| ![Valéria Kross — 1 Estado Solo](../REFERENCIAS/personagens_e_tropas/Cromo_Valquíria_personagem/isolados/01_hero_cyborg_valeria_estado_solo.png) | ![Valéria Kross — 2 Estado Montado](../REFERENCIAS/personagens_e_tropas/Cromo_Valquíria_personagem/isolados/02_hero_cyborg_valeria_estado_montado.png) | ![Valéria Kross — 3 Estado Supremo](../REFERENCIAS/personagens_e_tropas/Cromo_Valquíria_personagem/isolados/03_hero_cyborg_valeria_estado_supremo.png) |
| **Canhões Duplos Simétricos nos 2 Antebraços** + 6 lâminas dorsais em Cromo/Carmesim + 2 jatos térmicos nos quadris. | **Acoplamento Terrestre (`Z = 0`) ao Lobo Blindado Fenrir-V8**: `+45%` velocidade (`5.73 cél./s`) e `+220` Escudo (`510`). | **Empunhadura Diagonal Dupla da Alabarda "Ragnarok-Prime"**: `+450 HP`, `+350 Escudo`, `138` Dano (`230 DPS`) e `2.35 cél.` *splash*. |

### 2.1. Poder Ativo — **Impacto Adrenal-Titânio** (`cyborg_adrenal_impact`)

- **Recarga (`abilityCooldownTicks`):** `240 ticks` (`12.0 s` a `20 ticks/s`)
- **Raio Tático (`abilityRadiusMilliCells`):** `4600 milli-cél.` (`4.60 células`)
- **Mecânica Determinística (`SimulationWorld` — `Fix32` Q16.16):**
  Seja $C = \min(\text{Cristais Plugados}, 4) \in \{0,1,2,3,4\}$ e $U \in \{0, 1\}$ o indicador de sobrecarga da *Alabarda "Ragnarok-Prime"* equipada (`heroUltimateEquipped != 0`):
  - **Dano Termo-Sísmico em Inimigos:** $\text{Dano}(C, U) = 155 + 12C + 38U$
  - **Restauração de Vida Aliada (`HP`):** $\text{Cura}_{\text{HP}}(C, U) = 135 + 15C + 30U$
  - **Restauração de Escudo Aliado:** $\text{Cura}_{\text{Escudo}}(C, U) = 125 + 20C + 35U$
  - **Assalto Implacável (Overclock de Cadência):** Reduz imediatamente pela metade a recarga atual das armas (`cooldownTicks = cooldownTicks ~/ 2`) de todas as unidades e estruturas aliadas concluídas dentro do raio de `4.60 cél.`.
  - **Drenagem Bio-Adrenal (Auto-Sinergia Vampírica para Valéria):** Para cada inimigo atingido ($N_{\text{hit}}$), Valéria drena instantaneamente **$+85 \times N_{\text{hit}}$ de HP** e **$+35 \times N_{\text{hit}}$ de Escudo** (limitados a `maxHp` e `maxShield`).

| Escalonamento de Cristais | `0💎` | `1💎` | `2💎` | `3💎` | `4+💎` | `4+💎` + *Ragnarok-Prime* |
| :--- | :---: | :---: | :---: | :---: | :---: | :---: |
| **Dano em Área (`4.60 cél.`)** | `155` | `167` | `179` | `191` | `203` | **`241`** |
| **Restauração de HP Aliado** | `+135` | `+150` | `+165` | `+180` | `+195` | **`+225`** |
| **Restauração de Escudo Aliado** | `+125` | `+145` | `+165` | `+185` | `+205` | **`+240`** |
| **Drenagem p/ Valéria (por alvo)** | `+85 HP / +35 Esc.` | `+85 HP / +35 Esc.` | `+85 HP / +35 Esc.` | `+85 HP / +35 Esc.` | `+85 HP / +35 Esc.` | **`+85 HP / +35 Esc.`** |

### 2.2. Passiva Soberana — **Reator Cromo-Fúria & Forja Viva**

1. **Sobrecarga Econômica Termo-Cromo:** Enquanto Valéria Kross estiver viva em campo, cada `str_crystal_cyborg` concluído canaliza **`+2 Mana/s` extras** (`14 + 2 = 16 Mana/s` por Cristal!).
2. **Aura de Sangue Sintético Pressurizado (`6.50 cél.`):** Unidades e estruturas aliadas num raio de `6.50 células` (`6500 milli-cél.`) de **Valéria Kross (`hero_cyborg`)**, do **Bastião Valhala-Prime (`bas_cyborg`)** ou do **Heliporto Valquíria-H (`rea_cyborg`)** regeneram **`+6 HP/s`** continuamente (além da regeneração basal de **`+3 Escudo/s`**).
3. **Frenesi Cromo-Fúria (`HP < 75%` — `hp * 4 < maxHp * 3`):** Qualquer unidade ou estrutura ofensiva da Legião Cromo-Valquíria ferida abaixo de `75%` de sua Vida máxima entra automaticamente em estado adrenal:
   - **`+20%` de Velocidade de Movimento** (`spd = (spd * 120) ~/ 100`);
   - **Aceleração de Cadência de Disparo (~`1.5×`):** Nos ticks pares (`currentTick % 2 == 0`), desconta `-1 tick` adicional de `cooldownTicks`, elevando o DPS efetivo em **`~50%`** no auge do combate!

---

## 3. Catálogo Individual Completo — Unidades, Armas, Estruturas, Cristal e Projéteis (`assets/data/game_objects.json`)

> **Nota sobre Mitigação Determinística (`RN-005`):** Todo impacto é primeiramente absorvido `1:1` pelo **Escudo (`maxShield`)**; o dano excedente sobre o **HP** sofre redução plana pela **Blindagem (`armor`)** segundo `danoFinal = max(1, danoExcedente - armor)`. Todos os tempos e DPS usam o relógio determinístico canônico de **`20 ticks/s`** (`1 tick = 50 ms`).

---

### 3.1. `hero_cyborg` — **Valéria Kross** (*Soberana & Construtora de Guerra*)

![Valéria Kross — Estado Solo](../REFERENCIAS/personagens_e_tropas/Cromo_Valquíria_personagem/isolados/01_hero_cyborg_valeria_estado_solo.png)

- **Origem & Doutrina Tática:** Comandante suprema e Construtora Mestre da Legião Cromo-Valquíria. Ao contrário de comandantes frágeis de retaguarda, Valéria avança na vanguarda erguendo Santuários e Bastiões sob fogo inimigo (`2×` velocidade de construção em raio `3.10 cél.`), mergulha no centro das formações rivais para detonar o *Impacto Adrenal-Titânio* e sustenta o exército com a aura da *Forja Viva*.
- **Poderes & Mecânicas Especiais:** Constrói todas as 4 estruturas da facção (`str_crystal_cyborg`, `bas_cyborg`, `rea_cyborg`, `wep_cyborg`), forja diretamente em campo sua Montaria (`mnt_cyborg`), tropas (`mon_cyborg`, `mac_cyborg`, `air_cyborg`) e a Arma Suprema (`ult_cyborg`), e evolui pelos 3 estados morfológicos sem perder o domínio terrestre tático.

| Atributo Técnico (`hero_cyborg`) | Estado 1 (Solo) | Estado 2 (Montada `Fenrir-V8`) | Estado 3 (Supremo `Ragnarok-Prime`) |
| :--- | :---: | :---: | :---: |
| **Vida (`maxHp`)** | `1220` | `1220` | **`1670`** (`1220 + 450`) |
| **Escudo (`maxShield`)** | `290` | **`510`** (`290 + 220`) | **`640`** Solo / **`860`** Montada |
| **Defesa / Blindagem (`armor`)** | `4` | `4` | `4` |
| **Mitigação Efetiva** | Escudo `1:1` + `-4` dano/hit (mín. `1`) | Escudo `1:1` + `-4` dano/hit (mín. `1`) | Escudo `1:1` + `-4` dano/hit (mín. `1`) |
| **Dano (`attackDamage`)** | `56` | `56` | **`138`** |
| **Cadência (`attackCooldownTicks`)** | `11 ticks` (`0.55 s`) | `11 ticks` (`0.55 s`) | **`12 ticks`** (`0.60 s`) |
| **DPS Efetivo (`20 ticks/s` / Frenesi `<75% HP`)** | `101.82 DPS` (`~152.7 DPS` Frenesi) | `101.82 DPS` (`~152.7 DPS` Frenesi) | **`230.00 DPS`** (`~345.0 DPS` Frenesi) |
| **Raio de *Splash*** | `0.90 cél.` (`900`) | `0.90 cél.` (`900`) | **`2.35 cél.`** (`2350`) |
| **Alcance de Ataque** | `4.60 cél.` (`4600`) | `4.60 cél.` (`4600`) | **`7.80 cél.`** (`7800`) |
| **Alcance de Visão** | `9.20 cél.` (`9200`) | `9.20 cél.` (`9200`) | **`10.00 cél.`** (`10000`) |
| **Velocidade (`cél./s` / Frenesi)** | `3.95` (`4.74` Frenesi) | **`5.73`** (`6.87` Frenesi) | `3.95` Solo / **`5.73`** Montada |
| **Raio de Colisão** | `0.72 cél.` (`720`) | `0.72 cél.` (`720`) | `0.72 cél.` (`720`) |
| **Custo de Mana / Geração** | `300 Mana` / `+2/s` por 💎 | — (acoplamento ao forjar `mnt_cyborg`) | — (acoplamento ao forjar `ult_cyborg`) |
| **Suprimento (`supplyCost` / `Provided`)** | `2` / `0` | `2` / `0` | `2` / `0` |
| **Cristais Exigidos / Tempo (`buildTicks`)** | `0💎` / `80 ticks` (`4.00 s`) | `1+💎` (`mnt_cyborg`) | `3+💎` (`ult_cyborg`) |
| **Domínio & Regras** | `Terrestre` (`RN-001, RN-003, RN-008, RN-010`) | `Terrestre` (`isFlying: false`) | `Terrestre` (atinge Solo & Ar) |

---

### 3.2. `bld_cyborg` — **Tecno-Forjador Vulcano-7** (*Construtor Pesado 8×8*)

![Tecno-Forjador Vulcano-7](../REFERENCIAS/personagens_e_tropas/Cromo_Valquíria_personagem/isolados/04_bld_cyborg_tecno_forjador_vulcano_7.png)

- **Origem & Doutrina Tática:** Caminhão-fundição blindado `8×8` derivado dos transportadores de escória orbital de Fobos. Carrega em sua caçamba-cadinho uma piscina ativa de liga termo-cromo em fusão (`1.600 °C`) manipulada por um guindaste dorsal articulado de 4 juntas e pinça dupla. Permite expandir frentes secundárias, plugar Cristais distantes e fabricar tropas pesadas diretamente no front.
- **Poderes & Mecânicas Especiais:** **Construção Recursiva de Front** — além de erguer `str_crystal_cyborg`, `bas_cyborg`, `rea_cyborg` e `wep_cyborg` (e acelerar obras aliadas em `2×`), materializa diretamente em campo `mon_cyborg`, `mac_cyborg` e `air_cyborg`, e entra em Frenesi (`4.56 cél./s`) abaixo de `75% HP`.

| Atributo Técnico | Valor Canônico (`game_objects.json`) |
| :--- | :--- |
| **ID / Categoria / Domínio** | `bld_cyborg` • `harvester` (Construtor Especializado) • `Terrestre` |
| **Vida (`maxHp`) / Escudo (`maxShield`)** | `420 HP` / `120 Escudo` (`540` vitalidade combinada) |
| **Defesa (`armor`) & Mitigação** | `1` (Escudo `1:1` + `-1` dano plano por impacto; mín. `1`) |
| **Dano / Cadência / DPS (`20 TPS`)** | `14` dano • `18 ticks` (`0.90 s`) • **`15.56 DPS`** (`~23.33 DPS` em Frenesi) |
| **Raio de *Splash* / Alcance / Visão** | `0.00 cél.` • Ataque `3.50 cél.` (`3500`) • Visão `6.80 cél.` (`6800`) |
| **Velocidade (`cél./s`) / Raio de Colisão** | **`3.80 cél./s`** (`4.56 cél./s` em Frenesi `<75% HP`) • Colisão `0.48 cél.` (`480`) |
| **Custo de Mana / Geração de Mana** | `100 Mana` / `0 Mana/s` (`harvestCapacity: 20`) |
| **Suprimento (`Cost` / `Provided`)** | `1` consumido / `0` provido |
| **Cristais Exigidos / Construção** | **`1+💎`** • `36 ticks` (**`1.80 s`**) • Regras `RN-002, RN-004` |

---

### 3.3. `mnt_cyborg` — **Lobo Blindado Fenrir-V8** (*Montaria Única Terrestre*)

![Lobo Blindado Fenrir-V8](../REFERENCIAS/personagens_e_tropas/Cromo_Valquíria_personagem/isolados/05_mnt_cyborg_lobo_blindado_fenrir_v8.png)

- **Origem & Doutrina Tática:** Predador cibernético quadrúpede forjado à imagem dos lobos cinzentos hiper-boreais extintos, impulsionado por um bloco **V8 Termo-Nuclear** exposto no dorso com 8 coletores cromados incandescentes e goela de fornalha armada com presas metálicas. Atua como batedor de caça relâmpago e corcel de guerra de Valéria Kross.
- **Poderes & Mecânicas Especiais:** **Pacto de Acoplamento Soberano (`RN-006`)** — quando invocado por Valéria Kross (`hero_cyborg`), acopla-se imediatamente à Soberana concedendo **`+45%` de velocidade permanente** e **`+220` de Escudo Máximo**, **além** de materializar uma unidade autônoma `mnt_cyborg` no esquadrão! Em Frenesi (`<75% HP`), atinge estonteantes **`6.96 cél./s`**.

| Atributo Técnico | Valor Canônico (`game_objects.json`) |
| :--- | :--- |
| **ID / Categoria / Domínio** | `mnt_cyborg` • `mount` (Montaria Única) • `Terrestre` (`isFlying: false`) |
| **Vida (`maxHp`) / Escudo (`maxShield`)** | `680 HP` / `180 Escudo` (`860` vitalidade combinada) |
| **Defesa (`armor`) & Mitigação** | `2` (Escudo `1:1` + `-2` dano plano por impacto; mín. `1`) |
| **Dano / Cadência / DPS (`20 TPS`)** | `42` dano • `12 ticks` (`0.60 s`) • **`70.00 DPS`** (`~105.00 DPS` em Frenesi) |
| **Raio de *Splash* / Alcance / Visão** | `0.00 cél.` • Ataque `5.20 cél.` (`5200`) • Visão `8.80 cél.` (`8800`) |
| **Velocidade (`cél./s`) / Raio de Colisão** | **`5.80 cél./s`** (**`6.96 cél./s`** em Frenesi `<75% HP`) • Colisão `0.58 cél.` (`580`) |
| **Custo de Mana / Geração de Mana** | `155 Mana` / `0 Mana/s` |
| **Suprimento (`Cost` / `Provided`)** | `2` consumidos / `0` provido |
| **Cristais Exigidos / Construção** | **`1+💎`** • `48 ticks` (**`2.40 s`**) • Regra `RN-006` |

---

### 3.4. `mon_cyborg` — **Quimera Cromo-Carniceira** (*Predador Biomecânico de Assalto*)

![Quimera Cromo-Carniceira](../REFERENCIAS/personagens_e_tropas/Cromo_Valquíria_personagem/isolados/06_mon_cyborg_quimera_cromo_carniceira.png)

- **Origem & Doutrina Tática:** Fera de choque concebida nos biodomos marciais da Legião combinando musculatura sintética pressurizada, carapaça estriada em titânio escuro, braços dianteiros tri-garra aquecidos a plasma, **canhão lança-chamas cilíndrico dorsal** e uma **cauda escorpiônica biomecânica de 6 segmentos** coroada por ferrão incandescente. Especialista em flanquear e estraçalhar linhas de construtores e artilharia inimiga.
- **Poderes & Mecânicas Especiais:** Combina alta blindagem para Tier 1 (`armor: 3`) com velocidade agressiva (`4.30 cél./s`). Abaixo de `75% HP`, o *Reator Cromo-Fúria* eleva sua corrida a **`5.16 cél./s`** e seu DPS a **`~87.86 DPS`**, tornando-a letal em matilhas sustentadas pela aura de `+6 HP/s` de Valéria.

| Atributo Técnico | Valor Canônico (`game_objects.json`) |
| :--- | :--- |
| **ID / Categoria / Domínio** | `mon_cyborg` • `monster` (Monstro Único) • `Terrestre` |
| **Vida (`maxHp`) / Escudo (`maxShield`)** | `540 HP` / `140 Escudo` (`680` vitalidade combinada) |
| **Defesa (`armor`) & Mitigação** | `3` (Escudo `1:1` + `-3` dano plano por impacto; mín. `1`) |
| **Dano / Cadência / DPS (`20 TPS`)** | `41` dano • `14 ticks` (`0.70 s`) • **`58.57 DPS`** (`~87.86 DPS` em Frenesi) |
| **Raio de *Splash* / Alcance / Visão** | `0.00 cél.` • Ataque `3.40 cél.` (`3400`) • Visão `7.40 cél.` (`7400`) |
| **Velocidade (`cél./s`) / Raio de Colisão** | **`4.30 cél./s`** (`5.16 cél./s` em Frenesi `<75% HP`) • Colisão `0.56 cél.` (`560`) |
| **Custo de Mana / Geração de Mana** | `145 Mana` / `0 Mana/s` |
| **Suprimento (`Cost` / `Provided`)** | `2` consumidos / `0` provido |
| **Cristais Exigidos / Construção** | **`1+💎`** • `44 ticks` (**`2.20 s`**) • Regra `RN-007` |

---

### 3.5. `mac_cyborg` — **Mecha Assaltante Centurião-Valkyr** (*Máquina Pesada de Cerco*)

![Mecha Assaltante Centurião-Valkyr](../REFERENCIAS/personagens_e_tropas/Cromo_Valquíria_personagem/isolados/07_mac_cyborg_mecha_centuriao_valkyr.png)

- **Origem & Doutrina Tática:** Colosso bípede de assalto pesado com **pernas digitígradas de joelho reverso**, giroscópio pélvico estabilizado, cabine angular blindada projetada à frente, **2 casulos retangulares nos ombros (`2×3` ogivas termobáricas cada)** e **canhões rotativos Gatling duplos em ambos os braços**. Enquanto tanques convencionais são lentos, o *Centurião-Valkyr* é a máquina de cerco terrestre mais veloz de 3021 (`3.10 cél./s`).
- **Poderes & Mecânicas Especiais:** Torreta superior independente `360°` (`turretYaw`), impacto termobárico em área (`1.95 cél.` de *splash*), blindagem pesada (`armor: 4`) e sinergia devastadora com *Impacto Adrenal-Titânio* + *Frenesi Cromo-Fúria* (`3.72 cél./s` e `~100.91 DPS` em área!).

| Atributo Técnico | Valor Canônico (`game_objects.json`) |
| :--- | :--- |
| **ID / Categoria / Domínio** | `mac_cyborg` • `machine` (Máquina Pesada de Cerco) • `Terrestre` |
| **Vida (`maxHp`) / Escudo (`maxShield`)** | `960 HP` / `260 Escudo` (`1220` vitalidade combinada) |
| **Defesa (`armor`) & Mitigação** | `4` (Escudo `1:1` + `-4` dano plano por impacto; mín. `1`) |
| **Dano / Cadência / DPS (`20 TPS`)** | `74` dano • `22 ticks` (`1.10 s`) • **`67.27 DPS`** (`~100.91 DPS` em Frenesi) |
| **Raio de *Splash* / Alcance / Visão** | **`1.95 cél.`** (`1950`) • Ataque `7.20 cél.` (`7200`) • Visão `8.60 cél.` (`8600`) |
| **Velocidade (`cél./s`) / Raio de Colisão** | **`3.10 cél./s`** (`3.72 cél./s` em Frenesi `<75% HP`) • Colisão `0.76 cél.` (`760`) |
| **Custo de Mana / Geração de Mana** | `240 Mana` / `0 Mana/s` |
| **Suprimento (`Cost` / `Provided`)** | `3` consumidos / `0` provido |
| **Cristais Exigidos / Construção** | **`2+💎`** • `64 ticks` (**`3.20 s`**) • Regras `RN-007, RN-009` |

---

### 3.6. `air_cyborg` — **Gunship Rotor-Duplo Valquíria-H** (*Supremacia Aérea*)

![Gunship Rotor-Duplo Valquíria-H](../REFERENCIAS/personagens_e_tropas/Cromo_Valquíria_personagem/isolados/08_air_cyborg_gunship_valquiria_h.png)

- **Origem & Doutrina Tática:** Helicóptero gunship couraçado em configuração tandem (artilheiro frontal + piloto elevado), equipado com **rotores coaxiais contra-rotativos de 4 pás com pontas laranja-solar**, autocanhão sob o queixo, deriva dupla em `H` e *stub wings* carregadas de mísseis termobáricos. Ignora rios, lagos hiper-cristalinos e gargalos terrestres para punir expansões de Cristal e colunas blindadas.
- **Poderes & Mecânicas Especiais:** Travessia livre sobre obstáculos aquáticos e terrestres (`isFlying: true`), alto poder de fogo em área (`62` dano com `1.35 cél.` de *splash*, **`88.57 DPS`** base e **`~132.86 DPS`** em Frenesi!) e blindagem aérea reforçada (`armor: 3`).

| Atributo Técnico | Valor Canônico (`game_objects.json`) |
| :--- | :--- |
| **ID / Categoria / Domínio** | `air_cyborg` • `aircraft` (Nave de Supremacia Aérea) • **`Aéreo`** (`isFlying: true`) |
| **Vida (`maxHp`) / Escudo (`maxShield`)** | `720 HP` / `210 Escudo` (`930` vitalidade combinada) |
| **Defesa (`armor`) & Mitigação** | `3` (Escudo `1:1` + `-3` dano plano por impacto; mín. `1`) |
| **Dano / Cadência / DPS (`20 TPS`)** | `62` dano • `14 ticks` (`0.70 s`) • **`88.57 DPS`** (`~132.86 DPS` em Frenesi) |
| **Raio de *Splash* / Alcance / Visão** | **`1.35 cél.`** (`1350`) • Ataque `6.60 cél.` (`6600`) • Visão `8.90 cél.` (`8900`) |
| **Velocidade (`cél./s`) / Raio de Colisão** | **`5.20 cél./s`** (`6.24 cél./s` em Frenesi `<75% HP`) • Colisão `0.64 cél.` (`640`) |
| **Custo de Mana / Geração de Mana** | `215 Mana` / `0 Mana/s` |
| **Suprimento (`Cost` / `Provided`)** | `3` consumidos / `0` provido |
| **Cristais Exigidos / Construção** | **`2+💎`** • `56 ticks` (**`2.80 s`**) • Regras `RN-007, RN-009` |

---

### 3.7. `ult_cyborg` — **Alabarda Termo-Cinética "Ragnarok-Prime"** (*Arma Suprema*)

![Alabarda Termo-Cinética "Ragnarok-Prime"](../REFERENCIAS/personagens_e_tropas/Cromo_Valquíria_personagem/isolados/09_ult_cyborg_alabarda_ragnarok_prime.png)

- **Origem & Doutrina Tática:** Obra-prima máxima das Grandes Forjas de Ascensão, exigindo a convergência de **`3+` Cristais Termo-Cromo** plugados nas *TerraVeins*. Sua haste segmentada em carbono-titânio é estabilizada por **2 anéis giroscópicos circulares incandescentes**, sustentando uma lâmina crescente vazada em plasma sólido (`#FB923C` → `#FEF08A` → `#FFFFFF`), lança perfurante frontal e espigão traseiro propulsor.
- **Poderes & Mecânicas Especiais:** **Fusão Direta de Arma Suprema (`RN-010`)** — ao concluir sua forja (`76 ticks`), acopla-se permanentemente às duas mãos de **Valéria Kross**, somando **`+450 HP`** e **`+350 Escudo`**, elevando seu ataque para **`138` de dano em área (`2.35 cél.`)** a `7.80 cél.` de alcance (**`230.00 DPS`** base / **`~345.00 DPS`** em Frenesi!) e destravando a **Sobrecarga Ragnarok-Prime** no *Impacto Adrenal-Titânio* (`+38` dano, `+30 HP`, `+35 Escudo`).

| Atributo Técnico | Valor Canônico (`game_objects.json`) |
| :--- | :--- |
| **ID / Categoria / Domínio** | `ult_cyborg` • `ultimateWeapon` (Arma Suprema) • `Acoplamento Soberano Multidomínio` |
| **Bônus de Vitalidade p/ Valéria** | **`+450 HP`** / **`+350 Escudo`** (`armor` base do artefato: `2`) |
| **Dano / Cadência / DPS (`20 TPS`)** | **`138` dano** • `12 ticks` (`0.60 s`) • **`230.00 DPS`** (`~345.00 DPS` em Frenesi) |
| **Raio de *Splash* / Alcance / Visão** | **`2.35 cél.`** (`2350`) • Ataque **`7.80 cél.`** (`7800`) • Visão **`10.00 cél.`** (`10000`) |
| **Projétil Disparado / Raio de Colisão** | `prj_ult_cyborg` (`18.50 cél./s`) • Colisão `0.50 cél.` (`500`) |
| **Custo de Mana / Suprimento** | `380 Mana` • `0` Suprimento |
| **Cristais Exigidos / Construção** | **`3+💎`** • `76 ticks` (**`3.80 s`**) • Regra `RN-010` |

---

### 3.8. `wep_cyborg` — **Bateria Rotativa Vulcão-Cromo** (*Arma Tática de Defesa*)

![Bateria Rotativa Vulcão-Cromo](../REFERENCIAS/personagens_e_tropas/Cromo_Valquíria_personagem/isolados/10_wep_cyborg_bateria_vulcao_cromo.png)

- **Origem & Doutrina Tática:** Bunker octogonal escalonado em 2 níveis com anel de torreta `360°`, armado com **feixes rotativos multi-cano Gatling duplos** cintados em cromo, sensor central rotativo e **2 casulos laterais SAM antiaéreos (`2×2` ogivas rubras cada)**. Ancora o perímetro dos Santuários de Cristal e estrangula a travessia da Ponte Aço-Fotônica.
- **Poderes & Mecânicas Especiais:** Engaja alvos **terrestres e aéreos** a longo alcance (`7.80 cél.`) com dano em área (`0.95 cél.`), provê **`+2` de Suprimento** adicional à facção e também ativa o **Frenesi Cromo-Fúria** abaixo de `75% HP` (elevando seu DPS defensivo de `60.00` para **`~90.00 DPS`**!).

| Atributo Técnico | Valor Canônico (`game_objects.json`) |
| :--- | :--- |
| **ID / Categoria / Domínio** | `wep_cyborg` • `structure` (Arma Tática Estacionária) • `Terrestre (Anti-Solo & Anti-Ar)` |
| **Vida (`maxHp`) / Escudo (`maxShield`)** | `780 HP` / `240 Escudo` (`1020` vitalidade combinada) |
| **Defesa (`armor`) & Mitigação** | `3` (Escudo `1:1` + `-3` dano plano por impacto; mín. `1`) |
| **Dano / Cadência / DPS (`20 TPS`)** | `42` dano • `14 ticks` (`0.70 s`) • **`60.00 DPS`** (`~90.00 DPS` em Frenesi) |
| **Raio de *Splash* / Alcance / Visão** | `0.95 cél.` (`950`) • Ataque `7.80 cél.` (`7800`) • Visão `8.50 cél.` (`8500`) |
| **Velocidade / Raio de Colisão** | `0.00 cél./s` (torreta `360°`) • Colisão `0.98 cél.` (`980`) |
| **Custo de Mana / Geração de Mana** | `135 Mana` / `0 Mana/s` |
| **Suprimento (`Cost` / `Provided`)** | `0` consumido / **`+2` providos** |
| **Cristais Exigidos / Construção** | **`1+💎`** • `46 ticks` (**`2.30 s`**) • Regra `RN-004` |

---

### 3.9. `bas_cyborg` — **Bastião Biomecânico Valhala-Prime** (*Cidadela-Forja Soberana*)

![Bastião Biomecânico Valhala-Prime](../REFERENCIAS/personagens_e_tropas/Cromo_Valquíria_personagem/isolados/11_bas_cyborg_bastiao_valhala_prime.png)

- **Origem & Doutrina Tática:** Fortaleza-fundição central da Legião Cromo-Valquíria. Erguida sobre muralhas nervuradas em titânio escuro com **3 altas chaminés cilíndricas ao norte** expelindo chamas e fumaça, **4 silos cilíndricos arteriais rubros** (2 por flanco com tampas cromadas), fornalha central sob o brasão alado e **2 rampas frontais paralelas** com listras de alerta laranja/amarelo.
- **Poderes & Mecânicas Especiais:** Gera fluxo basal de **`+6 Mana/s`**, sustenta **`+16` de Suprimento**, **irradia permanentemente a Aura da Forja Viva (`+6 HP/s` em `6.50 cél.`)**, dispara pulsos defensivos e produz `bld_cyborg`, `mon_cyborg`, `mac_cyborg`, `air_cyborg` e a própria Soberana `hero_cyborg`.

| Atributo Técnico | Valor Canônico (`game_objects.json`) |
| :--- | :--- |
| **ID / Categoria / Domínio** | `bas_cyborg` • `structure` (`isMainBase: true`, `isResourceDropoff: true`) • `Terrestre` |
| **Vida (`maxHp`) / Escudo (`maxShield`)** | `1850 HP` / `420 Escudo` (`2270` vitalidade combinada) |
| **Defesa (`armor`) & Mitigação** | `4` (Escudo `1:1` + `-4` dano plano por impacto; mín. `1`) |
| **Dano / Cadência / DPS (`20 TPS`)** | `26` dano • `18 ticks` (`0.90 s`) • **`28.89 DPS`** (`~43.33 DPS` em Frenesi) |
| **Raio de *Splash* / Alcance / Visão** | `0.00 cél.` • Ataque `6.50 cél.` (`6500`) • Visão `9.80 cél.` (`9800`) |
| **Velocidade / Raio de Colisão** | `0.00 cél./s` • Colisão `1.55 cél.` (`1550`) |
| **Custo de Mana / Geração de Mana** | `320 Mana` / **`+6 Mana/s`** + Aura `+6 HP/s` (`6.50 cél.`) |
| **Suprimento (`Cost` / `Provided`)** | `0` consumido / **`+16` providos** |
| **Cristais Exigidos / Construção** | **`0💎`** • `110 ticks` (**`5.50 s`**) • Regras `RN-002, RN-004` |

---

### 3.10. `rea_cyborg` — **Heliporto Termo-Nuclear Valquíria-H** (*Usina & Hangar Avançado*)

![Heliporto Termo-Nuclear Valquíria-H](../REFERENCIAS/personagens_e_tropas/Cromo_Valquíria_personagem/isolados/12_rea_cyborg_heliporto_valquiria_h.png)

- **Origem & Doutrina Tática:** Plataforma octogonal couraçada de aviação e geração termo-nuclear com faixa octogonal laranja, círculo tracejado, grande marcação **`H`** em cromo-branco, **antena parabólica circular inclinada giratória** ao nordeste e **2 tanques cilíndricos verticais pressurizados** com anéis laranjas no flanco sudeste.
- **Poderes & Mecânicas Especiais:** Acelera a economia intermediária com **`+9 Mana/s`** e **`+10` de Suprimento**, **atua como emissor secundário da Aura da Forja Viva (`+6 HP/s` em `6.50 cél.`)** em bases avançadas e fabrica `bld_cyborg`, `mac_cyborg` e `air_cyborg`.

| Atributo Técnico | Valor Canônico (`game_objects.json`) |
| :--- | :--- |
| **ID / Categoria / Domínio** | `rea_cyborg` • `structure` (`isResourceDropoff: true`) • `Terrestre` |
| **Vida (`maxHp`) / Escudo (`maxShield`)** | `1320 HP` / `320 Escudo` (`1640` vitalidade combinada) |
| **Defesa (`armor`) & Mitigação** | `3` (Escudo `1:1` + `-3` dano plano por impacto; mín. `1`) |
| **Dano / Cadência / DPS (`20 TPS`)** | `20` dano • `20 ticks` (`1.00 s`) • **`20.00 DPS`** (`~30.00 DPS` em Frenesi) |
| **Raio de *Splash* / Alcance / Visão** | `0.00 cél.` • Ataque `6.00 cél.` (`6000`) • Visão `8.80 cél.` (`8800`) |
| **Velocidade / Raio de Colisão** | `0.00 cél./s` • Colisão `1.32 cél.` (`1320`) |
| **Custo de Mana / Geração de Mana** | `195 Mana` / **`+9 Mana/s`** + Aura `+6 HP/s` (`6.50 cél.`) |
| **Suprimento (`Cost` / `Provided`)** | `0` consumido / **`+10` providos** |
| **Cristais Exigidos / Construção** | **`1+💎`** • `70 ticks` (**`3.50 s`**) • Regras `RN-002, RN-004` |

---

### 3.11. `str_crystal_cyborg` — **Cristal Termo-Cromo Rubro** (*Cristal de Mana das TerraVeins*)

![Cristal Termo-Cromo Rubro](../REFERENCIAS/personagens_e_tropas/Cromo_Valquíria_personagem/isolados/13_str_crystal_cyborg_termo_cromo_rubro.png)

- **Origem & Doutrina Tática:** Extrator geodésico cravado diretamente sobre um Santuário de Cristal (`res_terravein_node`) por **4 garras curvas aracnídeas em cromo-titânio** de 3 talões cada. Acima do poço circular incandescente levita o **Cristal Poliedral Rubro-Carmesim**, envolto por **anéis giroscópicos cruzados em `X` de plasma carmesim** e centelhas voltaicas.
- **Poderes & Mecânicas Especiais:** Pilar econômico e tecnológico da Legião: gera **`+14 Mana/s`** base (**`+16 Mana/s`** enquanto Valéria Kross vive!), fornece **`+6` de Suprimento**, destrava os Tiers tecnológicos (`1+💎`, `2+💎`, `3+💎`) e amplifica os valores do *Impacto Adrenal-Titânio* até `4💎`.

| Atributo Técnico | Valor Canônico (`game_objects.json`) |
| :--- | :--- |
| **ID / Categoria / Domínio** | `str_crystal_cyborg` • `structure` (`isEnergyCrystal: true`) • `Terrestre (Santuário TerraVein)` |
| **Vida (`maxHp`) / Escudo (`maxShield`)** | `820 HP` / `260 Escudo` (`1080` vitalidade combinada) |
| **Defesa (`armor`) & Mitigação** | `2` (Escudo `1:1` + `-2` dano plano por impacto; mín. `1`) |
| **Dano / Cadência / DPS (`20 TPS`)** | `0` (Estrutura puramente energética) |
| **Raio de *Splash* / Alcance / Visão** | `0.00 cél.` • Ataque `0.00 cél.` • Visão `7.60 cél.` (`7600`) |
| **Velocidade / Raio de Colisão** | `0.00 cél./s` • Colisão `1.05 cél.` (`1050`) |
| **Custo de Mana / Geração de Mana** | `110 Mana` / **`+14 Mana/s`** (**`+16 Mana/s`** com Valéria viva) |
| **Suprimento (`Cost` / `Provided`)** | `0` consumido / **`+6` providos** |
| **Cristais Exigidos / Construção** | **`0💎`** • `46 ticks` (**`2.30 s`**) • Regras `RN-001, RN-002` |

---

### 3.12. `prj_std_cyborg` & `prj_ult_cyborg` — **Projéteis Termo-Cinéticos**

![Projéteis Termo-Cinéticos Cromo-Valquíria](../REFERENCIAS/personagens_e_tropas/Cromo_Valquíria_personagem/isolados/14_prj_cyborg_projeteis_termo_cineticos.png)

- **Origem & Doutrina Tática:**
  - **`prj_std_cyborg` (*Pulso Termo-Cinético Cromo*):** Feixe alongado Carmesim (`#FF3D71`) de núcleo branco hiper-pressurizado disparado pelos canhões duplos de antebraço de Valéria, pelas baterias *Vulcão-Cromo* e pelas unidades de combate da Legião.
  - **`prj_ult_cyborg` (*Disparo Supremo — Alabarda Termo-Cinética "Ragnarok-Prime"*):** Lança incandescente Laranja-Solar (`#FB923C` / `#FEF08A`) de núcleo branco-quente que rasga o campo acompanhada por um **leque direcional de fagulhas e brasas ardentes** pré-compilado em `_vfxPictureCache` Zero-GC.

| Atributo Técnico | `prj_std_cyborg` (Padrão) | `prj_ult_cyborg` (Supremo) |
| :--- | :---: | :---: |
| **Categoria / Domínio** | `projectile` • Multidomínio | `projectile` • Multidomínio Supremo |
| **Vida / Escudo / Blindagem** | `1` / `0` / `0` | `1` / `0` / `0` |
| **Velocidade Balística (`cél./s`)** | **`16.00 cél./s`** (`16000`) | **`18.50 cél./s`** (`18500`) |
| **Raio de Colisão** | `0.15 cél.` (`150`) | `0.30 cél.` (`300`) |
| **Custo / Suprimento / `buildTicks`** | `0` / `0` / `0` | `0` / `0` / `0` |
| **Dano / *Splash* Herdado do Emissor** | `14..74` (`0.00..1.95 cél.`) | **`138`** (**`2.35 cél.`**) |
| **Regras de Negócio** | `RN-005` | `RN-005, RN-010` |

---

## 4. Tabela Resumo de Escalonamento Competitivo (`0💎` → `3+💎`)

| Tier | Cristais | Desbloqueios da Legião Cromo-Valquíria (`chromeCyborg`) | Papel Estratégico no Vale (`64×42`) |
| :---: | :---: | :--- | :--- |
| **Tier 0** | `0💎` | `hero_cyborg` (*Valéria Kross*), `bas_cyborg` (*Valhala-Prime*), `str_crystal_cyborg` (*Cristal Rubro*) | Abertura agressiva, captura imediata de Santuários e pressão com *Impacto Adrenal-Titânio*. |
| **Tier 1** | `1+💎` | `bld_cyborg` (*Vulcano-7*), `mnt_cyborg` (*Fenrir-V8*), `mon_cyborg` (*Quimera*), `rea_cyborg` (*Heliporto*), `wep_cyborg` (*Vulcão-Cromo*) | Mobilidade terrestre suprema (`5.73–6.96 cél./s`), expansão com aura dupla `+6 HP/s` e bloqueio antiaéreo. |
| **Tier 2** | `2+💎` | `mac_cyborg` (*Centurião-Valkyr*), `air_cyborg` (*Gunship Valquíria-H*) | Cerco termobárico móvel (`1.95 cél.` *splash*) e supremacia aérea coaxial sobre os rios e o `Cor-Nexus`. |
| **Tier 3** | `3+💎` | `ult_cyborg` (*Alabarda "Ragnarok-Prime"*) | Ascensão ao **3º Estado Supremo** (`1670 HP`, `230–345 DPS`, `241` dano em área no poder ativo) para fechar a partida. |

---

## Expansão de Arsenal, +3 Novas Construções & Fichas Ilustradas (`v5.6.0+33`)

### +3 Novas Construções Geradoras de Tropas Desbloqueadas por Cristais — Legião Cromo-Valquíria (Valéria Kross)
![Novas Construções Geradoras de Tropas — Legião Cromo-Valquíria (Valéria Kross)](./assets/arsenal/structures_v560_cyborg.png)

### Fichas Ilustradas de Todas as Tropas (HP, Escudo, Dano, Disparo & Poderes `[W][E][R]`)
![Fichas Ilustradas das Tropas — Legião Cromo-Valquíria (Valéria Kross)](./assets/arsenal/troop_cards_v560_cyborg.png)

### Progressão de Danos por HP & Estado Permanente no Mapa (`0 HP`)
![Matriz de Danos por HP — Legião Cromo-Valquíria (Valéria Kross)](./assets/destruction/hp_damage_matrix_cyborg.png)

---

## Muro Defensivo Exclusivo (`v5.7.0+34`) — Muro Blindado Forja-Aço (`wal_cyborg`)

- **Atributos Canônicos:** `38 Mana • 600 HP • 90 Escudo • Armadura 6` (`0 Cristais` necessários • atalho `[B]` → `[G]` • segure `Shift` para cerco contínuo).
- **Arquitetura 3D & Colisão:** Casamata industrial rebitada com ameias blindadas, listra âmbar de alerta, dutos incandescentes e arame-laser. Auto-conecta visualmente com muros adjacentes e bloqueia unidades terrestres inimigas em `Fix32`.
- **5 Fases de Destruição por HP:** `100%–75%` Íntegro → `74%–50%` Fissurado → `49%–25%` Rompido (fumaça) → `24%–1%` Crítico (chamas) → `0%` Ruína.

![Os 6 Muros Defensivos Exclusivos — v5.7.0](./assets/sovereign_walls_v570.png)

![Fases Progressivas de Destruição dos Muros por HP — v5.7.0](./assets/sovereign_walls_damage_stages_v570.png)


---

## 🎬 Evolução Blender `3.6.23` 3D PBR & Cinemática `60–144 FPS` (`v5.9.0+37`)

- **Pipeline 3D Oficial:** [`tool/blender_build_sovereign_heroes_v590.py`](../tool/blender_build_sovereign_heroes_v590.py) → [`assets/atlases/heroes_v590/hero_cyborg_sheet.png`](../assets/atlases/heroes_v590/hero_cyborg_sheet.png) (`15×8 @ 128px` EEVEE PBR RGBA) com 6 asas-lâminas carmesim, 4 jatos térmicos, coração nuclear e canhões duplos de antebraço.
- **Locomoção, Construção & `[Q]`:** Passada integrada à distância real (`O(1)` Zero-GC), forja termo-cinética dual-arm nos soquetes `Hand.L`/`Hand.R` e descarga `[Q]` em 4 estágios.
- **Prancha de Auditoria Visual (`v5.9.0+37`):** ![Auditoria Blender 3D Soberanos v5.9.0](./assets/sovereign_heroes_blender_360_and_actions_v590.png)

---

## Atualização `v6.0.0+38` — Novas Super-Armas, Dragões Apex Blender 3D & 4 Vozes de Estúdio de Valéria Kross

- **Muro (`wal_cyborg`)**, **Artilharia Bimodal (`wep_cyborg_thermobaric_bastion`)** e **Super-Arma Subterrânea `1/1 MAX` (`ult_cyborg_ragnarok_reactor`)** disponíveis diretamente em `bld_cyborg` e `hero_cyborg` via `TacticalArsenalWindow`.
- **2 Dragões Apex Exclusivos** invocáveis pelo Soberano `hero_cyborg`: **`spc_cyborg_helheim_wyvern`** (Laser Vermelho Carmesim `#FF1744`, recargas `[W][E][R]` `14s/20s/26s`) e **`spc_cyborg_surtur_behemoth`** (Meteoros de Fogo Quasar Preto & Roxo `#090414`/`#9333EA`, recargas `[W][E][R]` `12s/18s/24s`).
- **4 Clipes de Voz de Estúdio (`pt-BR`, EBU R128 `-16 LUFS`)** integrados em `TacticalAudioService`.

| ID | Nome | Cristais | Mana | HP / Escudo | Dano | Alcance |
|---|---|---:|---:|---:|---:|---:|
| `wep_cyborg_thermobaric_bastion` | **Morteiro Orbital Termobárico "Valquíria-V"** | 2💎 | 420 | 2100 / 650 | 185 | 15.5 cél. |
| `ult_cyborg_ragnarok_reactor` | **ULTIMATE: Fornalha Nuclear "Ragnarok-Ω"** | 1💎 | 650 | 3200 / 900 | 0 | 95.0 cél. |
| `spc_cyborg_helheim_wyvern` | **Draco-Blindado "Helheim-IV"** | 2💎 | 340 | 1350 / 480 | 64 | 7.6 cél. |
| `spc_cyborg_surtur_behemoth` | **Titã Alado "Surtur-III"** | 3💎 | 380 | 1520 / 560 | 86 | 8.2 cél. |

![Prancha Blender 3.6.23 — v6.0.0+38](./assets/v600_weapons_dragons_and_emergence_audit.png)

---

## Atualização `v6.1.0+39` — Remodelagem 3D Blender `3.6.23` (`bar_cyborg`, `fac_cyborg`, `hng_cyborg`) & Muralha `wal_cyborg` `1×1` Colada (Valéria Kross)

As 3 construções produtoras desbloqueadas por Cristais de **Valéria Kross** (`bar_cyborg`, `fac_cyborg` e `hng_cyborg`) foram totalmente esculpidas e renderizadas em **Blender `3.6.23` EEVEE PBR** (estados *Idle* e *Ativo Produzindo*), integradas via `V610BlenderProducersRenderer` no mapa, ícones da matriz `Hold-[B]`, Menu Inicial e Códice. A muralha `wal_cyborg` agora encaixa-se **colada a `1` célula de distância** (`minClear = 0.92 cél.`) com fusão contínua em 8 direções e pintura por arraste.

![Quartel, Fábrica e Hangar Blender 3.6.23 — Valéria Kross](./assets/arsenal/structures_v560_cyborg.png)
