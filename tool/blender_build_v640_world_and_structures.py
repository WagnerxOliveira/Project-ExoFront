"""
TERRAVEIN: SOVEREIGNS OF 3021 (v6.4.0+42)
Headless Blender 3.6.23 (bpy EEVEE PBR) 3D Sculptor & RGBA Sprite-Sheet Baker for:
  1. Two Buildable Strategic 3D Mountains with Sculpted Ramps & 12x8 Summits:
       - `world_mountains_v640_sheet.png` (1536x576, 2x1 @ 768x576)
  2. Four Organic 3D Geological Fissures + Tall Flowering Stealth Brush (Base/Canopy)
     + Six Permanent Active-Power [Q] 3D Fractured Craters:
       - `world_nature_craters_v640_sheet.png` (1536x512, 6x2 @ 256x256)
  3. Six Monumental Defensive Crystals + Six Heroic Citadels + Six Tall Defense
     Towers (Elevated Pedestal + Articulated 360 Turret Emitter):
       - `structures_v640_sheet.png` (1024x1536, 4x6 @ 256x256)
  Manifest:
       - `assets/atlases/v640_world_and_structures_manifest.json`
"""

import json
import math
import os
import shutil
import tempfile
import time

import bpy
import bmesh
import numpy as np
from mathutils import Euler, Vector

REPO_ROOT = os.path.abspath(os.path.join(os.path.dirname(__file__), ".."))
OUT_DIR = os.path.join(REPO_ROOT, "assets", "atlases", "v640")
OUT_MOUNTAINS = os.path.join(OUT_DIR, "world_mountains_v640_sheet.png")
OUT_NATURE = os.path.join(OUT_DIR, "world_nature_craters_v640_sheet.png")
OUT_STRUCTURES = os.path.join(OUT_DIR, "structures_v640_sheet.png")
OUT_MANIFEST = os.path.join(REPO_ROOT, "assets", "atlases", "v640_world_and_structures_manifest.json")

SAMPLES = 24

FACTIONS = [
    {
        "id": "solarHuman",
        "prefix": "solar",
        "crystal_id": "str_crystal_solar",
        "hull": "#F1F5F9",
        "hull_alt": "#CBD5E1",
        "dark": "#1E293B",
        "trim": "#EAB308",
        "emit": "#00E5FF",
        "emit2": "#FDE047",
        "rim": "#38BDF8",
    },
    {
        "id": "axiomMachine",
        "prefix": "axiom",
        "crystal_id": "str_crystal_axiom",
        "hull": "#475569",
        "hull_alt": "#CBD5E1",
        "dark": "#0F172A",
        "trim": "#94A3B8",
        "emit": "#00F0FF",
        "emit2": "#7DD3FC",
        "rim": "#22D3EE",
    },
    {
        "id": "chromeCyborg",
        "prefix": "cyborg",
        "crystal_id": "str_crystal_cyborg",
        "hull": "#4B5563",
        "hull_alt": "#94A3B8",
        "dark": "#1A202C",
        "trim": "#DC2626",
        "emit": "#FF2E43",
        "emit2": "#FB923C",
        "rim": "#FF6B6B",
    },
    {
        "id": "astralAlien",
        "prefix": "alien",
        "crystal_id": "str_crystal_alien",
        "hull": "#312E81",
        "hull_alt": "#6D28D9",
        "dark": "#151133",
        "trim": "#C4B5FD",
        "emit": "#D946EF",
        "emit2": "#22D3EE",
        "rim": "#C084FC",
    },
    {
        "id": "gaiaMonster",
        "prefix": "gaia",
        "crystal_id": "str_crystal_gaia",
        "hull": "#1B4332",
        "hull_alt": "#2D6A4F",
        "dark": "#251E15",
        "trim": "#E6DBC3",
        "emit": "#10B981",
        "emit2": "#FACC15",
        "rim": "#4ADE80",
    },
    {
        "id": "phageVirus",
        "prefix": "virus",
        "crystal_id": "str_crystal_virus",
        "hull": "#3B1554",
        "hull_alt": "#7E22CE",
        "dark": "#180A24",
        "trim": "#9333EA",
        "emit": "#EC4899",
        "emit2": "#2DD4BF",
        "rim": "#F472B6",
    },
]


def srgb_to_linear(c):
    if c <= 0.04045:
        return c / 12.92
    return ((c + 0.055) / 1.055) ** 2.4


def hex_rgba(h, a=1.0):
    h = h.lstrip("#")
    return (
        srgb_to_linear(int(h[0:2], 16) / 255.0),
        srgb_to_linear(int(h[2:4], 16) / 255.0),
        srgb_to_linear(int(h[4:6], 16) / 255.0),
        a,
    )


def clear_scene():
    bpy.ops.wm.read_factory_settings(use_empty=True)


def make_mat(name, base_hex, metallic=0.45, roughness=0.30, emit_hex=None, emit_str=0.0, specular=0.5, alpha=1.0):
    mat = bpy.data.materials.new(name=name)
    mat.use_nodes = True
    bsdf = mat.node_tree.nodes.get("Principled BSDF")
    bsdf.inputs["Base Color"].default_value = hex_rgba(base_hex, 1.0)
    bsdf.inputs["Metallic"].default_value = metallic
    bsdf.inputs["Specular"].default_value = specular
    bsdf.inputs["Roughness"].default_value = roughness
    if emit_hex and emit_str > 0.0:
        bsdf.inputs["Emission"].default_value = hex_rgba(emit_hex, 1.0)
        bsdf.inputs["Emission Strength"].default_value = emit_str
    if alpha < 0.999:
        mat.blend_method = "BLEND"
        bsdf.inputs["Alpha"].default_value = alpha
    return mat


def make_palette_mats(f):
    is_org = f["prefix"] in ("gaia", "virus")
    hm = 0.14 if is_org else (0.30 if f["prefix"] == "solar" else 0.72)
    hr = 0.44 if is_org else (0.24 if f["prefix"] == "solar" else 0.28)
    tm = 0.08 if f["prefix"] == "gaia" else (0.26 if f["prefix"] == "virus" else 0.86)
    tr = 0.45 if f["prefix"] == "gaia" else 0.20
    return {
        "hull": make_mat("hull", f["hull"], hm, hr),
        "alt": make_mat("alt", f["hull_alt"], hm * 0.9, hr + 0.04),
        "dark": make_mat("dark", f["dark"], 0.42 if not is_org else 0.14, 0.46),
        "pad": make_mat("pad", "#111A27" if not is_org else "#221C16", 0.36 if not is_org else 0.10, 0.54),
        "trim": make_mat("trim", f["trim"], tm, tr),
        "emit": make_mat("emit", f["emit"], 0.05, 0.12, f["emit"], 2.35),
        "emit_soft": make_mat("emit_soft", f["emit"], 0.10, 0.20, f["emit"], 1.15),
        "emit2": make_mat("emit2", f["emit2"], 0.05, 0.12, f["emit2"], 2.15),
        "crystal": make_mat("crystal", f["emit"], 0.18, 0.06, f["emit"], 1.45, specular=0.95),
        "crystal_hi": make_mat("crystal_hi", f["emit2"], 0.25, 0.05, f["emit2"], 1.75, specular=1.0),
        "white_glow": make_mat("white_glow", "#F8FAFC", 0.0, 0.10, f["emit"], 2.5),
    }


def setup_scene(
    res_x,
    res_y,
    rim_hex="#38BDF8",
    ortho_scale=3.8,
    target=(0.0, 0.0, 0.65),
    elev_deg=35.264,
    azim_deg=36.0,
    exposure=0.14,
):
    scene = bpy.context.scene
    scene.render.engine = "BLENDER_EEVEE"
    scene.eevee.taa_render_samples = SAMPLES
    scene.eevee.use_gtao = True
    scene.eevee.gtao_distance = 0.85
    scene.eevee.gtao_factor = 1.55
    scene.eevee.use_bloom = True
    scene.eevee.bloom_threshold = 1.35
    scene.eevee.bloom_intensity = 0.06
    scene.eevee.bloom_radius = 3.4
    scene.eevee.shadow_cube_size = "512"
    scene.eevee.shadow_cascade_size = "1024"
    scene.render.resolution_x = res_x
    scene.render.resolution_y = res_y
    scene.render.resolution_percentage = 100
    scene.render.film_transparent = True
    scene.render.image_settings.file_format = "PNG"
    scene.render.image_settings.color_mode = "RGBA"
    scene.render.image_settings.compression = 15
    scene.view_settings.view_transform = "Standard"
    scene.view_settings.look = "Medium High Contrast"
    scene.view_settings.exposure = exposure

    world = bpy.data.worlds.new("Studio")
    scene.world = world
    world.use_nodes = True
    bg = world.node_tree.nodes.get("Background")
    bg.inputs["Color"].default_value = hex_rgba("#273A54", 1.0)
    bg.inputs["Strength"].default_value = 1.12

    cam_data = bpy.data.cameras.new("IsoCam")
    cam_data.type = "ORTHO"
    cam_data.ortho_scale = ortho_scale
    cam_data.clip_start = 0.1
    cam_data.clip_end = 150.0
    cam_obj = bpy.data.objects.new("IsoCam", cam_data)
    scene.collection.objects.link(cam_obj)

    dist = 36.0
    elev = math.radians(elev_deg)
    azim = math.radians(azim_deg)
    tgt = Vector(target)
    cam_pos = Vector((
        tgt.x + dist * math.cos(elev) * math.sin(azim),
        tgt.y - dist * math.cos(elev) * math.cos(azim),
        tgt.z + dist * math.sin(elev),
    ))
    cam_obj.location = cam_pos
    cam_obj.rotation_euler = (tgt - cam_pos).to_track_quat("-Z", "Y").to_euler()
    scene.camera = cam_obj

    def add_sun(name, rot_deg, energy, col):
        ld = bpy.data.lights.new(name, type="SUN")
        ld.energy = energy
        ld.color = hex_rgba(col)[:3]
        ld.angle = math.radians(7.0)
        lo = bpy.data.objects.new(name, ld)
        scene.collection.objects.link(lo)
        lo.rotation_euler = Euler([math.radians(a) for a in rot_deg], "XYZ")

    add_sun("KeyNW", (38, -28, -16), 3.7, "#FFF6E6")
    add_sun("FillSE", (58, 22, 142), 1.65, "#AED6FF")
    add_sun("RimBack", (24, 14, 204), 2.15, rim_hex)

    root = bpy.data.objects.new("Root", None)
    scene.collection.objects.link(root)
    return root


def _link(obj, parent, mat, smooth=False, bevel_w=0.0, subdiv=0):
    bpy.context.collection.objects.link(obj)
    obj.parent = parent
    if mat is not None:
        obj.data.materials.append(mat)
    if smooth:
        for p in obj.data.polygons:
            p.use_smooth = True
    if bevel_w > 0.0:
        bv = obj.modifiers.new("Bevel", "BEVEL")
        bv.width = bevel_w
        bv.segments = 2
        bv.limit_method = "ANGLE"
    if subdiv > 0:
        sb = obj.modifiers.new("Sub", "SUBSURF")
        sb.levels = subdiv
        sb.render_levels = subdiv
    return obj


def box(root, mat, size, loc=(0, 0, 0), rot=(0, 0, 0), taper=1.0, bevel=0.022):
    mesh = bpy.data.meshes.new("box")
    bm = bmesh.new()
    bmesh.ops.create_cube(bm, size=1.0)
    sx, sy, sz = size
    for v in bm.verts:
        k = taper if v.co.z > 0 else 1.0
        v.co.x *= sx * k
        v.co.y *= sy * k
        v.co.z *= sz
    bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
    bm.to_mesh(mesh)
    bm.free()
    o = bpy.data.objects.new("box", mesh)
    o.location = loc
    o.rotation_euler = rot
    return _link(o, root, mat, smooth=False, bevel_w=bevel)


def cyl(root, mat, r1, r2, h, segs=8, loc=(0, 0, 0), rot=(0, 0, 0), smooth=True, bevel=0.0):
    mesh = bpy.data.meshes.new("cyl")
    bm = bmesh.new()
    bmesh.ops.create_cone(bm, cap_ends=True, cap_tris=False, segments=segs, radius1=r1, radius2=r2, depth=h)
    bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
    bm.to_mesh(mesh)
    bm.free()
    o = bpy.data.objects.new("cyl", mesh)
    o.location = loc
    o.rotation_euler = rot
    return _link(o, root, mat, smooth=smooth, bevel_w=bevel)


def sphere(root, mat, r, segs=18, rings=12, loc=(0, 0, 0), scale=(1, 1, 1), smooth=True, hemi=False):
    mesh = bpy.data.meshes.new("sph")
    bm = bmesh.new()
    bmesh.ops.create_uvsphere(bm, u_segments=segs, v_segments=rings, radius=r)
    if hemi:
        for v in bm.verts:
            if v.co.z < 0:
                v.co.z = 0.0
    for v in bm.verts:
        v.co.x *= scale[0]
        v.co.y *= scale[1]
        v.co.z *= scale[2]
    bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
    bm.to_mesh(mesh)
    bm.free()
    o = bpy.data.objects.new("sph", mesh)
    o.location = loc
    return _link(o, root, mat, smooth=smooth)


def ico(root, mat, r, subdivs=1, loc=(0, 0, 0), scale=(1, 1, 1), smooth=False, bevel=0.0):
    mesh = bpy.data.meshes.new("ico")
    bm = bmesh.new()
    bmesh.ops.create_icosphere(bm, subdivisions=subdivs, radius=r)
    for v in bm.verts:
        v.co.x *= scale[0]
        v.co.y *= scale[1]
        v.co.z *= scale[2]
    bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
    bm.to_mesh(mesh)
    bm.free()
    o = bpy.data.objects.new("ico", mesh)
    o.location = loc
    return _link(o, root, mat, smooth=smooth, bevel_w=bevel)


def torus(root, mat, major_r, minor_r, maj_seg=32, min_seg=10, loc=(0, 0, 0), rot=(0, 0, 0)):
    mesh = bpy.data.meshes.new("tor")
    bm = bmesh.new()
    verts = []
    for i in range(maj_seg):
        u = 2.0 * math.pi * i / maj_seg
        cu, su = math.cos(u), math.sin(u)
        ring = []
        for j in range(min_seg):
            v = 2.0 * math.pi * j / min_seg
            cv, sv = math.cos(v), math.sin(v)
            rr = major_r + minor_r * cv
            ring.append(bm.verts.new((rr * cu, rr * su, minor_r * sv)))
        verts.append(ring)
    for i in range(maj_seg):
        ni = (i + 1) % maj_seg
        for j in range(min_seg):
            nj = (j + 1) % min_seg
            bm.faces.new((verts[i][j], verts[ni][j], verts[ni][nj], verts[i][nj]))
    bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
    bm.to_mesh(mesh)
    bm.free()
    o = bpy.data.objects.new("tor", mesh)
    o.location = loc
    o.rotation_euler = rot
    return _link(o, root, mat, smooth=True)


def tube_curve(root, mat, points, r_start, r_end, segs=8):
    mesh = bpy.data.meshes.new("tube")
    bm = bmesh.new()
    n = len(points)
    rings = []
    pts = [Vector(p) for p in points]
    for i, p in enumerate(pts):
        t = i / max(1, n - 1)
        rad = r_start * (1.0 - t) + r_end * t
        if i == 0:
            tang = (pts[1] - pts[0]).normalized()
        elif i == n - 1:
            tang = (pts[-1] - pts[-2]).normalized()
        else:
            tang = (pts[i + 1] - pts[i - 1]).normalized()
        up = Vector((0, 0, 1)) if abs(tang.z) < 0.92 else Vector((1, 0, 0))
        side = tang.cross(up).normalized()
        binorm = tang.cross(side).normalized()
        ring = []
        for j in range(segs):
            a = 2.0 * math.pi * j / segs
            offset = (side * math.cos(a) + binorm * math.sin(a)) * rad
            ring.append(bm.verts.new(p + offset))
        rings.append(ring)
    for i in range(n - 1):
        for j in range(segs):
            nj = (j + 1) % segs
            bm.faces.new((rings[i][j], rings[i + 1][j], rings[i + 1][nj], rings[i][nj]))
    bm.faces.new(list(reversed(rings[0])))
    bm.faces.new(rings[-1])
    bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
    bm.to_mesh(mesh)
    bm.free()
    o = bpy.data.objects.new("tube", mesh)
    return _link(o, root, mat, smooth=True)


def hash2(x, y, seed=17):
    n = math.sin(x * 127.1 + y * 311.7 + seed * 74.7) * 43758.5453123
    return n - math.floor(n)


def smooth_noise2(x, y, seed=17):
    ix, iy = math.floor(x), math.floor(y)
    fx, fy = x - ix, y - iy
    ux = fx * fx * (3.0 - 2.0 * fx)
    uy = fy * fy * (3.0 - 2.0 * fy)
    a = hash2(ix, iy, seed)
    b = hash2(ix + 1, iy, seed)
    c = hash2(ix, iy + 1, seed)
    d = hash2(ix + 1, iy + 1, seed)
    return (a * (1.0 - ux) + b * ux) * (1.0 - uy) + (c * (1.0 - ux) + d * ux) * uy


def fbm2(x, y, seed=17, octaves=4):
    val = 0.0
    amp = 0.5
    freq = 1.0
    for k in range(octaves):
        val += amp * (smooth_noise2(x * freq, y * freq, seed + k * 31) * 2.0 - 1.0)
        freq *= 2.07
        amp *= 0.5
    return val


# =============================================================================
# 1. TWO TACTICAL BUILDABLE MOUNTAINS (768x576, elev=45 deg, azim=0, ortho=26.4)
# Exact 1:1 grid registration with SimulationWorld:
#   outerHalfX=11, outerHalfY=8, plateauHalfX=6, plateauHalfY=4, rampHalfW=2
#   Z_top = 1.45 / cos(45 deg) = 2.0506; Y_blender = -wy_rel / sin(45 deg)
# =============================================================================
def add_boulder_cluster(root, mat_rock, mat_moss, loc, rad, seed, rounded=False):
    mesh = bpy.data.meshes.new("boulder")
    bm = bmesh.new()
    bmesh.ops.create_icosphere(bm, subdivisions=3, radius=1.0)
    sx, sy, sz = rad
    for v in bm.verts:
        p = v.co
        n_coarse = fbm2(p.x * 1.9 + seed, p.y * 1.9 + p.z * 1.6, seed=seed, octaves=3)
        n_crag = abs(fbm2(p.x * 4.4 + seed * 1.3, p.y * 4.4 - p.z * 3.1, seed=seed + 19, octaves=2))
        fac = (0.86 + 0.22 * n_coarse - 0.08 * n_crag) if rounded else (0.78 + 0.30 * abs(n_coarse) - 0.14 * n_crag)
        v.co.x *= sx * fac
        v.co.y *= sy * fac
        v.co.z *= sz * fac
    bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
    bm.to_mesh(mesh)
    bm.free()
    o = bpy.data.objects.new("boulder", mesh)
    o.location = loc
    o.rotation_euler = (
        fbm2(seed, 1.3, seed) * 0.28,
        fbm2(seed, 2.7, seed) * 0.28,
        hash2(seed, 5.1, seed) * math.pi * 2.0,
    )
    _link(o, root, mat_rock, smooth=True)

    # Organic weathered alpine moss patch hugging boulder crest closely
    if mat_moss is not None and hash2(seed, 9.2, seed) > 0.30:
        cap_r = (sx * 0.56, sy * 0.48, sz * 0.16)
        mesh_m = bpy.data.meshes.new("moss_cap")
        bm_m = bmesh.new()
        bmesh.ops.create_icosphere(bm_m, subdivisions=2, radius=1.0)
        for v in bm_m.verts:
            if v.co.z < -0.10:
                v.co.z = -0.10
            m_jit = 0.84 + 0.34 * fbm2(v.co.x * 3.2 + seed, v.co.y * 3.2, seed + 5)
            v.co.x *= cap_r[0] * m_jit
            v.co.y *= cap_r[1] * m_jit
            v.co.z *= cap_r[2]
        bmesh.ops.recalc_face_normals(bm_m, faces=bm_m.faces)
        bm_m.to_mesh(mesh_m)
        bm_m.free()
        mo = bpy.data.objects.new("moss_cap", mesh_m)
        mo.location = (loc[0] - sx * 0.06, loc[1] + sy * 0.08, loc[2] + sz * 0.62)
        _link(mo, root, mat_moss, smooth=True)


def build_tactical_mountain(root, variant):
    """
    variant='west': stacked rugged granite bastion, ramp on -X (West).
    variant='east': stacked rounded mossy monolith boulders, ramp on +X (East).
    """
    is_west = variant == "west"
    ramp_side = -1.0 if is_west else 1.0
    seed = 101 if is_west else 202

    # Shared PBR mountain materials matching organic granite/moss palette
    mat_rock = make_mat(
        "mtn_rock",
        "#595D56" if is_west else "#6B6255",
        metallic=0.04,
        roughness=0.88 if is_west else 0.78,
        specular=0.22,
    )
    mat_rock_dark = make_mat(
        "mtn_dark",
        "#323531" if is_west else "#3D3831",
        metallic=0.04,
        roughness=0.92,
        specular=0.14,
    )
    mat_deck = make_mat(
        "mtn_deck",
        "#485D32" if is_west else "#516036",
        metallic=0.02,
        roughness=0.86,
        specular=0.16,
    )
    mat_moss = make_mat(
        "mtn_moss",
        "#4C731D",
        metallic=0.02,
        roughness=0.85,
        specular=0.16,
    )
    mat_step = make_mat(
        "mtn_step",
        "#868276" if is_west else "#918878",
        metallic=0.06,
        roughness=0.74,
        specular=0.26,
    )
    mat_trim = make_mat(
        "mtn_vein",
        "#00E5FF" if is_west else "#F59E0B",
        metallic=0.35,
        roughness=0.30,
        emit_hex="#00E5FF" if is_west else "#F59E0B",
        emit_str=0.85,
    )

    sin45 = math.sin(math.radians(45.0))
    cos45 = math.cos(math.radians(45.0))
    z_top = 1.45 / cos45

    # Polar-concentric ring terrain mesh: zero grid sawtooth corners!
    n_ang, n_rad = 96, 36
    mesh = bpy.data.meshes.new("MountainTerrain")
    bm = bmesh.new()

    def eval_height(wx, wy):
        dx_plat = max(0.0, abs(wx) - 6.0)
        dy_plat = max(0.0, abs(wy) - 4.0)
        plat_d = math.hypot(dx_plat, dy_plat)
        in_ramp_x = (-11.6 <= wx <= -5.8) if ramp_side < 0 else (5.8 <= wx <= 11.6)
        ramp_y_abs = abs(wy)
        ell = (wx / 11.6) ** 2 + (wy / 8.4) ** 2

        if dx_plat == 0.0 and dy_plat == 0.0:
            z = z_top + fbm2(wx * 0.9, wy * 0.9, seed + 11) * 0.022
            return z, 2

        if in_ramp_x and ramp_y_abs <= 2.45:
            dist_from_edge = (-6.0 - wx) if ramp_side < 0 else (wx - 6.0)
            t = max(0.0, min(1.0, 1.0 - dist_from_edge / 5.4))
            edge_w = max(0.0, (ramp_y_abs - 1.95) / 0.5)
            z = z_top * (t ** 0.96) + 0.04 * edge_w
            return z, (4 if ramp_y_abs <= 2.08 else 0)

        wall_t = max(0.0, min(1.0, 1.0 - math.sqrt(max(0.0, ell - 0.30)) / 0.88))
        terrace = wall_t * 0.72 + fbm2(wx * 0.72, wy * 0.72, seed + 33) * 0.24 * wall_t
        rim_fall = math.exp(-plat_d * 0.40)
        z = max(0.0, z_top * (0.24 * wall_t + 0.76 * rim_fall) * 0.88 + terrace * 0.26)
        if in_ramp_x and ramp_y_abs <= 2.95:
            t_blend = (ramp_y_abs - 2.45) / 0.50
            dist_from_edge = (-6.0 - wx) if ramp_side < 0 else (wx - 6.0)
            t_r = max(0.0, min(1.0, 1.0 - dist_from_edge / 5.4))
            z = (z_top * t_r) * (1.0 - t_blend) + z * t_blend
        return z, (1 if z < z_top * 0.44 else 0)

    ring_verts = []
    center_v = bm.verts.new((0.0, 0.0, z_top))
    for ir in range(1, n_rad + 1):
        fr = ir / n_rad
        row = []
        for ia in range(n_ang):
            ang = (2.0 * math.pi * ia) / n_ang
            org_jit = 1.0 + 0.045 * fbm2(math.cos(ang) * 2.5, math.sin(ang) * 2.5, seed + 7) * fr
            wx = math.cos(ang) * 11.7 * fr * org_jit
            wy = math.sin(ang) * 8.45 * fr * org_jit
            z, m_idx = eval_height(wx, wy)
            if ir == n_rad:
                z = -0.04
            yb = -wy / sin45
            row.append((bm.verts.new((wx, yb, z)), m_idx))
        ring_verts.append(row)

    # Connect center fan + concentric quads
    for ia in range(n_ang):
        nia = (ia + 1) % n_ang
        f0 = bm.faces.new((center_v, ring_verts[0][ia][0], ring_verts[0][nia][0]))
        f0.material_index = 2
    for ir in range(n_rad - 1):
        for ia in range(n_ang):
            nia = (ia + 1) % n_ang
            v00, m00 = ring_verts[ir][ia]
            v01, m01 = ring_verts[ir][nia]
            v11, m11 = ring_verts[ir + 1][nia]
            v10, _ = ring_verts[ir + 1][ia]
            f = bm.faces.new((v00, v10, v11, v01))
            f.material_index = m00

    bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
    bm.to_mesh(mesh)
    bm.free()

    mobj = bpy.data.objects.new("MountainTerrain", mesh)
    for m in (mat_rock, mat_rock_dark, mat_deck, mat_moss, mat_step):
        mobj.data.materials.append(m)
    bpy.context.collection.objects.link(mobj)
    mobj.parent = root
    for p in mobj.data.polygons:
        p.use_smooth = True

    # Sculpted stone steps & curb bollards along the ramp
    for k in range(8):
        t = (k + 0.5) / 8.0
        wx = (-11.1 + t * 5.1) if ramp_side < 0 else (11.1 - t * 5.1)
        z_step = z_top * t * 0.96
        box(
            root,
            mat_step,
            (0.56, 3.85 / sin45, 0.22),
            loc=(wx, 0.0, z_step - 0.02),
            bevel=0.03,
        )
    # Stone curb blocks + subtle tactical beacons along ramp borders
    for k in range(5):
        t = (k + 0.4) / 5.0
        wx = (-10.9 + t * 4.8) if ramp_side < 0 else (10.9 - t * 4.8)
        z_curb = z_top * t
        for side in (-1.0, 1.0):
            wy = side * 2.25
            yb = -wy / sin45
            box(root, mat_rock_dark, (0.72, 0.52 / sin45, 0.36), loc=(wx, yb, z_curb + 0.14), bevel=0.05)
            if k in (0, 2, 4):
                cyl(root, mat_trim, 0.12, 0.09, 0.12, segs=6, loc=(wx, yb, z_curb + 0.36), smooth=False)

    # Stacked giant granite boulders (west) / layered rounded mossy boulders (east) around cliff walls
    boulder_specs = []
    for k in range(34):
        ang = (k / 34.0) * math.pi * 2.0 + hash2(k, seed, seed) * 0.22
        wx = math.cos(ang) * (8.2 + hash2(k, 2.0, seed) * 2.1)
        wy = math.sin(ang) * (5.7 + hash2(k, 4.0, seed) * 1.4)
        # Keep the navigable ramp entrance & central deck 100% open!
        in_ramp_lane = (wx < -5.2 if ramp_side < 0 else wx > 5.2) and abs(wy) < 3.1
        if in_ramp_lane:
            continue
        if abs(wx) < 6.4 and abs(wy) < 4.5:
            continue
        z_base = z_top * (0.28 + 0.45 * hash2(k, 8.0, seed))
        boulder_specs.append((wx, wy, z_base, k + 50))

    # Secondary upper rim stacked boulders forming classic layered mountain ridges
    for k in range(18):
        ang = (k / 18.0) * math.pi * 2.0 + 0.18
        wx = math.cos(ang) * 7.1
        wy = math.sin(ang) * 4.85
        in_ramp_lane = (wx < -5.2 if ramp_side < 0 else wx > 5.2) and abs(wy) < 2.8
        if in_ramp_lane:
            continue
        boulder_specs.append((wx, wy, z_top * 0.72, k + 150))

    for wx, wy, zb, bseed in boulder_specs:
        yb = -wy / sin45
        rw = 1.15 + hash2(bseed, 3.1, seed) * 0.95
        rh = 1.05 + hash2(bseed, 5.7, seed) * 0.85
        rz = 0.75 + hash2(bseed, 9.3, seed) * 0.72
        use_moss = mat_moss if (hash2(bseed, 12.1, seed) > 0.25) else None
        add_boulder_cluster(
            root,
            mat_rock if bseed % 3 != 0 else mat_rock_dark,
            use_moss,
            loc=(wx, yb, zb),
            rad=(rw, rh / sin45, rz),
            seed=bseed,
            rounded=not is_west,
        )

    # Crisp beveled plateau masonry trim flagstones framing the flat 12x8 buildable zone
    for side_y in (-4.05, 4.05):
        yb = -side_y / sin45
        box(root, mat_step, (11.6, 0.36 / sin45, 0.14), loc=(0.0, yb, z_top - 0.02), bevel=0.03)
    opp_x = 6.05 if ramp_side < 0 else -6.05
    box(root, mat_step, (0.36, 8.1 / sin45, 0.14), loc=(opp_x, 0.0, z_top - 0.02), bevel=0.03)


# =============================================================================
# 2. GEOLOGICAL FISSURES (4), STEALTH BRUSH (BASE/CANOPY) & [Q] CRATERS (6)
# =============================================================================
def build_geological_fissure(root, variant_idx):
    """Compact rocky 3D ground fissure inspired by `media_1796910600772_9fab7ffd.png`."""
    mat_dirt = make_mat("fis_dirt", "#4A3B2C", metallic=0.02, roughness=0.92, specular=0.14)
    mat_rock = make_mat("fis_rock", "#56534C", metallic=0.05, roughness=0.84, specular=0.22)
    mat_deep = make_mat("fis_deep", "#161310", metallic=0.05, roughness=0.95, specular=0.08)
    mat_gleam = make_mat("fis_gleam", "#124E5B", metallic=0.10, roughness=0.35, emit_hex="#00B4D8", emit_str=0.45)

    seed = 400 + variant_idx * 47
    ang_base = (variant_idx * 0.42) - 0.45

    def crack_spine_dist(x, y):
        # Rotate into crack local coords
        ca, sa = math.cos(ang_base), math.sin(ang_base)
        u = x * ca + y * sa
        v = -x * sa + y * ca
        wiggle = math.sin(u * 2.6 + variant_idx) * 0.18 + math.cos(u * 5.2 - variant_idx) * 0.07
        d_main = abs(v - wiggle) + max(0.0, abs(u) - 0.92) * 1.4
        if variant_idx == 3:
            # Organic fork crack
            d_branch = abs(v - (u * 0.72 + 0.08)) + max(0.0, u < 0.0 and -u * 3.0 or max(0.0, u - 0.78) * 1.5)
            d_main = min(d_main, d_branch)
        return d_main, u, v

    # Polar concentric mesh: ultra-smooth organic perimeter without blocky grid sawtooth!
    n_ang, n_rad = 84, 28
    mesh = bpy.data.meshes.new("FissureMesh")
    bm = bmesh.new()
    verts = []
    center_z = -0.44
    center_v = bm.verts.new((0.0, 0.0, center_z))

    def eval_fis(x, y):
        rr = math.hypot(x, y)
        d_crk, _, _ = crack_spine_dist(x, y)
        rim_bump = math.exp(-((d_crk - 0.25) ** 2) / 0.032) * 0.16 * (0.7 + 0.55 * abs(fbm2(x * 3.5, y * 3.5, seed)))
        pit = -math.exp(-(d_crk ** 2) / 0.018) * 0.44
        env = max(0.0, 1.0 - max(0.0, rr - 0.85) / 0.50)
        z = (pit + rim_bump) * env + (fbm2(x * 4.5, y * 4.5, seed + 5) * 0.04) * env
        m_idx = 2 if pit < -0.17 else (1 if rim_bump > 0.052 else 0)
        return z, m_idx

    for ir in range(1, n_rad + 1):
        fr = ir / n_rad
        row = []
        for ia in range(n_ang):
            a = (2.0 * math.pi * ia) / n_ang
            jit = 1.0 + 0.16 * fbm2(math.cos(a) * 2.4, math.sin(a) * 2.4, seed + 13) * fr
            x = math.cos(a) * 1.24 * fr * jit
            y = math.sin(a) * 1.12 * fr * jit
            z, m_idx = eval_fis(x, y)
            if ir == n_rad:
                z = -0.02
            row.append((bm.verts.new((x, y, z)), m_idx))
        verts.append(row)

    for ia in range(n_ang):
        nia = (ia + 1) % n_ang
        f0 = bm.faces.new((center_v, verts[0][ia][0], verts[0][nia][0]))
        f0.material_index = 2
    for ir in range(n_rad - 1):
        for ia in range(n_ang):
            nia = (ia + 1) % n_ang
            v00, m00 = verts[ir][ia]
            v01, _ = verts[ir][nia]
            v11, _ = verts[ir + 1][nia]
            v10, _ = verts[ir + 1][ia]
            f = bm.faces.new((v00, v10, v11, v01))
            f.material_index = m00

    bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
    bm.to_mesh(mesh)
    bm.free()
    obj = bpy.data.objects.new("FissureMesh", mesh)
    for m in (mat_dirt, mat_rock, mat_deep):
        obj.data.materials.append(m)
    bpy.context.collection.objects.link(obj)
    obj.parent = root
    for p in obj.data.polygons:
        p.use_smooth = True

    # Subtle mineral gleam deep in bottom crack + 12 small faceted rock chunks along rim
    cyl(root, mat_gleam, 0.14, 0.04, 0.02, segs=6, loc=(0.0, 0.0, -0.34), rot=(0, 0, ang_base), smooth=False)
    for k in range(12):
        u = -0.82 + (k / 11.0) * 1.64
        side = -1.0 if k % 2 == 0 else 1.0
        off = 0.24 + hash2(k, 2.3, seed) * 0.20
        ca, sa = math.cos(ang_base), math.sin(ang_base)
        vx = u * ca - side * off * sa
        vy = u * sa + side * off * ca + math.sin(u * 2.6 + variant_idx) * 0.14
        rx = 0.09 + hash2(k, 7.1, seed) * 0.12
        ry = 0.08 + hash2(k, 8.9, seed) * 0.10
        ico(root, mat_rock, 1.0, subdivs=2, loc=(vx, vy, 0.06), scale=(rx, ry, rx * 0.58), smooth=True)


def build_stealth_brush_base(root):
    mat_soil = make_mat("brush_soil", "#233617", metallic=0.01, roughness=0.92, specular=0.10)
    mat_grass_dark = make_mat("brush_gd", "#2D6A22", metallic=0.02, roughness=0.72, specular=0.22)
    cyl(root, mat_soil, 1.38, 1.24, 0.03, segs=24, loc=(0, 0, 0.01), smooth=True)
    # Dense low mossy clumps & fern rosettes around stealth brush perimeter
    for k in range(44):
        a = k * 2.39996  # Golden angle phyllotaxis
        r = 0.25 + 1.02 * math.sqrt(k / 44.0)
        x, y = math.cos(a) * r, math.sin(a) * r
        for b in range(3):
            ba = a + (b - 1) * 0.7
            pts = [
                (x, y, 0.0),
                (x + math.cos(ba) * 0.10, y + math.sin(ba) * 0.10, 0.16),
                (x + math.cos(ba) * 0.22, y + math.sin(ba) * 0.22, 0.28),
            ]
            tube_curve(root, mat_grass_dark, pts, 0.042, 0.008, segs=4)


def build_stealth_brush_canopy(root):
    """Lush, flowering tall hiding brush faithful to `media_1796910587044_aec162de.png`."""
    mat_blade_a = make_mat("blade_a", "#3A8F27", metallic=0.02, roughness=0.62, specular=0.26)
    mat_blade_b = make_mat("blade_b", "#57B438", metallic=0.02, roughness=0.58, specular=0.30)
    mat_petal_white = make_mat("flower_w", "#F8FAFC", metallic=0.02, roughness=0.42, emit_hex="#FFFFFF", emit_str=0.22)
    mat_petal_gold = make_mat("flower_g", "#FACC15", metallic=0.04, roughness=0.40, emit_hex="#FDE047", emit_str=0.28)
    mat_core = make_mat("flower_c", "#D97706", metallic=0.05, roughness=0.50)

    # Combine 210 curved tall grass ribbon blades into 2 fast bmesh objects (darker + sunlit blades)
    for pass_idx, mat in enumerate((mat_blade_a, mat_blade_b)):
        mesh = bpy.data.meshes.new(f"Blades_{pass_idx}")
        bm = bmesh.new()
        count = 115
        for k in range(count):
            seed_k = k + pass_idx * 120
            a = seed_k * 2.39996
            rr = 0.22 + 1.06 * math.sqrt((k + 0.5) / count)
            bx, by = math.cos(a) * rr, math.sin(a) * rr
            lean_a = a + (hash2(k, 1.7, seed_k) - 0.5) * 0.95
            h = (0.48 + hash2(k, 3.3, seed_k) * 0.42) * (0.82 if rr > 1.05 else 1.0)
            w0 = 0.055
            tilt = 0.26 + hash2(k, 5.1, seed_k) * 0.22
            sx, sy = -math.sin(lean_a), math.cos(lean_a)
            dx, dy = math.cos(lean_a), math.sin(lean_a)
            rings = []
            for s, t in enumerate((0.0, 0.36, 0.72, 1.0)):
                wt = w0 * (1.0 - t * 0.92)
                px = bx + dx * tilt * (t * t)
                py = by + dy * tilt * (t * t)
                pz = h * t
                v_l = bm.verts.new((px - sx * wt, py - sy * wt, pz))
                v_r = bm.verts.new((px + sx * wt, py + sy * wt, pz))
                rings.append((v_l, v_r))
            for s in range(3):
                bm.faces.new((rings[s][0], rings[s][1], rings[s + 1][1], rings[s + 1][0]))
        bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
        bm.to_mesh(mesh)
        bm.free()
        o = bpy.data.objects.new(f"Blades_{pass_idx}", mesh)
        _link(o, root, mat, smooth=True)

    # 30 Blooming white & warm-gold wildflowers nestled among tall grass blades
    for k in range(30):
        a = k * 2.39996 + 0.4
        rr = 0.24 + 0.96 * math.sqrt((k + 0.5) / 30.0)
        fx, fy = math.cos(a) * rr, math.sin(a) * rr
        fz = 0.44 + hash2(k, 9.7, 777) * 0.34
        is_gold = (k % 5 == 0) or (k % 7 == 0)
        pmat = mat_petal_gold if is_gold else mat_petal_white
        sphere(root, mat_core if not is_gold else mat_petal_gold, 0.036, segs=8, rings=6, loc=(fx, fy, fz))
        for p in range(5):
            pa = p * (2.0 * math.pi / 5.0) + k * 0.3
            sphere(
                root,
                pmat,
                0.048,
                segs=6,
                rings=4,
                loc=(fx + math.cos(pa) * 0.056, fy + math.sin(pa) * 0.056, fz - 0.005),
                scale=(1.25, 0.75, 0.35),
            )


def build_ability_crater_q(root, fac):
    """Sculpted 3D permanent Active Power [Q] crater with raised rim, cracks & faction energy core."""
    pref = fac["prefix"]
    seed = 900 + hash(pref) % 100
    rim_tint = {
        "solar": "#5B5343",
        "axiom": "#3B4656",
        "cyborg": "#44342F",
        "alien": "#3D3252",
        "gaia": "#433C2E",
        "virus": "#3A2C47",
    }[pref]
    mat_outer = make_mat("cq_out", rim_tint, metallic=0.04, roughness=0.90, specular=0.16)
    mat_rock = make_mat("cq_rock", "#5A5854", metallic=0.08, roughness=0.82, specular=0.22)
    mat_pit = make_mat("cq_pit", "#161412", metallic=0.06, roughness=0.95, specular=0.10)
    mat_vein = make_mat("cq_vein", fac["emit"], metallic=0.12, roughness=0.28, emit_hex=fac["emit"], emit_str=0.85)
    mat_vein2 = make_mat("cq_vein2", fac["emit2"], metallic=0.12, roughness=0.28, emit_hex=fac["emit2"], emit_str=0.72)

    n_ang, n_rad = 84, 30
    mesh = bpy.data.meshes.new("AbilityCraterQ")
    bm = bmesh.new()
    verts = []
    center_v = bm.verts.new((0.0, 0.0, -0.56))

    def eval_cq(x, y):
        rr = math.hypot(x, y)
        ang = math.atan2(y, x)
        ang_w = math.sin(ang * 5.0 + seed) * 0.07 + math.cos(ang * 9.0 - seed) * 0.04
        r_eff = rr + ang_w
        crack = abs(math.sin(ang * 6.0 + fbm2(x * 2.0, y * 2.0, seed) * 2.2))
        crack_cut = (1.0 - min(1.0, crack / 0.13)) * 0.14 if 0.35 < rr < 1.32 else 0.0
        rim = math.exp(-((r_eff - 0.88) ** 2) / 0.046) * 0.34
        basin = -math.exp(-(r_eff ** 2) / 0.36) * 0.56
        rough = fbm2(x * 4.2, y * 4.2, seed + 19) * 0.055 * max(0.0, 1.0 - rr / 1.45)
        z = basin + rim - crack_cut + rough
        m_idx = 2 if (r_eff < 0.52 or crack_cut > 0.07) else (1 if rim > 0.11 else 0)
        return z, m_idx

    for ir in range(1, n_rad + 1):
        fr = ir / n_rad
        row = []
        for ia in range(n_ang):
            ang = (2.0 * math.pi * ia) / n_ang
            jit = 1.0 + 0.09 * fbm2(math.cos(ang) * 2.8, math.sin(ang) * 2.8, seed + 29) * fr
            x = math.cos(ang) * 1.40 * fr * jit
            y = math.sin(ang) * 1.24 * fr * jit
            z, m_idx = eval_cq(x, y)
            if ir == n_rad:
                z = -0.02
            row.append((bm.verts.new((x, y, z)), m_idx))
        verts.append(row)

    for ia in range(n_ang):
        nia = (ia + 1) % n_ang
        f0 = bm.faces.new((center_v, verts[0][ia][0], verts[0][nia][0]))
        f0.material_index = 2
    for ir in range(n_rad - 1):
        for ia in range(n_ang):
            nia = (ia + 1) % n_ang
            v00, m00 = verts[ir][ia]
            v01, _ = verts[ir][nia]
            v11, _ = verts[ir + 1][nia]
            v10, _ = verts[ir + 1][ia]
            f = bm.faces.new((v00, v10, v11, v01))
            f.material_index = m00

    bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
    bm.to_mesh(mesh)
    bm.free()
    obj = bpy.data.objects.new("AbilityCraterQ", mesh)
    for m in (mat_outer, mat_rock, mat_pit):
        obj.data.materials.append(m)
    bpy.context.collection.objects.link(obj)
    obj.parent = root
    for p in obj.data.polygons:
        p.use_smooth = True

    # Raised fractured stone slabs around rim
    for k in range(10):
        a = k * (math.pi * 2.0 / 10.0) + 0.18
        r = 0.86 + hash2(k, 2.0, seed) * 0.20
        box(
            root,
            mat_rock,
            (0.22, 0.15, 0.11),
            loc=(math.cos(a) * r, math.sin(a) * r * 0.90, 0.14),
            rot=(0.15, -0.22, a),
            bevel=0.025,
        )

    # Discreet recessed glowing energy seams inside the bottom crater fractures
    for k in range(6):
        a = k * (math.pi / 3.0) + 0.3
        pts = [
            (math.cos(a) * 0.10, math.sin(a) * 0.10, -0.44),
            (math.cos(a) * 0.42, math.sin(a) * 0.40, -0.32),
            (math.cos(a) * 0.72, math.sin(a) * 0.68, -0.14),
        ]
        tube_curve(root, mat_vein if k % 2 == 0 else mat_vein2, pts, 0.020, 0.006, segs=4)

    if pref in ("solar", "alien"):
        for k in range(4):
            a = k * (math.pi * 0.5) + 0.4
            cyl(
                root,
                mat_vein2 if k % 2 == 0 else mat_vein,
                0.055,
                0.008,
                0.24,
                segs=5,
                loc=(math.cos(a) * 0.26, math.sin(a) * 0.24, -0.30),
                rot=(0.25 * math.sin(a), -0.25 * math.cos(a), a),
                smooth=False,
            )
    elif pref in ("gaia", "virus"):
        for k in range(5):
            a = k * (2.0 * math.pi / 5.0)
            sphere(root, mat_vein, 0.065, loc=(math.cos(a) * 0.28, math.sin(a) * 0.26, -0.34), scale=(1.0, 1.0, 0.55))
    elif pref in ("axiom", "cyborg"):
        torus(root, mat_vein, 0.26, 0.018, maj_seg=8 if pref == "axiom" else 16, min_seg=6, loc=(0, 0, -0.36))


# =============================================================================
# 3. 6 CRYSTALS, 6 MONUMENTAL CITADELS & 6 TALL DEFENSE TOWERS (BASE + TURRET)
# =============================================================================
def build_defensive_crystal(root, m, fac):
    pref = fac["prefix"]
    # Monumental socket extractor ring + 4 anchored stabilizer claws + glowing Mana core
    cyl(root, m["dark"], 1.18, 1.06, 0.16, segs=8, loc=(0, 0, 0.08), rot=(0, 0, math.pi / 8.0), smooth=False, bevel=0.02)
    cyl(root, m["hull"], 0.84, 0.78, 0.12, segs=8, loc=(0, 0, 0.22), rot=(0, 0, math.pi / 8.0), smooth=False, bevel=0.02)
    torus(root, m["emit_soft"], 0.94, 0.030, maj_seg=24, min_seg=6, loc=(0, 0, 0.18))
    cyl(root, m["emit"], 0.42, 0.42, 0.04, segs=16, loc=(0, 0, 0.29))

    # 4 radial articulated clamping arms
    for k in range(4):
        a = k * math.pi * 0.5 + math.pi * 0.25
        ca, sa = math.cos(a), math.sin(a)
        pts = [
            (ca * 1.18, sa * 1.18, 0.04),
            (ca * 0.92, sa * 0.92, 0.48),
            (ca * 0.62, sa * 0.62, 0.68),
        ]
        tube_curve(root, m["trim"], pts, 0.075, 0.052, segs=6)
        sphere(root, m["emit2"], 0.085, loc=(ca * 0.60, sa * 0.60, 0.70))

    # Faction-signature levitating sculpted giant crystal geometry
    if pref == "solar":
        # Royal double-terminated diamond prism + golden astrolabe ring
        cyl(root, m["crystal"], 0.01, 0.56, 0.72, segs=6, loc=(0, 0, 0.88), smooth=False)
        cyl(root, m["crystal_hi"], 0.56, 0.01, 0.92, segs=6, loc=(0, 0, 1.70), smooth=False)
        torus(root, m["trim"], 0.78, 0.036, maj_seg=28, min_seg=8, loc=(0, 0, 1.28), rot=(0.45, 0.25, 0))
        sphere(root, m["white_glow"], 0.20, loc=(0, 0, 1.28))
    elif pref == "axiom":
        # Quantum Tesseract crystal cube perched on tip + orbiting octahedral nodes
        ico(root, m["crystal"], 0.56, subdivs=0, loc=(0, 0, 1.32), scale=(0.95, 0.95, 1.45), smooth=False, bevel=0.04)
        torus(root, m["emit"], 0.80, 0.034, maj_seg=4, min_seg=6, loc=(0, 0, 1.32), rot=(0, 0, math.pi / 4.0))
        torus(root, m["trim"], 0.92, 0.028, maj_seg=8, min_seg=6, loc=(0, 0, 1.32), rot=(0.6, 0.0, 0.0))
        for k in range(3):
            a = k * (2.0 * math.pi / 3.0)
            ico(root, m["crystal_hi"], 0.14, subdivs=0, loc=(math.cos(a) * 0.82, math.sin(a) * 0.82, 1.32), smooth=False)
    elif pref == "cyborg":
        # Twin thermo-forged crimson crystal blades flanking central plasma rod
        for sx in (-0.30, 0.30):
            box(root, m["crystal"], (0.32, 0.34, 1.28), loc=(sx, 0, 1.32), rot=(0, sx * 0.25, 0), taper=0.25, bevel=0.03)
        cyl(root, m["white_glow"], 0.18, 0.14, 1.56, segs=8, loc=(0, 0, 1.36), smooth=False)
        torus(root, m["trim"], 0.72, 0.048, maj_seg=16, min_seg=8, loc=(0, 0, 1.15), rot=(0.25, 0, 0))
    elif pref == "alien":
        # Tri-spiral Quasar shard cluster floating inside dual warp rings
        cyl(root, m["crystal"], 0.02, 0.42, 0.75, segs=5, loc=(0, 0, 0.88), smooth=False)
        cyl(root, m["crystal_hi"], 0.42, 0.01, 1.05, segs=5, loc=(0, 0, 1.78), smooth=False)
        for k in range(3):
            a = k * (2.0 * math.pi / 3.0)
            cyl(root, m["emit2"], 0.16, 0.01, 0.82, segs=4, loc=(math.cos(a) * 0.48, math.sin(a) * 0.48, 1.34), rot=(0, 0, a), smooth=False)
        torus(root, m["emit"], 0.84, 0.028, maj_seg=28, min_seg=6, loc=(0, 0, 1.32), rot=(0.65, 0.35, 0))
    elif pref == "gaia":
        # Bio-amber heart crystal cradled by ascending ivory-chitin petal fangs
        cyl(root, m["crystal"], 0.04, 0.52, 0.72, segs=7, loc=(0, 0, 0.92), smooth=False)
        cyl(root, m["crystal_hi"], 0.52, 0.02, 0.86, segs=7, loc=(0, 0, 1.70), smooth=False)
        for k in range(5):
            a = k * (2.0 * math.pi / 5.0)
            pts = [
                (math.cos(a) * 0.72, math.sin(a) * 0.72, 0.32),
                (math.cos(a) * 0.62, math.sin(a) * 0.62, 0.96),
                (math.cos(a) * 0.34, math.sin(a) * 0.34, 1.48),
            ]
            tube_curve(root, m["trim"], pts, 0.085, 0.028, segs=6)
    else:  # virus
        # Capsid icosahedron crystal pierced by double helical nanoviral spires
        ico(root, m["crystal"], 0.54, subdivs=0, loc=(0, 0, 1.28), scale=(0.90, 0.90, 1.35), smooth=False, bevel=0.03)
        for k in range(4):
            a = k * math.pi * 0.5
            pts = [
                (math.cos(a) * 0.64, math.sin(a) * 0.64, 0.48),
                (math.cos(a + 0.9) * 0.74, math.sin(a + 0.9) * 0.74, 1.15),
                (math.cos(a + 1.8) * 0.40, math.sin(a + 1.8) * 0.40, 1.88),
            ]
            tube_curve(root, m["emit2"], pts, 0.055, 0.022, segs=6)
            sphere(root, m["crystal_hi"], 0.11, loc=pts[-1])


def build_monumental_citadel(root, m, fac):
    pref = fac["prefix"]
    # Universal broad armored octagonal foundation terrace
    cyl(root, m["dark"], 1.62, 1.50, 0.22, segs=8, loc=(0, 0, 0.11), rot=(0, 0, math.pi / 8.0), smooth=False, bevel=0.03)
    cyl(root, m["pad"], 1.44, 1.40, 0.05, segs=8, loc=(0, 0, 0.24), rot=(0, 0, math.pi / 8.0), smooth=False)
    torus(root, m["emit_soft"], 1.48, 0.026, maj_seg=32, min_seg=6, loc=(0, 0, 0.25))

    # Front ceremonial command ramp
    box(root, m["dark"], (0.78, 0.64, 0.22), loc=(0.0, -1.32, 0.10), rot=(math.radians(16), 0, 0), bevel=0.02)
    box(root, m["trim"], (0.62, 0.56, 0.05), loc=(0.0, -1.30, 0.20), rot=(math.radians(16), 0, 0), bevel=0.01)

    if pref == "solar":
        # HEROIC REMODEL OF CIDADELA NOOSFÉRICA LUMINA (`bas_solar`)
        cyl(root, m["hull"], 1.32, 1.14, 0.46, segs=8, loc=(0, 0, 0.49), rot=(0, 0, math.pi / 8.0), smooth=False, bevel=0.03)
        cyl(root, m["emit"], 1.16, 1.06, 0.16, segs=8, loc=(0, 0, 0.80), rot=(0, 0, math.pi / 8.0), smooth=False)
        cyl(root, m["hull"], 0.94, 0.78, 0.44, segs=8, loc=(0, 0, 1.08), rot=(0, 0, math.pi / 8.0), smooth=False, bevel=0.03)
        sphere(root, m["hull_alt" if "hull_alt" in m else "alt"], 0.68, segs=20, rings=12, loc=(0, 0, 1.30), scale=(1.0, 1.0, 0.68), hemi=True)
        # 4 Tall Solar Corner Buttress Obelisks with golden caps & glowing prism lenses
        for k in range(4):
            a = k * math.pi * 0.5 + math.pi * 0.25
            px, py = math.cos(a) * 1.18, math.sin(a) * 1.18
            cyl(root, m["hull"], 0.22, 0.14, 1.12, segs=6, loc=(px, py, 0.78), smooth=False, bevel=0.02)
            cyl(root, m["trim"], 0.15, 0.02, 0.34, segs=6, loc=(px, py, 1.50), smooth=False)
            sphere(root, m["emit"], 0.10, loc=(px, py, 1.66))
        # Twin angled dark-sapphire solar collector wings (faithful homage to iconic silhouette!)
        for sx in (-1.0, 1.0):
            box(root, m["dark"], (0.46, 0.38, 0.09), loc=(sx * 0.92, -0.78, 0.58), rot=(math.radians(38), sx * -0.18, sx * 0.25), bevel=0.015)
            box(root, m["emit2"], (0.38, 0.05, 0.03), loc=(sx * 0.92, -0.78, 0.64), rot=(math.radians(38), sx * -0.18, sx * 0.25), bevel=0.005)
        # Crown Helioprism spire + golden halo ring
        cyl(root, m["trim"], 0.28, 0.20, 0.22, segs=8, loc=(0, 0, 1.72), smooth=False)
        cyl(root, m["emit"], 0.14, 0.02, 0.52, segs=6, loc=(0, 0, 2.04), smooth=False)
        torus(root, m["trim"], 0.66, 0.036, maj_seg=28, min_seg=8, loc=(0, 0, 1.88))

    elif pref == "axiom":
        # Omni-Core Tiered Chrome Pyramid + 3 Cryo Reactor Spheres + 4D Tesseract Crown
        cyl(root, m["hull"], 1.34, 0.96, 0.56, segs=4, loc=(0, 0, 0.52), rot=(0, 0, math.pi / 4.0), smooth=False, bevel=0.03)
        cyl(root, m["dark"], 0.96, 0.58, 0.54, segs=4, loc=(0, 0, 1.06), rot=(0, 0, math.pi / 4.0), smooth=False, bevel=0.03)
        for k in range(3):
            a = k * (2.0 * math.pi / 3.0) + math.pi / 6.0
            px, py = math.cos(a) * 0.92, math.sin(a) * 0.92
            cyl(root, m["trim"], 0.24, 0.20, 0.22, segs=8, loc=(px, py, 0.56), smooth=False)
            sphere(root, m["emit"], 0.24, loc=(px, py, 0.86))
        ico(root, m["emit"], 0.34, subdivs=0, loc=(0, 0, 1.72), smooth=False, bevel=0.02)
        torus(root, m["trim"], 0.58, 0.035, maj_seg=4, min_seg=6, loc=(0, 0, 1.72), rot=(0, 0, math.pi / 4.0))

    elif pref == "cyborg":
        # Armored Cromo-Valquíria Citadel Foundry: Crimson Forge Core & Twin Smokestacks
        cyl(root, m["hull"], 1.36, 1.18, 0.54, segs=8, loc=(0, 0, 0.50), rot=(0, 0, math.pi / 8.0), smooth=False, bevel=0.03)
        box(root, m["dark"], (1.42, 1.08, 0.58), loc=(0, 0.08, 0.96), taper=0.82, bevel=0.03)
        box(root, m["emit"], (0.68, 0.44, 0.32), loc=(0, -0.44, 0.72), bevel=0.02)
        for sx in (-0.86, 0.86):
            cyl(root, m["hull"], 0.28, 0.22, 1.24, segs=8, loc=(sx, 0.28, 0.98), smooth=False, bevel=0.02)
            cyl(root, m["trim"], 0.30, 0.24, 0.16, segs=8, loc=(sx, 0.28, 1.56), smooth=False)
            sphere(root, m["emit2"], 0.15, loc=(sx, 0.28, 1.66))
        cyl(root, m["trim"], 0.42, 0.26, 0.42, segs=6, loc=(0, 0.04, 1.44), smooth=False)
        sphere(root, m["emit"], 0.22, loc=(0, 0.04, 1.70))

    elif pref == "alien":
        # Pináculo Dimensional Zênite-Veyr: Indigo Obsidian Blades & Floating Quasar Core
        cyl(root, m["dark"], 1.32, 0.88, 0.48, segs=6, loc=(0, 0, 0.46), smooth=False, bevel=0.03)
        for k in range(6):
            a = k * (math.pi / 3.0)
            px, py = math.cos(a) * 1.08, math.sin(a) * 1.08
            pts = [
                (px, py, 0.28),
                (px * 0.78, py * 0.78, 1.08),
                (px * 0.34, py * 0.34, 1.88),
            ]
            tube_curve(root, m["hull"], pts, 0.18, 0.045, segs=6)
        sphere(root, m["emit"], 0.34, loc=(0, 0, 1.36))
        torus(root, m["emit2"], 0.82, 0.032, maj_seg=30, min_seg=8, loc=(0, 0, 1.24), rot=(0.45, -0.25, 0))
        torus(root, m["trim"], 0.62, 0.028, maj_seg=24, min_seg=6, loc=(0, 0, 1.56), rot=(-0.38, 0.32, 0))

    elif pref == "gaia":
        # Living Bio-Cathedral Nest: Emerald Chitin Shell + Ivory Bone Arches + Bio Heart
        sphere(root, m["hull"], 1.18, segs=16, rings=10, loc=(0, 0, 0.24), scale=(1.0, 1.0, 0.82), hemi=True)
        for k in range(6):
            a = k * (math.pi / 3.0)
            pts = [
                (math.cos(a) * 1.34, math.sin(a) * 1.34, 0.22),
                (math.cos(a) * 1.02, math.sin(a) * 1.02, 1.06),
                (math.cos(a) * 0.26, math.sin(a) * 0.26, 1.66),
            ]
            tube_curve(root, m["trim"], pts, 0.16, 0.055, segs=7)
        sphere(root, m["emit2"], 0.34, loc=(0, 0, 1.22))
        sphere(root, m["emit"], 0.24, loc=(0, -0.78, 0.66), scale=(1.15, 0.8, 0.85))
        for k in range(6):
            a = k * (math.pi / 3.0) + 0.3
            sphere(root, m["emit"], 0.11, loc=(math.cos(a) * 1.10, math.sin(a) * 1.10, 0.56))

    else:  # virus
        # Capsid Incubator Sanctuary: Faceted Icosahedral Viral Chamber & Injector Tendrils
        cyl(root, m["dark"], 1.36, 1.14, 0.36, segs=6, loc=(0, 0, 0.40), smooth=False, bevel=0.02)
        ico(root, m["hull"], 0.86, subdivs=1, loc=(0, 0, 1.04), scale=(1.0, 1.0, 1.05), smooth=False, bevel=0.02)
        for k in range(6):
            a = k * (math.pi / 3.0)
            pts = [
                (math.cos(a) * 1.44, math.sin(a) * 1.44, 0.18),
                (math.cos(a) * 1.12, math.sin(a) * 1.12, 0.84),
                (math.cos(a + 0.25) * 0.62, math.sin(a + 0.25) * 0.62, 1.48),
            ]
            tube_curve(root, m["trim"], pts, 0.14, 0.045, segs=6)
            sphere(root, m["emit" if k % 2 == 0 else "emit2"], 0.14, loc=pts[-1])
        sphere(root, m["emit2"], 0.28, loc=(0, 0, 1.72))


def build_tall_defense_tower_base(root, m, fac):
    """Elevated armored pedestal clearly taller than a Sovereign Hero (~1.45x)."""
    pref = fac["prefix"]
    cyl(root, m["dark"], 1.12, 0.98, 0.22, segs=8, loc=(0, 0, 0.11), rot=(0, 0, math.pi / 8.0), smooth=False, bevel=0.025)
    cyl(root, m["pad"], 0.90, 0.86, 0.06, segs=8, loc=(0, 0, 0.24), rot=(0, 0, math.pi / 8.0), smooth=False)
    torus(root, m["emit_soft"], 0.94, 0.024, maj_seg=24, min_seg=6, loc=(0, 0, 0.26))

    # Tall tapered monument column rising up to gimbal bearing Z=2.05
    cyl(root, m["hull"], 0.72, 0.44, 1.46, segs=8 if pref != "alien" else 6, loc=(0, 0, 0.98), smooth=False, bevel=0.025)
    # 4 vertical buttress fins / energy ribs clamping column
    for k in range(4):
        a = k * math.pi * 0.5 + math.pi * 0.25
        px, py = math.cos(a) * 0.64, math.sin(a) * 0.64
        box(root, m["trim"], (0.16, 0.34, 1.18), loc=(px, py, 0.82), rot=(0, 0, a), taper=0.65, bevel=0.02)
        box(root, m["emit"], (0.06, 0.10, 0.96), loc=(px * 0.96, py * 0.96, 0.84), rot=(0, 0, a), bevel=0.005)
    # Upper fortified turret bearing collar
    cyl(root, m["dark"], 0.56, 0.58, 0.24, segs=12, loc=(0, 0, 1.80), smooth=False, bevel=0.02)
    torus(root, m["emit2"], 0.58, 0.028, maj_seg=24, min_seg=8, loc=(0, 0, 1.92))

    if pref == "solar":
        torus(root, m["trim"], 0.74, 0.036, maj_seg=28, min_seg=8, loc=(0, 0, 1.48))
    elif pref == "axiom":
        torus(root, m["emit"], 0.72, 0.032, maj_seg=4, min_seg=6, loc=(0, 0, 1.38), rot=(0, 0, math.pi / 4.0))
    elif pref == "cyborg":
        cyl(root, m["emit2"], 0.48, 0.48, 0.14, segs=12, loc=(0, 0, 1.18), smooth=False)
    elif pref == "alien":
        torus(root, m["emit"], 0.76, 0.030, maj_seg=24, min_seg=8, loc=(0, 0, 1.34), rot=(0.25, 0, 0))
    elif pref == "gaia":
        for k in range(4):
            a = k * math.pi * 0.5
            pts = [(math.cos(a) * 0.82, math.sin(a) * 0.82, 0.28), (math.cos(a) * 0.62, math.sin(a) * 0.62, 1.42)]
            tube_curve(root, m["trim"], pts, 0.11, 0.055, segs=6)
    else:
        for k in range(4):
            a = k * math.pi * 0.5
            pts = [(math.cos(a) * 0.82, math.sin(a) * 0.82, 0.24), (math.cos(a + 0.5) * 0.56, math.sin(a + 0.5) * 0.56, 1.62)]
            tube_curve(root, m["emit2"], pts, 0.075, 0.035, segs=6)


def build_tall_defense_tower_turret(root, m, fac):
    """Articulated rotating turret head oriented toward +X (yaw = 0 rad) centered at origin."""
    pref = fac["prefix"]
    # Armored rotary housing centered around (0, 0, 0)
    cyl(root, m["hull"], 0.52, 0.46, 0.36, segs=8, loc=(0, 0, 0.0), smooth=False, bevel=0.025)
    box(root, m["dark"], (0.64, 0.62, 0.30), loc=(-0.08, 0, 0.06), bevel=0.025)
    sphere(root, m["emit"], 0.18, loc=(-0.04, 0, 0.24))

    if pref == "solar":
        # Twin golden refractor prism rails + central luminous solar lance lens pointing +X
        for sy in (-0.20, 0.20):
            box(root, m["trim"], (0.96, 0.12, 0.14), loc=(0.48, sy, 0.06), bevel=0.015)
        cyl(root, m["emit"], 0.10, 0.07, 1.05, segs=8, loc=(0.56, 0, 0.06), rot=(0, math.pi * 0.5, 0), smooth=False)
        sphere(root, m["white_glow"], 0.11, loc=(1.10, 0, 0.06))
    elif pref == "axiom":
        # Dual railgun accelerator rails + glowing quantum capacitor spine pointing +X
        for sy in (-0.18, 0.18):
            box(root, m["hull"], (1.06, 0.12, 0.14), loc=(0.52, sy, 0.06), bevel=0.015)
            box(root, m["emit"], (0.86, 0.04, 0.06), loc=(0.56, sy, 0.13), bevel=0.005)
        box(root, m["emit2"], (0.60, 0.16, 0.12), loc=(0.42, 0, 0.06), bevel=0.01)
    elif pref == "cyborg":
        # Twin heavy Vulcao-Cromo rotary cannon barrels + side SAM missile pod
        for sy in (-0.16, 0.16):
            cyl(root, m["hull"], 0.09, 0.08, 1.08, segs=8, loc=(0.58, sy, 0.05), rot=(0, math.pi * 0.5, 0), smooth=False)
            cyl(root, m["emit"], 0.11, 0.11, 0.14, segs=8, loc=(1.08, sy, 0.05), rot=(0, math.pi * 0.5, 0), smooth=False)
        box(root, m["trim"], (0.38, 0.22, 0.22), loc=(0.05, 0.42, 0.12), bevel=0.015)
        sphere(root, m["emit2"], 0.08, loc=(0.24, 0.42, 0.12))
    elif pref == "alien":
        # Forked crescent quasar emitter mandibles framing levitating plasma eye
        for sy in (-0.24, 0.24):
            pts = [(0.10, sy, 0.04), (0.58, sy * 0.92, 0.10), (1.04, sy * 0.48, 0.08)]
            tube_curve(root, m["trim"], pts, 0.10, 0.04, segs=6)
        sphere(root, m["emit"], 0.16, loc=(0.66, 0, 0.08))
        torus(root, m["emit2"], 0.24, 0.025, maj_seg=20, min_seg=6, loc=(0.88, 0, 0.08), rot=(0, math.pi * 0.5, 0))
    elif pref == "gaia":
        # Living horned chitin bio-cannon maw ejecting emerald acid bolts
        for sy in (-0.20, 0.20):
            pts = [(0.05, sy, 0.04), (0.55, sy * 0.85, 0.14), (1.00, sy * 0.35, 0.06)]
            tube_curve(root, m["trim"], pts, 0.11, 0.04, segs=6)
        sphere(root, m["emit"], 0.20, loc=(0.56, 0, 0.08), scale=(1.4, 0.9, 0.9))
        sphere(root, m["emit2"], 0.11, loc=(0.94, 0, 0.08))
    else:  # virus
        # Double-helix phage injector proboscis aimed +X
        cyl(root, m["trim"], 0.14, 0.06, 1.05, segs=6, loc=(0.56, 0, 0.06), rot=(0, math.pi * 0.5, 0), smooth=False)
        for p in (0, 1):
            ph = p * math.pi
            pts = [
                (0.15 + t * 0.85, math.cos(t * 7.0 + ph) * 0.18, 0.06 + math.sin(t * 7.0 + ph) * 0.18)
                for t in (0.0, 0.25, 0.5, 0.75, 1.0)
            ]
            tube_curve(root, m["emit" if p == 0 else "emit2"], pts, 0.048, 0.032, segs=5)
        sphere(root, m["emit2"], 0.13, loc=(1.06, 0, 0.06))


def pack_sheet_numpy(frame_paths, out_path, cols, rows, fw, fh):
    sheet_w = cols * fw
    sheet_h = rows * fh
    canvas = np.zeros((sheet_h, sheet_w, 4), dtype=np.float32)

    for (r, c), fp in frame_paths.items():
        im = bpy.data.images.load(fp)
        arr = np.array(im.pixels[:], dtype=np.float32).reshape((fh, fw, 4))
        bpy.data.images.remove(im)
        # Flip vertically from Blender bottom-up to PNG top-down
        arr = arr[::-1, :, :]
        # Strip near-zero alpha fringe halos cleanly
        mask = arr[:, :, 3] < 0.005
        arr[mask] = 0.0
        y0 = r * fh
        x0 = c * fw
        canvas[y0:y0 + fh, x0:x0 + fw, :] = arr

    out_arr = canvas[::-1, :, :].reshape(-1).tolist()
    out_img = bpy.data.images.new("PackedV640", width=sheet_w, height=sheet_h, alpha=True, float_buffer=False)
    out_img.pixels.foreach_set(out_arr)
    out_img.filepath_raw = out_path
    out_img.file_format = "PNG"
    out_img.save()
    bpy.data.images.remove(out_img)


def render_to(fp):
    bpy.context.scene.render.filepath = fp
    bpy.ops.render.render(write_still=True)


def main():
    t0 = time.time()
    os.makedirs(OUT_DIR, exist_ok=True)
    tmp_dir = tempfile.mkdtemp(prefix="exo_v640_world_")
    manifest_entries = {}

    try:
        # ------------------------------------------------------------------
        # SHEET 1: 2 BUILDABLE TACTICAL MOUNTAINS (768x576 each -> 1536x576)
        # ------------------------------------------------------------------
        mtn_frames = {}
        for col, (m_id, var) in enumerate((("mountain_west_bastion", "west"), ("mountain_east_monolith", "east"))):
            clear_scene()
            root = setup_scene(
                768,
                576,
                rim_hex="#38BDF8" if var == "west" else "#F59E0B",
                ortho_scale=26.4,
                target=(0.0, 0.0, 0.0),
                elev_deg=45.0,
                azim_deg=0.0,
                exposure=0.12,
            )
            build_tactical_mountain(root, var)
            fp = os.path.join(tmp_dir, f"{m_id}.png")
            render_to(fp)
            mtn_frames[(0, col)] = fp
            manifest_entries[m_id] = {
                "sheet": "mountains",
                "row": 0,
                "col": col,
                "frameW": 768,
                "frameH": 576,
                "orthoSpanCells": 26.4,
                "anchorX": 0.50,
                "anchorY": 0.50,
            }
            print(f"[v640] Baked mountain {m_id} -> col={col}")

        clear_scene()
        pack_sheet_numpy(mtn_frames, OUT_MOUNTAINS, cols=2, rows=1, fw=768, fh=576)

        # ------------------------------------------------------------------
        # SHEET 2: FISSURES (4), STEALTH BRUSH (2), [Q] CRATERS (6) -> 1536x512
        # ------------------------------------------------------------------
        nat_frames = {}
        for col in range(4):
            fid = f"fissure_{col}"
            clear_scene()
            root = setup_scene(
                256,
                256,
                rim_hex="#38BDF8",
                ortho_scale=3.20,
                target=(0.0, 0.0, 0.0),
                elev_deg=52.0,
                azim_deg=0.0,
                exposure=0.14,
            )
            build_geological_fissure(root, col)
            fp = os.path.join(tmp_dir, f"{fid}.png")
            render_to(fp)
            nat_frames[(0, col)] = fp
            manifest_entries[fid] = {
                "sheet": "nature",
                "row": 0,
                "col": col,
                "frameW": 256,
                "frameH": 256,
                "anchorX": 0.50,
                "anchorY": 0.50,
            }
            print(f"[v640] Baked {fid}")

        for col, (bid, fn) in enumerate(
            (("brush_base", build_stealth_brush_base), ("brush_canopy", build_stealth_brush_canopy)),
            start=4,
        ):
            clear_scene()
            root = setup_scene(
                256,
                256,
                rim_hex="#86EFAC",
                ortho_scale=2.95,
                target=(0.0, 0.0, 0.25 if bid == "brush_canopy" else 0.05),
                elev_deg=44.0,
                azim_deg=0.0,
                exposure=0.16,
            )
            fn(root)
            fp = os.path.join(tmp_dir, f"{bid}.png")
            render_to(fp)
            nat_frames[(0, col)] = fp
            manifest_entries[bid] = {
                "sheet": "nature",
                "row": 0,
                "col": col,
                "frameW": 256,
                "frameH": 256,
                "anchorX": 0.50,
                "anchorY": 0.56 if bid == "brush_canopy" else 0.50,
            }
            print(f"[v640] Baked {bid}")

        for col, fac in enumerate(FACTIONS):
            cid = f"crater_q_{fac['prefix']}"
            clear_scene()
            root = setup_scene(
                256,
                256,
                rim_hex=fac["rim"],
                ortho_scale=3.20,
                target=(0.0, 0.0, 0.0),
                elev_deg=50.0,
                azim_deg=0.0,
                exposure=0.16,
            )
            build_ability_crater_q(root, fac)
            fp = os.path.join(tmp_dir, f"{cid}.png")
            render_to(fp)
            nat_frames[(1, col)] = fp
            manifest_entries[cid] = {
                "sheet": "nature",
                "row": 1,
                "col": col,
                "frameW": 256,
                "frameH": 256,
                "anchorX": 0.50,
                "anchorY": 0.50,
            }
            print(f"[v640] Baked {cid}")

        clear_scene()
        pack_sheet_numpy(nat_frames, OUT_NATURE, cols=6, rows=2, fw=256, fh=256)

        # ------------------------------------------------------------------
        # SHEET 3: 6 CRYSTALS + 6 CITADELS + 6 TALL TOWERS (BASE+TURRET) -> 1024x1536
        # ------------------------------------------------------------------
        str_frames = {}
        for row, fac in enumerate(FACTIONS):
            pref = fac["prefix"]
            specs = [
                (0, fac["crystal_id"], build_defensive_crystal, 3.35, (0.0, 0.0, 0.85), 35.264, 36.0, 0.69),
                (1, f"bas_{pref}", build_monumental_citadel, 3.85, (0.0, 0.0, 0.85), 35.264, 36.0, 0.69),
                (2, f"wep_{pref}_base", build_tall_defense_tower_base, 3.55, (0.0, 0.0, 1.05), 35.264, 36.0, 0.72),
                (3, f"wep_{pref}_turret", build_tall_defense_tower_turret, 2.75, (0.0, 0.0, 0.05), 58.0, 0.0, 0.50),
            ]
            for col, sid, builder_fn, o_scale, tgt, el, az, anc_y in specs:
                clear_scene()
                root = setup_scene(
                    256,
                    256,
                    rim_hex=fac["rim"],
                    ortho_scale=o_scale,
                    target=tgt,
                    elev_deg=el,
                    azim_deg=az,
                    exposure=0.14,
                )
                mats = make_palette_mats(fac)
                builder_fn(root, mats, fac)
                fp = os.path.join(tmp_dir, f"{sid}.png")
                render_to(fp)
                str_frames[(row, col)] = fp
                manifest_entries[sid] = {
                    "sheet": "structures",
                    "row": row,
                    "col": col,
                    "frameW": 256,
                    "frameH": 256,
                    "anchorX": 0.50,
                    "anchorY": anc_y,
                }
                print(f"[v640] Baked {sid} -> r={row} c={col}")

        clear_scene()
        pack_sheet_numpy(str_frames, OUT_STRUCTURES, cols=4, rows=6, fw=256, fh=256)

        manifest = {
            "version": "6.4.0",
            "sheets": {
                "mountains": {
                    "assetPath": "assets/atlases/v640/world_mountains_v640_sheet.png",
                    "cols": 2,
                    "rows": 1,
                    "frameW": 768,
                    "frameH": 576,
                },
                "nature": {
                    "assetPath": "assets/atlases/v640/world_nature_craters_v640_sheet.png",
                    "cols": 6,
                    "rows": 2,
                    "frameW": 256,
                    "frameH": 256,
                },
                "structures": {
                    "assetPath": "assets/atlases/v640/structures_v640_sheet.png",
                    "cols": 4,
                    "rows": 6,
                    "frameW": 256,
                    "frameH": 256,
                },
            },
            "count": len(manifest_entries),
            "entries": manifest_entries,
        }
        with open(OUT_MANIFEST, "w", encoding="utf-8") as fh:
            json.dump(manifest, fh, indent=2)

        print(f"[v640] ALL BLENDER 3D ASSETS BAKED in {time.time() - t0:.1f}s -> {len(manifest_entries)} entries")
    finally:
        shutil.rmtree(tmp_dir, ignore_errors=True)


if __name__ == "__main__":
    main()
