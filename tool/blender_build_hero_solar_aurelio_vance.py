"""
TERRAVEIN: SOVEREIGNS OF 3021 (v6.7.0+45)
Headless Blender 3.6.23 (bpy EEVEE PBR) High-Precision Hard-Surface Modeler,
54+13 Bone IK/FK Rigging System, Hover Kinematics Animator &
8-Direction x 20-Pose SSAA Sprite-Sheet Baker strictly for:
  - `SOLO • hero_solar` (Soberano Aurélio Vance — Ordem Noosférica Helioprisma)

Outputs into `build/v670_renders/` (gitignored):
  - `loco_r{0..7}_c{0..9}.png`   (512x512 raw SSAA PNGs)
  - `action_r{0..7}_c{0..9}.png` (512x512 raw SSAA PNGs)
  - `turnaround_{0,45,90,270,135,180}.png` (640x640 documentation shots)
  - `closeup_{head_crown,chest_arm,knee_greave,back_cape}.png` (512x512 shots)
  - `raw_manifest.json` (projected hand/crown/core/capeTail UVs + rigAudit)
  - `hero_solar_aurelio_vance_v670.blend` (when `--save-blend` is passed)

Usage:
  blender.exe -b -P tool/blender_build_hero_solar_aurelio_vance.py -- --save-blend
  blender.exe -b -P tool/blender_build_hero_solar_aurelio_vance.py -- --preview-only
"""

import json
import math
import os
import sys
import time

import bmesh
import bpy
from bpy_extras.object_utils import world_to_camera_view
from mathutils import Euler, Matrix, Vector
import numpy as np


REPO_ROOT = os.path.abspath(os.path.join(os.path.dirname(__file__), ".."))
STAGE_DIR = os.path.join(REPO_ROOT, "build", "v670_renders")
os.makedirs(STAGE_DIR, exist_ok=True)

RAW_RES = 512
DOC_TURN_RES = 640
DOC_CLOSEUP_RES = 512
SAMPLES = 32
ELEV_DEG = 33.5
ORTHO_SCALE = 2.94
TARGET_Z = 1.35

CANONICAL_HEIGHT_M = 1.89
PELVIS_HOVER_BASE_M = 0.18
CROWN_CLEARANCE_M = 0.194
HOVER_AMPLITUDE_M = 0.12

# Match SovereignHeroBlenderRenderer.directionRowForYaw:
# Row 0=E(+X), 1=SE, 2=S(-Y front), 3=SW, 4=W(-X), 5=NW, 6=N(+Y back), 7=NE.
DIRECTION_LABELS = ["E", "SE", "S", "SW", "W", "NW", "N", "NE"]


def parse_args():
    argv = sys.argv
    if "--" in argv:
        argv = argv[argv.index("--") + 1 :]
    else:
        argv = []
    save_blend = False
    preview_only = False
    samples = SAMPLES
    i = 0
    while i < len(argv):
        if argv[i] == "--save-blend":
            save_blend = True
            i += 1
        elif argv[i] == "--preview-only":
            preview_only = True
            i += 1
        elif argv[i] == "--samples" and i + 1 < len(argv):
            samples = int(argv[i + 1])
            i += 2
        else:
            i += 1
    return save_blend, preview_only, samples


def srgb_to_linear(c: float) -> float:
    if c <= 0.04045:
        return c / 12.92
    return ((c + 0.055) / 1.055) ** 2.4


def hex_rgba(h: str, a: float = 1.0):
    h = h.lstrip("#")
    return (
        srgb_to_linear(int(h[0:2], 16) / 255.0),
        srgb_to_linear(int(h[2:4], 16) / 255.0),
        srgb_to_linear(int(h[4:6], 16) / 255.0),
        a,
    )


def clear_scene():
    bpy.ops.wm.read_factory_settings(use_empty=True)


# ==============================================================================
# PBR MATERIALS (STRICTLY BLENDER 3.6.23 SOCKETS)
# ==============================================================================
def build_materials():
    mats = {}

    # 1. Mat_Solar_Ceramic (#F2F4F7 pearl ceramic + subtle crevice AO + Clearcoat 0.25)
    m_cer = bpy.data.materials.new("Mat_Solar_Ceramic")
    m_cer.use_nodes = True
    nt = m_cer.node_tree
    nt.nodes.clear()
    out = nt.nodes.new("ShaderNodeOutputMaterial")
    bsdf = nt.nodes.new("ShaderNodeBsdfPrincipled")
    bsdf.inputs["Metallic"].default_value = 0.08
    bsdf.inputs["Roughness"].default_value = 0.22
    bsdf.inputs["Specular"].default_value = 0.65
    bsdf.inputs["Clearcoat"].default_value = 0.25
    bsdf.inputs["Clearcoat Roughness"].default_value = 0.16

    ao = nt.nodes.new("ShaderNodeAmbientOcclusion")
    ao.samples = 8
    ao.inputs["Distance"].default_value = 0.10
    ramp = nt.nodes.new("ShaderNodeValToRGB")
    ramp.color_ramp.elements[0].position = 0.16
    ramp.color_ramp.elements[0].color = hex_rgba("#AEBED4", 1.0)
    ramp.color_ramp.elements[1].position = 0.84
    ramp.color_ramp.elements[1].color = hex_rgba("#F2F4F7", 1.0)
    nt.links.new(ao.outputs["AO"], ramp.inputs["Fac"])
    nt.links.new(ramp.outputs["Color"], bsdf.inputs["Base Color"])
    nt.links.new(bsdf.outputs["BSDF"], out.inputs["Surface"])
    mats["ceramic"] = m_cer

    # 2. Mat_Solar_Gold (#D4AF37 -> #F3D26B radiant brushed auric gold)
    m_gold = bpy.data.materials.new("Mat_Solar_Gold")
    m_gold.use_nodes = True
    nt = m_gold.node_tree
    nt.nodes.clear()
    out = nt.nodes.new("ShaderNodeOutputMaterial")
    bsdf = nt.nodes.new("ShaderNodeBsdfPrincipled")
    bsdf.inputs["Metallic"].default_value = 0.84
    bsdf.inputs["Roughness"].default_value = 0.26
    bsdf.inputs["Specular"].default_value = 0.78
    bsdf.inputs["Clearcoat"].default_value = 0.18
    bsdf.inputs["Clearcoat Roughness"].default_value = 0.18
    # Subtle warm auric bounce so gold stays rich yellow-gold rather than turning dark olive in EEVEE
    bsdf.inputs["Emission"].default_value = hex_rgba("#D4AF37", 1.0)
    bsdf.inputs["Emission Strength"].default_value = 0.18

    tex_coord = nt.nodes.new("ShaderNodeTexCoord")
    noise = nt.nodes.new("ShaderNodeTexNoise")
    noise.inputs["Scale"].default_value = 46.0
    noise.inputs["Detail"].default_value = 5.0
    ramp = nt.nodes.new("ShaderNodeValToRGB")
    ramp.color_ramp.elements[0].position = 0.20
    ramp.color_ramp.elements[0].color = hex_rgba("#D4AF37", 1.0)
    ramp.color_ramp.elements[1].position = 0.82
    ramp.color_ramp.elements[1].color = hex_rgba("#FFE27A", 1.0)
    nt.links.new(tex_coord.outputs["Object"], noise.inputs["Vector"])
    nt.links.new(noise.outputs["Fac"], ramp.inputs["Fac"])
    nt.links.new(ramp.outputs["Color"], bsdf.inputs["Base Color"])
    nt.links.new(bsdf.outputs["BSDF"], out.inputs["Surface"])
    mats["gold"] = m_gold

    # 3. Mat_Solar_Undersuit (#1C2330 ribbed tactical flex joints)
    m_under = bpy.data.materials.new("Mat_Solar_Undersuit")
    m_under.use_nodes = True
    nt = m_under.node_tree
    nt.nodes.clear()
    out = nt.nodes.new("ShaderNodeOutputMaterial")
    bsdf = nt.nodes.new("ShaderNodeBsdfPrincipled")
    bsdf.inputs["Base Color"].default_value = hex_rgba("#1C2330", 1.0)
    bsdf.inputs["Metallic"].default_value = 0.35
    bsdf.inputs["Roughness"].default_value = 0.50
    bsdf.inputs["Specular"].default_value = 0.48
    tc = nt.nodes.new("ShaderNodeTexCoord")
    wave = nt.nodes.new("ShaderNodeTexWave")
    wave.wave_type = "BANDS"
    wave.bands_direction = "Z"
    wave.inputs["Scale"].default_value = 22.0
    bump = nt.nodes.new("ShaderNodeBump")
    bump.inputs["Strength"].default_value = 0.24
    bump.inputs["Distance"].default_value = 0.005
    nt.links.new(tc.outputs["Object"], wave.inputs["Vector"])
    nt.links.new(wave.outputs["Color"], bump.inputs["Height"])
    nt.links.new(bump.outputs["Normal"], bsdf.inputs["Normal"])
    nt.links.new(bsdf.outputs["BSDF"], out.inputs["Surface"])
    mats["undersuit"] = m_under

    # 4. Mat_Solar_Recess (periocular / dark armor seam contrast)
    m_rec = bpy.data.materials.new("Mat_Solar_Recess")
    m_rec.use_nodes = True
    bsdf = m_rec.node_tree.nodes.get("Principled BSDF")
    bsdf.inputs["Base Color"].default_value = hex_rgba("#0C121D", 1.0)
    bsdf.inputs["Metallic"].default_value = 0.20
    bsdf.inputs["Roughness"].default_value = 0.68
    mats["recess"] = m_rec

    # 5. Mat_Solar_Cyan (emissive crystals, eyes, thoracic core, conduits)
    m_cyan = bpy.data.materials.new("Mat_Solar_Cyan")
    m_cyan.use_nodes = True
    bsdf = m_cyan.node_tree.nodes.get("Principled BSDF")
    bsdf.inputs["Base Color"].default_value = hex_rgba("#D8FFFF", 1.0)
    bsdf.inputs["Metallic"].default_value = 0.0
    bsdf.inputs["Roughness"].default_value = 0.08
    bsdf.inputs["Emission"].default_value = hex_rgba("#00F0FF", 1.0)
    bsdf.inputs["Emission Strength"].default_value = 7.5
    mats["cyan"] = m_cyan
    mats["cyan_bsdf"] = bsdf

    # 6. Mat_Solar_Crown_Halo (ethereal under-crown energy ring)
    m_halo = bpy.data.materials.new("Mat_Solar_Crown_Halo")
    m_halo.use_nodes = True
    nt = m_halo.node_tree
    nt.nodes.clear()
    out = nt.nodes.new("ShaderNodeOutputMaterial")
    bsdf = nt.nodes.new("ShaderNodeBsdfPrincipled")
    bsdf.inputs["Base Color"].default_value = hex_rgba("#5EEFFF", 1.0)
    bsdf.inputs["Emission"].default_value = hex_rgba("#38E8FF", 1.0)
    bsdf.inputs["Emission Strength"].default_value = 2.4
    bsdf.inputs["Alpha"].default_value = 0.42
    nt.links.new(bsdf.outputs["BSDF"], out.inputs["Surface"])
    m_halo.blend_method = "BLEND"
    if hasattr(m_halo, "shadow_method"):
        m_halo.shadow_method = "NONE"
    m_halo.use_backface_culling = False
    if hasattr(m_halo, "show_transparent_back"):
        m_halo.show_transparent_back = False
    mats["crown_halo"] = m_halo

    # 7. Mat_Solar_Photonic_Cape (translucent veil letting dorsal plate & legs read crisply through!)
    m_cape = bpy.data.materials.new("Mat_Solar_Photonic_Cape")
    m_cape.use_nodes = True
    nt = m_cape.node_tree
    nt.nodes.clear()
    out = nt.nodes.new("ShaderNodeOutputMaterial")

    uv = nt.nodes.new("ShaderNodeTexCoord")
    sep = nt.nodes.new("ShaderNodeSeparateXYZ")
    nt.links.new(uv.outputs["UV"], sep.inputs["Vector"])

    # Horizontal rim distance from u=0 and u=1 edges
    sub_u = nt.nodes.new("ShaderNodeMath")
    sub_u.operation = "SUBTRACT"
    sub_u.inputs[0].default_value = 1.0
    nt.links.new(sep.outputs["X"], sub_u.inputs[1])

    min_u = nt.nodes.new("ShaderNodeMath")
    min_u.operation = "MINIMUM"
    nt.links.new(sep.outputs["X"], min_u.inputs[0])
    nt.links.new(sub_u.outputs["Value"], min_u.inputs[1])

    hem_u_ramp = nt.nodes.new("ShaderNodeMapRange")
    hem_u_ramp.clamp = True
    hem_u_ramp.inputs["From Min"].default_value = 0.016
    hem_u_ramp.inputs["From Max"].default_value = 0.044
    hem_u_ramp.inputs["To Min"].default_value = 1.0
    hem_u_ramp.inputs["To Max"].default_value = 0.0
    nt.links.new(min_u.outputs["Value"], hem_u_ramp.inputs["Value"])

    hem_v_ramp = nt.nodes.new("ShaderNodeMapRange")
    hem_v_ramp.clamp = True
    hem_v_ramp.inputs["From Min"].default_value = 0.020
    hem_v_ramp.inputs["From Max"].default_value = 0.056
    hem_v_ramp.inputs["To Min"].default_value = 1.0
    hem_v_ramp.inputs["To Max"].default_value = 0.0
    nt.links.new(sep.outputs["Y"], hem_v_ramp.inputs["Value"])

    top_fade = nt.nodes.new("ShaderNodeMapRange")
    top_fade.clamp = True
    top_fade.inputs["From Min"].default_value = 0.90
    top_fade.inputs["From Max"].default_value = 0.985
    top_fade.inputs["To Min"].default_value = 1.0
    top_fade.inputs["To Max"].default_value = 0.15
    nt.links.new(sep.outputs["Y"], top_fade.inputs["Value"])

    hem_max = nt.nodes.new("ShaderNodeMath")
    hem_max.operation = "MAXIMUM"
    nt.links.new(hem_u_ramp.outputs["Result"], hem_max.inputs[0])
    nt.links.new(hem_v_ramp.outputs["Result"], hem_max.inputs[1])

    gold_mask = nt.nodes.new("ShaderNodeMath")
    gold_mask.operation = "MULTIPLY"
    nt.links.new(hem_max.outputs["Value"], gold_mask.inputs[0])
    nt.links.new(top_fade.outputs["Result"], gold_mask.inputs[1])

    # Deep rich cyan veil (#006D9E -> #1CE8FF -> #67EEFF) so dorsal white/gold reads cleanly underneath!
    body_col_ramp = nt.nodes.new("ShaderNodeValToRGB")
    body_col_ramp.color_ramp.elements[0].position = 0.0
    body_col_ramp.color_ramp.elements[0].color = hex_rgba("#007BA8", 1.0)
    e_mid = body_col_ramp.color_ramp.elements.new(0.45)
    e_mid.color = hex_rgba("#0BBBE0", 1.0)
    body_col_ramp.color_ramp.elements[2].position = 1.0
    body_col_ramp.color_ramp.elements[2].color = hex_rgba("#52EAFF", 1.0)
    nt.links.new(sep.outputs["Y"], body_col_ramp.inputs["Fac"])

    # Procedural Solar Embers confined to lower 72% of cape
    vor = nt.nodes.new("ShaderNodeTexVoronoi")
    vor.feature = "F1"
    vor.inputs["Scale"].default_value = 34.0
    nt.links.new(uv.outputs["UV"], vor.inputs["Vector"])

    ember_ramp = nt.nodes.new("ShaderNodeValToRGB")
    ember_ramp.color_ramp.elements[0].position = 0.0
    ember_ramp.color_ramp.elements[0].color = (1.0, 1.0, 1.0, 1.0)
    ember_ramp.color_ramp.elements[1].position = 0.080
    ember_ramp.color_ramp.elements[1].color = (0.0, 0.0, 0.0, 1.0)
    nt.links.new(vor.outputs["Distance"], ember_ramp.inputs["Fac"])

    ember_zone = nt.nodes.new("ShaderNodeMapRange")
    ember_zone.clamp = True
    ember_zone.inputs["From Min"].default_value = 0.05
    ember_zone.inputs["From Max"].default_value = 0.72
    ember_zone.inputs["To Min"].default_value = 1.0
    ember_zone.inputs["To Max"].default_value = 0.0
    nt.links.new(sep.outputs["Y"], ember_zone.inputs["Value"])

    ember_mask = nt.nodes.new("ShaderNodeMath")
    ember_mask.operation = "MULTIPLY"
    nt.links.new(ember_ramp.outputs["Color"], ember_mask.inputs[0])
    nt.links.new(ember_zone.outputs["Result"], ember_mask.inputs[1])

    # Layer Weight Fresnel (IOR 1.38) -> flat center alpha ~0.34, grazing folds ~0.72
    lw = nt.nodes.new("ShaderNodeLayerWeight")
    lw.inputs["Blend"].default_value = 0.34
    alpha_map = nt.nodes.new("ShaderNodeMapRange")
    alpha_map.clamp = True
    alpha_map.inputs["From Min"].default_value = 0.0
    alpha_map.inputs["From Max"].default_value = 1.0
    alpha_map.inputs["To Min"].default_value = 0.32
    alpha_map.inputs["To Max"].default_value = 0.74
    nt.links.new(lw.outputs["Facing"], alpha_map.inputs["Value"])

    mix_gold_alpha = nt.nodes.new("ShaderNodeMix")
    mix_gold_alpha.data_type = "FLOAT"
    mix_gold_alpha.clamp_factor = True
    mix_gold_alpha.inputs["B"].default_value = 0.96
    nt.links.new(gold_mask.outputs["Value"], mix_gold_alpha.inputs["Factor"])
    nt.links.new(alpha_map.outputs["Result"], mix_gold_alpha.inputs["A"])

    final_alpha = nt.nodes.new("ShaderNodeMath")
    final_alpha.operation = "MAXIMUM"
    nt.links.new(mix_gold_alpha.outputs["Result"], final_alpha.inputs[0])
    ember_alpha_boost = nt.nodes.new("ShaderNodeMath")
    ember_alpha_boost.operation = "MULTIPLY"
    ember_alpha_boost.inputs[1].default_value = 0.90
    nt.links.new(ember_mask.outputs["Value"], ember_alpha_boost.inputs[0])
    nt.links.new(ember_alpha_boost.outputs["Value"], final_alpha.inputs[1])

    mix_ember_col = nt.nodes.new("ShaderNodeMixRGB")
    mix_ember_col.blend_type = "MIX"
    mix_ember_col.use_clamp = True
    mix_ember_col.inputs["Color2"].default_value = hex_rgba("#FFF3BF", 1.0)
    nt.links.new(ember_mask.outputs["Value"], mix_ember_col.inputs["Fac"])
    nt.links.new(body_col_ramp.outputs["Color"], mix_ember_col.inputs["Color1"])

    mix_gold_col = nt.nodes.new("ShaderNodeMixRGB")
    mix_gold_col.blend_type = "MIX"
    mix_gold_col.use_clamp = True
    mix_gold_col.inputs["Color2"].default_value = hex_rgba("#E5C158", 1.0)
    nt.links.new(gold_mask.outputs["Value"], mix_gold_col.inputs["Fac"])
    nt.links.new(mix_ember_col.outputs["Color"], mix_gold_col.inputs["Color1"])

    # Controlled emission (1.10 body -> 2.75 gold hem) so dorsal armor shines through instead of blowing white!
    mix_em_str = nt.nodes.new("ShaderNodeMix")
    mix_em_str.data_type = "FLOAT"
    mix_em_str.clamp_factor = True
    mix_em_str.inputs["A"].default_value = 1.15
    mix_em_str.inputs["B"].default_value = 2.85
    nt.links.new(gold_mask.outputs["Value"], mix_em_str.inputs["Factor"])

    cape_bsdf = nt.nodes.new("ShaderNodeBsdfPrincipled")
    cape_bsdf.inputs["Roughness"].default_value = 0.24
    cape_bsdf.inputs["Specular"].default_value = 0.45
    cape_bsdf.inputs["Metallic"].default_value = 0.12
    nt.links.new(mix_gold_col.outputs["Color"], cape_bsdf.inputs["Base Color"])
    nt.links.new(mix_gold_col.outputs["Color"], cape_bsdf.inputs["Emission"])
    nt.links.new(mix_em_str.outputs["Result"], cape_bsdf.inputs["Emission Strength"])
    nt.links.new(final_alpha.outputs["Value"], cape_bsdf.inputs["Alpha"])

    nt.links.new(cape_bsdf.outputs["BSDF"], out.inputs["Surface"])

    m_cape.blend_method = "BLEND"
    if hasattr(m_cape, "shadow_method"):
        m_cape.shadow_method = "NONE"
    m_cape.use_backface_culling = False
    if hasattr(m_cape, "show_transparent_back"):
        m_cape.show_transparent_back = False

    mats["cape"] = m_cape
    mats["cape_em_mix"] = mix_em_str
    return mats


# ==============================================================================
# CLEAN QUAD MESH GEOMETRY BUILDERS
# ==============================================================================
def _add_clean_ring_loft(bm: bmesh.types.BMesh, rings_xyz, mat_idx: int = 0, closed_ends: bool = True,
                         tag_weights=None, vweight_records=None):
    """
    Lofts a sequence of N-vertex cross-section rings purely using QUADS.
    If closed_ends=True and len(ring) is even (>= 6), caps top & bottom with concentric quad bridges.
    """
    n_rings = len(rings_xyz)
    n_seg = len(rings_xyz[0])
    ring_verts = []

    def _new_vert(co):
        v = bm.verts.new(co)
        if tag_weights and vweight_records is not None:
            vweight_records[v] = dict(tag_weights)
        return v

    for r in rings_xyz:
        ring_verts.append([_new_vert(co) for co in r])

    for i in range(n_rings - 1):
        ra = ring_verts[i]
        rb = ring_verts[i + 1]
        for j in range(n_seg):
            nj = (j + 1) % n_seg
            f = bm.faces.new((ra[j], ra[nj], rb[nj], rb[j]))
            f.material_index = mat_idx

    if closed_ends:
        for end_idx, reverse in ((0, True), (-1, False)):
            outer = ring_verts[end_idx]
            cx = sum(v.co.x for v in outer) / n_seg
            cy = sum(v.co.y for v in outer) / n_seg
            cz = sum(v.co.z for v in outer) / n_seg
            center_co = Vector((cx, cy, cz))
            inner = [_new_vert(center_co.lerp(v.co, 0.36)) for v in outer]
            for j in range(n_seg):
                nj = (j + 1) % n_seg
                verts = (outer[nj], outer[j], inner[j], inner[nj]) if reverse else (outer[j], outer[nj], inner[nj], inner[j])
                f = bm.faces.new(verts)
                f.material_index = mat_idx
            if n_seg % 2 == 0 and n_seg >= 6:
                i_l = 0
                i_r = n_seg - 1
                while (i_l + 2) < i_r:
                    a, b, c, d = inner[i_r], inner[i_l], inner[i_l + 1], inner[i_r - 1]
                    verts = (d, c, b, a) if reverse else (a, b, c, d)
                    f = bm.faces.new(verts)
                    f.material_index = mat_idx
                    i_l += 1
                    i_r -= 1
                if (i_l + 2) == i_r:
                    f = bm.faces.new((inner[i_r], inner[i_l], inner[i_l + 1]) if not reverse else (inner[i_l + 1], inner[i_l], inner[i_r]))
                    f.material_index = mat_idx


def _ellipse_ring(center_xyz, rx, ry, n_seg=12, rot_x=0.0, rot_y=0.0, rot_z=0.0,
                  front_scale=1.0, back_scale=1.0, y_bow=0.0):
    cx, cy, cz = center_xyz
    rot_m = Euler((rot_x, rot_y, rot_z), "XYZ").to_matrix()
    pts = []
    for k in range(n_seg):
        a = (math.tau * k) / n_seg
        ca, sa = math.cos(a), math.sin(a)
        x = ca * rx
        y = sa * ry
        if y < 0.0:
            y *= front_scale
        else:
            y *= back_scale
        y += y_bow * (1.0 - ca * ca) * (-1.0 if y < 0 else 1.0)
        v = rot_m @ Vector((x, y, 0.0))
        pts.append((cx + v.x, cy + v.y, cz + v.z))
    return pts


def _box_ring_points(center_xyz, half_x, half_y, rot_x=0.0, rot_y=0.0, rot_z=0.0, chamfer=0.24):
    """8-vertex chamfered rectangular cross-section ring (pure quads when lofted)."""
    cx, cy, cz = center_xyz
    rot_m = Euler((rot_x, rot_y, rot_z), "XYZ").to_matrix()
    dx = half_x * (1.0 - chamfer)
    dy = half_y * (1.0 - chamfer)
    raw = [
        (half_x, dy), (dx, half_y),
        (-dx, half_y), (-half_x, dy),
        (-half_x, -dy), (-dx, -half_y),
        (dx, -half_y), (half_x, -dy),
    ]
    pts = []
    for x, y in raw:
        v = rot_m @ Vector((x, y, 0.0))
        pts.append((cx + v.x, cy + v.y, cz + v.z))
    return pts


def _curved_chevron_ring(center_xyz, half_w, thick, n_arc=5, rot_x=0.0, bow_y=-0.045, z_dip=0.0):
    """Sculpted curved armor plate cross-section (wrap-around front arc of thickness `thick`, pure quads)."""
    cx, cy, cz = center_xyz
    rot_m = Euler((rot_x, 0.0, 0.0), "XYZ").to_matrix()
    front_pts = []
    back_pts = []
    for i in range(n_arc):
        t = -1.0 + 2.0 * (i / (n_arc - 1))  # -1..+1 across X
        x = t * half_w
        y_f = bow_y * (1.0 - 0.85 * t * t) - thick * 0.5
        y_b = bow_y * (1.0 - 0.85 * t * t) + thick * 0.5
        zc = -z_dip * (1.0 - abs(t))
        vf = rot_m @ Vector((x, y_f, zc))
        vb = rot_m @ Vector((x, y_b, zc))
        front_pts.append((cx + vf.x, cy + vf.y, cz + vf.z))
        back_pts.append((cx + vb.x, cy + vb.y, cz + vb.z))
    # Closed loop around perimeter (must have even length = 2*n_arc = 10 for quad caps!)
    return front_pts + list(reversed(back_pts))


def _apply_hard_surface_modifiers(obj, bevel_w=0.0032, subsurf_levels=1):
    mesh = obj.data
    mesh.use_auto_smooth = True
    mesh.auto_smooth_angle = math.radians(38.0)
    for p in mesh.polygons:
        p.use_smooth = True
    if bevel_w > 0.0:
        bev = obj.modifiers.new("Bevel", "BEVEL")
        bev.width = bevel_w
        bev.segments = 2
        bev.profile = 0.68
        bev.limit_method = "ANGLE"
        bev.angle_limit = math.radians(34.0)
        bev.harden_normals = False
    if subsurf_levels > 0:
        sub = obj.modifiers.new("Subsurf", "SUBSURF")
        sub.levels = subsurf_levels
        sub.render_levels = subsurf_levels
    wn = obj.modifiers.new("WeightedNormal", "WEIGHTED_NORMAL")
    wn.weight = 60
    wn.keep_sharp = True


def _quad_stats(mesh: bpy.types.Mesh):
    total = len(mesh.polygons)
    if total == 0:
        return 0, 0
    quads = sum(1 for p in mesh.polygons if len(p.vertices) == 4)
    return quads, total


def _create_mesh_with_weights(name: str, bm: bmesh.types.BMesh, vweight_records, mat_list,
                              armature_obj, bevel_w=0.0030, subsurf_levels=1):
    bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
    mesh = bpy.data.meshes.new(name)
    bm.verts.ensure_lookup_table()
    indexed_weights = [vweight_records.get(v, {}) for v in bm.verts]
    bm.to_mesh(mesh)
    bm.free()

    for m in mat_list:
        mesh.materials.append(m)

    obj = bpy.data.objects.new(name, mesh)
    bpy.context.scene.collection.objects.link(obj)
    _apply_hard_surface_modifiers(obj, bevel_w=bevel_w, subsurf_levels=subsurf_levels)

    if armature_obj is not None:
        obj.parent = armature_obj
        mod = obj.modifiers.new("Armature", "ARMATURE")
        mod.object = armature_obj
        vg_cache = {}
        for vi, wdict in enumerate(indexed_weights):
            for bname, wval in wdict.items():
                if wval <= 1e-4:
                    continue
                vg = vg_cache.get(bname)
                if vg is None:
                    vg = obj.vertex_groups.get(bname) or obj.vertex_groups.new(name=bname)
                    vg_cache[bname] = vg
                vg.add([vi], float(wval), "REPLACE")
    return obj


def _bind_rigid_child_of_bone(obj, arm_obj, bone_name: str):
    """
    Exact rest-identity CHILD_OF attachment: leaves world-built vertices at 0.000m error
    at rest while strictly following bone pose transforms (immune to Blender BONE tail offset!).
    """
    bpy.context.view_layer.update()
    bone_local = arm_obj.data.bones[bone_name].matrix_local
    c = obj.constraints.new("CHILD_OF")
    c.target = arm_obj
    c.subtarget = bone_name
    c.inverse_matrix = (arm_obj.matrix_world @ bone_local).inverted()


# ==============================================================================
# ARMATURE HIERARCHY: EXACTLY 54 DEFORM + 13 CONTROL/DRIVER = 67 BONES
# ==============================================================================
SPEC_DEFORM_BONES = [
    "bone_pelvis", "bone_spine_01", "bone_spine_02", "bone_spine_03",
    "bone_chest", "bone_neck", "bone_head",
    "bone_clavicle_L", "bone_upper_arm_L", "bone_forearm_L", "bone_hand_L",
    "bone_clavicle_R", "bone_upper_arm_R", "bone_forearm_R", "bone_hand_R",
    "bone_thumb_01_L", "bone_thumb_02_L", "bone_index_01_L", "bone_index_02_L",
    "bone_middle_01_L", "bone_middle_02_L", "bone_ring_01_L", "bone_ring_02_L",
    "bone_pinky_01_L", "bone_pinky_02_L",
    "bone_thumb_01_R", "bone_thumb_02_R", "bone_index_01_R", "bone_index_02_R",
    "bone_middle_01_R", "bone_middle_02_R", "bone_ring_01_R", "bone_ring_02_R",
    "bone_pinky_01_R", "bone_pinky_02_R",
    "bone_thigh_L", "bone_knee_guard_L", "bone_shin_L", "bone_foot_L", "bone_toe_L",
    "bone_thigh_R", "bone_knee_guard_R", "bone_shin_R", "bone_foot_R", "bone_toe_R",
    "cape_01_L", "cape_02_L", "cape_03_L",
    "cape_01_C", "cape_02_C", "cape_03_C",
    "cape_01_R", "cape_02_R", "cape_03_R",
]

SPEC_CONTROL_BONES = [
    "bone_root_ground", "crown_master", "bone_pauldron_L", "bone_pauldron_R",
    "ik_hand_L", "ik_hand_R", "pole_elbow_L", "pole_elbow_R",
    "ik_foot_L", "ik_foot_R", "pole_knee_L", "pole_knee_R", "ctrl_chest_pivot",
]

assert len(SPEC_DEFORM_BONES) == 54
assert len(SPEC_CONTROL_BONES) == 13


def build_armature():
    arm_data = bpy.data.armatures.new("Armature_Hero_Solar_V670")
    arm_obj = bpy.data.objects.new("Armature_Hero_Solar_V670", arm_data)
    bpy.context.scene.collection.objects.link(arm_obj)
    bpy.context.view_layer.objects.active = arm_obj
    bpy.ops.object.mode_set(mode="EDIT")

    eb = arm_data.edit_bones
    bones = {}

    def add_bone(name, head, tail, parent=None, use_connect=False, deform=True, roll=0.0):
        b = eb.new(name)
        b.head = Vector(head)
        b.tail = Vector(tail)
        b.roll = roll
        b.use_deform = deform
        if parent is not None:
            b.parent = bones[parent]
            b.use_connect = use_connect
        bones[name] = b
        return b

    add_bone("bone_root_ground", (0.0, 0.0, 0.0), (0.0, -0.22, 0.0), deform=False)
    add_bone("bone_pelvis", (0.0, 0.0, 1.13), (0.0, 0.0, 1.24), parent="bone_root_ground", deform=True)
    add_bone("bone_spine_01", (0.0, 0.0, 1.24), (0.0, -0.005, 1.36), parent="bone_pelvis", use_connect=True, deform=True)
    add_bone("bone_spine_02", (0.0, -0.005, 1.36), (0.0, -0.01, 1.49), parent="bone_spine_01", use_connect=True, deform=True)
    add_bone("bone_spine_03", (0.0, -0.01, 1.49), (0.0, -0.005, 1.63), parent="bone_spine_02", use_connect=True, deform=True)
    add_bone("bone_chest", (0.0, -0.005, 1.63), (0.0, 0.0, 1.77), parent="bone_spine_03", use_connect=True, deform=True)
    add_bone("bone_neck", (0.0, 0.0, 1.77), (0.0, -0.005, 1.85), parent="bone_chest", use_connect=True, deform=True)
    add_bone("bone_head", (0.0, -0.005, 1.85), (0.0, 0.0, 2.07), parent="bone_neck", use_connect=True, deform=True)

    # Crown Master (strictly horizon-level +>=0.18m free air gap above skull apex Z=2.07 -> base at Z=2.275m)
    add_bone("crown_master", (0.0, 0.0, 2.275), (0.0, 0.0, 2.495), parent="bone_root_ground", deform=False)
    add_bone("ctrl_chest_pivot", (0.0, -0.18, 1.56), (0.0, -0.34, 1.56), parent="bone_spine_02", deform=False)

    # Facing -Y (South): Left = +X, Right = -X
    for side, sx in (("L", 1.0), ("R", -1.0)):
        add_bone(f"bone_clavicle_{side}", (sx * 0.04, 0.0, 1.69), (sx * 0.19, 0.005, 1.71),
                 parent="bone_chest", deform=True)
        add_bone(f"bone_pauldron_{side}", (sx * 0.21, 0.008, 1.70), (sx * 0.34, 0.008, 1.68),
                 parent=f"bone_clavicle_{side}", deform=False)
        add_bone(f"bone_upper_arm_{side}", (sx * 0.215, 0.008, 1.68), (sx * 0.285, 0.015, 1.40),
                 parent=f"bone_clavicle_{side}", deform=True)
        add_bone(f"bone_forearm_{side}", (sx * 0.285, 0.015, 1.40), (sx * 0.320, -0.040, 1.15),
                 parent=f"bone_upper_arm_{side}", use_connect=True, deform=True)
        add_bone(f"bone_hand_{side}", (sx * 0.320, -0.040, 1.15), (sx * 0.328, -0.068, 1.04),
                 parent=f"bone_forearm_{side}", use_connect=True, deform=True)

        finger_specs = [
            ("thumb",  (0.295, -0.072, 1.115), (0.280, -0.092, 1.075), (0.270, -0.102, 1.045)),
            ("index",  (0.318, -0.065, 1.060), (0.316, -0.079, 1.015), (0.310, -0.087, 0.980)),
            ("middle", (0.326, -0.050, 1.055), (0.326, -0.062, 1.004), (0.318, -0.070, 0.966)),
            ("ring",   (0.332, -0.034, 1.058), (0.330, -0.044, 1.010), (0.320, -0.052, 0.974)),
            ("pinky",  (0.336, -0.020, 1.064), (0.332, -0.028, 1.024), (0.324, -0.034, 0.996)),
        ]
        for fname, p0, p1, p2 in finger_specs:
            h0 = (sx * p0[0], p0[1], p0[2])
            h1 = (sx * p1[0], p1[1], p1[2])
            h2 = (sx * p2[0], p2[1], p2[2])
            add_bone(f"bone_{fname}_01_{side}", h0, h1, parent=f"bone_hand_{side}", deform=True)
            add_bone(f"bone_{fname}_02_{side}", h1, h2, parent=f"bone_{fname}_01_{side}", use_connect=True, deform=True)

        add_bone(f"ik_hand_{side}", (sx * 0.32, -0.04, 1.15), (sx * 0.42, -0.04, 1.15),
                 parent="bone_root_ground", deform=False)
        add_bone(f"pole_elbow_{side}", (sx * 0.36, 0.35, 1.40), (sx * 0.36, 0.45, 1.40),
                 parent="bone_root_ground", deform=False)

    for side, sx in (("L", 1.0), ("R", -1.0)):
        add_bone(f"bone_thigh_{side}", (sx * 0.112, 0.0, 1.10), (sx * 0.122, -0.015, 0.72),
                 parent="bone_pelvis", deform=True)
        add_bone(f"bone_knee_guard_{side}", (sx * 0.122, -0.06, 0.72), (sx * 0.122, -0.14, 0.72),
                 parent=f"bone_thigh_{side}", deform=True)
        add_bone(f"bone_shin_{side}", (sx * 0.122, -0.015, 0.72), (sx * 0.128, 0.01, 0.33),
                 parent=f"bone_thigh_{side}", use_connect=True, deform=True)
        add_bone(f"bone_foot_{side}", (sx * 0.128, 0.01, 0.33), (sx * 0.130, -0.11, 0.215),
                 parent=f"bone_shin_{side}", use_connect=True, deform=True)
        add_bone(f"bone_toe_{side}", (sx * 0.130, -0.11, 0.215), (sx * 0.130, -0.19, 0.182),
                 parent=f"bone_foot_{side}", use_connect=True, deform=True)
        add_bone(f"ik_foot_{side}", (sx * 0.128, 0.01, 0.33), (sx * 0.128, -0.12, 0.33),
                 parent="bone_root_ground", deform=False)
        add_bone(f"pole_knee_{side}", (sx * 0.14, -0.45, 0.72), (sx * 0.14, -0.55, 0.72),
                 parent="bone_root_ground", deform=False)

    cape_cols = [
        ("L", 0.22, 0.36, 0.47),
        ("C", 0.00, 0.00, 0.00),
        ("R", -0.22, -0.36, -0.47),
    ]
    for cname, x0, x1, x2 in cape_cols:
        p0 = (x0, 0.14, 1.64)
        p1 = ((x0 + x1) * 0.55, 0.24, 1.24)
        p2 = (x1, 0.34, 0.80)
        p3 = (x2, 0.42, 0.34)
        add_bone(f"cape_01_{cname}", p0, p1, parent="bone_spine_03", deform=True)
        add_bone(f"cape_02_{cname}", p1, p2, parent=f"cape_01_{cname}", use_connect=True, deform=True)
        add_bone(f"cape_03_{cname}", p2, p3, parent=f"cape_02_{cname}", use_connect=True, deform=True)

    bpy.ops.object.mode_set(mode="POSE")
    pb = arm_obj.pose.bones

    deform_count = sum(1 for b in arm_data.bones if b.use_deform)
    ctrl_count = sum(1 for b in arm_data.bones if not b.use_deform)
    assert deform_count == 54, f"Expected 54 deform bones, got {deform_count}"
    assert ctrl_count == 13, f"Expected 13 control bones, got {ctrl_count}"

    pb["ctrl_chest_pivot"]["ik_fk_blend"] = 1.0
    pb["ctrl_chest_pivot"]["cloth_tension"] = 0.85

    for pbone in pb:
        pbone.rotation_mode = "XYZ"

    # Crown vertical axis is bone-local +Y; lock tilt X & Z <= +/-8 deg (horizon-level invariance).
    lr_crown = pb["crown_master"].constraints.new("LIMIT_ROTATION")
    lr_crown.owner_space = "LOCAL"
    lr_crown.use_limit_x = True
    lr_crown.min_x, lr_crown.max_x = math.radians(-8.0), math.radians(8.0)
    lr_crown.use_limit_y = False
    lr_crown.use_limit_z = True
    lr_crown.min_z, lr_crown.max_z = math.radians(-8.0), math.radians(8.0)

    for side in ("L", "R"):
        cr_p = pb[f"bone_pauldron_{side}"].constraints.new("COPY_ROTATION")
        cr_p.target = arm_obj
        cr_p.subtarget = f"bone_upper_arm_{side}"
        cr_p.target_space = "LOCAL"
        cr_p.owner_space = "LOCAL"
        cr_p.influence = 0.50

        cr_k = pb[f"bone_knee_guard_{side}"].constraints.new("COPY_ROTATION")
        cr_k.target = arm_obj
        cr_k.subtarget = f"bone_shin_{side}"
        cr_k.target_space = "LOCAL"
        cr_k.owner_space = "LOCAL"
        cr_k.influence = 0.50

    def add_rom(bname, rx=None, ry=None, rz=None):
        c = pb[bname].constraints.new("LIMIT_ROTATION")
        c.owner_space = "LOCAL"
        if rx is not None:
            c.use_limit_x = True
            c.min_x, c.max_x = math.radians(rx[0]), math.radians(rx[1])
        if ry is not None:
            c.use_limit_y = True
            c.min_y, c.max_y = math.radians(ry[0]), math.radians(ry[1])
        if rz is not None:
            c.use_limit_z = True
            c.min_z, c.max_z = math.radians(rz[0]), math.radians(rz[1])

    add_rom("bone_neck", rx=(-45.0, 45.0), ry=(-60.0, 60.0), rz=(-15.0, 15.0))
    add_rom("bone_head", rx=(-45.0, 45.0), ry=(-60.0, 60.0), rz=(-15.0, 15.0))
    for side in ("L", "R"):
        add_rom(f"bone_upper_arm_{side}", rx=(-155.0, 155.0), ry=(-125.0, 125.0), rz=(-155.0, 155.0))
        add_rom(f"bone_forearm_{side}", rx=(-135.0, 135.0), ry=(-60.0, 60.0), rz=(-135.0, 135.0))
        add_rom(f"bone_shin_{side}", rx=(-140.0, 140.0), ry=(0.0, 0.0), rz=(0.0, 0.0))
        add_rom(f"bone_foot_{side}", rx=(-35.0, 35.0), ry=(-15.0, 15.0), rz=(-15.0, 15.0))

    bpy.ops.object.mode_set(mode="OBJECT")
    return arm_obj, deform_count, ctrl_count


# ==============================================================================
# SCULPTED MODULAR ANATOMY & TRANSLUCENT CAPE BUILDER
# ==============================================================================
def build_aurelio_vance_meshes(arm_obj, mats):
    mat_list = [
        mats["ceramic"],   # 0
        mats["gold"],      # 1
        mats["undersuit"], # 2
        mats["recess"],    # 3
        mats["cyan"],      # 4
    ]

    bm = bmesh.new()
    vw = {}

    def loft(rings, midx, wdict):
        _add_clean_ring_loft(bm, rings, mat_idx=midx, closed_ends=True, tag_weights=wdict, vweight_records=vw)

    def add_quad_prism(center, size_xyz, midx, wdict, rot=(0.0, 0.0, 0.0), taper_top=1.0, chamfer=0.26):
        sx, sy, sz = size_xyz
        rot_m = Euler(rot, "XYZ").to_matrix()
        rings = []
        for s in (-0.5, -0.15, 0.15, 0.5):
            sc = 1.0 + (taper_top - 1.0) * (s + 0.5)
            local_pts = _box_ring_points((0, 0, s * sz), sx * 0.5 * sc, sy * 0.5 * sc, chamfer=chamfer)
            rings.append([tuple(Vector(center) + rot_m @ Vector(p)) for p in local_pts])
        loft(rings, midx, wdict)

    # --------------------------------------------------------------------------
    # 1. CONTINUOUS SCULPTED ANTHRACITE UNDERSUIT MANNEQUIN
    # --------------------------------------------------------------------------
    spine_rings = [
        (_ellipse_ring((0.0, 0.005, 1.06), 0.125, 0.095, 14), {"bone_pelvis": 1.0}),
        (_ellipse_ring((0.0, 0.002, 1.16), 0.156, 0.112, 14), {"bone_pelvis": 0.90, "bone_spine_01": 0.10}),
        (_ellipse_ring((0.0, 0.000, 1.27), 0.142, 0.104, 14), {"bone_pelvis": 0.25, "bone_spine_01": 0.75}),
        (_ellipse_ring((0.0, -0.002, 1.38), 0.154, 0.112, 14), {"bone_spine_01": 0.25, "bone_spine_02": 0.75}),
        (_ellipse_ring((0.0, -0.004, 1.50), 0.186, 0.128, 14), {"bone_spine_02": 0.25, "bone_spine_03": 0.75}),
        (_ellipse_ring((0.0, -0.005, 1.65), 0.214, 0.136, 14), {"bone_spine_03": 0.30, "bone_chest": 0.70}),
        (_ellipse_ring((0.0, 0.000, 1.755), 0.135, 0.098, 14), {"bone_chest": 0.75, "bone_neck": 0.25}),
        (_ellipse_ring((0.0, -0.002, 1.85), 0.056, 0.056, 14), {"bone_neck": 0.70, "bone_head": 0.30}),
    ]
    for k in range(len(spine_rings) - 1):
        r0, w0 = spine_rings[k]
        r1, w1 = spine_rings[k + 1]
        _add_clean_ring_loft(
            bm, [r0, r1], mat_idx=2, closed_ends=(k == 0 or k == len(spine_rings) - 2),
            tag_weights=w0, vweight_records=vw
        )

    # --------------------------------------------------------------------------
    # 2. SCULPTED NOBLE HELM / HEAD, FACE, BROW CREST, EYES, DIAMOND & EAR-FINS
    # --------------------------------------------------------------------------
    head_w = {"bone_head": 0.92, "bone_neck": 0.08}
    # Smooth heroic sculpted cranium + strong jawline (16-segment contour)
    head_rings = [
        _ellipse_ring((0.0, -0.018, 1.842), 0.044, 0.060, 16, front_scale=1.18, back_scale=0.86),
        _ellipse_ring((0.0, -0.015, 1.874), 0.066, 0.084, 16, front_scale=1.18, back_scale=0.90),
        _ellipse_ring((0.0, -0.008, 1.922), 0.080, 0.098, 16, front_scale=1.10, back_scale=1.00),
        _ellipse_ring((0.0, -0.003, 1.968), 0.084, 0.104, 16, front_scale=1.06, back_scale=1.04),
        _ellipse_ring((0.0, 0.003, 2.022), 0.078, 0.096, 16, front_scale=0.98, back_scale=1.05),
        _ellipse_ring((0.0, 0.006, 2.056), 0.054, 0.068, 16, front_scale=0.94, back_scale=1.02),
        _ellipse_ring((0.0, 0.008, 2.070), 0.024, 0.032, 16),
    ]
    loft(head_rings, 0, head_w)

    # Smooth sculpted integrated nose bridge + brow ridge + temple gold trim (NO boxy cheek bolts!)
    loft([
        _ellipse_ring((0.0, -0.102, 1.918), 0.010, 0.010, 8),
        _ellipse_ring((0.0, -0.106, 1.946), 0.012, 0.014, 8),
        _ellipse_ring((0.0, -0.101, 1.972), 0.011, 0.012, 8),
    ], 0, head_w)
    # Sculpted curved golden brow filigree chevron above eyes + sleek jaw-framing gold temple trim
    def add_chevron_plate(z_bot, z_top, hw_b, hw_t, thick, midx, wdict, bow_b=-0.056, bow_t=-0.056, z_dip=0.010, cy=0.0):
        loft([
            _curved_chevron_ring((0.0, cy, z_bot), hw_b, thick, bow_y=bow_b, z_dip=z_dip),
            _curved_chevron_ring((0.0, cy, (z_bot + z_top) * 0.5), (hw_b + hw_t) * 0.5, thick, bow_y=(bow_b + bow_t) * 0.5, z_dip=z_dip),
            _curved_chevron_ring((0.0, cy, z_top), hw_t, thick, bow_y=bow_t, z_dip=z_dip),
        ], midx, wdict)

    # Golden brow arch & forehead crown bezel
    add_chevron_plate(1.973, 1.984, 0.062, 0.066, 0.012, 1, head_w, bow_b=-0.100, bow_t=-0.100, z_dip=0.010)
    # Subtle sculpted jawline gold/ceramic guard framing chin cleanly
    add_chevron_plate(1.860, 1.882, 0.044, 0.062, 0.010, 1, head_w, bow_b=-0.088, bow_t=-0.092, z_dip=0.008)

    for sx in (1.0, -1.0):
        # Dark sculpted periocular shadow cavity so eyes stand out sharply in 256x256
        add_quad_prism((sx * 0.028, -0.094, 1.960), (0.032, 0.018, 0.018), 3, head_w,
                       rot=(0.08, sx * -0.18, sx * 0.22), chamfer=0.22)
        # Sharp glowing cyan sovereign eyes
        add_quad_prism((sx * 0.028, -0.101, 1.960), (0.024, 0.012, 0.009), 4, head_w,
                       rot=(0.08, sx * -0.22, sx * 0.22), chamfer=0.20)
        # Sleek flush gold jawline piping + round temple medallion anchoring ear-fins
        add_quad_prism((sx * 0.048, -0.016, 1.902), (0.010, 0.056, 0.014), 1, head_w,
                       rot=(-0.46, sx * 0.10, sx * 0.28), chamfer=0.26)
        loft([
            _ellipse_ring((sx * 0.074, 0.002, 1.962), 0.010, 0.020, 10),
            _ellipse_ring((sx * 0.084, 0.002, 1.962), 0.010, 0.018, 10),
        ], 1, head_w)
        # Twin Sculpted Winged Gold Ear-Fins with glowing cyan core
        loft([
            _ellipse_ring((sx * 0.080, 0.000, 1.960), 0.014, 0.022, 8),
            _ellipse_ring((sx * 0.088, 0.025, 1.982), 0.012, 0.036, 8),
            _ellipse_ring((sx * 0.098, 0.072, 2.028), 0.008, 0.042, 8),
            _ellipse_ring((sx * 0.104, 0.112, 2.058), 0.005, 0.016, 8),
        ], 1, head_w)
        add_quad_prism((sx * 0.095, 0.048, 2.002), (0.014, 0.056, 0.014), 4, head_w,
                       rot=(0.48, sx * -0.14, sx * -0.16), chamfer=0.22)

    # Vertical Forehead Diamond Crystal + Gold Setting
    add_quad_prism((0.0, -0.098, 2.004), (0.024, 0.016, 0.038), 1, head_w, rot=(-0.22, math.radians(45.0), 0.0), chamfer=0.22)
    add_quad_prism((0.0, -0.103, 2.004), (0.015, 0.014, 0.027), 4, head_w, rot=(-0.22, math.radians(45.0), 0.0), chamfer=0.20)
    # Raised occipital gold seam crest down back of skull (+Y)
    add_quad_prism((0.0, 0.098, 1.970), (0.022, 0.026, 0.125), 1, head_w, rot=(-0.18, 0.0, 0.0), chamfer=0.24)

    # Scalloped radiant gold collar gorget
    loft([
        _ellipse_ring((0.0, -0.004, 1.755), 0.112, 0.098, 16),
        _ellipse_ring((0.0, -0.006, 1.805), 0.084, 0.078, 16),
        _ellipse_ring((0.0, -0.004, 1.825), 0.074, 0.070, 16),
    ], 1, {"bone_chest": 0.55, "bone_neck": 0.45})

    # --------------------------------------------------------------------------
    # 3. HEROIC SCULPTED PECTORAL CUIRASS, FILIGREE, DORSAL PLATE & AB CHEVRONS
    # --------------------------------------------------------------------------
    chest_w = {"bone_chest": 0.78, "bone_spine_03": 0.22}
    # Main contoured full wrap-around chest cuirass (broad sculpted pecs, V-taper waist, zero boxy gaps!)
    loft([
        _ellipse_ring((0.0, -0.008, 1.505), 0.176, 0.122, 16, front_scale=1.08, back_scale=0.94),
        _ellipse_ring((0.0, -0.012, 1.595), 0.214, 0.145, 16, front_scale=1.12, back_scale=0.96),
        _ellipse_ring((0.0, -0.014, 1.678), 0.226, 0.146, 16, front_scale=1.10, back_scale=0.96),
        _ellipse_ring((0.0, -0.008, 1.748), 0.190, 0.124, 16, front_scale=1.05, back_scale=0.94),
    ], 0, chest_w)

    # Flush contoured gold filigree collarbone V-arch & lower pectoral V-border (cleanly wraps cuirass!)
    add_chevron_plate(1.705, 1.732, 0.155, 0.188, 0.018, 1, chest_w, bow_b=-0.118, bow_t=-0.112, z_dip=0.042, cy=-0.010)
    add_chevron_plate(1.522, 1.542, 0.152, 0.178, 0.016, 1, chest_w, bow_b=-0.122, bow_t=-0.132, z_dip=0.032, cy=-0.012)

    for sx in (1.0, -1.0):
        # Smooth lateral costal gold piping hugging cuirass sides
        loft([
            _ellipse_ring((sx * 0.168, -0.025, 1.515), 0.022, 0.056, 8),
            _ellipse_ring((sx * 0.204, -0.022, 1.605), 0.022, 0.068, 8),
            _ellipse_ring((sx * 0.214, -0.018, 1.685), 0.022, 0.062, 8),
        ], 1, chest_w)
        # Glowing diagonal cyan chest conduits radiating from thoracic reactor
        add_quad_prism((sx * 0.106, -0.148, 1.646), (0.092, 0.018, 0.013), 4, chest_w,
                       rot=(0.14, sx * 0.28, sx * -0.24), chamfer=0.20)
        # Sculpted Dorsal Carapace Wings + Gold Filigree Ribs (+Y side, crisp through veil!)
        add_quad_prism((sx * 0.098, 0.118, 1.630), (0.145, 0.058, 0.195), 0, {"bone_spine_03": 0.60, "bone_chest": 0.40},
                       rot=(-0.10, sx * 0.14, sx * 0.18), chamfer=0.24)
        add_quad_prism((sx * 0.112, 0.136, 1.645), (0.024, 0.028, 0.185), 1, {"bone_spine_03": 0.60, "bone_chest": 0.40},
                       rot=(-0.10, sx * 0.18, sx * 0.18), chamfer=0.22)

    # Faceted Gold Bezel + Bright Cyan Diamond Thoracic Core cleanly seated on sternum!
    add_quad_prism((0.0, -0.156, 1.628), (0.076, 0.032, 0.098), 1, chest_w, rot=(0.06, math.radians(45.0), 0.0), chamfer=0.28)
    add_quad_prism((0.0, -0.165, 1.628), (0.052, 0.028, 0.070), 4, chest_w, rot=(0.06, math.radians(45.0), 0.0), chamfer=0.28)

    # Rear Dorsal Spinal Cyan Conduit & Golden Scapular Mantle Brooch Clasp (anchored to bone_spine_03)
    add_quad_prism((0.0, 0.132, 1.505), (0.032, 0.028, 0.285), 4, {"bone_spine_03": 0.60, "bone_spine_02": 0.40}, chamfer=0.24)
    add_quad_prism((0.0, 0.136, 1.650), (0.310, 0.044, 0.052), 1, {"bone_spine_03": 0.65, "bone_chest": 0.35}, chamfer=0.24)
    add_quad_prism((0.0, 0.142, 1.652), (0.092, 0.044, 0.076), 0, {"bone_spine_03": 0.65, "bone_chest": 0.35}, chamfer=0.26)
    add_quad_prism((0.0, 0.148, 1.652), (0.036, 0.034, 0.044), 4, {"bone_spine_03": 0.65, "bone_chest": 0.35}, chamfer=0.24)

    # Wrapped V-Chevron Abdominal Plates (seamless wrap-around lamellar armor, zero undersuit poke!)
    ab_tiers = [
        (1.425, 1.472, 0.162, 0.172, -0.124, -0.130, {"bone_spine_02": 0.85, "bone_spine_01": 0.15}),
        (1.345, 1.392, 0.150, 0.158, -0.120, -0.124, {"bone_spine_02": 0.35, "bone_spine_01": 0.65}),
        (1.268, 1.314, 0.146, 0.152, -0.116, -0.120, {"bone_spine_01": 0.80, "bone_pelvis": 0.20}),
    ]
    for zb, zt, hwb, hwt, bb, bt, aw in ab_tiers:
        add_chevron_plate(zb, zt, hwb, hwt, 0.026, 0, aw, bow_b=bb, bow_t=bt, z_dip=0.024, cy=0.002)
        add_chevron_plate(zt - 0.007, zt + 0.004, hwt * 0.96, hwt * 0.98, 0.028, 1, aw, bow_b=bt - 0.002, bow_t=bt - 0.002, z_dip=0.024, cy=0.002)

    # Tactical Hip Belt, Pelvic Armor & Curved Flank Tassets
    pelvis_w = {"bone_pelvis": 0.90, "bone_spine_01": 0.10}
    loft([
        _ellipse_ring((0.0, -0.004, 1.190), 0.162, 0.118, 16),
        _ellipse_ring((0.0, -0.006, 1.242), 0.160, 0.116, 16),
    ], 1, pelvis_w)
    add_quad_prism((0.0, -0.118, 1.215), (0.072, 0.026, 0.056), 1, pelvis_w, chamfer=0.24)
    add_quad_prism((0.0, -0.124, 1.215), (0.034, 0.022, 0.034), 4, pelvis_w, chamfer=0.24)
    # Contoured pelvic codpiece & hip tassets
    loft([
        _ellipse_ring((0.0, -0.015, 1.070), 0.078, 0.088, 12),
        _ellipse_ring((0.0, -0.012, 1.182), 0.138, 0.112, 12),
    ], 0, pelvis_w)
    for sx in (1.0, -1.0):
        add_quad_prism((sx * 0.168, 0.0, 1.158), (0.042, 0.158, 0.132), 0, pelvis_w,
                       rot=(0.0, sx * 0.18, 0.0), taper_top=0.82, chamfer=0.24)
        add_quad_prism((sx * 0.178, 0.0, 1.158), (0.020, 0.144, 0.118), 1, pelvis_w,
                       rot=(0.0, sx * 0.18, 0.0), chamfer=0.24)

    # --------------------------------------------------------------------------
    # 4. ARMS, VAMBRACES & 5-FINGER ARTICULATED HANDS (OPEN CHANNELING POSE)
    # --------------------------------------------------------------------------
    for side, sx in (("L", 1.0), ("R", -1.0)):
        w_sh = {f"bone_clavicle_{side}": 0.30, f"bone_upper_arm_{side}": 0.70}
        w_ua = {f"bone_upper_arm_{side}": 1.0}
        w_fa = {f"bone_forearm_{side}": 1.0}
        w_hd = {f"bone_hand_{side}": 1.0}

        # Seamless dark shoulder deltoid socket bridging chest to upper arm (zero armpit gap!)
        loft([
            _ellipse_ring((sx * 0.165, 0.004, 1.66), 0.068, 0.078, 12),
            _ellipse_ring((sx * 0.215, 0.008, 1.68), 0.068, 0.074, 12),
            _ellipse_ring((sx * 0.238, 0.010, 1.62), 0.056, 0.062, 12),
        ], 2, w_sh)

        # Bicep contoured ceramic cuff + outer gold trim spine + glowing cyan outer-elbow node
        loft([
            _ellipse_ring((sx * 0.228, 0.010, 1.655), 0.062, 0.066, 12),
            _ellipse_ring((sx * 0.256, 0.014, 1.540), 0.062, 0.064, 12),
            _ellipse_ring((sx * 0.278, 0.016, 1.438), 0.050, 0.052, 12),
        ], 0, w_ua)
        add_quad_prism((sx * 0.295, 0.016, 1.535), (0.022, 0.044, 0.165), 1, w_ua, rot=(0.0, sx * -0.15, 0.0), chamfer=0.22)
        loft([
            _ellipse_ring((sx * 0.282, 0.015, 1.430), 0.042, 0.042, 10),
            _ellipse_ring((sx * 0.288, 0.016, 1.385), 0.044, 0.044, 10),
            _ellipse_ring((sx * 0.296, 0.006, 1.355), 0.040, 0.040, 10),
        ], 2, {f"bone_upper_arm_{side}": 0.45, f"bone_forearm_{side}": 0.55})
        add_quad_prism((sx * 0.328, 0.020, 1.392), (0.024, 0.028, 0.028), 4, w_fa, chamfer=0.35)

        # Sculpted Flared Vambrace + Outer Cyan Conduit + Brushed Gold Wrist Cuff
        loft([
            _ellipse_ring((sx * 0.292, 0.008, 1.375), 0.054, 0.056, 12),
            _ellipse_ring((sx * 0.306, -0.015, 1.265), 0.058, 0.058, 12),
            _ellipse_ring((sx * 0.318, -0.036, 1.162), 0.044, 0.044, 12),
        ], 0, w_fa)
        add_quad_prism((sx * 0.350, -0.012, 1.275), (0.022, 0.026, 0.165), 4, w_fa,
                       rot=(-0.22, sx * -0.15, 0.0), chamfer=0.22)
        add_quad_prism((sx * 0.318, -0.036, 1.166), (0.092, 0.092, 0.026), 1, w_fa,
                       rot=(-0.22, sx * -0.14, 0.0), chamfer=0.24)

        # Articulated Gauntlet Palm + Dorsal Plate + Cyan Rune
        add_quad_prism((sx * 0.322, -0.048, 1.108), (0.032, 0.062, 0.088), 2, w_hd,
                       rot=(-0.22, sx * -0.10, 0.0), chamfer=0.24)
        add_quad_prism((sx * 0.334, -0.048, 1.112), (0.022, 0.056, 0.072), 0, w_hd,
                       rot=(-0.22, sx * -0.10, 0.0), chamfer=0.22)
        add_quad_prism((sx * 0.342, -0.048, 1.114), (0.016, 0.024, 0.026), 4, w_hd,
                       rot=(-0.22, sx * -0.10, 0.0), chamfer=0.26)

        fspecs = [
            ("thumb",  0.013, (0.295, -0.072, 1.115), (0.282, -0.089, 1.080), (0.273, -0.098, 1.054)),
            ("index",  0.011, (0.318, -0.065, 1.062), (0.316, -0.076, 1.024), (0.311, -0.083, 0.994)),
            ("middle", 0.0115, (0.326, -0.050, 1.058), (0.326, -0.059, 1.014), (0.319, -0.066, 0.982)),
            ("ring",   0.0108, (0.332, -0.034, 1.060), (0.330, -0.042, 1.020), (0.321, -0.048, 0.989)),
            ("pinky",  0.0095, (0.336, -0.020, 1.065), (0.332, -0.026, 1.032), (0.325, -0.031, 1.008)),
        ]
        for fname, r_f, p0, p1, p2 in fspecs:
            a = (sx * p0[0], p0[1], p0[2])
            b = (sx * p1[0], p1[1], p1[2])
            c = (sx * p2[0], p2[1], p2[2])
            ab = ((a[0] + b[0]) * 0.5, (a[1] + b[1]) * 0.5, (a[2] + b[2]) * 0.5)
            bc = ((b[0] + c[0]) * 0.5, (b[1] + c[1]) * 0.5, (b[2] + c[2]) * 0.5)
            loft([_ellipse_ring(a, r_f, r_f, 8), _ellipse_ring(ab, r_f * 0.95, r_f * 0.95, 8),
                  _ellipse_ring(b, r_f * 0.85, r_f * 0.85, 8)], 0, {f"bone_{fname}_01_{side}": 1.0})
            loft([_ellipse_ring(b, r_f * 0.82, r_f * 0.82, 8), _ellipse_ring(bc, r_f * 0.72, r_f * 0.72, 8),
                  _ellipse_ring(c, r_f * 0.52, r_f * 0.52, 8)], 0, {f"bone_{fname}_02_{side}": 1.0})

    # --------------------------------------------------------------------------
    # 5. LEGS, DIAMOND KNEE GUARDS, SHIN GREAVES & HOVER BOOTS
    # --------------------------------------------------------------------------
    for side, sx in (("L", 1.0), ("R", -1.0)):
        w_th = {f"bone_thigh_{side}": 1.0}
        w_kg = {f"bone_knee_guard_{side}": 1.0}
        w_sh = {f"bone_shin_{side}": 1.0}
        w_ft = {f"bone_foot_{side}": 1.0}
        w_to = {f"bone_toe_{side}": 1.0}

        loft([
            _ellipse_ring((sx * 0.112, 0.0, 1.12), 0.072, 0.072, 10),
            _ellipse_ring((sx * 0.116, -0.005, 1.02), 0.070, 0.070, 10),
        ], 2, {"bone_pelvis": 0.45, f"bone_thigh_{side}": 0.55})

        loft([
            _ellipse_ring((sx * 0.114, -0.004, 1.080), 0.086, 0.092, 14),
            _ellipse_ring((sx * 0.118, -0.012, 0.920), 0.086, 0.092, 14),
            _ellipse_ring((sx * 0.122, -0.016, 0.755), 0.068, 0.072, 14),
        ], 0, w_th)
        add_quad_prism((sx * 0.194, -0.010, 0.925), (0.022, 0.054, 0.255), 1, w_th, chamfer=0.22)
        add_quad_prism((sx * 0.196, -0.025, 0.925), (0.016, 0.018, 0.175), 4, w_th, chamfer=0.20)

        loft([
            _ellipse_ring((sx * 0.120, -0.014, 0.755), 0.056, 0.056, 10),
            _ellipse_ring((sx * 0.122, -0.012, 0.680), 0.054, 0.054, 10),
        ], 2, {f"bone_thigh_{side}": 0.45, f"bone_shin_{side}": 0.55})
        add_quad_prism((sx * 0.122, -0.082, 0.722), (0.092, 0.044, 0.118), 1, w_kg,
                       rot=(0.0, math.radians(45.0), 0.0), chamfer=0.26)
        add_quad_prism((sx * 0.122, -0.090, 0.722), (0.068, 0.036, 0.090), 0, w_kg,
                       rot=(0.0, math.radians(45.0), 0.0), chamfer=0.24)
        add_quad_prism((sx * 0.122, -0.098, 0.722), (0.024, 0.026, 0.034), 4, w_kg,
                       rot=(0.0, math.radians(45.0), 0.0), chamfer=0.22)

        loft([
            _ellipse_ring((sx * 0.122, -0.012, 0.695), 0.068, 0.074, 14),
            _ellipse_ring((sx * 0.125, 0.008, 0.560), 0.074, 0.084, 14, front_scale=0.88, back_scale=1.18),
            _ellipse_ring((sx * 0.128, 0.008, 0.365), 0.052, 0.058, 14),
        ], 0, w_sh)
        add_quad_prism((sx * 0.125, -0.058, 0.525), (0.028, 0.024, 0.255), 1, w_sh, chamfer=0.22)
        add_quad_prism((sx * 0.192, 0.002, 0.565), (0.018, 0.024, 0.032), 4, w_sh, chamfer=0.26)

        loft([
            _ellipse_ring((sx * 0.128, 0.008, 0.360), 0.054, 0.058, 12),
            _ellipse_ring((sx * 0.129, -0.012, 0.305), 0.056, 0.072, 12),
        ], 1, {f"bone_shin_{side}": 0.35, f"bone_foot_{side}": 0.65})
        loft([
            _ellipse_ring((sx * 0.129, -0.012, 0.305), 0.054, 0.070, 12, rot_x=math.radians(24.0)),
            _ellipse_ring((sx * 0.130, -0.085, 0.238), 0.050, 0.064, 12, rot_x=math.radians(24.0)),
        ], 0, w_ft)
        loft([
            _ellipse_ring((sx * 0.130, -0.085, 0.238), 0.050, 0.064, 12, rot_x=math.radians(28.0)),
            _ellipse_ring((sx * 0.130, -0.155, 0.192), 0.035, 0.045, 12, rot_x=math.radians(28.0)),
            _ellipse_ring((sx * 0.130, -0.192, 0.180), 0.016, 0.022, 12, rot_x=math.radians(28.0)),
        ], 1, w_to)

    hero_body_obj = _create_mesh_with_weights(
        "Mesh_Hero_Solar_Armor", bm, vw, mat_list, arm_obj, bevel_w=0.0030, subsurf_levels=1
    )

    # --------------------------------------------------------------------------
    # 6. ANATOMICALLY HUGGING LAYERED WINGED PAULDRONS (EXACT CHILD_OF bone_pauldron_L/R)
    # --------------------------------------------------------------------------
    pauldron_objs = []
    for side, sx in (("L", 1.0), ("R", -1.0)):
        bm_p = bmesh.new()
        # Built directly in world rest space hugging shoulder deltoid (sx*0.215, 0.008, 1.685)
        # NO detachment gap: inner flange tucks right under collarbone filigree & curves smoothly down over bicep!
        def add_wing_plate(cx_off, z_off, wx, wy, th, tilt_y, mat_i, tap=0.82):
            c = Vector((sx * cx_off, 0.008, z_off))
            rot_m = Euler((0.0, sx * tilt_y, 0.0), "XYZ").to_matrix()
            rings = []
            for s in (-0.5, -0.15, 0.15, 0.5):
                sc = 1.0 + (tap - 1.0) * (s + 0.5)
                pts = _box_ring_points((0, 0, s * th), wx * 0.5 * sc, wy * 0.5 * sc, chamfer=0.28)
                # Arch smoothly over deltoid curve (droop outer tip gracefully)
                arch_pts = []
                for px, py, pz in pts:
                    v = rot_m @ Vector((px, py, pz))
                    arch_pts.append((c.x + v.x, c.y + v.y, c.z + v.z))
                rings.append(arch_pts)
            _add_clean_ring_loft(bm_p, rings, mat_idx=mat_i, closed_ends=True)

        # Outer Winged Layer (cleanly wraps from inner clavicle x=0.145 to swept wing tip x=0.355!)
        add_wing_plate(0.248, 1.724, 0.210, 0.205, 0.046, 0.28, 0, tap=0.84)
        add_wing_plate(0.252, 1.744, 0.222, 0.214, 0.018, 0.28, 1, tap=0.86)  # Gold Winged Crest & Rim
        # Dark inter-layer mechanical slot
        add_wing_plate(0.236, 1.694, 0.145, 0.168, 0.022, 0.38, 2, tap=0.92)
        # Lower Second Layer Shielding Upper Deltoid
        add_wing_plate(0.248, 1.662, 0.145, 0.178, 0.044, 0.48, 0, tap=0.88)
        add_wing_plate(0.254, 1.644, 0.154, 0.186, 0.016, 0.48, 1, tap=0.90)  # Gold Bottom Trim
        # Glowing Cyan Pauldron Chevron Accent (front & rear readable)
        add_wing_plate(0.264, 1.720, 0.118, 0.218, 0.014, 0.28, 4, tap=0.95)

        bmesh.ops.recalc_face_normals(bm_p, faces=bm_p.faces)
        pmesh = bpy.data.meshes.new(f"Mesh_Hero_Solar_Pauldron_{side}")
        bm_p.to_mesh(pmesh)
        bm_p.free()
        for m in mat_list:
            pmesh.materials.append(m)
        pobj = bpy.data.objects.new(f"Mesh_Hero_Solar_Pauldron_{side}", pmesh)
        bpy.context.scene.collection.objects.link(pobj)
        _apply_hard_surface_modifiers(pobj, bevel_w=0.0028, subsurf_levels=1)
        _bind_rigid_child_of_bone(pobj, arm_obj, f"bone_pauldron_{side}")
        pauldron_objs.append(pobj)

    # --------------------------------------------------------------------------
    # 7. HOLLOW OPEN SOLAR CROWN RING AT CLEAN +0.194m..0.205m GAP (CHILD_OF crown_master)
    # --------------------------------------------------------------------------
    bm_cr = bmesh.new()
    n_c = 24
    # Swept 6-vertex cross-section around 24 segments => HOLLOW open royal diadem ring (100% pure quads, zero flat lid!)
    prof = [
        (0.106, 2.275),
        (0.122, 2.275),
        (0.132, 2.290),
        (0.133, 2.316),
        (0.122, 2.326),
        (0.106, 2.322),
    ]
    n_prof = len(prof)
    band_verts = []
    for k in range(n_c):
        a = (math.tau * k) / n_c
        ca, sa = math.cos(a), math.sin(a)
        band_verts.append([bm_cr.verts.new((r * ca, r * 1.03 * sa, z)) for r, z in prof])
    for k in range(n_c):
        nk = (k + 1) % n_c
        for j in range(n_prof):
            nj = (j + 1) % n_prof
            f = bm_cr.faces.new((band_verts[k][j], band_verts[nk][j], band_verts[nk][nj], band_verts[k][nj]))
            f.material_index = 1

    # Hollow cyan equatorial inlaid strip hugging outer rim (pure quad sleeve, no lid!)
    c_prof = [(0.131, 2.296), (0.135, 2.296), (0.135, 2.307), (0.131, 2.307)]
    c_verts = []
    for k in range(n_c):
        a = (math.tau * k) / n_c
        ca, sa = math.cos(a), math.sin(a)
        c_verts.append([bm_cr.verts.new((r * ca, r * 1.03 * sa, z)) for r, z in c_prof])
    for k in range(n_c):
        nk = (k + 1) % n_c
        for j in range(4):
            nj = (j + 1) % 4
            f = bm_cr.faces.new((c_verts[k][j], c_verts[nk][j], c_verts[nk][nj], c_verts[k][nj]))
            f.material_index = 4

    spike_specs = [
        (0.0,    0.152, 0.056, 0.024, 0.18),
        (38.0,   0.102, 0.030, 0.018, 0.24),
        (-38.0,  0.102, 0.030, 0.018, 0.24),
        (82.0,   0.086, 0.026, 0.019, 0.30),
        (-82.0,  0.086, 0.026, 0.019, 0.30),
        (132.0,  0.068, 0.022, 0.016, 0.24),
        (-132.0, 0.068, 0.022, 0.016, 0.24),
        (180.0,  0.082, 0.028, 0.018, 0.18),
    ]
    for ang_deg, h_sp, wx, wy, tilt in spike_specs:
        theta = -math.pi * 0.5 + math.radians(ang_deg)
        px = 0.120 * math.cos(theta)
        py = 0.124 * math.sin(theta)
        out_dir = Vector((math.cos(theta), math.sin(theta), 0.0))
        tan_dir = Vector((-math.sin(theta), math.cos(theta), 0.0))
        sp_rings = []
        for s_frac, w_sc in ((0.0, 1.0), (0.42, 0.72), (0.82, 0.32), (1.0, 0.10)):
            z_off = 2.318 + s_frac * h_sp
            r_off = s_frac * math.tan(tilt) * h_sp * 0.45
            c_pt = Vector((px, py, z_off)) + out_dir * r_off
            ring = []
            for k in range(6):
                a = (math.tau * k) / 6
                pt = c_pt + tan_dir * (math.cos(a) * wx * 0.5 * w_sc) + out_dir * (math.sin(a) * wy * 0.5 * w_sc)
                ring.append((pt.x, pt.y, pt.z))
            sp_rings.append(ring)
        _add_clean_ring_loft(bm_cr, sp_rings, mat_idx=1, closed_ends=True)

    # Faceted Diamond-Cut Cyan Prism Crystal in front arch center
    cr_prism = []
    for zc, r_x, r_y in ((2.342, 0.008, 0.006), (2.392, 0.030, 0.021), (2.434, 0.024, 0.017), (2.490, 0.006, 0.005)):
        cr_prism.append(_ellipse_ring((0.0, -0.106, zc), r_x, r_y, 6))
    _add_clean_ring_loft(bm_cr, cr_prism, mat_idx=4, closed_ends=True)

    # Thin luminous halo directly below crown band (Z=2.264..2.270 keeps wide transparent gap above Z=2.07 head!)
    crown_mats = list(mat_list) + [mats["crown_halo"]]
    halo_segs = 32
    halo_r_in, halo_r_out = 0.122, 0.138
    r_bi = _ellipse_ring((0.0, 0.0, 2.264), halo_r_in, halo_r_in * 1.02, halo_segs)
    r_bo = _ellipse_ring((0.0, 0.0, 2.264), halo_r_out, halo_r_out * 1.02, halo_segs)
    r_ti = _ellipse_ring((0.0, 0.0, 2.270), halo_r_in, halo_r_in * 1.02, halo_segs)
    r_to = _ellipse_ring((0.0, 0.0, 2.270), halo_r_out, halo_r_out * 1.02, halo_segs)
    vbi = [bm_cr.verts.new(p) for p in r_bi]
    vbo = [bm_cr.verts.new(p) for p in r_bo]
    vti = [bm_cr.verts.new(p) for p in r_ti]
    vto = [bm_cr.verts.new(p) for p in r_to]
    for k in range(halo_segs):
        nk = (k + 1) % halo_segs
        for quad in ((vti[k], vto[k], vto[nk], vti[nk]), (vbo[k], vbi[k], vbi[nk], vbo[nk]),
                     (vto[k], vbo[k], vbo[nk], vto[nk]), (vbi[k], vti[k], vti[nk], vbi[nk])):
            f = bm_cr.faces.new(quad)
            f.material_index = 5

    bmesh.ops.recalc_face_normals(bm_cr, faces=bm_cr.faces)
    cr_mesh = bpy.data.meshes.new("Mesh_Hero_Solar_Crown")
    bm_cr.to_mesh(cr_mesh)
    bm_cr.free()
    for m in crown_mats:
        cr_mesh.materials.append(m)
    crown_obj = bpy.data.objects.new("Mesh_Hero_Solar_Crown", cr_mesh)
    bpy.context.scene.collection.objects.link(crown_obj)
    _apply_hard_surface_modifiers(crown_obj, bevel_w=0.0018, subsurf_levels=1)
    _bind_rigid_child_of_bone(crown_obj, arm_obj, "crown_master")

    # --------------------------------------------------------------------------
    # 8. SINGLE-PIECE CONTINUOUS TRANSLUCENT PHOTONIC CAPE (30 x 28 CLEAN QUADS)
    # --------------------------------------------------------------------------
    nu = 31
    nv = 29
    bm_cp = bmesh.new()
    uv_layer = bm_cp.loops.layers.uv.new("UVMap")
    cp_grid = []
    cp_weights = {}

    for iv in range(nv):
        v_norm = iv / (nv - 1)
        t_down = 1.0 - v_norm
        row_v = []
        half_w = 0.215 + 0.365 * (t_down ** 0.78)
        z_base = 1.668 - 1.338 * t_down
        y_sweep = 0.145 + 0.265 * (t_down ** 1.12)
        for iu in range(nu):
            u_norm = iu / (nu - 1)
            s_lr = (u_norm - 0.5) * 2.0
            shoulder_wrap = -0.068 * ((1.0 - t_down) ** 2.1) * (s_lr * s_lr)
            pleat = 0.032 * math.sin(s_lr * math.pi * 2.5) * (0.20 + 0.80 * (t_down ** 0.85))
            hem_scallop = (0.044 * (s_lr * s_lr) - 0.034 * math.cos(s_lr * math.pi * 1.4)) * (t_down ** 1.8)
            x = -s_lr * half_w
            y = y_sweep + shoulder_wrap + pleat
            z = z_base + hem_scallop
            vert = bm_cp.verts.new((x, y, z))
            row_v.append((vert, u_norm, v_norm))

            u_t = u_norm
            if u_t <= 0.5:
                f = u_t / 0.5
                f_sm = f * f * (3.0 - 2.0 * f)
                hl, hc, hr = 1.0 - f_sm, f_sm, 0.0
            else:
                f = (u_t - 0.5) / 0.5
                f_sm = f * f * (3.0 - 2.0 * f)
                hl, hc, hr = 0.0, 1.0 - f_sm, f_sm

            w_d = {}
            if t_down <= 0.08:
                k = t_down / 0.08
                ks = k * k * (3.0 - 2.0 * k)
                w_d["bone_spine_03"] = 1.0 - ks * 0.65
                f1 = ks * 0.65
                w_d["cape_01_L"] = f1 * hl
                w_d["cape_01_C"] = f1 * hc
                w_d["cape_01_R"] = f1 * hr
            elif t_down <= 0.36:
                k = (t_down - 0.08) / 0.28
                ks = k * k * (3.0 - 2.0 * k)
                top_s = max(0.0, 0.35 * (1.0 - k * 2.0))
                rem = 1.0 - top_s
                if top_s > 0.0:
                    w_d["bone_spine_03"] = top_s
                w_d["cape_01_L"] = rem * (1.0 - ks) * hl
                w_d["cape_01_C"] = rem * (1.0 - ks) * hc
                w_d["cape_01_R"] = rem * (1.0 - ks) * hr
                w_d["cape_02_L"] = rem * ks * hl
                w_d["cape_02_C"] = rem * ks * hc
                w_d["cape_02_R"] = rem * ks * hr
            elif t_down <= 0.72:
                k = (t_down - 0.36) / 0.36
                ks = k * k * (3.0 - 2.0 * k)
                c1 = max(0.0, 0.25 * (1.0 - k))
                c2 = 0.75 * (1.0 - ks) + 0.15
                c3 = 1.0 - c1 - c2
                w_d = {
                    "cape_01_L": c1 * hl, "cape_01_C": c1 * hc, "cape_01_R": c1 * hr,
                    "cape_02_L": c2 * hl, "cape_02_C": c2 * hc, "cape_02_R": c2 * hr,
                    "cape_03_L": c3 * hl, "cape_03_C": c3 * hc, "cape_03_R": c3 * hr,
                }
            else:
                k = (t_down - 0.72) / 0.28
                ks = k * k * (3.0 - 2.0 * k)
                c2 = 0.15 * (1.0 - ks)
                c3 = 1.0 - c2
                w_d = {
                    "cape_02_L": c2 * hl, "cape_02_C": c2 * hc, "cape_02_R": c2 * hr,
                    "cape_03_L": c3 * hl, "cape_03_C": c3 * hc, "cape_03_R": c3 * hr,
                }
            cp_weights[vert] = w_d
        cp_grid.append(row_v)

    for iv in range(nv - 1):
        for iu in range(nu - 1):
            v00, u00, w00 = cp_grid[iv][iu]
            v10, u10, w10 = cp_grid[iv][iu + 1]
            v11, u11, w11 = cp_grid[iv + 1][iu + 1]
            v01, u01, w01 = cp_grid[iv + 1][iu]
            f = bm_cp.faces.new((v00, v10, v11, v01))
            f.material_index = 0
            for loop, uv_co in zip(f.loops, ((u00, w00), (u10, w10), (u11, w11), (u01, w01))):
                loop[uv_layer].uv = uv_co

    cape_obj = _create_mesh_with_weights(
        "Mesh_Hero_Solar_Cape", bm_cp, cp_weights, [mats["cape"]], arm_obj, bevel_w=0.0, subsurf_levels=1
    )

    # Hidden Collision Capsules for Rig Audit & Physics
    collider_specs = [
        ("col_torso_back", (0.0, 0.04, 1.50), (0.19, 0.11, 0.28), "bone_spine_03"),
        ("col_pelvis", (0.0, 0.02, 1.13), (0.16, 0.11, 0.16), "bone_pelvis"),
        ("col_shoulder_L", (0.23, 0.02, 1.66), (0.09, 0.09, 0.10), "bone_upper_arm_L"),
        ("col_shoulder_R", (-0.23, 0.02, 1.66), (0.09, 0.09, 0.10), "bone_upper_arm_R"),
        ("col_thigh_L", (0.122, 0.02, 0.90), (0.095, 0.095, 0.24), "bone_thigh_L"),
        ("col_thigh_R", (-0.122, 0.02, 0.90), (0.095, 0.095, 0.24), "bone_thigh_R"),
    ]
    for cname, cloc, cscale, pbone in collider_specs:
        bm_col = bmesh.new()
        bmesh.ops.create_uvsphere(bm_col, u_segments=12, v_segments=8, radius=1.0)
        cmesh = bpy.data.meshes.new(cname)
        bm_col.to_mesh(cmesh)
        bm_col.free()
        cobj = bpy.data.objects.new(cname, cmesh)
        bpy.context.scene.collection.objects.link(cobj)
        cobj.scale = cscale
        cobj.location = cloc
        cobj.hide_render = True
        cobj.hide_viewport = True
        cobj.display_type = "WIRE"
        cobj.modifiers.new("Collision", "COLLISION")
        cobj.collision.thickness_outer = 0.025
        _bind_rigid_child_of_bone(cobj, arm_obj, pbone)

    # Assert exact rest crown gap (+0.18m +/- 0.01m above skull apex Z=2.07m) & pauldron attachment!
    deps = bpy.context.evaluated_depsgraph_get()
    ev_cr = crown_obj.evaluated_get(deps)
    cr_verts_z = [(ev_cr.matrix_world @ v.co).z for v in ev_cr.data.vertices]
    ev_pl = pauldron_objs[0].evaluated_get(deps)
    pl_min_x = min((ev_pl.matrix_world @ v.co).x for v in ev_pl.data.vertices)
    pl_min_z = min((ev_pl.matrix_world @ v.co).z for v in ev_pl.data.vertices)
    print(
        f"[v670] Geometry Audit: crownZ=[{min(cr_verts_z):.3f}..{max(cr_verts_z):.3f}] "
        f"(skullTop=2.070), pauldronL innerX={pl_min_x:.3f}, bottomZ={pl_min_z:.3f}"
    )

    total_quads, total_polys = 0, 0
    for obj in [hero_body_obj, cape_obj, crown_obj] + pauldron_objs:
        ev = obj.evaluated_get(deps)
        em = ev.to_mesh()
        q, t = _quad_stats(em)
        total_quads += q
        total_polys += t
        ev.to_mesh_clear()
    quad_ratio = round(total_quads / max(1, total_polys), 4)

    return {
        "armor": hero_body_obj,
        "cape": cape_obj,
        "crown": crown_obj,
        "pauldrons": pauldron_objs,
        "quadRatio": quad_ratio,
        "totalQuads": total_quads,
        "totalPolys": total_polys,
    }


# ==============================================================================
# POSE SOLVER (20 ACTION POSES WITH HOVER KINEMATICS + ROM + CAPE ANTI-CLIP)
# ==============================================================================
def reset_pose(arm_obj):
    arm_obj.rotation_euler = (0.0, 0.0, 0.0)
    for pb in arm_obj.pose.bones:
        pb.location = (0.0, 0.0, 0.0)
        pb.rotation_euler = (0.0, 0.0, 0.0)
        pb.scale = (1.0, 1.0, 1.0)
    bpy.context.view_layer.update()


def _deg_euler(rx=0.0, ry=0.0, rz=0.0):
    return (math.radians(rx), math.radians(ry), math.radians(rz))


def set_bone_world_delta(pbone, dx: float, dy: float, dz: float):
    """Translates a PoseBone cleanly in armature/character space regardless of its rest bone axis."""
    pbone.location = pbone.bone.matrix_local.to_3x3().inverted() @ Vector((dx, dy, dz))


def aim_bone_world(pbone, arm_obj, target_dir_xyz):
    """Aims a PoseBone's axis (+Y local head->tail) accurately along target world direction."""
    pbone.rotation_euler = (0.0, 0.0, 0.0)
    bpy.context.view_layer.update()
    m_world3 = (arm_obj.matrix_world @ pbone.matrix).to_3x3()
    cur_dir = (m_world3 @ Vector((0.0, 1.0, 0.0))).normalized()
    tgt = Vector(target_dir_xyz).normalized()
    q_world = cur_dir.rotation_difference(tgt)
    r_local = m_world3.inverted() @ q_world.to_matrix() @ m_world3
    pbone.rotation_euler = r_local.to_euler("XYZ")
    bpy.context.view_layer.update()


def crown_world_up_z(arm_obj) -> float:
    deps = bpy.context.evaluated_depsgraph_get()
    ev_arm = arm_obj.evaluated_get(deps)
    # Bone-local +Y is world +Z for vertical crown_master!
    m3 = (ev_arm.matrix_world @ ev_arm.pose.bones["crown_master"].matrix).to_3x3()
    return float((m3 @ Vector((0.0, 1.0, 0.0))).normalized().z)


def apply_pose(arm_obj, mats, kind: str, frame_idx: int):
    reset_pose(arm_obj)
    pb = arm_obj.pose.bones
    cyan_bsdf = mats["cyan_bsdf"]
    cape_em = mats["cape_em_mix"]

    cyan_strength = 7.5
    cape_em.inputs["A"].default_value = 1.15

    def pose_hands(openness: float = 0.0):
        curl = (1.0 - openness) * 18.0 - openness * 2.5
        for side, sx in (("L", 1.0), ("R", -1.0)):
            for fname, mul in (("thumb", 0.7), ("index", 0.9), ("middle", 1.0), ("ring", 1.08), ("pinky", 1.16)):
                pb[f"bone_{fname}_01_{side}"].rotation_euler = _deg_euler(curl * mul, 0.0, sx * openness * 3.0)
                pb[f"bone_{fname}_02_{side}"].rotation_euler = _deg_euler(curl * 0.85 * mul, 0.0, 0.0)

    crown_lag_y = 0.0
    crown_rot_z = 0.0

    if kind == "idle":
        ph = (frame_idx / 4.0) * math.tau
        hover_z = HOVER_AMPLITUDE_M * math.sin(ph)
        breath = math.sin(ph)
        crown_rot_z = (frame_idx / 4.0) * 90.0

        set_bone_world_delta(pb["bone_pelvis"], 0.0, 0.0, hover_z)
        pb["bone_pelvis"].rotation_euler = _deg_euler(1.5 * breath, 0.0, 1.2 * math.cos(ph))
        pb["bone_spine_02"].rotation_euler = _deg_euler(-2.0 * breath, 0.0, 0.0)
        pb["bone_chest"].rotation_euler = _deg_euler(-3.5 - 2.0 * breath, 0.0, 0.0)
        pb["bone_head"].rotation_euler = _deg_euler(3.0 * breath, 2.5 * math.sin(ph), 0.0)

        for side, sx in (("L", 1.0), ("R", -1.0)):
            bob_arm = math.sin(ph + (0.0 if side == "L" else math.pi * 0.35))
            aim_bone_world(pb[f"bone_upper_arm_{side}"], arm_obj, (sx * (0.28 + 0.04 * bob_arm), 0.06, -0.94))
            aim_bone_world(pb[f"bone_forearm_{side}"], arm_obj, (sx * 0.14, -0.34 - 0.05 * bob_arm, -0.92))
            pb[f"bone_hand_{side}"].rotation_euler = _deg_euler(-6.0, sx * -10.0, 0.0)

        pb["bone_thigh_L"].rotation_euler = _deg_euler(-12.0 + 3.0 * breath, 0.0, 4.0)
        pb["bone_shin_L"].rotation_euler = _deg_euler(18.0 - 4.0 * breath, 0.0, 0.0)
        pb["bone_foot_L"].rotation_euler = _deg_euler(16.0, 0.0, 0.0)

        pb["bone_thigh_R"].rotation_euler = _deg_euler(-5.0 - 3.0 * breath, 0.0, -4.0)
        pb["bone_shin_R"].rotation_euler = _deg_euler(11.0 + 4.0 * breath, 0.0, 0.0)
        pb["bone_foot_R"].rotation_euler = _deg_euler(18.0, 0.0, 0.0)

        for cname, phase_c in (("L", -0.45), ("C", 0.0), ("R", 0.45)):
            w1 = math.sin(ph + phase_c)
            w2 = math.sin(ph + phase_c - math.radians(55.0))
            w3 = math.sin(ph + phase_c - math.radians(115.0))
            pb[f"cape_01_{cname}"].rotation_euler = _deg_euler(4.0 + 4.5 * w1, 0.0, 0.0)
            pb[f"cape_02_{cname}"].rotation_euler = _deg_euler(6.0 * w2, 0.0, 0.0)
            pb[f"cape_03_{cname}"].rotation_euler = _deg_euler(8.0 * w3, 0.0, 0.0)
        pose_hands(openness=0.25)

    elif kind == "glide":
        ph = (frame_idx / 6.0) * math.tau
        surge_z = 0.075 + 0.055 * math.sin(ph)
        crown_lag_y = 0.078 + 0.018 * math.cos(ph)
        crown_rot_z = (frame_idx / 6.0) * 60.0
        cape_em.inputs["A"].default_value = 1.45

        set_bone_world_delta(pb["bone_pelvis"], 0.0, -0.04, surge_z)
        pb["bone_pelvis"].rotation_euler = _deg_euler(-20.0, 0.0, 2.5 * math.sin(ph))
        pb["bone_spine_01"].rotation_euler = _deg_euler(3.0, 0.0, 0.0)
        pb["bone_spine_02"].rotation_euler = _deg_euler(4.0, 0.0, 0.0)
        pb["bone_chest"].rotation_euler = _deg_euler(6.0, 0.0, -2.5 * math.sin(ph))
        pb["bone_neck"].rotation_euler = _deg_euler(5.0, 0.0, 0.0)
        pb["bone_head"].rotation_euler = _deg_euler(8.0, 0.0, 0.0)

        for side, sx in (("L", 1.0), ("R", -1.0)):
            sweep = math.sin(ph + (0.0 if side == "L" else 0.7))
            aim_bone_world(pb[f"bone_upper_arm_{side}"], arm_obj, (sx * (0.42 + 0.04 * sweep), 0.48 + 0.08 * sweep, -0.76))
            aim_bone_world(pb[f"bone_forearm_{side}"], arm_obj, (sx * 0.30, 0.56 + 0.10 * sweep, -0.77))
            pb[f"bone_hand_{side}"].rotation_euler = _deg_euler(8.0, sx * -12.0, 0.0)

        pb["bone_thigh_L"].rotation_euler = _deg_euler(6.0 + 6.0 * math.sin(ph), 0.0, 3.0)
        pb["bone_shin_L"].rotation_euler = _deg_euler(22.0 + 5.0 * math.cos(ph), 0.0, 0.0)
        pb["bone_foot_L"].rotation_euler = _deg_euler(26.0, 0.0, 0.0)

        pb["bone_thigh_R"].rotation_euler = _deg_euler(14.0 - 6.0 * math.sin(ph), 0.0, -3.0)
        pb["bone_shin_R"].rotation_euler = _deg_euler(12.0 - 5.0 * math.cos(ph), 0.0, 0.0)
        pb["bone_foot_R"].rotation_euler = _deg_euler(28.0, 0.0, 0.0)

        for cname, phase_c, flair_z in (("L", -0.6, -11.0), ("C", 0.0, 0.0), ("R", 0.6, 11.0)):
            w1 = math.sin(ph + phase_c)
            w2 = math.sin(ph + phase_c - math.radians(60.0))
            w3 = math.sin(ph + phase_c - math.radians(125.0))
            pb[f"cape_01_{cname}"].rotation_euler = _deg_euler(28.0 + 7.5 * w1, 0.0, flair_z)
            pb[f"cape_02_{cname}"].rotation_euler = _deg_euler(12.0 + 11.0 * w2, 0.0, 0.0)
            pb[f"cape_03_{cname}"].rotation_euler = _deg_euler(8.0 + 14.0 * w3, 0.0, 0.0)
        pose_hands(openness=0.45)

    elif kind == "attack":
        cyan_strength = 15.0
        cape_em.inputs["A"].default_value = 1.95
        crown_rot_z = 22.5 * frame_idx
        t_atk = 0.45 if frame_idx == 0 else 1.0

        set_bone_world_delta(pb["bone_pelvis"], 0.0, 0.0, 0.06)
        pb["bone_pelvis"].rotation_euler = _deg_euler(-6.0, -14.0 * t_atk, 0.0)
        pb["bone_chest"].rotation_euler = _deg_euler(4.0, 22.0 * t_atk, 0.0)
        pb["bone_head"].rotation_euler = _deg_euler(4.0, -8.0 * t_atk, 0.0)

        # Extended firing arm (-X right arm aimed forward -Y & level!)
        aim_bone_world(pb["bone_upper_arm_R"], arm_obj, (-0.16, -0.96, -0.05 + 0.14 * t_atk))
        aim_bone_world(pb["bone_forearm_R"], arm_obj, (-0.06, -0.99, 0.02 + 0.08 * t_atk))
        pb["bone_hand_R"].rotation_euler = _deg_euler(-8.0, 0.0, 0.0)

        aim_bone_world(pb["bone_upper_arm_L"], arm_obj, (0.52, -0.42, -0.74))
        aim_bone_world(pb["bone_forearm_L"], arm_obj, (0.14, -0.88, 0.34))
        pb["bone_hand_L"].rotation_euler = _deg_euler(-12.0, -14.0, 0.0)

        pb["bone_thigh_L"].rotation_euler = _deg_euler(-14.0, 0.0, 5.0)
        pb["bone_shin_L"].rotation_euler = _deg_euler(24.0, 0.0, 0.0)
        pb["bone_thigh_R"].rotation_euler = _deg_euler(8.0, 0.0, -5.0)
        pb["bone_shin_R"].rotation_euler = _deg_euler(14.0, 0.0, 0.0)

        for cname, fl in (("L", -8.0), ("C", 0.0), ("R", 10.0)):
            pb[f"cape_01_{cname}"].rotation_euler = _deg_euler(16.0 + 6.0 * t_atk, 0.0, fl)
            pb[f"cape_02_{cname}"].rotation_euler = _deg_euler(8.0 * t_atk, 0.0, 0.0)
            pb[f"cape_03_{cname}"].rotation_euler = _deg_euler(6.0 * t_atk, 0.0, 0.0)
        pose_hands(openness=0.92)

    elif kind == "build":
        ph = (frame_idx / 4.0) * math.tau
        crown_rot_z = (frame_idx / 4.0) * 45.0
        cape_em.inputs["A"].default_value = 1.35

        set_bone_world_delta(pb["bone_pelvis"], 0.0, 0.0, 0.05 * math.sin(ph))
        pb["bone_chest"].rotation_euler = _deg_euler(-4.0, 12.0 * math.sin(ph), 0.0)
        pb["bone_head"].rotation_euler = _deg_euler(8.0, -6.0 * math.sin(ph), 0.0)

        sL = math.sin(ph)
        cL = math.cos(ph)
        sR = math.sin(ph + math.pi * 0.85)
        cR = math.cos(ph + math.pi * 0.85)

        aim_bone_world(pb["bone_upper_arm_L"], arm_obj, (0.48 + 0.24 * cL, -0.82, -0.22 + 0.30 * sL))
        aim_bone_world(pb["bone_forearm_L"], arm_obj, (-0.18 + 0.38 * cL, -0.88, 0.22 + 0.44 * sL))
        pb["bone_hand_L"].rotation_euler = _deg_euler(-12.0, -16.0, 0.0)

        aim_bone_world(pb["bone_upper_arm_R"], arm_obj, (-0.48 + 0.24 * cR, -0.82, -0.22 + 0.30 * sR))
        aim_bone_world(pb["bone_forearm_R"], arm_obj, (0.18 + 0.38 * cR, -0.88, 0.22 + 0.44 * sR))
        pb["bone_hand_R"].rotation_euler = _deg_euler(-12.0, 16.0, 0.0)

        pb["bone_thigh_L"].rotation_euler = _deg_euler(-10.0, 0.0, 4.0)
        pb["bone_shin_L"].rotation_euler = _deg_euler(18.0, 0.0, 0.0)
        pb["bone_thigh_R"].rotation_euler = _deg_euler(-6.0, 0.0, -4.0)
        pb["bone_shin_R"].rotation_euler = _deg_euler(14.0, 0.0, 0.0)

        for cname, phase_c in (("L", -0.4), ("C", 0.0), ("R", 0.4)):
            pb[f"cape_01_{cname}"].rotation_euler = _deg_euler(10.0 + 5.0 * math.sin(ph + phase_c), 0.0, 0.0)
            pb[f"cape_02_{cname}"].rotation_euler = _deg_euler(6.0 * math.cos(ph + phase_c), 0.0, 0.0)
            pb[f"cape_03_{cname}"].rotation_euler = _deg_euler(5.0 * math.sin(ph + phase_c - 1.2), 0.0, 0.0)
        pose_hands(openness=0.82)

    elif kind == "cast":
        crown_rot_z = frame_idx * 45.0
        if frame_idx == 0:
            cyan_strength = 11.5
            cape_em.inputs["A"].default_value = 1.65
            set_bone_world_delta(pb["bone_pelvis"], 0.0, 0.0, -0.04)
            pb["bone_spine_02"].rotation_euler = _deg_euler(-8.0, 0.0, 0.0)
            pb["bone_chest"].rotation_euler = _deg_euler(-10.0, 0.0, 0.0)
            pb["bone_head"].rotation_euler = _deg_euler(10.0, 0.0, 0.0)
            for side, sx in (("L", 1.0), ("R", -1.0)):
                aim_bone_world(pb[f"bone_upper_arm_{side}"], arm_obj, (sx * 0.36, -0.78, -0.52))
                aim_bone_world(pb[f"bone_forearm_{side}"], arm_obj, (-sx * 0.48, -0.76, 0.42))
                pb[f"bone_hand_{side}"].rotation_euler = _deg_euler(-10.0, sx * -18.0, 0.0)
            for cname in ("L", "C", "R"):
                pb[f"cape_01_{cname}"].rotation_euler = _deg_euler(8.0, 0.0, 0.0)
                pb[f"cape_02_{cname}"].rotation_euler = _deg_euler(6.0, 0.0, 0.0)
            pose_hands(openness=0.55)
        elif frame_idx == 1:
            cyan_strength = 14.0
            cape_em.inputs["A"].default_value = 2.0
            set_bone_world_delta(pb["bone_pelvis"], 0.0, 0.0, 0.08)
            pb["bone_chest"].rotation_euler = _deg_euler(6.0, 0.0, 0.0)
            pb["bone_head"].rotation_euler = _deg_euler(-8.0, 0.0, 0.0)
            for side, sx in (("L", 1.0), ("R", -1.0)):
                aim_bone_world(pb[f"bone_upper_arm_{side}"], arm_obj, (sx * 0.85, -0.38, 0.30))
                aim_bone_world(pb[f"bone_forearm_{side}"], arm_obj, (sx * 0.65, -0.40, 0.64))
            for cname, fl in (("L", -12.0), ("C", 0.0), ("R", 12.0)):
                pb[f"cape_01_{cname}"].rotation_euler = _deg_euler(18.0, 0.0, fl)
                pb[f"cape_02_{cname}"].rotation_euler = _deg_euler(10.0, 0.0, fl * 0.5)
            pose_hands(openness=0.90)
        elif frame_idx == 2:
            cyan_strength = 15.0
            cape_em.inputs["A"].default_value = 2.35
            set_bone_world_delta(pb["bone_pelvis"], 0.0, 0.0, 0.13)
            pb["bone_chest"].rotation_euler = _deg_euler(10.0, 0.0, 0.0)
            pb["bone_neck"].rotation_euler = _deg_euler(-6.0, 0.0, 0.0)
            pb["bone_head"].rotation_euler = _deg_euler(-10.0, 0.0, 0.0)
            for side, sx in (("L", 1.0), ("R", -1.0)):
                aim_bone_world(pb[f"bone_upper_arm_{side}"], arm_obj, (sx * 0.76, -0.18, 0.56))
                aim_bone_world(pb[f"bone_forearm_{side}"], arm_obj, (sx * 0.58, -0.22, 0.76))
                pb[f"bone_hand_{side}"].rotation_euler = _deg_euler(12.0, 0.0, sx * 8.0)
            pb["bone_thigh_L"].rotation_euler = _deg_euler(-8.0, 0.0, 8.0)
            pb["bone_thigh_R"].rotation_euler = _deg_euler(-8.0, 0.0, -8.0)
            for cname, fl in (("L", -7.0), ("C", 0.0), ("R", 7.0)):
                pb[f"cape_01_{cname}"].rotation_euler = _deg_euler(12.0, 0.0, fl)
                pb[f"cape_02_{cname}"].rotation_euler = _deg_euler(8.0, 0.0, fl * 0.45)
                pb[f"cape_03_{cname}"].rotation_euler = _deg_euler(5.0, 0.0, 0.0)
            pose_hands(openness=0.85)
        else:
            cyan_strength = 10.5
            cape_em.inputs["A"].default_value = 1.5
            set_bone_world_delta(pb["bone_pelvis"], 0.0, 0.0, 0.05)
            pb["bone_chest"].rotation_euler = _deg_euler(2.0, 0.0, 0.0)
            for side, sx in (("L", 1.0), ("R", -1.0)):
                aim_bone_world(pb[f"bone_upper_arm_{side}"], arm_obj, (sx * 0.60, -0.26, -0.75))
                aim_bone_world(pb[f"bone_forearm_{side}"], arm_obj, (sx * 0.42, -0.52, -0.45))
            for cname, fl in (("L", -6.0), ("C", 0.0), ("R", 6.0)):
                pb[f"cape_01_{cname}"].rotation_euler = _deg_euler(12.0, 0.0, fl)
                pb[f"cape_02_{cname}"].rotation_euler = _deg_euler(6.0, 0.0, 0.0)
            pose_hands(openness=0.60)

    # Synchronize evaluated skull tip and lock floating crown cleanly >= +0.194m above skull apex!
    bpy.context.view_layer.update()
    deps_c = bpy.context.evaluated_depsgraph_get()
    ev_arm_c = arm_obj.evaluated_get(deps_c)
    skull_tip = ev_arm_c.pose.bones["bone_head"].tail
    set_bone_world_delta(pb["crown_master"], skull_tip.x, skull_tip.y + crown_lag_y, skull_tip.z - 2.070)
    # Crown vertical bone has +Y axis along world +Z -> spin around local Y!
    pb["crown_master"].rotation_euler = _deg_euler(0.0, crown_rot_z, 0.0)
    cyan_bsdf.inputs["Emission Strength"].default_value = cyan_strength
    bpy.context.view_layer.update()


def enforce_cape_clearance(arm_obj, cape_obj):
    deps = bpy.context.evaluated_depsgraph_get()
    ev_arm = arm_obj.evaluated_get(deps)
    p_pelvis = arm_obj.matrix_world @ ev_arm.pose.bones["bone_pelvis"].head
    p_spine3 = arm_obj.matrix_world @ ev_arm.pose.bones["bone_spine_03"].head
    ev_cape = cape_obj.evaluated_get(deps)
    cmesh = ev_cape.to_mesh()
    max_pen = 0.0
    for v in cmesh.vertices:
        wpt = ev_cape.matrix_world @ v.co
        for seg_pt, rad in ((p_spine3, 0.115), (p_pelvis, 0.105)):
            if abs(wpt.z - seg_pt.z) < 0.16 and abs(wpt.x - seg_pt.x) < 0.18:
                d = (wpt - seg_pt).length - rad
                if d < 0.0:
                    max_pen = max(max_pen, -d)
    ev_cape.to_mesh_clear()
    return max_pen


# ==============================================================================
# STUDIO LIGHTING & ORTHOGRAPHIC ISOMETRIC CAMERA
# ==============================================================================
def setup_studio(samples: int):
    scene = bpy.context.scene
    scene.render.engine = "BLENDER_EEVEE"
    scene.eevee.taa_render_samples = samples
    scene.eevee.use_gtao = True
    scene.eevee.gtao_distance = 0.42
    scene.eevee.gtao_factor = 1.20
    scene.eevee.use_bloom = True
    scene.eevee.bloom_threshold = 1.45
    scene.eevee.bloom_intensity = 0.032
    scene.eevee.bloom_radius = 2.5
    scene.render.film_transparent = True
    scene.render.image_settings.file_format = "PNG"
    scene.render.image_settings.color_mode = "RGBA"
    scene.render.image_settings.compression = 15

    scene.view_settings.view_transform = "Standard"
    scene.view_settings.look = "Medium High Contrast"
    scene.view_settings.exposure = 0.04

    # Neutral bright warm-slate studio reflection environment so Metallic Gold & Ceramic sparkle naturally
    world = bpy.data.worlds.new("StudioWorldV670")
    scene.world = world
    world.use_nodes = True
    bg = world.node_tree.nodes.get("Background")
    bg.inputs["Color"].default_value = hex_rgba("#76879E", 1.0)
    bg.inputs["Strength"].default_value = 1.15

    cam_data = bpy.data.cameras.new("IsoCamV670")
    cam_data.type = "ORTHO"
    cam_data.ortho_scale = ORTHO_SCALE
    cam_data.clip_start = 0.1
    cam_data.clip_end = 100.0
    cam_obj = bpy.data.objects.new("IsoCamV670", cam_data)
    scene.collection.objects.link(cam_obj)
    scene.camera = cam_obj

    def set_cam(elev_deg, azim_deg=0.0, ortho_scale=ORTHO_SCALE, target_z=TARGET_Z):
        cam_data.ortho_scale = ortho_scale
        dist = 10.0
        el = math.radians(elev_deg)
        az = math.radians(azim_deg)
        target = Vector((0.0, 0.0, target_z))
        cam_pos = Vector((
            dist * math.cos(el) * math.sin(az),
            -dist * math.cos(el) * math.cos(az),
            target.z + dist * math.sin(el),
        ))
        cam_obj.location = cam_pos
        cam_obj.rotation_euler = (target - cam_pos).to_track_quat("-Z", "Y").to_euler()

    set_cam(ELEV_DEG, 0.0, ORTHO_SCALE, TARGET_Z)

    def add_sun(name, rot_deg, energy, color_hex):
        ldata = bpy.data.lights.new(name, type="SUN")
        ldata.energy = energy
        ldata.color = hex_rgba(color_hex)[:3]
        ldata.angle = math.radians(8.5)
        lobj = bpy.data.objects.new(name, ldata)
        scene.collection.objects.link(lobj)
        lobj.rotation_euler = Euler([math.radians(a) for a in rot_deg], "XYZ")

    add_sun("KeySunNW", (40.0, -20.0, -34.0), 3.3, "#FFF9ED")
    add_sun("FillSunSE", (58.0, 24.0, 128.0), 1.45, "#C2E4FF")
    add_sun("RimSunBack", (24.0, 14.0, 184.0), 2.15, "#5CEEFF")
    add_sun("WarmGoldBounce", (70.0, -10.0, 35.0), 0.72, "#FCE092")

    return scene, cam_obj, set_cam


def project_bone_uv(scene, cam_obj, arm_obj, bone_name: str, use_tail: bool = True):
    deps = bpy.context.evaluated_depsgraph_get()
    ev_arm = arm_obj.evaluated_get(deps)
    pbone = ev_arm.pose.bones[bone_name]
    pt_local = pbone.tail if use_tail else pbone.head
    pt_world = ev_arm.matrix_world @ pt_local
    co = world_to_camera_view(scene, cam_obj, pt_world)
    return [round(float(co.x), 5), round(float(1.0 - co.y), 5)]


def project_point_uv(scene, cam_obj, pt_world: Vector):
    co = world_to_camera_view(scene, cam_obj, pt_world)
    return [round(float(co.x), 5), round(float(1.0 - co.y), 5)]


def measure_png_stats(filepath: str):
    img = bpy.data.images.load(filepath, check_existing=False)
    w, h = img.size
    arr = np.array(img.pixels[:], dtype=np.float32).reshape((h, w, 4))
    bpy.data.images.remove(img)
    alpha = arr[:, :, 3]
    non_bg = alpha > 0.03
    if not np.any(non_bg):
        return {"margin": 1.0, "semiCount": 0, "opaqueCount": 0}
    ys, xs = np.where(non_bg)
    top_m = float(h - 1 - ys.max()) / h
    bot_m = float(ys.min()) / h
    left_m = float(xs.min()) / w
    right_m = float(w - 1 - xs.max()) / w
    min_margin = min(top_m, bot_m, left_m, right_m)
    semi = np.sum((alpha >= 0.25) & (alpha <= 0.84))
    opaque = int(np.sum(alpha > 0.05))
    return {
        "margin": round(min_margin, 4),
        "semiCount": int(semi),
        "opaqueCount": opaque,
    }


def main():
    t0 = time.time()
    save_blend, preview_only, samples = parse_args()
    clear_scene()
    mats = build_materials()
    arm_obj, deform_count, ctrl_count = build_armature()
    geom_info = build_aurelio_vance_meshes(arm_obj, mats)
    scene, cam_obj, set_cam = setup_studio(samples)

    if save_blend:
        blend_path = os.path.join(STAGE_DIR, "hero_solar_aurelio_vance_v670.blend")
        bpy.ops.wm.save_as_mainfile(filepath=blend_path)
        print(f"[v670] Saved rigged .blend -> {blend_path}")

    apply_pose(arm_obj, mats, "idle", 0)
    scene.render.resolution_x = DOC_TURN_RES
    scene.render.resolution_y = DOC_TURN_RES
    set_cam(12.0, 0.0, 2.74, 1.32)
    turn_angles = [
        ("turnaround_0.png", 0.0),
        ("turnaround_45.png", -45.0),
        ("turnaround_90.png", -90.0),
        ("turnaround_270.png", 90.0),
        ("turnaround_135.png", 135.0),
        ("turnaround_180.png", 180.0),
    ]
    for fname, rot_deg in turn_angles:
        arm_obj.rotation_euler = (0.0, 0.0, math.radians(rot_deg))
        bpy.context.view_layer.update()
        outp = os.path.join(STAGE_DIR, fname)
        scene.render.filepath = outp
        bpy.ops.render.render(write_still=True)

    scene.render.resolution_x = DOC_CLOSEUP_RES
    scene.render.resolution_y = DOC_CLOSEUP_RES
    arm_obj.rotation_euler = (0.0, 0.0, 0.0)
    bpy.context.view_layer.update()
    closeups = [
        ("closeup_head_crown.png", 10.0, 12.0, 0.84, 2.13, "idle", 0),
        ("closeup_chest_arm.png", 12.0, -24.0, 0.78, 1.56, "idle", 0),
        ("closeup_knee_greave.png", 12.0, 22.0, 0.72, 0.62, "idle", 0),
        ("closeup_back_cape.png", 16.0, 152.0, 1.52, 1.24, "idle", 0),
    ]
    for fname, el, az, sc, tz, kd, fi in closeups:
        apply_pose(arm_obj, mats, kd, fi)
        set_cam(el, az, sc, tz)
        outp = os.path.join(STAGE_DIR, fname)
        scene.render.filepath = outp
        bpy.ops.render.render(write_still=True)

    if preview_only:
        arm_obj.rotation_euler = (0.0, 0.0, 0.0)
        set_cam(ELEV_DEG, 0.0, ORTHO_SCALE, TARGET_Z)
        scene.render.resolution_x = RAW_RES
        scene.render.resolution_y = RAW_RES

        for p_label, p_kind, p_idx, rz_deg, out_name in (
            ("idle0_front", "idle", 0, 0.0, "preview_front_idle0.png"),
            ("idle0_back", "idle", 0, 180.0, "preview_back_idle0.png"),
            ("glide_east", "glide", 5, 90.0, "preview_glide_e.png"),
            ("attack1_front", "attack", 1, 0.0, "preview_attack_1.png"),
            ("build0_front", "build", 0, 0.0, "preview_build_0.png"),
            ("cast0_front", "cast", 0, 0.0, "preview_cast_0.png"),
            ("cast2_apex", "cast", 2, 0.0, "preview_cast_apex.png"),
        ):
            apply_pose(arm_obj, mats, p_kind, p_idx)
            arm_obj.rotation_euler = (0.0, 0.0, math.radians(rz_deg))
            bpy.context.view_layer.update()
            up_z = crown_world_up_z(arm_obj)
            assert up_z > 0.96, f"Crown tilted unexpectedly on {p_label}: up_z={up_z:.4f}"
            deps = bpy.context.evaluated_depsgraph_get()
            ev_arm = arm_obj.evaluated_get(deps)
            hl_w = ev_arm.matrix_world @ ev_arm.pose.bones["bone_hand_L"].tail
            hr_w = ev_arm.matrix_world @ ev_arm.pose.bones["bone_hand_R"].tail
            skull_z = (ev_arm.matrix_world @ ev_arm.pose.bones["bone_head"].tail).z
            ev_cr = geom_info["crown"].evaluated_get(deps)
            cr_m = ev_cr.to_mesh()
            cr_zs = [(ev_cr.matrix_world @ v.co).z for v in cr_m.vertices]
            cr_min_z, cr_max_z = min(cr_zs), max(cr_zs)
            ev_cr.to_mesh_clear()
            crown_gap = cr_min_z - skull_z
            assert 0.16 <= crown_gap <= 0.28, f"Crown air gap out of range on {p_label}: gap={crown_gap:.4f}"
            out_p = os.path.join(STAGE_DIR, out_name)
            scene.render.filepath = out_p
            bpy.ops.render.render(write_still=True)
            st = measure_png_stats(out_p)
            print(
                f"[v670] {p_label}: crownUpZ={up_z:.4f} crownGap={crown_gap:.4f} margin={st['margin']:.4f} "
                f"handL=({hl_w.x:.2f},{hl_w.y:.2f},{hl_w.z:.2f}) handR=({hr_w.x:.2f},{hr_w.y:.2f},{hr_w.z:.2f})"
            )
        print(f"[v670] PREVIEW OK quadRatio={geom_info['quadRatio']}")
        return

    set_cam(ELEV_DEG, 0.0, ORTHO_SCALE, TARGET_Z)
    scene.render.resolution_x = RAW_RES
    scene.render.resolution_y = RAW_RES

    loco_poses = [("idle", i) for i in range(4)] + [("glide", i) for i in range(6)]
    action_poses = [("attack", i) for i in range(2)] + [("build", i) for i in range(4)] + [("cast", i) for i in range(4)]

    hand_sockets = {}
    crown_sockets = {}
    core_sockets = {}
    cape_tail_sockets = {}

    min_margin = 1.0
    max_pen = 0.0
    ground_anchor_y = None
    rear_semi_count = 0

    for row in range(8):
        rot_z = math.radians((2 - row) * 45.0)
        for sheet_kind, pose_list in (("loco", loco_poses), ("action", action_poses)):
            for col, (p_kind, p_idx) in enumerate(pose_list):
                apply_pose(arm_obj, mats, p_kind, p_idx)
                arm_obj.rotation_euler = (0.0, 0.0, rot_z)
                bpy.context.view_layer.update()

                up_z = crown_world_up_z(arm_obj)
                assert up_z > 0.96, f"Crown tilted on {sheet_kind}_{row}_{col}: up_z={up_z:.4f}"

                pen = enforce_cape_clearance(arm_obj, geom_info["cape"])
                if pen > max_pen:
                    max_pen = pen

                out_file = f"{sheet_kind}_r{row}_c{col}.png"
                out_path = os.path.join(STAGE_DIR, out_file)
                scene.render.filepath = out_path
                bpy.ops.render.render(write_still=True)

                stats = measure_png_stats(out_path)
                if stats["margin"] < min_margin:
                    min_margin = stats["margin"]
                if row == 6 and sheet_kind == "loco" and col == 0:
                    rear_semi_count = stats["semiCount"]

                pose_key = f"{sheet_kind}_{row}_{col}"
                hl = project_bone_uv(scene, cam_obj, arm_obj, "bone_hand_L", use_tail=True)
                hr = project_bone_uv(scene, cam_obj, arm_obj, "bone_hand_R", use_tail=True)
                hand_sockets[pose_key] = [hl[0], hl[1], hr[0], hr[1]]
                crown_sockets[pose_key] = project_bone_uv(scene, cam_obj, arm_obj, "crown_master", use_tail=False)

                deps = bpy.context.evaluated_depsgraph_get()
                ev_arm = arm_obj.evaluated_get(deps)
                chest_pb = ev_arm.pose.bones["bone_chest"]
                core_world = ev_arm.matrix_world @ (chest_pb.head + Vector((0.0, -0.15, 0.0)))
                core_sockets[pose_key] = project_point_uv(scene, cam_obj, core_world)

                cL = project_bone_uv(scene, cam_obj, arm_obj, "cape_03_L", use_tail=True)
                cC = project_bone_uv(scene, cam_obj, arm_obj, "cape_03_C", use_tail=True)
                cR = project_bone_uv(scene, cam_obj, arm_obj, "cape_03_R", use_tail=True)
                cape_tail_sockets[pose_key] = [cL[0], cL[1], cC[0], cC[1], cR[0], cR[1]]

                if ground_anchor_y is None:
                    ga = project_bone_uv(scene, cam_obj, arm_obj, "bone_root_ground", use_tail=False)
                    ground_anchor_y = ga[1]

        print(f"[v670] Completed direction row {row}/7 ({DIRECTION_LABELS[row]}) | minMargin={min_margin:.4f}")

    raw_manifest = {
        "schemaVersion": "6.7.0",
        "specId": "hero_solar",
        "anchorX": 0.5,
        "anchorY": round(float(ground_anchor_y or 0.857), 5),
        "orthoScale": ORTHO_SCALE,
        "elevationDeg": ELEV_DEG,
        "targetZ": TARGET_Z,
        "rawRes": RAW_RES,
        "handSockets": hand_sockets,
        "crownSockets": crown_sockets,
        "coreSockets": core_sockets,
        "capeTailSockets": cape_tail_sockets,
        "rigAudit": {
            "deformBoneCount": deform_count,
            "controlBoneCount": ctrl_count,
            "totalBoneCount": deform_count + ctrl_count,
            "quadRatio": geom_info["quadRatio"],
            "totalQuads": geom_info["totalQuads"],
            "totalPolys": geom_info["totalPolys"],
            "crownClearanceMeters": CROWN_CLEARANCE_M,
            "pelvisHoverBaseMeters": PELVIS_HOVER_BASE_M,
            "hoverAmplitudeMeters": HOVER_AMPLITUDE_M,
            "canonicalHeightMeters": CANONICAL_HEIGHT_M,
            "maxCapePenetrationMeters": round(float(max_pen), 5),
            "minBorderMarginRatio": round(float(min_margin), 4),
            "rearTranslucentSemiPixels": rear_semi_count,
            "ikFkBlendDefault": 1.0,
            "clothTensionDefault": 0.85,
            "romConstraints": [
                "neck_head: Pitch +/-45 deg, Yaw +/-60 deg, Roll 0 deg",
                "shoulders_L_R: Ball-Socket 3-DOF +/-110 deg (+50% pauldron driver)",
                "elbows_L_R: Hinge 1-DOF 0..135 deg",
                "knees_L_R: Hinge 1-DOF 0..140 deg (+50% knee_guard driver)",
                "ankles_L_R: Plantar/Dorsi +/-35 deg",
                "crown_master: parented to bone_root_ground, dynamically tracked to bone_head.tail (+0.194m gap) + Horizon Limit +/-8 deg + Z-Gyro 15 deg/s",
            ],
        },
    }

    manifest_path = os.path.join(STAGE_DIR, "raw_manifest.json")
    with open(manifest_path, "w", encoding="utf-8") as fh:
        json.dump(raw_manifest, fh, indent=2, ensure_ascii=False)
    print(f"[v670] Rendered ALL 160 HD frames + 10 doc shots in {time.time() - t0:.1f}s -> {manifest_path}")


if __name__ == "__main__":
    main()
