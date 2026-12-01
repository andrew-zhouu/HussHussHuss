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
             the ball stays in the hand whatever the avatar's proportions are. Two tracks are
             written only by a clip that uses them: `size` (Take.ball_size) and `under`
             (Take.ball_under: the game puts the ball's top under his soles, on any avatar).
    camera   the scene camera in root space (position, rotation, vertical field of view), and the
             frames where the shot cuts.
    events   the timeline's markers, in seconds.

Cameras per venue
    A move whose cameras(take, venue) builds a different camera for each venue gets one track per
    venue (venue_cameras): `camera` is the first venue's (it names its `venue`) and `cameras` holds
    the others by venue id. Such tracks also carry `aim`, the point each frame's camera looks at, in
    root space, so the game can re-aim a camera that the venue's limits moved (ClipPlayer.luau).
    A move with one camera is written exactly as before, without `venue`, `aim` or `cameras`.

How a Transform is derived (see huss_rig.py for why the rest pose is Roblox's identity pose)
    A part rests axis-aligned at `centre`. A bone that has moved by D (its matrix now, times its
    rest matrix inverted, converted to Roblox axes) carries its part to  D * T(centre).
    Roblox says  Part1 = Part0 * T(a0) * Transform * T(a1)^-1,  so
        Transform = T(a0)^-1 * Part0^-1 * Part1 * T(a1)
"""
import inspect
import json
import math
import os

import bpy
from mathutils import Matrix, Vector

import huss_rig

K = huss_rig.RBX_FROM_BL.to_4x4()
K_INV = K.inverted()
BALL_UNDER = "huss_under"   # the ball's custom property huss_anim.Take.ball_under keys (0..1)


def ball_extras(b):
    """The ball tracks a clip carries only when used: `size` (uniform scale, 1 = the normal ball)
    when any frame differs from 1, `under` (0..1: the ball's top under his soles) when any frame
    is above 0. Returns {name: values}."""
    out = {}
    if any(abs(v - 1) > 5e-4 for v in b.get("size", ())):
        out["size"] = b["size"]
    if any(v > 5e-4 for v in b.get("under", ())):
        out["under"] = b["under"]
    return out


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
            # Ball size (huss_anim Take.ball_size) and the "under" contact (Take.ball_under): written
            # only when a frame uses them (write_json, write_luau), so other clips do not change.
            size = ball.matrix_world.to_scale().x
            b.setdefault("size", []).append(size)
            b.setdefault("under", []).append(float(ball.get(BALL_UNDER, 0.0)))
            if abs(size - 1) > 1e-6:                   # the rotation of a scaled ball, without its scale
                b["rot"][-1] = _quat(world.to_3x3().normalized())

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


# ---- cameras per venue -----------------------------------------------------------------------------
VENUES = ("party", "overtime")  # the game's venue ids (WorldSpec.VenueOrder): the first is the default
AIM_AHEAD = 1.0                 # a shot with no aim target looks at the point of its view nearest the pelvis


def takes_venue(cameras):
    """Whether a move's cameras() builds a camera per venue (it has a `venue` parameter)."""
    try:
        return "venue" in inspect.signature(cameras).parameters
    except (TypeError, ValueError):
        return False


def _aim_target(camera):
    """The object a shot camera is aimed at: its tracking constraint's target (huss_anim's Aim_)."""
    for constraint in camera.constraints:
        target = getattr(constraint, "target", None)
        if target is not None and constraint.type in ("TRACK_TO", "DAMPED_TRACK", "LOCKED_TRACK") and constraint.influence > 0:
            return target
    return bpy.data.objects.get("Aim_" + camera.name[len("Shot_"):])


def sample_camera(rig, start, end):
    """One camera track: position, rotation and lens as sample() reads them, plus the aim point of
    every frame in root space, from the shot's aim target. A shot without one (a camera keyed by
    rotation) gets the point on its line of sight nearest his pelvis."""
    scene = bpy.context.scene
    track = {"pos": [], "rot": [], "fov": [], "cuts": [], "aim": []}
    previous_camera = None
    pelvis_bone = rig.pose.bones.get("LowerTorso")
    for frame in range(start, end + 1):
        scene.frame_set(frame)
        bpy.context.view_layer.update()
        camera = huss_rig.camera_at(scene, frame)
        if camera is None or not camera.name.startswith("Shot_"):
            continue
        world = K @ camera.matrix_world
        eye = world.translation.copy()
        track["pos"].append(list(eye))
        track["rot"].append(_quat(world))
        track["fov"].append(vertical_fov(camera, scene))
        target = _aim_target(camera)
        if target is not None:
            aim = (K @ target.matrix_world).translation
        else:
            forward = (world.to_3x3() @ Vector((0, 0, -1))).normalized()
            pelvis = (K @ (rig.matrix_world @ Matrix.Translation(pelvis_bone.head))).translation if pelvis_bone else eye + forward
            aim = eye + forward * max(AIM_AHEAD, (pelvis - eye).dot(forward))
        track["aim"].append([aim.x, aim.y, aim.z])
        if previous_camera is not None and camera.name != previous_camera:
            track["cuts"].append(frame - start)
        previous_camera = camera.name
    return track if track["pos"] else None


def clear_shots(take):
    """Removes the shot cameras, their aim targets and their markers, so cameras() can run again."""
    scene = bpy.context.scene
    for marker in list(scene.timeline_markers):
        if marker.camera is not None:
            scene.timeline_markers.remove(marker)
    for obj in list(bpy.data.objects):
        if obj.name.startswith(("Shot_", "Aim_")):
            data = obj.data
            if obj.animation_data is not None and obj.animation_data.action is not None:
                bpy.data.actions.remove(obj.animation_data.action)
            bpy.data.objects.remove(obj, do_unlink=True)
            if data is not None:
                if data.animation_data is not None and data.animation_data.action is not None:
                    bpy.data.actions.remove(data.animation_data.action)
                bpy.data.cameras.remove(data)
    take.shots.clear()
    scene.camera = None


def venue_cameras(clip, cameras, take, start, end, venues=VENUES):
    """Builds and samples cameras(take, venue) for each venue into the clip: `camera` becomes the
    first venue's track and `cameras` the others'. The scene is left with the first venue's shots,
    as build() made it."""
    tracks = {}
    for venue in venues:
        clear_shots(take)
        cameras(take, venue)
        tracks[venue] = sample_camera(take.rig, start, end)
        if tracks[venue] is None:
            raise ValueError("cameras(take, %r) made no shot camera" % venue)
    clear_shots(take)
    cameras(take, venues[0])
    bpy.context.scene.frame_set(start)
    clip["camera"] = dict(tracks[venues[0]], venue=venues[0])
    clip["cameras"] = {venue: tracks[venue] for venue in venues[1:]}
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
        for key, values in ball_extras(b).items():
            out["ball"][key] = [_round(v, 4 if key == "size" else 3) for v in values]
    def pack_camera(c):
        packed = {"pos": pack(c["pos"], 3), "rot": pack(c["rot"], 5), "fov": [_round(v, 2) for v in c["fov"]], "cuts": c["cuts"]}
        if "aim" in c:
            packed["aim"] = pack(c["aim"], 3)
        if "venue" in c:
            packed = dict({"venue": c["venue"]}, **packed)
        return packed

    if clip["camera"]:
        out["camera"] = pack_camera(clip["camera"])
    if clip.get("cameras"):
        out["cameras"] = {venue: pack_camera(c) for venue, c in clip["cameras"].items()}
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
        ]
        extras = ball_extras(b)
        if "size" in extras:
            lines.append("\t\t-- per frame: the ball's size, 1 = the normal ball (CharacterFX scales it)")
            lines.append("\t\tsize = { %s }," % ",".join(_number(v, 4) for v in extras["size"]))
        if "under" in extras:
            lines.append("\t\t-- per frame, 0..1: the ball's top is under his soles (CharacterFX moves it there)")
            lines.append("\t\tunder = { %s }," % ",".join(_number(v, 3) for v in extras["under"]))
        lines.append("\t},")
    def camera_lines(c, indent):
        inner, rows = indent + "\t", indent + "\t\t"
        out = ['%svenue = "%s",' % (inner, c["venue"])] if "venue" in c else []
        out += [
            inner + "pos = {", _rows(c["pos"], 3, rows), inner + "},",
            inner + "rot = {", _rows(c["rot"], 4, rows), inner + "},",
            inner + "fov = { %s }," % ",".join(_number(v, 2) for v in c["fov"]),
            inner + "cuts = { %s }," % ",".join(str(v) for v in c["cuts"]),
        ]
        if "aim" in c:
            out += [inner + "-- frames x (x, y, z): the point this camera looks at, in root space",
                    inner + "aim = {", _rows(c["aim"], 3, rows), inner + "},"]
        return out

    if clip["camera"]:
        lines += ["\tcamera = {"] + camera_lines(clip["camera"], "\t") + ["\t},"]
    if clip.get("cameras"):
        lines += ["\t-- the same move's camera at the other venues, by venue id", "\tcameras = {"]
        for venue, c in clip["cameras"].items():
            lines += ["\t\t%s = {" % venue] + camera_lines(c, "\t\t") + ["\t\t},"]
        lines.append("\t},")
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
