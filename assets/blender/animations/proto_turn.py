"""PROTO TURN: a prototype, not a move. It proves that a clip can turn the whole body about the
vertical inside the clip (the Root joint, `hips`, turns; the HumanoidRootPart does not), at up to
90 degrees a frame. It plays in the animation lab only (lab/client/Lab.luau: `proto ProtoTurn`);
its clip is written to the lab's own folder (CLIP_DIR), never to the game's Clips.

    blender --background --python tools/blender/make.py -- proto_turn --no-blend --no-fbx

5 seconds at 30 fps (frames 0..150), no camera.

    0  -  6    STANCE        the game's HUSS stance, ball in the right hand
    6  -  18   QUARTER       a quarter turn to his left on the balls of both feet (heels up)
    18 -  28   HOLD          facing his left, 10 frames
    28 -  40   HALF          on to a half turn: he faces the back of the stage
    40 -  70   HOLD          30 frames, a step in place (right foot), three HUSS events
    70 -  76   GATHER        onto the ball of the left foot, right knee up, the ball hugged to the chest
    76 -  87   SPIN          one turn in 5 frames, one in 4, the last half turn in 2 (90 a frame);
                             keyed on every frame from a formula, about the ball of the left foot
    87 -  90   STOP          both feet planted wide, facing the crowd (three whole turns in all)
    90 -  110  HOLD          20 frames
    110 - 150  HOME          a hop back onto the mark, into the stance

How the turn is written (the maths an author needs; huss_anim may grow a helper for it)
    Every pose is authored facing the crowd ("body space") and then turned about one vertical axis:
        root = pivot_world + Ry(heading) @ (body - pivot_body)
    applied to the pelvis position (hips offset), the foot and hand controls and the IK poles, while
    the hips joint gets Ry(heading) @ its own lean and each foot control Ry(heading) @ its own angles.
    FK joints below the hips (chest, head, FK arms) are relative to the body and need nothing.
    The poles matter: they are in root space, so an unturned pole behind a turned body bends the
    knees backwards.
"""
import importlib
import math

import bpy
from mathutils import Matrix, Vector

import huss_anim
import huss_rig

NAME = "ProtoTurn"
FPS = 30
LAST = 150
CLIP_DIR = "lab/client/Clips"          # the lab only: make.py writes the clip here

FOOT_X = 0.4979
PELVIS_REST = Vector((0.0, 2.1924, 0.0))  # the LowerTorso pivot at rest (r15_default.json)
TOE = 0.5                              # from the foot control (under the ankle) to the ball of the foot
STANCE = {
    "hips_y": -0.157, "chest": (-17, 0, 0), "head": (14, 0, 0),
    "shoulder.R": (20, 0, 7), "elbow.R": 49, "shoulder.L": (49, 0, -9), "elbow.L": 83,
}
POLE_R, POLE_L = (1.1, 1.272, -3.0), (-1.1, 1.272, -3.0)

# Timeline
Q0, Q1, H0, H1 = 6, 18, 28, 40
STEP0, STEP1 = 48, 60
GATHER0, SPIN0 = 70, 76
# The spin: degrees turned on each frame from SPIN0 (one turn in 5 frames, one in 4, half in 2).
SPIN_STEPS = [50, 66, 74, 82, 88, 90, 90, 90, 90, 90, 90]
SPIN1 = SPIN0 + len(SPIN_STEPS)        # 87: three whole turns from the start
STOP1, HOLD1 = 90, 110
HOP_DIP, HOP_OFF, HOP_LAND, HOME = 116, 118, 126, 140
EVENTS = {"huss1": 50, "huss2": 58, "huss3": 66, "spin": SPIN0, "stop": SPIN1}


# ---- shared prototype helpers (proto_ball imports them) -----------------------------------------
def smooth(a, b, x):
    t = min(1.0, max(0.0, (x - a) / (b - a)))
    return t * t * (3 - 2 * t)


def lerp(a, b, t):
    if isinstance(a, (int, float)):
        return a + (b - a) * t
    return type(a)(x + (y - x) * t for x, y in zip(a, b)) if not isinstance(a, Vector) else a.lerp(b, t)


def yaw(degrees):
    return huss_anim.angles(0, degrees, 0)


class Turned:
    """A body authored facing the crowd, turned `heading` degrees to his left about the vertical
    through pivot_world (pivot_body is the same point in body space). Default: about the origin."""

    def __init__(self, take, heading, pivot_body=(0, 0, 0), pivot_world=None):
        self.take, self.heading = take, heading
        self.R = yaw(heading)
        self.pb = Vector(pivot_body)
        self.pw = Vector(pivot_world) if pivot_world is not None else self.R @ self.pb

    def point(self, v):
        return self.pw + self.R @ (Vector(v) - self.pb)

    def hips(self, frame, offset=(0, 0, 0), lean=(0, 0, 0)):
        pelvis = self.point(PELVIS_REST + Vector(offset))
        o = pelvis - PELVIS_REST
        self.take.hips(frame, o.x, o.y, o.z)
        self.take.fk(frame, "hips", matrix=self.R @ huss_anim.angles(*lean))

    def foot(self, frame, side, pos, pitch=0.0, yaw_=0.0, roll=0.0):
        self.take._control(frame, "ctl_foot." + side, self.point(pos), self.R @ huss_anim.angles(pitch, yaw_, roll))

    def hand(self, frame, side, pos, matrix):
        self.take._control(frame, "ctl_hand." + side, self.point(pos), self.R @ matrix)

    def pole(self, frame, name, pos):
        self.take.pole(frame, name, *self.point(pos))


def tiptoe(x, z, pitch):
    """The foot control of a foot on the ball of its foot: the ball stays at (x, 0, z - TOE) whatever
    the pitch (negative = heel up). Body space."""
    p = math.radians(pitch)
    return (x, -TOE * math.sin(p), z - TOE + TOE * math.cos(p))


def stance_upper(take, frame):
    take.fk(frame, "chest", *STANCE["chest"])
    take.fk(frame, "head", *STANCE["head"])
    take.fk(frame, "shoulder.R", *STANCE["shoulder.R"])
    take.fk(frame, "elbow.R", STANCE["elbow.R"])
    take.fk(frame, "wrist.R", 0, 0, 0)
    take.fk(frame, "shoulder.L", *STANCE["shoulder.L"])
    take.fk(frame, "elbow.L", STANCE["elbow.L"])
    take.fk(frame, "wrist.L", 0, 0, 0)


def rest_centres(take):
    spec = huss_rig.load_spec(take.rig["huss_spec"])
    return spec["centre"]


def part_point(take, bone, rest_point, frame=None):
    """Root-space position of a point fixed to a body part, given where it is at rest (root space)."""
    if frame is not None:
        take.set_frame(frame)
    moved = take.pb[bone].matrix @ take.rig.data.bones[bone].matrix_local.inverted()
    return huss_rig.to_rbx(moved @ huss_rig.to_bl(rest_point))


def part_rotation(take, bone, frame=None):
    """The part's rotation from rest, root space (Roblox axes), 3x3."""
    if frame is not None:
        take.set_frame(frame)
    moved = (take.pb[bone].matrix @ take.rig.data.bones[bone].matrix_local.inverted()).to_3x3()
    return huss_rig.RBX_FROM_BL @ moved @ huss_rig.BL_FROM_RBX


def grip_to(take, frame, side, centre):
    """Keys the grip so the held ball's centre is at `centre` (root space) on this frame. The body
    must be keyed on this frame already."""
    hand = "RightHand" if side == "R" else "LeftHand"
    centres = rest_centres(take)
    take.set_frame(frame)
    rot = part_rotation(take, hand)
    here = part_point(take, hand, centres[hand])
    local = rot.inverted() @ (Vector(centre) - here)
    offset = local - Vector(huss_rig.GRIP_OFFSET)
    take.grip(frame, side, *offset)
    return offset


def sole(take, bone, frame=None):
    """Root-space centre of the bottom face of a foot part."""
    centres = rest_centres(take)
    size_y = huss_rig.load_spec(take.rig["huss_spec"])["parts"][bone]["size"][1]
    return part_point(take, bone, centres[bone] - Vector((0, size_y / 2, 0)), frame)


# ---- the choreography ------------------------------------------------------------------------------
def heading_at(f):
    if f <= Q0:
        return 0.0
    if f <= Q1:
        return 90 * smooth(Q0, Q1, f)
    if f <= H0:
        return 90.0
    if f <= H1:
        return 90 + 90 * smooth(H0, H1, f)
    if f <= SPIN0:
        return 180.0
    if f <= SPIN1:
        return 180.0 + sum(SPIN_STEPS[:int(f - SPIN0)])
    return 1080.0


def spin_pivot():
    """The ball of the left foot: body space, and where it is in the room from the gather on."""
    body = Vector((-FOOT_X, 0, -TOE))
    return body, yaw(180) @ body


def pose_at(take, f):
    """Keys every channel on frame f."""
    head = heading_at(f)
    if f < GATHER0:
        frame = Turned(take, head)
    else:
        pb, pw = spin_pivot()
        frame = Turned(take, head, pb, pw)
        if f >= HOP_OFF:                               # the hop home: the room offset goes to zero
            k = smooth(HOP_OFF, HOP_LAND, f)
            shift = (pw - pb) * (1 - k)               # heading is a whole number of turns here
            frame = Turned(take, 0.0, (0, 0, 0), shift)

    hips_y, lean = STANCE["hips_y"], (0, 0, 0)
    hips_x = hips_z = 0.0
    foot_r, foot_l = [FOOT_X, 0.0, 0.0], [-FOOT_X, 0.0, 0.0]
    pitch_r = pitch_l = 0.0
    upper = None                                       # None = the stance's arms

    # QUARTER and HALF: on the balls of both feet, heels up in the middle of each turn
    heel = 0.0
    for a, b in ((Q0, Q1), (H0, H1)):
        if a <= f <= b:
            heel = -22 * math.sin(math.pi * (f - a) / (b - a))
    if heel:
        pitch_r = pitch_l = heel
        foot_r = list(tiptoe(FOOT_X, 0.0, heel))
        foot_l = list(tiptoe(-FOOT_X, 0.0, heel))
        hips_y += TOE * math.sin(math.radians(-heel)) * 0.8

    # The step in place, facing the back: the right foot up and down
    if STEP0 <= f <= STEP1:
        lift = math.sin(math.pi * (f - STEP0) / (STEP1 - STEP0))
        foot_r[1] = 0.45 * lift
        pitch_r = 12 * lift
        hips_x = -0.12 * lift                          # the weight over the left foot
        hips_y -= 0.04 * lift

    # GATHER, SPIN, STOP, HOLD: onto the ball of the left foot, right knee up, ball hugged
    hug = smooth(GATHER0, SPIN0, f) * (1 - smooth(HOLD1, HOP_LAND, f))
    if f >= GATHER0:
        g = smooth(GATHER0, SPIN0, f)                  # into the spin pose
        s = smooth(SPIN1, STOP1, f)                    # out of it into the wide stop
        spin_l = tiptoe(-FOOT_X, 0.0, -35)
        knee_r = (0.30, 1.05, -0.55)
        wide_r, wide_l = (1.05, 0.0, 0.10), (-FOOT_X, 0.0, 0.0)
        foot_l = list(lerp(lerp(Vector((-FOOT_X, 0, 0)), Vector(spin_l), g), Vector(wide_l), s))
        pitch_l = -35 * g * (1 - s)
        foot_r = list(lerp(lerp(Vector((FOOT_X, 0, 0)), Vector(knee_r), g), Vector(wide_r), s))
        foot_r[1] += 0.25 * math.sin(math.pi * min(1.0, max(0.0, (f - SPIN1) / (STOP1 - SPIN1))))
        pitch_r = -40 * g * (1 - s)
        hips_x = lerp(lerp(0.0, -0.30, g), 0.22, s)
        hips_z = lerp(lerp(0.0, -0.05, g), 0.05, s)
        hips_y = STANCE["hips_y"] + lerp(lerp(0.0, 0.16, g), -0.55, s)
        lean = (0, 0, lerp(lerp(0.0, -4.0, g), 0.0, s))
    if f >= HOLD1:                                     # home: dip, hop, land on the mark, stance
        k = smooth(HOLD1, HOP_DIP, f)
        foot_r = list(lerp(Vector((1.05, 0, 0.10)), Vector((FOOT_X, 0, 0)), smooth(HOP_OFF, HOP_LAND, f)))
        foot_l = [-FOOT_X, 0.0, 0.0]
        pitch_r = pitch_l = 0.0
        air = 0.0
        if HOP_OFF < f < HOP_LAND:
            air = math.sin(math.pi * (f - HOP_OFF) / (HOP_LAND - HOP_OFF))
            foot_r[1] = foot_l[1] = 0.55 * air
        dip = -0.55 * (1 - k) + (-0.35) * k * (1 - smooth(HOP_OFF, HOP_OFF + 2, f))
        land = -0.30 * math.sin(math.pi * min(1.0, max(0.0, (f - HOP_LAND) / (HOME - HOP_LAND))))
        hips_x = 0.22 * (1 - smooth(HOLD1, HOP_LAND, f))
        hips_z = 0.05 * (1 - smooth(HOLD1, HOP_LAND, f))
        hips_y = STANCE["hips_y"] + (dip if f <= HOP_OFF + 2 else 0.0) + 0.6 * air + land
        lean = (0, 0, 0)

    frame.hips(f, (hips_x, hips_y, hips_z), lean)
    frame.foot(f, "R", foot_r, pitch=pitch_r)
    frame.foot(f, "L", foot_l, pitch=pitch_l)
    frame.pole(f, "pole_knee.R", POLE_R)
    frame.pole(f, "pole_knee.L", POLE_L)

    # Arms: the stance, or the hug (FK; they ride with the body)
    take.fk(f, "chest", *lerp(STANCE["chest"], (-6, 0, 0), hug))
    take.fk(f, "head", *lerp(STANCE["head"], (6, 0, 0), hug))
    take.fk(f, "shoulder.R", *lerp(STANCE["shoulder.R"], (62, 0, -18), hug))
    take.fk(f, "elbow.R", lerp(STANCE["elbow.R"], 112, hug))
    take.fk(f, "wrist.R", 0, 0, 0)
    take.fk(f, "shoulder.L", *lerp(STANCE["shoulder.L"], (62, 0, 18), hug))
    take.fk(f, "elbow.L", lerp(STANCE["elbow.L"], 112, hug))
    take.fk(f, "wrist.L", 0, 0, 0)


HUG_AT = (0.0, 3.30, -1.20)            # the hugged ball's centre, body space (against the chest)


def build(rebuild_rig=True):
    importlib.reload(huss_rig)
    importlib.reload(huss_anim)
    scene = bpy.context.scene
    if rebuild_rig or bpy.data.objects.get("R15") is None:
        made = huss_rig.build()
        rig, ball = made["rig"], made["ball"]
    else:
        rig, ball = bpy.data.objects["R15"], bpy.data.objects["Ball"]
    huss_anim.reset(rig, ball)
    scene.render.fps = FPS
    scene.frame_start, scene.frame_end = 0, LAST
    take = huss_anim.Take(rig, ball, FPS)
    take.ik(0, "leg.R", 1)
    take.ik(0, "leg.L", 1)
    take.ik(0, "arm.R", 0)
    take.ik(0, "arm.L", 0)
    take.ball_hold(0, "R", 1)
    for f in range(0, LAST + 1):
        pose_at(take, f)
    # The hugged ball: a grip that puts it against his chest, blended in and out with the hug.
    pb, pw = spin_pivot()
    for f in range(0, LAST + 1):
        hug = smooth(GATHER0, SPIN0, f) * (1 - smooth(HOLD1, HOP_LAND, f))
        if hug <= 0:
            take.grip(f, "R", 0, 0, 0)
            continue
        head = heading_at(f)
        turned = Turned(take, head, pb, pw) if f < HOP_OFF else None
        target = turned.point(HUG_AT) if turned else None
        if target is None:
            k = smooth(HOP_OFF, HOP_LAND, f)
            target = Vector(HUG_AT) + (pw - pb) * (1 - k)
        full = grip_to(take, f, "R", target)
        if hug < 1:
            take.grip(f, "R", *(full * hug))
    for name, frame in EVENTS.items():
        take.event(name, frame)
    scene.frame_set(0)
    return take


def check(take):
    out = []
    centres = rest_centres(take)
    toe_rest = centres["LeftFoot"] + Vector((0, -0.156, -TOE))       # the ball of the left foot at rest
    pts = [part_point(take, "LeftFoot", toe_rest, f) for f in range(SPIN0 - 2, SPIN1 + 1)]
    drift = max((p - pts[0]).length for p in pts)
    out.append("%s ball of the left foot, frames %d-%d: drift %.4f studs" % ("!" if drift > 0.02 else " ", SPIN0 - 2, SPIN1, drift))
    worst = (0, 0)
    for f in range(0, LAST + 1):
        for side, ik in (("R", "ik_foot.R"), ("L", "ik_foot.L")):
            take.set_frame(f)
            miss = (take.pb[ik].head - take.pb[("Right" if side == "R" else "Left") + "Foot"].head).length
            worst = max(worst, (miss, f))
    out.append("%s worst IK foot miss %.4f at frame %d" % ("!" if worst[0] > 0.02 else " ", worst[0], worst[1]))
    hug = [((take.ball_where(f) - part_point(take, "UpperTorso", centres["UpperTorso"], f)).length, f) for f in range(SPIN0, HOLD1)]
    out.append("  ball centre to chest centre during the spin and hold: %.3f-%.3f" % (min(hug)[0], max(hug)[0]))
    steps = [heading_at(f + 1) - heading_at(f) for f in range(0, LAST)]
    out.append("  largest turn in one frame: %.1f degrees; total %.0f" % (max(steps), heading_at(LAST)))
    knees = []
    for f in range(0, LAST + 1):
        for side in ("Right", "Left"):
            take.set_frame(f)
            hip = huss_rig.to_rbx(take.pb[side + "UpperLeg"].head)
            knee = huss_rig.to_rbx(take.pb[side + "LowerLeg"].head)
            ankle = huss_rig.to_rbx(take.pb[side + "Foot"].head)
            facing = yaw(heading_at(f)) @ Vector((0, 0, -1))
            mid = (hip + ankle) / 2
            if (knee - mid).dot(facing) < -0.05:
                knees.append(f)
    out.append("%s knees bending backwards on %d frames %s" % ("!" if knees else " ", len(knees), sorted(set(knees))[:12]))
    return out
