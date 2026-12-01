"""GALAXY DRIBBLE, "SOLAR" (move 7, the approved redesign): a weightless conductor makes a miniature
solar system out of his ball, eclipses it and snaps it back into a basketball.

    blender --background --python tools/blender/make.py -- galaxy_solar

5.4 s at 30 fps (frames 0..161). The brief: review/showoff-advanced/production/BRIEF_SOLAR.md. The
effects (SolarFX.luau, another builder's) read every time from this clip's events: the names below are
the contract; the frames may move.

    0  - 22   THREE BOUNCES   contacts born1 6, born2 13, born3 20, in a row in front of him
    22 - 36   LIFT-OFF        the third rises slowly past his open hand; he straightens, floats up 3 studs,
                              tilts back, turns slowly to face the lens (takeoff 22)
    36 - 50   IGNITION        cups the ball without touching it, spreads his hands; it swells to 1.8 (ignite
                              36, sun 50)
    50 - 70   THE PLANETS     the sun rises over his head; right underhand sweep (launch1 52), left mirrored
                              (launch2 60), a nod (launch3 67)
    70 - 76   THE LOUNGE      reclined, one knee up, a hand behind his head (lounge 70)
    76 - 96   THE SYSTEM GROWS  hands from his chest press outward, he drifts up to 5 studs (grow 76)
    96 - 108  ALIGNMENT       the right arm rises and draws slowly straight down (align 96)
    108- 117  TOTALITY        still; the snap is cocked up and out to his side by 110 and held to 117
                              (totality 108, cock 114)
    118       THE SNAP        one flick of the forearm and wrist, a nod, a small dip (impact 118); the camera
                              holds the eclipse and the diamond ring to 124
    124- 150  RE-ENTRY        gravity comes back: the sun falls past him and hits the stage (huss1 128), then
                              two more bounces as he sinks (huss2 139, huss3 150)
    150- 161  LANDING         the ball on his fingertips (settle 152), a bow, a heel turn, the stance 159-161

Built like galaxy_dribble.py (FIRST LIGHT, kept for rollback, whose helpers this file borrows): every frame
is a body pose in his own space placed in root space, root = T + R @ body, R a turn about the vertical.
"""
import importlib
import math

import bpy
from mathutils import Matrix, Quaternion, Vector

import huss_anim
import huss_rig
import galaxy_dribble as G

NAME = "GalaxySolar"
FPS = 30
LAST = 161
VENUES = ("party", "overtime")

EVENTS = {"born1": 6, "born2": 13, "born3": 20, "takeoff": 22, "ignite": 36, "sun": 50, "launch1": 52, "launch2": 60,
          "launch3": 67, "lounge": 70, "grow": 76, "align": 96, "totality": 108, "cock": 114, "impact": 118,
          "huss1": 128, "huss2": 139, "huss3": 150, "settle": 152}
E = EVENTS

BALL_R = huss_rig.BALL_RADIUS
STANCE = G.STANCE
FOOT_X = G.FOOT_X
V = G.V
keyed, smooth = G.keyed, G.smooth
EYE_Z = 8.6                              # no lens past this (the party's gate keep-out at scale 1.6)


def size_at(f):
    if f <= E["ignite"]:
        return 1.0
    if f <= E["sun"]:
        return 1.0 + 0.8 * smooth(E["ignite"], E["sun"], f)
    if f <= E["impact"]:
        return 1.8
    return keyed({E["impact"]: 1.8, E["huss1"]: 1.5, E["huss2"]: 1.2, E["huss3"]: 1.0}, f) if f < E["huss3"] else 1.0


# ---- where he is: lift, yaw ----------------------------------------------------------------------------
LIFT = {0: 0.0, 24: 0.0, 27: 0.25, 30: 1.0, 36: 2.8, 42: 3.15, 50: 3.0, 58: 3.2, 66: 3.05, 76: 3.1, 86: 4.2, 96: 5.0,
        108: 5.05, 118: 5.0, 124: 4.9, 128: 1.6, 133: 1.0, 139: 0.5, 144: 0.25, 148: 0.03, 150: 0.0, LAST: 0.0}
YAW_IGNITE = -75.0                        # side-on to the lens at the gate's side: it sees the ignition three-quarters
YAW_F = -160.0                            # facing the lens three-quarters from the system's growth on
YAW = {0: 0.0, 22: 0.0, 26: -8.0, 34: -70.0, 40: YAW_IGNITE, 50: YAW_IGNITE, 60: YAW_IGNITE - 10.0, 76: YAW_IGNITE - 25.0,
       96: YAW_F, 108: YAW_F, 118: YAW_F, 150: YAW_F, 153: YAW_F, 158.5: -360.0, LAST: -360.0}


def lift(f):
    return max(0.0, keyed(LIFT, f))


def yaw(f):
    return keyed(YAW, f)


# ---- the body, his own space ----------------------------------------------------------------------------
PELVIS = {0: V(0, -0.157, 0), 3: V(0, -0.4, 0.05), 6: V(0, -0.45, 0.05), 10: V(0, -0.32, 0.03), 13: V(0, -0.45, 0.05),
          17: V(0, -0.32, 0.03), 20: V(0, -0.45, 0.05), 24: V(0, -0.2, 0), 30: V(0, 0.0, 0), 50: V(0, 0.0, 0),
          70: V(0, 0.0, 0.1), 74: V(0, -0.1, 0.2), 78: V(0, 0.0, 0), 117: V(0, 0.0, 0), 118: V(0, -0.1, -0.03),
          120: V(0, -0.06, 0), 122: V(0, 0.0, 0), 124: V(0, 0.0, 0), 128: V(0, -0.15, 0),
          139: V(0, -0.35, 0.05), 150: V(0, -0.6, 0.08), 152: V(0, -0.4, 0.04), 154: V(0, -0.3, 0), 159: V(0, -0.157, 0)}
LEAN = {0: (0, 0, 0), 6: (-8, 0, 0), 20: (-8, 0, 0), 26: (0, 0, 0), 36: (6, 0, 0), 44: (6, 0, 0), 46: (6, -10, 5),
        50: (8, 4, 0), 53: (8, 12, -6), 55: (8, 10, -4), 57: (8, -2, 0), 60: (8, -12, 6), 63: (8, -6, 3),
        66: (10, 0, 0), 70: (32, 0, -4), 75: (36, 0, -4), 79: (2, 0, 0), 83: (-4, 0, 0), 92: (8, 0, 0), 96: (4, 0, 0),
        108: (2, 0, 0), 117: (2, 0, 0), 118: (-3, 0, 0), 122: (2, 0, 0), 124: (2, 0, 0), 128: (-4, 0, 0), 150: (-8, 0, 0), 153: (-6, 0, 0), 159: (0, 0, 0)}
CHEST = {0: STANCE["chest"], 6: (-20, 0, 0), 20: (-20, 0, 0), 26: (-6, 0, 0), 36: (6, 0, 0), 44: (10, 0, 0),
         46: (6, -22, 6), 49: (5, 4, 0), 52: (4, 22, -6), 55: (5, 18, -4), 56: (6, 6, 0), 58: (5, -10, 3),
         61: (4, -24, 6), 64: (6, -6, 0), 66: (6, 0, 0), 72: (12, 0, 0), 79: (-4, 0, 0), 82: (-10, 0, 0),
         86: (2, 0, 0), 92: (8, 0, 0), 108: (2, 0, 0), 117: (0, 0, 0), 118: (-7, 0, 0), 120: (-4, 0, 0),
         122: (0, 0, 0), 124: (2, 0, 0), 128: (-14, 0, 0), 150: (-22, 0, 0), 152: (-12, 0, 0), 154: (-24, 0, 0), 159: STANCE["chest"]}
HEAD = {0: STANCE["head"], 6: (-18, 0, 0), 20: (-18, 0, 0), 24: (10, 0, 0), 30: (30, 0, 0), 36: (28, 0, 0),
        44: (34, 0, 0), 50: (40, 0, 0), 54: (35, 15, 0), 62: (35, -15, 0), 65: (30, 0, 0), 67: (12, 0, 0), 69: (32, 0, 0),
        72: (34, -40, 0), 75: (36, -45, 0), 80: (30, 0, 0), 96: (34, 0, 0), 104: (25, 0, 0), 108: (30, 0, 0), 117: (30, 0, 0),
        112: (28, -12, 0), 117: (28, -12, 0), 118: (8, -6, 0), 120: (16, -3, 0), 122: (24, 0, 0), 124: (20, 0, 0), 127: (-10, 0, 0), 128: (-15, 0, 0), 150: (-18, 0, 0), 152: (-10, 0, 0), 154: (-28, 0, 0),
        159: STANCE["head"]}
WRIST_L = {3: V(-1.5, 2.9, -0.5), 20: V(-1.5, 2.9, -0.5), 26: V(-1.55, 3.3, -0.6), 34: V(-1.4, 3.8, -1.2),
           38: V(-1.05, 3.9, -1.15), 44: V(-1.3, 3.95, -1.15), 50: V(-1.9, 4.1, -1.0), 54: V(-1.8, 3.0, -0.6),
           56: V(-1.5, 2.75, -0.5), 59: V(-0.55, 3.3, -1.0), 62: V(-0.5, 5.2, -0.55), 66: V(-1.45, 3.35, -0.55), 68: V(-1.25, 4.0, 0.3),
           70: V(-0.55, 4.9, 1.7), 75: V(-0.55, 4.9, 1.7), 79: V(-0.5, 3.9, -0.9), 82: V(-0.55, 3.8, -0.95),
           92: V(-1.75, 3.55, -0.95), 96: V(-1.7, 3.25, -0.9), 104: V(-1.5, 2.6, -0.6), 118: V(-1.5, 2.7, -0.6),
           124: V(-1.6, 3.0, -0.4), 150: V(-1.6, 3.0, -0.4), 154: V(-1.2, 2.6, 0.5)}
HAND_L = {3: (0, 0, 0), 34: (0, 0, -20), 38: (0, 0, -80), 44: (0, 0, -80), 50: (0, 0, -60), 56: (0, 0, 0),
          59: (60, 0, 0), 62: (150, 0, 0), 66: (0, 0, 0), 70: (180, 0, 0), 75: (180, 0, 0), 79: (90, 0, 0),
          82: (90, 0, 0), 92: (90, 0, -40), 96: (0, 0, 0), 154: (0, 0, 0)}
WRIST_R = {24: V(1.5, 3.4, -0.9), 30: V(1.5, 3.9, -1.0), 34: V(1.3, 4.0, -1.3), 38: V(1.05, 3.9, -1.15),
           44: V(1.3, 3.95, -1.15), 47: V(1.6, 3.2, -0.7), 49: V(1.5, 2.8, -0.45), 52: V(0.55, 3.3, -1.0),
           55: V(0.5, 5.2, -0.55), 58: V(1.5, 3.2, -0.6), 66: V(1.5, 3.2, -0.6), 70: V(2.2, 3.0, 1.4),
           75: V(2.2, 3.0, 1.4), 79: V(0.5, 3.9, -0.9), 82: V(0.55, 3.8, -0.95), 92: V(1.75, 3.55, -0.95),
           96: V(1.4, 4.8, -0.9), 99: V(0.8, 5.45, -0.4), 101: V(0.8, 5.45, -0.45), 106: V(0.6, 3.05, -1.05),
           110: V(2.1, 5.0, -0.1), 112: V(2.12, 5.03, -0.1), 117: V(2.12, 5.03, -0.1), 118: V(2.05, 4.45, -0.55),
           120: V(1.6, 4.4, -0.85), 124: V(1.45, 3.9, -0.7)}
HAND_R = {24: (0, 0, 20), 34: (0, 0, 20), 38: (0, 0, 80), 44: (0, 0, 80), 47: (0, 0, 40), 49: (-20, 0, 0),
          52: (70, 0, 0), 55: (150, 0, 0), 58: (0, 0, 0), 66: (0, 0, 0), 70: (0, 0, 40), 79: (90, 0, 0), 82: (90, 0, 0),
          92: (90, 0, 40), 96: (150, 0, 0), 101: (175, 0, 0), 106: (20, 0, 0), 110: (-35, 0, 140), 117: (-35, 0, 140), 118: (15, 0, 100), 120: (10, 0, 95)}
FEET = {"R": {0: V(FOOT_X, 0, 0), 2: V(0.55, 0, -0.25), 22: V(0.55, 0, -0.25), 27: V(0.5, 0.05, -0.15), 34: V(0.4, 0.3, 0.05),
              60: V(0.42, 0.25, 0.1), 70: V(0.45, 1.15, -0.95), 75: V(0.45, 1.15, -0.95), 80: V(0.4, 0.25, 0.05),
              118: V(0.4, 0.25, 0.05), 130: V(0.45, 0.15, 0.0), 146: V(0.55, 0.0, -0.25), 150: V(0.55, 0, -0.2),
              158: V(FOOT_X, 0, 0)},
        "L": {0: V(-FOOT_X, 0, 0), 2: V(-0.55, 0, 0.25), 22: V(-0.55, 0, 0.25), 29: V(-0.5, 0.05, 0.2), 34: V(-0.42, 0.2, 0.25),
              60: V(-0.42, 0.15, 0.25), 70: V(-0.45, 0.1, 0.3), 75: V(-0.45, 0.1, 0.3), 80: V(-0.42, 0.15, 0.25),
              118: V(-0.42, 0.15, 0.25), 130: V(-0.5, 0.1, 0.2), 146: V(-0.55, 0.0, 0.25), 150: V(-0.55, 0, 0.25),
              158: V(-FOOT_X, 0, 0)}}
PITCH = {"R": {0: 0, 22: 0, 27: -25, 34: -45, 70: -20, 75: -20, 80: -45, 130: -40, 144: -15, 146: 0, 150: 0, 159: 0},
         "L": {0: 0, 22: 0, 25: -15, 29: -30, 34: -50, 118: -50, 130: -40, 144: -15, 146: 0, 150: 0, 159: 0}}

# ---- the ball, before it is the sun's free flight ------------------------------------------------------
CONTACTS = {6: V(0.9, BALL_R, -1.2), 13: V(0.45, BALL_R, -1.4), 20: V(0.0, BALL_R, -1.55)}
SUN_BODY = {36: V(0.0, 3.95, -1.6), 44: V(0.0, 4.0, -2.0), 50: V(0.0, 4.5, -2.4), 58: V(0.0, 7.7, -1.3), 72: V(0.0, 7.8, -0.9), 86: V(0.0, 8.5, -0.5),
            96: V(0.0, 8.4, -0.2), 108: V(0.0, 7.7, -0.2), 124: V(0.0, 7.7, -0.2)}


def dribble_y(f):
    """The ball's height 3..20 (his space, from the floor): three tight dribbles."""
    if f <= 6:
        return 3.0 - (3.0 - BALL_R) * ((f - 3) / 3.0) ** 1.5
    for c0, c1 in ((6, 13), (13, 20)):
        if f <= c1:
            mid = c0 + 3.5
            if f <= mid:
                return BALL_R + (3.0 - BALL_R) * (1 - (1 - (f - c0) / 3.5) ** 2)
            return 3.0 - (3.0 - BALL_R) * ((f - mid) / 3.5) ** 1.5
    return BALL_R


def dribble_xz(f):
    if f <= 9.5:
        return CONTACTS[6]
    if f <= 16.5:
        return CONTACTS[6].lerp(CONTACTS[13], smooth(9.5, 13, f))
    return CONTACTS[13].lerp(CONTACTS[20], smooth(16.5, 20, f))


STANCE_WRIST, STANCE_HAND = G.STANCE_WRIST, G.STANCE_HAND
PELVIS_REST = G.PELVIS_REST


def pose_at(f):
    p = G.Pose()
    G.stance_pose(p)
    p.R = G.yaw_m(yaw(f))
    p.T = Vector((0.0, lift(f), 0.0))
    p.pelvis = keyed(PELVIS, f)
    p.lean = tuple(keyed(LEAN, f))
    p.chest, p.head = tuple(keyed(CHEST, f)), tuple(keyed(HEAD, f))
    for s in ("R", "L"):
        p.feet[s] = G.tiptoe(keyed(FEET[s], f), keyed(PITCH[s], f))
    # left arm
    if f <= 3:
        u = smooth(0, 3, f)
        p.wrists["L"] = STANCE_WRIST["L"].lerp(WRIST_L[3], u)
        p.hands["L"] = STANCE_HAND["L"].slerp(G.q_of(HAND_L[3]), u).to_matrix()
    elif f < 152:
        p.wrists["L"] = keyed(WRIST_L, f)
        p.hands["L"] = huss_anim.angles(*keyed(HAND_L, f))
    # right arm: the stance, the dribbles (on top of the ball while it is in reach), then the table
    if f <= 2:
        u = smooth(0, 2, f)
        top = Vector((CONTACTS[6].x, 3.0 + 0.944, CONTACTS[6].z + 0.2))
        p.wrists["R"] = STANCE_WRIST["R"].lerp(top, u)
        p.hands["R"] = STANCE_HAND["R"].slerp(Quaternion(), u).to_matrix()
    elif f < 22:
        b = dribble_xz(f)
        y = max(dribble_y(f) + 1.04, 3.0 + keyed(PELVIS, f).y + 0.157 + 0.05)
        p.wrists["R"] = Vector((b.x + 0.05, y, b.z - 0.05))
        p.hands["R"] = Matrix.Identity(3)
    elif f < 24:
        u = smooth(21, 24, f)
        b = dribble_xz(f)
        p.wrists["R"] = Vector((b.x + 0.05, 3.0 + keyed(PELVIS, f).y + 0.2, b.z - 0.05)).lerp(WRIST_R[24], u)
        p.hands["R"] = Quaternion().slerp(G.q_of(HAND_R[24]), u).to_matrix()
    elif f <= 124:
        p.wrists["R"] = keyed(WRIST_R, f)
        p.hands["R"] = huss_anim.angles(*keyed(HAND_R, f))
    else:
        p.wrists["R"] = belt_wrist(f)
        p.hands["R"] = huss_anim.angles(-10, 0, 0)
    carry(f, p)
    breathe(f, p)
    if f >= 151:
        # the ball on his upturned fingertips at chest height, the bow, then home to the stance
        k = smooth(150, 152.5, f)
        show_w, show_h = V(1.45, 3.6, -0.75), G.q_of((-175, 0, 0))
        w = p.wrists["R"].lerp(show_w, k)
        h = G.q_of(p.hands["R"]).slerp(show_h, k)
        home = smooth(155, 159, f)
        p.wrists["R"] = w.lerp(STANCE_WRIST["R"], home)
        p.hands["R"] = h.slerp(STANCE_HAND["R"], home).to_matrix()
        lw = keyed(WRIST_L, min(f, 154))
        p.wrists["L"] = lw.lerp(STANCE_WRIST["L"], home)
        p.hands["L"] = G.q_of(huss_anim.angles(*keyed(HAND_L, min(f, 154)))).slerp(STANCE_HAND["L"], home).to_matrix()
    if f >= 159:
        G.stance_pose(p)
        p.R, p.T = Matrix.Identity(3), Vector((0, 0, 0))
        p.feet = {"R": (Vector((FOOT_X, 0, 0)), (0.0, 0.0, 0.0)), "L": (Vector((-FOOT_X, 0, 0)), (0.0, 0.0, 0.0))}
    p.poles["pole_elbow.R"] = Vector((2.4, 3.2, 1.5)).lerp(Vector((3.0, 2.8, 0.6)), smooth(106, 110, f) * (1 - smooth(119, 123, f)))
    p.poles["pole_elbow.L"] = Vector((-2.4, 3.2, 1.5))
    return p


def carry(f, p):
    """The arms ride on the chest's twist: a gesture starts in the chest and the hand, keyed for a square
    chest, is carried round with it (the hand's own keys then arrive later than the chest's)."""
    if not (40 <= f <= 98):
        return
    twist = math.radians(p.chest[1] + p.lean[1])
    if abs(twist) < 1e-4:
        return
    turn = Matrix.Rotation(twist, 3, "Y")
    pivot = PELVIS_REST + p.pelvis
    for s in ("R", "L"):
        if s in p.wrists:
            p.wrists[s] = pivot + turn @ (p.wrists[s] - pivot)
            h = p.hands[s].to_matrix() if isinstance(p.hands[s], Quaternion) else p.hands[s]
            p.hands[s] = turn @ h


def breathe(f, p):
    """A floating body is never a statue: while he floats, a slow rise and fall of the body, the legs drifting
    against it, the head and the hands settling a few frames late."""
    w = smooth(26, 34, f) * (1 - smooth(118, 126, f))
    if w <= 0:
        return
    t = 2 * math.pi * f / 42.0
    p.pelvis = p.pelvis + Vector((0, 0.05 * math.sin(t), 0)) * w
    for s, ph in (("R", 1.1), ("L", 1.9)):
        pos, ang = p.feet[s]
        p.feet[s] = (pos + Vector((0, 0.04 * math.sin(t + ph), 0.07 * math.sin(t + ph + 0.6))) * w, ang)
        if s in p.wrists:
            p.wrists[s] = p.wrists[s] + Vector((0, 0.035 * math.sin(t - 0.9), 0)) * w
    p.head = (p.head[0] + 2.5 * math.sin(t - 0.7) * w, p.head[1], p.head[2])
    p.chest = (p.chest[0] + 1.5 * math.sin(t - 0.3) * w, p.chest[1], p.chest[2])


# ---- re-entry: the three dribbles of the sun (his space, from his own floor: he sinks as he dribbles) ----
POUNDS = (E["huss1"], E["huss2"], E["huss3"])
FALL = 124                                # the camera holds the diamond ring to here; then gravity comes back
RISE = 5                                  # frames from a pound up into his hand
HAND_TOP = 3.35                           # the wrist's height when the ball rides up into his hand (his space)


def belt_wrist(f):
    """The right wrist on 120..152, his space: down with each push, up with each rebound."""
    k = {124: 0.0, 133: 0.0, 136: 0.6, 139: 1.0, 141: 0.6, 144: 0.2, 147: 0.6, 150: 1.0, 152: 0.3}
    d = keyed(k, f)
    return Vector((1.35, HAND_TOP - 1.0 * d, -0.6 + 0.1 * d))


# ======================================================================================================
# BUILD
# ======================================================================================================
MEMO = {}


def build(rebuild_rig=True, venue="party"):
    for module in (huss_rig, huss_anim, G):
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
    global STANCE_WRIST, STANCE_HAND
    STANCE_WRIST, STANCE_HAND = G.STANCE_WRIST, G.STANCE_HAND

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

    MEMO.clear()
    G.PTS.clear()
    poses = {}
    for f in range(0, LAST + 1):
        p = pose_at(f)
        G.apply(take, f, p)
        poses[f] = p
    # the ball
    ball_at = {}
    for f in range(0, LAST + 1):
        p = poses[f]
        flat = Vector((p.T.x, 0, p.T.z))
        if f <= 2 or f > E["settle"]:
            continue
        if f < 20:
            xz = dribble_xz(f)
            ball_at[f] = flat + p.R @ Vector((xz.x, dribble_y(f), xz.z))
        elif f < E["ignite"]:
            # the third does not come back down: it rises slowly past his open hand to his chest
            c = CONTACTS[20]
            start = flat + p.R @ c
            target = p.point(SUN_BODY[36])
            u = (f - 20) / (E["ignite"] - 20)
            ball_at[f] = start.lerp(target, 1 - (1 - u) ** 1.6)
        elif f <= FALL:
            ball_at[f] = p.point(keyed(SUN_BODY, f))
        else:
            ball_at[f] = None                 # set below: the fall, the floor and his hand
    # the fall: gravity comes back on FALL and the blazing sun drops past his right side to the stage on huss1
    p0, p1 = poses[FALL], poses[E["huss1"]]
    start = p0.point(SUN_BODY[FALL])
    r1 = BALL_R * size_at(E["huss1"])
    hit = Vector((p1.T.x, 0, p1.T.z)) + p1.R @ Vector((1.45, r1, -1.0))
    for f in range(FALL + 1, E["huss1"] + 1):
        u = (f - FALL) / (E["huss1"] - FALL)
        sideways = 1 - (1 - u) ** 2                   # out to his side first,
        down = u ** 2                                 # then the fall, faster and faster
        ball_at[f] = Vector((start.x + (hit.x - start.x) * sideways, start.y + (hit.y - start.y) * down,
                             start.z + (hit.z - start.z) * sideways))
    for f in range(E["huss1"] + 1, E["settle"] + 1):
        take.set_frame(f)
        hand = _under_hand(take, f)
        prev = max(c for c in POUNDS if c <= f)
        nxt = min([c for c in POUNDS if c >= f] or [999])
        r = BALL_R * size_at(f)
        floor = Vector((hand.x, r, hand.z))
        if f == nxt:
            ball_at[f] = floor
        elif nxt - f <= 3:
            k = 1 - (nxt - f) / 3.0
            ball_at[f] = hand.lerp(floor, k ** 1.6)
        elif f - prev <= RISE:
            k = (f - prev) / RISE
            ball_at[f] = floor.lerp(hand, 1 - (1 - k) ** 2)
        else:
            ball_at[f] = hand
    take.ball_hold(0, "R", 1)
    take.ball_hold(3, "R", 0)
    take.ball_hold(E["settle"] + 1, "R", 1)
    spin = 0.0
    for f in range(0, LAST + 1):
        take.ball_size(f, size_at(f))
        if f in ball_at and ball_at[f] is not None:
            take.ball_at(f, *ball_at[f])
        if 3 <= f <= 22 or FALL < f <= E["settle"]:
            spin += 13.0
        elif E["ignite"] <= f <= E["impact"]:
            spin += 3.0
        take.ball_spin(f, spin, 0, 0)
    for f in range(0, E["settle"] + 1):
        take.grip(f, "R", 0, 0, 0)
    for f in range(E["settle"] + 1, LAST + 1):
        take.set_frame(f)
        k = 1 - smooth(155, 159, f)
        if k <= 0:
            take.grip(f, "R", 0, 0, 0)
            continue
        c, size, m = G.part_box(take, "RightHand")
        on_top = c + m @ Vector((0, size.y / 2 + BALL_R + 0.02, 0))
        full = G.grip_to(take, f, "R", on_top)
        take.grip(f, "R", *(full * k))
    for name, frame in EVENTS.items():
        take.event(name, frame)
    take.fix_quaternions()
    MEMO["poses"] = poses
    G._restyle_all(take)            # before the camera reads the ball: the hold switches must be CONSTANT already
    G.PTS.clear()
    cameras(take, venue)
    G._restyle_all(take)
    scene.frame_set(0)
    return take


def _under_hand(take, f):
    """Where a ball of this frame's size rides under his right hand (root space)."""
    c, size, m = G.part_box(take, "RightHand")
    return c + m @ Vector((0, -(size.y / 2 + BALL_R * size_at(f) + 0.02), 0))


# ======================================================================================================
# THE CAMERA (rough for the first export): one slow drift, keyed by beat, the gate behind the lens
# ======================================================================================================
def cam_keys(venue):
    """{frame: (eye, aim, fov)} in root space at scale 1 (aim and lens are refitted: camera_plan). Every eye
    is on the gate's side of the stage looking toward the crowd, so the gate is always behind the lens."""
    return {
        0: (V(2.6, 3.4, 7.6), None, None),
        12: (V(2.8, 3.6, 7.8), None, None),        # the drift round to his side starts early: never a whip
        30: (V(3.8, 5.6, EYE_Z), None, None),
        36: (V(4.2, 6.6, EYE_Z), None, None),
        48: (V(2.6, 6.4, 6.2), None, None),         # in, while the lens widens: the dolly-zoom
        56: (V(2.0, 3.6, 7.4), None, None),
        70: (V(0.4, 3.2, EYE_Z), None, None),
        78: (V(-0.4, 2.6, EYE_Z), None, None),
        92: (V(1.2, 1.5, EYE_Z), None, None),
        100: (V(2.6, 4.0, 8.0), None, None),
        124: (V(2.6, 4.0, 8.0), None, None),
        128: (V(1.6, 2.2, EYE_Z), None, None),       # down with the falling sun: his front, low, for the hit
        139: (V(2.0, 3.0, EYE_Z), None, None),
        152: (V(1.8, 4.0, EYE_Z), None, None),
        LAST: (V(1.6, 4.2, EYE_Z), None, None),
    }


def ORBIT_ROOM(f):
    """Room kept in the picture round the sun for the planets' orbits (studs, at scale 1)."""
    if f < E["sun"]:
        return 0.0
    return keyed({E["sun"]: 2.5, E["launch3"]: 3.5, E["impact"]: 3.5}, f) if f <= E["impact"] else 0.0


CORONA = 1.4                              # the corona's reach above the sun's centre, in sun radii
def fit(eye, aim, pts, band):
    """The vertical lens that holds every point inside the band, at 4:3 as well (the narrowest picture)."""
    y0, y1, x0, x1 = G.extent(eye, aim, pts)
    return math.degrees(2 * math.atan(max(abs(y0), abs(y1), abs(x0) / 1.333, abs(x1) / 1.333) / band))


BAND_LAUNCH = 0.84


def min_size(f):
    """His least height in the picture: large while the orbits are small, easing back as the system widens."""
    return keyed({E["sun"]: 0.48, E["lounge"] + 2: 0.48, E["grow"] + 14: 0.37, E["align"]: 0.42}, f) if E["sun"] <= f < E["align"] else MIN_SIZE


MIN_SIZE = 0.44                           # his height in the picture, at least
BAND_LOCK = 0.76                          # totality fills the picture to the bars
CREEP = 0.06
BAND_EARLY = 0.62                         # the dribbles and the lift-off: room above his hair and hat
BAND = 0.74                               # him and the sun inside this share of the half-height
LOCKED = (100, FALL)                       # square on, still, through the alignment and totality


def camera_plan(take, venue="party"):
    """Eye from the beat's keys; aim and lens fitted to him and the sun together, then averaged over
    nine frames (one slow drift, never a lens tuned frame by frame); locked through totality."""
    if ("plan", venue) in MEMO:
        return MEMO[("plan", venue)]
    keys = cam_keys(venue)
    eye, aim, fov = {}, {}, {}
    for f in range(0, LAST + 1):
        eye[f] = keyed({k: v[0] for k, v in keys.items()}, f)
        pts, ball = G.body_points(take, f)
        r = BALL_R * size_at(f)
        union = list(pts) + [ball + Vector((0, r, 0)), ball - Vector((0, r, 0)), ball + Vector((r, 0, 0)), ball - Vector((r, 0, 0))]
        if E["align"] + 4 <= f <= FALL:
            union.append(ball + Vector((0, CORONA * r, 0)))         # room for the corona above the sun
        if f > E["impact"]:
            for g in (f - 2, f - 1, f + 1, f + 2):                    # the dribbled sun's path round this frame
                if 0 <= g <= LAST:
                    bg = G.body_points(take, g)[1]
                    union += [bg + Vector((0, r, 0)), bg - Vector((0, r, 0))]
        orbit = ORBIT_ROOM(f)
        if orbit:
            union += [ball + Vector((dx, 0, dz)) for dx, dz in ((orbit, 0), (-orbit, 0), (0, orbit), (0, -orbit))]
        lo = Vector((min(p.x for p in union), min(p.y for p in union), min(p.z for p in union)))
        hi = Vector((max(p.x for p in union), max(p.y for p in union), max(p.z for p in union)))
        aim[f] = (lo + hi) / 2
        want = fit(eye[f], aim[f], union, BAND if f >= E["ignite"] else BAND_EARLY)
        core = list(pts) + [ball + Vector((0, r, 0)), ball - Vector((0, r, 0))]
        if E["align"] + 4 <= f <= FALL:
            core.append(ball + Vector((0, CORONA * r, 0)))
        need = fit(eye[f], aim[f], core, BAND if f >= E["ignite"] else BAND_EARLY)                 # him and the sun, always
        y0, y1, _x0, _x1 = G.extent(eye[f], aim[f], pts)
        least = min_size(f)
        cap = math.degrees(2 * math.atan((y1 - y0) / (2 * least)))      # him never under the frame's least size
        if E["sun"] <= f <= E["grow"] + 14:
            need = fit(eye[f], aim[f], core, BAND_LAUNCH)              # the launches: him large, the sun near the edge
            need = max(need, math.degrees(2 * math.atan((y1 - y0) / (2 * 0.52))))   # and never over 0.52
        fov[f] = (max(need, min(want, cap) if f <= E["impact"] else want), core)
    plan = {}
    # after the snap the dribbled sun reaches the floor: each lens holds the next frames' too (a window's
    # largest), and that is then averaged like the rest, so the lens never jumps
    peak = {f: (max(fov[g][0] for g in range(max(0, f - 3), min(LAST, f + 3) + 1)) if f > E["huss1"] else fov[f][0])
            for f in range(0, LAST + 1)}
    for f in range(0, LAST + 1):
        win = range(max(0, f - 4), min(LAST, f + 4) + 1)
        a = sum((aim[g] for g in win), Vector()) / len(win)
        fv = max(fit(eye[f], a, fov[f][1], BAND), sum(peak[g] for g in win) / len(win))
        plan[f] = [eye[f], a, fv]
    lo, hi = LOCKED
    a = sum((plan[f][1] for f in range(lo, hi + 1)), Vector()) / (hi - lo + 1)
    fv = max(fit(plan[lo][0], a, fov[f][1], BAND_LOCK) for f in range(lo, hi + 1))
    for f in range(lo, hi + 1):
        # a slow creep in through the stillness (about six per cent), held through the diamond ring
        plan[f] = [plan[lo][0], a, fv * (1 - CREEP * smooth(E["totality"], E["impact"], f))]
    for f in list(range(lo - 4, lo)) + list(range(hi + 1, hi + 5)):    # into and out of the lock
        u = smooth(lo - 5, lo, f) if f < lo else 1 - smooth(hi, hi + 5, f)
        plan[f] = [plan[f][0], plan[f][1].lerp(a, u), plan[f][2] + (fv - plan[f][2]) * u]
    MEMO[("plan", venue)] = plan
    return plan


def camera_sizes(take, venue="party"):
    plan = camera_plan(take, venue)
    out = {}
    for f in range(0, LAST + 1):
        e, a, fv = plan[f]
        pts, ball = G.body_points(take, f)
        r = BALL_R * size_at(f)
        y0, y1, x0, x1 = G.extent(e, a, pts)
        b0, b1, _bx0, _bx1 = G.extent(e, a, [ball + Vector((0, r, 0)), ball - Vector((0, r, 0))])
        t = math.tan(math.radians(fv) / 2)
        out[f] = ((y1 - y0) / (2 * t), max(abs(y0), abs(y1), abs(b0), abs(b1)) / t)
    return out


def cameras(take, venue="party"):
    plan = camera_plan(take, venue)
    take.shot("A", 0, track=False)
    for f in range(0, LAST + 1):
        e, a, fv = plan[f]
        take.cam("A", f, tuple(e), tuple(a), fov=fv, up=(0, 1, 0))


def check(take):
    out = []
    low = []
    for f in range(0, LAST + 1):
        take.set_frame(f)
        for part in ("RightFoot", "LeftFoot", "RightHand", "LeftHand", "Head"):
            y = G.lowest(take, part)
            if y < -0.08:
                low.append("%d %s %.2f" % (f, part, y))
        b = take.ball_where()
        if b.y < BALL_R * take.ball.scale.x - 0.03:
            low.append("%d ball %.2f" % (f, b.y))
    out.append("%s below the floor: %s" % ("!" if low else " ", ", ".join(low[:16]) or "nothing"))
    worst, misses = (0, 0, ""), {}
    for f in range(0, LAST + 1):
        take.set_frame(f)
        for part, ctl in (("RightFoot", "ik_foot.R"), ("LeftFoot", "ik_foot.L"), ("RightHand", "ctl_hand.R"), ("LeftHand", "ctl_hand.L")):
            miss = (take.pb[ctl].head - take.pb[part].head).length
            worst = max(worst, (miss, f, part))
            if miss > 0.08:
                misses.setdefault(part, []).append("%d:%.2f" % (f, miss))
    out.append("%s worst IK miss %.3f on %d (%s)" % ("!" if worst[0] > 0.15 else " ", worst[0], worst[1], worst[2]))
    for part, frames in misses.items():
        out.append("  IK misses over 0.08 for %s: %s" % (part, frames[:20]))
    # the sun over his head
    gaps = []
    for f in range(E["sun"] + 8, E["impact"] + 1):
        take.set_frame(f)
        head = G.part_box(take, "Head")
        r = BALL_R * take.ball.scale.x
        gaps.append((G.box_gap(take.ball_where(), head) - r, f))
    out.append("  sun's surface above his head (58-118): nearest %.2f on %d" % min(gaps))
    plan = camera_plan(take)
    worst_edge, worst_disc = (9, 0), (9, 0)
    for f in range(E["cock"] - 4, E["impact"] + 1):
        take.set_frame(f)
        e, a, fv = plan[f]
        t = math.tan(math.radians(fv) / 2)
        hand = G.corners(take, "RightHand")
        _y0, _y1, x0, x1 = G.extent(e, a, hand)
        y0, y1 = _y0, _y1
        edge = min(BAND_LOCK - abs(y0) / t, BAND_LOCK - abs(y1) / t, 1.333 - abs(x0) / t, 1.333 - abs(x1) / t)
        worst_edge = min(worst_edge, (edge, f))
        ball = take.ball_where()
        r = BALL_R * size_at(f)
        fwd, right, top = G.basis(e, a)
        def scr(q):
            d = q - e
            z = d.dot(fwd)
            return Vector((d.dot(right) / z, d.dot(top) / z))
        sc = scr(ball)
        rr = r / (ball - e).dot(fwd)
        gap = min((scr(q) - sc).length for q in hand) - rr
        worst_disc = min(worst_disc, (gap / t, f))
    out.append("%s cocked hand %d-%d: nearest the picture's edge (4:3, the band) %.2f of the half-height on %d; nearest the sun's disc %.2f on %d" % (
        "!" if worst_edge[0] < 0 or worst_disc[0] < 0 else " ", E["cock"] - 4, E["impact"], worst_edge[0], worst_edge[1], worst_disc[0], worst_disc[1]))
    sz = camera_sizes(take)
    for a, b, name in ((0, 21, "bounces"), (22, 35, "lift"), (36, 50, "ignite"), (51, 75, "planets"), (76, 95, "grow"),
                       (96, 117, "align/totality"), (118, 150, "re-entry"), (151, LAST, "landing")):
        seg = [(sz[f][0], f) for f in range(a, b + 1)]
        edge = max(sz[f][1] for f in range(a, b + 1))
        out.append("%s %s %d-%d: him %.2f (%d) to %.2f; furthest of him and the sun from the centre %.2f of the half-height" % (
            "!" if min(seg)[0] < 0.30 or edge > 0.82 else " ", name, a, b, min(seg)[0], min(seg)[1], max(seg)[0], edge))
    return out
