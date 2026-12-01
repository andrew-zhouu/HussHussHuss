"""PROTO BALL: a prototype, not a move. It proves a ball that changes size inside a clip
(Take.ball_size) and a performer hanging from and standing on a big ball with exact contacts on any
avatar (Take.ball_under). It plays in the animation lab only (lab/client/Lab.luau: `proto ProtoBall`);
its clip is written to the lab's own folder (CLIP_DIR), never to the game's Clips.

    blender --background --python tools/blender/make.py -- proto_ball --no-blend --no-fbx

About 6.7 seconds at 30 fps (frames 0..200), no camera.

    0   -  6    STANCE       the HUSS stance, ball in the right hand
    6   -  36   PRESS        both hands press it overhead; it grows from 1 x to 3 x (18-34) and
                             rolls onto the right palm (30-36)
    36  -  81   HANG         it rises 6 studs and he hangs under it by the right hand, turning
                             slowly to his left about that hand (the ball's lowest point is in it)
    81  -  96   CLIMB        up and over the front; the hand lets go (84-90), the feet take it (90-96)
    96  -  126  ON TOP       standing on it, its centre 9 studs up, a small wobble
    126 -  130  DROP         ball and rider to the floor in 4 frames
    130 -  155  BOUNCES      two bounces with him riding (the ball's bottom 5 and 3 studs up at the
                             apexes), a deep squat on each landing, tall at each apex: every frame
                             from a parabola. The ball drifts forward 3.5 studs.
    155 -  176  STEP OFF     he jumps back onto the mark; the ball shrinks to 1 x on the floor, rolls
                             to him and hops into his right hand
    176 -  200  STANCE

The contacts
    Held (PRESS, HANG): Take.ball_hold + a grip keyed every frame so the ball's centre is where the
    palm needs it for its size (proto_turn.grip_to). The game puts the ball at the hand's real
    position, hand-space offset x rig.scale, and its radius is 0.75 x rig.scale x size.
    Ridden (ON TOP, DROP, BOUNCES): Take.ball_under(frame, 1). In the game the ball's top is put under
    his real soles on every frame. The feet are keyed on the ball's surface here, so the clip's own
    ball path agrees with them.
"""
import importlib
import math

import bpy
from mathutils import Matrix, Quaternion, Vector

import huss_anim
import huss_rig
import proto_turn as P

NAME = "ProtoBall"
FPS = 30
LAST = 200
CLIP_DIR = "lab/client/Clips"

R0 = huss_rig.BALL_RADIUS
BIG = 3.0
FOOT_X = P.FOOT_X
STAND_Y = P.PELVIS_REST.y + P.STANCE["hips_y"]       # pelvis height in the stance
PALM = 0.1316 + 0.3158 / 2                           # wrist pivot to the flat of the hand

# Timeline
PRESS0, ARMS_UP, GROW0, GROW1, ROLL0, PRESS1 = 6, 18, 18, 34, 30, 36
RISE1, HANG1 = 66, 81
LET_GO0, LET_GO1, FEET0, TOP = 84, 90, 90, 96
DROP0, L1, T1, T2 = 126, 130, 14, 11
L2 = L1 + T1
L3 = L2 + T2
STEP_OFF, HOME_LAND, ROLL1, CATCH = 158, 168, 170, 176
APEX1, APEX2 = 5.0, 3.0                # the ball's bottom above the floor at each apex
TOP_CENTRE_Y = 9.0
RISE = 6.0
HANG_TURN = 90.0
FEET_HALF = 0.45                       # each foot this far from the ball's top, either side
EVENTS = {"liftoff": PRESS1, "ontop": TOP, "land1": L1, "land2": L2, "land3": L3, "stepoff": STEP_OFF, "catch": CATCH}

W_R = Vector((0.5, 5.15, -0.1))        # right wrist overhead, stance pelvis
W_L = Vector((-0.5, 5.15, -0.1))
PALM_UP = huss_anim.angles(180, 0, 0)  # the hand's flat (its -Y) faces up
PIVOT = Vector((W_R.x, 0.0, W_R.z))    # the hang turns about the vertical through the right hand


END_SIZE = 1.0                         # the ball's size on the first and last frames (proto_ball_ends: 2)


def size_at(f):
    if f <= GROW0:
        return END_SIZE + (1.0 - END_SIZE) * P.smooth(PRESS0, GROW0, f)
    if f <= STEP_OFF:
        return 1.0 + (BIG - 1.0) * P.smooth(GROW0, GROW1, f)
    if f <= CATCH:
        return BIG - (BIG - 1.0) * P.smooth(STEP_OFF, ROLL1, f)
    return 1.0 + (END_SIZE - 1.0) * P.smooth(CATCH + 4, CATCH + 14, f)


def ball_y(f):
    """The ridden ball's centre height, DROP to STEP_OFF (parabolas, every frame)."""
    r = R0 * BIG
    if f <= DROP0:
        return TOP_CENTRE_Y
    if f <= L1:
        return TOP_CENTRE_Y - (TOP_CENTRE_Y - r) * ((f - DROP0) / (L1 - DROP0)) ** 2
    for land, span, apex in ((L1, T1, APEX1), (L2, T2, APEX2)):
        if f <= land + span:
            mid = land + span / 2
            return r + apex * (1 - ((f - mid) / (span / 2)) ** 2)
    return r


def squat(f):
    """1 = the deepest squat (landings), 0 = tall (apexes)."""
    if f <= DROP0:
        return 0.06
    if f <= L1:
        return 0.06 + 0.94 * ((f - DROP0) / (L1 - DROP0)) ** 2
    for land, span in ((L1, T1), (L2, T2)):
        if f <= land + span:
            mid = land + span / 2
            return ((f - mid) / (span / 2)) ** 2
    if f <= STEP_OFF - 2:
        return 1.0
    return 1.0 - 0.5 * P.smooth(STEP_OFF - 2, STEP_OFF, f)


def ball_xz(f):
    """The ridden ball drifts forward over the bounces."""
    k = min(1.0, max(0.0, (f - L1) / (L3 - L1)))
    return Vector((PIVOT.x - 0.1 * k, 0, PIVOT.z - 3.5 * k))


def on_ball(centre, r):
    """Both soles on the ball's surface, FEET_HALF either side of its top."""
    y = centre.y + math.sqrt(r * r - FEET_HALF * FEET_HALF)
    return Vector((centre.x + FEET_HALF, y, centre.z)), Vector((centre.x - FEET_HALF, y, centre.z))


def palm(wrist):
    return Vector(wrist) + PALM_UP @ Vector((0, -PALM, 0))


def two_hand_centre(f):
    r = R0 * size_at(f)
    pr, pl = palm(W_R), palm(W_L)
    half = (pr - pl).length / 2
    both = (pr + pl) / 2 + Vector((0, math.sqrt(max(0.0, r * r - half * half)), 0))
    one = pr + Vector((0, r, 0))
    return both.lerp(one, P.smooth(ROLL0, PRESS1, f))


def lift(f):
    return RISE * P.smooth(PRESS1, RISE1, f)


def hang_pelvis(wrist):
    return Vector(wrist) + Vector((-0.60, -3.20, 0.05))


def top_centre():
    return Vector((PIVOT.x, TOP_CENTRE_Y, PIVOT.z))


class Pose:
    """One frame, body space: pelvis, lean, feet, wrists, hand rotations, heading."""

    def __init__(self):
        self.pelvis = Vector((0, STAND_Y, 0))
        self.lean = (0, 0, 0)
        self.chest, self.head = P.STANCE["chest"], P.STANCE["head"]
        self.feet = [Vector((FOOT_X, 0, 0)), Vector((-FOOT_X, 0, 0))]
        self.pitch = [0.0, 0.0]
        self.wrists = [None, None]                    # filled from the stance
        self.hands = [None, None]                     # rotations (Quaternion)
        self.heading = 0.0


def build(rebuild_rig=True):
    importlib.reload(huss_rig)
    importlib.reload(huss_anim)
    importlib.reload(P)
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

    # The stance's hands, read off the FK stance, then both arms in IK for the whole clip.
    take.ik(0, "leg.R", 1)
    take.ik(0, "leg.L", 1)
    take.ik(0, "arm.R", 0)
    take.ik(0, "arm.L", 0)
    take.hips(0, 0, P.STANCE["hips_y"], 0)
    take.fk(0, "hips", 0, 0, 0)
    P.stance_upper(take, 0)
    take.set_frame(0)
    stance_wrist = [P.huss_rig.to_rbx(take.pb[n].head) for n in ("RightHand", "LeftHand")]
    stance_hand = [P.part_rotation(take, n).to_quaternion() for n in ("RightHand", "LeftHand")]
    take.ik(0, "arm.R", 1)
    take.ik(0, "arm.L", 1)

    up = PALM_UP.to_quaternion()
    rest = Quaternion()
    centres = {}                                       # the ball's centre, body space, by frame (when the clip places it)
    for f in range(0, LAST + 1):
        p = Pose()
        p.wrists = [Vector(stance_wrist[0]), Vector(stance_wrist[1])]
        p.hands = [stance_hand[0].copy(), stance_hand[1].copy()]
        s = size_at(f)
        r = R0 * s

        if PRESS0 <= f < PRESS1 or (f >= PRESS1 and f <= HANG1):
            k = P.smooth(PRESS0, ARMS_UP, f)
            p.wrists[0] = Vector(stance_wrist[0]).lerp(W_R, k)
            p.hands[0] = stance_hand[0].slerp(up, k)
            drop = P.smooth(ROLL0, PRESS1 + 4, f)      # the left hand lets go and goes to his side
            p.wrists[1] = Vector(stance_wrist[1]).lerp(W_L, k).lerp(Vector((-1.35, STAND_Y + 0.55, -0.1)), drop)
            p.hands[1] = stance_hand[1].slerp(up, k).slerp(rest, drop)
            p.chest = P.lerp(P.STANCE["chest"], (8, 0, 0), k)
            p.head = P.lerp(P.STANCE["head"], (24, 0, 0), k)
            if f >= ARMS_UP:
                centres[f] = two_hand_centre(min(f, PRESS1))
        if f >= PRESS1 and f <= HANG1:
            h = P.smooth(PRESS1, PRESS1 + 8, f)        # from standing to hanging
            wrist = W_R + Vector((0, lift(f), 0))
            p.wrists[0] = wrist
            p.pelvis = (wrist - W_R + Vector((0, STAND_Y, 0))).lerp(hang_pelvis(wrist), h)
            dangle = max(0.0, p.pelvis.y - STAND_Y + 0.05 * h)
            p.feet = [Vector((0.40 + 0.1 * (1 - h), dangle, 0.1 * h)), Vector((-0.40 - 0.1 * (1 - h), dangle, 0.1 * h))]
            toes = -30 * min(1.0, dangle / 0.6)
            p.pitch = [toes, toes]
            p.wrists[1] = p.pelvis + Vector((-1.35, 0.55, -0.1))
            p.hands[1] = rest
            p.lean = (0, 0, -6 * h)
            p.heading = HANG_TURN * P.smooth(PRESS1 + 4, HANG1, f)
            centres[f] = palm(wrist) + Vector((0, r, 0))
        if HANG1 < f <= TOP:
            u = P.smooth(HANG1, TOP, f)
            wrist0 = W_R + Vector((0, RISE, 0))
            c_hang = palm(wrist0) + Vector((0, r, 0))
            c = c_hang.lerp(top_centre(), u)
            fr, fl = on_ball(top_centre(), r)
            hang_p = hang_pelvis(wrist0)
            top_p = Vector((PIVOT.x, fr.y + STAND_Y - 0.08, PIVOT.z))
            arc = math.sin(math.pi * u)
            p.pelvis = hang_p.lerp(top_p, u) + Vector((0, 0.6 * arc, -2.6 * arc))
            hang_feet = [hang_p + Vector((0.40, -STAND_Y, 0.1)), hang_p + Vector((-0.40, -STAND_Y, 0.1))]
            p.feet = [hang_feet[0].lerp(fr, u) + Vector((0, 0.9 * arc, -2.2 * arc)), hang_feet[1].lerp(fl, u) + Vector((0, 0.9 * arc, -2.2 * arc))]
            p.pitch = [-30 * (1 - u), -30 * (1 - u)]
            balance_r = p.pelvis + Vector((1.55, 1.45, -0.3))
            balance_l = p.pelvis + Vector((-1.55, 1.45, -0.3))
            on_ball_wrist = c - Vector((0, r, 0)) - PALM_UP @ Vector((0, -PALM, 0))
            p.wrists = [on_ball_wrist.lerp(balance_r, P.smooth(LET_GO0, TOP, f)), (p.pelvis + Vector((-1.35, 0.55, -0.1))).lerp(balance_l, u)]
            p.hands = [up.slerp(rest, P.smooth(LET_GO0, TOP, f)), rest]
            p.heading = HANG_TURN * (1 - u)
            p.lean = (-10 * arc, 0, -6 * (1 - u))
            p.chest, p.head = (-10 * arc, 0, 0), (20 * (1 - u), 0, 0)
            centres[f] = c
        if TOP < f <= STEP_OFF:
            xz = ball_xz(f)
            c = Vector((xz.x, ball_y(f), xz.z))
            fr, fl = on_ball(c, r)
            w = squat(f)
            wob = math.sin(2 * math.pi * (f - TOP) / 15) * (1 - P.smooth(DROP0 - 4, DROP0, f)) if f < DROP0 else 0.0
            leg = (STAND_Y - 0.08) - 1.05 * w
            p.pelvis = Vector((c.x + 0.08 * wob, fr.y + leg, c.z + 0.35 * w))
            p.feet = [fr, fl]
            p.lean = (-30 * w, 0, 3 * wob)
            p.chest, p.head = (-8 * w, 0, -2 * wob), (28 * w, 0, 0)
            p.wrists = [p.pelvis + Vector((1.55 - 0.5 * w, 1.45, -0.3 - 0.9 * w)), p.pelvis + Vector((-1.55 + 0.5 * w, 1.45, -0.3 - 0.9 * w))]
            p.hands = [rest, rest]
            centres[f] = c
        if f > STEP_OFF:
            u = P.smooth(STEP_OFF, HOME_LAND, f)
            c3 = Vector((ball_xz(L3).x, R0 * BIG, ball_xz(L3).z))
            fr3, fl3 = on_ball(c3, R0 * BIG)
            start_p = Vector((c3.x, fr3.y + (STAND_Y - 0.08) - 1.05 * 0.5, c3.z + 0.17))
            air = math.sin(math.pi * min(1.0, (f - STEP_OFF) / (HOME_LAND - STEP_OFF))) if f < HOME_LAND else 0.0
            land = math.sin(math.pi * min(1.0, max(0.0, (f - HOME_LAND) / 10.0)))
            p.pelvis = start_p.lerp(Vector((0, STAND_Y, 0)), u) + Vector((0, 1.2 * air - 0.45 * land, 0))
            p.feet = [fr3.lerp(Vector((FOOT_X, 0, 0)), u) + Vector((0, 0.8 * air, 0)), fl3.lerp(Vector((-FOOT_X, 0, 0)), u) + Vector((0, 0.8 * air, 0))]
            p.lean = (-12 * air, 0, 0)
            back = P.smooth(HOME_LAND - 4, CATCH, f)
            mid_r = p.pelvis + Vector((1.2, 1.3, -0.6))
            mid_l = p.pelvis + Vector((-1.2, 1.3, -0.6))
            p.wrists = [mid_r.lerp(Vector(stance_wrist[0]), back), mid_l.lerp(Vector(stance_wrist[1]), back)]
            p.hands = [rest.slerp(stance_hand[0], back), rest.slerp(stance_hand[1], back)]
            p.chest = P.lerp((-8, 0, 0), P.STANCE["chest"], back)
            p.head = P.lerp((20, 0, 0), P.STANCE["head"], back)
            if f < CATCH:
                # free: shrinks on the floor while it rolls toward him, then one hop into the hand
                roll = P.smooth(STEP_OFF, ROLL1, f)
                floor = Vector((c3.x + (0.9 - c3.x) * roll, R0 * size_at(f), c3.z + (-1.6 - c3.z) * roll))
                centres[f] = floor                    # the hop (ROLL1-CATCH) is set after the hand is known

        # turned about the right hand while hanging; the identity otherwise
        frame = P.Turned(take, p.heading, PIVOT, PIVOT)
        frame.hips(f, tuple(p.pelvis - P.PELVIS_REST), p.lean)
        frame.foot(f, "R", tuple(p.feet[0]), pitch=p.pitch[0])
        frame.foot(f, "L", tuple(p.feet[1]), pitch=p.pitch[1])
        frame.pole(f, "pole_knee.R", P.POLE_R)
        frame.pole(f, "pole_knee.L", P.POLE_L)
        frame.pole(f, "pole_elbow.R", (1.6, 3.4, 3.0))
        frame.pole(f, "pole_elbow.L", (-1.6, 3.4, 3.0))
        frame.hand(f, "R", tuple(p.wrists[0]), p.hands[0].to_matrix())
        frame.hand(f, "L", tuple(p.wrists[1]), p.hands[1].to_matrix())
        take.fk(f, "chest", *p.chest)
        take.fk(f, "head", *p.head)
        take.ball_size(f, s)
        if f in centres:
            centres[f] = frame.point(centres[f])

    # Who holds the ball, and when his feet have it.
    take.ball_hold(0, "R", 1)
    take.ball_hold(LET_GO0, "R", 1, hold=False)
    take.ball_hold(LET_GO1, "R", 0)
    take.ball_hold(CATCH, "R", 1)
    take.ball_under(0, 0)
    take.ball_under(FEET0, 0, hold=False)
    take.ball_under(TOP, 1)
    take.ball_under(L3, 1, hold=False)             # a ramp on the floor: his feet let go of it over 3 frames
    take.ball_under(STEP_OFF, 0)

    # The grip of every held frame: from the carry (0) into the press, then wherever the ball's
    # centre has to be for its size; 0 again once the hand has let go (and at the catch).
    top_grip = P.grip_to(take, ARMS_UP, "R", centres[ARMS_UP])
    for f in range(0, LAST + 1):
        if f < ARMS_UP:
            take.grip(f, "R", *(top_grip * P.smooth(PRESS0, ARMS_UP, f)))
        elif f < LET_GO1:
            P.grip_to(take, f, "R", centres[f])
        else:
            take.grip(f, "R", 0, 0, 0)

    # The catch: a hop from the floor into the hand's carry point.
    take.set_frame(CATCH)
    hand_at = huss_rig.to_rbx(take.pb["grip.R"].matrix.translation)
    start = centres[ROLL1]
    for f in range(ROLL1, CATCH + 1):
        u = (f - ROLL1) / (CATCH - ROLL1)
        centres[f] = start.lerp(hand_at, u) + Vector((0, 1.2 * math.sin(math.pi * u), 0))

    # The ball's own path (it matters while no hand holds it, and through the hand-overs).
    for f in range(0, LAST + 1):
        if f >= CATCH:
            take.ball_at(f, *hand_at)
        elif f in centres:
            take.ball_at(f, *centres[f])
    for name, frame in EVENTS.items():
        take.event(name, frame)
    scene.frame_set(0)
    return take


def _box_gap(take, bone, centre, r):
    """Distance from the ball's surface to a body part's box (negative = inside), root space."""
    spec = huss_rig.load_spec(take.rig["huss_spec"])
    size = Vector(spec["parts"][bone]["size"])
    rot = P.part_rotation(take, bone)
    here = P.part_point(take, bone, spec["centre"][bone])
    local = rot.inverted() @ (centre - here)
    clamped = Vector([max(-size[i] / 2, min(size[i] / 2, local[i])) for i in range(3)])
    return (local - clamped).length - r


def check(take):
    out = []
    press, hang, ride, floor = [], [], [], []
    for f in range(0, LAST + 1):
        take.set_frame(f)
        c = take.ball_where()
        r = R0 * take.ball.scale.x
        if ARMS_UP <= f < PRESS1:
            press.append((_box_gap(take, "RightHand", c, r), f))
        if PRESS1 <= f <= HANG1:
            hang.append((_box_gap(take, "RightHand", c, r), f))
        if TOP <= f <= STEP_OFF:
            for bone in ("RightFoot", "LeftFoot"):
                ride.append(((P.sole(take, bone) - c).length - r, f))
        floor.append((c.y - r, f))
    out.append("  right hand box to ball surface while pressing with both hands, frames %d-%d: %.4f to %.4f (the box's edge, not the palm)" % (ARMS_UP, PRESS1 - 1, min(press)[0], max(press)[0]))
    out.append("%s right hand box to ball surface, on one palm and hanging, frames %d-%d: %.4f to %.4f" % ("!" if max(abs(v) for v, _ in hang) > 0.02 else " ", PRESS1, HANG1, min(hang)[0], max(hang)[0]))
    out.append("%s soles to ball surface, frames %d-%d: %.4f to %.4f" % ("!" if max(abs(v) for v, _ in ride) > 0.02 else " ", TOP, STEP_OFF, min(ride)[0], max(ride)[0]))
    out.append("%s lowest ball bottom %.4f at frame %d" % ("!" if min(floor)[0] < -0.01 else " ", min(floor)[0], min(floor)[1]))
    worst = (0, 0, "")
    misses = {}
    for f in range(0, LAST + 1):
        take.set_frame(f)
        for ik, part in (("ik_foot.R", "RightFoot"), ("ik_foot.L", "LeftFoot"), ("ctl_hand.R", "RightHand"), ("ctl_hand.L", "LeftHand")):
            miss = (take.pb[ik].head - take.pb[part].head).length
            worst = max(worst, (miss, f, part))
            if miss > 0.03:
                misses.setdefault(part, []).append(f)
    out.append("%s worst IK miss %.4f at frame %d (%s)" % ("!" if worst[0] > 0.03 else " ", worst[0], worst[1], worst[2]))
    for part, frames in misses.items():
        out.append("  IK misses over 0.03 for %s on frames %d-%d (%d frames)" % (part, min(frames), max(frames), len(frames)))
    out.append("  ball centre on %d: %s (size %.2f); on %d: %s" % (PRESS1, tuple(round(v, 3) for v in take.ball_where(PRESS1)), take.ball.scale.x,
                                                                     TOP + 10, tuple(round(v, 3) for v in take.ball_where(TOP + 10))))
    return out
