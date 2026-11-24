"""Preview stage for the proxy rig: a floor that shows sliding, light that shows form, and the
crowd's position, so a move can be judged in Blender before it goes anywhere near Roblox.

    import huss_scene
    huss_scene.dress()

None of this is exported. It only exists to look at.
"""
import math

import bmesh
import bpy
from mathutils import Vector

import huss_rig

FPS = 30


def _checker_material(name, a, b, squares_per_stud=0.5):
    mat = bpy.data.materials.get(name)
    if mat is not None:
        return mat
    mat = bpy.data.materials.new(name)
    mat.use_nodes = True
    nodes, links = mat.node_tree.nodes, mat.node_tree.links
    shader = next(n for n in nodes if n.type == "BSDF_PRINCIPLED")
    shader.inputs["Roughness"].default_value = 0.85
    try:
        coords = nodes.new("ShaderNodeTexCoord")
        checker = nodes.new("ShaderNodeTexChecker")
        checker.inputs["Scale"].default_value = squares_per_stud
        checker.inputs["Color1"].default_value = a
        checker.inputs["Color2"].default_value = b
        links.new(coords.outputs["Object"], checker.inputs["Vector"])
        links.new(checker.outputs["Color"], shader.inputs["Base Color"])
    except Exception as error:          # node names change between Blender versions: fall back to flat
        print("checker material fell back to a flat colour:", error)
        shader.inputs["Base Color"].default_value = a
    mat.diffuse_color = a
    return mat


def _flat_material(name, color, emission=0.0):
    mat = bpy.data.materials.get(name)
    if mat is None:
        mat = bpy.data.materials.new(name)
        mat.use_nodes = True
        shader = next(n for n in mat.node_tree.nodes if n.type == "BSDF_PRINCIPLED")
        shader.inputs["Base Color"].default_value = color
        shader.inputs["Roughness"].default_value = 0.7
        if emission > 0 and "Emission Strength" in shader.inputs:
            shader.inputs["Emission Color"].default_value = color
            shader.inputs["Emission Strength"].default_value = emission
        mat.diffuse_color = color
    return mat


def _mesh_object(name, build):
    huss_rig.remove(name)
    mesh = bpy.data.meshes.new(name)
    obj = bpy.data.objects.new(name, mesh)
    huss_rig.collection("HUSS_Stage").objects.link(obj)
    bm = bmesh.new()
    build(bm)
    bm.to_mesh(mesh)
    bm.free()
    return obj


def dress(crowd=True):
    scene = bpy.context.scene
    scene.render.fps = FPS
    scene.unit_settings.system = "NONE"          # 1 unit = 1 stud; no metres anywhere
    world = scene.world or bpy.data.worlds.new("World")
    scene.world = world
    world.use_nodes = True
    background = next((n for n in world.node_tree.nodes if n.type == "BACKGROUND"), None)
    if background is not None:
        background.inputs["Color"].default_value = (0.12, 0.14, 0.20, 1)
        background.inputs["Strength"].default_value = 1.0

    floor = _mesh_object("Stage_Floor", lambda bm: bmesh.ops.create_grid(bm, x_segments=1, y_segments=1, size=80))
    floor.data.materials.append(_checker_material("huss_floor", (0.30, 0.31, 0.36, 1), (0.22, 0.23, 0.28, 1)))
    floor.location = (0, 0, -0.001)
    floor.hide_select = True

    # The pad the performer may stand anywhere on (12 studs, WorldSpec stageRadius), as a ring.
    def ring(bm):
        outer = bmesh.ops.create_circle(bm, cap_ends=False, segments=64, radius=12.0)["verts"]
        inner = bmesh.ops.create_circle(bm, cap_ends=False, segments=64, radius=11.7)["verts"]
        bmesh.ops.bridge_loops(bm, edges=list({e for v in outer + inner for e in v.link_edges}))
    pad = _mesh_object("Stage_Pad", ring)
    pad.data.materials.append(_flat_material("huss_pad", (1.0, 0.75, 0.2, 1), 1.5))
    pad.location = (0, 0, 0.004)
    pad.hide_select = True

    for name, kind, location, energy, size in (
        ("Key", "SUN", (6, -8, 12), 3.0, None),
        ("Fill", "AREA", (-9, -6, 6), 500.0, 10.0),
        ("Rim", "AREA", (3, 12, 9), 700.0, 8.0),
    ):
        old = bpy.data.objects.get(name)
        if old is not None:
            bpy.data.objects.remove(old, do_unlink=True)
        data = bpy.data.lights.new(name, kind)
        data.energy = energy
        if size:
            data.size = size
        light = bpy.data.objects.new(name, data)
        huss_rig.collection("HUSS_Stage").objects.link(light)
        light.location = location
        direction = Vector((0, 0, 3)) - Vector(location)
        light.rotation_euler = direction.to_track_quat("-Z", "Y").to_euler()
    old = bpy.data.objects.get("Light")
    if old is not None:
        bpy.data.objects.remove(old, do_unlink=True)

    if crowd:
        build_crowd()
    return scene


# The crowd in the game is six-box figures: torso 2x2x1, head, two arms and two legs 1x2x1.
# First row of the party is about 17.5 studs in front of the middle of the stage (WorldSpec).
def build_crowd(rows=3, per_row=7, first_row=17.5, row_gap=7.0):
    def figures(bm):
        import random
        rng = random.Random(7)
        for row in range(rows):
            for i in range(per_row):
                x = (i - (per_row - 1) / 2) * 5.0 + rng.uniform(-1.2, 1.2)
                z = -(first_row + row * row_gap) + rng.uniform(-1.5, 1.5)
                for centre, dims in (
                    ((0, 3, 0), (2, 2, 1)), ((0, 4.5, 0), (1.2, 1.2, 1.2)),
                    ((1.5, 3, 0), (1, 2, 1)), ((-1.5, 3, 0), (1, 2, 1)),
                    ((0.5, 1, 0), (1, 2, 1)), ((-0.5, 1, 0), (1, 2, 1)),
                ):
                    made = bmesh.ops.create_cube(bm, size=1.0)
                    offset = huss_rig.to_bl((x + centre[0], centre[1], z + centre[2]))
                    for vert in made["verts"]:
                        vert.co = Vector((vert.co.x * dims[0], vert.co.y * dims[2], vert.co.z * dims[1])) + offset
    crowd = _mesh_object("Stage_Crowd", figures)
    crowd.data.materials.append(_flat_material("huss_crowd", (0.35, 0.38, 0.50, 1)))
    crowd.hide_select = True
    return crowd


def camera(name="Cam", lens=35.0):
    """A camera aimed with look_from. Returns the object."""
    obj = bpy.data.objects.get(name)
    if obj is None or obj.type != "CAMERA":
        data = bpy.data.cameras.new(name)
        obj = bpy.data.objects.new(name, data)
        huss_rig.collection("HUSS_Stage").objects.link(obj)
    obj.data.lens = lens
    obj.data.clip_start, obj.data.clip_end = 0.1, 500.0
    obj.rotation_mode = "QUATERNION"
    return obj


def look_from(cam, eye, target):
    """Places a camera at `eye` looking at `target`, both in root space (Roblox axes)."""
    eye_bl, target_bl = huss_rig.to_bl(eye), huss_rig.to_bl(target)
    cam.location = eye_bl
    cam.rotation_quaternion = (target_bl - eye_bl).to_track_quat("-Z", "Y")
