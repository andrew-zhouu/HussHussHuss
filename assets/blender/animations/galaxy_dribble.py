"""GALAXY DRIBBLE, "FIRST LIGHT" (move 7): a dribble that leaves a star at every bounce, until the ball
stops dead in the air and he goes round it; then one two-handed throw lights a galaxy.

    blender --background --python tools/blender/make.py -- galaxy_dribble

5.4 s at 30 fps (frames 0..161). The brief: review/showoff-advanced/production/BRIEF_GALAXY.md, with the
lead's M1 notes (timing below).

    0   -  9    LIGHTS DOWN    a hop-turn from the crowd toward the lens, the left hand presses the lights down
    10  -  40   THREE STARS    floor contacts 14, 25, 38, a lunar lope, each bounce higher and slower
    46          THE STOP       the third bounce stops dead part-way up its rise, at C (position and spin)
    47  -  58   THE MISS       the pat that hits nothing, half a step forward, the empty palm, the slow look
                               up, the jolt and half step back, three frames staring
    59  -  62   crouch, jump   under the ball
    63  -  66   THE HANG       both hands on the ball; it does not give
    67  -  90   GIANT SWING    one and a half turns, long and straight, in the plane that faces the lens
    91  -  96   HANDSTAND      on top of the ball, two straight arms
    97  -  102  tip off        piked down the front; the ball comes with him as his feet reach the floor
                               (100), deep knees, ball over and behind his head, held 101-102
    103 - 105   FIRST LIGHT    the two-handed throw; `impact` on 105
    106 - 120   MOON LANDING   pushed up and back, sinks slowly, takes the ball out of the air (120)
    124,136,148 ORION'S BELT   three hard pounds in a row (huss1..3)
    151 - 161   PRESENTATION   the ball on the back of his hand, the bow, the turn back; the stance 159-161

How it is built
    Every frame is a body pose in HIS OWN space (x his right, y up, z behind him, the pelvis at rest at
    PELVIS_REST) and one rigid placement of it in root space: root = T + R @ body. On the floor R is a
    turn about the vertical; round the ball R = Ry(SWING_YAW) @ Rx(phi) and T keeps the ball's place in
    his body (B_GRIP) on the still point C. The pelvis, the hips joint, every IK control and every pole
    go through the placement; the FK joints above the hips (chest, head) need nothing. All four limbs are
    IK. Keyed on every frame, linear.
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

STOP, GRAB, SWING0, HAND0, HAND1, LAND, THROW, IMPACT, CATCH = 46, 63, 67, 90, 96, 100, 103, 105, 120
POUNDS = (124, 136, 148)
EVENTS = {"takeoff": 10, "star1": 14, "star2": 25, "star3": 38, "stop": STOP, "miss": 49, "jolt": 56, "grab": GRAB,
          "swing": SWING0, "handstand": HAND0, "release": HAND1 + 1, "land": LAND, "throw": THROW, "impact": IMPACT,
          "catch": CATCH, "huss1": POUNDS[0], "huss2": POUNDS[1], "huss3": POUNDS[2], "bow": 154}

BALL_R = huss_rig.BALL_RADIUS
PELVIS_REST = Vector((0.0, 2.1924, 0.0))
FOOT_X = 0.4979
STANCE = {"hips_y": -0.157, "chest": (-17, 0, 0), "head": (14, 0, 0),
          "shoulder.R": (20, 0, 7), "elbow.R": 49, "shoulder.L": (49, 0, -9), "elbow.L": 83}

C = Vector((-0.6, 7.0, -5.0))         # THE STOP: where the ball stands still, root space
GROUND_YAW = -177.0                    # facing the lens (yaw + = turned to his left), 3 short of a half turn
SWING_YAW = -270.0                     # in profile to the lens: his left-right axis is the line of sight
END_YAW = -205.0                       # the belt and the bow: three-quarters to the lens
PHI0, PHI_TOP = -10.0, 537.0           # the swing: 1.5 turns, 3 degrees short of an exact half turn

# The grip on the still ball, his own space, arms straight overhead: the hands' inside faces on the
# ball's sides a little below its centre, so the ball clears his head.
B_GRIP = Vector((0.0, 6.27, -0.22))
W_GRIP = {"R": Vector((1.21, 5.65, -0.22)), "L": Vector((-1.21, 5.65, -0.22))}
HAND_UP = (180.0, 0.0, 0.0)
FEET_LONG = {"R": (0.42, 0.15, 0.20), "L": (-0.42, 0.15, 0.20)}   # pointed toes, legs long
POINT = -55.0

# The dribble's contacts, his space (the third one is under C by construction: T0)
CONTACT = {14: Vector((1.45, BALL_R, -0.55)), 25: Vector((1.45, BALL_R, -0.55)), 38: Vector((1.45, BALL_R, -0.55))}
BELT = {124: Vector((1.6, BALL_R, -0.5)), 136: Vector((1.3, BALL_R, -0.85)), 148: Vector((1.2, BALL_R, -1.0))}


def smooth(a, b, x):
    t = min(1.0, max(0.0, (x - a) / (b - a)))
    return t * t * (3 - 2 * t)


def yaw_m(deg):
    return Matrix.Rotation(math.radians(deg), 3, "Y")


def pitch_m(deg):
    return Matrix.Rotation(math.radians(deg), 3, "X")


def V(*a):
    return Vector(a)


def keyed(table, f):
    """A value from {frame: value} by a cubic through the keys (Catmull-Rom, uneven spacing); floats,
    tuples and Vectors. Outside the keys it holds the end values. Equal neighbours hold flat."""
    ks = sorted(table)
    conv = (lambda v: v) if isinstance(table[ks[0]], (int, float)) else Vector
    if f <= ks[0]:
        return conv(table[ks[0]])
    if f >= ks[-1]:
        return conv(table[ks[-1]])
    i = max(j for j in range(len(ks)) if ks[j] <= f)
    if ks[i] == f:
        return conv(table[ks[i]])
    k0, k1 = ks[i], ks[i + 1]
    km, k2 = ks[max(i - 1, 0)], ks[min(i + 2, len(ks) - 1)]
    p0, p1, pm, p2 = conv(table[k0]), conv(table[k1]), conv(table[km]), conv(table[k2])
    same = (p1 - p0) == 0 if isinstance(p0, (int, float)) else (p1 - p0).length < 1e-9
    if same:
        return p0
    h = k1 - k0
    m0 = (p1 - pm) / (k1 - km) * h if k1 != km else (p1 - p0)
    m1 = (p2 - p0) / (k2 - k0) * h if k2 != k0 else (p1 - p0)
    # a key between two equal ones (a hold) has a flat tangent
    if km != k0 and (((pm - p0) == 0) if isinstance(p0, (int, float)) else (pm - p0).length < 1e-9):
        m0 = m0 * 0
    if k2 != k1 and (((p2 - p1) == 0) if isinstance(p0, (int, float)) else (p2 - p1).length < 1e-9):
        m1 = m1 * 0
    t = (f - k0) / h
    t2, t3 = t * t, t * t * t
    return (2 * t3 - 3 * t2 + 1) * p0 + (t3 - 2 * t2 + t) * m0 + (-2 * t3 + 3 * t2) * p1 + (t3 - t2) * m1


# ======================================================================================================
# THE BALL before the stop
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


# ======================================================================================================
# THE SWING: angle by frame, slowest at the top, fastest at the bottom
# ======================================================================================================
def _phi_table():
    def w(p):
        base = 0.42 + 0.58 * (1 + math.cos(math.radians(p))) / 2
        ramp_in = math.sqrt(min(1.0, (p - PHI0 + 1.0) / 60.0))
        ramp_out = math.sqrt(min(1.0, (PHI_TOP - p + 1.5) / 80.0))
        return base * ramp_in * ramp_out
    steps = 5470
    ps = [PHI0 + (PHI_TOP - PHI0) * i / steps for i in range(steps + 1)]
    ts, acc = [0.0], 0.0
    for a, b in zip(ps, ps[1:]):
        acc += (b - a) / w((a + b) / 2)
        ts.append(acc)
    out, j = {}, 0
    for f in range(SWING0, HAND0 + 1):
        target = acc * (f - SWING0) / (HAND0 - SWING0)
        while j < len(ts) - 2 and ts[j + 1] < target:
            j += 1
        u = (target - ts[j]) / max(1e-12, ts[j + 1] - ts[j])
        out[f] = ps[j] + (ps[j + 1] - ps[j]) * min(1.0, max(0.0, u))
    return out


HANG_PHI = {63: 0.0, 64: -2.5, 65: -6.0, 66: -9.0}
PHI = _phi_table()
HAND_WOBBLE = {91: 0.5, 92: 0.9, 93: 0.6, 94: -0.2, 95: -0.6, 96: -0.3}
TIP_PHI = {97: 548, 98: 590, 99: 648, 100: 705}


def phi(f):
    if GRAB <= f < SWING0:
        return HANG_PHI[f]
    if SWING0 <= f <= HAND0:
        return PHI[f]
    if HAND0 < f <= HAND1:
        return PHI_TOP + HAND_WOBBLE[f]
    if HAND1 < f <= LAND:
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
                      "pole_elbow.R": Vector((2.4, 3.2, 1.5)), "pole_elbow.L": Vector((-2.4, 3.2, 1.5))}

    def point(self, p):
        return self.T + self.R @ Vector(p)


def _t0():
    t = Vector((C.x, 0, C.z)) - yaw_m(GROUND_YAW) @ Vector((CONTACT[38].x, 0, CONTACT[38].z))
    return Vector((t.x, 0, t.z))


def _th():
    t = swing_T(0.0)
    return Vector((t.x, 0, t.z))


TLAND = Vector((0, 0, 0))


def ground_T(f):
    """Where his own space sits on the floor (x, z), outside the swing."""
    if f <= 38:
        return _t0() * smooth(8, 38, f)            # the lope carries him toward the crowd, bounce by bounce
    if f < 59:
        return _t0()
    if f < GRAB:
        return _t0().lerp(_th(), smooth(58.5, 61, f))
    if f <= 106:
        return TLAND.copy()
    return TLAND.lerp(Vector((0, 0, 0)), smooth(106, 119, f))       # pushed back to his mark while he floats


def ground_yaw(f):
    if f <= 9:
        return GROUND_YAW * smooth(1, 8, f)
    if f < 59:
        return GROUND_YAW
    if f < GRAB:
        return GROUND_YAW + (SWING_YAW - GROUND_YAW) * smooth(58.5, 61.5, f)
    if f <= 120:
        return SWING_YAW + (END_YAW - SWING_YAW) * smooth(108, 118, f)
    if f <= 152:
        return END_YAW
    return END_YAW + (-360.0 - END_YAW) * smooth(152, 158.5, f)      # on round to the crowd: a whole turn


# ---- the floor before the ball stops and through THE MISS (his own space) --------------------------
PRE = {
    "pelvis": {0: (0, -0.157, 0), 2: (0, -0.35, 0), 4: (0, 0.12, 0), 6: (0, 0.05, 0), 8: (0, -0.32, 0), 10: (0, -0.22, 0),
               14: (0, -0.42, 0.05), 19: (0, 0.0, 0), 25: (0, -0.48, 0.05), 31: (0, 0.05, 0), 38: (0.05, -0.55, 0.08),
               42: (0.05, -0.38, 0.0), 46: (0, -0.3, -0.05), 47: (0, -0.25, -0.05), 49: (0.02, -0.5, -0.2), 50: (0.02, -0.55, -0.45),
               51: (0.0, -0.5, -0.6), 53: (0.0, -0.42, -0.55), 55: (0, -0.35, -0.5), 56: (0, -0.15, -0.15), 57: (0, -0.2, -0.05),
               58: (0, -0.22, -0.05), 59: (0, -0.6, 0.0), 60: (0, -0.95, 0.05), 61: (0, -1.05, 0.1), 62: (0, 0.25, 0)},
    "lean": {0: (0, 0, 0), 10: (0, 0, 0), 14: (-6, 0, 0), 19: (0, 0, 0), 25: (-6, 0, 0), 31: (0, 0, 0), 38: (-10, 0, 0),
             46: (-4, 0, 0), 47: (-3, 0, 0), 49: (-12, 0, 0), 50: (-16, 0, 0), 51: (-10, 0, 0), 55: (-6, 0, 0), 56: (8, 0, 0),
             58: (6, 0, 0), 59: (-12, 0, 0), 60: (-26, 0, 0), 61: (-30, 0, 0), 62: (6, 0, 0)},
    "chest": {0: STANCE["chest"], 3: (-6, 0, 0), 5: (-18, 10, 0), 8: (-16, 0, 0), 10: (-15, 0, 0), 14: (-22, 0, 0),
              19: (-12, 0, 0), 25: (-22, 0, 0), 31: (-10, 0, 0), 38: (-28, 0, 0), 42: (-20, 0, 0), 46: (-15, 0, 0),
              47: (-12, 0, 0), 49: (-26, 0, 0), 50: (-28, 0, 0), 52: (-22, 0, 0), 54: (-16, 0, 0), 55: (-8, 0, 0),
              56: (12, 0, 0), 58: (10, 0, 0), 59: (-4, 0, 0), 61: (-10, 0, 0), 62: (4, 0, 0)},
    "head": {0: STANCE["head"], 3: (8, 0, 0), 5: (-10, 10, 0), 8: (-10, -12, 0), 14: (-20, -20, 0), 25: (-20, -20, 0),
             38: (-22, -22, 0), 42: (-10, -22, 0), 46: (-22, -25, 0), 48: (-26, -28, 0), 50: (-30, -26, 0), 51: (-40, -18, 0),
             53: (-42, -16, 0), 54: (-25, -24, 0), 55: (8, -28, 2), 56: (46, -30, 6), 58: (44, -30, 6), 59: (40, -15, 0),
             61: (30, 0, 0), 62: (35, 0, 0)},
    "wristL": {3: V(-0.85, 3.9, -1.3), 5: V(-0.85, 3.2, -1.4), 7: V(-0.85, 2.75, -1.45), 9: V(-1.3, 2.8, -0.9),
               11: V(-1.55, 2.9, -0.4), 25: V(-1.6, 3.0, -0.3), 38: V(-1.7, 2.8, -0.2), 46: V(-1.55, 2.7, -0.4),
               49: V(-1.6, 3.0, -0.2), 50: V(-1.75, 3.3, -0.6), 52: V(-1.5, 2.7, -0.4), 55: V(-1.5, 2.7, -0.4),
               56: V(-1.75, 3.9, -0.7), 58: V(-1.7, 3.8, -0.7), 59: V(-1.5, 2.7, -0.3), 60: V(-1.35, 2.15, 0.15),
               61: V(-1.3, 1.95, 0.35), 62: V(-1.1, 5.1, -0.75)},
    "handL": {3: (-20, 0, -10), 7: (0, 0, -10), 9: (0, 0, 0), 55: (0, 0, 0), 56: (-60, 0, 0), 58: (-60, 0, 0), 59: (0, 0, 0),
              61: (-30, 0, 0), 62: (150, 0, 0)},
    "wristR": {38: V(1.6, 2.05, 0.1), 40: V(1.55, 2.3, -0.2), 43: V(1.45, 3.2, -0.7), 46: V(1.45, 3.7, -0.8),
               47: V(1.5, 3.95, -0.85), 48: V(1.55, 3.2, -0.95), 49: V(1.6, 2.45, -1.05), 50: V(1.55, 2.5, -1.05),
               51: V(1.3, 3.0, -1.1), 52: V(1.15, 3.3, -1.0), 54: V(1.15, 3.35, -0.95), 55: V(1.25, 3.5, -0.85),
               56: V(1.6, 4.3, -0.6), 58: V(1.55, 4.2, -0.6), 59: V(1.5, 2.7, -0.3), 60: V(1.35, 2.15, 0.15),
               61: V(1.3, 1.95, 0.35), 62: V(1.1, 5.1, -0.75)},
    "handR": {38: (-30, 0, 0), 43: (0, 0, 0), 47: (0, 0, 0), 49: (-15, 0, 0), 50: (-10, 0, 0), 51: (-110, 0, -10),
              52: (-150, 0, -10), 54: (-150, 0, -10), 55: (-90, 0, 0), 56: (-40, 0, 0), 58: (-40, 0, 0), 59: (0, 0, 0),
              61: (-30, 0, 0), 62: (150, 0, 0)},
    "footR": {0: (FOOT_X, 0, 0), 2: (FOOT_X, 0, 0), 4: (0.55, 0.35, -0.05), 6: (0.6, 0.2, -0.15), 8: (0.6, 0, -0.2),
              14: (0.6, 0, -0.2), 16: (0.6, 0.35, -0.6), 19: (0.6, 0.45, -0.7), 22: (0.6, 0.1, -0.5), 25: (0.6, 0, -0.3),
              28: (0.6, 0.45, 0.3), 31: (0.6, 0.6, 0.25), 35: (0.6, 0.15, -0.2), 38: (0.62, 0, -0.35), 49: (0.62, 0, -0.35),
              50: (0.62, 0.3, -0.75), 51: (0.62, 0, -1.0), 55: (0.62, 0, -1.0), 56: (0.62, 0.2, -0.75), 57: (0.62, 0, -0.6),
              58: (0.62, 0, -0.6), 59: (0.6, 0.25, -0.35), 60: (0.55, 0, -0.1), 62: (0.45, 0, -0.1)},
    "footL": {0: (-FOOT_X, 0, 0), 2: (-FOOT_X, 0, 0), 4: (-0.55, 0.35, 0.05), 6: (-0.6, 0.2, 0.1), 8: (-0.55, 0, 0.25),
              14: (-0.55, 0, 0.3), 16: (-0.55, 0.45, 0.5), 19: (-0.55, 0.5, 0.4), 22: (-0.55, 0.15, 0.2), 25: (-0.55, 0, 0.3),
              28: (-0.55, 0.5, -0.5), 31: (-0.55, 0.65, -0.6), 35: (-0.55, 0.15, -0.1), 38: (-0.55, 0, 0.3), 55: (-0.55, 0, 0.3),
              56: (-0.55, 0.25, 0.55), 57: (-0.55, 0, 0.7), 58: (-0.55, 0, 0.7), 59: (-0.55, 0.25, 0.4), 60: (-0.55, 0, 0.1),
              62: (-0.45, 0, 0.1)},
    "pitchR": {0: 0, 14: 0, 16: -30, 19: -40, 22: -10, 25: 0, 28: -20, 31: -35, 35: -5, 38: 0, 49: 0, 50: -20, 51: 0, 55: 0,
               56: -15, 57: 0, 58: 0, 59: -15, 60: 0, 61: 0, 62: -45},
    "pitchL": {0: 0, 14: 0, 16: -25, 19: -35, 22: -10, 25: 0, 28: -25, 31: -40, 35: -5, 38: 0, 49: 0, 50: -25, 51: -15, 55: -10,
               56: -20, 57: 0, 58: 0, 59: -15, 60: 0, 61: 0, 62: -45},
    "lift": {0: 0.0, 2: 0.0, 4: 0.3, 6: 0.0, 14: 0.0, 18: 0.35, 22: 0.0, 25: 0.0, 30: 0.6, 35: 0.0},
}

# ---- after the landing (his own space) --------------------------------------------------------------
WIND = {"pelvis": V(0, -1.0, 0.1), "lean": (16, 0, 0), "chest": (16, 0, 0), "head": (8, 0, 0),
        "wrists": {"R": V(1.22, 4.15, 0.85), "L": V(-1.22, 4.15, 0.85)}, "hand": (-160, 0, 0),
        "feet": {"R": V(0.55, 0, -0.45), "L": V(-0.55, 0, 0.4)}}
POST = {
    "pelvis": {100: WIND["pelvis"], 101: V(0, -0.95, 0.12), 102: V(0, -0.9, 0.15), 103: V(0, -0.6, -0.2), 104: V(0, -0.7, -0.3),
               105: V(0, -0.85, -0.3), 107: V(0, -0.2, -0.1), 112: V(0, 0.0, 0), 117: V(0, -0.05, 0), 120: V(0, -0.55, 0.05), 122: V(0, -0.65, 0.05),
               124: V(0, -0.6, 0.05), 130: V(0, -0.35, 0), 136: V(0, -0.6, 0.05), 142: V(0, -0.35, 0), 148: V(0, -0.62, 0.05),
               152: V(0, -0.3, 0), 155: V(0, -0.42, 0.08), 157: V(0, -0.25, 0), 159: V(0, -0.157, 0)},
    "lean": {100: WIND["lean"], 101: (18, 0, 0), 102: (20, 0, 0), 103: (-6, 0, 0), 104: (-18, 0, 0), 105: (-22, 0, 0),
             107: (10, 0, 0), 112: (8, 0, 0), 117: (0, 0, 0), 120: (-8, 0, 0), 124: (-12, 0, 0), 150: (-8, 0, 0),
             152: (-4, 0, 0), 155: (-22, 0, 0), 157: (-6, 0, 0), 159: (0, 0, 0)},
    "chest": {100: WIND["chest"], 101: (18, 0, 0), 102: (20, 0, 0), 103: (-15, 0, 0), 104: (-34, 0, 0), 105: (-38, 0, 0),
              107: (6, 0, 0), 112: (10, 0, 0), 117: (-5, 0, 0), 120: (-18, 0, 0), 124: (-26, 0, 0), 130: (-18, 0, 0),
              136: (-26, 0, 0), 142: (-18, 0, 0), 148: (-28, 0, 0), 152: (-12, 0, 0), 155: (-28, 0, 0), 157: (-18, 0, 0),
              159: STANCE["chest"]},
    "head": {100: WIND["head"], 102: (10, 0, 0), 103: (-5, 0, 0), 105: (-25, 0, 0), 107: (20, -10, 0), 112: (35, -15, 0),
             117: (20, -20, 0), 120: (-10, -18, 0), 150: (-12, -18, 0), 152: (0, -5, 0), 155: (-12, 0, 0), 159: STANCE["head"]},
    "lift": {105: 0.0, 107: 0.95, 110: 1.9, 112: 2.2, 114: 2.1, 116: 1.6, 118: 0.85, 119: 0.35, 120: 0.0},
    "wristL": {100: WIND["wrists"]["L"], 102: V(-1.22, 4.25, 0.95), 103: V(-1.15, 4.6, -0.6), 104: V(-1.05, 3.4, -1.4),
               105: V(-1.05, 2.8, -1.4), 107: V(-1.9, 3.6, -0.2), 112: V(-2.0, 4.3, 0.1), 117: V(-1.8, 3.6, -0.3),
               120: V(-1.6, 3.0, -0.4), 150: V(-1.6, 3.0, -0.4), 152: V(-1.4, 2.9, -0.2), 156: V(-1.1, 2.4, 0.75)},
    "handL": {100: WIND["hand"], 102: WIND["hand"], 103: (120, 0, 0), 105: (70, 0, 0), 107: (0, 0, -40), 117: (0, 0, -10),
              120: (0, 0, 0), 156: (0, 0, 0)},
    "wristR": {100: WIND["wrists"]["R"], 102: V(1.22, 4.25, 0.95), 103: V(1.15, 4.6, -0.6), 104: V(1.05, 3.4, -1.4),
               105: V(1.05, 2.8, -1.4), 107: V(1.9, 3.6, -0.2), 112: V(2.0, 4.3, 0.1), 116: V(1.7, 5.0, -0.5),
               118: V(1.45, 4.5, -0.55), 120: V(1.4, 3.8, -0.55)},
    "handR": {100: WIND["hand"], 102: WIND["hand"], 103: (120, 0, 0), 105: (70, 0, 0), 107: (0, 0, 40), 114: (0, 0, 10),
              116: (160, 0, 0), 118: (60, 0, 0), 120: (0, 0, 0)},
}


def stance_pose(p):
    p.pelvis = Vector((0, STANCE["hips_y"], 0))
    p.lean, p.chest, p.head = (0, 0, 0), STANCE["chest"], STANCE["head"]
    p.wrists = dict(STANCE_WRIST)
    p.hands = dict(STANCE_HAND)


STANCE_WRIST, STANCE_HAND = {}, {}
BALL = {}          # frame -> ("free", root point) or ("hold", side)
MEMO = {}
TOE = 0.5


def tiptoe(pos, pitch):
    """A foot control for a heel off the floor: the ball of the foot stays where it is (his space)."""
    pos = Vector(pos)
    if pitch < 0:
        a = math.radians(pitch)
        pos = Vector((pos.x, pos.y - TOE * math.sin(a), pos.z - TOE + TOE * math.cos(a)))
    return pos, (pitch, 0.0, 0.0)


def q_of(h):
    return h if isinstance(h, Quaternion) else (huss_anim.angles(*h).to_quaternion() if isinstance(h, tuple) else h.to_quaternion())


def floor_pose(f, p):
    p.R = yaw_m(ground_yaw(f))
    t = ground_T(f)
    p.T = Vector((t.x, keyed(PRE["lift"], f), t.z))
    p.pelvis = keyed(PRE["pelvis"], f)
    p.lean = tuple(keyed(PRE["lean"], f))
    p.chest, p.head = tuple(keyed(PRE["chest"], f)), tuple(keyed(PRE["head"], f))
    p.feet["R"] = tiptoe(keyed(PRE["footR"], f), keyed(PRE["pitchR"], f))
    p.feet["L"] = tiptoe(keyed(PRE["footL"], f), keyed(PRE["pitchL"], f))
    # left arm: from the stance into the press (LIGHTS DOWN), then the table
    if f <= 3:
        u = smooth(0, 3, f)
        p.wrists["L"] = STANCE_WRIST["L"].lerp(PRE["wristL"][3], u)
        p.hands["L"] = STANCE_HAND["L"].slerp(q_of(PRE["handL"][3]), u).to_matrix()
    else:
        p.wrists["L"] = keyed(PRE["wristL"], f)
        p.hands["L"] = huss_anim.angles(*keyed(PRE["handL"], f))
    # right arm: the stance (holding), then on top of the ball while it is in reach, then the table
    if f <= 8:
        u = smooth(0, 8, f)
        top = Vector((CONTACT[14].x, 3.05 + 0.944, CONTACT[14].z + 0.2))
        p.wrists["R"] = STANCE_WRIST["R"].lerp(top, u)
        p.hands["R"] = STANCE_HAND["R"].slerp(Quaternion(), u).to_matrix()
    elif f < 38:
        b = Vector((CONTACT[14].x, dribble_y(f) - keyed(PRE["lift"], f), CONTACT[14].z))
        floor_h = 3.05 + keyed(PRE["pelvis"], f).y + 0.157
        y = max(b.y + 1.04, floor_h)
        p.wrists["R"] = Vector((b.x + 0.05, y, b.z - 0.05))
        p.hands["R"] = huss_anim.angles(-10 if b.y + 1.04 >= floor_h else 0, 0, 0)
    else:
        p.wrists["R"] = keyed(PRE["wristR"], f)
        p.hands["R"] = huss_anim.angles(*keyed(PRE["handR"], f))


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
    tuck = {63: 1.0, 64: 0.7, 65: 0.35, 66: 0.1}.get(f, 0.0)          # the jump's knees straighten into the hang
    for s in ("R", "L"):
        x, y, z = FEET_LONG[s]
        p.feet[s] = (Vector((x, y + 0.5 * tuck, z + 0.45 * tuck)), (POINT + 20 * tuck, 0.0, 0.0))
    p.poles["pole_elbow.R"] = Vector((3.0, 4.6, 0.3))
    p.poles["pole_elbow.L"] = Vector((-3.0, 4.6, 0.3))
    p.poles["pole_knee.R"] = Vector((0.5, 1.2, -3.0))
    p.poles["pole_knee.L"] = Vector((-0.5, 1.2, -3.0))


PIKE = {96: 0.0, 97: 0.6, 98: 1.0, 99: 0.55, 100: 0.0}


def tip_pose(f, p, ph):
    """97-100: piked off the handstand and down the front; the ball comes with him; deep knees on 100."""
    swing_pose(f, p, ph)
    u = smooth(98, 100, f)
    pk = PIKE[f]
    p.pelvis = Vector((0, 0, 0)).lerp(WIND["pelvis"], u)
    p.lean = tuple(Vector((-10 * pk, 0, 0)).lerp(Vector(WIND["lean"]), u))
    p.chest = tuple(Vector((-8 * pk, 0, 0)).lerp(Vector(WIND["chest"]), u))
    p.head = tuple(Vector((-10 * pk, 0, 0)).lerp(Vector(WIND["head"]), u))
    land = smooth(98.5, 100, f)
    for s in ("R", "L"):
        p.wrists[s] = W_GRIP[s].lerp(WIND["wrists"][s], u)
        p.hands[s] = q_of(HAND_UP).slerp(q_of(WIND["hand"]), u).to_matrix()
        x, y, z = FEET_LONG[s]
        long = Vector((x, y, z)) + Vector((0, 1.1 * pk, -1.5 * pk))    # the pike: legs forward of the body
        p.feet[s] = (long.lerp(WIND["feet"][s], land), (POINT * (1 - land), 0.0, 0.0))
    p.poles["pole_knee.R"] = Vector((0.6, 1.2, -3.0))
    p.poles["pole_knee.L"] = Vector((-0.6, 1.2, -3.0))


def post_pose(f, p):
    """101..161: the hold, the throw, the moon landing, the belt and the presentation."""
    p.R = yaw_m(ground_yaw(f))
    t = ground_T(f)
    p.T = Vector((t.x, keyed(POST["lift"], f), t.z))
    p.pelvis = keyed(POST["pelvis"], f)
    p.lean = tuple(keyed(POST["lean"], f))
    p.chest, p.head = tuple(keyed(POST["chest"], f)), tuple(keyed(POST["head"], f))
    p.wrists["L"] = keyed(POST["wristL"], f)
    p.hands["L"] = huss_anim.angles(*keyed(POST["handL"], f))
    if f <= CATCH:
        p.wrists["R"] = keyed(POST["wristR"], f)
        p.hands["R"] = huss_anim.angles(*keyed(POST["handR"], f))
    else:
        p.wrists["R"] = belt_wrist(f)
        p.hands["R"] = huss_anim.angles(-10, 0, 0)
    if f >= 151:
        k = smooth(151, 154, f)                                    # the ball on the back of the hand
        show_w, show_h = V(1.05, 3.65, -1.35), q_of((-175, 0, 0))
        w = p.wrists["R"].lerp(show_w, k)
        h = q_of(p.hands["R"]).slerp(show_h, k)
        home = smooth(155.5, 159, f)
        p.wrists["R"] = w.lerp(STANCE_WRIST["R"], home)
        p.hands["R"] = h.slerp(STANCE_HAND["R"], home).to_matrix()
        p.wrists["L"] = p.wrists["L"].lerp(STANCE_WRIST["L"], home)
        p.hands["L"] = q_of(p.hands["L"]).slerp(STANCE_HAND["L"], home).to_matrix()
    # feet: the landing stance, up with the float, home over the hop-turn at the end
    wide = {"R": V(0.55, 0, -0.45), "L": V(-0.55, 0, 0.4)}
    belt = {"R": V(0.62, 0, -0.3), "L": V(-0.6, 0, 0.35)}
    for s in ("R", "L"):
        home = Vector((FOOT_X if s == "R" else -FOOT_X, 0, 0))
        pos = wide[s].lerp(belt[s], smooth(112, 120, f)).lerp(home, smooth(152, 158, f))
        air = keyed({105: 0.0, 107: 0.45, 110: 0.6, 116: 0.5, 118: 0.3, 119.5: 0.05, 120: 0.0}, f) if IMPACT <= f <= 119 else 0.0
        hop = 0.28 * math.sin(math.pi * (f - 152) / 6.0) if 152 < f < 158 else 0.0
        if s == "L" and IMPACT < f < 119:
            air *= 0.7
        pos = pos + Vector((0, air + hop, 0))
        pitch = -35 * min(1.0, air / 0.35) - 30 * min(1.0, hop / 0.2)
        p.feet[s] = tiptoe(pos, pitch) if pitch < 0 and not air else (pos, (pitch, 0.0, 0.0))
    if f >= 159:
        stance_pose(p)
        p.feet = {"R": (Vector((FOOT_X, 0, 0)), (0.0, 0.0, 0.0)), "L": (Vector((-FOOT_X, 0, 0)), (0.0, 0.0, 0.0))}


def belt_y(f):
    """The ball's height in the belt (120..152), his own space: pushed down, up into the hand."""
    if f <= CATCH:
        return None
    prev = max([c for c in POUNDS if c <= f], default=None)
    nxt = min([c for c in POUNDS if c >= f], default=None)
    top, hand = 3.75, 3.05
    if prev is None:                                 # 120..124: the push from the catch
        return top - (top - BALL_R) * ((f - CATCH) / (POUNDS[0] - CATCH)) ** 1.8
    if nxt is not None and f > prev:
        up, ride = prev + 6, prev + 8
        if f <= up:
            return BALL_R + (hand - BALL_R) * (1 - (1 - (f - prev) / 6.0) ** 1.6)
        if f <= ride:
            return hand + (top - hand) * smooth(up, ride, f)
        return top - (top - BALL_R) * ((f - ride) / (nxt - ride)) ** 1.8
    if f == prev:
        return BALL_R
    return BALL_R + (top - BALL_R) * (1 - (1 - min(1.0, (f - prev) / 4.0)) ** 2)    # 148..152: up into the hand


def belt_xz(f):
    prev = max([c for c in POUNDS if c <= f], default=POUNDS[0])
    nxt = min([c for c in POUNDS if c > f], default=None)
    a = BELT[prev] if f >= POUNDS[0] else BELT[POUNDS[0]]
    if nxt is None or f < POUNDS[0]:
        return a
    return a.lerp(BELT[nxt], smooth(prev + 6, nxt - 2, f))


def belt_wrist(f):
    y = belt_y(f)
    xz = belt_xz(f)
    lift = 0.0
    return Vector((xz.x + 0.05, max(y + 1.04, 3.2) + lift, xz.z + 0.15))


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


def corners(take, part):
    c, size, m = part_box(take, part)
    return [c + m @ Vector((sx * size.x / 2, sy * size.y / 2, sz * size.z / 2)) for sx in (-1, 1) for sy in (-1, 1) for sz in (-1, 1)]


def lowest(take, part):
    return min(p.y for p in corners(take, part))


def box_gap(p, box):
    centre, size, m = box
    local = m.transposed() @ (Vector(p) - centre)
    out = Vector([max(abs(local[i]) - size[i] / 2, 0.0) for i in range(3)])
    if out.length > 0:
        return out.length
    return -min(size[i] / 2 - abs(local[i]) for i in range(3))


def hands_mid(take):
    cr = part_box(take, "RightHand")[0]
    cl = part_box(take, "LeftHand")[0]
    return (cr + cl) / 2


PARTS = ("Head", "UpperTorso", "LowerTorso", "RightUpperArm", "RightLowerArm", "RightHand", "LeftUpperArm",
         "LeftLowerArm", "LeftHand", "RightUpperLeg", "RightLowerLeg", "RightFoot", "LeftUpperLeg", "LeftLowerLeg", "LeftFoot")


# ======================================================================================================
# BUILD
# ======================================================================================================
def build(rebuild_rig=True, venue="party"):
    global TLAND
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

    BALL.clear()
    MEMO.clear()
    PTS.clear()
    for f in range(0, LAST + 1):
        p = Pose()
        stance_pose(p)
        ph = phi(f)
        if f < GRAB:
            floor_pose(f, p)
        elif f <= HAND1:
            swing_pose(f, p, ph)
        elif f <= LAND:
            tip_pose(f, p, ph)
        else:
            post_pose(f, p)
        if HAND1 < f <= LAND:
            # the ball (between his hands) leaves C and sinks with him until his feet meet the floor on LAND
            p.T = swing_T(ph)
            if f == LAND:
                p.T.y = -min((p.R @ p.feet[s][0]).y for s in ("R", "L"))
            else:
                if "ballL" not in MEMO:
                    q = Pose()
                    tip_pose(LAND, q, phi(LAND))
                    MEMO["ballL"] = -min((q.R @ q.feet[s][0]).y for s in ("R", "L")) + (q.R @ B_GRIP).y
                p.T.y += (MEMO["ballL"] - C.y) * smooth(HAND1, LAND, f) ** 1.3
        apply(take, f, p)
        if HAND1 < f <= LAND + 2:
            take.set_frame(f)
            low = min(lowest(take, part) for part in ("RightFoot", "LeftFoot", "Head", "RightHand", "LeftHand"))
            if low < 0 or f == LAND:
                p.T.y -= low
                apply(take, f, p)
        if f == LAND:
            TLAND = Vector((p.T.x, 0, p.T.z))
        # the ball
        if f <= 8 or f >= 152:
            BALL[f] = ("hold", "R")
        elif f < STOP:
            BALL[f] = ("free", Vector((p.T.x, 0, p.T.z)) + p.R @ Vector((CONTACT[14].x, dribble_y(f), CONTACT[14].z)))
        elif f <= HAND1:
            BALL[f] = ("free", C.copy())
        elif f <= THROW - 1:
            take.set_frame(f)
            k = 1 - smooth(HAND1, LAND, f)
            BALL[f] = ("free", hands_mid(take) + p.R @ Vector((0, 0.44 * k, 0)))
        elif f == THROW:
            BALL[f] = ("free", p.point(V(0, 4.9, -0.75)))
        elif f == THROW + 1:
            BALL[f] = ("free", p.point(V(0, 3.1, -1.95)))
        elif f == IMPACT:
            BALL[f] = ("free", p.point(V(0, BALL_R, -2.6)))
            MEMO["impact"] = BALL[f][1]
        elif f > CATCH:
            y, xz = belt_y(f), belt_xz(f)
            BALL[f] = ("free", p.point(Vector((xz.x, y, xz.z))))
    _moon_ball(take)
    # keys: the ball
    take.ball_hold(0, "R", 1)
    take.ball_hold(9, "R", 0)
    take.ball_hold(152, "R", 1)
    spin, spins = 0.0, {}
    for f in range(0, LAST + 1):
        mode, at = BALL[f]
        if mode == "free":
            take.ball_at(f, *at)
        if 9 < f <= STOP - 1:
            spin += 14.0                              # still from the stop: position and spin on the same frame
        elif HAND1 < f < 152:
            spin += 12.0
        spins[f] = spin
    spin_end = spins[151]
    for f in range(0, LAST + 1):
        take.ball_spin(f, spins[f] if f < 152 else spin_end, 0, 0)
    # the grip: 0 in the stance; on 152-158 it keeps the ball on the back of the hand, then eases home
    for f in range(0, 152):
        take.grip(f, "R", 0, 0, 0)
    for f in range(152, LAST + 1):
        take.set_frame(f)
        k = 1 - smooth(155.5, 159, f)
        if k <= 0:
            take.grip(f, "R", 0, 0, 0)
            continue
        c, size, m = part_box(take, "RightHand")
        on_top = c + m @ Vector((0, size.y / 2 + BALL_R + 0.02, 0)) if f > 152 else BALL[151][1]
        full = grip_to(take, f, "R", on_top)
        take.grip(f, "R", *(full * k))
    for name, frame in EVENTS.items():
        take.event(name, frame)
    take.fix_quaternions()
    cameras(take, venue)
    _restyle_all(take)
    scene.frame_set(0)
    return take


def _moon_ball(take):
    """105..120: off the floor up and back over him and down into his right hand (the catch on 120)."""
    take.set_frame(CATCH)
    c, size, m = part_box(take, "RightHand")
    catch = c + m @ Vector((0, -(size.y / 2 + BALL_R), 0))
    start = MEMO["impact"]
    for f in range(IMPACT + 1, CATCH + 1):
        u = (f - IMPACT) / (CATCH - IMPACT)
        BALL[f] = ("free", start.lerp(catch, u) + Vector((0, 6.2 * 4 * u * (1 - u) * (1 - 0.25 * u), 0)))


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
# THE CAMERA: one far, long lens on his left at the back of the stage
# ======================================================================================================
BAND = 0.822 * 0.96                    # the letterbox's band (bar 0.089), less a margin
LOCK_DIR = Vector((0.0, 0.06, 1.0)).normalized()   # from the ball toward the gate: the gate is behind the lens
SWING_DIST = 9.9
EYE_Z = 8.6                            # no lens past this (14 at scale 1.6: the party's gate)
MISS_FOV, MISS_SIZE = 30.0, 0.48
HIGH_FOV = 52.0
PTS = {}


def body_points(take, f):
    if f not in PTS:
        take.set_frame(f)
        pts = []
        for part in PARTS:
            pts += corners(take, part)
        PTS[f] = (pts, take.ball_where())
    return PTS[f]


def basis(eye, aim):
    return huss_anim.look_basis(eye, aim)


def extent(eye, aim, pts):
    fwd, right, top = basis(eye, aim)
    ys, xs = [], []
    for p in pts:
        d = p - eye
        z = max(d.dot(fwd), 1e-3)
        ys.append(d.dot(top) / z)
        xs.append(d.dot(right) / z)
    return min(ys), max(ys), min(xs), max(xs)


def fov_for(eye, aim, pts, band=BAND):
    y0, y1, _x0, _x1 = extent(eye, aim, pts)
    return math.degrees(2 * math.atan(max(abs(y0), abs(y1)) / band))


def size_of(eye, aim, fov, pts, length=False):
    """His height in the picture (share of its height); length=True: his longest extent, any direction."""
    y0, y1, x0, x1 = extent(eye, aim, pts)
    span = math.hypot(y1 - y0, x1 - x0) if length else (y1 - y0)
    return span / (2 * math.tan(math.radians(fov) / 2))


def fit_fov(take, f, eye, aim, extra=(), band=0.62):
    pts, ball = body_points(take, f)
    return fov_for(eye, aim, list(pts) + [ball] + list(extra), band)


def camera_plan(take, venue):
    """Every frame's eye, aim and lens. The whole move is filmed from the gate's side of the stage,
    looking toward the crowd (the gate behind the lens), never past EYE_Z: the dribble; the miss
    closer on him with the stopped ball high in the picture; the swing and the handstand with the still
    ball pinned at the centre; the landing and the throw; low across the floor for FIRST LIGHT; then up
    to his front for the belt and the bow."""
    if ("plan", venue) in MEMO:
        return MEMO[("plan", venue)]
    ball = {f: take.ball_where(f) for f in range(0, LAST + 1)}

    def centre(frames, with_ball=True):
        pts = []
        for f in frames:
            pts += body_points(take, f)[0] + ([ball[f]] if with_ball else [])
        lo = Vector((min(p.x for p in pts), min(p.y for p in pts), min(p.z for p in pts)))
        hi = Vector((max(p.x for p in pts), max(p.y for p in pts), max(p.z for p in pts)))
        return (lo + hi) / 2, lo, hi, pts

    def eye_on(aim, up=0.0):
        e = aim + LOCK_DIR * ((EYE_Z - aim.z) / LOCK_DIR.z)
        return Vector((e.x, e.y + up, e.z))

    # the dribble (8..42): one slow push-in on him and his bounces
    aim_d, lo_d, hi_d, pts_d = centre(range(10, 43))
    eye_d0 = eye_on(aim_d, 1.5)
    fov_d = fov_for(eye_d0, aim_d, pts_d, band=0.7)
    # THE MISS (42..58): static, the stopped ball high in the picture
    aim_m, lo, hi, miss_pts = centre(range(46, 59), with_ball=False)
    aim_m = Vector((0.5 * (aim_m.x + C.x), 0.5 * (lo.y + C.y + BALL_R), 0.5 * (aim_m.z + C.z)))
    eye_m = eye_on(aim_m)
    fov_m = fov_for(eye_m, aim_m, miss_pts + [C + Vector((0, BALL_R, 0))])
    # aim lower so his feet sit on the band's foot and the ball rides high
    fwd, right, top = basis(eye_m, aim_m)
    y0, y1, _x0, _x1 = extent(eye_m, aim_m, miss_pts + [C + Vector((0, BALL_R, 0))])
    # the swing and the handstand: eye on the line through C, lens fitted to the whole circle
    eye_s = eye_on(C)
    swing_pts = []
    for f in range(GRAB, HAND1 + 1):
        swing_pts += body_points(take, f)[0]
    fov_s = fov_for(eye_s, C, swing_pts + [C + Vector((0, BALL_R, 0)), C - Vector((0, BALL_R, 0))])
    plan = {}
    for f in range(0, LAST + 1):
        if f <= 42:
            u = smooth(0, 42, f)
            e = eye_d0.lerp(eye_on(aim_d), 0.4 * u)
            a, fv = aim_d.copy(), fov_d * (1 - 0.06 * u)
            if f > 34:
                k = smooth(34, 42, f)
                e, a, fv = e.lerp(eye_m, k), a.lerp(aim_m, k), fv + (fov_m - fv) * k
        elif f <= 58:
            e, a, fv = eye_m.copy(), aim_m.copy(), fov_m
        elif f <= GRAB:
            u = smooth(58, GRAB, f)
            e, a, fv = eye_m.lerp(eye_s, u), aim_m.lerp(C, u), fov_m + (fov_s - fov_m) * u
        elif f <= HAND1:
            e, a, fv = eye_s.copy(), C.copy(), fov_s
        else:
            e, a, fv = None, None, None
        plan[f] = [e, a, fv]
    # the landing, the hold and the throw (97..105): the same eye, the aim comes down to him
    land_aim, _lo, _hi, pts_l = centre(range(LAND, IMPACT + 1))
    fov_l = max(46.0, fov_for(eye_s, land_aim, pts_l))     # no snap zoom onto the landing
    for f in range(HAND1 + 1, IMPACT + 1):
        u = smooth(HAND1, LAND + 3, f)
        plan[f] = [eye_s.copy(), C.lerp(land_aim, u), fov_s + (fov_l - fov_s) * u]
    # after FIRST LIGHT: the eye RISES on the gate's side, behind and above him, to look down about 37
    # degrees across the stage and the crowd, so the two arms are seen unrolling as a spiral with him in
    # the foreground coming down into it, feet first; then down to his front for the belt and the bow
    float_aim, _lo, _hi, pts_f = centre(range(IMPACT + 1, CATCH + 1), with_ball=False)
    spot = MEMO["impact"]
    high_eye = Vector((0.5 * (spot.x + float_aim.x) + 0.8, 12.5, EYE_Z))
    reach = (high_eye.y - 1.0) / math.tan(math.radians(37.0))
    aim_hi = Vector((spot.x, 1.0, EYE_Z - reach))
    belt_aim, _lo, _hi, pts_b = centre(range(CATCH, 151))
    belt_eye = eye_on(belt_aim, 1.2)
    bow_aim, _lo, _hi, pts_w = centre(range(151, LAST + 1))
    bow_eye = eye_on(bow_aim, 1.6)
    keys_e = {IMPACT: eye_s, 112: high_eye, 120: high_eye + V(0, -0.6, 0), 127: belt_eye, 150: belt_eye, LAST: bow_eye}
    keys_a = {IMPACT: land_aim, 112: aim_hi, 120: aim_hi + V(0, 0, 0.6), 127: belt_aim, 150: belt_aim, LAST: bow_aim}
    for f in range(IMPACT + 1, LAST + 1):
        plan[f] = [keyed(keys_e, f), keyed(keys_a, f), None]
    # their lenses: fitted on every frame to him and the ball, then smoothed (no lens that breathes); the
    # high shot at least HIGH_FOV, for the arms
    raw = {}
    for f in range(IMPACT + 1, LAST + 1):
        raw[f] = fit_fov(take, f, plan[f][0], plan[f][1], band=0.8 if f <= 122 else 0.62)
        if f <= 122:
            raw[f] = max(raw[f], HIGH_FOV * smooth(IMPACT, 112, f) + raw[f] * (1 - smooth(IMPACT, 112, f)) if f < 112 else HIGH_FOV)
    for f in range(IMPACT + 1, LAST + 1):
        near = [raw[g] for g in range(max(IMPACT + 1, f - 6), min(LAST, f + 6) + 1)]
        plan[f][2] = max(raw[f], sum(near) / len(near))
    k0 = plan[IMPACT + 1][2]
    for f in range(IMPACT + 1, IMPACT + 5):       # out of the throw's lens
        u = smooth(IMPACT, IMPACT + 4, f)
        plan[f][2] = max(raw[f], fov_l + (k0 - fov_l) * u)
    MEMO[("plan", venue)] = plan
    MEMO["plan"] = MEMO.get("plan") or plan
    MEMO["fovs"] = (fov_s, fov_s, fov_l, (eye_m - aim_m).length)
    return plan


def cameras(take, venue="party"):
    plan = camera_plan(take, venue)
    take.shot("A", 0, track=False)
    for f in range(0, LAST + 1):
        e, a, fv = plan[f]
        take.cam("A", f, tuple(e), tuple(a), fov=fv, up=(0, 1, 0))
    return plan


# ======================================================================================================
# CHECKS
# ======================================================================================================
def check(take):
    out = []
    still = max((take.ball_where(f) - C).length for f in range(STOP, HAND1 + 1))
    sp = [(take.ball_where(f) - take.ball_where(f - 1)).length for f in (44, 45, 46, 47, 48)]
    out.append("%s ball still %d-%d: off C by at most %.4f; speeds 44..48: %s" % ("!" if still > 1e-3 else " ", STOP, HAND1, still,
                                                                                 " ".join("%.2f" % v for v in sp)))
    out.append("  ball speeds 96..106: %s" % " ".join("%.2f" % (take.ball_where(f) - take.ball_where(f - 1)).length for f in range(96, 107)))
    worst = {"R": [9, 0, -9, 0], "L": [9, 0, -9, 0]}
    head = (9, 0)
    for f in range(GRAB, HAND1 + 1):
        take.set_frame(f)
        for s, part in (("R", "RightHand"), ("L", "LeftHand")):
            g = box_gap(C, part_box(take, part)) - BALL_R
            w = worst[s]
            if g < w[0]:
                w[0], w[1] = g, f
            if g > w[2]:
                w[2], w[3] = g, f
        head = min(head, (box_gap(C, part_box(take, "Head")) - BALL_R, f))
    for s in ("R", "L"):
        lo, flo, hi, fhi = worst[s]
        out.append("%s %s hand box to the still ball %d-%d: %.3f (%d) to %.3f (%d)" % (
            "!" if hi > 0.08 or lo < -0.12 else " ", s, GRAB, HAND1, lo, flo, hi, fhi))
    out.append("%s head box to the still ball: nearest %.3f on %d" % ("!" if head[0] < -0.02 else " ", head[0], head[1]))
    worst, misses = (0, 0, ""), {}
    for f in range(0, LAST + 1):
        take.set_frame(f)
        for side, part, ctl in (("R", "RightFoot", "ik_foot.R"), ("L", "LeftFoot", "ik_foot.L"), ("R", "RightHand", "ctl_hand.R"), ("L", "LeftHand", "ctl_hand.L")):
            miss = (take.pb[ctl].head - take.pb[part].head).length
            worst = max(worst, (miss, f, part))
            if miss > 0.06:
                misses.setdefault(part, []).append("%d:%.2f" % (f, miss))
    out.append("%s worst IK miss %.3f on %d (%s)" % ("!" if worst[0] > 0.12 else " ", worst[0], worst[1], worst[2]))
    for part, frames in misses.items():
        out.append("  IK misses over 0.06 for %s: %s" % (part, frames[:24]))
    low = []
    for f in range(0, LAST + 1):
        take.set_frame(f)
        for part in ("RightFoot", "LeftFoot", "RightHand", "LeftHand", "Head"):
            y = lowest(take, part)
            if y < -0.08:
                low.append("%d %s %.2f" % (f, part, y))
        if take.ball_where().y < BALL_R - 0.02:
            low.append("%d ball %.2f" % (f, take.ball_where().y))
    out.append("%s below the floor: %s" % ("!" if low else " ", ", ".join(low[:20]) or "nothing"))
    steps = [PHI[f + 1] - PHI[f] for f in range(SWING0, HAND0)]
    out.append("  swing degrees a frame %d..%d: %s" % (SWING0, HAND0, " ".join("%.0f" % s for s in steps)))
    plan = MEMO.get("plan")
    if plan:
        sizes = []
        for f in range(0, LAST + 1):
            e, a, fv = plan[f]
            sizes.append((size_of(e, a, fv, body_points(take, f)[0], length=GRAB <= f <= HAND1), f))
        fs, fh, fl, dm = MEMO["fovs"]
        out.append("  lenses: swing %.1f, handstand %.1f, landing %.1f; miss distance %.1f" % (fs, fh, fl, dm))
        for a, b, name in ((0, 45, "dribble"), (46, 58, "miss"), (GRAB, HAND0, "swing"), (HAND0 + 1, HAND1, "handstand"),
                           (HAND1 + 1, IMPACT, "landing/throw"), (IMPACT + 1, LAST, "after")):
            seg = [s for s in sizes if a <= s[1] <= b]
            out.append("%s body size %s %d-%d: %.2f (%d) to %.2f" % ("!" if min(seg)[0] < 0.30 else " ", name, a, b, min(seg)[0], min(seg)[1], max(seg)[0]))
        out.append("  sizes 106-124: " + " ".join("%d:%.2f" % (f, s_) for s_, f in sizes if 106 <= f <= 124))
    return out
