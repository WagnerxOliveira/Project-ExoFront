"""
TERRAVEIN: SOVEREIGNS OF 3021 (v6.5.0+43)
Headless Blender 3.6.23 (bpy EEVEE PBR) High-Precision Hard-Surface Modeler &
Multi-State RGBA Sprite-Sheet Baker for Sovereign Aurélio Vance's Citadel:
  - `bas_solar` — Cidadela Noosférica Lumina (solarHuman ONLY)

Outputs (raw 768x768 SSAA PNGs packed to 1536x1024 3x2 @ 512x512 Lanczos):
  - `assets/atlases/v650/bas_solar_lumina_v650_sheet.png`
  - `assets/atlases/v650/bas_solar_lumina_v650_manifest.json`
Temporary staging renders for `tool/render_v650_bas_solar_plate.py` (gitignored):
  - `build/v650_renders/{frame_*.png, ortho_*.png, closeup_*.png, raw_manifest.json}`

Run headless:
  blender.exe -b -P tool/blender_build_bas_solar_lumina_v650.py
"""

import json
import math
import os
import random
import time

import bmesh
import bpy
from bpy_extras.object_utils import world_to_camera_view
from mathutils import Euler, Matrix, Vector

REPO_ROOT = os.path.abspath(os.path.join(os.path.dirname(__file__), ".."))
STAGE_DIR = os.path.join(REPO_ROOT, "build", "v650_renders")
os.makedirs(STAGE_DIR, exist_ok=True)

ATLAS_RES = 768       # 1.5x supersampled -> downsampled to 512x512 via Lanczos
ORTHO_RES = 640
CLOSEUP_RES = 512
SAMPLES = 28

# Subtle 9-degree azimuthal offset matching the Hero & Combat reference shots so
# the rear north Celestial Pylon peeks cleanly to the upper-left of the photonic spire.
HERO_AZIM_DEG = 9.0
HERO_ELEV_DEG = 39.5
HERO_ORTHO_SCALE = 3.92
HERO_TARGET = (0.0, 0.0, 1.04)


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


def set_smooth_weighted(obj, angle_deg: float = 34.0, add_bevel: bool = False, bevel_w: float = 0.012):
    mesh = obj.data
    if not isinstance(mesh, bpy.types.Mesh):
        return
    mesh.use_auto_smooth = True
    mesh.auto_smooth_angle = math.radians(angle_deg)
    for p in mesh.polygons:
        p.use_smooth = True
    if add_bevel and bevel_w > 0.0:
        bev = obj.modifiers.new("Bevel", "BEVEL")
        bev.width = bevel_w
        bev.segments = 3
        bev.profile = 0.7
        bev.limit_method = "ANGLE"
        bev.angle_limit = math.radians(28.0)
        bev.harden_normals = False
    wn = obj.modifiers.new("WeightedNormal", "WEIGHTED_NORMAL")
    wn.keep_sharp = True


def assign_mat(obj, mat):
    if obj.data.materials:
        obj.data.materials[0] = mat
    else:
        obj.data.materials.append(mat)


def link_obj(mesh_name: str, bm: bmesh.types.BMesh, mat, location=(0, 0, 0), rotation=(0, 0, 0),
             smooth_deg=34.0, bevel=False, bevel_w=0.012):
    bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
    mesh = bpy.data.meshes.new(mesh_name)
    bm.to_mesh(mesh)
    bm.free()
    obj = bpy.data.objects.new(mesh_name, mesh)
    obj.location = location
    obj.rotation_euler = rotation
    bpy.context.scene.collection.objects.link(obj)
    assign_mat(obj, mat)
    if smooth_deg is not None:
        set_smooth_weighted(obj, angle_deg=smooth_deg, add_bevel=bevel, bevel_w=bevel_w)
    return obj


def add_box(name, size, loc, mat, rot=(0, 0, 0), bevel=True, bevel_w=0.008):
    bm = bmesh.new()
    sx, sy, sz = size
    bmesh.ops.create_cube(bm, size=1.0, matrix=Matrix.Diagonal((sx, sy, sz, 1.0)))
    return link_obj(name, bm, mat, location=loc, rotation=rot, smooth_deg=32.0, bevel=bevel, bevel_w=bevel_w)


def add_frustum(name, segs, r_bot, r_top, z_bot, z_top, mat, rot_z=0.0, bevel=True, bevel_w=0.012,
                cap=True, loc=(0, 0, 0), rot_euler=None):
    bm = bmesh.new()
    h = z_top - z_bot
    m = Matrix.Translation((0.0, 0.0, z_bot + h * 0.5)) @ Matrix.Rotation(rot_z, 4, "Z")
    bmesh.ops.create_cone(
        bm,
        cap_ends=cap,
        cap_tris=False,
        segments=segs,
        radius1=r_bot,
        radius2=r_top,
        depth=h,
        matrix=m,
    )
    rot = rot_euler if rot_euler is not None else (0, 0, 0)
    return link_obj(name, bm, mat, location=loc, rotation=rot, smooth_deg=30.0, bevel=bevel, bevel_w=bevel_w)


def add_poly_ring(name, segs, r_in, r_out, z_bot, z_top, mat, rot_z=0.0, bevel=False, bevel_w=0.004,
                  loc=(0, 0, 0), rot_euler=(0, 0, 0), arc_start=0.0, arc_span=math.tau):
    closed = abs(arc_span - math.tau) < 1e-4
    steps = segs if closed else segs + 1
    bm = bmesh.new()
    ring_bi, ring_bo, ring_ti, ring_to = [], [], [], []
    for k in range(steps):
        a = rot_z + arc_start + (arc_span * k) / segs
        ca, sa = math.cos(a), math.sin(a)
        ring_bi.append(bm.verts.new((r_in * ca, r_in * sa, z_bot)))
        ring_bo.append(bm.verts.new((r_out * ca, r_out * sa, z_bot)))
        ring_ti.append(bm.verts.new((r_in * ca, r_in * sa, z_top)))
        ring_to.append(bm.verts.new((r_out * ca, r_out * sa, z_top)))
    count = segs
    for k in range(count):
        nk = (k + 1) % segs if closed else k + 1
        bm.faces.new((ring_ti[k], ring_to[k], ring_to[nk], ring_ti[nk]))
        bm.faces.new((ring_bo[k], ring_bi[k], ring_bi[nk], ring_bo[nk]))
        bm.faces.new((ring_to[k], ring_bo[k], ring_bo[nk], ring_to[nk]))
        bm.faces.new((ring_bi[k], ring_ti[k], ring_ti[nk], ring_bi[nk]))
    if not closed:
        bm.faces.new((ring_bi[0], ring_bo[0], ring_to[0], ring_ti[0]))
        bm.faces.new((ring_to[-1], ring_bo[-1], ring_bi[-1], ring_ti[-1]))
    return link_obj(name, bm, mat, location=loc, rotation=rot_euler, smooth_deg=28.0, bevel=bevel, bevel_w=bevel_w)


def add_torus(name, major_r, minor_r, maj_seg, min_seg, mat, loc=(0, 0, 0), rot=(0, 0, 0)):
    bm = bmesh.new()
    rings = []
    for i in range(maj_seg):
        theta = math.tau * i / maj_seg
        ct, st = math.cos(theta), math.sin(theta)
        ring = []
        for j in range(min_seg):
            phi = math.tau * j / min_seg
            cp, sp = math.cos(phi), math.sin(phi)
            r = major_r + minor_r * cp
            ring.append(bm.verts.new((r * ct, r * st, minor_r * sp)))
        rings.append(ring)
    for i in range(maj_seg):
        ni = (i + 1) % maj_seg
        for j in range(min_seg):
            nj = (j + 1) % min_seg
            bm.faces.new((rings[i][j], rings[ni][j], rings[ni][nj], rings[i][nj]))
    return link_obj(name, bm, mat, location=loc, rotation=rot, smooth_deg=60.0)


def make_materials(state: str):
    """Creates physically calibrated PBR shaders tailored to each architectural HP/combat state."""
    is_over = state == "overload"
    is_dmg = state == "damaged"
    is_crit = state == "critical"
    is_ruin = state == "ruin"

    dmg_mix = 0.0 if state in ("intact", "overload", "icon") else (0.28 if is_dmg else (0.58 if is_crit else 0.78))
    emit_scale = 2.15 if is_over else (1.12 if state == "icon" else (0.72 if is_dmg else (0.38 if is_crit else (0.14 if is_ruin else 1.0))))
    gold_emit_scale = 1.65 if is_over else (1.18 if state == "icon" else (0.85 if is_dmg else (1.15 if is_crit else 0.12)))

    mats = {}

    def make_ceramic(name, hex_col, rough=0.24, metal=0.08):
        mat = bpy.data.materials.new(name)
        mat.use_nodes = True
        nt = mat.node_tree
        nodes, links = nt.nodes, nt.links
        bsdf = nodes["Principled BSDF"]
        bsdf.inputs["Metallic"].default_value = metal
        bsdf.inputs["Specular"].default_value = 0.56

        tex_coord = nodes.new("ShaderNodeTexCoord")
        noise = nodes.new("ShaderNodeTexNoise")
        noise.inputs["Scale"].default_value = 11.5
        noise.inputs["Detail"].default_value = 6.0
        noise.inputs["Roughness"].default_value = 0.58
        links.new(tex_coord.outputs["Object"], noise.inputs["Vector"])

        vor = nodes.new("ShaderNodeTexVoronoi")
        vor.feature = "DISTANCE_TO_EDGE"
        vor.inputs["Scale"].default_value = 4.6
        vor.inputs["Randomness"].default_value = 0.14
        links.new(tex_coord.outputs["Object"], vor.inputs["Vector"])

        ramp_seam = nodes.new("ShaderNodeValToRGB")
        ramp_seam.color_ramp.elements[0].position = 0.0
        ramp_seam.color_ramp.elements[0].color = (0.62, 0.66, 0.72, 1.0)
        ramp_seam.color_ramp.elements[1].position = 0.045
        ramp_seam.color_ramp.elements[1].color = (1.0, 1.0, 1.0, 1.0)
        links.new(vor.outputs["Distance"], ramp_seam.inputs["Fac"])

        ao = nodes.new("ShaderNodeAmbientOcclusion")
        ao.samples = 8
        ao.inputs["Distance"].default_value = 0.24
        ao.inputs["Color"].default_value = hex_rgba(hex_col)

        mix_panel = nodes.new("ShaderNodeMix")
        mix_panel.data_type = "RGBA"
        mix_panel.blend_type = "MULTIPLY"
        mix_panel.inputs["Factor"].default_value = 0.55
        links.new(ao.outputs["Color"], mix_panel.inputs[6])
        links.new(ramp_seam.outputs["Color"], mix_panel.inputs[7])

        # Subtle crevice darkening via AO output
        ramp_ao = nodes.new("ShaderNodeValToRGB")
        ramp_ao.color_ramp.elements[0].position = 0.15
        ramp_ao.color_ramp.elements[0].color = (0.48, 0.52, 0.58, 1.0)
        ramp_ao.color_ramp.elements[1].position = 0.90
        ramp_ao.color_ramp.elements[1].color = (1.0, 1.0, 1.0, 1.0)
        links.new(ao.outputs["AO"], ramp_ao.inputs["Fac"])

        mix_ao = nodes.new("ShaderNodeMix")
        mix_ao.data_type = "RGBA"
        mix_ao.blend_type = "MULTIPLY"
        mix_ao.inputs["Factor"].default_value = 0.62
        links.new(mix_panel.outputs[2], mix_ao.inputs[6])
        links.new(ramp_ao.outputs["Color"], mix_ao.inputs[7])

        if dmg_mix > 0.01:
            scorch = nodes.new("ShaderNodeValToRGB")
            scorch.color_ramp.elements[0].position = max(0.18, 0.54 - dmg_mix * 0.34)
            scorch.color_ramp.elements[0].color = hex_rgba("#1C1A1C")
            scorch.color_ramp.elements[1].position = min(0.88, 0.72 - dmg_mix * 0.16)
            scorch.color_ramp.elements[1].color = (1.0, 1.0, 1.0, 1.0)
            links.new(noise.outputs["Fac"], scorch.inputs["Fac"])

            mix_scorch = nodes.new("ShaderNodeMix")
            mix_scorch.data_type = "RGBA"
            mix_scorch.blend_type = "MULTIPLY"
            mix_scorch.inputs["Factor"].default_value = min(0.92, dmg_mix + 0.18)
            links.new(mix_ao.outputs[2], mix_scorch.inputs[6])
            links.new(scorch.outputs["Color"], mix_scorch.inputs[7])
            links.new(mix_scorch.outputs[2], bsdf.inputs["Base Color"])
        else:
            links.new(mix_ao.outputs[2], bsdf.inputs["Base Color"])

        map_r = nodes.new("ShaderNodeMapRange")
        map_r.inputs["From Min"].default_value = 0.25
        map_r.inputs["From Max"].default_value = 0.78
        map_r.inputs["To Min"].default_value = max(0.16, rough - 0.05 + dmg_mix * 0.18)
        map_r.inputs["To Max"].default_value = min(0.88, rough + 0.09 + dmg_mix * 0.32)
        links.new(noise.outputs["Fac"], map_r.inputs["Value"])
        links.new(map_r.outputs["Result"], bsdf.inputs["Roughness"])

        bump = nodes.new("ShaderNodeBump")
        bump.inputs["Strength"].default_value = 0.14 + dmg_mix * 0.24
        bump.inputs["Distance"].default_value = 0.012
        links.new(ramp_seam.outputs["Color"], bump.inputs["Height"])
        links.new(bump.outputs["Normal"], bsdf.inputs["Normal"])
        return mat

    mats["ceramic"] = make_ceramic("PearlescentCeramic", "#CBD4DE", rough=0.26, metal=0.10)
    mats["ceramic_alt"] = make_ceramic("CeramicTrim", "#AEB9C7", rough=0.30, metal=0.16)
    mats["deck"] = make_ceramic("WalkwayDeck", "#69778A", rough=0.40, metal=0.46)
    mats["dark_metal"] = make_ceramic("DarkArmor", "#18222F", rough=0.38, metal=0.76)
    mats["foundation"] = make_ceramic("FoundationAlloy", "#243040", rough=0.42, metal=0.68)

    # Brushed Gold Filigree (#D4AF37, Metallic 1.0, Roughness 0.28)
    gold = bpy.data.materials.new("BrushedGold")
    gold.use_nodes = True
    g_nodes, g_links = gold.node_tree.nodes, gold.node_tree.links
    g_bsdf = g_nodes["Principled BSDF"]
    g_col = "#8C6B20" if (is_crit or is_ruin) else "#C69B2B"
    g_bsdf.inputs["Base Color"].default_value = hex_rgba(g_col)
    g_bsdf.inputs["Metallic"].default_value = 1.0
    g_bsdf.inputs["Specular"].default_value = 0.82
    g_tc = g_nodes.new("ShaderNodeTexCoord")
    g_noise = g_nodes.new("ShaderNodeTexNoise")
    g_noise.inputs["Scale"].default_value = 42.0
    g_noise.inputs["Detail"].default_value = 5.0
    g_links.new(g_tc.outputs["Object"], g_noise.inputs["Vector"])
    g_mr = g_nodes.new("ShaderNodeMapRange")
    g_mr.inputs["To Min"].default_value = 0.22 + dmg_mix * 0.18
    g_mr.inputs["To Max"].default_value = 0.36 + dmg_mix * 0.22
    g_links.new(g_noise.outputs["Fac"], g_mr.inputs["Value"])
    g_links.new(g_mr.outputs["Result"], g_bsdf.inputs["Roughness"])
    g_bump = g_nodes.new("ShaderNodeBump")
    g_bump.inputs["Strength"].default_value = 0.10
    g_bump.inputs["Distance"].default_value = 0.006
    g_links.new(g_noise.outputs["Fac"], g_bump.inputs["Height"])
    g_links.new(g_bump.outputs["Normal"], g_bsdf.inputs["Normal"])
    mats["gold"] = gold

    # Bright Champagne Gold accent for upper astrolabe halos & calyx rims
    gold_hi = gold.copy()
    gold_hi.name = "BrushedGoldBright"
    gold_hi.node_tree.nodes["Principled BSDF"].inputs["Base Color"].default_value = hex_rgba("#D4AF37" if not is_ruin else "#785F22")
    gold_hi.node_tree.nodes["Principled BSDF"].inputs["Emission"].default_value = hex_rgba("#B88618")
    gold_hi.node_tree.nodes["Principled BSDF"].inputs["Emission Strength"].default_value = 0.18 if is_over else 0.04
    mats["gold_hi"] = gold_hi

    # Recessed etched dark-bronze inlay channel inside the 3 engraved astrolabe halos
    gold_inlay = gold.copy()
    gold_inlay.name = "AstrolabeBronzeInlay"
    gold_inlay.node_tree.nodes["Principled BSDF"].inputs["Base Color"].default_value = hex_rgba("#5C4312")
    gold_inlay.node_tree.nodes["Principled BSDF"].inputs["Emission"].default_value = hex_rgba("#FFB703")
    gold_inlay.node_tree.nodes["Principled BSDF"].inputs["Emission Strength"].default_value = 0.45 if is_over else 0.08
    mats["gold_inlay"] = gold_inlay

    # Photovoltaic Solar Cell Matrix (procedural dark sapphire grid with fine cyan lines)
    solar = bpy.data.materials.new("SolarPanel")
    solar.use_nodes = True
    s_n, s_l = solar.node_tree.nodes, solar.node_tree.links
    s_bsdf = s_n["Principled BSDF"]
    s_tc = s_n.new("ShaderNodeTexCoord")
    s_brick = s_n.new("ShaderNodeTexBrick")
    s_brick.offset = 0.0
    s_brick.inputs["Scale"].default_value = 26.0
    s_brick.inputs["Mortar Size"].default_value = 0.08
    s_brick.inputs["Mortar Smooth"].default_value = 0.05
    s_brick.inputs["Color1"].default_value = hex_rgba("#12243B" if not is_crit else "#161B22")
    s_brick.inputs["Color2"].default_value = hex_rgba("#1A3454" if not is_crit else "#1D222B")
    s_brick.inputs["Mortar"].default_value = hex_rgba("#4FC3F7")
    s_l.new(s_tc.outputs["Object"], s_brick.inputs["Vector"])
    s_l.new(s_brick.outputs["Color"], s_bsdf.inputs["Base Color"])
    s_bsdf.inputs["Metallic"].default_value = 0.68
    s_bsdf.inputs["Roughness"].default_value = 0.16 + dmg_mix * 0.25
    s_bsdf.inputs["Emission"].default_value = hex_rgba("#00D8FF")
    s_bsdf.inputs["Emission Strength"].default_value = 0.42 * emit_scale
    mats["solar"] = solar

    def make_emissive(name, col_hex, strength, alpha=1.0, rough=0.10):
        m = bpy.data.materials.new(name)
        m.use_nodes = True
        b = m.node_tree.nodes["Principled BSDF"]
        b.inputs["Base Color"].default_value = hex_rgba(col_hex)
        b.inputs["Roughness"].default_value = rough
        b.inputs["Metallic"].default_value = 0.05
        b.inputs["Emission"].default_value = hex_rgba(col_hex)
        b.inputs["Emission Strength"].default_value = strength
        if alpha < 0.999:
            m.blend_method = "BLEND"
            m.shadow_method = "NONE"
            b.inputs["Alpha"].default_value = alpha
        return m

    mats["cyan"] = make_emissive("CyanConduit", "#00F0FF", 6.5 * emit_scale)
    mats["cyan_soft"] = make_emissive("CyanConduitSoft", "#22E4FF", 3.6 * emit_scale)
    mats["cyan_dim"] = make_emissive("CyanConduitDim", "#0B4F66", 0.45)
    mats["cyan_portal"] = make_emissive("CyanPortalCurtain", "#36F2FF", 5.2 * emit_scale, alpha=0.82)
    mats["cyan_glyph"] = make_emissive("CyanFloorGlyph", "#2CF0FF", 4.6 * emit_scale, alpha=0.68)
    mats["cyan_rune"] = make_emissive("CyanRuneArc", "#4CF6FF", 5.8 * emit_scale, alpha=0.78)

    # Golden incandescent inner reactor core (warm thermal heart contrasting cyan exterior)
    core_hex = "#E84A0C" if is_crit else "#F5A623"
    mats["gold_core"] = make_emissive("GoldReactorCore", core_hex, 5.2 * gold_emit_scale)
    mats["gold_core_hot"] = make_emissive("GoldReactorHot", "#FFE082" if not is_crit else "#FF8C24", 7.8 * gold_emit_scale)
    mats["gold_beam"] = make_emissive("GoldZenithBeam", "#F5B82E", 3.6 * gold_emit_scale, alpha=0.28 if not is_over else 0.44)
    mats["gold_beam_inner"] = make_emissive("GoldZenithBeamInner", "#FFE89E", 6.2 * gold_emit_scale, alpha=0.44 if not is_over else 0.64)

    # Refractive Geodesic Dome Crystal Glass (Transmission 0.88, Roughness 0.08, IOR 1.52)
    glass = bpy.data.materials.new("GeodesicCrystalGlass")
    glass.use_nodes = True
    glass.blend_method = "BLEND"
    glass.shadow_method = "NONE"
    glass.use_screen_refraction = True
    gn, gl = glass.node_tree.nodes, glass.node_tree.links
    gb = gn["Principled BSDF"]
    gb.inputs["Base Color"].default_value = hex_rgba("#275E78" if not is_crit else "#2B3742")
    gb.inputs["Metallic"].default_value = 0.16
    gb.inputs["Roughness"].default_value = 0.08 + dmg_mix * 0.16
    gb.inputs["IOR"].default_value = 1.52
    gb.inputs["Specular"].default_value = 0.96
    gb.inputs["Transmission"].default_value = 0.88
    gb.inputs["Alpha"].default_value = 0.64 if not is_crit else 0.72
    lw = gn.new("ShaderNodeLayerWeight")
    lw.inputs["Blend"].default_value = 0.36
    ramp = gn.new("ShaderNodeValToRGB")
    ramp.color_ramp.elements[0].position = 0.0
    ramp.color_ramp.elements[0].color = hex_rgba("#1E5D7A")
    ramp.color_ramp.elements[1].position = 0.86
    ramp.color_ramp.elements[1].color = hex_rgba("#F5C85B")
    gl.new(lw.outputs["Fresnel"], ramp.inputs["Fac"])
    gl.new(ramp.outputs["Color"], gb.inputs["Emission"])
    gb.inputs["Emission Strength"].default_value = (0.78 if not is_over else 1.35) * (0.35 if is_crit else 1.0)
    mats["glass"] = glass

    # Cracked darkened glass shard for damaged dome facets
    mats["glass_cracked"] = make_emissive("GlassCracked", "#1B2834", 0.08, alpha=0.88, rough=0.52)

    # Central Photonic Spire Crystal (warm golden base -> diamond-cyan luminous apex)
    spire = bpy.data.materials.new("PhotonicSpireCrystal")
    spire.use_nodes = True
    sn, sl = spire.node_tree.nodes, spire.node_tree.links
    sb = sn["Principled BSDF"]
    stc = sn.new("ShaderNodeTexCoord")
    sep = sn.new("ShaderNodeSeparateXYZ")
    sl.new(stc.outputs["Generated"], sep.inputs["Vector"])
    sramp = sn.new("ShaderNodeValToRGB")
    sramp.color_ramp.elements[0].position = 0.0
    sramp.color_ramp.elements[0].color = hex_rgba("#FFC845")
    e_mid = sramp.color_ramp.elements.new(0.45)
    e_mid.color = hex_rgba("#38E4FF")
    sramp.color_ramp.elements[-1].position = 1.0
    sramp.color_ramp.elements[-1].color = hex_rgba("#E0FAFF")
    sl.new(sep.outputs["Z"], sramp.inputs["Fac"])
    sl.new(sramp.outputs["Color"], sb.inputs["Base Color"])
    sl.new(sramp.outputs["Color"], sb.inputs["Emission"])
    sb.inputs["Roughness"].default_value = 0.05
    sb.inputs["Specular"].default_value = 1.0
    sb.inputs["IOR"].default_value = 1.62
    sb.inputs["Emission Strength"].default_value = (4.6 if not is_over else 8.8) * (0.50 if is_crit else 1.0)
    mats["spire"] = spire

    # Armed Blue-Cyan Plasma Sphere (marbled 3D lightning plasma veins; 6.5 base / 14.0 firing!)
    sphere = bpy.data.materials.new("PlasmaSphere")
    sphere.use_nodes = True
    pn, pl = sphere.node_tree.nodes, sphere.node_tree.links
    pb = pn["Principled BSDF"]
    ptc = pn.new("ShaderNodeTexCoord")
    pnoise = pn.new("ShaderNodeTexNoise")
    pnoise.inputs["Scale"].default_value = 10.5
    pnoise.inputs["Detail"].default_value = 7.0
    pnoise.inputs["Distortion"].default_value = 2.1
    pl.new(ptc.outputs["Object"], pnoise.inputs["Vector"])
    pramp = pn.new("ShaderNodeValToRGB")
    pramp.color_ramp.elements[0].position = 0.28
    pramp.color_ramp.elements[0].color = hex_rgba("#005EB8")
    pm = pramp.color_ramp.elements.new(0.58)
    pm.color = hex_rgba("#00D8FF")
    pramp.color_ramp.elements[-1].position = 0.80
    pramp.color_ramp.elements[-1].color = hex_rgba("#E8FFFF")
    pl.new(pnoise.outputs["Fac"], pramp.inputs["Fac"])
    pl.new(pramp.outputs["Color"], pb.inputs["Base Color"])
    pl.new(pramp.outputs["Color"], pb.inputs["Emission"])
    pb.inputs["Roughness"].default_value = 0.06
    pb.inputs["Emission Strength"].default_value = 14.0 if is_over else (7.8 if state == "icon" else (6.5 if state == "intact" else (4.0 if is_dmg else 2.2)))
    mats["sphere"] = sphere

    mats["sphere_halo"] = make_emissive(
        "PlasmaSphereHalo",
        "#00C8FF",
        8.5 if is_over else 3.8 * emit_scale,
        alpha=0.34 if is_over else 0.20,
    )

    return mats


def build_foundation_schematic(mats, ruined: bool = False):
    """Builds the radial 8-arm octagonal under-foundation (`docking collars` + `power core junction`)."""
    rot_oct = math.pi / 8.0
    add_frustum("FoundPlate", 8, 1.56, 1.50, 0.0, 0.095, mats["foundation"], rot_z=rot_oct, bevel=True, bevel_w=0.012)
    add_poly_ring("FoundOuterRim", 8, 1.24, 1.50, -0.012, 0.11, mats["ceramic_alt"] if not ruined else mats["dark_metal"], rot_z=rot_oct)
    add_poly_ring("FoundInnerRing", 24, 0.42, 0.54, -0.018, 0.125, mats["gold"], bevel=False)
    add_frustum("PowerCoreHub", 24, 0.41, 0.38, -0.02, 0.105, mats["dark_metal"], bevel=True, bevel_w=0.01)
    add_poly_ring("PowerCoreGlow", 24, 0.56, 0.66, -0.016, 0.118, mats["cyan"] if not ruined else mats["gold_core"])
    add_poly_ring("PowerCoreGlowOuter", 24, 1.00, 1.07, -0.015, 0.114, mats["cyan_soft"] if not ruined else mats["cyan_dim"])

    for k in range(8):
        ang = k * math.pi / 4.0
        is_diag = (k % 2 == 1)
        arm_w = 0.24 if is_diag else 0.19
        arm_l = 1.08
        cx, cy = math.cos(ang) * 0.96, math.sin(ang) * 0.96
        add_box(f"FoundArm_{k}", (arm_l, arm_w, 0.128), (cx, cy, 0.056), mats["dark_metal"], rot=(0, 0, ang), bevel_w=0.008)
        # Docking collar clamp at outer rim
        dx, dy = math.cos(ang) * 1.44, math.sin(ang) * 1.44
        add_box(f"DockCollar_{k}", (0.20, arm_w + 0.07, 0.138), (dx, dy, 0.06), mats["gold" if not ruined else "foundation"], rot=(0, 0, ang), bevel_w=0.006)
        # Radial recessed cyan energy conduit visible underneath & in ruin
        conduit_mat = (mats["cyan"] if is_diag else mats["cyan_soft"]) if not ruined else (mats["cyan_dim"] if k % 3 else mats["gold_core"])
        add_box(f"FoundConduit_{k}", (0.88, 0.065, 0.022), (math.cos(ang) * 0.94, math.sin(ang) * 0.94, -0.012 if not ruined else 0.122), conduit_mat, rot=(0, 0, ang), bevel=False)


def build_ruin_debris(mats):
    """Populates charred architectural rubble over the exposed 8-arm octagonal foundation."""
    rng = random.Random(3021650)
    # Jagged blackened core crater rim
    for k in range(12):
        a = k * math.tau / 12.0 + rng.uniform(-0.1, 0.1)
        r = rng.uniform(0.42, 0.62)
        h = rng.uniform(0.10, 0.28)
        add_box(
            f"CraterShard_{k}",
            (rng.uniform(0.16, 0.30), rng.uniform(0.10, 0.20), h),
            (math.cos(a) * r, math.sin(a) * r, 0.09 + h * 0.4),
            mats["dark_metal" if k % 2 == 0 else "ceramic_alt"],
            rot=(rng.uniform(-0.45, 0.45), rng.uniform(-0.45, 0.45), a),
            bevel_w=0.008,
        )
    # Stub remnants of the 4 fallen Celestial Pylons
    for idx, ang_deg in enumerate((90, 0, 270, 180)):
        ang = math.radians(ang_deg)
        px, py = math.cos(ang) * 1.18, math.sin(ang) * 1.18
        stub_h = 0.26 + (idx % 2) * 0.12
        add_frustum(
            f"PylonStub_{idx}",
            6,
            0.22,
            0.16,
            0.09,
            0.09 + stub_h,
            mats["ceramic_alt"],
            rot_z=ang,
            loc=(px, py, 0.0),
            rot_euler=(rng.uniform(-0.16, 0.16), rng.uniform(-0.16, 0.16), 0.0),
            bevel_w=0.01,
        )
        add_frustum(f"PylonStubRim_{idx}", 6, 0.24, 0.22, 0.09, 0.16, mats["gold"], rot_z=ang, loc=(px, py, 0.0), bevel_w=0.006)
        # Fallen golden girder nearby
        fx, fy = px + math.cos(ang + 0.55) * 0.28, py + math.sin(ang + 0.55) * 0.28
        add_box(f"FallenBeam_{idx}", (0.38, 0.07, 0.06), (fx, fy, 0.13), mats["gold"], rot=(0.12, 0.22, ang + 0.9), bevel_w=0.004)
    # Scattered beveled ceramic chunks & twisted dome ring fragment
    for k in range(18):
        a = rng.uniform(0.0, math.tau)
        r = rng.uniform(0.22, 1.38)
        m = mats["ceramic"] if k % 3 == 0 else (mats["gold"] if k % 3 == 1 else mats["dark_metal"])
        add_box(
            f"Rubble_{k}",
            (rng.uniform(0.08, 0.22), rng.uniform(0.06, 0.16), rng.uniform(0.04, 0.11)),
            (math.cos(a) * r, math.sin(a) * r, 0.11 + rng.uniform(0.0, 0.04)),
            m,
            rot=(rng.uniform(-0.5, 0.5), rng.uniform(-0.5, 0.5), rng.uniform(0, math.tau)),
            bevel_w=0.004,
        )
    add_poly_ring(
        "BrokenHaloShard",
        18,
        0.48,
        0.55,
        0.0,
        0.04,
        mats["gold"],
        loc=(0.18, -0.22, 0.18),
        rot_euler=(0.34, -0.28, 0.6),
        arc_span=math.pi * 0.82,
    )
    add_frustum("EmberCore", 20, 0.34, 0.24, 0.09, 0.135, mats["gold_core"], bevel=False)


def build_arched_portal(prefix, ang, dist, z_base, width, height, depth, mats,
                        with_floor_glyph: bool = True, with_side_slits: bool = False):
    """Builds a sculpted chamfered twin-gold arched portal with glowing cyan curtain."""
    ca, sa = math.cos(ang), math.sin(ang)
    rot_z = ang - math.pi / 2.0  # local +Y faces radially outward
    base = Vector((ca * dist, sa * dist, z_base))
    rot_m = Matrix.Rotation(rot_z, 3, "Z")

    def place_local(name, size, lx, ly, lz, mat, lrot=(0, 0, 0), bevel=True, bw=0.005):
        wp = base + rot_m @ Vector((lx, ly, lz))
        eul = (Euler(lrot, "XYZ").to_matrix())
        final_eul = (rot_m @ eul).to_euler()
        return add_box(name, size, wp, mat, rot=final_eul, bevel=bevel, bevel_w=bw)

    col_w = width * 0.21
    straight_h = height * 0.62
    arch_r = width * 0.42
    arch_cz = straight_h

    # Left/right armored outer jambs + golden pilasters
    for side_i, sgn in enumerate((-1.0, 1.0)):
        jx = sgn * (width * 0.50)
        place_local(f"{prefix}_JambOut_{side_i}", (col_w * 1.18, depth * 1.05, straight_h), jx, 0.0, straight_h * 0.5, mats["gold"])
        place_local(f"{prefix}_JambIn_{side_i}", (col_w * 0.58, depth * 1.24, straight_h * 0.96), jx * 0.86, depth * 0.08, straight_h * 0.48, mats["ceramic_alt"], bw=0.003)
        place_local(f"{prefix}_Foot_{side_i}", (col_w * 1.45, depth * 1.32, height * 0.14), jx, depth * 0.08, height * 0.07, mats["gold"])
        if with_side_slits:
            sx = sgn * (width * 0.78)
            place_local(f"{prefix}_SlitFrame_{side_i}", (0.048, depth * 0.72, height * 0.66), sx, -depth * 0.06, height * 0.34, mats["gold"], bw=0.003)
            place_local(f"{prefix}_SlitGlow_{side_i}", (0.022, depth * 0.80, height * 0.52), sx, -depth * 0.02, height * 0.34, mats["cyan"], bevel=False)

    # Segmented sculpted semicircular gold arch crown
    arch_segs = 10
    for k in range(arch_segs):
        a = math.pi * (k + 0.5) / arch_segs
        ax = math.cos(a) * arch_r * 1.16
        az = arch_cz + math.sin(a) * arch_r * 1.04
        seg_len = (math.pi * arch_r * 1.18) / arch_segs * 1.16
        place_local(f"{prefix}_Arch_{k}", (seg_len, depth * 1.12, col_w * 0.96), ax, 0.02, az, mats["gold"], lrot=(0.0, -a + math.pi * 0.5, 0.0), bw=0.004)
        # Inner bright cyan edge rib
        ax2 = math.cos(a) * arch_r * 0.86
        az2 = arch_cz + math.sin(a) * arch_r * 0.78
        place_local(f"{prefix}_ArchGlow_{k}", (seg_len * 0.78, depth * 0.72, 0.020), ax2, depth * 0.12, az2, mats["cyan"], lrot=(0.0, -a + math.pi * 0.5, 0.0), bevel=False)

    # Top keystone crest
    place_local(f"{prefix}_Keystone", (col_w * 1.15, depth * 1.28, height * 0.24), 0.0, depth * 0.05, arch_cz + arch_r * 1.12, mats["gold_hi"], bw=0.004)

    # Dark doorway interior + luminous cyan energy curtain
    place_local(f"{prefix}_Back", (width * 0.84, depth * 0.35, height * 0.86), 0.0, -depth * 0.24, height * 0.43, mats["dark_metal"], bevel=False)
    place_local(f"{prefix}_Curtain", (width * 0.76, 0.032, height * 0.80), 0.0, depth * 0.08, height * 0.40, mats["cyan_portal"], bevel=False)

    # Glowing floor projection glyph pad directly ahead of ground archways (Image 1)
    if with_floor_glyph:
        gp = base + rot_m @ Vector((0.0, depth * 1.48, 0.008))
        add_poly_ring(f"{prefix}_GlyphOut", 24, width * 0.42, width * 0.48, 0.0, 0.012, mats["cyan_glyph"], loc=gp)
        add_poly_ring(f"{prefix}_GlyphIn", 6, width * 0.20, width * 0.25, 0.0, 0.012, mats["cyan_glyph"], loc=gp, rot_z=ang)
        add_box(f"{prefix}_Apron", (width * 1.24, depth * 2.15, 0.024), base + rot_m @ Vector((0.0, depth * 1.15, -0.008)), mats["deck"], rot=(0, 0, rot_z), bevel_w=0.004)


def build_stair_and_skybridge(idx, ang, mats, broken: bool = False):
    """Builds the upper terrace stairway continuing into a cantilevered cyan-lit skybridge above each portal."""
    rot_z = ang - math.pi / 2.0
    rot_m = Matrix.Rotation(rot_z, 3, "Z")

    def place(name, size, lx, ly, lz, mat, lrot=(0, 0, 0), bevel=True, bw=0.004):
        wp = rot_m @ Vector((lx, ly, lz))
        tilt = Euler((0.14, 0.09, -0.06), "XYZ").to_matrix() if (broken and ly > 1.15) else Matrix.Identity(3)
        final_eul = (rot_m @ tilt @ Euler(lrot, "XYZ").to_matrix()).to_euler()
        if broken and ly > 1.15:
            wp.z -= (ly - 1.15) * 0.14
        return add_box(name, size, wp, mat, rot=final_eul, bevel=bevel, bevel_w=bw)

    w = 0.25
    # 8 precision stair treads descending from Tier 2 upper sill (y=0.92, z=0.69) to Tier 1 terrace (y=1.18, z=0.51)
    steps = 8
    for s in range(steps):
        t = s / (steps - 1)
        sy = 0.90 + t * 0.28
        sz = 0.69 - t * 0.17
        place(f"Stair_{idx}_{s}", (w, 0.048, 0.030), 0.0, sy, sz, mats["deck"], bw=0.002)
    # Sloped stair stringer side walls in brushed gold
    slope = -math.atan2(0.17, 0.28)
    for si, sgn in enumerate((-1.0, 1.0)):
        place(f"StairRail_{idx}_{si}", (0.030, 0.34, 0.072), sgn * (w * 0.54), 1.04, 0.625, mats["gold"], lrot=(slope, 0, 0), bw=0.003)

    # Cantilevered skybridge projecting over the arched ground portal (y=1.16 -> 1.66, z=0.49)
    place(f"BridgeDeck_{idx}", (w * 1.06, 0.50, 0.044), 0.0, 1.40, 0.495, mats["ceramic_alt"], bw=0.005)
    place(f"BridgeWalk_{idx}", (w * 0.80, 0.46, 0.016), 0.0, 1.40, 0.518, mats["deck"], bw=0.002)
    place(f"BridgeUnderGlow_{idx}", (w * 0.86, 0.44, 0.018), 0.0, 1.40, 0.468, mats["cyan_dim" if broken else "cyan"], bevel=False)
    for si, sgn in enumerate((-1.0, 1.0)):
        place(f"BridgeCurb_{idx}_{si}", (0.028, 0.50, 0.068), sgn * (w * 0.54), 1.40, 0.525, mats["gold"], bw=0.003)
        place(f"BridgeStrip_{idx}_{si}", (0.012, 0.46, 0.014), sgn * (w * 0.58), 1.40, 0.502, mats["cyan_soft"], bevel=False)
    # Front tapered skybridge bumper nose with cyan bar
    place(f"BridgeNose_{idx}", (w * 1.12, 0.056, 0.062), 0.0, 1.65, 0.50, mats["ceramic"], bw=0.005)
    place(f"BridgeNoseGlow_{idx}", (w * 0.78, 0.024, 0.018), 0.0, 1.678, 0.50, mats["cyan"], bevel=False)
    # Diagonal angled strut underneath supporting the cantilever
    place(f"BridgeStrut_{idx}", (w * 0.56, 0.24, 0.036), 0.0, 1.24, 0.425, mats["gold"], lrot=(0.48, 0, 0), bw=0.003)


def build_celestial_pylon(idx, ang, mats, include_micro_rings: bool, damaged_tip: bool = False):
    """Builds 1 of the 4 peripheral tapered Celestial Pylon obelisk towers + armed plasma sphere.
    Returns exact world-space 3D center Vector of its floating blue-cyan plasma sphere."""
    dist = 1.21
    ca, sa = math.cos(ang), math.sin(ang)
    rot_z = ang - math.pi / 2.0
    base = Vector((ca * dist, sa * dist, 0.13))
    tilt_m = Euler((0.10, -0.09, 0.0), "XYZ").to_matrix() if damaged_tip else Matrix.Identity(3)
    rot_m = Matrix.Rotation(rot_z, 3, "Z") @ tilt_m

    def place_box(name, size, lx, ly, lz, mat, lrot=(0, 0, 0), bevel=True, bw=0.006):
        wp = base + rot_m @ Vector((lx, ly, lz))
        fe = (rot_m @ Euler(lrot, "XYZ").to_matrix()).to_euler()
        return add_box(name, size, wp, mat, rot=fe, bevel=bevel, bevel_w=bw)

    # Heavy chamfered hexagonal armored plinth pedestal
    add_frustum(f"PylonBase_{idx}", 6, 0.255, 0.215, 0.0, 0.17, mats["ceramic_alt"], rot_z=ang, loc=base, bevel_w=0.009)
    add_frustum(f"PylonBaseGold_{idx}", 6, 0.268, 0.252, 0.0, 0.055, mats["gold"], rot_z=ang, loc=base, bevel_w=0.006)
    add_poly_ring(f"PylonBaseGlow_{idx}", 6, 0.228, 0.258, 0.052, 0.074, mats["cyan"], rot_z=ang, loc=base)

    # Main slender tapered obelisk body (z = 0.15 -> 1.38 above plinth => world z up to 1.51)
    add_frustum(
        f"PylonShaft_{idx}",
        6,
        0.21,
        0.132,
        0.15,
        1.36,
        mats["ceramic"],
        rot_z=ang,
        loc=base,
        rot_euler=rot_m.to_euler(),
        bevel_w=0.011,
    )
    # 4 vertical golden bevel ribs tapering neatly up the pylon corners
    for ri, r_ang in enumerate((0.46, -0.46, math.pi - 0.46, math.pi + 0.46)):
        rx_b, ry_b = math.sin(r_ang) * 0.188, math.cos(r_ang) * 0.188
        rx_t, ry_t = math.sin(r_ang) * 0.118, math.cos(r_ang) * 0.118
        mx, my = (rx_b + rx_t) * 0.5, (ry_b + ry_t) * 0.5
        pitch = math.atan2(ry_t - ry_b, 1.20)
        roll = -math.atan2(rx_t - rx_b, 1.20)
        place_box(f"PylonRib_{idx}_{ri}", (0.040, 0.040, 1.22), mx, my, 0.75, mats["gold"], lrot=(-pitch, roll, r_ang), bw=0.004)

    # Sculpted lower armored cheek buttresses left & right
    for si, sgn in enumerate((-1.0, 1.0)):
        place_box(f"PylonCheek_{idx}_{si}", (0.068, 0.16, 0.62), sgn * 0.185, -0.01, 0.36, mats["ceramic_alt"], lrot=(0.0, sgn * 0.09, 0.0), bw=0.006)
        place_box(f"PylonCheekGold_{idx}_{si}", (0.074, 0.042, 0.56), sgn * 0.195, 0.06, 0.34, mats["gold"], lrot=(0.0, sgn * 0.09, 0.0), bw=0.003)

    # Front & side recessed vertical cyan emissive energy channels + glowing chevron ticks
    slit_mat = mats["cyan_dim"] if damaged_tip else mats["cyan"]
    for fi, fang in enumerate((0.0, math.pi)):
        fm = Matrix.Rotation(fang, 3, "Z")
        lp_frame = fm @ Vector((0.0, 0.146, 0.66))
        lp_glow = fm @ Vector((0.0, 0.156, 0.66))
        tilt_x = 0.064 if fi == 0 else -0.064
        place_box(f"PylonSlotDark_{idx}_{fi}", (0.066, 0.032, 0.96), lp_frame.x, lp_frame.y, lp_frame.z, mats["dark_metal"], lrot=(tilt_x, 0, fang), bw=0.003)
        place_box(f"PylonSlotGlow_{idx}_{fi}", (0.028, 0.026, 0.88), lp_glow.x, lp_glow.y, lp_glow.z, slit_mat, lrot=(tilt_x, 0, fang), bevel=False)
        for ci in range(5):
            cz = 0.30 + ci * 0.175
            cy_off = 0.184 - (cz / 1.36) * 0.062
            lp_c = fm @ Vector((0.0, cy_off, cz))
            place_box(f"PylonChev_{idx}_{fi}_{ci}", (0.056, 0.018, 0.018), lp_c.x, lp_c.y, lp_c.z, mats["gold_hi"], lrot=(tilt_x, 0, fang), bevel=False)

    # Upper golden shoulder collar & 4-prong ornate containment crown calyx (Image 1)
    add_frustum(f"PylonCollar_{idx}", 8, 0.168, 0.146, 1.32, 1.41, mats["gold"], rot_z=ang, loc=base, rot_euler=rot_m.to_euler(), bevel_w=0.006)
    add_frustum(f"PylonCoreTube_{idx}", 16, 0.088, 0.078, 1.38, 1.56, slit_mat, loc=base, rot_euler=rot_m.to_euler(), bevel=False)
    for pi in range(4):
        pa = pi * math.pi * 0.5 + math.pi * 0.25
        lx = math.sin(pa) * 0.132
        ly = math.cos(pa) * 0.132
        place_box(f"PylonProng_{idx}_{pi}", (0.044, 0.052, 0.23), lx, ly, 1.49, mats["gold_hi"], lrot=(math.cos(pa) * 0.24, -math.sin(pa) * 0.24, pa), bw=0.004)

    # Levitating armed Blue-Cyan Plasma Sphere (4 total)
    sphere_local = Vector((0.0, 0.0, 1.71))
    sphere_world = base + rot_m @ sphere_local
    bm_s = bmesh.new()
    bmesh.ops.create_uvsphere(bm_s, u_segments=28, v_segments=20, radius=0.148)
    link_obj(f"PlasmaSphere_{idx}", bm_s, mats["cyan_dim"] if damaged_tip else mats["sphere"], location=sphere_world, smooth_deg=70.0)

    if not damaged_tip:
        bm_h = bmesh.new()
        bmesh.ops.create_uvsphere(bm_h, u_segments=20, v_segments=14, radius=0.188)
        link_obj(f"PlasmaSphereHalo_{idx}", bm_h, mats["sphere_halo"], location=sphere_world, smooth_deg=70.0)

    if include_micro_rings:
        add_torus(f"MicroRingA_{idx}", 0.225, 0.011, 36, 10, mats["gold_hi"], loc=sphere_world, rot=(0.92, 0.38 + idx * 0.4, 0.25))
        add_torus(f"MicroRingB_{idx}", 0.225, 0.011, 36, 10, mats["gold_hi"], loc=sphere_world, rot=(-0.86, 0.52 - idx * 0.3, -0.45))

    return sphere_world


def build_side_solar_panel(idx, ang, dist, z_base, width, length, tilt_rad, mats, rot_offset=0.0, dim=False):
    """Builds a beveled photovoltaic solar array framed in brushed gold with cyan border strip."""
    ca, sa = math.cos(ang), math.sin(ang)
    rot_z = ang - math.pi / 2.0 + rot_offset
    pos = Vector((ca * dist, sa * dist, z_base))
    rot_m = Matrix.Rotation(rot_z, 3, "Z") @ Euler((tilt_rad, 0.0, 0.0), "XYZ").to_matrix()

    def p(name, size, lx, ly, lz, mat, bw=0.004, bev=True):
        wp = pos + rot_m @ Vector((lx, ly, lz))
        add_box(name, size, wp, mat, rot=rot_m.to_euler(), bevel=bev, bevel_w=bw)

    p(f"SolFrame_{idx}", (width, length, 0.056), 0.0, 0.0, 0.0, mats["gold"])
    p(f"SolCell_{idx}", (width * 0.84, length * 0.84, 0.024), 0.0, 0.0, 0.022, mats["dark_metal" if dim else "solar"], bw=0.002)
    p(f"SolRim_{idx}", (width * 0.90, length * 0.90, 0.014), 0.0, 0.0, 0.020, mats["cyan_dim" if dim else "cyan_soft"], bev=False)


def build_geodesic_dome_and_spire(mats, state: str, include_dynamic_runes: bool):
    """Builds the refractive golden-framed geodesic glass dome revealing a hot gold reactor core,
    topped by the faceted central photonic prism crystal & 3-ring engraved golden astrolabe."""
    is_dmg = state == "damaged"
    is_crit = state == "critical"
    dome_cz = 1.18
    dome_r = 0.70

    # Inner glowing warm golden-solar reactor chamber (creating Image 1's iconic warm-vs-cool contrast)
    add_frustum("CoreFloor", 24, 0.64, 0.58, 1.08, 1.20, mats["dark_metal"], bevel=False)
    add_poly_ring("CoreFloorGlow", 24, 0.24, 0.54, 1.20, 1.24, mats["gold_core"])
    bm_c = bmesh.new()
    bmesh.ops.create_uvsphere(bm_c, u_segments=24, v_segments=16, radius=0.33)
    link_obj("GoldCoreSphere", bm_c, mats["gold_core_hot"], location=(0.0, 0.0, 1.40), smooth_deg=70.0)
    add_torus("GoldCoreRingA", 0.44, 0.036, 32, 10, mats["gold_core"], loc=(0.0, 0.0, 1.38), rot=(0.24, 0.16, 0.0))
    add_torus("GoldCoreRingB", 0.39, 0.024, 32, 10, mats["gold"], loc=(0.0, 0.0, 1.43), rot=(-0.48, 0.32, 0.4))
    add_frustum("CoreColumn", 12, 0.17, 0.12, 1.20, 1.82, mats["gold_core_hot"], bevel=False)

    # Warm interior point light casting amber golden highlights across the gold trellis
    pl_data = bpy.data.lights.new("ReactorInnerLight", type="POINT")
    pl_data.energy = 115.0 if state == "overload" else (82.0 if not is_crit else 105.0)
    pl_data.color = hex_rgba("#FFCC55" if not is_crit else "#FF6B22")[:3]
    pl_data.shadow_soft_size = 0.28
    pl_obj = bpy.data.objects.new("ReactorInnerLight", pl_data)
    pl_obj.location = (0.0, 0.0, 1.54)
    bpy.context.scene.collection.objects.link(pl_obj)

    # Geodesic icosphere clipped cleanly above the cornice equator (subdivisions=3)
    bm_full = bmesh.new()
    bmesh.ops.create_icosphere(bm_full, subdivisions=3, radius=dome_r)
    bm_full.faces.ensure_lookup_table()

    bm_glass = bmesh.new()
    bm_cracked = bmesh.new()
    edges_seen = set()
    edge_pairs = []

    rng = random.Random(6503021)
    for f in bm_full.faces:
        c = f.calc_center_median()
        if c.z < -0.02:
            continue
        roll = rng.random()
        # Keep structural frame everywhere except a small breach in `critical` state
        breach = is_crit and (c.y < -0.18 and 0.12 < c.z < 0.56 and roll < 0.52)
        for e in f.edges:
            key = (e.verts[0].index, e.verts[1].index)
            rkey = (key[1], key[0])
            if key not in edges_seen and rkey not in edges_seen:
                edges_seen.add(key)
                if not (breach and roll < 0.28):
                    v0 = e.verts[0].co.copy()
                    v1 = e.verts[1].co.copy()
                    v0.z = max(0.0, v0.z)
                    v1.z = max(0.0, v1.z)
                    edge_pairs.append((v0, v1))
        if breach:
            continue
        target_bm = bm_cracked if ((is_dmg and roll < 0.18) or (is_crit and roll < 0.34)) else bm_glass
        new_vs = []
        for v in f.verts:
            co = v.co.copy()
            co.z = max(0.0, co.z)
            new_vs.append(target_bm.verts.new(co))
        target_bm.faces.new(new_vs)
    bm_full.free()

    link_obj("GeodesicGlass", bm_glass, mats["glass"], location=(0.0, 0.0, dome_cz), smooth_deg=None)
    if len(bm_cracked.faces) > 0:
        link_obj("GeodesicGlassCracked", bm_cracked, mats["glass_cracked"], location=(0.0, 0.0, dome_cz), smooth_deg=None)
    else:
        bm_cracked.free()

    # Crisp extruded brushed-gold triangular geodesic trellis wireframe
    bm_wire = bmesh.new()
    strut_r = 0.0155
    for v0, v1 in edge_pairs:
        vec = v1 - v0
        length = vec.length
        if length < 1e-4:
            continue
        mid = (v0 + v1) * 0.5
        quat = vec.normalized().to_track_quat("Z", "Y")
        m = Matrix.Translation(mid) @ quat.to_matrix().to_4x4()
        bmesh.ops.create_cone(
            bm_wire,
            cap_ends=False,
            segments=6,
            radius1=strut_r,
            radius2=strut_r,
            depth=length + strut_r * 0.8,
            matrix=m,
        )
    link_obj("GeodesicGoldLattice", bm_wire, mats["gold"], location=(0.0, 0.0, dome_cz), smooth_deg=24.0)

    # Ornate apex collar crown clasping the central Photonic Spire crystal
    spire_base = Vector((0.0, 0.0, 1.80))
    add_frustum("SpirePedestal", 16, 0.30, 0.23, 1.72, 1.85, mats["gold"], bevel_w=0.008)
    add_poly_ring("SpireBaseGlow", 16, 0.15, 0.245, 1.84, 1.875, mats["gold_core_hot"])
    for k in range(8):
        a = k * math.pi * 0.25
        px, py = math.cos(a) * 0.205, math.sin(a) * 0.205
        add_box(f"SpireClaw_{k}", (0.044, 0.068, 0.19), (px, py, 1.91), mats["gold_hi"], rot=(math.sin(a) * 0.22, -math.cos(a) * 0.22, a), bevel_w=0.004)

    # Central faceted hexagonal-obelisk Photonic Crystal Prism (Image 1)
    bm_p = bmesh.new()
    r_lo, r_mid, r_hi = 0.115, 0.152, 0.008
    z_lo, z_mid, z_hi = 1.81, 2.02, 2.54
    segs = 6
    v_lo = [bm_p.verts.new((r_lo * math.cos(math.tau * k / segs), r_lo * math.sin(math.tau * k / segs), z_lo)) for k in range(segs)]
    v_mid = [bm_p.verts.new((r_mid * math.cos(math.tau * k / segs), r_mid * math.sin(math.tau * k / segs), z_mid)) for k in range(segs)]
    v_tip = bm_p.verts.new((0.0, 0.0, z_hi))
    for k in range(segs):
        nk = (k + 1) % segs
        bm_p.faces.new((v_lo[k], v_lo[nk], v_mid[nk], v_mid[k]))
        bm_p.faces.new((v_mid[k], v_mid[nk], v_tip))
    link_obj("PhotonicSpireCrystal", bm_p, mats["spire"], smooth_deg=None)

    spire_tip = Vector((0.0, 0.0, z_hi))

    # 3 concentric stepped engraved brushed-gold astrolabe halos (Image 1)
    halo_specs = [
        (0.70, 0.785, 1.76, 1.815, (0.04, -0.05, 0.0), 28),
        (0.50, 0.575, 1.91, 1.962, (-0.06, 0.04, 0.3), 24),
        (0.31, 0.375, 2.05, 2.098, (0.05, 0.06, 0.6), 18),
    ]
    for hi, (ri, ro, zb, zt, rot, ticks) in enumerate(halo_specs):
        zc = (zb + zt) * 0.5
        hh = (zt - zb) * 0.5
        if is_crit and hi == 0:
            rot = (0.20, -0.16, 0.2)
        add_poly_ring(f"AstrolabeHalo_{hi}", 48, ri, ro, -hh, hh, mats["gold_hi"], loc=(0.0, 0.0, zc), rot_euler=rot, bevel=True, bevel_w=0.005)
        add_poly_ring(f"AstrolabeInlay_{hi}", 48, ri + 0.014, ro - 0.014, hh - 0.003, hh + 0.006, mats["gold_inlay"], loc=(0.0, 0.0, zc), rot_euler=rot)
        rm = Euler(rot, "XYZ").to_matrix()
        for ti in range(ticks):
            a = ti * math.tau / ticks
            rmid = (ri + ro) * 0.5
            tp = Vector((0.0, 0.0, zc)) + rm @ Vector((math.cos(a) * rmid, math.sin(a) * rmid, hh + 0.005))
            te = (rm @ Matrix.Rotation(a, 3, "Z")).to_euler()
            add_box(f"HaloGlyph_{hi}_{ti}", ((ro - ri) * 0.52, 0.015, 0.011), tp, mats["dark_metal"], rot=te, bevel=False)

    # Vertical golden volumetric beam & outer cyan rune arcs baked only on icon/closeup/ortho shots
    # (in-game `V650SolarCitadelRenderer` draws these continuously animated & rotating at 60-144 FPS!)
    if include_dynamic_runes:
        add_frustum("ZenithBeamOuter", 20, 0.14, 0.04, 2.15, 2.86, mats["gold_beam"], bevel=False, cap=False)
        add_frustum("ZenithBeamInner", 16, 0.068, 0.016, 2.10, 2.84, mats["gold_beam_inner"], bevel=False, cap=False)
        for seg_i in range(6):
            a0 = seg_i * (math.tau / 6.0) + 0.12
            add_poly_ring(
                f"CyanRuneArc_{seg_i}",
                12,
                0.88,
                0.955,
                1.86,
                1.882,
                mats["cyan_rune"],
                arc_start=a0,
                arc_span=math.tau / 6.0 - 0.28,
            )

    return spire_base, spire_tip


def build_solar_citadel(state: str = "intact", include_micro_rings: bool = False, include_dynamic_runes: bool = False):
    """Assembles the complete Cidadela Noosférica Lumina (`bas_solar`) and returns key 3D anchors."""
    mats = make_materials(state)
    is_dmg = state == "damaged"
    is_crit = state == "critical"
    is_ruin = state == "ruin"
    rot_oct = math.pi / 8.0

    build_foundation_schematic(mats, ruined=is_ruin)

    anchors_3d = {
        "groundAnchor": Vector((0.0, 0.0, 0.06)),
        "pylons": [],
        "spireBase": Vector((0.0, 0.0, 1.80)),
        "spireTip": Vector((0.0, 0.0, 2.54)),
        "portals": [],
    }
    pylon_angles_deg = (90.0, 0.0, 270.0, 180.0)   # N, E, S, W
    portal_angles_deg = (225.0, 315.0, 135.0, 45.0)  # SW, SE, NW, NE

    if is_ruin:
        build_ruin_debris(mats)
        for ad in pylon_angles_deg:
            a = math.radians(ad)
            anchors_3d["pylons"].append(Vector((math.cos(a) * 1.21, math.sin(a) * 1.21, 0.45)))
        for ad in portal_angles_deg:
            a = math.radians(ad)
            anchors_3d["portals"].append(Vector((math.cos(a) * 1.50, math.sin(a) * 1.50, 0.08)))
        anchors_3d["spireBase"] = Vector((0.0, 0.0, 0.14))
        anchors_3d["spireTip"] = Vector((0.0, 0.0, 0.40))
        return anchors_3d

    # --- Tier 0/1 Octagonal Stepped Footing Plinth + Double Continuous Cyan Neon Groove ---
    add_frustum("PlinthBase", 8, 1.68, 1.60, 0.0, 0.145, mats["ceramic_alt"], rot_z=rot_oct, bevel_w=0.015)
    add_frustum("PlinthTrim", 8, 1.62, 1.58, 0.135, 0.168, mats["ceramic"], rot_z=rot_oct, bevel_w=0.008)
    for k in range(8):
        a0 = k * math.pi / 4.0 + 0.05
        glow_off = (is_dmg and k in (6,)) or (is_crit and k in (0, 2, 5, 6))
        g_mat = mats["cyan_dim"] if glow_off else mats["cyan"]
        add_poly_ring(f"FootNeonOut_{k}", 3, 1.505, 1.552, 0.158, 0.180, g_mat, rot_z=rot_oct, arc_start=a0, arc_span=math.pi / 4.0 - 0.10)
        add_poly_ring(f"FootNeonIn_{k}", 3, 1.445, 1.466, 0.160, 0.175, mats["cyan_dim"] if glow_off else mats["cyan_soft"], rot_z=rot_oct, arc_start=a0, arc_span=math.pi / 4.0 - 0.10)

    # Embedded front-left (SW-S) beveled solar photovoltaic deck on the footing apron (Image 1 signature detail)
    sw_solar_ang = math.radians(238.0)
    build_side_solar_panel("ApronSW", sw_solar_ang, 1.48, 0.152, 0.46, 0.22, 0.16, mats, rot_offset=-0.22, dim=is_crit)

    # --- Tier 1 Lower Sloped Fortress Bastion (z = 0.16 -> 0.62) ---
    add_frustum("Tier1Hull", 8, 1.44, 1.18, 0.155, 0.625, mats["ceramic"], rot_z=rot_oct, bevel_w=0.016)
    add_frustum("Tier1BaseTrim", 8, 1.465, 1.435, 0.155, 0.215, mats["gold"], rot_z=rot_oct, bevel_w=0.008)
    add_frustum("Tier1DarkBand", 8, 1.24, 1.20, 0.535, 0.60, mats["dark_metal"], rot_z=rot_oct, bevel=False)
    add_poly_ring("Tier1CyanBelt", 8, 1.185, 1.228, 0.562, 0.608, mats["cyan_dim"] if is_crit else mats["cyan"], rot_z=rot_oct)
    add_frustum("Tier1TerraceGold", 8, 1.225, 1.21, 0.608, 0.652, mats["gold"], rot_z=rot_oct, bevel_w=0.008)
    add_frustum("Tier1TerraceDeck", 8, 1.19, 1.17, 0.642, 0.665, mats["deck"], rot_z=rot_oct, bevel=False)

    # Segmented metallic terrace perimeter railing / balustrade
    for k in range(8):
        a0 = k * math.pi / 4.0 + 0.16
        add_poly_ring(f"RailTop_{k}", 4, 1.155, 1.182, 0.705, 0.726, mats["gold"], rot_z=rot_oct, arc_start=a0, arc_span=math.pi / 4.0 - 0.32)
        for pi in range(3):
            pa = rot_oct + a0 + (math.pi / 4.0 - 0.32) * pi / 2.0
            add_box(f"RailPost_{k}_{pi}", (0.022, 0.022, 0.068), (math.cos(pa) * 1.168, math.sin(pa) * 1.168, 0.678), mats["gold"], rot=(0, 0, pa), bevel=False)

    # Golden recessed vertical corner accent buttresses + telemetry slits on Tier 1 faces
    for k in range(8):
        va = rot_oct + k * math.pi / 4.0
        add_box(
            f"Tier1CornerGold_{k}",
            (0.068, 0.068, 0.49),
            (math.cos(va) * 1.31, math.sin(va) * 1.31, 0.385),
            mats["gold"],
            rot=(math.sin(va) * 0.46, -math.cos(va) * 0.46, va),
            bevel_w=0.006,
        )

    # Auxiliary armored white-gold reactor annex tucked behind the NW/W flank (Image 1 detail)
    annex_ang = math.radians(146.0)
    am = Matrix.Rotation(annex_ang, 3, "Z")
    ap = am @ Vector((1.16, 0.0, 0.42))
    add_box("AnnexBody", (0.58, 0.42, 0.48), ap, mats["ceramic"], rot=(0, 0, annex_ang), bevel_w=0.032)
    add_box("AnnexGoldRib1", (0.60, 0.075, 0.51), am @ Vector((1.16, -0.11, 0.43)), mats["gold"], rot=(0, 0, annex_ang), bevel_w=0.008)
    add_box("AnnexGoldRib2", (0.60, 0.075, 0.51), am @ Vector((1.16, 0.11, 0.43)), mats["gold"], rot=(0, 0, annex_ang), bevel_w=0.008)
    add_box("AnnexVentGlow", (0.28, 0.30, 0.06), am @ Vector((1.22, 0.0, 0.66)), mats["cyan_soft"], rot=(0, 0, annex_ang), bevel=False)

    # --- Tier 2 Upper Conical Octagonal Sanctum Drum (z = 0.66 -> 1.16) ---
    add_frustum("Tier2BaseDark", 8, 1.045, 1.015, 0.655, 0.728, mats["dark_metal"], rot_z=rot_oct, bevel=False)
    add_poly_ring("Tier2BaseGlow", 8, 1.005, 1.042, 0.682, 0.718, mats["cyan_dim"] if is_crit else mats["cyan"], rot_z=rot_oct)
    add_frustum("Tier2Hull", 8, 1.02, 0.745, 0.715, 1.155, mats["ceramic"], rot_z=rot_oct, bevel_w=0.015)
    for k in range(8):
        va = rot_oct + k * math.pi / 4.0
        add_box(
            f"Tier2CornerGold_{k}",
            (0.056, 0.056, 0.46),
            (math.cos(va) * 0.885, math.sin(va) * 0.885, 0.935),
            mats["gold"],
            rot=(math.sin(va) * 0.52, -math.cos(va) * 0.52, va),
            bevel_w=0.005,
        )
    # Heavy circular chamfered gold cornice Collar framing the geodesic dome equator
    add_frustum("DomeCorniceDark", 32, 0.76, 0.74, 1.125, 1.175, mats["dark_metal"], bevel=False)
    add_frustum("DomeCorniceGold", 32, 0.785, 0.715, 1.155, 1.242, mats["gold"], bevel_w=0.011)
    add_poly_ring("DomeCorniceRim", 32, 0.692, 0.732, 1.235, 1.258, mats["gold_hi"])

    # --- 4 Ground Portals, 4 Upper Portals & 4 Cantilevered Skybridges (SW, SE, NW, NE) ---
    for pi, ang_deg in enumerate(portal_angles_deg):
        ang = math.radians(ang_deg)
        build_arched_portal(f"GroundPortal_{pi}", ang, 1.29, 0.16, 0.30, 0.34, 0.15, mats, with_floor_glyph=True, with_side_slits=False)
        build_arched_portal(f"UpperPortal_{pi}", ang, 0.90, 0.715, 0.21, 0.275, 0.11, mats, with_floor_glyph=False, with_side_slits=True)
        build_stair_and_skybridge(pi, ang, mats, broken=(is_crit and pi == 0))
        anchors_3d["portals"].append(Vector((math.cos(ang) * 1.49, math.sin(ang) * 1.49, 0.17)))

    # --- 4 Angled Buttress Mini Solar Arrays flanking the Pylons (Image 1) ---
    for si, ang_deg in enumerate((284.0, 194.0, 104.0, 14.0)):
        build_side_solar_panel(f"Mini_{si}", math.radians(ang_deg), 1.32, 0.38, 0.21, 0.30, 0.72, mats, dim=(is_dmg and si == 0) or is_crit)

    # --- 4 Peripheral Celestial Pylon Towers + Floating Plasma Spheres (N, E, S, W) ---
    for idx, ang_deg in enumerate(pylon_angles_deg):
        ang = math.radians(ang_deg)
        sphere_pos = build_celestial_pylon(
            idx,
            ang,
            mats,
            include_micro_rings=include_micro_rings,
            damaged_tip=(is_crit and idx == 3),
        )
        anchors_3d["pylons"].append(sphere_pos)

    # --- Central Geodesic Refractive Dome, Photonic Spire & 3-Ring Engraved Astrolabe ---
    sb, st = build_geodesic_dome_and_spire(mats, state=state, include_dynamic_runes=include_dynamic_runes)
    anchors_3d["spireBase"] = sb
    anchors_3d["spireTip"] = st
    return anchors_3d


def setup_render_and_lights(res_x, res_y, elev_deg, azim_deg, ortho_scale, target, state: str, exposure: float = 0.08):
    scene = bpy.context.scene
    scene.render.engine = "BLENDER_EEVEE"
    scene.eevee.taa_render_samples = SAMPLES
    scene.eevee.use_gtao = True
    scene.eevee.gtao_distance = 0.65
    scene.eevee.gtao_factor = 1.45
    scene.eevee.use_ssr = True
    scene.eevee.use_ssr_refraction = True
    scene.eevee.use_bloom = False  # Handled via alpha-preserving Fog Glow compositor below
    scene.eevee.shadow_cube_size = "1024"
    scene.eevee.shadow_cascade_size = "1024"
    scene.eevee.use_soft_shadows = True

    scene.render.resolution_x = res_x
    scene.render.resolution_y = res_y
    scene.render.resolution_percentage = 100
    scene.render.film_transparent = True
    scene.render.image_settings.file_format = "PNG"
    scene.render.image_settings.color_mode = "RGBA"
    scene.render.image_settings.compression = 15
    scene.view_settings.view_transform = "Filmic"
    scene.view_settings.look = "Medium High Contrast"
    scene.view_settings.exposure = exposure - 0.38

    # Alpha-preserving cyan/gold Fog Glow compositor (strict high threshold keeps ceramic crisp!)
    scene.use_nodes = True
    ct = scene.node_tree
    ct.nodes.clear()
    rl = ct.nodes.new("CompositorNodeRLayers")
    glare = ct.nodes.new("CompositorNodeGlare")
    glare.glare_type = "FOG_GLOW"
    glare.quality = "HIGH"
    glare.threshold = 3.1 if state != "overload" else 2.1
    glare.size = 7
    glare.mix = 1.0  # Glow-only pass

    glow_gain = ct.nodes.new("CompositorNodeMixRGB")
    glow_gain.blend_type = "MULTIPLY"
    g_fac = 0.62 if state == "overload" else (0.34 if state in ("intact", "icon") else 0.20)
    glow_gain.inputs[2].default_value = (g_fac, g_fac, g_fac, 1.0)
    ct.links.new(glare.outputs["Image"], glow_gain.inputs[1])

    add_rgb = ct.nodes.new("CompositorNodeMixRGB")
    add_rgb.blend_type = "ADD"
    add_rgb.inputs["Fac"].default_value = 1.0
    ct.links.new(rl.outputs["Image"], add_rgb.inputs[1])
    ct.links.new(glow_gain.outputs["Image"], add_rgb.inputs[2])

    lum = ct.nodes.new("CompositorNodeRGBToBW")
    ct.links.new(glow_gain.outputs["Image"], lum.inputs["Image"])
    glow_a = ct.nodes.new("CompositorNodeMath")
    glow_a.operation = "MULTIPLY"
    glow_a.use_clamp = True
    glow_a.inputs[1].default_value = 0.92 if state == "overload" else 0.72
    ct.links.new(lum.outputs["Val"], glow_a.inputs[0])

    max_a = ct.nodes.new("CompositorNodeMath")
    max_a.operation = "MAXIMUM"
    max_a.use_clamp = True
    ct.links.new(rl.outputs["Alpha"], max_a.inputs[0])
    ct.links.new(glow_a.outputs["Value"], max_a.inputs[1])

    set_a = ct.nodes.new("CompositorNodeSetAlpha")
    set_a.mode = "REPLACE_ALPHA"
    ct.links.new(add_rgb.outputs["Image"], set_a.inputs["Image"])
    ct.links.new(max_a.outputs["Value"], set_a.inputs["Alpha"])

    comp = ct.nodes.new("CompositorNodeComposite")
    ct.links.new(set_a.outputs["Image"], comp.inputs["Image"])

    world = bpy.data.worlds.new("LuminaStudio")
    scene.world = world
    world.use_nodes = True
    wn, wl = world.node_tree.nodes, world.node_tree.links
    bg = wn["Background"]
    bg.inputs["Color"].default_value = hex_rgba("#2B3D56")
    bg.inputs["Strength"].default_value = 0.72

    cam_data = bpy.data.cameras.new("IsoCam")
    cam_data.type = "ORTHO"
    cam_data.ortho_scale = ortho_scale
    cam_data.clip_start = 0.1
    cam_data.clip_end = 120.0
    cam_obj = bpy.data.objects.new("IsoCam", cam_data)
    scene.collection.objects.link(cam_obj)

    dist = 32.0
    elev = math.radians(elev_deg)
    azim = math.radians(azim_deg)
    tgt = Vector(target)
    if elev_deg >= 89.5:
        cam_pos = Vector((tgt.x, tgt.y - 0.001, tgt.z + dist))
    elif elev_deg <= -89.5:
        cam_pos = Vector((tgt.x, tgt.y - 0.001, tgt.z - dist))
    else:
        cam_pos = Vector((
            tgt.x + dist * math.cos(elev) * math.sin(azim),
            tgt.y - dist * math.cos(elev) * math.cos(azim),
            tgt.z + dist * math.sin(elev),
        ))
    cam_obj.location = cam_pos
    cam_obj.rotation_euler = (tgt - cam_pos).to_track_quat("-Z", "Y").to_euler()
    scene.camera = cam_obj

    def add_sun(name, rot_deg, energy, col_hex):
        ld = bpy.data.lights.new(name, type="SUN")
        ld.energy = energy
        ld.color = hex_rgba(col_hex)[:3]
        ld.angle = math.radians(6.5)
        lo = bpy.data.objects.new(name, ld)
        scene.collection.objects.link(lo)
        lo.rotation_euler = Euler([math.radians(a) for a in rot_deg], "XYZ")

    if elev_deg < -45.0:
        add_sun("BottomKey", (142.0, -18.0, 28.0), 3.6, "#FFF4DE")
        add_sun("BottomFill", (152.0, 32.0, -130.0), 1.9, "#9BD8FF")
    else:
        # Canonical zenithal-northwest key light matching TERRAVEIN 3021 (sculpted Filmic shadows)
        add_sun("KeySunNW", (40.0, 22.0, -36.0), 2.75, "#FFF0D0")
        add_sun("FillCoolSE", (58.0, -28.0, 142.0), 0.92, "#7AC5F8")
        add_sun("RimCyanBack", (26.0, 8.0, 178.0), 1.45, "#3CE8FF")
        add_sun("GoldBounce", (72.0, 12.0, 48.0), 0.52, "#F5CE78")

    bpy.context.view_layer.update()
    return scene, cam_obj


def project_uv(scene, cam_obj, pt: Vector):
    co = world_to_camera_view(scene, cam_obj, pt)
    # Convert Blender bottom-left origin -> Flutter top-left UV origin
    u = round(float(co.x), 5)
    v = round(float(1.0 - co.y), 5)
    return [u, v]


def render_shot(out_name, state, res_x, res_y, elev, azim, ortho_scale, target,
                include_micro_rings=False, include_dynamic_runes=False, exposure=0.08):
    clear_scene()
    anchors_3d = build_solar_citadel(
        state=state,
        include_micro_rings=include_micro_rings,
        include_dynamic_runes=include_dynamic_runes,
    )
    scene, cam_obj = setup_render_and_lights(res_x, res_y, elev, azim, ortho_scale, target, state, exposure)
    out_path = os.path.join(STAGE_DIR, out_name)
    scene.render.filepath = out_path
    bpy.ops.render.render(write_still=True)

    return {
        "groundAnchor": project_uv(scene, cam_obj, anchors_3d["groundAnchor"]),
        "pylons": [project_uv(scene, cam_obj, p) for p in anchors_3d["pylons"]],
        "spireBase": project_uv(scene, cam_obj, anchors_3d["spireBase"]),
        "spireTip": project_uv(scene, cam_obj, anchors_3d["spireTip"]),
        "portals": [project_uv(scene, cam_obj, p) for p in anchors_3d["portals"]],
    }


def main():
    t0 = time.time()
    frames = [
        ("bas_solar_intact", "intact", 0, 0, False, False, HERO_ORTHO_SCALE, HERO_TARGET, 0.08),
        ("bas_solar_overload", "overload", 0, 1, False, False, HERO_ORTHO_SCALE, HERO_TARGET, 0.14),
        ("bas_solar_damaged", "damaged", 0, 2, False, False, HERO_ORTHO_SCALE, HERO_TARGET, 0.04),
        ("bas_solar_critical", "critical", 1, 0, False, False, HERO_ORTHO_SCALE, HERO_TARGET, 0.02),
        ("bas_solar_ruin", "ruin", 1, 1, False, False, HERO_ORTHO_SCALE, HERO_TARGET, 0.06),
        ("bas_solar_icon", "icon", 1, 2, True, True, 3.86, (0.0, 0.0, 1.12), 0.16),
    ]

    entries = {}
    for key, state, row, col, rings, runes, oscale, tgt, exp in frames:
        uv = render_shot(
            f"frame_{key}.png",
            state=state,
            res_x=ATLAS_RES,
            res_y=ATLAS_RES,
            elev=HERO_ELEV_DEG,
            azim=HERO_AZIM_DEG,
            ortho_scale=oscale,
            target=tgt,
            include_micro_rings=rings,
            include_dynamic_runes=runes,
            exposure=exp,
        )
        entries[key] = {
            "row": row,
            "col": col,
            "frameW": 512,
            "frameH": 512,
            "orthoScale": oscale,
            "groundAnchor": uv["groundAnchor"],
            "pylons": {
                "n": uv["pylons"][0],
                "e": uv["pylons"][1],
                "s": uv["pylons"][2],
                "w": uv["pylons"][3],
            },
            "pylonList": uv["pylons"],
            "spireBase": uv["spireBase"],
            "spireTip": uv["spireTip"],
            "portals": {
                "sw": uv["portals"][0],
                "se": uv["portals"][1],
                "nw": uv["portals"][2],
                "ne": uv["portals"][3],
            },
            "portalList": uv["portals"],
        }
        print(f"[v650] Rendered {key}: ground={uv['groundAnchor']} pylons={uv['pylons']}")

    # Orthographic & beauty documentation renders for `docs/assets/v650_bas_solar_lumina_production_sheet.png`
    doc_shots = [
        ("ortho_top.png", "icon", ORTHO_RES, ORTHO_RES, 90.0, 0.0, 3.82, (0.0, 0.0, 0.8), True, True, 0.10),
        ("ortho_front.png", "icon", ORTHO_RES, ORTHO_RES, 0.0, 0.0, 3.85, (0.0, 0.0, 1.32), True, True, 0.10),
        ("ortho_side.png", "icon", ORTHO_RES, ORTHO_RES, 0.0, 45.0, 3.85, (0.0, 0.0, 1.32), True, True, 0.10),
        ("ortho_bottom.png", "intact", ORTHO_RES, ORTHO_RES, -90.0, 0.0, 3.62, (0.0, 0.0, 0.0), False, False, 0.12),
        ("beauty_combat.png", "overload", 768, 768, HERO_ELEV_DEG, HERO_AZIM_DEG, HERO_ORTHO_SCALE, HERO_TARGET, True, True, 0.16),
        ("closeup_spire.png", "icon", CLOSEUP_RES, CLOSEUP_RES, 26.0, 12.0, 1.72, (0.0, 0.0, 2.04), False, True, 0.12),
        ("closeup_dome.png", "intact", CLOSEUP_RES, CLOSEUP_RES, 30.0, 14.0, 1.65, (0.0, 0.0, 1.46), False, False, 0.10),
        ("closeup_sphere.png", "overload", CLOSEUP_RES, CLOSEUP_RES, 18.0, 24.0, 0.88, (0.0, -1.21, 1.76), True, False, 0.12),
    ]
    for fname, st, rx, ry, el, az, sc, tg, rg, rn, ex in doc_shots:
        render_shot(fname, st, rx, ry, el, az, sc, tg, rg, rn, ex)
        print(f"[v650] Rendered doc shot {fname}")

    manifest = {
        "schemaVersion": "6.5.0",
        "specId": "bas_solar",
        "displayName": "Cidadela Noosférica Lumina",
        "faction": "solarHuman",
        "assetPath": "assets/atlases/v650/bas_solar_lumina_v650_sheet.png",
        "sheetWidth": 1536,
        "sheetHeight": 1024,
        "cols": 3,
        "rows": 2,
        "frameW": 512,
        "frameH": 512,
        "collisionRadiusMilliCells": 1750,
        "attackRangeMilliCells": 11500,
        "innerCritRangeMilliCells": 7500,
        "cameraAzimuthDeg": HERO_AZIM_DEG,
        "cameraElevationDeg": HERO_ELEV_DEG,
        "entries": entries,
    }
    raw_manifest_path = os.path.join(STAGE_DIR, "raw_manifest.json")
    with open(raw_manifest_path, "w", encoding="utf-8") as fh:
        json.dump(manifest, fh, indent=2, ensure_ascii=False)
    print(f"[v650] All Blender renders complete in {time.time() - t0:.1f}s -> {raw_manifest_path}")


if __name__ == "__main__":
    main()
