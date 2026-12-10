"""
TERRAVEIN: SOVEREIGNS OF 3021 (v6.1.0+39)
Headless Blender 3.6.23 (bpy EEVEE PBR) 3D Architectural Sculptor & Sprite-Sheet Baker
for ALL 18 Faction Producer Structures (6 Sovereigns x [Quartel bar_*, Fabrica fac_*, Hangar hng_*]).

Layout:
  - 6 rows (solarHuman, axiomMachine, chromeCyborg, astralAlien, gaiaMonster, phageVirus)
  - 6 cols per row:
      0: bar_* idle     | 1: bar_* active (producing)
      2: fac_* idle     | 3: fac_* active (producing)
      4: hng_* idle     | 5: hng_* active (producing)
  - Frame size: 208x208 px RGBA -> 1248x1248 px optimized PNG sheet
  - Outputs:
      assets/atlases/v610/producers_v610_sheet.png
      assets/atlases/v610_producers_manifest.json
"""

import json
import math
import os
import shutil
import sys
import tempfile
import time

import bpy
import bmesh
from mathutils import Euler, Matrix, Vector

FRAME_SIZE = 208
SAMPLES = 28
REPO_ROOT = os.path.abspath(os.path.join(os.path.dirname(__file__), ".."))
OUT_DIR = os.path.join(REPO_ROOT, "assets", "atlases", "v610")
OUT_SHEET = os.path.join(OUT_DIR, "producers_v610_sheet.png")
OUT_MANIFEST = os.path.join(REPO_ROOT, "assets", "atlases", "v610_producers_manifest.json")

FACTIONS = [
    {
        "id": "solarHuman",
        "prefix": "solar",
        "hull": "#EEF2F7",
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
        "hull": "#475569",
        "hull_alt": "#CBD5E1",
        "dark": "#141D2B",
        "trim": "#94A3B8",
        "emit": "#00F0FF",
        "emit2": "#38BDF8",
        "rim": "#00E5FF",
    },
    {
        "id": "chromeCyborg",
        "prefix": "cyborg",
        "hull": "#4F5B6B",
        "hull_alt": "#8896A8",
        "dark": "#1E2530",
        "trim": "#DC2626",
        "emit": "#FF1744",
        "emit2": "#FB923C",
        "rim": "#FF6B6B",
    },
    {
        "id": "astralAlien",
        "prefix": "alien",
        "hull": "#312E81",
        "hull_alt": "#6D28D9",
        "dark": "#151232",
        "trim": "#C4B5FD",
        "emit": "#E879F9",
        "emit2": "#22D3EE",
        "rim": "#C084FC",
    },
    {
        "id": "gaiaMonster",
        "prefix": "gaia",
        "hull": "#1F4B32",
        "hull_alt": "#2F7D4E",
        "dark": "#261E16",
        "trim": "#E6DBC3",
        "emit": "#22C55E",
        "emit2": "#F59E0B",
        "rim": "#4ADE80",
    },
    {
        "id": "phageVirus",
        "prefix": "virus",
        "hull": "#3B1554",
        "hull_alt": "#6B21A8",
        "dark": "#1A0B26",
        "trim": "#9333EA",
        "emit": "#F032E6",
        "emit2": "#00F5D4",
        "rim": "#E879F9",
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


def make_mat(name, base_hex, metallic=0.45, roughness=0.28, emit_hex=None, emit_str=0.0):
    mat = bpy.data.materials.new(name=name)
    mat.use_nodes = True
    bsdf = mat.node_tree.nodes.get("Principled BSDF")
    bsdf.inputs["Base Color"].default_value = hex_rgba(base_hex, 1.0)
    bsdf.inputs["Metallic"].default_value = metallic
    bsdf.inputs["Roughness"].default_value = roughness
    if emit_hex and emit_str > 0.0:
        bsdf.inputs["Emission"].default_value = hex_rgba(emit_hex, 1.0)
        bsdf.inputs["Emission Strength"].default_value = emit_str
    return mat


def make_palette_mats(f, active):
    boost = 1.85 if active else 1.0
    is_organic = f["prefix"] in ("gaia", "virus")
    hull_metal = 0.14 if is_organic else (0.32 if f["prefix"] == "solar" else 0.70)
    hull_rough = 0.42 if is_organic else (0.24 if f["prefix"] == "solar" else 0.28)
    trim_metal = 0.08 if f["prefix"] == "gaia" else (0.25 if f["prefix"] == "virus" else 0.85)
    trim_rough = 0.46 if f["prefix"] == "gaia" else 0.20
    return {
        "hull": make_mat("hull", f["hull"], hull_metal, hull_rough),
        "alt": make_mat("alt", f["hull_alt"], hull_metal * 0.9, hull_rough + 0.04),
        "dark": make_mat("dark", f["dark"], 0.40 if not is_organic else 0.12, 0.46),
        "pad": make_mat("pad", "#111A27" if not is_organic else "#1E1915", 0.35 if not is_organic else 0.08, 0.52),
        "trim": make_mat("trim", f["trim"], trim_metal, trim_rough),
        "emit": make_mat("emit", f["emit"], 0.05, 0.14, f["emit"], 1.9 * boost),
        "emit_soft": make_mat("emit_soft", f["emit"], 0.10, 0.22, f["emit"], 0.95 * boost),
        "emit2": make_mat("emit2", f["emit2"], 0.05, 0.14, f["emit2"], 1.85 * boost),
        "bay": make_mat(
            "bay",
            f["emit"] if active else "#080D16",
            0.2,
            0.3,
            f["emit"] if active else f["emit2"],
            1.45 if active else 0.28,
        ),
        "hazard": make_mat("hazard", "#F59E0B", 0.2, 0.38, "#F59E0B", 0.18),
        "white_glow": make_mat("white_glow", "#F8FAFC", 0.0, 0.1, f["emit"], 2.3 * boost),
    }


def setup_scene(rim_hex, ortho_scale=3.45, target_z=0.58, elev_deg=35.264, azim_deg=38.0):
    scene = bpy.context.scene
    scene.render.engine = "BLENDER_EEVEE"
    scene.eevee.taa_render_samples = SAMPLES
    scene.eevee.use_gtao = True
    scene.eevee.gtao_distance = 0.65
    scene.eevee.gtao_factor = 1.45
    scene.eevee.use_bloom = True
    scene.eevee.bloom_threshold = 1.35
    scene.eevee.bloom_intensity = 0.07
    scene.eevee.bloom_radius = 3.6
    scene.eevee.shadow_cube_size = "512"
    scene.eevee.shadow_cascade_size = "1024"
    scene.render.resolution_x = FRAME_SIZE
    scene.render.resolution_y = FRAME_SIZE
    scene.render.resolution_percentage = 100
    scene.render.film_transparent = True
    scene.render.image_settings.file_format = "PNG"
    scene.render.image_settings.color_mode = "RGBA"
    scene.render.image_settings.compression = 15
    scene.view_settings.view_transform = "Standard"
    scene.view_settings.look = "Medium High Contrast"
    scene.view_settings.exposure = 0.16

    world = bpy.data.worlds.new("ArchStudio")
    scene.world = world
    world.use_nodes = True
    bg = world.node_tree.nodes.get("Background")
    bg.inputs["Color"].default_value = hex_rgba("#2B405C", 1.0)
    bg.inputs["Strength"].default_value = 1.18

    cam_data = bpy.data.cameras.new("IsoCam")
    cam_data.type = "ORTHO"
    cam_data.ortho_scale = ortho_scale
    cam_data.clip_start = 0.1
    cam_data.clip_end = 100.0
    cam_obj = bpy.data.objects.new("IsoCam", cam_data)
    scene.collection.objects.link(cam_obj)

    dist = 14.0
    elev = math.radians(elev_deg)
    azim = math.radians(azim_deg)
    target = Vector((0.0, 0.0, target_z))
    cam_pos = Vector((
        dist * math.cos(elev) * math.sin(azim),
        -dist * math.cos(elev) * math.cos(azim),
        target.z + dist * math.sin(elev),
    ))
    cam_obj.location = cam_pos
    cam_obj.rotation_euler = (target - cam_pos).to_track_quat("-Z", "Y").to_euler()
    scene.camera = cam_obj

    def add_sun(name, rot_deg, energy, col):
        ld = bpy.data.lights.new(name, type="SUN")
        ld.energy = energy
        ld.color = hex_rgba(col)[:3]
        ld.angle = math.radians(6.0)
        lo = bpy.data.objects.new(name, ld)
        scene.collection.objects.link(lo)
        lo.rotation_euler = Euler([math.radians(a) for a in rot_deg], "XYZ")

    add_sun("KeyNW", (38, -24, -18), 3.9, "#FFF7E8")
    add_sun("FillSE", (58, 22, 142), 1.85, "#B6DCFF")
    add_sun("RimBack", (26, 12, 205), 2.55, rim_hex)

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


def box(root, mat, size, loc=(0, 0, 0), rot=(0, 0, 0), taper=1.0, bevel=0.024):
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


def base_plinth(root, m, segs=8, r=1.42, h=0.18, rot_z=math.pi / 8.0, emit_ring=True):
    cyl(root, m["dark"], r, r * 0.95, h, segs=segs, loc=(0, 0, h * 0.5), rot=(0, 0, rot_z), smooth=False, bevel=0.025)
    cyl(root, m["pad"], r * 0.89, r * 0.87, 0.04, segs=segs, loc=(0, 0, h + 0.02), rot=(0, 0, rot_z), smooth=False)
    if emit_ring:
        torus(root, m["emit_soft"], r * 0.91, 0.022, maj_seg=segs * 3, min_seg=6, loc=(0, 0, h + 0.03))


def ramp_front(root, m, width=0.66, length=0.58, height=0.20, loc=(0.0, -1.16, 0.09), yaw=0.0, stripes=3):
    grp = bpy.data.objects.new("ramp", None)
    bpy.context.collection.objects.link(grp)
    grp.parent = root
    grp.location = loc
    grp.rotation_euler = (0, 0, yaw)
    box(grp, m["dark"], (width + 0.12, length, height), loc=(0, 0, 0), rot=(math.radians(17), 0, 0), bevel=0.018)
    box(grp, m["alt"], (width - 0.04, length * 0.92, 0.04), loc=(0, 0.02, height * 0.42), rot=(math.radians(17), 0, 0), bevel=0.008)
    for k in range(stripes):
        yy = -length * 0.28 + k * (length * 0.28)
        zz = height * 0.28 + k * 0.052
        box(grp, m["emit"] if stripes == 3 else m["hazard"], (width * 0.72, 0.045, 0.022), loc=(0, yy, zz), rot=(math.radians(17), 0, 0), bevel=0.004)
    for sx in (-1, 1):
        box(grp, m["trim"], (0.075, length * 0.96, height * 0.85), loc=(sx * (width * 0.52), 0.0, 0.06), rot=(math.radians(17), 0, 0), bevel=0.012)


# =============================================================================
# 1. SOLAR HUMAN — AURÉLIO VANCE (Platinum-White, Solar Gold & Cyan Noosphere)
# =============================================================================
def build_bar_solar(root, m, active):
    base_plinth(root, m, segs=8, r=1.42, h=0.20)
    # Tiered cathedral bastion matching bas_solar DNA
    cyl(root, m["hull"], 1.18, 1.02, 0.44, segs=8, loc=(0, 0, 0.42), rot=(0, 0, math.pi / 8), smooth=False, bevel=0.028)
    cyl(root, m["trim"], 1.06, 1.03, 0.07, segs=8, loc=(0, 0, 0.65), rot=(0, 0, math.pi / 8), smooth=False, bevel=0.01)
    cyl(root, m["hull"], 0.84, 0.70, 0.34, segs=8, loc=(0, 0.04, 0.84), rot=(0, 0, math.pi / 8), smooth=False, bevel=0.022)
    cyl(root, m["trim"], 0.73, 0.70, 0.06, segs=8, loc=(0, 0.04, 1.01), rot=(0, 0, math.pi / 8), smooth=False, bevel=0.01)
    # Central luminous noospheric dome + crossed golden meridian arches
    sphere(root, m["emit"], 0.54, segs=26, rings=16, loc=(0, 0.04, 1.02), scale=(1, 1, 0.84), hemi=True)
    torus(root, m["trim"], 0.56, 0.036, loc=(0, 0.04, 1.04), rot=(math.pi / 2, 0, math.radians(25 if active else 0)))
    torus(root, m["trim"], 0.56, 0.036, loc=(0, 0.04, 1.04), rot=(math.pi / 2, 0, math.radians(115 if active else 90)))
    cyl(root, m["white_glow" if active else "trim"], 0.08, 0.02, 0.44, segs=8, loc=(0, 0.04, 1.58))
    # 4 golden buttress piers with photonic banner crests
    for ang_deg in (42, 138, 222, 318):
        a = math.radians(ang_deg)
        px, py = math.cos(a) * 1.02, math.sin(a) * 1.02
        box(root, m["hull"], (0.28, 0.28, 0.78), loc=(px, py, 0.58), rot=(0, 0, a), taper=0.82, bevel=0.02)
        box(root, m["trim"], (0.31, 0.09, 0.82), loc=(px, py, 0.60), rot=(0, 0, a), bevel=0.01)
        box(root, m["emit"], (0.07, 0.16, 0.42), loc=(px * 1.06, py * 1.06, 1.08), rot=(0, 0, a), bevel=0.01)
    # Grand arched deployment portico (facing -Y/+X camera front)
    box(root, m["hull"], (0.86, 0.42, 0.68), loc=(0, -0.82, 0.54), taper=0.90, bevel=0.025)
    box(root, m["trim"], (0.90, 0.10, 0.72), loc=(0, -1.00, 0.56), bevel=0.014)
    box(root, m["bay"], (0.56, 0.16, 0.48), loc=(0, -0.99, 0.44), bevel=0.01)
    ramp_front(root, m, width=0.66, length=0.56, loc=(0, -1.24, 0.12))


def build_fac_solar(root, m, active):
    base_plinth(root, m, segs=8, r=1.48, h=0.18)
    # Main wide armored assembly hall
    box(root, m["hull"], (1.68, 1.34, 0.68), loc=(-0.08, 0.10, 0.54), taper=0.90, bevel=0.032)
    box(root, m["dark"], (1.42, 0.96, 0.14), loc=(-0.08, 0.10, 0.92), bevel=0.02)
    box(root, m["trim"], (1.72, 1.38, 0.07), loc=(-0.08, 0.10, 0.85), bevel=0.012)
    # Upper sunlit photovoltaic skylight hood
    box(root, m["hull_alt" if "hull_alt" in m else "alt"], (0.98, 0.78, 0.34), loc=(0.24, 0.18, 1.08), taper=0.80, bevel=0.024)
    for k in (-0.24, 0.0, 0.24):
        box(root, m["emit"], (0.14, 0.66, 0.05), loc=(0.24 + k, 0.18, 1.26), bevel=0.008)
    # Twin hyperbolic solar plasma condensers (homage to rea_solar) on West side
    for wy in (-0.22, 0.42):
        cyl(root, m["hull"], 0.32, 0.21, 0.96, segs=16, loc=(-0.82, wy, 0.68), smooth=True)
        torus(root, m["trim"], 0.29, 0.034, loc=(-0.82, wy, 0.36))
        torus(root, m["trim"], 0.22, 0.034, loc=(-0.82, wy, 1.15))
        cyl(root, m["emit"], 0.17, 0.17, 0.08, segs=16, loc=(-0.82, wy, 1.17))
    # Conduit bridge joining twin condensers
    box(root, m["trim"], (0.14, 0.68, 0.11), loc=(-0.82, 0.10, 0.92), bevel=0.015)
    box(root, m["emit"], (0.07, 0.62, 0.05), loc=(-0.82, 0.10, 0.98), bevel=0.006)
    # Massive front armored tank rollout bay + overhead golden gantry crane
    box(root, m["dark"], (0.98, 0.42, 0.62), loc=(0.22, -0.58, 0.50), bevel=0.02)
    box(root, m["bay"], (0.76, 0.16, 0.48), loc=(0.22, -0.74, 0.44), bevel=0.01)
    box(root, m["trim"], (1.06, 0.12, 0.10), loc=(0.22, -0.78, 0.78), bevel=0.015)
    # External traveling golden gantry crane extending over ramp
    for sx in (-0.46, 0.46):
        box(root, m["trim"], (0.10, 0.12, 0.74), loc=(0.22 + sx, -1.04, 0.55), bevel=0.014)
        box(root, m["trim"], (0.09, 0.62, 0.09), loc=(0.22 + sx, -0.80, 0.90), bevel=0.012)
    trolley_x = 0.34 if active else 0.12
    box(root, m["hull"], (1.08, 0.16, 0.12), loc=(0.22, -0.96, 0.94), bevel=0.015)
    cyl(root, m["emit"], 0.08, 0.03, 0.24, segs=10, loc=(trolley_x, -0.96, 0.78))
    ramp_front(root, m, width=0.82, length=0.66, loc=(0.22, -1.06, 0.10))


def build_hng_solar(root, m, active):
    base_plinth(root, m, segs=12, r=1.48, h=0.18, rot_z=0.0)
    # Sweeping circular aerospace landing platform
    cyl(root, m["hull"], 1.32, 1.24, 0.30, segs=16, loc=(0.08, -0.04, 0.34), smooth=True)
    cyl(root, m["dark"], 1.04, 1.04, 0.06, segs=24, loc=(0.14, -0.08, 0.50), smooth=True)
    # Illuminated astrolabe grav-lift disc
    cyl(root, m["emit" if active else "emit_soft"], 0.58, 0.58, 0.05, segs=28, loc=(0.14, -0.08, 0.53), smooth=True)
    torus(root, m["trim"], 0.86, 0.045, maj_seg=32, loc=(0.14, -0.08, 0.54))
    torus(root, m["trim"], 0.60, 0.032, maj_seg=32, loc=(0.14, -0.08, 0.55))
    # Tilted floating golden astrolabe gimbal rings
    tilt = math.radians(38 if active else 28)
    torus(root, m["trim"], 0.78, 0.040, maj_seg=36, loc=(0.14, -0.08, 1.02), rot=(tilt, math.radians(22), math.radians(40 if active else 12)))
    torus(root, m["emit"], 0.66, 0.025, maj_seg=36, loc=(0.14, -0.08, 1.02), rot=(-tilt, math.radians(34), math.radians(-20 if active else 5)))
    sphere(root, m["white_glow" if active else "emit"], 0.19 if active else 0.14, loc=(0.14, -0.08, 1.02))
    # Twin slender spire flight-control towers on NW edge
    for tx, ty, th in ((-0.78, 0.54, 1.62), (-0.28, 0.86, 1.24)):
        cyl(root, m["hull"], 0.25, 0.11, th, segs=10, loc=(tx, ty, 0.22 + th * 0.5), smooth=False, bevel=0.015)
        cyl(root, m["emit"], 0.22, 0.20, 0.14, segs=10, loc=(tx, ty, 0.14 + th * 0.78), smooth=False)
        cyl(root, m["trim"], 0.26, 0.18, 0.10, segs=10, loc=(tx, ty, 0.24 + th * 0.78), smooth=False)
        sphere(root, m["emit2"], 0.10, loc=(tx, ty, 0.25 + th))
    # 4 white-gold docking clamps framing the pad
    for ang_deg in (-65, -15, 35, 195):
        a = math.radians(ang_deg)
        px = 0.14 + math.cos(a) * 1.08
        py = -0.08 + math.sin(a) * 1.08
        box(root, m["hull"], (0.24, 0.18, 0.42), loc=(px, py, 0.62), rot=(0, math.radians(18), a), bevel=0.016)
        box(root, m["trim"], (0.30, 0.08, 0.10), loc=(px * 0.94, py * 0.94, 0.80), rot=(0, 0, a), bevel=0.01)


# =============================================================================
# 2. AXIOM-0 — DOMÍNIO SOBERANO (Dark Titanium, Brushed Chrome & Cyan Matrix)
# =============================================================================
def build_tesseract(root, m, center, size, rot_z=0.0):
    grp = bpy.data.objects.new("tess", None)
    bpy.context.collection.objects.link(grp)
    grp.parent = root
    grp.location = center
    grp.rotation_euler = (math.radians(24), math.radians(20), rot_z)
    h = size * 0.5
    corners = [(sx * h, sy * h, sz * h) for sx in (-1, 1) for sy in (-1, 1) for sz in (-1, 1)]
    for i in range(8):
        for j in range(i + 1, 8):
            diff = sum(1 for k in range(3) if corners[i][k] != corners[j][k])
            if diff == 1:
                tube_curve(grp, m["emit"], [corners[i], corners[j]], 0.024, 0.024, segs=6)
    sphere(grp, m["white_glow"], size * 0.26, loc=(0, 0, 0))


def build_bar_axiom(root, m, active):
    base_plinth(root, m, segs=8, r=1.44, h=0.20)
    # Stepped dark-titanium octagonal processor block
    cyl(root, m["hull"], 1.20, 1.04, 0.46, segs=8, loc=(0, 0, 0.43), rot=(0, 0, math.pi / 8), smooth=False, bevel=0.026)
    cyl(root, m["dark"], 0.94, 0.80, 0.34, segs=8, loc=(0, 0.04, 0.82), rot=(0, 0, math.pi / 8), smooth=False, bevel=0.02)
    # 8 sharp chrome radiator ribs around core
    for k in range(8):
        a = k * math.pi / 4.0
        box(root, m["alt"], (0.34, 0.09, 0.62), loc=(math.cos(a) * 0.92, math.sin(a) * 0.92, 0.60), rot=(0, math.radians(-14), a), bevel=0.012)
        box(root, m["emit"], (0.05, 0.05, 0.46), loc=(math.cos(a) * 1.06, math.sin(a) * 1.06, 0.56), rot=(0, math.radians(-14), a), bevel=0.004)
    # Dual articulated lithography fabrication arms pointing inward
    for sx in (-1, 1):
        tube_curve(root, m["alt"], [(sx * 0.66, 0.05, 0.96), (sx * 0.78, -0.10, 1.48), (sx * 0.32, -0.12, 1.56)], 0.08, 0.045, segs=8)
        sphere(root, m["emit"], 0.065, loc=(sx * 0.30, -0.12, 1.56))
    # Floating 4D Tesseract crown
    build_tesseract(root, m, (0.0, 0.04, 1.40), 0.48, rot_z=math.radians(36 if active else 12))
    # Front automaton exit gate
    box(root, m["alt"], (0.86, 0.38, 0.62), loc=(0, -0.84, 0.50), bevel=0.02)
    box(root, m["bay"], (0.60, 0.16, 0.46), loc=(0, -0.99, 0.42), bevel=0.008)
    ramp_front(root, m, width=0.68, length=0.58, loc=(0, -1.24, 0.12))


def build_fac_axiom(root, m, active):
    base_plinth(root, m, segs=8, r=1.48, h=0.18)
    box(root, m["dark"], (1.76, 1.38, 0.52), loc=(0, 0.08, 0.44), taper=0.92, bevel=0.028)
    box(root, m["hull"], (1.62, 0.62, 0.54), loc=(0, 0.48, 0.86), taper=0.86, bevel=0.024)
    # Iconic 3 Omni-Core cyan fusion reactor spheres on rear terrace
    for sx, sz in ((-0.54, 1.24), (0.0, 1.38), (0.54, 1.24)):
        cyl(root, m["alt"], 0.16, 0.12, 0.22, segs=10, loc=(sx, 0.48, sz - 0.18))
        sphere(root, m["emit"], 0.21 if sx == 0 else 0.17, loc=(sx, 0.48, sz))
        torus(root, m["alt"], 0.24 if sx == 0 else 0.20, 0.024, loc=(sx, 0.48, sz), rot=(math.radians(60), 0, math.radians(30 if active else 0)))
    # 3 arched magnetic Gauss assembly coils over the central rollout track
    for gy in (-0.64, -0.28, 0.08):
        torus(root, m["alt"], 0.58, 0.085, maj_seg=22, min_seg=8, loc=(0, gy, 0.46), rot=(math.pi / 2, 0, 0))
        torus(root, m["emit"], 0.51, 0.028, maj_seg=22, min_seg=6, loc=(0, gy, 0.46), rot=(math.pi / 2, 0, 0))
    box(root, m["bay"], (0.78, 0.18, 0.54), loc=(0, -0.58, 0.46), bevel=0.01)
    # Armored side capacitor pods
    for sx in (-0.82, 0.82):
        box(root, m["hull"], (0.34, 0.86, 0.48), loc=(sx, -0.26, 0.60), bevel=0.022)
        box(root, m["emit_soft"], (0.10, 0.72, 0.06), loc=(sx, -0.26, 0.86), bevel=0.006)
    ramp_front(root, m, width=0.82, length=0.66, loc=(0, -1.04, 0.10))


def build_hng_axiom(root, m, active):
    base_plinth(root, m, segs=8, r=1.48, h=0.20)
    # 4 heavy angled chrome corner buttress towers
    for ang_deg in (40, 140, 220, 320):
        a = math.radians(ang_deg)
        tube_curve(root, m["hull"], [(math.cos(a) * 1.18, math.sin(a) * 1.18, 0.22), (math.cos(a) * 0.92, math.sin(a) * 0.92, 1.05)], 0.18, 0.11, segs=6)
        sphere(root, m["emit"], 0.085, loc=(math.cos(a) * 0.90, math.sin(a) * 0.90, 1.09))
    # Dual horizontal suspended zero-G mag-lev docking rings
    torus(root, m["alt"], 0.98, 0.11, maj_seg=28, min_seg=10, loc=(0, 0, 0.72))
    torus(root, m["emit"], 0.86, 0.036, maj_seg=28, min_seg=8, loc=(0, 0, 0.72))
    torus(root, m["hull"], 0.82, 0.085, maj_seg=28, min_seg=10, loc=(0, 0, 1.08), rot=(math.radians(14 if active else 0), 0, 0))
    torus(root, m["emit"], 0.72, 0.032, maj_seg=28, min_seg=8, loc=(0, 0, 1.08), rot=(math.radians(14 if active else 0), 0, 0))
    # Lower glowing singularity containment well
    cyl(root, m["dark"], 0.76, 0.68, 0.22, segs=16, loc=(0, 0, 0.30))
    cyl(root, m["emit" if active else "emit_soft"], 0.56, 0.56, 0.06, segs=24, loc=(0, 0, 0.42))
    build_tesseract(root, m, (0, 0, 0.96), 0.36, rot_z=math.radians(48 if active else 8))
    # Telemetry dish spire on rear corner
    cyl(root, m["alt"], 0.14, 0.08, 0.96, segs=8, loc=(-0.78, 0.72, 1.12))
    cyl(root, m["alt"], 0.34, 0.06, 0.18, segs=14, loc=(-0.74, 0.68, 1.66), rot=(math.radians(52), 0, math.radians(-30)))
    sphere(root, m["emit"], 0.07, loc=(-0.66, 0.58, 1.72))
    # Forward catapult launch rails
    for sx in (-0.32, 0.32):
        box(root, m["alt"], (0.12, 0.78, 0.10), loc=(sx, -0.96, 0.52), bevel=0.012)
        box(root, m["emit"], (0.04, 0.74, 0.04), loc=(sx, -0.96, 0.58), bevel=0.004)


# =============================================================================
# 3. CHROME CYBORG — VALÉRIA KROSS (Gunmetal Steel, Crimson Glow & Amber Furnace)
# =============================================================================
def build_bar_cyborg(root, m, active):
    base_plinth(root, m, segs=8, r=1.44, h=0.22)
    # Heavy sloped riveted armored bunker
    box(root, m["hull"], (1.72, 1.38, 0.66), loc=(0, 0.06, 0.54), taper=0.82, bevel=0.032)
    box(root, m["dark"], (1.16, 0.92, 0.34), loc=(0, 0.10, 0.98), taper=0.84, bevel=0.025)
    box(root, m["trim"], (1.20, 0.96, 0.07), loc=(0, 0.10, 0.85), bevel=0.012)
    # Twin crimson roof armor chevrons + incandescent heat vents
    for sx in (-0.42, 0.42):
        cyl(root, m["dark"], 0.20, 0.16, 0.48, segs=12, loc=(sx, 0.44, 1.24))
        cyl(root, m["emit2"], 0.13, 0.13, 0.08, segs=12, loc=(sx, 0.44, 1.48))
        torus(root, m["trim"], 0.18, 0.03, loc=(sx, 0.44, 1.44))
    # Twin front corner twin-barrel rotary watch turrets
    for sx in (-0.68, 0.68):
        cyl(root, m["alt"], 0.20, 0.16, 0.24, segs=10, loc=(sx, -0.46, 0.92))
        box(root, m["trim"], (0.24, 0.26, 0.18), loc=(sx, -0.46, 1.08), bevel=0.015)
        for bx in (-0.055, 0.055):
            cyl(root, m["alt"], 0.026, 0.022, 0.34, segs=8, loc=(sx + bx, -0.68, 1.08), rot=(math.pi / 2, 0, 0))
    # Comms antenna mast
    cyl(root, m["alt"], 0.04, 0.015, 0.72, segs=6, loc=(-0.18, 0.26, 1.48))
    sphere(root, m["emit"], 0.06, loc=(-0.18, 0.26, 1.85))
    # Armored crimson blast shutter front gate
    box(root, m["dark"], (0.94, 0.38, 0.62), loc=(0, -0.72, 0.50), bevel=0.02)
    box(root, m["trim"], (0.98, 0.12, 0.12), loc=(0, -0.90, 0.76), bevel=0.014)
    box(root, m["bay"], (0.68, 0.16, 0.46), loc=(0, -0.89, 0.42), bevel=0.01)
    ramp_front(root, m, width=0.76, length=0.62, loc=(0, -1.16, 0.12), stripes=4)


def build_fac_cyborg(root, m, active):
    base_plinth(root, m, segs=8, r=1.48, h=0.20)
    # Heavy industrial factory chassis
    box(root, m["hull"], (1.80, 1.40, 0.72), loc=(0.0, 0.08, 0.56), taper=0.88, bevel=0.032)
    box(root, m["dark"], (1.54, 0.64, 0.36), loc=(0.0, 0.44, 1.02), bevel=0.022)
    # 4 iconic Valhala-Prime incandescent twin-row smokestacks
    for sx in (-0.60, -0.22, 0.22, 0.60):
        h = 0.82 if abs(sx) < 0.4 else 0.66
        cyl(root, m["dark"], 0.15, 0.12, h, segs=12, loc=(sx, 0.52, 1.08 + h * 0.5))
        torus(root, m["trim"], 0.14, 0.028, loc=(sx, 0.52, 1.02 + h))
        cyl(root, m["emit2"], 0.10, 0.10, 0.07, segs=12, loc=(sx, 0.52, 1.09 + h))
    # Glowing side rotary blast furnace drum on West flank
    cyl(root, m["dark"], 0.34, 0.34, 0.78, segs=16, loc=(-0.82, -0.10, 0.76), rot=(math.pi / 2, 0, 0))
    for fy in (-0.28, -0.08, 0.12):
        torus(root, m["emit2"], 0.345, 0.032, loc=(-0.82, fy, 0.76), rot=(math.pi / 2, 0, 0))
    # Armored fuel/hydraulic dome on East flank
    sphere(root, m["trim"], 0.28, loc=(0.76, -0.18, 0.90), hemi=True)
    torus(root, m["alt"], 0.29, 0.03, loc=(0.76, -0.18, 0.92))
    # Wide 8x8 vehicle rollout bay with hazard frame & steel crane
    box(root, m["dark"], (1.06, 0.40, 0.64), loc=(0.14, -0.64, 0.50), bevel=0.02)
    box(root, m["bay"], (0.84, 0.16, 0.48), loc=(0.14, -0.80, 0.44), bevel=0.008)
    box(root, m["hazard"], (1.10, 0.10, 0.10), loc=(0.14, -0.84, 0.78), bevel=0.012)
    box(root, m["alt"], (1.18, 0.14, 0.12), loc=(0.14, -0.98, 0.96), bevel=0.014)
    for sx in (-0.52, 0.52):
        box(root, m["alt"], (0.10, 0.10, 0.76), loc=(0.14 + sx, -0.98, 0.56), bevel=0.012)
    ramp_front(root, m, width=0.86, length=0.62, loc=(0.14, -1.12, 0.11), stripes=4)


def build_hng_cyborg(root, m, active):
    base_plinth(root, m, segs=8, r=1.48, h=0.20)
    # Thick armored pedestal bunker under elevated combat helipad
    cyl(root, m["dark"], 1.18, 1.28, 0.46, segs=8, loc=(0.06, -0.06, 0.43), rot=(0, 0, math.pi / 8), smooth=False, bevel=0.028)
    cyl(root, m["hull"], 1.32, 1.26, 0.14, segs=8, loc=(0.06, -0.06, 0.70), rot=(0, 0, math.pi / 8), smooth=False, bevel=0.02)
    cyl(root, m["pad"], 1.08, 1.08, 0.04, segs=8, loc=(0.06, -0.06, 0.78), rot=(0, 0, math.pi / 8), smooth=False)
    # Glowing amber octo-ring + bold 3D raised "H" landing beacon
    torus(root, m["emit2"], 0.82, 0.036, maj_seg=8, min_seg=6, loc=(0.06, -0.06, 0.81), rot=(0, 0, math.pi / 8))
    h_mat = m["emit2"] if active else m["hazard"]
    box(root, h_mat, (0.15, 0.78, 0.04), loc=(-0.22, -0.06, 0.81), bevel=0.006)
    box(root, h_mat, (0.15, 0.78, 0.04), loc=(0.34, -0.06, 0.81), bevel=0.006)
    box(root, h_mat, (0.56, 0.15, 0.04), loc=(0.06, -0.06, 0.81), bevel=0.006)
    # 8 perimeter crimson strobe lights
    for k in range(8):
        a = k * math.pi / 4.0 + math.pi / 8.0
        sphere(root, m["emit"], 0.065 if active else 0.05, loc=(0.06 + math.cos(a) * 1.12, -0.06 + math.sin(a) * 1.12, 0.82))
    # Rear radar flight-control tower
    box(root, m["hull"], (0.54, 0.44, 0.68), loc=(-0.68, 0.62, 1.06), bevel=0.022)
    box(root, m["emit"], (0.48, 0.10, 0.14), loc=(-0.68, 0.40, 1.24), bevel=0.008)
    cyl(root, m["alt"], 0.07, 0.05, 0.28, segs=8, loc=(-0.68, 0.62, 1.50))
    box(root, m["alt"], (0.52, 0.08, 0.20), loc=(-0.68, 0.62, 1.66), rot=(0, 0, math.radians(45 if active else 12)), bevel=0.015)
    # Twin pressurized amber/steel vertical fuel silos
    for fx, fy in ((0.76, 0.56), (0.98, 0.24)):
        cyl(root, m["alt"], 0.17, 0.17, 0.56, segs=12, loc=(fx, fy, 1.00))
        sphere(root, m["trim"], 0.17, loc=(fx, fy, 1.28), hemi=True)
        torus(root, m["emit2"], 0.175, 0.02, loc=(fx, fy, 1.12))


# =============================================================================
# 4. ASTRAL ALIEN — ZHA'KAEL (Obsidian-Indigo, Silver-Violet & Magenta Quasar)
# =============================================================================
def build_bar_alien(root, m, active):
    base_plinth(root, m, segs=6, r=1.42, h=0.20, rot_z=0.0)
    # Multi-tiered crystalline indigo plinth
    cyl(root, m["hull"], 1.14, 0.90, 0.46, segs=6, loc=(0, 0, 0.43), smooth=False, bevel=0.026)
    cyl(root, m["alt"], 0.78, 0.56, 0.40, segs=6, loc=(0, 0.08, 0.84), smooth=False, bevel=0.022)
    # Towering arched magenta warp portal archway
    torus(root, m["trim"], 0.56, 0.095, maj_seg=26, min_seg=8, loc=(0, -0.36, 0.84), rot=(math.pi / 2, 0, 0))
    cyl(root, m["emit" if active else "emit_soft"], 0.47, 0.47, 0.07, segs=24, loc=(0, -0.36, 0.84), rot=(math.pi / 2, 0, 0))
    torus(root, m["emit2"], 0.34, 0.028, maj_seg=24, loc=(0, -0.36, 0.84), rot=(math.pi / 2, 0, 0))
    # 4 floating crescent mag-lev obelisk pylons around the sanctuary
    for ang_deg in (42, 138, 212, 328):
        a = math.radians(ang_deg)
        z_off = 0.10 if active else 0.0
        tube_curve(
            root,
            m["alt"],
            [
                (math.cos(a) * 1.12, math.sin(a) * 1.12, 0.46 + z_off),
                (math.cos(a) * 1.24, math.sin(a) * 1.24, 1.08 + z_off),
                (math.cos(a) * 0.82, math.sin(a) * 0.82, 1.66 + z_off),
            ],
            0.13,
            0.03,
            segs=6,
        )
        ico(root, m["emit2"], 0.09, loc=(math.cos(a) * 0.80, math.sin(a) * 0.80, 1.72 + z_off))
    # Crown star crystal
    ico(root, m["white_glow" if active else "emit"], 0.22, loc=(0, 0.08, 1.56), scale=(0.8, 0.8, 1.5))
    ramp_front(root, m, width=0.70, length=0.58, loc=(0, -1.08, 0.12))


def build_fac_alien(root, m, active):
    base_plinth(root, m, segs=6, r=1.48, h=0.18, rot_z=0.0)
    cyl(root, m["dark"], 1.18, 1.02, 0.28, segs=6, loc=(0, 0, 0.32), smooth=False, bevel=0.025)
    cyl(root, m["emit_soft"], 0.72, 0.72, 0.06, segs=24, loc=(0, 0, 0.47))
    # 3 monumental curved silver-indigo cradle arches framing the suspended antimatter core
    for k in range(3):
        a = k * (2.0 * math.pi / 3.0) + math.pi / 6.0
        tube_curve(
            root,
            m["hull"],
            [
                (math.cos(a) * 1.26, math.sin(a) * 1.26, 0.26),
                (math.cos(a) * 1.16, math.sin(a) * 1.16, 1.12),
                (math.cos(a) * 0.46, math.sin(a) * 0.46, 1.72),
            ],
            0.22,
            0.08,
            segs=6,
        )
        tube_curve(
            root,
            m["trim"],
            [
                (math.cos(a) * 1.12, math.sin(a) * 1.12, 0.34),
                (math.cos(a) * 1.02, math.sin(a) * 1.02, 1.08),
                (math.cos(a) * 0.42, math.sin(a) * 0.42, 1.66),
            ],
            0.055,
            0.025,
            segs=6,
        )
    # Triple intersecting levitating antimatter gyroscope rings
    sh = math.radians(32 if active else 0)
    torus(root, m["trim"], 0.68, 0.048, loc=(0, 0, 1.04), rot=(math.radians(52), sh, 0))
    torus(root, m["emit"], 0.56, 0.036, loc=(0, 0, 1.04), rot=(math.radians(-48), math.radians(38) + sh, 0))
    torus(root, m["emit2"], 0.44, 0.028, loc=(0, 0, 1.04), rot=(math.radians(22), math.radians(-62) - sh, 0))
    sphere(root, m["white_glow" if active else "emit"], 0.25 if active else 0.20, loc=(0, 0, 1.04))
    ramp_front(root, m, width=0.78, length=0.58, loc=(0, -1.12, 0.11))


def build_hng_alien(root, m, active):
    base_plinth(root, m, segs=6, r=1.46, h=0.20, rot_z=0.0)
    cyl(root, m["hull"], 1.24, 1.10, 0.30, segs=6, loc=(0, 0, 0.35), smooth=False, bevel=0.025)
    cyl(root, m["emit2" if active else "emit_soft"], 0.66, 0.66, 0.05, segs=24, loc=(0, -0.06, 0.52))
    # Twin soaring needle-horn astral spire towers on Left/Right rear
    for sx in (-0.82, 0.82):
        tube_curve(root, m["alt"], [(sx, 0.24, 0.44), (sx * 1.12, 0.32, 1.24), (sx * 0.64, 0.22, 1.98)], 0.22, 0.035, segs=6)
        ico(root, m["emit2"], 0.11, loc=(sx * 0.64, 0.22, 2.04))
    # Twin giant inclined glowing orbital warp-gate rings
    torus(root, m["trim"], 0.90, 0.068, maj_seg=32, loc=(0, 0.08, 1.16), rot=(math.radians(66), math.radians(14), 0))
    torus(root, m["emit"], 0.80, 0.042, maj_seg=32, loc=(0, 0.08, 1.16), rot=(math.radians(66), math.radians(14), 0))
    torus(root, m["emit2"], 0.64, 0.032, maj_seg=32, loc=(0, -0.14, 0.96), rot=(math.radians(28 if active else 18), math.radians(-18), 0))
    ico(root, m["white_glow" if active else "emit"], 0.26, loc=(0, 0.08, 1.18), scale=(0.75, 0.75, 1.45))


# =============================================================================
# 5. GAIA MONSTER — KRAG'MORA (Green Chitin, Fossil Ivory Bone, Emerald & Amber)
# =============================================================================
def build_bar_gaia(root, m, active):
    base_plinth(root, m, segs=10, r=1.46, h=0.22, emit_ring=False)
    # Organic scalloped bio-chitin brood basin
    torus(root, m["hull"], 0.98, 0.34, maj_seg=16, min_seg=8, loc=(0, 0, 0.40))
    cyl(root, m["emit" if active else "emit_soft"], 0.86, 0.86, 0.10, segs=18, loc=(0, 0, 0.46))
    # 6 sweeping curved fossilized ivory rib-bones arching over the hatching pool
    for ang_deg in (20, 72, 124, 176, 224, 326):
        a = math.radians(ang_deg)
        tube_curve(
            root,
            m["trim"],
            [
                (math.cos(a) * 1.18, math.sin(a) * 1.18, 0.32),
                (math.cos(a) * 1.28, math.sin(a) * 1.28, 0.96),
                (math.cos(a) * 0.56, math.sin(a) * 0.56, 1.54),
            ],
            0.16,
            0.038,
            segs=8,
        )
    # Glowing amber gestation brood egg sacs nested around the pool
    for ex, ey, er in ((-0.46, 0.28, 0.26), (0.44, 0.32, 0.28), (0.02, 0.48, 0.32), (-0.36, -0.22, 0.20), (0.38, -0.18, 0.21)):
        sphere(root, m["emit2"], er * (1.08 if active else 1.0), loc=(ex, ey, 0.52 + er * 0.55), scale=(0.88, 0.88, 1.28))
    # Rear chitin carapace hood crown
    sphere(root, m["alt"], 0.68, segs=14, rings=10, loc=(0, 0.42, 0.62), scale=(1.18, 0.78, 0.82), hemi=True)
    # Front horn-framed spawning maw opening
    for sx in (-0.54, 0.54):
        tube_curve(root, m["trim"], [(sx, -0.96, 0.24), (sx * 1.22, -1.24, 0.64), (sx * 0.88, -1.36, 0.98)], 0.13, 0.03, segs=7)


def build_fac_gaia(root, m, active):
    base_plinth(root, m, segs=10, r=1.50, h=0.20, emit_ring=False)
    # Layered armored emerald-chitin carapace fortress cavern
    cyl(root, m["hull"], 1.32, 1.12, 0.42, segs=10, loc=(0, 0.12, 0.38), smooth=False, bevel=0.03)
    for k, (yy, zz, sc) in enumerate([(0.44, 0.56, 0.96), (0.14, 0.72, 0.90), (-0.16, 0.62, 0.80)]):
        sphere(root, m["alt" if k != 0 else "hull"], 0.92 * sc, segs=10, rings=8, loc=(0, yy, zz), scale=(1.22, 0.66, 0.82), smooth=False, hemi=True)
        cyl(root, m["trim"], 0.15, 0.03, 0.64, segs=6, loc=(0, yy + 0.08, zz + 0.80 * sc), rot=(math.radians(-18), 0, 0), smooth=False)
    # Glowing emerald bio-mineral crystal geodes protruding brightly along flanks
    for gx, gy, gz in ((-1.02, 0.06, 0.78), (1.02, 0.04, 0.80), (-0.76, 0.66, 1.06), (0.76, 0.62, 1.08)):
        cyl(root, m["emit"], 0.22 if active else 0.18, 0.025, 0.74, segs=6, loc=(gx, gy, gz), rot=(0, math.radians(-28 if gx > 0 else 28), 0), smooth=False)
    # Twin colossal curved dragon-horn arches guarding the bright gaping cavern tunnel
    for sx in (-1, 1):
        tube_curve(root, m["trim"], [(sx * 0.76, -0.82, 0.24), (sx * 1.18, -1.16, 0.96), (sx * 0.40, -1.04, 1.58)], 0.22, 0.045, segs=8)
    torus(root, m["trim"], 0.62, 0.12, maj_seg=18, loc=(0, -0.94, 0.42), rot=(math.pi / 2, 0, 0))
    torus(root, m["emit2"], 0.52, 0.048, maj_seg=18, loc=(0, -0.99, 0.42), rot=(math.pi / 2, 0, 0))
    cyl(root, m["emit" if active else "emit2"], 0.48, 0.48, 0.10, segs=18, loc=(0, -0.96, 0.42), rot=(math.pi / 2, 0, 0))


def build_hng_gaia(root, m, active):
    base_plinth(root, m, segs=10, r=1.46, h=0.22, emit_ring=False)
    # Tall terraced volcanic-root spire cliff supporting elevated wyvern eyrie
    cyl(root, m["dark"], 1.08, 0.68, 0.86, segs=10, loc=(0, 0, 0.62), smooth=False, bevel=0.03)
    for k in range(6):
        a = k * math.pi / 3.0 + 0.2
        tube_curve(root, m["hull"], [(math.cos(a) * 1.34, math.sin(a) * 1.34, 0.18), (math.cos(a) * 0.84, math.sin(a) * 0.84, 0.72), (math.cos(a) * 1.12, math.sin(a) * 1.12, 1.24)], 0.18, 0.075, segs=7)
    # Broad woven ivory-and-chitin elevated matriarch nest crown
    torus(root, m["trim"], 0.92, 0.22, maj_seg=16, min_seg=8, loc=(0, 0, 1.12))
    torus(root, m["alt"], 0.78, 0.14, maj_seg=16, min_seg=8, loc=(0, 0, 1.16))
    cyl(root, m["emit" if active else "emit_soft"], 0.68, 0.68, 0.08, segs=18, loc=(0, 0, 1.14))
    # Towering emergent emerald bio-crystal cluster + curved antler perches
    for cx, cy, ch in ((-0.44, 0.52, 0.78), (0.48, 0.48, 0.72), (0.02, 0.66, 0.92)):
        cyl(root, m["emit"], 0.16, 0.02, ch, segs=6, loc=(cx, cy, 1.16 + ch * 0.45), rot=(math.radians(-16), 0, 0), smooth=False)
    for sx in (-1, 1):
        tube_curve(root, m["trim"], [(sx * 0.86, 0.06, 1.18), (sx * 1.26, -0.06, 1.66), (sx * 1.02, -0.24, 1.98)], 0.12, 0.028, segs=7)
    sphere(root, m["emit2"], 0.20, loc=(0, -0.08, 1.26), scale=(0.9, 0.9, 1.25))


# =============================================================================
# 6. PHAGE VIRUS — NYX-PHAGE (Obsidian-Purple Capsid, DNA Helix & Magenta/Cyan)
# =============================================================================
def build_dna_column(root, m, x, y, z0, h, phase=0.0):
    steps = 12
    p1, p2 = [], []
    for i in range(steps):
        t = i / (steps - 1)
        a = t * math.pi * 3.0 + phase
        z = z0 + t * h
        p1.append((x + math.cos(a) * 0.11, y + math.sin(a) * 0.11, z))
        p2.append((x - math.cos(a) * 0.11, y - math.sin(a) * 0.11, z))
    tube_curve(root, m["emit"], p1, 0.032, 0.032, segs=6)
    tube_curve(root, m["emit2"], p2, 0.032, 0.032, segs=6)


def build_bar_virus(root, m, active):
    base_plinth(root, m, segs=6, r=1.42, h=0.20, rot_z=math.pi / 6.0)
    # 6 arachnid tubular chitin capsid anchor legs
    for k in range(6):
        a = k * math.pi / 3.0
        tube_curve(root, m["hull"], [(math.cos(a) * 1.32, math.sin(a) * 1.32, 0.18), (math.cos(a) * 1.12, math.sin(a) * 1.12, 0.84), (math.cos(a) * 0.56, math.sin(a) * 0.56, 1.06)], 0.13, 0.08, segs=7)
        sphere(root, m["emit"], 0.095, loc=(math.cos(a) * 1.12, math.sin(a) * 1.12, 0.86))
    # Prominent faceted icosahedral virus capsid dome core
    ico(root, m["alt"], 0.78, subdivs=1, loc=(0, 0.06, 0.92), smooth=False, bevel=0.025)
    ico(root, m["emit_soft"], 0.58, subdivs=1, loc=(0, 0.06, 0.92), smooth=False)
    # Translucent-look bright magenta membrane blister pods on upper facets
    for ang_deg in (30, 110, 190, 270, 340):
        a = math.radians(ang_deg)
        sphere(root, m["emit"], 0.18 if active else 0.15, loc=(math.cos(a) * 0.54, 0.06 + math.sin(a) * 0.54, 1.24))
    ico(root, m["emit2"], 0.22, loc=(0, 0.06, 1.72), scale=(0.8, 0.8, 1.25))
    # Twin double-helix DNA conduit pillars flanking front replication valve
    for sx in (-0.56, 0.56):
        build_dna_column(root, m, sx, -0.78, 0.24, 0.86, phase=1.4 if active else 0.0)
    torus(root, m["trim"], 0.42, 0.10, maj_seg=18, loc=(0, -0.72, 0.56), rot=(math.pi / 2, 0, 0))
    cyl(root, m["bay"], 0.34, 0.34, 0.08, segs=18, loc=(0, -0.72, 0.56), rot=(math.pi / 2, 0, 0))


def build_fac_virus(root, m, active):
    base_plinth(root, m, segs=6, r=1.48, h=0.20, rot_z=math.pi / 6.0)
    cyl(root, m["dark"], 1.24, 1.08, 0.40, segs=6, loc=(0, 0.04, 0.40), smooth=False, bevel=0.026)
    # Twin giant illuminated mutagenic fermentation bio-vats (cyan-emerald & neon magenta)
    for sx, em in ((-0.58, "emit2"), (0.58, "emit")):
        cyl(root, m["hull"], 0.36, 0.36, 0.14, segs=14, loc=(sx, 0.28, 0.66))
        cyl(root, m[em], 0.30, 0.30, 0.78, segs=16, loc=(sx, 0.28, 1.12))
        for rz in (0.86, 1.12, 1.38):
            torus(root, m["dark"], 0.32, 0.032, loc=(sx, 0.28, rz))
        sphere(root, m["alt"], 0.34, loc=(sx, 0.28, 1.50), hemi=True)
        cyl(root, m["emit2" if em == "emit" else "emit"], 0.08, 0.02, 0.36, segs=8, loc=(sx, 0.28, 1.92))
    # Central capsid injection reactor dome + curved bridge vein
    ico(root, m["alt"], 0.56, subdivs=1, loc=(0, -0.20, 0.84), smooth=False, bevel=0.02)
    tube_curve(root, m["trim"], [(-0.56, 0.28, 1.62), (0, 0.16, 1.78), (0.56, 0.28, 1.62)], 0.08, 0.08, segs=8)
    # Front peristaltic rollout orifice chute
    torus(root, m["hull"], 0.48, 0.12, maj_seg=18, loc=(0, -0.82, 0.52), rot=(math.pi / 2, 0, 0))
    torus(root, m["emit2"], 0.38, 0.032, maj_seg=18, loc=(0, -0.86, 0.52), rot=(math.pi / 2, 0, 0))
    cyl(root, m["bay"], 0.36, 0.36, 0.08, segs=18, loc=(0, -0.82, 0.52), rot=(math.pi / 2, 0, 0))
    ramp_front(root, m, width=0.72, length=0.52, loc=(0, -1.16, 0.11))


def build_hng_virus(root, m, active):
    base_plinth(root, m, segs=6, r=1.46, h=0.20, rot_z=math.pi / 6.0)
    # Tall faceted bacteriophage dispersal spire
    cyl(root, m["hull"], 0.72, 0.44, 1.18, segs=6, loc=(0, 0, 0.78), smooth=False, bevel=0.026)
    ico(root, m["alt"], 0.56, subdivs=1, loc=(0, 0, 1.56), smooth=False, bevel=0.022)
    # Glowing bio-quantum aerosol dispersion crown rings
    torus(root, m["emit2"], 0.76, 0.052, loc=(0, 0, 1.56), rot=(math.radians(16 if active else 0), 0, 0))
    torus(root, m["emit"], 0.94, 0.038, loc=(0, 0, 1.32), rot=(math.radians(-14 if active else 0), 0, 0))
    sphere(root, m["white_glow" if active else "emit"], 0.22 if active else 0.17, loc=(0, 0, 2.02))
    # 4 sweeping S-curved synaptic tentacle-chimneys (echoing Nyx-Phage)
    for k in range(4):
        a = k * math.pi / 2.0 + math.pi / 4.0
        flare = 1.24 if active else 1.12
        tube_curve(
            root,
            m["dark"],
            [
                (math.cos(a) * 0.62, math.sin(a) * 0.62, 0.56),
                (math.cos(a) * 1.18 * flare, math.sin(a) * 1.18 * flare, 0.98),
                (math.cos(a) * 0.94 * flare, math.sin(a) * 0.94 * flare, 1.56),
                (math.cos(a) * 1.16 * flare, math.sin(a) * 1.16 * flare, 1.96),
            ],
            0.14,
            0.05,
            segs=8,
        )
        sphere(root, m["emit" if k % 2 == 0 else "emit2"], 0.11, loc=(math.cos(a) * 1.16 * flare, math.sin(a) * 1.16 * flare, 2.00))
    # 3 cantilevered airborne phage launch cradles
    for k in range(3):
        a = k * (2.0 * math.pi / 3.0) - math.pi / 2.0
        px, py = math.cos(a) * 0.98, math.sin(a) * 0.98
        cyl(root, m["trim"], 0.28, 0.24, 0.12, segs=6, loc=(px, py, 0.72), smooth=False)
        cyl(root, m["emit2" if active else "emit_soft"], 0.19, 0.19, 0.05, segs=6, loc=(px, py, 0.79), smooth=False)


BUILDERS = {
    "solar": (build_bar_solar, build_fac_solar, build_hng_solar),
    "axiom": (build_bar_axiom, build_fac_axiom, build_hng_axiom),
    "cyborg": (build_bar_cyborg, build_fac_cyborg, build_hng_cyborg),
    "alien": (build_bar_alien, build_fac_alien, build_hng_alien),
    "gaia": (build_bar_gaia, build_fac_gaia, build_hng_gaia),
    "virus": (build_bar_virus, build_fac_virus, build_hng_virus),
}

KINDS = ("bar", "fac", "hng")


def pack_sheet_blender(frame_paths, out_path, cols=6, rows=6, size=FRAME_SIZE):
    sheet_w = cols * size
    sheet_h = rows * size
    out_img = bpy.data.images.new("ProducersSheet", width=sheet_w, height=sheet_h, alpha=True, float_buffer=False)
    buf = [0.0] * (sheet_w * sheet_h * 4)
    for (r, c), fp in frame_paths.items():
        im = bpy.data.images.load(fp)
        px = list(im.pixels)
        # Row 0 sits at the TOP of the PNG -> invert Y for Blender's bottom-up pixel order
        dst_row_y0 = (rows - 1 - r) * size
        dst_col_x0 = c * size
        row_stride = size * 4
        sheet_stride = sheet_w * 4
        for y in range(size):
            src_off = y * row_stride
            dst_off = (dst_row_y0 + y) * sheet_stride + dst_col_x0 * 4
            buf[dst_off:dst_off + row_stride] = px[src_off:src_off + row_stride]
        bpy.data.images.remove(im)
    # Zero RGB on fully transparent pixels for zero halo & tiny PNG compression
    for i in range(0, len(buf), 4):
        if buf[i + 3] < 0.004:
            buf[i] = 0.0
            buf[i + 1] = 0.0
            buf[i + 2] = 0.0
            buf[i + 3] = 0.0
    out_img.pixels.foreach_set(buf)
    out_img.filepath_raw = out_path
    out_img.file_format = "PNG"
    out_img.save()
    bpy.data.images.remove(out_img)


def main():
    t0 = time.time()
    os.makedirs(OUT_DIR, exist_ok=True)
    tmp_dir = tempfile.mkdtemp(prefix="exo_v610_prod_")
    frame_paths = {}
    entries = {}
    try:
        for r_idx, fac in enumerate(FACTIONS):
            prefix = fac["prefix"]
            funcs = BUILDERS[prefix]
            for k_idx, kind in enumerate(KINDS):
                spec_id = f"{kind}_{prefix}"
                entries[spec_id] = {
                    "specId": spec_id,
                    "faction": fac["id"],
                    "kind": kind,
                    "row": r_idx,
                    "idleCol": k_idx * 2,
                    "activeCol": k_idx * 2 + 1,
                    "frameSize": FRAME_SIZE,
                    "anchorX": 0.50,
                    "anchorY": 0.67,
                }
                for act_idx, active in enumerate((False, True)):
                    c_idx = k_idx * 2 + act_idx
                    clear_scene()
                    root = setup_scene(
                        rim_hex=fac["rim"],
                        ortho_scale=3.54 if kind != "hng" else 3.84,
                        target_z=0.74 if kind != "hng" else 0.90,
                        elev_deg=35.264,
                        azim_deg=36.0,
                    )
                    mats = make_palette_mats(fac, active)
                    funcs[k_idx](root, mats, active)
                    fp = os.path.join(tmp_dir, f"{spec_id}_{act_idx}.png")
                    bpy.context.scene.render.filepath = fp
                    bpy.ops.render.render(write_still=True)
                    frame_paths[(r_idx, c_idx)] = fp
                    print(f"[v610] Baked {spec_id} ({'ACTIVE' if active else 'IDLE'}) -> r={r_idx} c={c_idx}")

        clear_scene()
        pack_sheet_blender(frame_paths, OUT_SHEET, cols=6, rows=6, size=FRAME_SIZE)

        manifest = {
            "version": "6.1.0",
            "sheetAssetPath": "assets/atlases/v610/producers_v610_sheet.png",
            "cols": 6,
            "rows": 6,
            "frameSize": FRAME_SIZE,
            "count": len(entries),
            "entries": entries,
        }
        with open(OUT_MANIFEST, "w", encoding="utf-8") as fh:
            json.dump(manifest, fh, indent=2)
        kb = os.path.getsize(OUT_SHEET) / 1024.0
        print(f"[v610] DONE in {time.time() - t0:.1f}s -> {OUT_SHEET} ({kb:.1f} KB, 36 frames @ {FRAME_SIZE}x{FRAME_SIZE})")
    finally:
        shutil.rmtree(tmp_dir, ignore_errors=True)


if __name__ == "__main__":
    main()
