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
        (WINGS_IN, 18, "smooth"), (76, 45, "smooth"), (FOLD, 45, "lin"), (88, 6, "smooth"), (IMPACT, 0, "smooth")]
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


def pitch(frame):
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
    upper(take, IMPACT, hips=(PIN_HIPS, 0, 0), chest=(PIN_CHEST, 0, 0), head=(0, 0, 0), sl=(-62, 0, -55), el=10, wr=(0, 0, 0))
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

    # ---- FOLD: he does not flip. The legs swing down behind and under (hips pike, then knees),
    # while the ball arm stays locked on the ball's line: its angle in the WORLD holds still and
    # then opens to the landing angle, whatever the torso does underneath it.
    world80 = pitch(FOLD) + curve(CHEST, FOLD) + OVERHEAD_R[0]
    world90 = PIN_HIPS + PIN_CHEST + sr90
    take.set_frame(FOLD)
    leg80 = {bone: take.pb[bone].rotation_quaternion.copy() for bone in pin_legs}
    fin = huss_anim.angles(*FIN_L).to_quaternion()
    flung = huss_anim.angles(-62, 0, -55).to_quaternion()
    out_side = (_rot("Z", -55) @ huss_anim.angles(*SIDE_L)).to_quaternion()
    for frame in range(FOLD + 1, IMPACT):
        p, c = pitch(frame), curve(CHEST, frame)
        u = (frame - FOLD) / (IMPACT - FOLD)
        arm_world = world80 + (world90 - world80) * _smooth(0.0, 1.0, u)
        sr = huss_anim.angles(arm_world - p - c, 0, OVERHEAD_R[2] + (PIN_SR_Z - OVERHEAD_R[2]) * _smooth(0.2, 1.0, u))
        # The free arm goes out to the side for balance, then is flung back and up.
        sl = fin.slerp(out_side, _smooth(FOLD, 85, frame)) if frame <= 85 else out_side.slerp(flung, _smooth(85, IMPACT, frame))
        upper(take, frame, hips=(p, 0, 0), chest=(c, 0, 0), head=(curve(HEAD, frame), 0, 0), sr=sr, er=3, wr=(0, 0, 0),
              sl=sl.to_matrix(), el=4 + 6 * _smooth(FOLD, IMPACT, frame))
        hip_t, knee_t = _smooth(FOLD, 88, frame), _smooth(82, IMPACT, frame)
        for bone, q in leg80.items():
            t = knee_t if "Lower" in bone or "Foot" in bone else hip_t
            _key_quat(take, frame, bone, q.slerp(pin_legs[bone], t))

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

    # 91: over-compress; 92-93: the hit-stop, nothing moves. The head drops with it.
    squash = (PIN_PELVIS[0], PIN_PELVIS[1] - 0.10, PIN_PELVIS[2] - 0.04)
    for frame in (91,) + HIT_STOP:
        crouch(frame, squash, PIN_HIPS - 4, PIN_CHEST - 9, -20, (-66, 0, -57), 12)
    # Then only breath until the look, and the left arm settling from its fling onto the left knee.
    crouch(97, (PIN_PELVIS[0], PIN_PELVIS[1] - 0.08, PIN_PELVIS[2] - 0.03), PIN_HIPS - 2, PIN_CHEST - 5, -17, (-10, 0, -30), 30)
    crouch(LOOK, (PIN_PELVIS[0], PIN_PELVIS[1] - 0.07, PIN_PELVIS[2] - 0.02), PIN_HIPS - 1, PIN_CHEST - 4, -20, (30, 0, -18), 30)
    crouch(102, (PIN_PELVIS[0], PIN_PELVIS[1] - 0.06, PIN_PELVIS[2] - 0.02), PIN_HIPS, PIN_CHEST - 1, 36, (32, 0, -18), 30)

    # ---- THE LOOK: only the head (and a little chest) snaps up to the crowd ----------------------
    upper(take, 101, head=(22, 0, 0))
    crouch(103, (PIN_PELVIS[0], PIN_PELVIS[1] - 0.06, PIN_PELVIS[2] - 0.02), PIN_HIPS, PIN_CHEST, 30, (32, 0, -18), 30)

    # ---- RISE and HUSS 1, "THE POUND": he stands out of the crater on the front (left) foot, the
    # right knee comes up and the right foot steps in beside it, the ball comes up in his palm at
    # his right side, and he pounds it once, hard, standing tall. The body pumps with the pound.
    ball_hand(take, RISE, (SLAM_SPOT[0], SLAM_SPOT[1] + 0.25, SLAM_SPOT[2] + 0.1), (0, -1, -0.25))
    take.hips(RISE, 0.04, -0.98, -0.20)
    upper(take, RISE, hips=(-22, 0, 0), chest=(-16, 0, 0), head=(30, 0, 0), sl=(28, 0, -20), el=30)
    feet(take, RISE, back_foot, PIN_FOOT_L, pr=PIN_TOE_PITCH, yr=-6, yl=10)
    take.pole(RISE, "pole_knee.R", 0.8, -2.0, -1.5)
    take.pole(RISE, "pole_knee.L", -2.6, 3.0, -3.0)
    take.hips(105, 0.04, -0.70, -0.55)
    upper(take, 105, hips=(-16, 0, 0), chest=(-14, 0, 0), head=(22, 0, 0), sl=(16, 0, -26), el=34)
    feet(take, 105, (0.80, 0.45, -0.10), PIN_FOOT_L, pr=-30, yr=-6, yl=10)
    take.pole(106, "pole_knee.R", 1.1, 1.272, -3.0)
    take.pole(106, "pole_knee.L", -1.1, 1.272, -3.0)
    ball_hand(take, 105, (1.55, 1.45, -2.05), (0, -0.6, -1))
    take.hips(POUND_RELEASE, 0.02, -0.50, STAND_Z)
    upper(take, POUND_RELEASE, hips=(-4, 0, 0), chest=(-6, 0, 0), head=(12, 0, 0), sl=(12, 0, -28), el=40)
    feet(take, POUND_RELEASE, STAND_R, STAND_L, yr=-8, yl=10)
    ball_hand(take, POUND_RELEASE, (1.85, 2.30, -1.75), (0.2, -0.3, -1))
    ball_hand(take, 108, (1.84, 1.75, -1.90), (0.1, -0.7, -1))  # the hand chases the ball down
    take.hips(HUSS1, 0.02, -0.62, STAND_Z)
    upper(take, HUSS1, hips=(-7, 0, 0), chest=(-18, 0, 0), head=(18, 0, 0), sl=(6, 0, -34), el=26)
    feet(take, HUSS1, STAND_R, STAND_L, yr=-8, yl=10)
    ball_hand(take, HUSS1, (1.80, 1.50, -1.98), (0, -1, -0.6))
    take.hips(111, 0.02, -0.68, STAND_Z)                       # overshoot
    upper(take, 111, hips=(-8, 0, 0), chest=(-21, 0, 0), head=(20, 0, 0), sl=(4, 0, -36), el=22)
    ball_hand(take, 111, (1.82, 1.74, -1.92), (0, -1, -0.5))
    ball_hand(take, POUND_CATCH, (1.82, 2.04, -1.85), (0, -1, -0.4))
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


# Shot ranges (first frame of each; each runs to the frame before the next). Four shots, three cuts.
SHOTS = {"call": 0, "fall": 70, "impact": 86, "tableau": POUND_CATCH}
# The moon, as a direction in root space at each venue (from the sky's setup and the venue's frame).
MOON = {"party": (-0.104, 0.991, 0.078), "overtime": (0.078, 0.991, 0.104)}
# Shot 1 is designed at the party; at OVERTIME the same shot is turned about the vertical axis
# through the mark so that its floor point lands on that venue's moon line.
CALL_FLOOR = {"party": (5.72, 1.2, -4.29), "overtime": (-4.29, 1.2, -5.72)}
CALL_START = (7.2, 1.8, -5.6)          # the eye on frame 0 (party); it glides to the floor point by 30
# ... and at both venues the eye then sits 2.8 studs toward his LEFT of that line, so the moon is
# behind his head and left wing and the ball at his right wingtip is against dark sky.
# (The notes asked for 2.8 at both; measured on the hang frames 56-68, the ball still sat on the
# moon's rim at 2.8, so it is more, and more at the party, where the eye is nearer him.)
CALL_SHIFT = {"party": (-4.2, 0.0, -1.6), "overtime": (-3.6, 0.0, 0.0)}
CALL_SAME = 15                         # to here shot 1 is the same camera at both venues
CALL_BLAST = (0.0, 4.0, 0.0)           # where shot 1 looks while he leaves the floor: the blast under him
# Its lens, tuned per venue by the body's height in the frame (never under 0.10 on the way up,
# 0.30 at THE EAGLE): at OVERTIME the turned eye sees him from the front-left, his pointing arm
# nearest the lens, so the call is a little wider there.
CALL_FOV = {"party": {0: 50, 15: 52, SQUEEZE: 62, TOE_OFF: 70, THRUST: 70, 37: 50, 39: 42, 41: 34, 44: 28, RINGUP: 24, 52: 21, EAGLE: 19, DIVE: 18, 69: 18},
            "overtime": {0: 54, 15: 58, SQUEEZE: 62, TOE_OFF: 70, THRUST: 70, 37: 50, 39: 42, 41: 34, 44: 28, RINGUP: 24, 52: 22, EAGLE: 21, DIVE: 19, 69: 19}}
TABLEAU_SWING = (9.6, 2.6, 2.6)        # on the way round behind his right shoulder ...
TABLEAU_BACK = (6.5, 1.6, 9.5)         # ... to a low three-quarter back view
FALL_EYE = (15.5, 40.0, 4.0)       # just under OVERTIME's ceiling, behind his right: near side-on at the top, above him at the end


def _turn_y(point, degrees):
    """A root-space point turned about the vertical axis through the mark."""
    a = math.radians(degrees)
    x, y, z = point
    return (x * math.cos(a) - z * math.sin(a), y, x * math.sin(a) + z * math.cos(a))


def call_turn(venue):
    """The angle that turns the party's shot 1 onto a venue's moon line."""
    p, q = CALL_FLOOR["party"], CALL_FLOOR[venue]
    return math.degrees(math.atan2(q[2], q[0]) - math.atan2(p[2], p[0]))


def cameras(take, venue="party"):
    """Four shots, three cuts. Positions are in root space: x = the performer's right, y = up, z =
    behind him. The game letterboxes a show-off (about a tenth hidden top and bottom): what
    matters stays in the middle three quarters. Only shot 1 differs between the venues."""
    def pelvis(frame):
        return take.where("LowerTorso", frame)

    # 1. CALL, 0-69, one unbroken shot. The call itself (0-15) is the same at both venues: the
    # party's frontal camera, lens and aim. Through the load (15-30) the eye arcs round him, low
    # and outside 5 studs, easing in and out, to that venue's own resting point beside the moon
    # line; then it chases him up the line to THE EAGLE in front of the moon. The aim is his chest
    # on the floor and his pelvis in the air, led upward while he is fast, so the ball at the tip
    # stays below the top bar.
    shift = Vector(CALL_SHIFT["party"])
    start = Vector(CALL_START) + shift
    floor_party = Vector(CALL_FLOOR["party"]) + shift
    turn = call_turn(venue)
    floor = Vector(_turn_y(CALL_FLOOR["party"], turn)) + Vector(CALL_SHIFT[venue])

    def call_eye(frame):
        if frame <= CALL_SAME:
            return Vector(_along({0: tuple(start), SQUEEZE: tuple(floor_party)}, frame))
        a = Vector(_along({0: tuple(start), SQUEEZE: tuple(floor_party)}, CALL_SAME))
        u = _smooth(CALL_SAME, SQUEEZE, frame)
        r0, r1 = math.hypot(a.x, a.z), math.hypot(floor.x, floor.z)
        t0, t1 = math.atan2(a.z, a.x), math.atan2(floor.z, floor.x)
        r, t = r0 + (r1 - r0) * u, t0 + (t1 - t0) * u                       # an arc round the mark
        return Vector((r * math.cos(t), a.y + (floor.y - a.y) * u, r * math.sin(t)))

    def call_fov(frame):
        if frame <= CALL_SAME:
            return _along(CALL_FOV["party"], frame)
        u = _smooth(CALL_SAME, SQUEEZE, frame)
        return _along(CALL_FOV["party"], frame) * (1 - u) + _along(CALL_FOV[venue], frame) * u

    take.shot("call", SHOTS["call"])
    for frame in range(SHOTS["call"], SHOTS["fall"]):
        eye = call_eye(frame)
        chest = take.where("UpperTorso", frame) + Vector((0, 1.0, 0))      # the pointing arm in the frame
        p = pelvis(frame)
        speed = (pelvis(frame + 1) - p).length
        # In the air the middle of him (toes to the ball at the tip) is 1.5 above the pelvis while
        # he is a vertical line; the lead grows with his speed and is gone by the top.
        lead = (1.5 * (1 - _smooth(ROCKET_END, EAGLE, frame)) + min(2.0, 0.45 * speed)) if frame >= TOE_OFF else 0.0
        # The call and load on his chest; through the launch the lens holds low and wide on the
        # floor so the blast under him is seen as he leaves the top of the frame (34-36); then it
        # whips up and has him whole again by 37.
        aim = chest.lerp(Vector(CALL_BLAST), _smooth(SQUEEZE, TOE_OFF, frame))
        aim = aim.lerp(p + Vector((0, lead, 0)), _smooth(THRUST, 37, frame))
        take.cam("call", frame, tuple(eye), tuple(aim), fov=call_fov(frame))

    # 2. FALL, 70-85: a fixed eye high in the room on his right, tracking him down past it; then
    # leading him so the stage comes in under him.
    take.shot("fall", SHOTS["fall"])
    # (The first position, part-way up, looked along his line of fall: the fire at the ball then
    # hid his head. From here he is seen from the side as the spear forms and from above as he
    # falls away, with the stage and the pool of light under him at the end.)
    lead = {70: 0.0, 78: 0.5, 85: 6.0}
    fov = {70: 48, 72: 51, 74: 54, RINGDOWN: 60, 80: 61, 82: 56, 85: 42}
    for frame in range(SHOTS["fall"], SHOTS["impact"]):
        p = pelvis(frame)
        take.cam("fall", frame, FALL_EYE, (0, p.y - _along(lead, frame), 0), fov=_along(fov, frame))

    # 3. IMPACT, 86-111: low and close, side-on from his front-right, so the ball is beside his body
    # and THE PIN is one long diagonal behind a straight arm. Empty until he arrives; nothing moves
    # the lens on the hit (the game adds the shake); it eases back as he stands for the pound.
    take.shot("impact", SHOTS["impact"])
    take.cam("impact", 86, (6.3, 0.9, -4.2), (0.4, 1.6, -1.5), fov=54)
    take.cam("impact", 103, (6.3, 0.9, -4.2), (0.4, 1.6, -1.5), fov=54)
    take.cam("impact", 111, (7.6, 1.5, -5.4), (0.5, 2.3, -1.6), fov=54)

    # 4. TABLEAU, 112-156, a moving shot: a medium profile from his right for THE BLOW (knees to
    # head, air in front of his face), a slow push; then it swings round behind his right shoulder
    # and down, arriving on 141: a low three-quarter back view, his raised arm against the sky and
    # the crowd beyond him (the game's own camera sits behind the player: a short hand-back).
    take.shot("tableau", SHOTS["tableau"])
    # (the notes' aim, 4.4 up at lens 40, framed him from the waist: lower and a little wider for knees to head)
    take.cam("tableau", POUND_CATCH, (8.5, 3.6, -3.4), (0, 3.9, -1.9), fov=50)      # room over his head for hair
    take.cam("tableau", 127, (8.0, 3.5, -3.3), (0, 3.9, -1.9), fov=48)
    take.cam("tableau", 134, TABLEAU_SWING, (-0.3, 4.0, -4.5), fov=48)       # round his right side
    take.cam("tableau", 141, TABLEAU_BACK, (-0.6, 4.6, -8.0), fov=52)
    take.cam("tableau", LAST, (TABLEAU_BACK[0] - 0.2, TABLEAU_BACK[1], TABLEAU_BACK[2] + 0.4), (-0.6, 4.6, -8.0), fov=52)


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
    for name, bone, windows in (("right", "RightFoot", ((0, 15), (21, SQUEEZE), (IMPACT, RISE), (POUND_RELEASE, 151))),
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
    meant = {POUND_RELEASE, HUSS1, HUSS1 + 1, IMPACT, IMPACT + 1} | set(HIT_STOP)
    for name, trail_rows in huss_review.trails(["Ball", "RightHand", "LeftHand", "LowerTorso", "RightFoot", "LeftFoot", "Head"], 0, LAST).items():
        for frame, before, speed, after in huss_review.stalls(trail_rows):
            if frame not in meant:
                out.append("! frame %d: %s stalls (%d, %d, %d studs/s)" % (frame, name, before, speed, after))
    return out
