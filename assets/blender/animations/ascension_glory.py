"""ASCENSION, "GLORY" (frames 0-44 are THE MIRROR BALL's stone lift; see the GLORY block at the end): the choreography, as keyframes on the R15 proxy rig (move 8).

    blender --background --python tools/blender/make.py -- ascension --no-blend --no-fbx

6.2 seconds at 30 fps (frames 0..185), the length Config gives move 8. Direction: DIRECTIONS.md
section 6 A and the lead's brief (production/BRIEF_ASCENSION.md). Angles follow huss_anim: degrees,
CFrame.Angles order, root space in studs (x his right, y up, z behind him; he faces -z).

How it is built
    Every channel is keyed on EVERY frame. Each limb, the pelvis and the ball have a list of keys;
    a key is a SPEC evaluated on the frame being keyed (a foot on the ball's surface, a hand on the
    ball, a hand placed from the shoulder in the chest's own space, ...), and the frame's value is a
    Hermite curve through the neighbouring keys' values. So a hand keyed "on the ball" stays on the
    ball while the ball moves and grows, and a hand keyed "out to the side" goes with the body.
    His space turns with him: point = AXIS + Ry(heading) @ p, the axis being the ball's vertical
    line once it carries him (Xf).

The ball
    0-6 from his carry to his chest; set on the stage and it swells (1.8 x, 14); in his lap; up his
    chest onto the right shoulder (2.4 x, 33); pressed overhead on both palms (3.0 x, 41); it rises
    with him hanging from the right hand (54-70, the hand-held ball); free while he climbs on; ridden
    (Take.ball_under) from 84 to the sit, apart from the jump; free on the floor as it shrinks; it hops
    into his right hand on 178. The game holds it in the right hand on held frames (grip keyed every
    frame), so on any avatar it stays in that hand; ridden, it follows his real soles.

The beats
    0-11 THE HUSH  12-20 THE WEIGHT  21-27 the lap  27-36 THE SHOULDER  37-44 THE LOCKOUT
    45-51 TOES LEAVE  52-70 THE HANG  71-83 THE MOUNT  84-90 THE WOBBLE  91-101 THE CALL
    102-104 THE JUMP  105-107 the stomp  108 THE DROP  then three bounces, landings 129 (squat,
    fists down), 147 (the surfer), 161 (he lands sitting)  166-171 the slide off as it shrinks
    172-178 THE NO-LOOK, the ball lands on his palm on 178  179-182 into the stance  183-185 held.
"""
import importlib
import math

import bpy
from mathutils import Matrix, Quaternion, Vector

import huss_anim
import huss_rig

NAME = "AscensionGlory"
FPS = 30
LAST = 185
VENUES = ("party", "overtime")

R0 = huss_rig.BALL_RADIUS                   # 0.75
PELVIS_REST = Vector((0.0, 2.1924, 0.0))
FOOT_X = 0.4979
STAND_Y = PELVIS_REST.y - 0.157             # the stance's pelvis height
HAND_END = 0.2896                           # wrist pivot to the hand's end face
TOE = 0.5
STANCE = {"hips_y": -0.157, "chest": (-17, 0, 0), "head": (14, 0, 0),
          "shoulder.R": (20, 0, 7), "elbow.R": 49, "shoulder.L": (49, 0, -9), "elbow.L": 83}

# ---- the timeline -------------------------------------------------------------------------------
SET_DOWN, GROW1 = 13, 15                    # the ball touches the stage; it has swelled to 1.8 x
LAP = 24
SHOULDER0, SHOULDER = 29, 33                # it rolls up his chest onto the shoulder, 2.4 x by 33
PRESS0, LOCK = 38, 41                       # pressed overhead, 3.0 x by 41
TOES = 50
HANG0, HANG1 = 54, 70
LETGO = 71                                  # the right hand lets the ball go (the climb)
BELLY, CROUCH, ONTOP = 79, 83, 84
CALL0, CALL1 = 91, 101
JUMP_OFF, APEX_J, TOUCH = 102, 103, 105
IMPACT = 108
LAND = (IMPACT, 129, 147, 161)              # the ball's bottom on the stage
APEX_H = (8.0, 5.9, 3.55)                   # the ball's bottom at each apex (one gravity: 0.145 a frame squared)
SLIDE0, SLIDE1 = 166, 171
POP0, CATCH = 173, 178
HOME0, HOME = 179, 182
DRIFT_Z = 1.9                               # the ball drifts this far back over the bounces

EVENTS = {"takeoff": 12, "stage1": SET_DOWN, "lap": LAP - 2, "shoulder": SHOULDER, "lockout": LOCK,
          "toes": TOES, "hang": HANG0, "mount": BELLY, "ontop": ONTOP, "call": CALL0, "jump": JUMP_OFF,
          "stomp": TOUCH, "impact": IMPACT, "huss1": LAND[1], "huss2": LAND[2], "huss3": LAND[3],
          "shrink": SLIDE0, "catch": CATCH}


# ---- small maths --------------------------------------------------------------------------------
def smooth(a, b, x):
    t = min(1.0, max(0.0, (x - a) / (b - a)))
    return t * t * (3 - 2 * t)


def ang(x=0.0, y=0.0, z=0.0):
    return huss_anim.angles(x, y, z)


def ry(deg):
    return Matrix.Rotation(math.radians(deg), 3, "Y")


def V(*a):
    return Vector(a)


def _hermite(p0, p1, m0, m1, h, t):
    t2, t3 = t * t, t * t * t
    return p0 * (2 * t3 - 3 * t2 + 1) + m0 * (h * (t3 - 2 * t2 + t)) + p1 * (-2 * t3 + 3 * t2) + m1 * (h * (t3 - t2))


def curve(keys, f, value):
    """keys: sorted [(frame, spec)]; value(spec) -> Vector (or (Vector, Quaternion)). A Hermite curve
    through the keys' values on this frame; a key next to an equal one (a hold) has no slope."""
    frames = [k for k, _ in keys]
    if f <= frames[0]:
        return value(keys[0][1])
    if f >= frames[-1]:
        return value(keys[-1][1])
    i = max(j for j in range(len(frames)) if frames[j] <= f)
    idx = [max(0, i - 1), i, i + 1, min(len(keys) - 1, i + 2)]
    vals = [value(keys[j][1]) for j in idx]
    rot = isinstance(vals[1], tuple)
    pos = [v[0] if rot else v for v in vals]
    ts = [frames[j] for j in idx]

    def slope(a, b, c, ta, tb, tc):
        if (b - a).length < 1e-6 or (c - b).length < 1e-6 or tc == ta:
            return b * 0
        return (c - a) / (tc - ta)

    m1 = slope(pos[0], pos[1], pos[2], ts[0], ts[1], ts[2]) if idx[0] != idx[1] else (pos[2] - pos[1]) * 0
    m2 = slope(pos[1], pos[2], pos[3], ts[1], ts[2], ts[3]) if idx[3] != idx[2] else (pos[2] - pos[1]) * 0
    h = ts[2] - ts[1]
    t = (f - ts[1]) / h
    p = _hermite(pos[1], pos[2], m1, m2, h, t)
    if not rot:
        return p
    return p, vals[1][1].slerp(vals[2][1], t * t * (3 - 2 * t))


def track(keys, f):
    """A plain track: {frame: number or tuple}."""
    ks = sorted(keys.items())
    out = curve([(k, Vector(v) if isinstance(v, tuple) else Vector((v, 0.0))) for k, v in ks], f, lambda s: s)
    return tuple(out) if isinstance(ks[0][1], tuple) else out[0]


# ---- heading, axis, size, ball path -------------------------------------------------------------
def heading(f):
    if f <= 52:
        return 0.0
    if f <= HANG1:
        return 177.0 * smooth(52, HANG1, f)
    if f <= 112:
        return 177.0
    if f <= 125:
        return 177.0 + 183.0 * smooth(112, 125, f)
    if f <= 158:
        return 360.0 - 90.0 * smooth(133, 145, f)       # the second bounce: a quarter turn to his right, into the surfer
    if f <= 177:
        return 270.0 + 90.0 * smooth(171, 177, f)       # back to the crowd with the no-look
    return 360.0


def axis(f):
    """The ball's vertical line, root space (his space turns about it)."""
    return Vector((-DRIFT_Z * smooth(110, 158, f), 0.0, 0.0))


class Xf:
    """His space on frame f: root = axis + Ry(heading) @ p."""

    def __init__(self, f):
        self.R = ry(heading(f))
        self.A = axis(f)

    def point(self, p):
        return self.A + self.R @ Vector(p)

    def own(self, q):
        return self.R.transposed() @ (Vector(q) - self.A)

    def turn(self, m):
        return self.R @ m


def size(f):
    s = 1.0 + 0.8 * smooth(SET_DOWN, GROW1, f)
    s += 0.6 * smooth(SHOULDER0 + 1, SHOULDER, f)
    s += 0.6 * smooth(PRESS0, LOCK, f)
    s -= 2.0 * smooth(SLIDE0, SLIDE1, f)
    for land in LAND:                                    # the ball gives on each landing, two frames
        if land <= f <= land + 3:
            s *= 1.0 - 0.045 * (1.0 if f <= land + 1 else (land + 3 - f) / 2.0)
    return s


def radius(f):
    return R0 * size(f)


G = 0.145                                                # studs a frame squared (the bounces)


def ball_bottom(f):
    """Height of the ridden ball's bottom above the stage, IMPACT on."""
    for k in range(3):
        a, b = LAND[k], LAND[k + 1]
        if a <= f <= b:
            mid, half = (a + b) / 2.0, (b - a) / 2.0
            return APEX_H[k] * (1 - ((f - mid) / half) ** 2)
    return 0.0


TOP_C = 13.5                                             # the ball's centre while he is on top


def path_his(f):
    """The ball's centre where the clip has it on its own path, HIS space."""
    r = radius(f)
    if f <= 10:
        return V(0.0, 3.20, -1.38)
    if f <= 22:
        y = track({10: 3.20, 12: 1.95, SET_DOWN: r}, f) if f < SET_DOWN else r
        z = track({10: -1.38, SET_DOWN: -1.60, 16: -1.85}, f)
        return V(0.0, max(y, r), z)
    if f <= SHOULDER:
        return V(*track({22: (0.0, R0 * 1.8, -1.85), LAP: (0.0, 2.15, -1.45), 27: (0.0, 2.45, -1.38),
                         29: (0.3, 3.3, -1.85), 31: (1.2, 4.7, -1.5), SHOULDER: (1.9, 5.5, 0.7)}, f))
    if f <= 47:
        return V(0.0, 7.0, 0.0)                            # (not used: shoulder and palms place it)
    if f <= 101:
        y = track({48: 8.1, HANG0: 9.4, HANG1: 12.0, 76: 13.2, 79: TOP_C}, f) if f < 79 else TOP_C
        return V(0.0, y, 0.0)
    if f <= IMPACT:
        k = min(1.0, max(0.0, (f - 104.5) / (IMPACT - 104.5)))
        return V(0.0, TOP_C - (TOP_C - r) * k * k, 0.0)
    if f <= LAND[3]:
        return V(0.0, r + ball_bottom(f), 0.0)
    if f <= POP0:
        return V(0.0, r, 0.0)
    return None                                           # the hop into the hand: built in root space


def pop_root(f, palm_at):
    """The hop from the floor behind him onto his right palm, root space."""
    a = Xf(POP0).point(V(0.0, R0, 0.0))
    u = smooth(POP0, CATCH, f) * 0.35 + 0.65 * (f - POP0) / (CATCH - POP0)
    p = a.lerp(palm_at, u)
    return p + V(0.0, 2.6, 2.4) * math.sin(math.pi * min(1.0, u))      # up and round behind him


# ---- the body's specs ---------------------------------------------------------------------------
# Pelvis (his space): ("abs", p) | ("top", rel): above the ball's top | ("hang", rel): from the
# hanging right wrist (the ball's bottom minus the hand) | ("root", p): root space.
# Hips, chest, head: euler tracks (his space for the hips).
# Feet: ("floor", x, z, yaw, lift) | ("toe", x, ztoe, pitch, yaw, lift): the ball of the foot fixed |
# ("ball", dx, dz, yaw, roll) on the ball's surface | ("pel", v, (pitch, yaw, roll)) from the
# pelvis in the hips' space | ("root", p, (pitch, yaw, roll)).
# Hands: ("abs", p, rot) his space | ("root", p, rot) | ("ball", dir, fwd) flat on the ball (his
# space) | ("sh", v, rot) wrist = shoulder pivot + chest @ v, hand turned chest @ rot | ("pel", v, rot)
# from the pelvis in the hips' space.
UP = ang(180, 0, 0)                                      # a hand's end face turned up (palm up)
FIST = ang(0, 0, 0)

PELVIS = [
    (0, ("abs", (0.0, STAND_Y, 0.0))),
    (6, ("abs", (0.0, 2.10, 0.04))), (10, ("abs", (0.0, 2.12, 0.05))),
    (12, ("abs", (0.0, 1.70, 0.40))), (13, ("abs", (0.0, 1.36, 0.52))), (15, ("abs", (0.0, 1.22, 0.60))),
    (17, ("abs", (0.0, 1.15, 0.62))), (20, ("abs", (0.0, 1.12, 0.64))),
    (LAP, ("abs", (0.0, 1.00, 0.80))), (27, ("abs", (0.0, 1.22, 0.72))),
    (30, ("abs", (-0.05, 1.70, 0.30))), (SHOULDER, ("abs", (-0.15, 1.62, 0.10))),
    (35, ("abs", (-0.32, 1.56, 0.05))), (37, ("abs", (-0.20, 1.50, 0.08))),
    (38, ("abs", (-0.05, 1.30, 0.10))), (39, ("abs", (0.0, 1.95, 0.08))),
    (LOCK, ("abs", (0.0, 1.62, 0.10))), (44, ("abs", (0.0, 1.62, 0.10))),
    (46, ("abs", (0.0, 1.95, 0.06))), (47, ("abs", (0.0, 2.10, 0.05))),
    (48, ("abs", (0.0, 2.30, 0.05))), (TOES, ("abs", (-0.10, 2.80, 0.06))),
    (52, ("abs", (-0.35, 3.15, 0.06))),
    (HANG0, ("hang", (-0.90, -3.06, 0.05))), (58, ("hang", (-0.90, -3.04, 0.45))),
    (62, ("hang", (-0.92, -3.04, -0.35))), (66, ("hang", (-0.90, -3.04, 0.35))),
    (HANG1, ("hang", (-0.88, -3.06, 0.0))),
    (72, ("hang", (-0.50, -3.00, -0.70))),                    # one swing: forward,
    (74, ("hang", (-0.30, -2.80, 1.30))),                     # then back and up its far side
    (75, ("side", 145, 1.85)), (76, ("side", 116, 1.75)),     # hands on its side, feet come onto it
    (77, ("side", 96, 1.55)), (78, ("side", 74, 1.60)),       # and he runs up the turning surface
    (79, ("side", 52, 1.55)),
    (81, ("side", 26, 1.45)), (CROUCH, ("top", (0.0, 0.95, 0.40))),
    (86, ("top", (0.0, 2.02, 0.0))), (87, ("top", (0.30, 1.98, 0.0))),
    (89, ("top", (-0.22, 1.98, 0.0))), (90, ("top", (0.0, 2.0, 0.0))),
    (94, ("top", (0.0, 1.00, 0.30))), (98, ("top", (0.0, 1.04, 0.30))),
    (CALL1, ("top", (0.0, 0.86, 0.28))),
    (JUMP_OFF, ("top", (0.0, 2.35, 0.05))), (APEX_J, ("top", (0.0, 3.80, 0.0))),
    (104, ("top", (0.0, 3.00, 0.0))), (TOUCH, ("top", (0.0, 1.80, 0.10))),
    (106, ("top", (0.0, 1.45, 0.15))), (107, ("top", (0.0, 1.15, 0.20))),
    (IMPACT, ("top", (0.0, 0.74, 0.30))), (110, ("top", (0.0, 0.62, 0.32))),
    (114, ("top", (0.0, 1.80, 0.05))), (119, ("top", (0.0, 2.05, 0.0))),
    (125, ("top", (0.0, 1.95, 0.0))), (127, ("top", (0.0, 1.55, 0.12))),
    (LAND[1], ("top", (0.0, 0.84, 0.30))), (131, ("top", (0.0, 0.68, 0.32))),
    (133, ("top", (0.0, 0.80, 0.30))), (136, ("top", (0.0, 1.85, 0.05))),
    (138, ("top", (0.0, 1.78, 0.0))), (143, ("top", (0.0, 1.55, 0.05))),
    (LAND[2], ("top", (0.0, 0.84, -0.32))), (149, ("top", (0.0, 0.70, -0.36))),
    (151, ("top", (0.0, 0.82, -0.32))), (154, ("top", (0.0, 2.0, 0.0))),
    (157, ("top", (0.0, 1.05, 0.0))), (LAND[3], ("top", (0.0, 0.62, -0.30))),
    (163, ("top", (0.0, 0.56, -0.30))), (SLIDE0, ("top", (0.0, 0.60, -0.32))),
    (167, ("top", (0.0, 0.55, -0.95))),
    (168, ("root", (-0.3, 3.0, 0.0))), (170, ("root", (-0.05, 2.05, 0.0))),
    (SLIDE1, ("root", (-0.02, 1.70, 0.0))), (173, ("root", (-0.18, 1.95, 0.0))),
    (175, ("root", (-0.32, 2.05, 0.0))), (CATCH, ("root", (-0.32, 2.04, 0.0))),
    (180, ("root", (-0.22, 1.98, 0.0))), (HOME, ("root", (0.0, STAND_Y, 0.0))),
    (LAST, ("root", (0.0, STAND_Y, 0.0))),
]

HIPS = {0: (0, 0, 0), 6: (0, 0, 0), 10: (4, 0, 0), 12: (-25, 0, 0), 13: (-33, 0, 0), 15: (-34, 0, 0), 20: (-36, 0, 0),
        LAP: (-14, 0, 0), 27: (-8, 0, 0), 30: (-10, 4, 2), SHOULDER: (-6, 6, 2), 35: (-4, 4, 5),
        37: (-6, 2, 6), 38: (-8, 0, 2), 39: (2, 0, 0), LOCK: (2, 0, 0), 44: (2, 0, 0), 47: (0, 0, 0), 48: (2, 0, 0),
        TOES: (4, 0, -2), 52: (2, 0, -8), HANG0: (0, 0, -12), 58: (-9, 0, -12), 62: (8, 0, -14), 66: (-7, 0, -12), HANG1: (0, 0, -12),
        72: (20, 0, -6), 74: (-30, 0, 0), 75: (8, 0, 0), 76: (-12, 0, 0), 77: (-30, 0, 0), 78: (-44, 0, 0),
        BELLY: (-52, 0, 0), 81: (-50, 0, 0), CROUCH: (-40, 0, 0),
        86: (-4, 0, 0), 87: (0, 6, 10), 89: (0, -5, -8), 90: (0, 0, 0), 94: (-18, 0, 0), CALL1: (-24, 0, 0),
        JUMP_OFF: (4, 0, 0), APEX_J: (10, 0, 0), 104: (0, 0, 0), TOUCH: (-14, 0, 0), IMPACT: (-50, 0, 0),
        110: (-52, 0, 0), 114: (-8, 0, 0), 119: (2, 0, 0), 125: (0, 0, 0), 127: (-14, 0, 0),
        LAND[1]: (-32, 0, 0), 131: (-36, 0, 0), 134: (-12, 0, 0), 138: (-4, 0, 0), 142: (-12, 0, 0),
        LAND[2]: (-32, 0, 0), 149: (-36, 0, 0), 151: (-30, 0, 0), 154: (0, 0, 0), 157: (-8, 0, 0),
        LAND[3]: (-4, 0, 0), SLIDE0: (-4, 0, 0), 168: (-14, 0, 0), 170: (-6, 0, 0), SLIDE1: (-14, 0, 0),
        173: (-2, -4, -2), 175: (0, -6, -5), CATCH: (0, -6, -5), HOME: (0, 0, 0), LAST: (0, 0, 0)}
CHEST = {0: STANCE["chest"], 6: (-7, 0, 0), 10: (-5, 0, 0), 15: (0, 0, 0), 20: (2, 0, 0), LAP: (-6, 0, 0),
         27: (-4, 0, 0), SHOULDER: (-6, 4, 3), 35: (-6, 6, 3), 38: (-6, 0, 2), 39: (2, 0, 0), LOCK: (-2, 0, 0),
         44: (-2, 0, 0), 47: (0, 0, 0), TOES: (-4, 0, 0), HANG0: (4, 0, -6), HANG1: (4, 0, -6), 72: (8, 0, 0), 75: (-6, 0, 0),
         BELLY: (-8, 0, 0), CROUCH: (-10, 0, 0), 86: (-2, 0, 0), 87: (-4, -6, -24), 89: (-4, 6, 18),
         90: (0, 0, 0), 94: (10, 0, 0), CALL1: (12, 0, 0), JUMP_OFF: (0, 0, 0), APEX_J: (-6, 0, 0),
         TOUCH: (0, 0, 0), IMPACT: (6, 0, 0), 110: (6, 0, 0), 119: (2, 0, 0), 127: (-2, 0, 0),
         LAND[1]: (2, 0, 0), 138: (4, 0, 0), LAND[2]: (-8, 0, 0), 151: (-6, 0, 0), 154: (2, 0, 0),
         157: (0, 0, 0), LAND[3]: (-2, 0, 0), SLIDE0: (-2, 0, 0), SLIDE1: (-8, 0, 0), 175: (0, 4, 6),
         CATCH: (0, 4, 6), HOME: STANCE["chest"], LAST: STANCE["chest"]}
HEAD = {0: STANCE["head"], 6: (-30, 0, 0), 10: (-32, 0, 0), 12: (-10, 0, 0), 15: (40, 0, 0), 20: (46, 0, 0),
        LAP: (34, 0, 0), 27: (24, 0, 0), SHOULDER: (14, -24, 16), 35: (8, -20, 18), 38: (6, -18, 16), 39: (4, -14, 12), 40: (6, 0, 0),
        LOCK: (18, 0, 0), 44: (18, 0, 0), 47: (4, 0, 0), 48: (-26, 0, 0), TOES: (-40, 0, 0), 52: (-32, 0, 0),
        HANG0: (-10, 0, 14), 62: (14, 0, 16), HANG1: (14, 0, 14), 72: (0, 0, 0), 75: (30, 0, 0), 77: (24, 0, 0), BELLY: (30, 0, 0),
        CROUCH: (35, 0, 0), 86: (6, 0, 0), 87: (8, 4, 14), 89: (8, -4, -12), 90: (4, 0, 0), 94: (16, 0, 0),
        CALL1: (28, 0, 0), JUMP_OFF: (14, 0, 0), APEX_J: (6, 0, 0), TOUCH: (20, 0, 0), IMPACT: (40, 0, 0),
        110: (36, 0, 0), 119: (16, 0, 0), 127: (10, 0, 0), LAND[1]: (30, 0, 0), 134: (16, 0, 0),
        LAND[2]: (34, 0, 0), 151: (28, 0, 0), 154: (10, 0, 0), LAND[3]: (0, 0, 0), 163: (4, 6, 6),
        SLIDE0: (4, 6, 6), SLIDE1: (-6, 0, 0), 173: (6, 4, 0), 175: (14, -8, -3), CATCH: (14, -8, -3),
        HOME: STANCE["head"], LAST: STANCE["head"]}

DANGLE_R = ("pel", (0.45, -2.02, 0.30), (-35, 0, 0))
DANGLE_L = ("pel", (-0.45, -1.96, 0.45), (-40, 0, 0))
FEET = {
    "R": [
        (0, ("floor", FOOT_X, 0.0, 0, 0)), (6, ("floor", 0.40, 0.0, -4, 0)), (10, ("floor", 0.40, 0.0, -4, 0)),
        (11, ("floor", 0.40, 0.0, -4, 0)), (12, ("floor", 1.10, 0.05, -14, 0.35)), (13, ("floor", 1.85, 0.10, -28, 0)),
        (27, ("floor", 1.85, 0.10, -28, 0)), (30, ("floor", 1.45, 0.08, -22, 0)), (SHOULDER, ("floor", 1.30, 0.05, -18, 0)),
        (37, ("floor", 1.30, 0.05, -18, 0)), (39, ("toe", 1.10, -0.35, -30, -10, 0)),
        (40, ("toe", 0.80, 1.00, -40, -8, 0.30)), (LOCK, ("toe", 0.55, 1.75, -52, -6, 0)),
        (44, ("toe", 0.55, 1.75, -52, -6, 0)), (46, ("floor", 0.45, 0.10, -4, 0.25)), (47, ("floor", 0.45, 0.10, -4, 0)), (48, ("toe", 0.45, -0.40, -45, -4, 0)),
        (TOES, ("pel", (0.45, -2.12, 0.05), (-55, 0, 0))), (51, ("pel", (0.45, -1.40, -0.55), (-20, 0, 0))),
        (53, ("pel", (0.45, -2.05, 0.15), (-45, 0, 0))), (55, ("pel", (0.45, -1.45, -0.50), (-20, 0, 0))),
        (57, DANGLE_R), (62, ("pel", (0.55, -2.00, 0.45), (-40, 0, 0))), (HANG1, DANGLE_R),
        (72, ("pel", (0.40, -1.70, -0.90), (-10, 0, 0))), (74, ("pel", (0.40, -1.90, 0.60), (-40, 0, 0))),
        (75, ("pel", (0.40, -1.80, 0.30), (-30, 0, 0))), (76, ("ballp", 0.45, 125, -4)), (77, ("ballp", 0.45, 100, -4)),
        (78, ("ballp", 0.45, 100, -4)), (79, ("ballp", 0.45, 55, -4)), (81, ("ballp", 0.55, 32, -6)),
        (CROUCH, ("ball", 0.58, 0.15, -8, 0)), (86, ("ball", 0.55, 0.05, -6, 0)), (88, ("ball", 0.55, 0.05, -6, 0)),
        (90, ("ball", 0.55, 0.05, -6, 0)), (92, ("ball", 0.92, -0.05, -24, 0)), (CALL1, ("ball", 0.92, -0.05, -24, 0)),
        (JUMP_OFF, ("ball", 0.70, 0.0, -14, 0, 0.25)), (APEX_J, ("pel", (0.48, -0.95, -0.75), (10, 0, 0))),
        (104, ("pel", (0.60, -1.85, -0.10), (-10, 0, 0))), (TOUCH, ("ball", 0.95, 0.05, -24, 0)),
        (IMPACT, ("ball", 1.00, 0.05, -26, 0)), (114, ("ball", 0.85, 0.02, -20, 0)), (119, ("ball", 0.62, 0.0, -10, 0)),
        (125, ("ball", 0.70, 0.0, -14, 0)), (LAND[1], ("ball", 1.05, 0.05, -28, 0)), (133, ("ball", 1.0, 0.05, -26, 0)),
        (138, ("ball", 0.62, 0.0, -10, 0)), (142, ("ball", 0.30, 0.50, -6, 0)), (LAND[2], ("ball", 0.28, 1.22, -12, 0)),
        (151, ("ball", 0.28, 1.22, -12, 0)), (154, ("ball", 0.55, 0.10, -10, 0)), (157, ("ball", 0.60, 0.0, -10, 0, 0.1)),
        (159, ("pel", (0.45, -0.85, -1.40), (10, 0, 0))), (LAND[3], ("pel", (0.45, -1.30, -1.75), (-20, 0, 0))),
        (SLIDE0, ("pel", (0.45, -1.30, -1.75), (-20, 0, 0))), (168, ("root", (0.35, 1.0, 0.55), (0, -96, 0))),
        (170, ("root", (0.05, 0.0, 0.55), (0, -96, 0))), (SLIDE1, ("root", (0.0, 0.0, 0.62), (0, -98, 0))),
        (175, ("root", (0.95, 0.0, -0.25), (0, -20, 0))), (CATCH, ("root", (0.95, 0.0, -0.25), (0, -20, 0))),
        (181, ("root", (FOOT_X, 0.0, 0.0), (0, 0, 0))), (LAST, ("root", (FOOT_X, 0.0, 0.0), (0, 0, 0))),
    ],
    "L": [
        (0, ("floor", -FOOT_X, 0.0, 0, 0)), (6, ("floor", -0.40, 0.0, 4, 0)), (12, ("floor", -0.40, 0.0, 4, 0)),
        (13, ("floor", -1.10, 0.05, 14, 0.35)), (14, ("floor", -1.85, 0.10, 28, 0)),
        (27, ("floor", -1.85, 0.10, 28, 0)), (30, ("floor", -1.50, -0.05, 24, 0)), (SHOULDER, ("floor", -1.45, -0.10, 22, 0)),
        (34, ("floor", -1.55, -0.30, 22, 0.40)), (36, ("floor", -1.75, -0.55, 24, 0)), (37, ("floor", -1.75, -0.55, 24, 0)),
        (39, ("floor", -1.10, -0.60, 14, 0.15)), (LOCK, ("floor", -0.60, -1.05, 8, 0)),
        (44, ("floor", -0.60, -1.05, 8, 0)), (45, ("floor", -0.52, -0.40, 6, 0.2)), (47, ("floor", -0.45, 0.10, 4, 0)), (48, ("toe", -0.45, -0.40, -45, 4, 0)),
        (TOES, ("pel", (-0.45, -2.12, 0.05), (-55, 0, 0))), (51, ("pel", (-0.45, -2.05, 0.15), (-45, 0, 0))),
        (53, ("pel", (-0.45, -1.40, -0.55), (-20, 0, 0))), (55, ("pel", (-0.45, -2.05, 0.15), (-45, 0, 0))),
        (57, ("pel", (-0.45, -1.45, -0.50), (-20, 0, 0))), (59, DANGLE_L), (64, ("pel", (-0.50, -1.92, 0.55), (-45, 0, 0))),
        (HANG1, DANGLE_L),
        (72, ("pel", (-0.40, -1.70, -0.90), (-10, 0, 0))), (74, ("pel", (-0.40, -1.90, 0.60), (-40, 0, 0))),
        (75, ("pel", (-0.40, -1.95, 0.45), (-30, 0, 0))), (76, ("ballp", -0.45, 140, 4)), (77, ("ballp", -0.45, 125, 4)),
        (78, ("ballp", -0.45, 78, 4)), (79, ("ballp", -0.45, 78, 4)),
        (81, ("ballp", -0.55, 44, 6)), (CROUCH, ("ball", -0.58, 0.15, 8, 0)), (86, ("ball", -0.55, 0.05, 6, 0)),
        (87, ("ball", -0.55, 0.05, 6, 0)), (88, ("ball", -0.62, 0.05, 6, 16, 0.12)), (89, ("ball", -0.55, 0.05, 6, 0)),
        (90, ("ball", -0.55, 0.05, 6, 0)), (92, ("ball", -0.92, -0.05, 24, 0)), (CALL1, ("ball", -0.92, -0.05, 24, 0)),
        (JUMP_OFF, ("ball", -0.70, 0.0, 14, 0, 0.25)), (APEX_J, ("pel", (-0.48, -0.95, -0.75), (10, 0, 0))),
        (104, ("pel", (-0.60, -1.85, -0.10), (-10, 0, 0))), (TOUCH, ("ball", -0.95, 0.05, 24, 0)),
        (IMPACT, ("ball", -1.00, 0.05, 26, 0)), (114, ("ball", -0.85, 0.02, 20, 0)), (119, ("ball", -0.62, 0.0, 10, 0)),
        (125, ("ball", -0.70, 0.0, 14, 0)), (LAND[1], ("ball", -1.05, 0.05, 28, 0)), (133, ("ball", -1.0, 0.05, 26, 0)),
        (138, ("ball", -0.62, 0.0, 10, 0)), (142, ("ball", -0.30, -0.50, 6, 0)), (LAND[2], ("ball", -0.28, -1.08, 4, 0)),
        (151, ("ball", -0.28, -1.08, 4, 0)), (154, ("ball", -0.55, 0.10, 10, 0)), (157, ("ball", -0.60, 0.0, 10, 0, 0.1)),
        (159, ("pel", (-0.45, -0.85, -1.40), (10, 0, 0))), (LAND[3], ("pel", (-0.45, -1.30, -1.75), (-20, 0, 0))),
        (SLIDE0, ("pel", (-0.45, -1.30, -1.75), (-20, 0, 0))), (168, ("root", (0.35, 1.0, -0.55), (0, -84, 0))),
        (170, ("root", (0.05, 0.0, -0.55), (0, -84, 0))), (SLIDE1, ("root", (0.0, 0.0, -0.62), (0, -82, 0))),
        (175, ("root", (-0.45, 0.0, 0.05), (0, 6, 0))), (CATCH, ("root", (-0.45, 0.0, 0.05), (0, 6, 0))),
        (181, ("root", (-FOOT_X, 0.0, 0.0), (0, 0, 0))), (LAST, ("root", (-FOOT_X, 0.0, 0.0), (0, 0, 0))),
    ],
}

# Knee poles, his space, from the pelvis (forward = -z).
KNEES = {0: (0.5, -1.0, -3.0), 12: (1.4, -1.0, -3.0), 15: (3.2, -1.0, -2.2), 27: (3.2, -1.0, -2.2),
         SHOULDER: (2.2, -1.0, -3.0), 39: (1.0, -1.0, -3.0), 44: (0.5, -1.0, -3.0), HANG1: (0.6, -1.0, -3.0),
         CROUCH: (1.5, -1.0, -3.0), 90: (0.8, -1.0, -3.0), 94: (2.8, -1.0, -2.6), CALL1: (2.8, -1.0, -2.6),
         APEX_J: (0.6, 0.0, -3.0), TOUCH: (2.6, -1.0, -2.6), IMPACT: (3.2, -1.0, -2.4), 119: (1.2, -1.0, -3.0),
         LAND[1]: (3.4, -1.0, -2.2), 138: (1.2, -1.0, -3.0), LAND[2]: (0.7, -1.0, -3.0), 151: (0.7, -1.0, -3.0),
         154: (1.0, -1.0, -3.0), LAND[3]: (0.5, 0.0, -3.0), SLIDE1: (0.8, -1.0, -3.0), LAST: (0.5, -1.0, -3.0)}

STANCE_HANDS = {}                                         # filled from the FK stance in build()
CHEST_BALL = V(0.0, 3.20, -1.38)
WAVE = [("sh", (-1.15, 1.00, -0.55), ang(0, 0, -150)), ("sh", (-1.30, 0.80, -0.35), ang(0, 0, -120))]
HANDS = {
    "R": [
        (0, ("stance",)), (6, ("ball", (1.0, -0.05, 0.25), (0, 0.2, -1))), (10, ("ball", (1.0, -0.05, 0.25), (0, 0.2, -1))),
        (SET_DOWN, ("ball", (0.90, 0.10, 0.42), (0, 0, -1))), (17, ("ball", (0.80, 0.25, 0.54), (0, 0, -1))),
        (20, ("ball", (0.80, 0.20, 0.56), (0, 0, -1))), (LAP, ("ball", (0.85, 0.05, 0.52), (0, 0, -1))),
        (27, ("ball", (0.85, 0.05, 0.52), (0, 0, -1))), (30, ("ball", (0.85, -0.35, 0.10), (0, 1, 0))),
        (SHOULDER, ("ball", (-0.55, -0.60, -0.58), (0, 1, 0))), (37, ("ball", (-0.55, -0.60, -0.58), (0, 1, 0))),
        (39, ("sh", (0.40, 1.50, 0.05), UP)), (LOCK, ("sh", (0.42, 1.54, 0.0), UP)), (44, ("sh", (0.42, 1.54, 0.0), UP)), (48, ("sh", (0.12, 1.61, 0.0), UP)),
        (52, ("sh", (0.10, 1.62, 0.0), UP)), (HANG0, ("ball", (0.0, -1.0, 0.0), (0, 0, -1))),
        (HANG1, ("ball", (0.0, -1.0, 0.0), (0, 0, -1))), (LETGO - 1, ("ball", (0.0, -1.0, 0.0), (0, 0, -1))),
        (74, ("ball", (0.15, -0.85, 0.50), (0, 0, -1))), (75, ("ball", (0.35, -0.25, 0.90), (0, 1, 0))),
        (76, ("ball", (0.35, 0.25, 0.90), (0, 1, 0))), (77, ("ball", (0.38, 0.58, 0.72), (0, 1, 0))),
        (78, ("ball", (0.40, 0.80, 0.45), (0, 0, -1))), (BELLY, ("ball", (0.45, 0.88, 0.12), (0, 0, -1))),
        (81, ("ball", (0.42, 0.90, -0.12), (0, 0, -1))), (CROUCH, ("sh", (0.55, -1.40, -0.55), FIST)),
        (85, ("sh", (0.70, 0.30, -0.90), FIST)), (86, ("sh", (1.50, 0.30, 0.0), FIST)), (87, ("sh", (0.80, 1.35, 0.0), FIST)),
        (88, ("sh", (-0.30, 1.40, -0.50), FIST)), (89, ("sh", (1.40, -0.30, -0.50), FIST)), (90, ("sh", (1.45, 0.20, -0.20), FIST)),
        (92, ("sh", (1.00, -1.10, -0.65), UP)), (CALL1, ("sh", (1.15, 0.25, -0.95), UP)),
        (JUMP_OFF, ("sh", (0.70, 1.20, -0.70), FIST)), (APEX_J, ("sh", (0.25, 1.55, -0.20), FIST)),
        (104, ("sh", (0.70, 1.30, 0.20), FIST)), (TOUCH, ("sh", (0.60, 0.80, 1.10), FIST)),
        (IMPACT, ("sh", (0.45, 0.70, 1.40), FIST)), (110, ("sh", (0.45, 0.60, 1.42), FIST)),
        (114, ("sh", (1.25, 0.60, -0.30), FIST)), (119, ("sh", (1.25, 0.95, 0.0), FIST)), (125, ("sh", (1.30, 0.70, 0.0), FIST)),
        (127, ("sh", (1.10, -0.40, -0.70), FIST)), (LAND[1], ("sh", (0.80, -1.33, -0.38), FIST)),
        (132, ("sh", (0.80, -1.35, -0.28), FIST)), (135, ("sh", (1.00, 0.90, 0.0), FIST)), (138, ("sh", (0.75, 0.55, 1.30), FIST)),
        (142, ("sh", (0.45, 0.70, 1.35), FIST)), (LAND[2], ("sh", (0.35, 0.95, 1.22), FIST)), (151, ("sh", (0.35, 0.98, 1.20), FIST)),
        (154, ("sh", (1.35, 0.80, 0.0), FIST)), (157, ("sh", (0.80, -0.30, -0.90), FIST)),
        (LAND[3], ("sh", (-1.15, -0.72, -0.82), FIST)), (SLIDE0, ("sh", (-1.15, -0.72, -0.82), FIST)),
        (168, ("sh", (0.90, 0.20, -0.90), FIST)), (SLIDE1, ("sh", (1.20, -0.50, -0.70), FIST)),
        (174, ("sh", (1.55, 0.05, -0.15), UP)), (CATCH, ("sh", (1.56, 0.02, -0.15), UP)), (180, ("sh", (1.50, -0.30, -0.25), UP)),
        (HOME, ("stance",)), (LAST, ("stance",)),
    ],
    "L": [
        (0, ("stance",)), (6, ("ball", (-1.0, -0.05, 0.25), (0, 0.2, -1))), (10, ("ball", (-1.0, -0.05, 0.25), (0, 0.2, -1))),
        (SET_DOWN, ("ball", (-0.90, 0.10, 0.42), (0, 0, -1))), (17, ("ball", (-0.80, 0.25, 0.54), (0, 0, -1))),
        (20, ("ball", (-0.80, 0.20, 0.56), (0, 0, -1))), (LAP, ("ball", (-0.85, 0.05, 0.52), (0, 0, -1))),
        (27, ("ball", (-0.85, 0.05, 0.52), (0, 0, -1))), (30, ("ball", (-0.85, -0.30, -0.45), (0, 1, 0))),
        (32, ("sh", (-1.25, 0.10, -0.85), FIST)), (SHOULDER, ("sh", (-1.45, 0.45, -0.45), FIST)),
        (35, ("sh", (-1.40, 0.75, -0.20), FIST)), (37, ("sh", (-1.40, 0.40, -0.55), FIST)),
        (39, ("sh", (-0.40, 1.50, 0.05), UP)), (LOCK, ("sh", (-0.42, 1.54, 0.0), UP)), (44, ("sh", (-0.42, 1.54, 0.0), UP)), (48, ("sh", (-0.12, 1.61, 0.0), UP)),
        (51, ("sh", (-0.20, 1.60, 0.0), UP)), (HANG0, ("sh", (-1.20, 0.90, -0.40), ang(0, 0, -140))),
        (58, WAVE[0]), (61, WAVE[1]), (64, WAVE[0]), (67, WAVE[1]), (HANG1, WAVE[0]),
        (72, ("sh", (-1.10, 1.00, -0.60), FIST)),
        (74, ("sh", (-1.00, 1.15, 0.10), FIST)), (75, ("ball", (-0.35, -0.10, 0.93), (0, 1, 0))),
        (76, ("ball", (-0.35, 0.30, 0.89), (0, 1, 0))), (77, ("ball", (-0.38, 0.62, 0.69), (0, 1, 0))),
        (78, ("ball", (-0.40, 0.82, 0.41), (0, 0, -1))), (BELLY, ("ball", (-0.45, 0.88, 0.12), (0, 0, -1))),
        (81, ("ball", (-0.42, 0.90, -0.12), (0, 0, -1))), (CROUCH, ("sh", (-0.55, -1.40, -0.55), FIST)),
        (85, ("sh", (-0.70, 0.30, -0.90), FIST)), (86, ("sh", (-1.50, 0.30, 0.0), FIST)), (87, ("sh", (-1.45, -0.40, 0.2), FIST)),
        (88, ("sh", (-1.40, 0.60, 0.0), FIST)), (89, ("sh", (-0.60, 1.35, 0.2), FIST)), (90, ("sh", (-1.45, 0.20, -0.20), FIST)),
        (92, ("sh", (-1.00, -1.10, -0.65), UP)), (CALL1, ("sh", (-1.15, 0.25, -0.95), UP)),
        (JUMP_OFF, ("sh", (-0.70, 1.20, -0.70), FIST)), (APEX_J, ("sh", (-0.25, 1.55, -0.20), FIST)),
        (104, ("sh", (-0.80, 1.00, -0.60), FIST)), (TOUCH, ("sh", (-0.70, 0.10, -1.30), FIST)),
        (107, ("ball", (-0.22, 0.95, -0.22), (0, 0, -1))),
        (IMPACT, ("ball", (-0.20, 0.96, -0.20), (0, 0, -1))), (111, ("ball", (-0.20, 0.96, -0.20), (0, 0, -1))),
        (114, ("sh", (-1.25, 0.60, -0.30), FIST)), (119, ("sh", (-1.25, 0.95, 0.0), FIST)), (125, ("sh", (-1.30, 0.70, 0.0), FIST)),
        (127, ("sh", (-1.10, -0.40, -0.70), FIST)), (LAND[1], ("sh", (-0.80, -1.33, -0.38), FIST)),
        (132, ("sh", (-0.80, -1.35, -0.28), FIST)), (135, ("sh", (-1.00, 0.90, 0.0), FIST)), (138, ("sh", (-0.75, 0.35, -1.35), FIST)),
        (142, ("sh", (-0.45, 0.05, -1.52), FIST)), (LAND[2], ("sh", (-0.30, -0.75, -1.38), FIST)), (151, ("sh", (-0.30, -0.78, -1.36), FIST)),
        (154, ("sh", (-1.35, 0.80, 0.0), FIST)), (157, ("sh", (-0.80, -0.30, -0.90), FIST)),
        (LAND[3], ("sh", (1.20, -0.62, -0.70), FIST)), (SLIDE0, ("sh", (1.20, -0.62, -0.70), FIST)),
        (168, ("sh", (-0.90, 0.20, -0.90), FIST)), (SLIDE1, ("sh", (-1.10, -0.60, -0.70), FIST)),
        (174, ("pel", (-1.05, 0.30, -0.05), ang(0, 0, -100))), (CATCH, ("pel", (-1.05, 0.30, -0.05), ang(0, 0, -100))),
        (180, ("pel", (-1.10, 0.20, -0.05), ang(0, 0, -60))), (HOME, ("stance",)), (LAST, ("stance",)),
    ],
}
# Elbow poles, the chest's space, from the shoulder: back and out by default.
ELBOWS = {0: (1.6, -0.6, 1.5), 15: (1.8, 0.4, 1.2), LAP: (2.2, 0.0, 0.5), SHOULDER: (2.6, -1.6, 0.4),
          39: (2.4, 0.0, 1.0), LOCK: (2.6, 0.6, 0.8), HANG0: (2.0, 0.5, 1.0), HANG1: (2.0, 0.5, 1.0),
          76: (2.0, 1.0, 1.5), CROUCH: (2.2, 0.0, 1.0), 90: (1.8, -0.6, 1.2), CALL1: (1.8, -1.2, 1.4),
          APEX_J: (2.2, 0.4, 0.8), IMPACT: (1.8, -1.0, 0.6), LAND[1]: (2.4, -0.4, 1.4), LAND[2]: (1.8, -0.6, 1.2),
          LAND[3]: (2.4, 0.0, -0.5), SLIDE0: (2.4, 0.0, -0.5), SLIDE1: (1.6, -0.6, 1.5), CATCH: (0.6, -1.6, 1.2),
          HOME: (1.6, -0.6, 1.5), LAST: (1.6, -0.6, 1.5)}


def ball_modes(f):
    """Who decides where the ball is: {'path', 'torso', 'palms', 'carry'}: weights."""
    if f <= 6:
        w = smooth(0, 6, f)
        return {"carry": 1 - w, "path": w}
    if f < SHOULDER0:
        return {"path": 1.0}
    if f < SHOULDER:
        w = smooth(SHOULDER0, SHOULDER, f)
        return {"path": 1 - w, "torso": w}
    if f < PRESS0:
        return {"torso": 1.0}
    if f < LOCK:
        w = smooth(PRESS0, LOCK + 0.5, f)
        return {"torso": 1 - w, "palms": w}
    if f < TOES:
        return {"palms": 1.0}
    if f < HANG0:
        w = smooth(TOES - 0.5, HANG0, f)
        return {"palms": 1 - w, "path": w}
    return {"path": 1.0}


ON_SHOULDER = V(2.40, 2.40, 0.60)                         # the ball's centre in the chest's space, from its middle


# ---- building -----------------------------------------------------------------------------------
def grip_flat(centre, r, toward, fwd):
    """A hand flat on a sphere, its end face on the surface at direction `toward`, its front edge
    along `fwd`. -> (wrist, 3x3)."""
    d = Vector(toward).normalized()
    contact = Vector(centre) + d * r
    b1 = -d
    b2 = Vector(fwd) - b1 * b1.dot(Vector(fwd))
    if b2.length < 1e-4:
        b2 = b1.orthogonal()
    b2.normalize()
    a1, a2 = Vector((0, -1, 0)), Vector((0, 0, -1))
    rest = Matrix((a1, a2, a1.cross(a2))).transposed()
    want = Matrix((b1, b2, b1.cross(b2))).transposed()
    turn = want @ rest.transposed()
    return contact - turn @ Vector((0, -HAND_END, 0)), turn


def on_ball(c, r, dx, dz, yaw=0.0, roll=0.0, lift=0.0):
    """A sole on the sphere (his space): (position, 3x3)."""
    h = math.sqrt(max(0.0, r * r - dx * dx - dz * dz))
    pitch = math.degrees(math.asin(max(-1, min(1, dz / r))))
    rl = -math.degrees(math.asin(max(-1, min(1, dx / r))))
    return V(c.x + dx, c.y + h + lift, c.z + dz), ang(pitch, yaw, rl + roll)


def _spec(take):
    return huss_rig.load_spec(take.rig["huss_spec"])


def part_point(take, bone, rest_point):
    moved = take.pb[bone].matrix @ take.rig.data.bones[bone].matrix_local.inverted()
    return huss_rig.to_rbx(moved @ huss_rig.to_bl(rest_point))


def part_rotation(take, bone):
    moved = (take.pb[bone].matrix @ take.rig.data.bones[bone].matrix_local.inverted()).to_3x3()
    return huss_rig.RBX_FROM_BL @ moved @ huss_rig.BL_FROM_RBX


def grip_to(take, frame, side, centre):
    hand = "RightHand" if side == "R" else "LeftHand"
    centres = _spec(take)["centre"]
    rot = part_rotation(take, hand)
    here = part_point(take, hand, centres[hand])
    local = rot.inverted() @ (Vector(centre) - here)
    offset = local - Vector(huss_rig.GRIP_OFFSET)
    take.grip(frame, side, *offset)
    return offset


def palm_point(take, side):
    hand = "RightHand" if side == "R" else "LeftHand"
    centres = _spec(take)["centre"]
    return part_point(take, hand, centres[hand] - V(0, 0.158, 0)), part_rotation(take, hand)


MEMO = {}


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
    spec = _spec(take)
    centres = spec["centre"]

    # The stance's hands, read off the FK stance, then both arms (and legs) in IK for the whole clip.
    for limb in ("leg.R", "leg.L", "arm.R", "arm.L"):
        take.ik(0, limb, 1 if limb.startswith("leg") else 0)
    take.hips(0, 0, STANCE["hips_y"], 0)
    take.fk(0, "hips", 0, 0, 0)
    for j in ("chest", "head", "shoulder.R", "shoulder.L"):
        take.fk(0, j, *STANCE[j])
    take.fk(0, "elbow.R", STANCE["elbow.R"])
    take.fk(0, "elbow.L", STANCE["elbow.L"])
    take.fk(0, "wrist.R", 0, 0, 0)
    take.fk(0, "wrist.L", 0, 0, 0)
    take.set_frame(0)
    for side, n in (("R", "RightHand"), ("L", "LeftHand")):
        STANCE_HANDS[side] = (huss_rig.to_rbx(take.pb[n].head), part_rotation(take, n).to_quaternion())
    take.ik(0, "arm.R", 1)
    take.ik(0, "arm.L", 1)

    MEMO.clear()
    for f in range(0, LAST + 1):
        X = Xf(f)
        r = radius(f)
        c_path = path_his(f)
        c_his = c_path if c_path is not None else V(0, r, 0)

        def pelvis_of(s):
            kind = s[0]
            if kind == "abs":
                return V(*s[1])
            if kind == "root":
                return X.own(s[1])
            if kind == "top":
                return c_his + V(s[1][0], r + s[1][1], s[1][2])
            if kind == "hang":
                return c_his + V(0, -r - HAND_END, 0) + V(*s[1])
            if kind == "side":                                # out from the ball's far side, a degrees from its top
                a = math.radians(s[1])
                return c_his + V(0.0, math.cos(a), math.sin(a)) * (r + s[2])
            raise ValueError(s)

        pel = curve(PELVIS, f, pelvis_of)
        hips = track(HIPS, f)
        Rh = ang(*hips)
        take.hips(f, *(X.point(pel) - PELVIS_REST))
        take.fk(f, "hips", matrix=X.turn(Rh))
        take.fk(f, "chest", *track(CHEST, f))
        take.fk(f, "head", *track(HEAD, f))

        def foot_of(s):
            kind = s[0]
            if kind == "floor":
                lift = s[4] if len(s) > 4 else 0.0
                return V(s[1], lift, s[2]), ang(0, s[3], 0).to_quaternion()
            if kind == "toe":
                p = math.radians(s[3])
                return V(s[1], s[5] - TOE * math.sin(p), s[2] + TOE * math.cos(p)), ang(s[3], s[4], 0).to_quaternion()
            if kind == "ball":
                lift = s[5] if len(s) > 5 else 0.0
                pos, m = on_ball(c_his, r, s[1], s[2], s[3], s[4], lift)
                return pos, m.to_quaternion()
            if kind == "ballp":                               # a sole on the ball's far side, a degrees from its top
                a = math.radians(s[2])
                n = V(s[1] / r, math.cos(a), math.sin(a)).normalized()
                return c_his + n * r, ang(s[2], s[3], 0).to_quaternion()
            if kind == "pel":
                return pel + Rh @ V(*s[1]), (Rh @ ang(*s[2])).to_quaternion()
            if kind == "root":
                return X.own(s[1]), (X.R.transposed() @ ang(*s[2])).to_quaternion()
            raise ValueError(s)

        feet = {}
        for side in ("R", "L"):
            pos, q = curve(FEET[side], f, foot_of)
            feet[side] = pos
            take._control(f, "ctl_foot." + side, X.point(pos), X.turn(q.to_matrix()))
            kp = V(*track(KNEES, f))
            if side == "L":
                kp.x = -kp.x
            take.pole(f, "pole_knee." + side, *X.point(pel + ry(hips[1]) @ kp))
        take.ball_size(f, size(f))
        take.set_frame(f)

        # The chest and shoulders as posed (root space).
        rut = part_rotation(take, "UpperTorso")
        ut = part_point(take, "UpperTorso", centres["UpperTorso"])
        shoulder = {s: huss_rig.to_rbx(take.pb[n].head) for s, n in (("R", "RightUpperArm"), ("L", "LeftUpperArm"))}
        rl = part_rotation(take, "LowerTorso")
        pel_root = X.point(pel)
        modes = ball_modes(f)
        pre = Vector((0, 0, 0))
        wsum = 0.0
        for mode, w in modes.items():
            if mode == "path" and c_path is not None:
                pre += X.point(c_path) * w
                wsum += w
            elif mode == "torso":
                pre += (ut + rut @ (ON_SHOULDER * (r / (R0 * 2.4)))) * w
                wsum += w
        pre = pre / wsum if wsum > 0 else X.point(c_his)

        def hand_of(side):
            def value(s):
                kind = s[0]
                sign = 1 if side == "R" else -1
                if kind == "stance":
                    p, q = STANCE_HANDS[side]
                    return Vector(p), q
                if kind == "abs":
                    return X.point(s[1]), X.turn(s[2]).to_quaternion()
                if kind == "root":
                    return Vector(s[1]), s[2].to_quaternion()
                if kind == "ball":
                    w, m = grip_flat(pre, r, X.R @ V(*s[1]), X.R @ V(*s[2]))
                    return w, m.to_quaternion()
                if kind == "sh":
                    return shoulder[side] + rut @ V(*s[1]), (rut @ s[2]).to_quaternion()
                if kind == "pel":
                    return pel_root + rl @ V(*s[1]), (rl @ s[2]).to_quaternion()
                raise ValueError(s)
            return value

        for side in ("R", "L"):
            wrist, q = curve(HANDS[side], f, hand_of(side))
            take._control(f, "ctl_hand." + side, wrist, q.to_matrix())
            ep = V(*track(ELBOWS, f))
            if side == "L":
                ep.x = -ep.x
            take.pole(f, "pole_elbow." + side, *(shoulder[side] + rut @ ep))
        take.set_frame(f)

        # Where the ball is on this frame (root space).
        final = Vector((0, 0, 0))
        wsum = 0.0
        for mode, w in modes.items():
            if mode == "palms":
                pr, _ = palm_point(take, "R")
                pl, _ = palm_point(take, "L")
                half = (pr - pl).length / 2
                p = (pr + pl) / 2 + V(0, math.sqrt(max(0.0, r * r - half * half)) + 0.14, 0)
            elif mode == "palmR":
                pr, _ = palm_point(take, "R")
                p = pr + V(0, r + 0.02, 0)
            elif mode == "carry":
                hand_c = part_point(take, "RightHand", centres["RightHand"])
                p = hand_c + part_rotation(take, "RightHand") @ Vector(huss_rig.GRIP_OFFSET)
            elif mode == "torso":
                p = ut + rut @ (ON_SHOULDER * (r / (R0 * 2.4)))
            else:
                p = X.point(c_path) if c_path is not None else None
            if p is None:
                continue
            final += p * w
            wsum += w
        final = final / wsum if wsum > 0 else None
        if final is not None and PRESS0 <= f <= LOCK:
            # the press goes UP off the shoulder before it crosses over his head (not through it)
            final = final + V(0, 1.1 * math.sin(math.pi * smooth(PRESS0 - 1, LOCK + 0.5, f)), 0)
        MEMO[f] = {"centre": final, "r": r}

    # The pop into the hand: from the floor behind him onto the upturned right palm.
    def on_palm(f):
        take.set_frame(f)
        hc = part_point(take, "RightHand", centres["RightHand"])
        carry = hc + part_rotation(take, "RightHand") @ Vector(huss_rig.GRIP_OFFSET)
        flat = hc + V(0.45, 0.16 + R0, 0.0)
        k = smooth(180, HOME, f)
        return flat.lerp(carry, k) + V(0.35, 0.45, 0.0) * math.sin(math.pi * k)

    palm_at = on_palm(CATCH)
    for f in range(POP0 + 1, LAST + 1):
        MEMO[f]["centre"] = pop_root(f, palm_at) if f <= CATCH else on_palm(f)

    # Holds (GLORY): the right hand to the let-go, again from the taking to the third pose's hover, and
    # from the catch. Never under his soles.
    for frame, value, hard in HOLDS:
        take.ball_hold(frame, "R", value, hold=hard)
    take.ball_under(0, 0)

    for f in range(0, LAST + 1):
        c = MEMO[f]["centre"]
        take.ball_at(f, *c)
        held = holding(f)
        if held:
            take.set_frame(f)
            if f >= HOME:
                take.grip(f, "R", 0, 0, 0)
            else:
                grip_to(take, f, "R", c)
        else:
            take.grip(f, "R", 0, 0, 0)
    for name, frame in EVENTS.items():
        take.event(name, frame)
    scene.frame_set(0)
    return take


# ---- checks -------------------------------------------------------------------------------------
BODY = ("LowerTorso", "UpperTorso", "Head", "RightUpperArm", "RightLowerArm", "RightHand", "LeftUpperArm",
        "LeftLowerArm", "LeftHand", "RightUpperLeg", "RightLowerLeg", "RightFoot", "LeftUpperLeg", "LeftLowerLeg", "LeftFoot")


def box_gap(take, bone, centre, r):
    spec = _spec(take)
    size_ = Vector(spec["parts"][bone]["size"])
    rot = part_rotation(take, bone)
    here = part_point(take, bone, spec["centre"][bone])
    local = rot.transposed() @ (centre - here)
    clamped = Vector([max(-size_[i] / 2, min(size_[i] / 2, local[i])) for i in range(3)])
    d = (local - clamped).length
    if d == 0:
        d = -min(size_[i] / 2 - abs(local[i]) for i in range(3))
    return d - r


def sole(take, bone):
    spec = _spec(take)
    sy = spec["parts"][bone]["size"][1]
    return part_point(take, bone, spec["centre"][bone] - V(0, sy / 2, 0))


def check(take):
    out = []
    misses = {}
    worst = (0, 0, "")
    inside = {}
    hand_gap, sole_gap, floor = [], [], []
    for f in range(0, LAST + 1):
        take.set_frame(f)
        for ik, part in (("ik_foot.R", "RightFoot"), ("ik_foot.L", "LeftFoot"), ("ctl_hand.R", "RightHand"), ("ctl_hand.L", "LeftHand")):
            miss = (take.pb[ik].head - take.pb[part].head).length
            worst = max(worst, (miss, f, part))
            if miss > 0.05:
                misses.setdefault(part, []).append(f)
        c = take.ball_where()
        r = R0 * take.ball.scale.x
        for bone in BODY:
            g = box_gap(take, bone, c, r)
            if g < -0.12 and not (bone.endswith("Hand") or bone.endswith("Foot")):
                inside.setdefault(bone, []).append((f, round(g, 2)))
        if f < LETGO:
            hand_gap.append((round(box_gap(take, "RightHand", c, r), 3), f))
        if ONTOP <= f <= 156 and not (JUMP_OFF <= f <= 104):
            for bone in ("RightFoot", "LeftFoot"):
                sole_gap.append((round((sole(take, bone) - c).length - r, 3), f))
        floor.append((min(sole(take, "RightFoot").y, sole(take, "LeftFoot").y), f))
        floor.append((c.y - r, f))
    out.append("%s worst IK miss %.3f at frame %d (%s)" % ("!" if worst[0] > 0.05 else " ", worst[0], worst[1], worst[2]))
    for part, frames in misses.items():
        out.append("  IK misses over 0.05 for %s: %s" % (part, _ranges(frames)))
    out.append("  right hand box to ball, held frames: %.3f to %.3f (worst at %d)" % (min(hand_gap)[0], max(hand_gap)[0], max(hand_gap, key=lambda v: abs(v[0]))[1]))
    out.append("  soles to ball on top: %.3f to %.3f" % (min(sole_gap)[0], max(sole_gap)[0]))
    out.append("%s lowest sole or ball bottom %.3f at %d" % ("!" if min(floor)[0] < -0.05 else " ", min(floor)[0], min(floor)[1]))
    for bone, rows in inside.items():
        out.append("! %s inside the ball on %s (worst %.2f)" % (bone, _ranges([f for f, _ in rows]), min(g for _, g in rows)))
    return out


def _ranges(frames):
    frames = sorted(set(frames))
    out, start, prev = [], None, None
    for f in frames:
        if start is None:
            start = prev = f
        elif f == prev + 1:
            prev = f
        else:
            out.append("%d-%d" % (start, prev) if start != prev else str(start))
            start = prev = f
    if start is not None:
        out.append("%d-%d" % (start, prev) if start != prev else str(start))
    return ",".join(out)


# ---- the camera ---------------------------------------------------------------------------------
# One cut, on 45. Eye keys per venue (root space, scale 1.0: the game scales them with him); a Hermite
# path through them. The aim is the middle of his body and the ball, the lens is solved from the body's
# size in the picture (SIZE) and widened so body and ball stay inside FIT of the height, then both are
# smoothed so nothing is tuned frame by frame.
CUT = 45
FIT = 0.74
ICON = (39, 44)
EYES = {
    "party": {
        0: (-9.5, 6.5, -8.0), 10: (-10.0, 6.8, -7.5), 18: (-11.0, 6.0, -5.5), 26: (-10.5, 7.0, -6.5),
        33: (-8.0, 8.5, -11.0), 38: (-2.5, 10.5, -15.5), 41: (0.0, 11.5, -17.5), 44: (0.0, 11.5, -17.5),
        45: (1.6, 1.4, 7.6), 52: (1.7, 2.0, 7.9), 64: (1.8, 2.6, 8.2), 70: (1.0, 4.5, 8.4), 72: (-6.0, 7.0, 8.0), 75: (-14.0, 11.0, 8.2),
        78: (-14.5, 13.0, 8.2), 81: (-7.0, 17.5, 7.0), 85: (2.2, 20.6, 8.6), 101: (2.2, 20.0, 8.6), 104: (2.2, 20.6, 8.6),
        106: (2.6, 14.0, 8.6), 108: (3.0, 5.2, 8.7), 119: (3.5, 11.0, 8.6), 129: (3.0, 6.0, 8.6), 138: (3.0, 9.5, 8.6), 147: (2.5, 6.0, 8.6),
        154: (2.5, 8.5, 8.6), 161: (3.0, 6.5, 8.6), 167: (4.5, 7.0, 7.0), 172: (6.0, 8.0, -2.0), 178: (-1.8, 9.0, -5.4),
        185: (-1.8, 9.1, -5.5),
    },
}
EYES["overtime"] = dict(EYES["party"])
SIZE = {0: 0.48, 12: 0.45, 33: 0.45, 41: 0.40, 44: 0.40, 45: 0.40, 70: 0.42, 84: 0.46, 104: 0.46, 108: 0.44,
        129: 0.46, 170: 0.48, 185: 0.50}
LENS = {0: (28, 68), 72: (28, 30), 83: (28, 80), 110: (28, 70)}
CORE = ("Head", "UpperTorso", "LowerTorso", "RightUpperLeg", "RightLowerLeg", "RightFoot", "LeftUpperLeg", "LeftLowerLeg", "LeftFoot")
_PTS = {}


def lens_range(f):
    k = max(k for k in LENS if k <= f)
    return LENS[k]


def frame_points(take, f):
    if f in _PTS:
        return _PTS[f]
    spec = _spec(take)
    take.set_frame(f)
    core, arms = [], []
    for part in BODY:
        c = Vector(spec["centre"][part])
        h = Vector(spec["parts"][part]["size"]) * 0.49
        pts = [part_point(take, part, c + V(sx * h.x, sy * h.y, sz * h.z)) for sx in (-1, 1) for sy in (-1, 1) for sz in (-1, 1)]
        (core if part in CORE else arms).extend(pts)
    b = take.ball_where()
    r = R0 * take.ball.scale.x
    ball = [b] + [b + V(*d) * r for d in ((1, 0, 0), (-1, 0, 0), (0, 1, 0), (0, 0, 1), (0, 0, -1))]
    _PTS[f] = (core, arms, ball)
    return _PTS[f]


def _basis(eye, aim):
    return huss_anim.look_basis(eye, aim)


def _bounds(eye, basis, pts):
    forward, right, top = basis
    xs, ys = [], []
    for p in pts:
        d = p - eye
        depth = max(d.dot(forward), 1e-3)
        xs.append(d.dot(right) / depth)
        ys.append(d.dot(top) / depth)
    return min(xs), max(xs), min(ys), max(ys)


def eye_at(venue, f):
    keys = EYES[venue]
    ks = sorted(k for k in keys if (k < CUT) == (f < CUT))
    return curve([(k, V(*keys[k])) for k in ks], f, lambda s: s)


def camera_plan(take, venue="party"):
    plan = {}
    for f in range(0, LAST + 1):
        core, arms, ball = frame_points(take, f)
        union = core + arms + ball
        eye = eye_at(venue, f)
        lo = V(min(p.x for p in union), min(p.y for p in union), min(p.z for p in union))
        hi = V(max(p.x for p in union), max(p.y for p in union), max(p.z for p in union))
        aim = (lo + hi) / 2
        dist = (aim - eye).length
        for _ in range(3):
            b = _basis(eye, aim)
            x0, x1, y0, y1 = _bounds(eye, b, union)
            fwd = (b[0] + b[1] * ((x0 + x1) / 2) + b[2] * ((y0 + y1) / 2)).normalized()
            aim = eye + fwd * dist
        plan[f] = {"eye": eye, "aim": aim, "dist": dist}
    # smooth the aim within each shot (a 7-frame window), then solve and smooth the lens
    raw = {f: plan[f]["aim"].copy() for f in plan}
    for f in plan:
        w = 1 if 100 <= f <= 112 else 3
        near = [raw[g] for g in range(f - w, f + w + 1) if g in raw and (g < CUT) == (f < CUT)]
        plan[f]["aim"] = sum(near, Vector()) / len(near)
    for f, r in plan.items():
        core, arms, ball = frame_points(take, f)
        b = _basis(r["eye"], r["aim"])
        _x0, _x1, c0, c1 = _bounds(r["eye"], b, core)
        x0, x1, y0, y1 = _bounds(r["eye"], b, core + arms + ball)
        size = track(SIZE, f)
        raw_fov = math.degrees(2 * math.atan((c1 - c0) / (2 * size)))
        fit = math.degrees(2 * math.atan(max(abs(y0), abs(y1)) / FIT))
        fitx = math.degrees(2 * math.atan(max(abs(x0), abs(x1)) / (FIT * 4 / 3)))
        lo_, hi_ = lens_range(f)
        r["fov0"] = min(hi_, max(lo_, raw_fov, fit, fitx))
        r["span"] = c1 - c0
    for f, r in plan.items():
        near = [plan[g]["fov0"] for g in range(f - 2, f + 3) if g in plan and (g < CUT) == (f < CUT)]
        r["fov"] = max(r["fov0"], sum(near) / len(near)) if f not in (CUT, CUT - 1) else r["fov0"]
        if ICON[0] <= f <= ICON[1]:
            core, arms, ball = frame_points(take, f)
            b = _basis(r["eye"], r["aim"])
            _x0, _x1, y0, y1 = _bounds(r["eye"], b, core + arms + ball)
            k = (y1 - y0) / (0.95 + 0.76)
            r["fov"] = math.degrees(2 * math.atan(k))
            tilt = math.atan(y1) - math.atan(0.95 * k)          # turn the view up (+) or down (-) by this
            fwd = Matrix.Rotation(tilt, 3, b[1]) @ b[0]
            r["aim"] = r["eye"] + fwd * (r["aim"] - r["eye"]).length
        r["size"] = r["span"] / (2 * math.tan(math.radians(r["fov"]) / 2))
    return plan


def cameras(take, venue="party"):
    plan = camera_plan(take, venue)
    take.shot("A", 0, track=False)
    take.shot("B", CUT, track=False)
    for f, r in plan.items():
        take.cam("A" if f < CUT else "B", f, tuple(r["eye"]), tuple(r["aim"]), fov=r["fov"], up=(0, 1, 0))
    return plan



# ==================================================================================================
# GLORY (2026-12-01, BRIEF_GLORY.md): frames 0-44 are THE MIRROR BALL's stone lift as built; from 45 the
# winged ball lifts him, he lets go and floats in its light, THE GLORY with the ball behind his head, he
# takes it overhead and comes down under its wings, lands on `impact`, three strongman poses on the HUSS
# beats, the fold and the no-look catch. Everything below replaces the earlier tables from frame 45.
# He faces the crowd all through (no turn). The wings are the effects' (GloryWings.luau): this file only
# frames for them (about five ball diameters across).
# ==================================================================================================
GOLD_F, SHIVER, UNFURL, SPREAD, BEAT1, TOES_G, BEAT2, LETGO_G, RISE, GLORY, TAKE, DIVE, BRAKE, LAND = \
    41, 45, 47, 55, 56, 60, 72, 76, 88, 96, 104, 110, 122, 127
HUSS = (138, 150, 162)
FOLD = 166
POP0, CATCH, HOME = 166, 178, 182
EVENTS = {"takeoff": 12, "stage1": SET_DOWN, "lap": LAP - 2, "shoulder": SHOULDER, "lockout": LOCK, "gold": GOLD_F,
          "shiver": SHIVER, "unfurl": UNFURL, "spread": SPREAD, "beat1": BEAT1, "toes": TOES_G, "beat2": BEAT2,
          "letgo": LETGO_G, "rise": RISE, "glory": GLORY, "take": TAKE, "dive": DIVE, "brake": BRAKE, "impact": LAND,
          "huss1": HUSS[0], "huss2": HUSS[1], "huss3": HUSS[2], "fold": FOLD, "catch": CATCH}
HOVER = V(0.0, 18.0, 3.5)                                  # a sun above him: for the glory's lens 1.2 over the top of his head, 3.5 behind
HOLDS = [(0, 1, True), (LETGO_G - 1, 1, False), (LETGO_G + 1, 0, True), (TAKE + 4, 0, False), (TAKE + 7, 1, True),
         (155, 1, False), (157, 0, True), (CATCH, 1, True)]


def holding(f):
    return f < LETGO_G + 1 or (TAKE + 4 <= f < 157) or f >= CATCH


def heading(f):
    """He turns to the lens as he lets go (the gate side: at the 1.6 cap only a lens on that side keeps
    the party's gate out of a level picture of him and the wings), and back to the crowd in the fold."""
    if f <= LETGO_G:
        return 0.0
    if f <= FOLD:
        return 177.0 * smooth(LETGO_G, 90, f)
    return 177.0 + 183.0 * smooth(FOLD, 177, f)


def axis(f):
    """His whole figure drifts toward the gate in the ascent and back onto the mark for the landing, so
    that at the 1.6 cap the ball behind him at THE GLORY stays clear of the party's front string of bulbs."""
    return Vector((0.0, 0.0, DRIFT * smooth(72, 92, f) * (1 - smooth(106, 122, f))))


DRIFT = 1.0


def size(f):
    s = 1.0 + 0.8 * smooth(SET_DOWN, GROW1, f)
    s += 0.6 * smooth(SHOULDER0 + 1, SHOULDER, f)
    s += 0.6 * smooth(PRESS0, LOCK, f)
    s -= 0.6 * smooth(HUSS[0] + 2, HUSS[0] + 6, f)          # a step smaller after each pose
    s -= 0.6 * smooth(HUSS[1] + 2, HUSS[1] + 6, f)
    s -= 0.8 * smooth(FOLD, FOLD + 6, f)                   # 1.8 -> 1.0 as it folds
    if LAND <= f <= LAND + 3:                              # it gives on the landing
        s *= 1.0 - 0.04 * (1.0 if f <= LAND + 1 else (LAND + 3 - f) / 2.0)
    return s


_path_lift = path_his


def path_his(f):
    """The ball's centre where the clip has it on its own path (his space = root space)."""
    if f <= 44:
        return _path_lift(f)
    if f <= LETGO_G + 1:                                   # the dangle: the ball surges on each downstroke
        y = track({48: 8.1, BEAT1: 8.25, 61: 9.6, 64: 9.5, 68: 9.4, BEAT2: 9.35, LETGO_G: 12.2, 77: 12.8}, f)
        return V(0.0, y, 0.0)
    if f <= TAKE + 6:                                      # it rises faster than he does and goes behind him; then over his head
        y = track({LETGO_G + 1: 12.8, 78: 13.2, 80: 13.8, 84: 15.0, RISE: 16.4, 92: 17.6, GLORY: HOVER.y, TAKE: HOVER.y, 106: 17.8, 108: 17.4, 110: 16.5}, f)
        z = track({LETGO_G + 1: 0.0, 78: 0.9, 80: 1.8, 84: 2.8, RISE: 3.5, 92: 3.8, GLORY: HOVER.z, TAKE: HOVER.z, 106: 3.1, 108: 1.5, 110: 0.2}, f)
        return V(0.0, y, z)
    if HUSS[2] - 6 <= f <= POP0:                           # the third pose: it hovers over his raised palm
        return V(0.0, track({HUSS[2] - 6: 6.8, HUSS[2]: 7.5, POP0: 7.45}, f), 0.1)
    return V(0.0, 7.0, 0.0)                                # (held: the hands place it)


def pop_root(f, palm_at):
    """The fold: from the hover over his head down onto his upturned right palm, root space."""
    a = path_his(POP0)
    u = smooth(POP0, CATCH, f)
    return a.lerp(palm_at, u) + V(0.0, 0.3, 0.0) * math.sin(math.pi * u)


def ball_modes(f):
    if f <= 6:
        w = smooth(0, 6, f)
        return {"carry": 1 - w, "path": w}
    if f < SHOULDER0:
        return {"path": 1.0}
    if f < SHOULDER:
        w = smooth(SHOULDER0, SHOULDER, f)
        return {"path": 1 - w, "torso": w}
    if f < PRESS0:
        return {"torso": 1.0}
    if f < LOCK:
        w = smooth(PRESS0, LOCK + 0.5, f)
        return {"torso": 1 - w, "palms": w}
    if f < 58:
        return {"palms": 1.0}
    if f < 64:
        w = smooth(57.5, 64, f)
        return {"palms": 1 - w, "path": w}
    if f < TAKE + 4:
        return {"path": 1.0}
    if f < TAKE + 7:
        w = smooth(TAKE + 4, TAKE + 7, f)
        return {"path": 1 - w, "palms": w}
    if f < HUSS[0] + 3:
        return {"palms": 1.0}
    if f < HUSS[0] + 7:
        w = smooth(HUSS[0] + 3, HUSS[0] + 7, f)
        return {"palms": 1 - w, "palmR": w}
    if f < HUSS[2] - 8:
        return {"palmR": 1.0}
    if f < HUSS[2] - 5:
        w = smooth(HUSS[2] - 8, HUSS[2] - 5, f)
        return {"palmR": 1 - w, "path": w}
    return {"path": 1.0}


def _keep(keys):
    if isinstance(keys, dict):
        return {k: v for k, v in keys.items() if k <= 44}
    return [k for k in keys if k[0] <= 44]


PALMS = ("sh", (0.42, 1.54, 0.0), UP)                      # the V lockout
PALMS_L = ("sh", (-0.42, 1.54, 0.0), UP)
PELVIS = _keep(PELVIS) + [
    (46, ("abs", (0.0, 1.66, 0.10))), (49, ("abs", (0.0, 2.02, 0.06))), (52, ("abs", (0.0, 2.12, 0.05))),
    (BEAT1, ("abs", (0.0, 2.12, 0.05))), (58, ("abs", (0.0, 2.36, 0.05))), (TOES_G, ("abs", (-0.10, 2.80, 0.06))),
    (62, ("abs", (-0.40, 3.10, 0.06))),
    (64, ("hang", (-0.90, -3.06, 0.05))), (68, ("hang", (-0.92, -3.04, 0.30))), (BEAT2, ("hang", (-0.90, -3.06, 0.0))),
    (LETGO_G, ("hang", (-0.80, -3.06, 0.0))),
    (80, ("abs", (-0.30, 7.60, 0.0))), (RISE, ("abs", (0.0, 9.6, 0.0))), (92, ("abs", (0.0, 10.25, 0.0))),
    (GLORY, ("abs", (0.0, 10.45, 0.0))), (100, ("abs", (0.0, 10.50, 0.0))),
    (TAKE, ("abs", (0.0, 10.45, 0.0))), (DIVE, ("abs", (0.0, 10.15, -0.10))), (114, ("abs", (0.0, 9.40, -0.10))),
    (118, ("abs", (0.0, 7.00, -0.10))), (121, ("abs", (0.0, 4.60, -0.05))),
    (BRAKE, ("abs", (0.0, 3.95, -0.05))), (125, ("abs", (0.0, 2.40, 0.0))), (LAND, ("abs", (0.0, 1.50, 0.05))),
    (130, ("abs", (0.0, 1.12, 0.10))), (134, ("abs", (0.0, 1.20, 0.10))),
    (HUSS[0], ("abs", (0.0, 2.40, 0.0))), (145, ("abs", (0.0, 2.38, 0.0))),
    (HUSS[1], ("abs", (0.32, 2.00, 0.0))), (157, ("abs", (0.32, 2.00, 0.0))),
    (HUSS[2], ("abs", (0.0, 1.30, 0.15))), (FOLD, ("abs", (0.0, 1.36, 0.15))),
    (170, ("root", (-0.05, 2.0, 0.0))), (173, ("root", (-0.18, 1.95, 0.0))), (175, ("root", (-0.32, 2.05, 0.0))),
    (CATCH, ("root", (-0.32, 2.04, 0.0))), (180, ("root", (-0.22, 1.98, 0.0))), (HOME, ("root", (0.0, STAND_Y, 0.0))),
    (LAST, ("root", (0.0, STAND_Y, 0.0))),
]
HIPS = {**_keep(HIPS), 46: (2, 0, 0), 50: (0, 0, 0), BEAT1: (0, 0, 0), TOES_G: (4, 0, -2), 64: (0, 0, -12), 68: (-6, 0, -12),
        BEAT2: (4, 0, -10), LETGO_G: (2, 0, -6), 80: (4, 0, 0), RISE: (6, 0, 0), GLORY: (4, 0, 0), TAKE: (2, 0, 0),
        DIVE: (-8, 0, 0), BRAKE: (-4, 0, 0), LAND: (-10, 0, 0), 130: (-14, 0, 0), HUSS[0]: (2, 0, 0), 145: (2, 0, 0),
        HUSS[1]: (0, 0, 10), 157: (0, 0, 10), HUSS[2]: (-8, 0, 0), FOLD: (-6, 0, 0), 175: (0, -6, -5), CATCH: (0, -6, -5),
        HOME: (0, 0, 0), LAST: (0, 0, 0)}
CHEST = {**_keep(CHEST), 46: (-2, 0, 0), 50: (4, 0, 0), BEAT1: (2, 0, 0), 64: (4, 0, -6), BEAT2: (4, 0, -6), 80: (10, 0, 0),
         RISE: (12, 0, 0), GLORY: (16, 0, 0), TAKE: (6, 0, 0), DIVE: (2, 0, 0), LAND: (0, 0, 0), 130: (2, 0, 0),
         HUSS[0]: (4, 0, 0), HUSS[1]: (0, 0, 10), 157: (0, 0, 10), HUSS[2]: (10, 0, 0), FOLD: (8, 0, 0), 175: (0, 4, 6),
         CATCH: (0, 4, 6), HOME: STANCE["chest"], LAST: STANCE["chest"]}
HEAD = {**_keep(HEAD), 46: (22, 0, 0), 48: (44, 0, 0), 50: (-12, 18, 0), 51: (-14, 20, 0), 53: (40, -6, 0), 55: (30, 0, 0),
        BEAT1: (36, 0, 0), TOES_G: (-30, 0, 0), 64: (-34, 0, 6), 68: (-30, 0, 6), BEAT2: (-10, 0, 4), LETGO_G: (8, 0, 0),
        80: (24, 0, 0), RISE: (30, 0, 0), 92: (32, 0, 0), GLORY: (12, 0, 0), 100: (2, 0, 0), TAKE: (28, 0, 0),
        DIVE: (14, 0, 0), BRAKE: (6, 0, 0), LAND: (-6, 0, 0), 130: (10, 0, 0), HUSS[0]: (24, 0, 0), HUSS[1]: (22, -28, -6),
        157: (22, -28, -6), HUSS[2]: (16, 0, 0), FOLD: (16, 0, 0), 173: (6, 4, 0), 175: (14, -8, -3), CATCH: (14, -8, -3),
        HOME: STANCE["head"], LAST: STANCE["head"]}
FLOAT_R = ("pel", (0.40, -2.05, -0.10), (-45, 0, 0))     # toes down, one knee a little bent
FLOAT_L = ("pel", (-0.42, -1.85, -0.40), (-40, 0, 0))
FEET = {
    "R": _keep(FEET["R"]) + [
        (46, ("floor", 0.50, 0.40, -4, 0.20)), (49, ("floor", 0.45, 0.10, -4, 0)), (BEAT1, ("floor", 0.45, 0.10, -4, 0)),
        (58, ("toe", 0.45, -0.40, -30, -4, 0)), (TOES_G, ("pel", (0.45, -2.12, 0.05), (-55, 0, 0))),
        (62, ("pel", (0.45, -1.40, -0.55), (-20, 0, 0))), (64, DANGLE_R), (66, ("pel", (0.45, -1.45, -0.50), (-20, 0, 0))),
        (68, DANGLE_R), (LETGO_G, DANGLE_R), (82, FLOAT_R), (TAKE, FLOAT_R), (DIVE, ("pel", (0.30, -2.10, 0.20), (-50, 0, 0))),
        (BRAKE, ("pel", (0.30, -2.10, 0.10), (-40, 0, 0))), (125, ("pel", (0.85, -1.95, -0.05), (-15, 0, 0))),
        (LAND, ("floor", 1.30, 0.05, -20, 0)), (HUSS[0] - 3, ("floor", 1.30, 0.05, -20, 0)),
        (HUSS[0], ("toe", 0.50, -0.45, -32, -4, 0)), (145, ("toe", 0.50, -0.45, -30, -4, 0)),
        (148, ("floor", 0.60, 0.0, -8, 0.2)), (HUSS[1], ("floor", 0.70, 0.0, -10, 0)), (157, ("floor", 0.70, 0.0, -10, 0)),
        (159, ("floor", 1.10, 0.05, -20, 0.25)), (HUSS[2], ("floor", 1.45, 0.05, -24, 0)), (FOLD, ("floor", 1.45, 0.05, -24, 0)),
        (170, ("root", (0.62, 0.0, 0.0), (0, -8, 0))), (175, ("root", (0.95, 0.0, -0.25), (0, -20, 0))),
        (CATCH, ("root", (0.95, 0.0, -0.25), (0, -20, 0))), (181, ("root", (FOOT_X, 0.0, 0.0), (0, 0, 0))),
        (LAST, ("root", (FOOT_X, 0.0, 0.0), (0, 0, 0))),
    ],
    "L": _keep(FEET["L"]) + [
        (45, ("floor", -0.60, -1.05, 8, 0)), (47, ("floor", -0.52, -0.40, 6, 0.2)), (49, ("floor", -0.45, 0.10, 4, 0)),
        (BEAT1, ("floor", -0.45, 0.10, 4, 0)), (58, ("toe", -0.45, -0.40, -30, 4, 0)),
        (TOES_G, ("pel", (-0.45, -2.12, 0.05), (-55, 0, 0))), (62, ("pel", (-0.45, -2.05, 0.15), (-45, 0, 0))),
        (64, ("pel", (-0.45, -1.40, -0.55), (-20, 0, 0))), (66, DANGLE_L), (68, ("pel", (-0.45, -1.50, -0.50), (-20, 0, 0))),
        (BEAT2, DANGLE_L), (LETGO_G, DANGLE_L), (82, FLOAT_L), (TAKE, FLOAT_L), (DIVE, ("pel", (-0.30, -2.10, 0.20), (-50, 0, 0))),
        (BRAKE, ("pel", (-0.30, -2.10, 0.10), (-40, 0, 0))), (125, ("pel", (-0.85, -1.95, -0.05), (-15, 0, 0))),
        (LAND, ("floor", -1.30, 0.05, 20, 0)), (HUSS[0] - 3, ("floor", -1.30, 0.05, 20, 0)),
        (HUSS[0], ("toe", -0.50, -0.45, -32, 4, 0)), (145, ("toe", -0.50, -0.45, -30, 4, 0)),
        (148, ("floor", -0.90, -0.10, 14, 0.25)), (HUSS[1], ("toe", -1.30, -0.25, -24, 24, 0)), (157, ("toe", -1.30, -0.25, -24, 24, 0)),
        (159, ("floor", -1.10, 0.05, 20, 0.25)), (HUSS[2], ("floor", -1.45, 0.05, 24, 0)), (FOLD, ("floor", -1.45, 0.05, 24, 0)),
        (170, ("root", (-0.62, 0.0, 0.0), (0, 8, 0))), (175, ("root", (-0.45, 0.0, 0.05), (0, 6, 0))),
        (CATCH, ("root", (-0.45, 0.0, 0.05), (0, 6, 0))), (181, ("root", (-FOOT_X, 0.0, 0.0), (0, 0, 0))),
        (LAST, ("root", (-FOOT_X, 0.0, 0.0), (0, 0, 0))),
    ],
}
KNEES = {**_keep(KNEES), 49: (0.5, -1.0, -3.0), 70: (0.6, -1.0, -3.0), LAND: (3.0, -1.0, -2.4), 134: (3.0, -1.0, -2.4),
         HUSS[0]: (0.6, -1.0, -3.0), HUSS[1]: (1.2, -1.0, -3.0), HUSS[2]: (3.4, -1.0, -2.2), FOLD: (3.2, -1.0, -2.4),
         CATCH: (0.6, -1.0, -3.0), LAST: (0.5, -1.0, -3.0)}
ASCEND_R = ("sh", (0.70, -1.30, -0.55), ang(-60, 0, 0))   # arms open low at his sides, palms forward
ASCEND_L = ("sh", (-0.70, -1.30, -0.55), ang(-60, 0, 0))
GLORY_R = ("sh", (1.56, 0.30, -0.20), UP)                 # a wide open offering: upper arms 15-20 degrees above level, palms up
GLORY_L = ("sh", (-1.56, 0.30, -0.20), UP)
HANDS = {
    "R": _keep(HANDS["R"]) + [
        (48, PALMS), (52, ("sh", (0.30, 1.58, 0.0), UP)), (BEAT1, ("sh", (0.20, 1.61, 0.0), UP)), (TOES_G, ("sh", (0.05, 1.62, 0.0), UP)),
        (64, ("ball", (0.0, -1.0, 0.0), (0, 0, -1))), (LETGO_G - 1, ("ball", (0.0, -1.0, 0.0), (0, 0, -1))),
        (80, ("sh", (0.70, -0.40, -1.20), ang(-60, 0, 0))), (84, ASCEND_R), (RISE, ASCEND_R), (GLORY, GLORY_R), (TAKE - 2, GLORY_R),
        (TAKE, ("sh", (0.45, 1.25, 0.95), UP)), (106, ("sh", (0.45, 1.35, 0.90), UP)), (108, ("sh", (0.42, 1.50, 0.45), UP)), (TAKE + 7, PALMS), (BRAKE, PALMS), (LAND, ("sh", (0.36, 1.55, 0.25), UP)), (130, ("sh", (0.34, 1.56, 0.20), UP)),
        (134, ("sh", (0.32, 1.57, 0.12), UP)), (HUSS[0], ("sh", (0.10, 1.60, 0.0), UP)), (HUSS[0] + 3, ("sh", (0.10, 1.60, 0.0), UP)),
        (HUSS[0] + 7, ("sh", (0.70, 1.43, 0.0), UP)), (HUSS[1], ("sh", (1.20, 1.06, 0.05), UP)), (157, ("sh", (1.20, 1.06, 0.05), UP)),
        (HUSS[2] - 3, ("sh", (1.00, 0.70, -0.20), FIST)), (HUSS[2], ("sh", (0.95, 0.78, -0.12), FIST)), (FOLD, ("sh", (0.95, 0.76, -0.12), FIST)),
        (170, ("sh", (1.30, 0.20, -0.60), UP)), (174, ("sh", (1.55, 0.05, -0.15), UP)), (CATCH, ("sh", (1.56, 0.02, -0.15), UP)),
        (180, ("sh", (1.50, -0.30, -0.25), UP)), (HOME, ("stance",)), (LAST, ("stance",)),
    ],
    "L": _keep(HANDS["L"]) + [
        (48, PALMS_L), (52, ("sh", (-0.30, 1.58, 0.0), UP)), (BEAT1, ("sh", (-0.20, 1.61, 0.0), UP)), (TOES_G, ("sh", (-0.05, 1.62, 0.0), UP)),
        (62, ("sh", (-0.60, 1.40, -0.40), UP)), (64, ("sh", (-1.20, 0.90, -0.40), ang(0, 0, -140))), (68, WAVE[0]), (LETGO_G, WAVE[1]),
        (80, ("sh", (-0.70, -0.40, -1.20), ang(-60, 0, 0))), (84, ASCEND_L), (RISE, ASCEND_L), (GLORY, GLORY_L), (TAKE - 2, GLORY_L),
        (TAKE, ("sh", (-0.45, 1.25, 0.95), UP)), (106, ("sh", (-0.45, 1.35, 0.90), UP)), (108, ("sh", (-0.42, 1.50, 0.45), UP)), (TAKE + 7, PALMS_L), (BRAKE, PALMS_L), (LAND, ("sh", (-0.36, 1.55, 0.25), UP)), (130, ("sh", (-0.34, 1.56, 0.20), UP)),
        (134, ("sh", (-0.32, 1.57, 0.12), UP)), (HUSS[0], ("sh", (-0.10, 1.60, 0.0), UP)), (HUSS[0] + 3, ("sh", (-0.10, 1.60, 0.0), UP)),
        (HUSS[0] + 7, ("sh", (-0.30, 1.50, -0.20), UP)), (HUSS[1] - 3, ("pel", (-1.05, 0.30, -0.05), ang(0, 0, -100))), (HUSS[1], ("pel", (-1.05, 0.30, -0.05), ang(0, 0, -100))),
        (157, ("pel", (-1.05, 0.30, -0.05), ang(0, 0, -100))),
        (HUSS[2] - 3, ("sh", (-1.00, 0.70, -0.20), FIST)), (HUSS[2], ("sh", (-0.95, 0.78, -0.12), FIST)), (FOLD, ("sh", (-0.95, 0.76, -0.12), FIST)),
        (170, ("sh", (-0.90, -0.60, -0.60), FIST)), (174, ("pel", (-1.05, 0.30, -0.05), ang(0, 0, -100))),
        (CATCH, ("pel", (-1.05, 0.30, -0.05), ang(0, 0, -100))), (180, ("pel", (-1.10, 0.20, -0.05), ang(0, 0, -60))),
        (HOME, ("stance",)), (LAST, ("stance",)),
    ],
}
ELBOWS = {**_keep(ELBOWS), 48: (2.6, 0.6, 0.8), 64: (2.0, 0.5, 1.0), 80: (1.8, -0.6, 1.2), GLORY: (0.6, -2.4, 0.4),
          TAKE: (2.6, 0.6, 0.8), LAND: (2.6, 0.6, 0.8), HUSS[0]: (2.6, 0.6, 0.8), HUSS[1]: (2.4, 0.2, 1.0),
          HUSS[2]: (1.2, -1.6, 0.4), FOLD: (1.2, -1.6, 0.4), CATCH: (0.6, -1.6, 1.2), HOME: (1.6, -0.6, 1.5),
          LAST: (1.6, -0.6, 1.5)}

# The camera (G0: simple; the stone lift's eyes as built, one shot). Wings: about 5 ball radii each side.
EYES = {"party": {k: v for k, v in EYES["party"].items() if k <= 44}}
# The icon of the lockout holds on the centre line and widens for the wings to 55; ONE cut on 56 to the gate
# side (the sky and the party beyond, never the gate): low under the dangle, rising and coming square on to
# him at chest height for THE GLORY, falling with him, low three-quarter for the landing, his front for the
# poses; round his right in the fold to the high front for the no-look catch.
CUT = BEAT1
EYES["party"].update({50: (0.0, 11.8, -18.5), 55: (0.0, 12.2, -19.5),
                      BEAT1: (4.6, 2.5, 8.6), 64: (5.0, 2.6, 8.6), BEAT2: (4.3, 3.2, 8.6), 80: (2.5, 6.0, 8.7),
                      RISE: (1.0, 8.5, 8.75), 92: (0.3, 8.6, 8.75), GLORY: (0.0, 7.5, 8.75), TAKE: (0.0, 7.5, 8.75),
                      DIVE: (0.4, 7.2, 8.7), 118: (1.5, 5.2, 8.6), BRAKE: (2.0, 3.8, 8.6), LAND: (4.5, 3.1, 7.5), 134: (3.0, 3.4, 8.2), 140: (1.0, 3.6, 8.6),
                      HUSS[2]: (0.5, 3.4, 7.5), FOLD: (0.5, 3.4, 7.5), 170: (7.5, 9.0, 0.5), 174: (3.0, 9.2, -6.0),
                      178: (-1.8, 9.0, -5.4), 185: (-1.8, 9.1, -5.5)})
EYES["overtime"] = dict(EYES["party"])
SIZE = {0: 0.48, 12: 0.45, 33: 0.45, 41: 0.40, 44: 0.40, 56: 0.30, 72: 0.31, 96: 0.40, 110: 0.36, 127: 0.40, 166: 0.44, 185: 0.50}
LENS = {0: (28, 68), 45: (28, 74), FOLD: (28, 70), 171: (28, 58)}
ICON = (39, 55)
WING_TIP = 5.0                                            # wing tips from the ball's centre, in radii


def wings_open(f):
    return smooth(UNFURL, SPREAD, f) * (1 - smooth(FOLD, FOLD + 8, f))


_frame_points_base = frame_points


def frame_points(take, f):
    core, arms, ball = _frame_points_base(take, f)
    w = wings_open(f)
    if w > 0.05 and ("wings", f) not in _PTS:
        c, r = ball[0], R0 * take.ball.scale.x
        # (three quarters of the tip: the solver fits 4:3 at 0.74, which puts the real tips inside 16:9)
        ball = ball + [c + V(sx * 0.75 * WING_TIP * r * w, 0.6 * r * w, 0) for sx in (-1, 1)]
        if GLORY - 8 <= f <= TAKE + 2:                    # the rays above the disc need headroom
            ball = ball + [c + V(0, 2.2 * r, 0)]
        _PTS[f] = (core, arms, ball)
        _PTS[("wings", f)] = True
    return _PTS[f]


def _tidy(keys):
    """Keys in frame order; a later key for the same frame replaces an earlier one."""
    out = {}
    for frame, spec in keys:
        out[frame] = spec
    return sorted(out.items())


PELVIS = _tidy(PELVIS)
FEET = {side: _tidy(keys) for side, keys in FEET.items()}
HANDS = {side: _tidy(keys) for side, keys in HANDS.items()}



# THE GLORY's lens (90-106): a little below his chest, looking UP 13 degrees, so his head and the disc stand
# against the night sky (the house's roof sign drops below his chest); the lens wide enough for the whole
# span and the rays; locked while it is held (96-104).
GLORY_PITCH = 24.0
_camera_plan_base = camera_plan


def camera_plan(take, venue="party"):
    plan = _camera_plan_base(take, venue)
    held = {}
    for f in range(GLORY - 6, TAKE + 3):
        r = plan[f]
        core, arms, ball = frame_points(take, f)
        pts = core + arms + ball
        eye = r["eye"]
        mid = sum(core, Vector()) / len(core)
        flat = V(mid.x - eye.x, 0.0, mid.z - eye.z).normalized()
        a = math.radians(GLORY_PITCH)
        aim = eye + (flat * math.cos(a) + V(0, math.sin(a), 0)) * (mid - eye).length
        b = _basis(eye, aim)
        x0, x1, y0, y1 = _bounds(eye, b, pts)
        need = max(math.degrees(2 * math.atan(max(abs(y0), abs(y1)) / 0.86)),
                   math.degrees(2 * math.atan(max(abs(x0), abs(x1)) / (0.86 * 4 / 3))))
        held[f] = (aim, min(80.0, max(28.0, need, 72.0)))    # wide: him about 0.44 with the whole span
    lock = held[GLORY]
    for f, (aim, fov) in held.items():
        if GLORY <= f <= TAKE:
            aim, fov = lock[0], max(lock[1], max(v[1] for g, v in held.items() if GLORY <= g <= TAKE))
        w = smooth(GLORY - 6, GLORY - 1, f) * (1 - smooth(TAKE, TAKE + 2, f))
        r = plan[f]
        r["aim"] = r["aim"].lerp(aim, w)
        r["fov"] = r["fov"] + (fov - r["fov"]) * w
        _x0, _x1, c0, c1 = _bounds(r["eye"], _basis(r["eye"], r["aim"]), frame_points(take, f)[0])
        r["size"] = (c1 - c0) / (2 * math.tan(math.radians(r["fov"]) / 2))
    return plan
