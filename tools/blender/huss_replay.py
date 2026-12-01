"""Replays a clip the way the GAME plays it, on any avatar, so a Blender picture is what Roblox shows.

The Blender scene a move is authored in shows the stand-in rig. The game does not play that scene:
it plays the exported clip (joint rotations, the Root's translation, the ball, a camera) on the
player's own avatar. This module rebuilds that playback from the clip data alone, with the rules
in the game's code:

    joints   every joint's Transform is the clip's rotation, unchanged (CharacterFX.luau, clip branch)
             and the Root's Transform also carries rootPos x reach, reach = HipHeight / clip.hipHeight
    body     Part1 = Part0 * joint frame 0 * Transform * joint frame 1 ^-1, from the HumanoidRootPart,
             which stands at hipHeight + rootSize.Y / 2 above the floor, facing -Z
    ball     the root-space path, X and Z x reach, Y = radius + (y - 0.75) x reach, pulled to the
             REAL hand by holdRight / holdLeft (hand-space offsets x the rig's scale), kept on the
             floor where the clip has it on the floor (CharacterFX.updateBalls); a clip's `size`
             scales both radii, its `under` puts the ball's top under the replayed soles
    camera   position x reach, rotation and vertical field of view unchanged; a cut holds the
             frame before it (ClipPlayer.cameraAt, ShowOffController.runCinematic). Not modelled:
             WorldSpec.clampCamera, which only moves the camera inside the OVERTIME club (and then
             re-aims it at the clip's aim point, where the clip has one), and the shake / jolt /
             FOV kick effects add on top (off with Reduce Motion). A clip with a camera per venue
             plays that venue's track: load_clip(..., venue=)
    time     clip time = u x clip.duration; frames are blended as the game does (slerp / lerp)

It is exact where the clip has the whole body (blend = 1: from 0.12 s after the start to 0.2 s
before the end). In the blends the game mixes in its own HUSS stance, which is not modelled; rows
for those times say exact = False.

Rig specs are the JSON files in assets/blender/rigs/: r15_default.json (the stand-in, made by
tools/studio/rig_dump.luau) or a player's avatar (tools/studio/avatar_dump.luau, which adds the
accessories). Clips: the dict huss_export.sample() returns, the exported JSON under
assets/exports/animations/, or the generated Luau under StarterPlayerScripts/Client/Clips/ (what
the game actually loads: fewer decimals).

Numbers (plain Python, no Blender needed):

    import huss_replay as R
    clip = R.load_clip("StarterPlayerScripts/Client/Clips/WindmillDunk.luau")
    andrew = R.load_rig("assets/blender/rigs/avatar_andrew.json")
    rows = R.framing(clip, andrew, [6, 22, 38], aspect=750 / 381)
    both = R.compare(clip, R.load_rig("assets/blender/rigs/r15_default.json"), andrew, [6, 22])

Pictures (inside Blender, headless is fine):

    R.film(clip, andrew, [6, 22, 38], width=750, aspect=750 / 381, bars=R.bars_for(750, 381))

Spaces are the game's root space: X = the performer's right, Y = up from the floor, Z = behind
them, studs. Screen positions are fractions of the viewport: x from the left, y from the TOP.
"""
import json
import math
import os
import re

REPO = os.path.dirname(os.path.dirname(os.path.dirname(os.path.abspath(__file__))))

BALL_RADIUS = 0.75          # the ball the clips are authored with (CharacterFX CLIP_BALL_RADIUS)
BLEND_IN, BLEND_OUT = 0.12, 0.2
TITLE_SECONDS = 1.8         # the move's title is on screen this long (Hud.setCinematic: 1.5 s, then a 0.3 s fade)
BODY = ("LowerTorso", "UpperTorso", "Head",
        "RightUpperArm", "RightLowerArm", "RightHand", "LeftUpperArm", "LeftLowerArm", "LeftHand",
        "RightUpperLeg", "RightLowerLeg", "RightFoot", "LeftUpperLeg", "LeftLowerLeg", "LeftFoot")

# The letterbox and the title as the game drew them, measured in a playtest (fractions of the
# viewport; the HUD is 1280 x 720 fitted to the screen, times a device-class factor, so they
# change with the screen). Keyed by viewport size. See bars_for().
MEASURED_UI = {
    (750, 381): {   # Studio's device emulator, phone class (2026-11-29, review/showoff-advanced/validation)
        "bars": 0.1084,
        "title": (0.2254, 0.1528, 0.7746, 0.2945),   # the title's text bounds: x0, y0, x1, y1
    },
}

# Where the 3D picture's vertical field of view really spans, in viewport fractions (x0, y0, x1, y1).
# On a real screen it is the viewport itself. In Studio's device emulator it is not: Studio renders
# the 3D for its whole viewport panel and draws the emulated screen (ViewportSize, the HUD) as a
# smaller rectangle inside it, flush with the panel's bottom. Measured from 170 points of
# Camera:WorldToViewportPoint at a 750 x 381 emulated screen in a 627 x 288 panel (fit residual
# 0.0002): the field of view spans 401 emulated pixels, from 20 above the screen's top edge to its
# bottom edge, so everything is 5.25 % larger and sits higher than on a real 750 x 381 screen.
REAL_SCREEN = (0.0, 0.0, 1.0, 1.0)
EMULATOR_750x381 = (-0.02627, -0.05250, 1.02627, 1.0)


# ---- small rigid-transform math (no Blender needed) ---------------------------------------------

def qnorm(q):
    n = math.sqrt(sum(c * c for c in q)) or 1.0
    return tuple(c / n for c in q)


def qmat(q):
    """(x, y, z, w) -> 3x3 rows."""
    x, y, z, w = qnorm(q)
    return ((1 - 2 * (y * y + z * z), 2 * (x * y - z * w), 2 * (x * z + y * w)),
            (2 * (x * y + z * w), 1 - 2 * (x * x + z * z), 2 * (y * z - x * w)),
            (2 * (x * z - y * w), 2 * (y * z + x * w), 1 - 2 * (x * x + y * y)))


def matq(m):
    """3x3 rows -> (x, y, z, w)."""
    t = m[0][0] + m[1][1] + m[2][2]
    if t > 0:
        s = math.sqrt(t + 1) * 2
        return ((m[2][1] - m[1][2]) / s, (m[0][2] - m[2][0]) / s, (m[1][0] - m[0][1]) / s, s / 4)
    if m[0][0] > m[1][1] and m[0][0] > m[2][2]:
        s = math.sqrt(1 + m[0][0] - m[1][1] - m[2][2]) * 2
        return (s / 4, (m[0][1] + m[1][0]) / s, (m[0][2] + m[2][0]) / s, (m[2][1] - m[1][2]) / s)
    if m[1][1] > m[2][2]:
        s = math.sqrt(1 + m[1][1] - m[0][0] - m[2][2]) * 2
        return ((m[0][1] + m[1][0]) / s, s / 4, (m[1][2] + m[2][1]) / s, (m[0][2] - m[2][0]) / s)
    s = math.sqrt(1 + m[2][2] - m[0][0] - m[1][1]) * 2
    return ((m[0][2] + m[2][0]) / s, (m[1][2] + m[2][1]) / s, s / 4, (m[1][0] - m[0][1]) / s)


def slerp(q0, q1, a):
    """Roblox's CFrame:Lerp interpolates rotations along the shortest arc."""
    if a <= 0:
        return tuple(q0)
    d = sum(x * y for x, y in zip(q0, q1))
    if d < 0:
        q1, d = tuple(-c for c in q1), -d
    if d > 0.9995:
        return qnorm(tuple(x + (y - x) * a for x, y in zip(q0, q1)))
    th = math.acos(min(1.0, d))
    s0, s1 = math.sin((1 - a) * th) / math.sin(th), math.sin(a * th) / math.sin(th)
    return tuple(s0 * x + s1 * y for x, y in zip(q0, q1))


def angle_between(qa, qb):
    """Degrees between two rotations."""
    d = abs(sum(x * y for x, y in zip(qnorm(qa), qnorm(qb))))
    return math.degrees(2 * math.acos(min(1.0, d)))


def _lerp3(a, b, t):
    return tuple(x + (y - x) * t for x, y in zip(a, b))


class CF:
    """A Roblox CFrame: rotation R (rows) and position p."""
    __slots__ = ("R", "p")

    def __init__(self, R=((1, 0, 0), (0, 1, 0), (0, 0, 1)), p=(0, 0, 0)):
        self.R, self.p = R, tuple(p)

    @staticmethod
    def of(q=(0, 0, 0, 1), p=(0, 0, 0)):
        return CF(qmat(q), p)

    @staticmethod
    def from12(c):
        """x, y, z, R00, R01, ... R22 (CFrame:GetComponents order)."""
        return CF(((c[3], c[4], c[5]), (c[6], c[7], c[8]), (c[9], c[10], c[11])), c[:3])

    def __mul__(self, o):
        R, S = self.R, o.R
        M = tuple(tuple(sum(R[i][k] * S[k][j] for k in range(3)) for j in range(3)) for i in range(3))
        return CF(M, self.point(o.p))

    def point(self, v):
        R, p = self.R, self.p
        return tuple(R[i][0] * v[0] + R[i][1] * v[1] + R[i][2] * v[2] + p[i] for i in range(3))

    def vector(self, v):
        R = self.R
        return tuple(R[i][0] * v[0] + R[i][1] * v[1] + R[i][2] * v[2] for i in range(3))

    def inv(self):
        Rt = tuple(tuple(self.R[j][i] for j in range(3)) for i in range(3))
        p = self.p
        return CF(Rt, tuple(-(Rt[i][0] * p[0] + Rt[i][1] * p[1] + Rt[i][2] * p[2]) for i in range(3)))

    def q(self):
        return matq(self.R)

    def corners(self, size):
        hx, hy, hz = size[0] / 2, size[1] / 2, size[2] / 2
        return [self.point((sx * hx, sy * hy, sz * hz)) for sx in (-1, 1) for sy in (-1, 1) for sz in (-1, 1)]


# ---- loading --------------------------------------------------------------------------------------

def _absolute(path):
    return path if os.path.isabs(path) else os.path.join(REPO, path)


def _luau_table(text):
    """Parses the `return { ... }` a Clips/*.luau file is: numbers, strings, nested tables."""
    body = re.sub(r"--[^\n]*", "", text)
    body = body[body.index("return") + len("return"):]
    tokens = re.findall(r'"[^"]*"|[A-Za-z_][A-Za-z_0-9]*|-?\d+(?:\.\d*)?(?:[eE][-+]?\d+)?|[{}=,]', body)
    pos = 0

    def value():
        nonlocal pos
        tok = tokens[pos]
        if tok == "{":
            pos += 1
            items, keyed = [], {}
            while tokens[pos] != "}":
                if re.match(r"[A-Za-z_]", tokens[pos]) and tokens[pos + 1] == "=":
                    key = tokens[pos]
                    pos += 2
                    keyed[key] = value()
                else:
                    items.append(value())
                if tokens[pos] == ",":
                    pos += 1
            pos += 1
            return keyed if keyed else items
        pos += 1
        if tok.startswith('"'):
            return tok[1:-1]
        if tok in ("true", "false"):
            return tok == "true"
        return float(tok)

    return value()


def _rows(flat, width):
    return [list(flat[i:i + width]) for i in range(0, len(flat), width)]


def load_clip(source, venue=None):
    """A clip as the game sees it: a huss_export.sample() dict, or a path to the exported .json or
    the generated .luau. Always returns rot as frames x joints x (x, y, z, w).
    A clip with a camera per venue plays the track of the venue the show-off is in: `venue` picks it
    ("party", "overtime"; None = the clip's default track, as for a clip with one camera). Every
    track is also kept in `cameras` by venue id, with its aim points where the clip has them."""
    if isinstance(source, dict):
        data = dict(source)
    else:
        path = _absolute(source)
        with open(path, encoding="utf-8") as f:
            text = f.read()
        data = json.loads(text) if path.endswith(".json") else _luau_table(text)
        data["source"] = os.path.relpath(path, REPO).replace(os.sep, "/")
    frames, joints = int(data["frames"]), list(data["joints"])
    rot = data["rot"]
    if rot and not isinstance(rot[0], list):          # the Luau file: one flat list
        width = len(joints) * 4
        rot = [_rows(rot[f * width:(f + 1) * width], 4) for f in range(frames)]
    out = {
        "name": data["name"], "fps": float(data["fps"]), "frames": frames, "duration": float(data["duration"]),
        "hipHeight": float(data["hipHeight"]), "joints": joints, "rot": rot,
        "rootPos": _rows([v for row in data["rootPos"] for v in (row if isinstance(row, list) else [row])], 3),
        "ball": None, "camera": None, "events": [], "source": data.get("source", "(in memory)"),
    }
    b = data.get("ball")
    if b:
        flat = lambda key, w: _rows([v for row in b[key] for v in (row if isinstance(row, list) else [row])], w)  # noqa: E731
        out["ball"] = {"pos": flat("pos", 3), "rot": flat("rot", 4), "inRight": flat("inRight", 3), "inLeft": flat("inLeft", 3),
                       "holdRight": list(b["holdRight"]), "holdLeft": list(b["holdLeft"])}
        for key in ("size", "under"):                 # only in a clip that uses them
            if b.get(key):
                out["ball"][key] = [float(x) for x in b[key]]
    def track(c):
        flat = lambda key, w: _rows([v for row in c[key] for v in (row if isinstance(row, list) else [row])], w)  # noqa: E731
        out = {"pos": flat("pos", 3), "rot": flat("rot", 4), "fov": list(c["fov"]), "cuts": [int(v) for v in c["cuts"]]}
        if c.get("aim"):
            out["aim"] = flat("aim", 3)
        return out

    c = data.get("camera")
    out["cameras"] = {}
    if c:
        out["camera"] = track(c)
        out["cameras"][c.get("venue") or "default"] = out["camera"]
    for name, other in (data.get("cameras") or {}).items():
        out["cameras"][name] = track(other)
    if venue is not None and venue in out["cameras"]:
        out["camera"] = out["cameras"][venue]
    for event in data.get("events", []):
        if isinstance(event, dict):
            out["events"].append((event["name"], float(event["time"])))
        else:
            out["events"].append((event[0], float(event[1])))
    return out


def load_rig(path):
    """A rig spec (assets/blender/rigs/*.json) ready for replay: joint frames as CFrames,
    accessories (if the spec has them) as CFrames in their part's space."""
    path = _absolute(path)
    with open(path, encoding="utf-8") as f:
        spec = json.load(f)
    rig = {"name": spec.get("name", os.path.basename(path)), "path": path,
           "hipHeight": float(spec["hipHeight"]), "rootSize": tuple(spec["rootSize"]), "scale": float(spec.get("scale", 1)),
           "sizes": {name: tuple(p["size"]) for name, p in spec["parts"].items()}, "joints": [], "accessories": []}
    for j in spec["joints"]:
        f0 = CF.from12(j["a0cf"]) if "a0cf" in j else CF(p=j["a0"])
        f1 = CF.from12(j["a1cf"]) if "a1cf" in j else CF(p=j["a1"])
        rig["joints"].append({"name": j["name"], "parent": j["parent"], "child": j["child"], "f0": f0, "f1inv": f1.inv()})
    for a in spec.get("accessories", []):
        rig["accessories"].append({"name": a["name"], "type": a.get("type", ""), "part": a["part"], "size": tuple(a["size"]),
                                   "cf": CF.from12(a["cframe"])})
    return rig


# ---- the game's playback --------------------------------------------------------------------------

def keep_altitude(clip, event="takeoff"):
    """As the game's ClipPlayer:keepAltitude (the Meteor Dunk opts in, Moves.luau): the clip's climb
    above its root height on `event` is not scaled by reach. Returns the clip."""
    t = dict(clip["events"]).get(event)
    frame = min(clip["frames"] - 1, max(0, int(round(t * clip["fps"])))) if t is not None else 0
    clip["altitude_base"] = clip["rootPos"][frame][1]
    return clip


def drop(clip, i0, i1, a, reach):
    """ClipPlayer:drop: how far below reach x the clip's place the root, a ball on its own path, the
    camera's eye and its aim go on this frame (0 unless keep_altitude)."""
    base = clip.get("altitude_base")
    if base is None:
        return 0.0
    d0 = max(0.0, clip["rootPos"][i0][1] - base) * (reach - 1)
    d1 = max(0.0, clip["rootPos"][i1][1] - base) * (reach - 1)
    return d0 + (d1 - d0) * a


def smooth(a, b, x):
    t = min(1.0, max(0.0, (x - a) / (b - a)))
    return t * t * (3 - 2 * t)


def at(clip, t):
    """ClipPlayer:at: the two frames around clip time t and how far between them (0-based)."""
    f = min(max(t * clip["fps"], 0.0), clip["frames"] - 1)
    i = int(math.floor(f))
    if i >= clip["frames"] - 1:
        return clip["frames"] - 1, clip["frames"] - 1, 0.0
    return i, i + 1, f - i


def frame_time(frame):
    """The clip time of a frame index at 30 fps, nudged past float rounding so ClipPlayer lands on it."""
    return frame / 30.0 + 1e-6


def shot_at(clip, t):
    best = None
    for name, time in clip["events"]:
        if name.startswith("shot_") and time <= t + 1e-9:
            best = name[5:]
    return best or "?"


def _sole(cf, size):
    """CharacterFX sole(): the bottom face's x and z, and the lowest y the foot's box reaches."""
    R = cf.R
    low = cf.p[1] - (abs(R[1][0]) * size[0] + abs(R[1][1]) * size[1] + abs(R[1][2]) * size[2]) / 2
    face = cf.point((0, -size[1] / 2, 0))
    return (face[0], low, face[2])


def pose(clip, rig, t):
    """Everything the game shows at clip time t, in root space. Returns a dict:
    parts {name: CF}, sizes, accessories [(name, type, CF, size)], ball (position, radius),
    camera (CF, vertical fov) or None, reach, blend, exact."""
    i0, i1, a = at(clip, t)
    reach = rig["hipHeight"] / clip["hipHeight"]
    down = drop(clip, i0, i1, a, reach)
    blend = min(smooth(0, BLEND_IN, t), 1 - smooth(clip["duration"] - BLEND_OUT, clip["duration"], t))
    names = clip["joints"]
    rs = rig["rootSize"]
    parts = {"HumanoidRootPart": CF(p=(0.0, rig["hipHeight"] + rs[1] / 2, 0.0))}
    for joint in rig["joints"]:
        k = names.index(joint["name"])
        q = slerp(clip["rot"][i0][k], clip["rot"][i1][k], a)
        transform = CF.of(q)
        if joint["name"] == "Root":
            root = _lerp3(clip["rootPos"][i0], clip["rootPos"][i1], a)
            transform = CF(p=(root[0] * reach, root[1] * reach - down, root[2] * reach)) * transform
        parts[joint["child"]] = parts[joint["parent"]] * joint["f0"] * transform * joint["f1inv"]
    accessories = [(acc["name"], acc["type"], parts[acc["part"]] * acc["cf"], acc["size"]) for acc in rig["accessories"]]
    out = {"t": t, "frame": i0 + a, "parts": parts, "sizes": rig["sizes"], "accessories": accessories,
           "reach": reach, "blend": blend, "exact": blend >= 0.999, "ball": None, "camera": None}

    track = clip["ball"]
    if track:
        sizes = track.get("size")
        sized = 1.0 + (sizes[i0] + (sizes[i1] - sizes[i0]) * a - 1.0) * blend if sizes else 1.0   # eased with the clip
        base = BALL_RADIUS * rig["scale"]
        radius = base * sized
        p = _lerp3(track["pos"][i0], track["pos"][i1], a)
        target = (p[0] * reach, radius + (p[1] - BALL_RADIUS * sized) * reach - down, p[2] * reach)
        hold_r = track["holdRight"][i0] + (track["holdRight"][i1] - track["holdRight"][i0]) * a
        if hold_r > 0:
            hand = parts["RightHand"].point(tuple(v * rig["scale"] for v in _lerp3(track["inRight"][i0], track["inRight"][i1], a)))
            target = _lerp3(target, hand, hold_r)
        hold_l = track["holdLeft"][i0] + (track["holdLeft"][i1] - track["holdLeft"][i0]) * a
        if hold_l > 0:
            hand = parts["LeftHand"].point(tuple(v * rig["scale"] for v in _lerp3(track["inLeft"][i0], track["inLeft"][i1], a)))
            target = _lerp3(target, hand, hold_l)
        unders = track.get("under")
        under = unders[i0] + (unders[i1] - unders[i0]) * a if unders else 0.0
        if under > 0:                                  # CharacterFX underSoles: his soles on its top
            soles = [_sole(parts[n], rig["sizes"][n]) for n in ("RightFoot", "LeftFoot")]
            mid = _lerp3(soles[0], soles[1], 0.5)
            half = math.hypot(soles[0][0] - soles[1][0], soles[0][2] - soles[1][2]) / 2
            spot = (mid[0], min(soles[0][1], soles[1][1]) - math.sqrt(max(0.0, radius * radius - half * half)), mid[2])
            target = _lerp3(target, spot, under)
        on_floor = p[1] <= BALL_RADIUS * sized + 0.03
        if (on_floor and under <= 0) or target[1] < radius:
            target = (target[0], radius, target[2])
        elif on_floor and under < 1:                    # pulled to the floor by as much as he does not stand on it
            target = (target[0], target[1] + (radius - target[1]) * (1 - under), target[2])
        if blend < 1:
            carry = parts["RightHand"].point((0, -0.55 * rig["scale"] - base * 0.35, -0.2 * rig["scale"]))
            target = _lerp3(carry, target, blend)
        out["ball"] = (target, radius)

    cam = clip["camera"]
    if cam:
        cuts = set(cam["cuts"])
        if a <= 0 or i1 in cuts:
            pos, q, fov = cam["pos"][i0], cam["rot"][i0], cam["fov"][i0]
        else:
            pos = _lerp3(cam["pos"][i0], cam["pos"][i1], a)
            q = slerp(cam["rot"][i0], cam["rot"][i1], a)
            fov = cam["fov"][i0] + (cam["fov"][i1] - cam["fov"][i0]) * a
        out["camera"] = (CF.of(q, (pos[0] * reach, pos[1] * reach - down, pos[2] * reach)), float(fov))
    return out


def project(camera, fov, aspect, point, render=REAL_SCREEN):
    """Where a root-space point lands in the viewport: (x from left, y from top, depth in studs).
    Roblox's FieldOfView is vertical, so the vertical framing is the same at every aspect.
    `render` is the rectangle the field of view spans (REAL_SCREEN, or EMULATOR_750x381 to match
    Camera:WorldToViewportPoint and the picture in Studio's device emulator)."""
    x, y, z = camera.inv().point(point)
    depth = -z
    if depth <= 1e-6:
        return (float("nan"), float("nan"), depth)
    x0, y0, x1, y1 = render
    k = math.tan(math.radians(fov) / 2)
    a = aspect * (x1 - x0) / (y1 - y0)            # the aspect of the rectangle the picture fills
    u, v = 0.5 + 0.5 * x / (depth * k * a), 0.5 - 0.5 * y / (depth * k)
    return (x0 + (x1 - x0) * u, y0 + (y1 - y0) * v, depth)


def _box(camera, fov, aspect, points, render=REAL_SCREEN):
    xs, ys = [], []
    for p in points:
        u, v, d = project(camera, fov, aspect, p, render)
        if d > 0:
            xs.append(u)
            ys.append(v)
    return [min(xs), min(ys), max(xs), max(ys)] if xs else None


def bars_for(width, height):
    """The letterbox bar (share of the height, top and again at the bottom) the game draws on this
    viewport, if it was measured; else the desktop design value 64 / 720."""
    ui = MEASURED_UI.get((int(width), int(height)))
    return ui["bars"] if ui else 64 / 720


def framing(clip, rig, frames, aspect=16 / 9, times=None, render=REAL_SCREEN):
    """Per frame: where the body (body parts only), the body plus hair, the body plus every
    accessory and the ball fall in the picture the game shows at this viewport aspect.
    Boxes are [x0, y0, x1, y1] in viewport fractions (y from the top). head_top is the top of the
    Head part, foot_low the lowest point of either foot, height the body box's height."""
    rows = []
    for index, frame in enumerate(frames):
        t = times[index] if times else frame_time(frame)
        s = pose(clip, rig, t)
        if not s["camera"]:
            raise ValueError("the clip has no camera")
        camera, fov = s["camera"]
        body = [c for name in BODY for c in s["parts"][name].corners(s["sizes"][name])]
        hair = body + [c for (_n, kind, cf, size) in s["accessories"] if kind == "Hair" for c in cf.corners(size)]
        every = body + [c for (_n, _k, cf, size) in s["accessories"] for c in cf.corners(size)]
        head = _box(camera, fov, aspect, s["parts"]["Head"].corners(s["sizes"]["Head"]), render)
        feet = [_box(camera, fov, aspect, s["parts"][f].corners(s["sizes"][f]), render) for f in ("RightFoot", "LeftFoot")]
        b = _box(camera, fov, aspect, body, render)
        row = {
            "frame": frame, "t": round(t, 4), "shot": shot_at(clip, t), "exact": s["exact"], "reach": round(s["reach"], 4),
            "camera": {"pos": [round(v, 4) for v in camera.p], "rot": [round(v, 5) for v in camera.q()], "fov": round(fov, 3)},
            "body": [round(v, 4) for v in b], "head_top": round(head[1], 4) if head else None,
            "foot_low": round(max(f[3] for f in feet if f), 4), "left": round(b[0], 4), "right": round(b[2], 4),
            "height": round(b[3] - b[1], 4),
            "hair": [round(v, 4) for v in _box(camera, fov, aspect, hair, render)],
            "all": [round(v, 4) for v in _box(camera, fov, aspect, every, render)],
            "parts": {name: [round(v, 4) for v in s["parts"][name].p] for name in ("HumanoidRootPart",) + BODY},
        }
        if s["ball"]:
            u, v, _d = project(camera, fov, aspect, s["ball"][0], render)
            row["ball"] = [round(u, 4), round(v, 4)]
            row["ball_pos"] = [round(c, 4) for c in s["ball"][0]]
        rows.append(row)
    return rows


def compare(clip, rig_a, rig_b, frames, aspect=16 / 9, render=REAL_SCREEN):
    """framing() for two avatars side by side: [{frame, a: row, b: row}]."""
    ra, rb = framing(clip, rig_a, frames, aspect, render=render), framing(clip, rig_b, frames, aspect, render=render)
    return [{"frame": x["frame"], "a": x, "b": y} for x, y in zip(ra, rb)]


# ---- pictures (Blender) ----------------------------------------------------------------------------

K_ROWS = ((-1, 0, 0), (0, 0, 1), (0, 1, 0))      # v_roblox = K v_blender (huss_rig.RBX_FROM_BL)


def _bl_matrix(cf):
    """A root-space CFrame -> a Blender matrix_world for an object whose mesh is built in the
    part's own Roblox axes: K^-1 * CF (K is a rotation, so K^-1 = K^T)."""
    from mathutils import Matrix, Vector
    Kt = Matrix(K_ROWS).transposed()
    R = Kt @ Matrix(cf.R)
    p = Kt @ Vector(cf.p)
    return Matrix(((R[0][0], R[0][1], R[0][2], p[0]), (R[1][0], R[1][1], R[1][2], p[1]),
                   (R[2][0], R[2][1], R[2][2], p[2]), (0, 0, 0, 1)))


def _material(name, color, alpha=1.0, emission=0.0):
    import bpy
    mat = bpy.data.materials.get(name) or bpy.data.materials.new(name)
    mat.use_nodes = True
    bsdf = next(n for n in mat.node_tree.nodes if n.type == "BSDF_PRINCIPLED")
    bsdf.inputs["Base Color"].default_value = color
    bsdf.inputs["Alpha"].default_value = alpha
    if emission > 0:
        for key in ("Emission Color", "Emission"):
            if key in bsdf.inputs:
                bsdf.inputs[key].default_value = color
                break
        if "Emission Strength" in bsdf.inputs:
            bsdf.inputs["Emission Strength"].default_value = emission
    mat.diffuse_color = color
    if alpha < 1:
        for attr, value in (("surface_render_method", "BLENDED"), ("blend_method", "BLEND")):
            try:
                setattr(mat, attr, value)
            except (AttributeError, TypeError):
                pass
    return mat


def _box_object(name, size, mat, collection):
    import bmesh
    import bpy
    obj = bpy.data.objects.get(name)
    if obj is None:
        mesh = bpy.data.meshes.new(name)
        obj = bpy.data.objects.new(name, mesh)
        collection.objects.link(obj)
    bm = bmesh.new()
    made = bmesh.ops.create_cube(bm, size=1.0)
    for v in made["verts"]:
        v.co = (v.co.x * size[0], v.co.y * size[1], v.co.z * size[2])     # the part's own Roblox axes
    bm.to_mesh(obj.data)
    bm.free()
    obj.data.materials.clear()
    obj.data.materials.append(mat)
    return obj


PART_COLORS = {"LowerTorso": (0.07, 0.08, 0.14, 1), "UpperTorso": (0.04, 0.50, 0.58, 1), "Head": (0.80, 0.52, 0.36, 1),
               "RightFoot": (0.90, 0.10, 0.12, 1), "LeftFoot": (0.10, 0.35, 0.95, 1),
               "RightHand": (0.90, 0.10, 0.12, 1), "LeftHand": (0.10, 0.35, 0.95, 1)}


def _stage(rig, accessories, prefix):
    """Box objects for one avatar (named prefix + part), the ball and accessories."""
    import bpy
    col = bpy.data.collections.get("HUSS_Replay")
    if col is None:
        col = bpy.data.collections.new("HUSS_Replay")
        bpy.context.scene.collection.children.link(col)
    objs = {}
    for name in BODY:
        mat = _material("Replay_" + name, PART_COLORS.get(name, (0.80, 0.52, 0.36, 1)))
        objs[name] = _box_object(prefix + name, [s * 0.99 for s in rig["sizes"][name]], mat, col)
    acc_mat = _material("Replay_Accessory", (0.75, 0.2, 1.0, 1), alpha=0.35, emission=0.6)
    if accessories:
        for acc in rig["accessories"]:
            objs["acc:" + acc["name"]] = _box_object(prefix + "Acc_" + acc["name"], acc["size"], acc_mat, col)
    ball = bpy.data.objects.get(prefix + "Ball")
    if ball is None:
        mesh = bpy.data.meshes.new(prefix + "Ball")
        import bmesh
        bm = bmesh.new()
        bmesh.ops.create_uvsphere(bm, u_segments=24, v_segments=12, radius=BALL_RADIUS * rig["scale"])
        mesh["huss_radius"] = BALL_RADIUS * rig["scale"]
        bm.to_mesh(mesh)
        bm.free()
        for poly in mesh.polygons:
            poly.use_smooth = True
        ball = bpy.data.objects.new(prefix + "Ball", mesh)
        col.objects.link(ball)
        mesh.materials.append(_material("Replay_Ball", (0.85, 0.33, 0.07, 1)))
    objs["ball"] = ball
    mine = set(objs.values())
    for obj in col.objects:                       # another avatar's accessories, from an earlier film()
        obj.hide_render = obj not in mine
    return objs


def _place(objs, s):
    from mathutils import Matrix
    for name in BODY:
        objs[name].matrix_world = _bl_matrix(s["parts"][name])
    for (name, _kind, cf, _size) in s["accessories"]:
        if "acc:" + name in objs:
            objs["acc:" + name].matrix_world = _bl_matrix(cf)
    if s["ball"]:
        k = s["ball"][1] / objs["ball"].data.get("huss_radius", s["ball"][1])   # a clip's ball size
        objs["ball"].matrix_world = Matrix.Translation((-s["ball"][0][0], s["ball"][0][2], s["ball"][0][1])) @ Matrix.Scale(k, 4)


def _camera(camera, fov):
    import bpy
    obj = bpy.data.objects.get("Replay_Cam")
    if obj is None:
        obj = bpy.data.objects.new("Replay_Cam", bpy.data.cameras.new("Replay_Cam"))
        bpy.context.scene.collection.objects.link(obj)
    data = obj.data
    data.sensor_fit = "VERTICAL"          # the game's FieldOfView is vertical
    data.sensor_height = 24.0
    data.lens = data.sensor_height / (2 * math.tan(math.radians(fov) / 2))
    data.clip_start, data.clip_end = 0.1, 2000.0
    obj.matrix_world = _bl_matrix(camera)  # a camera looks down its -Z with +Y up in both programs
    return obj


def film(clip, rig, frames, width=750, aspect=750 / 381, bars=None, title=None, accessories=True, out_dir=None,
         name="replay", hide=("R15", "R15_Body", "Ball"), samples=8, render=REAL_SCREEN):
    """Renders each frame through the clip's camera as the game plays it on `rig`, at a viewport of
    `width` x width/aspect, with the game's vertical field of view (so the vertical framing is right
    at any aspect), and the letterbox drawn as the game draws it (`bars`: share of the height top and
    bottom; default bars_for(width, height)). `render` as in project(): EMULATOR_750x381 reproduces
    Studio's device emulator (a larger picture, cropped to the screen). `title` = (x0, y0, x1, y1) draws the title's text box
    as an outline for the first TITLE_SECONDS (default: the measured box for this viewport, if any).
    Accessories are semi-transparent violet boxes. Objects named in `hide` (the stand-in rig and its
    ball, if the authoring scene is loaded) are hidden while rendering. Returns [png path per frame]."""
    import bpy
    import numpy as np
    scene = bpy.context.scene
    height = int(round(width / aspect))
    if bars is None:
        bars = bars_for(width, height)
    if title is None:
        ui = MEASURED_UI.get((int(width), int(height)))
        title = ui["title"] if ui else None
    out_dir = out_dir or os.path.join(REPO, "review", "replay")
    os.makedirs(out_dir, exist_ok=True)
    r = scene.render
    saved = (r.resolution_x, r.resolution_y, r.resolution_percentage, scene.camera, r.filepath, r.film_transparent)
    hidden = [(o, o.hide_render) for o in (bpy.data.objects.get(n) for n in hide) if o is not None]
    markers = [(m, m.camera) for m in scene.timeline_markers if m.camera is not None]
    for m, _c in markers:
        m.camera = None
    eevee = getattr(scene, "eevee", None)
    saved_samples = getattr(eevee, "taa_render_samples", None)
    if saved_samples is not None:
        eevee.taa_render_samples = samples
    if not any(o.type == "LIGHT" for o in scene.objects):
        sun = bpy.data.objects.new("Replay_Sun", bpy.data.lights.new("Replay_Sun", "SUN"))
        sun.data.energy = 3.0
        sun.rotation_euler = (0.7, 0.2, 0.6)
        scene.collection.objects.link(sun)
    objs = _stage(rig, accessories, "Replay_")
    paths = []
    try:
        for o, _w in hidden:
            o.hide_render = True
        # The picture fills the `render` rectangle; the screen is the part of it inside [0, 1].
        x0, y0, x1, y1 = render
        full_w, full_h = int(round(width * (x1 - x0))), int(round(height * (y1 - y0)))
        left, top = int(round(-x0 * width)), int(round(-y0 * height))
        r.resolution_x, r.resolution_y, r.resolution_percentage = full_w, full_h, 100
        r.film_transparent = False
        for frame in frames:
            t = frame_time(frame) if isinstance(frame, int) else float(frame)
            s = pose(clip, rig, t)
            if isinstance(frame, int):
                scene.frame_set(frame)
            _place(objs, s)
            scene.camera = _camera(*s["camera"])
            bpy.context.view_layer.update()
            path = os.path.join(out_dir, "%s_f%03d.png" % (name, frame if isinstance(frame, int) else int(t * 30)))
            r.filepath = path
            bpy.ops.render.render(write_still=True)
            image = bpy.data.images.load(path, check_existing=False)
            full = np.array(image.pixels[:], dtype=np.float32).reshape(full_h, full_w, 4)
            bpy.data.images.remove(image)
            bottom = full_h - top - height             # rows run bottom-up
            px = np.ascontiguousarray(full[bottom:bottom + height, left:left + width])
            band = int(round(height * bars))
            if band > 0:                          # rows run bottom-up
                px[:band, :, :3] = 0.0
                px[height - band:, :, :3] = 0.0
            if title and t < TITLE_SECONDS:
                x0, y0, x1, y1 = (int(round(title[0] * width)), int(round(title[1] * height)),
                                  int(round(title[2] * width)) - 1, int(round(title[3] * height)) - 1)
                orange = (1.0, 0.55, 0.1)
                for yy in (y0, y1):
                    px[height - 1 - yy, x0:x1 + 1, :3] = orange
                px[height - 1 - y1:height - y0, x0, :3] = orange
                px[height - 1 - y1:height - y0, x1, :3] = orange
            px[:, :, 3] = 1.0
            out = bpy.data.images.new("replay_out", width=width, height=height, alpha=True)
            out.pixels = px.ravel().tolist()
            out.filepath_raw = path
            out.file_format = "PNG"
            out.save()
            bpy.data.images.remove(out)
            paths.append(path)
    finally:
        for o, was in hidden:
            o.hide_render = was
        for m, c in markers:
            m.camera = c
        if saved_samples is not None:
            eevee.taa_render_samples = saved_samples
        (r.resolution_x, r.resolution_y, r.resolution_percentage, scene.camera, r.filepath, r.film_transparent) = saved
    return paths
