#!/usr/bin/env python3
"""
TERRAVEIN: SOVEREIGNS OF 3021 (v6.7.0+45)
Packs the 160 supersampled Blender 3.6.23 RGBA renders of Sovereign Aurélio Vance
(`SOLO • hero_solar`) using premultiplied BOX downsampling into:
  - `assets/atlases/v670/hero_solar_v670_loco_sheet.png`   (2560x2048, 10x8 @ 256x256)
  - `assets/atlases/v670/hero_solar_v670_action_sheet.png` (2560x2048, 10x8 @ 256x256)
  - `assets/atlases/v670/hero_solar_v670_manifest.json`
And replaces the legacy `v590` sheet & entry cleanly:
  - `assets/atlases/heroes_v590/hero_solar_sheet.png`      (1920x1024, 15x8 @ 128x128)
  - `assets/atlases/sovereign_heroes_v590_manifest.json`   (updates ONLY heroes["hero_solar"])
And composes the high-definition AAA visual turnaround production sheet:
  - `docs/assets/hero_solar_aurelio_vance_v670_turnaround_sheet.png` (2160x1280)
"""

import json
from pathlib import Path
from PIL import Image, ImageDraw, ImageFont


ROOT = Path(__file__).resolve().parent.parent
STAGE_DIR = ROOT / "build" / "v670_renders"
OUT_V670_DIR = ROOT / "assets" / "atlases" / "v670"
OUT_LOCO_SHEET = OUT_V670_DIR / "hero_solar_v670_loco_sheet.png"
OUT_ACTION_SHEET = OUT_V670_DIR / "hero_solar_v670_action_sheet.png"
OUT_V670_MANIFEST = OUT_V670_DIR / "hero_solar_v670_manifest.json"

OUT_V590_SHEET = ROOT / "assets" / "atlases" / "heroes_v590" / "hero_solar_sheet.png"
OUT_V590_MANIFEST = ROOT / "assets" / "atlases" / "sovereign_heroes_v590_manifest.json"
LEGACY_BACKUP = STAGE_DIR / "legacy_v590_hero_solar_sheet.png"

OUT_PLATE = ROOT / "docs" / "assets" / "hero_solar_aurelio_vance_v670_turnaround_sheet.png"

FONT_BLACK = ROOT / "assets" / "fonts" / "Orbitron-Black.ttf"
FONT_BOLD = ROOT / "assets" / "fonts" / "Orbitron-Bold.ttf"
FONT_SUB = ROOT / "assets" / "fonts" / "Rajdhani-Bold.ttf"
FONT_BODY = ROOT / "assets" / "fonts" / "Rajdhani-SemiBold.ttf"
FONT_MONO = ROOT / "assets" / "fonts" / "JetBrainsMono-Medium.ttf"


def font(path: Path, size: int):
    try:
        return ImageFont.truetype(str(path), size)
    except Exception:
        return ImageFont.load_default()


def resize_premul_lanczos(img: Image.Image, target_size: int) -> Image.Image:
    """Premultiplied exact BOX downsampling eliminates Lanczos ringing & dark halo fringes on translucent edges."""
    if img.size == (target_size, target_size):
        return img
    rgba = img.convert("RGBA")
    premul = rgba.convert("RGBa")
    resampler = Image.Resampling.BOX if (rgba.width % target_size == 0) else Image.Resampling.BILINEAR
    resized = premul.resize((target_size, target_size), resampler)
    return resized.convert("RGBA")


def inspect_cell_qa(cell: Image.Image):
    """Pure Pillow O(W*H) QA measurements for clipping, translucent alpha & gold hem presence."""
    w, h = cell.size
    a_bytes = cell.getchannel("A").tobytes()
    min_x, max_x = w, -1
    min_y, max_y = h, -1
    semi_cyan = 0
    gold_hem = 0

    rgba = cell.tobytes()
    for y in range(h):
        row_off = y * w
        for x in range(w):
            a = a_bytes[row_off + x]
            if a > 8:
                if x < min_x:
                    min_x = x
                if x > max_x:
                    max_x = x
                if y < min_y:
                    min_y = y
                if y > max_y:
                    max_y = y
            if 65 <= a <= 215:
                off = (row_off + x) * 4
                r, g, b = rgba[off], rgba[off + 1], rgba[off + 2]
                if b >= g * 0.85 and b > r + 15:
                    semi_cyan += 1
            elif a >= 180:
                off = (row_off + x) * 4
                r, g, b = rgba[off], rgba[off + 1], rgba[off + 2]
                if r > 155 and g > 120 and b < r - 35:
                    gold_hem += 1

    if max_x < min_x:
        margin = 1.0
    else:
        margin = min(min_x, w - 1 - max_x, min_y, h - 1 - max_y) / float(w)
    return margin, semi_cyan, gold_hem


def inspect_crown_air_gap(front_cell: Image.Image) -> int:
    """Counts completely transparent horizontal separator rows between skull apex and floating crown."""
    w, h = front_cell.size
    a_bytes = front_cell.getchannel("A").tobytes()
    row_has_pix = []
    for y in range(int(h * 0.48)):
        row_off = y * w
        has = any(a_bytes[row_off + x] > 16 for x in range(int(w * 0.43), int(w * 0.57)))
        row_has_pix.append(has)
    first_on = next((i for i, v in enumerate(row_has_pix) if v), None)
    if first_on is None:
        return 0
    first_off = next((i for i in range(first_on, len(row_has_pix)) if not row_has_pix[i]), None)
    if first_off is None:
        return 0
    second_on = next((i for i in range(first_off, len(row_has_pix)) if row_has_pix[i]), None)
    if second_on is None:
        return 0
    return second_on - first_off


def pack_atlases():
    raw_path = STAGE_DIR / "raw_manifest.json"
    raw = json.loads(raw_path.read_text(encoding="utf-8"))
    OUT_V670_DIR.mkdir(parents=True, exist_ok=True)

    cols, rows, fw, fh = 10, 8, 256, 256
    loco_atlas = Image.new("RGBA", (cols * fw, rows * fh), (0, 0, 0, 0))
    action_atlas = Image.new("RGBA", (cols * fw, rows * fh), (0, 0, 0, 0))
    v590_atlas = Image.new("RGBA", (15 * 128, 8 * 128), (0, 0, 0, 0))

    min_margin_v670 = 1.0
    front_crown_gap_px = 0
    rear_semi_cyan = 0
    rear_gold_hem = 0

    for row in range(rows):
        for col in range(cols):
            # Loco cell (col 0..9)
            l_src = Image.open(STAGE_DIR / f"loco_r{row}_c{col}.png").convert("RGBA")
            l_256 = resize_premul_lanczos(l_src, 256)
            loco_atlas.paste(l_256, (col * 256, row * 256))
            m, sc, gh = inspect_cell_qa(l_256)
            min_margin_v670 = min(min_margin_v670, m)
            if row == 2 and col == 0:
                front_crown_gap_px = inspect_crown_air_gap(l_256)
            if row == 6 and col == 0:
                rear_semi_cyan, rear_gold_hem = sc, gh

            # Action cell (col 0..9)
            a_src = Image.open(STAGE_DIR / f"action_r{row}_c{col}.png").convert("RGBA")
            a_256 = resize_premul_lanczos(a_src, 256)
            action_atlas.paste(a_256, (col * 256, row * 256))
            m2, _, _ = inspect_cell_qa(a_256)
            min_margin_v670 = min(min_margin_v670, m2)

            # Map into 15x8 @ 128x128 compatibility sheet:
            # v590 col 0 = Idle 0 (loco col 0)
            # v590 cols 1..6 = Walk/Glide 0..5 (loco cols 4..9)
            # v590 cols 7..10 = Build 0..3 (action cols 2..5)
            # v590 cols 11..14 = Cast 0..3 (action cols 6..9)
            if col == 0:
                v590_atlas.paste(resize_premul_lanczos(l_src, 128), (0, row * 128))
            elif 4 <= col <= 9:
                v590_atlas.paste(resize_premul_lanczos(l_src, 128), ((col - 3) * 128, row * 128))
            if 2 <= col <= 5:
                v590_atlas.paste(resize_premul_lanczos(a_src, 128), ((col + 5) * 128, row * 128))
            elif 6 <= col <= 9:
                v590_atlas.paste(resize_premul_lanczos(a_src, 128), ((col + 5) * 128, row * 128))

    loco_atlas.save(OUT_LOCO_SHEET, format="PNG", optimize=True, compress_level=9)
    action_atlas.save(OUT_ACTION_SHEET, format="PNG", optimize=True, compress_level=9)
    v590_atlas.save(OUT_V590_SHEET, format="PNG", optimize=True, compress_level=9)

    rig_audit = dict(raw["rigAudit"])
    rig_audit["minBorderMarginRatio"] = round(min_margin_v670, 4)
    rig_audit["frontIdleCrownAirGapPx256"] = front_crown_gap_px
    rig_audit["rearTranslucentCyanPx256"] = rear_semi_cyan
    rig_audit["rearGoldHemPx256"] = rear_gold_hem

    v670_manifest = {
        "schemaVersion": "6.7.0",
        "generatedBy": "tool/blender_build_hero_solar_aurelio_vance.py (Blender 3.6.23 EEVEE SSAA)",
        "specId": "hero_solar",
        "displayName": "Aurélio Vance (SOLO • Ordem Noosférica Helioprisma)",
        "locoAsset": "assets/atlases/v670/hero_solar_v670_loco_sheet.png",
        "actionAsset": "assets/atlases/v670/hero_solar_v670_action_sheet.png",
        "cols": cols,
        "rows": rows,
        "frameWidth": fw,
        "frameHeight": fh,
        "sheetWidth": cols * fw,
        "sheetHeight": rows * fh,
        "anchorX": raw["anchorX"],
        "anchorY": raw["anchorY"],
        "orthoScale": raw["orthoScale"],
        "elevationDeg": raw["elevationDeg"],
        "layout": {
            "loco": {"idle": [0, 4], "glide": [4, 6]},
            "action": {"attack": [0, 2], "build": [2, 4], "cast": [6, 4]},
        },
        "handSockets": raw["handSockets"],
        "crownSockets": raw["crownSockets"],
        "coreSockets": raw["coreSockets"],
        "capeTailSockets": raw["capeTailSockets"],
        "rigAudit": rig_audit,
    }
    OUT_V670_MANIFEST.write_text(
        json.dumps(v670_manifest, indent=2, ensure_ascii=False), encoding="utf-8"
    )

    # Surgically update ONLY heroes["hero_solar"] inside sovereign_heroes_v590_manifest.json
    v590_manifest = json.loads(OUT_V590_MANIFEST.read_text(encoding="utf-8"))
    hs_sockets = {}
    for row in range(8):
        for bcol in range(4):
            hs_sockets[f"{row}_{7 + bcol}"] = raw["handSockets"][f"action_{row}_{2 + bcol}"]
        for ccol in range(4):
            hs_sockets[f"{row}_{11 + ccol}"] = raw["handSockets"][f"action_{row}_{6 + ccol}"]

    v590_manifest["heroes"]["hero_solar"] = {
        "anchorX": raw["anchorX"],
        "anchorY": raw["anchorY"],
        "asset": "assets/atlases/heroes_v590/hero_solar_sheet.png",
        "cols": 15,
        "frameHeight": 128,
        "frameWidth": 128,
        "handSockets": hs_sockets,
        "rows": 8,
    }
    OUT_V590_MANIFEST.write_text(
        json.dumps(v590_manifest, indent=2, ensure_ascii=False), encoding="utf-8"
    )

    print(
        f"[v670] Packed loco={OUT_LOCO_SHEET.stat().st_size}B, action={OUT_ACTION_SHEET.stat().st_size}B, "
        f"v590={OUT_V590_SHEET.stat().st_size}B | margin={min_margin_v670:.4f} | "
        f"crownGapPx={front_crown_gap_px} | rearSemiCyan={rear_semi_cyan} | rearGoldHem={rear_gold_hem}"
    )
    return v670_manifest


def draw_panel(draw: ImageDraw.ImageDraw, x0, y0, x1, y1, title=None, f_head=None, fill="#0D192B", rim="#1D3E5E"):
    draw.rounded_rectangle([x0, y0, x1, y1], radius=10, fill=fill, outline=rim, width=2)
    if title and f_head:
        draw.rectangle([x0 + 2, y0 + 2, x1 - 2, y0 + 28], fill="#112239")
        draw.text((x0 + 14, y0 + 6), title, fill="#7DD3FC", font=f_head)


def paste_centered(canvas: Image.Image, tile: Image.Image, cx: int, cy: int, max_w: int, max_h: int):
    tw, th = tile.size
    scale = min(max_w / max(1, tw), max_h / max(1, th))
    nw, nh = max(1, int(round(tw * scale))), max(1, int(round(th * scale)))
    resized = tile.convert("RGBa").resize((nw, nh), Image.Resampling.LANCZOS).convert("RGBA")
    canvas.alpha_composite(resized, (cx - nw // 2, cy - nh // 2))


def build_turnaround_plate(manifest: dict):
    OUT_PLATE.parent.mkdir(parents=True, exist_ok=True)
    W, H = 2160, 1280
    plate = Image.new("RGBA", (W, H), "#07101C")
    draw = ImageDraw.Draw(plate)

    # Subtle blueprint grid background
    for gx in range(0, W, 40):
        col = "#0C1A2D" if gx % 160 != 0 else "#10233C"
        draw.line([(gx, 0), (gx, H)], fill=col, width=1)
    for gy in range(0, H, 40):
        col = "#0C1A2D" if gy % 160 != 0 else "#10233C"
        draw.line([(0, gy), (W, gy)], fill=col, width=1)

    f_title = font(FONT_BLACK, 28)
    f_sub = font(FONT_SUB, 18)
    f_head = font(FONT_BOLD, 15)
    f_lbl = font(FONT_SUB, 16)
    f_mono = font(FONT_MONO, 13)

    # Top Title Banner
    draw.rectangle([20, 14, W - 20, 92], fill="#0C1728", outline="#00E5FF", width=2)
    draw.text(
        (38, 24),
        "BLENDER 3.6.23 PRODUCTION SHEET — SOBERANO AURÉLIO VANCE [SOLO • hero_solar]",
        fill="#F8FAFC",
        font=f_title,
    )
    audit = manifest["rigAudit"]
    draw.text(
        (38, 59),
        f"TERRAVEIN: SOVEREIGNS OF 3021 (v6.7.0+45) • 6-VIEW TURNAROUND, CLOSE-UPS, HOVER KINEMATICS & ANTES/DEPOIS AUDIT • RIG: {audit['deformBoneCount']} DEFORM + {audit['controlBoneCount']} CTRL = {audit['totalBoneCount']} BONES • QUAD RATIO: {audit['quadRatio']:.2%}",
        fill="#FACC15",
        font=f_sub,
    )

    # Row 1: 6-View Turnaround (0°, 45°, 90°, 270°, 135°, 180°)
    draw_panel(draw, 20, 106, W - 20, 486, "1. TURNAROUND SCULPTURAL 360° (BLENDER 3.6.23 EEVEE PBR — ZERO-LEGADO)", f_head)
    turns = [
        ("turnaround_0.png", "FRONTAL (0°)"),
        ("turnaround_45.png", "DIAGONAL FRONTAL (45°)"),
        ("turnaround_90.png", "LATERAL ESQ. (90°)"),
        ("turnaround_270.png", "LATERAL DIR. (270°)"),
        ("turnaround_135.png", "DIAGONAL TRAS. (135°)"),
        ("turnaround_180.png", "TRASEIRA (180°)"),
    ]
    cell_w = (W - 60) // 6
    for idx, (fname, label) in enumerate(turns):
        x0 = 30 + idx * cell_w
        cx = x0 + cell_w // 2
        draw.rectangle([x0 + 4, 144, x0 + cell_w - 4, 444], fill="#091322", outline="#17324F", width=1)
        im = Image.open(STAGE_DIR / fname).convert("RGBA")
        paste_centered(plate, im, cx, 294, cell_w - 16, 286)
        tw = draw.textlength(label, font=f_lbl)
        draw.text((cx - tw / 2, 452), label, fill="#E2E8F0", font=f_lbl)

    # Row 2: 4 High-Detail Close-ups (Left 4 cols) + ANTES vs DEPOIS (Right wide panel)
    draw_panel(draw, 20, 498, 1340, 882, "2. DETALHES DE ESCULTURA & SHADERS PBR (COROA, NÚCLEO, JOELHEIRA & CAPA TRANSLÚCIDA)", f_head)
    closeups = [
        ("closeup_head_crown.png", "A. COROA FLUTUANTE (+0.18m)"),
        ("closeup_chest_arm.png", "B. NÚCLEO, OMBREIRA ALADA & 5 DEDOS"),
        ("closeup_knee_greave.png", "C. JOELHEIRA DIAMANTE & GREVA"),
        ("closeup_back_cape.png", "D. CAPA ÚNICA + COSTAS VISÍVEIS"),
    ]
    cu_w = (1320 - 20) // 4
    for idx, (fname, label) in enumerate(closeups):
        x0 = 30 + idx * cu_w
        cx = x0 + cu_w // 2
        draw.rectangle([x0 + 4, 536, x0 + cu_w - 4, 836], fill="#091322", outline="#17324F", width=1)
        im = Image.open(STAGE_DIR / fname).convert("RGBA")
        paste_centered(plate, im, cx, 686, cu_w - 14, 288)
        tw = draw.textlength(label, font=f_lbl)
        draw.text((cx - tw / 2, 845), label, fill="#38BDF8", font=f_lbl)

    # ANTES (v5.9.0 Legacy) vs DEPOIS (v6.7.0 Blender AAA) Panel
    draw_panel(draw, 1356, 498, W - 20, 882, "3. AUDITORIA VISUAL COMPARATIVA: ANTES (v5.9.0) vs. DEPOIS (v6.7.0)", f_head)
    old_sheet = Image.open(LEGACY_BACKUP if LEGACY_BACKUP.exists() else OUT_V590_SHEET).convert("RGBA")
    new_loco = Image.open(OUT_LOCO_SHEET).convert("RGBA")

    # Old Front (row 2 col 0 @ 128) & Old Back (row 6 col 0 @ 128) vs New Front & New Back (@ 256)
    comp_items = [
        (old_sheet.crop((0, 2 * 128, 128, 3 * 128)), "ANTES • FRONTAL", "#F87171"),
        (old_sheet.crop((0, 6 * 128, 128, 7 * 128)), "ANTES • COSTAS", "#F87171"),
        (new_loco.crop((0, 2 * 256, 256, 3 * 256)), "DEPOIS • FRONTAL", "#34D399"),
        (new_loco.crop((0, 6 * 256, 256, 7 * 256)), "DEPOIS • COSTAS", "#34D399"),
    ]
    cw = (W - 20 - 1356 - 24) // 4
    for idx, (crop_im, clabel, col_hex) in enumerate(comp_items):
        x0 = 1368 + idx * cw
        cx = x0 + cw // 2
        draw.rectangle([x0 + 3, 540, x0 + cw - 3, 825], fill="#08111F", outline=col_hex, width=1)
        paste_centered(plate, crop_im, cx, 682, cw - 12, 266)
        tw = draw.textlength(clabel, font=f_lbl)
        draw.text((cx - tw / 2, 838), clabel, fill=col_hex, font=f_lbl)

    # Row 3: Isometric Battle Pose Animation Strip (6 key poses @ 33.5° elevation) + Rig Audit Footer
    draw_panel(draw, 20, 894, W - 20, H - 16, "4. HOVER KINEMATICS & AÇÕES DE COMBATE (PROJEÇÃO ISOMÉTRICA 33.5° • 160 QUADROS 256x256)", f_head)
    new_action = Image.open(OUT_ACTION_SHEET).convert("RGBA")
    strip_poses = [
        (new_loco.crop((0 * 256, 1 * 256, 1 * 256, 2 * 256)), "HOVER IDLE (0)"),
        (new_loco.crop((1 * 256, 1 * 256, 2 * 256, 2 * 256)), "HOVER PICO (+0.12m)"),
        (new_loco.crop((5 * 256, 0 * 256, 6 * 256, 1 * 256)), "HOVER GLIDE (20° E)"),
        (new_action.crop((1 * 256, 1 * 256, 2 * 256, 2 * 256)), "ATAQUE (EMISSÃO 15x)"),
        (new_action.crop((3 * 256, 2 * 256, 4 * 256, 3 * 256)), "CONSTRUÇÃO DUAL-ARM"),
        (new_action.crop((8 * 256, 2 * 256, 9 * 256, 3 * 256)), "[Q] APEX HELIOPRISMA"),
    ]
    sw = (W - 60 - 440) // 6
    for idx, (crop_im, slabel) in enumerate(strip_poses):
        x0 = 30 + idx * sw
        cx = x0 + sw // 2
        draw.rectangle([x0 + 4, 932, x0 + sw - 4, H - 54], fill="#091322", outline="#17324F", width=1)
        paste_centered(plate, crop_im, cx, 1068, sw - 12, 250)
        tw = draw.textlength(slabel, font=f_lbl)
        draw.text((cx - tw / 2, H - 46), slabel, fill="#FDE047", font=f_lbl)

    # Right Side Technical Rig Audit Card
    ax0 = W - 448
    draw.rectangle([ax0, 932, W - 32, H - 30], fill="#08111E", outline="#FACC15", width=1)
    lines = [
        "RIG & SHADER AUDIT (BLENDER 3.6.23)",
        f"• Ossos: {audit['deformBoneCount']} Deform + {audit['controlBoneCount']} Ctrl = {audit['totalBoneCount']}",
        f"• Quad Ratio: {audit['quadRatio']:.4f} ({audit['totalQuads']}/{audit['totalPolys']})",
        f"• Escala: {audit['canonicalHeightMeters']}m | Hover: +{audit['pelvisHoverBaseMeters']}m",
        f"• Coroa Gap: +{audit['crownClearanceMeters']}m ({audit.get('frontIdleCrownAirGapPx256', 0)}px @ 256)",
        f"• Capa Clip: {audit['maxCapePenetrationMeters']:.4f}m | SemiCyan: {audit.get('rearTranslucentCyanPx256', 0)}px",
        f"• Gold Hem: {audit.get('rearGoldHemPx256', 0)}px | Margin: {audit['minBorderMarginRatio']:.3f}",
        "• Atlas: 2x 2560x2048 (160 frames SSAA)",
        "• Preservação: Outros 5 Soberanos 100% intocados",
    ]
    ly = 948
    for i, ln in enumerate(lines):
        draw.text((ax0 + 14, ly), ln, fill="#FACC15" if i == 0 else "#CBD5E1", font=f_mono)
        ly += 31

    plate.save(OUT_PLATE, format="PNG", optimize=True, compress_level=9)
    print(f"[v670] Composed Turnaround Sheet -> {OUT_PLATE} ({OUT_PLATE.stat().st_size}B)")


def main():
    manifest = pack_atlases()
    build_turnaround_plate(manifest)


if __name__ == "__main__":
    main()
