"""
TERRAVEIN: SOVEREIGNS OF 3021 (v7.0.0+48)
Pillow Atlas Packer & 3 Technical Audit Plates Generator:
  - Packs:
    1) assets/atlases/v700/helionova_blast_sequence_v700_sheet.png (3072x1536, 8x4 @ 384x384)
    2) assets/atlases/v700/helionova_blast_octants_v700_sheet.png  (2048x1024, 8x4 @ 256x256)
    3) assets/atlases/v700/helionova_deep_crater_and_fire_v700_sheet.png (1536x1536, 4x4 @ 384x384)
    4) assets/atlases/v700/helionova_v700_manifest.json
  - Renders 3 crisp 1920x1080 documentation plates in docs/assets/ using Orbitron & Rajdhani TTFs (ASCII '->'):
    1) docs/assets/v700_helionova_explosion_6phases_multiangle.png
    2) docs/assets/v700_helionova_explosion_3d_skeleton_phases.png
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
OUT_DIR = os.path.join(REPO_ROOT, "assets", "atlases", "v700")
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
        "BLENDER 3.6.23 3D VFX: EXPLOSAO NUCLEAR - ULTIMATE REATOR HELIONOVA VANCE",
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

    out_p = os.path.join(DOC_ASSETS, "v700_helionova_explosion_6phases_multiangle.png")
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

    out_p = os.path.join(DOC_ASSETS, "v700_helionova_explosion_3d_skeleton_phases.png")
    img.save(out_p, "PNG", optimize=True)
    return out_p


def build_plate_3():
    img, draw = make_plate_canvas(
        "CRATERA 3D PROFUNDA (-3.2m), FOGO SUTIL NAS FENDAS, TREMOR & DSP ESPACIAL REAL",
        "Persistencia Eterna na Partida (t > 20s) | Atenuacao Sismica Global por Distancia | Filtro Biquad Passa-Baixas (18000 Hz -> 235 Hz)",
    )
    f_head = load_font(FONT_RAJDHANI, 18)
    f_lbl = load_font(FONT_RAJDHANI, 15)
    f_sm = load_font(FONT_MONO, 12)

    # Left Column: Crater 4 stages + Cutaway + Eternal Fire Loop Compare
    draw_panel(draw, (28, 98, 948, 570), "ESCAVACAO PROGRESSIVA & FOGO SUTIL NAS FENDAS (<800K)", f_head)
    st_labels = ["0% • IMPACTO", "33% • ESCAVACAO", "66% • TERRACOS", "100% + FOGO SUTIL (t>25s)"]
    for i in range(4):
        tx0 = 44 + i * 222
        draw.rounded_rectangle([(tx0, 148), (tx0 + 210, 386)], radius=8, fill=(22, 30, 26, 255), outline=(51, 65, 85, 255))
        paste_fit(img, os.path.join(SCRATCH_DIR, "crater", f"crater_stage_{i}.png"), (tx0 + 6, 152, tx0 + 204, 344))
        if i == 3:
            paste_fit(img, os.path.join(SCRATCH_DIR, "fire", "fire_03.png"), (tx0 + 6, 152, tx0 + 204, 344))
        draw.text((tx0 + 10, 354), st_labels[i], font=f_lbl, fill=(250, 204, 21, 255))

    # Cutaway geological cross section below stages
    draw.rounded_rectangle([(44, 398), (932, 554)], radius=8, fill=(18, 27, 40, 255), outline=(51, 65, 85, 255))
    paste_fit(img, os.path.join(SCRATCH_DIR, "crater", "crater_cutaway.png"), (52, 404, 560, 548))
    draw.text((580, 418), "CORTE GEOLOGICO VERTICAL (-3.2m SIMULADOS)", font=f_head, fill=(253, 186, 116, 255))
    draw.text((580, 448), "- Diametro visual ~4.5 celulas (zona calor 78%)", font=f_lbl, fill=(226, 232, 240, 255))
    draw.text((580, 474), "- 3 degraus internos + borda revirada vitrificada", font=f_lbl, fill=(226, 232, 240, 255))
    draw.text((580, 500), "- Loop continuo 12 quadros em DrawAtlas Zero-GC", font=f_lbl, fill=(226, 232, 240, 255))
    draw.text((580, 526), "- terrainBlocked = 0 (navegavel, dano 1 Hz Fix32)", font=f_lbl, fill=(74, 222, 128, 255))

    # Bottom-Left: Active Fissure Fire Samples (t=10s vs t=30s)
    draw_panel(draw, (28, 588, 948, 1054), "PERSISTENCIA FIXA DO FOGO NAS FENDAS (t = 10s vs t = 30s - SEM DESAPARECER)", f_head)
    fire_samples = [
        (1, "FISSURAS t=10.0s (Q-A)"),
        (4, "FISSURAS t=10.3s (Q-B)"),
        (8, "ETERNO t=30.0s (Q-C)"),
        (11, "ETERNO t=30.4s (Q-D)"),
    ]
    for idx, (f_id, cap) in enumerate(fire_samples):
        tx0 = 44 + idx * 222
        draw.rounded_rectangle([(tx0, 642), (tx0 + 210, 1034)], radius=8, fill=(22, 30, 26, 255), outline=(51, 65, 85, 255))
        paste_fit(img, os.path.join(SCRATCH_DIR, "crater", "crater_stage_3.png"), (tx0 + 8, 668, tx0 + 202, 956))
        paste_fit(img, os.path.join(SCRATCH_DIR, "fire", f"fire_{f_id:02d}.png"), (tx0 + 8, 668, tx0 + 202, 956))
        draw.text((tx0 + 18, 990), cap, font=f_sm, fill=(249, 115, 22, 255))

    # Top-Right: Plotted Seismic Distance Attenuation Curve distanceFactor(d)
    draw_panel(draw, (968, 98, 1892, 570), "ATENUACAO SISMICA EM TODO O MAPA: distanceFactor(d)", f_head)
    gx0, gy0, gx1, gy1 = 1050, 165, 1840, 485
    draw.rectangle([(gx0, gy0), (gx1, gy1)], fill=(9, 15, 26, 255), outline=(71, 85, 105, 255))
    for pct in (0, 25, 50, 75, 100):
        yy = gy1 - (pct / 100.0) * (gy1 - gy0)
        draw.line([(gx0, yy), (gx1, yy)], fill=(30, 41, 59, 255), width=1)
        draw.text((gx0 - 46, yy - 8), f"{pct}%", font=f_sm, fill=(148, 163, 184, 255))
    pts = []
    for i in range(101):
        d = i * 2.0  # 0..200 cells
        factor = max(0.06, 1.0 / (1.0 + math.pow(d / 42.0, 1.65)))
        px = gx0 + (d / 200.0) * (gx1 - gx0)
        py = gy1 - factor * (gy1 - gy0)
        pts.append((px, py))
    draw.line(pts, fill=(250, 204, 21, 255), width=4)
    for d_mark, lbl_mark in ((0, "d=0: 100%"), (55, "d=55: ~39%"), (140, "d=140: ~12%"), (200, "Piso >= 6%")):
        f_m = max(0.06, 1.0 / (1.0 + math.pow(d_mark / 42.0, 1.65)))
        mx = gx0 + (d_mark / 200.0) * (gx1 - gx0)
        my = gy1 - f_m * (gy1 - gy0)
        draw.ellipse([(mx - 5, my - 5), (mx + 5, my + 5)], fill=(249, 115, 22, 255), outline=(255, 255, 255, 255))
        draw.text((min(gx1 - 95, mx + 8), max(gy0 + 8, my - 22)), lbl_mark, font=f_sm, fill=(248, 250, 252, 255))
    draw.text((gx0, gy1 + 18), "Distancia do Centro da Camera ao Epicentro (0 -> 200 celulas em 512x336)", font=f_lbl, fill=(148, 163, 184, 255))

    # Bottom-Right: Plotted Real-Time Spatial DSP Curves (Gain, Low-Pass Cutoff, Low-Shelf)
    draw_panel(draw, (968, 588, 1892, 1054), "AUDIO DSP POR CLIQUE NO MAPA (MAIS BAIXO, MAIS ABAFADO E MAIS FUNDO)", f_head)
    dx0, dy0, dx1, dy1 = 1050, 655, 1840, 965
    draw.rectangle([(dx0, dy0), (dx1, dy1)], fill=(9, 15, 26, 255), outline=(71, 85, 105, 255))
    pts_gain, pts_lpf, pts_shelf = [], [], []
    for i in range(101):
        u = i / 100.0
        gain_lin = math.pow(10.0, (-18.5 * math.pow(u, 1.12)) / 20.0)  # 1.0 -> 0.119
        lpf_hz = 18000.0 * math.pow(235.0 / 18000.0, math.pow(u, 0.88))
        lpf_norm = (lpf_hz - 235.0) / (18000.0 - 235.0)
        shelf_db = 3.5 * math.pow(u, 1.05)
        shelf_norm = shelf_db / 4.0
        px = dx0 + u * (dx1 - dx0)
        pts_gain.append((px, dy1 - gain_lin * (dy1 - dy0)))
        pts_lpf.append((px, dy1 - lpf_norm * (dy1 - dy0)))
        pts_shelf.append((px, dy1 - shelf_norm * (dy1 - dy0)))
    draw.line(pts_lpf, fill=(56, 189, 248, 255), width=4)
    draw.line(pts_gain, fill=(250, 204, 21, 255), width=4)
    draw.line(pts_shelf, fill=(74, 222, 128, 255), width=3)

    draw.text((dx0, dy1 + 14), "Azul: Biquad Low-Pass (18000 Hz -> 235 Hz)", font=f_lbl, fill=(56, 189, 248, 255))
    draw.text((dx0 + 380, dy1 + 14), "Ouro: Volume (0 dB -> -18.5 dB)", font=f_lbl, fill=(250, 204, 21, 255))
    draw.text((dx0, dy1 + 40), "Verde: Reforco Sub-Grave 85 Hz (0 dB -> +3.5 dB) + Sub-Layer 0.94x | Smoothing tau=55ms", font=f_lbl, fill=(74, 222, 128, 255))

    out_p = os.path.join(DOC_ASSETS, "v700_helionova_deep_crater_fire_tremor_and_dsp_audit.png")
    img.save(out_p, "PNG", optimize=True)
    return out_p


def main():
    os.makedirs(OUT_DIR, exist_ok=True)
    os.makedirs(DOC_ASSETS, exist_ok=True)

    with open(os.path.join(SCRATCH_DIR, "rig_audit.json"), "r", encoding="utf-8") as f:
        rig_audit = json.load(f)
    with open(os.path.join(SCRATCH_DIR, "audio_meta.json"), "r", encoding="utf-8") as f:
        audio_meta = json.load(f)

    seq_paths = [os.path.join(SCRATCH_DIR, "seq", f"seq_{i:02d}.png") for i in range(32)]
    oct_paths = [
        os.path.join(SCRATCH_DIR, "octants", f"oct_r{r}_c{c}.png")
        for r in range(4)
        for c in range(8)
    ]
    crater_and_fire_paths = [
        os.path.join(SCRATCH_DIR, "crater", f"crater_stage_{i}.png") for i in range(4)
    ] + [
        os.path.join(SCRATCH_DIR, "fire", f"fire_{i:02d}.png") for i in range(12)
    ]

    seq_out = os.path.join(OUT_DIR, "helionova_blast_sequence_v700_sheet.png")
    oct_out = os.path.join(OUT_DIR, "helionova_blast_octants_v700_sheet.png")
    crf_out = os.path.join(OUT_DIR, "helionova_deep_crater_and_fire_v700_sheet.png")
    man_out = os.path.join(OUT_DIR, "helionova_v700_manifest.json")

    b_seq = pack_grid_sheet(seq_paths, 8, 4, 384, 384, seq_out)
    b_oct = pack_grid_sheet(oct_paths, 8, 4, 256, 256, oct_out)
    b_crf = pack_grid_sheet(crater_and_fire_paths, 4, 4, 384, 384, crf_out)

    manifest = {
        "schema": "7.0.0",
        "blenderVersion": rig_audit["blenderVersion"],
        "videoAudioDiscarded": True,
        "blastSequenceSheet": {
            "asset": "assets/atlases/v700/helionova_blast_sequence_v700_sheet.png",
            "cols": 8,
            "rows": 4,
            "frameWidth": 384,
            "frameHeight": 384,
            "frames": 32,
            "groundAnchorX": 0.50,
            "groundAnchorY": 0.69,
            "bytes": b_seq,
        },
        "blastOctantsSheet": {
            "asset": "assets/atlases/v700/helionova_blast_octants_v700_sheet.png",
            "cols": 8,
            "rows": 4,
            "frameWidth": 256,
            "frameHeight": 256,
            "octantAnglesDeg": rig_audit["octantAnglesDeg"],
            "bandTimesSec": rig_audit["octantBandTimesSec"],
            "groundAnchorX": 0.50,
            "groundAnchorY": 0.69,
            "bytes": b_oct,
        },
        "deepCraterAndFireSheet": {
            "asset": "assets/atlases/v700/helionova_deep_crater_and_fire_v700_sheet.png",
            "cols": 4,
            "rows": 4,
            "frameWidth": 384,
            "frameHeight": 384,
            "craterStages": 4,
            "craterRow": 0,
            "fireLoopFrames": 12,
            "fireStartRow": 1,
            "craterDepthSimulatedMeters": -3.2,
            "centerAnchorX": 0.50,
            "centerAnchorY": 0.54,
            "bytes": b_crf,
        },
        "audio": {
            "fullAsset": "assets/audio/sfx/helionova_nuclear_detonation_som.mp3",
            "subAsset": "assets/audio/sfx/helionova_nuclear_detonation_sub_som.mp3",
            "obeliscoImpactAsset": "assets/audio/sfx/obelisco_helio_sentinela_impact.mp3",
            "durationSec": audio_meta["durationSec"],
            "measuredShockPeakSec": audio_meta["measuredShockPeakSec"],
            "fullAudioSha256": audio_meta["fullAudioSha256"],
            "subAudioSha256": audio_meta["subAudioSha256"],
            "obeliscoImpactSha256": audio_meta["obeliscoImpactSha256"],
            "legacyObeliscoImpactSha256": audio_meta["legacyObeliscoImpactSha256"],
        },
        "armatureAudit": {
            "rigName": rig_audit["rigName"],
            "boneCount": rig_audit["boneCount"],
            "bones": rig_audit["bones"],
            "phaseCapApexZ": rig_audit["phaseCapApexZ"],
        },
    }
    with open(man_out, "w", encoding="utf-8", newline="\n") as f:
        json.dump(manifest, f, indent=2)

    p1 = build_plate_1(audio_meta)
    p2 = build_plate_2(rig_audit)
    p3 = build_plate_3()

    print(f"PACKED_SEQ={seq_out} ({b_seq} B)")
    print(f"PACKED_OCT={oct_out} ({b_oct} B)")
    print(f"PACKED_CRF={crf_out} ({b_crf} B)")
    print(f"PLATES={p1}, {p2}, {p3}")
    return 0


if __name__ == "__main__":
    sys.exit(main())
