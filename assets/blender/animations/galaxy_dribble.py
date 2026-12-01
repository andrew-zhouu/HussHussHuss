"""GALAXY DRIBBLE, "FIRST LIGHT" (move 7): a dribble that leaves a star at every bounce, until the ball
stops dead in the air and he goes round it; then one two-handed throw lights a galaxy.

    blender --background --python tools/blender/make.py -- galaxy_dribble

5.4 s at 30 fps (frames 0..161). The brief: review/showoff-advanced/production/BRIEF_GALAXY.md.

    0   -  9    LIGHTS DOWN    he turns from the crowd toward the lens, the left hand presses the lights down
    10  -  40   THREE STARS    floor contacts 14, 25, 38, a lunar lope, each bounce higher and slower
    46          THE STOP       the third bounce stops dead part-way up its rise, at C
    47  -  53   THE MISS       his hand pats air where the ball should come down, he looks at it, then up
    54  -  57   crouch, jump   under the ball
    58  -  61   THE HANG       both hands on the ball; it does not give
    62  -  87   GIANT SWING    long and straight round the ball in the plane that faces the lens
    88  -  94   HANDSTAND      on top of the ball, two straight arms
    95  -  100  tip off        the ball moves for the first time: it comes with him; he lands, arched
    101 - 102   FIRST LIGHT    a two-handed throw into the stage (impact 102)
    103 - 118   MOON LANDING   pushed up and back, sinks slowly, takes the ball out of the air
    122,135,148 ORION'S BELT   three hard pounds (huss1..3)
    151 - 161   PRESENTATION   the bow, the turn back to the crowd, the stance from 159

How it is built
    Every frame is a body pose in HIS OWN space (x his right, y up, z behind him, the pelvis at rest at
    PELVIS_REST) and one rigid placement of it in root space: root = T + R @ body. On the floor R is a
    turn about the vertical; round the ball R = Ry(SWING_YAW) @ Rx(phi) and T keeps the ball's place in
    his body (B_GRIP) on the still point C. The pelvis, the hips joint, every IK control and every pole
    go through the placement; the FK joints above the hips (chest, head) need nothing.
    All four limbs are IK. Keyed on every frame, linear.
"""
import importlib
import math

import bpy
from mathutils import Matrix, Quaternion, Vector

import huss_anim
import huss_rig

NAME = "GalaxyDribble"
FPS = 30
LAST = 161
VENUES = ("party", "overtime")

EVENTS = {"takeoff": 10, "star1": 14, "star2": 25, "star3": 38, "stop": 46, "miss": 48, "lookup": 52, "grab": 58,
          "swing": 62, "handstand": 88, "release": 95, "throw": 101, "impact": 102, "catch": 118,
          "huss1": 122, "huss2": 135, "huss3": 148, "bow": 153}

BALL_R = huss_rig.BALL_RADIUS
PELVIS_REST = Vector((0.0, 2.1924, 0.0))
FOOT_X = 0.4979
STANCE = {"hips_y": -0.157, "chest": (-17, 0, 0), "head": (14, 0, 0),
          "shoulder.R": (20, 0, 7), "elbow.R": 49, "shoulder.L": (49, 0, -9), "elbow.L": 83}

C = Vector((-0.6, 7.0, 1.6))          # THE STOP: where the ball stands still, root space
GROUND_YAW = -145.0                    # facing the lens three-quarters (yaw + = turned to his left)
SWING_YAW = -194.0                     # in profile to the lens: his left-right axis is the line of sight
STOP, GRAB, SWING0, HAND0, HAND1, RELEASE, THROW, IMPACT = 46, 58, 62, 88, 94, 95, 101, 102
PHI_TOP = 537.0                        # 1.5 turns, 3 degrees short of an exact half turn (the engine's rule)

# The grip on the still ball, his own space, arms straight overhead: the hands' inside faces on the
# ball's sides a little below its centre, so the ball clears his head.
B_GRIP = Vector((0.0, 6.27, -0.22))
W_GRIP = {"R": Vector((1.21, 5.65, -0.22)), "L": Vector((-1.21, 5.65, -0.22))}
HAND_UP = (180.0, 0.0, 0.0)
FEET_LONG = {"R": (0.42, 0.15, 0.20), "L": (-0.42, 0.15, 0.20)}   # pointed toes, legs long
POINT = -55.0

# The dribble's contacts, his space (the third one is under C by construction: T0)
CONTACT = {14: Vector((1.45, BALL_R, -0.55)), 25: Vector((1.45, BALL_R, -0.55)), 38: Vector((1.45, BALL_R, -0.55))}


def smooth(a, b, x):
    t = min(1.0, max(0.0, (x - a) / (b - a)))
    return t * t * (3 - 2 * t)


def yaw_m(deg):
    return Matrix.Rotation(math.radians(deg), 3, "Y")


def pitch_m(deg):
    return Matrix.Rotation(math.radians(deg), 3, "X")


def _vec(v):
    return Vector(v) if not isinstance(v, (int, float)) else v


def keyed(table, f):
    """A value from {frame: value} by a cubic through the keys (Catmull-Rom, uneven spacing); floats,
    tuples and Vectors. Outside the keys it holds the end values. A key repeated on two frames holds."""
    ks = sorted(table)
    if f <= ks[0]:
        return _vec(table[ks[0]])
    if f >= ks[-1]:
        return _vec(table[ks[-1]])
    i = max(j for j in range(len(ks)) if ks[j] <= f)
    if ks[i] == f:
        return _vec(table[ks[i]])
    k0, k1 = ks[i], ks[i + 1]
    km, k2 = ks[max(i - 1, 0)], ks[min(i + 2, len(ks) - 1)]
    p0, p1 = _vec(table[k0]), _vec(table[k1])
    pm, p2 = _vec(table[km]), _vec(table[k2])
    is_num = isinstance(p0, (int, float))
    if not is_num:
        p0, p1, pm, p2 = Vector(p0), Vector(p1), Vector(pm), Vector(p2)
    h = k1 - k0
    m0 = (p1 - pm) / (k1 - km) * h if k1 != km else (p1 - p0) * 0
    m1 = (p2 - p0) / (k2 - k0) * h if k2 != k0 else (p1 - p0) * 0
    # a held segment (equal ends) stays flat
    if (p1 - p0 if is_num else (p1 - p0).length) == 0:
        return p0
    t = (f - k0) / h
    t2, t3 = t * t, t * t * t
    return (2 * t3 - 3 * t2 + 1) * p0 + (t3 - 2 * t2 + t) * m0 + (-2 * t3 + 3 * t2) * p1 + (t3 - t2) * m1


# ======================================================================================================
# THE BALL
# ======================================================================================================
G_LOW = 6.25 / 80.0                     # the third bounce's gravity, studs a frame squared (its apex would be 52)


def dribble_y(f):
    """The ball's height 9..46 (free)."""
    if f <= 14:
        return 3.05 - (3.05 - BALL_R) * ((f - 9) / 5.0) ** 1.7
    if f <= 20:
        return BALL_R + 2.95 * (1 - (1 - (f - 14) / 6.0) ** 2)
    if f <= 25:
        return 3.7 - 2.95 * ((f - 20) / 5.0) ** 1.8
    if f <= 32:
        return BALL_R + 3.6 * (1 - (1 - (f - 25) / 7.0) ** 2)
    if f <= 38:
        return 4.35 - 3.6 * ((f - 32) / 6.0) ** 1.8
    if f <= STOP:
        apex = C.y + 0.5 * G_LOW * (52 - STOP) ** 2
        return apex - 0.5 * G_LOW * (f - 52) ** 2
    return C.y


def dribble_xz(f):
    """The ball's place on the floor plane, his space, 9..46."""
    if f <= 14:
        return CONTACT[14]
    if f <= 25:
        return CONTACT[14].lerp(CONTACT[25], smooth(18, 22, f))
    return CONTACT[25]


# ======================================================================================================
# THE SWING: angle by frame, slowest at the top, fastest at the bottom
# ======================================================================================================
def _phi_table():
    def w(p):
        base = 0.42 + 0.58 * (1 + math.cos(math.radians(p))) / 2
        ramp_in = math.sqrt(min(1.0, (p - PHI0 + 1.0) / 60.0))
        ramp_out = math.sqrt(min(1.0, (PHI_TOP - p + 1.5) / 80.0))
        return base * ramp_in * ramp_out
    steps = 5370
    ts, acc = [0.0], 0.0
    ps = [PHI0 + (PHI_TOP - PHI0) * i / steps for i in range(steps + 1)]
    for a, b in zip(ps, ps[1:]):
        acc += (b - a) / w((a + b) / 2)
        ts.append(acc)
    span = HAND0 - SWING0
    out = {}
    j = 0
    for f in range(SWING0, HAND0 + 1):
        target = acc * (f - SWING0) / span
        while j < len(ts) - 2 and ts[j + 1] < target:
            j += 1
        u = (target - ts[j]) / max(1e-12, ts[j + 1] - ts[j])
        out[f] = ps[j] + (ps[j + 1] - ps[j]) * min(1.0, max(0.0, u))
    return out


HANG_PHI = {58: 0.0, 59: -2.5, 60: -6.0, 61: -9.0, 62: -10.0}
PHI0 = -10.0
PHI = _phi_table()
TIP_PHI = {94: PHI_TOP, 95: PHI_TOP + 4, 96: 556, 97: 590, 98: 640, 99: 690, 100: 722}
HAND_WOBBLE = {88: 0.0, 89: 0.6, 90: 0.9, 91: 0.5, 92: -0.3, 93: -0.6, 94: 0.0}


def phi(f):
    if GRAB <= f < SWING0:
        return HANG_PHI[f]
    if SWING0 <= f <= HAND0:
        return PHI[f]
    if HAND0 < f <= HAND1:
        return PHI_TOP + HAND_WOBBLE[f]
    if HAND1 < f <= 100:
        return TIP_PHI[f]
    return None


def swing_R(p):
    return yaw_m(SWING_YAW) @ pitch_m(p)


def swing_T(p):
    return C - swing_R(p) @ B_GRIP


# ======================================================================================================
# THE BODY, his own space
# ======================================================================================================
class Pose:
    def __init__(self):
        self.R = Matrix.Identity(3)
        self.T = Vector((0, 0, 0))
        self.pelvis = Vector((0, STANCE["hips_y"], 0))
        self.lean = (0.0, 0.0, 0.0)
        self.chest, self.head = STANCE["chest"], STANCE["head"]
        self.feet = {"R": (Vector((FOOT_X, 0, 0)), (0.0, 0.0, 0.0)), "L": (Vector((-FOOT_X, 0, 0)), (0.0, 0.0, 0.0))}
        self.wrists = {}
        self.hands = {}
        self.poles = {"pole_knee.R": Vector((1.1, 1.272, -3.0)), "pole_knee.L": Vector((-1.1, 1.272, -3.0)),
                      "pole_elbow.R": Vector((1.6, 3.4, 3.0)), "pole_elbow.L": Vector((-1.6, 3.4, 3.0))}

    def point(self, p):
        return self.T + self.R @ Vector(p)


def ground_T(f):
    """Where his own space sits on the floor (x, z), 0..161, outside the swing."""
    r0 = yaw_m(GROUND_YAW)
    t0 = Vector((C.x, 0, C.z)) - r0 @ Vector((CONTACT[38].x, 0, CONTACT[38].z))
    th = swing_T(0.0)
    th = Vector((th.x, 0, th.z))
    if f <= 9:
        return t0 * smooth(0, 9, f)
    if f <= 53:
        return t0
    if f <= 57:
        return t0.lerp(th, smooth(53, 56, f))
    return th


def ground_yaw(f):
    if f <= 9:
        return GROUND_YAW * smooth(0.5, 8.5, f)
    if f <= 53:
        return GROUND_YAW
    if f <= 57:
        return GROUND_YAW + (SWING_YAW - GROUND_YAW) * smooth(53, 56, f)
    if f <= 118:
        return SWING_YAW + (-125.0 - SWING_YAW) * smooth(104, 116, f)
    if f <= 152:
        return -125.0
    return -125.0 * (1 - smooth(152, 158.5, f))


# Body tables for the floor frames (his own space). Wrists None = the stance's.
PELVIS = {0: (0, -0.157, 0), 2: (0, -0.3, 0), 4: (0, 0.15, 0), 6: (0, 0.1, 0), 8: (0, -0.3, 0), 10: (0, -0.2, 0),
          14: (0, -0.42, 0.05), 19: (0, 0.0, 0), 25: (0, -0.48, 0.05), 31: (0, 0.05, 0), 38: (0.05, -0.55, 0.08),
          42: (0.05, -0.4, 0.05), 46: (0, -0.3, 0), 47: (0, -0.3, 0), 48: (0, -0.4, 0), 50: (0, -0.33, 0), 52: (0, -0.2, 0.05),
          53: (0, -0.22, 0.05), 54: (0, 0.0, 0), 55: (0, -0.85, 0.05), 56: (0, -1.0, 0.1), 57: (0, 0.22, 0)}
LEAN = {0: (0, 0, 0), 10: (0, 0, 0), 14: (-6, 0, 0), 19: (0, 0, 0), 25: (-6, 0, 0), 31: (0, 0, 0), 38: (-10, 0, 0),
        46: (-4, 0, 0), 52: (3, 0, 0), 53: (4, 0, 0), 54: (0, 0, 0), 55: (-24, 0, 0), 56: (-30, 0, 0), 57: (6, 0, 0)}
CHEST = {0: STANCE["chest"], 3: (-8, 0, 0), 6: (-14, 8, 0), 10: (-15, 0, 0), 14: (-22, 0, 0), 19: (-12, 0, 0), 25: (-22, 0, 0),
         31: (-10, 0, 0), 38: (-28, 0, 0), 42: (-20, 0, 0), 46: (-15, 0, 0), 48: (-20, 0, 0), 51: (-16, 0, 0),
         52: (4, 0, 0), 53: (8, 0, 0), 54: (0, 0, 0), 55: (-8, 0, 0), 56: (-10, 0, 0), 57: (4, 0, 0)}
HEAD = {0: STANCE["head"], 3: (5, 0, 0), 6: (0, 0, 0), 10: (-10, -15, 0), 14: (-20, -20, 0), 25: (-20, -20, 0),
        38: (-22, -22, 0), 42: (-8, -22, 0), 46: (-22, -25, 0), 48: (-30, -28, 0), 50: (-38, -26, 0), 51: (-36, -24, 0),
        52: (34, -28, 4), 53: (42, -30, 5), 54: (40, -10, 0), 56: (30, 0, 0), 57: (35, 0, 0)}
WRIST_L = {0: None, 3: Vector((-0.9, 3.7, -1.3)), 5: Vector((-0.9, 3.1, -1.4)), 7: Vector((-0.9, 2.7, -1.4)),
           10: Vector((-1.55, 2.9, -0.4)), 25: Vector((-1.6, 3.0, -0.3)), 38: Vector((-1.7, 2.8, -0.2)),
           46: Vector((-1.55, 2.7, -0.4)), 51: Vector((-1.5, 2.6, -0.4)), 52: Vector((-1.7, 3.3, -0.7)),
           53: Vector((-1.75, 3.4, -0.6)), 54: Vector((-1.6, 3.0, -0.2)), 55: Vector((-1.35, 2.1, 0.2)),
           56: Vector((-1.3, 1.9, 0.35)), 57: Vector((-1.1, 5.1, -0.75))}
HAND_L = {0: None, 3: (0, 0, -20), 7: (10, 0, -10), 10: (0, 0, 0), 54: (0, 0, 0), 56: (-30, 0, 0), 57: (150, 0, 0)}
WRIST_R_LATE = {38: Vector((1.55, 2.05, -0.1)), 40: Vector((1.5, 2.3, -0.3)), 43: Vector((1.4, 3.2, -0.7)),
                46: Vector((1.35, 3.75, -0.8)), 47: Vector((1.4, 3.95, -0.8)), 48: Vector((1.45, 2.85, -0.75)),
                49: Vector((1.45, 2.95, -0.7)), 50: Vector((1.3, 3.3, -0.9)), 51: Vector((1.3, 3.35, -0.9)),
                52: Vector((1.35, 3.55, -0.85)), 53: Vector((1.4, 3.6, -0.8)), 54: Vector((1.6, 3.0, -0.2)),
                55: Vector((1.35, 2.1, 0.2)), 56: Vector((1.3, 1.9, 0.35)), 57: Vector((1.1, 5.1, -0.75))}
HAND_R_LATE = {38: (-30, 0, 0), 43: (0, 0, 0), 46: (0, 0, 0), 48: (-10, 0, 0), 49: (0, 0, 0), 50: (-70, 0, -20),
               51: (-70, 0, -20), 52: (-20, 0, 0), 54: (0, 0, 0), 56: (-30, 0, 0), 57: (150, 0, 0)}
FEET = {
    "R": {0: (FOOT_X, 0, 0), 2: (FOOT_X, 0, 0), 4: (0.55, 0.35, -0.05), 6: (0.6, 0.2, -0.15), 8: (0.6, 0, -0.2),
          14: (0.6, 0, -0.2), 16: (0.6, 0.35, -0.6), 19: (0.6, 0.45, -0.7), 22: (0.6, 0.1, -0.5), 25: (0.6, 0, -0.3),
          28: (0.6, 0.45, 0.3), 31: (0.6, 0.6, 0.25), 35: (0.6, 0.15, -0.2), 38: (0.62, 0, -0.35), 53: (0.62, 0, -0.35),
          54: (0.55, 0.3, -0.2), 55: (0.55, 0, -0.1), 57: (0.45, 0, -0.1)},
    "L": {0: (-FOOT_X, 0, 0), 2: (-FOOT_X, 0, 0), 4: (-0.55, 0.35, 0.05), 6: (-0.6, 0.2, 0.1), 8: (-0.55, 0, 0.25),
          14: (-0.55, 0, 0.3), 16: (-0.55, 0.45, 0.5), 19: (-0.55, 0.5, 0.4), 22: (-0.55, 0.15, 0.2), 25: (-0.55, 0, 0.3),
          28: (-0.55, 0.5, -0.5), 31: (-0.55, 0.65, -0.6), 35: (-0.55, 0.15, -0.1), 38: (-0.55, 0, 0.3), 53: (-0.55, 0, 0.3),
          54: (-0.55, 0.3, 0.2), 55: (-0.55, 0, 0.1), 57: (-0.45, 0, 0.1)},
}
FOOT_PITCH = {"R": {0: 0, 14: 0, 16: -30, 19: -40, 22: -10, 25: 0, 28: -20, 31: -35, 35: -5, 38: 0, 53: 0, 54: -20, 55: 0, 56: 0, 57: -45},
              "L": {0: 0, 14: 0, 16: -25, 19: -35, 22: -10, 25: 0, 28: -25, 31: -40, 35: -5, 38: 0, 53: 0, 54: -20, 55: 0, 56: 0, 57: -45}}
LIFT = {0: 0.0, 2: 0.0, 4: 0.3, 6: 0.0, 14: 0.0, 18: 0.35, 22: 0.0, 25: 0.0, 30: 0.6, 35: 0.0}   # the lope: the whole body up

# After the impact (crude for M1; M2 rebuilds it)
POST = {
    "pelvis": {102: (0, -0.6, -0.1), 106: (0, -0.1, 0), 112: (0, 0.0, 0), 118: (0, -0.45, 0), 122: (0, -0.55, 0.05),
               128: (0, -0.3, 0), 135: (0, -0.55, 0.05), 141: (0, -0.3, 0), 148: (0, -0.6, 0.05), 152: (0, -0.3, 0),
               155: (0, -0.4, 0.05), 157: (0, -0.25, 0), 159: (0, -0.157, 0)},
    "lean": {102: (-20, 0, 0), 106: (8, 0, 0), 112: (6, 0, 0), 118: (-6, 0, 0), 122: (-12, 0, 0), 150: (-8, 0, 0),
             155: (-22, 0, 0), 157: (-6, 0, 0), 159: (0, 0, 0)},
    "chest": {102: (-35, 0, 0), 106: (5, 0, 0), 112: (8, 0, 0), 118: (-15, 0, 0), 122: (-25, 0, 0), 150: (-20, 0, 0),
              155: (-25, 0, 0), 157: (-17, 0, 0), 159: STANCE["chest"]},
    "head": {102: (-15, 0, 0), 106: (25, -10, 0), 112: (30, -15, 0), 118: (-10, -15, 0), 150: (-10, -15, 0),
             155: (-5, 0, 0), 159: STANCE["head"]},
    "lift": {102: 0.0, 104: 0.6, 108: 1.1, 112: 1.0, 116: 0.4, 118: 0.0},
    "wristL": {102: Vector((-1.0, 2.2, -1.7)), 106: Vector((-1.9, 4.0, 0.2)), 112: Vector((-1.9, 4.2, 0.0)),
               118: Vector((-1.6, 3.0, -0.4)), 150: Vector((-1.6, 3.0, -0.4)), 154: Vector((-1.1, 2.6, 0.7))},
    "wristR": {102: Vector((1.0, 2.2, -1.7)), 106: Vector((1.9, 4.0, 0.2)), 112: Vector((1.9, 4.2, 0.0)),
               116: Vector((1.3, 4.6, -0.6)), 118: Vector((1.3, 3.7, -0.5)), 121: Vector((1.3, 2.4, -0.5)),
               122: Vector((1.3, 2.6, -0.5)), 127: Vector((1.3, 3.7, -0.5)), 128: Vector((1.3, 3.8, -0.5)),
               134: Vector((1.3, 2.4, -0.5)), 135: Vector((1.3, 2.6, -0.5)), 140: Vector((1.3, 3.7, -0.5)),
               141: Vector((1.3, 3.8, -0.5)), 147: Vector((1.3, 2.4, -0.5)), 148: Vector((1.3, 2.6, -0.5)),
               151: Vector((1.2, 3.6, -0.6)), 153: Vector((1.0, 3.9, -1.2))},
    "handL": {102: (70, 0, 0), 106: (0, 0, -40), 118: (0, 0, 0), 154: (0, 0, 0)},
}


def stance_pose(p):
    p.pelvis = Vector((0, STANCE["hips_y"], 0))
    p.lean, p.chest, p.head = (0, 0, 0), STANCE["chest"], STANCE["head"]
    p.wrists = dict(STANCE_WRIST)
    p.hands = dict(STANCE_HAND)


STANCE_WRIST, STANCE_HAND = {}, {}
BALL = {}          # frame -> ("free", root point) or ("hold", side)
WRIST_R_DRIBBLE = {}


TOE = 0.5


def tiptoe(pos, pitch):
    """A foot control for a heel off the floor: the ball of the foot stays where it is (his space)."""
    pos = Vector(pos)
    if pitch < 0:
        a = math.radians(pitch)
        pos = Vector((pos.x, pos.y - TOE * math.sin(a), pos.z - TOE + TOE * math.cos(a)))
    return pos, (pitch, 0.0, 0.0)


def floor_pose(f, p):
    p.R = yaw_m(ground_yaw(f))
    t = ground_T(f)
    p.T = Vector((t.x, keyed(LIFT, f) if f <= 40 else 0.0, t.z))
    p.pelvis = keyed(PELVIS, f)
    p.lean = tuple(keyed(LEAN, f))
    p.chest, p.head = tuple(keyed(CHEST, f)), tuple(keyed(HEAD, f))
    for side in ("R", "L"):
        p.feet[side] = tiptoe(keyed(FEET[side], f), keyed(FOOT_PITCH[side], f))
    # left arm
    ks = sorted(WRIST_L)
    if f <= ks[1]:
        u = smooth(0, ks[1], f)
        p.wrists["L"] = STANCE_WRIST["L"].lerp(WRIST_L[ks[1]], u)
        p.hands["L"] = STANCE_HAND["L"].slerp(huss_anim.angles(*HAND_L[3]).to_quaternion(), u).to_matrix()
    else:
        p.wrists["L"] = keyed({k: v for k, v in WRIST_L.items() if v is not None}, f)
        p.hands["L"] = huss_anim.angles(*keyed({k: v for k, v in HAND_L.items() if v is not None}, f))
    # right arm: the stance (holding), then on top of the ball while it is in reach, then the miss
    if f <= 8:
        u = smooth(0, 8, f)
        top = Vector(dribble_xz(9)) + Vector((0, 3.05 + 0.95, 0.2))
        p.wrists["R"] = STANCE_WRIST["R"].lerp(top, u)
        p.hands["R"] = STANCE_HAND["R"].slerp(Quaternion(), u).to_matrix()
    elif f < 38:
        b = Vector((dribble_xz(f).x, dribble_y(f) - keyed(LIFT, f), dribble_xz(f).z))
        floor_h = 3.05 + keyed(PELVIS, f).y + 0.157
        y = max(b.y + 1.04, floor_h)
        p.wrists["R"] = Vector((b.x + 0.05, y, b.z - 0.05))
        p.hands["R"] = huss_anim.angles(-10 if b.y + 1.04 >= floor_h else 0, 0, 0)
    else:
        p.wrists["R"] = keyed(WRIST_R_LATE, f)
        p.hands["R"] = huss_anim.angles(*keyed(HAND_R_LATE, f))
    p.poles["pole_elbow.R"] = Vector((2.4, 3.2, 1.5))
    p.poles["pole_elbow.L"] = Vector((-2.4, 3.2, 1.5))


def swing_pose(f, p, ph):
    p.R = swing_R(ph)
    p.T = swing_T(ph)
    p.pelvis = Vector((0, 0, 0))
    arch = 6.0 * math.cos(math.radians(ph)) if f >= SWING0 else 0.0
    p.lean = (arch, 0, 0)
    p.chest = (0.5 * arch, 0, 0)
    p.head = (10, 0, 0) if f < SWING0 else (0, 0, 0)
    p.wrists = {s: W_GRIP[s].copy() for s in ("R", "L")}
    p.hands = {s: huss_anim.angles(*HAND_UP) for s in ("R", "L")}
    tuck = {58: 1.0, 59: 0.7, 60: 0.35, 61: 0.1}.get(f, 0.0)          # the jump's knees straighten into the hang
    for s in ("R", "L"):
        x, y, z = FEET_LONG[s]
        p.feet[s] = (Vector((x, y + 0.5 * tuck, z + 0.45 * tuck)), (POINT + 20 * tuck, 0.0, 0.0))
    p.poles["pole_elbow.R"] = Vector((3.0, 4.6, 0.3))
    p.poles["pole_elbow.L"] = Vector((-3.0, 4.6, 0.3))
    p.poles["pole_knee.R"] = Vector((0.5, 1.2, -3.0))
    p.poles["pole_knee.L"] = Vector((-0.5, 1.2, -3.0))


WIND = {"pelvis": Vector((0, -0.35, 0)), "lean": (10, 0, 0), "chest": (15, 0, 0), "head": (6, 0, 0),
        "wrists": {"R": Vector((1.22, 5.0, 1.0)), "L": Vector((-1.22, 5.0, 1.0))}, "hand": (-160, 0, 0),
        "feet": {"R": Vector((0.5, 0, -0.35)), "L": Vector((-0.5, 0, 0.35))}}


def tip_pose(f, p, ph):
    """95-100: round the ball and down to his feet; the ball comes with him (between his hands)."""
    swing_pose(f, p, ph)
    u = smooth(97, 100, f)
    p.pelvis = Vector((0, 0, 0)).lerp(WIND["pelvis"], u)
    p.lean = tuple(Vector(p.lean).lerp(Vector(WIND["lean"]), u))
    p.chest = tuple(Vector(p.chest).lerp(Vector(WIND["chest"]), u))
    p.head = tuple(Vector((0, 0, 0)).lerp(Vector(WIND["head"]), u))
    for s in ("R", "L"):
        p.wrists[s] = W_GRIP[s].lerp(WIND["wrists"][s], u)
        p.hands[s] = huss_anim.angles(*HAND_UP).to_quaternion().slerp(huss_anim.angles(*WIND["hand"]).to_quaternion(), u).to_matrix()
        land = smooth(97, 98.8, f)
        x, y, z = FEET_LONG[s]
        p.feet[s] = (Vector((x, y, z)).lerp(WIND["feet"][s], land), (POINT * (1 - land), 0.0, 0.0))
    # the ball (between the hands) sinks with him: T keeps the ball's place on its path, his feet reach the floor
    p.R = swing_R(ph)


def post_pose(f, p):
    """101..161: the throw, the moon landing, the belt and the presentation (crude, M1)."""
    p.R = yaw_m(ground_yaw(f))
    t = TLAND
    if f >= 152:
        t = TLAND.lerp(Vector((0, 0, 0)), smooth(152, 158.5, f))
    p.T = Vector((t.x, keyed(POST["lift"], f), t.z))
    if f == THROW:
        p.pelvis, p.lean, p.chest, p.head = Vector((0, -0.5, -0.15)), (-8, 0, 0), (-28, 0, 0), (-10, 0, 0)
        p.wrists = {"R": Vector((1.15, 4.1, -1.0)), "L": Vector((-1.15, 4.1, -1.0))}
        p.hands = {"R": huss_anim.angles(100, 0, 0), "L": huss_anim.angles(100, 0, 0)}
    else:
        p.pelvis = keyed(POST["pelvis"], f)
        p.lean = tuple(keyed(POST["lean"], f))
        p.chest, p.head = tuple(keyed(POST["chest"], f)), tuple(keyed(POST["head"], f))
        p.wrists["L"] = keyed(POST["wristL"], f)
        p.hands["L"] = huss_anim.angles(*keyed(POST["handL"], f))
        p.wrists["R"] = keyed(POST["wristR"], f)
        p.hands["R"] = huss_anim.angles(0, 0, 0)
        if f >= 152:
            p.wrists["R"] = p.wrists["R"].lerp(STANCE_WRIST["R"], smooth(153, 159, f))
            p.hands["R"] = huss_anim.angles(-40, 0, 0).to_quaternion().slerp(STANCE_HAND["R"], smooth(153, 159, f)).to_matrix()
            p.wrists["L"] = p.wrists["L"].lerp(STANCE_WRIST["L"], smooth(153, 159, f))
            p.hands["L"] = (p.hands["L"] if isinstance(p.hands["L"], Quaternion) else p.hands["L"].to_quaternion()).slerp(STANCE_HAND["L"], smooth(153, 159, f)).to_matrix()
    stride = {"R": Vector((0.5, 0, -0.35)), "L": Vector((-0.5, 0, 0.35))}
    for s in ("R", "L"):
        home = Vector((FOOT_X if s == "R" else -FOOT_X, 0, 0))
        k = smooth(150, 158, f)
        lift = keyed({102: 0.0, 104: 0.3, 108: 0.55, 113: 0.4, 117: 0.0}, f) if 102 <= f <= 118 else 0.0
        pos = stride[s].lerp(home, k) + Vector((0, lift, 0))
        p.feet[s] = (pos, (-25 * min(1.0, lift / 0.3) if lift else 0.0, 0.0, 0.0))
    if f >= 159:
        stance_pose(p)
        p.feet = {"R": (Vector((FOOT_X, 0, 0)), (0.0, 0.0, 0.0)), "L": (Vector((-FOOT_X, 0, 0)), (0.0, 0.0, 0.0))}


TLAND = Vector((0, 0, 0))


def apply(take, f, p):
    pel = p.point(PELVIS_REST + p.pelvis)
    o = pel - PELVIS_REST
    take.hips(f, o.x, o.y, o.z)
    take.fk(f, "hips", matrix=p.R @ huss_anim.angles(*p.lean))
    take.fk(f, "chest", *p.chest)
    take.fk(f, "head", *p.head)
    for s in ("R", "L"):
        pos, ang = p.feet[s]
        take._control(f, "ctl_foot." + s, p.point(pos), p.R @ huss_anim.angles(*ang))
        h = p.hands[s].to_matrix() if isinstance(p.hands[s], Quaternion) else p.hands[s]
        take._control(f, "ctl_hand." + s, p.point(p.wrists[s]), p.R @ h)
    for name, pos in p.poles.items():
        take._control(f, name, p.point(pos), None)


# ---- reading the rig -------------------------------------------------------------------------------
_SPEC = {}


def spec():
    if "s" not in _SPEC:
        import os
        _SPEC["s"] = huss_rig.load_spec(os.path.join(huss_rig.REPO, "assets", "blender", "rigs", "r15_default.json"))
    return _SPEC["s"]


def part_box(take, part):
    s = spec()
    m = take.rig.matrix_world @ take.pb[part].matrix @ take.rig.data.bones[part].matrix_local.inverted()
    c = huss_rig.to_rbx(m @ huss_rig.to_bl(s["centre"][part]))
    r = huss_rig.RBX_FROM_BL @ m.to_3x3().normalized() @ huss_rig.BL_FROM_RBX
    return c, Vector(s["parts"][part]["size"]), r


def box_gap(p, box):
    centre, size, m = box
    local = m.transposed() @ (Vector(p) - centre)
    out = Vector([max(abs(local[i]) - size[i] / 2, 0.0) for i in range(3)])
    if out.length > 0:
        return out.length
    return -min(size[i] / 2 - abs(local[i]) for i in range(3))


def lowest(take, part):
    c, size, m = part_box(take, part)
    return min((c + m @ Vector((sx * size.x / 2, sy * size.y / 2, sz * size.z / 2))).y for sx in (-1, 1) for sy in (-1, 1) for sz in (-1, 1))


def hands_ball(take):
    """The ball's centre between the two hands (their boxes' centres' middle) on the current frame."""
    cr, _s, mr = part_box(take, "RightHand")
    cl, _s, ml = part_box(take, "LeftHand")
    return (cr + cl) / 2, (mr @ Vector((0, -1, 0)) + ml @ Vector((0, -1, 0))).normalized()


# ======================================================================================================
# BUILD
# ======================================================================================================
def build(rebuild_rig=True, venue="party"):
    for module in (huss_rig, huss_anim):
        importlib.reload(module)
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
    take._restyle = lambda *a, **k: None
    take._restyle_object = lambda *a, **k: None

    # the stance's hands from the FK stance, then all four limbs in IK for the whole clip
    take.ik(0, "leg.R", 1)
    take.ik(0, "leg.L", 1)
    take.ik(0, "arm.R", 0)
    take.ik(0, "arm.L", 0)
    take.hips(0, 0, STANCE["hips_y"], 0)
    take.fk(0, "hips", 0, 0, 0)
    for j in ("chest", "head", "shoulder.R", "shoulder.L"):
        take.fk(0, j, *STANCE[j])
    take.fk(0, "elbow.R", STANCE["elbow.R"])
    take.fk(0, "elbow.L", STANCE["elbow.L"])
    take.fk(0, "wrist.R", 0, 0, 0)
    take.fk(0, "wrist.L", 0, 0, 0)
    take.set_frame(0)
    for s, bone in (("R", "RightHand"), ("L", "LeftHand")):
        STANCE_WRIST[s] = huss_rig.to_rbx(take.pb[bone].head)
        moved = (take.pb[bone].matrix @ take.rig.data.bones[bone].matrix_local.inverted()).to_3x3()
        STANCE_HAND[s] = (huss_rig.RBX_FROM_BL @ moved @ huss_rig.BL_FROM_RBX).to_quaternion()
    take.ik(0, "arm.R", 1)
    take.ik(0, "arm.L", 1)

    global TLAND
    BALL.clear()
    MEMO.clear()
    for f in range(0, LAST + 1):
        p = Pose()
        stance_pose(p)
        ph = phi(f)
        if f < GRAB:
            floor_pose(f, p)
        elif f < RELEASE:
            swing_pose(f, p, ph)
        elif f <= 100:
            tip_pose(f, p, ph)
        else:
            post_pose(f, p)
        if RELEASE <= f <= 100:
            # T: the ball stays between his hands; it sinks from C so that his feet meet the floor on 99
            p.T = swing_T(ph)
            if f >= 99:
                p.T.y = -min((p.R @ p.feet[s][0]).y for s in ("R", "L"))
            else:
                if "ball99" not in MEMO:
                    q = Pose()
                    tip_pose(99, q, phi(99))
                    t99 = -min((q.R @ q.feet[s][0]).y for s in ("R", "L"))
                    MEMO["ball99"] = t99 + (q.R @ B_GRIP).y
                p.T.y += (MEMO["ball99"] - C.y) * smooth(RELEASE, 99, f)
            if f == 100:
                TLAND = Vector((p.T.x, 0, p.T.z))
        apply(take, f, p)
        if RELEASE <= f <= 100:
            # nothing of him under the floor on the landing (the feet's boxes, read off the rig)
            take.set_frame(f)
            low = min(lowest(take, part) for part in ("RightFoot", "LeftFoot", "Head", "RightHand", "LeftHand"))
            if low < 0:
                p.T.y -= low
                apply(take, f, p)
                if f == 100:
                    TLAND = Vector((p.T.x, 0, p.T.z))
        if f <= 8 or f >= 152:
            BALL[f] = ("hold", "R")
        elif f < STOP:
            xz = dribble_xz(f)
            BALL[f] = ("free", Vector((p.T.x, 0, p.T.z)) + p.R @ Vector((xz.x, dribble_y(f), xz.z)))
        elif f < RELEASE:
            BALL[f] = ("free", C.copy())
        elif f <= 100:
            take.set_frame(f)
            mid, up = hands_ball(take)
            k = 1 - smooth(97, 100, f)
            BALL[f] = ("free", mid + p.R @ Vector((0, 0.44 * k, 0)))
        elif f == THROW:
            BALL[f] = ("free", p.point(Vector((0, 4.3, -1.1))))
        elif f == IMPACT:
            BALL[f] = ("free", p.point(Vector((0, BALL_R, -2.4))))
    # after the impact: the rebound to the catch (118), the pounds, the hand-over (152)
    _post_ball(take)
    # keys: the ball
    take.ball_hold(0, "R", 1)
    take.ball_hold(9, "R", 0)
    take.ball_hold(152, "R", 1)
    spin = 0.0
    for f in range(0, LAST + 1):
        mode, at = BALL[f]
        if mode == "free":
            take.ball_at(f, *at)
        if 9 <= f < STOP:
            spin += 14.0
        elif f >= RELEASE and f < 152:
            spin += 10.0
        take.ball_spin(f, spin, 0, 0)
    # the hand-over into the stance's carry: the grip keeps the ball where its path put it, then eases to 0
    take.set_frame(9)
    for f in range(0, 9):
        take.grip(f, "R", 0, 0, 0)
    for f in range(152, LAST + 1):
        k = 1 - smooth(152, 158, f)
        if k <= 0:
            take.grip(f, "R", 0, 0, 0)
            continue
        target = POST_BALL[f]
        full = grip_to(take, f, "R", target)
        take.grip(f, "R", *(full * k))
    # the ball's free path on 9 starts where the hand let go of it
    for name, frame in EVENTS.items():
        take.event(name, frame)
    take.fix_quaternions()
    cameras(take, venue)
    _restyle_all(take)
    scene.frame_set(0)
    return take


POST_BALL = {}
MEMO = {}


def _post_ball(take):
    """The ball after the impact, root space: up and back from the floor, caught on 118, three pounds."""
    impact = BALL[IMPACT][1]
    take.set_frame(118)
    catch = huss_rig.to_rbx(take.pb["RightHand"].head) + Vector((0, -1.0, 0))
    for f in range(IMPACT + 1, 119):
        u = (f - IMPACT) / (118 - IMPACT)
        base = impact.lerp(catch, u)
        BALL[f] = ("free", base + Vector((0, 5.5 * 4 * u * (1 - u) ** 1.15, 0)))
    pounds = (122, 135, 148)
    for f in range(119, 152):
        take.set_frame(f)
        wrist = huss_rig.to_rbx(take.pb["RightHand"].head)
        under = wrist + Vector((0, -1.0, 0))
        nxt = min([c for c in pounds if c >= f] or [999])
        prv = max([c for c in pounds if c <= f] or [-999])
        if nxt != 999 and nxt - f <= 4:
            k = 1 - (nxt - f) / 4.0
            floor = Vector((under.x, BALL_R, under.z))
            BALL[f] = ("free", under.lerp(floor, k ** 1.6))
        elif prv != -999 and f - prv <= 6:
            k = (f - prv) / 6.0
            floor = Vector((under.x, BALL_R, under.z))
            BALL[f] = ("free", floor.lerp(under, 1 - (1 - k) ** 2))
        else:
            BALL[f] = ("free", under)
    for f in range(152, LAST + 1):
        take.set_frame(f)
        POST_BALL[f] = huss_rig.to_rbx(take.pb["RightHand"].head) + Vector((0, -1.0, 0))
    POST_BALL[152] = BALL[151][1]


def _rest_centres(take):
    return spec()["centre"]


def grip_to(take, frame, side, centre):
    hand = "RightHand" if side == "R" else "LeftHand"
    take.set_frame(frame)
    c, _s, rot = part_box(take, hand)
    local = rot.inverted() @ (Vector(centre) - c)
    offset = local - Vector(huss_rig.GRIP_OFFSET)
    take.grip(frame, side, *offset)
    return offset


def _restyle_all(take):
    objs = [take.rig, take.ball] + [obj for obj in bpy.data.objects if obj.name.startswith(("Shot_", "Aim_"))]
    datas = [obj.data for obj in objs if obj.type == "CAMERA"]
    for owner in objs + datas:
        data = owner.animation_data
        if data is None or data.action is None:
            continue
        for layer in data.action.layers:
            for strip in layer.strips:
                bag = strip.channelbag(data.action_slot)
                for curve in (bag.fcurves if bag else []):
                    constant = curve.data_path.endswith("influence")
                    for point in curve.keyframe_points:
                        point.interpolation = "CONSTANT" if constant else "LINEAR"
                    curve.update()


# ======================================================================================================
# THE CAMERA: one far, long lens on his left at the back of the stage; locked on the still ball
# ======================================================================================================
LOCK_DIST, LOCK_FOV = 28.5, 34.0
LOCK_DIR = Vector((0.966, 0.052, 0.241)).normalized()
LOCK_EYE = C + LOCK_DIR * LOCK_DIST
CAM = {
    0: ((22.8, 6.0, 8.4), (0.3, 3.5, -0.2), 28.0),
    15: ((23.0, 6.6, 8.0), (-0.15, 3.6, 0.1), 28.0),
    30: ((23.5, 7.3, 8.6), (-0.3, 4.4, 0.6), 30.0),
}


def cam_at(f, ball):
    if f <= 30:
        e = keyed({k: v[0] for k, v in CAM.items()}, f)
        a = keyed({k: v[1] for k, v in CAM.items()}, f)
        return Vector(e), Vector(a), keyed({k: v[2] for k, v in CAM.items()}, f)
    if f < 43:
        u = smooth(30, 43, f)
        e0, a0, f0 = CAM[30]
        return Vector(e0).lerp(LOCK_EYE, u), Vector(a0).lerp(C, u), f0 + (LOCK_FOV - f0) * u
    if f < RELEASE:
        return LOCK_EYE.copy(), C.copy(), LOCK_FOV
    if f <= IMPACT:
        return LOCK_EYE.copy(), C.lerp(ball[f], 0.85), LOCK_FOV
    # crude for M1: down and round to his front
    keys = {IMPACT: (LOCK_EYE, C.lerp(ball[IMPACT], 0.85), LOCK_FOV), 112: (Vector((19.2, 5.7, 9.0)), Vector((-0.1, 3.5, -0.4)), 30.0),
            135: (Vector((14.0, 4.8, 9.3)), Vector((-0.4, 3.0, 0.4)), 36.0), LAST: (Vector((15.0, 6.5, 8.5)), Vector((0.1, 3.6, 0.6)), 36.0)}
    e = keyed({k: v[0] for k, v in keys.items()}, f)
    a = keyed({k: v[1] for k, v in keys.items()}, f)
    return Vector(e), Vector(a), keyed({k: v[2] for k, v in keys.items()}, f)


def cameras(take, venue="party"):
    ball = {}
    for f in range(0, LAST + 1):
        ball[f] = take.ball_where(f)
    take.shot("A", 0, track=False)
    for f in range(0, LAST + 1):
        e, a, fov = cam_at(f, ball)
        take.cam("A", f, tuple(e), tuple(a), fov=fov, up=(0, 1, 0))


# ======================================================================================================
# CHECKS
# ======================================================================================================
def check(take):
    out = []
    # the still ball
    take.set_frame(STOP)
    still = max((take.ball_where(f) - C).length for f in range(STOP, RELEASE))
    sp = [(take.ball_where(f) - take.ball_where(f - 1)).length for f in (44, 45, 46, 47, 48)]
    out.append("%s ball still %d-%d: off C by at most %.4f; speeds 44..48: %s" % ("!" if still > 1e-3 else " ", STOP, RELEASE - 1, still,
                                                                                 " ".join("%.2f" % v for v in sp)))
    # the hands on the ball while it is still
    worst = {"R": (9, 0, -9, 0), "L": (9, 0, -9, 0)}
    head = (9, 0)
    for f in range(GRAB, RELEASE):
        take.set_frame(f)
        for s, part in (("R", "RightHand"), ("L", "LeftHand")):
            g = box_gap(C, part_box(take, part)) - BALL_R
            lo, flo, hi, fhi = worst[s]
            worst[s] = (min(lo, g), f if g < lo else flo, max(hi, g), f if g > hi else fhi)
        head = min(head, (box_gap(C, part_box(take, "Head")) - BALL_R, f))
    for s in ("R", "L"):
        lo, flo, hi, fhi = worst[s]
        out.append("%s %s hand box to the still ball's surface %d-%d: %.3f (%d) to %.3f (%d)" % (
            "!" if hi > 0.08 or lo < -0.12 else " ", s, GRAB, RELEASE - 1, lo, flo, hi, fhi))
    out.append("%s head box to the still ball's surface: nearest %.3f on %d" % ("!" if head[0] < 0 else " ", head[0], head[1]))
    # IK
    worst, misses = (0, 0, ""), {}
    for f in range(0, LAST + 1):
        take.set_frame(f)
        for ik, part in (("ctl_foot.R", "RightFoot"), ("ctl_foot.L", "LeftFoot"), ("ctl_hand.R", "RightHand"), ("ctl_hand.L", "LeftHand")):
            if part.endswith("Hand"):
                miss = (take.pb[ik].head - take.pb[part].head).length
            else:
                miss = (take.pb["ik_foot." + ik[-1]].head - take.pb[part].head).length
            worst = max(worst, (miss, f, part))
            if miss > 0.05:
                misses.setdefault(part, []).append("%d:%.2f" % (f, miss))
    out.append("%s worst IK miss %.3f on %d (%s)" % ("!" if worst[0] > 0.08 else " ", worst[0], worst[1], worst[2]))
    for part, frames in misses.items():
        out.append("  IK misses over 0.05 for %s: %s" % (part, frames[:30]))
    # floor
    low = []
    for f in range(0, LAST + 1):
        take.set_frame(f)
        for part in ("RightFoot", "LeftFoot", "RightHand", "LeftHand", "Head"):
            c, size, m = part_box(take, part)
            y = min((c + m @ Vector((sx * size.x / 2, sy * size.y / 2, sz * size.z / 2))).y for sx in (-1, 1) for sy in (-1, 1) for sz in (-1, 1))
            if y < -0.08:
                low.append("%d %s %.2f" % (f, part, y))
        if take.ball_where().y < BALL_R - 0.02:
            low.append("%d ball %.2f" % (f, take.ball_where().y))
    out.append("%s below the floor: %s" % ("!" if low else " ", ", ".join(low[:20]) or "nothing"))
    # the swing
    steps = [PHI[f + 1] - PHI[f] for f in range(SWING0, HAND0)]
    out.append("  swing degrees a frame 62..88: %s" % " ".join("%.0f" % s for s in steps))
    return out
