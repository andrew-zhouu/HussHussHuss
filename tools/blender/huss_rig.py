"""The R15 proxy rig for Blender, generated from a rig measured in Roblox Studio.

    import huss_rig
    rig = huss_rig.build("assets/blender/rigs/r15_default.json")

What it makes
    * an armature whose 15 body bones pivot exactly where Roblox's 15 joints are
    * a blocky body skinned rigidly to those bones (a stand-in: the real avatar is judged in Roblox)
    * IK controls for hands and feet, pole targets for elbows and knees, grip points for the ball
    * a basketball

Coordinates
    Roblox  : +X is the character's right, +Y up, the character faces -Z.         Units: studs.
    Blender : +Z up, the character faces -Y, its right is -X.              1 unit = 1 stud.
    "Root space" in this pipeline is Roblox-style axes with the origin on the ground under the
    character. It is what the game calls the show-off origin.

The trick that keeps the exporter honest
    Roblox applies an animation as  Part1 = Part0 * A0 * Transform * A1^-1  where A0 and A1 are the
    two rig attachments of a joint, both unrotated. So with every Transform at identity all parts
    are axis-aligned: that is this armature's rest pose. The exporter never trusts bone axes or
    rolls. It compares where each bone IS with where it RESTS, converts that difference to Roblox
    axes, and derives Transform from the parent's and the child's difference. See huss_export.py.

    The bone axes are still chosen to be convenient to animate:
      spine and head bones point up   -> their local axes ARE Roblox's axes
      limb bones point down the limb  -> local X is Roblox's X; local Y and Z are Roblox's, negated
"""
import json
import math
import os

import bmesh
import bpy
from mathutils import Matrix, Vector

REPO = os.path.dirname(os.path.dirname(os.path.dirname(os.path.abspath(__file__))))

# v_roblox = RBX_FROM_BL @ v_blender
RBX_FROM_BL = Matrix(((-1, 0, 0), (0, 0, 1), (0, 1, 0)))
BL_FROM_RBX = RBX_FROM_BL.transposed()

UP_BONES = ("LowerTorso", "UpperTorso", "Head")
# The bone each limb bone's tail must reach, so IK chains run joint to joint.
NEXT_IN_CHAIN = {
    "RightUpperArm": "RightLowerArm", "RightLowerArm": "RightHand",
    "LeftUpperArm": "LeftLowerArm", "LeftLowerArm": "LeftHand",
    "RightUpperLeg": "RightLowerLeg", "RightLowerLeg": "RightFoot",
    "LeftUpperLeg": "LeftLowerLeg", "LeftLowerLeg": "LeftFoot",
}
BALL_RADIUS = 0.75
# Where the game carries the ball, in the hand's own space (CharacterFX.updateBalls).
GRIP_OFFSET = (0.0, -0.55 - BALL_RADIUS * 0.35, -0.2)

COLORS = {
    "skin": (0.80, 0.52, 0.36, 1), "jersey": (0.04, 0.50, 0.58, 1), "shorts": (0.07, 0.08, 0.14, 1),
    "shoe": (0.92, 0.92, 0.95, 1), "right": (0.90, 0.10, 0.12, 1), "left": (0.10, 0.35, 0.95, 1),
    "dark": (0.02, 0.02, 0.03, 1), "ball": (0.85, 0.33, 0.07, 1), "white": (0.95, 0.95, 0.95, 1),
}
PART_COLOR = {
    "LowerTorso": "shorts", "UpperTorso": "jersey", "Head": "skin",
    "RightUpperArm": "skin", "RightLowerArm": "skin", "RightHand": "skin",
    "LeftUpperArm": "skin", "LeftLowerArm": "skin", "LeftHand": "skin",
    "RightUpperLeg": "shorts", "RightLowerLeg": "skin", "RightFoot": "shoe",
    "LeftUpperLeg": "shorts", "LeftLowerLeg": "skin", "LeftFoot": "shoe",
}


def to_bl(v):
    """Root-space point or vector (Roblox axes) -> Blender."""
    return Vector((-v[0], v[2], v[1]))


def to_rbx(v):
    """Blender point or vector -> root space (Roblox axes)."""
    return Vector((-v[0], v[2], v[1]))


def load_spec(path):
    """Reads a measured rig and works out where every part and joint rests, in root space."""
    if not os.path.isabs(path):
        path = os.path.join(REPO, path)
    with open(path, encoding="utf-8") as f:
        spec = json.load(f)
    ground_to_root = spec["hipHeight"] + spec["rootSize"][1] / 2
    centre = {"HumanoidRootPart": Vector((0, ground_to_root, 0))}
    pivot = {}
    for joint in spec["joints"]:                      # listed parent first
        p = centre[joint["parent"]] + Vector(joint["a0"])
        pivot[joint["child"]] = p
        centre[joint["child"]] = p - Vector(joint["a1"])
    spec["centre"], spec["pivot"], spec["groundToRoot"] = centre, pivot, ground_to_root
    spec["path"] = path
    return spec


def material(name):
    mat = bpy.data.materials.get("huss_" + name)
    if mat is None:
        mat = bpy.data.materials.new("huss_" + name)
        mat.use_nodes = True
    shader = next(n for n in mat.node_tree.nodes if n.type == "BSDF_PRINCIPLED")
    shader.inputs["Base Color"].default_value = COLORS[name]
    shader.inputs["Roughness"].default_value = 0.6
    mat.diffuse_color = COLORS[name]
    return mat


def remove(name):
    obj = bpy.data.objects.get(name)
    if obj is not None:
        data = obj.data
        bpy.data.objects.remove(obj, do_unlink=True)
        if data is not None and data.users == 0:
            if isinstance(data, bpy.types.Mesh):
                bpy.data.meshes.remove(data)
            elif isinstance(data, bpy.types.Armature):
                bpy.data.armatures.remove(data)


def collection(name="HUSS"):
    coll = bpy.data.collections.get(name)
    if coll is None:
        coll = bpy.data.collections.new(name)
        bpy.context.scene.collection.children.link(coll)
    return coll


def _down(eb, name, head, length, parent):
    bone = eb.new(name)
    bone.head = head
    bone.tail = head + Vector((0, 0, -length))
    bone.align_roll((0, -1, 0))
    bone.parent = parent
    bone.use_connect = False
    return bone


def _up(eb, name, head, length, parent):
    bone = eb.new(name)
    bone.head = head
    bone.tail = head + Vector((0, 0, length))
    bone.align_roll((0, 1, 0))
    bone.parent = parent
    bone.use_connect = False
    return bone


def build_armature(spec, name="R15"):
    remove(name)
    arm = bpy.data.armatures.new(name)
    obj = bpy.data.objects.new(name, arm)
    collection().objects.link(obj)
    bpy.context.view_layer.objects.active = obj
    obj.select_set(True)
    bpy.ops.object.mode_set(mode="EDIT")
    eb = arm.edit_bones
    pivot, centre, parts = spec["pivot"], spec["centre"], spec["parts"]

    root = _up(eb, "HumanoidRootPart", Vector((0, 0, 0)), 1.0, None)
    for joint in spec["joints"]:
        child = joint["child"]
        head = to_bl(pivot[child])
        parent = eb[joint["parent"]]
        size_y = parts[child]["size"][1]
        if child in UP_BONES:
            _up(eb, child, head, max(0.2, size_y * 0.8), parent)
        elif child in NEXT_IN_CHAIN:
            _down(eb, child, head, (pivot[child] - pivot[NEXT_IN_CHAIN[child]]).length, parent)
        else:                                          # hands and feet: down to the end of the part
            bottom = centre[child].y - size_y / 2
            _down(eb, child, head, max(0.1, pivot[child].y - bottom), parent)

    # Controls. They are bones too, so one action holds the whole performance.
    for side, sign in (("R", 1), ("L", -1)):
        long = "Right" if side == "R" else "Left"
        ankle, knee = pivot[long + "Foot"], pivot[long + "LowerLeg"]
        wrist, elbow = pivot[long + "Hand"], pivot[long + "LowerArm"]
        # Foot control pivots on the floor under the ankle; its child is what the leg reaches for.
        foot = _down(eb, "ctl_foot." + side, to_bl((ankle.x, 0, ankle.z)), 0.25, root)
        _down(eb, "ik_foot." + side, to_bl(ankle), 0.12, foot)
        _down(eb, "pole_knee." + side, to_bl((knee.x, knee.y, knee.z - 3.0)), 0.2, root)
        _down(eb, "ctl_hand." + side, to_bl(wrist), 0.2, root)
        _down(eb, "pole_elbow." + side, to_bl((elbow.x + sign * 0.6, elbow.y, elbow.z + 3.0)), 0.2, root)
        hand_centre = centre[long + "Hand"]
        _down(eb, "grip." + side, to_bl(hand_centre + Vector(GRIP_OFFSET)), 0.15, eb[long + "Hand"])
    bpy.ops.object.mode_set(mode="OBJECT")

    for bone in arm.bones:
        bone.use_deform = bone.name in parts and bone.name != "HumanoidRootPart"
    arm.display_type = "STICK"
    obj.show_in_front = True
    return obj


# R15 limbs rest perfectly straight, and Blender's IK solver cannot choose a bend direction for a
# straight chain: it swings the whole limb instead and misses the target. The solver starts from the
# bone's own (FK) rotation, so a small FK bend on the lower bone is enough of a hint. Keep these
# values on the lower bones whenever their IK is on. Measured on 2026-11-23: with 0 degrees the
# chains missed by 0.4 to 0.7 studs, with 5 degrees or more they hit within 0.0001.
IK_HINT_DEGREES = {"LowerLeg": -12.0, "LowerArm": 12.0}       # about local X: knees back, elbows forward
# Found by trying 0 / 90 / -90 / 180 with the bone rolls this file sets.
POLE_ANGLE_DEGREES = {"LowerLeg": 90.0, "LowerArm": -90.0}


def refresh(rig):
    """Re-evaluates the pose. Blender does not always notice changes made from Python."""
    scene = bpy.context.scene
    rig.update_tag(refresh={"OBJECT", "DATA"})
    scene.frame_set(scene.frame_current)
    bpy.context.view_layer.update()


def ik_hint(bone_name):
    """The FK rotation to leave on a lower-limb bone while its IK is on."""
    from mathutils import Quaternion
    kind = "LowerLeg" if bone_name.endswith("LowerLeg") else "LowerArm"
    return Quaternion((1, 0, 0), math.radians(IK_HINT_DEGREES[kind]))


def add_constraints(rig):
    """IK for arms and legs (influence 0 = plain FK), hinge limits on elbows and knees."""
    bpy.context.view_layer.objects.active = rig
    bpy.ops.object.mode_set(mode="POSE")
    pb = rig.pose.bones
    for bone in pb:
        bone.rotation_mode = "QUATERNION"
    for side in ("R", "L"):
        long = "Right" if side == "R" else "Left"
        for kind, target, pole, lo, hi, on in (
            ("LowerLeg", "ik_foot." + side, "pole_knee." + side, -165.0, 0.0, 1.0),
            ("LowerArm", "ctl_hand." + side, "pole_elbow." + side, 0.0, 165.0, 0.0),
        ):
            bone = pb[long + kind]
            bone.lock_ik_y = True
            bone.lock_ik_z = True
            bone.use_ik_limit_x = True
            bone.ik_min_x = math.radians(lo)
            bone.ik_max_x = math.radians(hi)
            ik = bone.constraints.new("IK")
            ik.name = "IK"
            ik.target = rig
            ik.subtarget = target
            ik.pole_target = rig
            ik.pole_subtarget = pole
            ik.pole_angle = math.radians(POLE_ANGLE_DEGREES[kind])
            ik.chain_count = 2
            ik.use_stretch = False
            ik.iterations = 200
            ik.influence = on                           # legs start in IK, arms in FK
            bone.rotation_quaternion = ik_hint(bone.name)
        for part, control, on in ((long + "Foot", "ctl_foot." + side, 1.0), (long + "Hand", "ctl_hand." + side, 0.0)):
            copy = pb[part].constraints.new("COPY_ROTATION")
            copy.name = "Follow"
            copy.target = rig
            copy.subtarget = control
            copy.target_space = "WORLD"
            copy.owner_space = "WORLD"
            copy.influence = on
    bpy.ops.object.mode_set(mode="OBJECT")


def place_control(rig, name, target):
    """Moves a root-space control so its head sits at `target` (root space, Roblox axes)."""
    bone = rig.pose.bones[name]
    rest = bone.bone.matrix_local
    bone.location = rest.to_3x3().inverted() @ (to_bl(target) - rest.translation)


def verify_ik(rig):
    """Checks that every limb reaches a test target and bends the natural way. Leaves the pose as
    it found it. Returns {limb: (miss in studs, bends correctly)}."""
    pb = rig.pose.bones
    report = {}
    for side, sign in (("R", 1), ("L", -1)):
        long = "Right" if side == "R" else "Left"
        for kind, control, goal, target in (
            ("LowerLeg", "ctl_foot." + side, "ik_foot." + side, (sign * 0.5, 0.9, -0.6)),
            ("LowerArm", "ctl_hand." + side, "ctl_hand." + side, (sign * 0.7, 3.7, -1.2)),
        ):
            bone = pb[long + kind]
            ik = bone.constraints["IK"]
            saved = (ik.influence, bone.rotation_quaternion.copy(), pb[control].location.copy())
            ik.influence = 1.0
            bone.rotation_quaternion = ik_hint(bone.name)
            place_control(rig, control, target)
            refresh(rig)
            miss = (bone.tail - pb[goal].matrix.translation).length
            joint = to_rbx(bone.head)
            upper = to_rbx(pb[long + kind.replace("Lower", "Upper")].head)
            if kind == "LowerLeg":                      # knee in front of the hip, in the leg's own plane
                natural = joint.z < upper.z - 0.3 and abs(joint.x - upper.x) < 0.1
            else:                                       # elbow outside and below the shoulder
                natural = sign * (joint.x - upper.x) > 0.05 and joint.y < upper.y
            report[long + kind] = (round(miss, 5), natural)
            ik.influence, bone.rotation_quaternion, pb[control].location = saved
    refresh(rig)
    return report


def build_body(spec, rig, name="R15_Body"):
    """One mesh of boxes, each bound rigidly to the bone of its part."""
    remove(name)
    mesh = bpy.data.meshes.new(name)
    obj = bpy.data.objects.new(name, mesh)
    collection().objects.link(obj)
    order = ["skin", "jersey", "shorts", "shoe", "right", "left", "dark", "white"]
    for key in order:
        mesh.materials.append(material(key))
    bm = bmesh.new()
    deform = bm.verts.layers.deform.verify()
    groups = {}

    def box(part, centre, dims, color):
        """centre and dims in root space (Roblox axes)."""
        if part not in groups:
            groups[part] = obj.vertex_groups.new(name=part)
        made = bmesh.ops.create_cube(bm, size=1.0)
        scale = Vector((dims[0], dims[2], dims[1]))
        offset = to_bl(centre)
        for vert in made["verts"]:
            vert.co = Vector((vert.co.x * scale.x, vert.co.y * scale.y, vert.co.z * scale.z)) + offset
            vert[deform][groups[part].index] = 1.0
        faces = {face for vert in made["verts"] for face in vert.link_faces}
        for face in faces:
            face.material_index = order.index(color)

    centre, parts = spec["centre"], spec["parts"]
    for part, color in PART_COLOR.items():
        size = Vector(parts[part]["size"]) * 0.985
        box(part, centre[part], size, color)
    head, hs = centre["Head"], parts["Head"]["size"]
    for dx in (-0.24, 0.24):                                # eyes, so the facing direction reads
        box("Head", head + Vector((dx, 0.12, -hs[2] / 2)), (0.16, 0.26, 0.06), "dark")
    box("Head", head + Vector((0, -0.28, -hs[2] / 2)), (0.42, 0.08, 0.06), "dark")       # mouth
    box("Head", head + Vector((0, hs[1] / 2 - 0.08, -0.1)), (hs[0] + 0.06, 0.2, hs[2] + 0.3), "jersey")  # headband / cap brim
    chest, cs = centre["UpperTorso"], parts["UpperTorso"]["size"]
    box("UpperTorso", chest + Vector((0, 0.1, -cs[2] / 2)), (0.7, 0.8, 0.05), "white")   # number patch
    box("UpperTorso", chest + Vector((0, 0.1, cs[2] / 2)), (1.2, 0.25, 0.05), "white")   # name bar, back
    for long, color in (("Right", "right"), ("Left", "left")):  # wristbands: red = right, blue = left
        arm, asz = centre[long + "LowerArm"], parts[long + "LowerArm"]["size"]
        box(long + "LowerArm", arm + Vector((0, -asz[1] / 2 + 0.14, 0)), (asz[0] + 0.08, 0.24, asz[2] + 0.08), color)
        foot, fs = centre[long + "Foot"], parts[long + "Foot"]["size"]
        box(long + "Foot", foot + Vector((0, 0, -fs[2] / 2 - 0.12)), (fs[0], fs[1], 0.3), color)  # toe caps
    bm.to_mesh(mesh)
    bm.free()
    obj.parent = rig
    modifier = obj.modifiers.new("Armature", "ARMATURE")
    modifier.object = rig
    bevel = obj.modifiers.new("Bevel", "BEVEL")
    bevel.width = 0.05
    bevel.segments = 2
    return obj


def build_ball(name="Ball"):
    remove(name)
    mesh = bpy.data.meshes.new(name)
    obj = bpy.data.objects.new(name, mesh)
    collection().objects.link(obj)
    mesh.materials.append(material("ball"))
    mesh.materials.append(material("dark"))
    bm = bmesh.new()
    bmesh.ops.create_uvsphere(bm, u_segments=32, v_segments=16, radius=BALL_RADIUS)
    # Seams as dark bands of faces, so spin is visible.
    for face in bm.faces:
        c = face.calc_center_median().normalized()
        face.material_index = 1 if (abs(c.x) < 0.07 or abs(c.z) < 0.07 or abs(abs(c.y) - 0.62) < 0.05) else 0
        face.smooth = True
    bm.to_mesh(mesh)
    bm.free()
    obj.rotation_mode = "XYZ"
    return obj


def attach_ball(ball, rig):
    """Gives the ball a hold on each hand's grip point. Influence 0 = free, 1 = in that hand."""
    for side in ("R", "L"):
        hold = ball.constraints.new("COPY_LOCATION")
        hold.name = "Hold" + side
        hold.target = rig
        hold.subtarget = "grip." + side
        hold.influence = 0.0


def camera_at(scene, frame):
    """The camera a frame is seen through: the one bound to the latest marker at or before it.
    Blender switches cameras this way during playback; scripts cannot rely on it having happened."""
    best = None
    for marker in scene.timeline_markers:
        if marker.camera is not None and marker.frame <= frame and (best is None or marker.frame > best.frame):
            best = marker
    return best.camera if best is not None else scene.camera


def check_axes(rig):
    """Proves the axis claims in this file's header. Returns the worst error found."""
    worst = 0.0
    for bone in rig.data.bones:
        if bone.name == "HumanoidRootPart" or bone.name.startswith(("ctl_", "ik_", "pole_", "grip.")):
            continue
        local = RBX_FROM_BL @ bone.matrix_local.to_3x3()
        want = Matrix.Identity(3) if bone.name in UP_BONES else Matrix(((1, 0, 0), (0, -1, 0), (0, 0, -1)))
        worst = max(worst, max(abs(local[i][j] - want[i][j]) for i in range(3) for j in range(3)))
    return worst


def build(spec_path="assets/blender/rigs/r15_default.json", name="R15"):
    spec = load_spec(spec_path)
    if bpy.context.object is not None and bpy.context.object.mode != "OBJECT":
        bpy.ops.object.mode_set(mode="OBJECT")
    rig = build_armature(spec, name)
    add_constraints(rig)
    body = build_body(spec, rig, name + "_Body")
    ball = build_ball()
    attach_ball(ball, rig)
    rig["huss_spec"] = os.path.relpath(spec["path"], REPO).replace(os.sep, "/")
    rig["huss_hip_height"] = spec["hipHeight"]
    rig["huss_ground_to_root"] = spec["groundToRoot"]
    return {"rig": rig, "body": body, "ball": ball, "spec": spec, "ik": verify_ik(rig), "axis_error": check_axes(rig)}
