#!/usr/bin/env python3
"""Deterministic surgical extractor for the 13 official isolated concept renders
of Zha'Kael & Conclave Astral de Veyr (`astralAlien`).

Uses Dirichlet harmonic boundary interpolation (Laplace relaxation + deterministic
1-LSB micro-dither) inside exclusion polygons so neighboring elements and callout
overlays are removed with zero visible box seams while preserving 100% of every
original pixel of all 13 subjects.

Source:
  REFERENCIAS/personagens_e_tropas/Zha_Kael_personagem/Zha_Kael_personagem_e_tropas.jpg (2752x1536)
Output:
  REFERENCIAS/personagens_e_tropas/Zha_Kael_personagem/isolados/01_*.png .. 13_*.png
"""

from __future__ import annotations

from pathlib import Path
from PIL import Image, ImageDraw


def _inpaint_harmonic(
    cropped: Image.Image,
    local_polygons: list[list[tuple[int, int]]],
    iterations: int = 90,
) -> None:
    if not local_polygons:
        return
    w, h = cropped.size
    mask_img = Image.new("L", (w, h), 0)
    draw = ImageDraw.Draw(mask_img)
    for poly in local_polygons:
        draw.polygon(poly, fill=255)

    msk = mask_img.load()
    px = cropped.load()

    # Collect masked coordinates and initialize from clean dark ambient average
    coords: list[tuple[int, int]] = []
    buf_r = [[0.0] * h for _ in range(w)]
    buf_g = [[0.0] * h for _ in range(w)]
    buf_b = [[0.0] * h for _ in range(w)]

    for x in range(w):
        for y in range(h):
            r, g, b = px[x, y]
            if msk[x, y]:
                coords.append((x, y))
                buf_r[x][y] = 9.0
                buf_g[x][y] = 15.0
                buf_b[x][y] = 32.0
            else:
                # Clamp bright border pixels near text/HUD so they don't bleed glow into background
                if max(r, g, b) > 52:
                    buf_r[x][y] = 11.0
                    buf_g[x][y] = 18.0
                    buf_b[x][y] = 38.0
                else:
                    buf_r[x][y] = float(r)
                    buf_g[x][y] = float(g)
                    buf_b[x][y] = float(b)

    # Gauss-Seidel Laplace relaxation for smooth, zero-seam ambient background continuity
    for _ in range(iterations):
        for x, y in coords:
            xl = x - 1 if x > 0 else x + 1
            xr = x + 1 if x + 1 < w else x - 1
            yu = y - 1 if y > 0 else y + 1
            yd = y + 1 if y + 1 < h else y - 1
            buf_r[x][y] = 0.25 * (buf_r[xl][y] + buf_r[xr][y] + buf_r[x][yu] + buf_r[x][yd])
            buf_g[x][y] = 0.25 * (buf_g[xl][y] + buf_g[xr][y] + buf_g[x][yu] + buf_g[x][yd])
            buf_b[x][y] = 0.25 * (buf_b[xl][y] + buf_b[xr][y] + buf_b[x][yu] + buf_b[x][yd])

    for x, y in coords:
        jitter = (((x * 131 + y * 197 + x * y * 17) & 3) - 1) * 0.65
        r = max(0, min(255, round(buf_r[x][y] + jitter)))
        g = max(0, min(255, round(buf_g[x][y] + jitter)))
        b = max(0, min(255, round(buf_b[x][y] + jitter)))
        px[x, y] = (r, g, b)


def _crop_clean(
    src: Image.Image,
    box: tuple[int, int, int, int],
    world_polygons_to_mask: list[list[tuple[int, int]]] | None = None,
) -> Image.Image:
    x0, y0, _, _ = box
    cropped = src.crop(box).copy()
    if world_polygons_to_mask:
        local_polys = [
            [(px - x0, py - y0) for px, py in poly]
            for poly in world_polygons_to_mask
        ]
        _inpaint_harmonic(cropped, local_polys)
    return cropped


def main() -> None:
    repo_root = Path(__file__).resolve().parent.parent
    base_dir = repo_root / "REFERENCIAS" / "personagens_e_tropas" / "Zha_Kael_personagem"
    src_path = base_dir / "Zha_Kael_personagem_e_tropas.jpg"
    out_dir = base_dir / "isolados"
    out_dir.mkdir(parents=True, exist_ok=True)

    src = Image.open(src_path).convert("RGB")
    if src.size != (2752, 1536):
        raise ValueError(f"Unexpected source dimensions: {src.size}")

    specs: list[tuple[str, tuple[int, int, int, int], list[list[tuple[int, int]]]]] = [
        # 1. Zha'Kael (1. Estado Solo — Levitação Psíquica)
        (
            "01_zhakael_estado_solo.png",
            (64, 162, 566, 954),
            [[(520, 395), (558, 395), (558, 705), (520, 705)]],
        ),
        # 2. Zha'Kael (2. Estado Montado — Trono Neural sobre Arraia Celeste Nebulosa-X)
        (
            "02_zhakael_estado_montado.png",
            (562, 162, 1106, 726),
            [[(1072, 600), (1106, 600), (1106, 726), (1072, 726)]],
        ),
        # 3. Zha'Kael (3. Estado Supremo — Empunhando Cetro de Quasar "Estrela de Veyr")
        ("03_zhakael_estado_supremo.png", (578, 804, 1068, 1364), []),
        # 4. bld_alien • Tecelão Astral Acólito-9
        ("04_bld_alien_tecelao_astral_acolito_9.png", (1120, 174, 1522, 488), []),
        # 5. mnt_alien • Arraia Celeste Nebulosa-X
        (
            "05_mnt_alien_arraia_celeste_nebulosa_x.png",
            (1548, 186, 2120, 488),
            [[(2106, 395), (2120, 395), (2120, 460), (2106, 460)]],
        ),
        # 6. mon_alien • Leviatã do Vácuo Estelar
        (
            "06_mon_alien_leviata_do_vacuo_estelar.png",
            (2108, 172, 2694, 488),
            [[(2108, 172), (2135, 172), (2135, 255), (2108, 255)]],
        ),
        # 7. mac_alien • Trípode Gravitacional Arconte-Veyr
        (
            "07_mac_alien_tripode_gravitacional_arconte_veyr.png",
            (1164, 534, 1532, 1012),
            [
                [(1235, 882), (1382, 882), (1382, 1012), (1235, 1012)],
                [
                    (1164, 534),
                    (1268, 534),
                    (1268, 662),
                    (1254, 662),
                    (1254, 712),
                    (1300, 682),
                    (1308, 690),
                    (1248, 754),
                    (1228, 784),
                    (1212, 784),
                    (1212, 830),
                    (1164, 830),
                ],
            ],
        ),
        # 8. air_alien • Cruzador de Dobra Áuriga-IX
        (
            "08_air_alien_cruzador_de_dobra_auriga_ix.png",
            (1556, 554, 2190, 884),
            [
                [(1556, 554), (1925, 554), (1925, 592), (1765, 636), (1680, 666), (1556, 666)],
                [(1556, 666), (1590, 666), (1590, 775), (1556, 775)],
            ],
        ),
        # 9. ult_alien • Cetro de Quasar "Estrela de Veyr"
        (
            "09_ult_alien_cetro_de_quasar_estrela_de_veyr.png",
            (2300, 548, 2610, 926),
            [
                [(2300, 548), (2421, 548), (2421, 668), (2300, 668)],
                [(2300, 710), (2392, 710), (2392, 775), (2300, 775)],
                [(2474, 752), (2610, 752), (2610, 845), (2474, 845)],
            ],
        ),
        # 10. bas_alien • Pináculo Dimensional Zênite-Veyr
        (
            "10_bas_alien_pinaculo_dimensional_zenite_veyr.png",
            (1092, 874, 1532, 1362),
            [
                [(1092, 874), (1236, 874), (1236, 972), (1092, 972)],
                [(1384, 874), (1406, 874), (1406, 896), (1384, 896)],
                [(1450, 874), (1532, 874), (1532, 1008), (1450, 1008)],
            ],
        ),
        # 11. rea_alien • Matriz Anelar de Plasma-Veyr
        ("11_rea_alien_matriz_anelar_de_plasma_veyr.png", (1568, 1044, 1954, 1356), []),
        # 12. str_crystal_alien • Cristal Astral de Quasar
        ("12_str_crystal_alien_cristal_astral_de_quasar.png", (1996, 1016, 2310, 1356), []),
        # 13. wep_alien • Pilar de Dobra Prisma-Vazio
        ("13_wep_alien_pilar_de_dobra_prisma_vazio.png", (2358, 1028, 2650, 1356), []),
    ]

    for filename, box, masks in specs:
        out_img = _crop_clean(src, box, masks)
        if filename == "01_zhakael_estado_solo.png":
            # Mirror Box 1's symmetric clean left margin onto the right margin (x=520..566, y=395..705)
            px = out_img.load()
            w_solo = out_img.size[0]
            for ly in range(395 - 162, 706 - 162):
                for lx in range(520 - 64, 566 - 64):
                    mirror_x = (w_solo - 1) - lx
                    px[lx, ly] = px[mirror_x, ly]
        out_path = out_dir / filename
        out_img.save(out_path, format="PNG", optimize=True)
        print(f"Saved {filename:56s} -> {out_img.size[0]}x{out_img.size[1]}")


if __name__ == "__main__":
    main()
