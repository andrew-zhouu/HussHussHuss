"""METEOR DUNK: the choreography, as keyframes on the R15 proxy rig.

Run inside Blender (tools/blender must be on sys.path; see assets/README.md):

    import meteor_dunk
    take = meteor_dunk.build()                  # rig + stage + every key; the party's cameras
    print("\\n".join(meteor_dunk.check(take)))

The clip is 5.2 seconds at 30 fps (frames 0..156), the length Config gives move 6.
Angles follow tools/blender/huss_anim.py: degrees, CFrame.Angles order, root space in studs.
Sources: review/showoff-advanced/meteor/BRIEF.md and the director's notes NOTES_v2a.md.

The idea: the stage's ring, a ring 44.5 studs above it and the moon sit on one vertical line. He
points at the sky, goes up that line, hangs in front of the moon, sets the ball alight and comes
back down the same line with the ball leading, into the stage. Then he blows the fire out.

The beats
    0           STANCE        the game's HUSS stance, ball in the right hand
    2  -  15    MARK THE SKY  left arm up at the sky, a little forward; held, still stretching
    15 -  30    LOAD          arms sweep down and back, deep two-foot crouch, eyes up
    30 -  34    LAUNCH        three push frames (the feet come in), toe-off on 33, one thrust frame
    34 -  44    ROCKET        one vertical line: ball arm up, free arm down
    44 -  56    UNFOLD        a swan: prone and level by 56, "THE EAGLE", wings swept back
    56 -  66    HANG          floating and slowly tipping; the ball catches fire on 60
    66 -  78    DIVE          the wings fold (66-74) as the body tips head-down (by 78)
    78 -  80    THE SPEAR     head-down, one line from toes to ball; the ball is on the vertical
    80 -  90    FOLD          the legs swing under; the ball keeps falling straight
    90          IMPACT        "THE PIN": ball, LEFT foot and RIGHT knee land together
    100 - 103   THE LOOK      head snaps up to the crowd
    104 - 112   HUSS 1        "THE POUND": stand, one hard dribble at his right side
    113 - 130   HUSS 2        "THE BLOW": upright, the ball out in front of his mouth
    130 - 150   HUSS 3        "MARK THE SKY" again, bigger: the bookend, held
    150 - 156   FINISH        a hop back onto the mark, into the stance
"""
import importlib
import math

import bpy
from mathutils import Matrix, Vector

import huss_anim
import huss_review
import huss_rig
import huss_scene

NAME = "MeteorDunk"
FPS = 30
LAST = 156

# ---- timeline (frames). Events are FIXED by the brief; the beats around them are ours. -----------
MARK, MARK_HOLD, LOADED, SQUEEZE = 2, 8, 27, 30
TOE_OFF = 33                           # `takeoff`: the toes leave the floor
THRUST = 34                            # one frame at about half the flight speed
BALLISTIC = 35                         # from here the pelvis is a parabola
ROCKET_END = 44                        # the unfold starts
RINGUP = 48                            # his feet clear the ring at 44.5
EAGLE = 56                             # prone and level
IGNITE = 60
WINGS_IN = 66                          # the wings start to fold ...
DIVE = 68                              # `dive`: the fall starts from rest here (the event)
BALL_LINE = WINGS_IN                   # from here the ball is on the vertical line and the body hangs behind it
WINGS_SHUT = 74                        # ... and are shut here (0.27 s)
SPEAR = 78                             # head-down: 0.7 s from level to vertical
RINGDOWN = 77
FOLD = 80
IMPACT = 90
HIT_STOP = (92, 93)                    # frozen on the hit
LOOK = 100
RISE, POUND_RELEASE, HUSS1, POUND_CATCH = 104, 107, 109, 112
HUSS2 = 125
WINDUP, STEP_OFF, HUSS3, POSE_END = 130, 137, 140, 150
FOOT_X = 0.4979

# ---- the flight. Roblox's gravity at 30 fps: 196.2 studs/s2 = 0.109 studs per frame squared. -----
K = 196.2 / (2 * FPS * FPS)
Y_TOE = 0.25                           # pelvis offset at toe-off: legs straight, on the toes
APEX = 55.5                            # the parabola's top, between frames: the hang starts at 55
HANG_DRIFT = 0.30                      # what the pelvis sinks from the top to frame 68
FULL = 2 * K * (APEX - BALLISTIC)      # flight speed leaving the floor, studs per frame (about 4.5)
Y_THRUST = Y_TOE + 0.5 * FULL          # the thrust frame covers half of it
Y_BALLISTIC = Y_THRUST + FULL
TOP = Y_BALLISTIC + K * (APEX - BALLISTIC) ** 2     # pelvis rise, derived (about 53)

# ---- the landing: LEFT foot forward, RIGHT knee down behind, the ball on the right ---------------
PIN_PELVIS = (0.05, -1.00, -0.05)      # pelvis offset at the impact
PIN_HIPS, PIN_CHEST = -24, -14         # torso pitched 38 forward, on the line of the back thigh
PIN_SR_Z = 4                           # the ball arm a little out from the body: air round the forearm
PIN_FOOT_L = (-0.85, 0, -1.30)         # flat, forward, its knee up on the far side from the ball
PIN_TOE_X = 0.55                       # the back (right) foot's toe on the floor, on its toes; its z is
PIN_KNEE_Y = 0.56                      # solved so the knee joint sits here: the shin's side on the floor
PIN_TOE_PITCH = -62                    # how far that heel is up
STAND_R, STAND_L = (0.90, 0, -0.70), PIN_FOOT_L          # where he stands after the landing
STAND_Z = -1.00                        # pelvis z while standing there
STEP_L = (-1.15, 0, -1.60)             # the step of HUSS 3: a base about 2.0 wide
SKY_Z = -1.10                          # pelvis z on that step
BLOW_FK, BLOW_ARM_IN = 115, -10       # THE BLOW: the ball arm is FK from here; it comes in 10 toward his middle
POUND_SPOT = (1.80, huss_rig.BALL_RADIUS, -2.00)          # at his right side, clear of the right toe

# The stance the game returns to (CharacterFX.computeHussPose with stance 1, pump 0).
STANCE = {
    "hips_y": -0.157, "chest": (-17, 0, 0), "head": (14, 0, 0),
    "shoulder.R": (20, 0, 7), "elbow.R": 49, "shoulder.L": (49, 0, -9), "elbow.L": 83,
}
# From the wrist joint to the point the ball rides on, in the hand's own space.
GRIP_FROM_WRIST = Vector((0.0, -0.1316 + huss_rig.GRIP_OFFSET[1], huss_rig.GRIP_OFFSET[2]))
PELVIS_REST = Vector((0.0, 2.1924, 0.0))  # LowerTorso pivot at rest (r15_default.json); hips() offsets it

# Filled in by build(): where the ball's line meets the floor, and the fall's numbers.
SLAM_SPOT = None
FALL = {}


def rise(frame):
    """Pelvis height offset from toe-off to the end of the hang."""
    if frame <= TOE_OFF:
        return Y_TOE
    if frame <= THRUST:
        return Y_THRUST
    if frame <= 55:
        return TOP - K * (APEX - frame) ** 2
    # The hang: a slow, smooth sink of HANG_DRIFT, at rest by 68 (where the fall starts from rest).
    u = min(1.0, (frame - 55) / (DIVE - 55))
    start = TOP - K * (APEX - 55) ** 2
    return start + (TOP - HANG_DRIFT - start) * u * u * (3 - 2 * u)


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
    body(take)
    ball_path(take)
    events(take)
    take.fix_quaternions()
    cameras(take, venue)
    scene.frame_set(0)
    return take


# ---- small helpers ---------------------------------------------------------------------------
def upper(take, frame, chest=None, head=None, sr=None, er=None, wr=None, sl=None, el=None, wl=None, hips=None):
    """Keys whichever upper-body joints are given. Elbows take a single flexion angle; a joint may
    also be given as a 3x3 matrix (Roblox axes)."""
    for joint, value in (("hips", hips), ("chest", chest), ("head", head), ("shoulder.R", sr), ("wrist.R", wr), ("shoulder.L", sl), ("wrist.L", wl)):
        if value is None:
            continue
        if isinstance(value, Matrix):
            take.fk(frame, joint, matrix=value)
        else:
            take.fk(frame, joint, *value)
    if er is not None:
        take.fk(frame, "elbow.R", er)
    if el is not None:
        take.fk(frame, "elbow.L", el)


def feet(take, frame, right, left, pr=0.0, pl=0.0, yr=0.0, yl=0.0):
    """Sole positions (x, y, z); p = pitch (negative = heel lifted), y = yaw."""
    take.foot(frame, "R", *right, pitch=pr, yaw=yr)
    take.foot(frame, "L", *left, pitch=pl, yaw=yl)


def tiptoe(x, toe_z, pitch):
    """The foot control for a foot standing on its toes with the toe tip at (x, 0, toe_z): the
    control pivots under the ankle, half a foot behind the toe, so a raised heel lifts it."""
    p = math.radians(pitch)
    return (x, -0.5 * math.sin(p), toe_z + 0.5 * math.cos(p))


def legs_fk(take, frame, hip_r, knee_r, ankle_r, hip_l, knee_l, ankle_l):
    """hip = (x, y, z); knee = flexion as a positive number; ankle = x (negative points the toes)."""
    take.fk(frame, "hip.R", *hip_r)
    take.fk(frame, "knee.R", -knee_r)
    take.fk(frame, "ankle.R", ankle_r)
    take.fk(frame, "hip.L", *hip_l)
    take.fk(frame, "knee.L", -knee_l)
    take.fk(frame, "ankle.L", ankle_l)


def ball_hand(take, frame, ball, fingers=(0, -1, 0)):
    """Puts the right hand (IK) where it has to be for the ball's centre to sit at `ball`, with
    the fingers pointing along `fingers`. Root space."""
    turn = Vector((0, -1, 0)).rotation_difference(Vector(fingers).normalized()).to_matrix()
    wrist = Vector(ball) - turn @ GRIP_FROM_WRIST
    take.hand(frame, "R", wrist.x, wrist.y, wrist.z, matrix=turn)


def _rot(axis, degrees):
    """A rotation about one of Roblox's axes, as a 3x3."""
    return Matrix.Rotation(math.radians(degrees), 3, axis)


def _key_quat(take, frame, bone, q):
    """Keys a bone's own (FK) quaternion directly: used to blend towards a pose read off the rig."""
    pb = take.pb[bone]
    pb.rotation_quaternion = q
    take._key(pb, "rotation_quaternion", frame)


def _shape(t, shape):
    if shape == "smooth":
        return t * t * (3 - 2 * t)
    if shape == "late":                # eases in and out, but most of the travel comes late
        t = t ** 1.5
        return t * t * (3 - 2 * t)
    if shape == "in":                  # accelerating
        return t * t
    if shape == "out":                 # decelerating
        return 1 - (1 - t) ** 2
    if isinstance(shape, (int, float)):
        return t ** shape
    return t


def curve(points, frame):
    """A value written as [(frame, value, shape)]: each shape says how the segment ARRIVING at
    that point moves ('smooth', 'late', 'in' = accelerating, 'out' = decelerating, 'lin', or a power)."""
    if frame <= points[0][0]:
        return points[0][1]
    for (fa, va, _), (fb, vb, shape) in zip(points, points[1:]):
        if fa <= frame <= fb:
            return va + (vb - va) * _shape((frame - fa) / (fb - fa), shape)
    return points[-1][1]


def _smooth(a, b, x):
    t = min(1.0, max(0.0, (x - a) / (b - a)))
    return t * t * (3 - 2 * t)


# ---- the flight, written frame by frame (see "Fast things are written, not posed") ---------------
# Pitch is the hips joint's x rotation: 0 upright, -90 prone (head to the crowd), -180 head-down.
# From level (56) to head-down (78) is one long tip: slow through the hang, fast in the dive.
PITCH = [(ROCKET_END, 0, "lin"), (EAGLE, -90, "smooth"), (SPEAR, -176, "late"), (FOLD, -175, "smooth"),
         (IMPACT, PIN_HIPS, 1.7)]
CHEST = [(THRUST, 2, "lin"), (ROCKET_END, 2, "lin"), (EAGLE, 18, "smooth"), (WINGS_IN, 22, "smooth"),
         (76, -6, "smooth"), (FOLD, -6, "lin"), (IMPACT, PIN_CHEST, "smooth")]
HEAD = [(THRUST, 26, "lin"), (36, 30, "smooth"), (ROCKET_END, 30, "lin"), (EAGLE, 17, "smooth"),
        (WINGS_IN, 18, "smooth"), (76, 45, "smooth"), (FOLD, 45, "lin"), (88, 6, "smooth"), (IMPACT, -6, "smooth")]
# The ball arm opens from overhead out to the side in the plane of the chest (a turn about the
# chest's front-back axis on top of "straight overhead") while it twists half a turn about its own
# length. Without the twist an R15 arm that went up the front ends at the side with its block
# hanging toward the feet, and the two wings do not mirror from below. With it, WING_R = 115 is the
# mirror of the free arm's 65 (both 25 degrees back from level).
WING_R = [(ROCKET_END, 0, "lin"), (EAGLE, 115, "smooth"), (WINGS_IN, 120, "smooth"), (WINGS_SHUT, 0, "smooth")]
TWIST_R = [(ROCKET_END, 0, "lin"), (EAGLE, 1, "smooth"), (WINGS_IN, 1, "lin"), (WINGS_SHUT, 0, "smooth")]
LIFT_R = [(57, 0, "lin"), (IGNITE, -10, "smooth"), (64, -6, "smooth"), (WINGS_IN, -4, "smooth"), (72, 0, "smooth")]
# The free arm: from its side out to the other side (with SIDE_L's 5: 65 from hanging, 25 back), then home.
WING_L = [(ROCKET_END, 0, "lin"), (EAGLE, 60, "smooth"), (WINGS_IN, 55, "smooth"), (WINGS_SHUT, 0, "smooth")]
ELBOWS = [(ROCKET_END, 3, "lin"), (52, 8, "smooth"), (WINGS_IN, 8, "lin"), (WINGS_SHUT, 3, "smooth")]
# The legs: a little trail on the way up, an arch with the chest at the top, a slight hollow head-down.
LEG_TRAIL = [(THRUST, -2, "lin"), (ROCKET_END, -5, "smooth"), (EAGLE, -7, "smooth"), (WINGS_IN, -10, "smooth"),
             (76, 4, "smooth"), (FOLD, 4, "lin")]
KNEES = [(THRUST, 3, "lin"), (ROCKET_END, 6, "smooth"), (EAGLE, 2, "smooth"), (WINGS_IN, 3, "lin"),
         (WINGS_SHUT, 8, "smooth"), (SPEAR, 4, "smooth"), (FOLD, 3, "lin")]
# In THE EAGLE one leg bends a little (left hip -6, knee 22), so the body is not a plank.
EAGLE_BEND = [(46, 0, "lin"), (EAGLE, 1, "smooth"), (WINGS_IN, 1, "lin"), (72, 0, "smooth")]
OVERHEAD_R = (176, 0, 3)               # the ball arm straight up at toe-off: the ball at the very tip
SIDE_L = (0, 0, -5)                    # the free arm down at his side
FIN_L = (-10, 0, -15)                  # in THE SPEAR the free arm is a fin: out 15 and swept back


# v4: the fold's pitch is written frame by frame (DESIGN_V4 3a): the spear held to 80, the hips pike
# 80-82, the tuck turns the torso through level at about 85, it is within 15 degrees of the landing on
# 88 and the last step (89 to 90) is small. No step above 24 degrees.
FOLD_PITCH = {80: -175, 81: -171, 82: -161, 83: -143, 84: -120, 85: -96, 86: -72, 87: -53, 88: -38, 89: -29, 90: PIN_HIPS}


# The legs through the fold: frame: (left hip, left knee, right hip, right knee, how far to the
# landing's spread). Hips are flexion (a forward swing, as legs_fk), knees flexion. In the world a
# thigh's forward angle from straight down is the pelvis pitch plus its hip angle.
TUCK = {81: (12, 6, 12, 6, 0.0), 82: (36, 10, 36, 10, 0.0), 83: (64, 42, 62, 42, 0.1), 84: (90, 86, 86, 86, 0.25),
        85: (108, 118, 100, 118, 0.4), 86: (116, 132, 102, 132, 0.55), 87: (106, 82, 62, 120, 0.7), 88: (98, 36, 22, 104, 0.85)}
LAND_BLEND = 0.5                       # 89: halfway from 88's reach to the landing pose


def pitch(frame):
    if FOLD <= frame <= IMPACT:
        f0 = int(math.floor(frame))
        f1 = min(IMPACT, f0 + 1)
        return FOLD_PITCH[f0] + (FOLD_PITCH[f1] - FOLD_PITCH[f0]) * (frame - f0)
    return curve(PITCH, frame)


def flight_upper(take, frame):
    """The torso and both arms on one airborne frame, 34 to 80 (the fold has its own)."""
    p, c = pitch(frame), curve(CHEST, frame)
    sr = (_rot("Y", curve(LIFT_R, frame)) @ _rot("Z", -curve(WING_R, frame)) @ huss_anim.angles(*OVERHEAD_R)
          @ _rot("Y", 180 * curve(TWIST_R, frame)))
    elbow = curve(ELBOWS, frame)
    # The free arm whips down from overhead to the side in the first three frames.
    if frame <= 36:
        sl = huss_anim.angles(*{THRUST: (112, 0, -8), 35: (48, 0, -7), 36: (-6, 0, -6)}[frame])
        el = {THRUST: 10, 35: 14, 36: 8}[frame]
    else:
        fin = _smooth(BALL_LINE, 77, frame)
        rest = huss_anim.angles(*(a + (b - a) * fin for a, b in zip(SIDE_L, FIN_L)))
        sl = _rot("Z", -curve(WING_L, frame)) @ rest
        el = elbow + 1
    upper(take, frame, hips=(p, 0, 0), chest=(c, 0, 0), head=(curve(HEAD, frame), 0, 0), sr=sr, er=elbow, wr=(0, 0, 0),
          sl=sl, el=el, wl=(0, 0, 0))


def flight_legs(take, frame):
    """Legs together and long, toes pointed. While the body turns they lag it by about three
    frames: the lag shows up as a bend at the hip in the direction he came from."""
    lag = (pitch(frame - 3) - pitch(frame)) * (0.6 if frame < WINGS_IN else 0.3)
    hip = curve(LEG_TRAIL, frame) + lag
    knee = curve(KNEES, frame)
    bend = curve(EAGLE_BEND, frame)
    legs_fk(take, frame, (hip, 0, -2), knee, -45, (hip - 1 - 6 * bend, 0, 2), knee + 1 + 22 * bend, -45)


# ---- the performance ---------------------------------------------------------------------------
def body(take):
    global SLAM_SPOT
    R, L = (FOOT_X, 0, 0), (-FOOT_X, 0, 0)
    wide_r, wide_l = (0.90, 0, 0.08), (-0.90, 0, 0.04)       # the base the crouch loads on

    # ---- 0: the HUSS stance the game hands over ------------------------------------------------
    take.ik(0, "leg.R", 1)
    take.ik(0, "leg.L", 1)
    take.ik(0, "arm.R", 0)
    take.ik(0, "arm.L", 0)
    take.hips(0, 0, STANCE["hips_y"], 0)
    upper(take, 0, hips=(0, 0, 0), chest=STANCE["chest"], head=STANCE["head"], sr=STANCE["shoulder.R"], er=STANCE["elbow.R"],
          wr=(0, 0, 0), sl=STANCE["shoulder.L"], el=STANCE["elbow.L"], wl=(0, 0, 0))
    feet(take, 0, R, L)
    take.pole(0, "pole_knee.R", 1.1, 1.272, -3.0)              # knees track out over the toes in the crouch
    take.pole(0, "pole_knee.L", -1.1, 1.272, -3.0)

    # ---- MARK THE SKY: the left arm goes up at the sky, 20 degrees forward of vertical so the
    # head never hides it, and the eyes follow it. A fast start and a soft arrival with a small
    # overshoot, then a moving hold: it keeps stretching. The left foot steps out as the weight
    # goes onto the right leg: the base for the crouch.
    upper(take, MARK, chest=(-15, 0, 0), head=(14, 0, 0), sl=(44, 0, -9), el=86, sr=(18, 0, 8), er=44)
    take.hips(MARK, 0.02, -0.17, 0)
    feet(take, MARK, R, L)
    upper(take, 4, chest=(-6, 0, 0), head=(16, 0, 0), sl=(118, 0, -10), el=40, sr=(4, 0, 12), er=34)
    take.hips(4, 0.08, -0.12, 0.02)
    feet(take, 4, R, (-0.66, 0.22, 0.02), pl=-18)              # the left foot is off the floor
    upper(take, 6, chest=(2, 0, 0), head=(18, 0, 0), sl=(152, 0, -9), el=10, sr=(-18, 0, 15), er=16)
    take.hips(6, 0.12, -0.10, 0.03)
    feet(take, 6, R, wide_l)                                   # and down, wide
    upper(take, MARK_HOLD, chest=(5, 0, 0), head=(20, 0, 0), sl=(163, 0, -8), el=3, sr=(-24, 0, 16), er=10)
    take.hips(MARK_HOLD, 0.12, -0.10, 0.03)
    upper(take, 10, chest=(5, 0, 0), head=(19, 0, 0), sl=(159, 0, -8), el=4)
    upper(take, 15, chest=(6, 0, 0), head=(20, 0, 0), sl=(161.5, 0, -7), el=3, sr=(-25, 0, 17), er=9)
    take.hips(15, 0.13, -0.09, 0.03)
    feet(take, 15, R, wide_l)

    # ---- LOAD: the pointing arm sweeps down the front and back with the ball arm; the hips drop
    # back and down into a deep two-foot crouch, eyes up. The arms lead the hips by two frames.
    # The right foot steps out as the weight comes back across, so the crouch has a wide base.
    upper(take, 18, chest=(-4, 0, 0), head=(26, 0, 0), sl=(95, 0, -9), el=10, sr=(-30, 0, 16), er=20)
    take.hips(18, 0.06, -0.28, 0.08)
    feet(take, 18, (0.72, 0.20, 0.06), wide_l, pr=-15)
    upper(take, 21, chest=(-18, 0, 0), head=(44, 0, 0), sl=(18, 0, -11), el=8, sr=(-50, 0, 14), er=12)
    take.hips(21, 0.0, -0.62, 0.18)
    feet(take, 21, wide_r, wide_l)
    upper(take, 25, hips=(-4, 0, 0), chest=(-38, 0, 0), head=(56, 0, 0), sl=(-66, 0, -13), el=6, sr=(-66, 0, 13), er=6)
    take.hips(25, 0.0, -1.10, 0.31)
    upper(take, LOADED, hips=(-6, 0, 0), chest=(-42, 0, 0), head=(58, 0, 0), sl=(-71, 0, -13), el=5, sr=(-71, 0, 13), er=5)
    take.hips(LOADED, 0.0, -1.25, 0.35)
    feet(take, LOADED, wide_r, wide_l)
    # The last squeeze: a little deeper, the arms a little higher behind.
    upper(take, SQUEEZE, hips=(-7, 0, 0), chest=(-45, 0, 0), head=(60, 0, 0), sl=(-80, 0, -13), el=4, sr=(-80, 0, 13), er=4)
    take.hips(SQUEEZE, 0.0, -1.38, 0.37)
    feet(take, SQUEEZE, wide_r, wide_l)

    # ---- LAUNCH: three frames of accelerating push (0.15, 0.7, 1.0 studs); the arms swing
    # forward and up through it, and the feet turn in on the balls of the feet so that at toe-off
    # they are 1.0 apart and the body is one vertical line, on the toes.
    upper(take, 31, hips=(-6, 0, 0), chest=(-38, 0, 0), head=(52, 0, 0), sl=(-28, 0, -12), el=8, sr=(-28, 0, 12), er=8)
    take.hips(31, 0.0, -1.23, 0.33)
    feet(take, 31, wide_r, wide_l, pr=-8, pl=-8)
    upper(take, 32, hips=(-3, 0, 0), chest=(-18, 0, 0), head=(36, 0, 0), sl=(112, 0, -10), el=10, sr=(118, 0, 8), er=8)
    take.hips(32, 0.0, -0.53, 0.18)
    feet(take, 32, (0.70, 0.12, 0.0), (-0.70, 0.12, -0.02), pr=-34, pl=-34)
    upper(take, TOE_OFF, hips=(0, 0, 0), chest=(2, 0, 0), head=(25, 0, 0), sl=(160, 0, -8), el=6, sr=OVERHEAD_R, er=2, wr=(0, 0, 0))
    take.hips(TOE_OFF, 0.0, Y_TOE, 0.0)
    feet(take, TOE_OFF, tiptoe(0.50, -0.42, -62), tiptoe(-0.50, -0.44, -62), pr=-62, pl=-62)
    for limb in ("leg.R", "leg.L"):                            # legs go FK for the flight
        take.match_fk(TOE_OFF, limb)
        take.ik(TOE_OFF + 1, limb, 0)

    # ---- ROCKET, UNFOLD, HANG, DIVE, SPEAR: torso, arms and legs written on every frame ----------
    for frame in range(THRUST, FOLD + 1):
        flight_upper(take, frame)
        flight_legs(take, frame)

    # ---- IMPACT, "THE PIN": the landing pose first, because the fall is built backwards from it.
    # A clear three-point: LEFT foot flat and forward with its knee up on the far side from the
    # ball, RIGHT knee down behind on its toes, the right arm straight to the ball with air all round
    # it, back thigh, spine and head on one long diagonal, the left arm thrown back and up.
    take.hips(IMPACT, *PIN_PELVIS)
    upper(take, IMPACT, hips=(PIN_HIPS, 0, 0), chest=(PIN_CHEST, 0, 0), head=(-6, 0, 0), sl=(-48, 0, -60), el=8, wr=(0, 0, 0))
    take.pole(IMPACT - 1, "pole_knee.R", 1.1, 1.272, -3.0)
    take.pole(IMPACT, "pole_knee.R", 0.8, -2.0, -1.5)          # the back knee points at the floor
    take.pole(IMPACT - 1, "pole_knee.L", -1.1, 1.272, -3.0)
    take.pole(IMPACT, "pole_knee.L", -2.6, 3.0, -3.0)          # the front knee points forward, up and out
    for limb in ("leg.R", "leg.L"):
        take.ik(IMPACT, limb, 1)
    toe_z = _solve_back_knee(take)
    back_foot = tiptoe(PIN_TOE_X, toe_z, PIN_TOE_PITCH)
    # The ball arm's angle is solved so that a straight arm puts the ball on the floor from this
    # pelvis. Where that ball is IS the slam spot: the whole fall is hung from it.
    sr90 = _solve_pin_arm(take)
    take.set_frame(IMPACT)
    SLAM_SPOT = tuple(take.where("grip.R", IMPACT))
    # The legs' landing pose as FK, so the fold can swing them into it.
    pin_legs = {}
    for limb in ("leg.R", "leg.L"):
        take.match_fk(IMPACT, limb)
    take.set_frame(IMPACT)
    for bone in ("RightUpperLeg", "RightLowerLeg", "RightFoot", "LeftUpperLeg", "LeftLowerLeg", "LeftFoot"):
        pin_legs[bone] = take.pb[bone].rotation_quaternion.copy()

    # ---- FOLD (v4, DESIGN_V4 3a): he does not flip. The spear is held to 80; the hips pike (80-82,
    # knees straight, the legs start down on the side his chest faces); the knees fold in to the
    # chest (82-86, tightest on 86) while the torso turns through level on about 85; he opens out of
    # the tuck (86-88), the front (left) leg reaching for the floor, the back knee cocked; 89 is the
    # landing attitude, one frame of pure fall; 90 is contact. The ball arm stays locked straight on
    # the ball's line: its angle in the WORLD eases from the spear's to the landing's by 88, whatever
    # the torso does underneath it.
    world80 = pitch(FOLD) + curve(CHEST, FOLD) + OVERHEAD_R[0]
    world90 = PIN_HIPS + PIN_CHEST + sr90
    take.set_frame(FOLD)
    leg80 = {bone: take.pb[bone].rotation_quaternion.copy() for bone in pin_legs}
    fin = huss_anim.angles(*FIN_L).to_quaternion()
    out_side = (_rot("Z", -55) @ huss_anim.angles(*SIDE_L)).to_quaternion()
    for frame in range(FOLD + 1, IMPACT):
        p, c = pitch(frame), curve(CHEST, frame)
        u = _smooth(FOLD, 88, frame)
        arm_world = world80 + (world90 - world80) * u
        sr = huss_anim.angles(arm_world - p - c, 0, OVERHEAD_R[2] + (PIN_SR_Z - OVERHEAD_R[2]) * u)
        # The free arm goes out to the side for balance and stays out into the landing attitude.
        sl = fin.slerp(out_side, _smooth(FOLD, 85, frame))
        upper(take, frame, hips=(p, 0, 0), chest=(c, 0, 0), head=(curve(HEAD, frame), 0, 0), sr=sr, er=3, wr=(0, 0, 0),
              sl=sl.to_matrix(), el=4 + 6 * _smooth(FOLD, IMPACT, frame))
        if frame in TUCK:
            hl, kl, hr, kr, spread = TUCK[frame]
            legs_fk(take, frame, (hr, -3.8 * spread, -2 + 3.7 * spread), kr, -45 + 15 * spread,
                    (hl, 13.6 * spread, 2 - 31 * spread), kl, -45 + 35 * spread)
        else:                                                  # 89: the landing attitude
            take.set_frame(88)
            leg88 = {bone: take.pb[bone].rotation_quaternion.copy() for bone in pin_legs}
            for bone, q in leg88.items():
                _key_quat(take, frame, bone, q.slerp(pin_legs[bone], LAND_BLEND))

    # ---- the fall, hung from the ball: from BALL_LINE the BALL is on one vertical line, falling
    # with gravity to the slam spot, and the pelvis is wherever the body puts it behind the ball.
    # The line starts as the wings start to fold (66): the ball then falls from rest (at about 67.6)
    # with nothing but gravity, so it never slows down, and the body swings in behind it.
    reach = {}
    for frame in range(BALL_LINE, IMPACT + 1):
        take.set_frame(frame)
        reach[frame] = take.where("grip.R") - take.where("LowerTorso")
    line = Vector((SLAM_SPOT[0], 0, SLAM_SPOT[2]))
    # Before the line: the pelvis rises and hangs on its own formula, and drifts in x and z from
    # the mark to where it has to be on BALL_LINE for the ball to be on the line.
    at_line = line - Vector((reach[BALL_LINE].x, 0, reach[BALL_LINE].z))
    for frame in range(THRUST, BALL_LINE):
        if frame < DIVE:
            y = rise(frame)
        else:
            y = TOP - HANG_DRIFT - K * (frame - DIVE) ** 2
        drift = _smooth(ROCKET_END, BALL_LINE, frame)
        take.hips(frame, at_line.x * drift, y, at_line.z * drift)
    # The ball's own parabola, with Roblox's gravity, from where the body has it on BALL_LINE to
    # the floor on 90. Its rest point (t0) comes out of those two heights.
    p_line = rise(BALL_LINE) if BALL_LINE <= DIVE else TOP - HANG_DRIFT - K * (BALL_LINE - DIVE) ** 2
    ball_line = PELVIS_REST.y + p_line + reach[BALL_LINE].y
    drop = ball_line - SLAM_SPOT[1]
    t0 = (IMPACT + BALL_LINE) / 2 - drop / (2 * K * (IMPACT - BALL_LINE))
    FALL.update({"t0": t0, "ball_at_line": ball_line, "top": TOP, "hang_end": TOP - HANG_DRIFT})

    def ball_y(frame):
        return SLAM_SPOT[1] + K * ((IMPACT - t0) ** 2 - (frame - t0) ** 2)

    for frame in range(BALL_LINE, IMPACT):
        ball = Vector((line.x, ball_y(frame), line.z))
        pelvis = ball - reach[frame] - PELVIS_REST
        take.hips(frame, pelvis.x, pelvis.y, pelvis.z)

    # ---- the PIN holds: the ball hand goes to IK, pinned where FK put it -------------------------
    take.match_ik(IMPACT, "arm.R")
    take.ik(IMPACT, "arm.R", 1)
    take.pole(IMPACT, "pole_elbow.R", 3.4, 2.6, 1.6)           # the elbow points back and out
    for knee in ("knee.R", "knee.L"):                          # IK legs need their bend hint back
        take.fk(IMPACT, knee, -12)

    def pinned(frame):
        """Keys the ball hand's control where it is on the impact: the ball does not move."""
        take.set_frame(IMPACT)
        ctl = take.pb["ctl_hand.R"]
        take._key(ctl, "location", frame)
        take._key(ctl, "rotation_quaternion", frame)

    def crouch(frame, pelvis, hips, chest, head, sl, el):
        take.hips(frame, *pelvis)
        upper(take, frame, hips=(hips, 0, 0), chest=(chest, 0, 0), head=(head, 0, 0), sl=sl, el=el)
        feet(take, frame, back_foot, PIN_FOOT_L, pr=PIN_TOE_PITCH, yr=-6, yl=10)
        pinned(frame)

    # ---- THE HIT (v4, DESIGN_V4 3b, as the lead corrected it): 91 over-compresses in the hips and
    # the front knee (the pelvis about 0.33 lower, the chest dips to about 30 degrees above level, never
    # flatter, the head tucks), 92-93 frozen, 94-96 a rebound back UP to the contact attitude, held as
    # a moving three-point crouch, head down, until the head lifts on 100 (overshoot on 102). The free arm whips back to its peak on 92 and trails forward by 98; the head
    # stays down until THE LOOK on 100. Rows: frame, pelvis drop, pelvis z, hips, chest, head, free arm, its elbow.
    for frame, dy, dz, hips_x, chest_x, head_x, sl, el in (
            (91, -0.33, -0.16, PIN_HIPS - 7, PIN_CHEST - 13, -8, (-76, 0, -58), 10),
            (92, -0.33, -0.16, PIN_HIPS - 7, PIN_CHEST - 13, -8, (-98, 0, -50), 14),
            (93, -0.33, -0.16, PIN_HIPS - 7, PIN_CHEST - 13, -8, (-98, 0, -50), 14),
            (94, -0.20, -0.10, PIN_HIPS - 4, PIN_CHEST - 7, -14, (-86, 0, -47), 18),
            (95, 0.02, -0.04, PIN_HIPS, PIN_CHEST - 1, -12, (-58, 0, -42), 22),
            (96, -0.05, -0.05, PIN_HIPS - 1, PIN_CHEST - 2, -12, (-32, 0, -36), 26),
            (97, -0.07, -0.05, PIN_HIPS - 1, PIN_CHEST - 3, -12, (-15, 0, -31), 28),
            (98, -0.07, -0.05, PIN_HIPS - 1, PIN_CHEST - 3, -12, (-4, 0, -28), 30),
            (99, -0.06, -0.05, PIN_HIPS - 1, PIN_CHEST - 2, -12, (6, 0, -25), 30),
            (LOOK, -0.06, -0.05, PIN_HIPS - 1, PIN_CHEST - 2, 6, (14, 0, -22), 30)):
        crouch(frame, (PIN_PELVIS[0], PIN_PELVIS[1] + dy, PIN_PELVIS[2] + dz), hips_x, chest_x, head_x, sl, el)

    # ---- THE LOOK: only the head (and a little chest) snaps up to the crowd ----------------------
    crouch(101, (PIN_PELVIS[0], PIN_PELVIS[1] - 0.06, PIN_PELVIS[2] - 0.08), PIN_HIPS - 2, PIN_CHEST - 3, 26, (22, 0, -20), 30)

    # ---- RISE and HUSS 1, "THE POUND" (v4, DESIGN_V4 3c): the stand out of the crater IS the
    # wind-up. He drives up off the front (left) foot with the burning ball going up past his face to
    # straight overhead: tall on 105-106, one long vertical with the ball at the top (silhouette
    # one), the right foot coming through underneath. Then he slams it down at his right side
    # (106-109): the ball leaves the hand on 107 and is on the floor on 109 (the event), and he is
    # bent over the straight arm on 109-111 (silhouette two). Back in the hand on 112.
    def rise_keys(frame, pelvis, hips_x, chest_x, head_x, sl, el):
        take.hips(frame, *pelvis)
        upper(take, frame, hips=(hips_x, 0, 0), chest=(chest_x, 0, 0), head=(head_x, 0, 0), sl=sl, el=el)

    rise_keys(102, (0.05, -0.90, -0.30), -16, -10, 32, (26, 0, -22), 34)     # the look's overshoot
    feet(take, 102, back_foot, PIN_FOOT_L, pr=PIN_TOE_PITCH, yr=-6, yl=10)
    ball_hand(take, 102, (1.75, 1.75, -2.45), (0, -1, -0.3))
    rise_keys(103, (0.04, -0.58, -0.66), -6, -2, 22, (18, 0, -26), 40)
    feet(take, 103, (0.62, 0.30, back_foot[2] - 0.55), PIN_FOOT_L, pr=-50, yr=-6, yl=10)     # the back foot leaves the floor
    ball_hand(take, 103, (1.55, 3.55, -2.05), (0, 0.2, -1))
    rise_keys(RISE, (0.03, -0.26, -0.88), 0, 3, 18, (10, 0, -30), 44)
    feet(take, RISE, (0.70, 0.55, 0.55), PIN_FOOT_L, pr=-45, yr=-6, yl=10)
    take.pole(RISE, "pole_knee.R", 0.8, -2.0, -1.5)
    take.pole(RISE, "pole_knee.L", -2.6, 3.0, -3.0)
    ball_hand(take, RISE, (1.25, 5.65, -1.55), (0, 1, -0.2))
    rise_keys(105, (0.02, -0.03, -0.98), 3, 7, 14, (6, 0, -34), 40)
    feet(take, 105, (0.76, 0.48, -0.05), PIN_FOOT_L, pr=-30, yr=-6, yl=10)
    rise_keys(106, (0.02, 0.0, -1.00), 5, 10, 16, (4, 0, -36), 38)
    feet(take, 106, (0.85, 0.22, -0.45), PIN_FOOT_L, pr=-15, yr=-8, yl=10)
    take.pole(106, "pole_knee.R", 1.1, 1.272, -3.0)
    take.pole(106, "pole_knee.L", -1.1, 1.272, -3.0)
    for frame, lean in ((105, (-0.05, 1.0, -0.06)), (106, (0.0, 0.93, 0.36))):
        shoulder = take.where("RightUpperArm", frame)
        ball_hand(take, frame, tuple(shoulder + Vector(lean).normalized() * 2.55), lean)
    rise_keys(POUND_RELEASE, (0.02, -0.32, STAND_Z), -8, -12, 6, (10, 0, -32), 34)
    feet(take, POUND_RELEASE, STAND_R, STAND_L, yr=-8, yl=10)
    ball_hand(take, POUND_RELEASE, (1.78, 4.30, -2.25), (0.05, -0.3, -1))
    rise_keys(108, (0.02, -0.36, STAND_Z), -12, -18, 0, (14, 0, -34), 30)
    ball_hand(take, 108, (1.82, 2.55, -2.05), (0.05, -0.8, -0.6))      # the hand chases the ball down
    rise_keys(HUSS1, (0.02, -0.30, STAND_Z + 0.02), -18, -24, -4, (18, 0, -38), 26)
    feet(take, HUSS1, STAND_R, STAND_L, yr=-8, yl=10)
    ball_hand(take, HUSS1, (POUND_SPOT[0], POUND_SPOT[1] + 0.12, POUND_SPOT[2]), (0, -1, -0.1))     # the palm on the ball
    rise_keys(111, (0.02, -0.36, STAND_Z + 0.02), -19, -26, -2, (18, 0, -38), 24)     # overshoot
    ball_hand(take, 110, (1.81, 1.30, -1.97), (0, -1, -0.2))
    ball_hand(take, 111, (1.82, 1.85, -1.93), (0, -1, -0.3))
    ball_hand(take, POUND_CATCH, (1.82, 2.10, -1.88), (0, -1, -0.4))
    take.hips(114, 0.02, -0.45, STAND_Z)                       # recovered
    upper(take, 114, hips=(-3, 0, 0), chest=(-6, 0, 0), head=(8, 0, 0), sl=(14, 0, -30), el=36)
    feet(take, 114, STAND_R, STAND_L, yr=-8, yl=10)

    # ---- HUSS 2, "THE BLOW": upright, the ball held out in front of his chin and mouth on a
    # nearly straight arm that slopes a little DOWN from the shoulder, with the hand bent up under
    # the ball. On R15 the shoulder joint is a quarter of a stud below the chin and the arm is a
    # stud thick: an arm raised to level covers the jaw in profile, a straight arm 25 degrees below
    # level clears it. So this arm is FK, its angle held in the world whatever the chest does.
    # Breath in (taller, chest and head back), then out at the ball on 125: the head juts forward,
    # the arm straightens and the ball goes away from him. The fire goes out.
    def blow(frame, pelvis_y, chest, head, arm, elbow, wrist, hips=0):
        take.hips(frame, 0.0, pelvis_y, STAND_Z)
        upper(take, frame, hips=(hips, 0, 0), chest=(chest, 0, 0), head=(head, 0, 0), sl=(8, 0, -22), el=28,
              sr=(arm - hips - chest, 0, BLOW_ARM_IN), er=elbow, wr=(wrist, 0, 0))
        feet(take, frame, STAND_R, STAND_L, yr=-8, yl=10)

    take.pole(114, "pole_elbow.R", 3.4, 2.6, 1.6)
    take.match_fk(BLOW_FK, "arm.R")                            # from the catch's IK pose ...
    take.ik(BLOW_FK, "arm.R", 0)                               # ... the arm swings from the shoulder
    blow(117, -0.36, 0, 2, 58, 24, 62)
    blow(119, -0.34, 2, 4, 59, 24, 62)
    blow(122, -0.22, 8, 12, 60, 26, 62)                        # breath in: taller, chest and head back
    blow(HUSS2, -0.46, -10, -8, 66, 0, 40, hips=1)             # breath out: the head juts, the arm straightens
    blow(127, -0.49, -12, -9, 67, 0, 38, hips=1)               # overshoot
    blow(WINDUP, -0.40, -5, -4, 58, 20, 50)
    take.match_ik(131, "arm.R")                                # back to IK for the hip
    take.ik(131, "arm.R", 1)
    take.pole(131, "pole_elbow.R", 3.0, 2.0, 1.5)

    # ---- HUSS 3, "MARK THE SKY": the bookend, bigger. Wind-up: the ball tucks onto the right
    # hip, weight back, knees bend, the left arm drops low across the body. Then a step out to a
    # wide base and the left arm punches up at the sky again, straight, 25 degrees forward of
    # vertical, the chest proud, the head back along the arm; the ball held out on the right hip.
    take.hips(133, 0.0, -0.60, STAND_Z + 0.12)
    upper(take, 133, hips=(-4, 0, 0), chest=(-14, 0, 0), head=(4, 0, 0), sl=(30, 0, 18), el=50)
    ball_hand(take, 133, (1.85, 2.70, STAND_Z - 0.05), (0.2, -1, -0.2))
    take.hips(136, -0.05, -0.74, STAND_Z + 0.22)
    upper(take, 136, hips=(-6, 0, 0), chest=(-18, 0, 0), head=(6, 0, 0), sl=(34, 0, 34), el=56)
    ball_hand(take, 136, (1.95, 2.46, STAND_Z + 0.30), (0.3, -1, 0.2))
    feet(take, 136, STAND_R, STAND_L, yr=-8, yl=10)
    feet(take, STEP_OFF, STAND_R, STAND_L, yr=-8, yl=10)
    feet(take, 138, STAND_R, (-1.05, 0.34, -1.50), pl=-12, yr=-8, yl=14)
    take.hips(138, -0.10, -0.50, SKY_Z + 0.15)
    upper(take, 138, hips=(-2, 0, 0), chest=(2, 0, 0), head=(18, 0, 0), sl=(115, 0, -8), el=30)
    ball_hand(take, 138, (2.0, 2.56, SKY_Z + 0.25), (0.3, -1, 0.1))

    def sky(frame, pelvis_y, push, arm, ball_y=2.58):
        take.hips(frame, -0.15, pelvis_y, SKY_Z)
        upper(take, frame, hips=(push * 2, 0, 0), chest=(12 + push * 4, 0, 0), head=(28 + push * 4, 0, 0), sl=(arm, 0, -12), el=2)
        feet(take, frame, STAND_R, STEP_L, yr=-8, yl=16)
        ball_hand(take, frame, (2.05, ball_y, SKY_Z + 0.45), (0.35, -1, 0.3))      # out from the hip, a little behind

    sky(HUSS3, -0.52, 0.0, 152)                                # the step lands
    sky(142, -0.58, 0.5, 158)                                  # overshoot
    sky(145, -0.24, 1.0, 155, 2.66)                            # tall
    sky(POSE_END, -0.27, 1.2, 156.5, 2.66)                     # a moving hold

    # ---- FINISH: the arm comes down and a small hop puts him back on the mark, in the stance ------
    take.match_fk(POSE_END, "arm.R")
    take.ik(POSE_END + 1, "arm.R", 0)
    take.hips(152, -0.08, -0.42, SKY_Z + 0.2)
    upper(take, 152, hips=(0, 0, 0), chest=(-8, 0, 0), head=(14, 0, 0), sl=(96, 0, -12), el=40, sr=(6, 0, 16), er=60)
    feet(take, 152, STAND_R, STEP_L, yr=-8, yl=16)
    take.hips(153, -0.04, 0.02, -0.55)                         # off the floor
    feet(take, 153, (0.62, 0.30, -0.55), (-0.72, 0.30, -0.75), pr=-14, pl=-14, yr=-4, yl=6)
    for frame, sink in ((LAST - 1, -0.08), (LAST, 0.0)):
        take.hips(frame, 0, STANCE["hips_y"] + sink, 0)
        upper(take, frame, hips=(0, 0, 0), chest=STANCE["chest"], head=STANCE["head"], sr=STANCE["shoulder.R"], er=STANCE["elbow.R"],
              wr=(0, 0, 0), sl=STANCE["shoulder.L"], el=STANCE["elbow.L"], wl=(0, 0, 0))
        feet(take, frame, R, L)


def _solve_back_knee(take):
    """How far behind the back (right) foot's toe has to be for its knee to rest on the floor at
    the impact (bisection: the further back the foot, the straighter the leg, the higher the knee)."""
    lo, hi = 0.0, 3.0
    for _ in range(25):
        mid = (lo + hi) / 2
        feet(take, IMPACT, tiptoe(PIN_TOE_X, mid, PIN_TOE_PITCH), PIN_FOOT_L, pr=PIN_TOE_PITCH, yr=-6, yl=10)
        take.set_frame(IMPACT)
        if take.where("RightLowerLeg").y < PIN_KNEE_Y:
            lo = mid
        else:
            hi = mid
    feet(take, IMPACT, tiptoe(PIN_TOE_X, hi, PIN_TOE_PITCH), PIN_FOOT_L, pr=PIN_TOE_PITCH, yr=-6, yl=10)
    return hi


def _solve_pin_arm(take):
    """The ball arm's forward angle at the impact that puts the ball's centre exactly one radius
    above the floor with the pelvis at PIN_PELVIS (bisection on a straight arm). Returns it."""
    # The torso is pitched forward, so that angle is the arm hanging straight down (the lowest the
    # ball can go); from there, the further forward, the higher the ball.
    lo, hi = -(PIN_HIPS + PIN_CHEST), 175.0
    for _ in range(30):
        mid = (lo + hi) / 2
        upper(take, IMPACT, sr=(mid, 0, PIN_SR_Z), er=3)
        take.set_frame(IMPACT)
        if take.where("grip.R").y > huss_rig.BALL_RADIUS:
            hi = mid
        else:
            lo = mid
    upper(take, IMPACT, sr=(hi, 0, PIN_SR_Z), er=3)
    return hi


def ball_path(take):
    # In the right hand until the pound, through the whole flight.
    take.ball_hold(0, "R", 1)
    hand = take.where("grip.R", POUND_RELEASE)
    take.style("LINEAR")
    take.ball_at(POUND_RELEASE, hand.x, hand.y, hand.z)
    take.ball_hold(POUND_RELEASE, "R", 0)
    take.ball_at(HUSS1, *POUND_SPOT)                           # two frames down: hard
    catch = take.where("grip.R", POUND_CATCH)
    floor = Vector(POUND_SPOT)
    for frame in (110, 111):                                   # up off the floor, slowing into the hand
        u = (frame - HUSS1) / (POUND_CATCH - HUSS1)
        s = 1 - (1 - u) ** 2
        take.ball_at(frame, *(floor + (catch - floor) * s))
    take.ball_at(POUND_CATCH, catch.x, catch.y, catch.z)
    take.ball_hold(POUND_CATCH, "R", 1)
    take.style("BEZIER")
    take.ball_spin(0, 0, 0, 0)
    take.ball_spin(TOE_OFF, 0, 0, 0)
    take.ball_spin(IMPACT, -540, 0, 0)                         # a slow turn through the flight
    take.ball_spin(LAST, -540, 0, 0)


def _along(keys, frame):
    """A value on a path given as {frame: (x, y, z)} or {frame: number}, eased between its keys."""
    frames = sorted(keys)
    if frame <= frames[0]:
        return keys[frames[0]]
    if frame >= frames[-1]:
        return keys[frames[-1]]
    for a, b in zip(frames, frames[1:]):
        if a <= frame <= b:
            t = (frame - a) / (b - a)
            t = t * t * (3 - 2 * t)
            va, vb = keys[a], keys[b]
            if isinstance(va, (int, float)):
                return va + (vb - va) * t
            return tuple(x + (y - x) * t for x, y in zip(va, vb))


# ---- the cameras (v4, DESIGN_V4 section 2): two shots, one cut, a camera that flies with him ------
# Positions are root space: x = the performer's right, y = up from the stage, z = behind him. For
# every frame a segment gives the eye, the aim and a TARGET SIZE: his body's height (head top to the
# lowest foot, no arms, no ball) as a fraction of the frame's height. The lens (vertical field of
# view) is SOLVED from the real projected height of the body on that frame, limited to LENS and
# smoothed over 3 frames inside a shot; accents (the kick on 77, the punch on 90) are added on top.
# The rotation is keyed, not a Track-To: the frame's top follows a parallel-transported up that is
# turned toward a wanted up at a limited rate, so it never flips looking straight up (A5, A6).
SHOTS = {"A": 0, "B": 66}
CUT = SHOTS["B"]
# The moon, as a direction in root space at each venue (from the sky's setup and the venue's frame).
MOON = {"party": (-0.104, 0.991, 0.078), "overtime": (0.078, 0.991, 0.104)}
LENS = (28.0, 68.0)
# Where the eye rides beside him in the chase and the dive, (x, z). Party: behind his right, so the
# gate is behind the lens. OVERTIME: on his right inside the opening's footprint; nearer than the
# design's (12.5, 3) so that at reach 1.4 (eye x 1.4) it is still inside the opening (DESIGN_V4 V8).
CHASE = {"party": (1.0, 7.0), "overtime": (9.5, -1.0)}
# The chase line's top (both venues: the game does not scale the flight's height with the avatar, so the
# eye at 41 stays under OVERTIME's limit at every reach).
CHASE_TOP = {"party": 41.0, "overtime": 38.0}
B1_TOP = {"party": 41.0, "overtime": 31.0}       # OVERTIME B1: low and far out (B1_SIDE), so his sight line passes near the opening's edge and the ring frames him
B1_SIDE = {"overtime": (19.0, -1.0)}
# A4: from frame 41 (when the gate is far below the frame even at reach 1.4) the chase line drifts round
# toward his front, so the swoop of A5 has less far to go round him to reach the hero point.
CHASE_TURN = {"party": 44, "overtime": 41}      # the drift waits at the party until the eye is above the gate at reach 1.66
CHASE_END = {"party": (9.5, 3.0), "overtime": (6.5, -1.5)}
CHASE_BELOW = 7.5                      # A4: the eye's height is his pelvis minus this, up to CHASE_TOP
# A5/A6: the eye under him on the moon's line, so the moon is behind his head and LEFT wing and the
# ball at his right wingtip is against dark sky: the moon sits behind this point (pelvis-relative,
# root space) at THE EAGLE.
MOON_ON = {"party": (-1.0, 0.0, -1.4), "overtime": (-1.2, 0.0, 0.8)}
# OVERTIME: the moon sits behind his middle and left wing instead of his head, and the eye is nearer:
# its cross truss (y 38.7, z -7.7) is under his head, and at reach 1.5 to 1.66 a line from an eye on the
# head's side to his head passes through it (sight.py, the dump).
HEROES = {"party": (20.0, 18.0), "overtime": (20.0, 18.0)}    # party 20 (design 24): at reach 1.66 a 24-stud eye sat among the string lights
RISE_SIDE = (2.5, 7.5)                 # party A4': the eye's line, just right of straight behind him: the gate stays behind the lens to reach 1.66
RISE_OUT = (7.0, 7.0)                  # party: where it is when he passes it (48); the gate is far below by then
RISE_STOP = 48.0                       # party: where the rising eye stops, above the ring's plane; he passes it on 47-49
ABOVE = (8.0, 7.0, 9.0)                # party B1': the eye's offset from his pelvis, above and behind his right
HERO = (24.0, 21.0)                    # A6: the eye's distance along the moon line, pushing in
# B2: during the pike and tuck (82-86) the eye is out on his right, so his legs swing across the
# picture instead of at the lens (from straight behind them they filled the frame).
FOLD_SIDE = {"party": (9.5, 4.0), "overtime": (9.5, 0.5)}
DIVE_SIDE = {"party": (6.5, 7.5), "overtime": (7.0, 6.5)}   # B2/B3: where the falling eye closes to, (x, z)
FALL_OFFSET = {78: -6.5, 80: -4.0, 82: -1.5, 84: 1.0, 86: 3.5, 88: 5.0, 90: 6.0}   # B2: eye height minus his pelvis
# B4 arrives on 102 at LOOK_EYE; B5 is there on 113 and 127. At the party a camera in front of him
# looks back at the gate, whose pillars may only be seen in the call (V4): there the eye is a long
# lens out on his right and a little behind him (a three-quarter back view for THE LOOK and the pound,
# 15 degrees behind the profile for THE BLOW), so the pillars stay out at 21:9 and at reach 1.4. OVERTIME keeps the design's low front-right eyes.
LOOK_EYE = {"party": (10.5, 2.4, 7.5), "overtime": (8.0, 2.2, -4.5)}
BLOW_EYE = {"party": ((10.8, 3.5, 5.3), (10.1, 3.5, 4.9)), "overtime": ((8.5, 3.6, -3.4), (8.0, 3.5, -3.3))}
A1_EYES = ((2.5, 13.5, -3.0), (2.8, 13.2, -3.0))     # z > -5.4: at reach 1.66 still behind the string lights (z -9)   # lead 2026-11-30: HIGH in front, looking down on him: the gate is above the frame
# A2 ends and A3 rides low and BEHIND him at the party (design: behind his right, (8.5, 1.1, 7.0) and
# (9.5, 1.2, 8.0)): from there the sign's two ends are far outside the frame however steeply the eye
# looks up, and at reach 1.66 the eye is inside the aisle between the velvet ropes, clear of them.
A2_EYE = {"party": (2.0, 8.0, 7.0), "overtime": (8.0, 1.6, 7.0)}   # party: high, flowing into the climb of A3'
A3_EYE = {"party": (1.5, 1.6, 7.0), "overtime": (9.5, 1.6, 8.0)}     # A3 on 33 (design (9.5, 1.2, 8.0)); at the party nearer the chase line, away from the gate's end   # the call's drift: further out than the design's (3.0, 1.8, -7.2), see NOTES_v4
TABLEAU_SWING = (9.0, 2.6, 4.2)        # B6: on the way round behind his right shoulder (design (9.6, 2.6, 2.6)) ...
TABLEAU_BACK = (7.5, 1.6, 7.5)         # ... to a low three-quarter back view
CORE = ("Head", "UpperTorso", "LowerTorso", "RightUpperLeg", "RightLowerLeg", "RightFoot", "LeftUpperLeg", "LeftLowerLeg", "LeftFoot")
ARMS = ("RightUpperArm", "RightLowerArm", "RightHand", "LeftUpperArm", "LeftLowerArm", "LeftHand")
ASPECTS = {"4:3": 4 / 3, "16:10": 1.6, "16:9": 16 / 9, "19.5:9": 19.5 / 9, "21:9": 21 / 9}
BAND = 0.78                            # the letterbox leaves the middle 0.78 of the height
HAIR = 1.7                             # allowance above the head when the head is the highest thing
PLAN = {}                              # filled by camera_plan(): {venue: {frame: record}}
_POINTS = {}                           # body sample points per frame, filled by body_points()


def _box_points(centre, size):
    c, h = Vector(centre), Vector(size) / 2
    pts = [c]
    for sx in (-1, 1):
        for sy in (-1, 1):
            for sz in (-1, 1):
                pts.append(c + Vector((sx * h.x, sy * h.y, sz * h.z)))
    for axis in range(3):
        for s in (-1, 1):
            d = Vector((0, 0, 0))
            d[axis] = s * h[axis]
            pts.append(c + d)
    return pts


def body_points(take, frame):
    """{part: [root-space points]} for every R15 part (box corners, face centres and centre, as
    huss_rig.build_body makes them) and "Ball" (centre and six surface points), on a frame."""
    if frame in _POINTS:
        return _POINTS[frame]
    if "_rest" not in _POINTS:
        import os
        spec = huss_rig.load_spec(os.path.join(huss_rig.REPO, "assets", "blender", "rigs", "r15_default.json"))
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
    r = huss_rig.BALL_RADIUS
    out["Ball"] = [ball] + [ball + Vector(d) * r for d in ((1, 0, 0), (-1, 0, 0), (0, 1, 0), (0, -1, 0), (0, 0, 1), (0, 0, -1))]
    _POINTS[frame] = out
    return out


def _core(points):
    return [p for part in CORE for p in points[part]]


def _centre(pts):
    lo = Vector((min(p.x for p in pts), min(p.y for p in pts), min(p.z for p in pts)))
    hi = Vector((max(p.x for p in pts), max(p.y for p in pts), max(p.z for p in pts)))
    return (lo + hi) / 2


def span(eye, basis, pts):
    """The points' vertical extent through a camera, in tan units (divide by 2 tan(fov/2) for a
    fraction of the frame), and the lowest and highest of them."""
    forward, _right, top = basis
    ys = []
    for p in pts:
        d = p - Vector(eye)
        depth = d.dot(forward)
        ys.append(d.dot(top) / max(depth, 1e-3))
    return max(ys) - min(ys), min(ys), max(ys)


# The game's limits on a show-off camera (the Roblox side, as the lead gave them on 2026-11-30): at
# OVERTIME the room (y at most 42.7 ...); at the party a keep-out round the gate, x -17.5 to 17.5,
# y 0 to 29, z 14 to 22 in root space, an eye inside it is pushed to z = 14. A moved eye is re-aimed
# at the aim point and its lens tightened by designed distance / actual distance (floor 20 degrees).
KEEP_OUT = {"party": ((-17.5, 0.0, 14.0), (17.5, 29.0, 22.0))}
REACHES = (0.8, 1.0, 1.5, 1.66)        # avatar reach (HipHeight / the clip's): a fresh avatar to the scale cap


def clamp_eye(eye, venue):
    import huss_venue
    out = Vector(eye)
    out.y = max(out.y, 0.8)                                     # never under 0.8 above the stage
    limits = huss_venue.CAMERA_LIMITS.get(venue)
    if limits is not None:
        lo, hi = limits
        out = Vector([min(max(v, a), b) for v, a, b in zip(out, lo, hi)])
    box = KEEP_OUT.get(venue)
    if box is not None and all(box[0][i] < out[i] < box[1][i] for i in range(3)):
        out.z = box[0][2]
    return out, (out - Vector(eye)).length > 1e-6


def _ease(keys, frame, shape="smooth"):
    """keys {frame: value or tuple}: eased between neighbouring keys (shape as curve())."""
    frames = sorted(keys)
    if frame <= frames[0]:
        return keys[frames[0]]
    if frame >= frames[-1]:
        return keys[frames[-1]]
    for a, b in zip(frames, frames[1:]):
        if a <= frame <= b:
            t = _shape((frame - a) / (b - a), shape)
            va, vb = keys[a], keys[b]
            if isinstance(va, (int, float)):
                return va + (vb - va) * t
            return tuple(x + (y - x) * t for x, y in zip(va, vb))


def _softmin(a, b, k):
    """min(a, b) with the corner rounded over about k."""
    h = max(k - abs(a - b), 0.0) / k
    return min(a, b) - h * h * k * 0.25


def _orbit(a, b, t, centre=(0.0, 0.0)):
    """A point on an arc round a vertical axis through `centre` (x, z), from a to b; t 0..1."""
    ax, az, bx, bz = a[0] - centre[0], a[2] - centre[1], b[0] - centre[0], b[2] - centre[1]
    r0, r1 = math.hypot(ax, az), math.hypot(bx, bz)
    t0, t1 = math.atan2(az, ax), math.atan2(bz, bx)
    if t1 - t0 > math.pi:
        t1 -= 2 * math.pi
    elif t0 - t1 > math.pi:
        t1 += 2 * math.pi
    r, th = r0 + (r1 - r0) * t, t0 + (t1 - t0) * t
    return Vector((centre[0] + r * math.cos(th), a[1] + (b[1] - a[1]) * t, centre[1] + r * math.sin(th)))


def _facts(take):
    """Per frame: pelvis, core centre, core+ball centre, body axis (pelvis to neck)."""
    out = {}
    for f in range(0, LAST + 1):
        pts = body_points(take, f)
        core = _core(pts)
        pelvis, neck = take.where("LowerTorso", f), take.where("Head", f)
        rest = huss_rig.to_rbx(take.rig.data.bones["LowerTorso"].head_local).y
        out[f] = {"pelvis": pelvis, "core": _centre(core), "all": _centre(core + pts["Ball"]),
                  "lift": max(0.0, PELVIS_REST.y + pelvis.y - rest - H0),
                  "axis": (neck - pelvis).normalized()}
    return out


def design(facts, venue, f):
    """The camera's design for one frame: eye, aim, target size, the wanted up, roll, an added lens,
    a fixed lens (or None), the segment's name. DESIGN_V4 section 2; departures are commented."""
    F = facts[f]
    P, C, B = F["pelvis"], F["core"], F["all"]
    cx, cz = CHASE[venue]
    up, roll, add, fixed = Vector((0, 1, 0)), 0.0, 0.0, None
    frame_y, frame_x, centre, blend, min_lens = 0.0, 0.0, 1.0, None, LENS[0]                                  # where he sits (half-heights above the middle); how much he is centred across
    a1_0, a1_15 = A1_EYES
    a2_30, a3_33 = A2_EYE[venue], A3_EYE[venue]
    moon = Vector(MOON[venue]).normalized()

    def hero(frame, distance):
        return facts[frame]["pelvis"] + Vector(MOON_ON[venue]) - moon * distance

    if f < 15:                                                  # A1 CALL: the drift
        seg, eye, aim, size = "A1", Vector(_ease({0: a1_0, 15: a1_15}, f)), C + Vector((0, 0.25, 0)), 0.62
    elif f < 30:                                                # A2 LOAD: round his right, low, to behind his right
        t = (f - 15) / 15
        eye = _orbit(a1_15, a2_30, _shape(t ** 0.75, "smooth"))
        # it goes round above the height of the velvet ropes behind the stage (posts at x +-6, z 10,
        # 2.8 high: at reach 1.66 the orbit crosses them) and only comes down once behind him
        eye.y = _ease({15: a1_15[1], 20: 16.0, 24: 16.0, 30: a2_30[1]}, f) if venue == "party" else _ease({15: a1_15[1], 22: 7.0, 27: 3.6, 30: a2_30[1]}, f)
        seg, aim, size = "A2", C + Vector((0, 0.25 * (1 - t), 0)), _ease({15: 0.62, 27: 0.45}, f)
        blend = 0.0                                             # the top exactly straight up (no lag into A3)
        frame_x = _ease({16: 0.0, 19: 0.3, 21: 0.3, 24: -0.3, 27: -0.3, 30: 0.0}, f)   # he sits left of centre: the gate's end stays out at his right
    elif venue == "party" and 30 <= f < 48:                    # A3', A4' at the party: the eye ABOVE him (lead, 2026-11-30)
        # The eye starts to climb before he leaves the floor and leads him up, behind his right, looking
        # down on him with the party under him; he catches it up and passes it at the ring's height,
        # where it stops (about 47.5, above the ring's plane, inside its radius).
        if f < 36:
            y = _ease({30: 8.0, 31: 8.5, 32: 9.5, 33: 11.0, 34: 13.0, 35: 16.0}, f, "lin")
            xz = _ease({30: (2.0, 7.0), 35: (2.5, 7.5)}, f)
            seg, size = "A3", _ease({30: 0.45, 33: 0.40, 35: 0.42}, f)
        else:
            y = min(RISE_STOP, P.y + _ease({36: 6.0, 46: 3.5}, f))
            xz = _ease({35: (2.5, 7.5), 40: RISE_SIDE, 45: RISE_SIDE, 48: RISE_OUT}, f)     # out to his right as he passes it
            seg, size = "A4", _ease({36: 0.45, 40: 0.52}, f)
            frame_y = 0.05                                      # he rides a little high: the party is under him
        eye, aim, blend = Vector((xz[0], y, xz[1])), B, 0.0
    elif f < 36:                                                # A3 BLAST: the lens opens, then the eye lifts
        y = _ease({30: 1.6, 33: 1.6, 34: 2.0, 35: 3.4, 36: 6.0}, f, "lin") if f >= 33 else 1.6
        xz = _ease({30: (a2_30[0], a2_30[2]), 33: (a3_33[0], a3_33[2]), 37: (a3_33[0], a3_33[2]), 40: (cx, cz)}, f)
        seg, eye, aim, size = "A3", Vector((xz[0], y, xz[1])), B, _ease({30: 0.45, 33: 0.34, 34: 0.40, 35: 0.43, 37: 0.40}, f)
    elif f < 48:                                                # A4 CHASE: a vertical line beside and below him
        xz = _ease({33: (a3_33[0], a3_33[2]), 37: (a3_33[0], a3_33[2]), 40: (cx, cz), CHASE_TURN[venue]: (cx, cz), 48: CHASE_END[venue]}, f)
        eye = Vector((xz[0], min(CHASE_TOP[venue], P.y - CHASE_BELOW), xz[1]))
        seg, aim, size = "A4", P + Vector((0, _ease({36: 1.5, 43: 1.5, 46: -1.5}, f), 0)), 0.37
        frame_y = 0.14 * _smooth(43, 47, f)   # he rides high: the ring under his feet on 48
        blend = 0.0                                             # the top is straight up, exactly (no lag into A5)
    elif f < 58:                                                # A5 SWOOP UNDER to the hero point
        # v4: the eye swings round his right and comes in under him from his HEAD's side, so the
        # frame's top is toward his head without any roll (a straight slide from behind him turns
        # the picture over: its natural top is the side the eye came from).
        t = _smooth(48, 58, f) if venue != "party" else _shape((f - 48) / 10, "late")   # party: it lingers on the party a moment longer
        axis = facts[58]["pelvis"]
        start = Vector((CHASE_END[venue][0], CHASE_TOP[venue], CHASE_END[venue][1]))
        if venue == "party":
            start = Vector((RISE_OUT[0], RISE_STOP, RISE_OUT[1]))
            eye = _orbit(start, hero(58, HEROES[venue][0]), t, (axis.x, axis.z))
        else:                                                   # OVERTIME: straight in under him, clear of the cross truss
            eye = start.lerp(hero(58, HEROES[venue][0]), t)
        aim = (facts[48]["pelvis"] + Vector((0, -1.5, 0))).lerp(C, _smooth(48, 56, f))
        seg, size = "A5", 0.37 + 0.05 * t
        up, blend = F["axis"], _smooth(48, 60, f)              # the top turns from straight up to his head
        frame_y = (0.12 if venue == "party" else 0.14) * (1 - _smooth(48, 53, f))
    elif f < CUT:                                               # A6 HERO: under him, pushing in, a slow roll
        t = _smooth(58, CUT - 1, f)
        seg, eye, aim, size = "A6", hero(f, HEROES[venue][0] + (HEROES[venue][1] - HEROES[venue][0]) * t), C, 0.42 + 0.06 * t
        roll = 3.0 * t
        up, blend = F["axis"], _smooth(48, 60, f)
    elif venue == "party" and CUT <= f < IMPACT:               # B1', B2' at the party: above and behind his right, all the way down
        # He is level, then tips and dives through the ring; the eye rides above him, looking down at
        # about 30 degrees: under him the ring of fire and, far under that, the stage and the party. It
        # falls with him and closes to the landing position (B3's eye on 90).
        landing = Vector((DIVE_SIDE[venue][0], facts[IMPACT]["pelvis"].y + FALL_OFFSET[IMPACT], DIVE_SIDE[venue][1])) - facts[IMPACT]["pelvis"]
        offset = Vector(_ease({CUT: ABOVE, 77: ABOVE, IMPACT: tuple(landing)}, f))
        eye, aim = P + offset, B
        if f < 78:
            seg, size, min_lens = "B1", _ease({66: 0.45, 75: 0.45, 77: 0.50}, f), 30.0
            add = {77: 5.0}.get(f, 0.0)
        else:
            seg, size, min_lens = "B2", 0.45, (30.0 if f < 82 else 45.0)
            add = {78: 3.0, 79: 1.0}.get(f, 0.0)
    elif f < 78:                                                # B1 SNAP and SPEAR: back on the chase line at its top
        seg, eye, aim, size, min_lens = "B1", Vector((B1_SIDE[venue][0], B1_TOP[venue], B1_SIDE[venue][1])), B, _ease({66: 0.38, 75: 0.38, 77: 0.45}, f), 28.0
        if venue == "overtime":                                 # steeply below him: the frame's top is toward his FEET, so he
            frame_y = 0.33                                      # he rides high: the opening's edge and the ring come in under him
            up, blend = -F["axis"], 1.0                         # dives head-first down the frame, and it becomes straight up as he does
        add = {77: 5.0}.get(f, 0.0)
    elif f < IMPACT:                                            # B2 FALL WITH HIM
        xz = _ease({78: B1_SIDE[venue], 82: FOLD_SIDE[venue], 86: FOLD_SIDE[venue], 89: DIVE_SIDE[venue]}, f)
        eye = Vector((xz[0], _softmin(B1_TOP[venue], P.y + _ease(FALL_OFFSET, f, "lin"), 3.0), xz[1]))
        seg, aim, size, min_lens = "B2", B, 0.45, (28.0 if f < 82 else 45.0)
        add = {78: 3.0, 79: 1.0}.get(f, 0.0)
    elif f < 95:                                                # B3 IMPACT: the eye stops hard; punch and knock
        y = _ease({IMPACT: facts[IMPACT]["pelvis"].y + FALL_OFFSET[IMPACT], 92: 5.5}, f, "out")
        knock = {90: 0.5, 91: -0.2}.get(f, 0.0)
        seg, eye, aim, size, min_lens = "B3", Vector((DIVE_SIDE[venue][0] + knock, y, DIVE_SIDE[venue][1])), C, 0.68, 45.0
    elif f < 104:                                               # B4 ORBIT round his right to low in front of his right
        start = Vector((DIVE_SIDE[venue][0], 5.5, DIVE_SIDE[venue][1]))
        eye = _orbit(start, LOOK_EYE[venue], _smooth(95, 102, f), (0.05, -0.3))
        seg, aim, size, min_lens = "B4", C.lerp(B, _smooth(100, 104, f)), _ease({95: 0.54, 98: 0.56}, f), 45.0
    elif f < 130:                                               # B5 BLOW: drift to the profile, a slow push
        e = _ease({104: LOOK_EYE[venue], 113: BLOW_EYE[venue][0], 127: BLOW_EYE[venue][1]}, f)
        seg, eye, aim, size = "B5", Vector(e), B + Vector((0, 0.3, 0)), _ease({104: 0.56, 113: 0.58, 127: 0.60}, f)
        min_lens = 45.0 if f <= 112 else 28.0
    else:                                                       # B6 POINT: round behind his right shoulder
        e = _ease({130: BLOW_EYE[venue][1], 134: TABLEAU_SWING, 141: TABLEAU_BACK, LAST: (TABLEAU_BACK[0] - 0.2, TABLEAU_BACK[1], TABLEAU_BACK[2] + 0.4)}, f)
        a = _ease({130: tuple(facts[130]["all"] + Vector((0, 0.3, 0))), 134: (-0.3, 4.0, -4.5), 141: (-0.6, 4.6, -8.0)}, f)
        seg, eye, aim, size = "B6", Vector(e), Vector(a), _ease({130: 0.58, 136: 0.46}, f)
        centre = 0.6
    if seg == "B3" or (seg == "B4" and f < 99):                 # the punch: +9 on 90-91, back over 8 frames
        add += 9.0 if f <= 91 else 9.0 * (1 - _smooth(91, 99, f))
    return {"seg": seg, "eye": Vector(eye), "aim": Vector(aim), "size": size, "up": Vector(up), "roll": roll, "add": add, "fixed": fixed,
            "frame_y": frame_y, "frame_x": frame_x, "centre": centre, "blend": blend, "min_lens": min_lens}


UP_RATE = math.radians(6.0)            # the most the frame's top may turn about the line of sight per frame


def _transport(prev_top, forward, want):
    """The frame's top: last frame's carried onto this frame's view, then turned toward `want` by
    at most UP_RATE. Returns (top, how far it turned in degrees)."""
    if prev_top is None:
        top = want - forward * want.dot(forward)
        return (top.normalized() if top.length > 1e-6 else Vector((0, 0, -1))), 0.0
    top = prev_top - forward * prev_top.dot(forward)
    top = top.normalized() if top.length > 1e-6 else prev_top
    goal = want - forward * want.dot(forward)
    if goal.length < 0.15:                                      # the wanted up is along the view: keep it
        return top, 0.0
    goal.normalize()
    angle = top.angle(goal)
    if angle <= UP_RATE:
        return goal, math.degrees(angle)
    axis = top.cross(goal).normalized()
    return (Matrix.Rotation(UP_RATE, 3, axis) @ top).normalized(), math.degrees(UP_RATE)


H0 = PELVIS_REST.y + Y_TOE             # the pelvis height at toe-off: the flight's height gain is measured from here


def view(record, venue, scale=1.0):
    """The camera of a planned frame for an avatar of reach `scale`, as the game plays this clip
    (lead, 2026-11-30): eye, aim and body scale by reach about the root, EXCEPT the height gained in
    flight: D = max(0, h - H0) x (reach - 1) is taken off the height of all of them alike (h = the
    clip's pelvis height on the frame), so his altitude is the clip's at every size. Where a limit
    moves the eye (OVERTIME's room, the party's gate keep-out, 0.8 above the floor) the game re-aims
    at the aim and tightens the lens by designed / actual distance (floor 20).
    Returns (eye, basis, fov, clamped)."""
    drop = Vector((0, record.get("lift", 0.0) * (scale - 1), 0))
    eye = record["eye"] * scale - drop
    aim = record["aim"] * scale - drop
    moved, clamped = clamp_eye(eye, venue)
    if not clamped:
        return eye, record["basis"], record["fov"], False
    basis = huss_anim.look_basis(moved, aim, record["top"], 0.0)
    ratio = (aim - eye).length / max((aim - moved).length, 1e-3)
    fov = max(20.0, math.degrees(2 * math.atan(math.tan(math.radians(record["fov"]) / 2) * ratio)))
    return moved, basis, fov, True


def scaled_points(take, record, frame, scale):
    """His sample points at reach `scale`, the same way as view()."""
    drop = Vector((0, record.get("lift", 0.0) * (scale - 1), 0))
    return {k: [p * scale - drop for p in v] for k, v in body_points(take, frame).items()}


FIT = 0.72                             # head (with hair), torsos and ball are fitted inside this share of the height
CLAMP_FLOOR = 0.33                     # the least size a clamped camera (reach 1.4 at OVERTIME) may leave him


def _union(take, f):
    """What must be in the band (V1): head (with HAIR above it when it is the highest thing), the
    torsos, the ball; and the rest of the body, so he is centred whole."""
    pts = body_points(take, f)
    core, arms = _core(pts), [p for part in ARMS for p in pts[part]]
    head_top = max(pts["Head"], key=lambda p: p.y)
    extra = [head_top + Vector((0, HAIR, 0))] if head_top.y >= max(p.y for p in core + arms) - 1e-3 else []
    return core + pts["Ball"] + extra


def _bounds(eye, basis, pts):
    forward, right, top = basis
    xs, ys = [], []
    for p in pts:
        d = p - Vector(eye)
        depth = max(d.dot(forward), 1e-3)
        xs.append(d.dot(right) / depth)
        ys.append(d.dot(top) / depth)
    return min(xs), max(xs), min(ys), max(ys)


def camera_plan(take, venue="party"):
    """Every frame's camera for a venue, without keying anything: {frame: record}. The lens is
    solved from the target size and widened if the head (with hair), torsos and ball would not fit
    FIT of the height; the view is turned so they are centred (or placed per the design's frame_y);
    at a venue with camera limits the target is raised where a clamped camera for a tall avatar
    (reach 1.4) would otherwise see him under CLAMP_FLOOR of the frame."""
    facts = _facts(take)
    plan, top = {}, None
    for f in range(0, LAST + 1):
        d = design(facts, venue, f)
        if f in SHOTS.values():
            top = None
        eye = d["eye"]
        reach = (d["aim"] - eye).length
        forward = (d["aim"] - eye).normalized()
        trial, _turned = _transport(top, forward, d["up"])
        basis = huss_anim.look_basis(eye, d["aim"], trial, d["roll"])
        union = _union(take, f)
        core = _core(body_points(take, f))
        for _ in range(2):                                      # centre him (twice: the turn moves the projection)
            x0, x1, y0, y1 = _bounds(eye, basis, union)
            s, _lo, _hi = span(eye, basis, core)
            half = s / (2 * d["size"])                          # tan of half the lens the size asks for
            shift_y = (y0 + y1) / 2 - d["frame_y"] * max(half, (y1 - y0) / (2 * FIT))
            shift_x = ((x0 + x1) / 2) * d["centre"] - d["frame_x"] * max(half, (y1 - y0) / (2 * FIT))
            forward = (basis[0] + basis[1] * shift_x + basis[2] * shift_y).normalized()
            aim = eye + forward * reach
            trial, _turned = _transport(top, forward, d["up"])
            basis = huss_anim.look_basis(eye, aim, trial, d["roll"])
        top, turned = _transport(top, forward, d["up"])
        if d["blend"] is not None:                              # A5/A6: the top is a blend, not a chase
            carried = top
            sky = Vector((0, 1, 0)) - forward * forward.y
            head = (d["up"] - forward * d["up"].dot(forward)).normalized()
            # turn from the sky's top to the head's by the blend, about the line of sight (an angle,
            # so the turn is even); looking straight up the sky's top is undefined: take the carried one
            start = sky.normalized() if sky.length > 0.2 else carried
            angle = math.atan2(start.cross(head).dot(forward), start.dot(head))
            top = (Matrix.Rotation(angle * d["blend"], 3, forward) @ start).normalized()
            turned = math.degrees(carried.angle(top))
        basis = huss_anim.look_basis(eye, aim, top, d["roll"])
        s, _lo, _hi = span(eye, basis, core)
        x0, x1, y0, y1 = _bounds(eye, basis, union)
        target, ratio = d["size"], 1.0
        raw = math.degrees(2 * math.atan(s / (2 * target)))
        if raw < d["min_lens"]:                                 # bigger by coming closer, not by a longer lens (lead)
            k = math.tan(math.radians(raw) / 2) / math.tan(math.radians(d["min_lens"]) / 2)
            eye = aim + (eye - aim) * k
            basis = huss_anim.look_basis(eye, aim, top, d["roll"])
            s, _lo, _hi = span(eye, basis, core)
            x0, x1, y0, y1 = _bounds(eye, basis, union)
            raw = math.degrees(2 * math.atan(s / (2 * target)))
        fit = math.degrees(2 * math.atan(max(y1 - y0 + 2 * abs(d["frame_y"]) * (y1 - y0), 0.0) / (2 * FIT)))
        fit = max(fit, math.degrees(2 * math.atan((x1 - x0) / (2 * (4 / 3) * 0.92))))
        plan[f] = dict(d, eye=eye, lift=facts[f]["lift"], aim=aim, top=top, turned=turned, basis=basis, span=s, target=target, raw=raw, fit=fit, clamp_ratio=ratio)
    # Limit, then smooth over 3 frames inside each shot, never under what fits, then add the accents.
    starts = sorted(SHOTS.values())
    for f, r in plan.items():
        r["limited"] = min(LENS[1], max(LENS[0], r["raw"], r["fit"]))
    for f, r in plan.items():
        shot_start = max(s for s in starts if s <= f)
        shot_end = min([s for s in starts if s > f] + [LAST + 1]) - 1
        near = [plan[g]["limited"] for g in (f - 1, f, f + 1) if shot_start <= g <= shot_end]
        r["smoothed"] = max(sum(near) / len(near), min(LENS[1], r["fit"]))
    for f, r in plan.items():
        r["fov"] = r["fixed"] if r["fixed"] is not None else r["smoothed"] + r["add"]
        r["size"] = r["span"] / (2 * math.tan(math.radians(r["fov"]) / 2))
        r["shot"] = "A" if f < CUT else "B"
    PLAN[venue] = plan
    return plan


def cameras(take, venue="party"):
    """Two shots, one cut (DESIGN_V4 section 2), keyed on every frame: eye, aim (the Aim_ empty, so
    the export can read it back), rotation and the solved lens. Shot A 0-65, shot B 66-156."""
    plan = camera_plan(take, venue)
    for name, start in SHOTS.items():
        take.shot(name, start, track=False)
    for f, r in plan.items():
        take.cam(r["shot"], f, tuple(r["eye"]), tuple(r["aim"]), fov=r["fov"], up=tuple(r["basis"][2]))
    # The frames of a shot outside its own range hold its first or last key; they are never seen.
    return plan


def events(take):
    for name, frame in (("takeoff", TOE_OFF), ("ringup", RINGUP), ("ignite", IGNITE), ("dive", DIVE), ("ringdown", RINGDOWN),
                        ("impact", IMPACT), ("look", LOOK), ("huss1", HUSS1), ("huss2", HUSS2), ("huss3", HUSS3)):
        take.event(name, frame)


def held_frames():
    """Frames on which the right hand holds the ball."""
    return [f for f in range(0, LAST + 1) if f < POUND_RELEASE or f >= POUND_CATCH]


def timeline():
    """The beats, events, shots and flight numbers, read from this file's own constants."""
    return {
        "name": NAME, "fps": FPS, "last": LAST, "seconds": (LAST) / FPS,
        "events": {"takeoff": TOE_OFF, "ringup": RINGUP, "ignite": IGNITE, "dive": DIVE, "ringdown": RINGDOWN,
                   "impact": IMPACT, "look": LOOK, "huss1": HUSS1, "huss2": HUSS2, "huss3": HUSS3},
        "beats": [["STANCE", 0, 0], ["MARK THE SKY", MARK, 15], ["LOAD", 15, SQUEEZE], ["LAUNCH", SQUEEZE, THRUST],
                  ["ROCKET", THRUST, ROCKET_END], ["UNFOLD", ROCKET_END, EAGLE], ["HANG", EAGLE, WINGS_IN],
                  ["DIVE (wings fold 66-74, head-down by 78)", WINGS_IN, SPEAR], ["THE SPEAR", SPEAR, FOLD], ["FOLD", FOLD, IMPACT],
                  ["THE PIN", IMPACT, LOOK], ["THE LOOK", LOOK, 103], ["RISE and HUSS 1 (THE POUND)", RISE, POUND_CATCH],
                  ["HUSS 2 (THE BLOW)", 113, WINDUP], ["HUSS 3 (MARK THE SKY)", WINDUP, POSE_END], ["FINISH", POSE_END, LAST]],
        "shots": [[name, start, end - 1] for (name, start), end in zip(SHOTS.items(), list(SHOTS.values())[1:] + [LAST + 1])],
        "flight": {"K_studs_per_frame2": K, "gravity_studs_per_s2": 196.2, "toe_off": TOE_OFF, "thrust": THRUST,
                   "ballistic_from": BALLISTIC, "apex_frame": APEX, "pelvis_top": TOP, "hang_drift": HANG_DRIFT,
                   "launch_speed_studs_per_frame": FULL, "ball_line_from": BALL_LINE,
                   "ball_fall_rest_frame": FALL.get("t0"), "slam_spot": list(SLAM_SPOT) if SLAM_SPOT else None},
        "ball_in_right_hand": [[0, POUND_RELEASE - 1], [POUND_CATCH, LAST]],
        "pound": {"release": POUND_RELEASE, "floor": HUSS1, "catch": POUND_CATCH, "spot": list(POUND_SPOT)},
    }


def _segment_gap(a0, a1, b0, b1, samples=24):
    """Smallest distance between two segments (sampled)."""
    best = 1e9
    for i in range(samples + 1):
        p = a0.lerp(a1, i / samples)
        d = b1 - b0
        t = 0.0 if d.length_squared == 0 else max(0.0, min(1.0, (p - b0).dot(d) / d.length_squared))
        best = min(best, (p - (b0 + d * t)).length)
    return best


def face_air(take, frame):
    """Air between the face and the ball, straight out in front of him (THE BLOW)."""
    neck, top = take.where("Head", frame), take.where("Head", frame, tail=True)
    up = (top - neck).normalized()
    face = neck + up * 0.70 + Vector((0, up.z, -up.y)) * 0.58
    return face.z - take.ball_where(frame).z - huss_rig.BALL_RADIUS


def check(take):
    """Numbers a picture cannot give. Returns lines of text; anything starting with ! is a fault."""
    out = []
    low = min(((take.where("grip.R", f).y, f) for f in held_frames()), key=lambda item: item[0])
    out.append("%s lowest held ball centre: %.3f at frame %d (floor contact is %.2f)" % ("!" if low[0] < huss_rig.BALL_RADIUS - 0.01 else " ", low[0], low[1], huss_rig.BALL_RADIUS))
    # Planted feet: windows in which a foot is flat (or on a fixed toe) and must not move.
    for name, bone, windows in (("right", "RightFoot", ((0, 15), (21, SQUEEZE), (IMPACT, 101), (POUND_RELEASE, 151))),
                                ("left", "LeftFoot", ((0, 2), (6, SQUEEZE), (IMPACT, STEP_OFF), (HUSS3, 151)))):
        for a, b in windows:
            start = take.where(bone, a)
            drift = max((take.where(bone, f) - start).length for f in range(a, b + 1))
            out.append("%s %s ankle drift, frames %d-%d: %.3f" % ("!" if drift > 0.07 else " ", name, a, b, drift))
    for f in range(0, LAST + 1):
        for bone in ("RightFoot", "LeftFoot", "RightHand", "LeftHand", "Head"):
            tip = take.where(bone, f, tail=True)
            if tip.y < -0.06:
                out.append("! frame %d: %s is %.2f below the floor" % (f, bone, -tip.y))
        for bone in ("RightLowerLeg", "LeftLowerLeg"):        # a knee is the joint at the bone's head
            knee = take.where(bone, f)
            if knee.y < 0.40:
                out.append("! frame %d: %s knee joint at %.2f (the shin's side reaches the floor at about 0.49)" % (f, bone, knee.y))
    # The ball on its line, and never slowing down once the wings fold.
    worst = max(((Vector((take.ball_where(f).x - SLAM_SPOT[0], 0, take.ball_where(f).z - SLAM_SPOT[2])).length, f) for f in range(BALL_LINE, IMPACT + 1)))
    out.append("%s ball off its vertical line, frames %d-%d: %.3f at frame %d" % ("!" if worst[0] > 0.05 else " ", BALL_LINE, IMPACT, worst[0], worst[1]))
    rows = huss_review.trail("Ball", 66, IMPACT)
    speeds = {row[0]: row[4] for row in rows}
    falls = [f for f in range(71, IMPACT + 1) if speeds[f] < speeds[f - 1] - 0.05]
    out.append("%s ball speed 66-78 (studs/s): %s%s" % ("!" if falls else " ", ", ".join("%d:%.0f" % (f, speeds[f]) for f in range(66, 79)),
                                                      ("; falls at " + str(falls)) if falls else "; never falls after 70"))
    # THE PIN: air round the ball arm's forearm (axis to axis, minus both half-widths).
    take.set_frame(IMPACT)
    elbow, wrist = take.where("RightLowerArm"), take.where("RightHand")
    gaps = []
    for bone in ("Head", "UpperTorso", "LeftUpperLeg", "LeftLowerLeg", "RightUpperLeg", "RightLowerLeg", "LeftUpperArm", "LeftLowerArm"):
        gaps.append((_segment_gap(elbow, wrist, take.where(bone), take.where(bone, tail=True)) - 1.0, bone))
    gap = min(gaps)
    out.append("%s THE PIN: nearest part to the ball forearm is %s, %.2f studs of air (box to box, approx.)" % ("!" if gap[0] < 0.6 else " ", gap[1], gap[0]))
    out.append("  THE BLOW: air between face and ball %s" % ", ".join("%d: %.2f" % (f, face_air(take, f)) for f in (117, 122, HUSS2, 127)))
    # v4 3a: the fold's torso angle (pelvis to neck, 0 upright, + leaning toward the crowd, 180
    # head-down): no step over 24 degrees, the last (89-90) under 8, within 15 of the landing on 88.
    def torso(f):
        d = take.where("Head", f) - take.where("LowerTorso", f)
        return math.degrees(math.atan2(-d.z, d.y)) % 360
    angles = {f: torso(f) for f in range(SPEAR, IMPACT + 1)}
    steps = {f: abs(angles[f] - angles[f - 1]) for f in range(SPEAR + 1, IMPACT + 1)}
    worst = max(steps.items(), key=lambda kv: kv[1])
    level = next((f for f in range(FOLD, IMPACT + 1) if angles[f] <= 90), None)
    bad = worst[1] > 24 or steps[IMPACT] >= 8 or abs(angles[88] - angles[IMPACT]) > 15
    out.append("%s fold torso angle 78-90: %s; largest step %.0f (%d), last step %.0f, 88 is %.0f from the landing, level on %s" % (
        "!" if bad else " ", " ".join("%d:%.0f" % (f, a) for f, a in angles.items()), worst[1], worst[0], steps[IMPACT], abs(angles[88] - angles[IMPACT]), level))
    # v4 V3 and the roll: every frame through both venues' cameras (reach 1.0; render_v4.py checks the
    # venue geometry and the other reaches).
    for venue in ("party", "overtime"):
        plan = PLAN.get(venue) or camera_plan(take, venue)
        small = min((r["size"], f) for f, r in plan.items())
        turn = max((r["turned"], f) for f, r in plan.items() if f not in SHOTS.values())
        lens = (min(r["fov"] for r in plan.values()), max(r["fov"] for r in plan.values()))
        out.append("%s %s: smallest size %.2f on %d (V3: 0.30); lens %.0f-%.0f; the frame's top turns at most %.1f degrees a frame (%d)" % (
            "!" if small[0] < 0.30 or turn[0] > 20 else " ", venue, small[0], small[1], lens[0], lens[1], turn[0], turn[1]))
    meant = {POUND_RELEASE, HUSS1, HUSS1 + 1, IMPACT, IMPACT + 1} | set(HIT_STOP)
    for name, trail_rows in huss_review.trails(["Ball", "RightHand", "LeftHand", "LowerTorso", "RightFoot", "LeftFoot", "Head"], 0, LAST).items():
        for frame, before, speed, after in huss_review.stalls(trail_rows):
            if frame not in meant:
                out.append("! frame %d: %s stalls (%d, %d, %d studs/s)" % (frame, name, before, speed, after))
    return out
