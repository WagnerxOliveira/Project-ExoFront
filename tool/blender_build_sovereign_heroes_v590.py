"""
TERRAVEIN: SOVEREIGNS OF 3021 (v5.9.0+37)
Headless Blender 3.6.23 (bpy) 3D Sculpting, PBR Material, Armature Rigging &
8-Direction Multi-Action Isometric Sprite-Sheet + Hand-Socket Baker for ALL 6 Sovereigns.

Usage (from d:\Exo_game):
  blender.exe -b -P tool/blender_build_sovereign_heroes_v590.py -- --heroes all --size 128
  blender.exe -b -P tool/blender_build_sovereign_heroes_v590.py -- --heroes hero_solar --size 128

Outputs per Sovereign:
  - assets/atlases/heroes_v590/<hero_id>_sheet.png   (15 cols x 8 rows @ size x size RGBA)
  - assets/atlases/sovereign_heroes_v590_manifest.json (exact UV grid + projected 3D Hand.L / Hand.R sockets!)
"""

import json
import math
import os
import sys
import time

import bpy
import bmesh
from mathutils import Euler, Matrix, Vector
from bpy_extras.object_utils import world_to_camera_view


# ==============================================================================
# CLI ARGUMENTS
# ==============================================================================
def parse_args():
    argv = sys.argv
    if "--" in argv:
        argv = argv[argv.index("--") + 1 :]
    else:
        argv = []
    heroes = ["hero_solar", "hero_axiom", "hero_cyborg", "hero_gaia", "hero_virus", "hero_alien"]
    frame_size = 128
    samples = 12
    save_blend = False
    i = 0
    while i < len(argv):
        if argv[i] == "--heroes" and i + 1 < len(argv):
            val = argv[i + 1]
            if val != "all":
                heroes = [h.strip() for h in val.split(",") if h.strip()]
            i += 2
        elif argv[i] == "--size" and i + 1 < len(argv):
            frame_size = int(argv[i + 1])
            i += 2
        elif argv[i] == "--samples" and i + 1 < len(argv):
            samples = int(argv[i + 1])
            i += 2
        elif argv[i] == "--save-blend":
            save_blend = True
            i += 1
        else:
            i += 1
    return heroes, frame_size, samples, save_blend


# ==============================================================================
# SCENE & PBR MATERIAL HELPERS
# ==============================================================================
def clear_scene():
    bpy.ops.wm.read_factory_settings(use_empty=True)


def srgb_to_linear(c):
    if c <= 0.04045:
        return c / 12.92
    return ((c + 0.055) / 1.055) ** 2.4


def hex_rgba(hex_str, alpha=1.0):
    h = hex_str.lstrip("#")
    r = srgb_to_linear(int(h[0:2], 16) / 255.0)
    g = srgb_to_linear(int(h[2:4], 16) / 255.0)
    b = srgb_to_linear(int(h[4:6], 16) / 255.0)
    return (r, g, b, alpha)


def make_pbr_mat(name, base_hex, metallic=0.65, roughness=0.28, emission_hex=None, emission_strength=0.0, alpha=1.0):
    mat = bpy.data.materials.new(name=name)
    mat.use_nodes = True
    nt = mat.node_tree
    bsdf = nt.nodes.get("Principled BSDF")
    bsdf.inputs["Base Color"].default_value = hex_rgba(base_hex, 1.0)
    bsdf.inputs["Metallic"].default_value = metallic
    bsdf.inputs["Roughness"].default_value = roughness
    if "Specular" in bsdf.inputs:
        bsdf.inputs["Specular"].default_value = 0.65
    if emission_hex and emission_strength > 0.0:
        bsdf.inputs["Emission"].default_value = hex_rgba(emission_hex, 1.0)
        bsdf.inputs["Emission Strength"].default_value = emission_strength
    if alpha < 0.999:
        bsdf.inputs["Alpha"].default_value = alpha
        mat.blend_method = "BLEND"
        if hasattr(mat, "shadow_method"):
            mat.shadow_method = "NONE"
    return mat


def setup_studio_scene(frame_size, samples, rim_hex="#00E5FF"):
    scene = bpy.context.scene
    scene.render.engine = "BLENDER_EEVEE"
    scene.eevee.taa_render_samples = samples
    scene.eevee.use_gtao = True
    scene.eevee.gtao_distance = 0.45
    scene.eevee.gtao_factor = 1.15
    scene.eevee.use_bloom = True
    scene.eevee.bloom_threshold = 1.25
    scene.eevee.bloom_intensity = 0.09
    scene.eevee.bloom_radius = 4.2
    scene.render.resolution_x = frame_size
    scene.render.resolution_y = frame_size
    scene.render.resolution_percentage = 100
    scene.render.film_transparent = True
    scene.render.image_settings.file_format = "PNG"
    scene.render.image_settings.color_mode = "RGBA"
    scene.render.image_settings.compression = 15

    # Standard vivid color management (matches rich game art sheets without Filmic desaturation)
    scene.view_settings.view_transform = "Standard"
    scene.view_settings.look = "Medium High Contrast"
    scene.view_settings.exposure = 0.08

    # Subtle luminous ambient studio world so platinum, chrome & crimson armor reads vivid on dark terrain
    world = bpy.data.worlds.new("StudioWorld")
    scene.world = world
    world.use_nodes = True
    bg = world.node_tree.nodes.get("Background")
    bg.inputs["Color"].default_value = hex_rgba("#2B3D54", 1.0)
    bg.inputs["Strength"].default_value = 1.05

    # Isometric / Dimetric Orthographic Camera matching ExoFront Iso3D.tiltY ≈ 0.56 (elevation ~34°)
    cam_data = bpy.data.cameras.new("IsoCam")
    cam_data.type = "ORTHO"
    cam_data.ortho_scale = 2.58
    cam_data.clip_start = 0.1
    cam_data.clip_end = 100.0
    cam_obj = bpy.data.objects.new("IsoCam", cam_data)
    scene.collection.objects.link(cam_obj)
    dist = 10.0
    elev = math.radians(33.5)
    target = Vector((0.0, 0.0, 1.06))
    cam_pos = Vector((0.0, -dist * math.cos(elev), target.z + dist * math.sin(elev)))
    cam_obj.location = cam_pos
    direction = target - cam_pos
    cam_obj.rotation_euler = direction.to_track_quat("-Z", "Y").to_euler()
    scene.camera = cam_obj

    # 3-Point Isometric Studio Lighting (Zenith-NW Key + Cool SE Fill + Crisp Faction Rim Light)
    def add_sun(name, rot_deg, energy, color_hex):
        ldata = bpy.data.lights.new(name, type="SUN")
        ldata.energy = energy
        ldata.color = hex_rgba(color_hex)[:3]
        ldata.angle = math.radians(8.0)
        lobj = bpy.data.objects.new(name, ldata)
        scene.collection.objects.link(lobj)
        lobj.rotation_euler = Euler([math.radians(a) for a in rot_deg], "XYZ")
        return lobj

    add_sun("KeySunNW", (42.0, -18.0, -34.0), 3.9, "#FFF8EC")
    add_sun("FillSunSE", (58.0, 22.0, 128.0), 1.75, "#B8E2FF")
    add_sun("RimSunBack", (24.0, 14.0, 185.0), 2.55, rim_hex)

    return cam_obj


# ==============================================================================
# SCULPTURAL 3D MESH PRIMITIVES (SUBDIVIDED, BEVELED, SMOOTH SHADED)
# ==============================================================================
def _finalize_obj(obj, parent, mat, subdiv=1, smooth=True):
    bpy.context.collection.objects.link(obj)
    obj.parent = parent
    if mat is not None:
        if len(obj.data.materials) == 0:
            obj.data.materials.append(mat)
        else:
            obj.data.materials[0] = mat
    if smooth and obj.type == "MESH":
        for p in obj.data.polygons:
            p.use_smooth = True
    if subdiv > 0 and obj.type == "MESH":
        mod = obj.modifiers.new("Subsurf", "SUBSURF")
        mod.levels = subdiv
        mod.render_levels = subdiv
    return obj


def add_ellipsoid(name, parent, mat, loc=(0, 0, 0), scale=(0.1, 0.1, 0.1), rot=(0, 0, 0), segs=16, rings=10, subdiv=1):
    mesh = bpy.data.meshes.new(name)
    bm = bmesh.new()
    bmesh.ops.create_uvsphere(bm, u_segments=segs, v_segments=rings, radius=1.0)
    bm.to_mesh(mesh)
    bm.free()
    obj = bpy.data.objects.new(name, mesh)
    obj.location = loc
    obj.scale = scale
    obj.rotation_euler = rot
    return _finalize_obj(obj, parent, mat, subdiv=subdiv)


def add_tapered_limb(name, parent, mat, r_top, r_bot, length, loc=(0, 0, 0), rot=(0, 0, 0), segs=12, scale_xy=(1.0, 1.0), subdiv=1):
    """Creates a smooth sculpted anatomical limb segment extending along -Z from loc."""
    mesh = bpy.data.meshes.new(name)
    bm = bmesh.new()
    # 5-ring anatomical profile (rounded top cap, slight muscle bulge, tapered bottom)
    profile = [
        (0.0, r_top * 0.72),
        (-length * 0.12, r_top * 1.04),
        (-length * 0.42, (r_top * 0.65 + r_bot * 0.35) * 1.06),
        (-length * 0.86, r_bot * 1.02),
        (-length, r_bot * 0.76),
    ]
    rings_verts = []
    for z, rad in profile:
        ring = []
        for s in range(segs):
            ang = (s / segs) * 2.0 * math.pi
            ring.append(bm.verts.new((math.cos(ang) * rad * scale_xy[0], math.sin(ang) * rad * scale_xy[1], z)))
        rings_verts.append(ring)
    for r_idx in range(len(rings_verts) - 1):
        r0 = rings_verts[r_idx]
        r1 = rings_verts[r_idx + 1]
        for s in range(segs):
            sn = (s + 1) % segs
            bm.faces.new((r0[s], r0[sn], r1[sn], r1[s]))
    # Cap ends
    bm.faces.new(rings_verts[0][::-1])
    bm.faces.new(rings_verts[-1])
    bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
    bm.to_mesh(mesh)
    bm.free()
    obj = bpy.data.objects.new(name, mesh)
    obj.location = loc
    obj.rotation_euler = rot
    return _finalize_obj(obj, parent, mat, subdiv=subdiv)


def add_beveled_plate(name, parent, mat, size=(0.2, 0.2, 0.2), loc=(0, 0, 0), rot=(0, 0, 0), taper_top=1.0, taper_bot=1.0, bevel=0.018, subdiv=0):
    mesh = bpy.data.meshes.new(name)
    bm = bmesh.new()
    bmesh.ops.create_cube(bm, size=1.0)
    for v in bm.verts:
        t = taper_top if v.co.z > 0 else taper_bot
        v.co.x *= size[0] * t
        v.co.y *= size[1] * t
        v.co.z *= size[2]
    if bevel > 0.0:
        bmesh.ops.bevel(bm, geom=bm.edges[:], offset=bevel, segments=2, affect="EDGES")
    bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
    bm.to_mesh(mesh)
    bm.free()
    obj = bpy.data.objects.new(name, mesh)
    obj.location = loc
    obj.rotation_euler = rot
    return _finalize_obj(obj, parent, mat, subdiv=subdiv)


def add_torus_ring(name, parent, mat, major_r, minor_r, loc=(0, 0, 0), rot=(0, 0, 0), major_seg=28, minor_seg=10):
    mesh = bpy.data.meshes.new(name)
    bm = bmesh.new()
    rings = []
    for i in range(major_seg):
        a = (i / major_seg) * 2.0 * math.pi
        ca, sa = math.cos(a), math.sin(a)
        ring = []
        for j in range(minor_seg):
            b = (j / minor_seg) * 2.0 * math.pi
            cb, sb = math.cos(b), math.sin(b)
            rr = major_r + minor_r * cb
            ring.append(bm.verts.new((rr * ca, rr * sa, minor_r * sb)))
        rings.append(ring)
    for i in range(major_seg):
        inext = (i + 1) % major_seg
        for j in range(minor_seg):
            jnext = (j + 1) % minor_seg
            bm.faces.new((rings[i][j], rings[inext][j], rings[inext][jnext], rings[i][jnext]))
    bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
    bm.to_mesh(mesh)
    bm.free()
    obj = bpy.data.objects.new(name, mesh)
    obj.location = loc
    obj.rotation_euler = rot
    return _finalize_obj(obj, parent, mat, subdiv=0)


def add_curve_tube(name, parent, mat, points, radii, loc=(0, 0, 0), rot=(0, 0, 0), segs=10):
    """Creates a smooth organic 3D curved tube (horns, tentacles, tails, crescent spikes)."""
    mesh = bpy.data.meshes.new(name)
    bm = bmesh.new()
    rings = []
    n = len(points)
    for idx in range(n):
        p = Vector(points[idx])
        if idx == 0:
            tang = (Vector(points[1]) - p).normalized()
        elif idx == n - 1:
            tang = (p - Vector(points[idx - 1])).normalized()
        else:
            tang = (Vector(points[idx + 1]) - Vector(points[idx - 1])).normalized()
        up = Vector((0, 0, 1)) if abs(tang.z) < 0.92 else Vector((1, 0, 0))
        side1 = tang.cross(up).normalized()
        side2 = tang.cross(side1).normalized()
        rad = radii[idx]
        ring = []
        for s in range(segs):
            ang = (s / segs) * 2.0 * math.pi
            pt = p + (side1 * math.cos(ang) + side2 * math.sin(ang)) * rad
            ring.append(bm.verts.new(pt))
        rings.append(ring)
    for i in range(n - 1):
        for s in range(segs):
            sn = (s + 1) % segs
            bm.faces.new((rings[i][s], rings[i][sn], rings[i + 1][sn], rings[i + 1][s]))
    bm.faces.new(rings[0][::-1])
    bm.faces.new(rings[-1])
    bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
    bm.to_mesh(mesh)
    bm.free()
    obj = bpy.data.objects.new(name, mesh)
    obj.location = loc
    obj.rotation_euler = rot
    return _finalize_obj(obj, parent, mat, subdiv=1)


def add_blade_wing(name, parent, mat, length, width, thick, loc=(0, 0, 0), rot=(0, 0, 0)):
    """Creates a sharp beveled aerodynamic sci-fi blade/wing/radiator fin extending along +X/+Z."""
    mesh = bpy.data.meshes.new(name)
    bm = bmesh.new()
    # Tapered hexagonal diamond airfoil profile extruded along length
    pts = [
        (0.0, 0.0, 0.0, width * 0.55, thick * 0.9),
        (length * 0.25, 0.0, width * 0.14, width * 0.85, thick),
        (length * 0.72, 0.0, width * 0.10, width * 0.62, thick * 0.72),
        (length, 0.0, 0.0, width * 0.06, thick * 0.25),
    ]
    rings = []
    for x, y, zc, w, th in pts:
        rings.append([
            bm.verts.new((x, y - th * 0.5, zc)),
            bm.verts.new((x, y, zc + w * 0.5)),
            bm.verts.new((x, y + th * 0.5, zc)),
            bm.verts.new((x, y, zc - w * 0.5)),
        ])
    for i in range(len(rings) - 1):
        for s in range(4):
            sn = (s + 1) % 4
            bm.faces.new((rings[i][s], rings[i][sn], rings[i + 1][sn], rings[i + 1][s]))
    bm.faces.new(rings[0][::-1])
    bm.faces.new(rings[-1])
    bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
    bm.to_mesh(mesh)
    bm.free()
    obj = bpy.data.objects.new(name, mesh)
    obj.location = loc
    obj.rotation_euler = rot
    return _finalize_obj(obj, parent, mat, subdiv=0, smooth=False)


def add_cloth_panel(name, parent, mat, top_w, bot_w, length, curve_y=0.14, loc=(0, 0, 0), rot=(0, 0, 0)):
    """Creates a gracefully billowing split cape/mantle mesh with subtle double-sided thickness."""
    mesh = bpy.data.meshes.new(name)
    bm = bmesh.new()
    rows = 6
    cols = 4
    grid = []
    for r in range(rows):
        t = r / (rows - 1)
        w = top_w + (bot_w - top_w) * (t ** 0.85)
        z = -length * t
        y = curve_y * (t ** 1.35)
        row_v = []
        for c in range(cols):
            u = (c / (cols - 1)) * 2.0 - 1.0
            wave = math.cos(u * math.pi * 0.5) * 0.035 * t
            row_v.append(bm.verts.new((u * w * 0.5, y + wave, z)))
        grid.append(row_v)
    for r in range(rows - 1):
        for c in range(cols - 1):
            bm.faces.new((grid[r][c], grid[r][c + 1], grid[r + 1][c + 1], grid[r + 1][c]))
    bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
    bm.to_mesh(mesh)
    bm.free()
    obj = bpy.data.objects.new(name, mesh)
    obj.location = loc
    obj.rotation_euler = rot
    mod = obj.modifiers.new("Solidify", "SOLIDIFY")
    mod.thickness = 0.014
    return _finalize_obj(obj, parent, mat, subdiv=1)


# ==============================================================================
# HIERARCHICAL RIG BUILDER (SHARED 27-37 NODE RIG TREE FOR ALL 6 SOVEREIGNS)
# ==============================================================================
def make_empty(name, parent, loc=(0, 0, 0), rot=(0, 0, 0)):
    e = bpy.data.objects.new(name, None)
    bpy.context.collection.objects.link(e)
    e.parent = parent
    e.location = loc
    e.rotation_euler = rot
    return e


def build_base_rig_skeleton(hero_id):
    """Builds the hierarchical articulated bone-node tree matching the 24-37 bone sheets."""
    turntable = make_empty("Turntable", None, (0, 0, 0))
    # Hero-specific stature & proportions
    is_titan = hero_id == "hero_gaia"
    is_alien = hero_id == "hero_alien"
    is_valkyrie = hero_id == "hero_cyborg"
    pelvis_z = 0.96 if is_titan else (1.06 if is_alien else 1.02)
    hip_x = 0.16 if is_titan else (0.115 if is_valkyrie else 0.13)
    sh_x = 0.34 if is_titan else (0.25 if is_valkyrie else (0.28 if hero_id == "hero_axiom" else 0.27))
    torso_h = 0.52 if is_titan else 0.48
    thigh_l = 0.44 if is_titan else 0.46
    shin_l = 0.44 if is_titan else 0.47
    uarm_l = 0.36 if is_titan else 0.33
    farm_l = 0.34 if is_titan else 0.31

    pelvis = make_empty("Pelvis", turntable, (0, 0, pelvis_z))
    spine = make_empty("Spine", pelvis, (0, 0, 0.12))
    chest = make_empty("Chest", spine, (0, 0, torso_h * 0.62))
    neck = make_empty("Neck", chest, (0, 0, torso_h * 0.42))
    head = make_empty("Head", neck, (0, 0, 0.08))
    halo = make_empty("Halo", head, (0, 0, 0.32))

    # Left (-X in front view is hero's RIGHT, +X is hero's LEFT when facing -Y!)
    # Facing -Y: Hero's LEFT = +X, Hero's RIGHT = -X!
    sh_l = make_empty("Shoulder.L", chest, (sh_x, 0.0, torso_h * 0.30))
    el_l = make_empty("Elbow.L", sh_l, (0.04, 0.0, -uarm_l))
    hand_l = make_empty("Hand.L", el_l, (0.0, 0.0, -farm_l))

    sh_r = make_empty("Shoulder.R", chest, (-sh_x, 0.0, torso_h * 0.30))
    el_r = make_empty("Elbow.R", sh_r, (-0.04, 0.0, -uarm_l))
    hand_r = make_empty("Hand.R", el_r, (0.0, 0.0, -farm_l))

    hip_l = make_empty("Hip.L", pelvis, (hip_x, 0.0, -0.04))
    knee_l = make_empty("Knee.L", hip_l, (0.0, 0.0, -thigh_l))
    ankle_l = make_empty("Ankle.L", knee_l, (0.0, 0.0, -shin_l))

    hip_r = make_empty("Hip.R", pelvis, (-hip_x, 0.0, -0.04))
    knee_r = make_empty("Knee.R", hip_r, (0.0, 0.0, -thigh_l))
    ankle_r = make_empty("Ankle.R", knee_r, (0.0, 0.0, -shin_l))

    back_root = make_empty("BackAppendage", chest, (0.0, 0.14, torso_h * 0.28))
    back_l = make_empty("BackAppendage.L", back_root, (0.14, 0.04, 0.0))
    back_r = make_empty("BackAppendage.R", back_root, (-0.14, 0.04, 0.0))
    tail_root = make_empty("TailRoot", pelvis, (0.0, 0.16, -0.06))
    tail_mid = make_empty("TailMid", tail_root, (0.0, 0.32, -0.10))
    tail_tip = make_empty("TailTip", tail_mid, (0.0, 0.34, -0.06))

    nodes = {
        "Turntable": turntable,
        "Pelvis": pelvis,
        "Spine": spine,
        "Chest": chest,
        "Neck": neck,
        "Head": head,
        "Halo": halo,
        "Shoulder.L": sh_l,
        "Elbow.L": el_l,
        "Hand.L": hand_l,
        "Shoulder.R": sh_r,
        "Elbow.R": el_r,
        "Hand.R": hand_r,
        "Hip.L": hip_l,
        "Knee.L": knee_l,
        "Ankle.L": ankle_l,
        "Hip.R": hip_r,
        "Knee.R": knee_r,
        "Ankle.R": ankle_r,
        "BackAppendage": back_root,
        "BackAppendage.L": back_l,
        "BackAppendage.R": back_r,
        "TailRoot": tail_root,
        "TailMid": tail_mid,
        "TailTip": tail_tip,
        "_dims": {
            "pelvis_z": pelvis_z,
            "torso_h": torso_h,
            "thigh_l": thigh_l,
            "shin_l": shin_l,
            "uarm_l": uarm_l,
            "farm_l": farm_l,
        },
    }
    return nodes


# ==============================================================================
# 6 BESPOKE SOVEREIGN 3D CHARACTER SCULPTURES (1:1 WITH PRODUCTION SHEETS)
# ==============================================================================
def build_hero_solar(nodes):
    """1. AURÉLIO VANCE — Arconte Neuro-Solar (aurelio_vance.jpeg • 27-Bone Rig)."""
    d = nodes["_dims"]
    m_pearl = make_pbr_mat("SolarPearl", "#F6F9FC", metallic=0.22, roughness=0.24)
    m_plat = make_pbr_mat("SolarPlat", "#D6E2EE", metallic=0.42, roughness=0.24)
    m_gold = make_pbr_mat("SolarGold", "#F5C54A", metallic=0.68, roughness=0.22)
    m_under = make_pbr_mat("SolarUnder", "#2A394D", metallic=0.28, roughness=0.48)
    m_cyan = make_pbr_mat("SolarCyan", "#28F0FF", metallic=0.1, roughness=0.12, emission_hex="#00E5FF", emission_strength=4.2)
    m_cape = make_pbr_mat("SolarCape", "#6DF5FF", metallic=0.12, roughness=0.18, emission_hex="#38E8FF", emission_strength=1.25, alpha=0.68)
    m_skin = make_pbr_mat("SolarFace", "#E4ECF5", metallic=0.22, roughness=0.30)

    # Pelvis & segmented abdomen with cyan synaptic filaments
    add_beveled_plate("PelvisCore", nodes["Pelvis"], m_under, (0.28, 0.20, 0.18), (0, 0, 0.02), taper_bot=0.78, bevel=0.02)
    add_beveled_plate("BeltGold", nodes["Pelvis"], m_gold, (0.31, 0.22, 0.06), (0, -0.01, 0.09), bevel=0.012)
    add_beveled_plate("AbdomenArmor", nodes["Spine"], m_plat, (0.26, 0.19, 0.22), (0, -0.01, 0.08), taper_top=1.12, bevel=0.018)
    for sx in (-0.08, 0.08):
        add_beveled_plate(f"AbFilament_{sx}", nodes["Spine"], m_cyan, (0.024, 0.03, 0.18), (sx, -0.10, 0.08), bevel=0.005)

    # Sculpted pearl-platinum & gold cuirass + central diamond cyan core
    add_beveled_plate("ChestPlate", nodes["Chest"], m_pearl, (0.42, 0.26, 0.34), (0, -0.01, 0.05), taper_top=1.12, taper_bot=0.78, bevel=0.03)
    add_beveled_plate("ChestGoldTrim", nodes["Chest"], m_gold, (0.45, 0.24, 0.08), (0, -0.03, 0.17), taper_bot=0.88, bevel=0.014)
    add_ellipsoid("ChestCoreBack", nodes["Chest"], m_gold, (0, -0.145, 0.07), (0.075, 0.035, 0.105), subdiv=0)
    add_ellipsoid("ChestCoreCyan", nodes["Chest"], m_cyan, (0, -0.16, 0.07), (0.052, 0.03, 0.082), subdiv=0)

    # Silver-pearl noble head + glowing cyan eyes + levitating Noospheric Crown
    add_tapered_limb("NeckCyl", nodes["Neck"], m_under, 0.065, 0.075, 0.12, (0, 0, 0.06), subdiv=1)
    add_ellipsoid("HeadSculpt", nodes["Head"], m_skin, (0, 0, 0.11), (0.105, 0.12, 0.145), subdiv=1)
    add_beveled_plate("BrowCrest", nodes["Head"], m_gold, (0.12, 0.08, 0.045), (0, -0.07, 0.19), bevel=0.01)
    for sx in (-0.038, 0.038):
        add_ellipsoid(f"Eye_{sx}", nodes["Head"], m_cyan, (sx, -0.108, 0.12), (0.020, 0.014, 0.010), subdiv=0)

    # Floating Golden Noospheric Crown Halo with central cyan diadem crystal
    add_torus_ring("CrownRing", nodes["Halo"], m_gold, 0.175, 0.022, (0, 0, 0.03), (math.radians(8), 0, 0))
    add_torus_ring("CrownGlow", nodes["Halo"], m_cyan, 0.152, 0.010, (0, 0, 0.03), (math.radians(8), 0, 0))
    add_ellipsoid("CrownGem", nodes["Halo"], m_cyan, (0, -0.175, 0.08), (0.034, 0.024, 0.062), subdiv=0)
    for sx in (-0.11, 0.11):
        add_beveled_plate(f"CrownPeak_{sx}", nodes["Halo"], m_gold, (0.03, 0.025, 0.065), (sx, -0.12, 0.065), bevel=0.006)

    # Sculpted arms (pauldrons, upper arm, forearm gauntlet with cyan orb, open hand)
    for side, sgn in (("L", 1.0), ("R", -1.0)):
        sh, el, hd = nodes[f"Shoulder.{side}"], nodes[f"Elbow.{side}"], nodes[f"Hand.{side}"]
        add_ellipsoid(f"Pauldron_{side}", sh, m_pearl, (sgn * 0.03, 0, 0.04), (0.135, 0.125, 0.105), (0, sgn * 0.25, 0), subdiv=1)
        add_torus_ring(f"PauldronTrim_{side}", sh, m_gold, 0.115, 0.018, (sgn * 0.03, 0, 0.03), (0, sgn * 0.35, 0))
        add_ellipsoid(f"PauldronGem_{side}", sh, m_cyan, (sgn * 0.09, -0.05, 0.04), (0.032, 0.032, 0.032), subdiv=0)
        add_tapered_limb(f"UpperArm_{side}", sh, m_under, 0.072, 0.058, d["uarm_l"], (0.02 * sgn, 0, 0))
        add_tapered_limb(f"BicepPlate_{side}", sh, m_plat, 0.080, 0.064, d["uarm_l"] * 0.65, (0.025 * sgn, -0.01, -0.04))
        add_ellipsoid(f"ElbowGuard_{side}", el, m_gold, (0, 0.01, 0), (0.065, 0.065, 0.065), subdiv=0)
        add_tapered_limb(f"Forearm_{side}", el, m_pearl, 0.068, 0.052, d["farm_l"], (0, 0, 0))
        add_ellipsoid(f"GauntletGlow_{side}", el, m_cyan, (sgn * 0.04, -0.03, -d["farm_l"] * 0.55), (0.025, 0.025, 0.048), subdiv=0)
        add_ellipsoid(f"Hand_{side}", hd, m_gold, (0, -0.01, -0.03), (0.048, 0.042, 0.062), subdiv=0)

    # Anatomical sculpted legs (pearl-platinum thigh + gold knee & greave — ZERO stick legs!)
    for side, sgn in (("L", 1.0), ("R", -1.0)):
        hp, kn, ak = nodes[f"Hip.{side}"], nodes[f"Knee.{side}"], nodes[f"Ankle.{side}"]
        add_tapered_limb(f"Thigh_{side}", hp, m_pearl, 0.105, 0.078, d["thigh_l"], (0, 0, 0), scale_xy=(0.95, 1.08))
        add_beveled_plate(f"ThighTrim_{side}", hp, m_gold, (0.045, 0.03, d["thigh_l"] * 0.68), (sgn * 0.06, -0.05, -d["thigh_l"] * 0.48), bevel=0.008)
        add_ellipsoid(f"KneeCap_{side}", kn, m_gold, (0, -0.055, 0.01), (0.072, 0.068, 0.080), subdiv=0)
        add_tapered_limb(f"Greave_{side}", kn, m_plat, 0.082, 0.058, d["shin_l"], (0, 0, 0), scale_xy=(0.94, 1.08))
        add_beveled_plate(f"ShinGold_{side}", kn, m_gold, (0.062, 0.042, d["shin_l"] * 0.72), (0, -0.055, -d["shin_l"] * 0.48), bevel=0.01)
        add_beveled_plate(f"Boot_{side}", ak, m_pearl, (0.095, 0.19, 0.075), (0, -0.045, -0.02), taper_top=0.82, bevel=0.016)
        add_beveled_plate(f"BootGoldToe_{side}", ak, m_gold, (0.088, 0.09, 0.055), (0, -0.10, -0.03), bevel=0.012)

    # Split Translucent Photonic Cape (L & R wings with golden hem trim!)
    for side, sgn in (("L", 1.0), ("R", -1.0)):
        bk = nodes[f"BackAppendage.{side}"]
        add_cloth_panel(f"PhotonicCape_{side}", bk, m_cape, 0.24, 0.44, 1.24, curve_y=0.26, loc=(sgn * 0.04, 0.02, 0.04), rot=(0.08, -sgn * 0.14, 0))
        add_curve_tube(
            f"CapeGoldRim_{side}",
            bk,
            m_gold,
            [(sgn * 0.14, 0.03, 0.02), (sgn * 0.25, 0.14, -0.60), (sgn * 0.30, 0.28, -1.20)],
            [0.014, 0.014, 0.012],
        )


def build_hero_axiom(nodes):
    """2. AXIOM-0 — O Demiurgo de Silício (AXIOM_0.jpeg • 27-Bone Rig)."""
    d = nodes["_dims"]
    m_chrome = make_pbr_mat("AxiomChrome", "#DCE8F4", metallic=0.56, roughness=0.20)
    m_steel = make_pbr_mat("AxiomSteel", "#768AA6", metallic=0.58, roughness=0.28)
    m_dark = make_pbr_mat("AxiomDark", "#212D3D", metallic=0.45, roughness=0.40)
    m_cyan = make_pbr_mat("AxiomCyan", "#40F2FF", metallic=0.1, roughness=0.10, emission_hex="#00E5FF", emission_strength=4.6)

    # Segmented mechanical pelvis & hydraulic spine
    add_beveled_plate("PelvisMech", nodes["Pelvis"], m_dark, (0.30, 0.22, 0.18), (0, 0, 0.02), taper_bot=0.76, bevel=0.02)
    add_beveled_plate("PelvisArmor", nodes["Pelvis"], m_chrome, (0.24, 0.24, 0.14), (0, -0.02, 0.03), taper_bot=0.7, bevel=0.016)
    add_beveled_plate("SpineHydr", nodes["Spine"], m_dark, (0.26, 0.20, 0.24), (0, 0, 0.08), bevel=0.015)
    add_beveled_plate("ChestArmor", nodes["Chest"], m_chrome, (0.46, 0.30, 0.36), (0, -0.01, 0.05), taper_top=1.10, taper_bot=0.78, bevel=0.028)
    add_beveled_plate("ChestCollar", nodes["Chest"], m_steel, (0.36, 0.28, 0.10), (0, 0, 0.22), bevel=0.016)
    # Glowing Spherical Singularity Core in chest!
    add_torus_ring("CoreBezel", nodes["Chest"], m_dark, 0.095, 0.022, (0, -0.155, 0.07), (math.radians(90), 0, 0))
    add_ellipsoid("CoreSingularity", nodes["Chest"], m_cyan, (0, -0.16, 0.07), (0.078, 0.055, 0.078), subdiv=1)

    # Angular helmet + horizontal optical cyan visor + 4D Tesseract Halo
    add_tapered_limb("NeckMech", nodes["Neck"], m_dark, 0.07, 0.08, 0.11, (0, 0, 0.05))
    add_beveled_plate("Helmet", nodes["Head"], m_chrome, (0.20, 0.24, 0.26), (0, 0, 0.12), taper_top=0.84, taper_bot=0.80, bevel=0.032)
    add_beveled_plate("Visor", nodes["Head"], m_cyan, (0.165, 0.04, 0.048), (0, -0.118, 0.13), bevel=0.008)

    # 4D Tesseract Cube Wireframe + Gimbal Halo Rings
    add_torus_ring("HaloEq", nodes["Halo"], m_cyan, 0.22, 0.016, (0, 0, 0.04), (math.radians(16), 0, 0))
    add_torus_ring("HaloMerid", nodes["Halo"], m_cyan, 0.165, 0.013, (0, 0, 0.04), (math.radians(78), math.radians(24), 0))
    add_beveled_plate("TesseractCore", nodes["Halo"], m_cyan, (0.11, 0.11, 0.11), (0, 0, 0.04), (0.6, 0.7, 0.4), bevel=0.01)

    # Heavy angular pauldrons & mechanical 3-segment arms with forearm emitters
    for side, sgn in (("L", 1.0), ("R", -1.0)):
        sh, el, hd = nodes[f"Shoulder.{side}"], nodes[f"Elbow.{side}"], nodes[f"Hand.{side}"]
        add_beveled_plate(f"Pauldron_{side}", sh, m_chrome, (0.22, 0.24, 0.19), (sgn * 0.04, 0, 0.04), (0, sgn * 0.22, 0), taper_top=0.82, bevel=0.022)
        add_tapered_limb(f"UArm_{side}", sh, m_dark, 0.076, 0.062, d["uarm_l"], (sgn * 0.02, 0, 0))
        add_beveled_plate(f"UArmPlate_{side}", sh, m_steel, (0.12, 0.13, d["uarm_l"] * 0.58), (sgn * 0.04, 0, -d["uarm_l"] * 0.42), bevel=0.014)
        add_ellipsoid(f"Elbow_{side}", el, m_steel, (0, 0, 0), (0.072, 0.072, 0.072), subdiv=0)
        add_beveled_plate(f"FArm_{side}", el, m_chrome, (0.12, 0.13, d["farm_l"] * 0.85), (0, 0, -d["farm_l"] * 0.45), taper_bot=0.78, bevel=0.016)
        add_beveled_plate(f"FArmGlow_{side}", el, m_cyan, (0.025, 0.04, d["farm_l"] * 0.55), (sgn * 0.06, -0.03, -d["farm_l"] * 0.48), bevel=0.005)
        add_beveled_plate(f"Hand_{side}", hd, m_dark, (0.09, 0.09, 0.10), (0, 0, -0.03), bevel=0.012)

    # Heavy robotic legs + split mechanical feet
    for side, sgn in (("L", 1.0), ("R", -1.0)):
        hp, kn, ak = nodes[f"Hip.{side}"], nodes[f"Knee.{side}"], nodes[f"Ankle.{side}"]
        add_beveled_plate(f"Thigh_{side}", hp, m_chrome, (0.17, 0.20, d["thigh_l"] * 0.90), (0, 0, -d["thigh_l"] * 0.46), taper_bot=0.78, bevel=0.022)
        add_beveled_plate(f"Knee_{side}", kn, m_steel, (0.14, 0.15, 0.14), (0, -0.04, 0), bevel=0.016)
        add_beveled_plate(f"Shin_{side}", kn, m_chrome, (0.15, 0.18, d["shin_l"] * 0.88), (0, 0.01, -d["shin_l"] * 0.48), taper_bot=0.72, bevel=0.020)
        add_beveled_plate(f"Foot_{side}", ak, m_steel, (0.12, 0.22, 0.08), (0, -0.05, -0.02), bevel=0.014)

    # 4 Dorsal Quantum Radiator Wings (2 upper + 2 lower per side sweeping downward-outward like a quantum cloak!)
    for side, sgn in (("L", 1.0), ("R", -1.0)):
        bk = nodes[f"BackAppendage.{side}"]
        for idx, (ang_y, ang_x, length, z_off) in enumerate([(0.92, 0.22, 1.06, 0.06), (1.18, 0.30, 0.90, -0.08)]):
            w_rot = (ang_x, sgn * ang_y, sgn * 0.22)
            add_blade_wing(f"RadWing_{side}_{idx}", bk, m_chrome, length * sgn, 0.18, 0.045, (sgn * 0.04, 0.06, z_off), w_rot)
            add_blade_wing(f"RadSlit_{side}_{idx}", bk, m_cyan, length * 0.86 * sgn, 0.065, 0.052, (sgn * 0.05, 0.05, z_off), w_rot)


def build_hero_cyborg(nodes):
    """3. VALÉRIA KROSS — Cromo-Valquíria (Cromo_Valquíria.jpeg • 27-Bone Rig)."""
    d = nodes["_dims"]
    m_chrome = make_pbr_mat("CybChrome", "#D2DCE8", metallic=0.58, roughness=0.22)
    m_gun = make_pbr_mat("CybGun", "#384252", metallic=0.48, roughness=0.34)
    m_crimson = make_pbr_mat("CybCrimson", "#FF2A58", metallic=0.25, roughness=0.18, emission_hex="#FF2052", emission_strength=3.6)
    m_fire = make_pbr_mat("CybFire", "#FF9922", metallic=0.05, roughness=0.12, emission_hex="#FF6A14", emission_strength=5.2)

    # Sleek biomechanical armored silhouette + Thermo-Nuclear Heart Reactor + Hip Thrusters
    add_beveled_plate("PelvisCyb", nodes["Pelvis"], m_gun, (0.25, 0.19, 0.17), (0, 0, 0.02), taper_bot=0.74, bevel=0.022)
    add_beveled_plate("AbdomenCyb", nodes["Spine"], m_gun, (0.22, 0.17, 0.23), (0, 0, 0.08), taper_top=1.15, bevel=0.018)
    for z_rib in (0.04, 0.11):
        add_beveled_plate(f"AbGlow_{z_rib}", nodes["Spine"], m_crimson, (0.14, 0.04, 0.022), (0, -0.09, z_rib), bevel=0.005)
    add_beveled_plate("ChestCyb", nodes["Chest"], m_chrome, (0.37, 0.25, 0.32), (0, -0.01, 0.05), taper_top=1.08, taper_bot=0.72, bevel=0.032)
    add_torus_ring("HeartRing", nodes["Chest"], m_gun, 0.085, 0.018, (0, -0.135, 0.07), (math.radians(90), 0, 0))
    add_ellipsoid("HeartReactor", nodes["Chest"], m_fire, (0, -0.14, 0.07), (0.068, 0.045, 0.068), subdiv=1)

    # Conical Hip Thermal Thrusters + Blazing Orange Jet Plumes!
    for side, sgn in (("L", 1.0), ("R", -1.0)):
        add_tapered_limb(f"HipJetPod_{side}", nodes["Pelvis"], m_gun, 0.055, 0.038, 0.18, (sgn * 0.19, 0.09, 0.05), (0.35, -sgn * 0.26, 0))
        add_tapered_limb(f"HipJetFlame_{side}", nodes["Pelvis"], m_fire, 0.046, 0.006, 0.34, (sgn * 0.23, 0.15, -0.06), (0.35, -sgn * 0.26, 0))
        add_tapered_limb(f"BackJetPod_{side}", nodes["Chest"], m_gun, 0.06, 0.042, 0.22, (sgn * 0.12, 0.17, 0.04), (0.48, -sgn * 0.22, 0))
        add_tapered_limb(f"BackJetFlame_{side}", nodes["Chest"], m_fire, 0.055, 0.008, 0.46, (sgn * 0.16, 0.26, -0.10), (0.48, -sgn * 0.22, 0))

    # Winged Valkyrie Helmet + Crimson V-Visor
    add_tapered_limb("NeckCyb", nodes["Neck"], m_gun, 0.058, 0.066, 0.11, (0, 0, 0.05))
    add_ellipsoid("HelmCyb", nodes["Head"], m_chrome, (0, 0, 0.11), (0.105, 0.122, 0.142), subdiv=1)
    add_beveled_plate("VisorCyb", nodes["Head"], m_crimson, (0.135, 0.04, 0.045), (0, -0.108, 0.11), bevel=0.008)
    for sx in (-1.0, 1.0):
        add_blade_wing(f"HelmWing_{sx}", nodes["Head"], m_chrome, sx * 0.15, 0.055, 0.018, (sx * 0.09, 0.01, 0.16), (0.1, -sx * 0.95, 0))

    # Arms + Dual Forearm Twin Rotary Cannons!
    for side, sgn in (("L", 1.0), ("R", -1.0)):
        sh, el, hd = nodes[f"Shoulder.{side}"], nodes[f"Elbow.{side}"], nodes[f"Hand.{side}"]
        add_ellipsoid(f"Pauldron_{side}", sh, m_chrome, (sgn * 0.03, 0, 0.03), (0.12, 0.115, 0.095), (0, sgn * 0.24, 0), subdiv=1)
        add_ellipsoid(f"PauldronLed_{side}", sh, m_crimson, (sgn * 0.08, -0.05, 0.03), (0.028, 0.028, 0.028), subdiv=0)
        add_tapered_limb(f"UArm_{side}", sh, m_gun, 0.062, 0.052, d["uarm_l"], (sgn * 0.02, 0, 0))
        add_tapered_limb(f"FArm_{side}", el, m_chrome, 0.062, 0.048, d["farm_l"], (0, 0, 0))
        # Twin forearm-mounted cannons extending past wrist
        for cy_off in (-0.026, 0.026):
            add_tapered_limb(f"Cannon_{side}_{cy_off}", el, m_gun, 0.024, 0.020, 0.42, (sgn * 0.055, cy_off, -0.04), subdiv=0)
            add_ellipsoid(f"Muzzle_{side}_{cy_off}", el, m_crimson, (sgn * 0.055, cy_off, -0.46), (0.020, 0.020, 0.025), subdiv=0)
        add_ellipsoid(f"Hand_{side}", hd, m_gun, (0, 0, -0.02), (0.042, 0.04, 0.052), subdiv=0)

    # Chrome armored legs + articulated combat boots
    for side, sgn in (("L", 1.0), ("R", -1.0)):
        hp, kn, ak = nodes[f"Hip.{side}"], nodes[f"Knee.{side}"], nodes[f"Ankle.{side}"]
        add_tapered_limb(f"Thigh_{side}", hp, m_chrome, 0.098, 0.072, d["thigh_l"], (0, 0, 0))
        add_ellipsoid(f"Knee_{side}", kn, m_gun, (0, -0.048, 0), (0.065, 0.060, 0.072), subdiv=0)
        add_tapered_limb(f"Greave_{side}", kn, m_chrome, 0.076, 0.052, d["shin_l"], (0, 0, 0))
        add_beveled_plate(f"Boot_{side}", ak, m_gun, (0.088, 0.17, 0.07), (0, -0.04, -0.02), bevel=0.014)

    # 6 Biomechanical Valkyrie Dorsal Wing-Blades (3 per side with crimson glowing edges!)
    for side, sgn in (("L", 1.0), ("R", -1.0)):
        bk = nodes[f"BackAppendage.{side}"]
        for idx, (ang_y, length, z_off) in enumerate([(0.68, 0.92, 0.12), (0.34, 0.78, 0.03), (-0.02, 0.62, -0.06)]):
            rot = (-0.18, -sgn * ang_y, -sgn * 0.22)
            add_blade_wing(f"ValkBlade_{side}_{idx}", bk, m_chrome, sgn * length, 0.15, 0.032, (sgn * 0.04, 0.04, z_off), rot)
            add_blade_wing(f"ValkEdge_{side}_{idx}", bk, m_crimson, sgn * length * 0.92, 0.052, 0.038, (sgn * 0.06, 0.035, z_off - 0.03), rot)


def build_hero_gaia(nodes):
    """4. KRAG'MORA — Titã Simbiótico da Terra Viva (krag_mora.jpeg • 27-Bone Rig)."""
    d = nodes["_dims"]
    m_ivory = make_pbr_mat("GaiaIvory", "#D9CFAF", metallic=0.08, roughness=0.58)
    m_bone = make_pbr_mat("GaiaBone", "#8E8465", metallic=0.10, roughness=0.65)
    m_chitin = make_pbr_mat("GaiaChitin", "#1E6B47", metallic=0.22, roughness=0.42)
    m_emerald = make_pbr_mat("GaiaEmerald", "#18E88A", metallic=0.12, roughness=0.20, emission_hex="#10E880", emission_strength=3.4)
    m_amber = make_pbr_mat("GaiaAmber", "#F59E0B", metallic=0.15, roughness=0.22, emission_hex="#FFB020", emission_strength=3.6)

    # Heavy osteoderm titan pelvis, amber abdominal plates & massive emerald chitin cuirass
    add_beveled_plate("PelvisTitan", nodes["Pelvis"], m_chitin, (0.36, 0.28, 0.22), (0, 0, 0.02), taper_bot=0.80, bevel=0.03)
    add_beveled_plate("AbPlates", nodes["Spine"], m_amber, (0.28, 0.23, 0.25), (0, -0.02, 0.08), taper_top=1.10, bevel=0.025)
    add_beveled_plate("ChestChitin", nodes["Chest"], m_chitin, (0.54, 0.36, 0.40), (0, -0.01, 0.05), taper_top=1.12, taper_bot=0.78, bevel=0.04)
    add_ellipsoid("SymbioticCore", nodes["Chest"], m_amber, (0, -0.195, 0.07), (0.085, 0.055, 0.11), subdiv=1)
    # Dorsal chitin spine plates
    for z_sp in (-0.06, 0.06, 0.18):
        add_beveled_plate(f"BackSpine_{z_sp}", nodes["Chest"], m_ivory, (0.12, 0.10, 0.10), (0, 0.20, z_sp), (0.35, 0, 0), bevel=0.015)

    # Draconic Ivory Skull + Fanged Jaw + Swept Bio-Emerald Horns!
    add_tapered_limb("NeckTitan", nodes["Neck"], m_bone, 0.11, 0.13, 0.14, (0, -0.02, 0.06))
    add_beveled_plate("DragonSkull", nodes["Head"], m_ivory, (0.22, 0.32, 0.22), (0, -0.05, 0.11), taper_top=0.85, bevel=0.032)
    add_beveled_plate("DragonJaw", nodes["Head"], m_bone, (0.17, 0.26, 0.10), (0, -0.07, 0.01), bevel=0.02)
    for sx in (-1.0, 1.0):
        add_ellipsoid(f"DragonEye_{sx}", nodes["Head"], m_emerald, (sx * 0.085, -0.16, 0.14), (0.026, 0.022, 0.018), subdiv=0)
        add_curve_tube(
            f"Horn_{sx}",
            nodes["Head"],
            m_emerald,
            [(sx * 0.08, 0.02, 0.18), (sx * 0.18, 0.08, 0.32), (sx * 0.24, 0.02, 0.46)],
            [0.042, 0.028, 0.010],
        )

    # Ancestral Bone Pauldrons & Muscular Scaled Arms with Emerald Gauntlets & 3 Claws
    for side, sgn in (("L", 1.0), ("R", -1.0)):
        sh, el, hd = nodes[f"Shoulder.{side}"], nodes[f"Elbow.{side}"], nodes[f"Hand.{side}"]
        add_beveled_plate(f"Pauldron_{side}", sh, m_ivory, (0.26, 0.26, 0.22), (sgn * 0.05, 0, 0.06), (0, sgn * 0.28, 0), taper_top=0.72, bevel=0.03)
        add_ellipsoid(f"PauldronGem_{side}", sh, m_emerald, (sgn * 0.12, -0.08, 0.06), (0.045, 0.042, 0.048), subdiv=0)
        add_tapered_limb(f"UArm_{side}", sh, m_ivory, 0.105, 0.088, d["uarm_l"], (sgn * 0.03, 0, 0))
        add_tapered_limb(f"FArm_{side}", el, m_chitin, 0.098, 0.078, d["farm_l"], (0, 0, 0))
        add_beveled_plate(f"Bracer_{side}", el, m_emerald, (0.06, 0.06, d["farm_l"] * 0.55), (sgn * 0.06, -0.04, -d["farm_l"] * 0.5), bevel=0.012)
        add_ellipsoid(f"Hand_{side}", hd, m_ivory, (0, -0.02, -0.03), (0.075, 0.07, 0.08), subdiv=0)
        for c_off in (-0.04, 0.0, 0.04):
            add_tapered_limb(f"Claw_{side}_{c_off}", hd, m_emerald, 0.018, 0.004, 0.12, (c_off, -0.05, -0.06), (-0.3, 0, 0), subdiv=0)

    # Massive Osteoderm Legs + Knee Spurs + 3 Emerald Talons
    for side, sgn in (("L", 1.0), ("R", -1.0)):
        hp, kn, ak = nodes[f"Hip.{side}"], nodes[f"Knee.{side}"], nodes[f"Ankle.{side}"]
        add_tapered_limb(f"Thigh_{side}", hp, m_ivory, 0.145, 0.110, d["thigh_l"], (0, 0, 0))
        add_beveled_plate(f"KneeHorn_{side}", kn, m_chitin, (0.12, 0.14, 0.14), (0, -0.06, 0.02), bevel=0.02)
        add_tapered_limb(f"Shin_{side}", kn, m_ivory, 0.115, 0.085, d["shin_l"], (0, 0, 0))
        add_beveled_plate(f"Foot_{side}", ak, m_bone, (0.15, 0.24, 0.09), (0, -0.05, -0.02), bevel=0.018)
        for c_off in (-0.05, 0.0, 0.05):
            add_tapered_limb(f"FootClaw_{side}_{c_off}", ak, m_emerald, 0.02, 0.005, 0.11, (c_off, -0.15, -0.04), (-1.35, 0, 0), subdiv=0)

    # Articulated Serrated Reptilian S-Tail (3 linked hierarchical segments: TailRoot -> TailMid -> TailTip!)
    add_curve_tube("TailSeg0", nodes["TailRoot"], m_ivory, [(0, 0, 0), (0, 0.18, -0.06), (0, 0.34, -0.11)], [0.13, 0.105, 0.088])
    add_curve_tube("TailSeg1", nodes["TailMid"], m_bone, [(0, 0, 0), (0, 0.18, -0.04), (0, 0.36, -0.06)], [0.086, 0.068, 0.050])
    add_curve_tube("TailSeg2", nodes["TailTip"], m_ivory, [(0, 0, 0), (0, 0.18, 0.02), (0, 0.34, 0.06)], [0.048, 0.030, 0.010])


def build_hero_virus(nodes):
    """5. NYX-PHAGE — Enxame Consciente Phage-Omega (Nyx_Phage.jpeg • 37-Bone Rig)."""
    d = nodes["_dims"]
    m_obs = make_pbr_mat("NyxObsidian", "#3D3154", metallic=0.38, roughness=0.28)
    m_capsid = make_pbr_mat("NyxCapsid", "#7B5CA0", metallic=0.48, roughness=0.24)
    m_magenta = make_pbr_mat("NyxMagenta", "#FF38B8", metallic=0.15, roughness=0.14, emission_hex="#EC4899", emission_strength=4.2)
    m_cyan = make_pbr_mat("NyxCyan", "#32F5E8", metallic=0.12, roughness=0.12, emission_hex="#22E8DC", emission_strength=4.5)

    # Bio-capsid obsidian pelvis & chest with Translucent DNA Double-Helix Chamber!
    add_beveled_plate("PelvisNyx", nodes["Pelvis"], m_obs, (0.26, 0.20, 0.18), (0, 0, 0.02), taper_bot=0.76, bevel=0.024)
    add_beveled_plate("SpineNyx", nodes["Spine"], m_obs, (0.24, 0.18, 0.22), (0, 0, 0.08), bevel=0.02)
    add_beveled_plate("ChestNyx", nodes["Chest"], m_capsid, (0.40, 0.26, 0.34), (0, -0.01, 0.05), taper_top=1.10, taper_bot=0.78, bevel=0.03)
    # Recessed translucent DNA chamber + intertwined Cyan & Magenta DNA Double Helix!
    add_beveled_plate("DnaChamber", nodes["Chest"], m_obs, (0.12, 0.06, 0.26), (0, -0.135, 0.05), bevel=0.012)
    dna_pts_a, dna_pts_b = [], []
    for k in range(9):
        t = k / 8.0
        z = -0.06 + t * 0.22
        ang = t * 2.4 * math.pi
        dna_pts_a.append((math.sin(ang) * 0.038, -0.155, z))
        dna_pts_b.append((-math.sin(ang) * 0.038, -0.155, z))
    add_curve_tube("DnaStrandCyan", nodes["Chest"], m_cyan, dna_pts_a, [0.011] * 9)
    add_curve_tube("DnaStrandMag", nodes["Chest"], m_magenta, dna_pts_b, [0.011] * 9)

    # Prismatic Diamond Helmet + Glowing Turquoise V-Visor
    add_tapered_limb("NeckNyx", nodes["Neck"], m_obs, 0.06, 0.07, 0.11, (0, 0, 0.05))
    add_beveled_plate("HelmDiamond", nodes["Head"], m_capsid, (0.20, 0.24, 0.27), (0, 0, 0.12), taper_top=0.68, taper_bot=0.74, bevel=0.035)
    add_beveled_plate("VisorV", nodes["Head"], m_cyan, (0.14, 0.04, 0.11), (0, -0.115, 0.11), taper_bot=0.28, bevel=0.01)

    # Faceted Pauldrons with Magenta Nodes + Agile Vascular Limbs
    for side, sgn in (("L", 1.0), ("R", -1.0)):
        sh, el, hd = nodes[f"Shoulder.{side}"], nodes[f"Elbow.{side}"], nodes[f"Hand.{side}"]
        add_beveled_plate(f"Pauldron_{side}", sh, m_capsid, (0.20, 0.20, 0.16), (sgn * 0.03, 0, 0.04), (0, sgn * 0.30, 0), taper_top=0.70, bevel=0.022)
        add_ellipsoid(f"PauldronNode_{side}", sh, m_magenta, (sgn * 0.09, -0.06, 0.04), (0.035, 0.035, 0.035), subdiv=0)
        add_tapered_limb(f"UArm_{side}", sh, m_obs, 0.066, 0.054, d["uarm_l"], (sgn * 0.02, 0, 0))
        add_tapered_limb(f"FArm_{side}", el, m_capsid, 0.062, 0.048, d["farm_l"], (0, 0, 0))
        add_ellipsoid(f"FArmVein_{side}", el, m_cyan, (sgn * 0.04, -0.03, -d["farm_l"] * 0.5), (0.020, 0.022, 0.055), subdiv=0)
        add_ellipsoid(f"Hand_{side}", hd, m_obs, (0, 0, -0.03), (0.045, 0.042, 0.06), subdiv=0)

    for side, sgn in (("L", 1.0), ("R", -1.0)):
        hp, kn, ak = nodes[f"Hip.{side}"], nodes[f"Knee.{side}"], nodes[f"Ankle.{side}"]
        add_tapered_limb(f"Thigh_{side}", hp, m_obs, 0.096, 0.072, d["thigh_l"], (0, 0, 0))
        add_ellipsoid(f"KneeMag_{side}", kn, m_magenta, (0, -0.052, 0), (0.058, 0.054, 0.066), subdiv=0)
        add_tapered_limb(f"Shin_{side}", kn, m_capsid, 0.074, 0.054, d["shin_l"], (0, 0, 0))
        add_beveled_plate(f"Boot_{side}", ak, m_obs, (0.088, 0.17, 0.07), (0, -0.04, -0.02), bevel=0.015)

    # 4 Sinuous Dorsal Synaptic S-Tentacles (UL, UR, LL, LR) ending in blazing magenta sickle tips!
    for side, sgn in (("L", 1.0), ("R", -1.0)):
        bk = nodes[f"BackAppendage.{side}"]
        # Upper tentacle sweeping up and curling outward
        pts_u = [
            (sgn * 0.02, 0.04, 0.05),
            (sgn * 0.24, 0.18, 0.26),
            (sgn * 0.52, 0.14, 0.38),
            (sgn * 0.64, 0.04, 0.22),
            (sgn * 0.56, -0.04, 0.08),
        ]
        add_curve_tube(f"TentacleU_{side}", bk, m_capsid, pts_u, [0.044, 0.038, 0.032, 0.024, 0.010])
        add_curve_tube(f"TentacleUGlow_{side}", bk, m_magenta, pts_u[2:], [0.034, 0.026, 0.012])
        # Lower tentacle sweeping wide & downward in S-curve
        pts_l = [
            (sgn * 0.02, 0.06, -0.08),
            (sgn * 0.26, 0.18, -0.22),
            (sgn * 0.56, 0.14, -0.44),
            (sgn * 0.62, 0.04, -0.72),
            (sgn * 0.44, -0.04, -0.88),
        ]
        add_curve_tube(f"TentacleL_{side}", bk, m_capsid, pts_l, [0.044, 0.038, 0.030, 0.022, 0.009])
        add_curve_tube(f"TentacleLGlow_{side}", bk, m_magenta, pts_l[2:], [0.032, 0.024, 0.011])


def build_hero_alien(nodes):
    """6. ZHA'KAEL — Hierarca Estelar de Veyr (Zha_Kael.jpeg • 24-Bone Rig)."""
    d = nodes["_dims"]
    m_indigo = make_pbr_mat("VeyrIndigo", "#523D80", metallic=0.45, roughness=0.26)
    m_chrome = make_pbr_mat("VeyrChrome", "#BFC6E6", metallic=0.56, roughness=0.22)
    m_robe = make_pbr_mat("VeyrRobe", "#4C2566", metallic=0.18, roughness=0.45)
    m_cyan = make_pbr_mat("VeyrCyan", "#38F2FF", metallic=0.1, roughness=0.12, emission_hex="#22E5FF", emission_strength=4.6)
    m_mag = make_pbr_mat("VeyrMag", "#E879F9", metallic=0.1, roughness=0.12, emission_hex="#D946EF", emission_strength=4.8)

    # Tall regal chrome-indigo torso + blazing Neutron-Star chest core + ceremonial tabard
    add_beveled_plate("PelvisVeyr", nodes["Pelvis"], m_indigo, (0.25, 0.19, 0.18), (0, 0, 0.02), taper_bot=0.74, bevel=0.022)
    add_cloth_panel("FrontTabard", nodes["Pelvis"], m_robe, 0.22, 0.18, 0.62, curve_y=-0.06, loc=(0, -0.10, 0.06))
    add_beveled_plate("SpineVeyr", nodes["Spine"], m_indigo, (0.23, 0.18, 0.24), (0, 0, 0.08), bevel=0.02)
    add_beveled_plate("ChestVeyr", nodes["Chest"], m_indigo, (0.38, 0.25, 0.34), (0, -0.01, 0.05), taper_top=1.12, taper_bot=0.74, bevel=0.03)
    add_torus_ring("ChestFrame", nodes["Chest"], m_chrome, 0.095, 0.016, (0, -0.135, 0.07), (math.radians(90), 0, 0))
    add_ellipsoid("NeutronCore", nodes["Chest"], m_mag, (0, -0.145, 0.07), (0.072, 0.052, 0.072), subdiv=1)

    # Elongated Veyr Cranium + triple crest + glowing cyan oblique eyes
    add_tapered_limb("NeckVeyr", nodes["Neck"], m_indigo, 0.056, 0.068, 0.13, (0, 0, 0.06))
    add_ellipsoid("SkullVeyr", nodes["Head"], m_chrome, (0, 0.02, 0.13), (0.095, 0.155, 0.155), (0.22, 0, 0), subdiv=1)
    for sx in (-1.0, 1.0):
        add_ellipsoid(f"EyeVeyr_{sx}", nodes["Head"], m_cyan, (sx * 0.040, -0.108, 0.12), (0.024, 0.014, 0.012), (0, 0, sx * 0.3), subdiv=0)
        add_curve_tube(f"HeadFin_{sx}", nodes["Head"], m_chrome, [(sx * 0.06, 0.02, 0.18), (sx * 0.08, 0.08, 0.29)], [0.022, 0.008])

    # Triple Stellar Halo behind head/shoulders (`11h, 12h, 1h` neon cyan-violet pointers!)
    add_torus_ring("HaloOuter", nodes["Halo"], m_cyan, 0.28, 0.020, (0, 0.12, -0.08), (math.radians(90), 0, 0))
    add_torus_ring("HaloInner", nodes["Halo"], m_mag, 0.21, 0.012, (0, 0.12, -0.08), (math.radians(90), 0, 0))
    for ang_deg in (-30.0, 0.0, 30.0):
        a = math.radians(ang_deg)
        p0 = (math.sin(a) * 0.26, 0.12, -0.08 + math.cos(a) * 0.26)
        p1 = (math.sin(a) * 0.40, 0.12, -0.08 + math.cos(a) * 0.40)
        add_curve_tube(f"HaloPointer_{ang_deg}", nodes["Halo"], m_cyan, [p0, p1], [0.022, 0.006])

    # Floating Crescent Pauldrons (`Mag-Float L & R`) + Slender 4-Claw Psionic Arms
    for side, sgn in (("L", 1.0), ("R", -1.0)):
        sh, el, hd = nodes[f"Shoulder.{side}"], nodes[f"Elbow.{side}"], nodes[f"Hand.{side}"]
        add_curve_tube(
            f"CrescentPauldron_{side}",
            sh,
            m_chrome,
            [(sgn * 0.02, 0.0, 0.04), (sgn * 0.16, 0.02, 0.06), (sgn * 0.24, 0.03, 0.18), (sgn * 0.20, 0.02, 0.30)],
            [0.040, 0.048, 0.034, 0.008],
        )
        add_ellipsoid(f"PauldronGem_{side}", sh, m_cyan, (sgn * 0.14, -0.02, 0.06), (0.032, 0.030, 0.032), subdiv=0)
        add_tapered_limb(f"UArm_{side}", sh, m_indigo, 0.056, 0.045, d["uarm_l"], (sgn * 0.02, 0, 0))
        add_tapered_limb(f"FArm_{side}", el, m_chrome, 0.055, 0.042, d["farm_l"], (0, 0, 0))
        add_beveled_plate(f"BracerCyan_{side}", el, m_cyan, (0.028, 0.04, d["farm_l"] * 0.58), (sgn * 0.04, -0.03, -d["farm_l"] * 0.48), bevel=0.006)
        add_ellipsoid(f"Hand_{side}", hd, m_chrome, (0, 0, -0.03), (0.042, 0.038, 0.058), subdiv=0)

    # Digitigrade 4-segment legs hovering gracefully
    for side, sgn in (("L", 1.0), ("R", -1.0)):
        hp, kn, ak = nodes[f"Hip.{side}"], nodes[f"Knee.{side}"], nodes[f"Ankle.{side}"]
        add_tapered_limb(f"Thigh_{side}", hp, m_indigo, 0.088, 0.064, d["thigh_l"], (0, 0, 0))
        add_ellipsoid(f"Knee_{side}", kn, m_chrome, (0, -0.04, 0), (0.055, 0.052, 0.062), subdiv=0)
        add_tapered_limb(f"Shin_{side}", kn, m_indigo, 0.064, 0.042, d["shin_l"], (0, 0.03, 0))
        add_beveled_plate(f"Tarsus_{side}", ak, m_chrome, (0.075, 0.16, 0.06), (0, -0.04, -0.02), bevel=0.012)

    # Split Ceremonial Mantle with glowing cyan border trim
    for side, sgn in (("L", 1.0), ("R", -1.0)):
        bk = nodes[f"BackAppendage.{side}"]
        add_cloth_panel(f"Mantle_{side}", bk, m_robe, 0.25, 0.42, 1.18, curve_y=0.22, loc=(sgn * 0.04, 0.02, 0.04), rot=(0.06, -sgn * 0.12, 0))
        add_curve_tube(
            f"MantleTrim_{side}",
            bk,
            m_cyan,
            [(sgn * 0.14, 0.03, 0.02), (sgn * 0.24, 0.13, -0.58), (sgn * 0.24, 0.24, -1.16)],
            [0.014, 0.014, 0.012],
        )


HERO_BUILDERS = {
    "hero_solar": (build_hero_solar, "#00E5FF"),
    "hero_axiom": (build_hero_axiom, "#38BDF8"),
    "hero_cyborg": (build_hero_cyborg, "#FF3D71"),
    "hero_gaia": (build_hero_gaia, "#10B981"),
    "hero_virus": (build_hero_virus, "#EC4899"),
    "hero_alien": (build_hero_alien, "#A855F7"),
}


# ==============================================================================
# 15-COLUMN ANIMATION POSE SOLVER (IDLE + 6 WALK + 4 BUILD + 4 [Q] CAST)
# ==============================================================================
def apply_hero_pose(hero_id, nodes, pose_col):
    """
    Sets anatomically realistic 3D pose on the hierarchical node rig:
      Col 0      : Heroic Contrapposto Idle
      Cols 1..6  : 6-Frame Fluid Contrapposto Walk / Stride Cycle (zero foot-sliding!)
      Cols 7..10 : 4-Frame Dual-Arm Construction Choreography (alternating raised weaving arms!)
      Cols 11..14: 4-Frame Cinematic [Q] Power-Cast Choreography (Anticipation -> Surge -> Apex -> Recovery)
    """
    d = nodes["_dims"]
    base_z = d["pelvis_z"]
    is_hover = hero_id in ("hero_solar", "hero_axiom", "hero_cyborg", "hero_alien")
    is_titan = hero_id == "hero_gaia"

    # Reset all transforms cleanly
    for k, obj in nodes.items():
        if k.startswith("_") or k == "Turntable":
            continue
        obj.rotation_euler = (0.0, 0.0, 0.0)
    nodes["Pelvis"].location = (0.0, 0.0, base_z)
    nodes["Halo"].location = (0.0, 0.0, 0.32)

    if pose_col == 0:
        # IDLE — subtle heroic contrapposto stance
        # Exact Blender right-hand rule (character faces -Y, L is at +X, R is at -X):
        #  - Hanging limb (0,0,-1): rx < 0 swings FORWARD (-Y), rx > 0 swings BACKWARD (+Y)
        #  - Hanging limb (0,0,-1): ry < 0 flares toward +X (L outward!), ry > 0 flares toward -X (R outward!)
        #  - Upward torso (0,0,+1): rx > 0 leans FORWARD (-Y), rx < 0 arches BACKWARD (+Y)
        nodes["Pelvis"].location.z = base_z + (0.05 if is_hover else 0.0)
        nodes["Spine"].rotation_euler = (0.03, 0.0, 0.05)
        nodes["Shoulder.L"].rotation_euler = (-0.08, -0.16, 0.0)
        nodes["Elbow.L"].rotation_euler = (-0.26, 0.0, 0.0)
        nodes["Shoulder.R"].rotation_euler = (0.06, 0.16, 0.0)
        nodes["Elbow.R"].rotation_euler = (-0.22, 0.0, 0.0)
        nodes["Hip.L"].rotation_euler = (-0.08, -0.04, 0.0)
        nodes["Knee.L"].rotation_euler = (0.14, 0.0, 0.0)
        nodes["Hip.R"].rotation_euler = (0.08, 0.04, 0.0)
        nodes["Knee.R"].rotation_euler = (0.12, 0.0, 0.0)
        nodes["BackAppendage.L"].rotation_euler = (0.08, -0.06, 0.0)
        nodes["BackAppendage.R"].rotation_euler = (0.08, 0.06, 0.0)
        nodes["TailRoot"].rotation_euler = (0.0, 0.0, 0.18)
        nodes["TailMid"].rotation_euler = (0.0, 0.0, -0.26)
        nodes["TailTip"].rotation_euler = (0.0, 0.0, 0.22)
        return

    if 1 <= pose_col <= 6:
        # 6-FRAME FLUID CONTRAPPOSTO WALK / STRIDE CYCLE
        phase = ((pose_col - 1) / 6.0) * 2.0 * math.pi
        s = math.sin(phase)
        c = math.cos(phase)
        bob = abs(math.sin(phase)) * (0.045 if is_hover else 0.065)
        stride_amp = 0.44 if is_hover else (0.52 if is_titan else 0.56)
        arm_amp = 0.42 if is_hover else 0.54

        nodes["Pelvis"].location.z = base_z + (0.06 if is_hover else -0.02) + bob
        # Upward torso: +rx leans FORWARD toward -Y!
        nodes["Pelvis"].rotation_euler = (0.12, -s * 0.04, -s * 0.08)
        nodes["Spine"].rotation_euler = (0.06, s * 0.03, s * 0.16)
        nodes["Head"].rotation_euler = (-0.12, 0.0, -s * 0.08)
        nodes["Halo"].rotation_euler = (0.0, 0.0, phase)

        # Left leg (phase) & Right leg (phase + pi) with natural anatomical 3-joint flexion!
        # Hanging leg: -rx swings thigh FORWARD (-Y), +rx bends knee BACKWARD (+Y)!
        hip_l_x = -s * stride_amp
        knee_l_x = max(0.0, c) * 0.68 + 0.12
        hip_r_x = s * stride_amp
        knee_r_x = max(0.0, -c) * 0.68 + 0.12

        nodes["Hip.L"].rotation_euler = (hip_l_x, -0.03, 0.0)
        nodes["Knee.L"].rotation_euler = (knee_l_x, 0.0, 0.0)
        nodes["Ankle.L"].rotation_euler = (-hip_l_x * 0.35 - knee_l_x * 0.35, 0.0, 0.0)

        nodes["Hip.R"].rotation_euler = (hip_r_x, 0.03, 0.0)
        nodes["Knee.R"].rotation_euler = (knee_r_x, 0.0, 0.0)
        nodes["Ankle.R"].rotation_euler = (-hip_r_x * 0.35 - knee_r_x * 0.35, 0.0, 0.0)

        # Counter-phase arms (opposite to legs!) with natural FORWARD elbow bend (-rx)!
        nodes["Shoulder.L"].rotation_euler = (s * arm_amp, -0.15, 0.0)
        nodes["Elbow.L"].rotation_euler = (-0.28 - max(0.0, -s) * 0.34, 0.0, 0.0)
        nodes["Shoulder.R"].rotation_euler = (-s * arm_amp, 0.15, 0.0)
        nodes["Elbow.R"].rotation_euler = (-0.28 - max(0.0, s) * 0.34, 0.0, 0.0)

        # Flowing secondary motion on capes, wings, radiators, tentacles (+rx trails BACKWARD, L ry<0 / R ry>0 flares OUTWARD!)
        nodes["BackAppendage.L"].rotation_euler = (0.22 + 0.10 * math.sin(phase - 0.6), -0.12 - 0.07 * c, -0.05 * s)
        nodes["BackAppendage.R"].rotation_euler = (0.22 + 0.10 * math.sin(phase + 0.4), 0.12 + 0.07 * c, 0.05 * s)
        nodes["TailRoot"].rotation_euler = (0.08, 0.0, 0.32 * s)
        nodes["TailMid"].rotation_euler = (0.04, 0.0, 0.38 * math.sin(phase - 1.1))
        nodes["TailTip"].rotation_euler = (0.0, 0.0, 0.42 * math.sin(phase - 2.1))
        return

    if 7 <= pose_col <= 10:
        # 4-FRAME DUAL-ARM CONSTRUCTION CHOREOGRAPHY (articulated forward weaving & plasma-forging!)
        phase = ((pose_col - 7) / 4.0) * 2.0 * math.pi
        s = math.sin(phase)
        c = math.cos(phase)

        nodes["Pelvis"].location.z = base_z + (0.04 if is_hover else -0.03) + 0.02 * abs(s)
        nodes["Pelvis"].rotation_euler = (0.08, 0.0, s * 0.06)
        nodes["Spine"].rotation_euler = (0.10, 0.0, s * 0.14)
        nodes["Head"].rotation_euler = (0.08, 0.0, -s * 0.08)
        nodes["Halo"].rotation_euler = (0.0, 0.0, phase * 1.5)

        # Planted athletic construction stance (left leg slightly forward, knees bent backward!)
        nodes["Hip.L"].rotation_euler = (-0.18, -0.08, 0.0)
        nodes["Knee.L"].rotation_euler = (0.28, 0.0, 0.0)
        nodes["Hip.R"].rotation_euler = (0.14, 0.08, 0.0)
        nodes["Knee.R"].rotation_euler = (0.24, 0.0, 0.0)

        # Both arms raised FORWARD (-rx reaches toward -Y front!) weaving in alternating counter-phase!
        nodes["Shoulder.L"].rotation_euler = (-1.18 - 0.34 * s, -0.18 - 0.20 * c, 0.16 + 0.12 * c)
        nodes["Elbow.L"].rotation_euler = (-0.42 + 0.22 * s, 0.0, 0.0)
        nodes["Shoulder.R"].rotation_euler = (-1.18 + 0.34 * s, 0.18 + 0.20 * c, -0.16 - 0.12 * c)
        nodes["Elbow.R"].rotation_euler = (-0.42 - 0.22 * s, 0.0, 0.0)

        nodes["BackAppendage.L"].rotation_euler = (0.18 + 0.09 * s, -0.16 - 0.07 * c, 0.0)
        nodes["BackAppendage.R"].rotation_euler = (0.18 - 0.09 * s, 0.16 + 0.07 * c, 0.0)
        nodes["TailRoot"].rotation_euler = (0.05, 0.0, 0.22 * s)
        nodes["TailMid"].rotation_euler = (0.0, 0.0, -0.25 * c)
        return

    # Cols 11..14: 4-FRAME CINEMATIC [Q] POWER-CAST CHOREOGRAPHY
    cast_step = pose_col - 11  # 0=Anticipation, 1=Surge, 2=Apex Release, 3=Recovery
    if cast_step == 0:
        # Anticipation / Coil Gather (crouch forward + arms gathered at chest)
        nodes["Pelvis"].location.z = base_z - 0.08
        nodes["Spine"].rotation_euler = (0.18, 0.0, 0.0)
        nodes["Head"].rotation_euler = (0.12, 0.0, 0.0)
        nodes["Shoulder.L"].rotation_euler = (-0.82, 0.28, 0.38)
        nodes["Elbow.L"].rotation_euler = (-0.95, 0.0, 0.0)
        nodes["Shoulder.R"].rotation_euler = (-0.82, -0.28, -0.38)
        nodes["Elbow.R"].rotation_euler = (-0.95, 0.0, 0.0)
        nodes["Hip.L"].rotation_euler = (-0.28, -0.08, 0.0)
        nodes["Knee.L"].rotation_euler = (0.52, 0.0, 0.0)
        nodes["Hip.R"].rotation_euler = (-0.24, 0.08, 0.0)
        nodes["Knee.R"].rotation_euler = (0.48, 0.0, 0.0)
        nodes["BackAppendage.L"].rotation_euler = (0.06, -0.10, 0.0)
        nodes["BackAppendage.R"].rotation_euler = (0.06, 0.10, 0.0)
    elif cast_step == 1:
        # Rising Surge (levitation lift + arms opening forward-upward & outward!)
        nodes["Pelvis"].location.z = base_z + (0.15 if is_hover else 0.08)
        nodes["Spine"].rotation_euler = (-0.10, 0.0, 0.0)
        nodes["Head"].rotation_euler = (-0.15, 0.0, 0.0)
        nodes["Halo"].location.z = 0.36
        nodes["Halo"].rotation_euler = (0.0, 0.0, 1.0)
        nodes["Shoulder.L"].rotation_euler = (-1.62, -0.48, 0.0)
        nodes["Elbow.L"].rotation_euler = (-0.32, 0.0, 0.0)
        nodes["Shoulder.R"].rotation_euler = (-1.62, 0.48, 0.0)
        nodes["Elbow.R"].rotation_euler = (-0.32, 0.0, 0.0)
        nodes["Hip.L"].rotation_euler = (0.10, -0.06, 0.0)
        nodes["Knee.L"].rotation_euler = (0.20, 0.0, 0.0)
        nodes["Hip.R"].rotation_euler = (-0.08, 0.06, 0.0)
        nodes["Knee.R"].rotation_euler = (0.16, 0.0, 0.0)
        nodes["BackAppendage.L"].rotation_euler = (0.26, -0.36, 0.0)
        nodes["BackAppendage.R"].rotation_euler = (0.26, 0.36, 0.0)
    elif cast_step == 2:
        # APEX FULL-BODY POWER RELEASE!
        if is_titan:
            # Krag'Mora: seismic ground slam + roar + upward tail whip!
            nodes["Pelvis"].location.z = base_z - 0.10
            nodes["Spine"].rotation_euler = (0.28, 0.0, 0.0)
            nodes["Head"].rotation_euler = (-0.34, 0.0, 0.0)
            nodes["Shoulder.L"].rotation_euler = (-1.08, -0.42, 0.0)
            nodes["Elbow.L"].rotation_euler = (-0.22, 0.0, 0.0)
            nodes["Shoulder.R"].rotation_euler = (-1.08, 0.42, 0.0)
            nodes["Elbow.R"].rotation_euler = (-0.22, 0.0, 0.0)
            nodes["Hip.L"].rotation_euler = (-0.32, -0.10, 0.0)
            nodes["Knee.L"].rotation_euler = (0.58, 0.0, 0.0)
            nodes["Hip.R"].rotation_euler = (-0.26, 0.10, 0.0)
            nodes["Knee.R"].rotation_euler = (0.52, 0.0, 0.0)
            nodes["TailRoot"].rotation_euler = (0.65, 0.0, 0.25)
            nodes["TailMid"].rotation_euler = (0.45, 0.0, -0.25)
        else:
            # Sovereign Ascension / Wide Radial Discharge (Aurélio, AXIOM-0, Valéria, Nyx, Zha'Kael)
            nodes["Pelvis"].location.z = base_z + (0.20 if is_hover else 0.10)
            nodes["Spine"].rotation_euler = (-0.20, 0.0, 0.0)
            nodes["Head"].rotation_euler = (-0.24, 0.0, 0.0)
            nodes["Halo"].location.z = 0.40
            nodes["Halo"].rotation_euler = (0.0, 0.0, 2.2)
            nodes["Shoulder.L"].rotation_euler = (-2.12 if hero_id in ("hero_solar", "hero_alien") else -1.48, -0.76, 0.0)
            nodes["Elbow.L"].rotation_euler = (-0.14, 0.0, 0.0)
            nodes["Shoulder.R"].rotation_euler = (-2.12 if hero_id in ("hero_solar", "hero_alien") else -1.48, 0.76, 0.0)
            nodes["Elbow.R"].rotation_euler = (-0.14, 0.0, 0.0)
            nodes["Hip.L"].rotation_euler = (0.16, -0.10, 0.0)
            nodes["Knee.L"].rotation_euler = (0.24, 0.0, 0.0)
            nodes["Hip.R"].rotation_euler = (-0.14, 0.10, 0.0)
            nodes["Knee.R"].rotation_euler = (0.20, 0.0, 0.0)
            nodes["BackAppendage.L"].rotation_euler = (0.36, -0.58, -0.14)
            nodes["BackAppendage.R"].rotation_euler = (0.36, 0.58, 0.14)
    else:
        # Recovery Follow-Through
        nodes["Pelvis"].location.z = base_z + (0.10 if is_hover else 0.02)
        nodes["Spine"].rotation_euler = (-0.06, 0.0, 0.0)
        nodes["Halo"].rotation_euler = (0.0, 0.0, 3.0)
        nodes["Shoulder.L"].rotation_euler = (-0.65, -0.32, 0.0)
        nodes["Elbow.L"].rotation_euler = (-0.30, 0.0, 0.0)
        nodes["Shoulder.R"].rotation_euler = (-0.65, 0.32, 0.0)
        nodes["Elbow.R"].rotation_euler = (-0.30, 0.0, 0.0)
        nodes["BackAppendage.L"].rotation_euler = (0.18, -0.22, 0.0)
        nodes["BackAppendage.R"].rotation_euler = (0.18, 0.22, 0.0)


# ==============================================================================
# SHEET RENDERER + HAND SOCKET PROJECTION EXPORTER
# ==============================================================================
def bake_hero_sheet(hero_id, frame_size, samples, out_dir, tmp_dir, save_blend=False):
    clear_scene()
    builder_fn, rim_hex = HERO_BUILDERS[hero_id]
    cam_obj = setup_studio_scene(frame_size, samples, rim_hex=rim_hex)
    nodes = build_base_rig_skeleton(hero_id)
    builder_fn(nodes)

    if save_blend:
        blend_dir = os.path.join("tools", "blender_sovereigns")
        os.makedirs(blend_dir, exist_ok=True)
        bpy.ops.wm.save_as_mainfile(filepath=os.path.abspath(os.path.join(blend_dir, f"{hero_id}.blend")))

    scene = bpy.context.scene
    cols = 15  # 0=Idle, 1..6=Walk, 7..10=Build, 11..14=Cast
    rows = 8   # dir 0..7 -> yaw = 0°, 45°, 90°, 135°, 180°, 225°, 270°, 315°

    # Allocate sheet pixel buffer via Blender Image API (zero external Pillow dependency inside Blender!)
    sheet_w = cols * frame_size
    sheet_h = rows * frame_size
    sheet_pixels = [0.0] * (sheet_w * sheet_h * 4)

    hand_sockets = {}  # "dir_col": [lx, ly, rx, ry] in normalized frame [0..1] (top-left origin!)
    tmp_frame_path = os.path.abspath(os.path.join(tmp_dir, f"{hero_id}_tmp.png"))
    t_start = time.time()

    for dir_idx in range(rows):
        yaw = dir_idx * (math.pi * 0.25)
        # Facing -Y at rotZ=0 => rotZ = pi/2 - yaw aligns dir 0=East(+X), dir 2=South(-Y), dir 4=West(-X), dir 6=North(+Y)
        nodes["Turntable"].rotation_euler = (0.0, 0.0, (math.pi * 0.5) - yaw)

        for col_idx in range(cols):
            apply_hero_pose(hero_id, nodes, col_idx)
            bpy.context.view_layer.update()

            # Export exact 3D projected Hand.L & Hand.R UV sockets for Build & Cast columns!
            if col_idx >= 7:
                hl_w = nodes["Hand.L"].matrix_world.translation
                hr_w = nodes["Hand.R"].matrix_world.translation
                hl_cam = world_to_camera_view(scene, cam_obj, hl_w)
                hr_cam = world_to_camera_view(scene, cam_obj, hr_w)
                # Convert Blender bottom-left V to Flutter top-left V (`1.0 - v`)
                hand_sockets[f"{dir_idx}_{col_idx}"] = [
                    round(float(hl_cam.x), 4),
                    round(float(1.0 - hl_cam.y), 4),
                    round(float(hr_cam.x), 4),
                    round(float(1.0 - hr_cam.y), 4),
                ]

            scene.render.filepath = tmp_frame_path
            bpy.ops.render.render(write_still=True)

            frame_img = bpy.data.images.load(tmp_frame_path, check_existing=False)
            f_px = list(frame_img.pixels)
            bpy.data.images.remove(frame_img)

            # Blit into Blender bottom-up sheet buffer so row 0 (`dir 0`) lands at TOP of saved PNG!
            target_row_from_bottom = (rows - 1) - dir_idx
            dst_y0 = target_row_from_bottom * frame_size
            dst_x0 = col_idx * frame_size
            for fy in range(frame_size):
                src_off = fy * frame_size * 4
                dst_off = ((dst_y0 + fy) * sheet_w + dst_x0) * 4
                sheet_pixels[dst_off : dst_off + frame_size * 4] = f_px[src_off : src_off + frame_size * 4]

    sheet_img = bpy.data.images.new(f"{hero_id}_sheet", width=sheet_w, height=sheet_h, alpha=True)
    sheet_img.pixels.foreach_set(sheet_pixels)
    out_png = os.path.abspath(os.path.join(out_dir, f"{hero_id}_sheet.png"))
    sheet_img.filepath_raw = out_png
    sheet_img.file_format = "PNG"
    sheet_img.save()
    bpy.data.images.remove(sheet_img)

    elapsed = round(time.time() - t_start, 2)
    print(f"[BLENDER_BAKE] {hero_id}: {cols}x{rows} @ {frame_size}px -> {out_png} ({elapsed}s)")
    return {
        "asset": f"assets/atlases/heroes_v590/{hero_id}_sheet.png",
        "frameWidth": frame_size,
        "frameHeight": frame_size,
        "cols": cols,
        "rows": rows,
        "anchorX": 0.5,
        "anchorY": 0.84,
        "handSockets": hand_sockets,
    }


def main():
    heroes, frame_size, samples, save_blend = parse_args()
    out_dir = os.path.abspath(os.path.join("assets", "atlases", "heroes_v590"))
    tmp_dir = os.path.abspath(os.path.join("build", "blender_tmp_v590"))
    os.makedirs(out_dir, exist_ok=True)
    os.makedirs(tmp_dir, exist_ok=True)

    manifest_path = os.path.abspath(os.path.join("assets", "atlases", "sovereign_heroes_v590_manifest.json"))
    if os.path.exists(manifest_path):
        with open(manifest_path, "r", encoding="utf-8") as f:
            manifest = json.load(f)
    else:
        manifest = {
            "schemaVersion": "5.9.0",
            "generatedBy": "tool/blender_build_sovereign_heroes_v590.py (Blender 3.6.23 EEVEE)",
            "layout": {
                "idleCol": 0,
                "walkStartCol": 1,
                "walkFrames": 6,
                "buildStartCol": 7,
                "buildFrames": 4,
                "castStartCol": 11,
                "castFrames": 4,
                "directions": 8,
            },
            "heroes": {},
        }

    for hero_id in heroes:
        if hero_id not in HERO_BUILDERS:
            print(f"[WARN] Unknown hero id: {hero_id}")
            continue
        manifest["heroes"][hero_id] = bake_hero_sheet(
            hero_id,
            frame_size=frame_size,
            samples=samples,
            out_dir=out_dir,
            tmp_dir=tmp_dir,
            save_blend=save_blend,
        )

    with open(manifest_path, "w", encoding="utf-8") as f:
        json.dump(manifest, f, indent=2, sort_keys=True)
    print(f"[BLENDER_BAKE] Manifest written -> {manifest_path}")


if __name__ == "__main__":
    main()
