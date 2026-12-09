"""
TERRAVEIN: SOVEREIGNS OF 3021 (v6.0.0+38)
Headless Blender 3.6.23 (bpy EEVEE PBR) 3D Sculptor & Multi-Angle Sprite-Sheet Baker
for ALL 12 New Super-Weapons (6 Bimodal Siege Artilleries + 6 ULTIMATE-Ω Subterranean
Nuclear Reactors) AND ALL 12 New Special Apex Flying Dragons across all 6 Sovereigns!

Outputs:
  - assets/atlases/v600/weapons_v600_sheet.png     (4 cols x 12 rows @ 144x144 RGBA)
  - assets/atlases/v600/dragons_a_v600_sheet.png   (24 cols [8 dirs x 3 poses] x 6 rows @ 112x112 RGBA)
  - assets/atlases/v600/dragons_b_v600_sheet.png   (24 cols [8 dirs x 3 poses] x 6 rows @ 112x112 RGBA)
  - assets/atlases/v600_arsenal_manifest.json
"""

import json
import math
import os
import sys
import time

import bpy
import bmesh
from mathutils import Euler, Vector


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


def make_mat(name, base_hex, metallic=0.45, roughness=0.26, emit_hex=None, emit_str=0.0, alpha=1.0):
    mat = bpy.data.materials.new(name=name)
    mat.use_nodes = True
    bsdf = mat.node_tree.nodes.get("Principled BSDF")
    bsdf.inputs["Base Color"].default_value = hex_rgba(base_hex, 1.0)
    bsdf.inputs["Metallic"].default_value = metallic
    bsdf.inputs["Roughness"].default_value = roughness
    if emit_hex and emit_str > 0.0:
        bsdf.inputs["Emission"].default_value = hex_rgba(emit_hex, 1.0)
        bsdf.inputs["Emission Strength"].default_value = emit_str
    if alpha < 0.999:
        bsdf.inputs["Alpha"].default_value = alpha
        mat.blend_method = "BLEND"
        if hasattr(mat, "shadow_method"):
            mat.shadow_method = "NONE"
    return mat


def setup_scene(size, samples, ortho_scale=3.2, target_z=0.95, elev_deg=34.0, rim_hex="#00E5FF"):
    scene = bpy.context.scene
    scene.render.engine = "BLENDER_EEVEE"
    scene.eevee.taa_render_samples = samples
    scene.eevee.use_gtao = True
    scene.eevee.gtao_distance = 0.55
    scene.eevee.gtao_factor = 1.2
    scene.eevee.use_bloom = True
    scene.eevee.bloom_threshold = 1.3
    scene.eevee.bloom_intensity = 0.08
    scene.eevee.bloom_radius = 4.0
    scene.render.resolution_x = size
    scene.render.resolution_y = size
    scene.render.resolution_percentage = 100
    scene.render.film_transparent = True
    scene.render.image_settings.file_format = "PNG"
    scene.render.image_settings.color_mode = "RGBA"
    scene.render.image_settings.compression = 15
    scene.view_settings.view_transform = "Standard"
    scene.view_settings.look = "Medium High Contrast"
    scene.view_settings.exposure = 0.12

    world = bpy.data.worlds.new("StudioWorld")
    scene.world = world
    world.use_nodes = True
    bg = world.node_tree.nodes.get("Background")
    bg.inputs["Color"].default_value = hex_rgba("#2B3D54", 1.0)
    bg.inputs["Strength"].default_value = 1.1

    cam_data = bpy.data.cameras.new("IsoCam")
    cam_data.type = "ORTHO"
    cam_data.ortho_scale = ortho_scale
    cam_data.clip_start = 0.1
    cam_data.clip_end = 100.0
    cam_obj = bpy.data.objects.new("IsoCam", cam_data)
    scene.collection.objects.link(cam_obj)
    dist = 12.0
    elev = math.radians(elev_deg)
    target = Vector((0.0, 0.0, target_z))
    cam_pos = Vector((0.0, -dist * math.cos(elev), target.z + dist * math.sin(elev)))
    cam_obj.location = cam_pos
    cam_obj.rotation_euler = (target - cam_pos).to_track_quat("-Z", "Y").to_euler()
    scene.camera = cam_obj

    def add_sun(name, rot_deg, energy, col):
        ld = bpy.data.lights.new(name, type="SUN")
        ld.energy = energy
        ld.color = hex_rgba(col)[:3]
        lo = bpy.data.objects.new(name, ld)
        scene.collection.objects.link(lo)
        lo.rotation_euler = Euler([math.radians(a) for a in rot_deg], "XYZ")

    add_sun("KeyNW", (40, -20, -35), 4.0, "#FFF8EC")
    add_sun("FillSE", (58, 22, 130), 1.8, "#B8E2FF")
    add_sun("Rim", (24, 15, 185), 2.7, rim_hex)
    return cam_obj


def finalize(obj, parent, mat, smooth=True, subdiv=0):
    bpy.context.collection.objects.link(obj)
    obj.parent = parent
    if mat is not None:
        obj.data.materials.append(mat)
    if smooth and obj.type == "MESH":
        for p in obj.data.polygons:
            p.use_smooth = True
    if subdiv > 0 and obj.type == "MESH":
        m = obj.modifiers.new("Sub", "SUBSURF")
        m.levels = subdiv
        m.render_levels = subdiv
    return obj


def make_empty(name, parent=None, loc=(0, 0, 0), rot=(0, 0, 0)):
    e = bpy.data.objects.new(name, None)
    bpy.context.collection.objects.link(e)
    e.parent = parent
    e.location = loc
    e.rotation_euler = rot
    return e


def add_cyl(name, parent, mat, r_bot, r_top, h, segs=12, loc=(0, 0, 0), rot=(0, 0, 0), smooth=True):
    mesh = bpy.data.meshes.new(name)
    bm = bmesh.new()
    bmesh.ops.create_cone(bm, cap_ends=True, cap_tris=False, segments=segs, radius1=r_bot, radius2=r_top, depth=h)
    bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
    bm.to_mesh(mesh)
    bm.free()
    obj = bpy.data.objects.new(name, mesh)
    obj.location = loc
    obj.rotation_euler = rot
    return finalize(obj, parent, mat, smooth=smooth)


def add_box(name, parent, mat, size=(0.3, 0.3, 0.3), loc=(0, 0, 0), rot=(0, 0, 0), taper_top=1.0, bevel=0.02):
    mesh = bpy.data.meshes.new(name)
    bm = bmesh.new()
    bmesh.ops.create_cube(bm, size=1.0)
    for v in bm.verts:
        t = taper_top if v.co.z > 0 else 1.0
        v.co.x *= size[0] * t
        v.co.y *= size[1] * t
        v.co.z *= size[2]
    if bevel > 0:
        bmesh.ops.bevel(bm, geom=bm.edges[:], offset=bevel, segments=2, affect="EDGES")
    bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
    bm.to_mesh(mesh)
    bm.free()
    obj = bpy.data.objects.new(name, mesh)
    obj.location = loc
    obj.rotation_euler = rot
    return finalize(obj, parent, mat, smooth=True)


def add_sphere(name, parent, mat, scale=(0.2, 0.2, 0.2), loc=(0, 0, 0), rot=(0, 0, 0), segs=16, rings=10):
    mesh = bpy.data.meshes.new(name)
    bm = bmesh.new()
    bmesh.ops.create_uvsphere(bm, u_segments=segs, v_segments=rings, radius=1.0)
    bm.to_mesh(mesh)
    bm.free()
    obj = bpy.data.objects.new(name, mesh)
    obj.location = loc
    obj.scale = scale
    obj.rotation_euler = rot
    return finalize(obj, parent, mat, smooth=True)


def add_torus(name, parent, mat, major_r, minor_r, loc=(0, 0, 0), rot=(0, 0, 0), mseg=24, nseg=8):
    mesh = bpy.data.meshes.new(name)
    bm = bmesh.new()
    rings = []
    for i in range(mseg):
        a = (i / mseg) * 2.0 * math.pi
        ca, sa = math.cos(a), math.sin(a)
        ring = []
        for j in range(nseg):
            b = (j / nseg) * 2.0 * math.pi
            rr = major_r + minor_r * math.cos(b)
            ring.append(bm.verts.new((rr * ca, rr * sa, minor_r * math.sin(b))))
        rings.append(ring)
    for i in range(mseg):
        inext = (i + 1) % mseg
        for j in range(nseg):
            jnext = (j + 1) % nseg
            bm.faces.new((rings[i][j], rings[inext][j], rings[inext][jnext], rings[i][jnext]))
    bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
    bm.to_mesh(mesh)
    bm.free()
    obj = bpy.data.objects.new(name, mesh)
    obj.location = loc
    obj.rotation_euler = rot
    return finalize(obj, parent, mat, smooth=True)


def add_tube(name, parent, mat, pts, rads, segs=8):
    mesh = bpy.data.meshes.new(name)
    bm = bmesh.new()
    rings = []
    n = len(pts)
    for i in range(n):
        p = Vector(pts[i])
        if i == 0:
            t = (Vector(pts[1]) - p).normalized()
        elif i == n - 1:
            t = (p - Vector(pts[i - 1])).normalized()
        else:
            t = (Vector(pts[i + 1]) - Vector(pts[i - 1])).normalized()
        up = Vector((0, 0, 1)) if abs(t.z) < 0.92 else Vector((1, 0, 0))
        s1 = t.cross(up).normalized()
        s2 = t.cross(s1).normalized()
        r = rads[i]
        ring = [bm.verts.new(p + (s1 * math.cos(a) + s2 * math.sin(a)) * r) for a in [(k / segs) * 2 * math.pi for k in range(segs)]]
        rings.append(ring)
    for i in range(n - 1):
        for k in range(segs):
            kn = (k + 1) % segs
            bm.faces.new((rings[i][k], rings[i][kn], rings[i + 1][kn], rings[i + 1][k]))
    bm.faces.new(rings[0][::-1])
    bm.faces.new(rings[-1])
    bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
    bm.to_mesh(mesh)
    bm.free()
    obj = bpy.data.objects.new(name, mesh)
    return finalize(obj, parent, mat, smooth=True)


def add_wing_membrane(name, parent, mat_bone, mat_mem, sgn=1.0):
    """Sculpted biomechanical dragon wing matching draco_eclipse / draco_solaris production sheets!"""
    root = make_empty(name, parent)
    # Shoulder -> elbow/carpal -> outer tip + 3 finger spars
    p_sh = (0.0, 0.0, 0.0)
    p_el = (sgn * 0.42, 0.16, 0.34)
    p_cp = (sgn * 0.96, -0.10, 0.56)
    p_t0 = (sgn * 1.62, -0.02, 0.72)
    p_t1 = (sgn * 1.46, 0.44, 0.30)
    p_t2 = (sgn * 1.06, 0.62, 0.06)
    p_t3 = (sgn * 0.56, 0.68, -0.08)
    p_bk = (sgn * 0.12, 0.52, -0.06)

    add_tube(f"{name}_Arm", root, mat_bone, [p_sh, p_el, p_cp, p_t0], [0.068, 0.055, 0.048, 0.015], segs=7)
    add_sphere(f"{name}_CarpalOrb", root, mat_mem, (0.075, 0.075, 0.075), p_cp, segs=10, rings=7)
    for idx, tip in enumerate((p_t1, p_t2, p_t3)):
        add_tube(f"{name}_Finger{idx}", root, mat_bone, [p_cp, tip], [0.032, 0.010], segs=6)

    # Translucent energy wing membrane panels
    mesh = bpy.data.meshes.new(f"{name}_Mem")
    bm = bmesh.new()
    v_sh = bm.verts.new(p_sh)
    v_el = bm.verts.new(p_el)
    v_cp = bm.verts.new(p_cp)
    v_t0 = bm.verts.new(p_t0)
    v_t1 = bm.verts.new(p_t1)
    v_t2 = bm.verts.new(p_t2)
    v_t3 = bm.verts.new(p_t3)
    v_bk = bm.verts.new(p_bk)
    for f in [(v_cp, v_t0, v_t1), (v_cp, v_t1, v_t2), (v_cp, v_t2, v_t3), (v_el, v_cp, v_t3, v_bk), (v_sh, v_el, v_bk)]:
        bm.faces.new(f)
    bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
    bm.to_mesh(mesh)
    bm.free()
    mobj = bpy.data.objects.new(f"{name}_Mem", mesh)
    sol = mobj.modifiers.new("Solid", "SOLIDIFY")
    sol.thickness = 0.022
    finalize(mobj, root, mat_mem, smooth=False)
    return root


# ==============================================================================
# FACTION PALETTES (1:1 WITH PRODUCTION SHEETS)
# ==============================================================================
FACTIONS = [
    {
        "key": "solar",
        "siege_id": "wep_solar_siege_colossus",
        "reactor_id": "ult_solar_vance_helionova",
        "dragon_a_id": "spc_solar_draco_eclipse",
        "dragon_b_id": "spc_solar_draco_solaris",
        "armor": "#F4F7FB",
        "trim": "#F5C542",
        "dark": "#2E3B4E",
        "glow": "#00E5FF",
        "beam": "#FFF08A",
        "seg": 6,
        "da_armor": "#2B2D3A",
        "da_trim": "#B5A26E",
        "da_wing": "#A855F7",
        "da_breath": "#FF1744",  # User override: CRIMSON RED LASERS!
        "db_armor": "#F4F7FB",
        "db_trim": "#FACC15",
        "db_wing": "#38F2FF",
        "db_breath": "#A855F7",  # User override: BLACK & PURPLE FIRE QUASAR METEORS!
    },
    {
        "key": "axiom",
        "siege_id": "wep_axiom_zenith_gauss",
        "reactor_id": "ult_axiom_tesseract_singularity",
        "dragon_a_id": "spc_axiom_ouroboros_drake",
        "dragon_b_id": "spc_axiom_kronos_archon",
        "armor": "#CFDCEB",
        "trim": "#5B7394",
        "dark": "#182332",
        "glow": "#38E8FF",
        "beam": "#60F5FF",
        "seg": 8,
        "da_armor": "#C2D2E6",
        "da_trim": "#233245",
        "da_wing": "#00E5FF",
        "da_breath": "#60F5FF",
        "db_armor": "#475569",
        "db_trim": "#E2E8F0",
        "db_wing": "#38BDF8",
        "db_breath": "#7C3AED",
    },
    {
        "key": "cyborg",
        "siege_id": "wep_cyborg_thermobaric_bastion",
        "reactor_id": "ult_cyborg_ragnarok_reactor",
        "dragon_a_id": "spc_cyborg_helheim_wyvern",
        "dragon_b_id": "spc_cyborg_surtur_behemoth",
        "armor": "#BCC7D4",
        "trim": "#3B4252",
        "dark": "#1F242D",
        "glow": "#FF2A58",
        "beam": "#FF7A18",
        "seg": 6,
        "da_armor": "#333A47",
        "da_trim": "#CBD5E1",
        "da_wing": "#FF2A58",
        "da_breath": "#FF1744",
        "db_armor": "#CBD5E1",
        "db_trim": "#FF5722",
        "db_wing": "#FB923C",
        "db_breath": "#9333EA",
    },
    {
        "key": "alien",
        "siege_id": "wep_alien_auriga_zenith",
        "reactor_id": "ult_alien_veyr_neutron_core",
        "dragon_a_id": "spc_alien_nebula_dragon",
        "dragon_b_id": "spc_alien_quasar_serpent",
        "armor": "#5C458A",
        "trim": "#BFC6E6",
        "dark": "#23193A",
        "glow": "#E879F9",
        "beam": "#38F2FF",
        "seg": 6,
        "da_armor": "#322252",
        "da_trim": "#C4B5FD",
        "da_wing": "#D946EF",
        "da_breath": "#FF1744",
        "db_armor": "#BFC6E6",
        "db_trim": "#6D28D9",
        "db_wing": "#22D3EE",
        "db_breath": "#9333EA",
    },
    {
        "key": "gaia",
        "siege_id": "wep_gaia_gorgon_spire",
        "reactor_id": "ult_gaia_tectonic_heart",
        "dragon_a_id": "spc_gaia_ignis_dragon",
        "dragon_b_id": "spc_gaia_abyssal_drake",
        "armor": "#246E4B",
        "trim": "#D6CAA8",
        "dark": "#1A3828",
        "glow": "#18E88A",
        "beam": "#F59E0B",
        "seg": 6,
        "da_armor": "#1C4F38",
        "da_trim": "#E2D7B5",
        "da_wing": "#10B981",
        "da_breath": "#FF1744",
        "db_armor": "#D6CAA8",
        "db_trim": "#1E6B47",
        "db_wing": "#F59E0B",
        "db_breath": "#7E22CE",
    },
    {
        "key": "virus",
        "siege_id": "wep_virus_helix_zenith",
        "reactor_id": "ult_virus_pandemic_reactor",
        "dragon_a_id": "spc_virus_necro_drake",
        "dragon_b_id": "spc_virus_virome_dragon",
        "armor": "#5D427A",
        "trim": "#2AE8DC",
        "dark": "#241B30",
        "glow": "#FF38B8",
        "beam": "#32F5E8",
        "seg": 6,
        "da_armor": "#2B1F3B",
        "da_trim": "#FF38B8",
        "da_wing": "#EC4899",
        "da_breath": "#FF1744",
        "db_armor": "#6D4C91",
        "db_trim": "#2AE8DC",
        "db_wing": "#22D3EE",
        "db_breath": "#A855F7",
    },
]


def build_siege_artillery(pal, state):
    """
    1:1 with `canhao_zenital_heliosfera_v.jpeg` (`wep_solar_siege_colossus` & 5 counterparts):
      state 0: Idle scanner
      state 1: Long-range vertical laser lock charge
      state 2: Vertical orbital laser fire!
      state 3: Close-range 6-bomb radial mortar barrage!
    """
    root = make_empty("SiegeRoot")
    m_arm = make_mat("Arm", pal["armor"], metallic=0.30, roughness=0.25)
    m_trim = make_mat("Trim", pal["trim"], metallic=0.68, roughness=0.22)
    m_dark = make_mat("Dark", pal["dark"], metallic=0.45, roughness=0.38)
    e_str = 5.5 if state in (1, 2) else 3.2
    m_glow = make_mat("Glow", pal["glow"], metallic=0.1, roughness=0.12, emit_hex=pal["glow"], emit_str=e_str)
    m_beam = make_mat("Beam", pal["beam"], metallic=0.05, roughness=0.08, emit_hex=pal["beam"], emit_str=8.0)

    seg = pal["seg"]
    # Tiered hexagonal/octagonal fortress base
    add_cyl("BaseLow", root, m_dark, 1.08, 0.96, 0.24, segs=seg, loc=(0, 0, 0.12), smooth=False)
    add_cyl("BaseMid", root, m_arm, 0.94, 0.72, 0.28, segs=seg, loc=(0, 0, 0.34), smooth=False)
    add_torus("BaseTrim", root, m_trim, 0.72, 0.05, loc=(0, 0, 0.48), mseg=seg * 2)

    # 6 radial hydraulic anchor stabilizer legs + 6 circular perimeter bomb mortar bays!
    for k in range(6):
        ang = (k / 6.0) * 2.0 * math.pi + math.pi / 6.0
        ca, sa = math.cos(ang), math.sin(ang)
        add_box(f"Leg_{k}", root, m_arm, (0.20, 0.56, 0.18), (ca * 0.96, sa * 0.96, 0.16), (0.32 * sa, -0.32 * ca, ang + math.pi / 2), bevel=0.018)
        add_box(f"Claw_{k}", root, m_trim, (0.18, 0.22, 0.14), (ca * 1.24, sa * 1.24, 0.07), (0, 0, ang), bevel=0.015)

        b_ang = (k / 6.0) * 2.0 * math.pi
        bc, bs = math.cos(b_ang), math.sin(b_ang)
        add_cyl(f"PodRing_{k}", root, m_trim, 0.18, 0.18, 0.10, segs=12, loc=(bc * 0.76, bs * 0.76, 0.43))
        if state == 3:
            # Open mortar bay ejecting glowing radial plasma bomb!
            add_cyl(f"PodGlow_{k}", root, m_beam, 0.13, 0.13, 0.08, segs=10, loc=(bc * 0.76, bs * 0.76, 0.45))
            add_sphere(f"Bomb_{k}", root, m_beam, (0.11, 0.11, 0.11), (bc * 1.12, bs * 1.12, 0.88))
            add_tube(f"BombTrail_{k}", root, m_glow, [(bc * 0.76, bs * 0.76, 0.48), (bc * 1.10, bs * 1.10, 0.86)], [0.04, 0.018], segs=6)
        else:
            add_cyl(f"PodCap_{k}", root, m_dark, 0.14, 0.12, 0.07, segs=10, loc=(bc * 0.76, bs * 0.76, 0.45))

    # Central rotatable gimbal turret & colossal vertical orbital laser accelerator column!
    pitch = 0.22 if state == 0 else (0.08 if state == 1 else 0.0)
    col_root = make_empty("CannonCol", root, (0, 0, 0.56), (pitch, 0, 0))
    add_cyl("TurretHub", col_root, m_arm, 0.46, 0.38, 0.36, segs=12, loc=(0, 0, 0.16))
    add_cyl("BarrelCore", col_root, m_glow, 0.18, 0.15, 1.38, segs=14, loc=(0, 0, 0.82))
    # 4 vertical armor ribs around laser core
    for r_i in range(4):
        ra = r_i * (math.pi * 0.5) + math.pi * 0.25
        add_box(f"Rib_{r_i}", col_root, m_arm, (0.13, 0.14, 1.24), (math.cos(ra) * 0.24, math.sin(ra) * 0.24, 0.76), (0, 0, ra), taper_top=0.82, bevel=0.015)
    # 3 golden focal prism rings (expand during recoil!)
    for idx, rz in enumerate((0.52, 0.94, 1.34)):
        r_rad = (0.35 - idx * 0.04) * (1.12 if state == 2 else 1.0)
        add_torus(f"FocalRing_{idx}", col_root, m_trim, r_rad, 0.048, loc=(0, 0, rz), mseg=20)
    # Vertical stratospheric laser beam!
    if state == 2:
        add_cyl("ZenithLaser", col_root, m_beam, 0.14, 0.19, 2.2, segs=14, loc=(0, 0, 2.55))
        add_torus("ShockRing", col_root, m_glow, 0.58, 0.035, loc=(0, 0, 1.65), mseg=24)
    elif state == 1:
        add_sphere("ChargeOrb", col_root, m_beam, (0.24, 0.24, 0.24), (0, 0, 1.56))
    return root


def build_ultimate_reactor(pal, state):
    """
    1:1 with `ULTIMATE HELIONOVA-Ω.jpeg` (`ult_solar_vance_helionova` & 5 counterparts):
      state 0: Emerged Ready (missile poised inside open 4-petal golden silo!)
      state 1: Manual [Q] Optical Laser Target-Lock active
      state 2: Vertical ICBM Launch on fiery plasma pillar!
      state 3: Cooling / Empty Silo (during 45s reload)
    """
    root = make_empty("ReactorRoot")
    m_arm = make_mat("Arm", pal["armor"], metallic=0.28, roughness=0.24)
    m_trim = make_mat("Trim", pal["trim"], metallic=0.72, roughness=0.20)
    m_dark = make_mat("Dark", pal["dark"], metallic=0.50, roughness=0.36)
    m_glow = make_mat("Glow", pal["glow"], metallic=0.1, roughness=0.10, emit_hex=pal["glow"], emit_str=4.8)
    m_fire = make_mat("Fire", "#FFB020", metallic=0.05, roughness=0.08, emit_hex="#FF8C1A", emit_str=7.5)

    # Reinforced octagonal reactor deck & 6 heavy hydraulic seismic rim clamps
    add_cyl("DeckBase", root, m_dark, 1.16, 1.04, 0.24, segs=8, loc=(0, 0, 0.12), smooth=False)
    add_box("ReactorHull", root, m_arm, (1.16, 1.02, 0.68), (0, 0, 0.52), taper_top=0.86, bevel=0.04)
    add_torus("DeckRing", root, m_trim, 0.92, 0.055, loc=(0, 0, 0.28), mseg=16)

    for k in range(6):
        ang = (k / 6.0) * 2.0 * math.pi + math.pi / 6.0
        ca, sa = math.cos(ang), math.sin(ang)
        add_box(f"ClampArm_{k}", root, m_arm, (0.18, 0.52, 0.20), (ca * 1.04, sa * 1.04, 0.20), (0.42 * sa, -0.42 * ca, ang + math.pi / 2), bevel=0.015)
        add_box(f"ClampFoot_{k}", root, m_trim, (0.20, 0.22, 0.14), (ca * 1.32, sa * 1.32, 0.07), (0, 0, ang), bevel=0.015)

    # Glowing Circular Toroidal Tokamak Nuclear Core on front & back faces!
    for sy in (-1.0, 1.0):
        add_torus(f"TokamakBezel_{sy}", root, m_trim, 0.30, 0.055, loc=(0, sy * 0.51, 0.50), rot=(math.pi / 2, 0, 0))
        add_sphere(f"TokamakCore_{sy}", root, m_glow, (0.24, 0.10, 0.24), (0, sy * 0.52, 0.50))

    # Twin Hyperbolic Nuclear Cooling Towers on flanks + Cyan Cherenkov Steam!
    for sx in (-0.82, 0.82):
        add_cyl(f"CoolLow_{sx}", root, m_arm, 0.32, 0.21, 0.52, segs=16, loc=(sx, 0.08, 0.46))
        add_cyl(f"CoolTop_{sx}", root, m_arm, 0.21, 0.26, 0.36, segs=16, loc=(sx, 0.08, 0.90))
        add_torus(f"CoolRim_{sx}", root, m_trim, 0.25, 0.032, loc=(sx, 0.08, 1.08), mseg=16)
        add_cyl(f"CoolGlow_{sx}", root, m_glow, 0.19, 0.19, 0.06, segs=12, loc=(sx, 0.08, 1.04))

    # Optical Target-Lock Laser Designator Turret on front shoulder
    add_sphere("LaserPod", root, m_trim, (0.14, 0.14, 0.12), (0.38, -0.36, 0.92))
    if state == 1:
        add_cyl("TargetLaser", root, m_glow, 0.035, 0.025, 1.4, segs=8, loc=(0.56, -0.95, 1.02), rot=(1.35, 0.0, -0.3))

    # Central Vertical 4-Petal Golden ICBM Silo!
    add_cyl("SiloCollar", root, m_dark, 0.38, 0.36, 0.24, segs=16, loc=(0, 0, 0.92))
    add_cyl("SiloInner", root, m_fire if state == 2 else m_glow, 0.29, 0.29, 0.08, segs=16, loc=(0, 0, 1.02))
    for p_i in range(4):
        pa = p_i * (math.pi * 0.5)
        pc, ps = math.cos(pa), math.sin(pa)
        add_box(f"Petal_{p_i}", root, m_trim, (0.28, 0.12, 0.34), (pc * 0.42, ps * 0.42, 1.04), (-ps * 0.55, pc * 0.55, pa + math.pi / 2), taper_top=0.55, bevel=0.014)

    # Giant Guided Nuclear ICBM Warhead!
    if state in (0, 1, 2):
        mz = 1.42 if state in (0, 1) else 2.28
        add_cyl("IcbmBody", root, m_arm, 0.18, 0.17, 0.92, segs=16, loc=(0, 0, mz))
        add_cyl("IcbmBand", root, m_trim, 0.19, 0.19, 0.14, segs=16, loc=(0, 0, mz + 0.18))
        add_cyl("IcbmCoreBand", root, m_glow, 0.185, 0.185, 0.12, segs=16, loc=(0, 0, mz - 0.12))
        add_cyl("IcbmNose", root, m_trim, 0.17, 0.015, 0.46, segs=16, loc=(0, 0, mz + 0.69))
        if state == 2:
            add_cyl("LaunchPlume", root, m_fire, 0.26, 0.12, 0.96, segs=14, loc=(0, 0, 1.45))
            add_torus("LaunchWave", root, m_glow, 0.68, 0.05, loc=(0, 0, 1.06), mseg=24)
    return root


def build_apex_dragon(pal, is_variant_b=False):
    """
    Sculpts 34-bone-inspired winged biomechanical flying dragon 1:1 with
    `draco_eclipse_umbra_iv.jpeg` (variant A -> CRIMSON RED LASERS!) and
    `draco_solaris_aureon_III.jpeg` (variant B -> BLACK & PURPLE FIRE QUASAR METEORS!).
    """
    tt = make_empty("Turntable")
    body = make_empty("DragonBody", tt, (0, 0, 1.05))
    c_arm = pal["db_armor"] if is_variant_b else pal["da_armor"]
    c_trim = pal["db_trim"] if is_variant_b else pal["da_trim"]
    c_wing = pal["db_wing"] if is_variant_b else pal["da_wing"]
    c_breath = pal["db_breath"] if is_variant_b else pal["da_breath"]

    m_arm = make_mat("DArm", c_arm, metallic=0.34, roughness=0.25)
    m_trim = make_mat("DTrim", c_trim, metallic=0.66, roughness=0.22)
    m_wing = make_mat("DWing", c_wing, metallic=0.14, roughness=0.22, emit_hex=c_wing, emit_str=1.55, alpha=1.0)
    m_glow = make_mat("DGlow", c_wing, metallic=0.1, roughness=0.10, emit_hex=c_wing, emit_str=4.5)
    m_breath = make_mat("DBreath", c_breath, metallic=0.05, roughness=0.08, emit_hex=c_breath, emit_str=7.5)
    m_dark_core = make_mat("DBlackFire", "#090414", metallic=0.1, roughness=0.2, emit_hex="#6B21A8", emit_str=1.6)

    # Armored serpentine dragon thorax + glowing chest core (facing -Y!)
    add_sphere("Chest", body, m_arm, (0.28, 0.46, 0.24), (0, -0.04, 0.04))
    add_sphere("ChestCore", body, m_glow, (0.14, 0.14, 0.14), (0, -0.40, 0.02))
    add_sphere("Pelvis", body, m_arm, (0.22, 0.34, 0.20), (0, 0.44, -0.02))
    for k in range(4):
        add_box(f"SpinePlate_{k}", body, m_trim, (0.12, 0.16, 0.14), (0, -0.14 + k * 0.22, 0.24), (0.35, 0, 0), bevel=0.015)

    # Articulated Neck + Horned Dragon Cranium + Fanged Jaw
    neck = make_empty("Neck", body, (0, -0.40, 0.12))
    add_tube("NeckTube", neck, m_arm, [(0, 0, 0), (0, -0.26, 0.18), (0, -0.48, 0.32)], [0.16, 0.13, 0.12], segs=10)
    head = make_empty("Head", neck, (0, -0.48, 0.32))
    add_box("Skull", head, m_arm, (0.22, 0.42, 0.18), (0, -0.18, 0.04), taper_top=0.72, bevel=0.025)
    jaw = make_empty("Jaw", head, (0, -0.08, -0.05))
    add_box("LowerJaw", jaw, m_trim, (0.16, 0.34, 0.08), (0, -0.14, -0.02), bevel=0.015)
    for sx in (-1.0, 1.0):
        add_sphere(f"Eye_{sx}", head, m_breath, (0.032, 0.036, 0.024), (sx * 0.095, -0.22, 0.08), segs=8, rings=6)
        add_tube(f"Horn_{sx}", head, m_trim, [(sx * 0.07, 0.0, 0.10), (sx * 0.15, 0.22, 0.22), (sx * 0.20, 0.42, 0.30)], [0.04, 0.026, 0.008], segs=6)

    # Breath VFX node (hidden on non-attack poses!)
    breath_node = make_empty("BreathVfx", head, (0, -0.36, -0.02))
    if not is_variant_b:
        # Variant A (Eclipse): Blazing Crimson Red Laser beam!
        add_cyl("LaserRay", breath_node, m_breath, 0.055, 0.025, 0.95, segs=10, loc=(0, -0.46, -0.04), rot=(math.pi / 2 + 0.08, 0, 0))
    else:
        # Variant B (Solaris): Black & Purple Fire Quasar Meteor!
        add_sphere("QuasarCore", breath_node, m_dark_core, (0.14, 0.14, 0.14), (0, -0.34, -0.02), segs=12, rings=8)
        add_torus("QuasarHalo", breath_node, m_breath, 0.19, 0.045, loc=(0, -0.34, -0.02), rot=(0.6, 0.4, 0))

    # Tucked talons (flying posture)
    for sx in (-1.0, 1.0):
        add_tube(f"ForeLeg_{sx}", body, m_arm, [(sx * 0.22, -0.22, -0.08), (sx * 0.26, -0.14, -0.32), (sx * 0.24, -0.28, -0.44)], [0.07, 0.055, 0.04], segs=7)
        add_tube(f"HindLeg_{sx}", body, m_arm, [(sx * 0.20, 0.36, -0.06), (sx * 0.24, 0.48, -0.30), (sx * 0.22, 0.34, -0.44)], [0.075, 0.055, 0.04], segs=7)

    # Articulated Tail with Focus Lens Tip!
    tail = make_empty("Tail", body, (0, 0.68, -0.02))
    add_tube("TailSeg", tail, m_arm, [(0, 0, 0), (0, 0.42, -0.08), (0, 0.86, 0.04), (0, 1.24, 0.16)], [0.13, 0.095, 0.06, 0.025], segs=8)
    add_sphere("TailLens", tail, m_glow, (0.09, 0.14, 0.09), (0, 1.28, 0.18), segs=10, rings=7)

    # Giant articulated L & R wings!
    wing_l = add_wing_membrane("Wing_L", body, m_arm, m_wing, sgn=1.0)
    wing_l.location = (0.20, -0.08, 0.14)
    wing_r = add_wing_membrane("Wing_R", body, m_arm, m_wing, sgn=-1.0)
    wing_r.location = (-0.20, -0.08, 0.14)

    return {
        "tt": tt,
        "body": body,
        "neck": neck,
        "jaw": jaw,
        "tail": tail,
        "wing_l": wing_l,
        "wing_r": wing_r,
        "breath": breath_node,
    }


def render_to_buf(scene, tmp_path, buf, sheet_w, rows, row_idx, col_idx, fsize):
    scene.render.filepath = tmp_path
    bpy.ops.render.render(write_still=True)
    im = bpy.data.images.load(tmp_path, check_existing=False)
    px = list(im.pixels)
    bpy.data.images.remove(im)
    dst_y0 = ((rows - 1) - row_idx) * fsize
    dst_x0 = col_idx * fsize
    for fy in range(fsize):
        s_off = fy * fsize * 4
        d_off = ((dst_y0 + fy) * sheet_w + dst_x0) * 4
        buf[d_off : d_off + fsize * 4] = px[s_off : s_off + fsize * 4]


def save_sheet(name, path, w, h, buf):
    img = bpy.data.images.new(name, width=w, height=h, alpha=True)
    img.pixels.foreach_set(buf)
    img.filepath_raw = path
    img.file_format = "PNG"
    img.save()
    bpy.data.images.remove(img)


def main():
    t0 = time.time()
    out_dir = os.path.abspath(os.path.join("assets", "atlases", "v600"))
    tmp_dir = os.path.abspath(os.path.join("build", "blender_tmp_v600"))
    os.makedirs(out_dir, exist_ok=True)
    os.makedirs(tmp_dir, exist_ok=True)
    tmp_png = os.path.join(tmp_dir, "frame.png")

    # 1. BAKE ALL 12 SUPER-WEAPONS (4 states x 12 rows @ 144px)
    wf = 144
    w_cols = 4
    w_rows = 12
    w_w, w_h = w_cols * wf, w_rows * wf
    w_buf = [0.0] * (w_w * w_h * 4)
    weapon_entries = {}
    row_i = 0
    for pal in FACTIONS:
        # Siege Artillery row
        for st in range(4):
            clear_scene()
            setup_scene(wf, samples=10, ortho_scale=3.45, target_z=1.08, elev_deg=34.0, rim_hex=pal["glow"])
            build_siege_artillery(pal, st)
            render_to_buf(bpy.context.scene, tmp_png, w_buf, w_w, w_rows, row_i, st, wf)
        weapon_entries[pal["siege_id"]] = {"row": row_i, "cols": 4, "frameSize": wf, "anchorX": 0.5, "anchorY": 0.78}
        row_i += 1
        # Ultimate Reactor row
        for st in range(4):
            clear_scene()
            setup_scene(wf, samples=10, ortho_scale=3.55, target_z=1.12, elev_deg=34.0, rim_hex=pal["glow"])
            build_ultimate_reactor(pal, st)
            render_to_buf(bpy.context.scene, tmp_png, w_buf, w_w, w_rows, row_i, st, wf)
        weapon_entries[pal["reactor_id"]] = {"row": row_i, "cols": 4, "frameSize": wf, "anchorX": 0.5, "anchorY": 0.78}
        row_i += 1
    save_sheet("weapons_v600", os.path.join(out_dir, "weapons_v600_sheet.png"), w_w, w_h, w_buf)
    print(f"[V600_BAKE] Baked 12 Super-Weapons (48 frames @ {wf}px) in {time.time() - t0:.1f}s")

    # 2. BAKE ALL 12 APEX FLYING DRAGONS (2 sheets x 6 rows x 24 cols [8 dirs x 3 poses] @ 112px)
    df = 112
    d_cols = 24  # dir * 3 + pose (0=WingsUp, 1=WingsDown, 2=RoarAttack)
    d_rows = 6
    d_w, d_h = d_cols * df, d_rows * df
    dragon_entries = {}

    for sheet_tag, is_b in (("dragons_a_v600_sheet.png", False), ("dragons_b_v600_sheet.png", True)):
        ts = time.time()
        d_buf = [0.0] * (d_w * d_h * 4)
        for r_idx, pal in enumerate(FACTIONS):
            spec_id = pal["dragon_b_id"] if is_b else pal["dragon_a_id"]
            clear_scene()
            setup_scene(df, samples=8, ortho_scale=3.85, target_z=1.08, elev_deg=34.0, rim_hex=pal["glow"])
            rig = build_apex_dragon(pal, is_variant_b=is_b)
            for dir_i in range(8):
                yaw = dir_i * (math.pi * 0.25)
                rig["tt"].rotation_euler = (0.0, 0.0, (math.pi * 0.5) - yaw)
                for p_i in range(3):
                    # 0=WingsUp, 1=WingsDown, 2=RoarAttack
                    if p_i == 0:
                        rig["body"].location.z = 1.12
                        rig["wing_l"].rotation_euler = (0.0, -0.34, 0.0)
                        rig["wing_r"].rotation_euler = (0.0, 0.34, 0.0)
                        rig["jaw"].rotation_euler = (0.0, 0.0, 0.0)
                        rig["tail"].rotation_euler = (0.0, 0.0, 0.22)
                        rig["breath"].scale = (0.001, 0.001, 0.001)
                    elif p_i == 1:
                        rig["body"].location.z = 0.96
                        rig["wing_l"].rotation_euler = (0.0, 0.42, 0.0)
                        rig["wing_r"].rotation_euler = (0.0, -0.42, 0.0)
                        rig["jaw"].rotation_euler = (0.06, 0.0, 0.0)
                        rig["tail"].rotation_euler = (0.0, 0.0, -0.22)
                        rig["breath"].scale = (0.001, 0.001, 0.001)
                    else:
                        rig["body"].location.z = 1.06
                        rig["wing_l"].rotation_euler = (0.0, -0.24, -0.18)
                        rig["wing_r"].rotation_euler = (0.0, 0.24, 0.18)
                        rig["jaw"].rotation_euler = (-0.52, 0.0, 0.0)
                        rig["tail"].rotation_euler = (0.14, 0.0, 0.12)
                        rig["breath"].scale = (1.0, 1.0, 1.0)
                    bpy.context.view_layer.update()
                    render_to_buf(bpy.context.scene, tmp_png, d_buf, d_w, d_rows, r_idx, dir_i * 3 + p_i, df)
            dragon_entries[spec_id] = {
                "asset": f"assets/atlases/v600/{sheet_tag}",
                "row": r_idx,
                "dirs": 8,
                "posesPerDir": 3,
                "frameSize": df,
                "anchorX": 0.5,
                "anchorY": 0.62,
            }
        save_sheet(sheet_tag, os.path.join(out_dir, sheet_tag), d_w, d_h, d_buf)
        print(f"[V600_BAKE] Baked {sheet_tag} (144 frames @ {df}px) in {time.time() - ts:.1f}s")

    manifest = {
        "schemaVersion": "6.0.0",
        "generatedBy": "tool/blender_build_weapons_and_dragons_v600.py (Blender 3.6.23 EEVEE)",
        "weaponsAsset": "assets/atlases/v600/weapons_v600_sheet.png",
        "weapons": weapon_entries,
        "dragons": dragon_entries,
    }
    manifest_path = os.path.abspath(os.path.join("assets", "atlases", "v600_arsenal_manifest.json"))
    with open(manifest_path, "w", encoding="utf-8") as f:
        json.dump(manifest, f, indent=2, sort_keys=True)
    print(f"[V600_BAKE] TOTAL DONE in {time.time() - t0:.1f}s -> {manifest_path}")


if __name__ == "__main__":
    main()
