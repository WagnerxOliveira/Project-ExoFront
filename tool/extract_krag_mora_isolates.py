#!/usr/bin/env python3
"""Reproducible surgical extractor for Character 5 — Krag'Mora & Gaia-Feral (`gaiaMonster`).

Reads `REFERENCIAS/personagens_e_tropas/krag_mora_personagem/krag_mora_personagem_e_tropas.jpg`
(2752x1536) and generates 15 high-sharpness, centered, label-free isolated PNG sprites inside
`REFERENCIAS/personagens_e_tropas/krag_mora_personagem/isolados/` without clipping any horns,
claws, wings, tails, ribs, or muzzles, over a seamless studio dark-emerald backdrop.
"""

from __future__ import annotations

from pathlib import Path
from typing import Sequence
from PIL import Image, ImageDraw, ImageFilter

Point = tuple[int, int]

STUDIO_BG: tuple[int, int, int] = (16, 38, 38)


SPECS: list[tuple[str, tuple[int, int, int, int], Sequence[Point]]] = [
    (
        "hero_gaia_solo.png",
        (135, 272, 672, 772),
        [
            (138, 596),
            (270, 596),
            (308, 560),
            (308, 455),
            (336, 392),
            (356, 348),
            (408, 342),
            (408, 274),
            (668, 274),
            (668, 650),
            (605, 749),
            (480, 749),
            (450, 770),
            (345, 770),
            (138, 695),
        ],
    ),
    (
        "hero_gaia_montado.png",
        (282, 750, 728, 1056),
        [
            (462, 760),
            (595, 752),
            (725, 820),
            (725, 1025),
            (605, 1053),
            (525, 1053),
            (425, 1032),
            (285, 995),
            (285, 932),
            (334, 902),
            (365, 865),
        ],
    ),
    (
        "hero_gaia_supremo.png",
        (362, 1052, 732, 1388),
        [
            (485, 1054),
            (615, 1054),
            (730, 1140),
            (730, 1384),
            (364, 1384),
            (364, 1200),
            (422, 1175),
            (422, 1132),
            (436, 1105),
        ],
    ),
    (
        "bld_gaia_larva_mestre.png",
        (804, 272, 1264, 594),
        [
            (935, 274),
            (1262, 274),
            (1262, 591),
            (806, 591),
            (806, 365),
        ],
    ),
    (
        "mnt_gaia_behemoth_escama_trovao.png",
        (1290, 128, 1852, 610),
        [
            (1292, 130),
            (1780, 130),
            (1838, 192),
            (1848, 240),
            (1800, 295),
            (1725, 360),
            (1700, 608),
            (1292, 608),
        ],
    ),
    (
        "mon_gaia_carnifex_draconico.png",
        (1804, 202, 2343, 584),
        [
            (1806, 330),
            (1852, 286),
            (2050, 250),
            (2200, 204),
            (2341, 204),
            (2341, 248),
            (2230, 310),
            (2155, 582),
            (1806, 582),
        ],
    ),
    (
        "mac_gaia_morteiro_carapaca_tita.png",
        (2288, 244, 2682, 678),
        [
            (2344, 246),
            (2680, 246),
            (2680, 676),
            (2290, 676),
            (2290, 325),
        ],
    ),
    (
        "air_gaia_wyvern_trovao_verde.png",
        (836, 634, 1492, 966),
        [
            (838, 636),
            (1050, 636),
            (1140, 668),
            (1490, 668),
            (1490, 920),
            (1245, 963),
            (1130, 963),
            (1110, 932),
            (940, 922),
            (940, 820),
            (838, 750),
        ],
    ),
    (
        "ult_gaia_coracao_de_gaia.png",
        (1826, 660, 2202, 906),
        [
            (1828, 662),
            (2200, 662),
            (2200, 903),
            (1828, 903),
        ],
    ),
    (
        "bas_gaia_catedral_ninho.png",
        (776, 960, 1282, 1398),
        [
            (960, 962),
            (1124, 962),
            (1205, 1070),
            (1280, 1140),
            (1280, 1388),
            (1062, 1396),
            (988, 1396),
            (778, 1388),
            (778, 1070),
        ],
    ),
    (
        "rea_gaia_abobada_incubadora.png",
        (1346, 994, 1876, 1400),
        [
            (1510, 996),
            (1874, 996),
            (1874, 1350),
            (1770, 1386),
            (1635, 1398),
            (1555, 1398),
            (1460, 1384),
            (1348, 1360),
            (1348, 1120),
            (1495, 1076),
        ],
    ),
    (
        "str_crystal_gaia_bio_esmeralda.png",
        (1892, 996, 2266, 1384),
        [
            (1894, 998),
            (2264, 998),
            (2264, 1320),
            (2124, 1381),
            (2092, 1381),
            (1894, 1330),
        ],
    ),
    (
        "wep_gaia_espinho_neuro_acido.png",
        (2290, 846, 2672, 1372),
        [
            (2415, 848),
            (2670, 848),
            (2670, 1370),
            (2585, 1370),
            (2550, 1354),
            (2405, 1354),
            (2370, 1370),
            (2292, 1370),
            (2292, 982),
            (2415, 940),
        ],
    ),
    (
        "prj_std_gaia_espinho.png",
        (1204, 966, 1460, 1034),
        [
            (1206, 968),
            (1458, 968),
            (1458, 1032),
            (1206, 1032),
        ],
    ),
    (
        "prj_ult_gaia_meteoro.png",
        (2214, 732, 2478, 922),
        [
            (2216, 818),
            (2344, 800),
            (2370, 778),
            (2380, 734),
            (2476, 734),
            (2476, 850),
            (2360, 920),
            (2216, 920),
        ],
    ),
]


def _smoothstep(edge0: float, edge1: float, x: float) -> float:
    if x <= edge0:
        return 0.0
    if x >= edge1:
        return 1.0
    t = (x - edge0) / (edge1 - edge0)
    return t * t * (3.0 - 2.0 * t)


def _clamp_u8(v: float) -> int:
    iv = int(round(v))
    if iv < 0:
        return 0
    if iv > 255:
        return 255
    return iv


def _is_dark_teal_bg_pixel(r: int, g: int, b: int) -> bool:
    """True when `(r, g, b)` belongs to the reference sheet's empty dark-teal backdrop
    (or its subtle 1px UI gridlines), never matching bone, emerald glow, amber, or deep shadow."""
    return (
        8 <= r <= 42
        and 26 <= g <= 78
        and 26 <= b <= 74
        and -6 <= (g - b) <= 14
        and 12 <= (g - r) <= 42
    )


def _estimate_local_bg_grid(crop: Image.Image, raw_mask: Image.Image) -> Image.Image:
    """Builds a smooth low-frequency background color field from clean backdrop pixels
    inside `crop` so local gradient variations dissolve seamlessly into `STUDIO_BG`."""
    w, h = crop.size
    gw, gh = 8, 8
    src = crop.load()
    msk = raw_mask.load()

    # Collect global fallback median/mean of dark-teal background pixels inside mask
    all_r, all_g, all_b = [], [], []
    for y in range(0, h, 2):
        for x in range(0, w, 2):
            if msk[x, y] < 128:
                continue
            r, g, b = src[x, y]
            if _is_dark_teal_bg_pixel(r, g, b):
                all_r.append(r)
                all_g.append(g)
                all_b.append(b)

    if all_r:
        all_r.sort()
        all_g.sort()
        all_b.sort()
        mid = len(all_r) // 2
        fb_rgb = (all_r[mid], all_g[mid], all_b[mid])
    else:
        fb_rgb = (24, 52, 50)

    grid = Image.new("RGB", (gw, gh), fb_rgb)
    gp = grid.load()
    for gy in range(gh):
        y0 = (gy * h) // gh
        y1 = ((gy + 1) * h) // gh
        for gx in range(gw):
            x0 = (gx * w) // gw
            x1 = ((gx + 1) * w) // gw
            rs, gs, bs = [], [], []
            for y in range(y0, y1, 2):
                for x in range(x0, x1, 2):
                    r, g, b = src[x, y]
                    if _is_dark_teal_bg_pixel(r, g, b):
                        rs.append(r)
                        gs.append(g)
                        bs.append(b)
            if len(rs) >= 6:
                rs.sort()
                gs.sort()
                bs.sort()
                m = len(rs) // 2
                gp[gx, gy] = (rs[m], gs[m], bs[m])
            else:
                gp[gx, gy] = fb_rgb

    return grid.resize((w, h), Image.BILINEAR)


def _CompositeOntoStudioBackdrop(
    crop: Image.Image,
    raw_mask: Image.Image,
    soft_mask: Image.Image,
) -> tuple[Image.Image, tuple[int, int, int, int]]:
    """Blends `crop` inside `soft_mask` onto `STUDIO_BG` via C1 smoothstep matting
    relative to the local sheet background field, eliminating polygon/crop seams."""
    w, h = crop.size
    local_bg = _estimate_local_bg_grid(crop, raw_mask)
    out = Image.new("RGB", (w, h), STUDIO_BG)

    src = crop.load()
    bgf = local_bg.load()
    smk = soft_mask.load()
    rmk = raw_mask.load()
    dst = out.load()

    sr, sg, sb = STUDIO_BG
    min_x, min_y = w, h
    max_x, max_y = 0, 0
    found = False

    for y in range(h):
        for x in range(w):
            m = smk[x, y]
            if m == 0:
                continue
            r, g, b = src[x, y]
            br, bg_c, bb = bgf[x, y]
            dr = r - br
            dg = g - bg_c
            db = b - bb
            diff = abs(dr) + abs(dg) + abs(db)

            # C1 continuous background-delta normalization:
            # 1) Suppress JPEG grain / 1px faint gridlines for diff <= 16
            # 2) Preserve soft additive/translucent glows smoothly shifted onto STUDIO_BG
            # 3) Transition C1-smoothly to 100% raw artwork pixels for diff >= 84
            noise_s = _smoothstep(6.0, 18.0, float(diff))
            if noise_s <= 0.002:
                continue

            w_opaque = _smoothstep(20.0, 86.0, float(diff))
            sh_r = sr + dr * noise_s
            sh_g = sg + dg * noise_s
            sh_b = sb + db * noise_s

            fg_r = sh_r * (1.0 - w_opaque) + r * w_opaque
            fg_g = sh_g * (1.0 - w_opaque) + g * w_opaque
            fg_b = sh_b * (1.0 - w_opaque) + b * w_opaque

            a_mask = m / 255.0
            inv = 1.0 - a_mask
            dst[x, y] = (
                _clamp_u8(sr * inv + fg_r * a_mask),
                _clamp_u8(sg * inv + fg_g * a_mask),
                _clamp_u8(sb * inv + fg_b * a_mask),
            )

            if rmk[x, y] >= 128 and noise_s >= 0.35:
                if x < min_x:
                    min_x = x
                if y < min_y:
                    min_y = y
                if x > max_x:
                    max_x = x
                if y > max_y:
                    max_y = y
                found = True

    bbox = (min_x, min_y, max_x + 1, max_y + 1) if found else (0, 0, w, h)
    return out, bbox


def extract_all() -> None:
    repo_root = Path(__file__).resolve().parent.parent
    src_path = (
        repo_root
        / "REFERENCIAS"
        / "personagens_e_tropas"
        / "krag_mora_personagem"
        / "krag_mora_personagem_e_tropas.jpg"
    )
    out_dir = src_path.parent / "isolados"
    out_dir.mkdir(parents=True, exist_ok=True)

    sheet = Image.open(src_path).convert("RGB")

    for filename, box, poly_abs in SPECS:
        x0, y0, x1, y1 = box
        crop = sheet.crop(box)
        cw, ch = crop.size

        raw_mask = Image.new("L", (cw, ch), 0)
        draw = ImageDraw.Draw(raw_mask)
        local_poly = [(px - x0, py - y0) for (px, py) in poly_abs]
        draw.polygon(local_poly, fill=255)
        soft_mask = raw_mask.filter(ImageFilter.GaussianBlur(radius=3.5))

        composited, (fx0, fy0, fx1, fy1) = _CompositeOntoStudioBackdrop(
            crop, raw_mask, soft_mask
        )

        halo = 10
        sx0 = max(0, fx0 - halo)
        sy0 = max(0, fy0 - halo)
        sx1 = min(cw, fx1 + halo)
        sy1 = min(ch, fy1 + halo)
        trimmed = composited.crop((sx0, sy0, sx1, sy1))

        pad = 24
        tw, th = trimmed.size
        final_w = tw + pad * 2
        final_h = th + pad * 2
        if final_w % 2 == 1:
            final_w += 1
        if final_h % 2 == 1:
            final_h += 1

        canvas = Image.new("RGB", (final_w, final_h), STUDIO_BG)
        ox = (final_w - tw) // 2
        oy = (final_h - th) // 2
        canvas.paste(trimmed, (ox, oy))

        out_path = out_dir / filename
        canvas.save(out_path, format="PNG", optimize=True)
        print(f"Saved {filename:38s} -> {final_w:4d}x{final_h:<4d}")


if __name__ == "__main__":
    extract_all()
