"""Review pictures of an animation: the only honest way to judge it without playing it.

    import huss_review
    huss_review.sheet([0, 7, 13, 22, 28], eye="right")      # one tile per frame, camera follows the body
    huss_review.strobe(range(28, 78, 3), eye="right")       # every pose in ONE picture: arcs and spacing

Both return the path of a PNG. `eye` is where the camera stands relative to the performer, in root
space (Roblox axes): "right" = on their right side, "front" = where the crowd is, "q" = front-right
three-quarter, "back", "left", "top", or any (x, y, z).

A sheet tells you whether each pose is good. A strobe tells you whether the motion between them
is: even spacing means constant speed, bunching means slow, gaps mean fast, and the line the hand
or ball draws through the poses should be a clean arc.
"""
import math
import os
import tempfile

import bpy
import numpy as np
from mathutils import Vector

import huss_export
import huss_rig

EYES = {
    "right": (1, 0.12, 0), "left": (-1, 0.12, 0), "front": (0, 0.12, -1), "back": (0, 0.12, 1),
    "q": (0.8, 0.2, -1), "ql": (-0.8, 0.2, -1), "top": (0, 1, 0.001), "low": (0.7, -0.12, -1),
}
OUT = os.path.join(tempfile.gettempdir(), "huss_review")


def _eye(eye):
    return Vector(EYES[eye] if isinstance(eye, str) else eye).normalized()


def _camera(ortho):
    obj = bpy.data.objects.get("ReviewCam")
    if obj is None:
        obj = bpy.data.objects.new("ReviewCam", bpy.data.cameras.new("ReviewCam"))
        huss_rig.collection("HUSS_Stage").objects.link(obj)
    obj.data.type = "ORTHO"
    obj.data.ortho_scale = ortho
    obj.data.clip_start, obj.data.clip_end = 0.1, 1000.0
    obj.rotation_mode = "QUATERNION"
    return obj


def _aim(cam, target, eye):
    eye_bl, target_bl = huss_rig.to_bl(target + eye * 60.0), huss_rig.to_bl(target)
    cam.location = eye_bl
    cam.rotation_quaternion = (target_bl - eye_bl).to_track_quat("-Z", "Y")


class _Settings:
    """Changes render settings for a review and puts them back afterwards."""

    def __init__(self, scene, width, height, transparent, own_camera=True):
        self.scene = scene
        r = scene.render
        # A marker bound to a camera (a shot of the move) switches the scene camera every time the
        # frame changes, and would put the move's camera in place of the review camera. They are
        # unbound while a review with its own camera renders, and bound again afterwards.
        self.bound = [(marker, marker.camera) for marker in scene.timeline_markers if marker.camera is not None] if own_camera else []
        for marker, _camera in self.bound:
            marker.camera = None
        self.saved = (r.resolution_x, r.resolution_y, r.resolution_percentage, r.filepath, r.film_transparent,
                      scene.camera, r.use_stamp, r.image_settings.file_format, scene.frame_current)
        r.resolution_x, r.resolution_y, r.resolution_percentage = width, height, 100
        r.film_transparent = transparent
        r.image_settings.file_format = "PNG"
        r.use_stamp = False
        self.samples = None
        eevee = getattr(scene, "eevee", None)
        if eevee is not None and hasattr(eevee, "taa_render_samples"):
            self.samples = eevee.taa_render_samples
            eevee.taa_render_samples = 8

    def restore(self):
        for marker, camera in self.bound:
            marker.camera = camera
        r = self.scene.render
        (r.resolution_x, r.resolution_y, r.resolution_percentage, r.filepath, r.film_transparent,
         self.scene.camera, r.use_stamp, r.image_settings.file_format, frame) = self.saved
        if self.samples is not None:
            self.scene.eevee.taa_render_samples = self.samples
        self.scene.frame_set(frame)


def _render(scene, path):
    scene.render.filepath = path
    bpy.ops.render.render(write_still=True)
    image = bpy.data.images.load(path, check_existing=False)
    width, height = image.size
    pixels = np.array(image.pixels[:], dtype=np.float32).reshape(height, width, 4)
    bpy.data.images.remove(image)
    return pixels


def _save(pixels, path):
    height, width, _ = pixels.shape
    image = bpy.data.images.new("huss_review_out", width=width, height=height, alpha=True)
    image.pixels = pixels.ravel().tolist()
    image.filepath_raw = path
    image.file_format = "PNG"
    image.save()
    bpy.data.images.remove(image)
    return path


def _body_centre(rig):
    return huss_rig.to_rbx(rig.pose.bones["UpperTorso"].head)


def _mark(tile, index, total):
    """A progress bar along the top edge: how far through the list this tile is."""
    height, width, _ = tile.shape
    tile[height - 6:, :, :3] = 0.08
    tile[height - 6:, : max(4, int(width * (index + 1) / total)), :3] = (1.0, 0.75, 0.2)
    tile[height - 6:, :, 3] = 1.0


def sheet(frames, eye="right", ortho=8.5, tile=400, cols=4, name="sheet", rig_name="R15", follow=True, centre=None):
    """One tile per frame. follow=True keeps the body in the middle of every tile."""
    frames = list(frames)
    scene = bpy.context.scene
    rig = bpy.data.objects[rig_name]
    os.makedirs(OUT, exist_ok=True)
    settings = _Settings(scene, tile, tile, False)
    cam = _camera(ortho)
    scene.camera = cam
    direction = _eye(eye)
    tiles = []
    crowd = bpy.data.objects.get("Stage_Crowd")          # it stands between most cameras and the body
    crowd_was = crowd.hide_render if crowd is not None else None
    if crowd is not None:
        crowd.hide_render = True
    try:
        for index, frame in enumerate(frames):
            scene.frame_set(int(frame))
            bpy.context.view_layer.update()
            target = _body_centre(rig) if follow else Vector(centre or (0, 3, 0))
            _aim(cam, target, direction)
            pixels = _render(scene, os.path.join(OUT, "_tile.png"))
            _mark(pixels, index, len(frames))
            tiles.append(pixels)
    finally:
        if crowd is not None:
            crowd.hide_render = crowd_was
        settings.restore()
    rows = (len(tiles) + cols - 1) // cols
    canvas = np.zeros((rows * tile, cols * tile, 4), dtype=np.float32)
    canvas[:, :, 3] = 1.0
    for index, pixels in enumerate(tiles):
        row, col = index // cols, index % cols
        top = (rows - 1 - row) * tile                    # image rows run bottom-up
        canvas[top:top + tile, col * tile:(col + 1) * tile] = pixels
    return _save(canvas, os.path.join(OUT, name + ".png"))


def strobe(frames, eye="right", width=1400, name="strobe", rig_name="R15", margin=1.5, include_ball=True, spread=0.0):
    """All the frames in one picture from a camera that does not move.

    spread > 0 slides each later frame that many studs to the right, turning the picture into a
    graph of the motion over time. Use it when the body stays in one column, such as a jump."""
    frames = list(frames)
    scene = bpy.context.scene
    rig = bpy.data.objects[rig_name]
    ball = bpy.data.objects.get("Ball")
    os.makedirs(OUT, exist_ok=True)
    direction = _eye(eye)
    # Fit every pose: project the body (and ball) of each frame onto the camera plane.
    side = direction.cross(Vector((0, 1, 0)))
    if side.length < 1e-4:
        side = Vector((1, 0, 0))
    side.normalize()
    up = side.cross(direction).normalized()
    points = []
    for frame in frames:
        scene.frame_set(int(frame))
        bpy.context.view_layer.update()
        for bone in ("Head", "LowerTorso", "RightHand", "LeftHand", "RightFoot", "LeftFoot"):
            points.append(huss_rig.to_rbx(rig.pose.bones[bone].tail))
        if ball is not None and include_ball:
            points.append(huss_rig.to_rbx(ball.matrix_world.translation))
    xs = [p.dot(side) for p in points]
    ys = [p.dot(up) for p in points]
    span_x, span_y = max(xs) - min(xs) + 2 * margin + spread * (len(frames) - 1), max(ys) - min(ys) + 2 * margin
    centre = side * ((max(xs) + min(xs)) / 2) + up * ((max(ys) + min(ys)) / 2)
    height = int(width * span_y / span_x)
    settings = _Settings(scene, width, max(64, height), True)
    cam = _camera(max(span_x, span_y))      # ortho_scale is the larger side of the picture
    scene.camera = cam
    floor_objects = [bpy.data.objects.get(n) for n in ("Stage_Floor", "Stage_Pad", "Stage_Crowd")]
    hidden = [(o, o.hide_render) for o in floor_objects if o is not None]
    canvas = None
    try:
        for index, frame in enumerate(frames):
            scene.frame_set(int(frame))
            bpy.context.view_layer.update()
            for obj, _was in hidden:                      # the floor once, underneath everything
                obj.hide_render = index > 0 or obj.name == "Stage_Crowd"
            # `side` is the camera's left; moving the camera left slides the subject right.
            _aim(cam, centre + side * (index - (len(frames) - 1) / 2) * spread, direction)
            pixels = _render(scene, os.path.join(OUT, "_strobe.png"))
            if canvas is None:
                canvas = np.zeros_like(pixels)
                canvas[:, :, :3] = (0.10, 0.11, 0.15)
                canvas[:, :, 3] = 1.0
            alpha = pixels[:, :, 3:4]
            fade = 1.0 if index in (0, len(frames) - 1) else 0.92
            canvas[:, :, :3] = canvas[:, :, :3] * (1 - alpha * fade) + pixels[:, :, :3] * alpha * fade
    finally:
        for obj, was in hidden:
            obj.hide_render = was
        settings.restore()
    return _save(canvas, os.path.join(OUT, name + ".png"))


def film(frames, width=480, cols=4, name="film", aspect=16 / 9, bars=0.09):
    """One tile per frame, seen through the move's own cameras (cuts included), crowd and all.
    This is the cinematic as the game will frame it on the STAND-IN rig, minus the venue (for the
    player's own avatar, see huss_replay.film). `bars` is the share of the height the game's
    letterbox hides at the top and again at the bottom: it is drawn here, because a head that looks
    fine at the edge of the full frame is behind a bar in the game. It depends on the screen (64 px
    of the 1280 x 720 HUD canvas, fitted to the screen, times the device class's scale): 0.089 on a
    16:9 desktop, 0.108 measured on a 750 x 381 phone screen (huss_replay.bars_for).

    The vertical field of view is the one the export writes (huss_export.vertical_fov at the
    scene's own resolution), whatever `aspect` is: the game keeps the vertical angle on every
    screen. Shot cameras are VERTICAL-fit, so for them this changes nothing; a camera of any other
    fit is switched to VERTICAL with that angle while it renders."""
    frames = list(frames)
    scene = bpy.context.scene
    os.makedirs(OUT, exist_ok=True)
    height = int(round(width / aspect))
    r = scene.render
    export_aspect = (r.resolution_x * r.pixel_aspect_x) / (r.resolution_y * r.pixel_aspect_y)
    settings = _Settings(scene, width, height, False, own_camera=False)
    tiles = []
    try:
        for index, frame in enumerate(frames):
            scene.frame_set(int(frame))
            cam = huss_rig.camera_at(scene, int(frame))
            scene.camera = cam
            lens_saved = None
            if cam is not None and cam.data.sensor_fit != "VERTICAL":
                fov = huss_export.vertical_fov(cam, scene, aspect=export_aspect)
                data = cam.data
                lens_saved = (data.sensor_fit, data.sensor_height, data.lens)
                data.sensor_fit, data.sensor_height = "VERTICAL", 24.0
                data.lens = 12.0 / math.tan(math.radians(fov) / 2)
            bpy.context.view_layer.update()
            pixels = _render(scene, os.path.join(OUT, "_film.png"))
            if lens_saved is not None:
                cam.data.sensor_fit, cam.data.sensor_height, cam.data.lens = lens_saved
            band = int(round(height * bars))
            if band > 0:
                pixels[:band, :, :3] = 0.0
                pixels[height - band:, :, :3] = 0.0
            _mark(pixels, index, len(frames))
            tiles.append(pixels)
    finally:
        settings.restore()
    rows = (len(tiles) + cols - 1) // cols
    canvas = np.zeros((rows * height, cols * width, 4), dtype=np.float32)
    canvas[:, :, 3] = 1.0
    for index, pixels in enumerate(tiles):
        row, col = index // cols, index % cols
        top = (rows - 1 - row) * height
        canvas[top:top + height, col * width:(col + 1) * width] = pixels
    return _save(canvas, os.path.join(OUT, name + ".png"))


def trails(names, start, end, rig_name="R15"):
    """Positions of several bones' heads (and "Ball") on every frame, root space, in one pass over
    the frames: {name: [(frame, x, y, z, speed in studs per second)]}. For checking arcs and
    spacing by numbers."""
    scene = bpy.context.scene
    rig = bpy.data.objects[rig_name]
    fps = scene.render.fps
    out = {name: [] for name in names}
    previous = {}
    for frame in range(start, end + 1):
        scene.frame_set(frame)
        bpy.context.view_layer.update()
        for name in names:
            if name == "Ball":
                p = huss_rig.to_rbx(bpy.data.objects["Ball"].matrix_world.translation)
            else:
                p = huss_rig.to_rbx(rig.pose.bones[name].head)
            speed = (p - previous[name]).length * fps if name in previous else 0.0
            out[name].append((frame, round(p.x, 3), round(p.y, 3), round(p.z, 3), round(speed, 1)))
            previous[name] = p
    return out


def trail(bone_or_ball, start, end, rig_name="R15"):
    """trails() for one bone or the ball: [(frame, x, y, z, speed)]."""
    return trails([bone_or_ball], start, end, rig_name)[bone_or_ball]


def stalls(rows, fast=20.0, drop=0.45):
    """Frames on which something that was moving fast all but stops and then goes on the same way:
    the signature of a hitch (a switch between FK and IK that does not carry the speed across, a
    key that eases to a stop in the middle of a move). `rows` is what trail() returns. Returns
    [(frame, speed before, speed, speed after)] in studs per second. A deliberate stop shows up
    here too: the caller knows which those are."""
    at = [Vector(row[1:4]) for row in rows]
    found = []
    for i in range(2, len(rows) - 1):
        before, speed, after = rows[i - 1][4], rows[i][4], rows[i + 1][4]
        if before >= fast and speed < before * drop and after > speed * 1.5 and after >= fast * 0.6:
            # Turning round is a stop too, and an honest one: only the same way before and after counts.
            was, will = at[i - 1] - at[i - 2], at[i + 1] - at[i]
            if was.length > 0 and will.length > 0 and was.normalized().dot(will.normalized()) > 0.3:
                found.append((rows[i][0], before, speed, after))
    return found
