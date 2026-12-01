"""PROTO FLIP: a prototype, not a move. The whole body (the hips joint) held at exact half turns about
three different axes, to prove CharacterFX.setTransform's half-turn guard for any axis. Lab only
(lab/client/Lab.luau: `proto ProtoFlip`); the clip goes to the lab's own folder (CLIP_DIR).

    blender --background --python tools/blender/make.py -- proto_flip --no-blend --no-fbx

3 seconds at 30 fps (frames 0..90), no camera; every frame keyed. The body is straight (legs and
arms FK at rest), the pelvis lifted so the upside-down head clears the floor.

    0  -  6    standing
    6  -  14   pitches to exactly 180 about X (upside down, as in a handstand or a dive)
    14 -  29   held (15 frames)
    29 -  37   to exactly 180 about Z (rolled over): every frame between is itself a half turn
    37 -  52   held
    52 -  60   to exactly 180 about a slanted axis (1, 2, 1.5)
    60 -  75   held
    75 -  85   back upright and down
    85 -  90   standing
"""
import importlib
import math

import bpy
from mathutils import Quaternion, Vector

import huss_anim
import huss_rig
import proto_turn as P

NAME = "ProtoFlip"
FPS = 30
LAST = 90
CLIP_DIR = "lab/client/Clips"
LIFT = 2.6                                 # pelvis raised while upside down
SLANT = Vector((1.0, 2.0, 1.5)).normalized()
Q_UP = Quaternion()
Q_X = Quaternion(Vector((1, 0, 0)), math.pi)
Q_Z = Quaternion(Vector((0, 0, 1)), math.pi)
Q_S = Quaternion(SLANT, math.pi)
KEYS = [(6, Q_UP), (14, Q_X), (29, Q_X), (37, Q_Z), (52, Q_Z), (60, Q_S), (75, Q_S), (85, Q_UP)]
EVENTS = {"pitch": 14, "roll": 37, "slant": 60}


def rotation_at(f):
    if f <= KEYS[0][0]:
        return Q_UP
    for (fa, qa), (fb, qb) in zip(KEYS, KEYS[1:]):
        if fa <= f <= fb:
            if qa == qb:
                return qa
            return qa.slerp(qb, P.smooth(fa, fb, f))
    return Q_UP


def lift_at(f):
    return LIFT * P.smooth(6, 12, f) * (1 - P.smooth(77, 85, f))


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
    for limb in ("leg.R", "leg.L", "arm.R", "arm.L"):
        take.ik(0, limb, 0)
    take.ball_hold(0, "R", 1)
    for f in range(0, LAST + 1):
        take.hips(f, 0, lift_at(f), 0)
        take.fk(f, "hips", matrix=rotation_at(f).to_matrix())
        for joint in ("chest", "head", "shoulder.R", "elbow.R", "wrist.R", "shoulder.L", "elbow.L", "wrist.L",
                      "hip.R", "knee.R", "ankle.R", "hip.L", "knee.L", "ankle.L"):
            take.fk(f, joint, 0, 0, 0)
    for name, frame in EVENTS.items():
        take.event(name, frame)
    scene.frame_set(0)
    return take


def check(take):
    out = []
    for f in (20, 45, 68):
        take.set_frame(f)
        q = take.pb["LowerTorso"].matrix.to_quaternion()
        out.append("  frame %d: pelvis turned %.3f degrees from rest" % (f, math.degrees(q.angle)))
    return out
