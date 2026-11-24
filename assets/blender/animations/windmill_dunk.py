"""WINDMILL DUNK: the choreography, as keyframes on the R15 proxy rig.

Run inside Blender (tools/blender must be on sys.path; see assets/README.md):

    import windmill_dunk
    take = windmill_dunk.build()    # rig + stage + every key; leaves the scene ready to look at
    print("\\n".join(windmill_dunk.check(take)))

The clip is 4.4 seconds at 30 fps (frames 0..132), the length Config gives the move.
Angles follow tools/blender/huss_anim.py: degrees, CFrame.Angles order, root space in studs.

The beats
    0  -  10   CALL     one hard pound dribble, eyes on the crowd
    10 -  22   LOAD     a step-back hop into a deep gather (moving away before going in)
    22 -  28   LAUNCH   both legs fire; the ball drops past the hip to start its circle
    28 -  44   RISE     "the reach-back": body long, legs trailing, the ball arm sweeping behind
    44 -  55   HANG     "the bow": arched in the air, ball behind the head, free hand on the target
    55 -  69   DROP     feet first, the ball held high the whole way down: everyone sees it coming
    69 -  77   SMASH    eight frames from behind the head to the floor
    77         IMPACT   feet, body and ball arrive together; the ball leaves straight up
    77 -  92   RECOIL   hold low with the head down, skid back to the start mark, look up, rise
    92         HUSS 1   the flex
    106        HUSS 2   a hand goes up without a glance and the ball lands in it
    119        HUSS 3   step and present the ball to the crowd: the finishing pose, held
    124 - 132  FINISH   a reset hop into the HUSS stance, so play resumes without a pop
"""
import importlib

import bpy
from mathutils import Vector

import huss_anim
import huss_rig
import huss_scene

NAME = "WindmillDunk"
FPS = 30
LAST = 132

# Timeline (frames).
POUND_RELEASE, POUND_FLOOR, POUND_CATCH = 5, 7, 10
HOP_OFF, HOP_LAND, LOADED = 13, 20, 22
ARM_FREE = 25                          # the ball arm leaves IK here and swings from the shoulder
TOE_OFF = 28
APEX = 50
WHIP = 69                              # the smash starts here
SLAM_IK = 71                           # the ball hand goes back to IK to be driven into the floor
RELEASE, TOUCHDOWN, IMPACT = 73, 75, 77       # RELEASE is now only a pose; the ball leaves at IMPACT
HUSS1, HUSS2, HUSS3 = 92, 106, 119
CATCH = 105                            # the ball lands in the raised hand one frame before the pump
FOOT_X = 0.4979

# The jump. The pelvis follows a real ballistic path: constant drift forward, and a height that is
# a parabola on the way up and a steeper one on the way down. At human scale a stud is about 28 cm,
# which makes real gravity about 35 studs/s2: this jump uses 30 up and 44 down, so it hangs a
# little and comes down hard, but it never floats.
AIR_Y0, AIR_Z0 = 0.26, 0.95            # pelvis offset at toe-off
AIR_TOP, AIR_TOP_Y = 54, 11.41         # frame and height of the top of the jump
AIR_FALL = 21.5                        # frames from the top back to the floor
AIR_Z1 = 0.30                          # pelvis z at touchdown: back on the start mark

STAND_Z = -0.42                        # pelvis z while standing after the landing

# Where the ball is driven into the floor (its centre, so one radius up).
SLAM_SPOT = (0.85, huss_rig.BALL_RADIUS, -3.20)

# The stance the game returns to (CharacterFX.computeHussPose with stance 1, pump 0).
STANCE = {
    "hips_y": -0.157, "chest": (-17, 0, 0), "head": (14, 0, 0),
    "shoulder.R": (20, 0, 7), "elbow.R": 49, "shoulder.L": (49, 0, -9), "elbow.L": 83,
}
# From the wrist joint to the point the ball rides on, in the hand's own space.
GRIP_FROM_WRIST = Vector((0.0, -0.1316 + huss_rig.GRIP_OFFSET[1], huss_rig.GRIP_OFFSET[2]))


def air(frame):
    """Pelvis (y, z) offset while airborne."""
    z = AIR_Z0 + (AIR_Z1 - AIR_Z0) * (frame - TOE_OFF) / (TOUCHDOWN - TOE_OFF)
    if frame <= AIR_TOP:
        k = (AIR_TOP - frame) / (AIR_TOP - TOE_OFF)
        return AIR_Y0 + (AIR_TOP_Y - AIR_Y0) * (1 - k * k), z
    k = (frame - AIR_TOP) / AIR_FALL
    return AIR_TOP_Y * (1 - k * k), z


def build(rebuild_rig=True):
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
    scene.frame_set(0)
    return take


# ---- small helpers ---------------------------------------------------------------------------
def upper(take, frame, chest=None, head=None, sr=None, er=None, wr=None, sl=None, el=None, wl=None, hips=None):
    """Keys whichever upper-body joints are given. Elbows take a single flexion angle."""
    for joint, value in (("hips", hips), ("chest", chest), ("head", head), ("shoulder.R", sr), ("wrist.R", wr), ("shoulder.L", sl), ("wrist.L", wl)):
        if value is not None:
            take.fk(frame, joint, *value)
    if er is not None:
        take.fk(frame, "elbow.R", er)
    if el is not None:
        take.fk(frame, "elbow.L", el)


def feet(take, frame, right, left, pr=0.0, pl=0.0, yr=0.0, yl=0.0):
    """Sole positions (x, y, z); p = pitch (negative = heel lifted), y = yaw."""
    take.foot(frame, "R", *right, pitch=pr, yaw=yr)
    take.foot(frame, "L", *left, pitch=pl, yaw=yl)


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


# ---- the performance ---------------------------------------------------------------------------
def body(take):
    R, L = (FOOT_X, 0, 0), (-FOOT_X, 0, 0)
    wide_r, wide_l = (0.90, 0, 1.95), (-0.85, 0, 1.15)         # the base the hop lands on
    # Where the jump lands. The right foot comes down here and does not move again until the last
    # pose; the left steps up beside it. STAND_Z is where the pelvis sits between them.
    stand_r, stand_l = (0.95, 0, -0.50), (-0.95, 0, -0.30)

    # ---- 0: the HUSS stance the game hands over ------------------------------------------------
    take.ik(0, "leg.R", 1)
    take.ik(0, "leg.L", 1)
    take.ik(0, "arm.L", 0)
    take.hips(0, 0, STANCE["hips_y"], 0)
    upper(take, 0, hips=(0, 0, 0), chest=STANCE["chest"], head=STANCE["head"], sr=STANCE["shoulder.R"], er=STANCE["elbow.R"],
          wr=(0, 0, 0), sl=STANCE["shoulder.L"], el=STANCE["elbow.L"], wl=(0, 0, 0))
    feet(take, 0, R, L)
    # The ball hand is IK on the ground, so the ball goes exactly where it is put.
    take.ik(0, "arm.R", 0)
    take.match_ik(0, "arm.R")
    take.ik(0, "arm.R", 1)
    take.pole(0, "pole_elbow.R", 2.6, 2.6, 2.5)
    take.pole(ARM_FREE, "pole_elbow.R", 2.6, 2.6, 2.5)         # poles hold still until they are needed again
    take.pole(0, "pole_knee.L", -FOOT_X, 1.272, -3.0)
    take.pole(74, "pole_knee.L", -FOOT_X, 1.272, -3.0)

    # ---- CALL: one pound dribble ---------------------------------------------------------------
    take.hips(3, 0, -0.04, 0.05)                               # lift: the ball comes up before it goes down
    upper(take, 3, chest=(-6, -8, 0), head=(4, 8, 0), sl=(26, 0, -34), el=64)
    ball_hand(take, 3, (1.72, 3.05, -1.55))
    take.hips(POUND_RELEASE, 0.04, -0.36, 0)
    upper(take, POUND_RELEASE, chest=(-28, 5, 0), head=(24, -5, 0), sl=(24, 0, -46), el=56)
    ball_hand(take, POUND_RELEASE, (1.76, 1.62, -1.40))
    take.hips(POUND_FLOOR, 0.05, -0.50, -0.04)
    upper(take, POUND_FLOOR, chest=(-32, 6, 0), head=(28, -6, 0), sl=(22, 0, -48), el=54)
    ball_hand(take, POUND_FLOOR, (1.78, 1.18, -1.34))          # follow through: the hand chases the ball down
    take.hips(POUND_CATCH, 0, -0.34, -0.12)
    upper(take, POUND_CATCH, chest=(-24, 0, 0), head=(22, 0, 0), sl=(28, 0, -40), el=58)
    ball_hand(take, POUND_CATCH, (1.74, 1.82, -1.42))
    feet(take, POUND_CATCH, R, L)

    # ---- LOAD: step-back hop into the gather ---------------------------------------------------
    take.hips(HOP_OFF, 0, -0.55, -0.25)                        # sink and lean in before pushing away
    upper(take, HOP_OFF, chest=(-36, 0, 0), head=(32, 0, 0), sl=(36, 0, -28), el=62)
    ball_hand(take, HOP_OFF, (1.25, 1.55, -1.85), (0, -1, -0.2))
    feet(take, HOP_OFF, R, L, pr=-18, pl=-18)
    take.hips(16, 0, 0.38, 0.72)                               # in the air, travelling back
    upper(take, 16, chest=(-12, 0, 0), head=(12, 0, 0), sl=(-10, 0, -44), el=30)
    ball_hand(take, 16, (1.30, 2.75, -0.70), (0, -1, -0.15))
    feet(take, 16, (0.62, 0.62, 0.95), (-0.62, 0.50, 0.55), pr=-25, pl=-20)
    take.hips(HOP_LAND, 0, -0.60, 1.50)                        # touchdown, wide and staggered
    upper(take, HOP_LAND, chest=(-30, 4, 0), head=(26, -4, 0), sl=(-34, 0, -26), el=22)
    ball_hand(take, HOP_LAND, (1.05, 1.85, 0.25), (-0.1, -1, -0.3))
    feet(take, HOP_LAND, wide_r, wide_l, yr=-14, yl=10)
    # The deepest point. The ball is in FRONT and low, so the arm has a whole circle ahead of it;
    # the free arm is back, ready to drive up.
    take.hips(LOADED, 0, -1.20, 1.52)
    upper(take, LOADED, hips=(-8, 0, 0), chest=(-46, 6, 0), head=(46, -6, 0), sl=(-58, 0, -22), el=16)
    ball_hand(take, LOADED, (0.62, 1.00, 0.40), (-0.15, -1, -0.45))
    feet(take, LOADED, wide_r, wide_l, yr=-14, yl=10)

    # ---- LAUNCH --------------------------------------------------------------------------------
    take.hips(ARM_FREE, 0, -0.50, 1.34)
    upper(take, ARM_FREE, hips=(-4, 0, 0), chest=(-28, 0, 0), head=(28, 0, 0), sl=(24, 0, -14), el=42)
    ball_hand(take, ARM_FREE, (1.55, 1.12, 1.50), (0.05, -1, 0.25))     # dropping past the hip
    feet(take, ARM_FREE, wide_r, wide_l, pr=-12, pl=-12, yr=-14, yl=10)
    take.match_fk(ARM_FREE, "arm.R")                           # from here the arm swings from the shoulder
    take.ik(ARM_FREE + 1, "arm.R", 0)
    take.hips(TOE_OFF, 0, AIR_Y0, AIR_Z0)
    upper(take, TOE_OFF, hips=(2, 0, 0), chest=(-8, -8, 0), head=(6, 6, 0), sr=(-22, 0, 10), er=12, wr=(0, 0, 0), sl=(140, 0, -16), el=24)
    feet(take, TOE_OFF, (0.90, 0.10, 1.95), (-0.85, 0.10, 1.15), pr=-48, pl=-48, yr=-14, yl=10)
    for limb in ("leg.R", "leg.L"):                            # legs go FK for the flight
        take.match_fk(TOE_OFF, limb)
        take.ik(TOE_OFF + 1, limb, 0)

    def fly(frame, **pose):
        y, z = air(frame)
        take.hips(frame, 0, y, z)
        upper(take, frame, **pose)

    # ---- RISE: "the reach-back". Body long, legs trailing, the ball arm sweeping its circle -------
    # The arm never stops: slow and long behind the body on the way up, bent and cocked at the top,
    # then the whip. Slow in, fast out.
    fly(33, hips=(4, 0, 0), chest=(-4, -16, 0), head=(2, 12, 0), sr=(-62, 0, 14), er=6, sl=(165, 0, -14), el=10)
    legs_fk(take, 33, (-14, 0, 3), 12, -40, (-6, 0, -3), 8, -40)
    fly(38, hips=(6, 0, 0), chest=(2, -20, 0), head=(-2, 14, 0), sr=(-104, 0, 16), er=4, sl=(150, 0, -20), el=16)
    legs_fk(take, 38, (-22, 0, 4), 36, -36, (-6, 0, -4), 24, -34)
    fly(44, hips=(6, 0, 0), chest=(10, -22, 0), head=(-10, 14, 0), sr=(-150, 0, 16), er=8, sl=(120, 0, -26), el=24)
    legs_fk(take, 44, (-32, 0, 5), 72, -30, (-10, 0, -5), 52, -30)

    # ---- HANG: "the bow". Chest back, belly forward, both heels up behind, free hand on the target --
    fly(APEX, hips=(4, 0, 0), chest=(22, -28, 0), head=(-22, 16, 0), sr=(-190, 0, 14), er=34, sl=(64, 0, -30), el=10)
    legs_fk(take, APEX, (-46, 0, 6), 105, -24, (-18, 0, -6), 88, -24)
    fly(55, hips=(2, 0, 0), chest=(30, -34, 0), head=(-30, 20, 0), sr=(-220, 0, 12), er=92, sl=(60, 0, -34), el=8)
    legs_fk(take, 55, (-54, 0, 6), 118, -20, (-26, 0, -6), 100, -20)

    # ---- THE DROP: feet first, the ball held high behind the head the whole way. Everyone can see
    # what is coming. The body keeps arching (it never freezes) and the legs reach for the floor.
    fly(60, hips=(2, 0, 0), chest=(32, -34, 0), head=(-34, 18, 0), sr=(-224, 0, 12), er=104, sl=(84, 0, -30), el=10)
    legs_fk(take, 60, (-44, 0, 6), 100, -24, (-12, 0, -6), 80, -24)
    fly(65, hips=(0, 0, 0), chest=(34, -32, 0), head=(-36, 16, 0), sr=(-226, 0, 12), er=110, sl=(118, 0, -24), el=12)
    legs_fk(take, 65, (-24, 0, 6), 66, -34, (8, 0, -6), 56, -34)
    fly(WHIP, hips=(-2, 0, 0), chest=(24, -20, 0), head=(-34, 10, 0), sr=(-232, 0, 10), er=100, sl=(142, 0, -18), el=12)
    legs_fk(take, WHIP, (-8, 0, 7), 44, -40, (20, 0, -7), 42, -40)

    # ---- THE SMASH: eight frames from behind the head to the floor ----------------------------------
    fly(SLAM_IK, hips=(-8, 0, 0), chest=(-10, 4, 0), head=(-12, -2, 0), sr=(-272, 0, 10), er=30, sl=(70, 0, -40), el=20)
    legs_fk(take, SLAM_IK, (12, 0, 9), 30, -34, (28, 0, -9), 34, -34)
    # From here the hand drives the ball along a wide arc into the floor, so it goes to IK.
    take.match_ik(SLAM_IK, "arm.R")
    take.ik(SLAM_IK, "arm.R", 1)
    take.pole(SLAM_IK, "pole_elbow.R", 2.8, 9.0, 0.6)
    fly(73, hips=(-12, 0, 0), chest=(-26, 12, 0), head=(6, -8, 0), sl=(-20, 0, -52), el=18)
    legs_fk(take, 73, (26, 0, 12), 28, -24, (34, 0, -12), 34, -24)
    ball_hand(take, 73, (0.92, 5.00, -3.00), (0, -0.8, -0.6))
    take.pole(73, "pole_elbow.R", 2.8, 6.0, 0.9)

    # Feet reach for the floor: IK from here, starting from where FK has them.
    for limb in ("leg.R", "leg.L"):
        take.match_ik(74, limb)
        take.ik(74, limb, 1)
    # A three-point landing: right foot flat in front, left knee down behind, right hand on the ball.
    # The right foot stays exactly here until the last pose: a planted foot never slides.
    lunge_l = (-0.80, 0, 1.50)
    feet(take, TOUCHDOWN, stand_r, (lunge_l[0], 0.10, lunge_l[2]), pr=-14, pl=-38, yr=-12, yl=8)
    take.hips(TOUCHDOWN, 0.04, -0.15, AIR_Z1)
    upper(take, TOUCHDOWN, hips=(-13, 0, 0), chest=(-30, 12, 0), head=(12, -8, 0), sl=(-58, 0, -44), el=16)
    ball_hand(take, TOUCHDOWN, (0.87, 2.60, -3.15), (0, -0.9, -0.44))
    take.pole(TOUCHDOWN, "pole_elbow.R", 2.6, 3.4, 1.0)
    take.pole(TOUCHDOWN, "pole_knee.L", -1.1, 0.4, -1.6)       # the back knee points at the floor in front of it

    # IMPACT: feet, body and ball arrive together. A straight arm pins the ball to the floor well
    # out in front: one line from the back foot to the ball.
    feet(take, IMPACT, stand_r, lunge_l, pl=-62, yr=-12, yl=8)
    take.hips(IMPACT, 0.06, -1.22, 0.22)
    upper(take, IMPACT, hips=(-16, 4, 0), chest=(-32, 8, 0), head=(2, -6, 0), sl=(-78, 0, -40), el=14)
    ball_hand(take, IMPACT, SLAM_SPOT, (0, -0.72, -0.69))
    take.pole(IMPACT, "pole_elbow.R", 2.4, 2.4, 1.0)
    take.hips(79, 0.06, -1.42, 0.16)                           # the landing sinks in: the body folds over the arm
    upper(take, 79, hips=(-20, 4, 0), chest=(-48, 8, 0), head=(-10, -4, 0), sl=(-88, 0, -38), el=12)
    fist = (SLAM_SPOT[0], 0.34, SLAM_SPOT[2] + 0.45)           # the ball is gone: the fist stays down
    take.hand(79, "R", *fist)
    feet(take, 79, stand_r, lunge_l, pl=-66, yr=-12, yl=8)

    # ---- RECOIL: hold low with the head down; the head comes up; then he stands -------------------
    take.hips(81, 0.05, -1.40, 0.17)
    upper(take, 81, hips=(-19, 4, 0), chest=(-47, 6, 0), head=(-6, -4, 0), sl=(-80, 0, -40), el=14)
    take.hand(81, "R", *fist)
    feet(take, 81, stand_r, lunge_l, pl=-64, yr=-12, yl=8)
    take.hips(84, 0.04, -1.30, 0.12)                           # eyes first
    upper(take, 84, hips=(-16, 2, 0), chest=(-42, 4, 0), head=(46, 0, 0), sl=(-58, 0, -42), el=18)
    take.hand(84, "R", *fist)
    feet(take, 84, stand_r, lunge_l, pl=-60, yr=-12, yl=8)
    take.match_fk(84, "arm.R")
    take.ik(85, "arm.R", 0)
    take.hips(87, 0.0, -0.86, STAND_Z + 0.10)                  # pushing up off the front leg; the back foot comes through
    upper(take, 87, hips=(-8, 0, 0), chest=(-20, 0, 0), head=(26, 0, 0), sr=(24, 0, 34), er=66, sl=(4, 0, -42), el=52)
    feet(take, 87, stand_r, (-0.90, 0.36, 0.55), pl=-34, yr=-12, yl=10)
    take.pole(87, "pole_knee.L", -FOOT_X, 1.272, -3.0)
    take.hips(90, 0, -0.30, STAND_Z)                           # tall: breath in
    upper(take, 90, hips=(2, 0, 0), chest=(5, 0, 0), head=(-6, 0, 0), sr=(20, 0, 62), er=112, sl=(20, 0, -62), el=112)
    feet(take, 90, stand_r, stand_l, yr=-12, yl=14)

    # ---- HUSS 1: the flex ------------------------------------------------------------------------
    take.hips(HUSS1, 0, -0.80, STAND_Z)
    upper(take, HUSS1, hips=(-6, 0, 0), chest=(-30, 0, 0), head=(16, 0, 0), sr=(8, 0, 36), er=14, sl=(8, 0, -36), el=14)
    feet(take, HUSS1, stand_r, stand_l, yr=-12, yl=14)
    take.hips(94, 0, -0.86, STAND_Z)                           # overshoot
    upper(take, 94, hips=(-7, 0, 0), chest=(-33, 0, 0), head=(18, 0, 0), sr=(6, 0, 38), er=8, sl=(6, 0, -38), el=8)
    take.hips(99, 0, -0.52, STAND_Z)
    upper(take, 99, hips=(-2, 0, 0), chest=(-14, 3, 0), head=(6, -3, 0), sr=(30, 0, 70), er=60, sl=(18, 0, -30), el=44)

    # ---- HUSS 2: the hand goes up without a glance, and the ball lands in it -----------------------
    take.hips(104, 0, -0.30, STAND_Z)
    upper(take, 104, hips=(1, 0, 0), chest=(0, 6, 3), head=(-4, -6, 0), sr=(2, 0, 172), er=6, sl=(24, 0, -24), el=70)
    take.hips(HUSS2, 0, -0.84, STAND_Z)                        # the catch drives him down: that is the pump
    upper(take, HUSS2, hips=(-6, 0, 0), chest=(-26, 6, 4), head=(16, -6, 0), sr=(10, 0, 150), er=52, sl=(10, 0, -34), el=18)
    feet(take, HUSS2, stand_r, stand_l, yr=-12, yl=14)
    take.hips(108, 0, -0.90, STAND_Z)
    upper(take, 108, hips=(-7, 0, 0), chest=(-28, 4, 4), head=(18, -4, 0), sr=(14, 0, 138), er=66, sl=(8, 0, -36), el=12)

    # ---- the wind-up: ball to the hip, weight back, front foot unweighted ---------------------------
    take.hips(113, -0.18, -0.58, STAND_Z + 0.24)
    upper(take, 113, hips=(0, -10, 0), chest=(-10, -26, 0), head=(8, 30, 0), sr=(-18, 0, 24), er=96, sl=(60, 0, -30), el=30)
    feet(take, 113, stand_r, stand_l, yr=-12, yl=14)
    take.hips(116, -0.22, -0.50, STAND_Z + 0.28)
    upper(take, 116, hips=(0, -14, 0), chest=(-8, -34, 0), head=(8, 40, 0), sr=(-30, 0, 26), er=104, sl=(74, 0, -26), el=22)
    feet(take, 116, (0.88, 0.42, stand_r[2] - 0.20), stand_l, pr=-20, yr=-8, yl=14)

    # ---- HUSS 3: step and present. The finishing pose ---------------------------------------------
    pose_r, pose_l = (0.80, 0, stand_r[2] - 0.95), (stand_l[0], 0, stand_l[2])
    take.hips(HUSS3, 0.05, -0.92, STAND_Z - 0.44)
    upper(take, HUSS3, hips=(-4, 16, 0), chest=(-6, 30, 0), head=(-6, -44, 0), sr=(96, 0, 6), er=4, wr=(0, 0, 0), sl=(-36, 0, -58), el=122)
    feet(take, HUSS3, pose_r, pose_l, yr=-6, yl=34)
    take.hips(121, 0.05, -1.00, STAND_Z - 0.48)                # overshoot, then settle and hold
    upper(take, 121, hips=(-5, 17, 0), chest=(-8, 32, 0), head=(-4, -46, 0), sr=(99, 0, 6), er=2, sl=(-40, 0, -60), el=128)
    feet(take, 121, pose_r, pose_l, yr=-6, yl=34)
    take.hips(124, 0.05, -0.94, STAND_Z - 0.45)
    upper(take, 124, hips=(-4, 16, 0), chest=(-6, 30, 0), head=(-6, -44, 0), sr=(96, 0, 6), er=4, sl=(-36, 0, -58), el=122)
    feet(take, 124, pose_r, pose_l, yr=-6, yl=34)

    # ---- FINISH: a small hop back onto the mark, into the stance the game continues from -----------
    take.hips(127, 0.02, -0.38, STAND_Z * 0.5 - 0.10)
    upper(take, 127, hips=(-2, 6, 0), chest=(-12, 10, 0), head=(6, -14, 0), sr=(56, 0, 8), er=28, sl=(10, 0, -30), el=100)
    feet(take, 127, (0.64, 0.24, -0.60), (-0.70, 0.18, -0.14), pr=-14, pl=-10, yr=-3, yl=16)
    for frame, sink in ((130, -0.10), (LAST, 0.0)):
        take.hips(frame, 0, STANCE["hips_y"] + sink, 0)
        upper(take, frame, hips=(0, 0, 0), chest=STANCE["chest"], head=STANCE["head"], sr=STANCE["shoulder.R"], er=STANCE["elbow.R"],
              wr=(0, 0, 0), sl=STANCE["shoulder.L"], el=STANCE["elbow.L"], wl=(0, 0, 0))
        feet(take, frame, R, L)


def ball_path(take):
    # A hold switches on and off in one frame. On that frame the ball's own path is keyed at the
    # grip, so nothing jumps.
    def grip(frame):
        return take.where("grip.R", frame)

    # In the right hand until the pound.
    take.ball_hold(0, "R", 1)
    hand = grip(POUND_RELEASE)
    take.style("LINEAR")
    take.ball_at(POUND_RELEASE, hand.x, hand.y, hand.z)
    take.ball_hold(POUND_RELEASE, "R", 0)
    take.ball_at(POUND_FLOOR, hand.x + 0.02, huss_rig.BALL_RADIUS, hand.z - 0.04)
    hand = grip(POUND_CATCH)
    take.ball_at(POUND_CATCH, hand.x, hand.y, hand.z)
    take.ball_hold(POUND_CATCH, "R", 1)

    # Carried all the way into the floor. On IMPACT it is pinned under the hand; a frame later it
    # is gone, straight up and a little forward so it clears the head on the way.
    take.ball_at(IMPACT, *SLAM_SPOT)
    take.ball_hold(IMPACT + 1, "R", 0)
    take.style("BEZIER")
    take.ball_at(IMPACT + 1, SLAM_SPOT[0], 2.5, SLAM_SPOT[2] - 0.05)
    take.ball_at(81, 0.90, 8.2, SLAM_SPOT[2] + 0.10)
    take.ball_at(91, 1.05, 17.5, -2.10)                        # the top: far out of frame
    hand = grip(CATCH)
    take.ball_at(100, (1.05 + hand.x) / 2 + 0.05, 11.5, (-2.10 + hand.z) / 2 - 0.35)
    take.style("LINEAR")
    take.ball_at(CATCH, hand.x, hand.y, hand.z)
    take.ball_hold(CATCH, "R", 1)
    take.style("BEZIER")
    take.ball_spin(0, 0, 0, 0)
    take.ball_spin(IMPACT, -360, 0, 0)
    take.ball_spin(CATCH, -1900, 0, 0)
    take.ball_spin(LAST, -1900, 0, 0)


def events(take):
    for name, frame in (("pound", POUND_FLOOR), ("hop", HOP_OFF), ("land", HOP_LAND), ("takeoff", TOE_OFF), ("apex", APEX),
                        ("whip", WHIP), ("impact", IMPACT), ("catch", CATCH), ("stomp", HUSS3), ("huss1", HUSS1), ("huss2", HUSS2), ("huss3", HUSS3)):
        take.event(name, frame)


def held_frames():
    """Frames on which the right hand holds the ball."""
    return [f for f in range(0, LAST + 1) if f < POUND_RELEASE or POUND_CATCH <= f <= IMPACT or f >= CATCH]


def check(take):
    """Numbers a picture cannot give. Returns lines of text; anything starting with ! is a fault."""
    out = []
    low = min(((take.where("grip.R", f).y, f) for f in held_frames()), key=lambda item: item[0])
    out.append("%s lowest held ball centre: %.2f at frame %d (floor contact is %.2f)" % ("!" if low[0] < huss_rig.BALL_RADIUS - 0.01 else " ", low[0], low[1], huss_rig.BALL_RADIUS))
    for name, bone in (("right", "RightFoot"), ("left", "LeftFoot")):
        for a, b in ((0, HOP_OFF - 1), (HOP_LAND, ARM_FREE - 1), (IMPACT, 84), (HUSS1, 112), (HUSS3, 124)):
            start = take.where(bone, a)
            drift = max((take.where(bone, f) - start).length for f in range(a, b + 1))
            out.append("%s %s ankle drift, frames %d-%d: %.3f" % ("!" if drift > 0.07 else " ", name, a, b, drift))
    for f in range(0, LAST + 1):
        for bone in ("RightFoot", "LeftFoot", "RightHand", "LeftHand"):
            tip = take.where(bone, f, tail=True)
            if tip.y < -0.06:
                out.append("! frame %d: %s is %.2f below the floor" % (f, bone, -tip.y))
    return out
