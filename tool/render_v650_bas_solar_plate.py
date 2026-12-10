#!/usr/bin/env python3
"""
TERRAVEIN: SOVEREIGNS OF 3021 (v6.5.0+43)
Packs the 6 supersampled Blender 3.6.23 RGBA renders of `bas_solar`
(Cidadela Noosférica Lumina) into:
  - `assets/atlases/v650/bas_solar_lumina_v650_sheet.png` (1536x1024, 3x2 @ 512x512 Lanczos)
  - `assets/atlases/v650/bas_solar_lumina_v650_manifest.json`
And composes the official AAA Blender 3.6.23 Production Reference Sheet:
  - `docs/assets/v650_bas_solar_lumina_production_sheet.png` (1920x1280)
"""

import json
import math
from pathlib import Path
from PIL import Image, ImageDraw, ImageFont

ROOT = Path(__file__).resolve().parent.parent
STAGE_DIR = ROOT / "build" / "v650_renders"
OUT_ATLAS_DIR = ROOT / "assets" / "atlases" / "v650"
OUT_SHEET = OUT_ATLAS_DIR / "bas_solar_lumina_v650_sheet.png"
OUT_MANIFEST = OUT_ATLAS_DIR / "bas_solar_lumina_v650_manifest.json"
OUT_PLATE = ROOT / "docs" / "assets" / "v650_bas_solar_lumina_production_sheet.png"

FONT_TITLE = ROOT / "assets" / "fonts" / "Orbitron-Black.ttf"
FONT_HEAD = ROOT / "assets" / "fonts" / "Orbitron-Bold.ttf"
FONT_SUB = ROOT / "assets" / "fonts" / "Rajdhani-Bold.ttf"
FONT_BODY = ROOT / "assets" / "fonts" / "Rajdhani-SemiBold.ttf"
FONT_MONO = ROOT / "assets" / "fonts" / "JetBrainsMono-Medium.ttf"


def font(path: Path, size: int):
    try:
        return ImageFont.truetype(str(path), size)
    except Exception:
        return ImageFont.load_default()


def pack_atlas() -> dict:
    raw_manifest_path = STAGE_DIR / "raw_manifest.json"
    manifest = json.loads(raw_manifest_path.read_text(encoding="utf-8"))
    OUT_ATLAS_DIR.mkdir(parents=True, exist_ok=True)

    cols = manifest["cols"]
    rows = manifest["rows"]
    fw = manifest["frameW"]
    fh = manifest["frameH"]
    sheet = Image.new("RGBA", (cols * fw, rows * fh), (0, 0, 0, 0))

    for key, entry in manifest["entries"].items():
        src_path = STAGE_DIR / f"frame_{key}.png"
        im = Image.open(src_path).convert("RGBA")
        if im.size != (fw, fh):
            im = im.resize((fw, fh), Image.Resampling.LANCZOS)
        bbox = im.getbbox()
        alpha_vals = im.getchannel("A").get_flattened_data()
        non_zero = sum(1 for a in alpha_vals if a > 8)
        entry["nonZeroPixels"] = non_zero
        entry["bbox"] = list(bbox) if bbox else [0, 0, 0, 0]
        sheet.paste(im, (entry["col"] * fw, entry["row"] * fh))

    # Fast RGB-clean PNG save preserving smooth translucent glow alpha
    sheet.save(OUT_SHEET, format="PNG", optimize=True)
    OUT_MANIFEST.write_text(json.dumps(manifest, indent=2, ensure_ascii=False) + "\n", encoding="utf-8")
    print(f"[v650] Packed atlas: {OUT_SHEET} ({OUT_SHEET.stat().st_size} bytes)")
    print(f"[v650] Wrote manifest: {OUT_MANIFEST}")
    return manifest


def draw_panel(draw: ImageDraw.ImageDraw, box, label: str, accent=(0, 229, 255), fill=(11, 20, 35, 240)):
    x0, y0, x1, y1 = box
    draw.rectangle(box, fill=fill, outline=(36, 62, 92, 255), width=2)
    ch = 12
    # Crisp tactical corner brackets
    for (px, py, dx, dy) in (
        (x0, y0, ch, 0), (x0, y0, 0, ch),
        (x1, y0, -ch, 0), (x1, y0, 0, ch),
        (x0, y1, ch, 0), (x0, y1, 0, -ch),
        (x1, y1, -ch, 0), (x1, y1, 0, -ch),
    ):
        draw.line([(px, py), (px + dx, py + dy)], fill=accent + (255,), width=2)
    draw.rectangle((x0 + 2, y0 + 2, x1 - 2, y0 + 28), fill=(15, 28, 48, 255))
    draw.line([(x0 + 2, y0 + 28), (x1 - 2, y0 + 28)], fill=(30, 58, 86, 255), width=1)
    draw.text((x0 + 10, y0 + 6), label, font=font(FONT_HEAD, 12), fill=accent + (255,))


def paste_fit(canvas: Image.Image, img_path: Path, box, pad=10, top_offset=30):
    x0, y0, x1, y1 = box
    y0 += top_offset
    aw = max(1, (x1 - x0) - pad * 2)
    ah = max(1, (y1 - y0) - pad * 2)
    im = Image.open(img_path).convert("RGBA")
    scale = min(aw / im.width, ah / im.height)
    nw = max(1, int(im.width * scale))
    nh = max(1, int(im.height * scale))
    resized = im.resize((nw, nh), Image.Resampling.LANCZOS)
    px = x0 + (x1 - x0 - nw) // 2
    py = y0 + (y1 - y0 - nh) // 2
    canvas.alpha_composite(resized, (px, py))
    return px, py, nw, nh


def compose_plate(manifest: dict):
    W, H = 1920, 1280
    img = Image.new("RGBA", (W, H), (7, 13, 24, 255))
    draw = ImageDraw.Draw(img, "RGBA")

    # Blueprint technical graphite grid
    for x in range(0, W, 32):
        col = (16, 31, 50, 255) if x % 128 == 0 else (10, 20, 34, 255)
        draw.line([(x, 0), (x, H)], fill=col, width=1)
    for y in range(0, H, 32):
        col = (16, 31, 50, 255) if y % 128 == 0 else (10, 20, 34, 255)
        draw.line([(0, y), (W, y)], fill=col, width=1)

    # Top header banner
    draw.rectangle((0, 0, W, 86), fill=(9, 17, 32, 255))
    draw.line([(0, 86), (W, 86)], fill=(212, 175, 55, 255), width=2)
    draw.line([(0, 89), (W, 89)], fill=(0, 240, 255, 220), width=2)
    draw.text(
        (28, 16),
        "TERRAVEIN: SOVEREIGNS OF 3021  |  CIDADELA NOOSFÉRICA LUMINA [bas_solar]",
        font=font(FONT_TITLE, 24),
        fill=(248, 250, 252, 255),
    )
    draw.text(
        (28, 52),
        "BLENDER 3.6.23 EEVEE PBR PRODUCTION SHEET  •  SOBERANO: AURÉLIO VANCE (solarHuman)  •  v6.5.0+43  •  DEFESA VOLTAICA 4 ESFERAS (11.5 CÉL.)",
        font=font(FONT_SUB, 17),
        fill=(103, 232, 249, 255),
    )
    badge = (W - 320, 18, W - 26, 68)
    draw.rectangle(badge, fill=(18, 34, 58, 255), outline=(212, 175, 55, 255), width=2)
    draw.text((badge[0] + 18, badge[1] + 9), "RADIUS: 1750 milliCells", font=font(FONT_MONO, 13), fill=(250, 204, 21, 255))
    draw.text((badge[0] + 18, badge[1] + 28), "ATLAS: 1536x1024 RGBA (3x2)", font=font(FONT_MONO, 12), fill=(186, 230, 253, 255))

    # Row 1: 4 Orthographic Turnaround Views
    orthos = [
        ("VISTA SUPERIOR (TOP — C4)", "ortho_top.png", (0, 229, 255)),
        ("VISTA FRONTAL (FRONT — 0°)", "ortho_front.png", (212, 175, 55)),
        ("VISTA LATERAL (PORTAL — 45°)", "ortho_side.png", (212, 175, 55)),
        ("FUNDAÇÃO INFERIOR (8 BRAÇOS)", "ortho_bottom.png", (0, 229, 255)),
    ]
    pw = 448
    gap = 24
    for i, (lbl, fn, acc) in enumerate(orthos):
        bx = 28 + i * (pw + gap)
        box = (bx, 108, bx + pw, 476)
        draw_panel(draw, box, lbl, accent=acc)
        paste_fit(img, STAGE_DIR / fn, box, pad=12)

    # Row 2: Hero 3/4 Intact w/ Anchor Diagram + Combat Overload 3/4 + 3 PBR Close-ups
    hero_box = (28, 498, 488, 922)
    draw_panel(draw, hero_box, "HERO 3/4 INTACT & ÂNCORAS SUB-PIXEL (u, v)", accent=(0, 240, 255))
    hx, hy, hw, hh = paste_fit(img, STAGE_DIR / "frame_bas_solar_intact.png", hero_box, pad=8)
    intact_entry = manifest["entries"]["bas_solar_intact"]
    f_pin = font(FONT_MONO, 11)
    for name, (u, v), col, ox, oy in (
        ("P0:N", intact_entry["pylons"]["n"], (0, 240, 255, 255), 10, -8),
        ("P1:E", intact_entry["pylons"]["e"], (0, 240, 255, 255), -118, -22),
        ("P2:S", intact_entry["pylons"]["s"], (0, 240, 255, 255), 10, -8),
        ("P3:W", intact_entry["pylons"]["w"], (0, 240, 255, 255), 10, -22),
        ("TIP", intact_entry["spireTip"], (250, 204, 21, 255), -114, -8),
        ("GND", intact_entry["groundAnchor"], (74, 222, 128, 255), 10, 6),
    ):
        ax = int(hx + u * hw)
        ay = int(hy + v * hh)
        tag = f"{name} ({u:.2f},{v:.2f})"
        tb = draw.textbbox((ax + ox, ay + oy), tag, font=f_pin)
        draw.rectangle((tb[0] - 3, tb[1] - 2, tb[2] + 3, tb[3] + 2), fill=(7, 13, 24, 215), outline=col, width=1)
        draw.ellipse((ax - 5, ay - 5, ax + 5, ay + 5), outline=col, width=2)
        draw.text((ax + ox, ay + oy), tag, font=f_pin, fill=col)

    combat_box = (512, 498, 972, 922)
    draw_panel(draw, combat_box, "ESTADO SOBRECARGA (EMISSION 14.0 • COMBATE)", accent=(250, 204, 21))
    paste_fit(img, STAGE_DIR / "beauty_combat.png", combat_box, pad=8)

    # Tactical Range & Damage Diagram + 3 Close-ups on right side of Row 2
    closeups = [
        ("DETALHE: PINÁCULO & HALOS", "closeup_spire.png"),
        ("DETALHE: DOMO GEODÉSICO", "closeup_dome.png"),
        ("DETALHE: ESFERA ORBITAL", "closeup_sphere.png"),
    ]
    cw = 294
    for i, (lbl, fn) in enumerate(closeups):
        cx0 = 996 + i * (cw + 16)
        cbox = (cx0, 498, cx0 + cw, 742)
        draw_panel(draw, cbox, lbl, accent=(212, 175, 55))
        paste_fit(img, STAGE_DIR / fn, cbox, pad=6)

    # PBR Material Swatches + Tactical Specs Card beneath close-ups
    spec_box = (996, 758, W - 28, 922)
    draw_panel(draw, spec_box, "MATERIAIS PBR & CONTRATO TÁTICO FIX32 (bas_solar)", accent=(0, 229, 255))
    swatches = [
        ("#F2F4F7", (242, 244, 247), "Cerâmica Perolada", "Rough 0.24 • AO + Seams"),
        ("#D4AF37", (212, 175, 55), "Ouro Escovado", "Metal 1.0 • Rough 0.28"),
        ("#00F0FF", (0, 240, 255), "Conduítes / Esferas", "Emit 6.5 (14.0 disparo)"),
        ("#9CDCF2", (156, 220, 242), "Vidro Geodésico", "Trans 0.88 • IOR 1.52"),
    ]
    for i, (hx_c, rgb, title, desc) in enumerate(swatches):
        sx = spec_box[0] + 16 + i * 218
        sy = spec_box[1] + 40
        draw.rectangle((sx, sy, sx + 34, sy + 34), fill=rgb + (255,), outline=(226, 232, 240, 255), width=2)
        draw.text((sx + 42, sy + 1), f"{title}", font=font(FONT_SUB, 14), fill=(248, 250, 252, 255))
        draw.text((sx + 42, sy + 18), f"{hx_c} • {desc}", font=font(FONT_MONO, 9), fill=(148, 163, 184, 255))

    stats_y = spec_box[1] + 92
    draw.line([(spec_box[0] + 14, stats_y - 8), (spec_box[2] - 14, stats_y - 8)], fill=(30, 58, 86, 255), width=1)
    stat_lines = [
        ("ALCANCE / VISÃO", "11.5 / 13.0 cél.", (103, 232, 249)),
        ("CADÊNCIA / ALVOS", "20 ticks (1.0s) • 4 alvos", (248, 250, 252)),
        ("DANO PADRÃO", "-120 (Leve, 7.5–11.5 cél.)", (124, 243, 255)),
        ("CRÍTICO I / II", "-135 / -145 CRIT (1.125–1.208x)", (250, 204, 21)),
    ]
    col_xs = (16, 200, 405, 622)
    for i, (k, v, col) in enumerate(stat_lines):
        tx = spec_box[0] + col_xs[i]
        draw.text((tx, stats_y), k, font=font(FONT_HEAD, 10), fill=(148, 163, 184, 255))
        draw.text((tx, stats_y + 18), v, font=font(FONT_MONO, 10), fill=col + (255,))
    draw.text(
        (spec_box[0] + 16, stats_y + 44),
        "producesIds PRESERVADOS: bld_solar, mon_solar, mac_solar, air_solar, inf_solar, veh_solar  |  HP 2600 • SH 600 • ARM 5 • +6/s • +16 sup.",
        font=font(FONT_MONO, 9),
        fill=(134, 239, 172, 255),
    )

    # Row 3: Progressive Damage Phases + Ruin + Tactical Range Ring Schematic
    stages = [
        ("FASE 1: INTACTA (> 70% HP)", "frame_bas_solar_intact.png", (56, 189, 248)),
        ("FASE 2: AVARIADA (36–70% HP)", "frame_bas_solar_damaged.png", (250, 204, 21)),
        ("FASE 3: CRÍTICA (1–35% HP)", "frame_bas_solar_critical.png", (251, 146, 60)),
        ("FASE 4: RUÍNA / FUNDAÇÃO (0% HP)", "frame_bas_solar_ruin.png", (248, 113, 113)),
        ("ÍCONE HUD / HOLD-[B] / CÓDICE", "frame_bas_solar_icon.png", (212, 175, 55)),
    ]
    sw = 292
    sgap = 16
    for i, (lbl, fn, acc) in enumerate(stages):
        sx = 28 + i * (sw + sgap)
        sbox = (sx, 944, sx + sw, 1252)
        draw_panel(draw, sbox, lbl, accent=acc)
        paste_fit(img, STAGE_DIR / fn, sbox, pad=10)

    # Mini tactical perimeter ring schematic
    rbox = (28 + 5 * (sw + sgap), 944, W - 28, 1252)
    draw_panel(draw, rbox, "ZONAS TÁTICAS DE ALCANCE", accent=(0, 240, 255))
    rcx = (rbox[0] + rbox[2]) // 2
    rcy = (rbox[1] + 30 + rbox[3]) // 2 - 8
    r_outer = 114  # 11.5 cells
    r_inner = int(r_outer * (7.5 / 11.5))
    r_solid = int(r_outer * (1.75 / 11.5))
    draw.ellipse((rcx - r_outer, rcy - r_outer, rcx + r_outer, rcy + r_outer), fill=(0, 120, 180, 26), outline=(0, 229, 255, 235), width=3)
    # Dashed inner crit zone (7.5 cells)
    for d in range(0, 360, 14):
        draw.arc((rcx - r_inner, rcy - r_inner, rcx + r_inner, rcy + r_inner), d, d + 8, fill=(250, 204, 21, 225), width=2)
    draw.ellipse((rcx - r_solid, rcy - r_solid, rcx + r_solid, rcy + r_solid), fill=(242, 244, 247, 230), outline=(212, 175, 55, 255), width=2)
    for ang_deg in (270, 0, 90, 180):
        a = math.radians(ang_deg)
        px = int(rcx + math.cos(a) * r_solid * 0.86)
        py = int(rcy + math.sin(a) * r_solid * 0.86)
        draw.ellipse((px - 4, py - 4, px + 4, py + 4), fill=(0, 240, 255, 255))
    draw.text((rcx - 38, rcy - r_outer + 5), "11.5 CÉL.", font=font(FONT_MONO, 11), fill=(103, 232, 249, 255))
    draw.text((rcx - 42, rcy - r_inner + 4), "7.5 CRIT", font=font(FONT_MONO, 11), fill=(250, 204, 21, 255))
    draw.text((rbox[0] + 18, rbox[3] - 32), "Ciano: Aliado/Combate | Carmesim: Rival", font=font(FONT_MONO, 11), fill=(148, 163, 184, 255))

    OUT_PLATE.parent.mkdir(parents=True, exist_ok=True)
    img.convert("RGB").save(OUT_PLATE, format="PNG", optimize=True)
    print(f"[v650] Rendered production sheet: {OUT_PLATE} ({OUT_PLATE.stat().st_size} bytes)")


def main():
    manifest = pack_atlas()
    compose_plate(manifest)


if __name__ == "__main__":
    main()
