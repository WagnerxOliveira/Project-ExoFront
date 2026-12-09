#!/usr/bin/env python3
"""
TERRAVEIN: SOVEREIGNS OF 3021 — Catalog Upgrader v5.7.0 (125) -> v6.0.0 (149)

Adds 24 new canonical, fully asymmetric playable entities across all 6 Sovereigns:
  - 6 Giant Automated Dual-Mode Siege Artillery Weapons (Long-Range Orbital Sky-Laser 1.5s lock / 10s CD
    + Close-Range Radial 6-Bomb Defense 0.6s reaction / 6s CD)
  - 6 Subterranean Emerging Manual Homing Superweapons `ULTIMATE [...]-Ω` (MAX 1 PER MATCH,
    early unlock at 1+ Crystal, 45.0s / 900-tick ground-hole emergence, autoAttack: false,
    manual [Q] target lock 1.8s, infallible homing ICBM chasing moving troops, 6.5 blast radius,
    5.5 giant persistent vitrified crater & 1.6s full-map seismic tremor!)
  - 12 Special Apex Flying Dragons / Troops (2 per Sovereign: Crimson Red Laser / Disintegrator
    + Black & Purple Fire Quasar Meteor Spit)

Also ensures ALL 6 Builders (`bld_*`) and ALL 6 Sovereigns (`hero_*`) include their faction Wall (`wal_*`)
and both new Weapons in `buildsIds`, and ALL 6 Sovereigns (`hero_*`) include their 2 Special Apex Dragons
in `producesIds` (exclusive to each Sovereign!).
"""

import json
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent
CATALOG_PATH = ROOT / "assets" / "data" / "game_objects.json"

FACTION_ADDITIONS = [
    {
        "faction": "solarHuman",
        "key": "solar",
        "proj_std": "prj_std_solar",
        "proj_ult": "prj_ult_solar",
        "siege": {
            "id": "wep_solar_siege_colossus",
            "name": "Obelisco Colossal Hélio-Sentinela MK-V",
            "roleSummary": "Artilharia orbital gigante exclusiva de Aurélio Vance (38 ossos). Modo duplo 100% automático: dispara laser vertical orbital a longo alcance (>4.0 cél., trava 1.5s, CD 10s) ou barragem radial de 6 bombas fotônicas quando inimigos chegam perto (<=3.2 cél., reação 0.6s, CD 6s).",
            "abilityId": "solar_orbital_zenith_auto",
            "abilityName": "[AUTO] Disparo Vertical Orbital & Barragem de Bombas",
            "abilitySummary": "Longo alcance (>4.0 cél.): laser vertical estratosférico (1.5s trava, 10s CD). Curto alcance (<=3.2 cél.): 6 bombas fotônicas 360° (0.6s reação, 6s CD).",
            "passiveName": "Comutação Bimodal Automática",
            "passiveSummary": "Prioriza bombas radiais se houver inimigo <=3.2 cél.; caso contrário dispara laser orbital vertical.",
        },
        "reactor": {
            "id": "ult_solar_vance_helionova",
            "name": "ULTIMATE: Reator Helionova Vance-Ω",
            "roleSummary": "Super-arma nuclear subterrânea exclusiva de Aurélio Vance (46 ossos • MÁX 1/1 POR PARTIDA). Desbloqueia com 1+ Cristal, emerge de um buraco blindado em 45s (5 estágios) e lança manualmente [Q] um míssil nuclear teleguiado infalível com cratera gigante e tremor no mapa inteiro.",
            "abilityId": "solar_helionova_icbm_manual",
            "abilityName": "Impacto Nuclear Teleguiado Helionova-Ω",
            "abilitySummary": "100% MANUAL (nunca atira sozinha). Trava óptica 1.8s → míssil vertical teleguiado infalível em alvo móvel • Raio 6.5 cél. • Cratera 5.5 cél. • Tremor global 1.6s • CD 45s.",
            "passiveName": "Emersão Subterrânea & Unicidade 1/1 MAX",
            "passiveSummary": "Emergência telescópica em 5 estágios (45s). Limite absoluto de 1 reator por equipe na partida.",
        },
        "dragonA": {
            "id": "spc_solar_draco_eclipse",
            "name": "Draco-Eclipse Umbra MK-IV",
            "roleSummary": "Dragão biomecânico especial exclusivo de Aurélio Vance (Divisão Eclipse • 34 ossos). Dispara lasers VERMELHOS carmesim de alta densidade pela mandíbula e domina os céus com escudo umbral e rugido de vácuo.",
            "abilityId": "solar_draco_eclipse_crimson",
            "abilityName": "Raio Laser Carmesim Eclipse",
            "abilitySummary": "Dispara feixe laser vermelho perfurante que derrete armadura inimiga (CD 14s).",
            "passiveName": "Lente Umbral Carmesim",
            "passiveSummary": "Voo livre sobre água/cânions; ataques básicos disparam lasers vermelhos de precisão.",
        },
        "dragonB": {
            "id": "spc_solar_draco_solaris",
            "name": "Draco-Solaris Aureon MK-III",
            "roleSummary": "Dragão real especial exclusivo de Aurélio Vance (Ordem Helioprisma • 34 ossos). Cospe meteoros de quasar com FOGO NEGRO E ROXO que detonam em área com chamas cósmicas e sobrecarga fotônica.",
            "abilityId": "solar_draco_solaris_quasar",
            "abilityName": "Meteoros de Quasar Negro-Roxo",
            "abilitySummary": "Cospe salva de meteoros de quasar envoltos em fogo negro e roxo com dano em área (CD 12s).",
            "passiveName": "Fornalha de Quasar Aureon",
            "passiveSummary": "Voo livre de alta altitude; rajadas de meteoros abissais negro-violetas.",
        },
    },
    {
        "faction": "axiomMachine",
        "key": "axiom",
        "proj_std": "prj_std_axiom",
        "proj_ult": "prj_ult_axiom",
        "siege": {
            "id": "wep_axiom_zenith_gauss",
            "name": "Canhão Zenital Gauss \"Arquimedes-V\"",
            "roleSummary": "Artilharia quântica bimodal de AXIOM-0. Dispara raio Gauss vertical orbital a longo alcance (trava 1.5s, CD 10s) ou libera 6 minas PEM radiais quando inimigos entram em curto alcance (<=3.2 cél., reação 0.6s, CD 6s).",
            "abilityId": "axiom_gauss_zenith_auto",
            "abilityName": "[AUTO] Rail-Laser Orbital & Minas PEM",
            "abilitySummary": "Longo alcance (>4.0 cél.): feixe Gauss orbital (1.5s trava, 10s CD). Curto alcance (<=3.2 cél.): 6 minas PEM 360° (0.6s reação, 6s CD).",
            "passiveName": "Matriz de Alvo Dual-State",
            "passiveSummary": "Alterna automaticamente entre supressão PEM próxima e aniquilação orbital distante.",
        },
        "reactor": {
            "id": "ult_axiom_tesseract_singularity",
            "name": "ULTIMATE: Reator de Singularidade \"Tesseract-Ω\"",
            "roleSummary": "Super-arma subterrânea de AXIOM-0 (MÁX 1/1 POR PARTIDA). Desbloqueia com 1+ Cristal, emerge de poço quântico octogonal em 45s e dispara manualmente [Q] um torpedo de antimatéria teleguiado infalível com cratera gigante e tremor global.",
            "abilityId": "axiom_tesseract_icbm_manual",
            "abilityName": "Torpedo de Antimatéria Tesseract-Ω",
            "abilitySummary": "100% MANUAL. Trava laser 1.8s → torpedo vertical teleguiado infalível • Raio 6.5 cél. • Cratera 5.5 cél. • Tremor global 1.6s • CD 45s.",
            "passiveName": "Poço Quântico & Unicidade 1/1 MAX",
            "passiveSummary": "Emerge em 5 estágios (45s). Máximo estrito de 1 reator por equipe na partida.",
        },
        "dragonA": {
            "id": "spc_axiom_ouroboros_drake",
            "name": "Draco-Quântico \"Ouroboros-IV\"",
            "roleSummary": "Dragão sintético especial de AXIOM-0. Dispara feixes duplos desintegradores ciano-brancos de altíssima precisão com estabilizadores giroscópicos.",
            "abilityId": "axiom_ouroboros_beam",
            "abilityName": "Feixe Desintegrador Ouroboros",
            "abilitySummary": "Disparo duplo de laser quântico perfurante (CD 14s).",
            "passiveName": "Propulsão Tesseract",
            "passiveSummary": "Voo antigravitacional contínuo sobre todo o terreno.",
        },
        "dragonB": {
            "id": "spc_axiom_kronos_archon",
            "name": "Arqui-Serafim \"Kronos-III\"",
            "roleSummary": "Unidade aérea ápice de AXIOM-0. Lança meteoros de estase gravitacional com fogo negro-ciano que esmagam formações inimigas.",
            "abilityId": "axiom_kronos_meteors",
            "abilityName": "Meteoros de Estase Kronos",
            "abilitySummary": "Salva de esferas de singularidade em área com fogo negro-violeta (CD 12s).",
            "passiveName": "Horizonte de Eventos",
            "passiveSummary": "Voo de cruzeiro com dano em área contra grupos densos.",
        },
    },
    {
        "faction": "chromeCyborg",
        "key": "cyborg",
        "proj_std": "prj_std_cyborg",
        "proj_ult": "prj_ult_cyborg",
        "siege": {
            "id": "wep_cyborg_thermobaric_bastion",
            "name": "Morteiro Orbital Termobárico \"Valquíria-V\"",
            "roleSummary": "Artilharia pesada bimodal de Valéria Kross. Dispara feixe orbital de plasma/magma a longo alcance (1.5s trava, 10s CD) ou ejeta 6 bombas incendiárias de fragmentação a curto alcance (<=3.2 cél., 0.6s reação, 6s CD).",
            "abilityId": "cyborg_thermobaric_auto",
            "abilityName": "[AUTO] Canhão Orbital & Bombas Térmicas",
            "abilitySummary": "Longo alcance (>4.0 cél.): feixe termobárico vertical (1.5s trava, 10s CD). Curto alcance (<=3.2 cél.): 6 bombas incendiárias 360° (0.6s reação, 6s CD).",
            "passiveName": "Protocolo Cerco Blindado",
            "passiveSummary": "Defesa perimetral automática prioritária contra flanqueadores.",
        },
        "reactor": {
            "id": "ult_cyborg_ragnarok_reactor",
            "name": "ULTIMATE: Fornalha Nuclear \"Ragnarok-Ω\"",
            "roleSummary": "Super-arma termonuclear subterrânea de Valéria Kross (MÁX 1/1 POR PARTIDA). Desbloqueia com 1+ Cristal, emerge de poço incandescente em 45s e dispara manualmente [Q] um ICBM termonuclear teleguiado com cratera gigante e tremor global.",
            "abilityId": "cyborg_ragnarok_icbm_manual",
            "abilityName": "ICBM Termonuclear Ragnarok-Ω",
            "abilitySummary": "100% MANUAL. Trava óptica 1.8s → ogiva teleguiada infalível • Raio 6.5 cél. • Cratera 5.5 cél. • Tremor global 1.6s • CD 45s.",
            "passiveName": "Fornalha Subterrânea 1/1 MAX",
            "passiveSummary": "Emersão hidráulica em 5 estágios (45s). Máximo de 1 por equipe na partida.",
        },
        "dragonA": {
            "id": "spc_cyborg_helheim_wyvern",
            "name": "Draco-Blindado \"Helheim-IV\"",
            "roleSummary": "Wyvern cibernético especial de Valéria Kross. Dispara lasers vermelhos rotativos de alta temperatura com asas de titânio e turbinas.",
            "abilityId": "cyborg_helheim_laser",
            "abilityName": "Laser Rotativo Rubro Helheim",
            "abilitySummary": "Rajada de laser vermelho termocinético anti-blindagem (CD 14s).",
            "passiveName": "Turbinas Pós-Combustoras",
            "passiveSummary": "Voo blindado veloz com alta resistência a fogo antiaéreo.",
        },
        "dragonB": {
            "id": "spc_cyborg_surtur_behemoth",
            "name": "Titã Alado \"Surtur-III\"",
            "roleSummary": "Colosso aéreo cibernético de Valéria Kross. Cospe meteoros de escória fundida com fogo negro e roxo-rubro que incineram o terreno.",
            "abilityId": "cyborg_surtur_meteors",
            "abilityName": "Meteoros de Escória Surtur",
            "abilitySummary": "Bombardeio de meteoros negro-roxos superaquecidos em área (CD 12s).",
            "passiveName": "Núcleo Magma-Cromo",
            "passiveSummary": "Voo livre e explosões pesadas contra exércitos agrupados.",
        },
    },
    {
        "faction": "astralAlien",
        "key": "alien",
        "proj_std": "prj_std_alien",
        "proj_ult": "prj_ult_alien",
        "siege": {
            "id": "wep_alien_auriga_zenith",
            "name": "Pináculo Estelar Zenital \"Áuriga-V\"",
            "roleSummary": "Artilharia astral bimodal de Zha'Kael. Lança feixe vertical de quasar a longo alcance (1.5s trava, 10s CD) ou 6 orbes gravitacionais implosivos quando inimigos se aproximam (<=3.2 cél., 0.6s reação, 6s CD).",
            "abilityId": "alien_auriga_zenith_auto",
            "abilityName": "[AUTO] Lança de Quasar & Orbes de Dobra",
            "abilitySummary": "Longo alcance (>4.0 cél.): feixe de quasar orbital (1.5s trava, 10s CD). Curto alcance (<=3.2 cél.): 6 orbes implosivos 360° (0.6s reação, 6s CD).",
            "passiveName": "Harmonia de Dobra",
            "passiveSummary": "Alterna instantaneamente entre anel gravitacional curto e raio estelar longo.",
        },
        "reactor": {
            "id": "ult_alien_veyr_neutron_core",
            "name": "ULTIMATE: Matriz de Nêutrons \"Veyr-Ω\"",
            "roleSummary": "Super-arma dimensional subterrânea de Zha'Kael (MÁX 1/1 POR PARTIDA). Desbloqueia com 1+ Cristal, emerge de fenda sub-dimensional em 45s e dispara manualmente [Q] uma ogiva de estrela de nêutrons teleguiada com cratera gigante e tremor global.",
            "abilityId": "alien_veyr_icbm_manual",
            "abilityName": "Colapso de Nêutrons Veyr-Ω",
            "abilitySummary": "100% MANUAL. Trava estelar 1.8s → ogiva teleguiada infalível • Raio 6.5 cél. • Cratera 5.5 cél. • Tremor global 1.6s • CD 45s.",
            "passiveName": "Fenda de Veyr 1/1 MAX",
            "passiveSummary": "Emerge em 5 estágios (45s). Máximo de 1 por equipe na partida.",
        },
        "dragonA": {
            "id": "spc_alien_nebula_dragon",
            "name": "Draco-Astral \"Nebulosa-IV\"",
            "roleSummary": "Dragão estelar especial de Zha'Kael. Dispara feixes táquion vermelhos-carmesim perfurantes através do espaço dobrado.",
            "abilityId": "alien_nebula_beam",
            "abilityName": "Lança Táquion Carmesim",
            "abilitySummary": "Feixe laser vermelho-astral de longo alcance (CD 14s).",
            "passiveName": "Asas de Nebulosa",
            "passiveSummary": "Voo psíquico silencioso com alto alcance sensorial.",
        },
        "dragonB": {
            "id": "spc_alien_quasar_serpent",
            "name": "Leviatã Alado \"Quasar-III\"",
            "roleSummary": "Serpente-dragão cósmica de Zha'Kael. Cospe meteoros de matéria escura envoltos em fogo negro e roxo intenso.",
            "abilityId": "alien_quasar_meteors",
            "abilityName": "Chuva de Matéria Escura",
            "abilitySummary": "Salva de meteoros de quasar negro-roxos em área (CD 12s).",
            "passiveName": "Coração de Quasar",
            "passiveSummary": "Dano em área devastador sobre tropas e estruturas.",
        },
    },
    {
        "faction": "gaiaMonster",
        "key": "gaia",
        "proj_std": "prj_std_gaia",
        "proj_ult": "prj_ult_gaia",
        "siege": {
            "id": "wep_gaia_gorgon_spire",
            "name": "Obelisco Bio-Vulcânico \"Gorgon-V\"",
            "roleSummary": "Bio-artilharia gigante de Krag'Mora. Dispara gêiser vertical de bio-plasma orbital a longo alcance (1.5s trava, 10s CD) ou 6 esporos explosivos radiais a curto alcance (<=3.2 cél., 0.6s reação, 6s CD).",
            "abilityId": "gaia_gorgon_auto",
            "abilityName": "[AUTO] Gêiser Orbital & Esporos Explosivos",
            "abilitySummary": "Longo alcance (>4.0 cél.): feixe bio-tectônico vertical (1.5s trava, 10s CD). Curto alcance (<=3.2 cél.): 6 esporos vulcânicos 360° (0.6s reação, 6s CD).",
            "passiveName": "Instinto Simbiótico Bimodal",
            "passiveSummary": "Reage automaticamente a invasores próximos antes de bombardear alvos distantes.",
        },
        "reactor": {
            "id": "ult_gaia_tectonic_heart",
            "name": "ULTIMATE: Coração Tectônico \"Gaia-Ω\"",
            "roleSummary": "Super-arma vulcânica subterrânea de Krag'Mora (MÁX 1/1 POR PARTIDA). Desbloqueia com 1+ Cristal, emerge de cratera de magma em 45s e dispara manualmente [Q] um meteoro simbiótico teleguiado com cratera gigante e tremor global.",
            "abilityId": "gaia_tectonic_icbm_manual",
            "abilityName": "Meteoro Leviatã Gaia-Ω",
            "abilitySummary": "100% MANUAL. Trava sísmica 1.8s → meteoro teleguiado infalível • Raio 6.5 cél. • Cratera 5.5 cél. • Tremor global 1.6s • CD 45s.",
            "passiveName": "Cratera Viva 1/1 MAX",
            "passiveSummary": "Emerge da crosta em 5 estágios (45s). Máximo de 1 por equipe na partida.",
        },
        "dragonA": {
            "id": "spc_gaia_ignis_dragon",
            "name": "Arqui-Draco \"Ignis-Feral IV\"",
            "roleSummary": "Dragão primordial especial de Krag'Mora. Dispara raio bio-térmico vermelho escarlate devastador.",
            "abilityId": "gaia_ignis_beam",
            "abilityName": "Raio Bio-Térmico Escarlate",
            "abilitySummary": "Feixe laser vermelho orgânico que corrói blindagem (CD 14s).",
            "passiveName": "Escamas Osteodérmicas",
            "passiveSummary": "Voo dracônico com alta vitalidade e carapaça natural.",
        },
        "dragonB": {
            "id": "spc_gaia_abyssal_drake",
            "name": "Draco-Abissal \"Mora-III\"",
            "roleSummary": "Dragão ancestral especial de Krag'Mora. Cospe meteoros vulcânicos de fogo negro e roxo que rasgam o solo.",
            "abilityId": "gaia_abyssal_meteors",
            "abilityName": "Erupção de Meteoros Abissais",
            "abilitySummary": "Rajada de meteoros de quasar negro-roxos vulcânicos (CD 12s).",
            "passiveName": "Sangue de Magma",
            "passiveSummary": "Alto dano em área contra infantaria e blindados.",
        },
    },
    {
        "faction": "phageVirus",
        "key": "virus",
        "proj_std": "prj_std_virus",
        "proj_ult": "prj_ult_virus",
        "siege": {
            "id": "wep_virus_helix_zenith",
            "name": "Torre Estratoférica \"Hélice-V\"",
            "roleSummary": "Bio-artilharia nanoviral bimodal de Nyx-Phage. Dispara feixe vertical nanoviral a longo alcance (1.5s trava, 10s CD) ou 6 bombas mutagênicas em anel a curto alcance (<=3.2 cél., 0.6s reação, 6s CD).",
            "abilityId": "virus_helix_auto",
            "abilityName": "[AUTO] Feixe Nanoviral & Bombas Mutagênicas",
            "abilitySummary": "Longo alcance (>4.0 cél.): feixe viral orbital (1.5s trava, 10s CD). Curto alcance (<=3.2 cél.): 6 bombas mutagênicas 360° (0.6s reação, 6s CD).",
            "passiveName": "Sinapse de Enxame Dual",
            "passiveSummary": "Prioriza contenção química curta contra ameaças no perímetro.",
        },
        "reactor": {
            "id": "ult_virus_pandemic_reactor",
            "name": "ULTIMATE: Reator Pandêmico \"Phage-Ω\"",
            "roleSummary": "Super-arma bio-quântica subterrânea de Nyx-Phage (MÁX 1/1 POR PARTIDA). Desbloqueia com 1+ Cristal, emerge de poço icosaédrico em 45s e dispara manualmente [Q] um míssil retroviral teleguiado com cratera gigante e tremor global.",
            "abilityId": "virus_pandemic_icbm_manual",
            "abilityName": "Ogiva Retroviral Phage-Ω",
            "abilitySummary": "100% MANUAL. Trava neural 1.8s → míssil teleguiado infalível • Raio 6.5 cél. • Cratera 5.5 cél. • Tremor global 1.6s • CD 45s.",
            "passiveName": "Incubador Abissal 1/1 MAX",
            "passiveSummary": "Emerge em 5 estágios (45s). Máximo de 1 por equipe na partida.",
        },
        "dragonA": {
            "id": "spc_virus_necro_drake",
            "name": "Draco-Capsídeo \"Necro-IV\"",
            "roleSummary": "Dragão viral especial de Nyx-Phage. Dispara laser bio-hemorrágico vermelho intenso de alto dano perfurante.",
            "abilityId": "virus_necro_beam",
            "abilityName": "Laser Bio-Hemorrágico Carmesim",
            "abilitySummary": "Feixe laser vermelho nanoviral concentrado (CD 14s).",
            "passiveName": "Membrana Cápside",
            "passiveSummary": "Voo ágil sobre todo o continente com alta cadência.",
        },
        "dragonB": {
            "id": "spc_virus_virome_dragon",
            "name": "Quimera Quasar \"Viroma-III\"",
            "roleSummary": "Dragão helicoidal especial de Nyx-Phage. Cospe meteoros mutagênicos envoltos em fogo negro e roxo-neon.",
            "abilityId": "virus_virome_meteors",
            "abilityName": "Meteoros Quasar Mutagênicos",
            "abilitySummary": "Salva de meteoros de fogo negro e roxo com explosão viral (CD 12s).",
            "passiveName": "Dupla-Hélice Ômega",
            "passiveSummary": "Explosões em área devastadoras em batalhas massivas.",
        },
    },
]


def add_unique(lst: list[str], item: str) -> None:
    if item and item not in lst:
        lst.append(item)


def main() -> None:
    data = json.loads(CATALOG_PATH.read_text(encoding="utf-8"))
    data["schemaVersion"] = "6.0.0"

    existing_ids = {o["id"] for o in data["objects"]}
    faction_by_id = {f["id"]: f for f in data["factions"]}
    obj_by_id = {o["id"]: o for o in data["objects"]}

    added = 0
    for entry in FACTION_ADDITIONS:
        fac_id = entry["faction"]
        k = entry["key"]
        f_spec = faction_by_id[fac_id]
        siege_id = entry["siege"]["id"]
        reactor_id = entry["reactor"]["id"]
        dragon_a_id = entry["dragonA"]["id"]
        dragon_b_id = entry["dragonB"]["id"]
        wall_id = f"wal_{k}"

        f_spec["siegeArtillerySpecId"] = siege_id
        f_spec["ultimateReactorSpecId"] = reactor_id
        f_spec["apexDragonASpecId"] = dragon_a_id
        f_spec["apexDragonBSpecId"] = dragon_b_id

        # 1. Giant Automated Dual-Mode Siege Artillery Weapon
        if siege_id not in existing_ids:
            s = entry["siege"]
            data["objects"].append({
                "id": siege_id,
                "name": s["name"],
                "faction": fac_id,
                "category": "structure",
                "roleSummary": s["roleSummary"],
                "maxHp": 2100,
                "maxShield": 650,
                "armor": 6,
                "moveSpeedMilliCellsPerSec": 0,
                "attackDamage": 185,
                "attackRangeMilliCells": 15500,
                "attackCooldownTicks": 200,
                "splashRadiusMilliCells": 2400,
                "sightRangeMilliCells": 16500,
                "collisionRadiusMilliCells": 1150,
                "manaCost": 420,
                "requiredCrystals": 2,
                "manaPerSec": 0,
                "isEnergyCrystal": False,
                "isMainBase": False,
                "isWall": False,
                "isFlying": False,
                "autoAttack": True,
                "maxOnePerTeam": False,
                "isSubterraneanEmergence": False,
                "isBimodalArtillery": True,
                "closeDefenseRangeMilliCells": 3200,
                "closeDefenseDamage": 105,
                "closeDefenseSplashMilliCells": 2800,
                "closeDefenseLockTicks": 12,
                "closeDefenseCooldownTicks": 120,
                "longRangeMinMilliCells": 4000,
                "longRangeLockTicks": 30,
                "craterRadiusMilliCells": 1800,
                "supplyCost": 2,
                "supplyProvided": 0,
                "buildTicks": 360,
                "projectileId": entry["proj_ult"],
                "producesIds": [],
                "buildsIds": [],
                "abilityId": s["abilityId"],
                "abilityName": s["abilityName"],
                "abilitySummary": s["abilitySummary"],
                "abilityCooldownTicks": 200,
                "abilityRadiusMilliCells": 2400,
                "abilityPower": 185,
                "passiveName": s["passiveName"],
                "passiveSummary": s["passiveSummary"],
                "businessRuleRefs": ["RN-006", "RN-018"],
            })
            existing_ids.add(siege_id)
            added += 1

        # 2. Subterranean Emerging Manual Homing Superweapon (ULTIMATE-Ω • 1/1 MAX)
        if reactor_id not in existing_ids:
            r = entry["reactor"]
            data["objects"].append({
                "id": reactor_id,
                "name": r["name"],
                "faction": fac_id,
                "category": "structure",
                "roleSummary": r["roleSummary"],
                "maxHp": 3200,
                "maxShield": 900,
                "armor": 8,
                "moveSpeedMilliCellsPerSec": 0,
                "attackDamage": 0,
                "attackRangeMilliCells": 95000,
                "attackCooldownTicks": 0,
                "splashRadiusMilliCells": 6500,
                "sightRangeMilliCells": 12500,
                "collisionRadiusMilliCells": 1450,
                "manaCost": 650,
                "requiredCrystals": 1,
                "manaPerSec": 0,
                "isEnergyCrystal": False,
                "isMainBase": False,
                "isWall": False,
                "isFlying": False,
                "autoAttack": False,
                "maxOnePerTeam": True,
                "isSubterraneanEmergence": True,
                "isBimodalArtillery": False,
                "longRangeLockTicks": 36,
                "craterRadiusMilliCells": 5500,
                "supplyCost": 4,
                "supplyProvided": 0,
                "buildTicks": 900,
                "projectileId": entry["proj_ult"],
                "producesIds": [],
                "buildsIds": [],
                "abilityId": r["abilityId"],
                "abilityName": r["abilityName"],
                "abilitySummary": r["abilitySummary"],
                "abilityCooldownTicks": 900,
                "abilityRadiusMilliCells": 6500,
                "abilityPower": 720,
                "passiveName": r["passiveName"],
                "passiveSummary": r["passiveSummary"],
                "businessRuleRefs": ["RN-007", "RN-019"],
            })
            existing_ids.add(reactor_id)
            added += 1

        # 3. Special Apex Flying Dragon A (Crimson Red Laser / Disintegrator)
        if dragon_a_id not in existing_ids:
            da = entry["dragonA"]
            data["objects"].append({
                "id": dragon_a_id,
                "name": da["name"],
                "faction": fac_id,
                "category": "aircraft",
                "roleSummary": da["roleSummary"],
                "maxHp": 1350,
                "maxShield": 480,
                "armor": 5,
                "moveSpeedMilliCellsPerSec": 4650,
                "attackDamage": 64,
                "attackRangeMilliCells": 7600,
                "attackCooldownTicks": 16,
                "splashRadiusMilliCells": 850,
                "sightRangeMilliCells": 11500,
                "collisionRadiusMilliCells": 680,
                "manaCost": 340,
                "requiredCrystals": 2,
                "isFlying": True,
                "supplyCost": 3,
                "supplyProvided": 0,
                "buildTicks": 160,
                "projectileId": entry["proj_ult"],
                "producesIds": [],
                "buildsIds": [],
                "abilityId": da["abilityId"],
                "abilityName": da["abilityName"],
                "abilitySummary": da["abilitySummary"],
                "abilityCooldownTicks": 280,
                "abilityRadiusMilliCells": 4500,
                "abilityPower": 180,
                "passiveName": da["passiveName"],
                "passiveSummary": da["passiveSummary"],
                "businessRuleRefs": ["RN-008", "RN-020"],
            })
            existing_ids.add(dragon_a_id)
            added += 1

        # 4. Special Apex Flying Dragon B (Black & Purple Fire Quasar Meteors)
        if dragon_b_id not in existing_ids:
            db = entry["dragonB"]
            data["objects"].append({
                "id": dragon_b_id,
                "name": db["name"],
                "faction": fac_id,
                "category": "aircraft",
                "roleSummary": db["roleSummary"],
                "maxHp": 1520,
                "maxShield": 560,
                "armor": 6,
                "moveSpeedMilliCellsPerSec": 4300,
                "attackDamage": 86,
                "attackRangeMilliCells": 8200,
                "attackCooldownTicks": 24,
                "splashRadiusMilliCells": 2100,
                "sightRangeMilliCells": 12000,
                "collisionRadiusMilliCells": 720,
                "manaCost": 380,
                "requiredCrystals": 3,
                "isFlying": True,
                "supplyCost": 4,
                "supplyProvided": 0,
                "buildTicks": 190,
                "projectileId": entry["proj_ult"],
                "producesIds": [],
                "buildsIds": [],
                "abilityId": db["abilityId"],
                "abilityName": db["abilityName"],
                "abilitySummary": db["abilitySummary"],
                "abilityCooldownTicks": 240,
                "abilityRadiusMilliCells": 4200,
                "abilityPower": 240,
                "passiveName": db["passiveName"],
                "passiveSummary": db["passiveSummary"],
                "businessRuleRefs": ["RN-008", "RN-020"],
            })
            existing_ids.add(dragon_b_id)
            added += 1

        # Wire Wall + 2 New Weapons into BOTH hero_<k> and bld_<k> `buildsIds`!
        hero_obj = obj_by_id.get(f"hero_{k}")
        if hero_obj is not None:
            add_unique(hero_obj["buildsIds"], wall_id)
            add_unique(hero_obj["buildsIds"], siege_id)
            add_unique(hero_obj["buildsIds"], reactor_id)
            # Only the Sovereign Hero summons/produces the 2 exclusive Special Dragons directly!
            add_unique(hero_obj["producesIds"], dragon_a_id)
            add_unique(hero_obj["producesIds"], dragon_b_id)

        bld_obj = obj_by_id.get(f"bld_{k}")
        if bld_obj is not None:
            add_unique(bld_obj["buildsIds"], wall_id)
            add_unique(bld_obj["buildsIds"], siege_id)
            add_unique(bld_obj["buildsIds"], reactor_id)

    CATALOG_PATH.write_text(json.dumps(data, indent=2, ensure_ascii=False) + "\n", encoding="utf-8")
    print(f"Upgraded catalog to v6.0.0: added {added} entities -> total {len(data['objects'])} objects!")


if __name__ == "__main__":
    main()
