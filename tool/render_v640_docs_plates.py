#!/usr/bin/env python3
"""
TERRAVEIN: SOVEREIGNS OF 3021 (v6.4.0+42)
Optimizes the 3 Blender 3.6.23 RGBA sheets and renders 3 AAA Technical Audit Plates
for Markdown documentation (`docs/assets/v640_*.png`).
"""

import json
import os
from pathlib import Path
from PIL import Image, ImageDraw, ImageFont

ROOT = Path(__file__).resolve().parent.parent
MANIFEST_PATH = ROOT / "assets" / "atlases" / "v640_world_and_structures_manifest.json"
DOCS_ASSETS = ROOT / "docs" / "assets"

FONT_TITLE = ROOT / "assets" / "fonts" / "Orbitron-Bold.ttf"
FONT_SUB = ROOT / "assets" / "fonts" / "Rajdhani-Bold.ttf"
FONT_MONO = ROOT / "assets" / "fonts" / "JetBrainsMono-Medium.ttf"

FACTION_LABELS = [
    ("solarHuman", "solar", "Aurelio Vance", "Helioprisma", "#00E5FF"),
    ("axiomMachine", "axiom", "AXIOM-0", "Tesseract", "#38BDF8"),
    ("chromeCyborg", "cyborg", "Valeria Kross", "Cromo-Valquiria", "#FF3D71"),
    ("astralAlien", "alien", "Zha'Kael", "Conclave Veyr", "#C084FC"),
    ("gaiaMonster", "gaia", "Krag'Mora", "Gaia-Feral", "#10B981"),
    ("phageVirus", "virus", "Nyx-Phage", "Phage-Omega", "#EC4899"),
]


def load_font(path, size):
    try:
        return ImageFont.truetype(str(path), size)
    except Exception:
        return ImageFont.load_default()


def hex_rgb(h):
    h = h.lstrip("#")
    return tuple(int(h[i:i + 2], 16) for i in (0, 2, 4))


def draw_tech_bg(w, h, title, subtitle):
    img = Image.new("RGBA", (w, h), (7, 13, 24, 255))
    draw = ImageDraw.Draw(img)
    for x in range(0, w, 32):
        col = (14, 28, 46, 255) if x % 128 == 0 else (10, 20, 34, 255)
        draw.line([(x, 0), (x, h)], fill=col, width=1)
    for y in range(0, h, 32):
        col = (14, 28, 46, 255) if y % 128 == 0 else (10, 20, 34, 255)
        draw.line([(0, y), (w, y)], fill=col, width=1)

    draw.rectangle([(0, 0), (w, 72)], fill=(9, 18, 34, 255))
    draw.line([(0, 72), (w, 72)], fill=(0, 229, 255, 220), width=2)
    f_title = load_font(FONT_TITLE, 22)
    f_sub = load_font(FONT_SUB, 16)
    draw.text((24, 14), title, font=f_title, fill=(248, 250, 252, 255))
    draw.text((24, 44), subtitle, font=f_sub, fill=(103, 232, 249, 255))
    return img, draw


def draw_card(draw, x, y, w, h, border_hex="#1E3A5F"):
    col = hex_rgb(border_hex)
    draw.rounded_rectangle([(x, y), (x + w, y + h)], radius=10, fill=(10, 19, 34, 230), outline=col + (210,), width=2)


def make_mountains_plate(mtn_sheet):
    w, h = 1560, 720
    img, draw = draw_tech_bg(
        w,
        h,
        "TERRAVEIN: SOVEREIGNS OF 3021 | MONTANHAS TATICAS 3D NAVEGAVEIS & CONSTRUIVEIS (BLENDER 3.6.23)",
        "Planalto Bastilha Ocidental (Lado Aliado) & Planalto Monolito Oriental (Lado Adversario) • Rampa esculpida 4-5 cel. + Plato plano 12x8",
    )
    f_card = load_font(FONT_TITLE, 16)
    f_info = load_font(FONT_MONO, 13)

    specs = [
        (0, "PLATO ALIADO (OESTE • 100, 130)", "Rampa esculpida Oeste (-X) • Granito empilhado com musgo", "#00E5FF"),
        (1, "PLATO ADVERSARIO (LESTE • 412, 206)", "Rampa esculpida Leste (+X) • Monolito arredondado espelhado", "#F59E0B"),
    ]
    fw, fh = 768, 576
    for col, title, desc, accent in specs:
        cx = 20 + col * 770
        cy = 90
        cw, ch = 748, 608
        draw_card(draw, cx, cy, cw, ch, accent)
        crop = mtn_sheet.crop((col * fw, 0, (col + 1) * fw, fh)).resize((720, 540), Image.Resampling.LANCZOS)
        img.alpha_composite(crop, (cx + 14, cy + 44))
        draw.text((cx + 18, cy + 12), title, font=f_card, fill=hex_rgb(accent) + (255,))
        draw.text((cx + 18, cy + ch - 30), desc, font=f_info, fill=(203, 213, 225, 255))

    out = DOCS_ASSETS / "v640_mountains_and_ramps_plate.png"
    img.convert("RGB").save(out, optimize=True)
    print(f"[plate] Saved {out}")


def make_nature_craters_plate(nat_sheet):
    w, h = 1560, 660
    img, draw = draw_tech_bg(
        w,
        h,
        "TERRAVEIN 3021 | FENDAS GEOLOGICAS 3D, MATO ALTO FLORIDO (3+3 FURTIVIDADE) & CRATERAS PERMANENTES [Q]",
        "Substituicao 100% das linhas de veias + Furtividade mutua no mato florido + Crateras 3D com relevo, rachaduras e dano residual",
    )
    f_lbl = load_font(FONT_TITLE, 12)
    f_sm = load_font(FONT_MONO, 11)

    # Top row: 4 fissures + combined stealth brush
    for col in range(4):
        cx = 20 + col * 240
        cy = 90
        draw_card(draw, cx, cy, 226, 250, "#38BDF8")
        fr = nat_sheet.crop((col * 256, 0, (col + 1) * 256, 256)).resize((196, 196), Image.Resampling.LANCZOS)
        img.alpha_composite(fr, (cx + 15, cy + 18))
        draw.text((cx + 14, cy + 220), f"FENDA 3D #{col + 1} (TRANSITAVEL)", font=f_sm, fill=(226, 232, 240, 255))

    # Stealth brush composite card
    bx = 20 + 4 * 240
    by = 90
    draw_card(draw, bx, by, 560, 250, "#10B981")
    base_fr = nat_sheet.crop((4 * 256, 0, 5 * 256, 256)).resize((210, 210), Image.Resampling.LANCZOS)
    canopy_fr = nat_sheet.crop((5 * 256, 0, 6 * 256, 256)).resize((210, 210), Image.Resampling.LANCZOS)
    img.alpha_composite(base_fr, (bx + 22, by + 16))
    img.alpha_composite(canopy_fr, (bx + 22, by + 10))
    img.alpha_composite(canopy_fr, (bx + 250, by + 14))
    draw.text((bx + 20, by + 220), "MATO ALTO FLORIDO 3D (3 ALIADOS + 3 INIMIGOS) • INVISIBILIDADE MUTUA", font=f_sm, fill=(134, 239, 172, 255))

    # Bottom row: 6 [Q] craters
    for col, (_, _, name, _, col_hex) in enumerate(FACTION_LABELS):
        cx = 20 + col * 254
        cy = 362
        draw_card(draw, cx, cy, 242, 272, col_hex)
        cr = nat_sheet.crop((col * 256, 256, (col + 1) * 256, 512)).resize((210, 210), Image.Resampling.LANCZOS)
        img.alpha_composite(cr, (cx + 16, cy + 28))
        draw.text((cx + 12, cy + 10), f"CRATERA [Q] • {name.upper()}", font=f_lbl, fill=hex_rgb(col_hex) + (255,))
        draw.text((cx + 12, cy + 244), "Fixa + Dano residual em area", font=f_sm, fill=(203, 213, 225, 255))

    out = DOCS_ASSETS / "v640_fissures_brush_and_craters_plate.png"
    img.convert("RGB").save(out, optimize=True)
    print(f"[plate] Saved {out}")


def make_structures_plate(str_sheet):
    w, h = 1560, 1080
    img, draw = draw_tech_bg(
        w,
        h,
        "TERRAVEIN 3021 | 6 CRISTAIS, 6 CIDADELAS & 6 TORRES DE DEFESA (BLENDER 3.6.23)",
        "Geometria 3D PBR esculpida para todos os 6 Soberanos • Cristais com disparo unico • Torres 1.45x mais altas com Range 11.8–12.6 cel.",
    )
    f_hdr = load_font(FONT_TITLE, 14)
    f_sm = load_font(FONT_MONO, 12)

    col_w = 244
    for col, (_, pref, hero, title_fac, col_hex) in enumerate(FACTION_LABELS):
        cx = 22 + col * 254
        draw.text((cx + 8, 86), f"{hero}", font=f_hdr, fill=hex_rgb(col_hex) + (255,))
        draw.text((cx + 8, 106), f"{title_fac}", font=f_sm, fill=(148, 163, 184, 255))

        # 3 rows: Crystal (col 0), Citadel (col 1), Defense Tower Base+Turret (col 2 + col 3)
        cards = [
            (0, "CRISTAL DEFENSIVO", 132, 290),
            (1, "CIDADELA SOBERANA", 436, 300),
            (2, "TORRE DE DEFESA (~1.45x)", 750, 310),
        ]
        for s_col, cap, ry, ch in cards:
            draw_card(draw, cx, ry, col_w, ch, col_hex)
            draw.text((cx + 10, ry + 8), cap, font=f_sm, fill=hex_rgb(col_hex) + (255,))
            if s_col < 2:
                fr = str_sheet.crop((s_col * 256, col * 256, (s_col + 1) * 256, (col + 1) * 256)).resize((226, 226), Image.Resampling.LANCZOS)
                img.alpha_composite(fr, (cx + 9, ry + 34))
            else:
                base_fr = str_sheet.crop((2 * 256, col * 256, 3 * 256, (col + 1) * 256)).resize((226, 226), Image.Resampling.LANCZOS)
                tur_fr = str_sheet.crop((3 * 256, col * 256, 4 * 256, (col + 1) * 256)).resize((156, 156), Image.Resampling.LANCZOS)
                img.alpha_composite(base_fr, (cx + 9, ry + 58))
                img.alpha_composite(tur_fr, (cx + 44, ry + 26))
                # Height scale guide vs Hero
                draw.line([(cx + 220, ry + 250), (cx + 220, ry + 52)], fill=(250, 204, 21, 160), width=2)
                draw.line([(cx + 210, ry + 250), (cx + 210, ry + 114)], fill=(56, 189, 248, 160), width=2)
                draw.text((cx + 12, ry + ch - 22), "Alcance 12c | Dano 58-68", font=f_sm, fill=(203, 213, 225, 255))

    out = DOCS_ASSETS / "v640_crystals_citadels_and_towers_plate.png"
    img.convert("RGB").save(out, optimize=True)
    print(f"[plate] Saved {out}")


def main():
    DOCS_ASSETS.mkdir(parents=True, exist_ok=True)
    manifest = json.loads(MANIFEST_PATH.read_text(encoding="utf-8"))
    sheets = manifest["sheets"]

    # Optimize PNG compression cleanly for small WebAssembly / Mobile bundle size
    opened = {}
    for k, info in sheets.items():
        p = ROOT / info["assetPath"]
        im = Image.open(p).convert("RGBA")
        im.save(p, optimize=True)
        opened[k] = im
        kb = os.path.getsize(p) / 1024.0
        print(f"[opt] {info['assetPath']} -> {im.size[0]}x{im.size[1]} ({kb:.1f} KB)")

    make_mountains_plate(opened["mountains"])
    make_nature_craters_plate(opened["nature"])
    make_structures_plate(opened["structures"])


if __name__ == "__main__":
    main()
