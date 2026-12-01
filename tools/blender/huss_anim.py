"""Keyframing helpers for the R15 proxy rig. Everything is given the way Roblox thinks about it.

    take = huss_anim.Take(rig, ball)
    take.fk(12, "shoulder.R", x=-170, z=15)        # degrees, same meaning as CFrame.Angles
    take.hips(12, y=-0.9)                          # pelvis offset from rest, studs, root space
    take.foot(12, "R", 0.9, 0, -0.4, yaw=-20)      # where the sole is, root space
    take.ik(12, "arm.R", 1)                        # switch a limb to IK (0 = FK)

Conventions (verified against the engine on 2026-11-23, see the vault note on the pipeline)
    fk(x, y, z) is CFrame.Angles(x, y, z) = Rx * Ry * Rz on that joint's Transform.
    For a limb hanging down:  +x swings it forward, +z lifts it to the character's RIGHT.
    For spine and head:       +x leans BACK, +y turns to the character's LEFT, +z tilts to its LEFT.
    Root space: x = character's right, y = up from the floor, z = behind the character.

Limbs are FK or IK
    IK limbs follow a control (ctl_foot.*, ctl_hand.*) and aim the knee or elbow at a pole. Feet
    start in IK, hands in FK. Switch with ik(); keep the pose continuous across a switch with
    match_fk() (IK -> FK) or match_ik() (FK -> IK).
"""
import math

import bpy
from mathutils import Matrix, Quaternion, Vector

import huss_rig

JOINT_BONE = {
    "hips": "LowerTorso", "chest": "UpperTorso", "head": "Head",
    "shoulder.R": "RightUpperArm", "elbow.R": "RightLowerArm", "wrist.R": "RightHand",
    "shoulder.L": "LeftUpperArm", "elbow.L": "LeftLowerArm", "wrist.L": "LeftHand",
    "hip.R": "RightUpperLeg", "knee.R": "RightLowerLeg", "ankle.R": "RightFoot",
    "hip.L": "LeftUpperLeg", "knee.L": "LeftLowerLeg", "ankle.L": "LeftFoot",
}
LIMBS = {
    "leg.R": ("RightUpperLeg", "RightLowerLeg", "RightFoot", "ctl_foot.R"),
    "leg.L": ("LeftUpperLeg", "LeftLowerLeg", "LeftFoot", "ctl_foot.L"),
    "arm.R": ("RightUpperArm", "RightLowerArm", "RightHand", "ctl_hand.R"),
    "arm.L": ("LeftUpperArm", "LeftLowerArm", "LeftHand", "ctl_hand.L"),
}


def angles(x=0.0, y=0.0, z=0.0):
    """CFrame.Angles in degrees, as a 3x3 matrix in Roblox axes."""
    return Matrix.Rotation(math.radians(x), 3, "X") @ Matrix.Rotation(math.radians(y), 3, "Y") @ Matrix.Rotation(math.radians(z), 3, "Z")


class Take:
    def __init__(self, rig, ball, fps=30):
        self.rig, self.ball, self.fps = rig, ball, fps
        self.pb = rig.pose.bones
        self.scene = bpy.context.scene
        self.ankle_height = huss_rig.to_rbx(rig.data.bones["ik_foot.R"].head_local).y
        self._style = ("BEZIER", "AUTO")
        self.shots = {}

    # ---- time ------------------------------------------------------------------------------
    def at(self, seconds):
        return int(round(seconds * self.fps))

    def set_frame(self, frame):
        self.scene.frame_set(int(frame))
        bpy.context.view_layer.update()

    def style(self, interpolation="BEZIER", easing="AUTO"):
        """How the segment AFTER each key made from now on is interpolated.
        BEZIER/AUTO eases in and out; LINEAR; CONSTANT (hold); EXPO, BACK, etc. with EASE_IN/OUT."""
        self._style = (interpolation, easing)
        return self

    # ---- conversions -----------------------------------------------------------------------
    def _to_local(self, bone_name):
        """Matrix that turns a Roblox-axes vector into this bone's local axes."""
        return (huss_rig.RBX_FROM_BL @ self.rig.data.bones[bone_name].matrix_local.to_3x3()).inverted()

    def _basis(self, bone_name, rotation):
        to_local = self._to_local(bone_name)
        return (to_local @ rotation @ to_local.inverted()).to_quaternion()

    def _key(self, owner, path, frame, index=-1):
        owner.keyframe_insert(path, frame=frame, index=index)
        self._restyle(owner, path, frame)

    def _fcurves(self):
        data = self.rig.animation_data
        if data is None or data.action is None:
            return []
        found = []
        for layer in data.action.layers:
            for strip in layer.strips:
                bag = strip.channelbag(data.action_slot)
                if bag is not None:
                    found.extend(bag.fcurves)
        return found

    def _restyle(self, owner, path, frame):
        interpolation, easing = self._style
        full = owner.path_from_id(path)
        for curve in self._fcurves():
            if curve.data_path != full:
                continue
            for point in curve.keyframe_points:
                if abs(point.co.x - frame) < 0.01:
                    point.interpolation = interpolation
                    point.easing = easing
                    if interpolation == "BEZIER":
                        point.handle_left_type = point.handle_right_type = "AUTO_CLAMPED"
            curve.update()

    # ---- FK --------------------------------------------------------------------------------
    def fk(self, frame, joint, x=0.0, y=0.0, z=0.0, matrix=None):
        """Keys a joint's rotation. matrix overrides x/y/z with any 3x3 in Roblox axes."""
        name = JOINT_BONE.get(joint, joint)
        bone = self.pb[name]
        bone.rotation_quaternion = self._basis(name, matrix if matrix is not None else angles(x, y, z))
        self._key(bone, "rotation_quaternion", frame)

    def pose(self, frame, **joints):
        """fk() for several joints: take.pose(10, chest=(-20, 0, 0), head=(10, 15, 0))."""
        for joint, value in joints.items():
            self.fk(frame, joint.replace("_", "."), *value)

    def hips(self, frame, x=0.0, y=0.0, z=0.0):
        """Pelvis offset from its rest position, root space."""
        bone = self.pb["LowerTorso"]
        bone.location = self._to_local("LowerTorso") @ Vector((x, y, z))
        self._key(bone, "location", frame)

    # ---- IK controls -----------------------------------------------------------------------
    def _control(self, frame, name, position, rotation):
        bone = self.pb[name]
        rest = bone.bone.matrix_local
        bone.location = rest.to_3x3().inverted() @ (huss_rig.to_bl(position) - rest.translation)
        self._key(bone, "location", frame)
        if rotation is not None:
            bone.rotation_quaternion = self._basis(name, rotation)
            self._key(bone, "rotation_quaternion", frame)

    def foot(self, frame, side, x, y, z, pitch=0.0, yaw=0.0, roll=0.0):
        """Sole of the foot at (x, y, z) in root space. pitch + = toes up; yaw + = toes turn to the
        character's left; roll + = tips onto the edge on the character's left."""
        self._control(frame, "ctl_foot." + side, (x, y, z), angles(pitch, yaw, roll))

    def hand(self, frame, side, x, y, z, rx=0.0, ry=0.0, rz=0.0, matrix=None):
        """Wrist at (x, y, z) in root space, hand turned by CFrame.Angles(rx, ry, rz) from rest."""
        self._control(frame, "ctl_hand." + side, (x, y, z), matrix if matrix is not None else angles(rx, ry, rz))

    def pole(self, frame, name, x, y, z):
        """Where a knee or elbow aims: name is pole_knee.R, pole_elbow.L, ..."""
        self._control(frame, name, (x, y, z), None)

    def ik(self, frame, limb, value, hold=True):
        """Turns a limb's IK on (1) or off (0) from this frame. hold=True makes it a hard switch."""
        upper, lower, end, _control = LIMBS[limb]
        saved = self._style
        if hold:
            self._style = ("CONSTANT", "AUTO")
        for owner in (self.pb[lower].constraints["IK"], self.pb[end].constraints["Follow"]):
            owner.influence = value
            self._key(owner, "influence", frame)
        self._style = saved
        if value > 0:                                  # the solver needs a bend to start from
            bone = self.pb[lower]
            bone.rotation_quaternion = huss_rig.ik_hint(lower)
            self._key(bone, "rotation_quaternion", frame)

    def match_fk(self, frame, limb):
        """Keys FK rotations that reproduce the limb's current (IK) pose at `frame`."""
        upper, lower, end, _control = LIMBS[limb]
        self.set_frame(frame)
        solved = {name: self.pb[name].matrix.copy() for name in (upper, lower, end)}
        parent = self.pb[upper].parent.matrix.copy()
        parent_rest = self.pb[upper].parent.bone.matrix_local
        for name in (upper, lower, end):
            rest = self.rig.data.bones[name].matrix_local
            basis = (parent @ parent_rest.inverted() @ rest).inverted() @ solved[name]
            bone = self.pb[name]
            bone.rotation_quaternion = basis.to_quaternion()
            self._key(bone, "rotation_quaternion", frame)
            parent, parent_rest = solved[name], rest

    def match_ik(self, frame, limb):
        """Keys the limb's control where the limb currently (FK) is at `frame`."""
        upper, lower, end, control = LIMBS[limb]
        self.set_frame(frame)
        end_bone = self.pb[end]
        rest = self.rig.data.bones[end].matrix_local
        delta = (end_bone.matrix @ rest.inverted()).to_3x3()             # the end part's rotation, Blender axes
        rotation = huss_rig.RBX_FROM_BL @ delta @ huss_rig.BL_FROM_RBX
        joint = huss_rig.to_rbx(end_bone.head)                             # wrist or ankle
        if limb.startswith("leg"):
            position = joint - rotation @ Vector((0, self.ankle_height, 0))
        else:
            position = joint
        self._control(frame, control, position, rotation)

    # ---- ball ------------------------------------------------------------------------------
    def ball_at(self, frame, x, y, z):
        """Free ball: centre at (x, y, z) in root space."""
        self.ball.location = huss_rig.to_bl((x, y, z))
        self.ball.keyframe_insert("location", frame=frame)
        self._restyle_object(self.ball, "location", frame)

    def ball_spin(self, frame, x=0.0, y=0.0, z=0.0):
        """Ball orientation, degrees, accumulating (use values beyond 360 to keep it turning)."""
        self.ball.rotation_mode = "XYZ"
        self.ball.rotation_euler = (math.radians(-x), math.radians(z), math.radians(y))
        self.ball.keyframe_insert("rotation_euler", frame=frame)
        self._restyle_object(self.ball, "rotation_euler", frame)

    def ball_hold(self, frame, side, value, hold=True):
        """1 = the ball rides in that hand's grip, 0 = it follows its own path."""
        constraint = self.ball.constraints["Hold" + side]
        constraint.influence = value
        constraint.keyframe_insert("influence", frame=frame)
        self._restyle_object(self.ball, 'constraints["Hold%s"].influence' % side, frame, "CONSTANT" if hold else None)

    def grip(self, frame, side, x=0.0, y=0.0, z=0.0):
        """Moves the grip point inside the hand, offset from the carry position, hand space."""
        name = "grip." + side
        bone = self.pb[name]
        bone.location = self._to_local(name) @ Vector((x, y, z))
        self._key(bone, "location", frame)

    def ball_size(self, frame, scale):
        """The ball's size, uniform: 1 = the normal ball. A held ball keeps its centre where the grip
        is, so a growing ball in a hand needs its grip keyed away from the palm too (grip())."""
        self.ball.scale = (scale, scale, scale)
        self.ball.keyframe_insert("scale", frame=frame)
        self._restyle_object(self.ball, "scale", frame)

    def ball_under(self, frame, value, hold=True):
        """1 = in the game the ball's top is under his soles (it follows his feet, so a rider stands
        on it on any avatar), 0 = it is where the clip has it. Key his feet on top of the ball here."""
        self.ball["huss_under"] = float(value)
        self.ball.keyframe_insert('["huss_under"]', frame=frame)
        self._restyle_object(self.ball, '["huss_under"]', frame, "CONSTANT" if hold else None)

    def _restyle_object(self, obj, path, frame, force=None):
        data = obj.animation_data
        if data is None or data.action is None:
            return
        interpolation, easing = self._style
        if force:
            interpolation = force
        for layer in data.action.layers:
            for strip in layer.strips:
                bag = strip.channelbag(data.action_slot)
                for curve in (bag.fcurves if bag else []):
                    if curve.data_path != path:
                        continue
                    for point in curve.keyframe_points:
                        if abs(point.co.x - frame) < 0.01:
                            point.interpolation = interpolation
                            point.easing = easing
                            if interpolation == "BEZIER":
                                point.handle_left_type = point.handle_right_type = "AUTO_CLAMPED"
                    curve.update()

    # ---- camera ----------------------------------------------------------------------------
    def shot(self, name, frame, track=True):
        """Starts a new shot on `frame`: a camera of its own, cut to on that frame. Key it with cam().
        track=True: the camera looks at its aim empty through a Track-To constraint (world up).
        track=False: no constraint; cam() keys the camera's rotation itself, from the eye, the aim and
        an up direction and roll, so it stays stable looking straight up or down. The aim empty is
        keyed either way, so the aim of every frame can be read back (aim_of)."""
        collection = huss_rig.collection("HUSS_Stage")
        camera = bpy.data.objects.new("Shot_" + name, bpy.data.cameras.new("Shot_" + name))
        camera.data.sensor_fit = "VERTICAL"            # so the lens means a vertical field of view, as in Roblox
        camera.data.sensor_height = 24.0
        camera.data.clip_start, camera.data.clip_end = 0.1, 2000.0
        aim = bpy.data.objects.new("Aim_" + name, None)
        aim.empty_display_size = 0.5
        for obj in (camera, aim):
            collection.objects.link(obj)
        if track:
            constraint = camera.constraints.new("TRACK_TO")
            constraint.target = aim
            constraint.track_axis = "TRACK_NEGATIVE_Z"
            constraint.up_axis = "UP_Y"
        camera.rotation_mode = "QUATERNION"
        marker = self.scene.timeline_markers.new("shot_" + name, frame=int(frame))
        marker.camera = camera
        self.shots[name] = (camera, aim)
        if self.scene.camera is None or len(self.shots) == 1:
            self.scene.camera = camera
        return camera

    def cam(self, name, frame, eye, aim, fov=None, up=None, roll=0.0):
        """Camera at `eye` looking at `aim` (root space), with a vertical field of view in degrees.
        For a shot made with track=False the rotation is keyed here: the frame's top leans toward `up`
        (root space, default straight up) and is then turned `roll` degrees about the line of sight
        (the camera turned that way about its line of sight). Keys are made the short way round, so a
        camera keyed on every frame never flips."""
        camera, target = self.shots[name]
        camera.location = huss_rig.to_bl(eye)
        camera.keyframe_insert("location", frame=frame)
        target.location = huss_rig.to_bl(aim)
        target.keyframe_insert("location", frame=frame)
        if not any(c.type == "TRACK_TO" for c in camera.constraints):
            q = look_rotation(eye, aim, up, roll)
            previous = camera.get("_last_q")
            if previous is not None and Quaternion(previous).dot(q) < 0:
                q = -q
            camera.rotation_quaternion = q
            camera["_last_q"] = list(q)
            camera.keyframe_insert("rotation_quaternion", frame=frame)
        if fov is not None:
            camera.data.lens = camera.data.sensor_height / (2 * math.tan(math.radians(fov) / 2))
            camera.data.keyframe_insert("lens", frame=frame)

    def aim_of(self, name, frame):
        """The aim point keyed for a shot on a frame, root space."""
        self.set_frame(frame)
        return huss_rig.to_rbx(self.shots[name][1].matrix_world.translation)

    # ---- events ----------------------------------------------------------------------------
    def event(self, name, frame):
        markers = self.scene.timeline_markers
        old = markers.get(name)
        if old is not None:
            markers.remove(old)
        return markers.new(name, frame=int(frame))

    # ---- reading the result ----------------------------------------------------------------
    def where(self, bone_name, frame=None, tail=False):
        """Root-space position of a bone's head (or tail) at a frame."""
        if frame is not None:
            self.set_frame(frame)
        bone = self.pb[JOINT_BONE.get(bone_name, bone_name)]
        return huss_rig.to_rbx(bone.tail if tail else bone.head)

    def ball_where(self, frame=None):
        if frame is not None:
            self.set_frame(frame)
        return huss_rig.to_rbx(self.ball.matrix_world.translation)

    def fix_quaternions(self):
        """Makes each bone's quaternion keys take the short way between neighbours."""
        groups = {}
        for curve in self._fcurves():
            if curve.data_path.endswith("rotation_quaternion"):
                groups.setdefault(curve.data_path, {})[curve.array_index] = curve
        flipped = 0
        for curves in groups.values():
            if len(curves) != 4:
                continue
            frames = sorted({round(p.co.x, 3) for p in curves[0].keyframe_points})
            previous = None
            for frame in frames:
                points = [next((p for p in curves[i].keyframe_points if abs(p.co.x - frame) < 0.01), None) for i in range(4)]
                if any(p is None for p in points):
                    continue
                q = Quaternion([p.co.y for p in points])
                if previous is not None and previous.dot(q) < 0:
                    for p in points:
                        p.co.y = -p.co.y
                        p.handle_left.y = -p.handle_left.y
                        p.handle_right.y = -p.handle_right.y
                    q = -q
                    flipped += 1
                previous = q
            for curve in curves.values():
                curve.update()
        return flipped


def look_basis(eye, aim, up=None, roll=0.0):
    """(forward, right, up) of a camera at `eye` looking at `aim`, root space, the frame's top
    leaning toward `up` (default straight up) and turned `roll` degrees about the line of sight."""
    forward = (Vector(aim) - Vector(eye)).normalized()
    hint = Vector(up if up is not None else (0, 1, 0))
    right = forward.cross(hint)
    if right.length < 1e-6:                            # up along the line of sight: any side will do
        right = forward.cross(Vector((0, 0, -1)))
    right.normalize()
    top = right.cross(forward).normalized()
    if roll:                                           # the camera turned about its line of sight
        top = (Matrix.Rotation(math.radians(roll), 3, forward) @ top).normalized()
        right = forward.cross(top).normalized()
    return forward, right, top


def look_rotation(eye, aim, up=None, roll=0.0):
    """The camera object's quaternion (Blender) for look_basis: a camera looks down its own -Z with
    +Y up, in Blender's axes."""
    forward, right, top = look_basis(eye, aim, up, roll)
    columns = [huss_rig.to_bl(right), huss_rig.to_bl(top), huss_rig.to_bl(-forward)]
    return Matrix([[columns[c][r] for c in range(3)] for r in range(3)]).to_quaternion()


def reset(rig, ball=None):
    """Removes all animation and returns the rig to its default state (legs IK, arms FK)."""
    for obj in (rig, ball):
        if obj is None or obj.animation_data is None:
            continue
        action = obj.animation_data.action
        obj.animation_data_clear()
        if action is not None and action.users == 0:
            bpy.data.actions.remove(action)
    for bone in rig.pose.bones:
        bone.location = (0, 0, 0)
        bone.rotation_quaternion = (1, 0, 0, 0)
        bone.scale = (1, 1, 1)
    for limb, (upper, lower, end, control) in LIMBS.items():
        on = 1.0 if limb.startswith("leg") else 0.0
        rig.pose.bones[lower].constraints["IK"].influence = on
        rig.pose.bones[end].constraints["Follow"].influence = on
        rig.pose.bones[lower].rotation_quaternion = huss_rig.ik_hint(lower)
    if ball is not None:
        for constraint in ball.constraints:
            constraint.influence = 0.0
        ball.scale = (1, 1, 1)                         # ball_size and ball_under of the previous build
        if "huss_under" in ball:
            ball["huss_under"] = 0.0
    for marker in list(bpy.context.scene.timeline_markers):
        bpy.context.scene.timeline_markers.remove(marker)
    for obj in list(bpy.data.objects):                 # the shots of the previous build
        if obj.name.startswith(("Shot_", "Aim_")):
            data = obj.data
            if obj.animation_data is not None and obj.animation_data.action is not None:
                bpy.data.actions.remove(obj.animation_data.action)
            bpy.data.objects.remove(obj, do_unlink=True)
            if data is not None:
                if data.animation_data is not None and data.animation_data.action is not None:
                    bpy.data.actions.remove(data.animation_data.action)
                bpy.data.cameras.remove(data)
    huss_rig.refresh(rig)


# ==== FACING (block added 2026-11-30 for move 5, assets/blender/animations/tornado_handles.py) =====
# A performer who turns on the stage. The clip has no root motion: the root stays on the mark, so a
# turn is carried by the hips joint (its rotation is in root space and the exporter already records
# it) and every root-space control (feet, hands, poles, a free ball) is turned with it. Positions are
# given in HIS OWN space, as he faces on that frame, and become root space by a yaw about a pivot on
# the floor, plus an optional shift on the floor:
#
#     root = shift + pivot + R(yaw) (own - pivot)          R = a turn about the vertical, Roblox axes
#
# yaw + = turned to his LEFT (counter-clockwise seen from above), as the hips joint's +y. At yaw 0
# with no shift his own space IS root space, so a move that never turns is unchanged by using this.
#
#     face = huss_anim.Facing(take)
#     face.at(60, yaw=497, pivot=(-0.95, -0.3))             # set the frame's facing first
#     face.hips(60, -0.85, 0.12, -0.12)                    # pelvis offset from rest, his space
#     face.hips_rot(60, 0, 0, 4)                           # the hips joint, his space; the yaw is added
#     face.foot(60, "L", -0.95, 0.3, -0.2, pitch=-40)
#     face.hand(60, "R", x, y, z, matrix=turn)             # turn: a 3x3 in his space
#     face.pole(60, "pole_elbow.R", x, y, z)
#     face.ball_at(60, x, y, z)
class Facing:
    def __init__(self, take):
        self.take = take
        self.frames = {}
        self.pelvis_rest = huss_rig.to_rbx(take.rig.data.bones["LowerTorso"].head_local)

    def at(self, frame, yaw=0.0, pivot=(0.0, 0.0), shift=(0.0, 0.0)):
        """The facing of a frame: yaw in degrees, pivot and shift as (x, z) on the floor, root space."""
        self.frames[int(frame)] = (float(yaw), Vector((pivot[0], 0.0, pivot[1])), Vector((shift[0], 0.0, shift[1])))
        return self

    def yaw(self, frame):
        return self.frames[int(frame)][0]

    def turn(self, frame):
        """R(yaw) of the frame, a 3x3 in Roblox axes."""
        return Matrix.Rotation(math.radians(self.frames[int(frame)][0]), 3, "Y")

    def point(self, frame, p):
        """His-space point -> root space."""
        _yaw, pivot, shift = self.frames[int(frame)]
        return shift + pivot + self.turn(frame) @ (Vector(p) - pivot)

    def own(self, frame, p):
        """Root-space point -> his space."""
        _yaw, pivot, shift = self.frames[int(frame)]
        return pivot + self.turn(frame).transposed() @ (Vector(p) - shift - pivot)

    def hips(self, frame, x=0.0, y=0.0, z=0.0):
        """Pelvis offset from its rest position, his space (as Take.hips)."""
        at = self.point(frame, self.pelvis_rest + Vector((x, y, z)))
        offset = at - self.pelvis_rest
        self.take.hips(frame, offset.x, offset.y, offset.z)

    def hips_rot(self, frame, x=0.0, y=0.0, z=0.0, matrix=None):
        """The hips joint (pelvis rotation) in his space; the frame's yaw is put on top of it."""
        own = matrix if matrix is not None else angles(x, y, z)
        self.take.fk(frame, "hips", matrix=self.turn(frame) @ own)

    def foot(self, frame, side, x, y, z, pitch=0.0, yaw=0.0, roll=0.0):
        """Sole at (x, y, z) in his space; pitch, yaw, roll as Take.foot, relative to his facing."""
        self.take._control(frame, "ctl_foot." + side, self.point(frame, (x, y, z)), self.turn(frame) @ angles(pitch, yaw, roll))

    def hand(self, frame, side, x, y, z, rx=0.0, ry=0.0, rz=0.0, matrix=None):
        """Wrist at (x, y, z) in his space, the hand turned by `matrix` (his space) or CFrame.Angles."""
        own = matrix if matrix is not None else angles(rx, ry, rz)
        self.take._control(frame, "ctl_hand." + side, self.point(frame, (x, y, z)), self.turn(frame) @ own)

    def pole(self, frame, name, x, y, z):
        """A knee or elbow pole in his space."""
        self.take._control(frame, name, self.point(frame, (x, y, z)), None)

    def ball_at(self, frame, x, y, z):
        """A free ball's centre in his space."""
        self.take.ball_at(frame, *self.point(frame, (x, y, z)))
# ==== end of FACING =================================================================================
