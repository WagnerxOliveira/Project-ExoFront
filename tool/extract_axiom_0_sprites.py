#!/usr/bin/env python3
"""
Surgical sprite extractor for Character 2 — AXIOM-0 (`axiomMachine`)
from the canonical 2752x1536 concept sheet:
  REFERENCIAS/personagens_e_tropas/AXIOM_0_personagem/AXIOM_0_personagem_e_tropas.jpg

Outputs 14 studio-grade RGBA PNGs into:
  REFERENCIAS/personagens_e_tropas/AXIOM_0_personagem/isolados/
"""

from __future__ import annotations

from collections import deque
from dataclasses import dataclass, field
from pathlib import Path
from typing import Sequence

from PIL import Image, ImageDraw, ImageFilter

ROOT = Path(__file__).resolve().parent.parent
SRC_PATH = (
    ROOT
    / "REFERENCIAS"
    / "personagens_e_tropas"
    / "AXIOM_0_personagem"
    / "AXIOM_0_personagem_e_tropas.jpg"
)
OUT_DIR = SRC_PATH.parent / "isolados"


@dataclass(frozen=True)
class SpriteSpec:
    filename: str
    crop_box: tuple[int, int, int, int]
    exclude_polys: Sequence[Sequence[tuple[int, int]]] = field(default_factory=list)
    # Thin horizontal callout lines `(x0, y0, x1, y1)` in sheet coords healed from vertical neighbors
    heal_hlines: Sequence[tuple[int, int, int, int]] = field(default_factory=list)
    # Boxes `(x0, y0, x1, y1)` in sheet coords where neutral grey/white text is removed while keeping saturated cyan glow
    cyan_only_boxes: Sequence[tuple[int, int, int, int]] = field(default_factory=list)


SPRITE_SPECS: Sequence[SpriteSpec] = (
    SpriteSpec(
        filename="01_axiom_0_estado_solo.png",
        crop_box=(68, 216, 556, 882),
        exclude_polys=[
            # Top-left title ("1. Estado Solo") + descender 'g' of "Morfológicos"
            [(68, 216), (347, 216), (347, 226), (308, 226), (308, 296), (68, 296)],
            # Left callout text + diagonal leader ("Manto de aletas/radiadores quânticos")
            [(68, 304), (272, 304), (272, 378), (242, 435), (68, 435)],
            # Top-right callout text ("Halo Hipercubo Tesseract 4D")
            [(465, 246), (556, 246), (556, 316), (465, 316)],
            # Mid-right callout text ("Núcleo de Singularidade")
            [(528, 404), (556, 404), (556, 476), (528, 476)],
            # Bottom-right corner safe margin away from State 2 jet plume
            [(542, 600), (556, 600), (556, 770), (542, 770)],
        ],
        heal_hlines=[
            # Top-right thin horizontal leader line outside Halo ring
            (431, 261, 470, 270),
            # Mid-right thin horizontal leader line crossing chest-to-arm gap & left bicep
            (418, 432, 532, 443),
        ],
    ),
    SpriteSpec(
        filename="02_axiom_0_estado_montado.png",
        crop_box=(556, 592, 1126, 1014),
        exclude_polys=[
            # Top-left corner near State 1 right leg/hand
            [(556, 592), (618, 592), (556, 675)],
            # Bottom-right corner where Omni-Core top crystal approaches
            [(1018, 936), (1126, 936), (1126, 1014), (955, 1014)],
            # Bottom caption area ("CORCEL MAG-LEV TESSERACT")
            [(690, 1004), (960, 1004), (960, 1014), (690, 1014)],
        ],
    ),
    SpriteSpec(
        filename="03_axiom_0_estado_supremo_kronos_null.png",
        crop_box=(72, 912, 898, 1468),
        exclude_polys=[
            # Top-left header ("3. Estado Supremo Ω") while leaving Halo arc untouched
            [(72, 912), (325, 912), (325, 945), (282, 945), (282, 962), (72, 962)],
            # Bottom-left palette legend swatches & labels (up to ankle edge)
            [(72, 1314), (242, 1314), (242, 1378), (274, 1378), (274, 1405), (244, 1405), (244, 1468), (72, 1468)],
            # Bottom-center left & lower lines of weapon caption (clear of vortex ring)
            [(490, 1398), (682, 1398), (682, 1468), (490, 1468)],
            [(682, 1433), (722, 1433), (722, 1468), (682, 1468)],
            # Top-right corner near State 2 nose / Omni-Core left flank
            [(520, 912), (898, 912), (898, 1085), (610, 1035)],
            [(872, 1085), (898, 1085), (898, 1245)],
        ],
        cyan_only_boxes=[
            # Where "IZONTE" overlaps the bottom cyan vortex arc (`y=1404..1432`)
            (680, 1403, 772, 1433),
        ],
    ),
    SpriteSpec(
        filename="04_bld_axiom_drone_arquimedes_x.png",
        crop_box=(772, 184, 1236, 536),
        exclude_polys=[
            # Bottom-left label ("bld_axiom — DRONE ARQUIMEDES-X")
            [(772, 496), (988, 496), (988, 536), (772, 536)],
            # Right lower corner where mnt_axiom left nacelle nose appears
            [(1168, 345), (1236, 345), (1236, 536), (1168, 536)],
        ],
    ),
    SpriteSpec(
        filename="05_mnt_axiom_corcel_mag_lev_tesseract.png",
        crop_box=(1204, 182, 1724, 550),
        exclude_polys=[
            # Top-left plume tip from bld_axiom
            [(1204, 182), (1245, 182), (1245, 325), (1204, 325)],
            # Right margin where mon_axiom barrel & claw approach
            [(1692, 388), (1724, 388), (1724, 550), (1658, 550)],
            # Bottom-left label ("mnt_axiom — CORCEL MAG-LEV TESSERACT")
            [(1204, 514), (1432, 514), (1432, 550), (1204, 550)],
        ],
    ),
    SpriteSpec(
        filename="06_mon_axiom_aracno_chaos_polimorfico.png",
        crop_box=(1696, 188, 2168, 624),
        exclude_polys=[
            # Left margin where mnt_axiom tail & jet plume approach
            [(1696, 188), (1736, 188), (1724, 430), (1696, 430)],
            # Bottom-left label ("mon_axiom — ARACNO-CHAOS POLIMÓRFICO")
            [(1696, 546), (1914, 546), (1914, 624), (1696, 624)],
        ],
    ),
    SpriteSpec(
        filename="07_mac_axiom_aniquilador_hexa_goliath.png",
        crop_box=(2182, 206, 2678, 678),
        exclude_polys=[
            # Top-left HUD telemetry bars ("Recursos / Map / Tático")
            [(2182, 206), (2456, 206), (2456, 246), (2355, 295), (2182, 332)],
            # Top-right HUD Minimap panel ("MAPA") + right border widget above rear leg
            [(2460, 206), (2678, 206), (2678, 424), (2656, 424), (2656, 386), (2556, 386), (2538, 326), (2516, 254)],
            # Bottom-left label ("mac_axiom — ANIQUILADOR HEXA-GOLIATH")
            [(2182, 594), (2392, 594), (2392, 678), (2182, 678)],
        ],
    ),
    SpriteSpec(
        filename="08_air_axiom_bombardeiro_manta_calculo_zero.png",
        crop_box=(1224, 622, 1720, 916),
        exclude_polys=[
            # Top-right descender from mon_axiom caption
            [(1685, 622), (1720, 622), (1720, 645), (1685, 645)],
            # Bottom-left top of air_axiom caption
            [(1224, 900), (1440, 900), (1440, 916), (1224, 916)],
        ],
    ),
    SpriteSpec(
        filename="09_ult_axiom_canhao_kronos_null.png",
        crop_box=(1728, 650, 2242, 924),
        exclude_polys=[
            # Top-right "HEXA" from mac_axiom caption
            [(2155, 650), (2242, 650), (2242, 686), (2155, 686)],
            # Bottom caption margin
            [(1880, 915), (2120, 915), (2120, 924), (1880, 924)],
        ],
    ),
    SpriteSpec(
        filename="10_wep_axiom_torre_gauss_modulo.png",
        crop_box=(2280, 710, 2628, 934),
        exclude_polys=[
            # Bottom caption margin if any
            [(2280, 924), (2460, 924), (2460, 934), (2280, 934)],
        ],
    ),
    SpriteSpec(
        filename="11_wep_axiom_torre_gauss_mk_xii.png",
        crop_box=(2272, 1028, 2676, 1418),
    ),
    SpriteSpec(
        filename="12_bas_axiom_forja_matricial_omni_core.png",
        crop_box=(922, 962, 1458, 1414),
        exclude_polys=[
            # Top-left "TESSERACT" from State 2 caption
            [(922, 962), (1056, 962), (1056, 1054), (922, 1054)],
            # Bottom-left edge near State 3 Kronos-Null vortex glow
            [(922, 1275), (946, 1275), (946, 1414), (922, 1414)],
        ],
    ),
    SpriteSpec(
        filename="13_rea_axiom_reator_esferas_duplas.png",
        crop_box=(1462, 970, 1928, 1414),
        exclude_polys=[
            # Top-right "'KR" from ult_axiom caption
            [(1868, 970), (1928, 970), (1928, 1006), (1868, 1006)],
        ],
    ),
    SpriteSpec(
        filename="14_str_crystal_axiom_cristal_tesseract.png",
        crop_box=(1932, 996, 2274, 1414),
        exclude_polys=[
            # Top-left descenders from ult_axiom caption if any
            [(1932, 996), (2015, 996), (2015, 1012), (1932, 1012)],
        ],
    ),
)


def _hermite01(x: float) -> float:
    if x <= 0.0:
        return 0.0
    if x >= 1.0:
        return 1.0
    return x * x * (3.0 - 2.0 * x)


def _extract_single_sprite(
    sheet: Image.Image,
    spec: SpriteSpec,
    pad: int = 16,
) -> Image.Image:
    x0, y0, x1, y1 = spec.crop_box
    sub = sheet.crop(spec.crop_box).convert("RGB")
    w, h = sub.size

    # Step 0: Vertically heal any thin horizontal callout lines so underlying armor stays 100% seamless
    px_access = sub.load()
    for hx0, hy0, hx1, hy1 in spec.heal_hlines:
        lx0 = max(0, hx0 - x0)
        lx1 = min(w, hx1 - x0)
        ly0 = max(1, hy0 - y0)
        ly1 = min(h - 2, hy1 - y0)
        span = max(1, ly1 - ly0 + 1)
        for lx in range(lx0, lx1):
            top_rgb = px_access[lx, ly0 - 1]
            bot_rgb = px_access[lx, ly1 + 1]
            for ly in range(ly0, ly1 + 1):
                t = (ly - ly0 + 1) / (span + 1)
                px_access[lx, ly] = (
                    int(top_rgb[0] * (1.0 - t) + bot_rgb[0] * t),
                    int(top_rgb[1] * (1.0 - t) + bot_rgb[1] * t),
                    int(top_rgb[2] * (1.0 - t) + bot_rgb[2] * t),
                )

    # Build exclusion mask (255 = excluded text/HUD/neighbor, 0 = allowed)
    excl_img = Image.new("L", (w, h), 0)
    draw_excl = ImageDraw.Draw(excl_img)
    for poly in spec.exclude_polys:
        local_poly = [(px - x0, py - y0) for px, py in poly]
        draw_excl.polygon(local_poly, fill=255)

    # In cyan_only_boxes, heal entire vertical band smoothly from clean cyan vortex rows above & below
    for cx0, cy0, cx1, cy1 in spec.cyan_only_boxes:
        bx0 = max(0, cx0 - x0)
        bx1 = min(w, cx1 - x0)
        by0 = max(1, cy0 - y0)
        by1 = min(h - 2, cy1 - y0)
        span = max(1, by1 - by0 + 1)
        for lx in range(bx0, bx1):
            top_rgb = px_access[lx, by0 - 1]
            bot_rgb = px_access[lx, by1 + 1]
            for ly in range(by0, by1 + 1):
                t = (ly - by0 + 1) / (span + 1)
                px_access[lx, ly] = (
                    int(top_rgb[0] * (1.0 - t) + bot_rgb[0] * t),
                    int(top_rgb[1] * (1.0 - t) + bot_rgb[1] * t),
                    int(top_rgb[2] * (1.0 - t) + bot_rgb[2] * t),
                )

    excl_dilated = excl_img.filter(ImageFilter.MaxFilter(3))
    excl_soft = excl_dilated.filter(ImageFilter.GaussianBlur(radius=1.2))

    rgb_bytes = sub.tobytes()
    excl_bytes = excl_dilated.tobytes()
    excl_soft_bytes = excl_soft.tobytes()

    # Step 1: Separate solid mechanical armor/bright energy structures (`core_buf`)
    # from soft exterior cyan atmospheric glow (`glow_buf`), completely rejecting
    # dark blueprint background & faint blueprint grid lines (`mx <= 52, b - r <= 28`).
    core_mask = Image.new("L", (w, h), 0)
    core_buf = bytearray(w * h)
    glow_buf = bytearray(w * h)

    for idx in range(w * h):
        if excl_bytes[idx] > 128:
            continue
        base = idx * 3
        r = rgb_bytes[base]
        g = rgb_bytes[base + 1]
        b = rgb_bytes[base + 2]
        mx = r if r >= g else g
        if b > mx:
            mx = b
        cyan_excess = b - r

        # Solid metallic/slate armor (`r >= 34 and mx >= 58`) OR bright cyan/white energy structure (`mx >= 145`)
        if (r >= 34 and mx >= 58) or mx >= 145:
            core_buf[idx] = 255

        # Clean atmospheric cyan glow (halos, thruster plumes, vortex rings, lightning arcs)
        if cyan_excess >= 28 and b >= 50:
            g_strength = (b - 48) + (cyan_excess - 24) * 0.85
            a = int(_hermite01(g_strength / 135.0) * 255.0)
            if a > 0:
                glow_buf[idx] = a

    core_mask.frombytes(bytes(core_buf))

    # Step 2: Dilate solid core by 2px (`MaxFilter(5)`) to capture outer dark ink lineart,
    # then flood-fill exterior from crop border + excluded regions so enclosed dark
    # `Titânio Abissal` interior armor panels remain 100% opaque (`alpha = 255`)!
    dilated = core_mask.filter(ImageFilter.MaxFilter(5))
    dil_bytes = dilated.tobytes()

    exterior = bytearray(w * h)
    q: deque[int] = deque()

    def try_seed(idx: int) -> None:
        if exterior[idx] == 0 and dil_bytes[idx] == 0:
            exterior[idx] = 1
            q.append(idx)

    for x in range(w):
        try_seed(x)
        try_seed((h - 1) * w + x)
    for y in range(h):
        try_seed(y * w)
        try_seed(y * w + (w - 1))
    for idx in range(w * h):
        if excl_bytes[idx] > 128:
            try_seed(idx)

    while q:
        cur = q.popleft()
        cx = cur % w
        cy = cur // w
        if cx > 0:
            nb = cur - 1
            if exterior[nb] == 0 and dil_bytes[nb] == 0:
                exterior[nb] = 1
                q.append(nb)
        if cx + 1 < w:
            nb = cur + 1
            if exterior[nb] == 0 and dil_bytes[nb] == 0:
                exterior[nb] = 1
                q.append(nb)
        if cy > 0:
            nb = cur - w
            if exterior[nb] == 0 and dil_bytes[nb] == 0:
                exterior[nb] = 1
                q.append(nb)
        if cy + 1 < h:
            nb = cur + w
            if exterior[nb] == 0 and dil_bytes[nb] == 0:
                exterior[nb] = 1
                q.append(nb)

    solid_sil = Image.new("L", (w, h), 0)
    solid_buf = bytearray(255 if exterior[i] == 0 else 0 for i in range(w * h))
    solid_sil.frombytes(bytes(solid_buf))

    # Remove tiny isolated 1-2px dust islands outside the main figure via MinFilter(3) -> MaxFilter(3)
    tight_sil = solid_sil.filter(ImageFilter.MinFilter(3))
    soft_sil = tight_sil.filter(ImageFilter.GaussianBlur(radius=0.7))
    sil_bytes = soft_sil.tobytes()

    # Smooth glow slightly so plasma plumes & arcs have silky edges
    glow_img = Image.new("L", (w, h), 0)
    glow_img.frombytes(bytes(glow_buf))
    glow_smooth = glow_img.filter(ImageFilter.GaussianBlur(radius=0.85)).tobytes()

    rgba_out = bytearray(w * h * 4)
    bg_r, bg_g, bg_b = 13, 23, 36

    for idx in range(w * h):
        ex_factor = 1.0 - (excl_soft_bytes[idx] / 255.0)
        if ex_factor <= 0.02:
            continue
        a_sil = sil_bytes[idx]
        a_glow = glow_smooth[idx]
        alpha = int(max(a_sil, a_glow) * ex_factor)
        if alpha <= 6:
            continue

        base = idx * 3
        r = rgb_bytes[base]
        g = rgb_bytes[base + 1]
        b = rgb_bytes[base + 2]

        # De-fringe dark blueprint tint on translucent cyan glow pixels
        if a_sil < 80 and alpha < 248:
            t = max(0.22, alpha / 255.0)
            r = int(min(255, max(0, (r - bg_r * (1.0 - t)) / t)))
            g = int(min(255, max(0, (g - bg_g * (1.0 - t)) / t)))
            b = int(min(255, max(0, (b - bg_b * (1.0 - t)) / t)))

        out_i = idx * 4
        rgba_out[out_i] = r
        rgba_out[out_i + 1] = g
        rgba_out[out_i + 2] = b
        rgba_out[out_i + 3] = min(255, alpha)

    result = Image.frombytes("RGBA", (w, h), bytes(rgba_out))
    bbox = result.getbbox()
    if bbox is not None:
        trimmed = result.crop(bbox)
        tw, th = trimmed.size
        padded = Image.new("RGBA", (tw + pad * 2, th + pad * 2), (0, 0, 0, 0))
        padded.paste(trimmed, (pad, pad))
        return padded
    return result


def main() -> None:
    if not SRC_PATH.exists():
        raise FileNotFoundError(f"Missing canonical source sheet: {SRC_PATH}")
    OUT_DIR.mkdir(parents=True, exist_ok=True)
    sheet = Image.open(SRC_PATH)
    if sheet.size != (2752, 1536):
        raise ValueError(f"Expected 2752x1536 sheet, got {sheet.size}")

    for spec in SPRITE_SPECS:
        isolated = _extract_single_sprite(sheet, spec)
        out_path = OUT_DIR / spec.filename
        isolated.save(out_path, format="PNG", optimize=True)
        print(f"Saved {spec.filename:48s} -> {isolated.size[0]:4d}x{isolated.size[1]:4d} px")


if __name__ == "__main__":
    main()
