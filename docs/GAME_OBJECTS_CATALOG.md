# Catálogo Técnico Completo de Objetos do Jogo — Project ExoFront

> Este documento apresenta a **descrição técnica exaustiva de todos os 30 objetos oficiais** presentes no **Project ExoFront** (personagens/comandantes, estruturas Tier 1 e Tier 2, coletores/engenheiros, infantaria, veículos blindados/artilharia, aeronaves, recursos, obstáculos físicos e projéteis), com **links rápidos de acesso** e referências diretas ao código.

**Navegação rápida:** [Voltar ao README](../README.md) • [Arquivo Fonte JSON (`assets/data/game_objects.json`)](../assets/data/game_objects.json) • [Motor de Simulação (`simulation_world.dart`)](../packages/exofront_core/lib/src/ecs/simulation_world.dart) • [Regras de Negócio](./BUSINESS_RULES.md)

**Integridade do Catálogo Atual (`v2.0.0`):** `checksumHex = ade2609a` • **Total de Objetos:** `30` (`13 Vanguarda Helion`, `13 Coletivo Synapse`, `4 Ecossistema Kepler-442c`)

---

## Índice de Acesso Rápido por Categoria

### 1. Personagens / Comandantes Heróis (`commander`)
- [`hero_commander_kael` — Comandante Kael Voss (Égide-01)](#hero_commander_kael) *(Vanguarda Helion)*
- [`hero_matriarch_nyx` — Arconte-Matriz Nyx-09](#hero_matriarch_nyx) *(Coletivo Synapse)*

### 2. Estruturas Físicas, Sedes e Defesas (`structure`)
- [`cmd_bastion_vanguard` — Bastião Orbital MK-IV](#cmd_bastion_vanguard) *(Vanguarda Helion)*
- [`str_refinery_vanguard` — Refinaria Termo-Plasma](#str_refinery_vanguard) *(Vanguarda Helion)*
- [`str_barracks_vanguard` — Quartel de Exotrajados](#str_barracks_vanguard) *(Vanguarda Helion)*
- [`str_hangar_vanguard` — Hangar Aeroespacial Atlas](#str_hangar_vanguard) *(Vanguarda Helion — Tier 2)*
- [`str_turret_aegis` — Torreta Sentinela Aegis](#str_turret_aegis) *(Vanguarda Helion)*
- [`cmd_nexus_synapse` — Núcleo Sináptico Primordial](#cmd_nexus_synapse) *(Coletivo Synapse)*
- [`str_conduit_synapse` — Pilar de Convergência](#str_conduit_synapse) *(Coletivo Synapse)*
- [`str_spawner_synapse` — Câmara de Matriz Neural](#str_spawner_synapse) *(Coletivo Synapse)*
- [`str_spire_synapse` — Pináculo de Mutação Aérea](#str_spire_synapse) *(Coletivo Synapse — Tier 2)*
- [`str_spine_turret_synapse` — Torre Bio-Espinho](#str_spine_turret_synapse) *(Coletivo Synapse)*

### 3. Unidades Coletoras e Construtoras (`harvester`)
- [`unt_harvester_mule` — Sonda Extratora M.U.L.E.-7](#unt_harvester_mule) *(Vanguarda Helion)*
- [`unt_drone_worker` — Operário Quitinizado](#unt_drone_worker) *(Coletivo Synapse)*

### 4. Infantaria Tática (`infantry`)
- [`unt_exo_trooper` — Fuzileiro Exo-Vanguarda](#unt_exo_trooper) *(Vanguarda Helion)*
- [`unt_blade_stalker` — Espreitador Lâmina](#unt_blade_stalker) *(Coletivo Synapse)*

### 5. Blindados e Artilharias de Cerco (`armoredVehicle`)
- [`unt_sabre_tank` — Blindado Sabre-X2](#unt_sabre_tank) *(Vanguarda Helion)*
- [`unt_colossus_artillery` — Artilharia Gauss Colossus](#unt_colossus_artillery) *(Vanguarda Helion — Splash Tier 2)*
- [`unt_pulse_weaver` — Tecelão de Pulso Iônico](#unt_pulse_weaver) *(Coletivo Synapse)*
- [`unt_abyssal_ravager` — Devastador Abissal](#unt_abyssal_ravager) *(Coletivo Synapse — Splash Tier 2)*

### 6. Esquadrilhas Aéreas (`airUnit`)
- [`unt_valkyrie_air` — Interceptador Valkyrie MK-V](#unt_valkyrie_air) *(Vanguarda Helion — Tier 2)*
- [`unt_specter_ray_air` — Manta Espectral](#unt_specter_ray_air) *(Coletivo Synapse — Tier 2)*

### 7. Recursos e Obstáculos Físicos de Terreno (`resourceNode` / `obstacle`)
- [`res_exocrystal_node` — Veio de Exocristal Bruto](#res_exocrystal_node) *(Recurso Primário)*
- [`res_plasma_geyser` — Fissura de Gás Íon-Plasma](#res_plasma_geyser) *(Recurso Secundário)*
- [`obs_basalt_monolith` — Monólito Basáltico Fraturado](#obs_basalt_monolith) *(Obstáculo Rochoso)*
- [`obs_lava_fissure` — Fenda Magmática Instável](#obs_lava_fissure) *(Obstáculo Vulcânico)*

### 8. Projéteis Físicos e Ogivas (`projectile`)
- [`prj_kinetic_lance` — Projétil Cinético Gauss](#prj_kinetic_lance) *(Vanguarda Helion)*
- [`prj_gauss_shell` — Ogiva Hiper-Gauss de Cerco](#prj_gauss_shell) *(Vanguarda Helion)*
- [`prj_ion_orb` — Orbe Iônico Sináptico](#prj_ion_orb) *(Coletivo Synapse)*
- [`prj_plasma_nova` — Supernova Bio-Plasmática](#prj_plasma_nova) *(Coletivo Synapse)*

---

## 1. Personagens / Comandantes Heróis

<a id="hero_commander_kael"></a>
### `hero_commander_kael` — Comandante Kael Voss (Égide-01)
- **Facção:** Vanguarda Helion | **Categoria:** `commander`
- **Habilidade Ativa (`egis_overcharge` — Sobrecarga Égide):** Restaura `+110` de escudo nos aliados até `4,6 células` e aplica `85` de dano cinético aos inimigos no raio (`recarga: 300 ticks / 15s`).
- **Atributos:** `HP 520` | `Escudo 240` | `Blindagem 3` | `Dano 36` | `Alcance 6,4` | `Velocidade 3,65 cél/s` | `Custo 300/150` | `Suprimento 3` | `Regras`: `RN-004`, `RN-005`, `RN-021`.

<a id="hero_matriarch_nyx"></a>
### `hero_matriarch_nyx` — Arconte-Matriz Nyx-09
- **Facção:** Coletivo Synapse | **Categoria:** `commander`
- **Habilidade Ativa (`synaptic_storm` — Tempestade Sináptica):** Aplica `95` de dano iônico aos inimigos até `4,8 células` e restaura `+90` de escudo nos aliados Synapse (`recarga: 300 ticks / 15s`).
- **Atributos:** `HP 450` | `Escudo 310` | `Blindagem 2` | `Dano 35` | `Alcance 6,5` | `Velocidade 3,95 cél/s` | `Custo 300/150` | `Suprimento 3` | `Regras`: `RN-004`, `RN-005`, `RN-021`.

---

## 2. Estruturas Físicas, Sedes e Defesas

<a id="cmd_bastion_vanguard"></a>
### `cmd_bastion_vanguard` — Bastião Orbital MK-IV
- **Facção:** Vanguarda Helion | **Ponto de Coleta:** Sim | **Suprimento:** `+15`
- **Atributos:** `HP 1600` | `Escudo 350` | `Blindagem 3` | `Custo 400 Exocristal` | `Tempo 180 ticks`
- **Produz:** [`unt_harvester_mule`](#unt_harvester_mule), [`hero_commander_kael`](#hero_commander_kael).

<a id="str_refinery_vanguard"></a>
### `str_refinery_vanguard` — Refinaria Termo-Plasma
- **Facção:** Vanguarda Helion | **Ponto de Coleta:** Sim | **Suprimento:** `+10`
- **Atributos:** `HP 780` | `Escudo 160` | `Blindagem 2` | `Custo 150 Exocristal` | `Tempo 90 ticks`.

<a id="str_barracks_vanguard"></a>
### `str_barracks_vanguard` — Quartel de Exotrajados
- **Facção:** Vanguarda Helion | **Suprimento:** `+4` | **Habilita:** [`str_hangar_vanguard`](#str_hangar_vanguard)
- **Atributos:** `HP 1050` | `Escudo 220` | `Blindagem 2` | `Custo 200 Exocristal` | `Tempo 110 ticks`
- **Produz:** [`unt_exo_trooper`](#unt_exo_trooper), [`unt_sabre_tank`](#unt_sabre_tank).

<a id="str_hangar_vanguard"></a>
### `str_hangar_vanguard` — Hangar Aeroespacial Atlas
- **Facção:** Vanguarda Helion | **Pré-requisito:** [`str_barracks_vanguard`](#str_barracks_vanguard) | **Suprimento:** `+6`
- **Atributos:** `HP 1150` | `Escudo 280` | `Blindagem 3` | `Custo 250 Exocristal + 100 Plasma` | `Tempo 130 ticks`
- **Produz:** [`unt_valkyrie_air`](#unt_valkyrie_air), [`unt_colossus_artillery`](#unt_colossus_artillery).

<a id="str_turret_aegis"></a>
### `str_turret_aegis` — Torreta Sentinela Aegis
- **Facção:** Vanguarda Helion | **Defesa Antiaérea e Terrestre**
- **Atributos:** `HP 580` | `Escudo 260` | `Blindagem 3` | `Dano 25` | `Alcance 7,8` | `Custo 125/25` | `Tempo 75 ticks`.

<a id="cmd_nexus_synapse"></a>
### `cmd_nexus_synapse` — Núcleo Sináptico Primordial
- **Facção:** Coletivo Synapse | **Ponto de Coleta:** Sim | **Suprimento:** `+18`
- **Atributos:** `HP 1480` | `Escudo 480` | `Blindagem 2` | `Custo 400 Exocristal` | `Tempo 180 ticks`
- **Produz:** [`unt_drone_worker`](#unt_drone_worker), [`hero_matriarch_nyx`](#hero_matriarch_nyx).

<a id="str_conduit_synapse"></a>
### `str_conduit_synapse` — Pilar de Convergência
- **Facção:** Coletivo Synapse | **Ponto de Coleta:** Sim | **Suprimento:** `+10`
- **Atributos:** `HP 700` | `Escudo 240` | `Blindagem 2` | `Custo 150 Exocristal` | `Tempo 88 ticks`.

<a id="str_spawner_synapse"></a>
### `str_spawner_synapse` — Câmara de Matriz Neural
- **Facção:** Coletivo Synapse | **Suprimento:** `+6` | **Habilita:** [`str_spire_synapse`](#str_spire_synapse)
- **Atributos:** `HP 950` | `Escudo 360` | `Blindagem 2` | `Custo 200 Exocristal` | `Tempo 105 ticks`
- **Produz:** [`unt_blade_stalker`](#unt_blade_stalker), [`unt_pulse_weaver`](#unt_pulse_weaver).

<a id="str_spire_synapse"></a>
### `str_spire_synapse` — Pináculo de Mutação Aérea
- **Facção:** Coletivo Synapse | **Pré-requisito:** [`str_spawner_synapse`](#str_spawner_synapse) | **Suprimento:** `+6`
- **Atributos:** `HP 1020` | `Escudo 400` | `Blindagem 2` | `Custo 240 Exocristal + 100 Plasma` | `Tempo 125 ticks`
- **Produz:** [`unt_specter_ray_air`](#unt_specter_ray_air), [`unt_abyssal_ravager`](#unt_abyssal_ravager).

<a id="str_spine_turret_synapse"></a>
### `str_spine_turret_synapse` — Torre Bio-Espinho
- **Facção:** Coletivo Synapse | **Defesa Antiaérea e Terrestre**
- **Atributos:** `HP 490` | `Escudo 340` | `Blindagem 2` | `Dano 24` | `Alcance 7,8` | `Custo 120/25` | `Tempo 72 ticks`.

---

## 3. Unidades Coletoras, Infantaria, Blindados e Aviação

<a id="unt_harvester_mule"></a>
### `unt_harvester_mule` — Sonda Extratora M.U.L.E.-7
- **Facção:** Vanguarda Helion | **Categoria:** `harvester` | **Carga:** `12` | **Constrói:** todas as 5 estruturas da Vanguarda
- **Atributos:** `HP 95` | `Escudo 35` | `Velocidade 3,5 cél/s` | `Custo 50` | `Suprimento 1` | `Tempo 42 ticks`.

<a id="unt_drone_worker"></a>
### `unt_drone_worker` — Operário Quitinizado
- **Facção:** Coletivo Synapse | **Categoria:** `harvester` | **Carga:** `11` | **Constrói:** todas as 5 estruturas do Synapse
- **Atributos:** `HP 80` | `Escudo 50` | `Velocidade 3,75 cél/s` | `Custo 50` | `Suprimento 1` | `Tempo 40 ticks`.

<a id="unt_exo_trooper"></a>
### `unt_exo_trooper` — Fuzileiro Exo-Vanguarda
- **Facção:** Vanguarda Helion | **Categoria:** `infantry`
- **Atributos:** `HP 135` | `Escudo 45` | `Blindagem 1` | `Dano 16` | `Alcance 5,4` | `Velocidade 3,8 cél/s` | `Custo 75` | `Suprimento 1`.

<a id="unt_blade_stalker"></a>
### `unt_blade_stalker` — Espreitador Lâmina
- **Facção:** Coletivo Synapse | **Categoria:** `infantry`
- **Atributos:** `HP 115` | `Escudo 65` | `Blindagem 1` | `Dano 15` | `Alcance 4,6` | `Velocidade 4,35 cél/s` | `Custo 70` | `Suprimento 1`.

<a id="unt_sabre_tank"></a>
### `unt_sabre_tank` — Blindado Sabre-X2
- **Facção:** Vanguarda Helion | **Categoria:** `armoredVehicle`
- **Atributos:** `HP 330` | `Escudo 100` | `Blindagem 3` | `Dano 38` | `Alcance 6,8` | `Velocidade 2,95 cél/s` | `Custo 150/50` | `Suprimento 2`.

<a id="unt_colossus_artillery"></a>
### `unt_colossus_artillery` — Artilharia Gauss Colossus
- **Facção:** Vanguarda Helion | **Categoria:** `armoredVehicle` | **Requer:** [`str_hangar_vanguard`](#str_hangar_vanguard)
- **Atributos:** `HP 390` | `Escudo 130` | `Blindagem 3` | `Dano 56` (`Splash 1,6 célula`) | `Alcance 9,2` | `Velocidade 2,3 cél/s` | `Custo 225/125` | `Suprimento 3`.

<a id="unt_pulse_weaver"></a>
### `unt_pulse_weaver` — Tecelão de Pulso Iônico
- **Facção:** Coletivo Synapse | **Categoria:** `armoredVehicle`
- **Atributos:** `HP 255` | `Escudo 165` | `Blindagem 2` | `Dano 36` | `Alcance 7,0` | `Velocidade 3,15 cél/s` | `Custo 140/50` | `Suprimento 2`.

<a id="unt_abyssal_ravager"></a>
### `unt_abyssal_ravager` — Devastador Abissal
- **Facção:** Coletivo Synapse | **Categoria:** `armoredVehicle` | **Requer:** [`str_spire_synapse`](#str_spire_synapse)
- **Atributos:** `HP 340` | `Escudo 200` | `Blindagem 2` | `Dano 54` (`Splash 1,7 célula`) | `Alcance 9,0` | `Velocidade 2,45 cél/s` | `Custo 220/125` | `Suprimento 3`.

<a id="unt_valkyrie_air"></a>
### `unt_valkyrie_air` — Interceptador Valkyrie MK-V
- **Facção:** Vanguarda Helion | **Categoria:** `airUnit` (sobrevoa obstáculos e lava) | **Requer:** [`str_hangar_vanguard`](#str_hangar_vanguard)
- **Atributos:** `HP 210` | `Escudo 90` | `Blindagem 1` | `Dano 26` | `Alcance 6,2` | `Velocidade 5,2 cél/s` | `Custo 175/75` | `Suprimento 2`.

<a id="unt_specter_ray_air"></a>
### `unt_specter_ray_air` — Manta Espectral
- **Facção:** Coletivo Synapse | **Categoria:** `airUnit` (sobrevoa obstáculos e lava) | **Requer:** [`str_spire_synapse`](#str_spire_synapse)
- **Atributos:** `HP 180` | `Escudo 125` | `Blindagem 1` | `Dano 25` | `Alcance 6,0` | `Velocidade 5,5 cél/s` | `Custo 170/75` | `Suprimento 2`.

---

## 4. Recursos, Obstáculos de Terreno e Projéteis

<a id="res_exocrystal_node"></a>
### `res_exocrystal_node` — Veio de Exocristal Bruto
- **Categoria:** `resourceNode` | **Reserva Inicial:** `2600` Exocristais | `Raio 0,85 célula`.

<a id="res_plasma_geyser"></a>
### `res_plasma_geyser` — Fissura de Gás Íon-Plasma
- **Categoria:** `resourceNode` | **Reserva Inicial:** `2000` Íon-Plasma | `Raio 0,90 célula`.

<a id="obs_basalt_monolith"></a>
### `obs_basalt_monolith` — Monólito Basáltico Fraturado
- **Categoria:** `obstacle` | Bloqueia unidades terrestres (`FlowFieldGrid cost = 255`); transponível por unidades `airUnit`.

<a id="obs_lava_fissure"></a>
### `obs_lava_fissure` — Fenda Magmática Instável
- **Categoria:** `obstacle` | Ruptura vulcânica intransponível por terra na *Fissura Nove* e *Cratera Helion*; sobrevoada livremente por `unt_valkyrie_air` e `unt_specter_ray_air`.

<a id="prj_kinetic_lance"></a>
### `prj_kinetic_lance` — Projétil Cinético Gauss
- **Categoria:** `projectile` | Disparo cinético rápido (`18,0 cél/s`, `5 ticks` de voo) da Vanguarda Helion.

<a id="prj_gauss_shell"></a>
### `prj_gauss_shell` — Ogiva Hiper-Gauss de Cerco
- **Categoria:** `projectile` | Cápsula explosiva do `unt_colossus_artillery` (`7 ticks` de voo, `Splash 1,6 célula`).

<a id="prj_ion_orb"></a>
### `prj_ion_orb` — Orbe Iônico Sináptico
- **Categoria:** `projectile` | Esfera bioelétrica padrão (`16,0 cél/s`, `5 ticks` de voo) do Coletivo Synapse.

<a id="prj_plasma_nova"></a>
### `prj_plasma_nova` — Supernova Bio-Plasmática
- **Categoria:** `projectile` | Massa de plasma de cerco do `unt_abyssal_ravager` (`7 ticks` de voo, `Splash 1,7 célula`).
