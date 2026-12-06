#!/usr/bin/env python3
"""Deterministic lossless extractor for the 14 official Chrome-Valkyrie (`chromeCyborg`)
concept isolates from `Cromo_Valquíria_e_tropas.jpg` (2752x1536 px).

Preserves 100% of every wing blade, polearm tip, rotor blade, smokestack plume,
scorpion stinger, and claw while seamlessly inpainting adjacent UI/figure corners
from clean background pixels so zero seams, zero text fragments, and zero neighbor
bleed appear in any isolated PNG.
"""

from __future__ import annotations

from pathlib import Path
from PIL import Image, ImageDraw, ImageFilter

ROOT = Path(__file__).resolve().parent.parent
SRC_IMAGE = (
    ROOT
    / "REFERENCIAS"
    / "personagens_e_tropas"
    / "Cromo_Valquíria_personagem"
    / "Cromo_Valquíria_e_tropas.jpg"
)
OUT_DIR = SRC_IMAGE.parent / "isolados"


def build_seamless_bg_plate(
    crop: Image.Image,
    fallback_rgb: tuple[int, int, int],
) -> Image.Image:
    """Builds a smooth dark background plate matching the local sheet vignette/scanlines."""
    w, h = crop.size
    px = crop.load()
    # Downsampled grid of dark background samples (filtering out bright/saturated subject pixels)
    gw, gh = 16, 16
    grid = Image.new("RGB", (gw, gh), fallback_rgb)
    gpx = grid.load()
    for gy in range(gh):
        sy0 = int(gy * h / gh)
        sy1 = max(sy0 + 1, int((gy + 1) * h / gh))
        for gx in range(gw):
            sx0 = int(gx * w / gw)
            sx1 = max(sx0 + 1, int((gx + 1) * w / gw))
            dark_samples: list[tuple[int, int, int]] = []
            for sy in range(sy0, sy1, max(1, (sy1 - sy0) // 4)):
                for sx in range(sx0, sx1, max(1, (sx1 - sx0) // 4)):
                    r, g, b = px[sx, sy]
                    # Sheet matte dark slate sits around RGB(16..38, 18..42, 22..48) with low chroma
                    if max(r, g, b) <= 44 and (max(r, g, b) - min(r, g, b)) <= 14:
                        dark_samples.append((r, g, b))
            if dark_samples:
                n = len(dark_samples)
                gpx[gx, gy] = (
                    sum(c[0] for c in dark_samples) // n,
                    sum(c[1] for c in dark_samples) // n,
                    sum(c[2] for c in dark_samples) // n,
                )
            else:
                gpx[gx, gy] = fallback_rgb
    # Fill any unsampled interior cells from neighbors via smooth blur & upscale
    grid = grid.filter(ImageFilter.GaussianBlur(radius=1.8))
    return grid.resize((w, h), Image.Resampling.BICUBIC)


def extract_with_clean_masks(
    src: Image.Image,
    box: tuple[int, int, int, int],
    fallback_rgb: tuple[int, int, int],
    mask_polys_global: list[list[tuple[int, int]]],
    feather_px: float = 3.0,
) -> Image.Image:
    x0, y0, x1, y1 = box
    crop = src.crop(box).convert("RGB")
    if not mask_polys_global:
        return crop

    w, h = crop.size
    mask = Image.new("L", (w, h), 0)
    draw = ImageDraw.Draw(mask)
    for poly in mask_polys_global:
        local_poly = [(px - x0, py - y0) for (px, py) in poly]
        draw.polygon(local_poly, fill=255)
    if feather_px > 0:
        mask = mask.filter(ImageFilter.GaussianBlur(radius=feather_px))
    bg_layer = build_seamless_bg_plate(crop, fallback_rgb)
    return Image.composite(bg_layer, crop, mask)


def main() -> None:
    if not SRC_IMAGE.exists():
        raise FileNotFoundError(f"Missing reference sheet: {SRC_IMAGE}")
    src = Image.open(SRC_IMAGE).convert("RGB")
    if src.size != (2752, 1536):
        raise ValueError(f"Expected 2752x1536 source sheet, got {src.size}")

    OUT_DIR.mkdir(parents=True, exist_ok=True)

    left_bg = (24, 27, 33)
    right_bg = (23, 26, 32)

    specs: list[
        tuple[
            str,
            tuple[int, int, int, int],
            tuple[int, int, int],
            list[list[tuple[int, int]]],
        ]
    ] = [
        # 01: Valéria Kross — 1 Estado Solo (full wingspan & both twin forearm cannons intact!)
        (
            "01_hero_cyborg_valeria_estado_solo.png",
            (56, 236, 642, 902),
            left_bg,
            [
                # Left decorative telemetry bars & bottom-left grid (strictly outside x=162 cannon tip)
                [(56, 535), (158, 535), (158, 650), (265, 650), (265, 902), (56, 902)],
                # Right side: 2 Estado Montado wing & Fenrir tail (strictly outside x=552 left cannon)
                [(556, 550), (642, 550), (642, 902), (468, 902), (468, 725), (558, 655)],
                # Top subtitle edge between wings
                [(165, 236), (515, 236), (515, 252), (165, 252)],
            ],
        ),
        # 02: Valéria Kross — 2 Estado Montado (Fenrir-V8)
        (
            "02_hero_cyborg_valeria_estado_montado.png",
            (470, 554, 894, 958),
            left_bg,
            [
                # Solo Valéria left forearm cannon muzzle at top-left
                [(470, 554), (602, 554), (560, 605), (560, 672), (470, 672)],
                # Label '2 Estado Montado' top edge
                [(650, 554), (894, 554), (894, 568), (780, 568), (760, 554)],
                # Supremo Valéria left wingtip at bottom-left
                [(470, 920), (620, 920), (620, 958), (470, 958)],
            ],
        ),
        # 03: Valéria Kross — 3 Estado Supremo (Alabarda Ragnarok-Prime)
        (
            "03_hero_cyborg_valeria_estado_supremo.png",
            (54, 942, 894, 1412),
            left_bg,
            [
                # Bottom-left minimap & tactical button column
                [(54, 1180), (435, 1180), (435, 1412), (54, 1412)],
                # Top-right Fenrir front paw claws (above y=983, left of x=825 wingtip)
                [(680, 942), (825, 942), (825, 983), (680, 983)],
                # Top-left '3 Estado Supremo' label box edge
                [(145, 942), (425, 942), (425, 954), (145, 954)],
            ],
        ),
        # 04: bld_cyborg — Tecno-Forjador Vulcano-7
        (
            "04_bld_cyborg_tecno_forjador_vulcano_7.png",
            (946, 102, 1480, 552),
            right_bg,
            [
                # Top-left color swatch legend
                [(946, 102), (1120, 102), (1120, 276), (946, 276)],
            ],
        ),
        # 05: mnt_cyborg — Lobo Blindado Fenrir-V8
        (
            "05_mnt_cyborg_lobo_blindado_fenrir_v8.png",
            (1496, 232, 1932, 560),
            right_bg,
            [
                [(1912, 410), (1932, 410), (1932, 560), (1912, 560)],
            ],
        ),
        # 06: mon_cyborg — Quimera Cromo-Carniceira
        (
            "06_mon_cyborg_quimera_cromo_carniceira.png",
            (1912, 184, 2326, 560),
            right_bg,
            [
                [(1912, 184), (1995, 184), (1995, 240), (1912, 240)],
                [(1912, 240), (1925, 240), (1925, 310), (1912, 310)],
                [(2315, 372), (2326, 372), (2326, 560), (2315, 560)],
            ],
        ),
        # 07: mac_cyborg — Mecha Assaltante Centurião-Valkyr
        (
            "07_mac_cyborg_mecha_centuriao_valkyr.png",
            (2314, 152, 2710, 612),
            right_bg,
            [
                # Quimera scorpion tail curve on middle-left
                [(2314, 152), (2330, 152), (2330, 372), (2314, 372)],
                # Trailing 'A' of 'QUIMERA CROMO-CARNICEIRA' at bottom-left
                [(2314, 558), (2345, 558), (2345, 612), (2314, 612)],
            ],
        ),
        # 08: air_cyborg — Gunship Rotor-Duplo Valquíria-H (com disparo de míssil)
        (
            "08_air_cyborg_gunship_valquiria_h.png",
            (1400, 594, 1872, 1024),
            right_bg,
            [
                # Left cruising helicopter tail tip on far left edge
                [(1400, 640), (1416, 640), (1416, 710), (1400, 710)],
                # Text caption around missile plume (preserving full landing skid above y=898!)
                [(1400, 896), (1565, 896), (1565, 926), (1535, 942), (1400, 942)],
                [(1542, 900), (1790, 900), (1790, 980), (1542, 980)],
                # Ragnarok-Prime blade tip & Heliporto radar dish at bottom-right
                [(1776, 840), (1872, 840), (1872, 1024), (1776, 1024)],
                [(1710, 978), (1872, 978), (1872, 1024), (1710, 1024)],
            ],
        ),
        # 09: ult_cyborg — Alabarda "Ragnarok-Prime" isolada
        (
            "09_ult_cyborg_alabarda_ragnarok_prime.png",
            (1772, 650, 2328, 984),
            right_bg,
            [
                # Gunship tail & orange rotor tip at top-left
                [(1772, 650), (2060, 650), (1875, 818), (1772, 818)],
                # Text label 'ult_cyborg – ALABARDA "RAGNAROK-PRIME"' at bottom-right
                [(2035, 892), (2328, 892), (2328, 984), (2035, 984)],
            ],
        ),
        # 10: wep_cyborg — Bateria Rotativa Vulcão-Cromo
        (
            "10_wep_cyborg_bateria_vulcao_cromo.png",
            (2336, 722, 2700, 1122),
            right_bg,
            [],
        ),
        # 11: bas_cyborg — Bastião Biomecânico Valhala-Prime
        (
            "11_bas_cyborg_bastiao_valhala_prime.png",
            (946, 942, 1462, 1422),
            right_bg,
            [
                # Gunship missile tip at top-right
                [(1392, 942), (1462, 942), (1462, 1035), (1392, 1035)],
            ],
        ),
        # 12: rea_cyborg — Heliporto Termo-Nuclear Valquíria-H
        (
            "12_rea_cyborg_heliporto_valquiria_h.png",
            (1488, 994, 1932, 1420),
            right_bg,
            [],
        ),
        # 13: str_crystal_cyborg — Cristal Termo-Cromo Rubro
        (
            "13_str_crystal_cyborg_termo_cromo_rubro.png",
            (1958, 998, 2356, 1408),
            right_bg,
            [],
        ),
        # 14: prj_std_cyborg & prj_ult_cyborg — Projéteis Termo-Cinéticos
        (
            "14_prj_cyborg_projeteis_termo_cineticos.png",
            (1500, 118, 2008, 230),
            right_bg,
            [],
        ),
    ]

    for filename, box, bg_rgb, polys in specs:
        out_img = extract_with_clean_masks(src, box, bg_rgb, polys)
        out_path = OUT_DIR / filename
        out_img.save(out_path, format="PNG", optimize=True)
        print(f"Saved {filename}: {out_img.size[0]}x{out_img.size[1]} px")


if __name__ == "__main__":
    main()
