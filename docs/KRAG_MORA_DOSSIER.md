# Dossiê Oficial da Facção — Krag'Mora & Prole Senciente de Gaia-Feral (`gaiaMonster` • `v5.0.0+25`)

> **Soberano:** Krag'Mora (*O Titã Simbiótico da Terra Viva • Patriarca Alfa Bio-Senciente*)
> **Facção:** Prole Senciente Gaia-Feral (`gaiaMonster`)
> **Classe / Arquétipo:** Titã Bio-Senciente (Monstro Inteligente) • Megafauna Terrestre Senciente Evoluída pelas Veias
> **Paleta Oficial:** Esmeralda Primordial `#10B981` • Bio-Limão Voltaico `#84CC16` • Marfim Osteodérmico `#ECFDF5` / `#D6CEBA` • Magma Vulcânico `#FB923C` • Ciano Sináptico `#00E5FF`
> **Lema:** *"A Terra Respira, Pensa e Devora Seus Invasores."*
> **Grito de Guerra (`pt-BR`):** *"A Terra ruge por nossas presas — esmaguem os invasores!"* (`voicePitch: 0.65`, `voiceRate: 0.92`)
> **Documentos Relacionados:** [Esqueleto 3D, Movimentação, Programação Dinâmica & Complexidade `O(1)`](./KRAG_MORA_KINEMATICS_AND_SKELETON.md) • [Bíblia da Terra 3021](./EARTH_3021_LORE.md) • [Catálogo Oficial `v4.4.0`](./GAME_OBJECTS_CATALOG.md) • [Vale da Singularidade Viva](./SINGULARITY_VALLEY_NEXUS.md) • [Regras de Negócio](./BUSINESS_RULES.md)

![Prancha HD In-Engine v5.0.0 — Krag'Mora & Prole Senciente de Gaia-Feral](./assets/sovereigns_hd/plate_gaia.png)

![Prancha Oficial de Conceito — Krag'Mora & Prole Senciente de Gaia-Feral](../REFERENCIAS/personagens_e_tropas/krag_mora_personagem/krag_mora_personagem_e_tropas.jpg)

---

## 1. História Completa & Filosofia Soberana de Krag'Mora

### 1.1. Três Séculos de Simbiose Abissal e Florestal com as *TerraVeins* (2718–3021)

Quando as **Veias de Tecnologia (*TerraVeins*)** romperam a litosfera terrestre no final do século XXVIII, sua irradiação não permaneceu restrita às torres humanas nem aos núcleos cibernéticos. Nas fossas geotérmicas da Bacia Amazônica Neo-Tectônica e nos cânions submersos onde as correntes **verde-esmeralda** (biogênese adaptativa) e **azul-ciano** (condutividade quântico-neural) se entrelaçavam diretamente com o magma do manto, a própria biosfera respondeu como um único superorganismo planetário.

Durante **três séculos ininterruptos (2718–3021)**, o espécime primordial que as antigas sondas catalogaram como *Archosauria-Vein-01* hibernou enraizado sobre uma confluência sub-crustal viva. Em vez de rejeitar os filamentos cristalinos das Veias, seu código genético absorveu a matriz quântica inteira da Terra:
- **Memória Genética Ancestral:** Nos gânglios osteodérmicos de **Krag'Mora** coexistem 400 milhões de anos de memória evolutiva — a blindagem colunar dos anquilossauros, a cinemática predatória dos terópodes, a metamorfose quitinosa dos artrópodes eussociais e a bioeletricidade de alta tensão dos predadores abissais.
- **Senciência e Telepatia Bioelétrica:** Krag'Mora não é uma fera irracional. Seu crânio dracônico de marfim calcificado atua como um **ressonador telepático de baixa frequência (`8–42 Hz`)** acoplado a uma coroa de sinapses ciano-esmeralda. Ele compreende perfeitamente a física orbital de **Aurélio Vance**, o cálculo frio de **AXIOM-0**, as forjas de **Valéria Kross**, a dobra gravitacional de **Zha'Kael** e a ameaça nanoviral de **Nyx-Phage** — e julga todas as cinco potências como parasitas ou amputadores da carne viva do planeta.

### 1.2. *O Despertar da Mãe Feral* no Vale da Singularidade Viva (`terra_3021_nexus`)

No ano de **3021**, quando a convergência energética do **13º Alvéolo Central (`Cor-Nexus`, em `(32, 21)`)** sob a Ponte Aço-Fotônica atingiu massa crítica no **Vale da Singularidade Viva**, Krag'Mora emergiu das raízes hiper-cristalinas liderando a **Prole Senciente de Gaia-Feral**.

Sua filosofia soberana é **O Despertar da Mãe Feral**:
- Recusar tanto a esterilização metálica das máquinas quanto a decomposição viral de `Phage-Omega`;
- Cravar **Cristais Bio-Esmeralda Vivos (`str_crystal_gaia`)** nos **13 Santuários das *TerraVeins*** para sobrecarregar a corrente verde do planeta;
- Transformar cada campo de batalha num ecossistema regenerativo implacável onde ninhos-catedral respiram, carapaças desviam artilharia e a própria crosta se abre em magma neuro-ácido sob os pés dos invasores.

---

## 2. Galeria e Anatomia dos 3 Estados Morfológicos de Krag'Mora (`hero_gaia`)

| 1 — Estado Solo (*Titã Terrestre*) | 2 — Estado Montado (*Behemoth Escama-Trovão*) | 3 — Estado Supremo (*Canhão "Coração de Gaia"*) |
| :---: | :---: | :---: |
| ![Krag'Mora — 1. Estado Solo](../REFERENCIAS/personagens_e_tropas/krag_mora_personagem/isolados/hero_gaia_solo.png) | ![Krag'Mora — 2. Estado Montado](../REFERENCIAS/personagens_e_tropas/krag_mora_personagem/isolados/hero_gaia_montado.png) | ![Krag'Mora — 3. Estado Supremo](../REFERENCIAS/personagens_e_tropas/krag_mora_personagem/isolados/hero_gaia_supremo.png) |
| **Bípede colossal de pé (`1580 HP`)**: pernas osteodérmicas marfim com 3 garras esmeralda, cauda reptiliana de 4 vértebras, placas abdominais âmbar, peitoral esmeralda com núcleo das 3 *TerraVeins* e crânio dracônico chifrudo. | **Simbiose Dorsal Terrestre (`isFlying: false`) sobre `mnt_gaia`**: acoplamento neural sem voo entre as placas dorsais ciano-elétricas do Behemoth, elevando velocidade em **`+45%` (`5.00 cél./s`)** e escudo em **`+220` (`400`)**. | **Fusão Vulcânica com `ult_gaia`**: organismo-canhão de **cano duplo paralelo**, câmara cardíaca âmbar-limão pulsante e costelas de marfim fundido ao braço, garantindo **`+450 HP`**, **`+350 Escudo`**, **`145` Dano (`241.67 DPS`)** e **`2.70 cél.` *splash***. |

> **Nota sobre a 4ª Permutação Tática em Partida (`Montado + Supremo`):** No motor determinístico `SimulationWorld` e no modelador `Units3DModels._renderGaiaTitanHero3D`, Krag'Mora também pode permanecer montado sobre o *Behemoth Escama-Trovão* enquanto empunha o *Canhão Simbiótico "Coração de Gaia"*, combinando **`2030 HP`**, **`750 Escudo`** (`180 + 220 + 350`), **`5.00 cél./s`** e **`241.67 DPS`** em `360°`!

### 2.1. Tabela Comparativa Completa de Atributos dos Estados de Krag'Mora (`hero_gaia`)

| Atributo Técnico (`hero_gaia`) | 1. Estado Solo | 2. Estado Montado (`mnt_gaia`) | 3. Estado Supremo (`ult_gaia`) | Montado + Supremo (Em Jogo) |
| :--- | :---: | :---: | :---: | :---: |
| **Vida Máxima (`maxHp`)** | `1580` | `1580` | **`2030`** (`1580 + 450`) | **`2030`** (`1580 + 450`) |
| **Escudo Bioelétrico (`maxShield`)** | `180` | **`400`** (`180 + 220`) | **`530`** (`180 + 350`) | **`750`** (`180 + 220 + 350`) |
| **Vitalidade Total (`HP + Escudo`)** | `1760` | `1980` | `2560` | **`2780`** |
| **Defesa / Armadura (`armor`)** | `4` | `4` | `4` | `4` |
| **Dano por Disparo (`attackDamage`)** | `58` | `58` | **`145`** | **`145`** |
| **Cadência (`attackCooldownTicks`)** | `14 ticks` (`0.70 s`) | `14 ticks` (`0.70 s`) | **`12 ticks`** (`0.60 s`) | **`12 ticks`** (`0.60 s`) |
| **DPS Efetivo (`20Hz` Determinístico)** | `82.86 DPS` | `82.86 DPS` | **`241.67 DPS`** | **`241.67 DPS`** |
| **Alcance de Ataque (`attackRange`)** | `4.80 cél.` (`4800`) | `4.80 cél.` (`4800`) | **`8.50 cél.`** (`8500`) | **`8.50 cél.`** (`8500`) |
| **Raio de Dano em Área (`splashRadius`)** | `0.90 cél.` (`900`) | `0.90 cél.` (`900`) | **`2.70 cél.`** (`2700`) | **`2.70 cél.`** (`2700`) |
| **Velocidade (`moveSpeed`)** | `3.45 cél./s` (`3450`) | **`5.00 cél./s`** (`5002` • `+45%`) | `3.45 cél./s` (`3450`) | **`5.00 cél./s`** (`5002` • `+45%`) |
| **Campo de Visão (`sightRange`)** | `9.20 cél.` (`9200`) | `9.20 cél.` (`9200`) | **`10.00 cél.`** (`10000`) | **`10.00 cél.`** (`10000`) |
| **Raio de Colisão (`collisionRadius`)** | `0.72 cél.` (`720`) | `0.72 cél.` (`720`) | `0.72 cél.` (`720`) | `0.72 cél.` (`720`) |
| **Custo de Mana / Suprimento** | `300 Mana` / `2 Sup.` | `+155 Mana` (`mnt_gaia`) | `+380 Mana` (`ult_gaia`) | Simbiose Completa |
| **Cristais Exigidos / Criação** | `0💎` / `80 ticks` (`4.00 s`) | `1+💎` (`48 ticks` / `2.40 s`) | `3+💎` (`76 ticks` / `3.80 s`) | `3+💎` |
| **Projétil Disparado** | `prj_std_gaia` | `prj_std_gaia` | **`prj_ult_gaia`** | **`prj_ult_gaia`** |
| **Domínio & Regras (`RN-*`)** | Terrestre (`RN-001, 003, 008, 010`) | Terrestre (`RN-006`) | Terrestre (Solo & Ar `RN-010`) | Terrestre (Solo & Ar) |

---

## 3. Poderes Exclusivos de Krag'Mora (`Fome Evolutiva` & `Erupção Bio-Tectônica`)

### 3.1. Passiva Soberana — **`Fome Evolutiva` + *Ressonância da Mãe Feral* + *Florescimento Selvagem***

1. **Ressonância da Mãe Feral (`+2 Mana/s` por Cristal):** Enquanto Krag'Mora (`hero_gaia`) estiver vivo em campo, cada **Cristal Bio-Esmeralda Vivo (`str_crystal_gaia`)** concluído canaliza **`+2 Mana/s` extras** (`14 + 2 = 16 Mana/s` por Santuário plugado).
2. **Metabolismo Celular Basal (`+9 HP/s` Global):** Toda unidade e estrutura viva concluída da Prole Senciente de Gaia-Feral regenera organicamente **`+9 HP/s`** em qualquer ponto do mapa (a maior regeneração orgânica basal entre as 6 facções).
3. **Malha de Florescimento Selvagem (`6.50 cél.` — `gaiaBioAuraMilliCells = 6500`):** Aliados concluídos num raio de **`6.50 células`** de **Krag'Mora (`hero_gaia`)** ou de qualquer **Cristal Bio-Esmeralda Vivo (`str_crystal_gaia`)** concluído recebem **`+6 HP/s` extras** (perfazendo **`+15 HP/s` totais**) e **`+3 Escudo/s` extras** de carapaça bioelétrica!

### 3.2. Poder Ativo (`Q`) — **`Erupção Bio-Tectônica`** (`gaia_bio_eruption`)

- **Tempo de Recarga (`abilityCooldownTicks`):** `250 ticks` (`12.50 s` a `20Hz`)
- **Raio de Ruptura Crustal (`abilityRadiusMilliCells`):** `5000 milli-cél.` (**`5.00 células`** — maior área tática terrestre)
- **Fórmulas Exatas em Ponto Fixo (`SimulationWorld` — `Fix32` Q16.16):**
  Seja $C = \min(\text{Cristais Plugados}, 4) \in \{0, 1, 2, 3, 4\}$ (`maxGaiaResonanceCrystalBonus = 4`) e $U \in \{0, 1\}$ o indicador de sobrecarga vulcânica quando Krag'Mora empunha o *Canhão Simbiótico "Coração de Gaia"* (`heroUltimateEquipped != 0`):
  - **Dano Bio-Vulcânico em Inimigos:** $\text{Dano}(C, U) = 152 + 12C + 36U$
  - **Cura Celular Profunda em Aliados (`HP`):** $\text{Cura}_{\text{HP}}(C, U) = 240 + 20C + 45U$
  - **Recarga de Escudo Bioelétrico Aliado:** $\text{Cura}_{\text{Escudo}}(C, U) = 120 + 16C + 30U$
  - **Instinto Alfa Telepático (Aliados):** Reduz instantaneamente em **`25%`** a recarga atual de disparo (`cooldownTicks = (cooldownTicks * 3) ~/ 4`) de todas as unidades e estruturas aliadas concluídas (`cooldownTicks > 1`) dentro das `5.00 células`.
  - **Entorpecimento Neuro-Ácido (Inimigos):** Incrusta esporos ácidos nas armas inimigas atingidas, somando **`+30 ticks` (`+1.50 s`)** ao `cooldownTicks` com teto determinístico justo em `attackCooldownTicks + 45 ticks` (impedindo travamento infinito).
  - **Sifão de Biomassa Vital (Auto-Cura para Krag'Mora):** Krag'Mora drena **`+40 HP` por inimigo atingido** até o limite de 4 alvos (**`+40` a `+160 HP` instantâneos**), respeitando `maxHp`.

| Escalonamento por Cristais Bio-Ressonantes | `0💎` | `1💎` | `2💎` | `3💎` | `4+💎` | `3💎` + *Coração de Gaia* | `4+💎` + *Coração de Gaia* |
| :--- | :---: | :---: | :---: | :---: | :---: | :---: | :---: |
| **Dano Bio-Vulcânico (`5.00 cél.`)** | `152` | `164` | `176` | `188` | `200` | `224` | **`236`** |
| **Cura Profunda de HP Aliado** | `+240` | `+260` | `+280` | `+300` | `+320` | `+345` | **`+365`** |
| **Restauração de Escudo Aliado** | `+120` | `+136` | `+152` | `+168` | `+184` | `+198` | **`+214`** |
| **Instinto Alfa (Armas Aliadas)** | `-25% CD` | `-25% CD` | `-25% CD` | `-25% CD` | `-25% CD` | `-25% CD` | **`-25% CD`** |
| **Entorpecimento Neuro-Ácido (Inimigos)** | `+30 ticks` | `+30 ticks` | `+30 ticks` | `+30 ticks` | `+30 ticks` | `+30 ticks` | **`+30 ticks`** (teto `CD+45`) |
| **Sifão de Biomassa p/ Krag'Mora** | `+40..+160 HP` | `+40..+160 HP` | `+40..+160 HP` | `+40..+160 HP` | `+40..+160 HP` | `+40..+160 HP` | **`+40..+160 HP`** |

---

## 4. Catálogo Individual Completo — Tropas, Estruturas, Cristal, Arma Suprema e Projéteis (`v4.4.0` • `#b1f361fa`)

> **Regra Canônica de Mitigação (`RN-005`):** Todo impacto é absorvido primeiramente `1:1` pelo **Escudo Bioelétrico (`maxShield`)**; o dano excedente aplicado à **Vida (`HP`)** é reduzido pela **Armadura (`armor`)** segundo `danoFinal = max(1, danoExcedente - armor)`. Todos os cálculos de tempo e DPS obedecem à simulação determinística de **`20 ticks/s`** (`1 tick = 50 ms`).

---

### 4.1. `bld_gaia` — **Simbionte Construtor Larva-Mestre**

![Simbionte Construtor Larva-Mestre](../REFERENCIAS/personagens_e_tropas/krag_mora_personagem/isolados/bld_gaia_larva_mestre.png)

- **História & Origem Biológica:** Coleóptero-simbionte hexápode gestado nas lagoas amnióticas da *Catedral-Ninho Bio-Gênese*. Seu pronoto dividido em quitina verde-esmeralda polida protege gânglios construtores capazes de tecer ossos calcificados e raízes condutoras em segundos, enquanto seu volumoso abdômen translúcido verde-limão armazena seiva pura de Mana sob pressão bioluminescente.
- **Papel Tático & Habilidades Especiais:** Engenheiro de expansão territorial e construção recursiva de frente (`1+💎`). Coleta Mana diretamente, ergue todas as 4 estruturas da facção (`str_crystal_gaia`, `bas_gaia`, `rea_gaia`, `wep_gaia`), acelera construções em andamento e incuba diretamente em campo `mon_gaia`, `mac_gaia` e `air_gaia` para sustentar cercos avançados.

| Atributo Técnico (`bld_gaia`) | Valor Canônico (`game_objects.json`) |
| :--- | :--- |
| **Categoria / Domínio / Cristais Necessários** | `harvester` (Construtor Especializado) • Terrestre • **`1+💎`** |
| **Vida (`maxHp`) / Escudo Bioelétrico (`maxShield`)** | `420 HP` / `120 Escudo` (`540` vitalidade total) |
| **Defesa / Armadura (`armor`)** | `1` (`-1` dano excedente por impacto; mín. `1`) |
| **Dano (`attackDamage`) / Cadência / DPS (`20Hz`)** | `14` dano • `18 ticks` (`0.90 s`) • **`15.56 DPS`** (`prj_std_gaia`) |
| **Alcance (`attackRange`) / *Splash* / Visão** | Ataque `3.50 cél.` (`3500`) • *Splash* `0.00 cél.` • Visão `6.80 cél.` (`6800`) |
| **Velocidade (`moveSpeed`) / Raio de Colisão** | **`3.80 cél./s`** (`3800`) • Colisão `0.48 cél.` (`480`) |
| **Custo de Mana / Geração / Capacidade de Coleta** | `100 Mana` • `0 Mana/s` • `harvestCapacity: 20` |
| **Suprimento (`supplyCost` / `supplyProvided`)** | Consome `1` / Provê `0` |
| **Tempo de Criação (`buildTicks`)** | `36 ticks` (**`1.80 s`**) — criado em `bas_gaia` e `rea_gaia` |
| **Constrói / Produz / Regras (`RN-*`)** | Constrói `str_crystal_gaia, bas_gaia, rea_gaia, wep_gaia` • Produz `mon_gaia, mac_gaia, air_gaia` • `RN-002, RN-004` |

---

### 4.2. `mnt_gaia` — **Behemoth Escama-Trovão**

![Behemoth Escama-Trovão](../REFERENCIAS/personagens_e_tropas/krag_mora_personagem/isolados/mnt_gaia_behemoth_escama_trovao.png)

- **História & Origem Biológica:** Colosso quadrúpede encouraçado descendente da megafauna litosférica dos cânions de basalto. Suas placas dorsais sobrepostas em azul-petróleo e esmeralda funcionam como capacitores piezoelétricos naturais coroados por espinhos cristalinos ciano-elétricos, enquanto sua cauda articulada termina numa maça óssea cravejada de cristais condutores capaz de estilhaçar blindagens pesadas.
- **Papel Tático & Habilidades Especiais:** Montaria Única terrestre (`1+💎`, `isFlying: false`) invocada diretamente por Krag'Mora. Pode lutar autonomamente como batedor pesado de alta velocidade (`5.20 cél./s`, `76.67 DPS`) ou fundir-se neuralmente ao dorso de Krag'Mora (`RN-006`), concedendo ao Soberano **`+45%` de velocidade (`5.00 cél./s`)** e **`+220` de Escudo Bioelétrico**.

| Atributo Técnico (`mnt_gaia`) | Valor Canônico (`game_objects.json`) |
| :--- | :--- |
| **Categoria / Domínio / Cristais Necessários** | `mount` (Montaria Única Terrestre • `isFlying: false`) • **`1+💎`** |
| **Vida (`maxHp`) / Escudo Bioelétrico (`maxShield`)** | `820 HP` / `120 Escudo` (`940` vitalidade total; concede `+220` escudo acoplado) |
| **Defesa / Armadura (`armor`)** | `2` (`-2` dano excedente por impacto; mín. `1`) |
| **Dano (`attackDamage`) / Cadência / DPS (`20Hz`)** | `46` dano • `12 ticks` (`0.60 s`) • **`76.67 DPS`** (`prj_std_gaia`) |
| **Alcance (`attackRange`) / *Splash* / Visão** | Ataque `5.20 cél.` (`5200`) • *Splash* `0.00 cél.` • Visão `8.80 cél.` (`8800`) |
| **Velocidade (`moveSpeed`) / Raio de Colisão** | **`5.20 cél./s`** (`5200`) • Colisão `0.58 cél.` (`580`) |
| **Custo de Mana / Geração de Mana** | `155 Mana` • `0 Mana/s` |
| **Suprimento (`supplyCost` / `supplyProvided`)** | Consome `2` / Provê `0` |
| **Tempo de Criação (`buildTicks`) & Regras** | `48 ticks` (**`2.40 s`**) — invocado por `hero_gaia` • `RN-006` |

---

### 4.3. `mon_gaia` — **Carnifex Dracônico Esmeralda**

![Carnifex Dracônico Esmeralda](../REFERENCIAS/personagens_e_tropas/krag_mora_personagem/isolados/mon_gaia_carnifex_draconico.png)

- **História & Origem Biológica:** Predador alfa terópode-dracônico selecionado pelas matilhas sinápticas da selva profunda. Corre sobre pernas traseiras digitígradas de três segmentos impulsionadas por tendões elásticos, estabiliza curvas bruscas com sua longa cauda em S e dilacera esquadrões mecanizados com seis garras falciformes banhadas em saliva neuro-ácida incandescente.
- **Papel Tático & Habilidades Especiais:** Tropa de choque rápida e caçador territorial de início/meio de jogo (`1+💎`). Com `690 HP`, `armor: 3` e regeneração de até `+15 HP/s` na malha de *Florescimento Selvagem*, vence trocas prolongadas contra infantarias cibernéticas e sentinelas rivais, podendo ser gerado simultaneamente por `hero_gaia`, `bas_gaia` e `bld_gaia`.

| Atributo Técnico (`mon_gaia`) | Valor Canônico (`game_objects.json`) |
| :--- | :--- |
| **Categoria / Domínio / Cristais Necessários** | `monster` (Monstro Único de Escaramuça) • Terrestre • **`1+💎`** |
| **Vida (`maxHp`) / Escudo Bioelétrico (`maxShield`)** | `690 HP` / `90 Escudo` (`780` vitalidade total) |
| **Defesa / Armadura (`armor`)** | `3` (`-3` dano excedente por impacto; mín. `1`) |
| **Dano (`attackDamage`) / Cadência / DPS (`20Hz`)** | `44` dano • `14 ticks` (`0.70 s`) • **`62.86 DPS`** (`prj_std_gaia`) |
| **Alcance (`attackRange`) / *Splash* / Visão** | Ataque `4.40 cél.` (`4400`) • *Splash* `0.00 cél.` • Visão `7.40 cél.` (`7400`) |
| **Velocidade (`moveSpeed`) / Raio de Colisão** | **`3.95 cél./s`** (`3950`) • Colisão `0.56 cél.` (`560`) |
| **Custo de Mana / Geração de Mana** | `145 Mana` • `0 Mana/s` |
| **Suprimento (`supplyCost` / `supplyProvided`)** | Consome `2` / Provê `0` |
| **Tempo de Criação (`buildTicks`) & Regras** | `44 ticks` (**`2.20 s`**) — criado por `hero_gaia`, `bas_gaia`, `bld_gaia` • `RN-007` |

---

### 4.4. `mac_gaia` — **Morteiro Vivo Carapaça-Titã**

![Morteiro Vivo Carapaça-Titã](../REFERENCIAS/personagens_e_tropas/krag_mora_personagem/isolados/mac_gaia_morteiro_carapaca_tita.png)

- **História & Origem Biológica:** Besta de cerco quadrúpede revestida por uma cúpula octogonal de quitina abissal cravejada de bolsas pressurizadas de plasma esmeralda. No topo de sua couraça ferve uma gola vulcânica âmbar-laranja que alimenta, por contrações peristálticas, um longo tubo ósseo-metálico anelado capaz de girar `360°` independentemente do chassi.
- **Papel Tático & Habilidades Especiais:** Artilharia pesada viva de longo alcance (`8.30 células`, `2+💎`) e demolição em área (`splashRadius: 2.35 células`). Ideal para desmantelar linhas de torres defensivas, quebrar gargalos na Ponte Aço-Fotônica e punir aglomerações inimigas enquanto absorve fogo pesado com `1120 HP`, `150 Escudo` e `armor: 4`.

| Atributo Técnico (`mac_gaia`) | Valor Canônico (`game_objects.json`) |
| :--- | :--- |
| **Categoria / Domínio / Cristais Necessários** | `machine` (Máquina Viva Pesada de Cerco `360°`) • Terrestre • **`2+💎`** |
| **Vida (`maxHp`) / Escudo Bioelétrico (`maxShield`)** | `1120 HP` / `150 Escudo` (`1270` vitalidade total) |
| **Defesa / Armadura (`armor`)** | `4` (`-4` dano excedente por impacto; mín. `1`) |
| **Dano (`attackDamage`) / Cadência / DPS (`20Hz`)** | `84` dano • `22 ticks` (`1.10 s`) • **`76.36 DPS`** em área (`prj_std_gaia`) |
| **Alcance (`attackRange`) / *Splash* / Visão** | Ataque **`8.30 cél.`** (`8300`) • *Splash* **`2.35 cél.`** (`2350`) • Visão `8.60 cél.` (`8600`) |
| **Velocidade (`moveSpeed`) / Raio de Colisão** | `2.40 cél./s` (`2400`) • Colisão `0.76 cél.` (`760`) |
| **Custo de Mana / Geração de Mana** | `240 Mana` • `0 Mana/s` |
| **Suprimento (`supplyCost` / `supplyProvided`)** | Consome `3` / Provê `0` |
| **Tempo de Criação (`buildTicks`) & Regras** | `64 ticks` (**`3.20 s`**) — criado por `hero_gaia, bas_gaia, rea_gaia, bld_gaia` • `RN-007, RN-009` |

---

### 4.5. `air_gaia` — **Wyvern Bio-Elétrico Trovão-Verde**

![Wyvern Bio-Elétrico Trovão-Verde](../REFERENCIAS/personagens_e_tropas/krag_mora_personagem/isolados/air_gaia_wyvern_trovao_verde.png)

- **História & Origem Biológica:** Dragão alado senciente incubado sob arcos voltaicos nas *Abóbadas Trovão-Vivo*. Suas vastas membranas alares verde-limão funcionam como velas eletrostáticas estendidas por três falanges ósseas e esporões faiscantes nos cotovelos, canalizando tempestades atmosféricas diretamente para a garganta luminosa que cospe descargas bioelétricas bifurcadas.
- **Papel Tático & Habilidades Especiais:** Supremacia aérea rápida (`5.10 cél./s`, `isFlying: true`, `2+💎`). Ignora completamente escarpas rochosas, pontes bloqueadas e as Bacias Hiper-Cristalinas (`obs_crystal_water`), flanqueando coletores e artilharias inimigas com alto DPS em área (`85.33 DPS`, `splashRadius: 1.30 cél.`).

| Atributo Técnico (`air_gaia`) | Valor Canônico (`game_objects.json`) |
| :--- | :--- |
| **Categoria / Domínio / Cristais Necessários** | `aircraft` (Criatura Aérea Alada • `isFlying: true`) • Aéreo • **`2+💎`** |
| **Vida (`maxHp`) / Escudo Bioelétrico (`maxShield`)** | `860 HP` / `140 Escudo` (`1000` vitalidade total) |
| **Defesa / Armadura (`armor`)** | `3` (`-3` dano excedente por impacto; mín. `1`) |
| **Dano (`attackDamage`) / Cadência / DPS (`20Hz`)** | `64` dano • `15 ticks` (`0.75 s`) • **`85.33 DPS`** em área (`prj_std_gaia`) |
| **Alcance (`attackRange`) / *Splash* / Visão** | Ataque `6.40 cél.` (`6400`) • *Splash* **`1.30 cél.`** (`1300`) • Visão `8.90 cél.` (`8900`) |
| **Velocidade (`moveSpeed`) / Raio de Colisão** | **`5.10 cél./s`** (`5100`) • Colisão `0.64 cél.` (`640`) |
| **Custo de Mana / Geração de Mana** | `215 Mana` • `0 Mana/s` |
| **Suprimento (`supplyCost` / `supplyProvided`)** | Consome `3` / Provê `0` |
| **Tempo de Criação (`buildTicks`) & Regras** | `56 ticks` (**`2.80 s`**) — criado por `hero_gaia, bas_gaia, rea_gaia, bld_gaia` • `RN-007, RN-009` |

---

### 4.6. `ult_gaia` — **Canhão Simbiótico "Coração de Gaia"**

![Canhão Simbiótico "Coração de Gaia"](../REFERENCIAS/personagens_e_tropas/krag_mora_personagem/isolados/ult_gaia_coracao_de_gaia.png)

- **História & Origem Biológica:** O ápice evolutivo da biotecnologia planetária de 3021: um coração cristalino esmeralda-âmbar vivo, bombeando magma bio-ácido através de duas câmaras arteriais protegidas por quatro arcos de costelas curvas de marfim fóssil e dois canos paralelos de osso-quitina. Só desperta quando ao menos 3 Santuários de Cristal ressoam em uníssono com Krag'Mora.
- **Papel Tático & Habilidades Especiais:** Arma Suprema Soberana (`3+💎`, `RN-010`). Ao concluir sua gestação (`76 ticks` / `3.80 s`), funde-se permanentemente ao braço direito de Krag'Mora (`heroUltimateEquipped = 1`), somando **`+450 HP`**, **`+350 Escudo`**, elevando o disparo para **`145` de dano** a **`8.50 células`** com **`2.70 células` de *splash*** (`241.67 DPS` via `prj_ult_gaia`) e destravando a sobrecarga vulcânica máxima da *Erupção Bio-Tectônica*!

| Atributo Técnico (`ult_gaia`) | Valor Canônico (`game_objects.json`) |
| :--- | :--- |
| **Categoria / Domínio / Cristais Necessários** | `ultimateWeapon` (Arma Suprema Simbiótica) • Acoplamento Soberano • **`3+💎`** |
| **Bônus Vital ao Soberano (`maxHp` / `maxShield`)** | **`+450 HP`** / **`+350 Escudo`** (`armor: 2` como relíquia isolada) |
| **Dano (`attackDamage`) / Cadência / DPS (`20Hz`)** | **`145` dano** • `12 ticks` (`0.60 s`) • **`241.67 DPS`** cataclísmico (`prj_ult_gaia`) |
| **Alcance (`attackRange`) / *Splash* / Visão** | Ataque **`8.50 cél.`** (`8500`) • *Splash* **`2.70 cél.`** (`2700`) • Visão **`10.00 cél.`** (`10000`) |
| **Custo de Mana / Suprimento** | `380 Mana` • `0` Suprimento |
| **Tempo de Criação (`buildTicks`) & Regras** | `76 ticks` (**`3.80 s`**) — forjado exclusivamente por `hero_gaia` • `RN-010` |

---

### 4.7. `bas_gaia` — **Catedral-Ninho Bio-Gênese**

![Catedral-Ninho Bio-Gênese](../REFERENCIAS/personagens_e_tropas/krag_mora_personagem/isolados/bas_gaia_catedral_ninho.png)

- **História & Origem Biológica:** Cidadela-matriz viva erguida sobre terraços circulares de rocha musgosa e pedra-marfim, ancorada no subsolo por raízes negras sulcadas pelas veias ciano-esmeralda das *TerraVeins*. Dez chifres-catedral curvos de marfim protegem a lagoa central de fluido bio-gênico azul-turquesa onde levita o orbe embrionário de comando telepático.
- **Papel Tático & Habilidades Especiais:** Base Principal Soberana (`isMainBase: true`, `isResourceDropoff: true`, `0💎`). Possui o maior `maxHp` estrutural do jogo (`1850 HP` + `420 Escudo`, `armor: 4`), gera **`+6 Mana/s`** basais, fornece **`+16` de suprimento**, autodefende-se contra incursores (`28.89 DPS`) e incuba `bld_gaia`, `mon_gaia`, `mac_gaia`, `air_gaia` e a ressurreição de `hero_gaia`.

| Atributo Técnico (`bas_gaia`) | Valor Canônico (`game_objects.json`) |
| :--- | :--- |
| **Categoria / Domínio / Cristais Necessários** | `structure` (`isMainBase: true`, `isResourceDropoff: true`) • **`0💎`** |
| **Vida (`maxHp`) / Escudo Bioelétrico (`maxShield`)** | **`1850 HP`** / `420 Escudo` (`2270` vitalidade total) |
| **Defesa / Armadura (`armor`)** | `4` (`-4` dano excedente por impacto; mín. `1`) |
| **Autodefesa (`attackDamage` / Cadência / DPS)** | `26` dano • `18 ticks` (`0.90 s`) • **`28.89 DPS`** (`prj_std_gaia`) |
| **Alcance (`attackRange`) / Visão / Colisão** | Ataque `6.50 cél.` (`6500`) • Visão `9.80 cél.` (`9800`) • Colisão `1.55 cél.` (`1550`) |
| **Custo de Mana / Geração de Mana (`manaPerSec`)** | `320 Mana` • **`+6 Mana/s`** |
| **Suprimento Provido (`supplyProvided`)** | **`+16`** |
| **Tempo de Criação (`buildTicks`) & Produção** | `110 ticks` (**`5.50 s`**) • Produz `bld_gaia, mon_gaia, mac_gaia, air_gaia, hero_gaia` • `RN-002, RN-004` |

---

### 4.8. `rea_gaia` — **Abóbada Incubadora Trovão-Vivo**

![Abóbada Incubadora Trovão-Vivo](../REFERENCIAS/personagens_e_tropas/krag_mora_personagem/isolados/rea_gaia_abobada_incubadora.png)

- **História & Origem Biológica:** Complexo bio-arquitetônico formado por duas abóbadas gêmeas translúcidas verde-esmeralda em formato de túnel, abraçadas externamente por espessas costelas arqueadas de marfim fóssil. Entre as cristas das duas cúpulas saltam arcos contínuos de relâmpagos ciano-esmeralda que oxigenam os casulos de *Wyverns* e *Carapaças-Titã*.
- **Papel Tático & Habilidades Especiais:** Usina bioelétrica, ponto avançado de entrega de Mana (`isResourceDropoff: true`) e hangar pesado (`1+💎`). Gera **`+9 Mana/s`**, expande o teto populacional em **`+10` de suprimento**, dispara espinhos defensivos (`20.00 DPS`) e acelera a produção paralela de `bld_gaia`, `mac_gaia` e `air_gaia`.

| Atributo Técnico (`rea_gaia`) | Valor Canônico (`game_objects.json`) |
| :--- | :--- |
| **Categoria / Domínio / Cristais Necessários** | `structure` (Usina-Hangar • `isResourceDropoff: true`) • **`1+💎`** |
| **Vida (`maxHp`) / Escudo Bioelétrico (`maxShield`)** | `1320 HP` / `320 Escudo` (`1640` vitalidade total) |
| **Defesa / Armadura (`armor`)** | `3` (`-3` dano excedente por impacto; mín. `1`) |
| **Autodefesa (`attackDamage` / Cadência / DPS)** | `20` dano • `20 ticks` (`1.00 s`) • **`20.00 DPS`** (`prj_std_gaia`) |
| **Alcance (`attackRange`) / Visão / Colisão** | Ataque `6.00 cél.` (`6000`) • Visão `8.80 cél.` (`8800`) • Colisão `1.32 cél.` (`1320`) |
| **Custo de Mana / Geração de Mana (`manaPerSec`)** | `195 Mana` • **`+9 Mana/s`** |
| **Suprimento Provido (`supplyProvided`)** | **`+10`** |
| **Tempo de Criação (`buildTicks`) & Produção** | `70 ticks` (**`3.50 s`**) • Produz `bld_gaia, mac_gaia, air_gaia` • `RN-002, RN-004` |

---

### 4.9. `str_crystal_gaia` — **Cristal Bio-Esmeralda Vivo**

![Cristal Bio-Esmeralda Vivo](../REFERENCIAS/personagens_e_tropas/krag_mora_personagem/isolados/str_crystal_gaia_bio_esmeralda.png)

- **História & Origem Biológica:** Simbionte mineral-orgânico enraizado diretamente sobre um Santuário das *TerraVeins* (`res_terravein_node`) por quatro garras arqueadas de marfim percorridas por descargas verde-limão. Sobre seu cálice ósseo levita um cristal icosaédrico/octaédrico bio-esmeralda vivo envolto em arcos voltaicos contínuos.
- **Papel Tático & Habilidades Especiais:** Pilar econômico, tecnológico e regenerativo da facção (`isEnergyCrystal: true`, `0💎`). Cada unidade concluída:
  1. Canaliza **`+14 Mana/s`** (elevado para **`+16 Mana/s`** com a *Ressonância da Mãe Feral* enquanto Krag'Mora vive!);
  2. Provê **`+6` de suprimento** e eleva o patamar tecnológico de Cristais (`1+`, `2+`, `3+`, `4+`);
  3. Irradia num raio de **`6.50 células`** a malha de ***Florescimento Selvagem*** (**`+15 HP/s` totais** e **`+3 Escudo/s`** para todos os aliados próximos!).

| Atributo Técnico (`str_crystal_gaia`) | Valor Canônico (`game_objects.json`) |
| :--- | :--- |
| **Categoria / Domínio / Cristais Necessários** | `structure` (`isEnergyCrystal: true`, plugado em `res_terravein_node`) • **`0💎`** |
| **Vida (`maxHp`) / Escudo Bioelétrico (`maxShield`)** | `820 HP` / `260 Escudo` (`1080` vitalidade total) |
| **Defesa / Armadura (`armor`)** | `2` (`-2` dano excedente por impacto; mín. `1`) |
| **Visão (`sightRange`) / Raio de Colisão** | Visão `7.60 cél.` (`7600`) • Colisão `1.05 cél.` (`1050`) • Aura `6.50 cél.` |
| **Custo de Mana / Geração de Mana (`manaPerSec`)** | `110 Mana` • **`+14 Mana/s`** (**`+16 Mana/s`** com Krag'Mora vivo!) |
| **Suprimento Provido (`supplyProvided`)** | **`+6`** |
| **Tempo de Criação (`buildTicks`) & Regras** | `46 ticks` (**`2.30 s`**) — erguido por `hero_gaia` ou `bld_gaia` • `RN-001, RN-002` |

---

### 4.10. `wep_gaia` — **Espinho Cuspidor Neuro-Ácido**

![Espinho Cuspidor Neuro-Ácido](../REFERENCIAS/personagens_e_tropas/krag_mora_personagem/isolados/wep_gaia_espinho_neuro_acido.png)

- **História & Origem Biológica:** Sentinela ofídica-quitinosa ancorada no solo por quatro esporões de marfim fóssil e alimentada por três grandes bolsas globulares translúcidas de neuro-ácido verde-limão. De seu colar ósseo emerge um pescoço serpentino em S capaz de girar `360°`, coroado por uma cabeça encapuzada de olhos rubi-âmbar e mandíbulas triplas cravejadas de presas curvas.
- **Papel Tático & Habilidades Especiais:** Torre tática antiterrestre e antiaérea de resposta rápida (`1+💎`). Protege Santuários de Cristal (especialmente o `Cor-Nexus` central) contra enxames e esquadrões aéreos graças ao seu alcance de `7.80 células`, `60.00 DPS` com dano em área (`0.95 cél.`), `+2` de suprimento extra e regeneração acelerada quando erguida junto a um `str_crystal_gaia`.

| Atributo Técnico (`wep_gaia`) | Valor Canônico (`game_objects.json`) |
| :--- | :--- |
| **Categoria / Domínio / Cristais Necessários** | `structure` (Torre Tática `360°` Solo & Ar) • Estacionária • **`1+💎`** |
| **Vida (`maxHp`) / Escudo Bioelétrico (`maxShield`)** | `780 HP` / `240 Escudo` (`1020` vitalidade total) |
| **Defesa / Armadura (`armor`)** | `3` (`-3` dano excedente por impacto; mín. `1`) |
| **Dano (`attackDamage`) / Cadência / DPS (`20Hz`)** | `42` dano • `14 ticks` (`0.70 s`) • **`60.00 DPS`** em área (`prj_std_gaia`) |
| **Alcance (`attackRange`) / *Splash* / Visão** | Ataque `7.80 cél.` (`7800`) • *Splash* `0.95 cél.` (`950`) • Visão `8.50 cél.` (`8500`) |
| **Custo de Mana / Suprimento Provido** | `135 Mana` • Provê **`+2`** de suprimento |
| **Tempo de Criação (`buildTicks`) & Regras** | `46 ticks` (**`2.30 s`**) — erguida por `hero_gaia` ou `bld_gaia` • `RN-004` |

---

### 4.11. `prj_std_gaia` — **Espinho Bio-Elétrico Neuro-Ácido**

![Espinho Bio-Elétrico Neuro-Ácido](../REFERENCIAS/personagens_e_tropas/krag_mora_personagem/isolados/prj_std_gaia_espinho.png)

- **História & Origem Biológica:** Dardo cristalino farpado em esmeralda bioluminescente engastado sobre uma base cônica de marfim osteodérmico. É expelido por contração muscular-voltaica por Krag'Mora (estados Solo e Montado) e pelas criaturas e estruturas armadas da Prole Senciente, liberando plasma corrosivo no impacto.

| Atributo Técnico (`prj_std_gaia`) | Valor Canônico (`game_objects.json`) |
| :--- | :--- |
| **Categoria / Emissores** | `projectile` • `hero_gaia` (Solo/Montado), `bld_gaia, mnt_gaia, mon_gaia, mac_gaia, air_gaia, bas_gaia, rea_gaia, wep_gaia` |
| **Velocidade Balística (`moveSpeed`)** | **`16.00 cél./s`** (`16000 milli-cél./s`) |
| **Raio de Colisão (`collisionRadius`) & Regras** | `0.15 cél.` (`150 milli-cél.`) • Herda dano/*splash* do emissor (`RN-005`) |

---

### 4.12. `prj_ult_gaia` — **Meteoro Bio-Vulcânico "Coração de Gaia"**

![Meteoro Bio-Vulcânico "Coração de Gaia"](../REFERENCIAS/personagens_e_tropas/krag_mora_personagem/isolados/prj_ult_gaia_meteoro.png)

- **História & Origem Biológica:** Bólido incandescente de basalto fundido, magma âmbar-dourado e filamentos das *TerraVeins* verdes, expelido pelos dois canos paralelos do *Canhão Simbiótico "Coração de Gaia"*. Ao atingir o solo ou aeronaves inimigas, detona numa onda termobárica bio-vulcânica de `2.70 células` de raio.

| Atributo Técnico (`prj_ult_gaia`) | Valor Canônico (`game_objects.json`) |
| :--- | :--- |
| **Categoria / Emissor Exclusivo** | `projectile` (Munição Suprema) • `hero_gaia` equipado com `ult_gaia` |
| **Velocidade Balística (`moveSpeed`)** | **`18.50 cél./s`** (`18500 milli-cél./s`) |
| **Dano Herdado / Raio de *Splash*** | **`145` dano** por impacto • **`2.70 células`** (`2700 milli-cél.`) |
| **Raio de Colisão (`collisionRadius`) & Regras** | `0.30 cél.` (`300 milli-cél.`) • Atinge Solo & Ar (`RN-005, RN-010`) |

---

## 5. Sinergia Estratégica de Escalada (`0💎` → `4+💎`) no Vale da Singularidade Viva

1. **Abertura Bio-Ressonante (`0💎` → `1💎`, `0:00–1:15`):** Krag'Mora avança imediatamente para plugar o primeiro `str_crystal_gaia` no Santuário adjacente (`+16 Mana/s` com *Ressonância da Mãe Feral*), enquanto a `bas_gaia` desperta o primeiro `bld_gaia` (`1.80 s`).
2. **Domínio Territorial e Mobilidade Alfa (`1+💎`, `1:15–2:30`):** Krag'Mora invoca `mnt_gaia` (*Behemoth Escama-Trovão*) para atingir `5.00 cél./s` e `400 Escudo`, liderando matilhas de `mon_gaia` (*Carnifex*) e plantando pares `str_crystal_gaia` + `wep_gaia` nos Santuários de flanco sob regeneração contínua de `+15 HP/s`.
3. **Cerco Vulcânico e Céus Bioelétricos (`2+💎`, `2:30–4:00`):** Com `rea_gaia` ativa (`+9 Mana/s`, `+10 Sup.`), a Prole combina `mac_gaia` (`8.30` alcance, `2.35` *splash*) na retaguarda com enxames de `air_gaia` (*Wyvern Trovão-Verde*) cruzando as Bacias Hiper-Cristalinas.
4. **Convergência no `Cor-Nexus` `(32, 21)` (`3+💎` → `4+💎`):** Ao assegurar o 3º Cristal, Krag'Mora gesta `ult_gaia` (*Canhão Simbiótico "Coração de Gaia"*), saltando para `2030 HP`, `241.67 DPS` em área e *Erupção Bio-Tectônica* sobrecarregada (`236` dano / `+365 HP` / `+214 Escudo` em `5.00 células`), tornando a tomada da Ponte Aço-Fotônica praticamente inexpugnável.

---

## Expansão de Arsenal, +3 Novas Construções & Fichas Ilustradas (`v5.6.0+33`)

### +3 Novas Construções Geradoras de Tropas Desbloqueadas por Cristais — Prole Senciente Gaia-Feral (Krag'Mora)
![Novas Construções Geradoras de Tropas — Prole Senciente Gaia-Feral (Krag'Mora)](./assets/arsenal/structures_v560_gaia.png)

### Fichas Ilustradas de Todas as Tropas (HP, Escudo, Dano, Disparo & Poderes `[W][E][R]`)
![Fichas Ilustradas das Tropas — Prole Senciente Gaia-Feral (Krag'Mora)](./assets/arsenal/troop_cards_v560_gaia.png)

### Progressão de Danos por HP & Estado Permanente no Mapa (`0 HP`)
![Matriz de Danos por HP — Prole Senciente Gaia-Feral (Krag'Mora)](./assets/destruction/hp_damage_matrix_gaia.png)

---

## Muro Defensivo Exclusivo (`v5.7.0+34`) — Espinhaço Quitinoso Vivo (`wal_gaia`)

- **Atributos Canônicos:** `36 Mana • 680 HP • 0 Escudo • Armadura 5` (`0 Cristais` necessários • atalho `[B]` → `[G]` • segure `Shift` para cerco contínuo).
- **Arquitetura 3D & Colisão:** Costelas entrelaçadas de carapaça óssea com cristas chifrudas, raízes musgosas e nódulos bioluminescentes esmeralda. Auto-conecta visualmente com muros adjacentes e bloqueia unidades terrestres inimigas em `Fix32`.
- **5 Fases de Destruição por HP:** `100%–75%` Íntegro → `74%–50%` Fissurado → `49%–25%` Rompido (fumaça) → `24%–1%` Crítico (chamas) → `0%` Ruína.

![Os 6 Muros Defensivos Exclusivos — v5.7.0](./assets/sovereign_walls_v570.png)

![Fases Progressivas de Destruição dos Muros por HP — v5.7.0](./assets/sovereign_walls_damage_stages_v570.png)


---

## 🎬 Evolução Blender `3.6.23` 3D PBR & Cinemática `60–144 FPS` (`v5.9.0+37`)

- **Pipeline 3D Oficial:** [`tool/blender_build_sovereign_heroes_v590.py`](../tool/blender_build_sovereign_heroes_v590.py) → [`assets/atlases/heroes_v590/hero_gaia_sheet.png`](../assets/atlases/heroes_v590/hero_gaia_sheet.png) (`15×8 @ 128px` EEVEE PBR RGBA) com crânio dracônico marfim, chifres/garras esmeralda, núcleo âmbar e cauda S articulada em 3 segmentos.
- **Locomoção, Construção & `[Q]`:** Passo titânico sincronizado à distância percorrida (`ds`), bio-construção com ambas as garras (`Hand.L`/`Hand.R`) e impacto sísmico `[Q]` com chicoteamento de cauda.
- **Prancha de Auditoria Visual (`v5.9.0+37`):** ![Auditoria Blender 3D Soberanos v5.9.0](./assets/sovereign_heroes_blender_360_and_actions_v590.png)

---

## Atualização `v6.0.0+38` — Novas Super-Armas, Dragões Apex Blender 3D & 4 Vozes de Estúdio de Krag'Mora

- **Muro (`wal_gaia`)**, **Artilharia Bimodal (`wep_gaia_gorgon_spire`)** e **Super-Arma Subterrânea `1/1 MAX` (`ult_gaia_tectonic_heart`)** disponíveis diretamente em `bld_gaia` e `hero_gaia` via `TacticalArsenalWindow`.
- **2 Dragões Apex Exclusivos** invocáveis pelo Soberano `hero_gaia`: **`spc_gaia_ignis_dragon`** (Laser Vermelho Carmesim `#FF1744`, recargas `[W][E][R]` `14s/20s/26s`) e **`spc_gaia_abyssal_drake`** (Meteoros de Fogo Quasar Preto & Roxo `#090414`/`#9333EA`, recargas `[W][E][R]` `12s/18s/24s`).
- **4 Clipes de Voz de Estúdio (`pt-BR`, EBU R128 `-16 LUFS`)** integrados em `TacticalAudioService`.

| ID | Nome | Cristais | Mana | HP / Escudo | Dano | Alcance |
|---|---|---:|---:|---:|---:|---:|
| `wep_gaia_gorgon_spire` | **Obelisco Bio-Vulcânico "Gorgon-V"** | 2💎 | 420 | 2100 / 650 | 185 | 15.5 cél. |
| `ult_gaia_tectonic_heart` | **ULTIMATE: Coração Tectônico "Gaia-Ω"** | 1💎 | 650 | 3200 / 900 | 0 | 95.0 cél. |
| `spc_gaia_ignis_dragon` | **Arqui-Draco "Ignis-Feral IV"** | 2💎 | 340 | 1350 / 480 | 64 | 7.6 cél. |
| `spc_gaia_abyssal_drake` | **Draco-Abissal "Mora-III"** | 3💎 | 380 | 1520 / 560 | 86 | 8.2 cél. |

![Prancha Blender 3.6.23 — v6.0.0+38](./assets/v600_weapons_dragons_and_emergence_audit.png)

---

## Atualização `v6.1.0+39` — Remodelagem 3D Blender `3.6.23` (`bar_gaia`, `fac_gaia`, `hng_gaia`) & Muralha `wal_gaia` `1×1` Colada (Krag'Mora)

As 3 construções produtoras desbloqueadas por Cristais de **Krag'Mora** (`bar_gaia`, `fac_gaia` e `hng_gaia`) foram totalmente esculpidas e renderizadas em **Blender `3.6.23` EEVEE PBR** (estados *Idle* e *Ativo Produzindo*), integradas via `V610BlenderProducersRenderer` no mapa, ícones da matriz `Hold-[B]`, Menu Inicial e Códice. A muralha `wal_gaia` agora encaixa-se **colada a `1` célula de distância** (`minClear = 0.92 cél.`) com fusão contínua em 8 direções e pintura por arraste.

![Quartel, Fábrica e Hangar Blender 3.6.23 — Krag'Mora](./assets/arsenal/structures_v560_gaia.png)
