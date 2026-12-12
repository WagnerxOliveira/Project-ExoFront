"""
TERRAVEIN: SOVEREIGNS OF 3021 (v7.1.0+49)
Headless Blender 3.6.23 (bpy EEVEE PBR + 42-Bone HelionovaExplosionRig Armature) — HYDROGEN-BOMB edition.

Renders RAW 2x-SSAA RGBA frames into the conversation scratch folder (Pillow packs/downsamples them):
  1. 64 Mushroom frames (render 1024x1280 -> game 512x640, isometric elevation asin(0.64), ground anchor (0.5, 0.84),
     frame == 26.0 x 32.5 game cells) timed to the existing detonation audio (6 phases, 0.0 .. 16.0 s).
  2. Deep navigable crater (R_outer 6.5 cells, -3.2 cells): 4 excavation stages x (back layer + front crest layer).
  3. 12 seamless periodic fissure-fire frames (holdout-occluded by the rim).
  4. Documentation beauty / wireframe / X-ray renders + `rig_audit.json`.

Strictly NEVER touches any audio from the reference video.
"""

import json
import math
import os
import time

import bpy
import bmesh
import numpy as np
from mathutils import Euler, Matrix, Vector

SCRATCH_DIR = (
    r"C:\Users\Wagner Oliveira\.gemini\antigravity\brain"
    r"\c0327cae-294a-44f2-b705-e7cd63c7a1dc\scratch\v700_helionova_frames"
)
AUDIO_META_PATH = os.path.join(SCRATCH_DIR, "audio_meta.json")
RIG_AUDIT_PATH = os.path.join(SCRATCH_DIR, "rig_audit.json")


def clear_scene():
    bpy.ops.wm.read_factory_settings(use_empty=True)


def setup_eevee(
    width,
    height,
    samples=14,
    transparent=True,
    bloom=True,
    bloom_int=0.045,
    bg_rgb=(0.03, 0.06, 0.11),
):
    scene = bpy.context.scene
    scene.render.engine = "BLENDER_EEVEE"
    scene.render.resolution_x = width
    scene.render.resolution_y = height
    scene.render.resolution_percentage = 100
    scene.render.film_transparent = transparent
    scene.render.image_settings.file_format = "PNG"
    scene.render.image_settings.color_mode = "RGBA"
    scene.render.image_settings.color_depth = "8"
    scene.render.image_settings.compression = 4

    scene.eevee.taa_render_samples = samples
    scene.eevee.use_gtao = True
    scene.eevee.gtao_distance = 0.85
    scene.eevee.use_bloom = bloom
    scene.eevee.bloom_threshold = 1.65
    scene.eevee.bloom_intensity = bloom_int if bloom else 0.0
    scene.eevee.bloom_radius = 2.2
    scene.eevee.bloom_clamp = 5.5

    scene.view_settings.view_transform = "Standard"
    scene.view_settings.look = "None"
    scene.view_settings.exposure = 0.0

    world = bpy.data.worlds.new("HelionovaWorld")
    scene.world = world
    world.use_nodes = True
    bg = world.node_tree.nodes.get("Background")
    if bg:
        bg.inputs[0].default_value = (bg_rgb[0], bg_rgb[1], bg_rgb[2], 1.0)
        bg.inputs[1].default_value = 0.80 if not transparent else 0.45


def add_lighting(core_energy=850.0, sun_energy=3.0, fill_energy=110.0):
    sun_data = bpy.data.lights.new("KeySun", type="SUN")
    sun_data.energy = sun_energy
    sun_data.color = (1.0, 0.94, 0.86)
    sun_obj = bpy.data.objects.new("KeySun", sun_data)
    bpy.context.collection.objects.link(sun_obj)
    sun_obj.rotation_euler = Euler((math.radians(48), math.radians(16), math.radians(-35)), "XYZ")

    fill_data = bpy.data.lights.new("FillSky", type="AREA")
    fill_data.energy = fill_energy
    fill_data.size = 14.0
    fill_data.color = (0.58, 0.78, 1.0)
    fill_obj = bpy.data.objects.new("FillSky", fill_data)
    bpy.context.collection.objects.link(fill_obj)
    fill_obj.location = (-7.5, -6.5, 9.0)
    direction = Vector((0.0, 0.0, 2.0)) - fill_obj.location
    fill_obj.rotation_euler = direction.to_track_quat("-Z", "Y").to_euler()

    core_data = bpy.data.lights.new("EpicenterUpGlow", type="POINT")
    core_data.energy = core_energy
    core_data.shadow_soft_size = 1.2
    core_data.color = (1.0, 0.52, 0.14)
    core_obj = bpy.data.objects.new("EpicenterUpGlow", core_data)
    bpy.context.collection.objects.link(core_obj)
    core_obj.location = (0.0, 0.0, 0.55)
    return core_obj


def add_camera(name="CamMain", location=(9.0, -9.0, 7.5), target=(0.0, 0.0, 2.55), ortho=True, ortho_scale=12.0):
    cam_data = bpy.data.cameras.new(name)
    if ortho:
        cam_data.type = "ORTHO"
        cam_data.ortho_scale = ortho_scale
    else:
        cam_data.type = "PERSP"
        cam_data.lens = 42.0
    cam_data.clip_start = 0.05
    cam_data.clip_end = 150.0
    cam_obj = bpy.data.objects.new(name, cam_data)
    bpy.context.collection.objects.link(cam_obj)
    cam_obj.location = Vector(location)
    direction = Vector(target) - cam_obj.location
    cam_obj.rotation_euler = direction.to_track_quat("-Z", "Y").to_euler()
    bpy.context.scene.camera = cam_obj
    return cam_obj


def set_camera_pose(cam_obj, azimuth_deg, elevation_deg, dist=16.0, target=(0.0, 0.0, 2.55), ortho_scale=12.0):
    az = math.radians(azimuth_deg)
    el = math.radians(elevation_deg)
    cx = target[0] + dist * math.cos(el) * math.sin(az)
    cy = target[1] - dist * math.cos(el) * math.cos(az)
    cz = target[2] + dist * math.sin(el)
    cam_obj.location = Vector((cx, cy, cz))
    cam_obj.data.ortho_scale = ortho_scale
    d = Vector(target) - cam_obj.location
    rot = d.to_track_quat("-Z", "Y").to_euler()
    cam_obj.rotation_euler = rot


def clean_alpha_file(filepath, boost_rgb=1.05, black_floor=0.018, gamma_pow=1.02, margin_zero_px=3):
    img = bpy.data.images.load(filepath, check_existing=False)
    img.colorspace_settings.name = "Non-Color"
    w, h = img.size[0], img.size[1]
    px = np.array(img.pixels[:], dtype=np.float32).reshape((h, w, 4))
    bpy.data.images.remove(img)

    rgb = px[:, :, :3]
    alpha = px[:, :, 3]
    lum = np.max(rgb, axis=2)

    mask_dim = lum < black_floor
    fade = np.clip((lum - black_floor * 0.4) / max(black_floor * 1.4, 1e-4), 0.0, 1.0)
    alpha = np.where(mask_dim & (alpha < 0.22), alpha * fade * 0.12, alpha)

    if margin_zero_px > 0:
        alpha[:margin_zero_px, :] = 0.0
        alpha[-margin_zero_px:, :] = 0.0
        alpha[:, :margin_zero_px] = 0.0
        alpha[:, -margin_zero_px:] = 0.0

    rgb = np.clip(rgb * boost_rgb, 0.0, 1.0)
    alpha = np.clip(np.power(np.clip(alpha, 0.0, 1.0), gamma_pow), 0.0, 1.0)
    rgb = np.where(alpha[:, :, None] > 0.004, rgb, 0.0)

    out_rgba = np.concatenate([rgb, alpha[:, :, None]], axis=2)
    out_img = bpy.data.images.new("CleanTmp", width=w, height=h, alpha=True)
    out_img.colorspace_settings.name = "Non-Color"
    out_img.pixels[:] = out_rgba.reshape(-1).tolist()
    out_img.filepath_raw = filepath
    out_img.file_format = "PNG"
    out_img.save()
    bpy.data.images.remove(out_img)


# ---------------------------------------------------------------------------
# 1. CANONICAL 42-BONE ARMATURE (`HelionovaExplosionRig`)
# ---------------------------------------------------------------------------
REST_CAP_Z = 2.40
REST_WILSON_LOWER_Z = 1.35
REST_WILSON_UPPER_Z = 1.85


def build_helionova_armature():
    arm_data = bpy.data.armatures.new("HelionovaExplosionRigData")
    arm_obj = bpy.data.objects.new("HelionovaExplosionRig", arm_data)
    bpy.context.collection.objects.link(arm_obj)
    bpy.context.view_layer.objects.active = arm_obj
    bpy.ops.object.mode_set(mode="EDIT")

    eb = arm_data.edit_bones
    bone_meta = []

    def make_bone(name, head, tail, parent=None, use_connect=False, align_z=(0.0, 0.0, 1.0)):
        b = eb.new(name)
        b.head = Vector(head)
        b.tail = Vector(tail)
        b.align_roll(Vector(align_z))
        if parent is not None:
            b.parent = parent
            b.use_connect = use_connect
        bone_meta.append({
            "name": name,
            "parent": parent.name if parent else None,
            "head": [round(float(v), 4) for v in head],
            "tail": [round(float(v), 4) for v in tail],
            "constraints": [],
        })
        return b

    b_root = make_bone("bone_blast_root", (0.0, 0.0, 0.0), (0.0, 0.0, 0.45), align_z=(0.0, 1.0, 0.0))
    make_bone("bone_flash_core", (0.0, 0.0, 0.10), (0.0, 0.0, 1.35), parent=b_root, align_z=(0.0, 1.0, 0.0))

    for k in range(8):
        ang = math.radians(k * 45.0)
        hx = 0.25 * math.cos(ang)
        hy = 0.25 * math.sin(ang)
        tx = 2.15 * math.cos(ang)
        ty = 2.15 * math.sin(ang)
        make_bone(f"bone_base_surge_{k + 1:02d}", (hx, hy, 0.05), (tx, ty, 0.28), parent=b_root)

    # Cap core centered at Z = REST_CAP_Z (2.40 BU)
    b_cap = make_bone("bone_cap_torus_core", (0.0, 0.0, REST_CAP_Z), (0.0, 0.0, REST_CAP_Z + 0.90), parent=b_root, align_z=(0.0, 1.0, 0.0))

    # 4 vertical telescopic stem bones evenly from 0.0 to REST_CAP_Z (0.60 each)
    prev = b_root
    for i in range(4):
        z0 = i * (REST_CAP_Z / 4.0)
        z1 = (i + 1) * (REST_CAP_Z / 4.0)
        st = make_bone(f"bone_stem_{i + 1:02d}", (0.0, 0.0, z0), (0.0, 0.0, z1), parent=prev, use_connect=(i > 0), align_z=(0.0, 1.0, 0.0))
        prev = st

    # 8 toroidal convection curl chains x 3 bones = 24 bones symmetrically around `bone_cap_torus_core`
    for k in range(8):
        ang = math.radians(k * 45.0)
        ca, sa = math.cos(ang), math.sin(ang)
        p0 = (0.38 * ca, 0.38 * sa, REST_CAP_Z)
        p1 = (1.15 * ca, 1.15 * sa, REST_CAP_Z + 0.56)
        p2 = (1.78 * ca, 1.78 * sa, REST_CAP_Z + 0.16)
        p3 = (1.58 * ca, 1.58 * sa, REST_CAP_Z - 0.42)
        bi = make_bone(f"bone_vortex_curl_{k + 1:02d}_inner_up", p0, p1, parent=b_cap)
        ba = make_bone(f"bone_vortex_curl_{k + 1:02d}_apex_out", p1, p2, parent=bi, use_connect=True)
        make_bone(f"bone_vortex_curl_{k + 1:02d}_outer_roll_down", p2, p3, parent=ba, use_connect=True)

    make_bone("bone_wilson_ring_lower", (0.0, 0.0, REST_WILSON_LOWER_Z), (1.75, 0.0, REST_WILSON_LOWER_Z), parent=b_root)
    make_bone("bone_wilson_ring_upper", (0.0, 0.0, REST_WILSON_UPPER_Z), (1.50, 0.0, REST_WILSON_UPPER_Z), parent=b_root)
    make_bone("bone_shockwave_front", (0.0, 0.0, 0.05), (0.0, 0.0, 1.75), parent=b_root, align_z=(0.0, 1.0, 0.0))

    bpy.ops.object.mode_set(mode="POSE")
    pb = arm_obj.pose.bones

    c_stretch = pb["bone_stem_04"].constraints.new("STRETCH_TO")
    c_stretch.target = arm_obj
    c_stretch.subtarget = "bone_cap_torus_core"
    c_stretch.rest_length = REST_CAP_Z / 4.0
    c_stretch.bulge = 0.0
    c_stretch.volume = "NO_VOLUME"

    # POSE space COPY_LOCATION blends owner rest Z -> target pose Z strictly along world Z!
    c_wl = pb["bone_wilson_ring_lower"].constraints.new("COPY_LOCATION")
    c_wl.target = arm_obj
    c_wl.subtarget = "bone_cap_torus_core"
    c_wl.target_space = "POSE"
    c_wl.owner_space = "POSE"
    c_wl.use_x = False
    c_wl.use_y = False
    c_wl.use_z = True
    c_wl.use_offset = False
    c_wl.influence = 0.64

    c_wu = pb["bone_wilson_ring_upper"].constraints.new("COPY_LOCATION")
    c_wu.target = arm_obj
    c_wu.subtarget = "bone_cap_torus_core"
    c_wu.target_space = "POSE"
    c_wu.owner_space = "POSE"
    c_wu.use_x = False
    c_wu.use_y = False
    c_wu.use_z = True
    c_wu.use_offset = False
    c_wu.influence = 0.82

    meta_by_name = {m["name"]: m for m in bone_meta}
    meta_by_name["bone_stem_04"]["constraints"].append("STRETCH_TO -> bone_cap_torus_core")
    meta_by_name["bone_wilson_ring_lower"]["constraints"].append("COPY_LOCATION(LOCAL Z, inf=0.48) -> bone_cap_torus_core")
    meta_by_name["bone_wilson_ring_upper"]["constraints"].append("COPY_LOCATION(LOCAL Z, inf=0.72) -> bone_cap_torus_core")

    bpy.ops.object.mode_set(mode="OBJECT")
    return arm_obj, bone_meta


# ---------------------------------------------------------------------------
# 2. PROCEDURAL SKINNED VOLUMETRIC BLAST MESHES + EEVEE BLEND SHADERS
# ---------------------------------------------------------------------------
def _enable_alpha_blend(mat, shadow="NONE"):
    mat.blend_method = "BLEND"
    mat.shadow_method = shadow
    mat.use_backface_culling = False


def make_emission_flare_shader(name):
    mat = bpy.data.materials.new(name)
    mat.use_nodes = True
    _enable_alpha_blend(mat, "NONE")
    nodes = mat.node_tree.nodes
    links = mat.node_tree.links
    nodes.clear()

    out = nodes.new("ShaderNodeOutputMaterial")
    mix_tr = nodes.new("ShaderNodeMixShader")
    trans = nodes.new("ShaderNodeBsdfTransparent")
    emit = nodes.new("ShaderNodeEmission")

    alpha_val = nodes.new("ShaderNodeValue")
    alpha_val.name = "AlphaControl"
    alpha_val.outputs[0].default_value = 1.0

    str_val = nodes.new("ShaderNodeValue")
    str_val.name = "EmitStrength"
    str_val.outputs[0].default_value = 20.0

    lw = nodes.new("ShaderNodeLayerWeight")
    lw.inputs["Blend"].default_value = 0.42
    grad = nodes.new("ShaderNodeValToRGB")
    grad.color_ramp.elements[0].position = 0.0
    grad.color_ramp.elements[0].color = (1.0, 0.99, 0.90, 1.0)
    grad.color_ramp.elements[1].position = 0.72
    grad.color_ramp.elements[1].color = (1.0, 0.64, 0.14, 1.0)

    inv = nodes.new("ShaderNodeMath")
    inv.operation = "SUBTRACT"
    inv.inputs[0].default_value = 1.0
    pw = nodes.new("ShaderNodeMath")
    pw.operation = "POWER"
    pw.inputs[1].default_value = 1.65
    mul_a = nodes.new("ShaderNodeMath")
    mul_a.operation = "MULTIPLY"

    links.new(lw.outputs["Facing"], grad.inputs["Fac"])
    links.new(grad.outputs["Color"], emit.inputs["Color"])
    links.new(str_val.outputs[0], emit.inputs["Strength"])

    links.new(lw.outputs["Facing"], inv.inputs[1])
    links.new(inv.outputs[0], pw.inputs[0])
    links.new(pw.outputs[0], mul_a.inputs[0])
    links.new(alpha_val.outputs[0], mul_a.inputs[1])

    links.new(mul_a.outputs[0], mix_tr.inputs["Fac"])
    links.new(trans.outputs["BSDF"], mix_tr.inputs[1])
    links.new(emit.outputs["Emission"], mix_tr.inputs[2])
    links.new(mix_tr.outputs["Shader"], out.inputs["Surface"])
    return mat


def make_pyroclastic_shader(name, is_cap=True):
    """Multi-phase plasma -> magma-boiling voronoi -> dark volcanic cauliflower cap lit amber below."""
    mat = bpy.data.materials.new(name)
    mat.use_nodes = True
    _enable_alpha_blend(mat, "NONE")
    nodes = mat.node_tree.nodes
    links = mat.node_tree.links
    nodes.clear()

    out = nodes.new("ShaderNodeOutputMaterial")
    mix_tr = nodes.new("ShaderNodeMixShader")
    trans = nodes.new("ShaderNodeBsdfTransparent")
    bsdf = nodes.new("ShaderNodeBsdfPrincipled")
    bsdf.inputs["Roughness"].default_value = 0.92
    if "Specular" in bsdf.inputs:
        bsdf.inputs["Specular"].default_value = 0.06

    cool_val = nodes.new("ShaderNodeValue")
    cool_val.name = "CoolFactor"
    cool_val.outputs[0].default_value = 0.25

    fade_val = nodes.new("ShaderNodeValue")
    fade_val.name = "OpacityFactor"
    fade_val.outputs[0].default_value = 1.0

    tc = nodes.new("ShaderNodeTexCoord")
    vor = nodes.new("ShaderNodeTexVoronoi")
    vor.feature = "DISTANCE_TO_EDGE"
    vor.inputs["Scale"].default_value = 3.6 if is_cap else 3.0

    noi = nodes.new("ShaderNodeTexNoise")
    noi.inputs["Scale"].default_value = 4.2
    noi.inputs["Detail"].default_value = 6.0
    noi.inputs["Roughness"].default_value = 0.65

    # Vertical heat weighting (underside glows amber-orange longest)
    sep = nodes.new("ShaderNodeSeparateXYZ")
    inv_z = nodes.new("ShaderNodeMapRange")
    inv_z.inputs["From Min"].default_value = 0.0
    inv_z.inputs["From Max"].default_value = 1.0
    inv_z.inputs["To Min"].default_value = 1.0
    inv_z.inputs["To Max"].default_value = 0.14

    fissure_hot = nodes.new("ShaderNodeMath")
    fissure_hot.operation = "SUBTRACT"
    fissure_hot.inputs[0].default_value = 1.0

    hot_cracks = nodes.new("ShaderNodeMath")
    hot_cracks.operation = "POWER"
    hot_cracks.inputs[1].default_value = 2.8

    underlit = nodes.new("ShaderNodeMath")
    underlit.operation = "MULTIPLY_ADD"

    # Modulate heat strongly by CoolFactor (hot white-gold early -> dark smoke + ember belly late)
    heat_rem = nodes.new("ShaderNodeMapRange")
    heat_rem.inputs["From Min"].default_value = 0.0
    heat_rem.inputs["From Max"].default_value = 1.0
    heat_rem.inputs["To Min"].default_value = 1.65
    heat_rem.inputs["To Max"].default_value = 0.10

    heat_prod = nodes.new("ShaderNodeMath")
    heat_prod.operation = "MULTIPLY"

    smoke_ramp = nodes.new("ShaderNodeValToRGB")
    smoke_ramp.color_ramp.elements[0].position = 0.22
    smoke_ramp.color_ramp.elements[0].color = (0.09, 0.08, 0.08, 1.0)
    smoke_ramp.color_ramp.elements[1].position = 0.80
    smoke_ramp.color_ramp.elements[1].color = (0.28, 0.25, 0.24, 1.0)

    emit_ramp = nodes.new("ShaderNodeValToRGB")
    cr = emit_ramp.color_ramp
    cr.elements[0].position = 0.0
    cr.elements[0].color = (0.02, 0.005, 0.0, 1.0)
    cr.elements[1].position = 0.42
    cr.elements[1].color = (0.95, 0.28, 0.03, 1.0)
    e2 = cr.elements.new(0.76)
    e2.color = (1.0, 0.58, 0.12, 1.0)
    e3 = cr.elements.new(0.95)
    e3.color = (1.0, 0.80, 0.34, 1.0)

    emit_strength = nodes.new("ShaderNodeMath")
    emit_strength.operation = "MULTIPLY"
    emit_strength.inputs[1].default_value = 1.0

    lw = nodes.new("ShaderNodeLayerWeight")
    lw.inputs["Blend"].default_value = 0.22
    inv_lw = nodes.new("ShaderNodeMath")
    inv_lw.operation = "SUBTRACT"
    inv_lw.inputs[0].default_value = 1.0
    soft_op = nodes.new("ShaderNodeMath")
    soft_op.operation = "MULTIPLY"
    clamp_op = nodes.new("ShaderNodeClamp")

    links.new(tc.outputs["Object"], vor.inputs["Vector"])
    links.new(tc.outputs["Object"], noi.inputs["Vector"])
    links.new(tc.outputs["Generated"], sep.inputs["Vector"])
    links.new(sep.outputs["Z"], inv_z.inputs["Value"])

    links.new(noi.outputs["Fac"], smoke_ramp.inputs["Fac"])
    links.new(smoke_ramp.outputs["Color"], bsdf.inputs["Base Color"])

    links.new(vor.outputs["Distance"], fissure_hot.inputs[1])
    links.new(fissure_hot.outputs[0], hot_cracks.inputs[0])
    links.new(hot_cracks.outputs[0], underlit.inputs[0])
    links.new(inv_z.outputs["Result"], underlit.inputs[1])
    links.new(inv_z.outputs["Result"], underlit.inputs[2])

    links.new(cool_val.outputs[0], heat_rem.inputs["Value"])
    links.new(underlit.outputs[0], heat_prod.inputs[0])
    links.new(heat_rem.outputs["Result"], heat_prod.inputs[1])

    links.new(heat_prod.outputs[0], emit_ramp.inputs["Fac"])
    links.new(emit_ramp.outputs["Color"], bsdf.inputs["Emission"])
    links.new(heat_prod.outputs[0], emit_strength.inputs[0])
    links.new(emit_strength.outputs[0], bsdf.inputs["Emission Strength"])

    links.new(lw.outputs["Facing"], inv_lw.inputs[1])
    links.new(inv_lw.outputs[0], soft_op.inputs[0])
    links.new(fade_val.outputs[0], soft_op.inputs[1])
    links.new(soft_op.outputs[0], clamp_op.inputs["Value"])

    links.new(clamp_op.outputs["Result"], mix_tr.inputs["Fac"])
    links.new(trans.outputs["BSDF"], mix_tr.inputs[1])
    links.new(bsdf.outputs["BSDF"], mix_tr.inputs[2])
    links.new(mix_tr.outputs["Shader"], out.inputs["Surface"])
    return mat


def make_wilson_shader(name):
    mat = bpy.data.materials.new(name)
    mat.use_nodes = True
    _enable_alpha_blend(mat, "NONE")
    nodes = mat.node_tree.nodes
    links = mat.node_tree.links
    nodes.clear()

    out = nodes.new("ShaderNodeOutputMaterial")
    mix_tr = nodes.new("ShaderNodeMixShader")
    trans = nodes.new("ShaderNodeBsdfTransparent")
    bsdf = nodes.new("ShaderNodeBsdfPrincipled")
    bsdf.inputs["Base Color"].default_value = (0.94, 0.94, 0.96, 1.0)
    bsdf.inputs["Roughness"].default_value = 0.82

    alpha_val = nodes.new("ShaderNodeValue")
    alpha_val.name = "WilsonAlpha"
    alpha_val.outputs[0].default_value = 0.42

    tc = nodes.new("ShaderNodeTexCoord")
    sep = nodes.new("ShaderNodeSeparateXYZ")
    warm_z = nodes.new("ShaderNodeMapRange")
    warm_z.inputs["From Min"].default_value = 0.0
    warm_z.inputs["From Max"].default_value = 1.0
    warm_z.inputs["To Min"].default_value = 1.0
    warm_z.inputs["To Max"].default_value = 0.08

    noi = nodes.new("ShaderNodeTexNoise")
    noi.inputs["Scale"].default_value = 3.5
    noi.inputs["Detail"].default_value = 4.0

    ramp = nodes.new("ShaderNodeValToRGB")
    ramp.color_ramp.elements[0].position = 0.15
    ramp.color_ramp.elements[0].color = (0.86, 0.88, 0.92, 1.0)
    ramp.color_ramp.elements[1].position = 0.85
    ramp.color_ramp.elements[1].color = (1.0, 0.60, 0.24, 1.0)

    lw = nodes.new("ShaderNodeLayerWeight")
    lw.inputs["Blend"].default_value = 0.24
    inv_lw = nodes.new("ShaderNodeMath")
    inv_lw.operation = "SUBTRACT"
    inv_lw.inputs[0].default_value = 1.0
    mul1 = nodes.new("ShaderNodeMath")
    mul1.operation = "MULTIPLY"
    mul2 = nodes.new("ShaderNodeMath")
    mul2.operation = "MULTIPLY"

    links.new(tc.outputs["Generated"], sep.inputs["Vector"])
    links.new(sep.outputs["Z"], warm_z.inputs["Value"])
    links.new(tc.outputs["Object"], noi.inputs["Vector"])

    links.new(warm_z.outputs["Result"], ramp.inputs["Fac"])
    links.new(ramp.outputs["Color"], bsdf.inputs["Emission"])
    bsdf.inputs["Emission Strength"].default_value = 1.15

    links.new(inv_lw.outputs[0], mul1.inputs[0])
    links.new(noi.outputs["Fac"], mul1.inputs[1])
    links.new(lw.outputs["Facing"], inv_lw.inputs[1])
    links.new(mul1.outputs[0], mul2.inputs[0])
    links.new(alpha_val.outputs[0], mul2.inputs[1])

    links.new(mul2.outputs[0], mix_tr.inputs["Fac"])
    links.new(trans.outputs["BSDF"], mix_tr.inputs[1])
    links.new(bsdf.outputs["BSDF"], mix_tr.inputs[2])
    links.new(mix_tr.outputs["Shader"], out.inputs["Surface"])
    return mat


def make_shockwave_shader(name):
    mat = bpy.data.materials.new(name)
    mat.use_nodes = True
    _enable_alpha_blend(mat, "NONE")
    nodes = mat.node_tree.nodes
    links = mat.node_tree.links
    nodes.clear()

    out = nodes.new("ShaderNodeOutputMaterial")
    mix_tr = nodes.new("ShaderNodeMixShader")
    trans = nodes.new("ShaderNodeBsdfTransparent")
    emit = nodes.new("ShaderNodeEmission")
    emit.inputs["Color"].default_value = (0.88, 0.95, 1.0, 1.0)
    emit.inputs["Strength"].default_value = 2.6

    alpha_val = nodes.new("ShaderNodeValue")
    alpha_val.name = "ShockAlpha"
    alpha_val.outputs[0].default_value = 0.36

    lw = nodes.new("ShaderNodeLayerWeight")
    lw.inputs["Blend"].default_value = 0.25
    pw = nodes.new("ShaderNodeMath")
    pw.operation = "POWER"
    pw.inputs[1].default_value = 3.2
    mul = nodes.new("ShaderNodeMath")
    mul.operation = "MULTIPLY"

    links.new(lw.outputs["Facing"], pw.inputs[0])
    links.new(pw.outputs[0], mul.inputs[0])
    links.new(alpha_val.outputs[0], mul.inputs[1])
    links.new(mul.outputs[0], mix_tr.inputs["Fac"])
    links.new(trans.outputs["BSDF"], mix_tr.inputs[1])
    links.new(emit.outputs["Emission"], mix_tr.inputs[2])
    links.new(mix_tr.outputs["Shader"], out.inputs["Surface"])
    return mat


def bind_to_armature(obj, arm_obj, group_weights_fn):
    mod = obj.modifiers.new("HelionovaRig", type="ARMATURE")
    mod.object = arm_obj
    mod.use_vertex_groups = True

    vgroups = {}
    for b in arm_obj.data.bones:
        vgroups[b.name] = obj.vertex_groups.new(name=b.name)

    mesh = obj.data
    for v in mesh.vertices:
        weights = group_weights_fn(v.co)
        total = sum(w for w in weights.values() if w > 0.0)
        if total <= 0.0:
            continue
        for bname, w in weights.items():
            wn = w / total
            if wn > 0.001 and bname in vgroups:
                vgroups[bname].add([v.index], wn, "REPLACE")


def create_blast_parts(arm_obj):
    parts = {}

    # 1. Flash Core & Solar Flare Star (bone_flash_core)
    bm = bmesh.new()
    bmesh.ops.create_icosphere(bm, subdivisions=3, radius=0.82)
    # Symmetrical 3D spindle flare arms (x, y, and isometric diagonal)
    for ang_z in (0.0, math.radians(90.0), math.radians(45.0)):
        rot = Matrix.Rotation(ang_z, 4, "Z")
        verts_spindle = [
            bm.verts.new(rot @ Vector((-1.75, 0.0, 0.35))),
            bm.verts.new(rot @ Vector((1.75, 0.0, 0.35))),
            bm.verts.new(rot @ Vector((0.0, 0.22, 0.56))),
            bm.verts.new(rot @ Vector((0.0, -0.22, 0.14))),
            bm.verts.new(rot @ Vector((0.0, 0.22, 0.14))),
            bm.verts.new(rot @ Vector((0.0, -0.22, 0.56))),
        ]
        bm.faces.new((verts_spindle[0], verts_spindle[2], verts_spindle[5]))
        bm.faces.new((verts_spindle[0], verts_spindle[4], verts_spindle[3]))
        bm.faces.new((verts_spindle[1], verts_spindle[5], verts_spindle[2]))
        bm.faces.new((verts_spindle[1], verts_spindle[3], verts_spindle[4]))
    bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
    mesh_flash = bpy.data.meshes.new("FlashCoreMesh")
    bm.to_mesh(mesh_flash)
    bm.free()
    for p in mesh_flash.polygons:
        p.use_smooth = True
    obj_flash = bpy.data.objects.new("Helionova_FlashCore", mesh_flash)
    bpy.context.collection.objects.link(obj_flash)
    mat_flash = make_emission_flare_shader("Mat_Helionova_Flash")
    obj_flash.data.materials.append(mat_flash)
    bind_to_armature(obj_flash, arm_obj, lambda co: {"bone_flash_core": 1.0})
    parts["flash"] = (obj_flash, mat_flash)

    # 2. Continuous Pyroclastic Base Surge Cloud (full radial disk r=0.2..2.2, zero doughnut gap!)
    bm = bmesh.new()
    rings = 36
    r_steps = 12
    grid = []
    for ir in range(r_steps):
        u = ir / (r_steps - 1)  # 0 inner collar -> 1 outer toe
        rad = 0.18 + u * 2.18
        # Rising rounded puff wall at u=0.65..0.95 tapering back to Z=0.02 at u=1.0
        bump_z = 0.62 * math.sin(u * math.pi) + 0.16 * math.sin(u * math.pi * 3.0)
        row = []
        for ia in range(rings):
            phi = (ia / rings) * 2.0 * math.pi
            billow = 1.0 + 0.14 * math.sin(phi * 7.0 + u * 3.0) + 0.08 * math.cos(phi * 11.0 - u * 4.0)
            rr = rad * (1.0 + 0.08 * math.sin(phi * 8.0) * u)
            zz = max(0.02, bump_z * billow)
            row.append(bm.verts.new((rr * math.cos(phi), rr * math.sin(phi), zz)))
        grid.append(row)
    for ir in range(r_steps - 1):
        for ia in range(rings):
            nia = (ia + 1) % rings
            bm.faces.new((grid[ir][ia], grid[ir + 1][ia], grid[ir + 1][nia], grid[ir][nia]))
    bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
    mesh_surge = bpy.data.meshes.new("BaseSurgeMesh")
    bm.to_mesh(mesh_surge)
    bm.free()
    for p in mesh_surge.polygons:
        p.use_smooth = True
    obj_surge = bpy.data.objects.new("Helionova_BaseSurge", mesh_surge)
    bpy.context.collection.objects.link(obj_surge)
    mat_surge = make_pyroclastic_shader("Mat_Helionova_Surge", is_cap=False)
    obj_surge.data.materials.append(mat_surge)
    tex_s = bpy.data.textures.new("DispSurgeTex", type="VORONOI")
    tex_s.noise_scale = 0.52
    dsp_s = obj_surge.modifiers.new("SurgeDisp", type="DISPLACE")
    dsp_s.texture = tex_s
    dsp_s.strength = 0.24

    def surge_weights(co):
        r_xy = math.hypot(co.x, co.y)
        if r_xy < 0.35:
            return {"bone_blast_root": 1.0}
        ang = math.atan2(co.y, co.x)
        if ang < 0:
            ang += 2.0 * math.pi
        sector = (ang / (2.0 * math.pi)) * 8.0
        k0 = int(math.floor(sector)) % 8
        k1 = (k0 + 1) % 8
        t = sector - math.floor(sector)
        return {
            f"bone_base_surge_{k0 + 1:02d}": 1.0 - t,
            f"bone_base_surge_{k1 + 1:02d}": t,
        }

    bind_to_armature(obj_surge, arm_obj, surge_weights)
    parts["surge"] = (obj_surge, mat_surge)

    # 3. Stem Column (Z = 0.0 .. REST_CAP_Z, evenly bound to stem_01..04)
    bm = bmesh.new()
    segs_z = 24
    segs_r = 32
    stem_grid = []
    for iz in range(segs_z + 1):
        u = iz / segs_z
        z = u * (REST_CAP_Z + 0.12)
        # Flared skirt base -> waist -> flared cap throat
        r = 0.58 * (1.0 - 0.32 * math.sin(u * math.pi)) + 0.48 * ((1.0 - u) ** 2.6) + 0.25 * (u ** 3)
        row = []
        for ir in range(segs_r):
            a = (ir / segs_r) * 2.0 * math.pi
            n = 1.0 + 0.09 * math.sin(a * 6.0 + u * 6.0)
            row.append(bm.verts.new((r * n * math.cos(a), r * n * math.sin(a), z)))
        stem_grid.append(row)
    for iz in range(segs_z):
        for ir in range(segs_r):
            nir = (ir + 1) % segs_r
            bm.faces.new((stem_grid[iz][ir], stem_grid[iz + 1][ir], stem_grid[iz + 1][nir], stem_grid[iz][nir]))
    bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
    mesh_stem = bpy.data.meshes.new("StemMesh")
    bm.to_mesh(mesh_stem)
    bm.free()
    for p in mesh_stem.polygons:
        p.use_smooth = True
    obj_stem = bpy.data.objects.new("Helionova_Stem", mesh_stem)
    bpy.context.collection.objects.link(obj_stem)
    mat_stem = make_pyroclastic_shader("Mat_Helionova_Stem", is_cap=False)
    obj_stem.data.materials.append(mat_stem)
    tex_st = bpy.data.textures.new("DispStemTex", type="CLOUDS")
    tex_st.noise_scale = 0.42
    dsp_st = obj_stem.modifiers.new("StemDisp", type="DISPLACE")
    dsp_st.texture = tex_st
    dsp_st.strength = 0.16

    def stem_weights(co):
        u = max(0.0, min(0.999, co.z / REST_CAP_Z)) * 3.0
        idx = int(u)
        f = u - idx
        return {
            f"bone_stem_{idx + 1:02d}": 1.0 - f,
            f"bone_stem_{min(idx + 2, 4):02d}": f,
        }

    bind_to_armature(obj_stem, arm_obj, stem_weights)
    parts["stem"] = (obj_stem, mat_stem)

    # 4. Symmetrical Mushroom Cauliflower Cap centered at (0, 0, REST_CAP_Z)
    bm = bmesh.new()
    bmesh.ops.create_icosphere(bm, subdivisions=4, radius=1.0)
    for v in bm.verts:
        co = v.co
        # Wide rounded dome top + flat billowy toroidal roll skirt beneath
        z_local = co.z
        r_mult = 1.62 + (0.20 if z_local < 0.0 else 0.0)
        z_mult = 0.88 if z_local > 0.0 else 0.56
        ang = math.atan2(co.y, co.x)
        cauliflower = 1.0 + 0.09 * math.sin(ang * 8.0 + z_local * 2.5) + 0.06 * math.cos(ang * 5.0 - z_local * 6.0) + 0.05 * math.sin(ang * 13.0 + z_local * 9.0)
        co.x = co.x * r_mult * cauliflower
        co.y = co.y * r_mult * cauliflower
        co.z = REST_CAP_Z + z_local * z_mult + 0.10 * math.sin(ang * 8.0) * max(0.0, -z_local)
    bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
    mesh_cap = bpy.data.meshes.new("CapMesh")
    bm.to_mesh(mesh_cap)
    bm.free()
    for p in mesh_cap.polygons:
        p.use_smooth = True
    obj_cap = bpy.data.objects.new("Helionova_MushroomCap", mesh_cap)
    bpy.context.collection.objects.link(obj_cap)
    mat_cap = make_pyroclastic_shader("Mat_Helionova_Cap", is_cap=True)
    obj_cap.data.materials.append(mat_cap)
    tex_c = bpy.data.textures.new("DispCapTex", type="VORONOI")
    tex_c.noise_scale = 0.46
    dsp_c = obj_cap.modifiers.new("CapDisp", type="DISPLACE")
    dsp_c.texture = tex_c
    dsp_c.strength = 0.22

    def cap_weights(co):
        ang = math.atan2(co.y, co.x)
        if ang < 0:
            ang += 2.0 * math.pi
        sector = (ang / (2.0 * math.pi)) * 8.0
        k0 = int(math.floor(sector)) % 8 + 1
        r_xy = math.hypot(co.x, co.y)
        dz = co.z - REST_CAP_Z
        stage = "_inner_up" if r_xy < 0.85 else ("_apex_out" if dz > 0.0 else "_outer_roll_down")
        return {
            "bone_cap_torus_core": 0.72,
            f"bone_vortex_curl_{k0:02d}{stage}": 0.28,
        }

    bind_to_armature(obj_cap, arm_obj, cap_weights)
    parts["cap"] = (obj_cap, mat_cap)

    # 5. Twin Wide Flat Condensation Wilson Shelves at exact rest Z heights
    def build_wilson_mesh(name, r_in, r_out, thickness, rest_z):
        bm = bmesh.new()
        rings_w = 40
        prof = 12
        grid = []
        for i in range(rings_w):
            phi = (i / rings_w) * 2.0 * math.pi
            cp, sp = math.cos(phi), math.sin(phi)
            row = []
            for j in range(prof):
                th = (j / prof) * 2.0 * math.pi
                rad = (r_in + r_out) * 0.5 + (r_out - r_in) * 0.5 * math.cos(th)
                zz = rest_z + thickness * math.sin(th)
                row.append(bm.verts.new((rad * cp, rad * sp, zz)))
            grid.append(row)
        for i in range(rings_w):
            ni = (i + 1) % rings_w
            for j in range(prof):
                nj = (j + 1) % prof
                bm.faces.new((grid[i][j], grid[ni][j], grid[ni][nj], grid[i][nj]))
        bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
        m = bpy.data.meshes.new(name + "Mesh")
        bm.to_mesh(m)
        bm.free()
        for p in m.polygons:
            p.use_smooth = True
        o = bpy.data.objects.new(name, m)
        bpy.context.collection.objects.link(o)
        return o

    mat_wilson = make_wilson_shader("Mat_Helionova_Wilson")
    obj_wl = build_wilson_mesh("Helionova_WilsonLower", 0.95, 2.55, 0.12, REST_WILSON_LOWER_Z)
    obj_wl.data.materials.append(mat_wilson)
    bind_to_armature(obj_wl, arm_obj, lambda co: {"bone_wilson_ring_lower": 1.0})

    obj_wu = build_wilson_mesh("Helionova_WilsonUpper", 0.85, 2.20, 0.11, REST_WILSON_UPPER_Z)
    obj_wu.data.materials.append(mat_wilson)
    bind_to_armature(obj_wu, arm_obj, lambda co: {"bone_wilson_ring_upper": 1.0})
    parts["wilson_lower"] = (obj_wl, mat_wilson)
    parts["wilson_upper"] = (obj_wu, mat_wilson)

    # 6. Translucent Supersonic Refractive Shockwave Hemisphere (bone_shockwave_front)
    bm = bmesh.new()
    bmesh.ops.create_uvsphere(bm, u_segments=36, v_segments=18, radius=1.0)
    for v in list(bm.verts):
        if v.co.z < 0.0:
            v.co.z = 0.0
    bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
    mesh_sh = bpy.data.meshes.new("ShockwaveMesh")
    bm.to_mesh(mesh_sh)
    bm.free()
    for p in mesh_sh.polygons:
        p.use_smooth = True
    obj_sh = bpy.data.objects.new("Helionova_Shockwave", mesh_sh)
    bpy.context.collection.objects.link(obj_sh)
    mat_sh = make_shockwave_shader("Mat_Helionova_Shock")
    obj_sh.data.materials.append(mat_sh)
    bind_to_armature(obj_sh, arm_obj, lambda co: {"bone_shockwave_front": 1.0})
    parts["shock"] = (obj_sh, mat_sh)

    return parts



def _lerp(a, b, u):
    return a + (b - a) * u


def _ease(u):
    u = max(0.0, min(1.0, u))
    return u * u * (3.0 - 2.0 * u)


def pose_and_shade_blast_at_time(arm_obj, parts, light_obj, t_sec):
    """Continuous H-bomb pose (BU units; 1 BU = 3 game cells). Piecewise-continuous across all 6 phases."""
    pb = arm_obj.pose.bones

    if t_sec <= 1.8:
        u1 = t_sec / 1.8
        cap_z = _lerp(0.9, 2.4, u1 ** 1.15)
        cap_scale = _lerp(0.30, 0.62, _ease(u1))
        flash_s = _lerp(0.9, 2.1, u1 / 0.45) if u1 < 0.45 else _lerp(2.1, 1.1, (u1 - 0.45) / 0.55)
        flash_a = 1.0 if t_sec <= 0.65 else max(0.0, 1.0 - (t_sec - 0.65) / 1.15)
        surge_s = _lerp(0.12, 0.45, _ease(u1))
        wl_s, wu_s, wil_a = 0.05, 0.05, 0.0
        sh_s, sh_a = 0.05, 0.0
        cool = 0.02
        stem_op = _lerp(0.25, 0.9, u1)
        cap_op = _lerp(0.60, 1.0, u1)
    elif t_sec <= 3.2:
        u2 = (t_sec - 1.8) / 1.4
        cap_z = _lerp(2.4, 4.0, u2)
        cap_scale = _lerp(0.62, 1.0, _ease(u2))
        flash_s = max(0.01, 1.1 * (1.0 - u2))
        flash_a = 0.0
        surge_s = _lerp(0.45, 0.75, u2)
        wl_s, wu_s = _lerp(0.40, 0.70, u2), _lerp(0.34, 0.60, u2)
        wil_a = 0.45 * u2
        sh_s, sh_a = 0.05, 0.0
        cool = _lerp(0.02, 0.22, u2)
        stem_op = _lerp(0.9, 1.0, u2)
        cap_op = 1.0
    elif t_sec <= 4.7:
        u3 = (t_sec - 3.2) / 1.5
        cap_z = _lerp(4.0, 5.8, u3)
        cap_scale = _lerp(1.0, 1.2, u3)
        flash_s, flash_a = 0.01, 0.0
        surge_s = _lerp(0.75, 0.95, u3)
        wl_s, wu_s = _lerp(0.70, 1.0, u3), _lerp(0.60, 0.88, u3)
        wil_a = 0.45 + 0.27 * math.sin(u3 * math.pi * 0.5)
        sh_s, sh_a = 0.05, 0.0
        cool = _lerp(0.22, 0.44, u3)
        stem_op, cap_op = 1.0, 1.0
    elif t_sec <= 6.8:
        u4 = (t_sec - 4.7) / 2.1
        cap_z = _lerp(5.8, 7.3, _ease(u4))
        cap_scale = _lerp(1.2, 1.4, u4)
        flash_s, flash_a = 0.01, 0.0
        surge_s = _lerp(0.95, 1.1, u4)
        wl_s, wu_s = _lerp(1.0, 1.3, u4), _lerp(0.88, 1.14, u4)
        wil_a = 0.72 - 0.18 * u4
        sh_s = 0.30 + 2.10 * (u4 ** 0.7)
        sh_a = 0.78 * (1.0 - u4)
        cool = _lerp(0.44, 0.66, u4)
        stem_op, cap_op = 1.0, 1.0
    elif t_sec <= 11.5:
        u5 = (t_sec - 6.8) / 4.7
        cap_z = _lerp(7.3, 8.3, math.sin(u5 * math.pi * 0.5))
        cap_scale = _lerp(1.4, 1.5, u5)
        flash_s, flash_a = 0.01, 0.0
        surge_s = _lerp(1.1, 1.16, u5)
        wl_s, wu_s = _lerp(1.3, 1.5, u5), _lerp(1.14, 1.32, u5)
        wil_a = 0.54 * (1.0 - 0.58 * u5)
        sh_s, sh_a = 0.05, 0.0
        cool = _lerp(0.66, 0.88, u5)
        stem_op = 1.0 - 0.15 * u5
        cap_op = 1.0 - 0.10 * u5
    else:
        u6 = min(1.0, (t_sec - 11.5) / 4.5)
        cap_z = _lerp(8.3, 8.7, u6)
        cap_scale = _lerp(1.5, 1.58, u6)
        flash_s, flash_a = 0.01, 0.0
        surge_s = _lerp(1.16, 1.22, u6)
        wl_s, wu_s = 1.5, 1.32
        wil_a = max(0.0, 0.227 * (1.0 - u6 * 1.35))
        sh_s, sh_a = 0.05, 0.0
        cool = _lerp(0.88, 1.0, u6)
        stem_op = max(0.0, 0.85 * (1.0 - u6 * 1.08))
        cap_op = max(0.0, 0.90 * (1.0 - u6 * 1.05))

    cap_scale *= 1.28
    # Move cap STRICTLY along world Z (bone local Y == world Z via align_roll)
    p_cap = pb["bone_cap_torus_core"]
    p_cap.location = p_cap.bone.matrix_local.to_3x3().inverted() @ Vector((0.0, 0.0, cap_z - REST_CAP_Z))
    p_cap.scale = Vector((cap_scale, cap_scale * 0.92, cap_scale))

    stem_sz = max(0.25, cap_z / REST_CAP_Z)
    pb["bone_stem_01"].scale = Vector((1.0, stem_sz, 1.0))

    pb["bone_flash_core"].scale = Vector((flash_s, flash_s, flash_s))
    curl_roll = min(0.85, max(0.0, (t_sec - 2.2) * 0.095))
    for k in range(8):
        ang = math.radians(k * 45.0)
        wave = 1.0 + 0.06 * math.sin(t_sec * 2.1 + k * 1.3)
        pb[f"bone_base_surge_{k + 1:02d}"].scale = Vector(
            (surge_s * wave, surge_s * wave, 0.95 + 0.22 * min(1.0, t_sec / 4.8))
        )
        tan_w = Vector((-math.sin(ang), math.cos(ang), 0.0))
        for stage, factor in (("_inner_up", 0.32), ("_apex_out", 0.48), ("_outer_roll_down", 0.68)):
            pbone = pb[f"bone_vortex_curl_{k + 1:02d}{stage}"]
            local_ax = pbone.bone.matrix_local.to_3x3().inverted() @ tan_w
            local_ax.normalize()
            pbone.rotation_mode = "AXIS_ANGLE"
            pbone.rotation_axis_angle = (curl_roll * factor, local_ax.x, local_ax.y, local_ax.z)

    pb["bone_wilson_ring_lower"].scale = Vector((wl_s, wl_s, 1.0))
    pb["bone_wilson_ring_upper"].scale = Vector((wu_s, wu_s, 1.0))
    pb["bone_shockwave_front"].scale = Vector((sh_s, sh_s * 0.65, sh_s))

    def set_mat_val(mat, node_name, v):
        n = mat.node_tree.nodes.get(node_name)
        if n:
            n.outputs[0].default_value = v

    parts["flash"][0].hide_render = flash_a <= 0.01
    set_mat_val(parts["flash"][1], "AlphaControl", flash_a)
    set_mat_val(parts["flash"][1], "EmitStrength", 22.0 if t_sec < 1.2 else 11.0)

    parts["surge"][0].hide_render = stem_op <= 0.01
    set_mat_val(parts["surge"][1], "CoolFactor", min(1.0, cool + 0.14))
    set_mat_val(parts["surge"][1], "OpacityFactor", max(stem_op, cap_op) * 0.94)

    parts["stem"][0].hide_render = stem_op <= 0.01
    set_mat_val(parts["stem"][1], "CoolFactor", cool)
    set_mat_val(parts["stem"][1], "OpacityFactor", stem_op)

    parts["cap"][0].hide_render = cap_op <= 0.01
    set_mat_val(parts["cap"][1], "CoolFactor", cool)
    set_mat_val(parts["cap"][1], "OpacityFactor", cap_op)

    parts["wilson_lower"][0].hide_render = wil_a <= 0.01
    parts["wilson_upper"][0].hide_render = wil_a <= 0.01
    set_mat_val(parts["wilson_lower"][1], "WilsonAlpha", wil_a)
    set_mat_val(parts["wilson_upper"][1], "WilsonAlpha", wil_a * 0.88)

    parts["shock"][0].hide_render = sh_a <= 0.01
    set_mat_val(parts["shock"][1], "ShockAlpha", sh_a)

    light_obj.data.energy = 1200.0 * (1.0 - 0.70 * cool)
    bpy.context.view_layer.update()


# ---------------------------------------------------------------------------
# 3. HEADLESS X-RAY ARMATURE OVERLAY (TRANSLUCENT SHELL + BRIGHT BONES)
# ---------------------------------------------------------------------------
# 3. HEADLESS X-RAY ARMATURE OVERLAY (TRANSLUCENT SHELL + BRIGHT BONES)
# ---------------------------------------------------------------------------
def make_xray_bone_material(name, color_rgba, strength=3.4):
    mat = bpy.data.materials.new(name)
    mat.use_nodes = True
    nodes = mat.node_tree.nodes
    links = mat.node_tree.links
    nodes.clear()
    out = nodes.new("ShaderNodeOutputMaterial")
    emit = nodes.new("ShaderNodeEmission")
    emit.inputs["Color"].default_value = color_rgba
    emit.inputs["Strength"].default_value = strength
    links.new(emit.outputs["Emission"], out.inputs["Surface"])
    return mat


def make_ghost_wire_shader(name):
    mat = bpy.data.materials.new(name)
    mat.use_nodes = True
    _enable_alpha_blend(mat, "NONE")
    nodes = mat.node_tree.nodes
    links = mat.node_tree.links
    nodes.clear()
    out = nodes.new("ShaderNodeOutputMaterial")
    mix = nodes.new("ShaderNodeMixShader")
    trans = nodes.new("ShaderNodeBsdfTransparent")
    emit = nodes.new("ShaderNodeEmission")
    emit.inputs["Color"].default_value = (0.36, 0.62, 0.88, 1.0)
    emit.inputs["Strength"].default_value = 0.85
    lw = nodes.new("ShaderNodeLayerWeight")
    lw.inputs["Blend"].default_value = 0.25
    pw = nodes.new("ShaderNodeMath")
    pw.operation = "POWER"
    pw.inputs[1].default_value = 2.6
    mul = nodes.new("ShaderNodeMath")
    mul.operation = "MULTIPLY"
    mul.inputs[1].default_value = 0.22
    links.new(lw.outputs["Facing"], pw.inputs[0])
    links.new(pw.outputs[0], mul.inputs[0])
    links.new(mul.outputs[0], mix.inputs["Fac"])
    links.new(trans.outputs["BSDF"], mix.inputs[1])
    links.new(emit.outputs["Emission"], mix.inputs[2])
    links.new(mix.outputs["Shader"], out.inputs["Surface"])
    return mat


def rebuild_evaluated_xray_bones(arm_obj, xray_col, mat_gold, mat_cyan, mat_green):
    for o in list(xray_col.objects):
        bpy.data.objects.remove(o, do_unlink=True)

    depsgraph = bpy.context.evaluated_depsgraph_get()
    eval_arm = arm_obj.evaluated_get(depsgraph)
    mw = eval_arm.matrix_world

    for pbone in eval_arm.pose.bones:
        h = mw @ pbone.head
        t = mw @ pbone.tail
        vec = t - h
        length = vec.length
        if length < 0.03:
            continue
        mid = h + vec * 0.20
        r = max(0.055, min(0.14, length * 0.16))

        bm = bmesh.new()
        z_dir = vec.normalized()
        up_ref = Vector((0, 0, 1)) if abs(z_dir.z) < 0.9 else Vector((1, 0, 0))
        x_dir = z_dir.cross(up_ref).normalized()
        y_dir = z_dir.cross(x_dir).normalized()

        v_h = bm.verts.new(h)
        v_t = bm.verts.new(t)
        ring = [
            bm.verts.new(mid + x_dir * r),
            bm.verts.new(mid + y_dir * r),
            bm.verts.new(mid - x_dir * r),
            bm.verts.new(mid - y_dir * r),
        ]
        for i in range(4):
            ni = (i + 1) % 4
            bm.faces.new((v_h, ring[ni], ring[i]))
            bm.faces.new((v_t, ring[i], ring[ni]))
        # Joint cap sphere at head for clear X-Ray node articulation
        bmesh.ops.create_icosphere(bm, subdivisions=1, radius=r * 0.72, matrix=Matrix.Translation(h))
        bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
        m = bpy.data.meshes.new(f"XRay_{pbone.name}")
        bm.to_mesh(m)
        bm.free()
        o = bpy.data.objects.new(f"XRay_{pbone.name}", m)
        xray_col.objects.link(o)

        if "vortex" in pbone.name or "cap" in pbone.name:
            o.data.materials.append(mat_cyan)
        elif "wilson" in pbone.name or "shockwave" in pbone.name:
            o.data.materials.append(mat_green)
        else:
            o.data.materials.append(mat_gold)


# ---------------------------------------------------------------------------
# ---------------------------------------------------------------------------
# 4. DEEP NAVIGABLE H-BOMB CRATER (R_outer = 6.5 cells, -3.2 cells deep) + ETERNAL FISSURE FIRE
#    Profile is IDENTICAL to `SimulationWorld.craterReliefProfileMilli` (basin r<=2.2 flat -3.2,
#    walls 2.2..5.2 smoothstep up to +0.48, rim 5.2..6.5 smoothstep back to 0).
# ---------------------------------------------------------------------------
FISSURE_ANGLES = [0.22, 1.05, 1.88, 2.75, 3.60, 4.45, 5.38]
CRATER_SPAN = 7.4
CRATER_ORTHO = 15.0
CRATER_FRAME_W = 768
CRATER_FRAME_H = 576
SSAA = 2


def _smooth(t):
    t = max(0.0, min(1.0, t))
    return t * t * (3.0 - 2.0 * t)


def crater_relief_cells(r):
    if r >= 6.5:
        return 0.0
    if r >= 5.2:
        return 0.48 * _smooth((6.5 - r) / 1.3)
    if r > 2.2:
        return -3.2 + 3.68 * _smooth((r - 2.2) / 3.0)
    return -3.2


def _crack_intensity(x, y):
    # x, y in cells -> legacy BU-space helper (scale 2.8)
    xs, ys = x / 2.8, y / 2.8
    r = math.hypot(xs, ys)
    if r < 0.08 or r > 2.05:
        return 0.0
    ang = math.atan2(ys, xs)
    if ang < 0:
        ang += 2.0 * math.pi
    best = 0.0
    for idx, fa in enumerate(FISSURE_ANGLES):
        wobble = 0.14 * math.sin(r * 4.5 + idx * 1.7)
        diff = abs(((ang - fa - wobble + math.pi) % (2.0 * math.pi)) - math.pi)
        ang_w = diff * max(r, 0.35)
        if ang_w < 0.07 and r < 1.90 - (idx % 2) * 0.20:
            val = (1.0 - ang_w / 0.07) * max(0.25, 1.0 - abs(r - 0.85) * 0.62)
            if val > best:
                best = val
    if r < 0.38:
        best = max(best, (1.0 - r / 0.38) * 0.78)
    return min(1.0, best)


def _crater_z(x, y, depth_scale):
    r = math.hypot(x, y)
    ang = math.atan2(y, x)
    noise = 0.10 * math.sin(ang * 7.0 + r * 2.1) + 0.06 * math.cos(ang * 11.0 - r * 3.3)
    rn = max(0.0, r + noise)
    z = crater_relief_cells(rn)
    # 3 geological terraces on the walls (stair modulation)
    if 2.3 < rn < 5.1:
        step = 1.15
        stair = math.floor((z + 3.2) / step) * step - 3.2 + step * _smooth(((z + 3.2) / step) % 1.0)
        z = z * 0.45 + stair * 0.55
    # fractured rim boulders
    if 5.0 < rn < 6.5:
        z += 0.16 * abs(math.sin(ang * 9.0 + rn)) * _smooth((6.5 - rn) / 1.5)
    crack = _crack_intensity(x, y)
    z -= crack * 0.10
    return (z * depth_scale), crack, r


def build_deep_crater_meshes(name, depth_scale=1.0, cutaway_front=False):
    """Returns (back_obj, front_obj). Front = thin near-camera crest crescent for Split-Rim depth sorting."""
    n = 96
    span = CRATER_SPAN
    verts_info = []
    for iy in range(n):
        y = -span + (2.0 * span * iy) / (n - 1)
        row = []
        for ix in range(n):
            x = -span + (2.0 * span * ix) / (n - 1)
            z, crack, r = _crater_z(x, y, depth_scale)
            row.append((x, y, z, crack, r))
        verts_info.append(row)

    def make(name_suffix, want_front):
        bm = bmesh.new()
        uv_layer = bm.loops.layers.uv.new("CraterData")
        vmap = {}

        def get_v(ix, iy):
            key = (ix, iy)
            if key not in vmap:
                x, y, z, _c, _r = verts_info[iy][ix]
                vmap[key] = bm.verts.new((x, y, z))
            return vmap[key]

        any_face = False
        for iy in range(n - 1):
            for ix in range(n - 1):
                cell = (verts_info[iy][ix], verts_info[iy][ix + 1], verts_info[iy + 1][ix + 1], verts_info[iy + 1][ix])
                cx = sum(c[0] for c in cell) * 0.25
                cy = sum(c[1] for c in cell) * 0.25
                cr = math.hypot(cx, cy)
                is_front = (cy < -1.2) and (4.6 < cr < 6.2)
                if cutaway_front and cy < -0.04:
                    continue
                if is_front != want_front:
                    continue
                f = bm.faces.new((get_v(ix, iy), get_v(ix + 1, iy), get_v(ix + 1, iy + 1), get_v(ix, iy + 1)))
                for loop, c in zip(f.loops, cell):
                    loop[uv_layer].uv = (c[3], min(1.0, c[4] / CRATER_SPAN))
                any_face = True
        if not any_face:
            bm.free()
            return None
        if cutaway_front and not want_front:
            row_ix = min(range(n), key=lambda iy: abs((-span + (2.0 * span * iy) / (n - 1)) - (-0.02)))
            top = [verts_info[row_ix][ix] for ix in range(n)]
            wt = [bm.verts.new((p[0], p[1], p[2])) for p in top]
            wb = [bm.verts.new((p[0], p[1], -4.6)) for p in top]
            for k in range(len(wt) - 1):
                f = bm.faces.new((wt[k], wb[k], wb[k + 1], wt[k + 1]))
                for loop in f.loops:
                    loop[uv_layer].uv = (0.0, 0.45)
        bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
        mesh = bpy.data.meshes.new(name + name_suffix + "Mesh")
        bm.to_mesh(mesh)
        bm.free()
        for p in mesh.polygons:
            p.use_smooth = True
        obj = bpy.data.objects.new(name + name_suffix, mesh)
        bpy.context.collection.objects.link(obj)
        return obj

    return make("Back", False), make("Front", True)


def make_crater_shader(name):
    mat = bpy.data.materials.new(name)
    mat.use_nodes = True
    _enable_alpha_blend(mat, "NONE")
    nodes = mat.node_tree.nodes
    links = mat.node_tree.links
    nodes.clear()

    out = nodes.new("ShaderNodeOutputMaterial")
    mix_tr = nodes.new("ShaderNodeMixShader")
    trans = nodes.new("ShaderNodeBsdfTransparent")
    bsdf = nodes.new("ShaderNodeBsdfPrincipled")
    bsdf.inputs["Roughness"].default_value = 0.90
    if "Specular" in bsdf.inputs:
        bsdf.inputs["Specular"].default_value = 0.08

    uv = nodes.new("ShaderNodeUVMap")
    uv.uv_map = "CraterData"
    sep = nodes.new("ShaderNodeSeparateXYZ")
    tc = nodes.new("ShaderNodeTexCoord")
    noi = nodes.new("ShaderNodeTexNoise")
    noi.inputs["Scale"].default_value = 2.4
    noi.inputs["Detail"].default_value = 8.0

    rock_ramp = nodes.new("ShaderNodeValToRGB")
    rock_ramp.color_ramp.elements[0].position = 0.20
    rock_ramp.color_ramp.elements[0].color = (0.06, 0.05, 0.045, 1.0)
    rock_ramp.color_ramp.elements[1].position = 0.82
    rock_ramp.color_ramp.elements[1].color = (0.30, 0.25, 0.21, 1.0)

    crack_pw = nodes.new("ShaderNodeMath")
    crack_pw.operation = "POWER"
    crack_pw.inputs[1].default_value = 2.1
    ember_ramp = nodes.new("ShaderNodeValToRGB")
    ember_ramp.color_ramp.elements[0].position = 0.06
    ember_ramp.color_ramp.elements[0].color = (0.0, 0.0, 0.0, 1.0)
    ember_ramp.color_ramp.elements[1].position = 0.88
    ember_ramp.color_ramp.elements[1].color = (1.0, 0.36, 0.04, 1.0)
    emit_mul = nodes.new("ShaderNodeMath")
    emit_mul.operation = "MULTIPLY"
    emit_mul.inputs[1].default_value = 3.8

    # Feathered outer alpha: opaque until r = 6.0 cells, transparent at r = 6.9 cells (UV.y = r / CRATER_SPAN)
    alpha_ramp = nodes.new("ShaderNodeMapRange")
    alpha_ramp.inputs["From Min"].default_value = 6.0 / CRATER_SPAN
    alpha_ramp.inputs["From Max"].default_value = 6.95 / CRATER_SPAN
    alpha_ramp.inputs["To Min"].default_value = 1.0
    alpha_ramp.inputs["To Max"].default_value = 0.0

    links.new(uv.outputs["UV"], sep.inputs["Vector"])
    links.new(tc.outputs["Object"], noi.inputs["Vector"])
    links.new(noi.outputs["Fac"], rock_ramp.inputs["Fac"])
    links.new(rock_ramp.outputs["Color"], bsdf.inputs["Base Color"])
    links.new(sep.outputs["X"], crack_pw.inputs[0])
    links.new(crack_pw.outputs[0], ember_ramp.inputs["Fac"])
    links.new(ember_ramp.outputs["Color"], bsdf.inputs["Emission"])
    links.new(crack_pw.outputs[0], emit_mul.inputs[0])
    links.new(emit_mul.outputs[0], bsdf.inputs["Emission Strength"])
    links.new(sep.outputs["Y"], alpha_ramp.inputs["Value"])
    links.new(alpha_ramp.outputs["Result"], mix_tr.inputs["Fac"])
    links.new(trans.outputs["BSDF"], mix_tr.inputs[1])
    links.new(bsdf.outputs["BSDF"], mix_tr.inputs[2])
    links.new(mix_tr.outputs["Shader"], out.inputs["Surface"])
    return mat


def make_fissure_flame_shader(name):
    mat = bpy.data.materials.new(name)
    mat.use_nodes = True
    _enable_alpha_blend(mat, "NONE")
    nodes = mat.node_tree.nodes
    links = mat.node_tree.links
    nodes.clear()
    out = nodes.new("ShaderNodeOutputMaterial")
    mix_tr = nodes.new("ShaderNodeMixShader")
    trans = nodes.new("ShaderNodeBsdfTransparent")
    emit = nodes.new("ShaderNodeEmission")
    tc = nodes.new("ShaderNodeTexCoord")
    sep = nodes.new("ShaderNodeSeparateXYZ")
    noi = nodes.new("ShaderNodeTexNoise")
    noi.inputs["Scale"].default_value = 6.2
    noi.inputs["Detail"].default_value = 4.0
    ramp = nodes.new("ShaderNodeValToRGB")
    ramp.color_ramp.elements[0].position = 0.0
    ramp.color_ramp.elements[0].color = (1.0, 0.22, 0.01, 1.0)
    ramp.color_ramp.elements[1].position = 0.72
    ramp.color_ramp.elements[1].color = (0.98, 0.50, 0.06, 1.0)
    grad_v = nodes.new("ShaderNodeMapRange")
    grad_v.inputs["From Min"].default_value = 0.0
    grad_v.inputs["From Max"].default_value = 1.0
    grad_v.inputs["To Min"].default_value = 0.85
    grad_v.inputs["To Max"].default_value = 0.0
    mul = nodes.new("ShaderNodeMath")
    mul.operation = "MULTIPLY"
    mul_s = nodes.new("ShaderNodeMath")
    mul_s.operation = "MULTIPLY"
    mul_s.inputs[1].default_value = 0.78
    links.new(tc.outputs["Generated"], sep.inputs["Vector"])
    links.new(tc.outputs["Object"], noi.inputs["Vector"])
    links.new(sep.outputs["Z"], ramp.inputs["Fac"])
    links.new(ramp.outputs["Color"], emit.inputs["Color"])
    emit.inputs["Strength"].default_value = 1.9
    links.new(sep.outputs["Z"], grad_v.inputs["Value"])
    links.new(grad_v.outputs["Result"], mul.inputs[0])
    links.new(noi.outputs["Fac"], mul.inputs[1])
    links.new(mul.outputs[0], mul_s.inputs[0])
    links.new(mul_s.outputs[0], mix_tr.inputs["Fac"])
    links.new(trans.outputs["BSDF"], mix_tr.inputs[1])
    links.new(emit.outputs["Emission"], mix_tr.inputs[2])
    links.new(mix_tr.outputs["Shader"], out.inputs["Surface"])
    return mat


def create_fissure_flames_group():
    mat_flame = make_fissure_flame_shader("Mat_Fissure_Flames")
    flames = []
    pts = [(0.45, 0.15, 1.0), (-0.5, -0.25, 1.05), (0.12, -0.6, 0.95), (-0.3, 0.55, 0.9)]
    for idx, fa in enumerate(FISSURE_ANGLES):
        for r, sc in ((1.5, 0.95), (2.9, 1.15), (4.1, 0.85)):
            wob = 0.14 * math.sin((r / 2.8) * 4.5 + idx * 1.7)
            a = fa + wob
            pts.append((r * math.cos(a), r * math.sin(a), sc))
    for idx, (fx, fy, sc) in enumerate(pts):
        fz = crater_relief_cells(math.hypot(fx, fy)) + 0.04
        bm = bmesh.new()
        bmesh.ops.create_cone(bm, cap_ends=True, cap_tris=False, segments=8, radius1=0.30 * sc, radius2=0.04, depth=1.25 * sc)
        for v in bm.verts:
            v.co.z += 0.62 * sc
            t_u = v.co.z / max(0.6, 1.25 * sc)
            v.co.x += 0.14 * math.sin(t_u * 4.2 + idx)
            v.co.y += 0.12 * math.cos(t_u * 3.8 + idx)
        m = bpy.data.meshes.new(f"Flame_{idx}")
        bm.to_mesh(m)
        bm.free()
        for p in m.polygons:
            p.use_smooth = True
        o = bpy.data.objects.new(f"Flame_{idx}", m)
        bpy.context.collection.objects.link(o)
        o.location = (fx, fy, fz)
        o.data.materials.append(mat_flame)
        flames.append((o, fx, fy, fz, idx))
    return flames

# ---------------------------------------------------------------------------
# 5. MAIN EXECUTION PIPELINE
# ---------------------------------------------------------------------------
ELEV_DEG = math.degrees(math.asin(0.64))  # matches Iso3D.tiltY = 0.64 (39.79 deg)
GAME_CELLS_PER_BU = 3.0
MUSH_FRAME_CELLS_H = 32.5
MUSH_ORTHO = MUSH_FRAME_CELLS_H / GAME_CELLS_PER_BU  # sensor-fit AUTO applies to the larger (height) side
MUSH_TARGET_Z = ((0.84 - 0.5) * MUSH_ORTHO) / math.cos(math.radians(ELEV_DEG))
MUSH_RENDER_W = 512 * SSAA
MUSH_RENDER_H = 640 * SSAA

FRAME_TIMES = (
    [0.0, 0.10, 0.20, 0.35, 0.50, 0.70, 0.95, 1.25]
    + [1.8 + i * 0.175 for i in range(8)]
    + [3.2 + i * 0.15 for i in range(10)]
    + [4.70, 4.78, 4.86, 4.95, 5.05, 5.20, 5.40, 5.60, 5.80, 6.00, 6.20, 6.40, 6.60, 6.75]
    + [6.8 + i * (4.7 / 13.0) for i in range(14)]
    + [11.5 + i * 0.5 for i in range(10)]
)


def main():
    t0 = time.time()
    assert len(FRAME_TIMES) == 64, len(FRAME_TIMES)
    os.makedirs(SCRATCH_DIR, exist_ok=True)
    for sub in ("hb_seq", "hb_crater", "hb_fire", "doc_phases", "doc_angles", "doc_xray"):
        os.makedirs(os.path.join(SCRATCH_DIR, sub), exist_ok=True)

    # ===== PART A: 64-FRAME H-BOMB MUSHROOM (512x640 game frames @ 2x SSAA) + 42-BONE RIG =====
    clear_scene()
    setup_eevee(MUSH_RENDER_W, MUSH_RENDER_H, samples=14, transparent=True, bloom=False)
    light_obj = add_lighting(core_energy=850.0, sun_energy=3.0)
    cam = add_camera(ortho=True, ortho_scale=MUSH_ORTHO)
    set_camera_pose(cam, azimuth_deg=0.0, elevation_deg=ELEV_DEG, dist=26.0, target=(0.0, 0.0, MUSH_TARGET_Z), ortho_scale=MUSH_ORTHO)

    arm_obj, bone_meta = build_helionova_armature()
    parts = create_blast_parts(arm_obj)

    for idx, t_s in enumerate(FRAME_TIMES):
        pose_and_shade_blast_at_time(arm_obj, parts, light_obj, t_s)
        bpy.context.scene.render.filepath = os.path.join(SCRATCH_DIR, "hb_seq", f"hb_{idx:02d}.png")
        bpy.ops.render.render(write_still=True)

    # ===== A3: Documentation Beauty (6 phases) + Wireframe multi-angle =====
    doc_phase_times = [0.65, 2.45, 4.05, 5.35, 9.10, 13.60]
    DOC_ORTHO = 14.0
    DOC_TZ = 4.6
    setup_eevee(440, 330, samples=14, transparent=False, bloom=False, bg_rgb=(0.04, 0.07, 0.12))
    set_camera_pose(cam, azimuth_deg=45.0, elevation_deg=24.0, dist=26.0, target=(0.0, 0.0, DOC_TZ), ortho_scale=DOC_ORTHO)
    for idx, t_s in enumerate(doc_phase_times):
        pose_and_shade_blast_at_time(arm_obj, parts, light_obj, t_s)
        bpy.context.scene.render.filepath = os.path.join(SCRATCH_DIR, "doc_phases", f"phase_{idx}.png")
        bpy.ops.render.render(write_still=True)

    pose_and_shade_blast_at_time(arm_obj, parts, light_obj, 6.20)
    wire_mat = bpy.data.materials.new("DocWireMat")
    wire_mat.use_nodes = True
    wire_mat.node_tree.nodes["Principled BSDF"].inputs["Base Color"].default_value = (0.78, 0.88, 0.96, 1.0)
    wire_mat.node_tree.nodes["Principled BSDF"].inputs["Emission"].default_value = (0.14, 0.42, 0.62, 1.0)
    wire_mat.node_tree.nodes["Principled BSDF"].inputs["Emission Strength"].default_value = 0.65
    for key in ("surge", "stem", "cap", "wilson_lower", "wilson_upper", "shock"):
        obj = parts[key][0]
        obj.hide_render = False
        if key == "shock":
            m_grey = make_shockwave_shader("WireShockTrans")
        else:
            m_grey = bpy.data.materials.new(f"MatteGrey_{key}")
            m_grey.use_nodes = True
            m_grey.node_tree.nodes["Principled BSDF"].inputs["Base Color"].default_value = (0.46, 0.52, 0.60, 1.0)
        obj.data.materials[0] = m_grey
        wf = obj.modifiers.new("DocWireMod", type="WIREFRAME")
        wf.thickness = 0.016
        wf.use_replace = False
        wf.material_offset = 1
        obj.data.materials.append(wire_mat)
    parts["flash"][0].hide_render = True

    angle_views = [
        ("iso", 45.0, 24.0, (0.0, 0.0, DOC_TZ), DOC_ORTHO),
        ("front", 0.0, 4.0, (0.0, 0.0, DOC_TZ), DOC_ORTHO),
        ("side", 90.0, 4.0, (0.0, 0.0, DOC_TZ), DOC_ORTHO),
        ("back", 180.0, 4.0, (0.0, 0.0, DOC_TZ), DOC_ORTHO),
        ("top", 0.0, 89.2, (0.0, 0.0, 0.0), 11.0),
    ]
    for label, az, el, tgt, osc in angle_views:
        set_camera_pose(cam, azimuth_deg=az, elevation_deg=el, dist=26.0, target=tgt, ortho_scale=osc)
        bpy.context.scene.render.filepath = os.path.join(SCRATCH_DIR, "doc_angles", f"wire_{label}.png")
        bpy.ops.render.render(write_still=True)

    # ===== A4: X-Ray Armature plate (ghost shell + bright bones) =====
    ghost_mat = make_ghost_wire_shader("GhostShellMat")
    for key in ("surge", "stem", "cap", "wilson_lower", "wilson_upper", "shock"):
        o = parts[key][0]
        for m in list(o.modifiers):
            if m.type == "WIREFRAME":
                o.modifiers.remove(m)
        o.data.materials.clear()
        o.data.materials.append(ghost_mat)

    xray_col = bpy.data.collections.new("XRayBonesCol")
    bpy.context.scene.collection.children.link(xray_col)
    m_gold = make_xray_bone_material("XRayGold", (1.0, 0.80, 0.16, 1.0), 3.4)
    m_cyan = make_xray_bone_material("XRayCyan", (0.12, 0.90, 1.0, 1.0), 3.4)
    m_green = make_xray_bone_material("XRayGreen", (0.28, 0.98, 0.58, 1.0), 3.4)

    setup_eevee(420, 320, samples=10, transparent=False, bloom=False, bg_rgb=(0.03, 0.06, 0.11))
    set_camera_pose(cam, azimuth_deg=45.0, elevation_deg=22.0, dist=26.0, target=(0.0, 0.0, DOC_TZ), ortho_scale=DOC_ORTHO)
    phase_bone_audit = {}
    for idx, t_s in enumerate(doc_phase_times):
        pose_and_shade_blast_at_time(arm_obj, parts, light_obj, t_s)
        parts["flash"][0].hide_render = idx > 0
        parts["surge"][0].hide_render = idx == 0
        parts["stem"][0].hide_render = idx < 1
        parts["cap"][0].hide_render = idx < 1
        parts["wilson_lower"][0].hide_render = idx < 2
        parts["wilson_upper"][0].hide_render = idx < 2
        parts["shock"][0].hide_render = idx != 3
        rebuild_evaluated_xray_bones(arm_obj, xray_col, m_gold, m_cyan, m_green)
        bpy.context.scene.render.filepath = os.path.join(SCRATCH_DIR, "doc_xray", f"xray_phase_{idx}.png")
        bpy.ops.render.render(write_still=True)
        dp = bpy.context.evaluated_depsgraph_get()
        ea = arm_obj.evaluated_get(dp)
        cap_tail_z = (ea.matrix_world @ ea.pose.bones["bone_cap_torus_core"].tail).z
        phase_bone_audit[f"phase_{idx + 1}"] = round(float(cap_tail_z), 3)

    pose_and_shade_blast_at_time(arm_obj, parts, light_obj, 6.20)
    parts["flash"][0].hide_render = True
    parts["shock"][0].hide_render = False
    parts["wilson_lower"][0].hide_render = False
    parts["wilson_upper"][0].hide_render = False
    rebuild_evaluated_xray_bones(arm_obj, xray_col, m_gold, m_cyan, m_green)
    setup_eevee(560, 440, samples=12, transparent=False, bloom=False, bg_rgb=(0.03, 0.06, 0.11))
    for label, az, el, tgt, osc in angle_views:
        set_camera_pose(cam, azimuth_deg=az, elevation_deg=el, dist=26.0, target=tgt, ortho_scale=osc)
        bpy.context.scene.render.filepath = os.path.join(SCRATCH_DIR, "doc_xray", f"xray_angle_{label}.png")
        bpy.ops.render.render(write_still=True)

    # ===== PART B: DEEP NAVIGABLE CRATER (back + front split-rim layers) & 12 ETERNAL FIRE FRAMES =====
    clear_scene()
    setup_eevee(CRATER_FRAME_W * SSAA, CRATER_FRAME_H * SSAA, samples=16, transparent=True, bloom=False)
    add_lighting(core_energy=45.0, sun_energy=3.8, fill_energy=45.0)
    cam_cr = add_camera(ortho=True, ortho_scale=CRATER_ORTHO)
    set_camera_pose(cam_cr, azimuth_deg=0.0, elevation_deg=ELEV_DEG, dist=26.0, target=(0.0, 0.0, 0.0), ortho_scale=CRATER_ORTHO)

    mat_crater = make_crater_shader("Mat_DeepCrater")
    depth_stages = [0.22, 0.48, 0.78, 1.00]
    final_back = final_front = None
    for st_idx, ds in enumerate(depth_stages):
        back, front = build_deep_crater_meshes(f"CraterStage_{st_idx}", depth_scale=ds)
        back.data.materials.append(mat_crater)
        if front is not None:
            front.data.materials.append(mat_crater)
        # Back layer render
        if front is not None:
            front.hide_render = True
        bpy.context.scene.render.filepath = os.path.join(SCRATCH_DIR, "hb_crater", f"back_{st_idx}.png")
        bpy.ops.render.render(write_still=True)
        # Front crest crescent render
        if front is not None:
            back.hide_render = True
            front.hide_render = False
            bpy.context.scene.render.filepath = os.path.join(SCRATCH_DIR, "hb_crater", f"front_{st_idx}.png")
            bpy.ops.render.render(write_still=True)
        if st_idx < len(depth_stages) - 1:
            bpy.data.objects.remove(back, do_unlink=True)
            if front is not None:
                bpy.data.objects.remove(front, do_unlink=True)
        else:
            final_back, final_front = back, front
            back.hide_render = False

    final_back.is_holdout = True
    if final_front is not None:
        final_front.is_holdout = True
        final_front.hide_render = False
    flames = create_fissure_flames_group()
    for f_idx in range(12):
        phase = (2.0 * math.pi * f_idx) / 12.0
        for o, fx, fy, fz, seed_idx in flames:
            flick = 0.65 + 0.45 * math.sin(phase + seed_idx * 1.15)
            sway_x = 0.12 * math.sin(phase + seed_idx * 0.9)
            sway_y = 0.12 * math.cos(phase + seed_idx * 1.3)
            o.location = (fx + sway_x, fy + sway_y, fz)
            o.scale = (0.88 + 0.24 * math.cos(phase + seed_idx), 0.88 + 0.24 * math.cos(phase + seed_idx), max(0.35, flick))
        bpy.context.view_layer.update()
        bpy.context.scene.render.filepath = os.path.join(SCRATCH_DIR, "hb_fire", f"fire_{f_idx:02d}.png")
        bpy.ops.render.render(write_still=True)

    for o, *_ in flames:
        bpy.data.objects.remove(o, do_unlink=True)
    bpy.data.objects.remove(final_back, do_unlink=True)
    if final_front is not None:
        bpy.data.objects.remove(final_front, do_unlink=True)

    # Geological cutaway for the docs plate
    setup_eevee(560, 290, samples=14, transparent=False, bloom=False, bg_rgb=(0.04, 0.07, 0.12))
    cut_back, cut_front = build_deep_crater_meshes("CraterCutaway", depth_scale=1.0, cutaway_front=True)
    cut_back.data.materials.append(mat_crater)
    set_camera_pose(cam_cr, azimuth_deg=0.0, elevation_deg=8.0, dist=26.0, target=(0.0, 0.0, -1.6), ortho_scale=15.0)
    bpy.context.scene.render.filepath = os.path.join(SCRATCH_DIR, "hb_crater", "cutaway.png")
    bpy.ops.render.render(write_still=True)

    audit = {
        "blenderVersion": "3.6.23",
        "rigName": "HelionovaExplosionRig",
        "boneCount": len(bone_meta),
        "bones": bone_meta,
        "phaseCapApexZ": phase_bone_audit,
        "frameTimesSec": [round(t, 4) for t in FRAME_TIMES],
        "frameCount": len(FRAME_TIMES),
        "mushroomWorldCellsW": 26.0,
        "mushroomWorldCellsH": MUSH_FRAME_CELLS_H,
        "anchorX": 0.5,
        "anchorY": 0.84,
        "craterOuterRadiusCells": 6.5,
        "craterDepthCells": -3.2,
        "craterFrameCellsW": CRATER_ORTHO,
        "fireLoopFrames": 12,
        "elapsedSec": round(time.time() - t0, 2),
    }
    with open(RIG_AUDIT_PATH, "w", encoding="utf-8") as f:
        json.dump(audit, f, indent=2)
    print(f"BLENDER_HBOMB_COMPLETE bones={len(bone_meta)} frames={len(FRAME_TIMES)} elapsed={audit['elapsedSec']}s")


if __name__ == "__main__":
    main()
