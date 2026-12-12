"""
TERRAVEIN: SOVEREIGNS OF 3021 (v7.1.0+49) - H-BOMB atlas packer
Pillow Atlas Packer & 3 Technical Audit Plates Generator:
  - Packs:
    1) assets/atlases/v700/helionova_blast_sequence_v700_sheet.png (3072x1536, 8x4 @ 384x384)
    2) assets/atlases/v700/helionova_blast_octants_v700_sheet.png  (2048x1024, 8x4 @ 256x256)
    3) assets/atlases/v700/helionova_deep_crater_and_fire_v700_sheet.png (1536x1536, 4x4 @ 384x384)
    4) assets/atlases/v700/helionova_v700_manifest.json
  - Renders 3 crisp 1920x1080 documentation plates in docs/assets/ using Orbitron & Rajdhani TTFs (ASCII '->'):
    1) docs/assets/v710_helionova_hbomb_explosion_6phases_multiangle.png
    2) docs/assets/v710_helionova_hbomb_explosion_3d_skeleton_phases.png
    3) docs/assets/v700_helionova_deep_crater_fire_tremor_and_dsp_audit.png
"""

import json
import math
import os
import sys

from PIL import Image, ImageDraw, ImageFont

REPO_ROOT = r"d:\Exo_game"
SCRATCH_DIR = (
    r"C:\Users\Wagner Oliveira\.gemini\antigravity\brain"
    r"\c0327cae-294a-44f2-b705-e7cd63c7a1dc\scratch\v700_helionova_frames"
)
OUT_DIR = os.path.join(REPO_ROOT, "assets", "atlases", "v710")
DOC_ASSETS = os.path.join(REPO_ROOT, "docs", "assets")

FONT_ORBITRON = os.path.join(REPO_ROOT, "assets", "fonts", "Orbitron-Bold.ttf")
FONT_RAJDHANI = os.path.join(REPO_ROOT, "assets", "fonts", "Rajdhani-Bold.ttf")
FONT_MONO = os.path.join(REPO_ROOT, "assets", "fonts", "JetBrainsMono-Medium.ttf")


def load_font(path, size):
    if os.path.isfile(path):
        return ImageFont.truetype(path, size)
    return ImageFont.load_default()


def pack_grid_sheet(paths, cols, rows, fw, fh, out_path):
    sheet = Image.new("RGBA", (cols * fw, rows * fh), (0, 0, 0, 0))
    for idx, p in enumerate(paths):
        r = idx // cols
        c = idx % cols
        with Image.open(p) as im:
            rgba = im.convert("RGBA")
            if rgba.size != (fw, fh):
                rgba = rgba.resize((fw, fh), Image.Resampling.LANCZOS)
            sheet.paste(rgba, (c * fw, r * fh))
    sheet.save(out_path, "PNG", optimize=True)
    return os.path.getsize(out_path)


def make_plate_canvas(title, subtitle):
    w, h = 1920, 1080
    img = Image.new("RGBA", (w, h), (10, 17, 29, 255))
    draw = ImageDraw.Draw(img)

    for x in range(0, w, 40):
        draw.line([(x, 0), (x, h)], fill=(21, 34, 54, 255), width=1)
    for y in range(0, h, 40):
        draw.line([(0, y), (w, y)], fill=(21, 34, 54, 255), width=1)

    draw.rectangle([(0, 0), (w, 82)], fill=(15, 27, 46, 255))
    draw.line([(0, 82), (w, 82)], fill=(56, 189, 248, 255), width=2)

    f_title = load_font(FONT_ORBITRON, 24)
    f_sub = load_font(FONT_RAJDHANI, 18)
    draw.text((28, 14), title, font=f_title, fill=(248, 250, 252, 255))
    draw.text((28, 48), subtitle, font=f_sub, fill=(125, 211, 252, 255))
    return img, draw


def draw_panel(draw, box, header_text, f_head):
    x0, y0, x1, y1 = box
    draw.rounded_rectangle(box, radius=10, fill=(14, 23, 38, 255), outline=(51, 65, 85, 255), width=2)
    draw.rectangle([(x0 + 2, y0 + 2), (x1 - 2, y0 + 38)], fill=(19, 34, 56, 255))
    draw.line([(x0, y0 + 38), (x1, y0 + 38)], fill=(51, 65, 85, 255), width=1)
    draw.text((x0 + 14, y0 + 9), header_text, font=f_head, fill=(250, 204, 21, 255))


def paste_fit(img, src_path, box):
    x0, y0, x1, y1 = box
    bw, bh = x1 - x0, y1 - y0
    with Image.open(src_path) as im:
        src = im.convert("RGBA")
        scale = min(bw / src.width, bh / src.height)
        nw = max(1, int(src.width * scale))
        nh = max(1, int(src.height * scale))
        resized = src.resize((nw, nh), Image.Resampling.LANCZOS)
        ox = x0 + (bw - nw) // 2
        oy = y0 + (bh - nh) // 2
        img.paste(resized, (ox, oy), resized)


def build_plate_1(audio_meta):
    img, draw = make_plate_canvas(
        "BLENDER 3.6.23 3D VFX: BOMBA DE HIDROGENIO - ULTIMATE REATOR HELIONOVA VANCE",
        "6 Fases (0.0s -> 16.0s) | Modelagem 3D Multi-Angulos & Wireframe | Sincronia Real com obelisco_colossal_helio_sentinela_mk_v_som.mp3",
    )
    f_head = load_font(FONT_RAJDHANI, 18)
    f_lbl = load_font(FONT_RAJDHANI, 15)
    f_sm = load_font(FONT_MONO, 13)

    # Row 1: 6 Phases
    phase_labels = [
        "1. CLARAO INICIAL (0.0s -> 1.8s)",
        "2. DOMO PLASMA & SURGE (1.8s -> 3.2s)",
        "3. ASCENSAO & 2x WILSON (3.2s -> 4.7s)",
        "4. COGUMELO & CHOQUE (4.7s -> 6.8s)",
        "5. MATURACAO PIROCLAST. (6.8s -> 11.5s)",
        "6. DISSIPACAO & BRASA (11.5s -> 16.0s)",
    ]
    cw = 298
    ch = 292
    gap = 15
    x_start = 28
    y1 = 98
    for i in range(6):
        bx0 = x_start + i * (cw + gap)
        draw_panel(draw, (bx0, y1, bx0 + cw, y1 + ch), phase_labels[i], load_font(FONT_RAJDHANI, 15))
        paste_fit(img, os.path.join(SCRATCH_DIR, "doc_phases", f"phase_{i}.png"), (bx0 + 8, y1 + 44, bx0 + cw - 8, y1 + ch - 10))

    # Row 2: 5 Multi-Angle Wireframe + Shaded Views
    y2 = 408
    h2 = 342
    angles = [
        ("iso", "VISTA ISOMETRICA RTS 3/4"),
        ("front", "VISTA FRONTAL (0 DEG)"),
        ("side", "VISTA LATERAL (90 DEG)"),
        ("back", "VISTA TRASEIRA (180 DEG)"),
        ("top", "VISTA SUPERIOR / TOP-DOWN"),
    ]
    aw = 358
    agap = 18
    for i, (key, title) in enumerate(angles):
        bx0 = 28 + i * (aw + agap)
        draw_panel(draw, (bx0, y2, bx0 + aw, y2 + h2), title, f_head)
        paste_fit(img, os.path.join(SCRATCH_DIR, "doc_angles", f"wire_{key}.png"), (bx0 + 10, y2 + 44, bx0 + aw - 10, y2 + h2 - 12))

    # Row 3: Real 128-bin Audio Waveform & Peak Sync
    y3 = 768
    draw_panel(
        draw,
        (28, y3, 1892, 1054),
        f"SINCRONIA COM NOVO AUDIO MASTERIZADO: helionova_nuclear_detonation_som.mp3  |  Pico de Choque Real = {audio_meta['measuredShockPeakSec']:.2f}s  |  Audio do Video Descartado (100% Mudo | video_audio_used=false)",
        f_head,
    )
    full_bins = audio_meta["fullBandRmsLut"]
    sub_bins = audio_meta["subBassRmsLut"]
    wx0, wy0, wx1, wy1 = 62, y3 + 66, 1860, 1020
    ymid = (wy0 + wy1) // 2
    draw.line([(wx0, ymid), (wx1, ymid)], fill=(71, 85, 105, 255), width=1)
    bw = (wx1 - wx0) / 128.0
    for b in range(128):
        cx = wx0 + b * bw
        amp_f = (full_bins[b] / 255.0) * ((wy1 - wy0) * 0.44)
        amp_s = (sub_bins[b] / 255.0) * ((wy1 - wy0) * 0.30)
        draw.rectangle([(cx + 1, ymid - amp_f), (cx + max(2, bw - 2), ymid + amp_f)], fill=(56, 189, 248, 220))
        draw.rectangle([(cx + 2, ymid - amp_s), (cx + max(2, bw - 3), ymid + amp_s)], fill=(250, 204, 21, 185))

    # Peak vertical marker placed cleanly above bars
    px_shock = wx0 + (audio_meta["measuredShockPeakSec"] / 16.0) * (wx1 - wx0)
    draw.line([(px_shock, wy0 - 16), (px_shock, wy1)], fill=(249, 115, 22, 255), width=2)
    draw.text((px_shock + 8, y3 + 44), f"PICO DE CHOQUE ({audio_meta['measuredShockPeakSec']:.2f}s)", font=f_lbl, fill=(253, 186, 116, 255))
    for sec in (0, 2, 4, 6, 8, 10, 12, 14, 16):
        tx = wx0 + (sec / 16.0) * (wx1 - wx0)
        draw.line([(tx, wy1 - 6), (tx, wy1 + 4)], fill=(148, 163, 184, 255), width=1)
        draw.text((tx - 8, wy1 + 6), f"{sec}s", font=f_sm, fill=(203, 213, 225, 255))

    out_p = os.path.join(DOC_ASSETS, "v710_helionova_hbomb_explosion_6phases_multiangle.png")
    img.save(out_p, "PNG", optimize=True)
    return out_p


def build_plate_2(rig_audit):
    img, draw = make_plate_canvas(
        "BLENDER 3.6.23 RIGGING & ARMATURE: ESQUELETO 3D DA EXPLOSAO HELIONOVA (42 OSSOS)",
        f"Armature Real {rig_audit['rigName']} | Deformacao Completa do Inicio ao Fim (0% -> 100%) + Multi-Angulos (0 / 90 / 180 / Top-Down)",
    )
    f_head = load_font(FONT_RAJDHANI, 18)
    f_lbl = load_font(FONT_RAJDHANI, 15)
    f_sm = load_font(FONT_MONO, 13)

    # Row 1: 6 X-Ray Rig Phases
    cw, ch, gap = 298, 290, 15
    y1 = 98
    phase_names = [
        "1. CLARAO & RAIZ Z=0",
        "2. BASE SURGE RADIAL (x8)",
        "3. STRETCH STEM + WILSON",
        "4. VORTEX CURL & CHOQUE",
        "5. EXTENSAO MAXIMA RIG",
        "6. DISSIPACAO & RAIZ CRATERA",
    ]
    for i in range(6):
        bx0 = 28 + i * (cw + gap)
        draw_panel(draw, (bx0, y1, bx0 + cw, y1 + ch), phase_names[i], load_font(FONT_RAJDHANI, 15))
        paste_fit(img, os.path.join(SCRATCH_DIR, "doc_xray", f"xray_phase_{i}.png"), (bx0 + 8, y1 + 44, bx0 + cw - 8, y1 + ch - 28))
        z_m = rig_audit["phaseCapApexZ"].get(f"phase_{i + 1}", 0.0)
        draw.text((bx0 + 14, y1 + ch - 24), f"Cap Apex Z = {z_m:.2f} BU", font=f_sm, fill=(148, 163, 184, 255))

    # Row 2 Left: Iso 3/4 Annotated Rig Panel
    y2 = 406
    h2 = 648
    draw_panel(draw, (28, y2, 740, y2 + h2), "HIERARQUIA HelionovaExplosionRig (42 OSSOS - X-RAY ISO 3/4)", f_head)
    paste_fit(img, os.path.join(SCRATCH_DIR, "doc_xray", "xray_angle_iso.png"), (44, y2 + 52, 724, y2 + h2 - 90))
    callouts = [
        "Ouro: bone_blast_root -> bone_stem_01..04 (STRETCH_TO) + bone_base_surge_01..08",
        "Ciano: bone_cap_torus_core + bone_vortex_curl_01..08 (24 ossos de conveccao toroidal)",
        "Verde: bone_wilson_ring_lower/upper (COPY_LOCATION Z) + bone_shockwave_front",
    ]
    for ci, txt in enumerate(callouts):
        col = [(250, 204, 21, 255), (56, 189, 248, 255), (74, 222, 128, 255)][ci]
        draw.text((46, y2 + h2 - 80 + ci * 24), txt, font=f_lbl, fill=col)

    # Row 2 Right: 4 Multi-Angle Ortho Skeleton Views (Front, Side, Back, Top)
    rx = 762
    rw = 556
    rh = 314
    m_angles = [
        ("front", "VISTA FRONTAL (0 DEG)"),
        ("side", "VISTA LATERAL (90 DEG)"),
        ("back", "VISTA TRASEIRA (180 DEG)"),
        ("top", "VISTA SUPERIOR (TOP-DOWN)"),
    ]
    for i, (key, title) in enumerate(m_angles):
        c = i % 2
        r = i // 2
        px0 = rx + c * (rw + 18)
        py0 = y2 + r * (rh + 20)
        draw_panel(draw, (px0, py0, px0 + rw, py0 + rh), title, f_head)
        paste_fit(img, os.path.join(SCRATCH_DIR, "doc_xray", f"xray_angle_{key}.png"), (px0 + 12, py0 + 44, px0 + rw - 12, py0 + rh - 12))

    out_p = os.path.join(DOC_ASSETS, "v710_helionova_hbomb_explosion_3d_skeleton_phases.png")
    img.save(out_p, "PNG", optimize=True)
    return out_p




# ---------------------------------------------------------------------------
# v7.1.0 helpers (premultiplied 2x SSAA downsample, clean borders)
# ---------------------------------------------------------------------------
def down2(path, border=2):
    im = Image.open(path).convert("RGBA")
    out = im.convert("RGBa").resize((im.width // 2, im.height // 2), Image.BOX).convert("RGBA")
    px = out.load()
    w, h = out.size
    # Zero-out any colour carried by (near) transparent pixels and the outermost border => zero halo
    for y in range(h):
        for x in range(w):
            r, g, b, a = px[x, y]
            if a <= 2 or x < border or y < border or x >= w - border or y >= h - border:
                px[x, y] = (0, 0, 0, 0)
    return out


def paste_img(img, src, box):
    x0, y0, x1, y1 = box
    bw, bh = x1 - x0, y1 - y0
    scale = min(bw / src.width, bh / src.height)
    nw, nh = max(1, int(src.width * scale)), max(1, int(src.height * scale))
    r = src.resize((nw, nh), Image.Resampling.LANCZOS)
    img.paste(r, (x0 + (bw - nw) // 2, y0 + (bh - nh) // 2), r)


def crater_composite(stage, fire_idx=None):
    back = down2(os.path.join(SCRATCH_DIR, "hb_crater", f"back_{stage}.png"))
    front = down2(os.path.join(SCRATCH_DIR, "hb_crater", f"front_{stage}.png"))
    comp = Image.new("RGBA", back.size, (0, 0, 0, 0))
    comp.alpha_composite(back)
    if fire_idx is not None:
        comp.alpha_composite(down2(os.path.join(SCRATCH_DIR, "hb_fire", f"fire_{fire_idx:02d}.png")))
    comp.alpha_composite(front)
    return comp


def tremor_factor(d):
    return max(0.06, 1.0 / (1.0 + math.pow(d / 45.0, 1.60)))


def relief_cells(r):
    def sm(t):
        t = max(0.0, min(1.0, t))
        return t * t * (3.0 - 2.0 * t)

    if r >= 6.5:
        return 0.0
    if r >= 5.2:
        return 0.48 * sm((6.5 - r) / 1.3)
    if r > 2.2:
        return -3.2 + 3.68 * sm((r - 2.2) / 3.0)
    return -3.2


def hbomb_damage(d):
    if d > 26.0:
        return 0
    if d <= 8.5:
        return 2800
    if d <= 17.5:
        return 2800 - int(1850 * (d - 8.5) / 9.0)
    return 950 - int(690 * (d - 17.5) / 8.5)


def build_plate_3():
    img, draw = make_plate_canvas(
        "CRATERA 3D PROFUNDA NAVEGAVEL (-3.2m), FOGO SUTIL ETERNO, TREMOR & DSP ESPACIAL REAL",
        "R_outer 6.5 celulas | Split-Rim (fundo + crista frontal) | distanceFactor(d)=max(0.06, 1/(1+(d/45)^1.60)) | Biquad Low-Pass 18000 Hz -> 235 Hz",
    )
    f_head = load_font(FONT_RAJDHANI, 18)
    f_lbl = load_font(FONT_RAJDHANI, 15)
    f_sm = load_font(FONT_MONO, 12)

    draw_panel(draw, (28, 98, 948, 570), "ESCAVACAO PROGRESSIVA (4 ESTAGIOS) & CORTE GEOLOGICO", f_head)
    st_labels = ["0% - IMPACTO", "33% - ESCAVACAO", "66% - TERRACOS", "100% - BACIA -3.2m"]
    for i in range(4):
        tx0 = 44 + i * 222
        draw.rounded_rectangle([(tx0, 148), (tx0 + 210, 386)], radius=8, fill=(40, 58, 36, 255), outline=(51, 65, 85, 255))
        paste_img(img, crater_composite(i), (tx0 + 6, 152, tx0 + 204, 344))
        draw.text((tx0 + 10, 354), st_labels[i], font=f_lbl, fill=(250, 204, 21, 255))
    draw.rounded_rectangle([(44, 398), (932, 554)], radius=8, fill=(18, 27, 40, 255), outline=(51, 65, 85, 255))
    paste_img(img, Image.open(os.path.join(SCRATCH_DIR, "hb_crater", "cutaway.png")).convert("RGBA"), (52, 404, 560, 548))
    draw.text((580, 418), "CORTE GEOLOGICO VERTICAL (-3.2m)", font=f_head, fill=(253, 186, 116, 255))
    draw.text((580, 448), "- Bacia plana r<=2.2 | paredes em terracos 2.2..5.2", font=f_lbl, fill=(226, 232, 240, 255))
    draw.text((580, 474), "- Crista vitrificada +0.48 em 5.2..6.5 (diametro 13 cel.)", font=f_lbl, fill=(226, 232, 240, 255))
    draw.text((580, 500), "- terrainBlocked = 0: tropas entram e saem livremente", font=f_lbl, fill=(74, 222, 128, 255))
    draw.text((580, 526), "- Sem construcoes dentro de r < 5.8 | subida 0.88x", font=f_lbl, fill=(250, 204, 21, 255))

    draw_panel(draw, (28, 588, 948, 1054), "FOGO SUTIL ETERNO NAS FENDAS (t = 10s vs t = 30s - SEM DESAPARECER)", f_head)
    fire_samples = [(1, "FISSURAS t=10.0s (Q-A)"), (5, "FISSURAS t=10.3s (Q-B)"), (8, "ETERNO t=30.0s (Q-C)"), (11, "ETERNO t=30.4s (Q-D)")]
    for idx, (f_id, cap) in enumerate(fire_samples):
        tx0 = 44 + idx * 222
        draw.rounded_rectangle([(tx0, 642), (tx0 + 210, 1034)], radius=8, fill=(40, 58, 36, 255), outline=(51, 65, 85, 255))
        paste_img(img, crater_composite(3, f_id), (tx0 + 8, 700, tx0 + 202, 940))
        draw.text((tx0 + 12, 990), cap, font=f_sm, fill=(249, 115, 22, 255))

    draw_panel(draw, (968, 98, 1892, 570), "TREMOR SISMICO GLOBAL: distanceFactor(d) (512x336)", f_head)
    gx0, gy0, gx1, gy1 = 1050, 165, 1840, 485
    draw.rectangle([(gx0, gy0), (gx1, gy1)], fill=(9, 15, 26, 255), outline=(71, 85, 105, 255))
    for pct in (0, 25, 50, 75, 100):
        yy = gy1 - (pct / 100.0) * (gy1 - gy0)
        draw.line([(gx0, yy), (gx1, yy)], fill=(30, 41, 59, 255), width=1)
        draw.text((gx0 - 46, yy - 8), f"{pct}%", font=f_sm, fill=(148, 163, 184, 255))
    pts = []
    for i in range(101):
        d = i * 2.0
        pts.append((gx0 + (d / 200.0) * (gx1 - gx0), gy1 - tremor_factor(d) * (gy1 - gy0)))
    draw.line(pts, fill=(250, 204, 21, 255), width=4)
    for d_mark, lbl in ((0, "d=0: 100%"), (45, "d=45: 50%"), (140, "d=140: ~13%"), (200, "piso 6%")):
        f_m = tremor_factor(d_mark)
        mx = gx0 + (d_mark / 200.0) * (gx1 - gx0)
        my = gy1 - f_m * (gy1 - gy0)
        draw.ellipse([(mx - 5, my - 5), (mx + 5, my + 5)], fill=(249, 115, 22, 255), outline=(255, 255, 255, 255))
        draw.text((min(gx1 - 100, mx + 8), max(gy0 + 8, my - 22)), lbl, font=f_sm, fill=(248, 250, 252, 255))
    draw.text((gx0, gy1 + 18), "Distancia do centro da camera ao epicentro (0 -> 200 celulas)", font=f_lbl, fill=(148, 163, 184, 255))

    draw_panel(draw, (968, 588, 1892, 1054), "AUDIO DSP POR CLIQUE NO MAPA (MAIS BAIXO, ABAFADO E FUNDO)", f_head)
    dx0, dy0, dx1, dy1 = 1050, 655, 1840, 965
    draw.rectangle([(dx0, dy0), (dx1, dy1)], fill=(9, 15, 26, 255), outline=(71, 85, 105, 255))
    pg, pl, ps = [], [], []
    for i in range(101):
        u = i / 100.0
        gain_lin = math.pow(10.0, (-18.5 * math.pow(u, 1.12)) / 20.0)
        lpf_hz = 18000.0 * math.pow(235.0 / 18000.0, math.pow(u, 0.88))
        px = dx0 + u * (dx1 - dx0)
        pg.append((px, dy1 - gain_lin * (dy1 - dy0)))
        pl.append((px, dy1 - ((lpf_hz - 235.0) / (18000.0 - 235.0)) * (dy1 - dy0)))
        ps.append((px, dy1 - (3.5 * math.pow(u, 1.05) / 4.0) * (dy1 - dy0)))
    draw.line(pl, fill=(56, 189, 248, 255), width=4)
    draw.line(pg, fill=(250, 204, 21, 255), width=4)
    draw.line(ps, fill=(74, 222, 128, 255), width=3)
    draw.text((dx0, dy1 + 14), "Azul: Biquad Low-Pass (18000 Hz -> 235 Hz)", font=f_lbl, fill=(56, 189, 248, 255))
    draw.text((dx0 + 380, dy1 + 14), "Ouro: Volume (0 dB -> -18.5 dB)", font=f_lbl, fill=(250, 204, 21, 255))
    draw.text((dx0, dy1 + 40), "Verde: Low-Shelf 85 Hz (0 -> +3.5 dB) + sub-layer 0.94x | tau=55ms", font=f_lbl, fill=(74, 222, 128, 255))
    out_p = os.path.join(DOC_ASSETS, "v710_helionova_hbomb_deep_crater_fire_tremor_and_dsp_audit.png")
    img.save(out_p, "PNG", optimize=True)
    return out_p


def build_plate_4():
    img, draw = make_plate_canvas(
        "BOMBA DE HIDROGENIO HELIONOVA: 3 ZONAS DE DANO (26.0 CEL.), CRATERA NAVEGAVEL & MIRA NUCLEAR",
        "Zona 1 <=8.5: 2800 | Zona 2 <=17.5: 2800->950 + choque | Zona 3 <=26.0: 950->260 + drenagem de escudo | Residual r<=5.5: 35 dano/20 ticks",
    )
    f_head = load_font(FONT_RAJDHANI, 18)
    f_lbl = load_font(FONT_RAJDHANI, 16)
    f_sm = load_font(FONT_MONO, 13)

    draw_panel(draw, (28, 98, 948, 1054), "MIRA NUCLEAR TELEGUIADA (TERRAIN-HUGGING) & ZONAS CONCENTRICAS", f_head)
    cx, cy = 488, 590
    cell = 15.5  # px per cell (26 cells = 403 px radius)
    tilt = 0.64

    def ell(r, fill=None, outline=None, width=2):
        box = [(cx - r * cell, cy - r * cell * tilt), (cx + r * cell, cy + r * cell * tilt)]
        draw.ellipse(box, fill=fill, outline=outline, width=width)

    ell(26.0, fill=(120, 40, 20, 70), outline=(255, 110, 90, 255), width=3)
    ell(17.5, fill=(200, 90, 20, 80), outline=(251, 146, 60, 255), width=2)
    ell(8.5, fill=(255, 40, 40, 110), outline=(254, 202, 202, 255), width=2)
    ell(6.5, fill=(70, 55, 45, 255), outline=(180, 150, 120, 255), width=3)
    ell(5.8, outline=(250, 204, 21, 255), width=1)
    ell(5.5, fill=(40, 30, 26, 255), outline=(249, 115, 22, 255), width=2)
    ell(2.2, fill=(25, 18, 16, 255), outline=(255, 200, 120, 255), width=1)
    # Central nuclear alert glyph
    draw.polygon([(cx, cy - 22), (cx - 20, cy + 14), (cx + 20, cy + 14)], outline=(254, 240, 138, 255), width=3)
    draw.text((cx - 4, cy - 6), "!", font=f_head, fill=(254, 240, 138, 255))
    labels = [
        (26.0, "R=26.0  Zona 3: 950 -> 260", (255, 130, 110, 255), -0.95),
        (17.5, "R=17.5  Zona 2: 2800 -> 950 + onda de choque", (251, 160, 80, 255), -0.82),
        (8.5, "R=8.5  Zona 1: 2800 (vaporizacao)", (254, 202, 202, 255), -0.78),
    ]
    for r, txt, col, ang in labels:
        draw.text((cx - 150, cy - r * cell * tilt - 22), txt, font=f_lbl, fill=col)
    draw.text((cx - 105, cy + 6.5 * cell * tilt + 8), "Cratera 6.5 | residual 5.5 | sem obra < 5.8", font=f_lbl, fill=(253, 230, 138, 255))
    # Reference test points 4 / 14 / 23 / 30 cells
    for d, col in ((4.0, (255, 255, 255, 255)), (14.0, (255, 255, 255, 255)), (23.0, (255, 255, 255, 255)), (30.0, (148, 163, 184, 255))):
        px = cx + d * cell
        py = cy
        if px < 940:
            draw.ellipse([(px - 5, py - 5), (px + 5, py + 5)], fill=col)
            draw.text((px - 18, py + 8), f"{d:g}c", font=f_sm, fill=col)

    draw_panel(draw, (968, 98, 1892, 560), "PERFIL DE RELEVO DA CRATERA (milli-celulas, Fix32 inteiro)", f_head)
    gx0, gy0, gx1, gy1 = 1060, 170, 1850, 500
    draw.rectangle([(gx0, gy0), (gx1, gy1)], fill=(9, 15, 26, 255), outline=(71, 85, 105, 255))
    zmin, zmax = -3.4, 0.8

    def zy(z):
        return gy1 - ((z - zmin) / (zmax - zmin)) * (gy1 - gy0)

    draw.line([(gx0, zy(0.0)), (gx1, zy(0.0))], fill=(100, 116, 139, 255), width=1)
    pts = []
    for i in range(0, 701):
        r = i / 100.0
        pts.append((gx0 + (r / 7.0) * (gx1 - gx0), zy(relief_cells(r))))
    draw.line(pts, fill=(250, 204, 21, 255), width=4)
    for r, z, lbl in ((0.0, -3.2, "-3200 (centro)"), (2.2, -3.2, "r=2.2 bacia"), (5.2, 0.48, "+480 crista"), (6.5, 0.0, "r=6.5 -> 0")):
        mx = gx0 + (r / 7.0) * (gx1 - gx0)
        draw.ellipse([(mx - 5, zy(z) - 5), (mx + 5, zy(z) + 5)], fill=(249, 115, 22, 255), outline=(255, 255, 255, 255))
        draw.text((mx + 8, zy(z) - 24), lbl, font=f_sm, fill=(248, 250, 252, 255))
    draw.text((gx0, gy1 + 14), "terrainBlocked = 0 em todo r <= 6.5 | zOffsetPx = elevacao * cellSize * 1.45", font=f_lbl, fill=(74, 222, 128, 255))

    draw_panel(draw, (968, 578, 1892, 1054), "DANO vs DISTANCIA (Fix32) & PONTOS DE TESTE 4 / 14 / 23 / 30", f_head)
    hx0, hy0, hx1, hy1 = 1060, 650, 1850, 980
    draw.rectangle([(hx0, hy0), (hx1, hy1)], fill=(9, 15, 26, 255), outline=(71, 85, 105, 255))
    pts = []
    for i in range(0, 321):
        d = i / 10.0
        pts.append((hx0 + (d / 32.0) * (hx1 - hx0), hy1 - (hbomb_damage(d) / 3000.0) * (hy1 - hy0)))
    draw.line(pts, fill=(255, 110, 90, 255), width=4)
    for d in (4.0, 14.0, 23.0, 30.0):
        v = hbomb_damage(d)
        mx = hx0 + (d / 32.0) * (hx1 - hx0)
        my = hy1 - (v / 3000.0) * (hy1 - hy0)
        draw.ellipse([(mx - 6, my - 6), (mx + 6, my + 6)], fill=(250, 204, 21, 255), outline=(255, 255, 255, 255))
        draw.text((mx - 30, my - 28), f"{d:g}c: {v}", font=f_sm, fill=(248, 250, 252, 255))
    draw.text((hx0, hy1 + 14), "Distancia do epicentro (celulas) | 30.0 celulas = ileso (0 dano)", font=f_lbl, fill=(148, 163, 184, 255))
    out_p = os.path.join(DOC_ASSETS, "v710_helionova_hbomb_damage_zones_relief_and_reticle.png")
    img.save(out_p, "PNG", optimize=True)
    return out_p


def pack_grid(frames, cols, rows, fw, fh, out_path):
    sheet = Image.new("RGBA", (cols * fw, rows * fh), (0, 0, 0, 0))
    for i, fr in enumerate(frames):
        if fr.size != (fw, fh):
            fr = fr.resize((fw, fh), Image.Resampling.LANCZOS)
        sheet.paste(fr, ((i % cols) * fw, (i // cols) * fh))
    sheet.save(out_path, "PNG", optimize=True)
    return os.path.getsize(out_path)


def main():
    os.makedirs(OUT_DIR, exist_ok=True)
    os.makedirs(DOC_ASSETS, exist_ok=True)
    with open(os.path.join(SCRATCH_DIR, "rig_audit.json"), "r", encoding="utf-8") as f:
        rig_audit = json.load(f)
    with open(os.path.join(SCRATCH_DIR, "audio_meta.json"), "r", encoding="utf-8") as f:
        audio_meta = json.load(f)

    mush = [down2(os.path.join(SCRATCH_DIR, "hb_seq", f"hb_{i:02d}.png")) for i in range(64)]
    a_out = os.path.join(OUT_DIR, "helionova_hbomb_mushroom_a_v710_sheet.png")
    b_out = os.path.join(OUT_DIR, "helionova_hbomb_mushroom_b_v710_sheet.png")
    bytes_a = pack_grid(mush[:32], 8, 4, 512, 640, a_out)
    bytes_b = pack_grid(mush[32:], 8, 4, 512, 640, b_out)

    crater_frames = []
    for st in range(4):
        crater_frames.append(down2(os.path.join(SCRATCH_DIR, "hb_crater", f"back_{st}.png")))
    for st in range(4):
        crater_frames.append(down2(os.path.join(SCRATCH_DIR, "hb_crater", f"front_{st}.png")))
    for fi in range(12):
        crater_frames.append(down2(os.path.join(SCRATCH_DIR, "hb_fire", f"fire_{fi:02d}.png")))
    c_out = os.path.join(OUT_DIR, "helionova_hbomb_crater_v710_sheet.png")
    bytes_c = pack_grid(crater_frames, 4, 5, 768, 576, c_out)

    manifest = {
        "schema": "7.1.0",
        "blenderVersion": rig_audit["blenderVersion"],
        "videoAudioDiscarded": True,
        "mushroom": {
            "assets": [
                "assets/atlases/v710/helionova_hbomb_mushroom_a_v710_sheet.png",
                "assets/atlases/v710/helionova_hbomb_mushroom_b_v710_sheet.png",
            ],
            "cols": 8,
            "rows": 4,
            "frameWidth": 512,
            "frameHeight": 640,
            "frames": 64,
            "framesPerSheet": 32,
            "frameTimesSec": rig_audit["frameTimesSec"],
            "worldWidthCells": 26.0,
            "worldHeightCells": 32.5,
            "anchorX": 0.5,
            "anchorY": 0.84,
            "bytes": [bytes_a, bytes_b],
        },
        "crater": {
            "asset": "assets/atlases/v710/helionova_hbomb_crater_v710_sheet.png",
            "cols": 4,
            "rows": 5,
            "frameWidth": 768,
            "frameHeight": 576,
            "stages": 4,
            "backRow": 0,
            "frontRow": 1,
            "fireStartRow": 2,
            "fireLoopFrames": 12,
            "worldWidthCells": 15.0,
            "anchorX": 0.5,
            "anchorY": 0.5,
            "outerRadiusCells": 6.5,
            "depthCells": -3.2,
            "bytes": bytes_c,
        },
        "audio": {
            "fullAsset": "assets/audio/sfx/helionova_nuclear_detonation_som.mp3",
            "subAsset": "assets/audio/sfx/helionova_nuclear_detonation_sub_som.mp3",
            "durationSec": audio_meta["durationSec"],
            "measuredShockPeakSec": audio_meta["measuredShockPeakSec"],
            "fullAudioSha256": audio_meta["fullAudioSha256"],
            "subAudioSha256": audio_meta["subAudioSha256"],
        },
        "armatureAudit": {
            "rigName": rig_audit["rigName"],
            "boneCount": rig_audit["boneCount"],
            "bones": rig_audit["bones"],
            "phaseCapApexZ": rig_audit["phaseCapApexZ"],
        },
    }
    with open(os.path.join(OUT_DIR, "helionova_hbomb_v710_manifest.json"), "w", encoding="utf-8", newline="\n") as f:
        json.dump(manifest, f, indent=2)

    p1 = build_plate_1(audio_meta)
    p2 = build_plate_2(rig_audit)
    p3 = build_plate_3()
    p4 = build_plate_4()
    print(f"PACKED A={bytes_a} B={bytes_b} CRATER={bytes_c}")
    print(f"PLATES={p1}, {p2}, {p3}, {p4}")
    return 0


if __name__ == "__main__":
    sys.exit(main())
