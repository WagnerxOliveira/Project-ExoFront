#!/usr/bin/env python3
"""Deterministic pixel-exact extractor for the 13 official encyclopedia plates of
Nyx-Phage (`hero_virus` — Solo, Montado, Supremo) and the Phage-Omega (`phageVirus`)
arsenal from `REFERENCIAS/personagens_e_tropas/Nyx_Phage_personagem/Nyx_Phage_personagem_e_tropas.jpg`.

Source resolution: 2752 x 1536 RGB.
Output directory:  REFERENCIAS/personagens_e_tropas/Nyx_Phage_personagem/isolados/

Usage:
    python tool/extract_nyx_phage_crops.py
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
    bg_rgb: Tuple[int, int, int] = (16, 23, 29)
    pad: int = 12


CROPS: Tuple[CropSpec, ...] = (
    CropSpec(
        filename="01_nyx_phage_solo.png",
        title="Nyx-Phage (Estado Solo)",
        bbox=(102, 206, 622, 702),
        clean_masks=(
            # Mask upper-left portion of Estado Montado's orbital vortex & fin below Solo's right tentacle
            ((384, 544), (622, 544), (622, 702), (384, 702)),
            # Mask horizontal panel divider line to the left and right of Solo's boots
            ((102, 662), (294, 662), (294, 702), (102, 702)),
            ((368, 662), (384, 662), (384, 702), (368, 702)),
        ),
        bg_rgb=(20, 21, 31),
    ),
    CropSpec(
        filename="02_nyx_phage_montado.png",
        title="Nyx-Phage (Estado Montado na Serpente Quântica Helicoide)",
        bbox=(102, 496, 996, 992),
        clean_masks=(
            # Mask Solo's lower legs, left tentacle, and divider line above "Estado Montado"
            ((102, 496), (425, 496), (425, 673), (102, 673)),
            # Mask Solo's front boot tip to the right of "Estado Montado" label
            ((290, 673), (402, 673), (402, 704), (290, 704)),
            # Mask Solo's lower-right tentacle tip above Montado's cyan vortex ring
            ((425, 496), (618, 496), (618, 544), (425, 544)),
            # Mask top glow of Estado Supremo's Omega halo while keeping full Serpent subtitle on right
            ((500, 956), (622, 956), (622, 992), (500, 992)),
        ),
        bg_rgb=(17, 23, 30),
    ),
    CropSpec(
        filename="03_nyx_phage_supremo.png",
        title="Nyx-Phage (Estado Supremo com Halo Ω e Foice Paciente Zero-Ω)",
        bbox=(102, 960, 954, 1456),
        clean_masks=(
            # Mask HUD minimap frame in bottom-left corner (scythe butt is above y=1115, tentacle is x>=380)
            ((102, 1168), (375, 1168), (375, 1456), (102, 1456)),
            # Mask horizontal divider line above "Estado Supremo" to the left of the Omega halo
            ((102, 960), (506, 960), (506, 1004), (102, 1004)),
            # Mask Serpent subtitle on top-right
            ((616, 960), (954, 960), (954, 996), (616, 996)),
        ),
        bg_rgb=(19, 20, 30),
    ),
    CropSpec(
        filename="04_mnt_virus_serpente_quantica_helicoide.png",
        title="Serpente Quântica Helicoide (mnt_virus)",
        bbox=(102, 496, 996, 992),
        clean_masks=(
            # Mask Solo's lower legs, divider line, and "Estado Montado" state header so the Serpent plate is pure
            ((102, 496), (425, 496), (425, 704), (102, 704)),
            ((102, 704), (310, 704), (310, 766), (102, 766)),
            # Mask Solo's lower-right tentacle tip above vortex ring
            ((425, 496), (618, 496), (618, 544), (425, 544)),
            # Mask top of Estado Supremo's Omega halo while preserving full Serpent subtitle on right
            ((500, 956), (622, 956), (622, 992), (500, 992)),
        ),
        bg_rgb=(17, 23, 30),
    ),
    CropSpec(
        filename="05_bld_virus_vetor_replicante_capside_alfa.png",
        title="Vetor Replicante Cápside-Alfa (bld_virus)",
        bbox=(1076, 114, 1548, 582),
        clean_masks=(
            # Mask right border of the floating faction quote dialog box on the upper-left
            ((1076, 216), (1114, 216), (1114, 416), (1076, 416)),
        ),
        bg_rgb=(16, 24, 30),
    ),
    CropSpec(
        filename="06_mon_virus_aberracao_polimorfica_phage_x.png",
        title="Aberração Polimórfica Phage-X (mon_virus)",
        bbox=(1576, 110, 2096, 582),
        bg_rgb=(16, 24, 30),
    ),
    CropSpec(
        filename="07_mac_virus_devastador_quimico_capside_pesada.png",
        title="Devastador Químico Cápside-Pesada (mac_virus)",
        bbox=(2118, 132, 2678, 582),
        bg_rgb=(15, 22, 27),
    ),
    CropSpec(
        filename="08_air_virus_dispersor_aereo_nuvem_negra.png",
        title="Dispersor Aéreo Nuvem-Negra (air_virus)",
        bbox=(1084, 574, 1548, 964),
        clean_masks=(
            # Mask 4px top tip of rea_virus rear gantry antenna at bottom-center
            ((1296, 956), (1340, 956), (1340, 964), (1296, 964)),
        ),
        bg_rgb=(15, 22, 28),
    ),
    CropSpec(
        filename="09_ult_virus_foice_molecular_paciente_zero_omega.png",
        title='Foice Molecular "Paciente Zero-Ω" (ult_virus)',
        bbox=(1584, 576, 2092, 964),
        bg_rgb=(15, 22, 28),
    ),
    CropSpec(
        filename="10_bas_virus_nucleo_incubador_capside_suprema.png",
        title="Núcleo Incubador Cápside-Suprema (bas_virus)",
        bbox=(2108, 580, 2696, 1020),
        bg_rgb=(15, 22, 28),
    ),
    CropSpec(
        filename="11_rea_virus_silo_pandemico_nanoviral_omega.png",
        title="Silo Pandêmico Nanoviral-Ω (rea_virus)",
        bbox=(1080, 956, 1592, 1454),
        clean_masks=(
            # Mask bottom pixels of air_virus caption on top-left and top-right while preserving gantry at x=1295..1355
            ((1080, 956), (1285, 956), (1285, 972), (1080, 972)),
            ((1355, 956), (1592, 956), (1592, 972), (1355, 972)),
        ),
        bg_rgb=(15, 22, 28),
    ),
    CropSpec(
        filename="12_str_crystal_virus_cristal_nanoviral_capside_omega.png",
        title="Cristal Nanoviral Cápside-Ω (str_crystal_virus)",
        bbox=(1608, 988, 2144, 1454),
        bg_rgb=(15, 22, 28),
    ),
    CropSpec(
        filename="13_wep_virus_torre_injetora_de_nanovirus.png",
        title="Torre Injetora de Nanovírus (wep_virus)",
        bbox=(2192, 1022, 2656, 1454),
        bg_rgb=(15, 22, 28),
    ),
)


def extract_all(repo_root: Path) -> None:
    src_path = (
        repo_root
        / "REFERENCIAS"
        / "personagens_e_tropas"
        / "Nyx_Phage_personagem"
        / "Nyx_Phage_personagem_e_tropas.jpg"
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
