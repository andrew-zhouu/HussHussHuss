"""Exports the proxy rig's animation as the joint transforms Roblox applies.

    import huss_export
    clip = huss_export.sample(rig, ball)                       # reads every frame of the scene range
    huss_export.write_json(clip, "assets/exports/animations/windmill_dunk.json")
    huss_export.write_luau(clip, "StarterPlayerScripts/Client/Clips/WindmillDunk.luau", source="...")

What a clip holds, per frame
    rot      one quaternion per joint: the rotation of that joint's Transform
    rootPos  the translation of the Root joint's Transform (the pelvis moving), in studs on the rig
             the clip was authored on. The game scales it by the avatar's hip height.
    ball     where the ball is: in root space, and in each hand's own space, plus how firmly each
             hand holds it. The game uses the hand-space position while a hand holds the ball, so
             the ball stays in the hand whatever the avatar's proportions are.
    camera   the scene camera in root space (position, rotation, vertical field of view), and the
             frames where the shot cuts.
    events   the timeline's markers, in seconds.

How a Transform is derived (see huss_rig.py for why the rest pose is Roblox's identity pose)
    A part rests axis-aligned at `centre`. A bone that has moved by D (its matrix now, times its
    rest matrix inverted, converted to Roblox axes) carries its part to  D * T(centre).
    Roblox says  Part1 = Part0 * T(a0) * Transform * T(a1)^-1,  so
        Transform = T(a0)^-1 * Part0^-1 * Part1 * T(a1)
"""
import json
import math
import os

import bpy
from mathutils import Matrix, Vector

import huss_rig

K = huss_rig.RBX_FROM_BL.to_4x4()
K_INV = K.inverted()


def _rbx(matrix):
    """A 4x4 in Blender world/armature axes -> the same transform in root space (Roblox axes)."""
    return K @ matrix @ K_INV


def _translation(v):
    return Matrix.Translation(Vector(v))


def _quat(matrix):
    q = matrix.to_quaternion()
    return [q.x, q.y, q.z, q.w]


def sample(rig, ball=None, start=None, end=None, name="Clip"):
    scene = bpy.context.scene
    start = scene.frame_start if start is None else start
    end = scene.frame_end if end is None else end
    spec = huss_rig.load_spec(rig["huss_spec"])
    centre, joints = spec["centre"], spec["joints"]
    rest = {bone.name: bone.matrix_local.copy() for bone in rig.data.bones}
    pb = rig.pose.bones
    fps = scene.render.fps / scene.render.fps_base

    clip = {
        "name": name, "fps": fps, "frames": end - start + 1, "duration": (end - start) / fps,
        "hipHeight": spec["hipHeight"], "rig": spec["name"],
        "joints": [j["name"] for j in joints],
        "rot": [], "rootPos": [],
        "ball": {"pos": [], "rot": [], "inRight": [], "inLeft": [], "holdRight": [], "holdLeft": []} if ball else None,
        "camera": {"pos": [], "rot": [], "fov": [], "cuts": []},
        "events": [],
    }
    worst_drift = 0.0
    previous_camera = None
    for frame in range(start, end + 1):
        scene.frame_set(frame)
        bpy.context.view_layer.update()
        part = {}
        for bone_name in list(centre.keys()):
            moved = _rbx(pb[bone_name].matrix @ rest[bone_name].inverted())
            part[bone_name] = moved @ _translation(centre[bone_name])
        frame_rot = []
        for joint in joints:
            transform = _translation(joint["a0"]).inverted() @ part[joint["parent"]].inverted() @ part[joint["child"]] @ _translation(joint["a1"])
            frame_rot.append(_quat(transform))
            offset = transform.translation
            if joint["name"] == "Root":
                clip["rootPos"].append([offset.x, offset.y, offset.z])
            else:
                worst_drift = max(worst_drift, offset.length)   # a joint must not slide apart
        clip["rot"].append(frame_rot)

        if ball is not None:
            world = _rbx(ball.matrix_world)
            position = world.translation
            b = clip["ball"]
            b["pos"].append([position.x, position.y, position.z])
            b["rot"].append(_quat(world))
            for key, hand in (("inRight", "RightHand"), ("inLeft", "LeftHand")):
                local = part[hand].inverted() @ position
                b[key].append([local.x, local.y, local.z])
            b["holdRight"].append(ball.constraints["HoldR"].influence)
            b["holdLeft"].append(ball.constraints["HoldL"].influence)

        camera = huss_rig.camera_at(scene, frame)
        if camera is not None and camera.name.startswith("Shot_"):
            # Blender cameras look down their own -Z with +Y up, and so does a Roblox CFrame, so
            # only the world axes change: no conjugation here, unlike a part's movement.
            world = K @ camera.matrix_world
            clip["camera"]["pos"].append(list(world.translation))
            clip["camera"]["rot"].append(_quat(world))
            clip["camera"]["fov"].append(vertical_fov(camera, scene))
            if previous_camera is not None and camera.name != previous_camera:
                clip["camera"]["cuts"].append(frame - start)
            previous_camera = camera.name

    if not clip["camera"]["pos"]:
        clip["camera"] = None
    for marker in sorted(scene.timeline_markers, key=lambda m: m.frame):
        if start <= marker.frame <= end:
            clip["events"].append({"name": marker.name, "time": (marker.frame - start) / fps})
    clip["jointDrift"] = worst_drift
    return clip


def vertical_fov(camera, scene, aspect=None):
    """Roblox's Camera.FieldOfView is vertical, in degrees. A camera whose sensor fit is VERTICAL
    (every Shot_ camera huss_anim makes) has the same vertical field of view at every aspect. Any
    other fit depends on the picture's aspect: `aspect` (width / height) defaults to the scene's
    render resolution, which is what the export writes; the game then keeps that VERTICAL angle on
    every screen, so a review picture of such a camera must use this number (huss_review.film does)."""
    data = camera.data
    if aspect is None:
        aspect = (scene.render.resolution_x * scene.render.pixel_aspect_x) / (scene.render.resolution_y * scene.render.pixel_aspect_y)
    fit = data.sensor_fit
    if fit == "VERTICAL":
        return math.degrees(2 * math.atan(data.sensor_height / (2 * data.lens)))
    if fit == "AUTO" and aspect < 1:                   # portrait: the sensor width runs vertically
        return math.degrees(2 * math.atan(data.sensor_width / (2 * data.lens)))
    horizontal = 2 * math.atan(data.sensor_width / (2 * data.lens))
    return math.degrees(2 * math.atan(math.tan(horizontal / 2) / aspect))


def _absolute(path):
    return path if os.path.isabs(path) else os.path.join(huss_rig.REPO, path)


def _round(value, digits):
    rounded = round(value, digits)
    return 0.0 if rounded == 0 else rounded


def write_json(clip, path):
    path = _absolute(path)
    os.makedirs(os.path.dirname(path), exist_ok=True)

    def pack(rows, digits):
        return [[_round(v, digits) for v in row] for row in rows]

    out = dict(clip)
    out["rot"] = [[[_round(v, 5) for v in q] for q in frame] for frame in clip["rot"]]
    out["rootPos"] = pack(clip["rootPos"], 4)
    if clip["ball"]:
        b = clip["ball"]
        out["ball"] = {"pos": pack(b["pos"], 4), "rot": pack(b["rot"], 5), "inRight": pack(b["inRight"], 4), "inLeft": pack(b["inLeft"], 4),
                       "holdRight": [_round(v, 3) for v in b["holdRight"]], "holdLeft": [_round(v, 3) for v in b["holdLeft"]]}
    if clip["camera"]:
        c = clip["camera"]
        out["camera"] = {"pos": pack(c["pos"], 3), "rot": pack(c["rot"], 5), "fov": [_round(v, 2) for v in c["fov"]], "cuts": c["cuts"]}
    out["jointDrift"] = _round(clip["jointDrift"], 6)
    with open(path, "w", encoding="utf-8", newline="\n") as f:
        json.dump(out, f, separators=(",", ":"))
        f.write("\n")
    return path


def _number(value, digits):
    text = ("%." + str(digits) + "f") % value
    text = text.rstrip("0").rstrip(".")
    return "0" if text in ("", "-0") else text


def _rows(rows, digits, indent="\t\t"):
    """One frame per line keeps diffs readable and the file loadable."""
    return "\n".join(indent + ",".join(_number(v, digits) for v in row) + "," for row in rows)


def write_luau(clip, path, source=""):
    path = _absolute(path)
    os.makedirs(os.path.dirname(path), exist_ok=True)
    lines = [
        "-- GENERATED by tools/blender/huss_export.py. Do not edit: change the Blender file and export again.",
        "-- Source: %s" % (source or "(unsaved Blender file)"),
        "-- Authored on the '%s' rig at %g fps. Layout is documented in ClipPlayer.luau." % (clip["rig"], clip["fps"]),
        "return {",
        '\tname = "%s",' % clip["name"],
        "\tfps = %s," % _number(clip["fps"], 3),
        "\tframes = %d," % clip["frames"],
        "\tduration = %s," % _number(clip["duration"], 5),
        "\thipHeight = %s," % _number(clip["hipHeight"], 4),
        "\tjoints = { %s }," % ", ".join('"%s"' % j for j in clip["joints"]),
        "\t-- frames x joints x (qx, qy, qz, qw)",
        "\trot = {",
        _rows([[v for q in frame for v in q] for frame in clip["rot"]], 4),
        "\t},",
        "\t-- frames x (x, y, z): the Root joint's translation",
        "\trootPos = {",
        _rows(clip["rootPos"], 3),
        "\t},",
    ]
    if clip["ball"]:
        b = clip["ball"]
        lines += [
            "\tball = {",
            "\t\tpos = {", _rows(b["pos"], 3, "\t\t\t"), "\t\t},",
            "\t\trot = {", _rows(b["rot"], 4, "\t\t\t"), "\t\t},",
            "\t\tinRight = {", _rows(b["inRight"], 3, "\t\t\t"), "\t\t},",
            "\t\tinLeft = {", _rows(b["inLeft"], 3, "\t\t\t"), "\t\t},",
            "\t\tholdRight = { %s }," % ",".join(_number(v, 3) for v in b["holdRight"]),
            "\t\tholdLeft = { %s }," % ",".join(_number(v, 3) for v in b["holdLeft"]),
            "\t},",
        ]
    if clip["camera"]:
        c = clip["camera"]
        lines += [
            "\tcamera = {",
            "\t\tpos = {", _rows(c["pos"], 3, "\t\t\t"), "\t\t},",
            "\t\trot = {", _rows(c["rot"], 4, "\t\t\t"), "\t\t},",
            "\t\tfov = { %s }," % ",".join(_number(v, 2) for v in c["fov"]),
            "\t\tcuts = { %s }," % ",".join(str(v) for v in c["cuts"]),
            "\t},",
        ]
    lines.append("\tevents = {")
    for event in clip["events"]:
        lines.append('\t\t{ "%s", %s },' % (event["name"], _number(event["time"], 4)))
    lines += ["\t},", "}", ""]
    with open(path, "w", encoding="utf-8", newline="\n") as f:
        f.write("\n".join(lines))
    return path


def write_fbx(rig, path):
    """The same animation as an FBX, the format Roblox's Animation Editor imports. The game does
    not use this file; it exists so the move can be published as a Roblox animation asset later."""
    path = _absolute(path)
    os.makedirs(os.path.dirname(path), exist_ok=True)
    for obj in bpy.context.selected_objects:
        obj.select_set(False)
    rig.select_set(True)
    bpy.context.view_layer.objects.active = rig
    bpy.ops.export_scene.fbx(
        filepath=path, use_selection=True, object_types={"ARMATURE"},
        add_leaf_bones=False, use_armature_deform_only=True,
        bake_anim=True, bake_anim_use_all_bones=True, bake_anim_use_nla_strips=False,
        bake_anim_use_all_actions=False, bake_anim_force_startend_keying=False, bake_anim_simplify_factor=0.0,
        apply_scale_options="FBX_SCALE_UNITS", axis_forward="Z", axis_up="Y",
    )
    return path
