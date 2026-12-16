#!/usr/bin/env python3
"""
Render the Replicant Rack 01 assembly with Blender (Cycles, CPU).

Usage:
    blender -b --factory-startup -P tools/render_rack.py -- [options]

On machines where Blender's bundled oneAPI Cycles kernel fails to resolve
`sycl::_V1::detail::defaultAsyncHandler` (mixed libsycl versions), build the
tiny shim shipped in tools/ and preload it:

    g++ -shared -fPIC -o tools/sycl_shim.so tools/sycl_shim.cpp
    LD_PRELOAD=$PWD/tools/sycl_shim.so blender -b --factory-startup \
        -P tools/render_rack.py -- --samples 96

The renderer reads the derived layout directly from the OpenSCAD source
(`REPLICANT_LAYOUT` / `REPLICANT_FRAMES` echo), so geometry and renders can
never drift apart.

Options:
    --project   rack-t8-nts3-fm1
    --out       <dir>              output directory (default: <project>/renders)
    --samples   <int>              Cycles samples (default: 64)
    --scale     <float>            resolution scale (default: 1.0)
    --views     hero_nts3,hero_rg34xx,exploded,parts,back
"""
import argparse
import ast
import math
import os
import re
import subprocess
import sys

import bpy
from mathutils import Matrix

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
ARGS = None


# ----------------------------------------------------------------------------
#  Args / OpenSCAD layout echo
# ----------------------------------------------------------------------------
def parse_args():
    argv = sys.argv[sys.argv.index("--") + 1:] if "--" in sys.argv else []
    p = argparse.ArgumentParser()
    p.add_argument("--project", default="rack-t8-nts3-fm1")
    p.add_argument("--out", default=None)
    p.add_argument("--samples", type=int, default=64)
    p.add_argument("--scale", type=float, default=1.0)
    p.add_argument("--views", default="hero_nts3,hero_rg34xx,exploded,parts,back")
    return p.parse_args(argv)


def read_scad_layout(project):
    """Ask OpenSCAD for the derived layout numbers echoed by rack.scad."""
    scad = os.path.join(ROOT, project, "src", "rack.scad")
    import tempfile
    with tempfile.TemporaryDirectory() as tmp:
        res = subprocess.run(
            ["openscad", "-D", 'part="none"', "-o",
             os.path.join(tmp, "layout.stl"), scad],
            capture_output=True, text=True, timeout=120)
    out = res.stdout + "\n" + res.stderr

    layout = dict(tilt=60.0, foot_cut=2.0, wall_w=208.0, t8_Y0=0.0,
                  fm1_Y0=135.0, bay_Y0=260.5, cart_x=26.0, cart_y=10.3,
                  cart_z=2.0, leg_l_x=14.0, leg_r_x=184.0, leg_t=10.0)
    frames = {}

    m = re.search(r"REPLICANT_LAYOUT\s*=\s*\[([^\]]+)\]", out)
    if m:
        v = [float(x) for x in m.group(1).split(",")]
        layout = dict(tilt=v[0], foot_cut=v[1], wall_w=v[2], t8_Y0=v[3],
                      fm1_Y0=v[4], bay_Y0=v[5], cart_x=v[6], cart_y=v[7],
                      cart_z=v[8], leg_l_x=v[9], leg_r_x=v[10], leg_t=v[11])

    idx = out.find("REPLICANT_FRAMES")
    if idx >= 0:
        body = out[out.index("[[", idx):]
        depth, end = 0, len(body)
        for i, ch in enumerate(body):
            if ch == "[":
                depth += 1
            elif ch == "]":
                depth -= 1
                if depth == 0:
                    end = i + 1
                    break
        rows = ast.literal_eval(body[:end])
        for name, row in zip(("t8", "fm1", "nts3", "rg34xx"), rows):
            frames[name] = [float(x) for x in row]
    if len(frames) != 4:
        raise RuntimeError("Could not parse REPLICANT_FRAMES from OpenSCAD output")
    return layout, frames


# ----------------------------------------------------------------------------
#  Materials
# ----------------------------------------------------------------------------
def principled(name, color, roughness=0.5, metallic=0.0, emission=None,
               emission_strength=0.0):
    mat = bpy.data.materials.new(name)
    mat.use_nodes = True
    bsdf = mat.node_tree.nodes["Principled BSDF"]
    bsdf.inputs["Base Color"].default_value = (*color, 1.0)
    bsdf.inputs["Roughness"].default_value = roughness
    bsdf.inputs["Metallic"].default_value = metallic
    if emission is not None:
        bsdf.inputs["Emission Color"].default_value = (*emission, 1.0)
        bsdf.inputs["Emission Strength"].default_value = emission_strength
    return mat


def assign_material(obj, mat):
    obj.data.materials.clear()
    obj.data.materials.append(mat)


def bevel(obj, width=0.6, segments=2, angle_deg=45):
    mod = obj.modifiers.new("Bevel", "BEVEL")
    mod.width = width
    mod.segments = segments
    mod.limit_method = "ANGLE"
    mod.angle_limit = math.radians(angle_deg)
    mod.harden_normals = True
    for poly in obj.data.polygons:
        poly.use_smooth = True


# ----------------------------------------------------------------------------
#  Primitive builders (positions given in mm, device-frame local)
# ----------------------------------------------------------------------------
def _link(obj):
    bpy.context.collection.objects.link(obj)
    return obj


def mesh_box(name, sx, sy, sz, mat, bevel_w=0.0, seg=2):
    """Axis-aligned box centred on the origin."""
    me = bpy.data.meshes.new(name)
    hx, hy, hz = sx / 2, sy / 2, sz / 2
    verts = [(-hx, -hy, -hz), (hx, -hy, -hz), (hx, hy, -hz), (-hx, hy, -hz),
             (-hx, -hy, hz), (hx, -hy, hz), (hx, hy, hz), (-hx, hy, hz)]
    faces = [(0, 3, 2, 1), (4, 5, 6, 7), (0, 1, 5, 4),
             (1, 2, 6, 5), (2, 3, 7, 6), (3, 0, 4, 7)]
    me.from_pydata(verts, [], faces)
    me.update()
    obj = _link(bpy.data.objects.new(name, me))
    assign_material(obj, mat)
    if bevel_w > 0:
        bevel(obj, bevel_w, seg)
    return obj


def mesh_cyl(name, radius, height, mat, seg=28):
    """Cylinder centred on the origin, axis along local Z."""
    import bmesh
    bm = bmesh.new()
    bmesh.ops.create_cone(bm, cap_ends=True, cap_tris=False, segments=seg,
                          radius1=radius, radius2=radius, depth=height)
    me = bpy.data.meshes.new(name)
    bm.to_mesh(me)
    bm.free()
    obj = _link(bpy.data.objects.new(name, me))
    assign_material(obj, mat)
    for poly in me.polygons:
        poly.use_smooth = True
    return obj


def place(obj, frame_m, lx, ly, lz):
    """Set obj's world matrix so its origin sits at (lx, ly, lz) in frame local."""
    obj.matrix_world = frame_m @ Matrix.Translation((lx, ly, lz))
    return obj


def parent_to(obj, parent):
    mw = obj.matrix_world.copy()
    obj.parent = parent
    obj.matrix_parent_inverse = parent.matrix_world.inverted()
    obj.matrix_world = mw
    return obj


# ----------------------------------------------------------------------------
#  Device mockups (proportions from official dimensions, world mm)
# ----------------------------------------------------------------------------
def build_t8(frame_m, parent, mats):
    w, d, t = 188.0, 106.0, 36.2
    parts = []
    body = place(mesh_box("t8_body", w, d, t, mats["t8_orange"], bevel_w=4.0, seg=3),
                 frame_m, 0, 0, t / 2)
    parts.append(body)

    top = place(mesh_box("t8_top", w - 8, d - 8, 1.6, mats["dark_panel"],
                         bevel_w=1.5, seg=2), frame_m, 0, 0, t + 0.4)
    parts.append(top)

    # 8 knobs across the top + coloured rings on the first four
    for i in range(8):
        x = -77 + i * 22
        ring = mats["knob_ring"][i % 4] if i < 4 else mats["knob"]
        parts.append(place(mesh_cyl(f"t8_knob_{i}", 5.2, 8.0, mats["knob"]),
                           frame_m, x, 30, t + 4.6))
        parts.append(place(mesh_cyl(f"t8_ring_{i}", 6.4, 1.2, ring),
                           frame_m, x, 30, t - 0.1))

    # 7-seg display window + red digits
    parts.append(place(mesh_box("t8_disp", 34, 15, 1.0, mats["black_gloss"],
                                bevel_w=0.6), frame_m, -66, 48, t + 1.4))
    for i in range(4):
        parts.append(place(mesh_box(f"t8_dig_{i}", 5.2, 8.6, 0.6, mats["led_red"]),
                           frame_m, -76 + i * 6.8, 48, t + 2.0))

    # transport + step buttons along the bottom
    for i in range(16):
        x = -78 + i * 10.4
        mat = mats["btn_orange"] if i in (1, 3, 7) else mats["btn_grey"]
        parts.append(place(mesh_box(f"t8_btn_{i}", 7.6, 9, 1.6, mat,
                                    bevel_w=0.5), frame_m, x, -43, t + 1.2))

    # small function buttons
    for i in range(4):
        parts.append(place(mesh_box(f"t8_fbtn_{i}", 10, 6, 1.4, mats["btn_grey"],
                                    bevel_w=0.4), frame_m, -62 + i * 13, -25, t + 1.2))

    for p in parts:
        parent_to(p, parent)
    return parts


def build_fm1(frame_m, parent, mats):
    w, d, t = 161.5, 96.5, 28.6
    parts = []
    parts.append(place(mesh_box("fm1_body", w, d, t, mats["fm1_grey"],
                                bevel_w=4.0, seg=3), frame_m, 0, 0, t / 2))

    parts.append(place(mesh_box("fm1_bezel", 40, 30, 2.0, mats["black_gloss"],
                                bevel_w=1.6, seg=2), frame_m, -14, 19, t + 0.6))
    parts.append(place(mesh_box("fm1_screen", 30, 19, 0.6, mats["lcd_blue"]),
                       frame_m, -14, 20, t + 1.75))

    left_knobs = [(-66, 33), (-40, 33), (-66, 8), (-40, 8)]
    right_knobs = [(16, 40), (36, 40), (55, 40), (73, 40)]
    for i, (x, y) in enumerate(left_knobs + right_knobs):
        parts.append(place(mesh_cyl(f"fm1_knob_{i}", 4.8, 7.0, mats["knob"]),
                           frame_m, x, y, t + 3.5))

    parts.append(place(mesh_box("fm1_pad", 62, 30, 2.2, mats["mint"],
                                bevel_w=3.0, seg=3), frame_m, 44, 12, t + 0.4))
    for r in range(2):
        for c in range(5):
            parts.append(place(mesh_box(f"fm1_pbtn_{r}_{c}", 9.6, 9.0, 1.6,
                                        mats["mint_dark"], bevel_w=1.2, seg=2),
                               frame_m, 20 + c * 12, 20 - r * 14, t + 1.6))

    parts.append(place(mesh_box("fm1_keybed", 148, 32, 2.4, mats["mint"],
                                bevel_w=3.5, seg=3), frame_m, 0, -30, t + 0.5))
    for i in range(16):
        parts.append(place(mesh_box(f"fm1_key_{i}", 4.2, 22, 1.4,
                                    mats["mint_light"], bevel_w=1.6, seg=2),
                           frame_m, -66 + i * 8.8, -30, t + 2.2))

    for i in range(2):
        parts.append(place(mesh_box(f"fm1_oct_{i}", 11, 7, 1.8, mats["mint"],
                                    bevel_w=1.0, seg=2),
                           frame_m, -66 + i * 14, -6, t + 1.2))

    for p in parts:
        parent_to(p, parent)
    return parts


def build_nts3(frame_m, parent, mats):
    w, d, t = 104.0, 101.0, 39.0
    parts = []
    parts.append(place(mesh_box("nts3_body", w, d, t, mats["black_matte"],
                                bevel_w=2.5, seg=2), frame_m, 0, 0, t / 2))

    # cream silk-screen: XY pad frame + FX depth strip + pad + buttons
    parts.append(place(mesh_box("nts3_pad_frame", 82, 50, 0.6, mats["cream"]),
                       frame_m, 10, -19, t + 0.3))
    parts.append(place(mesh_box("nts3_pad", 75, 43, 0.8, mats["pad_grey"]),
                       frame_m, 10, -19, t + 0.55))
    parts.append(place(mesh_box("nts3_depth_frame", 16, 50, 0.6, mats["cream"]),
                       frame_m, -38, -19, t + 0.3))
    parts.append(place(mesh_box("nts3_depth", 10, 43, 0.8, mats["pad_grey"]),
                       frame_m, -38, -19, t + 0.55))

    knobs = [(-38, 38), (-32, 14), (-14, 14), (4, 14), (22, 14), (44, 30)]
    for i, (x, y) in enumerate(knobs):
        parts.append(place(mesh_cyl(f"nts3_knob_{i}", 4.4, 7.5, mats["knob"]),
                           frame_m, x, y, t + 3.8))
        parts.append(place(mesh_cyl(f"nts3_cap_{i}", 1.8, 0.8, mats["silver"]),
                           frame_m, x, y, t + 7.8))

    parts.append(place(mesh_box("nts3_disp", 22, 12, 1.0, mats["black_gloss"],
                                bevel_w=0.6), frame_m, 6, 36, t + 0.8))
    for i in range(3):
        parts.append(place(mesh_box(f"nts3_dig_{i}", 4.0, 7.2, 0.5, mats["led_red"]),
                           frame_m, 0 + i * 6, 36, t + 1.4))

    for i in range(2):
        parts.append(place(mesh_box(f"nts3_mbtn_{i}", 10, 8, 1.4, mats["btn_grey"],
                                    bevel_w=1.0, seg=2), frame_m, 48, -8 - i * 16, t + 0.9))

    for p in parts:
        parent_to(p, parent)
    return parts


def build_rg34xx(frame_m, parent, mats):
    w, d, t = 144.6, 81.8, 24.8
    parts = []
    parts.append(place(mesh_box("rg_body", w, d, t, mats["rg_purple"],
                                bevel_w=7.0, seg=4), frame_m, 0, 0, t / 2))

    parts.append(place(mesh_box("rg_bezel", 68, 52, 1.6, mats["black_gloss"],
                                bevel_w=2.0, seg=2), frame_m, 0, 5, t + 0.4))
    parts.append(place(mesh_box("rg_screen", 59, 44, 0.6, mats["lcd_gba"]),
                       frame_m, 0, 5, t + 1.35))

    for sx, sy in ((18, 6), (6, 18)):
        parts.append(place(mesh_box("rg_dpad", sx, sy, 2.6, mats["pad_grey"],
                                    bevel_w=1.6, seg=2), frame_m, -52, 0, t + 1.3))
    for (x, y) in ((44, 12), (56, 2), (32, 2), (44, -8)):
        parts.append(place(mesh_cyl("rg_btn", 4.6, 2.6, mats["btn_light"]),
                           frame_m, x, y, t + 1.3))
    for i in range(2):
        parts.append(place(mesh_box("rg_small", 9, 4, 2.0, mats["btn_grey"],
                                    bevel_w=1.0, seg=2),
                           frame_m, -18 + i * 14, -34, t + 1.0))

    for p in parts:
        parent_to(p, parent)
    return parts


# ----------------------------------------------------------------------------
#  Scene construction
# ----------------------------------------------------------------------------
def reset_scene():
    bpy.ops.wm.read_factory_settings(use_empty=True)
    scene = bpy.context.scene
    scene.render.engine = "CYCLES"
    scene.cycles.device = "CPU"
    scene.cycles.use_denoising = True
    scene.render.film_transparent = False
    scene.render.image_settings.file_format = "PNG"
    scene.render.image_settings.color_mode = "RGB"
    scene.view_settings.look = "None"
    for transform in ("AgX", "Filmic", "Standard"):
        try:
            scene.view_settings.view_transform = transform
            break
        except Exception:
            continue
    return scene


def import_stl(path, name, mat, bevel_w=0.6):
    bpy.ops.wm.stl_import(filepath=path)
    obj = bpy.context.selected_objects[0]
    obj.name = name
    assign_material(obj, mat)
    if bevel_w > 0:
        bevel(obj, bevel_w)
    return obj


def add_plane(size, mat, z=-0.01):
    bpy.ops.mesh.primitive_plane_add(size=size, location=(0, size / 2, z))
    obj = bpy.context.object
    assign_material(obj, mat)
    return obj


def look_at(obj, target):
    from mathutils import Vector
    direction = Vector(target) - obj.location
    obj.rotation_euler = direction.to_track_quat("-Z", "Y").to_euler()


def add_area_light(name, location, target, power, size, color=(1, 1, 1)):
    data = bpy.data.lights.new(name, "AREA")
    data.energy = power
    data.size = size
    data.color = color
    obj = bpy.data.objects.new(name, data)
    bpy.context.collection.objects.link(obj)
    obj.location = location
    look_at(obj, target)
    return obj


def setup_camera(scene, location, target, lens=55):
    cam_data = bpy.data.cameras.new("Camera")
    cam_data.lens = lens
    cam_data.clip_start = 1.0
    cam_data.clip_end = 10000.0
    cam = bpy.data.objects.new("Camera", cam_data)
    bpy.context.collection.objects.link(cam)
    cam.location = location
    look_at(cam, target)
    scene.camera = cam
    return cam


def setup_ortho_camera(scene, location, ortho_scale):
    cam_data = bpy.data.cameras.new("Camera")
    cam_data.type = "ORTHO"
    cam_data.ortho_scale = ortho_scale
    cam_data.clip_start = 1.0
    cam_data.clip_end = 10000.0
    cam = bpy.data.objects.new("Camera", cam_data)
    bpy.context.collection.objects.link(cam)
    cam.location = location
    cam.rotation_euler = (0, 0, 0)
    scene.camera = cam
    return cam


def setup_world(scene, color=(0.035, 0.040, 0.055), strength=0.6):
    world = bpy.data.worlds.new("World")
    world.use_nodes = True
    bg = world.node_tree.nodes["Background"]
    bg.inputs["Color"].default_value = (*color, 1.0)
    bg.inputs["Strength"].default_value = strength
    scene.world = world


def setup_lights(target):
    add_area_light("Key", (-380, -300, 700), target, 5200000, 650, (1.0, 0.95, 0.88))
    add_area_light("Fill", (800, 300, 450), target, 2200000, 850, (0.80, 0.90, 1.0))
    add_area_light("Rim", (104, 650, 620), target, 3200000, 550, (0.85, 0.92, 1.0))


def make_materials():
    return dict(
        dock_charcoal=principled("Dock Charcoal", (0.10, 0.11, 0.13), 0.55),
        dock_slate=principled("Dock Slate", (0.14, 0.15, 0.18), 0.52),
        dock_graphite=principled("Dock Graphite", (0.08, 0.09, 0.11), 0.58),
        cradle_amber=principled("Cradle Amber", (0.74, 0.25, 0.04), 0.46),
        leg_steel=principled("Leg Steel", (0.42, 0.44, 0.47), 0.42),
        floor=principled("Studio Floor", (0.020, 0.022, 0.028), 0.85),

        t8_orange=principled("T-8 Orange", (0.85, 0.20, 0.02), 0.40),
        fm1_grey=principled("FM-1 Grey", (0.22, 0.24, 0.27), 0.48),
        black_matte=principled("Device Black", (0.045, 0.045, 0.050), 0.50),
        rg_purple=principled("RG34XX Purple", (0.32, 0.18, 0.58), 0.32),
        dark_panel=principled("Dark Panel", (0.035, 0.037, 0.042), 0.45),
        black_gloss=principled("Black Gloss", (0.012, 0.012, 0.015), 0.12),
        knob=principled("Knob Black", (0.02, 0.02, 0.022), 0.32),
        silver=principled("Silver", (0.6, 0.62, 0.65), 0.25, 1.0),
        knob_ring=[principled("Ring Red", (0.9, 0.1, 0.05), 0.3),
                   principled("Ring Orange", (0.95, 0.45, 0.05), 0.3),
                   principled("Ring Yellow", (0.95, 0.85, 0.1), 0.3),
                   principled("Ring White", (0.85, 0.85, 0.85), 0.3)],
        btn_orange=principled("Btn Orange", (0.9, 0.35, 0.05), 0.4),
        btn_grey=principled("Btn Grey", (0.16, 0.17, 0.19), 0.45),
        btn_light=principled("Btn Light", (0.55, 0.56, 0.58), 0.4),
        lcd_blue=principled("LCD Blue", (0.55, 0.72, 0.85), 0.25, 0.0,
                            emission=(0.55, 0.75, 0.95), emission_strength=1.5),
        lcd_gba=principled("LCD GBA", (0.30, 0.35, 0.42), 0.25, 0.0,
                           emission=(0.45, 0.55, 0.75), emission_strength=1.0),
        led_red=principled("LED Red", (0.9, 0.05, 0.02), 0.3, 0.0,
                           emission=(1.0, 0.08, 0.03), emission_strength=6.0),
        mint=principled("Mint", (0.42, 0.78, 0.68), 0.55),
        mint_dark=principled("Mint Dark", (0.30, 0.62, 0.54), 0.55),
        mint_light=principled("Mint Light", (0.62, 0.88, 0.80), 0.55),
        cream=principled("Cream Silkscreen", (0.82, 0.76, 0.62), 0.5),
        pad_grey=principled("Pad Grey", (0.07, 0.07, 0.075), 0.6),
    )


def rack_group_matrix(layout, y0):
    """Rack placement of a module whose flat STL origin is its bottom edge."""
    tilt = math.radians(layout["tilt"])
    return (Matrix.Translation((0, 0, -layout["foot_cut"])) @
            Matrix.Rotation(tilt, 4, "X") @
            Matrix.Translation((0, y0, 0)))


def frame_matrix(layout, frame):
    """World matrix of a device frame: [station_Y0, lx, ly, lz, w, d, t]."""
    y0, lx, ly, lz = frame[0], frame[1], frame[2], frame[3]
    return rack_group_matrix(layout, y0) @ Matrix.Translation((lx, ly, lz))


def seat_cradle(obj, layout):
    """Place a flat-exported cartridge STL into the bay socket (bay-local)."""
    m = (rack_group_matrix(layout, layout["bay_Y0"]) @
         Matrix.Translation((layout["cart_x"], layout["cart_y"], layout["cart_z"])))
    obj.matrix_world = m @ obj.matrix_world


def leg_matrix(x_pos):
    """Leg local frame (x = depth, y = height, z = thickness) -> world."""
    return Matrix(((0, 0, 1, x_pos),
                   (1, 0, 0, 0),
                   (0, 1, 0, 0),
                   (0, 0, 0, 1)))


def build_scene(project, layout, frames, cradle_kind="nts3", samples=64, scale=1.0):
    scene = reset_scene()
    scene.cycles.samples = samples
    mats = make_materials()
    stl_dir = os.path.join(ROOT, project, "stl")

    groups = {}
    for g, y0_key in (("t8", "t8_Y0"), ("fm1", "fm1_Y0"), ("bay", "bay_Y0")):
        grp = bpy.data.objects.new("grp_" + g, None)
        bpy.context.collection.objects.link(grp)
        grp.matrix_world = rack_group_matrix(layout, layout[y0_key])
        groups[g] = grp

    mod_mats = {"t8": mats["dock_charcoal"], "fm1": mats["dock_slate"],
                "bay": mats["dock_graphite"]}
    for g in ("t8", "fm1", "bay"):
        obj = import_stl(os.path.join(stl_dir, g + ".stl"), g, mod_mats[g])
        parent_to(obj, groups[g])
        obj.matrix_world = groups[g].matrix_world.copy()

    cradle_name = "cradle_nts3" if cradle_kind == "nts3" else "cradle_rg34xx"
    cradle = import_stl(os.path.join(stl_dir, cradle_name + ".stl"), cradle_name,
                        mats["cradle_amber"], bevel_w=0.5)
    seat_cradle(cradle, layout)
    parent_to(cradle, groups["bay"])

    # rear legs (print the leg STL twice)
    for name, x_pos in (("leg_left", layout["leg_l_x"]),
                        ("leg_right", layout["leg_r_x"])):
        leg = import_stl(os.path.join(stl_dir, "leg.stl"), name,
                         mats["leg_steel"], bevel_w=0.4)
        leg.matrix_world = leg_matrix(x_pos) @ leg.matrix_world

    devices = {
        "t8": build_t8(frame_matrix(layout, frames["t8"]), groups["t8"], mats),
        "fm1": build_fm1(frame_matrix(layout, frames["fm1"]), groups["fm1"], mats),
        "nts3": build_nts3(frame_matrix(layout, frames["nts3"]), groups["bay"], mats),
        "rg34xx": build_rg34xx(frame_matrix(layout, frames["rg34xx"]), groups["bay"], mats),
    }
    hidden = "rg34xx" if cradle_kind == "nts3" else "nts3"
    for obj in devices[hidden]:
        bpy.data.objects.remove(obj, do_unlink=True)

    add_plane(6000, mats["floor"])
    setup_world(scene)
    setup_lights((104, 110, 170))

    scene.render.resolution_x = int(1800 * scale)
    scene.render.resolution_y = int(1250 * scale)
    return scene, groups


def slope_shift(groups, layout, keys, distance):
    """Shift the given module groups up-slope (for the exploded view)."""
    tilt = math.radians(layout["tilt"])
    delta = Matrix.Translation((0, math.cos(tilt) * distance,
                                math.sin(tilt) * distance))
    for k in keys:
        if k in groups:
            groups[k].matrix_world = delta @ groups[k].matrix_world


def layout_parts(scene, project):
    """All printable STLs in a top-down grid (orthographic 'parts' view)."""
    mats = make_materials()
    stl_dir = os.path.join(ROOT, project, "stl")
    names = ["t8", "fm1", "bay", "cradle_nts3", "cradle_rg34xx", "leg"]
    pmats = [principled("Part T8", (0.13, 0.14, 0.17), 0.55),
             principled("Part FM1", (0.16, 0.17, 0.21), 0.52),
             principled("Part Bay", (0.11, 0.12, 0.15), 0.58),
             principled("Part Cradle A", (0.74, 0.25, 0.04), 0.46),
             principled("Part Cradle B", (0.74, 0.25, 0.04), 0.46),
             principled("Part Leg", (0.42, 0.44, 0.47), 0.42)]
    places = [(0, 0), (232, 0), (464, 0), (0, 176), (180, 176), (360, 176)]
    for name, mat, (gx, gy) in zip(names, pmats, places):
        obj = import_stl(os.path.join(stl_dir, name + ".stl"), "part_" + name,
                         mat, bevel_w=0.5)
        xs = [v.co.x for v in obj.data.vertices]
        ys = [v.co.y for v in obj.data.vertices]
        zs = [v.co.z for v in obj.data.vertices]
        obj.location = (gx - min(xs), gy - min(ys), -min(zs))
    add_plane(6000, mats["floor"])
    setup_world(scene)
    setup_lights((336, 160, 0))
    setup_ortho_camera(scene, (336, 165, 900), ortho_scale=720)


def render_view(scene, view, out_path, scale=1.0):
    if view == "hero_nts3":
        setup_camera(scene, (-430, -560, 340), (104, 100, 170), lens=50)
        res = (1800, 1250)
    elif view == "hero_rg34xx":
        setup_camera(scene, (600, -500, 350), (104, 100, 170), lens=50)
        res = (1800, 1250)
    elif view == "back":
        setup_camera(scene, (104, 900, 470), (104, 100, 150), lens=42)
        res = (1800, 1250)
    elif view == "exploded":
        setup_camera(scene, (-620, -660, 460), (104, 130, 210), lens=48)
        res = (1800, 1250)
    else:
        setup_camera(scene, (-430, -560, 340), (104, 100, 170), lens=50)
        res = (1800, 1250)
    scene.render.resolution_x = int(res[0] * scale)
    scene.render.resolution_y = int(res[1] * scale)
    scene.render.filepath = out_path
    bpy.ops.render.render(write_still=True)
    print("RENDERED", out_path)


def main():
    global ARGS
    ARGS = parse_args()
    layout, frames = read_scad_layout(ARGS.project)
    out_dir = ARGS.out or os.path.join(ROOT, ARGS.project, "renders")
    os.makedirs(out_dir, exist_ok=True)
    views = [v.strip() for v in ARGS.views.split(",") if v.strip()]

    for view in views:
        if view == "parts":
            scene = reset_scene()
            scene.cycles.samples = ARGS.samples
            layout_parts(scene, ARGS.project)
            scene.render.resolution_x = int(1800 * ARGS.scale)
            scene.render.resolution_y = int(1250 * ARGS.scale)
            scene.render.filepath = os.path.join(out_dir, "parts.png")
            bpy.ops.render.render(write_still=True)
            print("RENDERED", scene.render.filepath)
            continue

        cradle = "rg34xx" if view == "hero_rg34xx" else "nts3"
        scene, groups = build_scene(ARGS.project, layout, frames,
                                    cradle_kind=cradle, samples=ARGS.samples,
                                    scale=ARGS.scale)
        if view == "exploded":
            slope_shift(groups, layout, ["fm1"], 45)
            slope_shift(groups, layout, ["bay"], 90)
        render_view(scene, view, os.path.join(out_dir, f"{view}.png"), ARGS.scale)


if __name__ == "__main__":
    main()
