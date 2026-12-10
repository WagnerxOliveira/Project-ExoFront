#!/usr/bin/env python3
"""
TERRAVEIN: SOVEREIGNS OF 3021 — Catalog Upgrader v6.0.0 -> v6.4.0 (149 objects)

Upgrades:
  - `schemaVersion`: "6.4.0"
  - All 6 Mana Crystals (`str_crystal_*`): larger presence (rad 1200) + active Sanctuary
    defense weapon with unique asymmetric attacks (8.3-9.0 range, 30-36 dmg)
  - All 6 Citadels (`bas_*`): monumental sculpted Blender 3D footprint (rad 1750)
  - All 6 Base Defense Towers (`wep_<fac>`): taller sculpted towers (rad 1180) with
    long-range territorial denial (11.8-12.6 range, 13.0 sight, 58-68 balanced damage)
"""

import json
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent
CATALOG_PATH = ROOT / "assets" / "data" / "game_objects.json"

CRYSTAL_DEFS = {
    "str_crystal_solar": {
        "proj": "prj_std_solar",
        "dmg": 32,
        "rng": 8600,
        "cd": 24,
        "sight": 9200,
        "note": " Defesa ativa: dispara feixe refrator prismático Helioprisma.",
    },
    "str_crystal_axiom": {
        "proj": "prj_std_axiom",
        "dmg": 30,
        "rng": 8800,
        "cd": 23,
        "sight": 9400,
        "note": " Defesa ativa: dispara arco voltaico quântico Tesseract.",
    },
    "str_crystal_cyborg": {
        "proj": "prj_std_cyborg",
        "dmg": 36,
        "rng": 8400,
        "cd": 25,
        "sight": 9000,
        "note": " Defesa ativa: dispara lança termo-cinética rubro-âmbar.",
    },
    "str_crystal_alien": {
        "proj": "prj_std_alien",
        "dmg": 34,
        "rng": 9000,
        "cd": 26,
        "sight": 9600,
        "note": " Defesa ativa: dispara pulso gravitacional de Quasar.",
    },
    "str_crystal_gaia": {
        "proj": "prj_std_gaia",
        "dmg": 35,
        "rng": 8300,
        "cd": 24,
        "sight": 8900,
        "note": " Defesa ativa: dispara dardo cristalino bio-ácido esmeralda.",
    },
    "str_crystal_virus": {
        "proj": "prj_std_virus",
        "dmg": 30,
        "rng": 8600,
        "cd": 21,
        "sight": 9200,
        "note": " Defesa ativa: dispara espiral nanoviral Capsídeo-Ω.",
    },
}

TOWER_STATS = {
    "wep_solar": {"dmg": 60, "rng": 12200, "cd": 16},
    "wep_axiom": {"dmg": 58, "rng": 12400, "cd": 15},
    "wep_cyborg": {"dmg": 66, "rng": 11800, "cd": 15},
    "wep_alien": {"dmg": 64, "rng": 12600, "cd": 17},
    "wep_gaia": {"dmg": 68, "rng": 11800, "cd": 17},
    "wep_virus": {"dmg": 58, "rng": 12000, "cd": 14},
}


def main():
    data = json.loads(CATALOG_PATH.read_text(encoding="utf-8"))
    data["schemaVersion"] = "6.4.0"

    c_count = 0
    b_count = 0
    t_count = 0
    for obj in data["objects"]:
        oid = obj["id"]
        if oid in CRYSTAL_DEFS:
            cfg = CRYSTAL_DEFS[oid]
            obj["collisionRadiusMilliCells"] = 1200
            obj["attackDamage"] = cfg["dmg"]
            obj["attackRangeMilliCells"] = cfg["rng"]
            obj["attackCooldownTicks"] = cfg["cd"]
            obj["sightRangeMilliCells"] = cfg["sight"]
            obj["projectileId"] = cfg["proj"]
            if "Defesa ativa:" not in obj["roleSummary"]:
                obj["roleSummary"] = obj["roleSummary"].rstrip() + cfg["note"]
            c_count += 1
        elif oid.startswith("bas_") and oid.count("_") == 1:
            obj["collisionRadiusMilliCells"] = 1750
            b_count += 1
        elif oid in TOWER_STATS:
            cfg = TOWER_STATS[oid]
            obj["collisionRadiusMilliCells"] = 1180
            obj["sightRangeMilliCells"] = 13000
            obj["attackDamage"] = cfg["dmg"]
            obj["attackRangeMilliCells"] = cfg["rng"]
            obj["attackCooldownTicks"] = cfg["cd"]
            t_count += 1

    CATALOG_PATH.write_text(
        json.dumps(data, indent=2, ensure_ascii=False) + "\n",
        encoding="utf-8",
    )
    print(
        f"[v640] Catalog upgraded to {data['schemaVersion']}: "
        f"{c_count} crystals, {b_count} citadels, {t_count} towers ({len(data['objects'])} total)."
    )


if __name__ == "__main__":
    main()
