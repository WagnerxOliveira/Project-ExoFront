"""
TERRAVEIN: SOVEREIGNS OF 3021 (v6.9.0+47)
Headless Blender 3.6.23 (bpy EEVEE PBR + Vectorized NumPy Atlas Packer) Pipeline:
  1. `aurelio_q_lightning_4variants_sheet.png` (1536x1536, 6x4 @ 256x384 RGBA):
       - Row 0 (SOM 01): Cataclysmic Twin Helix + 8-Arc Cyan Voltaic Cage
       - Row 1 (SOM 02): Hypervoltaic Focused Zig-Zag Lance + Gold Filament
       - Row 2 (SOM 03): Seismic Monolithic Pillar + 4 Descending 3D Torus Rings
       - Row 3 (SOM 04): Quadruple L-System Cascading Bifurcated Lightning (4 Nodes)
  2. `aurelio_q_crater_excavation_8stages_sheet.png` (1024x512, 4x2 @ 256x256 RGBA):
       - 8 isometric progressive excavation stages (0% -> 100%) with radial rim boulders
         and internal magma/photonic fissures cleanly alpha-feathered to ground.
  3. `aurelio_q_ground_scars_4variants_sheet.png` (640x1280, 2x4 @ 320x320 RGBA):
       - Pixel-registered Col 0 (Permanent Carbonized & Vitrified Scars) and
         Col 1 (In-Ground Channeled Lightning & Magma Vein Mask) across all 4 variants.
  Manifest: `assets/atlases/v690/aurelio_special_q_v690_manifest.json`
"""

import json
import math
import os
import random
import shutil
import time

import bpy
import bmesh
import numpy as np
from mathutils import Euler, Vector

REPO_ROOT = r"d:\Exo_game"
OUT_DIR = os.path.join(REPO_ROOT, "assets", "atlases", "v690")
SCRATCH_DIR = (
    r"C:\Users\Wagner Oliveira\.gemini\antigravity\brain"
    r"\c0327cae-294a-44f2-b705-e7cd63c7a1dc\scratch\v690_blender_frames"
)

SHEET_LIGHTNING = os.path.join(OUT_DIR, "aurelio_q_lightning_4variants_sheet.png")
SHEET_CRATER = os.path.join(OUT_DIR, "aurelio_q_crater_excavation_8stages_sheet.png")
SHEET_SCARS = os.path.join(OUT_DIR, "aurelio_q_ground_scars_4variants_sheet.png")
MANIFEST_PATH = os.path.join(OUT_DIR, "aurelio_special_q_v690_manifest.json")

os.makedirs(OUT_DIR, exist_ok=True)
if os.path.isdir(SCRATCH_DIR):
    shutil.rmtree(SCRATCH_DIR, ignore_errors=True)
os.makedirs(SCRATCH_DIR, exist_ok=True)


def clear_scene():
    bpy.ops.wm.read_factory_settings(use_empty=True)


def setup_eevee_render(width, height, samples=16, transparent=True, use_bloom=True, bloom_int=0.22):
    scene = bpy.context.scene
    scene.render.engine = "BLENDER_EEVEE"
    scene.render.resolution_x = width
    scene.render.resolution_y = height
    scene.render.resolution_percentage = 100
    scene.render.film_transparent = transparent
    scene.render.image_settings.file_format = "PNG"
    scene.render.image_settings.color_mode = "RGBA"
    scene.render.image_settings.color_depth = "8"
    scene.render.image_settings.compression = 6

    scene.eevee.taa_render_samples = samples
    scene.eevee.use_gtao = True
    scene.eevee.gtao_distance = 0.70
    scene.eevee.use_bloom = use_bloom
    scene.eevee.bloom_threshold = 1.60
    scene.eevee.bloom_intensity = bloom_int
    scene.eevee.bloom_radius = 2.5
    scene.eevee.bloom_clamp = 6.0

    scene.view_settings.view_transform = "Standard"
    scene.view_settings.look = "None"
    scene.view_settings.exposure = 0.0

    world = bpy.data.worlds.new("V690World")
    scene.world = world
    world.use_nodes = True
    bg = world.node_tree.nodes.get("Background")
    if bg:
        bg.inputs[0].default_value = (0.0, 0.0, 0.0, 1.0)
        bg.inputs[1].default_value = 0.0 if not transparent else 0.25
    return scene


def add_ortho_camera(name, loc, rot_deg, ortho_scale):
    cam_data = bpy.data.cameras.new(name)
    cam_data.type = "ORTHO"
    cam_data.ortho_scale = ortho_scale
    cam_data.clip_start = 0.05
    cam_data.clip_end = 100.0
    cam = bpy.data.objects.new(name, cam_data)
    bpy.context.collection.objects.link(cam)
    cam.location = loc
    cam.rotation_euler = tuple(math.radians(a) for a in rot_deg)
    bpy.context.scene.camera = cam
    return cam


def add_light(name, kind, loc, rot_deg, energy, color, size=2.5):
    ld = bpy.data.lights.new(name=name, type=kind)
    ld.energy = energy
    ld.color = color
    if kind == "AREA":
        ld.size = size
    elif kind == "POINT":
        ld.shadow_soft_size = size
    elif kind == "SUN":
        ld.angle = math.radians(16.0)
    obj = bpy.data.objects.new(name, ld)
    bpy.context.collection.objects.link(obj)
    obj.location = loc
    obj.rotation_euler = tuple(math.radians(a) for a in rot_deg)
    return obj


def make_emissive_mat(name, color_rgb, strength=12.0, alpha=1.0):
    mat = bpy.data.materials.new(name)
    mat.use_nodes = True
    nt = mat.node_tree
    nt.nodes.clear()
    out = nt.nodes.new("ShaderNodeOutputMaterial")
    emis = nt.nodes.new("ShaderNodeEmission")
    emis.inputs["Color"].default_value = (*color_rgb, 1.0)
    emis.inputs["Strength"].default_value = strength
    if alpha >= 0.999:
        nt.links.new(emis.outputs["Emission"], out.inputs["Surface"])
    else:
        mat.blend_method = "BLEND"
        mat.shadow_method = "NONE"
        mix_sh = nt.nodes.new("ShaderNodeMixShader")
        transp = nt.nodes.new("ShaderNodeBsdfTransparent")
        mix_sh.inputs["Fac"].default_value = alpha
        nt.links.new(transp.outputs["BSDF"], mix_sh.inputs[1])
        nt.links.new(emis.outputs["Emission"], mix_sh.inputs[2])
        nt.links.new(mix_sh.outputs["Shader"], out.inputs["Surface"])
    return mat


def make_plasma_sheath_mat(name, inner_rgb, outer_rgb, strength=10.0, alpha_scale=0.68):
    mat = bpy.data.materials.new(name)
    mat.use_nodes = True
    mat.blend_method = "BLEND"
    mat.shadow_method = "NONE"
    nt = mat.node_tree
    nt.nodes.clear()
    out = nt.nodes.new("ShaderNodeOutputMaterial")
    mix_sh = nt.nodes.new("ShaderNodeMixShader")
    transp = nt.nodes.new("ShaderNodeBsdfTransparent")
    emis = nt.nodes.new("ShaderNodeEmission")
    lw = nt.nodes.new("ShaderNodeLayerWeight")
    lw.inputs["Blend"].default_value = 0.45

    inv = nt.nodes.new("ShaderNodeMath")
    inv.operation = "SUBTRACT"
    inv.inputs[0].default_value = 1.0
    nt.links.new(lw.outputs["Facing"], inv.inputs[1])

    mul = nt.nodes.new("ShaderNodeMath")
    mul.operation = "MULTIPLY"
    mul.inputs[1].default_value = alpha_scale
    nt.links.new(inv.outputs["Value"], mul.inputs[0])

    cmix = nt.nodes.new("ShaderNodeMix")
    cmix.data_type = "RGBA"
    cmix.inputs[6].default_value = (*outer_rgb, 1.0)
    cmix.inputs[7].default_value = (*inner_rgb, 1.0)
    nt.links.new(inv.outputs["Value"], cmix.inputs[0])

    nt.links.new(cmix.outputs[2], emis.inputs["Color"])
    emis.inputs["Strength"].default_value = strength
    nt.links.new(mul.outputs["Value"], mix_sh.inputs["Fac"])
    nt.links.new(transp.outputs["BSDF"], mix_sh.inputs[1])
    nt.links.new(emis.outputs["Emission"], mix_sh.inputs[2])
    nt.links.new(mix_sh.outputs["Shader"], out.inputs["Surface"])
    return mat


def make_curve_tube(
    name,
    pts_with_radii,
    mat,
    bevel_res=4,
    poly=False,
    use_cap=True,
):
    curve = bpy.data.curves.new(name, type="CURVE")
    curve.dimensions = "3D"
    curve.resolution_u = 2 if poly else 8
    curve.bevel_depth = 1.0
    curve.bevel_resolution = bevel_res
    curve.use_fill_caps = use_cap
    spline = curve.splines.new("POLY" if poly else "NURBS")
    spline.points.add(len(pts_with_radii) - 1)
    for i, (x, y, z, r) in enumerate(pts_with_radii):
        spline.points[i].co = (x, y, z, 1.0)
        spline.points[i].radius = r
    if not poly:
        spline.use_endpoint_u = True
    obj = bpy.data.objects.new(name, curve)
    bpy.context.collection.objects.link(obj)
    obj.data.materials.append(mat)
    return obj


def add_star_flare(center, radius, rays, mat, rng, flatten_z=0.55):
    for k in range(rays):
        ang = (k / rays) * math.pi * 2.0 + rng.uniform(-0.18, 0.18)
        elev = rng.uniform(0.08, 0.65)
        r_len = radius * rng.uniform(0.55, 1.25)
        pts = [
            (center[0], center[1], center[2], radius * 0.095),
            (
                center[0] + math.cos(ang) * r_len * 0.45,
                center[1] + math.sin(ang) * r_len * 0.45 * flatten_z,
                center[2] + elev * r_len * 0.35,
                radius * 0.045,
            ),
            (
                center[0] + math.cos(ang) * r_len,
                center[1] + math.sin(ang) * r_len * flatten_z,
                center[2] + elev * r_len * 0.72,
                0.004,
            ),
        ]
        make_curve_tube(f"Flare_{k}_{rng.randint(0,9999)}", pts, mat, poly=True)


def load_png_rgba(path):
    img = bpy.data.images.load(path, check_existing=False)
    img.colorspace_settings.name = "Non-Color"
    w, h = img.size[0], img.size[1]
    # Blender stores pixels bottom-to-top in float32 RGBA
    arr = np.array(img.pixels[:], dtype=np.float32).reshape((h, w, 4))
    arr = np.flipud(arr).copy()
    bpy.data.images.remove(img)
    return arr


def save_rgba_sheet(path, arr_rgba_top_to_bottom):
    h, w, _ = arr_rgba_top_to_bottom.shape
    raw_path = os.path.join(SCRATCH_DIR, os.path.basename(path) + ".raw")
    u8 = np.clip(np.round(arr_rgba_top_to_bottom * 255.0), 0, 255).astype(np.uint8)
    with open(raw_path, "wb") as fh:
        fh.write(u8.tobytes())
    meta_path = raw_path + ".meta"
    with open(meta_path, "w", encoding="utf-8") as fh:
        fh.write(f"{w},{h},{path}")


def convert_black_bg_to_luminous_rgba(
    arr,
    edge_pad_px=10,
    top_fade_px=24,
    black_floor=0.036,
    gamma_pow=1.08,
):
    rgb_raw = np.clip(arr[:, :, :3], 0.0, 1.0)
    rgb_clean = np.clip((rgb_raw - black_floor) / (1.0 - black_floor), 0.0, 1.0)
    peak = np.max(rgb_clean, axis=2)
    alpha = np.where(peak > 0.008, np.power(peak, gamma_pow), 0.0)
    alpha = np.clip(alpha, 0.0, 1.0)

    safe_a = np.maximum(alpha, 1e-4)[:, :, None]
    out_rgb = np.where(alpha[:, :, None] > 0.008, np.clip(rgb_clean / safe_a, 0.0, 1.0), 0.0)

    # Smooth feather near top/sides/bottom margins to eliminate any frame edge clipping.
    h, w, _ = arr.shape
    yy, xx = np.mgrid[0:h, 0:w].astype(np.float32)
    mx = np.minimum(xx, (w - 1.0) - xx) / max(1.0, float(edge_pad_px))
    my_top = yy / max(1.0, float(top_fade_px))
    my_bot = ((h - 1.0) - yy) / max(1.0, float(edge_pad_px))
    edge_mask = np.clip(np.minimum(mx, np.minimum(my_top, my_bot)), 0.0, 1.0)
    alpha *= edge_mask

    res = np.zeros((h, w, 4), dtype=np.float32)
    res[:, :, :3] = out_rgb
    res[:, :, 3] = alpha
    return res


def jitter_points(rng, p0, p1, segments, amp_x, amp_y=0.14):
    pts = []
    for k in range(segments + 1):
        t = k / float(segments)
        env = math.sin(t * math.pi)
        jx = rng.uniform(-amp_x, amp_x) * env if 0 < k < segments else 0.0
        jy = rng.uniform(-amp_y, amp_y) * env if 0 < k < segments else 0.0
        pts.append((
            p0[0] + (p1[0] - p0[0]) * t + jx,
            p0[1] + (p1[1] - p0[1]) * t + jy,
            p0[2] + (p1[2] - p0[2]) * t,
        ))
    return pts


# ==============================================================================
# 1. RENDER 4 BLENDER 3D LIGHTNING VARIANTS (6x4 @ 256x384 -> 1536x1536)
# ==============================================================================
def build_and_render_lightning_variants():
    fw, fh = 256, 384
    sheet = np.zeros((fh * 4, fw * 6, 4), dtype=np.float32)

    for variant in range(4):
        for frame_idx in range(6):
            clear_scene()
            setup_eevee_render(fw, fh, samples=16, transparent=False, use_bloom=True, bloom_int=0.048)
            # Orthographic isometric-tactical view: origin (0,0,0) maps accurately to (u=0.50, v=0.88)
            add_ortho_camera(
                "LightningCam",
                loc=(0.0, -14.0, 6.20),
                rot_deg=(78.0, 0.0, 0.0),
                ortho_scale=8.4,
            )

            m_core = make_emissive_mat("CoreWhite", (0.98, 0.99, 1.0), strength=3.6)
            m_gold_core = make_emissive_mat("GoldCore", (1.0, 0.78, 0.22), strength=2.6)
            m_gold_glow = make_plasma_sheath_mat("GoldGlow", (1.0, 0.80, 0.28), (1.0, 0.48, 0.08), strength=2.1, alpha_scale=0.58)
            m_cyan_arc = make_emissive_mat("CyanArc", (0.04, 0.88, 1.0), strength=2.9)
            m_cyan_soft = make_plasma_sheath_mat("CyanGlow", (0.45, 0.94, 1.0), (0.0, 0.68, 1.0), strength=2.0, alpha_scale=0.54)
            m_amber = make_plasma_sheath_mat("AmberMonolith", (1.0, 0.74, 0.22), (0.95, 0.38, 0.04), strength=1.9, alpha_scale=0.52)

            rng = random.Random(69000 + variant * 100 + frame_idx * 17)
            phase = frame_idx / 6.0 * math.pi * 2.0

            if variant == 0:
                # SOM 01 — Pilar Helicoidal Duplo + Gaiola Voltaica (8 arcos cianos)
                z_top = 6.9
                for h_idx in range(2):
                    pts_c = []
                    pts_s = []
                    steps = 44
                    for s in range(steps + 1):
                        u = s / float(steps)
                        z = u * z_top
                        ang = u * math.pi * 6.5 + phase + h_idx * math.pi
                        hr = (0.44 + 0.14 * math.sin(u * math.pi)) * (0.65 + 0.35 * math.sin(u * math.pi * 0.85 + 0.2))
                        jit = rng.uniform(-0.04, 0.04) * math.sin(u * math.pi)
                        x = math.cos(ang) * hr + jit
                        y = math.sin(ang) * hr * 0.55
                        r_c = 0.048 + 0.018 * math.sin(u * math.pi)
                        r_s = 0.105 + 0.025 * math.sin(u * math.pi)
                        pts_c.append((x, y, z, r_c))
                        pts_s.append((x, y, z, r_s))
                    make_curve_tube(f"HelixCore_{h_idx}", pts_c, m_core)
                    make_curve_tube(f"HelixGold_{h_idx}", pts_s, m_gold_glow)

                # Central thinner bright beam spine with negative space around it
                make_curve_tube(
                    "HelixSpine",
                    [(0.0, 0.0, 0.0, 0.065), (0.04, 0.0, 3.4, 0.055), (-0.03, 0.0, z_top, 0.060)],
                    m_gold_core,
                )

                # 8 outer cyan jagged cage arcs clearly outside the twin helix
                for arc in range(8):
                    a0 = (arc / 8.0) * math.pi * 2.0 + phase * 0.7
                    pts_a = []
                    for s in range(18):
                        u = s / 17.0
                        z = u * (z_top * 0.96)
                        ang = a0 + u * 2.6 + rng.uniform(-0.35, 0.35)
                        rad = (0.72 + 0.44 * math.sin(u * math.pi)) + rng.uniform(-0.16, 0.16)
                        pts_a.append((math.cos(ang) * rad, math.sin(ang) * rad * 0.5, z, rng.uniform(0.016, 0.032)))
                    make_curve_tube(f"CyanCage_{arc}", pts_a, m_cyan_arc, poly=True)

                # Impact ground starburst + rising golden plasma shards
                bpy.ops.mesh.primitive_uv_sphere_add(segments=20, ring_count=12, radius=0.28, location=(0, 0, 0.08))
                bpy.context.active_object.scale = (1.25, 1.0, 0.55)
                bpy.context.active_object.data.materials.append(m_core)
                add_star_flare((0, 0, 0.06), 1.35, 12, m_gold_core, rng)
                add_star_flare((0, 0, 0.06), 1.15, 10, m_cyan_arc, rng)

            elif variant == 1:
                # SOM 02 — Lanca Hipervoltaica Focada em Zig-Zag Angular Cortante
                spine_nodes = [
                    (-1.22 + rng.uniform(-0.12, 0.12), 0.0, 6.95),
                    (-0.48 + rng.uniform(-0.14, 0.14), 0.0, 5.55),
                    (-0.96 + rng.uniform(-0.14, 0.14), 0.0, 4.35),
                    (-0.12 + rng.uniform(-0.14, 0.14), 0.0, 3.15),
                    (-0.70 + rng.uniform(-0.12, 0.12), 0.0, 2.05),
                    (0.18 + rng.uniform(-0.10, 0.10), 0.0, 1.15),
                    (-0.16 + rng.uniform(-0.08, 0.08), 0.0, 0.45),
                    (0.0, 0.0, 0.02),
                ]
                core_pts = []
                sheath_pts = []
                for idx, (nx, ny, nz) in enumerate(spine_nodes):
                    t = idx / float(len(spine_nodes) - 1)
                    r_core = 0.062 * (1.0 - 0.65 * t) + 0.018
                    core_pts.append((nx, ny, nz, r_core))
                    sheath_pts.append((nx, ny, nz, r_core * 1.90))
                make_curve_tube("LanceCore", core_pts, m_core, poly=True)
                make_curve_tube("LanceSheath", sheath_pts, m_cyan_soft, poly=True)

                # Thin spiraling solar gold filament hugging the zig-zag lance
                gold_pts = []
                for idx in range(28):
                    u = idx / 27.0
                    f_idx = min(len(spine_nodes) - 2, int(u * (len(spine_nodes) - 1)))
                    lt = u * (len(spine_nodes) - 1) - f_idx
                    a_n, b_n = spine_nodes[f_idx], spine_nodes[f_idx + 1]
                    bx = a_n[0] + (b_n[0] - a_n[0]) * lt
                    bz = a_n[2] + (b_n[2] - a_n[2]) * lt
                    ang = u * math.pi * 8.0 + phase * 1.4
                    gold_pts.append((bx + math.cos(ang) * 0.24, math.sin(ang) * 0.14, bz, 0.018))
                make_curve_tube("LanceGoldRibbon", gold_pts, m_gold_core)

                # Sharp secondary side lightning whips
                for side in range(3):
                    mid_i = 2 + side * 2
                    start_p = spine_nodes[mid_i]
                    ang_s = -0.8 if side % 2 == 0 else 0.8
                    end_p = (start_p[0] + ang_s * rng.uniform(0.75, 1.15), 0.0, max(0.25, start_p[2] - 1.1))
                    jpts = [(p[0], p[1], p[2], 0.018 * (1.0 - idx / 6.0) + 0.006) for idx, p in enumerate(jitter_points(rng, start_p, end_p, 6, 0.14))]
                    make_curve_tube(f"LanceFork_{side}", jpts, m_cyan_arc, poly=True)

                bpy.ops.mesh.primitive_uv_sphere_add(segments=18, ring_count=12, radius=0.22, location=(0, 0, 0.06))
                bpy.context.active_object.data.materials.append(m_core)
                add_star_flare((0, 0, 0.06), 1.45, 14, m_gold_core, rng)
                add_star_flare((0, 0, 0.06), 1.15, 10, m_cyan_arc, rng)

            elif variant == 2:
                # SOM 03 — Pilar Monolitico Sismico + 4 Aneis Toroidais Descendentes
                z_top = 6.95
                bpy.ops.mesh.primitive_cylinder_add(vertices=12, radius=0.14, depth=z_top, location=(0, 0, z_top * 0.5))
                bpy.context.active_object.data.materials.append(m_core)
                bpy.ops.mesh.primitive_cylinder_add(vertices=8, radius=0.34, depth=z_top, location=(0, 0, z_top * 0.5))
                bpy.context.active_object.data.materials.append(m_amber)

                for c_idx in range(5):
                    pts_c = []
                    for s in range(20):
                        u = s / 19.0
                        ang = (c_idx / 5.0) * math.pi * 2.0 + u * 3.8 + phase
                        rad = 0.42 + rng.uniform(-0.06, 0.14)
                        pts_c.append((math.cos(ang) * rad, math.sin(ang) * rad * 0.55, u * z_top, 0.020))
                    make_curve_tube(f"MonolithArc_{c_idx}", pts_c, m_gold_core if c_idx % 2 == 0 else m_cyan_arc, poly=True)

                u_anim = frame_idx / 6.0
                for ring_i in range(4):
                    z_frac = ((ring_i / 4.0) - u_anim * 0.32) % 1.0
                    z_pos = 0.16 + z_frac * 5.2
                    spread = 0.85 + (1.0 - min(1.0, z_pos / 2.2)) * 0.92
                    minor = 0.036 + (1.0 - z_frac) * 0.016
                    bpy.ops.mesh.primitive_torus_add(
                        major_radius=spread,
                        minor_radius=minor,
                        major_segments=36,
                        minor_segments=10,
                        location=(0, 0, z_pos),
                        rotation=(math.radians(8.0 * math.sin(ring_i + phase)), math.radians(6.0 * math.cos(ring_i)), 0),
                    )
                    t_obj = bpy.context.active_object
                    t_obj.scale = (1.0, 0.65, 0.60)
                    t_obj.data.materials.append(m_gold_core if ring_i % 2 == 0 else m_cyan_arc)

                bpy.ops.mesh.primitive_uv_sphere_add(segments=20, ring_count=12, radius=0.32, location=(0, 0, 0.09))
                bpy.context.active_object.scale = (1.35, 1.0, 0.50)
                bpy.context.active_object.data.materials.append(m_core)
                add_star_flare((0, 0, 0.08), 1.40, 10, m_gold_core, rng)

            else:
                # SOM 04 — Tempestade Multi-Pulso Bifurcada L-System (4 Nos de Impacto)
                lit_limit = 4 if frame_idx >= 3 else (frame_idx + 1)
                split_pt = (0.04 * math.sin(phase), 0.0, 3.45)

                trunk_raw = jitter_points(rng, (-0.12, 0.0, 6.95), split_pt, 10, 0.16)
                trunk_core = [(p[0], p[1], p[2], 0.075 - idx * 0.002) for idx, p in enumerate(trunk_raw)]
                trunk_gold = [(p[0], p[1], p[2], 0.145 - idx * 0.004) for idx, p in enumerate(trunk_raw)]
                make_curve_tube("MultiTrunkCore", trunk_core, m_core, poly=True)
                make_curve_tube("MultiTrunkGold", trunk_gold, m_gold_glow, poly=True)

                ground_nodes = [
                    (-1.26, 0.10, 0.08),
                    (-0.40, -0.22, -0.14),
                    (0.42, 0.20, 0.06),
                    (1.24, -0.08, -0.05),
                ]
                for b_idx, tgt in enumerate(ground_nodes):
                    is_lit = b_idx < lit_limit
                    is_latest = (b_idx == lit_limit - 1) or (frame_idx >= 4)
                    b_mat = m_core if is_latest else (m_gold_core if is_lit else m_cyan_soft)
                    b_r0 = 0.052 if is_latest else (0.036 if is_lit else 0.014)
                    b_pts_raw = jitter_points(rng, split_pt, tgt, 10, 0.22)
                    b_pts = [(p[0], p[1], p[2], b_r0 * (1.0 - 0.55 * (idx / 10.0)) + 0.012) for idx, p in enumerate(b_pts_raw)]
                    make_curve_tube(f"BranchMain_{b_idx}", b_pts, b_mat, poly=True)

                    if is_lit:
                        mid_p = b_pts_raw[4]
                        fork_end = (
                            tgt[0] + (-0.34 if b_idx < 2 else 0.34),
                            0.0,
                            tgt[2] + rng.uniform(0.18, 0.55),
                        )
                        f_raw = jitter_points(rng, mid_p, fork_end, 6, 0.14)
                        make_curve_tube(
                            f"BranchFork_{b_idx}",
                            [(p[0], p[1], p[2], 0.018 * (1.0 - idx / 6.0) + 0.005) for idx, p in enumerate(f_raw)],
                            m_cyan_arc,
                            poly=True,
                        )
                        bpy.ops.mesh.primitive_uv_sphere_add(
                            segments=14,
                            ring_count=10,
                            radius=0.14 if is_latest else 0.09,
                            location=(tgt[0], tgt[1], tgt[2] + 0.04),
                        )
                        bpy.context.active_object.data.materials.append(m_core if is_latest else m_gold_core)
                        add_star_flare((tgt[0], tgt[1], tgt[2] + 0.04), 0.62 if is_latest else 0.38, 7, m_cyan_arc, rng)

            tmp_fp = os.path.join(SCRATCH_DIR, f"lightning_v{variant}_f{frame_idx}.png")
            bpy.context.scene.render.filepath = tmp_fp
            bpy.ops.render.render(write_still=True)

            arr = load_png_rgba(tmp_fp)
            lum_rgba = convert_black_bg_to_luminous_rgba(arr, edge_pad_px=8, top_fade_px=26)
            y0 = variant * fh
            x0 = frame_idx * fw
            sheet[y0 : y0 + fh, x0 : x0 + fw, :] = lum_rgba

    save_rgba_sheet(SHEET_LIGHTNING, sheet)
    print(f"[v690-blender] Queued lightning sheet: {SHEET_LIGHTNING}")


# ==============================================================================
# 2. RENDER 8-STAGE PROGRESSIVE ISOMETRIC CRATER SHEET (4x2 @ 256x256 -> 1024x512)
# ==============================================================================
def _hash2(x, y, seed):
    n = math.sin(x * 127.1 + y * 311.7 + seed * 74.7) * 43758.5453123
    return n - math.floor(n)


def _noise2(x, y, seed):
    ix, iy = math.floor(x), math.floor(y)
    fx, fy = x - ix, y - iy
    ux, uy = fx * fx * (3.0 - 2.0 * fx), fy * fy * (3.0 - 2.0 * fy)
    a = _hash2(ix, iy, seed)
    b = _hash2(ix + 1, iy, seed)
    c = _hash2(ix, iy + 1, seed)
    d = _hash2(ix + 1, iy + 1, seed)
    return a + (b - a) * ux + (c - a) * uy + (a - b - c + d) * ux * uy


def _fbm2(x, y, seed, octaves=3):
    v = 0.0
    amp = 0.5
    freq = 1.0
    for _ in range(octaves):
        v += amp * _noise2(x * freq, y * freq, seed)
        freq *= 2.05
        amp *= 0.5
    return v


def make_crater_terrain_shader(name, prog):
    mat = bpy.data.materials.new(name)
    mat.use_nodes = True
    mat.blend_method = "BLEND"
    mat.shadow_method = "CLIP"
    nt = mat.node_tree
    nt.nodes.clear()

    out = nt.nodes.new("ShaderNodeOutputMaterial")
    mix_out = nt.nodes.new("ShaderNodeMixShader")
    transp = nt.nodes.new("ShaderNodeBsdfTransparent")
    mix_em = nt.nodes.new("ShaderNodeMixShader")
    bsdf = nt.nodes.new("ShaderNodeBsdfPrincipled")
    bsdf.inputs["Roughness"].default_value = 0.86
    bsdf.inputs["Metallic"].default_value = 0.05

    tex = nt.nodes.new("ShaderNodeTexCoord")
    sep = nt.nodes.new("ShaderNodeSeparateXYZ")
    nt.links.new(tex.outputs["Object"], sep.inputs["Vector"])

    # Radius from Object space (crater extends ~ r <= 1.75)
    rx2 = nt.nodes.new("ShaderNodeMath")
    rx2.operation = "MULTIPLY"
    nt.links.new(sep.outputs["X"], rx2.inputs[0])
    nt.links.new(sep.outputs["X"], rx2.inputs[1])

    ry2 = nt.nodes.new("ShaderNodeMath")
    ry2.operation = "MULTIPLY"
    nt.links.new(sep.outputs["Y"], ry2.inputs[0])
    nt.links.new(sep.outputs["Y"], ry2.inputs[1])

    rsum = nt.nodes.new("ShaderNodeMath")
    rsum.operation = "ADD"
    nt.links.new(rx2.outputs["Value"], rsum.inputs[0])
    nt.links.new(ry2.outputs["Value"], rsum.inputs[1])

    rad = nt.nodes.new("ShaderNodeMath")
    rad.operation = "SQRT"
    nt.links.new(rsum.outputs["Value"], rad.inputs[0])

    # Soft radial cutout near outer skirt
    crater_outer = 0.85 + 0.90 * prog
    norm_r = nt.nodes.new("ShaderNodeMath")
    norm_r.operation = "DIVIDE"
    norm_r.inputs[1].default_value = crater_outer
    nt.links.new(rad.outputs["Value"], norm_r.inputs[0])

    alpha_ramp = nt.nodes.new("ShaderNodeValToRGB")
    alpha_ramp.color_ramp.elements[0].position = 0.68
    alpha_ramp.color_ramp.elements[0].color = (1.0, 1.0, 1.0, 1.0)
    alpha_ramp.color_ramp.elements[1].position = 0.98
    alpha_ramp.color_ramp.elements[1].color = (0.0, 0.0, 0.0, 1.0)
    nt.links.new(norm_r.outputs["Value"], alpha_ramp.inputs["Fac"])

    # Color variation by depth Z + rock noise
    noise = nt.nodes.new("ShaderNodeTexNoise")
    noise.inputs["Scale"].default_value = 6.5
    noise.inputs["Detail"].default_value = 4.0
    nt.links.new(tex.outputs["Object"], noise.inputs["Vector"])

    rock_mix = nt.nodes.new("ShaderNodeMix")
    rock_mix.data_type = "RGBA"
    rock_mix.inputs[6].default_value = (0.045, 0.032, 0.024, 1.0)  # deeply charred basalt
    rock_mix.inputs[7].default_value = (0.24, 0.19, 0.14, 1.0)  # fractured rim stone
    nt.links.new(noise.outputs["Fac"], rock_mix.inputs[0])
    nt.links.new(rock_mix.outputs[2], bsdf.inputs["Base Color"])

    # Glowing magma cracks in pit center & Voronoi fissures
    vor = nt.nodes.new("ShaderNodeTexVoronoi")
    vor.feature = "DISTANCE_TO_EDGE"
    vor.inputs["Scale"].default_value = 5.2
    nt.links.new(tex.outputs["Object"], vor.inputs["Vector"])

    crack_ramp = nt.nodes.new("ShaderNodeValToRGB")
    crack_ramp.color_ramp.elements[0].position = 0.0
    crack_ramp.color_ramp.elements[0].color = (1.0, 1.0, 1.0, 1.0)
    crack_ramp.color_ramp.elements[1].position = 0.14 if prog > 0.25 else 0.10
    crack_ramp.color_ramp.elements[1].color = (0.0, 0.0, 0.0, 1.0)
    nt.links.new(vor.outputs["Distance"], crack_ramp.inputs["Fac"])

    # Gate cracks strictly inside crater bowl
    inner_mask = nt.nodes.new("ShaderNodeValToRGB")
    inner_mask.color_ramp.elements[0].position = 0.0
    inner_mask.color_ramp.elements[0].color = (1.0, 1.0, 1.0, 1.0)
    inner_mask.color_ramp.elements[1].position = 0.52
    inner_mask.color_ramp.elements[1].color = (0.0, 0.0, 0.0, 1.0)
    nt.links.new(norm_r.outputs["Value"], inner_mask.inputs["Fac"])

    glow_fac = nt.nodes.new("ShaderNodeMath")
    glow_fac.operation = "MULTIPLY"
    nt.links.new(crack_ramp.outputs["Color"], glow_fac.inputs[0])
    nt.links.new(inner_mask.outputs["Color"], glow_fac.inputs[1])

    emis = nt.nodes.new("ShaderNodeEmission")
    emis.inputs["Color"].default_value = (1.0, 0.48, 0.08, 1.0) if prog > 0.35 else (1.0, 0.85, 0.30, 1.0)
    emis.inputs["Strength"].default_value = 4.2 - 1.4 * prog

    nt.links.new(glow_fac.outputs["Value"], mix_em.inputs["Fac"])
    nt.links.new(bsdf.outputs["BSDF"], mix_em.inputs[1])
    nt.links.new(emis.outputs["Emission"], mix_em.inputs[2])

    nt.links.new(alpha_ramp.outputs["Color"], mix_out.inputs["Fac"])
    nt.links.new(transp.outputs["BSDF"], mix_out.inputs[1])
    nt.links.new(mix_em.outputs["Shader"], mix_out.inputs[2])
    nt.links.new(mix_out.outputs["Shader"], out.inputs["Surface"])
    return mat


def build_and_render_crater_stages():
    fw, fh = 256, 256
    sheet = np.zeros((fh * 2, fw * 4, 4), dtype=np.float32)
    stages = [0.05, 0.14, 0.28, 0.44, 0.60, 0.76, 0.90, 1.00]

    for s_idx, p in enumerate(stages):
        clear_scene()
        setup_eevee_render(fw, fh, samples=16, transparent=True, use_bloom=True, bloom_int=0.075)
        # Isometric camera angle matching map projection (compressed ~0.62 Y/X)
        add_ortho_camera(
            "CraterCam",
            loc=(0.0, -7.8, 6.2),
            rot_deg=(51.5, 0.0, 0.0),
            ortho_scale=3.85,
        )
        add_light("KeySun", "SUN", (-4.0, -3.0, 6.0), (42.0, -25.0, 12.0), 3.6, (1.0, 0.96, 0.88))
        add_light("RimLight", "AREA", (3.5, 3.0, 2.5), (65.0, 0.0, 145.0), 85.0, (0.45, 0.86, 1.0), size=3.5)
        add_light("MagmaLight", "POINT", (0.0, 0.0, 0.35), (0, 0, 0), 35.0 + 40.0 * (1.0 - p * 0.4), (1.0, 0.56, 0.15), size=0.6)

        m_terrain = make_crater_terrain_shader(f"CraterTerr_{s_idx}", p)
        m_rock = bpy.data.materials.new(f"CraterRock_{s_idx}")
        m_rock.use_nodes = True
        bsdf_r = m_rock.node_tree.nodes.get("Principled BSDF")
        bsdf_r.inputs["Base Color"].default_value = (0.18, 0.14, 0.11, 1.0)
        bsdf_r.inputs["Roughness"].default_value = 0.85

        m_core_magma = make_emissive_mat("CraterCenterGlow", (1.0, 0.72, 0.22) if p < 0.30 else (1.0, 0.40, 0.06), strength=3.4 - 1.5 * p)

        # Polar radial crater disc mesh with real 3D depression and raised lip
        n_ang, n_rad = 64, 24
        max_r = 0.85 + 0.90 * p
        pit_r = max_r * 0.46
        lip_r = max_r * 0.64
        depth = 0.92 * p
        lip_h = 0.30 * p

        mesh = bpy.data.meshes.new(f"CraterMesh_{s_idx}")
        bm = bmesh.new()
        center_v = bm.verts.new((0.0, 0.0, -depth * (0.85 + 0.15 * _fbm2(0.0, 0.0, 12))))
        rings = []
        for ir in range(1, n_rad + 1):
            t_r = ir / float(n_rad)
            ring_verts = []
            for ia in range(n_ang):
                ang = (ia / float(n_ang)) * math.pi * 2.0
                # Organic irregular jagged rock rim modulation
                ang_mod = 1.0 + 0.12 * (_fbm2(math.cos(ang) * 2.4, math.sin(ang) * 2.4, 71) - 0.5)
                r = t_r * max_r * ang_mod
                x = math.cos(ang) * r
                y = math.sin(ang) * r
                r_eff = r / max(0.01, ang_mod)
                if r_eff < pit_r:
                    u = r_eff / max(0.01, pit_r)
                    # Concave basin profile
                    z = -depth * (1.0 - u * u * 0.85) + 0.08 * p * math.sin(u * math.pi * 2.0)
                elif r_eff < lip_r:
                    u = (r_eff - pit_r) / max(0.01, lip_r - pit_r)
                    z = -depth * 0.15 * (1.0 - u) + lip_h * math.sin(u * math.pi * 0.5)
                else:
                    u = min(1.0, (r_eff - lip_r) / max(0.01, max_r - lip_r))
                    z = lip_h * (1.0 - u) * (1.0 - u)
                z += (_fbm2(x * 3.1, y * 3.1, 33) - 0.5) * 0.12 * p * (1.0 - t_r * 0.6)
                ring_verts.append(bm.verts.new((x, y, z)))
            rings.append(ring_verts)

        for ia in range(n_ang):
            ia_next = (ia + 1) % n_ang
            bm.faces.new((center_v, rings[0][ia], rings[0][ia_next]))
        for ir in range(len(rings) - 1):
            r0, r1 = rings[ir], rings[ir + 1]
            for ia in range(n_ang):
                ia_next = (ia + 1) % n_ang
                bm.faces.new((r0[ia], r1[ia], r1[ia_next], r0[ia_next]))
        bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
        bm.to_mesh(mesh)
        bm.free()

        cr_obj = bpy.data.objects.new(f"CraterBowl_{s_idx}", mesh)
        bpy.context.collection.objects.link(cr_obj)
        cr_obj.data.materials.append(m_terrain)

        # Glowing photonic fracture puddle in pit center (intense during early strike, settles to smolder)
        bpy.ops.mesh.primitive_circle_add(vertices=28, radius=max(0.14, pit_r * (0.95 - 0.18 * p)), fill_type="NGON", location=(0, 0, -depth * 0.72 + 0.03))
        puddle = bpy.context.active_object
        puddle.data.materials.append(m_core_magma)

        # Sculpted faceted rim rock wedges pushing up progressively along rim
        if p >= 0.18:
            rng_r = random.Random(6950 + s_idx * 3)
            rock_rng = random.Random(6901)
            n_rocks = 14
            for rk in range(n_rocks):
                a = (rk / float(n_rocks)) * math.pi * 2.0 + rock_rng.uniform(-0.14, 0.14)
                rr = lip_r * rock_rng.uniform(0.92, 1.08)
                rx, ry = math.cos(a) * rr, math.sin(a) * rr
                sx = rock_rng.uniform(0.14, 0.26) * (0.4 + 0.6 * p)
                sy = rock_rng.uniform(0.12, 0.22) * (0.4 + 0.6 * p)
                sz = rock_rng.uniform(0.08, 0.18) * p
                bpy.ops.mesh.primitive_ico_sphere_add(
                    subdivisions=1,
                    radius=1.0,
                    location=(rx, ry, lip_h * 0.65),
                    rotation=(rock_rng.uniform(0, 1.2), rock_rng.uniform(0, 1.2), a),
                )
                robj = bpy.context.active_object
                robj.scale = (sx, sy, sz)
                robj.data.materials.append(m_rock)

        tmp_fp = os.path.join(SCRATCH_DIR, f"crater_s{s_idx}.png")
        bpy.context.scene.render.filepath = tmp_fp
        bpy.ops.render.render(write_still=True)

        arr = load_png_rgba(tmp_fp)
        col = s_idx % 4
        row = s_idx // 4
        sheet[row * fh : (row + 1) * fh, col * fw : (col + 1) * fw, :] = arr

    save_rgba_sheet(SHEET_CRATER, sheet)
    print(f"[v690-blender] Queued progressive crater sheet: {SHEET_CRATER}")


# ==============================================================================
# 3. RENDER 4 PIXEL-REGISTERED GROUND SCAR PATTERNS (2x4 @ 320x320 -> 640x1280)
#    Col 0 = Permanent Carbonized & Vitrified Crack Channels
#    Col 1 = In-Ground Channeled Lightning & Magma Vein Mask (exact pixel match!)
# ==============================================================================
def build_scar_polylines_for_variant(variant):
    rng = random.Random(69800 + variant * 131)
    polylines = []  # each item: list of (x, y, width, heat_weight)

    def add_fracture_ray(ox, oy, ang, total_len, w0, depth=0, heat0=1.0):
        segs = 8 if depth == 0 else 5
        pts = [(ox, oy, w0, heat0)]
        cx, cy = ox, oy
        cur_ang = ang
        for k in range(1, segs + 1):
            t = k / float(segs)
            step_l = total_len / float(segs)
            if variant == 1:
                # SOM 02: Crisp razor-straight radial laser fractures
                cur_ang = ang + rng.uniform(-0.08, 0.08)
            elif variant == 2:
                # SOM 03: Heavy staggered tectonic slab fractures
                cur_ang = ang + rng.uniform(-0.42, 0.42)
            else:
                # SOM 01 / 04: Jagged organic Lichtenberg lightning forks
                cur_ang = ang + rng.uniform(-0.34, 0.34)
            cx += math.cos(cur_ang) * step_l
            cy += math.sin(cur_ang) * step_l
            w = max(0.008, w0 * (1.0 - 0.86 * t))
            heat = max(0.18, heat0 * (1.0 - 0.72 * t))
            pts.append((cx, cy, w, heat))
            if depth < 1 and 1 <= k <= segs - 2 and rng.random() < (0.72 if variant != 1 else 0.45):
                side_sign = 1.0 if rng.random() < 0.5 else -1.0
                branch_ang = cur_ang + side_sign * rng.uniform(0.38, 0.85)
                add_fracture_ray(
                    cx,
                    cy,
                    branch_ang,
                    total_len * rng.uniform(0.34, 0.58),
                    w * 0.72,
                    depth=depth + 1,
                    heat0=heat * 0.88,
                )
        polylines.append(pts)

    if variant == 0:
        # SOM 01: Long 360° dendritic Lichtenberg branches
        for k in range(11):
            ang = (k / 11.0) * math.pi * 2.0 + rng.uniform(-0.18, 0.18)
            add_fracture_ray(
                math.cos(ang) * 0.12,
                math.sin(ang) * 0.12,
                ang,
                rng.uniform(1.08, 1.52),
                rng.uniform(0.024, 0.034),
            )
    elif variant == 1:
        # SOM 02: Crisp radial high-voltage rectilinear gashes
        for k in range(10):
            ang = (k / 10.0) * math.pi * 2.0 + rng.uniform(-0.14, 0.14)
            add_fracture_ray(
                math.cos(ang) * 0.10,
                math.sin(ang) * 0.10,
                ang,
                rng.uniform(1.05, 1.48),
                rng.uniform(0.016, 0.024),
            )
    elif variant == 2:
        # SOM 03: Wide coarse tectonic rifts + concentric fracture ring segments
        for k in range(7):
            ang = (k / 7.0) * math.pi * 2.0 + rng.uniform(-0.22, 0.22)
            add_fracture_ray(
                math.cos(ang) * 0.16,
                math.sin(ang) * 0.16,
                ang,
                rng.uniform(1.06, 1.44),
                rng.uniform(0.036, 0.048),
            )
        for ring_k in range(5):
            a0 = rng.uniform(0, math.pi * 2.0)
            rr = rng.uniform(0.52, 0.96)
            rpts = []
            for j in range(6):
                aa = a0 + j * 0.24
                rpts.append((math.cos(aa) * rr, math.sin(aa) * rr, 0.022, 0.75))
            polylines.append(rpts)
    else:
        # SOM 04: Interlaced multi-impact web linking 4 staggered impact nodes!
        nodes = [(-0.78, 0.18), (-0.24, -0.52), (0.32, 0.48), (0.80, -0.16)]
        pairs = [(0, 1), (1, 2), (2, 3), (0, 2), (1, 3)]
        for i0, i1 in pairs:
            x0, y0 = nodes[i0]
            x1, y1 = nodes[i1]
            pts = []
            for s in range(9):
                t = s / 8.0
                jit = math.sin(t * math.pi) * rng.uniform(-0.14, 0.14)
                pts.append((x0 + (x1 - x0) * t + jit, y0 + (y1 - y0) * t - jit * 0.7, 0.024, 0.92))
            polylines.append(pts)
        for nx, ny in nodes:
            for k in range(4):
                ang = (k / 4.0) * math.pi * 2.0 + rng.uniform(-0.35, 0.35)
                add_fracture_ray(nx, ny, ang, rng.uniform(0.50, 0.78), 0.024)
    return polylines


def build_and_render_ground_scars():
    fw, fh = 320, 320
    sheet = np.zeros((fh * 4, fw * 2, 4), dtype=np.float32)

    for variant in range(4):
        polylines = build_scar_polylines_for_variant(variant)

        for col_pass in range(2):
            # col_pass 0 = Dark permanent carbonized/vitrified groove
            # col_pass 1 = Luminous in-ground lightning + magma filament mask
            clear_scene()
            is_glow = col_pass == 1
            setup_eevee_render(
                fw,
                fh,
                samples=14,
                transparent=not is_glow,
                use_bloom=is_glow,
                bloom_int=0.042 if is_glow else 0.0,
            )
            add_ortho_camera(
                "ScarCam",
                loc=(0.0, -5.8, 4.6),
                rot_deg=(51.5, 0.0, 0.0),
                ortho_scale=3.55,
            )
            if not is_glow:
                add_light("ScarSun", "SUN", (-3.0, -3.0, 6.0), (40.0, -25.0, 12.0), 3.4, (1.0, 0.95, 0.88))

            m_dark_core = bpy.data.materials.new("ScarDarkGroove")
            m_dark_core.use_nodes = True
            bsdf_d = m_dark_core.node_tree.nodes.get("Principled BSDF")
            bsdf_d.inputs["Base Color"].default_value = (0.015, 0.011, 0.008, 1.0)
            bsdf_d.inputs["Roughness"].default_value = 0.94

            m_char_rim = bpy.data.materials.new("ScarRimHalo")
            m_char_rim.use_nodes = True
            m_char_rim.blend_method = "BLEND"
            m_char_rim.shadow_method = "NONE"
            bsdf_c = m_char_rim.node_tree.nodes.get("Principled BSDF")
            bsdf_c.inputs["Base Color"].default_value = (0.09, 0.06, 0.03, 1.0)
            bsdf_c.inputs["Roughness"].default_value = 0.88
            bsdf_c.inputs["Alpha"].default_value = 0.65

            m_lit_white_cyan = make_emissive_mat("InGroundWhiteCyan", (0.78, 0.98, 1.0), strength=3.4)
            m_lit_amber = make_emissive_mat("InGroundAmberMagma", (1.0, 0.48, 0.08), strength=2.6)
            m_lit_cyan = make_emissive_mat("InGroundCyanBolt", (0.04, 0.86, 1.0), strength=3.1)

            for idx_p, pts in enumerate(polylines):
                if col_pass == 0:
                    # Burnt outer collar ribbon + recessed dark gouge
                    rim_pts = [(x, y, 0.005, w * 1.95) for (x, y, w, _h) in pts]
                    gro_pts = [(x, y, 0.018, w * 0.96) for (x, y, w, _h) in pts]
                    o1 = make_curve_tube(f"ScarHalo_{idx_p}", rim_pts, m_char_rim, bevel_res=2, poly=True, use_cap=False)
                    o1.scale = (1.0, 1.0, 0.25)
                    o2 = make_curve_tube(f"ScarGroove_{idx_p}", gro_pts, m_dark_core, bevel_res=2, poly=True, use_cap=False)
                    o2.scale = (1.0, 1.0, 0.35)
                else:
                    # Glowing in-ground lightning/magma veins tracing exact fracture centerline!
                    vein_pts = [(x, y, 0.022, w * 0.56) for (x, y, w, _h) in pts]
                    if idx_p % 3 == 0:
                        v_mat = m_lit_white_cyan
                    elif idx_p % 3 == 1:
                        v_mat = m_lit_cyan
                    else:
                        v_mat = m_lit_amber
                    v_obj = make_curve_tube(f"InGroundVein_{idx_p}", vein_pts, v_mat, bevel_res=2, poly=True, use_cap=False)
                    v_obj.scale = (1.0, 1.0, 0.28)

            tmp_fp = os.path.join(SCRATCH_DIR, f"scar_v{variant}_c{col_pass}.png")
            bpy.context.scene.render.filepath = tmp_fp
            bpy.ops.render.render(write_still=True)
            arr = load_png_rgba(tmp_fp)
            if is_glow:
                arr = convert_black_bg_to_luminous_rgba(arr, edge_pad_px=12, top_fade_px=12)
            sheet[variant * fh : (variant + 1) * fh, col_pass * fw : (col_pass + 1) * fw, :] = arr

    save_rgba_sheet(SHEET_SCARS, sheet)
    print(f"[v690-blender] Queued ground scars sheet: {SHEET_SCARS}")


def write_manifest():
    manifest = {
        "schema": "6.9.0",
        "generator": "tool/blender_build_v690_aurelio_special_q.py",
        "blenderVersion": bpy.app.version_string,
        "lightningSheet": {
            "asset": "assets/atlases/v690/aurelio_q_lightning_4variants_sheet.png",
            "cols": 6,
            "rows": 4,
            "frameWidth": 256,
            "frameHeight": 384,
            "impactAnchorX": 0.50,
            "impactAnchorY": 0.88,
            "variants": [
                {"index": 0, "name": "SOM 01 — Pilar Helicoidal Cataclísmico"},
                {"index": 1, "name": "SOM 02 — Lança Hipervoltaica Focada"},
                {"index": 2, "name": "SOM 03 — Pilar Monolítico Sísmico"},
                {"index": 3, "name": "SOM 04 — Tempestade Multi-Pulso Bifurcada"},
            ],
        },
        "craterSheet": {
            "asset": "assets/atlases/v690/aurelio_q_crater_excavation_8stages_sheet.png",
            "cols": 4,
            "rows": 2,
            "frameWidth": 256,
            "frameHeight": 256,
            "stages": 8,
            "centerAnchorX": 0.50,
            "centerAnchorY": 0.50,
        },
        "groundScarsSheet": {
            "asset": "assets/atlases/v690/aurelio_q_ground_scars_4variants_sheet.png",
            "cols": 2,
            "rows": 4,
            "frameWidth": 320,
            "frameHeight": 320,
            "columns": ["permanentCarbonizedScar", "inGroundChanneledLightningMask"],
            "centerAnchorX": 0.50,
            "centerAnchorY": 0.50,
        },
    }
    with open(MANIFEST_PATH, "w", encoding="utf-8") as fh:
        json.dump(manifest, fh, indent=2)
    print(f"[v690-blender] Saved manifest: {MANIFEST_PATH}")


def main():
    t0 = time.time()
    build_and_render_lightning_variants()
    build_and_render_crater_stages()
    build_and_render_ground_scars()
    write_manifest()
    print(f"[v690-blender] All 3 sheets completed cleanly in {time.time() - t0:.1f}s")


if __name__ == "__main__":
    main()
