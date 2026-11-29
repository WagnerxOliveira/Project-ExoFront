# Catálogo Técnico Completo de Objetos do Jogo — Project ExoFront

> Este documento apresenta a **descrição técnica exaustiva de todos os 19 objetos oficiais** presentes no **Project ExoFront** (personagens/comandantes, unidades móveis, estruturas, depósitos de recursos, obstáculos físicos de terreno e projéteis), com **links rápidos de acesso** e referências diretas aos arquivos de código e dados.

**Navegação rápida:** [Voltar ao README](../README.md) • [Arquivo Fonte JSON (`assets/data/game_objects.json`)](../assets/data/game_objects.json) • [Motor de Simulação (`simulation_world.dart`)](../packages/exofront_core/lib/src/ecs/simulation_world.dart) • [Regras de Negócio](./BUSINESS_RULES.md)

**Integridade do Catálogo Atual (`v1.0.0`):** `checksumHex = 8cadb5a5` • **Total de Objetos:** `19`

---

## Índice de Acesso Rápido por Categoria

### Personagens / Comandantes Heróis (`commander`)
- [`hero_commander_kael` — Comandante Kael Voss (Égide-01)](#hero_commander_kael) *(Vanguarda Helion)*
- [`hero_matriarch_nyx` — Arconte-Matriz Nyx-09](#hero_matriarch_nyx) *(Coletivo Synapse)*

### Estruturas Físicas e Sedes (`structure`)
- [`cmd_bastion_vanguard` — Bastião Orbital MK-IV](#cmd_bastion_vanguard) *(Vanguarda Helion)*
- [`str_refinery_vanguard` — Refinaria Termo-Plasma](#str_refinery_vanguard) *(Vanguarda Helion)*
- [`str_barracks_vanguard` — Quartel de Exotrajados](#str_barracks_vanguard) *(Vanguarda Helion)*
- [`str_turret_aegis` — Torreta Sentinela Aegis](#str_turret_aegis) *(Vanguarda Helion)*
- [`cmd_nexus_synapse` — Núcleo Sináptico Primordial](#cmd_nexus_synapse) *(Coletivo Synapse)*
- [`str_spawner_synapse` — Câmara de Matriz Neural](#str_spawner_synapse) *(Coletivo Synapse)*

### Unidades Coletoras (`harvester`)
- [`unt_harvester_mule` — Sonda Extratora M.U.L.E.-7](#unt_harvester_mule) *(Vanguarda Helion)*
- [`unt_drone_worker` — Operário Quitinizado](#unt_drone_worker) *(Coletivo Synapse)*

### Infantaria Tática (`infantry`)
- [`unt_exo_trooper` — Fuzileiro Exo-Vanguarda](#unt_exo_trooper) *(Vanguarda Helion)*
- [`unt_blade_stalker` — Espreitador Lâmina](#unt_blade_stalker) *(Coletivo Synapse)*

### Veículos e Plataformas Blindadas (`armoredVehicle`)
- [`unt_sabre_tank` — Blindado Sabre-X2](#unt_sabre_tank) *(Vanguarda Helion)*
- [`unt_pulse_weaver` — Tecelão de Pulso Iônico](#unt_pulse_weaver) *(Coletivo Synapse)*

### Objetos Físicos Ambientais, Recursos e Terreno (`resourceNode` / `obstacle`)
- [`res_exocrystal_node` — Veio de Exocristal Bruto](#res_exocrystal_node) *(Recurso Primário)*
- [`res_plasma_geyser` — Fissura de Gás Íon-Plasma](#res_plasma_geyser) *(Recurso Secundário)*
- [`obs_basalt_monolith` — Monólito Basáltico Fraturado](#obs_basalt_monolith) *(Obstáculo Físico)*

### Objetos Gerais / Projéteis Físicos (`projectile`)
- [`prj_kinetic_lance` — Projétil Cinético Gauss](#prj_kinetic_lance) *(Vanguarda Helion)*
- [`prj_ion_orb` — Orbe Iônico Sináptico](#prj_ion_orb) *(Coletivo Synapse)*

---

## Como Ler as Medidas Técnicas Deste Catálogo

- **Ticks (`20 Hz`):** `20 ticks = 1 segundo real`. Portanto, `buildTicks = 100` equivale a `5,0 segundos`.
- **Milli-Cells (`1000 = 1 célula do mapa`):** Para manter precisão determinística inteira (`Fix32`), alcances, raios físicos de colisão e velocidades são expressos em milésimos de célula (`3800 milli-cells/s = 3,8 células por segundo`).

---

## 1. Personagens / Comandantes Heróis

<a id="hero_commander_kael"></a>
### `hero_commander_kael` — Comandante Kael Voss (Égide-01)
- **Facção:** Vanguarda Helion | **Categoria:** `commander`
- **Descrição Funcional:** Personagem herói de linha de frente da Vanguarda Helion. Opera o exotraje pesado Égide-01 com escudo regenerativo reforçado e canhão duplo cinético-plasma.
- **Atributos Técnicos:**
  - `HP`: `480` | `Escudo`: `220` | `Blindagem`: `3`
  - `Dano`: `34` | `Alcance`: `6,2 células` (`6200`) | `Recarga`: `14 ticks` (`0,70s`) | `Visão`: `8,8 células`
  - `Velocidade`: `3,6 células/s` (`3600`) | `Raio Físico`: `0,62 célula` (`620`)
  - `Custo`: `300 Exocristal` + `150 Plasma` | `Suprimento`: `3` | `Tempo`: `140 ticks` (`7,0s`)
  - `Projétil`: [`prj_kinetic_lance`](#prj_kinetic_lance) | `Regras`: `RN-004`, `RN-005`
- **Código/Dados:** [Definição JSON](../assets/data/game_objects.json) • [História do Personagem](./GAME_LORE.md)

<a id="hero_matriarch_nyx"></a>
### `hero_matriarch_nyx` — Arconte-Matriz Nyx-09
- **Facção:** Coletivo Synapse | **Categoria:** `commander`
- **Descrição Funcional:** Personagem comandante consciente do Coletivo Synapse no Setor Cinza. Combina alta velocidade de deslocamento, escudo iônico superior e feixe disruptor de longo alcance.
- **Atributos Técnicos:**
  - `HP`: `420` | `Escudo`: `290` | `Blindagem`: `2`
  - `Dano`: `33` | `Alcance`: `6,3 células` (`6300`) | `Recarga`: `14 ticks` (`0,70s`) | `Visão`: `8,8 células`
  - `Velocidade`: `3,9 células/s` (`3900`) | `Raio Físico`: `0,62 célula` (`620`)
  - `Custo`: `300 Exocristal` + `150 Plasma` | `Suprimento`: `3` | `Tempo`: `140 ticks` (`7,0s`)
  - `Projétil`: [`prj_ion_orb`](#prj_ion_orb) | `Regras`: `RN-004`, `RN-005`
- **Código/Dados:** [Definição JSON](../assets/data/game_objects.json) • [História da Personagem](./GAME_LORE.md)

---

## 2. Estruturas Físicas e Sedes

<a id="cmd_bastion_vanguard"></a>
### `cmd_bastion_vanguard` — Bastião Orbital MK-IV
- **Facção:** Vanguarda Helion | **Categoria:** `structure`
- **Descrição Funcional:** Estrutura sede principal da Vanguarda Helion. Recebe entregas de Exocristal e Íon-Plasma, fornece suprimento inicial e produz Sondas M.U.L.E.-7.
- **Atributos Técnicos:**
  - `HP`: `1500` | `Escudo`: `300` | `Blindagem`: `3` | `Raio Físico`: `1,60 célula` (`1600` — bloqueia terreno `2x2`)
  - `Custo`: `400 Exocristal` | `Suprimento Fornecido`: `+15` | `Tempo`: `200 ticks` (`10,0s`)
  - `Unidades Produzidas`: [`unt_harvester_mule`](#unt_harvester_mule) | `Regras`: `RN-002`, `RN-003`, `RN-006`
- **Código/Dados:** [Definição JSON](../assets/data/game_objects.json) • [Lógica ECS](../packages/exofront_core/lib/src/ecs/simulation_world.dart)

<a id="str_refinery_vanguard"></a>
### `str_refinery_vanguard` — Refinaria Termo-Plasma
- **Facção:** Vanguarda Helion | **Categoria:** `structure`
- **Descrição Funcional:** Entreposto logístico avançado que também serve como ponto de entrega de recursos coletados e amplia o limite de suprimento da tropa.
- **Atributos Técnicos:**
  - `HP`: `750` | `Escudo`: `150` | `Blindagem`: `2` | `Raio Físico`: `1,20 célula` (`1200`)
  - `Custo`: `150 Exocristal` | `Suprimento Fornecido`: `+10` | `Tempo`: `100 ticks` (`5,0s`)
  - `Regras`: `RN-002`, `RN-003`
- **Código/Dados:** [Definição JSON](../assets/data/game_objects.json)

<a id="str_barracks_vanguard"></a>
### `str_barracks_vanguard` — Quartel de Exotrajados
- **Facção:** Vanguarda Helion | **Categoria:** `structure`
- **Descrição Funcional:** Complexo militar que treina Fuzileiros Exo-Vanguarda e monta Blindados Sabre-X2.
- **Atributos Técnicos:**
  - `HP`: `1000` | `Escudo`: `200` | `Blindagem`: `2` | `Raio Físico`: `1,40 célula` (`1400`)
  - `Custo`: `200 Exocristal` | `Suprimento Fornecido`: `+4` | `Tempo`: `120 ticks` (`6,0s`)
  - `Unidades Produzidas`: [`unt_exo_trooper`](#unt_exo_trooper), [`unt_sabre_tank`](#unt_sabre_tank) | `Regras`: `RN-003`, `RN-004`
- **Código/Dados:** [Definição JSON](../assets/data/game_objects.json)

<a id="str_turret_aegis"></a>
### `str_turret_aegis` — Torreta Sentinela Aegis
- **Facção:** Vanguarda Helion | **Categoria:** `structure`
- **Descrição Funcional:** Torre fixa automatizada para defesa de base e corredores estratégicos. Engaja automaticamente qualquer hostil dentro do raio de alcance.
- **Atributos Técnicos:**
  - `HP`: `550` | `Escudo`: `250` | `Blindagem`: `3` | `Raio Físico`: `0,95 célula` (`950`)
  - `Dano`: `24` | `Alcance`: `7,5 células` (`7500`) | `Recarga`: `14 ticks` (`0,70s`) | `Visão`: `8,5 células`
  - `Custo`: `125 Exocristal` + `25 Plasma` | `Tempo`: `80 ticks` (`4,0s`)
  - `Projétil`: [`prj_kinetic_lance`](#prj_kinetic_lance) | `Regras`: `RN-005`
- **Código/Dados:** [Definição JSON](../assets/data/game_objects.json)

<a id="cmd_nexus_synapse"></a>
### `cmd_nexus_synapse` — Núcleo Sináptico Primordial
- **Facção:** Coletivo Synapse | **Categoria:** `structure`
- **Descrição Funcional:** Estrutura matriz do enxame Synapse. Recebe recursos minerados, sustenta a rede neural de suprimento e incuba Operários Quitinizados.
- **Atributos Técnicos:**
  - `HP`: `1400` | `Escudo`: `450` | `Blindagem`: `2` | `Raio Físico`: `1,60 célula` (`1600`)
  - `Custo`: `400 Exocristal` | `Suprimento Fornecido`: `+18` | `Tempo`: `200 ticks` (`10,0s`)
  - `Unidades Produzidas`: [`unt_drone_worker`](#unt_drone_worker) | `Regras`: `RN-002`, `RN-003`, `RN-006`
- **Código/Dados:** [Definição JSON](../assets/data/game_objects.json)

<a id="str_spawner_synapse"></a>
### `str_spawner_synapse` — Câmara de Matriz Neural
- **Facção:** Coletivo Synapse | **Categoria:** `structure`
- **Descrição Funcional:** Incubadora biomecânica responsável por gerar as tropas ofensivas do Coletivo Synapse.
- **Atributos Técnicos:**
  - `HP`: `900` | `Escudo`: `350` | `Blindagem`: `2` | `Raio Físico`: `1,40 célula` (`1400`)
  - `Custo`: `200 Exocristal` | `Suprimento Fornecido`: `+8` | `Tempo`: `115 ticks` (`5,75s`)
  - `Unidades Produzidas`: [`unt_blade_stalker`](#unt_blade_stalker), [`unt_pulse_weaver`](#unt_pulse_weaver) | `Regras`: `RN-003`, `RN-004`
- **Código/Dados:** [Definição JSON](../assets/data/game_objects.json)

---

## 3. Unidades Coletoras

<a id="unt_harvester_mule"></a>
### `unt_harvester_mule` — Sonda Extratora M.U.L.E.-7
- **Facção:** Vanguarda Helion | **Categoria:** `harvester`
- **Descrição Funcional:** Robô extrator autônomo que alterna automaticamente entre o veio mineral/gasoso designado (`harvestGather`) e a estrutura de entrega mais próxima (`harvestReturn`).
- **Atributos Técnicos:**
  - `HP`: `90` | `Escudo`: `30` | `Blindagem`: `0` | `Capacidade de Carga`: `12` por viagem
  - `Velocidade`: `3,4 células/s` (`3400`) | `Dano de Defesa`: `5` (`1,5 célula`)
  - `Custo`: `50 Exocristal` | `Suprimento`: `1` | `Tempo`: `45 ticks` (`2,25s`) | `Regras`: `RN-002`, `RN-003`
- **Código/Dados:** [Definição JSON](../assets/data/game_objects.json)

<a id="unt_drone_worker"></a>
### `unt_drone_worker` — Operário Quitinizado
- **Facção:** Coletivo Synapse | **Categoria:** `harvester`
- **Descrição Funcional:** Coletor biomecânico ligeiramente mais veloz e com escudo superior, porém com menor vida estrutural e carga unitária de `11`.
- **Atributos Técnicos:**
  - `HP`: `75` | `Escudo`: `45` | `Blindagem`: `0` | `Capacidade de Carga`: `11` por viagem
  - `Velocidade`: `3,7 células/s` (`3700`) | `Dano de Defesa`: `5` (`1,5 célula`)
  - `Custo`: `50 Exocristal` | `Suprimento`: `1` | `Tempo`: `42 ticks` (`2,10s`) | `Regras`: `RN-002`, `RN-003`
- **Código/Dados:** [Definição JSON](../assets/data/game_objects.json)

---

## 4. Infantaria e Unidades Rápidas

<a id="unt_exo_trooper"></a>
### `unt_exo_trooper` — Fuzileiro Exo-Vanguarda
- **Facção:** Vanguarda Helion | **Categoria:** `infantry`
- **Descrição Funcional:** Espinha dorsal do exército humano. Excelente equilíbrio entre custo em Exocristal, alcance de tiro e resistência.
- **Atributos Técnicos:**
  - `HP`: `135` | `Escudo`: `45` | `Blindagem`: `1`
  - `Dano`: `16` | `Alcance`: `5,2 células` (`5200`) | `Recarga`: `12 ticks` (`0,60s`) | `Velocidade`: `3,8 células/s`
  - `Custo`: `75 Exocristal` | `Suprimento`: `1` | `Tempo`: `55 ticks` (`2,75s`)
  - `Projétil`: [`prj_kinetic_lance`](#prj_kinetic_lance) | `Regras`: `RN-003`, `RN-004`, `RN-005`
- **Código/Dados:** [Definição JSON](../assets/data/game_objects.json)

<a id="unt_blade_stalker"></a>
### `unt_blade_stalker` — Espreitador Lâmina
- **Facção:** Coletivo Synapse | **Categoria:** `infantry`
- **Descrição Funcional:** Unidade de assalto veloz ideal para cercar alvos isolados e pressionar linhas de mineração.
- **Atributos Técnicos:**
  - `HP`: `115` | `Escudo`: `65` | `Blindagem`: `1`
  - `Dano`: `15` | `Alcance`: `4,4 células` (`4400`) | `Recarga`: `11 ticks` (`0,55s`) | `Velocidade`: `4,3 células/s`
  - `Custo`: `70 Exocristal` | `Suprimento`: `1` | `Tempo`: `50 ticks` (`2,50s`)
  - `Projétil`: [`prj_ion_orb`](#prj_ion_orb) | `Regras`: `RN-003`, `RN-004`, `RN-005`
- **Código/Dados:** [Definição JSON](../assets/data/game_objects.json)

---

## 5. Veículos e Plataformas Blindadas

<a id="unt_sabre_tank"></a>
### `unt_sabre_tank` — Blindado Sabre-X2
- **Facção:** Vanguarda Helion | **Categoria:** `armoredVehicle`
- **Descrição Funcional:** Tanque pesado de linha de frente projetado para quebrar defesas estáticas e absorver fogo pesado com blindagem nível `3`.
- **Atributos Técnicos:**
  - `HP`: `320` | `Escudo`: `100` | `Blindagem`: `3`
  - `Dano`: `38` | `Alcance`: `6,8 células` (`6800`) | `Recarga`: `22 ticks` (`1,10s`) | `Velocidade`: `2,9 células/s`
  - `Custo`: `150 Exocristal` + `50 Plasma` | `Suprimento`: `2` | `Tempo`: `90 ticks` (`4,50s`)
  - `Projétil`: [`prj_kinetic_lance`](#prj_kinetic_lance) | `Regras`: `RN-003`, `RN-004`, `RN-005`
- **Código/Dados:** [Definição JSON](../assets/data/game_objects.json)

<a id="unt_pulse_weaver"></a>
### `unt_pulse_weaver` — Tecelão de Pulso Iônico
- **Facção:** Coletivo Synapse | **Categoria:** `armoredVehicle`
- **Descrição Funcional:** Artilharia biomecânica móvel com alcance superior (`7,0 células`) e amplo escudo regenerativo (`160`).
- **Atributos Técnicos:**
  - `HP`: `250` | `Escudo`: `160` | `Blindagem`: `2`
  - `Dano`: `36` | `Alcance`: `7,0 células` (`7000`) | `Recarga`: `21 ticks` (`1,05s`) | `Velocidade`: `3,1 células/s`
  - `Custo`: `140 Exocristal` + `50 Plasma` | `Suprimento`: `2` | `Tempo`: `88 ticks` (`4,40s`)
  - `Projétil`: [`prj_ion_orb`](#prj_ion_orb) | `Regras`: `RN-003`, `RN-004`, `RN-005`
- **Código/Dados:** [Definição JSON](../assets/data/game_objects.json)

---

## 6. Recursos, Obstáculos Físicos e Projéteis

<a id="res_exocrystal_node"></a>
### `res_exocrystal_node` — Veio de Exocristal Bruto
- **Facção:** Neutro (`neutral`) | **Categoria:** `resourceNode`
- **Descrição Funcional:** Depósito mineral sólido contendo **`2500` unidades de Exocristal**.
- **Atributos:** `Reserva Inicial`: `2500` | `Raio Físico`: `0,85 célula` (`850`) | `Regras`: `RN-002`
- **Código/Dados:** [Definição JSON](../assets/data/game_objects.json)

<a id="res_plasma_geyser"></a>
### `res_plasma_geyser` — Fissura de Gás Íon-Plasma
- **Facção:** Neutro (`neutral`) | **Categoria:** `resourceNode`
- **Descrição Funcional:** Fenda geotérmica contendo **`1800` unidades de Íon-Plasma**.
- **Atributos:** `Reserva Inicial`: `1800` | `Raio Físico`: `0,90 célula` (`900`) | `Regras`: `RN-002`
- **Código/Dados:** [Definição JSON](../assets/data/game_objects.json)

<a id="obs_basalt_monolith"></a>
### `obs_basalt_monolith` — Monólito Basáltico Fraturado
- **Facção:** Neutro (`neutral`) | **Categoria:** `obstacle`
- **Descrição Funcional:** Formação rochosa física indestrutível na prática (`HP 25000`, `Blindagem 50`) que bloqueia células do grid de terreno e força o cálculo estratégico de contorno no `FlowFieldGrid`.
- **Atributos:** `Raio Físico`: `1,40 célula` (`1400`) | `Custo no Grid`: `255` (intransponível) | `Regras`: `RN-004`
- **Código/Dados:** [Definição JSON](../assets/data/game_objects.json) • [Pathfinding (`flow_field.dart`)](../packages/exofront_core/lib/src/pathfinding/flow_field.dart)

<a id="prj_kinetic_lance"></a>
### `prj_kinetic_lance` — Projétil Cinético Gauss
- **Facção:** Vanguarda Helion | **Categoria:** `projectile`
- **Descrição Funcional:** Projétil físico hipersônico disparado por unidades e torretas da Vanguarda, interpolado em ponto fixo no pool contíguo `proj*` de `SimulationWorld`.
- **Atributos:** `Velocidade Visual`: `18,0 células/s` (`18000`) | `Tempo de Voo`: `5 ticks` (`0,25s`) | `Regras`: `RN-005`
- **Código/Dados:** [Definição JSON](../assets/data/game_objects.json) • [Renderizador (`exofront_flame_game.dart`)](../lib/src/game/exofront_flame_game.dart)

<a id="prj_ion_orb"></a>
### `prj_ion_orb` — Orbe Iônico Sináptico
- **Facção:** Coletivo Synapse | **Categoria:** `projectile`
- **Descrição Funcional:** Esfera de energia iônica disparada pelas forças do Coletivo Synapse.
- **Atributos:** `Velocidade Visual`: `16,0 células/s` (`16000`) | `Tempo de Voo`: `5 ticks` (`0,25s`) | `Regras`: `RN-005`
- **Código/Dados:** [Definição JSON](../assets/data/game_objects.json) • [Renderizador (`exofront_flame_game.dart`)](../lib/src/game/exofront_flame_game.dart)
