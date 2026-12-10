"""
TERRAVEIN: SOVEREIGNS OF 3021 (v6.2.0+40)
Blender 3.6.23 Headless PBR + Pyroclastic VFX Baking Pipeline:
  1. Ultra-detailed 3D Helioprism Thermo-Photonic Guided Missile
     (`solar_missile_v620_sheet.png`: 8x1 frames @ 160x192 px, 1280x192 RGBA)
     Used by `wep_solar_siege_colossus` (full cannon-exit -> turnover -> terminal dive)
     and `ult_solar_vance_helionova` (stratospheric homing ICBM).
  2. 4-Stage Helionova-Omega Volumetric Pyroclastic Detonation Sequence
     (`helionova_explosion_v620_sheet.png`: 4x4 = 16 frames @ 320x256 px, 1280x1024 RGBA)
     Faithful 1:1 to `explosao_da_ULTIMATE HELIONOVA-Omega.jpeg`:
       - Stage 01 (frames 0..1): Ignicao / Blinding White-Gold-Cyan Flash + Star Rays
       - Stage 02 (frames 2..4): Expansao / Boiling Incandescent Pyroclastic Fireball
       - Stage 03 (frames 5..9): Condensacao / Glowing Stem + Twin Mach 3.4 Toroidal Wilson Rings + Wide Debris Skirt
       - Stage 04 (frames 10..15): Pluma Madura / Towering Sculpted Cauliflower Mushroom Cloud (+3.8 deg shear) & Fade
"""

import json
import math
import os
import random
import sys
import time

import bpy
from mathutils import Euler, Vector

OUT_DIR = r"d:\Exo_game\assets\atlases\v620"
TMP_DIR = r"C:\Users\Wagner Oliveira\.gemini\antigravity\brain\c0327cae-294a-44f2-b705-e7cd63c7a1dc\scratch\v620_blender_frames"
MANIFEST_PATH = r"d:\Exo_game\assets\atlases\v620_solar_ordnance_manifest.json"

os.makedirs(OUT_DIR, exist_ok=True)
os.makedirs(TMP_DIR, exist_ok=True)


def clear_scene():
    bpy.ops.wm.read_factory_settings(use_empty=True)


def setup_render(width, height, samples=20, use_bloom=True):
    scene = bpy.context.scene
    scene.render.engine = "BLENDER_EEVEE"
    scene.render.resolution_x = width
    scene.render.resolution_y = height
    scene.render.resolution_percentage = 100
    scene.render.film_transparent = True
    scene.render.image_settings.file_format = "PNG"
    scene.render.image_settings.color_mode = "RGBA"
    scene.render.image_settings.compression = 6
    scene.eevee.taa_render_samples = samples
    scene.eevee.use_gtao = True
    scene.eevee.gtao_distance = 0.65
    scene.eevee.use_bloom = use_bloom
    scene.eevee.bloom_threshold = 1.05
    scene.eevee.bloom_intensity = 0.14
    scene.eevee.bloom_radius = 5.5
    scene.view_settings.view_transform = "Filmic"
    scene.view_settings.look = "Medium High Contrast"
    scene.view_settings.exposure = 0.12

    world = bpy.data.worlds.new("ExoWorld")
    scene.world = world
    world.use_nodes = True
    bg = world.node_tree.nodes.get("Background")
    if bg:
        bg.inputs[0].default_value = (0.04, 0.06, 0.10, 1.0)
        bg.inputs[1].default_value = 0.35
    return scene


def add_light(name, kind, loc, rot_deg, energy, color, size=2.0):
    ld = bpy.data.lights.new(name=name, type=kind)
    ld.energy = energy
    ld.color = color
    if kind == "AREA":
        ld.size = size
    elif kind == "POINT":
        ld.shadow_soft_size = size
    elif kind == "SUN":
        ld.angle = math.radians(12.0)
    obj = bpy.data.objects.new(name=name, object_data=ld)
    bpy.context.collection.objects.link(obj)
    obj.location = loc
    obj.rotation_euler = tuple(math.radians(a) for a in rot_deg)
    return obj


def make_pbr_mat(name, color, metallic=0.2, roughness=0.35, emission=None, emission_strength=0.0, coat=0.0):
    mat = bpy.data.materials.new(name=name)
    mat.use_nodes = True
    nt = mat.node_tree
    bsdf = nt.nodes.get("Principled BSDF")
    bsdf.inputs["Base Color"].default_value = (*color, 1.0)
    bsdf.inputs["Metallic"].default_value = metallic
    bsdf.inputs["Roughness"].default_value = roughness
    if "Clearcoat" in bsdf.inputs:
        bsdf.inputs["Clearcoat"].default_value = coat
    if emission is not None and emission_strength > 0.0:
        if "Emission" in bsdf.inputs:
            bsdf.inputs["Emission"].default_value = (*emission, 1.0)
        if "Emission Strength" in bsdf.inputs:
            bsdf.inputs["Emission Strength"].default_value = emission_strength
    return mat


def make_plume_mat(name, inner_col, outer_col, strength=8.0, alpha_pow=1.45, alpha_scale=0.88):
    mat = bpy.data.materials.new(name=name)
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
    lw.inputs["Blend"].default_value = 0.42
    tex_coord = nt.nodes.new("ShaderNodeTexCoord")
    sep = nt.nodes.new("ShaderNodeSeparateXYZ")
    nt.links.new(tex_coord.outputs["Generated"], sep.inputs["Vector"])

    # Facing factor (1 at center, 0 at silhouette)
    inv = nt.nodes.new("ShaderNodeMath")
    inv.operation = "SUBTRACT"
    inv.inputs[0].default_value = 1.0
    nt.links.new(lw.outputs["Facing"], inv.inputs[1])

    pw = nt.nodes.new("ShaderNodeMath")
    pw.operation = "POWER"
    pw.inputs[1].default_value = alpha_pow
    nt.links.new(inv.outputs["Value"], pw.inputs[0])

    # Vertical fade toward tail tip (z=0 is tip, z=1 is nozzle base)
    v_ramp = nt.nodes.new("ShaderNodeValToRGB")
    v_ramp.color_ramp.elements[0].position = 0.0
    v_ramp.color_ramp.elements[0].color = (0.0, 0.0, 0.0, 1.0)
    v_ramp.color_ramp.elements[1].position = 0.88
    v_ramp.color_ramp.elements[1].color = (1.0, 1.0, 1.0, 1.0)
    nt.links.new(sep.outputs["Z"], v_ramp.inputs["Fac"])

    mul1 = nt.nodes.new("ShaderNodeMath")
    mul1.operation = "MULTIPLY"
    nt.links.new(pw.outputs["Value"], mul1.inputs[0])
    nt.links.new(v_ramp.outputs["Color"], mul1.inputs[1])

    mul2 = nt.nodes.new("ShaderNodeMath")
    mul2.operation = "MULTIPLY"
    mul2.inputs[1].default_value = alpha_scale
    nt.links.new(mul1.outputs["Value"], mul2.inputs[0])

    c_mix = nt.nodes.new("ShaderNodeMix")
    c_mix.data_type = "RGBA"
    c_mix.inputs[6].default_value = (*outer_col, 1.0)
    c_mix.inputs[7].default_value = (*inner_col, 1.0)
    nt.links.new(pw.outputs["Value"], c_mix.inputs[0])

    nt.links.new(c_mix.outputs[2], emis.inputs["Color"])
    emis.inputs["Strength"].default_value = strength
    nt.links.new(mul2.outputs["Value"], mix_sh.inputs["Fac"])
    nt.links.new(transp.outputs["BSDF"], mix_sh.inputs[1])
    nt.links.new(emis.outputs["Emission"], mix_sh.inputs[2])
    nt.links.new(mix_sh.outputs["Shader"], out.inputs["Surface"])
    return mat


def link_new(mesh_op_result, name, mat, parent=None, smooth=True):
    obj = bpy.context.active_object
    obj.name = name
    if mat:
        obj.data.materials.append(mat)
    if smooth:
        for poly in obj.data.polygons:
            poly.use_smooth = True
    if parent:
        obj.parent = parent
    return obj


def build_and_render_solar_missile():
    """
    Renders 8 crisp upright (+Z = nose tip, -Z = thruster exhaust) 3D PBR frames
    of the Helioprism Thermo-Photonic Guided Missile @ 160x192 px:
      - Frames 0..3: Ignition / Climb (bright golden-amber rocket plume + axial roll)
      - Frames 4..5: Stratospheric Boost / Cruise (hyper-luminous cyan-gold ion plume)
      - Frames 6..7: Terminal Supersonic Dive (intense reentry diamond glow & shock skirt)
    """
    clear_scene()
    scene = setup_render(160, 192, samples=24, use_bloom=False)
    scene.view_settings.exposure = -0.35

    # Studio 3-point + dramatic cyan-gold rim lighting (zenithal-NW standard)
    add_light("Key", "AREA", (-3.4, -3.8, 3.8), (52, 0, -42), 210.0, (1.0, 0.95, 0.86), size=2.6)
    add_light("Fill", "AREA", (3.8, -2.5, 1.6), (72, 0, 56), 72.0, (0.64, 0.86, 1.0), size=3.2)
    add_light("RimGold", "AREA", (2.2, 3.6, 2.8), (118, 0, 148), 165.0, (1.0, 0.78, 0.28), size=2.2)
    add_light("NozzleBounce", "POINT", (0.0, -1.1, -1.45), (0, 0, 0), 48.0, (1.0, 0.50, 0.10), size=0.7)

    cam_d = bpy.data.cameras.new("MissileCam")
    cam_d.type = "ORTHO"
    cam_d.ortho_scale = 4.38
    cam = bpy.data.objects.new("MissileCam", cam_d)
    bpy.context.collection.objects.link(cam)
    cam.location = (0.0, -7.4, -0.05)
    cam.rotation_euler = (math.radians(86.5), 0.0, 0.0)
    scene.camera = cam

    m_plat = make_pbr_mat("Platinum", (0.88, 0.92, 0.97), metallic=0.44, roughness=0.22, coat=0.45)
    m_plat_mid = make_pbr_mat("PlatinumShade", (0.50, 0.58, 0.69), metallic=0.66, roughness=0.28, coat=0.2)
    m_gold = make_pbr_mat("SolarGold", (0.98, 0.72, 0.12), metallic=0.94, roughness=0.19, coat=0.35)
    m_gold_dark = make_pbr_mat("SolarBronze", (0.62, 0.41, 0.08), metallic=0.90, roughness=0.30)
    m_titanium = make_pbr_mat("DarkTitanium", (0.11, 0.16, 0.23), metallic=0.86, roughness=0.32)
    m_cyan = make_pbr_mat("NooCyan", (0.06, 0.88, 1.0), metallic=0.1, roughness=0.12, emission=(0.0, 0.82, 1.0), emission_strength=3.6)
    m_core_hot = make_pbr_mat("CoreHot", (1.0, 0.90, 0.56), metallic=0.0, roughness=0.1, emission=(1.0, 0.76, 0.24), emission_strength=4.8)

    root = bpy.data.objects.new("MissileRoot", None)
    bpy.context.collection.objects.link(root)
    # Balanced vertical offset so diamond tip and full flaming exhaust both sit comfortably inside 160x192
    root.location = (0.0, 0.0, 0.14)

    # 1. Precision Glowing Cyan Prism Nose Tip (z: 1.30 -> 1.54)
    bpy.ops.mesh.primitive_cone_add(vertices=8, radius1=0.072, radius2=0.006, depth=0.24, location=(0, 0, 1.42))
    link_new(None, "PrismTip", m_cyan, root, smooth=False)

    # 2. Sleek Seamless Lofted Ogive Ceramic-Platinum Warhead (z: 0.62 -> 1.31)
    ogive_steps = [
        (0.62, 0.278),
        (0.76, 0.266),
        (0.90, 0.240),
        (1.03, 0.200),
        (1.14, 0.150),
        (1.23, 0.102),
        (1.31, 0.068),
    ]
    segs = 32
    o_verts = []
    o_faces = []
    for z, r in ogive_steps:
        for s in range(segs):
            a = (s / segs) * math.tau
            o_verts.append((math.cos(a) * r, math.sin(a) * r, z))
    for ri in range(len(ogive_steps) - 1):
        b0 = ri * segs
        b1 = (ri + 1) * segs
        for s in range(segs):
            sn = (s + 1) % segs
            o_faces.append((b0 + s, b0 + sn, b1 + sn, b1 + s))
    ome = bpy.data.meshes.new("SmoothOgiveMesh")
    ome.from_pydata(o_verts, [], o_faces)
    ome.update()
    oobj = bpy.data.objects.new("SmoothOgive", ome)
    bpy.context.collection.objects.link(oobj)
    oobj.data.materials.append(m_plat)
    for p in ome.polygons:
        p.use_smooth = True
    oobj.parent = root

    # Gold crown collar at upper warhead transition
    bpy.ops.mesh.primitive_torus_add(major_radius=0.148, minor_radius=0.019, major_segments=32, minor_segments=12, location=(0, 0, 1.14))
    link_new(None, "WarheadGoldBand", m_gold, root)

    # Recessed cyan optical seeker ring near nose apex
    bpy.ops.mesh.primitive_torus_add(major_radius=0.105, minor_radius=0.016, major_segments=28, minor_segments=12, location=(0, 0, 1.225))
    link_new(None, "SeekerRing", m_cyan, root)

    # 4 raised gold armor strakes curving up the ogive warhead
    for k in range(4):
        ang = k * math.pi * 0.5 + math.pi * 0.25
        bpy.ops.mesh.primitive_cube_add(size=1.0, location=(math.cos(ang) * 0.195, math.sin(ang) * 0.195, 0.90))
        obj = link_new(None, f"OgiveRib_{k}", m_gold, root, smooth=False)
        obj.scale = (0.042, 0.026, 0.52)
        obj.rotation_euler = Euler((0.0, math.radians(-19.0), ang), "XYZ")

    # 3. Warhead Collar & Helioprism Diamond Emblem Band (z: 0.42 -> 0.63)
    bpy.ops.mesh.primitive_cylinder_add(vertices=32, radius=0.292, depth=0.075, location=(0, 0, 0.60))
    link_new(None, "CollarGoldTop", m_gold, root)
    bpy.ops.mesh.primitive_cylinder_add(vertices=32, radius=0.258, depth=0.14, location=(0, 0, 0.50))
    link_new(None, "CollarNeck", m_titanium, root)
    bpy.ops.mesh.primitive_torus_add(major_radius=0.268, minor_radius=0.021, major_segments=32, minor_segments=12, location=(0, 0, 0.50))
    link_new(None, "CollarCyanGlow", m_cyan, root)
    bpy.ops.mesh.primitive_cylinder_add(vertices=32, radius=0.296, depth=0.068, location=(0, 0, 0.41))
    link_new(None, "CollarGoldBot", m_gold, root)

    # 4 Forward Swept Guidance Canards (gold edged titanium)
    for k in range(4):
        ang = k * math.pi * 0.5
        bpy.ops.mesh.primitive_cube_add(size=1.0, location=(math.cos(ang) * 0.36, math.sin(ang) * 0.36, 0.49))
        fin = link_new(None, f"Canard_{k}", m_gold, root, smooth=False)
        fin.scale = (0.21, 0.026, 0.14)
        fin.rotation_euler = Euler((0.0, math.radians(34.0), ang), "XYZ")

    # 4. Main Armored Payload Fuselage (z: -0.64 -> 0.40)
    bpy.ops.mesh.primitive_cylinder_add(vertices=32, radius=0.282, depth=1.04, location=(0, 0, -0.12))
    link_new(None, "MainHull", m_plat, root)

    # Panelled mid-grey pressure bands & beveled gold clamping rings
    for rz, rr, rd, rm in [
        (0.16, 0.294, 0.055, m_plat_mid),
        (0.02, 0.304, 0.048, m_gold),
        (-0.14, 0.290, 0.090, m_titanium),
        (-0.28, 0.306, 0.052, m_gold),
        (-0.46, 0.294, 0.060, m_plat_mid),
        (-0.62, 0.312, 0.066, m_gold),
    ]:
        bpy.ops.mesh.primitive_cylinder_add(vertices=32, radius=rr, depth=rd, location=(0, 0, rz))
        link_new(None, f"Band_{rz:.2f}", rm, root)

    # 4 Glowing Diamond Core Windows + 8 Longitudinal Cyan Energy Conduits on hull
    for k in range(4):
        ang = k * math.pi * 0.5
        # Central bright sapphire-cyan diamond reactor gem encased in gold bezel
        bx, by = math.cos(ang) * 0.296, math.sin(ang) * 0.296
        bpy.ops.mesh.primitive_cube_add(size=1.0, location=(bx, by, -0.14))
        bez = link_new(None, f"DiamondBezel_{k}", m_gold, root, smooth=False)
        bez.scale = (0.045, 0.12, 0.12)
        bez.rotation_euler = Euler((math.radians(45.0), 0.0, ang), "XYZ")

        gx, gy = math.cos(ang) * 0.310, math.sin(ang) * 0.310
        bpy.ops.mesh.primitive_cube_add(size=1.0, location=(gx, gy, -0.14))
        gem = link_new(None, f"DiamondGem_{k}", m_cyan, root, smooth=False)
        gem.scale = (0.036, 0.078, 0.078)
        gem.rotation_euler = Euler((math.radians(45.0), 0.0, ang), "XYZ")

        # Paired vertical cyan conduit pipes flanking the armor plates
        for s_off in (-0.28, 0.28):
            ca = ang + s_off
            cx, cy = math.cos(ca) * 0.286, math.sin(ca) * 0.286
            bpy.ops.mesh.primitive_cylinder_add(vertices=10, radius=0.019, depth=0.92, location=(cx, cy, -0.12))
            link_new(None, f"Conduit_{k}_{s_off:.2f}", m_cyan, root)

        # Raised beveled platinum dorsal rib plates at 45 deg
        pa = ang + math.pi * 0.25
        bpy.ops.mesh.primitive_cube_add(size=1.0, location=(math.cos(pa) * 0.278, math.sin(pa) * 0.278, -0.12))
        rib = link_new(None, f"ArmorPlate_{k}", m_plat_mid, root, smooth=False)
        rib.scale = (0.055, 0.135, 0.88)
        rib.rotation_euler = Euler((0.0, 0.0, pa), "XYZ")

    # 5. Aft Booster Skirt, Hydraulic Actuators & Cruciform Delta Fins (z: -1.04 -> -0.64)
    bpy.ops.mesh.primitive_cone_add(vertices=32, radius1=0.335, radius2=0.285, depth=0.36, location=(0, 0, -0.82))
    link_new(None, "AftSkirt", m_titanium, root)
    bpy.ops.mesh.primitive_torus_add(major_radius=0.332, minor_radius=0.025, major_segments=32, minor_segments=12, location=(0, 0, -0.99))
    link_new(None, "AftGoldLip", m_gold_dark, root)

    for k in range(4):
        ang = k * math.pi * 0.5
        ca, sa = math.cos(ang), math.sin(ang)
        # Main delta wing fin built from prism mesh for crisp silhouette
        verts = [
            (0.27, -0.028, -0.44),
            (0.27,  0.028, -0.44),
            (0.68, -0.012, -0.92),
            (0.68,  0.012, -0.92),
            (0.62, -0.014, -1.14),
            (0.62,  0.014, -1.14),
            (0.29, -0.030, -1.02),
            (0.29,  0.030, -1.02),
        ]
        faces = [
            (0, 2, 4, 6), (1, 7, 5, 3),
            (0, 1, 3, 2), (2, 3, 5, 4),
            (4, 5, 7, 6), (6, 7, 1, 0),
        ]
        me = bpy.data.meshes.new(f"DeltaFinMesh_{k}")
        me.from_pydata(verts, [], faces)
        me.update()
        fobj = bpy.data.objects.new(f"DeltaFin_{k}", me)
        bpy.context.collection.objects.link(fobj)
        fobj.data.materials.append(m_plat)
        fobj.rotation_euler = (0.0, 0.0, ang)
        fobj.parent = root

        # Gleaming gold leading blade along delta fin edge
        bpy.ops.mesh.primitive_cube_add(size=1.0, location=(ca * 0.485, sa * 0.485, -0.68))
        blade = link_new(None, f"FinEdge_{k}", m_gold, root, smooth=False)
        blade.scale = (0.048, 0.042, 0.62)
        blade.rotation_euler = Euler((0.0, math.radians(-40.5), ang), "XYZ")

        # Glowing cyan stabilizer tip vent
        bpy.ops.mesh.primitive_cube_add(size=1.0, location=(ca * 0.652, sa * 0.652, -1.03))
        tip = link_new(None, f"FinTip_{k}", m_cyan, root, smooth=False)
        tip.scale = (0.032, 0.028, 0.21)
        tip.rotation_euler = Euler((0.0, math.radians(15.0), ang), "XYZ")

        # Diagonal gold thruster strut at 45 deg
        pa = ang + math.pi * 0.25
        bpy.ops.mesh.primitive_cylinder_add(vertices=10, radius=0.024, depth=0.34, location=(math.cos(pa) * 0.325, math.sin(pa) * 0.325, -0.82))
        strut = link_new(None, f"AftStrut_{k}", m_gold, root)
        strut.rotation_euler = Euler((0.0, math.radians(-11.0), pa), "XYZ")

    # 6. Vectoring Bell Nozzle & Radiant Plasma Throat (z: -1.24 -> -0.99)
    bpy.ops.mesh.primitive_cone_add(vertices=28, radius1=0.255, radius2=0.175, depth=0.25, location=(0, 0, -1.11))
    link_new(None, "NozzleBell", m_titanium, root)
    bpy.ops.mesh.primitive_uv_sphere_add(segments=20, ring_count=12, radius=0.19, location=(0, 0, -1.20))
    throat = link_new(None, "NozzleThroat", m_core_hot, root)
    throat.scale = (1.0, 1.0, 0.55)

    # 7. Layered Vivid Rocket Plume & Mach Diamonds (deep fiery orange-gold & ion-cyan without washout!)
    m_plume_outer_fire = make_plume_mat("PlumeOuterFire", (1.0, 0.54, 0.06), (0.88, 0.14, 0.01), strength=2.6, alpha_pow=0.95, alpha_scale=0.94)
    m_plume_outer_ion = make_plume_mat("PlumeOuterIon", (0.18, 0.92, 1.0), (0.02, 0.42, 0.96), strength=2.8, alpha_pow=0.95, alpha_scale=0.94)
    m_plume_core = make_plume_mat("PlumeCore", (1.0, 0.98, 0.84), (1.0, 0.72, 0.16), strength=4.2, alpha_pow=1.05, alpha_scale=0.98)
    m_mach_ring = make_plume_mat("MachRing", (0.28, 0.92, 1.0), (1.0, 0.74, 0.22), strength=2.2, alpha_pow=2.6, alpha_scale=0.24)

    bpy.ops.mesh.primitive_cone_add(vertices=24, radius1=0.015, radius2=0.27, depth=1.18, location=(0, 0, -1.78))
    plume_outer = link_new(None, "PlumeOuter", m_plume_outer_fire, root)

    bpy.ops.mesh.primitive_cone_add(vertices=20, radius1=0.010, radius2=0.155, depth=0.92, location=(0, 0, -1.65))
    plume_core = link_new(None, "PlumeCore", m_plume_core, root)

    mach_diamonds = []
    for di, dz in enumerate((-1.42, -1.68, -1.94)):
        bpy.ops.mesh.primitive_uv_sphere_add(segments=16, ring_count=10, radius=0.12 - di * 0.024, location=(0, 0, dz))
        md = link_new(None, f"MachDiamond_{di}", m_core_hot, root)
        md.scale = (0.78, 0.78, 1.45)
        mach_diamonds.append((md, dz))

    # Supersonic aerodynamic Mach shock collar around warhead (visible in boost & terminal dive frames!)
    bpy.ops.mesh.primitive_cone_add(vertices=36, radius1=0.72, radius2=0.11, depth=1.15, location=(0, 0, 0.74))
    mach_cone = link_new(None, "ReentryMachCone", m_mach_ring, root)

    frame_paths = []
    for f in range(8):
        roll_deg = f * 22.5 + 14.0
        root.rotation_euler = (0.0, 0.0, math.radians(roll_deg))
        pulse = 1.0 + 0.14 * math.sin(f * 1.95)
        is_ion = f in (4, 5)
        is_dive = f in (6, 7)

        plume_outer.data.materials[0] = m_plume_outer_ion if is_ion else m_plume_outer_fire
        plume_outer.scale = (1.06 if is_dive else 0.96, 1.06 if is_dive else 0.96, (1.02 if is_ion else 0.90) * pulse)
        plume_core.scale = (1.08 if is_dive else 0.95, 1.08 if is_dive else 0.95, 0.96 * (1.08 - 0.08 * (f % 2)))
        for di, (md, dz) in enumerate(mach_diamonds):
            md.location.z = dz - (0.04 if f % 2 == 1 else 0.0)
            s = (1.12 if is_dive else 0.92) * (1.0 - di * 0.08)
            md.scale = (0.72 * s, 0.72 * s, 1.38 * s)

        mach_cone.hide_render = not (is_ion or is_dive)
        if is_ion:
            mach_cone.scale = (0.78, 0.78, 0.72)
            mach_cone.location.z = 0.86
        elif is_dive:
            mach_cone.scale = (1.02 if f == 6 else 1.10, 1.02 if f == 6 else 1.10, 0.96)
            mach_cone.location.z = 0.72

        out_fp = os.path.join(TMP_DIR, f"missile_{f:02d}.png")
        scene.render.filepath = out_fp
        bpy.ops.render.render(write_still=True)
        frame_paths.append(out_fp)
    return frame_paths


def make_pyro_material(name, fire_heat=0.85, core_col=(1.0, 0.97, 0.82), mid_col=(1.0, 0.56, 0.10),
                       smoke_lit=(0.88, 0.80, 0.68), smoke_dark=(0.24, 0.20, 0.18),
                       noise_scale=2.9, emission_power=8.5, alpha_global=1.0, seed_offset=0.0):
    """
    Rich displaced-cauliflower pyroclastic cloud material mixing boiling blackbody fire
    in recessed thermal crevices with sunlit warm volcanic smoke crowns and soft feathered rims.
    """
    mat = bpy.data.materials.new(name=name)
    mat.use_nodes = True
    mat.blend_method = "BLEND"
    mat.shadow_method = "HASHED"
    nt = mat.node_tree
    nt.nodes.clear()

    out = nt.nodes.new("ShaderNodeOutputMaterial")
    mix_alpha = nt.nodes.new("ShaderNodeMixShader")
    transp = nt.nodes.new("ShaderNodeBsdfTransparent")
    bsdf = nt.nodes.new("ShaderNodeBsdfPrincipled")
    bsdf.inputs["Roughness"].default_value = 0.94
    bsdf.inputs["Specular"].default_value = 0.06
    bsdf.inputs["Subsurface"].default_value = 0.18
    bsdf.inputs["Subsurface Color"].default_value = (*mid_col, 1.0)

    tc = nt.nodes.new("ShaderNodeTexCoord")
    mapping = nt.nodes.new("ShaderNodeMapping")
    mapping.inputs["Location"].default_value = (seed_offset, seed_offset * 0.7, seed_offset * 0.4)
    nt.links.new(tc.outputs["Object"], mapping.inputs["Vector"])

    n1 = nt.nodes.new("ShaderNodeTexNoise")
    n1.inputs["Scale"].default_value = noise_scale
    n1.inputs["Detail"].default_value = 9.0
    n1.inputs["Roughness"].default_value = 0.66
    n1.inputs["Distortion"].default_value = 0.85
    nt.links.new(mapping.outputs["Vector"], n1.inputs["Vector"])

    n2 = nt.nodes.new("ShaderNodeTexVoronoi")
    n2.feature = "F1"
    n2.inputs["Scale"].default_value = noise_scale * 1.65
    nt.links.new(mapping.outputs["Vector"], n2.inputs["Vector"])

    comb = nt.nodes.new("ShaderNodeMath")
    comb.operation = "MULTIPLY_ADD"
    comb.inputs[1].default_value = 0.68
    nt.links.new(n1.outputs["Fac"], comb.inputs[0])
    nt.links.new(n2.outputs["Distance"], comb.inputs[2])

    # Smoke albedo ramp (dark volcanic charcoal valleys -> sunlit warm ivory/ochre crests)
    s_ramp = nt.nodes.new("ShaderNodeValToRGB")
    s_ramp.color_ramp.elements[0].position = 0.28
    s_ramp.color_ramp.elements[0].color = (*smoke_dark, 1.0)
    e_mid = s_ramp.color_ramp.elements.new(0.62)
    e_mid.color = (
        smoke_dark[0] * 0.42 + smoke_lit[0] * 0.58,
        smoke_dark[1] * 0.42 + smoke_lit[1] * 0.58,
        smoke_dark[2] * 0.42 + smoke_lit[2] * 0.58,
        1.0,
    )
    s_ramp.color_ramp.elements[-1].position = 0.94
    s_ramp.color_ramp.elements[-1].color = (*smoke_lit, 1.0)
    nt.links.new(comb.outputs["Value"], s_ramp.inputs["Fac"])
    nt.links.new(s_ramp.outputs["Color"], bsdf.inputs["Base Color"])

    # Blackbody internal fire glow peaking inside hot turbulent folds (driven by `fire_heat` & normal orientation)
    geom = nt.nodes.new("ShaderNodeNewGeometry")
    sep_n = nt.nodes.new("ShaderNodeSeparateXYZ")
    nt.links.new(geom.outputs["Normal"], sep_n.inputs["Vector"])

    # Under-lit boost (bottom faces facing ground blast glow warmer!)
    under = nt.nodes.new("ShaderNodeMapRange")
    under.inputs["From Min"].default_value = -0.95
    under.inputs["From Max"].default_value = 0.85
    under.inputs["To Min"].default_value = 0.34
    under.inputs["To Max"].default_value = -0.18
    nt.links.new(sep_n.outputs["Z"], under.inputs["Value"])

    inv_n = nt.nodes.new("ShaderNodeMath")
    inv_n.operation = "SUBTRACT"
    inv_n.inputs[0].default_value = 1.05
    nt.links.new(n1.outputs["Fac"], inv_n.inputs[1])

    heat_sum = nt.nodes.new("ShaderNodeMath")
    heat_sum.operation = "ADD"
    nt.links.new(inv_n.outputs["Value"], heat_sum.inputs[0])
    nt.links.new(under.outputs["Result"], heat_sum.inputs[1])

    heat_bias = nt.nodes.new("ShaderNodeMath")
    heat_bias.operation = "MULTIPLY"
    heat_bias.inputs[1].default_value = fire_heat
    nt.links.new(heat_sum.outputs["Value"], heat_bias.inputs[0])

    f_ramp = nt.nodes.new("ShaderNodeValToRGB")
    f_ramp.color_ramp.elements[0].position = 0.24
    f_ramp.color_ramp.elements[0].color = (0.0, 0.0, 0.0, 1.0)
    f1 = f_ramp.color_ramp.elements.new(0.46)
    f1.color = (0.78, 0.22, 0.02, 1.0)
    f2 = f_ramp.color_ramp.elements.new(0.68)
    f2.color = (*mid_col, 1.0)
    f_ramp.color_ramp.elements[-1].position = 0.90
    f_ramp.color_ramp.elements[-1].color = (*core_col, 1.0)
    nt.links.new(heat_bias.outputs["Value"], f_ramp.inputs["Fac"])
    nt.links.new(f_ramp.outputs["Color"], bsdf.inputs["Emission"])
    bsdf.inputs["Emission Strength"].default_value = emission_power

    # Crisp bump detail for billowing cauliflower texture
    bump = nt.nodes.new("ShaderNodeBump")
    bump.inputs["Strength"].default_value = 0.72
    bump.inputs["Distance"].default_value = 0.18
    nt.links.new(comb.outputs["Value"], bump.inputs["Height"])
    nt.links.new(bump.outputs["Normal"], bsdf.inputs["Normal"])

    # Soft Fresnel rim feathering so overlapping spheres blend seamlessly into a dense volumetric cloud
    lw = nt.nodes.new("ShaderNodeLayerWeight")
    lw.inputs["Blend"].default_value = 0.46
    rim_inv = nt.nodes.new("ShaderNodeMath")
    rim_inv.operation = "SUBTRACT"
    rim_inv.inputs[0].default_value = 1.0
    nt.links.new(lw.outputs["Facing"], rim_inv.inputs[1])

    rim_ramp = nt.nodes.new("ShaderNodeMapRange")
    rim_ramp.inputs["From Min"].default_value = 0.05
    rim_ramp.inputs["From Max"].default_value = 0.56
    rim_ramp.inputs["To Min"].default_value = 0.0
    rim_ramp.inputs["To Max"].default_value = alpha_global
    nt.links.new(rim_inv.outputs["Value"], rim_ramp.inputs["Value"])

    nt.links.new(rim_ramp.outputs["Result"], mix_alpha.inputs["Fac"])
    nt.links.new(transp.outputs["BSDF"], mix_alpha.inputs[1])
    nt.links.new(bsdf.outputs["BSDF"], mix_alpha.inputs[2])
    nt.links.new(mix_alpha.outputs["Shader"], out.inputs["Surface"])
    return mat


def make_wilson_ring_mat(name, alpha_val=0.72, warm_tint=0.22):
    """Translucent turbulent white-silver Mach 3.4 toroidal condensation ring (Wilson Cloud)."""
    mat = bpy.data.materials.new(name=name)
    mat.use_nodes = True
    mat.blend_method = "BLEND"
    mat.shadow_method = "NONE"
    nt = mat.node_tree
    nt.nodes.clear()

    out = nt.nodes.new("ShaderNodeOutputMaterial")
    mix_a = nt.nodes.new("ShaderNodeMixShader")
    transp = nt.nodes.new("ShaderNodeBsdfTransparent")
    emis = nt.nodes.new("ShaderNodeEmission")

    tc = nt.nodes.new("ShaderNodeTexCoord")
    noise = nt.nodes.new("ShaderNodeTexNoise")
    noise.inputs["Scale"].default_value = 4.6
    noise.inputs["Detail"].default_value = 7.0
    noise.inputs["Roughness"].default_value = 0.62
    noise.inputs["Distortion"].default_value = 0.45
    nt.links.new(tc.outputs["Object"], noise.inputs["Vector"])

    lw = nt.nodes.new("ShaderNodeLayerWeight")
    lw.inputs["Blend"].default_value = 0.48
    inv = nt.nodes.new("ShaderNodeMath")
    inv.operation = "SUBTRACT"
    inv.inputs[0].default_value = 1.0
    nt.links.new(lw.outputs["Facing"], inv.inputs[1])

    pw = nt.nodes.new("ShaderNodeMath")
    pw.operation = "POWER"
    pw.inputs[1].default_value = 0.85
    nt.links.new(inv.outputs["Value"], pw.inputs[0])

    n_map = nt.nodes.new("ShaderNodeMapRange")
    n_map.inputs["From Min"].default_value = 0.22
    n_map.inputs["From Max"].default_value = 0.76
    n_map.inputs["To Min"].default_value = 0.58
    n_map.inputs["To Max"].default_value = 1.0
    nt.links.new(noise.outputs["Fac"], n_map.inputs["Value"])

    m1 = nt.nodes.new("ShaderNodeMath")
    m1.operation = "MULTIPLY"
    nt.links.new(pw.outputs["Value"], m1.inputs[0])
    nt.links.new(n_map.outputs["Result"], m1.inputs[1])

    m2 = nt.nodes.new("ShaderNodeMath")
    m2.operation = "MULTIPLY"
    m2.inputs[1].default_value = alpha_val
    nt.links.new(m1.outputs["Value"], m2.inputs[0])

    c_col = (
        0.95 + 0.05 * warm_tint,
        0.96 + 0.02 * warm_tint,
        0.99 - 0.10 * warm_tint,
        1.0,
    )
    emis.inputs["Color"].default_value = c_col
    emis.inputs["Strength"].default_value = 3.85

    nt.links.new(m2.outputs["Value"], mix_a.inputs["Fac"])
    nt.links.new(transp.outputs["BSDF"], mix_a.inputs[1])
    nt.links.new(emis.outputs["Emission"], mix_a.inputs[2])
    nt.links.new(mix_a.outputs["Shader"], out.inputs["Surface"])
    return mat


def add_displaced_puff(name, loc, scale, mat, disp_strength=0.22, disp_size=0.65, seed=0):
    bpy.ops.mesh.primitive_ico_sphere_add(subdivisions=3, radius=1.0, location=loc)
    obj = bpy.context.active_object
    obj.name = name
    obj.scale = scale
    obj.rotation_euler = (seed * 0.71, seed * 1.13, seed * 0.53)
    for p in obj.data.polygons:
        p.use_smooth = True
    tex = bpy.data.textures.new(f"Tex_{name}", type="CLOUDS")
    tex.noise_scale = disp_size
    tex.noise_depth = 3
    mod = obj.modifiers.new(name="Displace", type="DISPLACE")
    mod.texture = tex
    mod.strength = disp_strength
    obj.data.materials.append(mat)
    return obj


def build_and_render_helionova_explosion():
    """
    Renders 16 iconic pyroclastic volumetric frames (320x256 RGBA) matching 1:1
    the 4-stage Helionova-Omega detonation reference sheet:
      - Frames 0..1  : 01. IGNICAO / FLASH
      - Frames 2..4  : 02. EXPANSAO / FIREBALL
      - Frames 5..9  : 03. CONDENSACAO / TOROIDAL WILSON RINGS (twin white Mach 3.4 rings)
      - Frames 10..15: 04. PLUMA MADURA / MUSHROOM CLOUD (+3.8 deg wind-shear drift & soft decay)
    Ground contact baseline sits cleanly around normalized Y = 0.80 from top of each 320x256 cell.
    """
    rng = random.Random(3021)
    cap_seeds = []
    for ring_i, (cnt, rad, z_off, sz) in enumerate([
        (14, 0.94, -0.06, 0.56),
        (12, 0.74, 0.24, 0.56),
        (8, 0.44, 0.50, 0.54),
        (3, 0.14, 0.60, 0.56),
        (10, 0.56, -0.26, 0.48),
    ]):
        for k in range(cnt):
            a = (k / cnt) * math.tau + ring_i * 0.43 + rng.uniform(-0.10, 0.10)
            r = rad * rng.uniform(0.88, 1.09)
            cap_seeds.append((math.cos(a) * r, math.sin(a) * r, z_off + rng.uniform(-0.07, 0.07), sz * rng.uniform(0.90, 1.14), rng.uniform(0, 20)))

    # Dense twin-ring overlapping debris skirt so the base cloud forms ONE continuous rolling dust wave!
    skirt_seeds = []
    for ring_k, (cnt, rmin, rmax, smin, smax) in enumerate([
        (18, 0.36, 0.78, 0.36, 0.52),
        (24, 0.76, 1.24, 0.38, 0.56),
    ]):
        for k in range(cnt):
            a = (k / cnt) * math.tau + ring_k * 0.28 + rng.uniform(-0.07, 0.07)
            r = rng.uniform(rmin, rmax)
            sz = rng.uniform(smin, smax)
            skirt_seeds.append((math.cos(a) * r, math.sin(a) * r, sz * (0.46 if ring_k == 0 else 0.38), sz, rng.uniform(0, 20)))

    stem_seeds = []
    for k in range(16):
        u = k / 15.0
        a = k * 1.65
        r = 0.15 * (1.0 - 0.28 * math.sin(u * math.pi))
        sz = 0.52 - 0.14 * math.sin(u * math.pi)
        stem_seeds.append((u, math.cos(a) * r, math.sin(a) * r, sz, rng.uniform(0, 20)))

    frame_paths = []
    for f in range(16):
        t = f / 15.0
        clear_scene()
        scene = setup_render(320, 256, samples=16, use_bloom=False)
        scene.view_settings.view_transform = "Filmic"
        scene.view_settings.look = "High Contrast"
        scene.view_settings.exposure = -0.82

        # Warm zenithal-NW cinematic sunlight + slate blue atmospheric fill shadow
        add_light("SunNW", "SUN", (-4, -4, 6), (44, 0, -38), 2.8, (1.0, 0.90, 0.72))
        add_light("CoolSky", "AREA", (6, -3, 5), (62, 0, 54), 55.0, (0.44, 0.58, 0.80), size=6.0)

        cam_d = bpy.data.cameras.new("ExpCam")
        cam_d.type = "ORTHO"
        cam_d.ortho_scale = 7.75
        cam = bpy.data.objects.new("ExpCam", cam_d)
        bpy.context.collection.objects.link(cam)
        cam.location = (0.0, -11.0, 4.45)
        cam.rotation_euler = (math.radians(77.0), 0.0, 0.0)
        scene.camera = cam

        fade_out = 1.0 if f <= 11 else max(0.28, 1.0 - (f - 11) * 0.17)
        shear_x = math.sin(math.radians(3.8)) * (0.4 + 2.6 * t)

        if f <= 1:
            # STAGE 01: IGNICAO / FLASH (0.0s) — rich vivid golden-white detonation star flare
            p = f
            core_r = 0.52 + p * 0.58
            m_flash_core = make_plume_mat("FlashCore", (1.0, 1.0, 0.95), (1.0, 0.72, 0.14), strength=5.6, alpha_pow=0.85, alpha_scale=0.99)
            m_flash_halo = make_plume_mat("FlashHalo", (1.0, 0.62, 0.12), (0.85, 0.22, 0.02) if p == 1 else (0.14, 0.78, 0.98), strength=2.6, alpha_pow=2.55, alpha_scale=0.82)

            bpy.ops.mesh.primitive_uv_sphere_add(segments=28, ring_count=18, radius=core_r, location=(0, 0, 0.66))
            link_new(None, "FlashCoreBall", m_flash_core)
            bpy.ops.mesh.primitive_uv_sphere_add(segments=28, ring_count=18, radius=core_r * (2.15 if p == 0 else 1.72), location=(0, 0, 0.66))
            halo = link_new(None, "FlashHaloBall", m_flash_halo)
            halo.scale = (1.32, 1.12, 0.90)

            bpy.ops.mesh.primitive_cylinder_add(vertices=36, radius=core_r * (2.45 if p == 0 else 1.95), depth=0.14, location=(0, 0, 0.20))
            link_new(None, "FlashGround", m_flash_halo)

            ray_mat = make_plume_mat("StarRay", (1.0, 0.98, 0.86), (1.0, 0.62, 0.10), strength=4.6, alpha_pow=0.95, alpha_scale=0.95)
            for ri, (ang_d, r_len, r_w) in enumerate([
                (0, 3.25, 0.14), (90, 2.25, 0.12), (45, 1.85, 0.085), (-45, 1.85, 0.085),
                (22, 1.38, 0.06), (-22, 1.38, 0.06), (67, 1.25, 0.06), (-67, 1.25, 0.06),
            ]):
                sc = 1.0 if p == 0 else 0.84
                bpy.ops.mesh.primitive_uv_sphere_add(segments=12, ring_count=8, radius=1.0, location=(0, -0.4, 0.62))
                ray = link_new(None, f"StarRay_{ri}", ray_mat)
                ray.scale = (r_len * sc, 0.05, r_w * sc)
                ray.rotation_euler = (0.0, math.radians(ang_d), 0.0)

            if p == 1:
                m_early_fire = make_pyro_material("EarlyFire", fire_heat=1.08, core_col=(1.0, 0.94, 0.68), mid_col=(1.0, 0.38, 0.03), smoke_lit=(0.82, 0.42, 0.12), smoke_dark=(0.24, 0.08, 0.03), emission_power=3.1, noise_scale=2.2, alpha_global=0.97, seed_offset=0.6)
                for ci, (cx, cy, cz, cs, sd) in enumerate(cap_seeds[:24]):
                    add_displaced_puff(f"EF_{ci}", (cx * 0.96, cy * 0.96, 0.72 + cz * 0.60), (cs * 0.95, cs * 0.95, cs * 0.85), m_early_fire, 0.18, 0.72, sd)

        elif f <= 4:
            # STAGE 02: EXPANSAO / BOILING INCANDESCENT FIREBALL (deep orange-amber plasma crevices + sunlit cream core!)
            u = (f - 2) / 2.0
            dome_r = 1.25 + u * 0.56
            dome_z = 0.78 + u * 0.72
            add_light("FireCoreLight", "POINT", (0, -1.2, dome_z), (0, 0, 0), 190.0, (1.0, 0.62, 0.16), size=1.4)

            m_fire = make_pyro_material(
                "FireballDome",
                fire_heat=1.05 - u * 0.16,
                core_col=(1.0, 0.95, 0.70),
                mid_col=(1.0, 0.36, 0.02),
                smoke_lit=(0.86, 0.50, 0.18),
                smoke_dark=(0.24, 0.09, 0.04),
                noise_scale=2.25 + u * 0.25,
                emission_power=2.95 - u * 0.45,
                alpha_global=0.98,
                seed_offset=f * 0.42,
            )
            m_dust = make_pyro_material(
                "EarlyDust",
                fire_heat=0.42 - u * 0.08,
                core_col=(1.0, 0.78, 0.34),
                mid_col=(0.90, 0.38, 0.06),
                smoke_lit=(0.68, 0.56, 0.43),
                smoke_dark=(0.18, 0.13, 0.10),
                noise_scale=2.6,
                emission_power=1.65,
                alpha_global=0.94,
                seed_offset=f * 0.31 + 3.0,
            )

            m_hot = make_plume_mat("InnerSun", (1.0, 0.96, 0.76), (1.0, 0.46, 0.05), strength=3.8, alpha_pow=1.0, alpha_scale=0.98)
            bpy.ops.mesh.primitive_uv_sphere_add(segments=24, ring_count=16, radius=dome_r * 0.78, location=(0, 0, dome_z * 0.94))
            link_new(None, "InnerSunBall", m_hot)

            for ci, (cx, cy, cz, cs, sd) in enumerate(cap_seeds):
                px = cx * dome_r + shear_x * 0.25
                py = cy * dome_r
                pz = max(0.30, dome_z + cz * dome_r * 0.82)
                add_displaced_puff(f"FB_{ci}", (px, py, pz), (cs * (0.98 + u * 0.24),) * 3, m_fire, 0.17, 0.70, sd + u * 0.8)

            skirt_r = 1.24 + u * 0.56
            for si, (sx, sy, sz_z, ss, sd) in enumerate(skirt_seeds):
                add_displaced_puff(f"DS_{si}", (sx * skirt_r, sy * skirt_r * 0.72, sz_z * (0.85 + u * 0.25)), (ss * 1.15, ss * 1.05, ss * 0.64), m_dust, 0.16, 0.74, sd)

            if f == 4:
                m_ring = make_wilson_ring_mat("ShockInit", alpha_val=0.68, warm_tint=0.25)
                bpy.ops.mesh.primitive_torus_add(major_radius=2.18, minor_radius=0.16, major_segments=56, minor_segments=16, location=(0, 0, dome_z * 0.98))
                ring = link_new(None, "ShockRingInit", m_ring)
                ring.scale = (1.0, 0.96, 0.30)

        else:
            # STAGE 03 (frames 5..9): CONDENSACAO / TWIN TOROIDAL WILSON RINGS (MACH 3.4)
            # STAGE 04 (frames 10..15): PLUMA MADURA / TOWERING SCULPTED VOLCANIC MUSHROOM CLOUD
            u = (f - 5) / 10.0
            in_wilson = f <= 10
            stem_h = 1.98 + math.sin(min(1.0, u * 1.12) * math.pi * 0.5) * 1.16
            cap_r = 1.48 + math.sin(u * math.pi * 0.55) * 0.38
            cap_z = stem_h + 0.16
            cap_x = shear_x * 0.58

            add_light("StemGlowLight", "POINT", (cap_x * 0.5, -1.4, stem_h * 0.52), (0, 0, 0), 210.0 * (1.15 - 0.50 * u), (1.0, 0.58, 0.14), size=1.6)
            add_light("UnderCapGlow", "POINT", (cap_x, -0.9, cap_z - 0.52), (0, 0, 0), 260.0 * (1.20 - 0.52 * u), (1.0, 0.52, 0.12), size=1.5)

            cap_heat = max(0.40, 0.96 - u * 0.54)
            stem_heat = max(0.62, 1.06 - u * 0.40)

            m_cap = make_pyro_material(
                "MushroomCap",
                fire_heat=cap_heat,
                core_col=(1.0, 0.94, 0.68),
                mid_col=(1.0, 0.42, 0.04),
                smoke_lit=(0.78 - u * 0.08, 0.70 - u * 0.08, 0.60 - u * 0.06),
                smoke_dark=(0.20 - u * 0.03, 0.15 - u * 0.02, 0.13 - u * 0.02),
                noise_scale=2.35 + u * 0.35,
                emission_power=2.65 * (1.08 - 0.48 * u),
                alpha_global=0.98 * fade_out,
                seed_offset=f * 0.24,
            )
            m_stem = make_pyro_material(
                "MushroomStem",
                fire_heat=stem_heat,
                core_col=(1.0, 0.93, 0.64),
                mid_col=(1.0, 0.40, 0.03),
                smoke_lit=(0.68, 0.54, 0.40),
                smoke_dark=(0.17, 0.12, 0.10),
                noise_scale=2.7,
                emission_power=2.95 * (1.04 - 0.36 * u),
                alpha_global=0.98 * fade_out,
                seed_offset=f * 0.30 + 7.0,
            )
            m_skirt = make_pyro_material(
                "DebrisSkirt",
                fire_heat=max(0.24, 0.52 - u * 0.28),
                core_col=(1.0, 0.80, 0.36),
                mid_col=(0.92, 0.38, 0.05),
                smoke_lit=(0.70, 0.59, 0.46),
                smoke_dark=(0.19, 0.14, 0.11),
                noise_scale=2.65,
                emission_power=1.65 * (1.0 - 0.48 * u),
                alpha_global=0.96 * fade_out,
                seed_offset=f * 0.18 + 13.0,
            )

            m_stem_core = make_plume_mat("StemCore", (1.0, 0.94, 0.68), (1.0, 0.40, 0.04), strength=3.2 * (1.0 - 0.38 * u), alpha_pow=1.1, alpha_scale=0.90 * fade_out)
            bpy.ops.mesh.primitive_cylinder_add(vertices=20, radius=0.34, depth=stem_h * 0.95, location=(cap_x * 0.5, 0, stem_h * 0.52))
            sc_obj = link_new(None, "StemCoreCyl", m_stem_core)
            sc_obj.rotation_euler = (0.0, math.radians(3.8 * (0.4 + 0.8 * u)), 0.0)

            for ki, (su, sx, sy, ss, sd) in enumerate(stem_seeds):
                pz = 0.26 + su * (stem_h - 0.16)
                px = sx + cap_x * su
                flare = 1.42 if su < 0.20 or su > 0.84 else 0.92
                add_displaced_puff(f"ST_{ki}", (px, sy, pz), (ss * flare, ss * flare, ss * 1.12), m_stem, 0.16, 0.68, sd + u * 0.7)

            for ci, (cx, cy, cz, cs, sd) in enumerate(cap_seeds):
                px = cap_x + cx * cap_r
                py = cy * cap_r * 0.95
                pz = cap_z + cz * (cap_r * 0.64)
                puff_s = cs * (1.06 + u * 0.18)
                add_displaced_puff(f"CP_{ci}", (px, py, pz), (puff_s * 1.14, puff_s * 1.05, puff_s * 0.88), m_cap, 0.18, 0.68, sd + u * 0.6)

            skirt_r = 1.72 + u * 0.58
            for si, (sx, sy, sz_z, ss, sd) in enumerate(skirt_seeds):
                add_displaced_puff(f"SK_{si}", (sx * skirt_r, sy * skirt_r * 0.70, sz_z * (0.98 + u * 0.20)), (ss * 1.24, ss * 1.12, ss * 0.68), m_skirt, 0.10, 1.15, sd + u * 0.4)

            if in_wilson:
                wu = (f - 5) / 5.0
                ring_alpha = math.sin(min(1.0, (wu + 0.16) / 1.16) * math.pi) * 0.92
                if ring_alpha > 0.05:
                    m_w1 = make_wilson_ring_mat("WilsonUpper", alpha_val=ring_alpha, warm_tint=0.14)
                    r1 = cap_r * (1.36 + wu * 0.34)
                    bpy.ops.mesh.primitive_torus_add(
                        major_radius=r1, minor_radius=0.25 + wu * 0.04,
                        major_segments=56, minor_segments=18,
                        location=(cap_x * 0.92, 0.0, cap_z - 0.12 + wu * 0.14),
                    )
                    w1 = link_new(None, "WilsonRingUpper", m_w1)
                    w1.scale = (1.0, 0.96, 0.26)
                    tex1 = bpy.data.textures.new("WTex1", type="CLOUDS")
                    tex1.noise_scale = 0.76
                    d1 = w1.modifiers.new("WDisp1", type="DISPLACE")
                    d1.texture = tex1
                    d1.strength = 0.11

                    m_wtop = make_wilson_ring_mat("WilsonCrown", alpha_val=ring_alpha * 0.66, warm_tint=0.10)
                    bpy.ops.mesh.primitive_torus_add(
                        major_radius=r1 * 0.84, minor_radius=0.16,
                        major_segments=48, minor_segments=14,
                        location=(cap_x, 0.0, cap_z + 0.34 + wu * 0.10),
                    )
                    wt = link_new(None, "WilsonRingCrown", m_wtop)
                    wt.scale = (1.0, 0.96, 0.22)

                    m_w2 = make_wilson_ring_mat("WilsonStem", alpha_val=ring_alpha * 0.86, warm_tint=0.26)
                    r2 = 0.96 + wu * 0.34
                    bpy.ops.mesh.primitive_torus_add(
                        major_radius=r2, minor_radius=0.15 + wu * 0.03,
                        major_segments=44, minor_segments=14,
                        location=(cap_x * 0.52, 0.0, stem_h * 0.56 + wu * 0.10),
                    )
                    w2 = link_new(None, "WilsonRingStem", m_w2)
                    w2.scale = (1.0, 0.96, 0.24)

        out_fp = os.path.join(TMP_DIR, f"helionova_{f:02d}.png")
        scene.render.filepath = out_fp
        bpy.ops.render.render(write_still=True)
        frame_paths.append(out_fp)
    return frame_paths


def pack_sheets(missile_paths, exp_paths):
    try:
        from PIL import Image, ImageFilter, ImageEnhance
    except ImportError:
        sys.exit("Pillow required to pack atlases — run post-pack step with system Python.")

    # Pack 8x1 missile sheet (1280 x 192)
    mw, mh = 160, 192
    m_sheet = Image.new("RGBA", (mw * 8, mh), (0, 0, 0, 0))
    for i, p in enumerate(missile_paths):
        im = Image.open(p).convert("RGBA")
        im = ImageEnhance.Sharpness(im).enhance(1.18)
        m_sheet.paste(im, (i * mw, 0))
    m_out = os.path.join(OUT_DIR, "solar_missile_v620_sheet.png")
    m_sheet.save(m_out, optimize=True)

    # Pack 4x4 Helionova-Omega explosion sheet (1280 x 1024)
    ew, eh = 320, 256
    e_sheet = Image.new("RGBA", (ew * 4, eh * 4), (0, 0, 0, 0))
    for i, p in enumerate(exp_paths):
        im = Image.open(p).convert("RGBA")
        im = ImageEnhance.Contrast(im).enhance(1.08)
        col = i % 4
        row = i // 4
        e_sheet.paste(im, (col * ew, row * eh))
    e_out = os.path.join(OUT_DIR, "helionova_explosion_v620_sheet.png")
    e_sheet.save(e_out, optimize=True)

    manifest = {
        "schema": "6.2.0",
        "generator": "tool/blender_build_solar_ordnance_and_helionova_vfx_v620.py",
        "blenderVersion": bpy.app.version_string,
        "missileSheet": {
            "asset": "assets/atlases/v620/solar_missile_v620_sheet.png",
            "cols": 8,
            "rows": 1,
            "frameWidth": mw,
            "frameHeight": mh,
            "frames": 8,
            "noseAnchorY": 0.14,
            "centerAnchorY": 0.44,
        },
        "explosionSheet": {
            "asset": "assets/atlases/v620/helionova_explosion_v620_sheet.png",
            "cols": 4,
            "rows": 4,
            "frameWidth": ew,
            "frameHeight": eh,
            "frames": 16,
            "groundAnchorX": 0.50,
            "groundAnchorY": 0.86,
            "stages": {
                "flash": [0, 1],
                "fireball": [2, 4],
                "wilsonToroidalRings": [5, 9],
                "matureMushroomCloud": [10, 15],
            },
        },
    }
    with open(MANIFEST_PATH, "w", encoding="utf-8") as fh:
        json.dump(manifest, fh, indent=2)
    print(f"PACKED missile={os.path.getsize(m_out)}B explosion={os.path.getsize(e_out)}B")


def main():
    t0 = time.time()
    print("[v6.2.0] Building & rendering 8-frame Helioprism 3D missile...")
    mp = build_and_render_solar_missile()
    print(f"[v6.2.0] Missile done in {time.time() - t0:.1f}s. Rendering 16-frame Helionova-Omega explosion...")
    t1 = time.time()
    ep = build_and_render_helionova_explosion()
    print(f"[v6.2.0] Explosion done in {time.time() - t1:.1f}s.")
    # Save manifest marker so system Python can pack if Blender's bundled Python lacks Pillow
    try:
        pack_sheets(mp, ep)
    except SystemExit:
        print("NEED_EXTERNAL_PIL_PACK")


if __name__ == "__main__":
    main()
