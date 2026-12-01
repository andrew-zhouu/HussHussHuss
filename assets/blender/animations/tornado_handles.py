"""TORNADO HANDLES, "THE EYE": the choreography, as keyframes on the R15 proxy rig (move 5).

Run inside Blender (tools/blender must be on sys.path; see assets/README.md):

    import tornado_handles
    take = tornado_handles.build()             # rig + stage + every key; the party's camera
    print("\\n".join(tornado_handles.check(take)))

The clip is 4.8 seconds at 30 fps (frames 0..143), the length Config gives move 5.
Direction: review/showoff-advanced/production/tornado/TORNADO_SPEC.md v1.1 (the lead, 2026-11-30).
Angles follow tools/blender/huss_anim.py: degrees, CFrame.Angles order, root space in studs.

ROUND 1, BLOCKING: the whole move with its real timing, the ball's whole path, the yaw table and the
camera on every frame. Not polished. Every channel is keyed on EVERY frame from the tables and
formulas below, so no spline invents an in-between.

He turns: the hips joint carries the yaw and every root-space control (feet, hands, poles, a free
ball) is turned with it (huss_anim.Facing). Positions below are in HIS OWN space as he faces on that
frame: x = his right, y = up, z = behind him. Where the spec holds 900 the yaw is 897: the engine
mishandles a joint rotation of exactly a half turn (foundations prototype, 2026-11-30).

The beats (spec section 5)
    0           STANCE        the game's HUSS stance, ball in the right hand
    1  -   9    WIND CHECK    left hand up beside the head, finger in the wind; the nod on 8-9
    10 -  14    THE DROP      up before down; the ball is pounded into the floor on 14
    15 -  27    ANKLES        one lap round both ankles (12 frames), a hinge from the hips, feet together
    27 -  36    KNEES         one lap at the knees (9 frames), the hinge opening to about 55 degrees
    36 -  43    WAIST         one lap at the waist (7 frames), a true exchange behind the back
    43 -  54    LASSO         two laps overhead on the long right arm; from 49 it drags him round
    54 -  63    PIROUETTE     the ball pulled to the chest, the turn rate jumps; 720 degrees by 63
    63          THE BRAKE     the arms fly open, the right foot stamps; he faces the crowd
    64 -  66    the settle    the left arm thrusts the ball up onto the fingertip
    67 -  81    THE EYE       a statue: no joint moves; only the ball spins
    82 -  84    THE WIND-UP   up before down: stretch, flick, palm over the ball
    85 -  86    THE STRIKE    two frames of fall that speed up; the ball leaves the hand on 86
    87          THE POUND     a sumo squat, ball and feet on the floor together
    87 -  89    the weight    the hips sink on to 89; the head snaps up on 88
    90 -  97    THE RISE      he rises turning 177 on the ball of the left foot under the ball
    98          THE CATCH     the ball lands on the left fingertip, the arm long; it gives to 100
    99 - 128    THREE STROKES the right hand keeps it spinning (huss1 102, huss2 115, huss3 128)
    128 - 134   the pop       the third stroke becomes the presenting sweep; the ball onto the left hip on 132
    134 - 139   THE FORECAST  the weather presenter
    140 - 143   the turn back one spin to the crowd, into the stance
"""
import importlib
import math

import bpy
from mathutils import Matrix, Quaternion, Vector

import huss_anim
import huss_review
import huss_rig
import huss_scene

NAME = "TornadoHandles"
FPS = 30
LAST = 143
VENUES = ("party", "overtime")

# ---- events (spec v1.1 section 5) -------------------------------------------------------------------
EVENTS = {"takeoff": 10, "drop": 14, "ring1": 27, "ring2": 36, "ring3": 43, "ring4": 49, "drag": 49, "ring5": 54,
          "tuck": 55, "brake": 63, "eye": 67, "windup": 82, "impact": 87, "turn": 90, "catch": 98,
          "huss1": 102, "huss2": 115, "huss3": 128, "forecast": 134}
KEY_POSES = {6: "WIND CHECK", 14: "DROP", 18: "ANKLES front", 23: "ANKLES back", 32: "KNEES", 40: "WAIST",
             51: "LASSO", 56: "TUCK", 63: "BRAKE", 74: "EYE", 84: "WIND-UP", 87: "POUND", 94: "RISE",
             115: "STROKE", 137: "FORECAST"}
BEATS = [("STANCE", 0, 0), ("WIND CHECK", 1, 9), ("DROP", 10, 14), ("ANKLES", 15, 26), ("KNEES", 27, 35),
         ("WAIST", 36, 42), ("LASSO", 43, 53), ("PIROUETTE", 54, 62), ("BRAKE", 63, 66), ("THE EYE", 67, 81),
         ("WIND-UP", 82, 84), ("STRIKE", 85, 86), ("POUND", 87, 89), ("RISE", 90, 97), ("CATCH", 98, 100),
         ("STROKES", 101, 127), ("POP", 128, 133), ("FORECAST", 134, 138), ("TURN BACK", 139, 140), ("STANCE", 141, 143)]


def beat_of(f):
    name = ""
    for label, a, b in BEATS:
        if a <= f <= b:
            name = label
    return name


# ---- the stand-in (r15_default) -----------------------------------------------------------------------
BALL_R = huss_rig.BALL_RADIUS                       # 0.75
HAND_END = 0.2896                                   # wrist pivot to the end of the hand part
GRIP_FROM_WRIST = Vector((0.0, -0.1316 + huss_rig.GRIP_OFFSET[1], huss_rig.GRIP_OFFSET[2]))    # (0, -0.944, -0.2)
FINGER_GAP = 0.08                                   # the ball sits this far over the end of the hand
TIP_REACH = 0.1316 + 0.1579 + FINGER_GAP + BALL_R   # wrist to the balanced ball's centre, along the hand (1.12)
# The left grip moved from the carry point (palm) to "on the fingertip": one radius plus the gap past the end
# of the hand, on the hand's own line (hand space, Roblox axes at rest: -y runs along the fingers).
FINGERTIP_GRIP = (0.0, -(0.1579 + FINGER_GAP + BALL_R) - huss_rig.GRIP_OFFSET[1], -huss_rig.GRIP_OFFSET[2])
PELVIS_REST = Vector((0.0, 2.1924, 0.0))
SHOULDER = {"R": Vector((0.9716, 4.04, 0.0)), "L": Vector((-0.9716, 4.04, 0.0))}   # pivots at rest, his space
FOOT_X = 0.4979
G = 196.2 / (FPS * FPS)                             # gravity, studs per frame squared (0.218)

# The game's stance (CharacterFX.computeHussPose, stance 1, pump 0): the Meteor's STANCE, exactly.
STANCE = {"hips_y": -0.157, "chest": (-17, 0, 0), "head": (14, 0, 0),
          "shoulder.R": (20, 0, 7), "elbow.R": 49, "shoulder.L": (49, 0, -9), "elbow.L": 83}

# ---- the yaw (spec 5), degrees, + = he turns to his left ------------------------------------------------
YAW_DRAG = {49: 0, 50: 6, 51: 18, 52: 38, 53: 66, 54: 105, 55: 150, 56: 208, 57: 274, 58: 346, 59: 421,
            60: 497, 61: 573, 62: 648, 63: 720}
BACK = 897.0                                        # the spec's 900, 3 short of an exact half turn (lead, v1.1 B)
# v3 (lead, round 4 note 1): the game blends the joints back to the stance over the clip's last frames, the short way
# round; the turn back is COMPLETE before that window: 897 held to 138, then 955, 1030, and the stance from 141.
YAW_BACK = {139: 955, 140: 1030, 141: 1080, 142: 1080, 143: 1080}
PIVOT_DRAG = (-0.95, -0.25)                         # under the ball of the left foot, 49-89
PIVOT_RISE = (-0.35, -0.62)                         # the left foot's spot for the rise and the turn back, 90-143
STROKE_O = Vector((0.22, 0.0, -0.62))               # the stroke stance's middle in his own space after the rise


def _smooth(t):
    t = min(1.0, max(0.0, t))
    return t * t * (3 - 2 * t)


def yaw(f):
    if f < 49:
        return 0.0
    if f <= 63:
        return float(YAW_DRAG[f])
    if f <= 90:
        return 720.0
    if f <= 97:
        return 720.0 + (BACK - 720.0) * _smooth((f - 90) / 7.0)    # fastest in the middle
    if f <= 138:
        return BACK
    return float(YAW_BACK[f])


def pivot(f):
    if f < 49:
        return (0.0, 0.0)
    if f < 90:
        return PIVOT_DRAG
    return PIVOT_RISE


# ---- the laps (spec 5 and 7): the ball's lap angle, frame by frame -----------------------------------
# Seen from above: 0 = at his right, 90 = in front, 180 = at his left, 270 = behind; it only increases.
# The increments (degrees a frame) never fall from 15 to 54. Ends as the spec: 15: 45, 27: 405, 36: 765,
# 43: 1125, 49: 1485, 54: 1845. Inside a lap the angle is measured about that lap's own centre.
STEPS = {"ankles": [20, 22.5, 25, 28, 31, 32, 33, 33.5, 33.5, 33.5, 34, 34],           # 16..27
         "knees": [35, 36.5, 38, 39.5, 40.5, 41, 42, 43, 44.5],                          # 28..36
         "waist": [46, 48.5, 50.5, 52, 53, 54.5, 55.5],                                  # 37..43
         "lasso1": [56.5, 58, 59.5, 61, 62, 63],                                         # 44..49
         "lasso2": [63, 67, 72, 78, 80]}                                                 # 50..54 (the reel: rising)
THETA = {15: 45.0}
for _name in ("ankles", "knees", "waist", "lasso1", "lasso2"):
    for _step in STEPS[_name]:
        _f = max(THETA) + 1
        THETA[_f] = THETA[_f - 1] + _step


def lap_name(f):
    if 15 <= f <= 27:
        return "ankles"
    if 27 < f <= 36:
        return "knees"
    if 36 < f <= 43:
        return "waist"
    if 43 < f <= 49:
        return "lasso1"
    if 49 < f <= 54:
        return "lasso2"
    return None


def _oval(theta, cx, cz, ax, zf, zb, h):
    """A point of an oval lap: semi-axis ax across, zf in front and zb behind, blended smoothly."""
    t = math.radians(theta)
    s = math.sin(t)
    az = (zf + zb) / 2 + (zf - zb) / 2 * s
    return Vector((cx + ax * math.cos(t), h, cz - az * s))


# THE ROPE (spec v1.2, 43-54): the ball leaves the right hand on 44-45 and circles him on its own about
# the vertical through his pelvis, in STAGE space (its lap angle does not turn with him): radius and
# height per frame. It opens as it climbs, then he reels it in and it comes down to where both hands meet
# it overhead on 54 (6.0: the highest a pair of straight arms reaches on this rig).
ROPE_R = {44: 1.6, 45: 2.2, 46: 2.4, 47: 2.8, 48: 3.1, 49: 3.3, 50: 3.4, 51: 3.0, 52: 2.5, 53: 1.7, 54: 0.9}
ROPE_H = {44: 3.7, 45: 5.0, 46: 5.4, 47: 5.85, 48: 6.1, 49: 6.3, 50: 6.55, 51: 6.7, 52: 6.65, 53: 6.5, 54: 6.4}


# v3 (lead, round 4 note 4): the oval opens where the ball would pass inside a leg's box (the game's blocky rig is
# the stand-in's, and the game draws between clip frames): studs pushed out from the lap's centre, per frame,
# measured on whole and half frames (v3_check.py) and written here.
LAP_OPEN = {15: 0.69, 16: 0.38, 17: 0.12, 19: 0.28, 20: 0.28, 21: 0.35, 22: 0.35, 23: 0.3, 24: 0.4, 25: 0.38, 26: 0.22,
            27: 0.22, 28: 0.16, 29: 0.34, 30: 0.34, 31: 0.26, 32: 0.26, 33: 0.21, 34: 0.27, 35: 0.28, 36: 0.28, 37: 0.21,
            38: 0.21, 39: 0.1}
for _f in list(range(15, 44)):                       # eased: a neighbour's opening carries over at 0.7
    LAP_OPEN.setdefault(_f, 0.0)
LAP_OPEN = {_f: max(LAP_OPEN[_f], 0.7 * LAP_OPEN.get(_f - 1, 0.0), 0.7 * LAP_OPEN.get(_f + 1, 0.0)) for _f in LAP_OPEN}


def lap_ball(f, theta=None):
    """The ball's centre on its lap (his space) at frame f, opened by LAP_OPEN."""
    v = _lap_ball(f, theta)
    push = LAP_OPEN.get(f, 0.0)
    if v is not None and push:
        d = Vector((v.x, 0.0, v.z - {"ankles": 0.05, "knees": -0.15}.get(lap_name(f), 0.0)))
        if d.length > 1e-6:
            v = v + d.normalized() * push
    return v


def _lap_ball(f, theta=None):
    name = lap_name(f)
    th = THETA[f] if theta is None else theta
    if name == "ankles":
        u = (th - 45) / 360
        return _oval(th, 0.0, 0.05, 1.85, 1.50, 1.22, 0.82 + 0.10 * u - 0.07 * max(0.0, -math.sin(math.radians(th))))
    if name == "knees":
        # the front hand-over (28-29) is pulled in so both hands truly reach it; the back half dips under
        # the pushed-back hips
        u = (th - 405) / 360
        front = math.exp(-((((th % 360) - 95) / 30.0) ** 2))
        back = max(0.0, -math.sin(math.radians(th)))
        return _oval(th, 0.0, -0.15, 1.85 - 0.25 * front, 1.45 - 0.45 * front, 1.75, 0.92 + 0.6 * _smooth(u) + 0.25 * front - 0.25 * back)
    if name == "waist":
        u = (th - 765) / 360
        front = math.exp(-((((th % 360) - 95) / 30.0) ** 2))
        return _oval(th, 0.0, 0.0, 2.05 - 0.3 * front, 1.42 - 0.15 * front, 1.55, 1.52 + 0.88 * _smooth(u ** 0.6) + 0.35 * front)
    return None


def rope_ball(f, centre):
    """The rope's ball on frame f (44-54) in STAGE space, about `centre` (his pelvis, x and z)."""
    t = math.radians(THETA[f])
    r = ROPE_R[f]
    return Vector((centre[0] + r * math.cos(t), ROPE_H[f], centre[1] - r * math.sin(t)))


# ---- who has the ball (spec 6.3 and 7) ------------------------------------------------------------------
# "R" / "L" = in that hand (the ball rides in its grip), "free" = on its own path. A second hand that only
# touches it is in TOUCH. Laps: each hand carries its own side; both hands are on it for about 2 frames at
# the front hand-over; behind the ankles and the knees it is flicked free.
HOLDER = {}
for _f in range(0, LAST + 1):
    HOLDER[_f] = "R"
for _a, _b, _who in ((13, 14, "free"), (15, 17, "R"), (18, 21, "L"), (22, 24, "free"), (25, 28, "R"), (29, 31, "L"),
                     (32, 33, "free"), (34, 37, "R"), (38, 40, "L"), (41, 44, "R"), (45, 53, "free"), (54, 62, "R"),
                     (63, 85, "L"), (86, 97, "free"), (98, 128, "L"), (129, 132, "free"), (133, 140, "L"),
                     (141, 143, "R")):
    for _f in range(_a, _b + 1):
        HOLDER[_f] = _who
TOUCH = {17: "L", 18: "R", 28: "L", 29: "R", 37: "L", 40: "R", 41: "L",
         54: "L", 55: "L", 56: "L", 57: "L", 58: "L", 59: "L", 60: "L", 61: "L", 62: "L", 140: "R"}
FINGERTIP = set(range(66, 83)) | set(range(98, 129))        # the left grip is on the fingertip
STROKES = {102: 1, 115: 2, 128: 3}


def spin_rate(f):
    """Spin about the vertical, degrees a frame (spec 7): rolling with the laps, steady in the eye,
    jumping at each stroke (40, 60, 85, 110)."""
    if 15 < f <= 54:
        return THETA[f] - THETA[f - 1]
    if f <= 15:
        return 0.0 if f < 10 else 4.0 * (f - 9)
    if f <= 102:
        return 40.0
    if f <= 115:
        return 60.0
    if f <= 128:
        return 85.0
    if f <= 133:
        return 110.0
    if f >= 141:
        return 0.0                                     # in the stance's carry, still, exactly as on frame 0
    return max(12.0, 110.0 - 30.0 * (f - 133))         # trapped on the hip: it slows to a lazy turn
    # (apply() scales 134-140 so the ball has turned a whole number of times by 140)


# ---- small helpers ---------------------------------------------------------------------------------
def track(keys, f):
    """A value given as {frame: value}: smoothstep between neighbouring keys (numbers or tuples)."""
    frames = sorted(keys)
    if f <= frames[0]:
        return keys[frames[0]]
    if f >= frames[-1]:
        return keys[frames[-1]]
    for a, b in zip(frames, frames[1:]):
        if a <= f <= b:
            t = _smooth((f - a) / (b - a))
            va, vb = keys[a], keys[b]
            if isinstance(va, (int, float)):
                return va + (vb - va) * t
            return tuple(x + (y - x) * t for x, y in zip(va, vb))


def S(x, y, z):
    """A point of the stroke stance (authored about his middle) in his own space after the rise."""
    return Vector((x, y, z)) + STROKE_O


def hand_turn(fingers, palm=None):
    """The hand's rotation (his space) pointing the fingers along `fingers` and, when given, the palm
    (the hand's -z at rest) toward `palm`."""
    f = Vector(fingers).normalized()
    if palm is None:
        return Vector((0, -1, 0)).rotation_difference(f).to_matrix()
    p = Vector(palm)
    p = (p - f * p.dot(f)).normalized()
    y, z = -f, -p
    x = y.cross(z).normalized()
    return Matrix((x, y, z)).transposed()


# Arm specs, his space:
#   ("fk", shoulder, elbow, wrist)        joint angles
#   ("ik", wrist, matrix, pole)           the wrist at a point, the hand turned by matrix
def fk(sh, el, wr=(0, 0, 0)):
    return ("fk", sh, el, wr)


def default_pole(side, wrist):
    sign = 1 if side == "R" else -1
    mid = (SHOULDER[side] + Vector(wrist)) / 2
    return mid + Vector((sign * 2.6, -0.4, 1.8))


def ik(wrist, fingers=None, pole=None, palm=None, side="R", matrix=None):
    w = Vector(wrist)
    if matrix is None:
        if fingers is None:
            fingers = w - SHOULDER[side]
        matrix = hand_turn(fingers, palm)
    return ("ik", w, matrix, Vector(pole) if pole is not None else default_pole(side, w))


def hold(ball, fingers, side, pole=None, palm=None):
    """The ball rides in this hand's carry grip: the wrist where it must be for the ball to be at `ball`."""
    m = hand_turn(fingers, palm)
    return ik(Vector(ball) - m @ GRIP_FROM_WRIST, pole=pole, side=side, matrix=m)


def on(ball, n, side, pole=None):
    """The end of the hand on the ball's surface at direction n from its centre."""
    n = Vector(n).normalized()
    return ik(Vector(ball) + n * (BALL_R + HAND_END), fingers=-n, pole=pole, side=side)


# ======================================================================================================
# THE BODY: every channel per frame, his own space
# ======================================================================================================
PELVIS = {
    0: (0, -0.157, 0), 1: (0.05, -0.16, 0), 2: (0.12, -0.17, 0.01), 3: (0.17, -0.18, 0.02), 4: (0.195, -0.185, 0.02),
    5: (0.18, -0.18, 0.02), 7: (0.18, -0.18, 0.02), 8: (0.17, -0.205, 0.02), 9: (0.13, -0.17, 0.0),
    10: (0.06, -0.08, -0.02), 11: (0.02, -0.03, -0.03),                      # up before down
    12: (0.0, -0.45, 0.02), 13: (0.0, -0.86, 0.10), 14: (0.0, -1.0, 0.14),     # the drop starts from the hips
    15: (0.0, -0.78, 0.36), 16: (0.0, -0.46, 0.60), 17: (0.0, -0.30, 0.72),    # the gather: the hips go up and back
    26: (0.0, -0.30, 0.72), 27: (0.0, -0.27, 0.64), 29: (0.0, -0.22, 0.50), 35: (0.0, -0.24, 0.46),
    36: (0.0, -0.38, 0.22), 37: (0.0, -0.45, 0.03), 43: (0.0, -0.42, 0.0),
    44: (0.0, -0.3, 0.0), 46: (0.0, -0.1, 0.0), 49: (0.0, -0.06, 0.0),        # up on the balls of the feet
    50: (-0.15, -0.08, -0.02), 51: (-0.36, -0.12, -0.1), 52: (-0.55, -0.1, -0.14), 53: (-0.72, -0.08, -0.18),
    54: (-0.86, 0.02, -0.22), 55: (-0.95, 0.12, -0.25), 62: (-0.95, 0.12, -0.25),   # over the ball of the left foot
    63: (0.0, -0.10, 0.0), 64: (0.0, -0.25, 0.02), 65: (0.0, -0.08, 0.0), 66: (0.0, -0.12, 0.0),   # tall
    81: (0.0, -0.12, 0.0), 82: (0.0, -0.05, 0.0), 83: (0.0, 0.18, 0.05), 84: (0.0, 0.30, 0.10),
    85: (0.0, 0.0, 0.05), 86: (0.0, -0.55, 0.12), 87: (0.0, -1.10, 0.26), 88: (0.0, -1.25, 0.28),
    89: (0.0, -1.35, 0.28),                                                       # the hips sink on to 89
    90: (-0.12, -1.18, 0.05), 91: (-0.28, -0.85, -0.28), 92: (-0.35, -0.5, -0.5), 93: (-0.35, -0.2, -0.6),
    94: (-0.35, 0.03, -0.62), 95: (-0.35, 0.08, -0.62), 96: (-0.12, -0.05, -0.62), 97: (0.16, -0.22, -0.62),
    98: (0.18, -0.24, -0.6), 99: (0.17, -0.38, -0.6), 100: (0.2, -0.3, -0.6),
}
HIPS = {0: (0, 0, 0), 3: (0, 3, 6), 9: (0, 2, 5), 10: (0, 0, 0), 12: (-8, 0, 0), 14: (-14, 0, 0), 15: (-34, 0, 0),
        16: (-48, 0, 0), 17: (-54, 0, 0), 26: (-54, 0, 0), 27: (-46, 0, 0), 29: (-38, 0, 0), 35: (-36, 0, 0),
        36: (-16, 0, 0), 37: (-2, 0, 0), 43: (-2, 0, 0),
        49: (0, 0, 0), 52: (-2, 10, 4), 54: (-2, 0, 0), 55: (4, 0, 2), 62: (4, 0, 2), 63: (-6, 0, 0), 64: (-4, 0, 0),
        66: (2, 0, 4), 81: (2, 0, 4), 82: (2, 0, 0), 83: (6, 0, 0), 84: (8, 0, 0), 85: (-2, 0, 0), 86: (-4, 0, 0),
        87: (2, 0, 0), 89: (2, 0, 0), 90: (-4, 6, 0), 93: (2, 0, 0), 96: (2, 0, 0), 97: (0, 0, 0)}
CHEST = {0: STANCE["chest"], 1: (-10, 0, -2), 3: (0, 0, -8), 5: (1, 0, -9), 7: (2, 0, -8), 8: (-3, 0, -7), 9: (-4, 0, -5),
         10: (-6, 0, 0), 11: (-2, 0, 0), 12: (-10, -4, 0), 13: (-18, -8, 0), 14: (-26, -5, 0), 15: (-26, 0, 0),
         17: (-28, 0, 0), 26: (-28, 0, 0), 29: (-17, 0, 0), 35: (-17, 0, 0), 36: (-6, 0, 0), 37: (10, 0, 0), 43: (12, 0, 0),
         46: (6, 0, 0), 49: (4, 0, 0), 52: (-2, 14, 0), 54: (-4, 6, 0), 55: (-4, 0, 0), 62: (-4, 0, 0),
         63: (6, 8, 0), 64: (4, 20, 0), 65: (9, -4, 2), 66: (12, 0, 3), 81: (12, 0, 3), 82: (12, 0, 0), 83: (16, 0, 0),
         84: (18, 0, 0), 85: (-4, 0, 0), 86: (-4, 0, 0), 87: (10, 0, 0), 89: (10, 0, 0), 90: (-6, 0, 0), 93: (4, 0, 0), 97: (2, 0, 0)}
HEAD = {0: STANCE["head"], 1: (22, 2, 4), 3: (30, 6, 12), 4: (33, 7, 13), 5: (31, 6, 12), 7: (36, 11, 10),
        8: (24, 8, 10), 9: (30, 7, 9), 10: (-4, -10, 0), 11: (-6, -12, 0), 12: (-8, -12, 0), 13: (-12, -10, 0), 14: (-22, -8, 0),
        15: (-12, 0, 0), 17: (-6, 0, 0), 26: (-6, 0, 0), 27: (8, 0, 0),
        54: (10, 0, 0), 55: (8, 0, 0), 62: (8, 0, 0), 63: (6, 4, 0), 64: (14, 12, 0), 65: (28, -18, -3), 66: (31, -15, -5),
        81: (31, -15, -5), 82: (34, -10, 0), 83: (42, -5, 0), 84: (45, 0, 0), 85: (10, 0, 0), 86: (-20, 0, 0),
        87: (-34, 0, 0), 88: (34, 0, 0), 89: (40, 0, 0), 90: (32, 0, 0), 94: (40, 10, 0), 97: (38, 18, 0), 98: (36, 20, 0)}


def tiptoe(x, toe_z, pitch, y=0.0):
    """The foot control of a foot on its toes with the toe tip at (x, y, toe_z)."""
    p = math.radians(pitch)
    return (x, y - 0.5 * math.sin(p), toe_z + 0.5 * math.cos(p))


F_WORLD = Vector((-0.4979, 0.0, 0.0))               # the stance's left foot: the turn back pivots on it
F_OWN = Vector((PIVOT_RISE[0], 0.0, PIVOT_RISE[1])) + Matrix.Rotation(math.radians(-BACK), 3, "Y") @ (
    F_WORLD - Vector((PIVOT_RISE[0], 0.0, PIVOT_RISE[1])))


def foot_keys():
    """Feet: (x, y, z, pitch, yaw); pitch - = heel up, yaw + = toes to his left."""
    R, L = {}, {}
    sr, sl = (FOOT_X, 0, 0, 0, 0), (-FOOT_X, 0, 0, 0, 0)
    for f in (0, 9, 10):
        R[f], L[f] = sr, sl
    R[11], L[11] = tiptoe(FOOT_X, -0.5, -10) + (-10, 0), tiptoe(-FOOT_X, -0.5, -10) + (-10, 0)
    R[12], L[12] = (0.80, 0.16, 0.06, -10, -8), (-0.80, 0.16, 0.03, -10, 8)       # the feet jump out
    R[13], L[13] = (1.10, 0, 0.10, 0, -20), (-1.10, 0, 0.06, 0, 20)
    R[14], L[14] = R[13], L[13]
    R[15], L[15] = (0.88, 0, 0.08, 0, -14), (-0.88, 0, 0.05, 0, 14)              # they slide in, together by 17
    R[16], L[16] = (0.66, 0, 0.05, 0, -6), (-0.66, 0, 0.03, 0, 6)
    R[17], L[17] = (0.52, 0, 0.03, 0, 0), (-0.52, 0, 0.02, 0, 0)
    R[35], L[35] = R[17], L[17]
    R[36], L[36] = R[17], (-0.74, 0.18, 0.03, -10, 6)                             # a step out to shoulder width
    R[37], L[37] = (0.74, 0.18, 0.04, -10, -6), (-0.95, 0, 0.04, 0, 12)
    R[38], L[38] = (0.95, 0, 0.05, 0, -12), L[37]
    R[41] = R[38]
    R[42], R[43] = (0.95, 0, 0.21, 0, -12), (0.95, 0, 0.38, 0, -12)                # the right foot skids back
    L[43] = L[37]
    R[46], L[46] = tiptoe(0.95, 0.38 - 0.62, -28) + (-28, -12), tiptoe(-0.95, 0.04 - 0.62, -28) + (-28, 12)   # onto the balls
    R[49], L[49] = R[46], tiptoe(-0.95, -0.45, -30) + (-30, 12)
    R[50] = (0.80, 0.30, 0.22, -20, -10)                                           # the stumble-step
    R[51] = (0.30, 0.22, -0.30, -15, 0)
    R[52] = (0.0, 0.0, -0.55, 0, 10)
    R[53] = (-0.3, 0.45, -0.5, -30, 20)
    R[55] = (-0.62, 1.12, -0.42, -55, 30)                                          # passe: the foot at the left knee
    R[62] = R[55]
    L[55] = tiptoe(-0.95, -0.45, -40) + (-40, 10)                                  # on the ball of the left foot
    L[62] = L[55]
    R[63], L[63] = (0.95, 0, 0.0, 0, -15), (-0.95, 0, -0.05, 0, 15)               # the stamp
    R[82], L[82] = R[63], L[63]
    R[83], L[83] = tiptoe(0.95, -0.62, -20) + (-20, -15), tiptoe(-0.95, -0.67, -20) + (-20, 15)
    R[84], L[84] = tiptoe(0.95, -0.62, -38) + (-38, -15), tiptoe(-0.95, -0.67, -38) + (-38, 15)
    R[85], L[85] = tiptoe(0.98, -0.62, -45, 0.05) + (-45, -18), tiptoe(-0.98, -0.67, -45, 0.05) + (-45, 18)   # unweighting
    R[86], L[86] = (1.7, 0.35, -0.08, -15, -32), (-1.7, 0.35, -0.08, -15, 32)      # in the air, spreading
    R[87], L[87] = (2.10, 0, -0.10, 0, -45), (-2.10, 0, -0.10, 0, 45)              # the sumo: feet down on 87
    R[89], L[89] = R[87], L[87]
    R[90], L[90] = (1.88, 0.04, -0.12, -12, -38), L[87]
    q = PIVOT_RISE
    R[91], L[91] = (1.55, 0.32, -0.25, -25, -25), (-1.35, 0.06, -0.35, -20, 30)
    R[92], L[92] = (1.15, 0.42, -0.42, -30, -10), (-0.75, 0.12, -0.52, -35, 18)
    L[93] = tiptoe(q[0], q[1] - 0.2, -40) + (-40, 0)
    R[94] = (0.95, 0.34, -0.62, -30, 0)
    R[95] = (0.88, 0.16, -0.68, -12, 0)
    L[96] = L[93]
    rs, ls = S(0.63, 0, -0.08), Vector((q[0], 0, q[1]))
    R[96] = (rs.x, 0.05, rs.z, -4, -6)
    R[97], L[97] = (rs.x, 0, rs.z, 0, -8), (ls.x, 0, ls.z, 0, 8)                    # the right foot plants
    R[128], L[128] = R[97], L[97]
    # the third stroke takes the whole body: the left foot steps to where the turn back pivots (F_OWN)
    L[129] = (ls.x + (F_OWN.x - ls.x) * 0.35, 0.16, ls.z + (F_OWN.z - ls.z) * 0.35, -15, 8)
    L[130] = (ls.x + (F_OWN.x - ls.x) * 0.8, 0.12, ls.z + (F_OWN.z - ls.z) * 0.8, -8, 10)
    L[131] = (F_OWN.x, 0, F_OWN.z, 0, 12)
    L[138] = L[131]
    R[131] = R[97]
    R[133] = tiptoe(rs.x + 0.05, rs.z - 0.55, -38) + (-38, -10)                      # the forecast: on its toe
    R[138] = R[133]
    # 139-140: the turn back (pose_at); from 141 the stance, exactly frame 0
    R[141], L[141] = sr, sl
    R[143], L[143] = sr, sl
    return R, L


FOOT_R, FOOT_L = foot_keys()


def world_of(yaw_deg, own):
    """His-space point -> root space for the rise-and-turn-back pivot at a given yaw."""
    q = Vector((PIVOT_RISE[0], 0.0, PIVOT_RISE[1]))
    return q + Matrix.Rotation(math.radians(yaw_deg), 3, "Y") @ (Vector(own) - q)


def own_of(f, world):
    """A floor point in root space -> his space on frame f, for the rise-and-turn-back pivot (90-143)."""
    q = Vector((PIVOT_RISE[0], 0.0, PIVOT_RISE[1]))
    return q + Matrix.Rotation(math.radians(-yaw(f)), 3, "Y") @ (Vector(world) - q)


def foot(f, side):
    return track(FOOT_R if side == "R" else FOOT_L, f)


def knee_pole(f, side, ft):
    """Knees aim forward over the toes, a little out; out wide in the sumo; the passe knee out to the side."""
    sign = 1 if side == "R" else -1
    toe = Matrix.Rotation(math.radians(ft[4]), 3, "Y") @ Vector((0, 0, -1))
    base = Vector(ft[:3]) + Vector((0, 1.3, 0)) + toe * 3.0 + Vector((sign * 0.4, 0, 0))
    if 13 <= f <= 14:
        base += Vector((sign * 1.6, 0, 0))
    if 86 <= f <= 90:                                   # the shiko: the knees pushed out wide over the toes
        base = Vector(ft[:3]) + Vector((sign * 3.5, 1.2, -1.2))
    if side == "R" and 53 <= f <= 62:
        base = Vector((2.0, 1.6, -2.4))
    return base


def lap_body(f):
    """Additive body motion during the laps: (pelvis offset, hips, chest, head or None) in his space."""
    name = lap_name(f)
    if name is None:
        return Vector((0, 0, 0)), (0, 0, 0), (0, 0, 0), None
    t = math.radians(THETA[f])
    c, s = math.cos(t), math.sin(t)
    if name == "ankles":
        if f < 17:
            return Vector((0, 0, 0)), (0, 0, 0), (0, 0, 0), None
        # the hips sway a little away from the ball; the head down on it, turning a little after it
        # the shoulders turn toward the ball to reach round (the left one back for the left half)
        return Vector((-0.09 * c, 0, 0.05 * s)), (0, 4 * c, -3 * c), (0, -6 * c, 0), (-6, -18 * c, 0)
    if name == "knees":
        # shoulders turn with the ball, hips against it; the head comes up and follows it over each shoulder
        u = _smooth((f - 27) / 3.0)
        head = (8 + 14 * u, -62 * c * u, 0)
        return Vector((-0.05 * c, 0, 0)), (0, 12 * c, 0), (0, -26 * c, -5 * c), head
    if name == "waist":
        # chest proud; the hips circle opposite the ball; the head WHIPS from one shoulder to the other
        whip = -72 * math.copysign(abs(c) ** 0.6, c)
        return Vector((-0.12 * c, 0, 0.10 * s)), (0, 10 * c, 4 * c), (0, -18 * c, -4 * c), (4, whip, 0)
    return Vector((0, 0, 0)), (0, 0, 0), (0, 0, 0), None


def rope_body(f, d):
    """The rope (44-54): the torso leans away from the ball (d: its direction in his space, x and z) as a
    counterweight, the lean going round with it; the head up after it. (pelvis, hips, chest, head)."""
    u = _smooth((f - 43) / 3.0)
    lean = 10 * u * (1.0 if f <= 52 else 0.4)
    return (Vector((0.10 * d.x * u, 0, 0.10 * d.z * u)), (lean * 0.4 * (-d.z), 0, lean * 0.4 * d.x),
            (lean * 0.6 * (-d.z), 0, lean * 0.6 * d.x), (24 + 10 * u, -40 * d.x * u, 0))


# ---- the strokes (spec v1.2, notes 1 and 2) ---------------------------------------------------------
# The spinning arm is held as a real finger spin is (reference 2): the ball just outside his left cheek
# and a little forward at head height, the elbow low near the ribs, the forearm angled up. Each stroke is
# a full-arm slash: rest (the right hand upright in front of his face, palm flat), cock HIGH and OUT to his
# right (3 frames), the slash (c-1, the contact c, c+1), the end low across him (c+2), recover (3 frames),
# then still. Offsets from the contact frame c: -4 .. +5.
SPIN_DIR = Vector((-0.12, 1.0, -0.25)).normalized()  # the hand's line while it balances the ball in the strokes
STROKE_BALL = S(-1.7, 4.7, -0.5)
SPIN_WRIST = STROKE_BALL - SPIN_DIR * TIP_REACH
WAIT_R = S(1.42, 3.3, -0.5)                         # chest height, a hand outside the right ribs, palm to the ball


def stroke_phase(f):
    """(contact frame, size, offset from the contact) for a frame of a stroke's window, or None."""
    for c, k in STROKES.items():
        if c - 4 <= f <= c + (6 if k == 3 else 5):
            return c, k, f - c
    return None


def stroke_wrists(c, k):
    """Right wrist keys (his space) for one stroke, by frame offset from the contact."""
    keys = {-4: S(1.5, 4.15, -0.3), -3: S(1.62, 4.85, 0.0), -2: S(1.62, 5.2, 0.12),           # the cock: high and out
            -1: S(0.45, 5.15, -0.7), 0: S(-0.4, 4.55, -0.82), 1: S(-0.62, 3.45, -1.05)}      # the slash
    if k == 1:
        keys.update({2: S(-0.62, 2.85, -1.05), 3: S(0.1, 2.95, -1.1), 4: S(0.95, 3.15, -0.8), 5: WAIT_R})
    elif k == 2:
        keys.update({2: S(-0.78, 2.45, -0.98), 3: S(0.0, 2.8, -1.1), 4: S(0.9, 3.1, -0.8), 5: WAIT_R})
    else:
        # 130 low across him, 131 the bottom of the arc in front, 132 full length out to his right,
        # 133 one frame of overshoot, 134 settled (held to 139)
        keys.update({2: S(-0.75, 2.3, -1.1), 3: S(0.45, 1.95, -1.4), 4: _RS + Vector((1.45, 0.22, -0.1)),
                     5: _RS + Vector((1.55, 0.34, 0.02)), 6: _RS + Vector((1.52, 0.29, -0.02))})
    return keys


TWIST = {-4: -6, -3: -14, -2: -20, -1: 0, 0: 22, 1: 30, 2: 30, 3: 18, 4: 8, 5: 4}
# v3 (lead, round 4 note 2): the ball arm is an L out to his left, so the slash reaches it by leaning INTO it: the
# chest and hips roll to his left (z +) and the head counter-tilts to his right, away from the ball; the twist is
# a third of round 3's (a twist carries the left shoulder, and the ball with it, away from the right hand).
SIDE = {-4: 0, -3: 2, -2: 6, -1: 16, 0: 24, 1: 20, 2: 10, 3: 4, 4: 1, 5: 0}
TWIST_SHARE = 0.35
LEAN = {-4: 0, -3: 0, -2: 2, -1: 0, 0: -4, 1: -10, 2: -12, 3: -6, 4: -2, 5: 0}
SHIFT = {-4: 0.04, -3: 0.1, -2: 0.13, -1: 0.05, 0: -0.06, 1: -0.15, 2: -0.16, 3: -0.09, 4: -0.03, 5: 0}
DIP = {-4: 0, -3: 0, -2: 0.02, -1: 0, 0: -0.03, 1: -0.08, 2: -0.12, 3: -0.08, 4: -0.03, 5: 0}
STROKE_REST = (S(0.0, -0.3, 0.02), (0, 3, 0), (2, 4, 2), (5, 2, 0))
HEEL_OFF = (1, 2, 3)                                # the right heel leaves the floor on these offsets


def stroke_torso(f):
    """(pelvis offset, hips, chest, head) through the strokes (his space, already shifted by STROKE_O)."""
    ph = stroke_phase(f)
    if ph is None or ph[2] > 5:
        return STROKE_REST
    c, k, d = ph
    s = 0.85 + 0.15 * k
    twist = TWIST[d] * s * TWIST_SHARE
    side = SIDE[d] * s
    pel = S(SHIFT[d] * (0.8 + 0.25 * k) + 0.006 * side, -0.3 + DIP[d] * (0.6 + 0.9 * (k - 1)), 0.02)
    hips = (LEAN[d] * 0.3 * k, 3 + twist * 0.35, 0.3 * side)
    chest = (2 + LEAN[d] * (0.6 + 0.2 * k), 4 + twist * 0.75, 2 + 0.7 * side)
    head = (5 - LEAN[d] * 0.3, 6 - twist * 1.0, -1.6 * side)
    return pel, hips, chest, head


# The pop and the forecast (128-139), and the turn back (140-143)
# The third stroke takes the whole body (129-131: a step onto the left foot, which lands where the turn back
# pivots, F_OWN); the forecast (134-139): the hip well out over the left leg, the right foot on its toe,
# the head tipped toward the lens. Pelvis given over the left foot where it lands (F_OWN + offset).
_FL = F_OWN + Vector((0.0, 0.0, 0.0))
POP_TORSO = {129: (S(-0.2, -0.45, 0.02), (-4, 14, 0), (-12, 24, -4), (6, -16, 0)),
             130: (S(-0.32, -0.42, -0.1), (-4, 10, -2), (-12, 16, -2), (8, -14, 0)),
             131: (_FL + Vector((0.18, -0.34, 0.25)), (-2, 4, -4), (-6, 2, 4), (10, -12, 0)),
             132: (_FL + Vector((0.10, -0.24, 0.22)), (0, -2, -8), (2, -6, 10), (12, -16, 6)),
             133: (_FL + Vector((-0.14, -0.19, 0.22)), (0, -4, -14), (4, -8, 23), (15, -20, -14)),
             134: (_FL + Vector((-0.12, -0.2, 0.22)), (0, -3, -13), (4, -7, 21), (14, -18, -12)),
             139: (_FL + Vector((-0.12, -0.2, 0.22)), (0, -3, -13), (4, -7, 21), (14, -18, -12))}
_FP = PELVIS_REST + POP_TORSO[134][0]               # the forecast's pelvis, his space
HIP_BALL = Vector((_FP.x - 1.85, 2.85, _FP.z + 0.05))   # trapped under the left forearm, on the left hip
_RS = Vector((_FP.x + 0.97, _FP.y + 1.85, _FP.z))   # roughly where his right shoulder is in the forecast
POP_UP = 0.2                                       # the hop off the finger; then real gravity to the crook on 133


def pop_torso(f):
    frames = sorted(POP_TORSO)
    a = max(x for x in frames if x <= f)
    b = min(x for x in frames if x >= f)
    if a == b:
        return POP_TORSO[a]
    t = _smooth((f - a) / (b - a))
    out = [tuple(x + (y - x) * t for x, y in zip(va, vb)) for va, vb in zip(POP_TORSO[a], POP_TORSO[b])]
    return Vector(out[0]), out[1], out[2], out[3]


# ======================================================================================================
def build(rebuild_rig=True, venue="party"):
    for module in (huss_rig, huss_scene, huss_anim):
        importlib.reload(module)
    scene = bpy.context.scene
    if rebuild_rig or bpy.data.objects.get("R15") is None:
        made = huss_rig.build()
        rig, ball = made["rig"], made["ball"]
        huss_scene.dress()
    else:
        rig, ball = bpy.data.objects["R15"], bpy.data.objects["Ball"]
    huss_anim.reset(rig, ball)
    scene.render.fps = FPS
    scene.frame_start, scene.frame_end = 0, LAST
    take = huss_anim.Take(rig, ball, FPS)
    # Every channel is keyed on every frame: restyling each key as it is made is quadratic in the keys,
    # so they are styled once at the end (LINEAR; the IK and hold switches CONSTANT).
    take._restyle = lambda *a, **k: None
    take._restyle_object = lambda *a, **k: None
    face = huss_anim.Facing(take)
    take.face = face
    perform(take, face)
    smooth_hands(take)
    events(take)
    take.fix_quaternions()
    cameras(take, venue)
    _restyle_all(take)
    scene.frame_set(0)
    return take


HAND_ROLL = 60.0                                    # the most a hand may turn on its forearm in one frame


def _delta(take, bone):
    pb = take.pb[bone]
    return (pb.matrix @ take.rig.data.bones[bone].matrix_local.inverted()).to_3x3().normalized()


def smooth_hands(take):
    """The hand-orientation pass (lead, round 3): a hand that does not hold the ball may not turn on its forearm
    by more than HAND_ROLL in one frame; a bigger turn is spread over the next frames (forward), and into the
    stance's FK hand on 143 (backward). Only the hand controls' rotations change: no arm, no ball moves.
    Records what it moved in MEMO["hand_pass"]."""
    moved = {}
    freed = MEMO.get("freed", {})

    def free_hand(side, f):
        return True                                     # a holding hand turns too: its grip follows (key() below)

    def ik_on(side, f):
        return take.pb["RightHand" if side == "R" else "LeftHand"].constraints["Follow"].influence > 0.5

    def key(side, f, fd, local):
        hd = fd @ local
        rot = huss_rig.RBX_FROM_BL @ hd @ huss_rig.BL_FROM_RBX
        holding = HOLDER[f] == side and f not in freed and take.ball.constraints["Hold" + side].influence > 0.5
        if holding:                                     # keep the ball where it is: move the grip inside the hand
            ball = take.ball_where()
            wrist = take.where("RightHand" if side == "R" else "LeftHand")
        name = "ctl_hand." + side
        bone = take.pb[name]
        bone.rotation_quaternion = take._basis(name, rot)
        take._key(bone, "rotation_quaternion", f)
        if holding:
            offset = rot.inverted() @ (ball - wrist) - Vector((0.0, -0.1316, 0.0)) - Vector(huss_rig.GRIP_OFFSET)
            take.grip(f, side, *offset)
            take.set_frame(f)
            moved.setdefault("grip", []).append((side, f, round((take.ball_where() - ball).length, 3)))

    for side, lower, hand in (("R", "RightLowerArm", "RightHand"), ("L", "LeftLowerArm", "LeftHand")):
        local = {}
        for f in range(0, LAST + 1):
            take.set_frame(f)
            local[f] = (_delta(take, lower), _delta(take, lower).inverted() @ _delta(take, hand))
        # forward: limit each frame's turn from the one before
        prev = local[0][1]
        new = {0: prev}
        for f in range(1, LAST + 1):
            fd, l = local[f]
            q0, q1 = prev.to_quaternion(), l.to_quaternion()
            ang = math.degrees(q0.rotation_difference(q1).angle)
            ang = min(ang, 360 - ang)
            take.set_frame(f)
            if ang > HAND_ROLL and free_hand(side, f) and ik_on(side, f):
                l = q0.slerp(q1, HAND_ROLL / ang).to_matrix()
                key(side, f, fd, l)
                moved.setdefault(side, []).append((f, round(ang, 1)))
            new[f] = l
            prev = l
        # backward from the stance (143) over the last free IK frames
        nxt = new[LAST]
        for f in range(LAST - 1, LAST - 6, -1):
            fd, _l = local[f]
            l = new[f]
            q0, q1 = nxt.to_quaternion(), l.to_quaternion()
            ang = math.degrees(q0.rotation_difference(q1).angle)
            ang = min(ang, 360 - ang)
            take.set_frame(f)
            if ang > HAND_ROLL and free_hand(side, f) and ik_on(side, f):
                l = q0.slerp(q1, HAND_ROLL / ang).to_matrix()
                key(side, f, fd, l)
                moved.setdefault(side, []).append((f, round(ang, 1)))
            nxt = l
    MEMO["hand_pass"] = moved
    take.set_frame(0)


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


MEMO = {}
LAP_CONTACT = {"R": {}, "L": {}}
REBOUND = {}


def perform(take, face):
    """Keys frames 0..143 in order (later frames read back where earlier ones put things). A hand holds the
    ball only where its IK reaches within REACH_TOL (note 5): on any other frame with a planned position the
    ball is keyed free on that position and the hand stays pointing at it. The rebound (88-97) needs the
    fingertip of frame 98, so its ball is written again once 98 exists."""
    MEMO.clear()
    MEMO["freed"] = {}
    LAP_CONTACT["R"].clear()
    LAP_CONTACT["L"].clear()
    _prepare_laps()
    REBOUND["end"] = Vector((0.4, 6.4, -0.7))
    take.ik(0, "leg.R", 1)
    take.ik(0, "leg.L", 1)
    for f in range(0, LAST + 1):
        face.at(f, yaw(f), pivot(f))
        pose = pose_at(take, face, f)
        apply(take, face, f, pose)
        take.set_frame(f)
        plan = pose["ball"]
        if plan["who"] in ("R", "L") and plan["at"] is not None:
            want = face.point(f, plan["at"])
            miss = (take.ball_where() - want).length
            if miss > REACH_TOL:
                take.ball_hold(f, "R", 0)
                take.ball_hold(f, "L", 0)
                take.ball_at(f, *want)
                MEMO["freed"][f] = (plan["who"], miss)
                take.set_frame(f)
        MEMO[("wrist", "R", f)] = face.own(f, take.where("RightHand"))
        MEMO[("wrist", "L", f)] = face.own(f, take.where("LeftHand"))
        MEMO[("ball", f)] = face.own(f, take.ball_where())
        MEMO[("ballw", f)] = take.ball_where()
    take.set_frame(98)
    REBOUND["end"] = take.ball_where()
    for f in range(88, 98):
        take.ball_at(f, *rebound(f))


REACH_TOL = 0.05


def pose_at(take, face, f):
    p = {"pelvis": Vector(track(PELVIS, min(f, 100))), "hips": track(HIPS, min(f, 97)),
         "chest": track(CHEST, min(f, 97)), "head": track(HEAD, min(f, 98))}
    add_pel, add_hips, add_chest, head = lap_body(f)
    p["pelvis"] = p["pelvis"] + add_pel
    p["hips"] = tuple(a + b for a, b in zip(p["hips"], add_hips))
    p["chest"] = tuple(a + b for a, b in zip(p["chest"], add_chest))
    if head is not None:
        p["head"] = head
    p["foot.R"], p["foot.L"] = foot(f, "R"), foot(f, "L")
    if 17 <= f <= 35:
        # in the hinge the shoulders turn toward the ball about the vertical, so the hand on that side
        # reaches further round
        c = math.cos(math.radians(THETA[f]))
        p["hips_turn"] = -(16 if f <= 27 else 8) * c * _smooth((f - 16) / 2.0)
    rope = None
    if 44 <= f <= 54:
        # the rope: the ball circles him in stage space about his pelvis; the body leans away from it
        lead = {53: Vector((-0.05, 0, -0.15)), 54: Vector((-0.3, 0, -0.9))}.get(f, Vector((0, 0, 0)))
        centre = face.point(f, PELVIS_REST + p["pelvis"] + lead)
        world = rope_ball(f, (centre.x, centre.z))
        rope = face.own(f, world)
        d = Vector((rope.x - p["pelvis"].x, 0, rope.z - p["pelvis"].z))
        d = d.normalized() if d.length > 1e-6 else Vector((1, 0, 0))
        add_pel, add_hips, add_chest, head = rope_body(f, d)
        p["pelvis"] = p["pelvis"] + add_pel
        p["hips"] = tuple(a + b for a, b in zip(p["hips"], add_hips))
        p["chest"] = tuple(a + b for a, b in zip(p["chest"], add_chest))
        p["head"] = head
        p["rope_dir"] = d
    if 98 <= f <= 100:
        # the catch blends into the strokes' stance; the knees dip under the ball (PELVIS)
        _pel, hips, chest, hd = stroke_torso(101)
        t = (f - 97) / 4.0
        p["hips"] = tuple(a + (b - a) * t for a, b in zip(p["hips"], hips))
        p["chest"] = tuple(a + (b - a) * t for a, b in zip(p["chest"], chest))
        p["head"] = tuple(a + (b - a) * t for a, b in zip(p["head"], hd))
    elif 101 <= f <= 128:
        pel, hips, chest, hd = stroke_torso(f)
        p["pelvis"], p["hips"], p["chest"], p["head"] = Vector(pel), hips, chest, hd
        ph = stroke_phase(f)
        if ph is not None and ph[2] in HEEL_OFF:
            # a step onto the left foot: the right heel leaves the floor
            rs = S(0.63, 0, -0.08)
            p["foot.R"] = tiptoe(rs.x, rs.z - 0.55, -28) + (-28, -8)
    elif 129 <= f <= 138:
        pel, hips, chest, hd = pop_torso(f)
        p["pelvis"], p["hips"], p["chest"], p["head"] = Vector(pel), hips, chest, hd
    elif 139 <= f <= 140:
        # the turn back (v3: finished by 141): on the ball of the left foot, which stays where the stance wants it
        # (F_WORLD), the pelvis over it; the right foot swings round it to the stance's spot
        lf = own_of(f, F_WORLD)
        pitch, toe = {139: (-20, 9), 140: (-26, 5)}[f]
        # the heel lifts about the ball of the foot; the ankle stays over the same spot on the floor
        h = 0.262
        lift = huss_anim.angles(pitch, toe, 0) @ Vector((0, h, 0))
        p["foot.L"] = (lf.x - lift.x, 0.0, lf.z - lift.z, pitch, toe)
        w0 = world_of(BACK, Vector(FOOT_R[138][:3]))
        w1 = Vector((FOOT_X, 0.0, 0.0))
        a0 = math.atan2((w0 - F_WORLD).x, (w0 - F_WORLD).z)
        a1 = math.atan2((w1 - F_WORLD).x, (w1 - F_WORLD).z)
        d = (a1 - a0) % (2 * math.pi)                      # round the same way he turns
        u = {139: 0.45, 140: 0.85}[f]
        r = (w0 - F_WORLD).length + ((w1 - F_WORLD).length - (w0 - F_WORLD).length) * u
        a = a0 + d * u
        rf = own_of(f, F_WORLD + Vector((r * math.sin(a), 0.0, r * math.cos(a))))
        p["foot.R"] = (rf.x, {139: 0.3, 140: 0.22}[f], rf.z, {139: -25, 140: -15}[f], {139: -6, 140: -3}[f])
        over = Vector((lf.x + 0.08, -0.17, lf.z + 0.08))
        p["pelvis"] = over if f == 139 else over.lerp(Vector((0, STANCE["hips_y"], 0)), 0.4)
        p["hips"], p["chest"], p["head"] = (0, 0, 0), ({139: -6, 140: -12}[f], 0, 0), ({139: 12, 140: 13}[f], 0, 0)
    if f >= 141:
        # v3: the stance of frame 0, exactly, on 141, 142 and 143 (the game's blend-out window is the last 2 frames)
        p["pelvis"], p["hips"], p["chest"], p["head"] = Vector((0, STANCE["hips_y"], 0)), (0, 0, 0), STANCE["chest"], STANCE["head"]
    p["ball"] = ball_plan(f, p, rope)
    p["arm.R"], p["arm.L"] = arm_R(f, p), arm_L(f, p)
    return p


# ---- the ball's plan -------------------------------------------------------------------------------
# The pounds (spec 7): a hand pushes it most of the way, it leaves the hand at about hip height and it
# hits the floor faster than it has ever moved; each frame of the last fall covers more than the one before.
DROP = {11: Vector((0.66, 3.15, -1.62)), 14: Vector((1.35, huss_rig.BALL_RADIUS, -1.95))}   # v3: 14 clear of the shin
# THE SPIKE (note 4): 84 in the cupped hand above and behind his head (the highest this arm can carry it),
# 85 whipped forward above his face, 86 free at hip height, 87 on the floor. His space = root space (yaw 720).
SPIKE = {84: Vector((-0.9, 6.55, 0.4)), 85: Vector((-0.1, 5.7, -1.5)), 86: Vector((0.0, 3.3, -1.75))}
POUND_SPOT = Vector((0.05, huss_rig.BALL_RADIUS, -1.85))  # 87
BRAKE_BALL = Vector((-3.3, 3.95, -0.4))            # 63: flung out to his left at arm's length


def drop_ball(f):
    """10-14: lifted to the chest by 11, then down with a quadratic speed-up into the floor on 14."""
    a, b = DROP[11], DROP[14]
    u = (f - 11) / 3.0
    return a + (b - a) * (u * u)


def tuck_ball(f):
    pel = Vector(track(PELVIS, f))
    return Vector((pel.x + 0.05, 3.72 + pel.y, pel.z - 1.42))


def overhead_ball(f=54):
    return MEMO.get(("rope", 54))


def ball_plan(f, p=None, rope=None):
    """{"who": R/L/free, "at": the planned centre (his space) or None, "tip": on the left fingertip}"""
    who = HOLDER[f]
    plan = {"who": who, "at": None, "tip": who == "L" and f in FINGERTIP}
    if 15 <= f <= 43:
        plan["at"] = lap_ball(f)
    elif 44 <= f <= 54:
        plan["at"] = rope
        MEMO[("rope", f)] = rope
    elif 11 <= f <= 14:
        plan["at"] = drop_ball(f)
    elif f == 55:                                       # the pull down from overhead, halfway (54-56)
        pel = Vector(track(PELVIS, 55))
        plan["at"] = Vector((pel.x + 0.05, 5.15 + pel.y, pel.z - 1.45))
    elif 56 <= f <= 62:
        plan["at"] = tuck_ball(f)
    elif f == 63:
        plan["at"] = BRAKE_BALL.copy()
    elif f == 83:                                       # off the fingertip, rolling back into the cupped hand
        plan["at"] = MEMO[("ball", 82)].lerp(SPIKE[84], 0.45) + Vector((0, 0.12, 0))
    elif f in SPIKE:
        plan["at"] = SPIKE[f].copy()
    elif f == 87:
        plan["at"] = POUND_SPOT.copy()
    elif 129 <= f <= 132:
        plan["at"] = pop(f)
    elif 133 <= f <= 140:
        plan["at"] = turnback_ball(f, p) if f >= 139 else cradle_at(p)
    return plan


def rebound(f):
    """87-98: from the floor straight up with Roblox's gravity, onto the left fingertip on 98 (root space).
    A sideways drift takes it from the pound spot to where his fingertip is on 98: he has turned and stepped
    under it."""
    end = REBOUND["end"]
    t = f - 87
    y0 = POUND_SPOT.y
    v0 = (end.y - y0 + 0.5 * G * 121) / 11.0
    REBOUND["v0"], REBOUND["apex"], REBOUND["apex_frame"] = v0, y0 + v0 * v0 / (2 * G), 87 + v0 / G
    u = t / 11.0
    return Vector((POUND_SPOT.x + (end.x - POUND_SPOT.x) * u, y0 + v0 * t - 0.5 * G * t * t,
                   POUND_SPOT.z + (end.z - POUND_SPOT.z) * u))


# v3 (lead, round 4 note 4): the ball on the hip is CRADLED, against the side of the hip and under the forearm, no
# more than 0.25 of it inside either; the pop falls into that cradle on 133. His space, the forecast's pelvis.
CRADLE = Vector((_FP.x - 1.68, _FP.y - 0.1, _FP.z - 0.2))
POP_END = CRADLE


def pop(f):
    """128-132 (v3): the L holds the ball well above his head, so it cannot hop off the finger: it is flicked
    OUTWARD (129: out, no lower), drops past the outside of the L and lands against the hip on 132 (his space);
    the arm closes over it on 133."""
    a = MEMO[("ball", 128)]
    t = min(f, 132) - 128
    u = t / 4.0
    out = -{0: 0.0, 1: 1.0, 2: 1.6, 3: 1.3, 4: 0.0}[t]
    down = {0: 0.0, 1: 0.0, 2: 0.22, 3: 0.55, 4: 1.0}[t]
    lift = {0: 0.0, 1: 0.75, 2: 0.5, 3: 0.2, 4: 0.0}[t]   # he comes up out of the slash's lean: the arm rises 0.75
    return Vector((a.x + (POP_END.x - a.x) * u + out, a.y + (POP_END.y - a.y) * down + lift, a.z + (POP_END.z - a.z) * u))


def cradle_at(p):
    """The cradle where this frame's pelvis is (it was authored on the forecast's pelvis)."""
    return CRADLE + (PELVIS_REST + p["pelvis"] - _FP)


def turnback_ball(f, p):
    """139-140 (v3): the left hand lifts it forward off the hip on 139 and brings it in front of his middle on 140,
    where the right hand meets it; from 141 it is in the right hand's carry (the stance of frame 0)."""
    if f == 139:
        return cradle_at(p) + Vector((-0.12, 0.15, -0.45))
    pel = PELVIS_REST + p["pelvis"]
    return Vector((pel.x - 0.3, pel.y + 0.55, pel.z - 1.75))


# ---- the arms ---------------------------------------------------------------------------------------
def _contact(f, side, plan):
    """The arm spec for a hand that holds or touches the ball on frame f, or None."""
    at = plan["at"]
    if at is None:
        return None
    sign = 1 if side == "R" else -1
    out = Vector((at.x, 0, at.z))
    out = out.normalized() if out.length > 1e-6 else Vector((sign, 0, 0))
    sh = SHOULDER[side] + Vector((0, track(PELVIS, f)[1], 0))
    if plan["who"] == side:
        fingers = (at - sh).normalized()
        if at.y < sh.y:
            fingers = fingers * 0.6 + Vector((0, -0.8, 0))
        pole = sh + Vector((sign * 2.4, 0.8, 1.6)) + out * 0.8
        return hold(at, fingers, side, pole=pole)
    if TOUCH.get(f) == side:
        # on the side of the ball toward its own shoulder (Pete: the palm on the back and outer side)
        toward = Vector((sh.x - at.x, 0, sh.z - at.z))
        n = toward.normalized() * 0.95 + Vector((0, 0.3, 0)) if toward.length > 1e-6 else Vector((sign, 0.3, 0))
        if 55 <= f <= 62:
            n = Vector((sign * 0.82, -0.2, 0.4))
        pole = sh + Vector((sign * 2.6, 0.2, 1.6))
        return on(at, n, side, pole=pole)
    if plan["who"] == "free":
        # a free ball: the nearer hand follows it as near as it can, pointing at it
        sh_w = SHOULDER[side] + Vector((0, track(PELVIS, f)[1], 0))
        to = at - sh_w
        if to.length < 1e-6:
            return None
        reach = min(to.length - BALL_R - 0.05, 1.55)
        if (side == "R") != (at.x > 0):
            return None
        return ik(sh_w + to.normalized() * max(0.8, reach), fingers=to, pole=sh_w + Vector((sign * 2.4, 0.4, 1.6)), side=side)
    return None


def _prepare_laps():
    for f in range(15, 44):
        plan = {"who": HOLDER[f], "at": lap_ball(f)}
        for side in ("R", "L"):
            c = _contact(f, side, plan)
            if c is not None:
                LAP_CONTACT[side][f] = c


def _lap_arm(f, side, plan):
    """A hand through the hand laps (15-43): on the ball where it holds or touches it, following it where it
    is free and near; otherwise travelling from where it last touched to where it next will, arcing out
    wide (the elbows flare in turn)."""
    here = _contact(f, side, plan)
    if here is not None:
        return here
    sign = 1 if side == "R" else -1
    prev = next((g for g in range(f - 1, 14, -1) if g in LAP_CONTACT[side]), None)
    nxt = next((g for g in range(f + 1, 44) if g in LAP_CONTACT[side]), None)
    if nxt is None:
        return None
    if prev is None:                                    # from where the hand was on 14
        w14 = MEMO[("wrist", side, 14)]
        a = ("ik", w14, hand_turn((0, -1, -0.2)), Vector((sign * 3.0, 2.6, 1.6)))
        prev = 14
    else:
        a = LAP_CONTACT[side][prev]
    b = LAP_CONTACT[side][nxt]
    t = (f - prev) / (nxt - prev)
    w = a[1].lerp(b[1], _smooth(t)) + Vector((sign * 0.45, 0.35, 0.2)) * math.sin(math.pi * t)
    m = a[2].to_quaternion().slerp(b[2].to_quaternion(), _smooth(t)).to_matrix()
    return ("ik", w, m, a[3].lerp(b[3], t))


EYE_WRIST_L = Vector((-1.72, 5.24, 0.38))          # the statue's raised arm: up, about 15 back and 10 out
FIST_R = Vector((1.38, 2.62, -0.02))                # the right fist ON the hip (akimbo), the statue
AKIMBO_POLE = Vector((6.0, 3.2, 0.2))               # the elbow straight out to his right


def _whirl(f, p):
    """45-52: the right hand above his head draws a circle about 0.8 across, pointing at the ball."""
    d = p.get("rope_dir", Vector((1, 0, 0)))
    w = {45: 0.25, 46: 0.4, 47: 0.4, 48: 0.4, 49: 0.4, 50: 0.36, 51: 0.28, 52: 0.2}[f]
    pel = p["pelvis"]
    wrist = Vector((0.55 + pel.x * 0.5 + w * d.x, 5.45 + pel.y, -0.05 + w * d.z))
    ball = p["ball"]["at"]
    return ik(wrist, fingers=(ball - wrist) if ball is not None else (0, 1, 0), pole=(3.0, 4.6, 2.0), side="R")


def arm_R(f, p):
    plan = p["ball"]
    pel_y = p["pelvis"].y
    if f == 0 or f == LAST:
        return fk(STANCE["shoulder.R"], STANCE["elbow.R"])
    if f <= 8:
        return fk(track({0: STANCE["shoulder.R"], 3: (6, 0, 9), 8: (5, 0, 9)}, f), track({0: STANCE["elbow.R"], 3: 30, 8: 28}, f))
    if f <= 12:
        # 9: the lift begins from where the arm was, 10-11 to the chest, 12 pushing it down
        if f == 9:
            return hold(MEMO[("ball", 8)].lerp(Vector((0.72, 2.75, -1.55)), 0.35), (0, -1, -0.15), "R", pole=(2.8, 2.6, 1.5))
        target = {10: Vector((0.72, 2.75, -1.55)), 11: DROP[11], 12: drop_ball(12)}[f]
        fingers = {10: (0, -1, -0.2), 11: (0, -0.8, 0.4), 12: (0.1, -1, -0.1)}[f]
        return hold(target, fingers, "R", pole=(2.8, 3.2, 1.2))
    if f <= 14:
        # the arm drives straight down after the ball, a frame behind it
        w = {13: drop_ball(13) + Vector((-0.05, 1.0, 0.05)), 14: Vector((0.98, 2.0 + pel_y + 0.85, -1.15))}[f]
        return ik(w, fingers=(0.05, -1, -0.1), pole=(3.0, 2.8, 1.0), side="R")
    if f <= 43:
        spec = _lap_arm(f, "R", plan)
        return spec if spec is not None else ik(Vector((1.9, 2.3 + pel_y, -0.3)), side="R")
    if f == 44:
        # the release: the hand swings it up and out and lets it go
        return hold(plan["at"], plan["at"] - (SHOULDER["R"] + Vector((0, pel_y, 0))), "R", pole=(3.0, 3.8, 2.0))
    if f <= 52:
        return _whirl(f, p)
    if f <= 54:
        # the reel: both hands go up to meet it overhead
        b = plan["at"]
        if f == 53:
            w = Vector((0.6 + p["pelvis"].x * 0.5, 5.5 + pel_y, -0.15))
            return ik(w, fingers=b - w, pole=(2.8, 3.4, 1.4), side="R")
        return hold(b, (-0.25, 1, 0.0), "R", pole=(2.8, 3.6, 1.0), palm=(-1, 0, 0))
    if f <= 62:
        return _contact(f, "R", {"who": "R", "at": plan["at"]})
    if f == 63:
        # THE BRAKE: the arms fly open level with the shoulders, a tall X
        return ik(Vector((2.55, 3.95, -0.15)), fingers=(1, 0.05, -0.05), palm=(0, 0, -1), pole=(2.0, 5.5, 1.0), side="R")
    if f <= 81:
        # the fist snaps to the hip, elbow out wide; the statue from 67
        w = {64: FIST_R + Vector((0.35, 0.45, -0.25)), 65: FIST_R + Vector((0.04, -0.05, 0.03))}.get(f, FIST_R)
        return ik(w, fingers=(-0.35, -0.9, 0.05), palm=(-1, 0, 0), pole=AKIMBO_POLE, side="R")
    if f <= 86:
        # the fist leaves the hip and the arm cocks back; on the strike it is flung up and back
        w = {82: Vector((1.85, 2.95, 0.5)), 83: Vector((1.75, 3.75, 1.2)), 84: Vector((1.5, 4.45, 1.4)),
             85: Vector((1.95, 4.4, 0.9)), 86: Vector((2.4, 3.55, 0.25))}[f]
        return ik(w, pole=(3.2, 2.4, 2.8), side="R")
    if f <= 89:
        # flung out WIDE to his right, about 30 degrees above level: a long line across the picture from HOME
        sh = Vector((0.97, 4.04 + pel_y, 0.0))
        return ik(sh + Vector((1.45, 1.1, -0.1)), fingers=(0.8, 0.6, 0.0), palm=(0, -1, 0), pole=(2.0, 1.0 + pel_y + 2.2, 2.5), side="R")
    if f <= 97:
        w = track({90: (1.85, 3.5, 0.7), 93: (1.6, 3.4, 0.0), 95: tuple(S(1.15, 3.3, -0.3)), 97: tuple(S(0.6, 3.9, -0.8))}, f)
        pole = Vector(track({89: (3.0, 1.5, -1.0), 91: (3.2, 2.2, 1.0), 97: tuple(S(3.0, 2.0, 1.0))}, f))
        return ik(Vector(w), pole=pole, side="R")
    if f <= 138:
        ph = stroke_phase(min(f, 134))
        if ph is None:
            # resting upright in front of his face, palm flat toward the ball (reference 2)
            if f == 98:
                return ik(S(1.1, 3.6, -0.6), fingers=(-0.05, 1, 0.1), palm=(-1, 0, 0), side="R", pole=S(3.0, 2.0, 1.0))
            return ik(WAIT_R, fingers=(-0.1, 1, -0.1), palm=(-1, 0, -0.3), side="R", pole=S(3.0, 2.0, 1.0))
        c, k, d = ph
        if -1 <= d <= 1:
            return ("slash", c, k, d)                   # aimed at the ball where the L holds it (apply)
        w = stroke_wrists(c, k)[max(-4, min(6, d))]
        if c == 128 and d >= 3:
            # the third stroke's follow-through IS the presenting sweep: long out to his right, palm up
            return ik(w, pole=S(1.6, 0.6, 2.2), side="R", matrix=hand_turn((1, 0.25, -0.1), (0, 1, 0)))
        if d <= -2:                                     # the cock: high and out, the elbow out
            fingers, palm, pole = (0.3, 1, 0.2), (-1, 0, 0), S(3.4, 3.0, 0.6)
        elif d <= 1:                                    # the slash
            fingers, palm, pole = (-0.55, -0.8, -0.2), (-0.6, 0.2, 0.7), S(2.6, 4.6, 0.6)
        elif d == 2:                                    # the end of the slash, long across him
            fingers, palm, pole = (-0.4, -1, -0.1), None, S(2.6, 3.0, 1.4)
        else:                                           # the recovery, back to the rest at his right ribs
            fingers, palm, pole = (-0.1, 1, -0.1), (-1, 0, -0.3), S(3.0, 2.0, 1.0)
        return ik(w, fingers=fingers, palm=palm, pole=pole, side="R")
    if f == 139:
        pel = PELVIS_REST + p["pelvis"]
        return ik(Vector((pel.x + 0.35, pel.y + 0.85, pel.z - 1.45)), fingers=(-0.6, -0.4, -0.6), pole=(2.6, 2.6, 1.6), side="R")
    if f == 140:
        n = Vector((0.75, -0.25, -0.6)).normalized()
        return ik(plan["at"] + n * (BALL_R + HAND_END + 0.45), fingers=-n, pole=(2.6, 2.6, 1.6), side="R")
    return fk(STANCE["shoulder.R"], STANCE["elbow.R"])


def arm_L(f, p):
    plan = p["ball"]
    pel = p["pelvis"]
    if f == 0 or f == LAST:
        return fk(STANCE["shoulder.L"], STANCE["elbow.L"])
    if f <= 11:
        # WIND CHECK (note 8): elbow bent, the forearm tilted 30 out to his left and 15 back (a vertical one
        # points at the high lens), the hand above the top of the head
        up = Vector((-1.78, 5.12, 0.22))
        fingers = Vector((-0.5, 0.84, 0.25))
        w0 = MEMO[("wrist", "L", 0)]
        keys = {0: w0, 1: w0.lerp(up, 0.38), 2: w0.lerp(up, 0.80), 3: up, 4: up + Vector((-0.06, 0.1, 0.02)),
                5: up + Vector((0, 0.02, 0)), 7: up + Vector((0.01, 0.04, 0)), 8: up + Vector((0.02, -0.03, 0)), 9: up,
                10: Vector((-1.45, 4.35, -0.45)), 11: Vector((-1.62, 3.45, -0.35))}
        w = Vector(track({k: tuple(v) for k, v in keys.items()}, f))
        if f <= 9:
            return ik(w, fingers=fingers, palm=(0.35, 0.2, -1), pole=(-3.4, 3.0, 0.8), side="L")
        return ik(w, pole=(-3.2, 3.4, 1.4), side="L")
    if f <= 14:
        w = {12: Vector((-2.1, 3.2, -0.15)), 13: Vector((-2.2, 2.85, 0.15)), 14: Vector((-2.1, 2.5, 0.1))}[f]
        return ik(w, pole=(-3.0, 2.6, 1.6), side="L")
    if f <= 43:
        spec = _lap_arm(f, "L", plan)
        if spec is not None:
            return spec
    if f <= 52:
        # the rope: the left arm low and wide on the other side from the ball
        d = p.get("rope_dir", Vector((1, 0, 0)))
        low = Vector((-1.9 + pel.x * 0.8 - 0.25 * max(0.0, d.x), 2.8 + pel.y, 0.2 - 0.3 * d.z))
        if f <= 45:
            last = LAP_CONTACT["L"][41]
            t = _smooth((f - 41) / 4.0)
            m = last[2].to_quaternion().slerp(hand_turn((-0.6, -1, 0.1)).to_quaternion(), t).to_matrix()
            return ("ik", last[1].lerp(low, t), m, last[3].lerp(Vector((-3.4, 2.4, 1.6)), t))
        return ik(low, fingers=(-0.6, -1, 0.1), pole=(-3.4, 2.4, 1.6), side="L")
    if f <= 54:
        b = plan["at"]
        if f == 53:
            w = Vector((-1.3 + pel.x * 0.5, 5.2 + pel.y, -0.1))
            return ik(w, fingers=b - w, pole=(-2.8, 3.4, 1.4), side="L")
        return on(b, (-0.9, -0.1, 0.1), "L", pole=(-2.8, 3.6, 1.0))
    if f <= 62:
        return _contact(f, "L", {"who": "R", "at": plan["at"]})
    if f <= 66:
        if f == 63:
            # THE BRAKE: the arms fly open level with the shoulders; the ball goes with the left hand
            return hold(BRAKE_BALL, (-1, 0.05, -0.05), "L", pole=(-2.0, 5.5, 1.0), palm=(0, 0, -1))
        # the left arm thrusts the ball straight up: up by 65 (overshoot), settled 66
        w = {64: Vector((-1.6, 4.55, -0.25)), 65: EYE_WRIST_L + Vector((0.03, 0.06, -0.1))}.get(f, EYE_WRIST_L)
        fingers = {64: (-0.2, 1, -0.2), 65: (0.0, 1, 0.06)}.get(f, (0.0, 1, 0.0))
        return ik(w, fingers=fingers, palm=(1, 0, 0), pole=(-3.6, 3.4, 1.8), side="L")
    if f <= 81:
        return ik(EYE_WRIST_L, fingers=(0.0, 1, 0.0), palm=(1, 0, 0), pole=(-3.6, 3.4, 1.8), side="L")
    if f <= 86:
        # THE SPIKE (note 4): stretch, the ball rolls back into the cupped hand under and behind it, the arm
        # whips forward, the ball leaves the hand at hip height
        if f == 82:
            return ik(EYE_WRIST_L + Vector((0.05, 0.12, -0.05)), fingers=(0, 1, 0.05), palm=(1, 0, 0), pole=(-3.6, 3.4, 1.8), side="L")
        if f == 83:
            return ik(Vector((-1.5, 5.62, 0.25)), fingers=(0.25, 1, 0.15), palm=(0.6, 0.3, -0.8), pole=(-3.6, 3.4, 1.8), side="L")
        if f == 84:
            return hold(SPIKE[84], (0.35, 0.8, -0.35), "L", pole=(-3.2, 3.8, 2.2), palm=(0.3, 0.5, -0.85))
        if f == 85:
            return hold(SPIKE[85], (0.05, -0.45, -0.9), "L", pole=(-3.2, 3.6, 1.8), palm=(0.0, -0.9, 0.45))
        return ik(Vector((-0.35, 3.95, -0.95)), fingers=(0.1, -1, -0.35), pole=(-3.2, 2.6, 1.6), side="L")
    if f <= 89:
        # straight down between the knees, BEHIND the ball's column, fingers spread, held while the hips sink
        w = {87: Vector((-0.42, 1.45, -0.62)), 88: Vector((-0.44, 1.35, -0.58)), 89: Vector((-0.46, 1.28, -0.55))}[f]
        return ik(w, fingers=(0.05, -1, 0.05), pole=(-3.2, 2.2, 1.2), side="L")
    if f <= 97:
        # the left arm goes up under the ball
        w = track({90: (-1.0, 2.0, -0.5), 92: (-1.2, 3.2, -0.55), 94: (-1.35, 4.5, -0.6), 96: (-1.4, 5.15, -0.55),
                   97: (-1.45, 5.3, -0.48)}, f)
        return ik(Vector(w), fingers=(0.05, 1, -0.1), palm=(1, 0, 0), pole=(-3.6, 3.6, 1.8), side="L")
    if f <= 128:
        # the catch with the arm long on 98; v3 (lead, round 4 note 2): it gives into an L by 100 and holds it
        # to 128: the upper arm straight out to his left at shoulder height, the forearm vertical, the ball on the
        # fingertip one upper arm outside the shoulder, beside and above his head on any proportions (apply)
        if f == 98:
            return ik(Vector((-1.45, 5.25, -0.45)), fingers=(0, 1, 0), palm=(1, 0, 0), pole=S(-1.8, 1.5, -1.2), side="L")
        return ("L", 0.55 if f == 99 else 1.0)
    if f <= 132:
        # the arm drops back and out of the falling ball's way, then comes over it into the cradle on 133
        return ("swing", f)                             # from the shoulder where the torso is (apply)
    if f == 140:
        return hold(plan["at"], (0.25, -0.55, -0.8), "L", pole=(-3.0, 2.8, 1.6))
    if f <= 139:
        return ("cradle",)                              # the forearm over the ball, the ball against the hip (apply)
    return fk(STANCE["shoulder.L"], STANCE["elbow.L"])


# ---- keying a frame ------------------------------------------------------------------------------
TWIST_LIMIT = 60.0                                  # a hand that would turn more than this in a frame is re-twisted


def _calm_twist(f, side, face, m):
    """The hand's turn about its own fingers is free: where the planned hand would turn more than
    TWIST_LIMIT degrees from the frame before, it is turned about its fingers to the twist nearest the
    frame before (the fingers keep their direction). Stops wrist flips that no one designed (note 7)."""
    world = face.turn(f) @ m
    prev = MEMO.get(("handrot", side))
    if prev is not None and f - prev[0] == 1:
        q_prev = prev[1].to_quaternion()
        if math.degrees(q_prev.rotation_difference(world.to_quaternion()).angle) % 360 > TWIST_LIMIT and                 360 - math.degrees(q_prev.rotation_difference(world.to_quaternion()).angle) % 360 > TWIST_LIMIT:
            axis = (world @ Vector((0, -1, 0))).normalized()
            best = None
            for k in range(72):
                cand = Matrix.Rotation(math.radians(k * 5.0), 3, axis) @ world
                d = q_prev.rotation_difference(cand.to_quaternion()).angle
                d = min(d, 2 * math.pi - d)
                if best is None or d < best[0]:
                    best = (d, cand)
            world = best[1]
            m = face.turn(f).transposed() @ world
    MEMO[("handrot", side)] = (f, world.copy())
    return m

JOINT_LIMB = {"R": ("shoulder.R", "elbow.R", "wrist.R"), "L": ("shoulder.L", "elbow.L", "wrist.L")}

# The stand-in's arm, from its joints (r15_default.json): shoulder pivot to elbow pivot in the upper arm's own axes
# (the pivot sits at the arm's top inner corner), elbow to wrist.
UPPER_ARM = Vector((-0.5005, -0.7739, 0.0))
UPPER = UPPER_ARM.length                            # 0.92
LOWER = 0.2747 + 0.5322                             # 0.81


def _shoulder(take, face, f, side):
    """The shoulder pivot (his space) where this frame's torso keys put it."""
    take.set_frame(f)
    return face.own(f, take.where("LeftUpperArm" if side == "L" else "RightUpperArm"))


def _l_arm(take, face, f, blend):
    """THE L (v3, lead round 4 note 2): the left upper arm straight out to his left and level (its part, not the
    pivot line: the elbow is 0.50 above the shoulder pivot and 0.77 out), the forearm vertical, the hand on up,
    palm to his head, the ball on the fingertip. Built from the shoulder where the torso is, every frame, so a
    lean carries the shoulder and the L stays level. Returns (arm spec, ball centre), his space."""
    sh = _shoulder(take, face, f, "L")
    up, out = Vector((0, 1, 0)), Vector((-1, 0, 0))
    elbow = sh + out * (-UPPER_ARM.y) + up * (-UPPER_ARM.x)
    wrist = elbow + up * LOWER
    pole = elbow + (elbow - (sh + wrist) / 2).normalized() * 2.5
    m = hand_turn((0, 1, 0), (1, 0, 0))
    ball = wrist + up * TIP_REACH
    if blend < 1.0:                                     # 99: halfway from the catch (98) into the L
        w98 = MEMO[("wrist", "L", 98)]
        wrist = w98.lerp(wrist, blend)
        pole = S(-1.8, 1.5, -1.2).lerp(pole, blend)
        ball = None
    return ("ik", wrist, m, pole), ball


def _slash(take, face, f, spec):
    """The stroke's slash (offsets -1, 0, +1 from the contact): over his head to the side of the ball nearest
    him, through it and down in front of it. The ball is where the L holds it this frame."""
    _kind, c, k, d = spec
    ball = MEMO[("lball", f)]
    sh = _shoulder(take, face, f, "R")
    n = Vector((sh.x - ball.x, sh.y - ball.y, sh.z - ball.z)).normalized()
    if d == -1:
        w = ball + Vector((1.75, 0.55, -0.2))
        return ik(w, fingers=(-0.6, 0.2, -0.3), palm=(-0.3, -0.2, -1), pole=S(2.6, 4.6, 0.6), side="R")
    if d == 0:
        w = ball + n * (BALL_R + HAND_END + 0.12)
        return ik(w, fingers=-n, palm=(-0.2, -0.6, -0.8), pole=S(2.6, 4.6, 0.6), side="R")
    w = ball + Vector((0.6, -1.4, -0.95))
    return ik(w, fingers=(-0.5, -0.8, -0.3), palm=(-0.6, 0.2, 0.7), pole=S(2.6, 4.0, 0.8), side="R")


CRADLE_FOREARM = Vector((-0.1, -0.3, -1.0)).normalized()   # elbow to wrist: forward, a little down and out
CRADLE_UP = Vector((-0.25, 1.0, 0.1)).normalized()         # from the ball's centre to the forearm's line
CRADLE_GAP = 1.36                                          # ball centre to the forearm's axis


def _cradle(take, face, f, ball):
    """133-138 (v3, note 4): the forearm across the top of the ball, the ball against the side of the hip; the
    elbow on the forearm's line behind the ball, an upper arm from the shoulder where the torso puts it."""
    sh = _shoulder(take, face, f, "L")
    a = ball + CRADLE_UP * CRADLE_GAP
    d0 = a - sh
    b = d0.dot(CRADLE_FOREARM)
    disc = b * b - (d0.dot(d0) - UPPER * UPPER)
    t = -b - math.sqrt(disc) if disc >= 0 else -b
    elbow = a + CRADLE_FOREARM * t
    wrist = elbow + CRADLE_FOREARM * LOWER
    pole = elbow + (elbow - (sh + wrist) / 2).normalized() * 2.5
    m = hand_turn(CRADLE_FOREARM + Vector((0, -0.9, 0)), ball - wrist)
    return ("ik", wrist, m, pole)


# 129-132: the L holds while the ball rolls off outward round it and drops on to the hip (132); the arm comes down
# over it on 133: (upper arm's pivot line, forearm), directions in his space.
SWING = {129: ((-0.84, 0.54, 0.0), (0.0, 1.0, 0.0)), 130: ((-0.84, 0.54, 0.0), (0.2, 1.0, -0.1)),
         131: ((-0.84, 0.54, 0.0), (0.0, 1.0, -0.15)), 132: ((-0.84, 0.3, 0.15), (0.0, 0.5, -0.85))}


def _swing(take, face, f):
    sh = _shoulder(take, face, f, "L")
    a, b = (Vector(v).normalized() for v in SWING[f])
    elbow = sh + a * UPPER
    wrist = elbow + b * LOWER
    pole = elbow + (elbow - (sh + wrist) / 2).normalized() * 2.5
    hand = {129: ((0, 1, 0), (1, 0, 0)), 130: ((0, 0.6, -0.8), (1, -0.3, 0)), 131: ((0, -0.2, -1), (0.5, -1, 0)),
            132: ((-0.05, -0.75, -0.75), (0.2, -1, 0.3))}[f]  # turning on the way to the cradle's hand
    return ("ik", wrist, hand_turn(*hand), pole)


def _grip_to(take, face, f, side, own_point):
    """Keys the grip inside the hand so the held ball's centre is at own_point (his space) on this frame."""
    take.set_frame(f)
    name = "RightHand" if side == "R" else "LeftHand"
    hand = take.pb[name]
    hd = (hand.matrix @ take.rig.data.bones[name].matrix_local.inverted()).to_3x3().normalized()
    rot = huss_rig.RBX_FROM_BL @ hd @ huss_rig.BL_FROM_RBX
    want = face.point(f, own_point)
    offset = rot.inverted() @ (want - take.where(name)) - Vector((0.0, -0.1316, 0.0)) - Vector(huss_rig.GRIP_OFFSET)
    take.grip(f, side, *offset)
    take.set_frame(f)


def apply(take, face, f, p):
    face.hips(f, *p["pelvis"])
    turn = p.get("hips_turn", 0.0)
    face.hips_rot(f, matrix=Matrix.Rotation(math.radians(turn), 3, "Y") @ huss_anim.angles(*p["hips"]))
    take.fk(f, "chest", *p["chest"])
    take.fk(f, "head", *p["head"])
    MEMO[("hips", f)] = (tuple(p["hips"]), p.get("hips_turn", 0.0))
    for side in ("R", "L"):
        ft = p["foot." + side]
        face.foot(f, side, ft[0], ft[1], ft[2], pitch=ft[3], yaw=ft[4])
        face.pole(f, "pole_knee." + side, *knee_pole(f, side, ft))
    cradle = False
    if p["arm.L"] is not None and p["arm.L"][0] == "L":
        p["arm.L"], ball = _l_arm(take, face, f, p["arm.L"][1])
        if ball is not None:
            MEMO[("lball", f)] = ball
    elif p["arm.L"] is not None and p["arm.L"][0] == "cradle":
        p["arm.L"], cradle = _cradle(take, face, f, p["ball"]["at"]), True
    elif p["arm.L"] is not None and p["arm.L"][0] == "swing":
        p["arm.L"] = _swing(take, face, f)
    if p["arm.R"] is not None and p["arm.R"][0] == "slash":
        if ("lball", f) not in MEMO:                    # (99: the L is not there yet) aim at the ball's plan
            MEMO[("lball", f)] = MEMO.get(("lball", f + 1)) or MEMO[("ball", f - 1)]
        p["arm.R"] = _slash(take, face, f, p["arm.R"])
    for side in ("R", "L"):
        spec = p["arm." + side]
        sh, el, wr = JOINT_LIMB[side]
        if spec is None:
            spec = ik(SHOULDER[side] + Vector(((1 if side == "R" else -1) * 0.6, -1.5 + p["pelvis"].y, -0.2)), side=side)
        if spec[0] == "fk":
            take.ik(f, "arm." + side, 0)
            take.fk(f, sh, *spec[1])
            take.fk(f, el, spec[2])
            take.fk(f, wr, *spec[3])
        else:
            _kind, wrist, m, pole = spec
            take.ik(f, "arm." + side, 1)
            take.fk(f, sh)
            take.fk(f, wr)
            if p["ball"]["who"] != side:                # a hand that holds the ball keeps its grip exactly
                m = _calm_twist(f, side, face, m)
            else:
                MEMO[("handrot", side)] = (f, (face.turn(f) @ m).copy())
            face.hand(f, side, *wrist, matrix=m)
            face.pole(f, "pole_elbow." + side, *pole)
    plan = p["ball"]
    who = plan["who"]
    take.ball_hold(f, "R", 1 if who == "R" else 0)
    take.ball_hold(f, "L", 1 if who == "L" else 0)
    take.grip(f, "L", *(FINGERTIP_GRIP if plan["tip"] else (0, 0, 0)))
    take.grip(f, "R", 0, 0, 0)
    if cradle:
        _grip_to(take, face, f, "L", plan["at"])
    if who == "free" and 88 <= f <= 97:
        take.ball_at(f, *rebound(f))
    else:
        at = plan["at"] if plan["at"] is not None else MEMO.get(("ball", f - 1), Vector((0.9, 2.3, -0.6)))
        face.ball_at(f, *at)
    rate = spin_rate(f)
    if f == 134:
        # v3: the ball is back where it was on frame 0 by 140 (a whole number of turns): 134-140 scaled
        left = sum(spin_rate(g) for g in range(134, 141))
        now = MEMO.get("spin", 0.0)
        target = math.ceil((now + 0.6 * left) / 360.0) * 360.0
        MEMO["spin_scale"] = (target - now) / left
    if 134 <= f <= 140:
        rate *= MEMO["spin_scale"]
    spin = MEMO.get("spin", 0.0) + rate
    if f >= 140:
        spin = round(spin / 360.0) * 360.0
    MEMO["spin"] = spin
    take.ball_spin(f, 0, -spin, 0)


# ======================================================================================================
# THE CAMERA (spec 8): one take, no cut, clockwise, and it stops when he stops
# ======================================================================================================
# HOME: concept A1's aim, lens, distance and bearing; its angle down (HOME_PITCH) is the lowest that passes the
# sight check at the party at every scale and aspect, plus 3 degrees of margin (round 2: see SIGHT.md).
import os as _os
HOME_AIM, HOME_LENS, HOME_DIST, HOME_BEAR = Vector((-0.3, 3.6, -0.7)), 45.0, 11.984, 27.58
HOME_PITCH = float(_os.environ.get("TORNADO_HOME_PITCH", "43.0"))   # round 3: passes 40-44 on the measured rig (SIGHT_CLIP.md)
HOME_EYE = HOME_AIM + HOME_DIST * Vector((math.cos(math.radians(HOME_PITCH)) * math.sin(math.radians(HOME_BEAR)),
                                          math.sin(math.radians(HOME_PITCH)),
                                          -math.cos(math.radians(HOME_PITCH)) * math.cos(math.radians(HOME_BEAR))))
LENS = (28.0, 68.0)
CREEP = 0.30                                        # 0-10: the eye creeps this far toward him


def bearing_of(eye):
    return math.degrees(math.atan2(eye[0], -eye[2]))


def orbit_eye(bearing, height, radius):
    b = math.radians(bearing)
    return Vector((radius * math.sin(b), height, -radius * math.cos(b)))


HOME_B = bearing_of(HOME_EYE)                       # 23.4
HOME_R = math.hypot(HOME_EYE.x, HOME_EYE.z)
# The orbit's bearing from 20 to 63: its rate (degrees a frame) is piecewise linear between knots and never
# falls; the bearings 20: 100, 27: 122, 36: 160, 43: 205 and 63: HOME + 360 are the spec's; 54 follows.
# v2 (lead, round 3): the folded laps are seen from his SIDE; the lens goes behind him only once he is upright.
# Bearings 95 on 20, 105 on 27, 125 on 36, 185 on 43, 285 on 54, HOME + 360 on 63; a constant rate inside each
# segment, so the rate never falls (it jumps up as he stands into the waist lap).
ORBIT_B = {20: 95.0, 27: 105.0, 36: 125.0, 43: 185.0, 54: 285.0, 63: HOME_B + 360.0}


def orbit_bearing(f):
    knots = [20, 27, 36, 43, 54, 63]
    for a, b in zip(knots, knots[1:]):
        if a <= f <= b:
            return ORBIT_B[a] + (ORBIT_B[b] - ORBIT_B[a]) * (f - a) / (b - a)
    return ORBIT_B[63]


def _hermite(p0, p1, m0, m1, t):
    t2, t3 = t * t, t * t * t
    return (2 * t3 - 3 * t2 + 1) * p0 + (t3 - 2 * t2 + t) * m0 + (-2 * t3 + 3 * t2) * p1 + (t3 - t2) * m1


# v3 (lead, round 4 note 3): 82-132 is ONE move: a clockwise descending spiral from HOME through his right side
# (about 85 degrees on 89) to the low front right (207 on 132), through these (bearing, height, radius) waypoints
# (a Catmull-Rom curve in those coordinates), at a speed that grows by a quarter a frame from 0.6 x on 82 to 90,
# then falls by 0.85 a frame: it never changes by more than a quarter and its acceleration turns once (90). It
# starts in the wind-up because the ball's column must stand beside his head from 88: from HOME it covers his
# face (round 3 note 6) and HOME + 5 steeper is the most allowed. Radius under 8.75 around 180 (the gate).
CAM_FROM, CAM_TO = 81, 132
# The early drop (410: 9.2 up) takes the eye under the party's front string of bulbs (16.3-17.8 up, 9 in front of
# him, at scales 1.48-1.6) before its line to him can cross them.
CAM_WAY = [(HOME_B + 360.0, HOME_EYE.y, HOME_R), (410.0, 9.2, 9.4), (450.0, 8.6, 10.0), (510.0, 5.0, 9.0),
           (540.0, 4.0, 8.6), (567.4, 3.6, 9.05)]


def _eye_path():
    pts = CAM_WAY
    dense = []
    for i in range(len(pts) - 1):
        c0, c1, c2 = pts[max(i - 1, 0)], pts[i], pts[i + 1]
        c3 = pts[min(i + 2, len(pts) - 1)]
        for k in range(400):
            v = [_hermite(c1[j], c2[j], (c2[j] - c0[j]) / 2, (c3[j] - c1[j]) / 2, k / 400.0) for j in range(3)]
            dense.append(orbit_eye(v[0], v[1], v[2]))
    dense.append(orbit_eye(*pts[-1]))
    run = [0.0]
    for a, b in zip(dense, dense[1:]):
        run.append(run[-1] + (b - a).length)
    speeds, s = [], 0.6
    for f in range(CAM_FROM + 1, CAM_TO + 1):
        speeds.append(s)
        s *= 1.24 if f < 90 else 0.85
    scale = run[-1] / sum(speeds)
    out, at, j = {CAM_FROM: dense[0].copy()}, 0.0, 0
    for f, v in zip(range(CAM_FROM + 1, CAM_TO + 1), speeds):
        at += v * scale
        while j < len(run) - 2 and run[j + 1] < at:
            j += 1
        u = min(1.0, max(0.0, (at - run[j]) / max(1e-9, run[j + 1] - run[j])))
        out[f] = dense[j].lerp(dense[j + 1], u)
    return out


EYE_PATH = _eye_path()


def camera_design(f):
    """(eye, aim or None (= centre him), lens or None (= solve for size), size, frame_x)."""
    if f <= 10:
        d = (HOME_AIM - HOME_EYE).normalized()
        e = HOME_EYE + d * CREEP * (f / 10.0)
        return orbit_eye(HOME_B, e.y, math.hypot(e.x, e.z)), HOME_AIM, HOME_LENS, 0.50, 0.0
    if f <= 20:
        u = (f - 10) / 10.0
        w20 = (ORBIT_B[27] - ORBIT_B[20]) / 7.0        # 19-20 already at the orbit's first rate
        b18 = ORBIT_B[20] - 2 * w20
        b = _hermite(HOME_B, b18, 0.0, w20 * 8.0, min(1.0, (f - 10) / 8.0)) if f <= 18 else b18 + w20 * (f - 18)
        e10 = HOME_EYE + (HOME_AIM - HOME_EYE).normalized() * CREEP
        y = _hermite(e10.y, 3.6, 0.0, 0.0, u ** 1.15)
        r0 = math.hypot(e10.x, e10.z)
        r = r0 + (8.6 - r0) * _smooth(u)
        return orbit_eye(b, y, r), None, None, track({10: 0.50, 20: 0.45}, f), 0.0
    if f < 63:
        b = orbit_bearing(f)
        # from 43 the eye goes out as it climbs: a long lens from further keeps the gate's pillars (x +-13.5,
        # z 18) off the edges of the picture at scale 1.6 while the rope's ball is out wide
        # 47-55 (lead, round 2 note 5): a lens of 40, never wide; the eye far enough and high enough that the
        # rope's ball stays in the band with him large and in the middle half; the pillars kept out by height
        # fix56 (lead, 2026-11-30): from the top (52) the eye comes down in one move to 9.6 on 56 and in closer
        # (10.6), then climbs back to HOME: at scales 1.48-1.6 it passes the plane of the party's front string of
        # bulbs (9 in front of him, 16.3-17.8 up) under it, so no line to his head, torso or ball crosses the
        # string (it grazed a bulb on 55-56 at 1.6 when the eye passed it at 11.6 up and out at 12)
        y = track({20: 3.6, 27: 3.5, 36: 3.45, 43: 3.7, 47: 7.8, 50: 11.4, 51: 12.9, 52: 14.2, 56: 9.6, 63: HOME_EYE.y}, f)
        r = track({20: 8.6, 27: 8.5, 43: 8.5, 45: 8.5, 46: 9.0, 47: 9.9, 48: 10.8, 50: 12.4, 54: 12.0, 56: 10.6, 63: HOME_R}, f)
        lens = LOCK_LENS if 47 <= f <= 55 else None
        fx = track({50: 0.0, 52: -0.15, 54: -0.15, 56: 0.0}, f) if 50 <= f <= 56 else 0.0   # v3: the far pillar out right
        return orbit_eye(b, y, r), None, lens, track({20: 0.45, 43: 0.46, 46: 0.5, 56: 0.5, 60: 0.5, 62: 0.48}, f), fx
    if f <= 81:
        return HOME_EYE.copy(), HOME_AIM.copy(), HOME_LENS, 0.50, 0.0
    e = EYE_PATH[min(f, CAM_TO)]
    if f <= 86:
        # v3: the descent eases out of HOME during the wind-up (the eye stays on HOME's aim and lens)
        return e.copy(), HOME_AIM.copy(), HOME_LENS, 0.50, 0.0
    size = track({87: 0.42, 88: 0.5, 90: 0.58, 93: 0.58, 96: 0.55, 100: 0.5, 104: 0.48}, f)
    if f >= 120:
        fx = track({120: 0.0, 132: 0.45}, f)
    else:
        fx = 0.0
    return e.copy(), None, None, size, fx


LOCK_LENS = 40.0


def frame_y(f):
    """How far above the middle of the picture he rides (share of the half-height) where the gate's pillars
    would otherwise show at the edges at scale 1.48-1.6 (sight check, round 2)."""
    if 28 <= f <= 34:                                   # v3: the opened knees lap widens the lens; pillar up and out
        return track({28: 0.0, 30: 0.12, 32: 0.15, 34: 0.0}, f)
    if 56 <= f <= 62:
        return track({56: 0.0, 58: 0.28, 62: 0.28}, f)
    if 86 <= f <= 93:                                   # v3: the far gate pillar up out of the top left corner
        return track({86: 0.0, 88: 0.18, 89: 0.28, 90: 0.15, 91: 0.1, 93: 0.0}, f)
    return 0.0


CORE = ("Head", "UpperTorso", "LowerTorso", "RightUpperLeg", "RightLowerLeg", "RightFoot", "LeftUpperLeg", "LeftLowerLeg", "LeftFoot")
ARMS = ("RightUpperArm", "RightLowerArm", "RightHand", "LeftUpperArm", "LeftLowerArm", "LeftHand")
_POINTS = {}
PLAN = {}


def _box_points(centre, size):
    c, h = Vector(centre), Vector(size) / 2
    pts = [c]
    for sx in (-1, 1):
        for sy in (-1, 1):
            for sz in (-1, 1):
                pts.append(c + Vector((sx * h.x, sy * h.y, sz * h.z)))
    return pts


def _spec():
    if "_spec" not in _POINTS:
        import os
        _POINTS["_spec"] = huss_rig.load_spec(os.path.join(huss_rig.REPO, "assets", "blender", "rigs", "r15_default.json"))
    return _POINTS["_spec"]


def body_points(take, frame):
    """{part: [root-space points]} (box corners and centre) and "Ball" on a frame."""
    if frame in _POINTS:
        return _POINTS[frame]
    if "_rest" not in _POINTS:
        spec = _spec()
        rest = {}
        for part in CORE + ARMS:
            size = Vector(spec["parts"][part]["size"]) * 0.985
            local = [huss_rig.to_bl(p) for p in _box_points(spec["centre"][part], size)]
            rest[part] = (take.rig.data.bones[part].matrix_local.inverted(), local)
        _POINTS["_rest"] = rest
    take.set_frame(frame)
    world = take.rig.matrix_world
    out = {}
    for part, (inverse, local) in _POINTS["_rest"].items():
        m = world @ take.pb[part].matrix @ inverse
        out[part] = [huss_rig.to_rbx(m @ p) for p in local]
    ball = huss_rig.to_rbx(take.ball.matrix_world.translation)
    out["Ball"] = [ball] + [ball + Vector(d) * BALL_R for d in ((1, 0, 0), (-1, 0, 0), (0, 1, 0), (0, -1, 0), (0, 0, 1), (0, 0, -1))]
    _POINTS[frame] = out
    return out


def _bounds(eye, basis, pts):
    forward, right, top = basis
    xs, ys = [], []
    for p in pts:
        d = p - eye
        depth = max(d.dot(forward), 1e-3)
        xs.append(d.dot(right) / depth)
        ys.append(d.dot(top) / depth)
    return min(xs), max(xs), min(ys), max(ys)


FIT = 0.74                                          # head, torsos and ball inside this share of the height


def camera_plan(take, venue="party"):
    """Every frame's eye, aim and lens for a venue: {frame: record}. Round 1: the same plan at both venues."""
    for key in [k for k in _POINTS if isinstance(k, int)]:
        del _POINTS[key]
    plan = {}
    for f in range(0, LAST + 1):
        eye, aim, lens, size, frame_x = camera_design(f)
        pts = body_points(take, f)
        core = [p for part in CORE for p in pts[part]]
        union = core + pts["Ball"]
        solved = aim is None
        if aim is None:
            lo = Vector((min(p.x for p in union), min(p.y for p in union), min(p.z for p in union)))
            hi = Vector((max(p.x for p in union), max(p.y for p in union), max(p.z for p in union)))
            aim = (lo + hi) / 2
            basis = huss_anim.look_basis(eye, aim)
            dist = (aim - eye).length
            for _ in range(2):
                x0, x1, y0, y1 = _bounds(eye, basis, union)
                fwd = (basis[0] + basis[1] * ((x0 + x1) / 2) + basis[2] * ((y0 + y1) / 2)).normalized()
                aim = eye + fwd * dist
                basis = huss_anim.look_basis(eye, aim)
        basis = huss_anim.look_basis(eye, aim)
        _x0, _x1, c0, c1 = _bounds(eye, basis, core)
        x0, x1, y0, y1 = _bounds(eye, basis, union)
        span = c1 - c0
        if lens == LOCK_LENS:
            b0 = bearing_of(eye)
            for _ in range(12):
                x0, x1, y0, y1 = _bounds(eye, basis, union)
                if max(abs(y0), abs(y1)) <= FIT * math.tan(math.radians(LOCK_LENS) / 2):
                    break
                eye = aim + (eye - aim) * 1.04
                eye = orbit_eye(b0, eye.y, math.hypot(eye.x, eye.z))     # out and up, on its own bearing
                basis = huss_anim.look_basis(eye, aim)
                fwd = (basis[0] + basis[1] * ((x0 + x1) / 2) + basis[2] * ((y0 + y1) / 2)).normalized()
                aim = eye + fwd * (aim - eye).length
                basis = huss_anim.look_basis(eye, aim)
            _x0, _x1, c0, c1 = _bounds(eye, basis, core)
            span = c1 - c0
            fov = LOCK_LENS
        elif lens is None:
            raw = math.degrees(2 * math.atan(span / (2 * size)))
            fit = math.degrees(2 * math.atan(max(abs(y0), abs(y1)) / FIT))
            fov = min(LENS[1], max(LENS[0], raw, fit))
        else:
            fov = lens
        plan[f] = {"eye": Vector(eye), "aim": Vector(aim), "fov": fov, "solved": solved, "frame_x": frame_x, "span": span,
                   "union": union}
    for f, r in plan.items():                         # smooth the solved lenses over 3 frames
        if r["solved"] and r["fov"] != LOCK_LENS:
            near = [plan[g]["fov"] for g in (f - 1, f, f + 1) if g in plan and plan[g]["solved"]]
            r["fov_s"] = sum(near) / len(near)
        else:
            r["fov_s"] = r["fov"]
    raw = {f: plan[f]["aim"].copy() for f in plan}
    for f in range(88, CAM_TO):
        plan[f]["aim"] = (raw[f - 1] + raw[f] + raw[f + 1]) / 3
    for f in range(87, 91):                            # v3: out of HOME's aim and lens over 87-90
        w = _smooth((f - 86) / 5.0)
        plan[f]["aim"] = HOME_AIM.lerp(plan[f]["aim"], w)
        plan[f]["fov_s"] = HOME_LENS + (plan[f]["fov_s"] - HOME_LENS) * w
    prev = None
    for f in range(0, LAST + 1):
        r = plan[f]
        r["fov"] = r["fov_s"]
        if 11 <= f <= 14:
            r["fov"] = HOME_LENS + (r["fov"] - HOME_LENS) * _smooth((f - 10) / 4.0)
        fy = frame_y(f)
        if fy and r["solved"]:                         # he rides high: the view tips down, the gate's pillars go up and out
            basis = huss_anim.look_basis(r["eye"], r["aim"])
            fwd = (basis[0] - basis[2] * fy * math.tan(math.radians(r["fov"]) / 2)).normalized()
            r["aim"] = r["eye"] + fwd * (r["aim"] - r["eye"]).length
            # still all of him and the ball inside the fitted share of the height
            for _ in range(3):
                b2 = huss_anim.look_basis(r["eye"], r["aim"])
                _x0, _x1, y0, y1 = _bounds(r["eye"], b2, r["union"])
                need = math.degrees(2 * math.atan(max(abs(y0), abs(y1)) / FIT))
                if need <= r["fov"] + 1e-3:
                    break
                r["fov"] = min(LENS[1], need)
        if r["frame_x"]:                               # he stands right of centre, his arm into the left
            basis = huss_anim.look_basis(r["eye"], r["aim"])
            half_w = math.tan(math.radians(r["fov"]) / 2) * 16 / 9
            fwd = (basis[0] - basis[1] * r["frame_x"] * half_w).normalized()
            r["aim"] = r["eye"] + fwd * (r["aim"] - r["eye"]).length
        r["basis"] = huss_anim.look_basis(r["eye"], r["aim"])
        r["size"] = r["span"] / (2 * math.tan(math.radians(r["fov"]) / 2))
        b = bearing_of(r["eye"])
        if prev is not None:
            while b < prev - 180:
                b += 360
        r["bearing"], prev = b, b
        r["height"] = r["eye"].y
        r["distance"] = math.hypot(r["eye"].x, r["eye"].z)
    PLAN[venue] = plan
    return plan


def cameras(take, venue="party"):
    """One shot, no cut, keyed on every frame: eye, aim (Aim_A), rotation and lens."""
    plan = camera_plan(take, venue)
    take.shot("A", 0, track=False)
    for f, r in plan.items():
        take.cam("A", f, tuple(r["eye"]), tuple(r["aim"]), fov=r["fov"], up=(0, 1, 0))
    return plan


def events(take):
    for name, frame in EVENTS.items():
        take.event(name, frame)


def timeline():
    return {"name": NAME, "fps": FPS, "last": LAST, "seconds": LAST / FPS, "events": dict(EVENTS),
            "beats": [list(b) for b in BEATS], "key_poses": {str(k): v for k, v in KEY_POSES.items()},
            "yaw": {str(f): yaw(f) for f in range(0, LAST + 1)}, "lap_angle": {str(f): THETA[f] for f in sorted(THETA)},
            "holder": {str(f): HOLDER[f] for f in range(0, LAST + 1)},
            "rebound": {k: (list(v) if isinstance(v, Vector) else v) for k, v in REBOUND.items()},
            "pound_spot": list(POUND_SPOT)}


# ======================================================================================================
# CHECKS
# ======================================================================================================
BODY_BONES = ("LowerTorso", "UpperTorso", "Head", "RightUpperArm", "RightLowerArm", "RightHand", "LeftUpperArm",
              "LeftLowerArm", "LeftHand", "RightUpperLeg", "RightLowerLeg", "RightFoot", "LeftUpperLeg", "LeftLowerLeg", "LeftFoot")


def _azimuth(v):
    return math.degrees(math.atan2(-v.x, -v.z))


def part_box(take, part):
    """(centre, size, 3x3 rotation) of a body part on the current frame, root space."""
    spec = _spec()
    m = take.rig.matrix_world @ take.pb[part].matrix @ take.rig.data.bones[part].matrix_local.inverted()
    c = huss_rig.to_rbx(m @ huss_rig.to_bl(spec["centre"][part]))
    r = huss_rig.RBX_FROM_BL @ m.to_3x3().normalized() @ huss_rig.BL_FROM_RBX
    return c, Vector(spec["parts"][part]["size"]), r


def _box_gap(p, box):
    centre, size, m = box
    local = m.transposed() @ (p - centre)
    return Vector([max(abs(local[i]) - size[i] / 2, 0.0) for i in range(3)]).length


def check(take):
    """Numbers a picture cannot give. Lines starting with ! are faults."""
    out = []
    face = take.face
    # 1. the yaw: the pelvis's facing against yaw table + his own hips twist
    worst = (0.0, 0)
    for f in range(0, LAST + 1):
        take.set_frame(f)
        _c, _s, m = part_box(take, "LowerTorso")
        got = _azimuth(m @ Vector((0, 0, -1)))
        hips, turn = MEMO[("hips", f)]
        want = _azimuth(face.turn(f) @ Matrix.Rotation(math.radians(turn), 3, "Y") @ huss_anim.angles(*hips) @ Vector((0, 0, -1)))
        worst = max(worst, (abs((got - want + 180) % 360 - 180), f))
    out.append("%s yaw: the pelvis's facing against the yaw table (with his own hips twist), worst %.3f degrees (frame %d); held %.0f, not 900" % (
        "!" if worst[0] > 0.5 else " ", worst[0], worst[1], BACK))
    # 2. the statue
    take.set_frame(67)
    ref = {b: take.pb[b].matrix.copy() for b in BODY_BONES}
    ball_ref = take.ball_where()
    dev, ball_dev = 0.0, 0.0
    for f in range(68, 82):
        take.set_frame(f)
        for b in BODY_BONES:
            m = take.pb[b].matrix
            dev = max(dev, max(abs(m[i][j] - ref[b][i][j]) for i in range(4) for j in range(4)))
        ball_dev = max(ball_dev, (take.ball_where() - ball_ref).length)
    out.append("%s THE EYE 67-81: largest change of any joint (pose matrix entry) %.6f; the ball's centre %.6f (it spins in place)" % (
        "!" if dev > 1e-4 else " ", dev, ball_dev))
    # 3. the ball against its plan
    rows = huss_review.trails(["Ball", "RightHand", "LeftHand", "LowerTorso", "RightFoot", "LeftFoot", "Head"], 0, LAST)
    ball = {r[0]: Vector(r[1:4]) for r in rows["Ball"]}
    misses = []
    for f in range(15, 55):
        miss = (ball[f] - face.point(f, lap_ball(f) if f <= 43 else MEMO[("rope", f)])).length
        if miss > 0.12:
            misses.append("%d:%.2f" % (f, miss))
    out.append("%s laps 15-54: ball off its planned lap by more than 0.12 on %s" % ("!" if misses else " ", ", ".join(misses) or "no frame"))
    steps = [THETA[f] - THETA[f - 1] for f in range(16, 55)]
    falls = [f for f in range(17, 55) if THETA[f] - THETA[f - 1] < THETA[f - 1] - THETA[f - 2] - 1e-9]
    out.append("%s lap angle 15: %.0f, 27: %.0f, 36: %.0f, 43: %.0f, 49: %.0f, 54: %.0f; steps %.1f to %.1f degrees a frame%s" % (
        "!" if falls else " ", THETA[15], THETA[27], THETA[36], THETA[43], THETA[49], THETA[54], min(steps), max(steps),
        ("; falls at %s" % falls) if falls else ", never falling"))
    speed = {f: (ball[f] - ball[f - 1]).length for f in range(1, LAST + 1)}
    lin = [speed[f] for f in range(16, 55)]
    lin_falls = [f for f in range(16, 55) if speed[f] < 0.8 * speed[f - 1] - 1e-9]
    out.append("%s laps, ball speed in studs a frame 16-54: %s; falls by more than a fifth on %s" % (
        "!" if lin_falls else " ", " ".join("%.2f" % v for v in lin), lin_falls or "no frame"))
    freed = MEMO.get("freed", {})
    out.append("  held where the hand reaches within %.2f only; keyed free on its plan instead (hand short by): %s" % (
        REACH_TOL, ", ".join("%d%s:%.2f" % (f, w, m) for f, (w, m) in sorted(freed.items())) or "none"))
    # 4. the pounds
    out.append("%s first pound: %.2f studs a frame into the floor on 14 (fastest before: %.2f)" % (
        "!" if speed[14] <= max(speed[f] for f in range(1, 14)) else " ", speed[14], max(speed[f] for f in range(1, 14))))
    seq = [speed[f] for f in (84, 85, 86, 87)]
    out.append("%s last pound, studs a frame on 84, 85, 86, 87: %s (each must beat the one before)" % (
        "!" if not all(b > a for a, b in zip(seq, seq[1:])) else " ", ", ".join("%.2f" % v for v in seq)))
    out.append("  heights: 84 %.2f, 85 %.2f, 86 %.2f (free), 87 %.2f" % tuple(ball[f].y for f in (84, 85, 86, 87)))
    jumps = []
    for f in range(2, LAST):
        s, a, b = speed[f], speed[f - 1], speed[f + 1]
        if s > 0.9 and s > 2.0 * max(a, b) and f not in (14, 63, 64, 66, 132, 141, 142, 143):
            jumps.append("%d:%.2f" % (f, s))
    out.append("%s ball jumps (a frame over twice both neighbours and over 0.9): %s" % ("!" if jumps else " ", ", ".join(jumps) or "none"))
    frozen = [f for f in range(1, LAST - 1) if speed[f] < 0.002 and spin_rate(f) == 0]   # 142-143: the stance, held
    out.append("%s ball frozen (no travel and no spin): %s" % ("!" if frozen else " ", frozen or "never"))
    # 5. the rebound clear of his head and arms; the ball never sunk in head or torso
    gaps = []
    for f in range(87, 98):
        take.set_frame(f)
        for part in ("Head", "LeftUpperArm", "LeftLowerArm", "LeftHand", "RightUpperArm", "RightLowerArm", "RightHand", "UpperTorso"):
            gaps.append((_box_gap(ball[f], part_box(take, part)) - BALL_R, f, part))
    g = min(gaps)
    out.append("%s rebound 87-97: nearest the ball comes to him %.2f studs (%s, frame %d); apex %.2f on %.1f" % (
        "!" if g[0] < 0.02 else " ", g[0], g[2], g[1], REBOUND.get("apex", 0), REBOUND.get("apex_frame", 0)))
    drift = Vector((REBOUND["end"].x - POUND_SPOT.x, 0, REBOUND["end"].z - POUND_SPOT.z)).length
    out.append("  rebound: from the pound spot to the catch it drifts %.2f studs sideways over 11 frames" % drift)
    inside, close = [], []
    for f in range(0, LAST + 1):
        take.set_frame(f)
        hug = 55 <= f <= 62 or 133 <= f <= 139                  # hugged to the chest / cradled on the hip (v3: 0.25)
        for part in ("Head", "UpperTorso", "LowerTorso"):
            d = _box_gap(ball[f], part_box(take, part)) - BALL_R
            if d < (-(0.25 if f >= 133 else 0.12) if hug else 0.0):
                inside.append("%d %s %.2f" % (f, part, -d))
            elif d < 0.05 and not hug:
                close.append("%d %s %.2f" % (f, part, d))
    out.append("%s ball inside head or torso (hugged frames 55-62 allowed 0.12): %s" % ("!" if inside else " ", ", ".join(inside) or "never"))
    out.append("%s ball clear of head and torso by less than 0.05 (note 6): %s" % ("!" if close else " ", ", ".join(close) or "never"))
    # 6. floor and feet
    for f in range(0, LAST + 1):
        take.set_frame(f)
        for bone in ("RightFoot", "LeftFoot", "RightHand", "LeftHand", "Head"):
            tip = take.where(bone, tail=True)
            if tip.y < -0.06:
                out.append("! frame %d: %s is %.2f below the floor" % (f, bone, -tip.y))
        if HOLDER[f] != "free" and ball[f].y < BALL_R - 0.02:
            out.append("! frame %d: held ball centre %.2f (floor contact is %.2f)" % (f, ball[f].y, BALL_R))
    feet = {"right": ("RightFoot", ((0, 10), (17, 35), (38, 41), (63, 82), (87, 89), (97, 102), (106, 115), (119, 128), (141, 143))),
            "left": ("LeftFoot", ((0, 10), (17, 35), (37, 43), (63, 82), (87, 90), (97, 128), (131, 138), (141, 143)))}
    for name, (bone, windows) in feet.items():
        for a, b in windows:
            start = take.where(bone, a)
            d = max((take.where(bone, f) - start).length for f in range(a, b + 1))
            out.append("%s %s ankle drift, frames %d-%d: %.3f" % ("!" if d > 0.07 else " ", name, a, b, d))
    # the turn back: the left ankle's travel on the floor (note 10)
    take.set_frame(139)
    a0 = take.where("LeftFoot")
    slide = max(math.hypot(take.where("LeftFoot", f).x - a0.x, take.where("LeftFoot", f).z - a0.z) for f in range(139, LAST + 1))
    out.append("%s turn back 139-143: the left ankle moves %.3f on the floor" % ("!" if slide > 0.07 else " ", slide))
    # pivots: the pelvis over the pivot foot (lead, v1.1 C)
    for a, b, side in ((55, 62, "LeftFoot"), (93, 96, "LeftFoot"), (139, 140, "LeftFoot")):
        worst = 0.0
        for f in range(a, b + 1):
            take.set_frame(f)
            pel, ft = take.where("LowerTorso"), take.where(side)
            worst = max(worst, math.hypot(pel.x - ft.x, pel.z - ft.z))
        out.append("  pivot %d-%d: pelvis to the left ankle, horizontally, at most %.2f" % (a, b, worst))
    # 7. reach: an IK hand short of its target
    short = []
    for f in range(0, LAST + 1):
        take.set_frame(f)
        for side, bone in (("R", "RightHand"), ("L", "LeftHand")):
            if take.pb[bone].constraints["Follow"].influence > 0.5:
                miss = (take.where(bone) - huss_rig.to_rbx(take.pb["ctl_hand." + side].head)).length
                if miss > 0.08:
                    short.append("%d%s:%.2f" % (f, side, miss))
    out.append("%s IK hands short of their target by more than 0.08 (%d): %s" % ("!" if short else " ", len(short), ", ".join(short) or "none"))
    # 8. the camera
    plan = PLAN.get("party") or camera_plan(take, "party")
    bs = {f: plan[f]["bearing"] for f in plan}
    back = [f for f in range(1, LAST + 1) if bs[f] < bs[f - 1] - 1e-3]
    rate = {f: bs[f] - bs[f - 1] for f in range(1, LAST + 1)}
    slows = [f for f in range(21, 64) if rate[f] < rate[f - 1] - 1e-3]
    moves = [f for f in range(68, 82) if (plan[f]["eye"] - plan[67]["eye"]).length > 1e-6 or (plan[f]["aim"] - plan[67]["aim"]).length > 1e-6 or abs(plan[f]["fov"] - plan[67]["fov"]) > 1e-6]
    small = min((plan[f]["size"], f) for f in plan)
    keep = [f for f in plan if 8.75 < plan[f]["eye"].z < 13.75 and plan[f]["eye"].y * 1.6 < 29]
    out.append("%s camera (party): anticlockwise on %s; the orbit's rate falls on %s; moves in the eye on %s" % (
        "!" if back or slows or moves else " ", back or "no frame", slows or "no frame", moves or "no frame"))
    out.append("%s camera (party): smallest size %.2f on %d (V3: 0.30); eye in the gate keep-out at scale 1.6 on %s; bearing 54: %.0f (spec about 270)" % (
        "!" if small[0] < 0.30 or keep else " ", small[0], small[1], keep or "no frame", ORBIT_B[54]))
    # 9. stalls
    meant = {14, 15, 63, 64, 87, 88, 98, 67, 82, 134}
    for name, trail_rows in rows.items():
        for frame, before, sp, after in huss_review.stalls(trail_rows):
            if frame not in meant:
                out.append("! frame %d: %s stalls (%d, %d, %d studs/s)" % (frame, name, before, sp, after))
    take.set_frame(0)
    return out
