#!/usr/bin/env python3
"""Deterministic pixel-exact extractor for the 13 official encyclopedia plates of
Aurélio Vance (`hero_solar` — Solo, Montado, Supremo) and the Ordem Noosférica
Helioprisma (`solarHuman`) arsenal from:
`REFERENCIAS/personagens_e_tropas/Aurélio_Vance_personagem/Aurélio_Vance_personagem_e_tropas.jpg`.

Source resolution: 2752 x 1536 RGB.
Output directory:  REFERENCIAS/personagens_e_tropas/Aurélio_Vance_personagem/isolados/

Usage:
    python tool/extract_aurelio_vance_crops.py
"""

from __future__ import annotations

from dataclasses import dataclass
from pathlib import Path
from typing import Sequence, Tuple

from PIL import Image, ImageDraw, ImageFilter

Polygon = Sequence[Tuple[int, int]]


@dataclass(frozen=True)
class CropSpec:
    filename: str
    title: str
    # Inclusive-exclusive pixel bounding box (left, top, right, bottom) in 2752x1536 space.
    bbox: Tuple[int, int, int, int]
    # Optional polygons in global (2752x1536) coordinates masked to local ambient background
    # so adjacent showcase items/UI chrome never intrude into non-rectangular silhouettes.
    clean_masks: Tuple[Polygon, ...] = ()
    bg_rgb: Tuple[int, int, int] = (9, 20, 29)
    pad: int = 12


CROPS: Tuple[CropSpec, ...] = (
    CropSpec(
        filename="01_hero_solar_estado_solo.png",
        title="Aurélio Vance — 1. Estado Solo (hero_solar)",
        bbox=(92, 182, 446, 874),
        clean_masks=(
            # Mask left HUD telemetry glyph column & micro-text without touching right pauldron
            ((92, 182), (186, 182), (186, 412), (152, 412), (152, 535), (92, 535)),
            # Mask 3 cyan feather tips & tail glow of Mounted Griffin on mid-right without touching left fingers
            ((406, 558), (446, 558), (446, 820), (406, 820)),
        ),
        bg_rgb=(9, 24, 34),
    ),
    CropSpec(
        filename="02_hero_solar_estado_montado.png",
        title="Aurélio Vance — 2. Estado Montado no Grifo Fotônico Aether-IX (hero_solar + mnt_solar)",
        bbox=(418, 400, 1006, 910),
        clean_masks=(
            # Mask Solo's bullet-point text & "2. Estado Montado" header on upper-left (throne starts at y>=546, wing at x>=835)
            ((418, 400), (835, 400), (835, 544), (418, 544)),
            # Mask Solo's right gauntlet/cape edge on mid-left
            ((418, 544), (452, 544), (452, 650), (418, 650)),
            # Mask vertical cyan frame border above & below the Griffin's right wingtip
            ((962, 400), (992, 400), (992, 424), (962, 424)),
            ((962, 558), (992, 558), (992, 910), (962, 910)),
        ),
        bg_rgb=(9, 24, 34),
    ),
    CropSpec(
        filename="03_hero_solar_estado_supremo.png",
        title='Aurélio Vance — 3. Estado Supremo com Lança Orbital "Alvorada-Ω" (hero_solar + ult_solar)',
        bbox=(182, 882, 936, 1368),
        clean_masks=(
            # Mask HUD minimap frame in bottom-left corner (lance tip is above y=1040 at x<330)
            ((182, 1110), (370, 1110), (370, 1368), (182, 1368)),
            # Mask Griffin description text & "3. Estado Supremo" header on upper-right
            ((585, 882), (936, 882), (936, 1095), (585, 1095)),
            # Mask bottom-right weapon caption strictly below diagonal lance blade
            ((630, 1272), (790, 1272), (888, 1312), (936, 1312), (936, 1368), (630, 1368)),
        ),
        bg_rgb=(8, 22, 32),
    ),
    CropSpec(
        filename="04_bld_solar_engenheiro_sinaptico_lumen_4.png",
        title="Engenheiro Sináptico Lúmen-4 (bld_solar)",
        bbox=(1056, 190, 1560, 534),
        clean_masks=(
            # Mask tiny role icon in bottom-right corner of card
            ((1480, 452), (1560, 452), (1560, 534), (1480, 534)),
        ),
        bg_rgb=(8, 16, 24),
    ),
    CropSpec(
        filename="05_mnt_solar_grifo_fotonico_aether_ix.png",
        title="Grifo Fotônico Aether-IX (mnt_solar)",
        bbox=(1588, 122, 2174, 536),
        clean_masks=(
            # Mask bottom border of top-right faction banner while keeping full left wingtip at x=1615..1690
            ((1960, 122), (2174, 122), (2174, 146), (1960, 146)),
            # Mask tiny role icon in bottom-right corner of card
            ((2058, 452), (2174, 452), (2174, 536), (2058, 536)),
        ),
        bg_rgb=(9, 19, 28),
    ),
    CropSpec(
        filename="06_mon_solar_serafim_de_plasma_vivente.png",
        title="Serafim de Plasma Vivente (mon_solar)",
        bbox=(2190, 146, 2708, 534),
        clean_masks=(
            # Mask tiny role icon in bottom-right corner of card
            ((2612, 456), (2708, 456), (2708, 534), (2612, 534)),
        ),
        bg_rgb=(10, 21, 30),
    ),
    CropSpec(
        filename="07_mac_solar_colosso_prisma_tita_mk_ix.png",
        title="Colosso Prisma-Titã MK-IX (mac_solar)",
        bbox=(1046, 632, 1562, 902),
        clean_masks=(
            # Mask decorative micro-telemetry lines on upper-left & role icon on bottom-right
            ((1046, 632), (1152, 632), (1152, 760), (1046, 760)),
            ((1450, 830), (1562, 830), (1562, 902), (1450, 902)),
        ),
        bg_rgb=(9, 18, 27),
    ),
    CropSpec(
        filename="08_air_solar_interceptador_delta_helios_v.png",
        title="Interceptador Delta Hélios-V (air_solar)",
        bbox=(1602, 632, 2154, 902),
        clean_masks=(
            # Mask decorative micro-telemetry on upper-left & role icon on bottom-right
            ((1602, 632), (1755, 632), (1755, 790), (1602, 790)),
            ((2065, 825), (2154, 825), (2154, 902), (2065, 902)),
        ),
        bg_rgb=(9, 19, 28),
    ),
    CropSpec(
        filename="09_ult_solar_lanca_orbital_alvorada_omega.png",
        title='Lança Orbital "Alvorada-Ω" Standalone (ult_solar)',
        bbox=(2192, 622, 2696, 902),
        clean_masks=(
            # Mask decorative micro-telemetry on upper-left & role icon on bottom-right
            ((2192, 622), (2390, 622), (2390, 765), (2192, 765)),
            ((2600, 810), (2696, 810), (2696, 902), (2600, 902)),
        ),
        bg_rgb=(7, 15, 23),
    ),
    CropSpec(
        filename="10_bas_solar_cidadela_noosferica_lumina.png",
        title="Cidadela Noosférica Lumina (bas_solar)",
        bbox=(1042, 1004, 1534, 1344),
        bg_rgb=(8, 18, 26),
    ),
    CropSpec(
        filename="11_rea_solar_usina_helioprisma_torres_gemeas.png",
        title="Usina Helioprisma de Torres Gêmeas (rea_solar)",
        bbox=(1588, 992, 1966, 1344),
        clean_masks=(
            # Mask decorative micro-telemetry on upper-left
            ((1588, 1045), (1668, 1045), (1668, 1185), (1588, 1185)),
        ),
        bg_rgb=(9, 18, 27),
    ),
    CropSpec(
        filename="12_str_crystal_solar_cristal_solar_helioprisma.png",
        title="Cristal Solar Helioprisma (str_crystal_solar)",
        bbox=(1994, 1018, 2362, 1344),
        clean_masks=(
            # Mask decorative micro-telemetry on upper-left without touching crystal left vertex (x>=2092)
            ((1994, 1045), (2084, 1045), (2084, 1175), (1994, 1175)),
        ),
        bg_rgb=(8, 16, 25),
    ),
    CropSpec(
        filename="13_wep_solar_obelisco_refrator_helio_sentinela.png",
        title="Obelisco Refrator Hélio-Sentinela (wep_solar)",
        bbox=(2388, 1000, 2690, 1344),
        clean_masks=(
            # Mask decorative micro-telemetry on upper-left & role icon on bottom-right
            ((2388, 1045), (2468, 1045), (2468, 1185), (2388, 1185)),
            ((2592, 1235), (2690, 1235), (2690, 1344), (2592, 1344)),
        ),
        bg_rgb=(7, 15, 24),
    ),
)


def extract_all(repo_root: Path) -> None:
    src_path = (
        repo_root
        / "REFERENCIAS"
        / "personagens_e_tropas"
        / "Aurélio_Vance_personagem"
        / "Aurélio_Vance_personagem_e_tropas.jpg"
    )
    if not src_path.is_file():
        raise FileNotFoundError(f"Reference sheet not found: {src_path}")

    out_dir = src_path.parent / "isolados"
    out_dir.mkdir(parents=True, exist_ok=True)

    with Image.open(src_path) as raw_img:
        src = raw_img.convert("RGB")
        width, height = src.size
        if (width, height) != (2752, 1536):
            raise ValueError(
                f"Unexpected source dimensions {(width, height)}; expected (2752, 1536)."
            )

        for spec in CROPS:
            x0, y0, x1, y1 = spec.bbox
            if not (0 <= x0 < x1 <= width and 0 <= y0 < y1 <= height):
                raise ValueError(f"Invalid bbox {spec.bbox} for {spec.filename}")

            crop = src.crop((x0, y0, x1, y1)).copy()
            cw, ch = crop.size

            if spec.clean_masks:
                mask = Image.new("L", (cw, ch), 0)
                mdraw = ImageDraw.Draw(mask)
                for poly in spec.clean_masks:
                    shifted = [(px - x0, py - y0) for (px, py) in poly]
                    mdraw.polygon(shifted, fill=255)
                mask = mask.filter(ImageFilter.GaussianBlur(radius=6))
                bg_layer = Image.new("RGB", (cw, ch), spec.bg_rgb)
                crop = Image.composite(bg_layer, crop, mask)

            padded = Image.new(
                "RGB",
                (cw + spec.pad * 2, ch + spec.pad * 2),
                spec.bg_rgb,
            )
            padded.paste(crop, (spec.pad, spec.pad))

            out_path = out_dir / spec.filename
            padded.save(out_path, format="PNG", optimize=True)
            print(
                f"[OK] {spec.filename} -> {padded.size[0]}x{padded.size[1]} px ({spec.title})"
            )


def main() -> None:
    repo_root = Path(__file__).resolve().parent.parent
    extract_all(repo_root)


if __name__ == "__main__":
    main()
