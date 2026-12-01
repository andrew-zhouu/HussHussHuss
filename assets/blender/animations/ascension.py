"""ASCENSION, "THE MIRROR BALL": the choreography, as keyframes on the R15 proxy rig (move 8).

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

NAME = "Ascension"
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
    return 360.0


def axis(f):
    """The ball's vertical line, root space (his space turns about it)."""
    return Vector((0.0, 0.0, DRIFT_Z * smooth(110, 158, f)))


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
                         29: (0.3, 3.3, -1.55), 31: (1.0, 4.6, -1.3), SHOULDER: (1.9, 5.5, 0.7)}, f))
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
    return p + V(0.0, 3.2 * math.sin(math.pi * min(1.0, u)), 0.0)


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
    (LOCK, ("abs", (0.0, 1.38, 0.10))), (42, ("abs", (0.0, 1.55, 0.08))),
    (44, ("abs", (0.0, 2.10, 0.05))), (46, ("abs", (0.0, 2.20, 0.05))),
    (48, ("abs", (0.0, 2.38, 0.05))), (TOES, ("abs", (-0.10, 2.80, 0.06))),
    (52, ("abs", (-0.35, 3.15, 0.06))),
    (HANG0, ("hang", (-0.60, -3.06, 0.05))), (62, ("hang", (-0.62, -3.06, 0.10))),
    (HANG1, ("hang", (-0.58, -3.06, 0.05))),
    (73, ("hang", (-0.40, -2.95, -0.70))),                    # the back-swing: legs forward first
    (75, ("abs", (0.0, 10.6, 2.30))),                         # round under the near side
    (77, ("abs", (0.0, TOP_C - 0.2, 3.05))),                  # up its side, chest to the ball
    (BELLY, ("abs", (0.0, TOP_C + 2.25 + 0.55, 0.95))),       # belly over the top
    (81, ("top", (0.0, 0.70, 0.60))), (CROUCH, ("top", (0.0, 0.95, 0.40))),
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
    (138, ("top", (0.0, 2.05, 0.0))), (143, ("top", (0.0, 1.70, 0.0))),
    (LAND[2], ("top", (0.0, 1.02, 0.0))), (149, ("top", (0.0, 0.88, 0.0))),
    (151, ("top", (0.0, 1.20, 0.0))), (154, ("top", (0.0, 2.0, 0.0))),
    (157, ("top", (0.0, 1.05, 0.0))), (LAND[3], ("top", (0.0, 0.62, -0.30))),
    (163, ("top", (0.0, 0.56, -0.30))), (SLIDE0, ("top", (0.0, 0.60, -0.32))),
    (167, ("top", (0.0, 0.55, -0.95))),
    (168, ("root", (0.0, 3.0, 0.3))), (170, ("root", (0.0, 2.05, 0.05))),
    (SLIDE1, ("root", (0.0, 1.70, 0.02))), (173, ("root", (-0.18, 1.95, 0.0))),
    (175, ("root", (-0.32, 2.05, 0.0))), (CATCH, ("root", (-0.32, 2.04, 0.0))),
    (180, ("root", (-0.22, 1.98, 0.0))), (HOME, ("root", (0.0, STAND_Y, 0.0))),
    (LAST, ("root", (0.0, STAND_Y, 0.0))),
]

HIPS = {0: (0, 0, 0), 6: (0, 0, 0), 10: (4, 0, 0), 12: (-25, 0, 0), 13: (-33, 0, 0), 15: (-34, 0, 0), 20: (-36, 0, 0),
        LAP: (-14, 0, 0), 27: (-8, 0, 0), 30: (-10, 4, 4), SHOULDER: (-6, 6, 5), 35: (-4, 4, 8),
        37: (-6, 2, 6), 38: (-8, 0, 2), 39: (2, 0, 0), LOCK: (2, 0, 0), 44: (0, 0, 0), 48: (2, 0, 0),
        TOES: (4, 0, -2), 52: (2, 0, -6), HANG0: (0, 0, -6), 62: (-4, 0, -9), HANG1: (0, 0, -6),
        73: (18, 0, -4), 75: (-10, 0, 0), 77: (-25, 0, 0), BELLY: (-82, 0, 4), 81: (-60, 0, 0), CROUCH: (-40, 0, 0),
        86: (-4, 0, 0), 87: (0, 6, 10), 89: (0, -5, -8), 90: (0, 0, 0), 94: (-18, 0, 0), CALL1: (-24, 0, 0),
        JUMP_OFF: (4, 0, 0), APEX_J: (10, 0, 0), 104: (0, 0, 0), TOUCH: (-14, 0, 0), IMPACT: (-50, 0, 0),
        110: (-52, 0, 0), 114: (-8, 0, 0), 119: (2, 0, 0), 125: (0, 0, 0), 127: (-14, 0, 0),
        LAND[1]: (-32, 0, 0), 131: (-36, 0, 0), 134: (-12, 0, 0), 138: (2, 0, 0), 142: (-4, -40, 0),
        LAND[2]: (-14, -72, 0), 149: (-16, -74, 0), 151: (-10, -60, 0), 154: (0, -10, 0), 157: (-8, 0, 0),
        LAND[3]: (-4, 0, 0), SLIDE0: (-4, 0, 0), 168: (-14, 0, 0), 170: (-6, 0, 0), SLIDE1: (-14, 0, 0),
        173: (-2, -4, -2), 175: (0, -6, -5), CATCH: (0, -6, -5), HOME: (0, 0, 0), LAST: (0, 0, 0)}
CHEST = {0: STANCE["chest"], 6: (-7, 0, 0), 10: (-5, 0, 0), 15: (0, 0, 0), 20: (2, 0, 0), LAP: (-6, 0, 0),
         27: (-4, 0, 0), SHOULDER: (-6, 4, 6), 35: (-6, 6, 6), 38: (-6, 0, 2), 39: (2, 0, 0), LOCK: (-2, 0, 0),
         44: (0, 0, 0), TOES: (-4, 0, 0), HANG0: (4, 0, -6), HANG1: (4, 0, -6), 73: (8, 0, 0), 76: (-10, 0, 0),
         BELLY: (-12, 0, 0), CROUCH: (-10, 0, 0), 86: (-2, 0, 0), 87: (-4, -6, -24), 89: (-4, 6, 18),
         90: (0, 0, 0), 94: (10, 0, 0), CALL1: (12, 0, 0), JUMP_OFF: (0, 0, 0), APEX_J: (-6, 0, 0),
         TOUCH: (0, 0, 0), IMPACT: (6, 0, 0), 110: (6, 0, 0), 119: (2, 0, 0), 127: (-2, 0, 0),
         LAND[1]: (2, 0, 0), 138: (4, 0, 0), LAND[2]: (-4, -12, 0), 151: (-2, -8, 0), 154: (2, 0, 0),
         157: (0, 0, 0), LAND[3]: (-2, 0, 0), SLIDE0: (-2, 0, 0), SLIDE1: (-8, 0, 0), 175: (0, 4, 6),
         CATCH: (0, 4, 6), HOME: STANCE["chest"], LAST: STANCE["chest"]}
HEAD = {0: STANCE["head"], 6: (-30, 0, 0), 10: (-32, 0, 0), 12: (-10, 0, 0), 15: (40, 0, 0), 20: (46, 0, 0),
        LAP: (34, 0, 0), 27: (24, 0, 0), SHOULDER: (14, -24, 16), 35: (8, -20, 18), 38: (6, -18, 16), 39: (4, -14, 12), 40: (6, 0, 0),
        LOCK: (-6, 0, 0), 44: (-2, 0, 0), 48: (-26, 0, 0), TOES: (-40, 0, 0), 52: (-32, 0, 0),
        HANG0: (-10, 0, 4), 62: (14, 0, 4), HANG1: (14, 0, 4), 73: (0, 0, 0), 76: (40, 0, 0), BELLY: (58, 0, 0),
        CROUCH: (35, 0, 0), 86: (6, 0, 0), 87: (8, 4, 14), 89: (8, -4, -12), 90: (4, 0, 0), 94: (16, 0, 0),
        CALL1: (28, 0, 0), JUMP_OFF: (14, 0, 0), APEX_J: (6, 0, 0), TOUCH: (20, 0, 0), IMPACT: (40, 0, 0),
        110: (36, 0, 0), 119: (16, 0, 0), 127: (10, 0, 0), LAND[1]: (30, 0, 0), 134: (16, 0, 0),
        LAND[2]: (12, 40, 0), 151: (10, 30, 0), 154: (10, 0, 0), LAND[3]: (0, 0, 0), 163: (4, 6, 6),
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
        (40, ("toe", 0.80, 1.00, -40, -8, 0.30)), (LOCK, ("toe", 0.55, 1.95, -52, -6, 0)),
        (42, ("toe", 0.55, 1.95, -52, -6, 0)), (44, ("floor", 0.45, 0.10, -4, 0)), (45, ("floor", 0.45, 0.10, -4, 0)),
        (46, ("toe", 0.45, -0.40, -22, -4, 0)), (48, ("toe", 0.45, -0.40, -45, -4, 0)),
        (TOES, ("pel", (0.45, -2.12, 0.05), (-55, 0, 0))), (51, ("pel", (0.45, -1.40, -0.55), (-20, 0, 0))),
        (53, ("pel", (0.45, -2.05, 0.15), (-45, 0, 0))), (55, ("pel", (0.45, -1.45, -0.50), (-20, 0, 0))),
        (57, DANGLE_R), (62, ("pel", (0.55, -2.00, 0.45), (-40, 0, 0))), (HANG1, DANGLE_R),
        (73, ("pel", (0.40, -1.75, -0.95), (-10, 0, 0))), (75, ("pel", (0.40, -1.95, 0.20), (-40, 0, 0))), (77, ("pel", (0.40, -1.90, 0.45), (-50, 0, 0))),
        (BELLY, ("pel", (0.40, -1.75, 0.90), (-70, 0, 0))), (81, ("ball", 0.60, 0.70, -6, 0)),
        (CROUCH, ("ball", 0.58, 0.15, -8, 0)), (86, ("ball", 0.55, 0.05, -6, 0)), (88, ("ball", 0.55, 0.05, -6, 0)),
        (90, ("ball", 0.55, 0.05, -6, 0)), (92, ("ball", 0.92, -0.05, -24, 0)), (CALL1, ("ball", 0.92, -0.05, -24, 0)),
        (JUMP_OFF, ("ball", 0.70, 0.0, -14, 0, 0.25)), (APEX_J, ("pel", (0.48, -0.95, -0.75), (10, 0, 0))),
        (104, ("pel", (0.60, -1.85, -0.10), (-10, 0, 0))), (TOUCH, ("ball", 0.95, 0.05, -24, 0)),
        (IMPACT, ("ball", 1.00, 0.05, -26, 0)), (114, ("ball", 0.85, 0.02, -20, 0)), (119, ("ball", 0.62, 0.0, -10, 0)),
        (125, ("ball", 0.70, 0.0, -14, 0)), (LAND[1], ("ball", 1.05, 0.05, -28, 0)), (133, ("ball", 1.0, 0.05, -26, 0)),
        (138, ("ball", 0.62, 0.0, -10, 0)), (142, ("ball", 0.40, 0.55, -70, 0)), (LAND[2], ("ball", 0.25, 0.95, -82, 0)),
        (151, ("ball", 0.25, 0.95, -82, 0)), (154, ("ball", 0.55, 0.10, -10, 0)), (157, ("ball", 0.60, 0.0, -10, 0, 0.1)),
        (159, ("pel", (0.45, -0.85, -1.40), (10, 0, 0))), (LAND[3], ("pel", (0.45, -1.30, -1.75), (-20, 0, 0))),
        (SLIDE0, ("pel", (0.45, -1.30, -1.75), (-20, 0, 0))), (168, ("root", (0.55, 1.0, -0.35), (0, -6, 0))),
        (170, ("root", (0.55, 0.0, -0.05), (0, -6, 0))), (SLIDE1, ("root", (0.62, 0.0, 0.0), (0, -8, 0))),
        (175, ("root", (0.95, 0.0, -0.25), (0, -20, 0))), (CATCH, ("root", (0.95, 0.0, -0.25), (0, -20, 0))),
        (181, ("root", (FOOT_X, 0.0, 0.0), (0, 0, 0))), (LAST, ("root", (FOOT_X, 0.0, 0.0), (0, 0, 0))),
    ],
    "L": [
        (0, ("floor", -FOOT_X, 0.0, 0, 0)), (6, ("floor", -0.40, 0.0, 4, 0)), (12, ("floor", -0.40, 0.0, 4, 0)),
        (13, ("floor", -1.10, 0.05, 14, 0.35)), (14, ("floor", -1.85, 0.10, 28, 0)),
        (27, ("floor", -1.85, 0.10, 28, 0)), (30, ("floor", -1.50, -0.05, 24, 0)), (SHOULDER, ("floor", -1.45, -0.10, 22, 0)),
        (34, ("floor", -1.55, -0.30, 22, 0.40)), (36, ("floor", -1.75, -0.55, 24, 0)), (37, ("floor", -1.75, -0.55, 24, 0)),
        (39, ("floor", -1.10, -0.60, 14, 0.15)), (LOCK, ("floor", -0.60, -1.05, 8, 0)),
        (42, ("floor", -0.50, -0.35, 6, 0)), (44, ("floor", -0.45, 0.10, 4, 0)), (45, ("floor", -0.45, 0.10, 4, 0)),
        (46, ("toe", -0.45, -0.40, -22, 4, 0)), (48, ("toe", -0.45, -0.40, -45, 4, 0)),
        (TOES, ("pel", (-0.45, -2.12, 0.05), (-55, 0, 0))), (51, ("pel", (-0.45, -2.05, 0.15), (-45, 0, 0))),
        (53, ("pel", (-0.45, -1.40, -0.55), (-20, 0, 0))), (55, ("pel", (-0.45, -2.05, 0.15), (-45, 0, 0))),
        (57, ("pel", (-0.45, -1.45, -0.50), (-20, 0, 0))), (59, DANGLE_L), (64, ("pel", (-0.50, -1.92, 0.55), (-45, 0, 0))),
        (HANG1, DANGLE_L), (73, ("pel", (-0.40, -1.70, -1.05), (-10, 0, 0))),
        (75, ("pel", (-0.40, -1.95, 0.30), (-40, 0, 0))), (77, ("pel", (-0.40, -1.20, -0.60), (-20, 0, 0))), (BELLY, ("pel", (-0.40, -1.20, 1.25), (-70, 0, 0))),
        (81, ("ball", -0.55, 0.90, 6, 0)), (CROUCH, ("ball", -0.58, 0.15, 8, 0)), (86, ("ball", -0.55, 0.05, 6, 0)),
        (87, ("ball", -0.55, 0.05, 6, 0)), (88, ("ball", -0.62, 0.05, 6, 16, 0.12)), (89, ("ball", -0.55, 0.05, 6, 0)),
        (90, ("ball", -0.55, 0.05, 6, 0)), (92, ("ball", -0.92, -0.05, 24, 0)), (CALL1, ("ball", -0.92, -0.05, 24, 0)),
        (JUMP_OFF, ("ball", -0.70, 0.0, 14, 0, 0.25)), (APEX_J, ("pel", (-0.48, -0.95, -0.75), (10, 0, 0))),
        (104, ("pel", (-0.60, -1.85, -0.10), (-10, 0, 0))), (TOUCH, ("ball", -0.95, 0.05, 24, 0)),
        (IMPACT, ("ball", -1.00, 0.05, 26, 0)), (114, ("ball", -0.85, 0.02, 20, 0)), (119, ("ball", -0.62, 0.0, 10, 0)),
        (125, ("ball", -0.70, 0.0, 14, 0)), (LAND[1], ("ball", -1.05, 0.05, 28, 0)), (133, ("ball", -1.0, 0.05, 26, 0)),
        (138, ("ball", -0.62, 0.0, 10, 0)), (142, ("ball", -0.40, -0.55, -70, 0)), (LAND[2], ("ball", -0.25, -0.95, -82, 0)),
        (151, ("ball", -0.25, -0.95, -82, 0)), (154, ("ball", -0.55, 0.10, 10, 0)), (157, ("ball", -0.60, 0.0, 10, 0, 0.1)),
        (159, ("pel", (-0.45, -0.85, -1.40), (10, 0, 0))), (LAND[3], ("pel", (-0.45, -1.30, -1.75), (-20, 0, 0))),
        (SLIDE0, ("pel", (-0.45, -1.30, -1.75), (-20, 0, 0))), (168, ("root", (-0.55, 1.0, -0.35), (0, 6, 0))),
        (170, ("root", (-0.55, 0.0, -0.05), (0, 6, 0))), (SLIDE1, ("root", (-0.62, 0.0, 0.0), (0, 8, 0))),
        (175, ("root", (-0.45, 0.0, 0.05), (0, 6, 0))), (CATCH, ("root", (-0.45, 0.0, 0.05), (0, 6, 0))),
        (181, ("root", (-FOOT_X, 0.0, 0.0), (0, 0, 0))), (LAST, ("root", (-FOOT_X, 0.0, 0.0), (0, 0, 0))),
    ],
}

# Knee poles, his space, from the pelvis (forward = -z).
KNEES = {0: (0.5, -1.0, -3.0), 12: (1.4, -1.0, -3.0), 15: (3.2, -1.0, -2.2), 27: (3.2, -1.0, -2.2),
         SHOULDER: (2.2, -1.0, -3.0), 39: (1.0, -1.0, -3.0), 44: (0.5, -1.0, -3.0), HANG1: (0.6, -1.0, -3.0),
         CROUCH: (1.5, -1.0, -3.0), 90: (0.8, -1.0, -3.0), 94: (2.8, -1.0, -2.6), CALL1: (2.8, -1.0, -2.6),
         APEX_J: (0.6, 0.0, -3.0), TOUCH: (2.6, -1.0, -2.6), IMPACT: (3.2, -1.0, -2.4), 119: (1.2, -1.0, -3.0),
         LAND[1]: (3.4, -1.0, -2.2), 138: (1.2, -1.0, -3.0), LAND[2]: (3.0, -1.0, 0.0), 151: (3.0, -1.0, 0.0),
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
        (SHOULDER, ("ball", (0.0, -0.72, -0.69), (0, 1, 0))), (37, ("ball", (0.0, -0.72, -0.69), (0, 1, 0))),
        (39, ("sh", (0.40, 1.50, 0.05), UP)), (LOCK, ("sh", (0.30, 1.58, 0.0), UP)), (48, ("sh", (0.25, 1.60, 0.0), UP)),
        (52, ("sh", (0.10, 1.62, 0.0), UP)), (HANG0, ("ball", (0.0, -1.0, 0.0), (0, 0, -1))),
        (HANG1, ("ball", (0.0, -1.0, 0.0), (0, 0, -1))), (LETGO - 1, ("ball", (0.0, -1.0, 0.0), (0, 0, -1))),
        (74, ("ball", (0.30, -0.10, 0.95), (0, 1, 0))), (77, ("ball", (0.40, 0.85, 0.35), (0, 0, -1))),
        (BELLY, ("ball", (0.45, 0.75, -0.48), (0, 0, -1))), (CROUCH, ("ball", (0.42, 0.88, -0.22), (0, 0, -1))),
        (85, ("sh", (0.70, 0.30, -0.90), FIST)), (86, ("sh", (1.50, 0.30, 0.0), FIST)), (87, ("sh", (0.80, 1.35, 0.0), FIST)),
        (88, ("sh", (-0.30, 1.40, -0.50), FIST)), (89, ("sh", (1.40, -0.30, -0.50), FIST)), (90, ("sh", (1.45, 0.20, -0.20), FIST)),
        (92, ("sh", (1.00, -1.10, -0.65), UP)), (CALL1, ("sh", (1.15, 0.25, -0.95), UP)),
        (JUMP_OFF, ("sh", (0.70, 1.20, -0.70), FIST)), (APEX_J, ("sh", (0.25, 1.55, -0.20), FIST)),
        (104, ("sh", (0.70, 1.30, 0.20), FIST)), (TOUCH, ("sh", (0.60, 0.80, 1.10), FIST)),
        (IMPACT, ("sh", (0.45, 0.70, 1.40), FIST)), (110, ("sh", (0.45, 0.60, 1.42), FIST)),
        (114, ("sh", (1.25, 0.60, -0.30), FIST)), (119, ("sh", (1.25, 0.95, 0.0), FIST)), (125, ("sh", (1.30, 0.70, 0.0), FIST)),
        (127, ("sh", (1.10, -0.40, -0.70), FIST)), (LAND[1], ("sh", (0.80, -1.33, -0.38), FIST)),
        (132, ("sh", (0.80, -1.35, -0.28), FIST)), (135, ("sh", (1.00, 0.90, 0.0), FIST)), (138, ("sh", (0.85, 1.35, 0.0), FIST)),
        (142, ("sh", (1.30, 0.50, 0.4), FIST)), (LAND[2], ("sh", (1.45, -0.20, 0.45), FIST)), (151, ("sh", (1.45, -0.15, 0.45), FIST)),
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
        (39, ("sh", (-0.40, 1.50, 0.05), UP)), (LOCK, ("sh", (-0.30, 1.58, 0.0), UP)), (48, ("sh", (-0.25, 1.60, 0.0), UP)),
        (51, ("sh", (-0.20, 1.60, 0.0), UP)), (HANG0, ("sh", (-1.20, 0.90, -0.40), ang(0, 0, -140))),
        (58, WAVE[0]), (61, WAVE[1]), (64, WAVE[0]), (67, WAVE[1]), (HANG1, WAVE[0]),
        (73, ("sh", (-1.00, 1.10, -0.60), FIST)), (75, ("ball", (-0.30, 0.20, 0.93), (0, 1, 0))), (77, ("ball", (-0.40, 0.85, 0.35), (0, 0, -1))),
        (BELLY, ("ball", (-0.45, 0.75, -0.48), (0, 0, -1))), (CROUCH, ("ball", (-0.42, 0.88, -0.22), (0, 0, -1))),
        (85, ("sh", (-0.70, 0.30, -0.90), FIST)), (86, ("sh", (-1.50, 0.30, 0.0), FIST)), (87, ("sh", (-1.45, -0.40, 0.2), FIST)),
        (88, ("sh", (-1.40, 0.60, 0.0), FIST)), (89, ("sh", (-0.60, 1.35, 0.2), FIST)), (90, ("sh", (-1.45, 0.20, -0.20), FIST)),
        (92, ("sh", (-1.00, -1.10, -0.65), UP)), (CALL1, ("sh", (-1.15, 0.25, -0.95), UP)),
        (JUMP_OFF, ("sh", (-0.70, 1.20, -0.70), FIST)), (APEX_J, ("sh", (-0.25, 1.55, -0.20), FIST)),
        (104, ("sh", (-0.80, 1.00, -0.60), FIST)), (TOUCH, ("sh", (-0.70, 0.10, -1.30), FIST)),
        (107, ("ball", (-0.22, 0.95, -0.22), (0, 0, -1))),
        (IMPACT, ("ball", (-0.20, 0.96, -0.20), (0, 0, -1))), (111, ("ball", (-0.20, 0.96, -0.20), (0, 0, -1))),
        (114, ("sh", (-1.25, 0.60, -0.30), FIST)), (119, ("sh", (-1.25, 0.95, 0.0), FIST)), (125, ("sh", (-1.30, 0.70, 0.0), FIST)),
        (127, ("sh", (-1.10, -0.40, -0.70), FIST)), (LAND[1], ("sh", (-0.80, -1.33, -0.38), FIST)),
        (132, ("sh", (-0.80, -1.35, -0.28), FIST)), (135, ("sh", (-1.00, 0.90, 0.0), FIST)), (138, ("sh", (-0.85, 1.35, 0.0), FIST)),
        (142, ("sh", (-1.30, 0.50, -0.4), FIST)), (LAND[2], ("sh", (-1.30, 0.35, -0.65), FIST)), (151, ("sh", (-1.30, 0.40, -0.65), FIST)),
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


ON_SHOULDER = V(1.90, 2.65, 0.40)                         # the ball's centre in the chest's space, from its middle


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

    # Holds: the right hand from the start to the climb, and again from the catch.
    take.ball_hold(0, "R", 1)
    take.ball_hold(LETGO - 1, "R", 1, hold=False)
    take.ball_hold(LETGO + 2, "R", 0)
    take.ball_hold(CATCH, "R", 1)
    # Under his soles from the crouch on top to the sit, apart from the jump.
    take.ball_under(0, 0)
    take.ball_under(81, 0, hold=False)
    take.ball_under(ONTOP, 1)
    take.ball_under(CALL1, 1, hold=False)
    take.ball_under(JUMP_OFF + 1, 0)
    take.ball_under(104, 0, hold=False)
    take.ball_under(TOUCH, 1)
    take.ball_under(157, 1, hold=False)
    take.ball_under(159, 0)

    for f in range(0, LAST + 1):
        c = MEMO[f]["centre"]
        take.ball_at(f, *c)
        held = f < LETGO + 2 or f >= CATCH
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
