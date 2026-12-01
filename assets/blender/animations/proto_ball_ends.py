"""PROTO BALL ENDS: ProtoBall with the ball at 2 x on its first and last frames, to show that a
clip's ball size is eased in and out with the clip (CharacterFX: size x move.blend). Lab only.

    blender --background --python tools/blender/make.py -- proto_ball_ends --no-blend --no-fbx
"""
import proto_ball as B

B.END_SIZE = 2.0
NAME = "ProtoBallEnds"
FPS, LAST, CLIP_DIR = B.FPS, B.LAST, B.CLIP_DIR
build, check = B.build, B.check
