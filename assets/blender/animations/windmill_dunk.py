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
    55 -  69   DROP     feet first; "the hammer": the ball rises over the head as the body falls away
    69 -  77   SMASH    eight frames from behind the head to the floor: one accelerating arc
    77         IMPACT   feet, body and ball arrive together; the ball leaves straight up
    77 -  92   RECOIL   hold low with the head down, skid back to the start mark, look up, rise
    91         HUSS 1   the flex
    103        HUSS 2   a hand goes up without a glance and the ball lands in it
    114        HUSS 3   step and present the ball to the crowd: the finishing pose, held to 126
    126 - 132  FINISH   a reset hop into the HUSS stance, so play resumes without a pop
"""
import importlib
import math

import bpy
from mathutils import Matrix, Quaternion, Vector

import huss_anim
import huss_review
import huss_rig
import huss_scene

NAME = "WindmillDunk"
FPS = 30
LAST = 132

# Timeline (frames).
POUND_RELEASE, POUND_FLOOR, POUND_CATCH = 4, 6, 9
HOP_OFF, HOP_LAND, LOADED = 13, 20, 22
ARM_FREE = 25                          # the ball arm leaves IK here and swings from the shoulder
TOE_OFF = 28
APEX = 50
DROP_CUT = 62                          # the camera cuts to the floor in front of him as he starts down
WAVE_CUT = 86                          # and to the crowd as he lifts his eyes to it, just before the wave reaches the front row
WHIP = 69                              # the smash starts here: the ball arm goes to IK and is driven into the floor
CRUNCH = 71                            # the torso has snapped forward; the arm is still coming
TOUCHDOWN, IMPACT = 75, 77
HOLD = 78                              # one frozen frame on the impact
# The three beats sit a little earlier than the shared 0.7 / 0.8 / 0.9 of a move's length, so that
# the last one, the finishing pose, can be held before control comes back.
HUSS1, HUSS2, HUSS3 = 91, 103, 114
CATCH = 102                            # the ball lands in the raised hand one frame before the pump
POSE_END = 126                         # the finishing pose is held until here
FOOT_X = 0.4979

# The jump. The pelvis follows a real ballistic path: constant drift forward, and a height that is
# a parabola on the way up and a steeper one on the way down. At human scale a stud is about 28 cm,
# which makes real gravity about 35 studs/s2: this jump uses 30 up and 47 down, so it hangs a
# little and comes down hard, but it never floats. It is keyed on every frame (see body()).
AIR_Y0, AIR_Z0 = 0.26, 1.40            # pelvis offset at toe-off
AIR_TOP, AIR_TOP_Y = 54, 11.41         # frame and height of the top of the jump
TOUCHDOWN_Y = -0.15                    # pelvis offset as the feet reach the floor
# Frames from the top to the floor, chosen so that the fall passes exactly through the touchdown.
AIR_FALL = (TOUCHDOWN - AIR_TOP) / math.sqrt(1 - TOUCHDOWN_Y / AIR_TOP_Y)
AIR_Z1 = 0.30                          # pelvis z at touchdown: back on the start mark

SMASH_POWER = 1.7                      # how late the arm's speed arrives: 1 = even, 2 = nearly all at the end
BOUNCE_TOP = 15.5                      # how high the ball goes off the floor: out of the frame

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
    cameras(take)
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

    # ---- CALL: one pound dribble. Up, then DOWN hard: the ball covers the drop in two frames ------
    take.hips(2, 0, -0.02, 0.05)                               # lift: the ball comes up before it goes down
    upper(take, 2, chest=(-5, -8, 0), head=(4, 8, 0), sl=(26, 0, -34), el=64)
    ball_hand(take, 2, (1.72, 3.20, -1.55))
    take.hips(POUND_RELEASE, 0.04, -0.30, 0)
    upper(take, POUND_RELEASE, chest=(-24, 5, 0), head=(20, -5, 0), sl=(24, 0, -46), el=56)
    ball_hand(take, POUND_RELEASE, (1.76, 2.55, -1.44))
    take.hips(POUND_FLOOR, 0.05, -0.52, -0.04)                 # the body follows the ball down
    upper(take, POUND_FLOOR, chest=(-33, 6, 0), head=(29, -6, 0), sl=(22, 0, -48), el=54)
    ball_hand(take, POUND_FLOOR, (1.78, 1.30, -1.38))          # follow through: the hand chases the ball
    take.hips(POUND_CATCH, 0, -0.36, -0.12)
    upper(take, POUND_CATCH, chest=(-24, 0, 0), head=(22, 0, 0), sl=(28, 0, -40), el=58)
    ball_hand(take, POUND_CATCH, (1.74, 1.85, -1.42))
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

    # ---- LAUNCH: the crouch holds and deepens, then four frames of accelerating push. The pelvis
    # leaves the floor at the speed the flight starts with; anything else reads as a float.
    take.hips(24, 0, -1.27, 1.50)
    upper(take, 24, hips=(-9, 0, 0), chest=(-48, 4, 0), head=(46, -4, 0), sl=(-62, 0, -22), el=14)
    ball_hand(take, 24, (1.40, 1.02, 1.25), (0.05, -1, 0.15))  # the ball swings back past the knee as he sinks
    feet(take, 24, wide_r, wide_l, yr=-14, yl=10)
    take.hips(ARM_FREE, 0, -1.19, 1.49)
    upper(take, ARM_FREE, hips=(-8, 0, 0), chest=(-44, 2, 0), head=(42, -2, 0), sl=(-30, 0, -20), el=22)
    ball_hand(take, ARM_FREE, (1.58, 1.12, 1.62), (0.05, -1, 0.25))
    take.match_fk(ARM_FREE, "arm.R")                           # from here the arm swings from the shoulder
    take.ik(ARM_FREE + 1, "arm.R", 0)
    take.hips(26, 0, -0.98, 1.47)
    upper(take, 26, hips=(-6, 0, 0), chest=(-34, 0, 0), head=(32, 0, 0), sl=(30, 0, -16), el=36)
    feet(take, 26, wide_r, wide_l, pr=-6, pl=-6, yr=-14, yl=10)
    take.hips(27, 0, -0.50, 1.44)
    upper(take, 27, hips=(-2, 0, 0), chest=(-20, -4, 0), head=(18, 2, 0), sr=(-4, 0, 8), er=18, wr=(0, 0, 0), sl=(96, 0, -16), el=30)
    feet(take, 27, wide_r, wide_l, pr=-24, pl=-24, yr=-14, yl=10)
    take.hips(TOE_OFF, 0, AIR_Y0, AIR_Z0)
    upper(take, TOE_OFF, hips=(2, 0, 0), chest=(-8, -8, 0), head=(6, 6, 0), sr=(-22, 0, 10), er=12, wr=(0, 0, 0), sl=(146, 0, -16), el=22)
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

    # ---- THE DROP: feet first, and "the hammer": the ball comes up from behind the head until the
    # arm is straight above it, the highest it gets, while the body is already falling away
    # underneath. Seen from in front (where the crowd is, and where the camera now is) a ball
    # behind the head is hidden by the body; a ball over the head is the whole picture. Everyone
    # can see what is coming. The body keeps arching (it never freezes) and the legs reach for the floor.
    # The free arm goes the other way: as the ball goes up it comes down to point at the spot, so the
    # two arms are never doing the same thing (both up was a cheer, not a wind-up).
    fly(60, hips=(2, 0, 0), chest=(32, -34, 0), head=(-34, 18, 0), sr=(-224, 0, 12), er=98, sl=(84, 0, -30), el=10)
    legs_fk(take, 60, (-44, 0, 6), 100, -24, (-12, 0, -6), 80, -24)
    upper(take, 63, sr=(-219, 0, 13), er=62)
    fly(65, hips=(0, 0, 0), chest=(34, -32, 0), head=(-36, 16, 0), sr=(-214, 0, 14), er=36, sl=(72, 0, -30), el=14)
    legs_fk(take, 65, (-24, 0, 6), 66, -34, (8, 0, -6), 56, -34)
    fly(WHIP, hips=(-2, 0, 0), chest=(24, -20, 0), head=(-34, 10, 0), sr=(-207, 0, 12), er=14, sl=(46, 0, -34), el=16)
    legs_fk(take, WHIP, (-8, 0, 7), 44, -40, (20, 0, -7), 42, -40)

    # ---- THE SMASH: eight frames from behind the head to the floor. The torso goes first (these
    # keys); the ball arm follows it and is written afterwards, frame by frame, by smash_arc() -------
    fly(CRUNCH, hips=(-8, 0, 0), chest=(-10, 4, 0), head=(-12, -2, 0), sl=(12, 0, -44), el=20)
    legs_fk(take, CRUNCH, (12, 0, 9), 30, -34, (28, 0, -9), 34, -34)
    fly(73, hips=(-12, 0, 0), chest=(-26, 12, 0), head=(6, -8, 0), sl=(-20, 0, -52), el=18)
    legs_fk(take, 73, (26, 0, 12), 28, -24, (34, 0, -12), 34, -24)

    # A three-point landing: right foot flat in front, left knee down behind, right hand on the ball.
    # The right foot stays exactly here until the last pose: a planted foot never slides.
    lunge_l = (-0.80, 0, 1.50)
    feet(take, TOUCHDOWN, stand_r, (lunge_l[0], 0.10, lunge_l[2]), pr=-14, pl=-38, yr=-12, yl=8)
    take.hips(TOUCHDOWN, 0.04, TOUCHDOWN_Y, AIR_Z1)
    upper(take, TOUCHDOWN, hips=(-13, 0, 0), chest=(-30, 12, 0), head=(12, -8, 0), sl=(-58, 0, -44), el=16)
    take.pole(TOUCHDOWN, "pole_knee.L", -1.1, 0.4, -1.6)       # the back knee points at the floor in front of it
    # The pelvis is keyed on every frame of the flight. Between pose keys a spline only approximates
    # a parabola, and the difference showed: a fall that held one speed and then lunged at the floor.
    for frame in range(TOE_OFF + 1, TOUCHDOWN):
        take.hips(frame, 0, *air(frame))
    take.hips(76, 0.05, -0.87, 0.26)                           # the legs take the fall: two frames, slowing

    # IMPACT: feet, body and ball arrive together. A straight arm pins the ball to the floor well
    # out in front: one line from the back foot to the ball.
    feet(take, IMPACT, stand_r, lunge_l, pl=-62, yr=-12, yl=8)
    take.hips(IMPACT, 0.06, -1.22, 0.22)
    upper(take, IMPACT, hips=(-16, 4, 0), chest=(-32, 8, 0), head=(2, -6, 0), sl=(-78, 0, -40), el=14)
    ball_hand(take, IMPACT, SLAM_SPOT, (0, -0.72, -0.69))
    take.pole(IMPACT, "pole_elbow.R", 2.4, 2.4, 1.0)
    # The feet reach for the floor on IK from frame 74, starting from where FK has them. This has
    # to come after the pelvis is keyed through the landing, or frame 74 is matched to a body that
    # is not there yet (it was: the feet froze for a frame, then snapped).
    for limb in ("leg.R", "leg.L"):
        take.match_ik(74, limb)
        take.ik(74, limb, 1)
    smash_arc(take)

    # HOLD one frame. Nothing moves: the hit has to register before the body is allowed to give.
    feet(take, HOLD, stand_r, lunge_l, pl=-62, yr=-12, yl=8)
    take.hips(HOLD, 0.06, -1.22, 0.22)
    upper(take, HOLD, hips=(-16, 4, 0), chest=(-32, 8, 0), head=(2, -6, 0), sl=(-78, 0, -40), el=14)
    ball_hand(take, HOLD, SLAM_SPOT, (0, -0.72, -0.69))
    take.pole(HOLD, "pole_elbow.R", 2.4, 2.4, 1.0)
    take.hips(80, 0.06, -1.44, 0.16)                           # then the landing sinks in: the body folds over the arm
    upper(take, 80, hips=(-20, 4, 0), chest=(-48, 8, 0), head=(-10, -4, 0), sl=(-88, 0, -38), el=12)
    fist = (SLAM_SPOT[0], 0.34, SLAM_SPOT[2] + 0.45)           # the ball is gone: the fist stays down
    take.hand(80, "R", *fist)
    feet(take, 80, stand_r, lunge_l, pl=-66, yr=-12, yl=8)

    # ---- RECOIL: hold low with the head down; the head comes up; then he stands -------------------
    take.hips(82, 0.05, -1.40, 0.17)
    upper(take, 82, hips=(-19, 4, 0), chest=(-47, 6, 0), head=(-6, -4, 0), sl=(-80, 0, -40), el=14)
    take.hand(82, "R", *fist)
    feet(take, 82, stand_r, lunge_l, pl=-64, yr=-12, yl=8)
    take.hips(84, 0.04, -1.30, 0.12)                           # eyes first
    upper(take, 84, hips=(-16, 2, 0), chest=(-42, 4, 0), head=(46, 0, 0), sl=(-58, 0, -42), el=18)
    take.hand(84, "R", *fist)
    feet(take, 84, stand_r, lunge_l, pl=-60, yr=-12, yl=8)
    take.match_fk(84, "arm.R")
    take.ik(85, "arm.R", 0)
    take.hips(86, 0.0, -0.90, STAND_Z + 0.12)                  # pushing up off the front leg; the back foot comes through
    upper(take, 86, hips=(-8, 0, 0), chest=(-22, 0, 0), head=(26, 0, 0), sr=(24, 0, 34), er=66, sl=(4, 0, -42), el=52)
    feet(take, 86, stand_r, (-0.90, 0.36, 0.55), pl=-34, yr=-12, yl=10)
    take.pole(86, "pole_knee.L", -FOOT_X, 1.272, -3.0)
    take.hips(89, 0, -0.30, STAND_Z)                           # tall: breath in
    upper(take, 89, hips=(2, 0, 0), chest=(5, 0, 0), head=(-6, 0, 0), sr=(20, 0, 62), er=112, sl=(20, 0, -62), el=112)
    feet(take, 89, stand_r, stand_l, yr=-12, yl=14)

    # ---- HUSS 1: the flex ------------------------------------------------------------------------
    take.hips(HUSS1, 0, -0.80, STAND_Z)
    upper(take, HUSS1, hips=(-6, 0, 0), chest=(-30, 0, 0), head=(16, 0, 0), sr=(8, 0, 36), er=14, sl=(8, 0, -36), el=14)
    feet(take, HUSS1, stand_r, stand_l, yr=-12, yl=14)
    take.hips(HUSS1 + 2, 0, -0.86, STAND_Z)                    # overshoot
    upper(take, HUSS1 + 2, hips=(-7, 0, 0), chest=(-33, 0, 0), head=(18, 0, 0), sr=(6, 0, 38), er=8, sl=(6, 0, -38), el=8)
    take.hips(97, 0, -0.52, STAND_Z)
    upper(take, 97, hips=(-2, 0, 0), chest=(-14, 3, 0), head=(6, -3, 0), sr=(30, 0, 70), er=60, sl=(18, 0, -30), el=44)

    # ---- HUSS 2: the hand goes up without a glance, and the ball lands in it -----------------------
    take.hips(CATCH - 1, 0, -0.30, STAND_Z)
    upper(take, CATCH - 1, hips=(1, 0, 0), chest=(0, 6, 3), head=(-4, -6, 0), sr=(2, 0, 172), er=6, sl=(24, 0, -24), el=70)
    take.hips(HUSS2, 0, -0.62, STAND_Z)                        # the catch drives him down: that is the pump
    upper(take, HUSS2, hips=(-4, 0, 0), chest=(-16, 6, 4), head=(10, -6, 0), sr=(6, 0, 164), er=24, sl=(14, 0, -30), el=40)
    feet(take, HUSS2, stand_r, stand_l, yr=-12, yl=14)
    take.hips(HUSS2 + 2, 0, -0.92, STAND_Z)
    upper(take, HUSS2 + 2, hips=(-7, 0, 0), chest=(-28, 5, 4), head=(18, -5, 0), sr=(12, 0, 144), er=62, sl=(8, 0, -36), el=14)
    take.hips(HUSS2 + 4, 0, -0.84, STAND_Z)
    upper(take, HUSS2 + 4, hips=(-6, 0, 0), chest=(-25, 2, 3), head=(16, -2, 0), sr=(12, 0, 136), er=70, sl=(10, 0, -34), el=18)

    # ---- the wind-up: ball to the hip, weight back, front foot unweighted ---------------------------
    take.hips(110, -0.20, -0.56, STAND_Z + 0.26)
    upper(take, 110, hips=(0, -12, 0), chest=(-10, -30, 0), head=(8, 36, 0), sr=(-24, 0, 25), er=100, sl=(66, 0, -28), el=26)
    feet(take, 110, stand_r, stand_l, yr=-12, yl=14)
    take.hips(112, -0.22, -0.50, STAND_Z + 0.28)
    upper(take, 112, hips=(0, -14, 0), chest=(-8, -34, 0), head=(8, 40, 0), sr=(-30, 0, 26), er=104, sl=(74, 0, -26), el=22)
    feet(take, 112, (0.88, 0.42, stand_r[2] - 0.20), stand_l, pr=-20, yr=-8, yl=14)

    # ---- HUSS 3: step and present. The finishing pose, and it is HELD ------------------------------
    pose_r, pose_l = (0.80, 0, stand_r[2] - 0.95), (stand_l[0], 0, stand_l[2])

    def present(frame, sink=0.0, push=0.0):
        take.hips(frame, 0.05, -0.92 - sink, STAND_Z - 0.44 - push * 0.4)
        upper(take, frame, hips=(-4 - sink * 12, 16, 0), chest=(-6 - sink * 20, 30 + push * 20, 0), head=(-6, -44 - push * 20, 0),
              sr=(96 + push * 30, 0, 6), er=4, wr=(0, 0, 0), sl=(-36 - push * 40, 0, -58), el=122 + push * 60)
        feet(take, frame, pose_r, pose_l, yr=-6, yl=34)

    present(HUSS3)
    present(HUSS3 + 2, sink=0.08, push=0.1)                    # overshoot
    present(HUSS3 + 5)                                         # settle
    present(POSE_END, sink=0.02)                               # a moving hold: breathing, not frozen

    # ---- FINISH: a small hop back onto the mark, into the stance the game continues from -----------
    take.hips(POSE_END + 3, 0.02, -0.38, STAND_Z * 0.5 - 0.10)
    upper(take, POSE_END + 3, hips=(-2, 6, 0), chest=(-12, 10, 0), head=(6, -14, 0), sr=(56, 0, 8), er=28, sl=(10, 0, -30), el=100)
    feet(take, POSE_END + 3, (0.64, 0.24, -0.60), (-0.70, 0.18, -0.14), pr=-14, pl=-10, yr=-3, yl=16)
    for frame, sink in ((LAST - 1, -0.08), (LAST, 0.0)):
        take.hips(frame, 0, STANCE["hips_y"] + sink, 0)
        upper(take, frame, hips=(0, 0, 0), chest=STANCE["chest"], head=STANCE["head"], sr=STANCE["shoulder.R"], er=STANCE["elbow.R"],
              wr=(0, 0, 0), sl=STANCE["shoulder.L"], el=STANCE["elbow.L"], wl=(0, 0, 0))
        feet(take, frame, R, L)


def _smooth(a, b, x):
    t = min(1.0, max(0.0, (x - a) / (b - a)))
    return t * t * (3 - 2 * t)


def _rx(degrees):
    """A rotation about X, the performer's right, as a 3x3 in Roblox axes."""
    return Matrix.Rotation(math.radians(degrees), 3, "X")


def smash_arc(take):
    """The ball arm from WHIP to IMPACT: one arc around the shoulder, on IK, keyed on every frame.

    It was first keyed as poses (FK to 71, then three IK keys). Measured, the wrist reached
    shoulder height by 71, rose again for three frames while the body fell away under it, and
    only then went down: two swings where there has to be one. So it is written relative to the
    shoulder, which is itself falling and being thrown forward by the torso, and its speed can
    only grow. Call it after everything upstream of the shoulder is keyed.

    Angles are in the body's side view: 0 = straight up from the shoulder, 90 = straight ahead.
    """
    frames = range(WHIP, IMPACT + 1)
    shoulder = {frame: take.where("RightUpperArm", frame) for frame in frames}

    # Where FK leaves the arm at WHIP...
    take.match_fk(WHIP - 1, "arm.R")                           # pins the FK pose leading up to the switch
    take.set_frame(WHIP)
    hand = take.pb["RightHand"]
    turn0 = huss_rig.RBX_FROM_BL @ (hand.matrix @ hand.bone.matrix_local.inverted()).to_3x3() @ huss_rig.BL_FROM_RBX
    wrist0 = take.where("RightHand", WHIP)
    # ...and where the ball has to be pinned (the same hand the IMPACT key in body() asks for).
    fingers1 = Vector((0, -0.72, -0.69)).normalized()
    turn1 = Vector((0, -1, 0)).rotation_difference(fingers1).to_matrix()
    wrist1 = Vector(SLAM_SPOT) - turn1 @ GRIP_FROM_WRIST

    def side_view(v):
        return math.degrees(math.atan2(-v.z, v.y)), math.hypot(v.y, v.z)

    a, b = wrist0 - shoulder[WHIP], wrist1 - shoulder[IMPACT]
    (angle0, radius0), (angle1, radius1) = side_view(a), side_view(b)
    hand0, hand1 = side_view(turn0 @ Vector((0, -1, 0)))[0], side_view(fingers1)[0]
    # Whatever the FK hand has that is not a turn about X is faded out over the first half.
    extra = (_rx(180 - hand0).inverted() @ turn0).to_quaternion()

    take.match_ik(WHIP, "arm.R")
    take.ik(WHIP, "arm.R", 1)
    for frame in frames:
        u = (frame - WHIP) / (IMPACT - WHIP)
        angle = angle0 + (angle1 - angle0) * u ** SMASH_POWER   # slow out of the cock, fastest at the floor
        radius = radius0 + (radius1 - radius0) * _smooth(0.25, 1.0, u)      # the elbow opens late
        wrist = shoulder[frame] + Vector((a.x + (b.x - a.x) * u, radius * math.cos(math.radians(angle)), -radius * math.sin(math.radians(angle))))
        # The hand and the ball trail the arm and snap through at the very end.
        fingers = hand0 + (hand1 - hand0) * u ** (SMASH_POWER + 0.8)
        turn = _rx(180 - fingers) @ extra.slerp(Quaternion(), min(1.0, u * 2)).to_matrix()
        if 0 < u < 1:                                           # the ends are already keyed
            take.hand(frame, "R", wrist.x, wrist.y, wrist.z, matrix=turn)
        # The elbow leads the wrist round the arc (that is what makes it a whip) and flares out to
        # the performer's right; by the floor it is all flare, which is what the landing holds.
        if u < 1:
            chord = (wrist - shoulder[frame]).normalized()
            lead = Vector((0, -math.sin(math.radians(angle)), -math.cos(math.radians(angle)))) * (1 - 0.9 * u) + Vector((1.4, 0, 0))
            lead -= chord * lead.dot(chord)
            aim = (shoulder[frame] + wrist) / 2 + lead.normalized() * 2.2
            take.pole(frame, "pole_elbow.R", aim.x, aim.y, aim.z)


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
    take.ball_at(HOLD, *SLAM_SPOT)
    take.ball_hold(HOLD + 1, "R", 0)
    # The bounce is one parabola from the floor to the hand, keyed on every frame: one gravity up
    # and down, an even drift sideways. It reads as something thrown, not carried, and it arrives
    # in the hand at full speed (eased keys made it slow down in mid-air to be caught).
    start, hand = Vector(SLAM_SPOT), grip(CATCH)
    span = CATCH - HOLD
    rise, fall = BOUNCE_TOP - start.y, BOUNCE_TOP - hand.y
    top = span * math.sqrt(rise) / (math.sqrt(rise) + math.sqrt(fall))     # frames from the floor to the top
    take.style("LINEAR")
    for frame in range(HOLD + 1, CATCH + 1):
        t = frame - HOLD
        take.ball_at(frame, start.x + (hand.x - start.x) * t / span, BOUNCE_TOP - rise * ((t - top) / top) ** 2,
                     start.z + (hand.z - start.z) * t / span)
    take.ball_hold(CATCH, "R", 1)
    take.style("BEZIER")
    take.ball_spin(0, 0, 0, 0)
    take.ball_spin(IMPACT, -360, 0, 0)
    take.ball_spin(CATCH, -1900, 0, 0)
    take.ball_spin(LAST, -1900, 0, 0)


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


def cameras(take):
    """Five shots. Positions are in root space: x = the performer's right, y = up, z = behind them.
    Every shot is designed for what that part of the move has to show.

    The game letterboxes a show-off: about a tenth of the picture is hidden at the top and again at
    the bottom, and the move's title sits under the top bar for the first second and a half. So
    whatever matters stays inside the middle three quarters of the height (huss_review.film draws
    the bars), and the first shot keeps his head below the title."""
    # 1. THE CALL: low on the ball side, pushing in. He hops away from the lens to load.
    take.shot("call", 0)
    take.cam("call", 0, (4.8, 1.5, -8.6), (0.3, 3.5, -0.3), fov=56)
    take.cam("call", 12, (4.4, 1.4, -8.0), (0.3, 3.3, 0.0), fov=55)
    take.cam("call", LOADED, (4.0, 1.2, -7.2), (0.2, 2.7, 0.9), fov=52)
    take.cam("call", TOE_OFF - 1, (3.9, 1.1, -7.0), (0.2, 3.6, 1.0), fov=52)

    # 2. THE FLIGHT: square on his right and craning up with him, so the windmill is a full circle
    # in profile and "the bow" at the top is a clean silhouette (from below and in front, which is
    # where this shot used to end up, the arch was foreshortened into a lump).
    take.shot("flight", TOE_OFF)
    eye = {TOE_OFF: (9.5, 2.0, -1.8), 38: (10.2, 6.0, -1.2), 44: (10.8, 8.6, -0.8), APEX: (11.0, 10.2, -0.5), DROP_CUT - 1: (10.6, 9.6, -0.6)}
    lead = {TOE_OFF: 1.0, 38: 0.5, APEX: -0.2, DROP_CUT - 1: -0.4}
    fov = {TOE_OFF: 54, 38: 46, APEX: 40, DROP_CUT - 1: 40}
    for frame in list(range(TOE_OFF, DROP_CUT - 1, 2)) + [DROP_CUT - 1]:
        chest = take.where("UpperTorso", frame)
        take.cam("flight", frame, _along(eye, frame), (chest.x * 0.5, chest.y + _along(lead, frame), chest.z - 0.3), fov=_along(fov, frame))

    # 3. THE DROP: a cut to the floor in front of him as he starts down. He falls at the lens with
    # the ball cocked over his head, and the ball is driven into the floor a few studs from it.
    # The lens opens as he comes, so he stays the same size while the world behind him rushes away.
    # It never goes below a stud and a half: effects that knock the camera must not put it in the floor.
    # It drifts to his right as he comes down: from straight in front the ball lands between the
    # lens and his body and hides the landing; from a little to the side the landing is a line
    # from his back foot, through the straight arm, to the ball.
    take.shot("drop", DROP_CUT)
    eye = {DROP_CUT: (2.6, 1.5, -9.8), 70: (3.2, 1.5, -9.4), IMPACT: (4.8, 1.6, -8.4), 81: (4.9, 1.6, -8.2), WAVE_CUT - 1: (4.7, 1.6, -7.9)}
    # Tucked up he is small and the lens is long; as the legs reach down and the ball goes up over
    # his head he is eight studs from sole to ball, and the lens opens to hold all of it.
    # The aim rides above the waist (which is what "UpperTorso" gives): with the arm up, the middle
    # of the figure, sole to ball, is half a stud above it.
    lead = {DROP_CUT: 0.4, 66: 0.5, WHIP: 0.7, 72: 0.6, 74: 0.4}
    fov = {DROP_CUT: 28, 66: 32, WHIP: 50, 71: 54, 73: 55, IMPACT: 58, 81: 54}
    for frame in range(DROP_CUT, TOUCHDOWN):
        chest = take.where("UpperTorso", frame)
        take.cam("drop", frame, _along(eye, frame), (chest.x * 0.5 + 0.2, chest.y + _along(lead, frame), chest.z), fov=_along(fov, frame))
    # From touchdown the lens is on the ball.
    take.cam("drop", TOUCHDOWN, _along(eye, TOUCHDOWN), (0.7, 2.9, -2.5), fov=_along(fov, TOUCHDOWN))
    take.cam("drop", IMPACT, eye[IMPACT], (0.6, 1.5, -2.6), fov=58)
    take.cam("drop", HOLD, eye[IMPACT], (0.6, 1.5, -2.6), fov=58)
    take.cam("drop", 81, eye[81], (0.5, 1.7, -2.2), fov=54)
    # He holds, then his eyes come up: the shot stays for that, and cuts to what he is looking at.
    take.cam("drop", WAVE_CUT - 1, eye[WAVE_CUT - 1], (0.4, 1.9, -1.6), fov=50)

    # 4. THE WAVE: this one belongs to the crowd. The lens is on the stage at his left shoulder,
    # looking out at them as the shockwave arrives and the rows go off one after another. He is down
    # in the crater, below the frame; then he stands up into its right-hand side, and the hand that
    # goes up for the blind catch is the top of the picture. (It used to sit seven studs behind and
    # above him, which showed all of that as a row of dots.)
    take.shot("wave", WAVE_CUT)
    take.cam("wave", WAVE_CUT, (-4.6, 3.4, 4.0), (2.2, 6.2, -14.0), fov=60)
    take.cam("wave", 105, (-4.2, 3.9, 4.6), (2.0, 6.6, -14.0), fov=56)

    # 5. THE TABLEAU: from among the front of the crowd on his left. The last pose is a lunge, and
    # a lunge reads in profile: him on one side presenting the ball, the crowd answering on the other.
    take.shot("tableau", 106)
    # High enough to see over the heads of anyone standing between the lens and the stage. It
    # pushes in on the pose and then holds: the game glides back to the player's camera afterwards.
    take.cam("tableau", 106, (-12.4, 6.4, -8.4), (0.0, 2.6, -6.4), fov=54)
    take.cam("tableau", HUSS3, (-10.6, 5.4, -7.3), (0.0, 2.7, -5.3), fov=48)
    take.cam("tableau", LAST, (-10.0, 5.0, -6.9), (0.0, 2.7, -5.0), fov=45)


def events(take):
    for name, frame in (("pound", POUND_FLOOR), ("hop", HOP_OFF), ("land", HOP_LAND), ("takeoff", TOE_OFF), ("rise", TOE_OFF + 2), ("apex", APEX),
                        ("whip", WHIP), ("impact", IMPACT), ("catch", CATCH), ("stomp", HUSS3), ("huss1", HUSS1), ("huss2", HUSS2), ("huss3", HUSS3)):
        take.event(name, frame)


def held_frames():
    """Frames on which the right hand holds the ball."""
    return [f for f in range(0, LAST + 1) if f < POUND_RELEASE or POUND_CATCH <= f <= HOLD or f >= CATCH]


def check(take):
    """Numbers a picture cannot give. Returns lines of text; anything starting with ! is a fault."""
    out = []
    low = min(((take.where("grip.R", f).y, f) for f in held_frames()), key=lambda item: item[0])
    out.append("%s lowest held ball centre: %.2f at frame %d (floor contact is %.2f)" % ("!" if low[0] < huss_rig.BALL_RADIUS - 0.01 else " ", low[0], low[1], huss_rig.BALL_RADIUS))
    for name, bone in (("right", "RightFoot"), ("left", "LeftFoot")):
        for a, b in ((0, HOP_OFF - 1), (HOP_LAND, ARM_FREE), (IMPACT, 84), (HUSS1, 109), (HUSS3, POSE_END)):
            start = take.where(bone, a)
            drift = max((take.where(bone, f) - start).length for f in range(a, b + 1))
            out.append("%s %s ankle drift, frames %d-%d: %.3f" % ("!" if drift > 0.07 else " ", name, a, b, drift))
    for f in range(0, LAST + 1):
        for bone in ("RightFoot", "LeftFoot", "RightHand", "LeftHand"):
            tip = take.where(bone, f, tail=True)
            if tip.y < -0.06:
                out.append("! frame %d: %s is %.2f below the floor" % (f, bone, -tip.y))
    # Something fast that stops for one frame and goes again is a hitch, unless it was meant: the
    # frozen frame on the impact is, and so is the ball meeting the floor.
    meant = {HOLD, HOLD - 1, POUND_FLOOR, POUND_FLOOR + 1}
    for name, rows in huss_review.trails(["Ball", "RightHand", "LeftHand", "LowerTorso", "RightFoot", "LeftFoot", "Head"], 0, LAST).items():
        for frame, before, speed, after in huss_review.stalls(rows):
            if frame not in meant:
                out.append("! frame %d: %s stalls (%d, %d, %d studs/s)" % (frame, name, before, speed, after))
    return out
