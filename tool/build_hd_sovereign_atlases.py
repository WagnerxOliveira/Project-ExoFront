#!/usr/bin/env python3
"""
TERRAVEIN: SOVEREIGNS OF 3021 — Deterministic HD 2.5D Sovereign & Valley Atlas Builder (v5.0.1).

Processes all isolated official artworks across the 6 Sovereigns in
`REFERENCIAS/personagens_e_tropas/*/isolados/*.png` plus terrain/landmark tiles in
`REFERENCIAS/ambientes_do_mapa/` with surgical deterministic matting:
  1. Targeted normalized caption/header rectangle erasure (`erase_rects`) — removes
     reference-sheet labels ("1. Estado Solo", "3. Estado Supremo", "NYX-PHAGE", etc.)
     and pink/cyan divider bars WITHOUT clipping helmets, halos, wings, or tentacles;
  2. Pre-BFS thin card-frame line breaker — opens enclosed rectangular card frames
     (`mon_solar`, `mnt_solar`, `hero_alien`, `str_crystal_solar`) so exterior BFS
     drains 100% of trapped dark card interiors cleanly;
  3. Exterior-only 4-connected BFS + large exact-card pocket draining (NEVER punches
     holes inside dark armor, fur, scales, or tank treads!);
  4. Connected-component subject isolation;
  5. Soft-matte exterior glow feathering + RGB chroma de-spill (eliminates rectangular
     dark card glows and black/purple/teal edge halos completely);
  6. Premultiplied-alpha Lanczos HD resizing + deterministic shelf packing with 4px gutters;
  7. Typed manifest `assets/atlases/hd_atlas_manifest.json` consumed in O(1) at runtime
     by `HdIsometricAtlasRenderer` (and compatible with the optional Unity 6 bridge).
"""

from __future__ import annotations

import json
import math
import statistics
import time
from collections import deque
from dataclasses import dataclass
from pathlib import Path
from typing import Dict, List, Tuple

from PIL import Image, ImageChops, ImageFilter

REPO_ROOT = Path(__file__).resolve().parent.parent
REF_CHARS = REPO_ROOT / "REFERENCIAS" / "personagens_e_tropas"
REF_ENV = REPO_ROOT / "REFERENCIAS" / "ambientes_do_mapa"
OUT_DIR = REPO_ROOT / "assets" / "atlases"

PADDING = 4


@dataclass(frozen=True)
class SpriteSpec:
    manifest_key: str
    filename: str
    max_dim: int
    anchor_x: float
    anchor_y: float
    cell_scale: float
    base_facing: str
    muzzle_offset: Tuple[float, float]
    rig_pivot: Tuple[float, float]
    crop_top_pct: float = 0.0
    crop_bot_pct: float = 0.0
    # Normalized (x0, y0, x1, y1) rectangles of reference captions/divider bars to pre-clear to bg
    erase_rects: Tuple[Tuple[float, float, float, float], ...] = ()
    # Optional boosted exterior background color tolerance for dark radial-glow cards
    bg_tol: float = 0.0
    # Optional dark-card ceiling (max(r,g,b) <= dark_bg_ceil with low/card-tinted brightness)
    dark_bg_ceil: int = 0
    # Number of exterior soft-matte feather rings (default 2, higher for radial-glow cards)
    glow_rings: int = 2
    # Whether to drain large enclosed exact-card-color pockets (>= min_pocket_px)
    drain_card_pockets: bool = False


FACTION_SPECS: Dict[str, Tuple[str, List[SpriteSpec]]] = {
    "solar": (
        "Aurélio_Vance_personagem",
        [
            SpriteSpec("hero_solar:solo", "01_hero_solar_estado_solo.png", 300, 0.50, 0.92, 2.55, "right", (0.78, 0.44), (0.50, 0.42), bg_tol=22.0),
            SpriteSpec("hero_solar:mounted", "02_hero_solar_estado_montado.png", 312, 0.50, 0.80, 3.05, "right", (0.82, 0.38), (0.50, 0.46), bg_tol=22.0, drain_card_pockets=True),
            SpriteSpec("hero_solar:supreme", "03_hero_solar_estado_supremo.png", 320, 0.50, 0.82, 3.20, "right", (0.86, 0.36), (0.50, 0.45), bg_tol=22.0),
            SpriteSpec("bld_solar", "04_bld_solar_engenheiro_sinaptico_lumen_4.png", 240, 0.50, 0.86, 2.05, "right", (0.76, 0.48), (0.50, 0.48), bg_tol=22.0),
            SpriteSpec(
                "mnt_solar",
                "05_mnt_solar_grifo_fotonico_aether_ix.png",
                264, 0.50, 0.72, 2.55, "left", (0.20, 0.42), (0.50, 0.46),
                bg_tol=26.0,
                dark_bg_ceil=44,
                glow_rings=5,
                drain_card_pockets=True,
            ),
            SpriteSpec(
                "mon_solar",
                "06_mon_solar_serafim_de_plasma_vivente.png",
                264, 0.50, 0.78, 2.45, "right", (0.78, 0.40), (0.50, 0.44),
                bg_tol=28.0,
                dark_bg_ceil=46,
                glow_rings=6,
                drain_card_pockets=True,
            ),
            SpriteSpec("mac_solar", "07_mac_solar_colosso_prisma_tita_mk_ix.png", 276, 0.50, 0.86, 2.70, "left", (0.14, 0.38), (0.52, 0.42), bg_tol=22.0),
            SpriteSpec("air_solar", "08_air_solar_interceptador_delta_helios_v.png", 268, 0.50, 0.58, 2.55, "left", (0.14, 0.48), (0.50, 0.50), bg_tol=22.0),
            SpriteSpec("ult_solar", "09_ult_solar_lanca_orbital_alvorada_omega.png", 248, 0.50, 0.60, 2.30, "right", (0.88, 0.36), (0.50, 0.50), bg_tol=22.0),
            SpriteSpec("bas_solar", "10_bas_solar_cidadela_noosferica_lumina.png", 312, 0.50, 0.84, 3.15, "right", (0.50, 0.24), (0.50, 0.38), bg_tol=22.0),
            SpriteSpec("rea_solar", "11_rea_solar_usina_helioprisma_torres_gemeas.png", 284, 0.50, 0.85, 2.85, "right", (0.50, 0.22), (0.50, 0.40), bg_tol=22.0),
            SpriteSpec(
                "str_crystal_solar",
                "12_str_crystal_solar_cristal_solar_helioprisma.png",
                248, 0.50, 0.86, 2.45, "right", (0.50, 0.25), (0.50, 0.42),
                bg_tol=26.0,
                dark_bg_ceil=42,
                glow_rings=5,
                drain_card_pockets=True,
            ),
            SpriteSpec("wep_solar", "13_wep_solar_obelisco_refrator_helio_sentinela.png", 256, 0.50, 0.86, 2.55, "right", (0.64, 0.24), (0.50, 0.34), bg_tol=22.0),
        ],
    ),
    "axiom": (
        "AXIOM_0_personagem",
        [
            SpriteSpec("hero_axiom:solo", "01_axiom_0_estado_solo.png", 300, 0.50, 0.90, 2.55, "right", (0.76, 0.42), (0.50, 0.42)),
            SpriteSpec("hero_axiom:mounted", "02_axiom_0_estado_montado.png", 312, 0.50, 0.80, 3.05, "right", (0.80, 0.40), (0.50, 0.46)),
            SpriteSpec("hero_axiom:supreme", "03_axiom_0_estado_supremo_kronos_null.png", 320, 0.50, 0.80, 3.20, "right", (0.88, 0.40), (0.50, 0.45)),
            SpriteSpec("bld_axiom", "04_bld_axiom_drone_arquimedes_x.png", 240, 0.50, 0.78, 2.05, "left", (0.26, 0.48), (0.50, 0.48)),
            SpriteSpec("mnt_axiom", "05_mnt_axiom_corcel_mag_lev_tesseract.png", 264, 0.50, 0.76, 2.55, "left", (0.20, 0.44), (0.50, 0.48)),
            SpriteSpec("mon_axiom", "06_mon_axiom_aracno_chaos_polimorfico.png", 264, 0.50, 0.86, 2.50, "left", (0.20, 0.40), (0.50, 0.44)),
            SpriteSpec("mac_axiom", "07_mac_axiom_aniquilador_hexa_goliath.png", 280, 0.50, 0.86, 2.75, "left", (0.16, 0.36), (0.50, 0.40)),
            SpriteSpec("air_axiom", "08_air_axiom_bombardeiro_manta_calculo_zero.png", 268, 0.50, 0.58, 2.55, "left", (0.16, 0.50), (0.50, 0.50)),
            SpriteSpec("ult_axiom", "09_ult_axiom_canhao_kronos_null.png", 248, 0.50, 0.58, 2.30, "right", (0.88, 0.42), (0.50, 0.50)),
            SpriteSpec("wep_axiom_mod", "10_wep_axiom_torre_gauss_modulo.png", 220, 0.50, 0.84, 2.35, "right", (0.78, 0.38), (0.50, 0.44)),
            SpriteSpec("wep_axiom", "11_wep_axiom_torre_gauss_mk_xii.png", 256, 0.50, 0.86, 2.55, "left", (0.26, 0.28), (0.50, 0.36)),
            SpriteSpec("bas_axiom", "12_bas_axiom_forja_matricial_omni_core.png", 312, 0.50, 0.84, 3.15, "right", (0.50, 0.26), (0.50, 0.40)),
            SpriteSpec("rea_axiom", "13_rea_axiom_reator_esferas_duplas.png", 284, 0.50, 0.85, 2.85, "right", (0.50, 0.26), (0.50, 0.42)),
            SpriteSpec("str_crystal_axiom", "14_str_crystal_axiom_cristal_tesseract.png", 248, 0.50, 0.86, 2.45, "right", (0.50, 0.25), (0.50, 0.42)),
        ],
    ),
    "cyborg": (
        "Cromo_Valquíria_personagem",
        [
            SpriteSpec("hero_cyborg:solo", "01_hero_cyborg_valeria_estado_solo.png", 300, 0.50, 0.92, 2.55, "right", (0.78, 0.42), (0.50, 0.42)),
            SpriteSpec("hero_cyborg:mounted", "02_hero_cyborg_valeria_estado_montado.png", 312, 0.50, 0.88, 3.00, "right", (0.82, 0.42), (0.50, 0.48)),
            SpriteSpec("hero_cyborg:supreme", "03_hero_cyborg_valeria_estado_supremo.png", 320, 0.50, 0.88, 3.15, "left", (0.14, 0.38), (0.50, 0.46)),
            SpriteSpec("bld_cyborg", "04_bld_cyborg_tecno_forjador_vulcano_7.png", 244, 0.50, 0.86, 2.10, "left", (0.24, 0.46), (0.50, 0.48)),
            SpriteSpec("mnt_cyborg", "05_mnt_cyborg_lobo_blindado_fenrir_v8.png", 264, 0.50, 0.88, 2.50, "left", (0.18, 0.44), (0.50, 0.50)),
            SpriteSpec("mon_cyborg", "06_mon_cyborg_quimera_cromo_carniceira.png", 264, 0.50, 0.88, 2.50, "left", (0.20, 0.42), (0.50, 0.46)),
            SpriteSpec("mac_cyborg", "07_mac_cyborg_mecha_centuriao_valkyr.png", 280, 0.50, 0.88, 2.75, "left", (0.18, 0.36), (0.50, 0.40)),
            SpriteSpec("air_cyborg", "08_air_cyborg_gunship_valquiria_h.png", 268, 0.50, 0.60, 2.55, "left", (0.16, 0.48), (0.50, 0.48), crop_bot_pct=0.14),
            SpriteSpec("ult_cyborg", "09_ult_cyborg_alabarda_ragnarok_prime.png", 248, 0.50, 0.60, 2.30, "right", (0.88, 0.38), (0.50, 0.50)),
            SpriteSpec("wep_cyborg", "10_wep_cyborg_bateria_vulcao_cromo.png", 256, 0.50, 0.86, 2.55, "left", (0.24, 0.30), (0.50, 0.38)),
            SpriteSpec("bas_cyborg", "11_bas_cyborg_bastiao_valhala_prime.png", 312, 0.50, 0.84, 3.15, "right", (0.50, 0.24), (0.50, 0.40)),
            SpriteSpec("rea_cyborg", "12_rea_cyborg_heliporto_valquiria_h.png", 284, 0.50, 0.85, 2.85, "right", (0.50, 0.28), (0.50, 0.44), crop_top_pct=0.06),
            SpriteSpec("str_crystal_cyborg", "13_str_crystal_cyborg_termo_cromo_rubro.png", 248, 0.50, 0.86, 2.45, "right", (0.50, 0.25), (0.50, 0.42)),
            SpriteSpec("prj_std_cyborg", "14_prj_cyborg_projeteis_termo_cineticos.png", 192, 0.50, 0.50, 1.50, "right", (0.90, 0.50), (0.50, 0.50)),
        ],
    ),
    "alien": (
        "Zha_Kael_personagem",
        [
            SpriteSpec(
                "hero_alien:solo",
                "01_zhakael_estado_solo.png",
                300, 0.50, 0.90, 2.55, "right", (0.76, 0.40), (0.50, 0.42),
                erase_rects=((0.0, 0.0, 0.34, 0.075),),
                bg_tol=34.0,
                glow_rings=7,
            ),
            SpriteSpec(
                "hero_alien:mounted",
                "02_zhakael_estado_montado.png",
                312, 0.50, 0.78, 3.05, "right", (0.82, 0.38), (0.50, 0.45),
                erase_rects=((0.0, 0.0, 0.45, 0.105),),
                bg_tol=34.0,
                glow_rings=7,
            ),
            SpriteSpec(
                "hero_alien:supreme",
                "03_zhakael_estado_supremo.png",
                320, 0.50, 0.80, 3.20, "right", (0.84, 0.34), (0.50, 0.44),
                erase_rects=((0.0, 0.0, 0.45, 0.125),),
                bg_tol=38.0,
                glow_rings=8,
            ),
            SpriteSpec("bld_alien", "04_bld_alien_tecelao_astral_acolito_9.png", 240, 0.50, 0.80, 2.05, "left", (0.24, 0.46), (0.50, 0.46)),
            SpriteSpec("mnt_alien", "05_mnt_alien_arraia_celeste_nebulosa_x.png", 264, 0.50, 0.64, 2.55, "left", (0.18, 0.46), (0.50, 0.50)),
            SpriteSpec("mon_alien", "06_mon_alien_leviata_do_vacuo_estelar.png", 268, 0.50, 0.76, 2.55, "left", (0.18, 0.44), (0.50, 0.46)),
            SpriteSpec("mac_alien", "07_mac_alien_tripode_gravitacional_arconte_veyr.png", 280, 0.50, 0.88, 2.75, "left", (0.24, 0.34), (0.50, 0.38)),
            SpriteSpec("air_alien", "08_air_alien_cruzador_de_dobra_auriga_ix.png", 272, 0.50, 0.58, 2.60, "left", (0.14, 0.48), (0.50, 0.50)),
            SpriteSpec("ult_alien", "09_ult_alien_cetro_de_quasar_estrela_de_veyr.png", 248, 0.50, 0.58, 2.30, "right", (0.72, 0.24), (0.50, 0.48)),
            SpriteSpec("bas_alien", "10_bas_alien_pinaculo_dimensional_zenite_veyr.png", 312, 0.50, 0.85, 3.15, "right", (0.50, 0.20), (0.50, 0.38)),
            SpriteSpec("rea_alien", "11_rea_alien_matriz_anelar_de_plasma_veyr.png", 284, 0.50, 0.84, 2.85, "right", (0.50, 0.28), (0.50, 0.44)),
            SpriteSpec(
                "str_crystal_alien",
                "12_str_crystal_alien_cristal_astral_de_quasar.png",
                248, 0.50, 0.86, 2.45, "right", (0.50, 0.24), (0.50, 0.42),
                bg_tol=40.0,
                dark_bg_ceil=64,
                glow_rings=7,
            ),
            SpriteSpec("wep_alien", "13_wep_alien_pilar_de_dobra_prisma_vazio.png", 256, 0.50, 0.86, 2.55, "right", (0.64, 0.24), (0.50, 0.36)),
        ],
    ),
    "gaia": (
        "krag_mora_personagem",
        [
            SpriteSpec("hero_gaia:solo", "hero_gaia_solo.png", 300, 0.50, 0.90, 2.60, "right", (0.78, 0.44), (0.50, 0.44)),
            SpriteSpec("hero_gaia:mounted", "hero_gaia_montado.png", 312, 0.50, 0.88, 3.05, "right", (0.82, 0.40), (0.50, 0.48)),
            SpriteSpec("hero_gaia:supreme", "hero_gaia_supremo.png", 320, 0.50, 0.88, 3.15, "right", (0.86, 0.38), (0.50, 0.46)),
            SpriteSpec("bld_gaia", "bld_gaia_larva_mestre.png", 240, 0.50, 0.88, 2.05, "left", (0.22, 0.52), (0.50, 0.52)),
            SpriteSpec("mnt_gaia", "mnt_gaia_behemoth_escama_trovao.png", 268, 0.50, 0.88, 2.60, "left", (0.18, 0.42), (0.50, 0.48)),
            SpriteSpec("mon_gaia", "mon_gaia_carnifex_draconico.png", 268, 0.50, 0.88, 2.55, "left", (0.18, 0.42), (0.50, 0.46)),
            SpriteSpec("mac_gaia", "mac_gaia_morteiro_carapaca_tita.png", 280, 0.50, 0.88, 2.75, "left", (0.32, 0.24), (0.50, 0.42)),
            SpriteSpec("air_gaia", "air_gaia_wyvern_trovao_verde.png", 276, 0.50, 0.60, 2.65, "left", (0.16, 0.44), (0.50, 0.48)),
            SpriteSpec("ult_gaia", "ult_gaia_coracao_de_gaia.png", 248, 0.50, 0.60, 2.30, "left", (0.16, 0.42), (0.50, 0.50)),
            SpriteSpec("bas_gaia", "bas_gaia_catedral_ninho.png", 312, 0.50, 0.85, 3.15, "right", (0.50, 0.24), (0.50, 0.42)),
            SpriteSpec("rea_gaia", "rea_gaia_abobada_incubadora.png", 284, 0.50, 0.85, 2.85, "right", (0.50, 0.28), (0.50, 0.44)),
            SpriteSpec("str_crystal_gaia", "str_crystal_gaia_bio_esmeralda.png", 248, 0.50, 0.86, 2.45, "right", (0.50, 0.24), (0.50, 0.42)),
            SpriteSpec("wep_gaia", "wep_gaia_espinho_neuro_acido.png", 256, 0.50, 0.88, 2.55, "left", (0.38, 0.22), (0.50, 0.36)),
            SpriteSpec("prj_std_gaia", "prj_std_gaia_espinho.png", 160, 0.50, 0.50, 1.35, "right", (0.90, 0.50), (0.50, 0.50)),
            SpriteSpec("prj_ult_gaia", "prj_ult_gaia_meteoro.png", 192, 0.50, 0.50, 1.65, "left", (0.15, 0.50), (0.50, 0.50)),
        ],
    ),
    "virus": (
        "Nyx_Phage_personagem",
        [
            SpriteSpec(
                "hero_virus:solo",
                "01_nyx_phage_solo.png",
                300, 0.50, 0.90, 2.55, "right", (0.78, 0.42), (0.50, 0.44),
                erase_rects=((0.0, 0.0, 0.72, 0.13), (0.0, 0.0, 0.34, 0.205)),
                bg_tol=24.0,
                glow_rings=4,
            ),
            SpriteSpec(
                "hero_virus:mounted",
                "02_nyx_phage_montado.png",
                316, 0.50, 0.80, 3.05, "right", (0.84, 0.40), (0.50, 0.46),
                crop_top_pct=0.02,
                crop_bot_pct=0.14,
                erase_rects=((0.0, 0.40, 0.36, 0.55), (0.54, 0.83, 1.0, 1.0)),
                bg_tol=24.0,
                glow_rings=4,
            ),
            SpriteSpec(
                "hero_virus:supreme",
                "03_nyx_phage_supremo.png",
                320, 0.50, 0.82, 3.20, "right", (0.86, 0.38), (0.50, 0.45),
                crop_top_pct=0.01,
                crop_bot_pct=0.12,
                erase_rects=((0.0, 0.08, 0.425, 0.25), (0.30, 0.87, 1.0, 1.0)),
                bg_tol=24.0,
                glow_rings=4,
            ),
            SpriteSpec(
                "mnt_virus",
                "04_mnt_virus_serpente_quantica_helicoide.png",
                276, 0.50, 0.72, 2.65, "right", (0.84, 0.44), (0.50, 0.48),
                crop_top_pct=0.02,
                crop_bot_pct=0.14,
                erase_rects=((0.0, 0.40, 0.36, 0.55), (0.54, 0.83, 1.0, 1.0)),
                bg_tol=24.0,
                glow_rings=4,
            ),
            SpriteSpec("bld_virus", "05_bld_virus_vetor_replicante_capside_alfa.png", 240, 0.50, 0.86, 2.05, "left", (0.26, 0.46), (0.50, 0.48), crop_bot_pct=0.12),
            SpriteSpec("mon_virus", "06_mon_virus_aberracao_polimorfica_phage_x.png", 264, 0.50, 0.86, 2.50, "left", (0.20, 0.42), (0.50, 0.46), crop_bot_pct=0.12),
            SpriteSpec("mac_virus", "07_mac_virus_devastador_quimico_capside_pesada.png", 280, 0.50, 0.86, 2.75, "left", (0.16, 0.38), (0.50, 0.42), crop_bot_pct=0.13),
            SpriteSpec("air_virus", "08_air_virus_dispersor_aereo_nuvem_negra.png", 268, 0.50, 0.60, 2.55, "left", (0.18, 0.48), (0.50, 0.48), crop_bot_pct=0.13),
            SpriteSpec(
                "ult_virus",
                "09_ult_virus_foice_molecular_paciente_zero_omega.png",
                248, 0.50, 0.60, 2.30, "right", (0.84, 0.36), (0.50, 0.48),
                crop_bot_pct=0.13,
                bg_tol=26.0,
                glow_rings=5,
            ),
            SpriteSpec("bas_virus", "10_bas_virus_nucleo_incubador_capside_suprema.png", 312, 0.50, 0.85, 3.15, "right", (0.50, 0.24), (0.50, 0.42), crop_bot_pct=0.12),
            SpriteSpec("rea_virus", "11_rea_virus_silo_pandemico_nanoviral_omega.png", 284, 0.50, 0.85, 2.85, "right", (0.50, 0.24), (0.50, 0.42), crop_bot_pct=0.12),
            SpriteSpec("str_crystal_virus", "12_str_crystal_virus_cristal_nanoviral_capside_omega.png", 248, 0.50, 0.86, 2.45, "right", (0.50, 0.24), (0.50, 0.42), crop_bot_pct=0.12),
            SpriteSpec("wep_virus", "13_wep_virus_torre_injetora_de_nanovirus.png", 256, 0.50, 0.86, 2.55, "right", (0.64, 0.24), (0.50, 0.36), crop_bot_pct=0.12),
        ],
    ),
}


def _color_dist_sq(r: int, g: int, b: int, br: int, bg: int, bb: int) -> int:
    dr = r - br
    dg = g - bg
    db = b - bb
    return dr * dr + dg * dg + db * db


def clean_alpha_matte_and_despill(im: Image.Image, spec: SpriteSpec) -> Image.Image:
    """
    Clean-edge exterior alpha matting + caption pre-erasure + frame breaker +
    connected-component subject filter + soft glow feathering + RGB chroma de-spill.
    Never punches holes inside solid interior silhouettes.
    """
    rgba = im.convert("RGBA")
    orig_w, orig_h = rgba.size

    # Estimate outer border background RGB BEFORE cropping/erasing
    border_probe: List[Tuple[int, int, int, int]] = []
    px_orig = rgba.load()
    for x in range(0, orig_w, max(1, orig_w // 48)):
        border_probe.append(px_orig[x, 1])
        border_probe.append(px_orig[x, orig_h - 2])
    for y in range(0, orig_h, max(1, orig_h // 48)):
        border_probe.append(px_orig[1, y])
        border_probe.append(px_orig[orig_w - 2, y])

    transparent_probe = sum(1 for p in border_probe if p[3] < 24)
    if transparent_probe >= len(border_probe) * 0.55 and not spec.erase_rects:
        # Native RGBA cutout (e.g., AXIOM-0) — clean low-alpha dust only
        w, h = rgba.size
        raw = bytearray(rgba.tobytes())
        for i in range(w * h):
            off = i * 4
            if raw[off + 3] < 18:
                raw[off] = 0
                raw[off + 1] = 0
                raw[off + 2] = 0
                raw[off + 3] = 0
        return Image.frombytes("RGBA", (w, h), bytes(raw))

    probe_bg_r = int(statistics.median(p[0] for p in border_probe))
    probe_bg_g = int(statistics.median(p[1] for p in border_probe))
    probe_bg_b = int(statistics.median(p[2] for p in border_probe))

    # 0. Pre-erase targeted reference caption boxes (in original normalized coordinates!)
    if spec.erase_rects:
        fill_px = (probe_bg_r, probe_bg_g, probe_bg_b, 255)
        for rx0, ry0, rx1, ry1 in spec.erase_rects:
            ix0 = max(0, int(round(rx0 * orig_w)))
            iy0 = max(0, int(round(ry0 * orig_h)))
            ix1 = min(orig_w, int(round(rx1 * orig_w)))
            iy1 = min(orig_h, int(round(ry1 * orig_h)))
            for yy in range(iy0, iy1):
                for xx in range(ix0, ix1):
                    px_orig[xx, yy] = fill_px

    if spec.crop_top_pct > 0.0 or spec.crop_bot_pct > 0.0:
        y0 = int(round(orig_h * spec.crop_top_pct))
        y1 = int(round(orig_h * (1.0 - spec.crop_bot_pct)))
        if y1 > y0 + 16:
            rgba = rgba.crop((0, y0, orig_w, y1))

    w, h = rgba.size
    raw = bytearray(rgba.tobytes())
    n = w * h

    border_indices: List[int] = []
    for x in range(w):
        border_indices.append(x)
        border_indices.append((h - 1) * w + x)
    for y in range(1, h - 1):
        border_indices.append(y * w)
        border_indices.append(y * w + (w - 1))

    # 1. Estimate median background RGB from outer border frame
    br_vals: List[int] = []
    bg_vals: List[int] = []
    bb_vals: List[int] = []
    for idx in border_indices:
        off = idx * 4
        br_vals.append(raw[off])
        bg_vals.append(raw[off + 1])
        bb_vals.append(raw[off + 2])
    bg_r = int(statistics.median(br_vals))
    bg_g = int(statistics.median(bg_vals))
    bg_b = int(statistics.median(bb_vals))

    border_dists = sorted(
        math.sqrt(_color_dist_sq(raw[i * 4], raw[i * 4 + 1], raw[i * 4 + 2], bg_r, bg_g, bg_b))
        for i in border_indices
    )
    p85 = border_dists[int(len(border_dists) * 0.85)]
    base_hard = max(14.0, min(22.0, p85 * 1.45 + 10.5))
    hard_thresh = max(base_hard, spec.bg_tol) if spec.bg_tol > 0.0 else base_hard
    hard_sq = int(hard_thresh * hard_thresh)
    exact_bg_sq = int(min(13.0, base_hard * 0.65) ** 2)
    dark_ceil = spec.dark_bg_ceil

    def is_bg_pixel(off: int) -> bool:
        r = raw[off]
        g = raw[off + 1]
        b = raw[off + 2]
        if _color_dist_sq(r, g, b, bg_r, bg_g, bg_b) <= hard_sq:
            return True
        if dark_ceil > 0:
            mx = r if r >= g and r >= b else (g if g >= b else b)
            mn = r if r <= g and r <= b else (g if g <= b else b)
            # Dark navy/indigo/slate card glow (never eats bright cyan/violet/gold/white art!)
            if mx <= dark_ceil and (mx - mn) <= 44 and r <= dark_ceil - 8 and g <= dark_ceil - 4:
                return True
        return False

    # 1B. Pre-BFS Hairline Card-Frame Breaker (strictly for bright-armor boxed sheets like Solar):
    # Detect straight 1-2px grey card borders sandwiched by exact card bg
    bg_mask = bytearray(n)
    if spec.drain_card_pockets:
        for y in range(2, h - 2):
            row = y * w
            for x in range(2, w - 2):
                idx = row + x
                off = idx * 4
                r, g, b = raw[off], raw[off + 1], raw[off + 2]
                mx = max(r, g, b)
                mn = min(r, g, b)
                if mx < 120 and (mx - mn) < 42:
                    up_bg = is_bg_pixel((idx - w * 2) * 4)
                    dn_bg = is_bg_pixel((idx + w * 2) * 4)
                    lf_bg = is_bg_pixel((idx - 2) * 4)
                    rt_bg = is_bg_pixel((idx + 2) * 4)
                    if (up_bg and dn_bg) or (lf_bg and rt_bg):
                        bg_mask[idx] = 1

    # 2. Exterior-only 4-connected BFS (with inset seeds to bypass 1-4px outer card frames)
    q: deque[int] = deque()

    def try_seed(idx: int, thresh_sq: int) -> None:
        if bg_mask[idx]:
            return
        off = idx * 4
        if _color_dist_sq(raw[off], raw[off + 1], raw[off + 2], bg_r, bg_g, bg_b) <= thresh_sq or is_bg_pixel(off):
            bg_mask[idx] = 1
            q.append(idx)

    for idx in border_indices:
        try_seed(idx, hard_sq * 2)

    for inset in (4, 10, 18):
        if w > inset * 2 + 8 and h > inset * 2 + 8:
            for x in range(inset, w - inset, 2):
                try_seed(inset * w + x, exact_bg_sq)
                try_seed((h - 1 - inset) * w + x, exact_bg_sq)
            for y in range(inset, h - inset, 2):
                try_seed(y * w + inset, exact_bg_sq)
                try_seed(y * w + (w - 1 - inset), exact_bg_sq)

    def run_bfs() -> None:
        while q:
            cur = q.popleft()
            cx = cur % w
            cy = cur // w
            if cx > 0:
                nb = cur - 1
                if not bg_mask[nb] and is_bg_pixel(nb * 4):
                    bg_mask[nb] = 1
                    q.append(nb)
            if cx + 1 < w:
                nb = cur + 1
                if not bg_mask[nb] and is_bg_pixel(nb * 4):
                    bg_mask[nb] = 1
                    q.append(nb)
            if cy > 0:
                nb = cur - w
                if not bg_mask[nb] and is_bg_pixel(nb * 4):
                    bg_mask[nb] = 1
                    q.append(nb)
            if cy + 1 < h:
                nb = cur + w
                if not bg_mask[nb] and is_bg_pixel(nb * 4):
                    bg_mask[nb] = 1
                    q.append(nb)

    run_bfs()

    # 2A. For boxed reference sheets (`mon_solar`, `mnt_solar`, `hero_alien`, `str_crystal_solar`),
    #     drain large enclosed dark-card pockets (>= 160 px) trapped between wings/limbs/frames.
    if spec.drain_card_pockets:
        pocket_vis = bytearray(n)
        for idx in range(n):
            if bg_mask[idx] or pocket_vis[idx]:
                continue
            if not is_bg_pixel(idx * 4):
                continue
            pq: deque[int] = deque([idx])
            pocket_vis[idx] = 1
            members: List[int] = []
            while pq:
                c = pq.popleft()
                members.append(c)
                cx = c % w
                cy = c // w
                for nb in (
                    c - 1 if cx > 0 else -1,
                    c + 1 if cx + 1 < w else -1,
                    c - w if cy > 0 else -1,
                    c + w if cy + 1 < h else -1,
                ):
                    if nb >= 0 and not bg_mask[nb] and not pocket_vis[nb] and is_bg_pixel(nb * 4):
                        pocket_vis[nb] = 1
                        pq.append(nb)
            if len(members) >= 160:
                for m in members:
                    bg_mask[m] = 1
                    q.append(m)
        run_bfs()

    # 2B. Strip 1-3px hairline card-box border lines sandwiched by background (erases Solar/Alien frame lines cleanly!)
    for _ in range(4):
        strip: List[int] = []
        for y in range(2, h - 2):
            row = y * w
            for x in range(2, w - 2):
                idx = row + x
                if bg_mask[idx]:
                    continue
                horiz_thin = (bg_mask[idx - w] or bg_mask[idx - w * 2]) and (bg_mask[idx + w] or bg_mask[idx + w * 2])
                vert_thin = (bg_mask[idx - 1] or bg_mask[idx - 2]) and (bg_mask[idx + 1] or bg_mask[idx + 2])
                if horiz_thin or vert_thin:
                    off = idx * 4
                    r, g, b = raw[off], raw[off + 1], raw[off + 2]
                    if max(r, g, b) - min(r, g, b) < 52 and max(r, g, b) < 175:
                        strip.append(idx)
        if not strip:
            break
        for idx in strip:
            bg_mask[idx] = 1

    # 3. Connected-component subject filter: drop stray caption glyphs & 1-3px frame lines
    comp_id = [-1] * n
    comp_sizes: List[int] = []
    comp_bboxes: List[Tuple[int, int, int, int]] = []
    for idx in range(n):
        if bg_mask[idx] or comp_id[idx] != -1:
            continue
        cid = len(comp_sizes)
        cq: deque[int] = deque([idx])
        comp_id[idx] = cid
        sz = 0
        min_x = max_x = idx % w
        min_y = max_y = idx // w
        while cq:
            c = cq.popleft()
            sz += 1
            cx = c % w
            cy = c // w
            if cx < min_x:
                min_x = cx
            if cx > max_x:
                max_x = cx
            if cy < min_y:
                min_y = cy
            if cy > max_y:
                max_y = cy
            for nb in (
                c - 1 if cx > 0 else -1,
                c + 1 if cx + 1 < w else -1,
                c - w if cy > 0 else -1,
                c + w if cy + 1 < h else -1,
            ):
                if nb >= 0 and not bg_mask[nb] and comp_id[nb] == -1:
                    comp_id[nb] = cid
                    cq.append(nb)
        comp_sizes.append(sz)
        comp_bboxes.append((min_x, min_y, max_x, max_y))

    if comp_sizes:
        largest_cid = max(range(len(comp_sizes)), key=lambda i: comp_sizes[i])
        largest_sz = comp_sizes[largest_cid]
        lx0, ly0, lx1, ly1 = comp_bboxes[largest_cid]
        keep_comp = [False] * len(comp_sizes)
        keep_comp[largest_cid] = True

        for cid, sz in enumerate(comp_sizes):
            if cid == largest_cid:
                continue
            bx0, by0, bx1, by1 = comp_bboxes[cid]
            bw = bx1 - bx0 + 1
            bh = by1 - by0 + 1
            # Reject 1-4px thin card border lines anywhere
            if (bw <= 4 and bh >= 20) or (bh <= 4 and bw >= 20):
                continue
            # Reject tiny letter fragments / specks
            if sz < max(45, int(largest_sz * 0.0035)):
                continue
            # Keep substantial secondary parts (floating crystals, twin towers, halos, projectiles)
            if sz >= int(largest_sz * 0.025):
                keep_comp[cid] = True
                continue
            # Keep medium floating accents close to main body
            pad_x = max(24, int(w * 0.08))
            pad_y = max(24, int(h * 0.08))
            if bx1 >= lx0 - pad_x and bx0 <= lx1 + pad_x and by1 >= ly0 - pad_y and by0 <= ly1 + pad_y:
                keep_comp[cid] = True

        for idx in range(n):
            cid = comp_id[idx]
            if cid >= 0 and not keep_comp[cid]:
                bg_mask[idx] = 1

    # 4. Exterior soft-matte edge feathering + RGB chroma de-spill
    glow_soft_dist = hard_thresh + (34.0 if spec.glow_rings > 2 else 26.0)
    max_rings = spec.glow_rings
    halo_alpha = bytearray([255] * n)
    hq2: deque[Tuple[int, int]] = deque()
    visited_glow = bytearray(n)

    for y in range(h):
        row = y * w
        for x in range(w):
            idx = row + x
            if bg_mask[idx]:
                halo_alpha[idx] = 0
                continue
            if (
                (x > 0 and bg_mask[idx - 1])
                or (x + 1 < w and bg_mask[idx + 1])
                or (y > 0 and bg_mask[idx - w])
                or (y + 1 < h and bg_mask[idx + w])
            ):
                visited_glow[idx] = 1
                hq2.append((idx, 1))

    low_cut = hard_thresh * 0.78
    inv_span = 1.0 / max(1.0, glow_soft_dist - low_cut)

    while hq2:
        idx, depth = hq2.popleft()
        off = idx * 4
        r, g, b = raw[off], raw[off + 1], raw[off + 2]
        dist = math.sqrt(_color_dist_sq(r, g, b, bg_r, bg_g, bg_b))

        if dist < glow_soft_dist:
            alpha_f = max(0.0, min(1.0, (dist - low_cut) * inv_span))
            if depth >= max_rings:
                alpha_f = max(alpha_f, 0.55)
            halo_alpha[idx] = int(alpha_f * 255.0)
            if depth < max_rings:
                cx = idx % w
                cy = idx // w
                for nb in (
                    idx - 1 if cx > 0 else -1,
                    idx + 1 if cx + 1 < w else -1,
                    idx - w if cy > 0 else -1,
                    idx + w if cy + 1 < h else -1,
                ):
                    if nb >= 0 and not bg_mask[nb] and not visited_glow[nb]:
                        visited_glow[nb] = 1
                        hq2.append((nb, depth + 1))

    # Apply alpha & Chroma De-Spill
    for idx in range(n):
        off = idx * 4
        a = halo_alpha[idx]
        if a <= 14:
            raw[off] = 0
            raw[off + 1] = 0
            raw[off + 2] = 0
            raw[off + 3] = 0
        elif a < 250:
            af = a / 255.0
            denom = max(af, 0.30)
            bg_w = 1.0 - af
            fr = int((raw[off] - bg_w * bg_r) / denom)
            fg = int((raw[off + 1] - bg_w * bg_g) / denom)
            fb = int((raw[off + 2] - bg_w * bg_b) / denom)
            raw[off] = 0 if fr < 0 else (255 if fr > 255 else fr)
            raw[off + 1] = 0 if fg < 0 else (255 if fg > 255 else fg)
            raw[off + 2] = 0 if fb < 0 else (255 if fb > 255 else fb)
            raw[off + 3] = a

    out = Image.frombytes("RGBA", (w, h), bytes(raw))
    r_ch, g_ch, b_ch, a_ch = out.split()
    a_smooth = ImageChops.darker(a_ch, a_ch.filter(ImageFilter.GaussianBlur(radius=0.55)))
    a_bytes = bytearray(a_ch.tobytes())
    s_bytes = a_smooth.tobytes()
    for i in range(len(a_bytes)):
        if a_bytes[i] < 238:
            a_bytes[i] = s_bytes[i]
    return Image.merge("RGBA", (r_ch, g_ch, b_ch, Image.frombytes("L", (w, h), bytes(a_bytes))))


def trim_and_resize_hd(im: Image.Image, max_dim: int) -> Image.Image:
    """Tightly trims transparent margins and resizes cleanly in premultiplied RGBa space."""
    alpha = im.getchannel("A")
    mask = alpha.point(lambda a: 255 if a >= 22 else 0)
    bbox = mask.getbbox()
    if bbox is None:
        return im.resize((min(64, max_dim), min(64, max_dim)), Image.Resampling.LANCZOS)

    x0 = max(0, bbox[0] - 2)
    y0 = max(0, bbox[1] - 2)
    x1 = min(im.width, bbox[2] + 2)
    y1 = min(im.height, bbox[3] + 2)
    cropped = im.crop((x0, y0, x1, y1))

    cw, ch = cropped.size
    scale = min(1.0, max_dim / max(cw, ch))
    if scale < 0.999:
        nw = max(16, int(round(cw * scale)))
        nh = max(16, int(round(ch * scale)))
        premult = cropped.convert("RGBa")
        resized = premult.resize((nw, nh), Image.Resampling.LANCZOS)
        return resized.convert("RGBA")
    return cropped


def pack_shelf_atlas(
    items: List[Tuple[str, Image.Image, dict]],
    max_width: int = 1280,
) -> Tuple[Image.Image, Dict[str, dict]]:
    """Deterministic shelf-packer with 4px gutters to prevent bilinear UV bleed."""
    ordered = sorted(items, key=lambda it: (-it[1].height, it[0]))
    placements: List[Tuple[str, Image.Image, dict, int, int]] = []
    cur_x = PADDING
    cur_y = PADDING
    shelf_h = 0
    used_w = PADDING

    for key, img, meta in ordered:
        w, h = img.size
        if cur_x + w + PADDING > max_width and cur_x > PADDING:
            cur_x = PADDING
            cur_y += shelf_h + PADDING
            shelf_h = 0
        placements.append((key, img, meta, cur_x, cur_y))
        cur_x += w + PADDING
        if cur_x > used_w:
            used_w = cur_x
        if h > shelf_h:
            shelf_h = h

    atlas_w = max(64, min(max_width, used_w))
    atlas_h = max(64, cur_y + shelf_h + PADDING)
    atlas = Image.new("RGBA", (atlas_w, atlas_h), (0, 0, 0, 0))
    entries: Dict[str, dict] = {}

    for key, img, meta, px, py in placements:
        atlas.paste(img, (px, py))
        w, h = img.size
        entries[key] = {
            **meta,
            "x": px,
            "y": py,
            "w": w,
            "h": h,
            "u0": round(px / atlas_w, 6),
            "v0": round(py / atlas_h, 6),
            "u1": round((px + w) / atlas_w, 6),
            "v1": round((py + h) / atlas_h, 6),
        }

    return atlas, entries


def build_valley_env_atlas() -> Tuple[Image.Image, Dict[str, dict]]:
    """Packs HD environmental ground/architecture textures from REFERENCIAS/ambientes_do_mapa/."""
    env_items: List[Tuple[str, Image.Image, dict]] = []
    sources = [
        ("env_meadow_grass_stone", REF_ENV / "chao_com_grama_pedra.png", 320),
        ("env_basalt_cobble", REF_ENV / "tijolo_pedra_chao.png", 320),
        ("env_bridge_deck_ref", REF_ENV / "7AY3QUFDZVPHZKCJSAODGQ5PJQ.png", 320),
        ("env_valley_terrain_ref", REF_ENV / "ambientes_do_mapa.jpg", 384),
        ("env_terravein_glow_ref", REF_ENV / "referencia2.jpg", 384),
    ]
    for key, path, max_dim in sources:
        if not path.exists():
            continue
        im = Image.open(path).convert("RGBA")
        # Crop bottom 12% UI/dimension badges from raw meadow reference photo so tile is 100% clean
        if key == "env_meadow_grass_stone":
            im = im.crop((0, 0, im.width, int(im.height * 0.88)))
        scale = min(1.0, max_dim / max(im.width, im.height))
        nw = max(32, int(round(im.width * scale)))
        nh = max(32, int(round(im.height * scale)))
        resized = im.resize((nw, nh), Image.Resampling.LANCZOS)
        env_items.append(
            (
                key,
                resized,
                {
                    "atlas": "atlas_valley_env.png",
                    "faction": "neutral",
                    "anchorX": 0.5,
                    "anchorY": 0.5,
                    "cellScale": 4.0,
                    "baseFacing": "right",
                    "muzzleOffset": [0.5, 0.5],
                    "rigPivot": [0.5, 0.5],
                },
            )
        )
    return pack_shelf_atlas(env_items, max_width=1024)


def main() -> None:
    t0 = time.perf_counter()
    OUT_DIR.mkdir(parents=True, exist_ok=True)

    manifest: dict = {
        "schemaVersion": "5.0.0",
        "generatedBy": "tool/build_hd_sovereign_atlases.py",
        "atlases": {},
        "sprites": {},
    }

    total_sprites = 0
    for fac_key, (folder_name, specs) in FACTION_SPECS.items():
        iso_dir = REF_CHARS / folder_name / "isolados"
        atlas_filename = f"atlas_{fac_key}.png"
        packed_items: List[Tuple[str, Image.Image, dict]] = []

        for spec in specs:
            src_path = iso_dir / spec.filename
            if not src_path.exists():
                raise FileNotFoundError(f"Missing official reference isolate: {src_path}")
            src_img = Image.open(src_path)
            cleaned = clean_alpha_matte_and_despill(src_img, spec)
            hd_sprite = trim_and_resize_hd(cleaned, max_dim=spec.max_dim)
            packed_items.append(
                (
                    spec.manifest_key,
                    hd_sprite,
                    {
                        "atlas": atlas_filename,
                        "faction": fac_key,
                        "anchorX": spec.anchor_x,
                        "anchorY": spec.anchor_y,
                        "cellScale": spec.cell_scale,
                        "baseFacing": spec.base_facing,
                        "muzzleOffset": [spec.muzzle_offset[0], spec.muzzle_offset[1]],
                        "rigPivot": [spec.rig_pivot[0], spec.rig_pivot[1]],
                    },
                )
            )
            total_sprites += 1

        atlas_img, entries = pack_shelf_atlas(packed_items, max_width=1280)
        out_path = OUT_DIR / atlas_filename
        atlas_img.save(out_path, format="PNG", optimize=True, compress_level=9)
        size_kb = out_path.stat().st_size / 1024.0
        manifest["atlases"][atlas_filename] = {
            "width": atlas_img.width,
            "height": atlas_img.height,
            "spriteCount": len(entries),
            "bytes": out_path.stat().st_size,
        }
        manifest["sprites"].update(entries)
        print(
            f"[OK] {atlas_filename}: {atlas_img.width}x{atlas_img.height} "
            f"({len(entries)} sprites, {size_kb:.1f} KB)"
        )

    env_atlas, env_entries = build_valley_env_atlas()
    env_path = OUT_DIR / "atlas_valley_env.png"
    env_atlas.save(env_path, format="PNG", optimize=True, compress_level=9)
    manifest["atlases"]["atlas_valley_env.png"] = {
        "width": env_atlas.width,
        "height": env_atlas.height,
        "spriteCount": len(env_entries),
        "bytes": env_path.stat().st_size,
    }
    manifest["sprites"].update(env_entries)
    print(
        f"[OK] atlas_valley_env.png: {env_atlas.width}x{env_atlas.height} "
        f"({len(env_entries)} tiles, {env_path.stat().st_size / 1024.0:.1f} KB)"
    )

    manifest_path = OUT_DIR / "hd_atlas_manifest.json"
    manifest_path.write_text(
        json.dumps(manifest, indent=2, sort_keys=True) + "\n",
        encoding="utf-8",
    )
    elapsed = time.perf_counter() - t0
    print(
        f"\n[DONE] Packed {total_sprites} Sovereign sprites + {len(env_entries)} Valley tiles "
        f"into 7 HD PNG atlases + hd_atlas_manifest.json in {elapsed:.2f}s"
    )


if __name__ == "__main__":
    main()
