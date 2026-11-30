"""Effect STAND-INS for review pictures: flat emissive shapes that fix an effect's shape, size, place,
colour and timing. They are not the game's particles and nothing here is exported.

    import huss_fx
    huss_fx.meteor(take, "party")            # after meteor_dunk.build() and huss_venue.party()
    huss_fx.meteor(take, "overtime", only=[6, 8])
    huss_fx.off()                            # removes every stand-in and puts the scene back

The design is review/showoff-advanced/meteor/FX_AUDIO.md; what is drawn for each state is
FX_STANDINS.md next to it. Everything is placed from the scene at run time: the ball, the rig's
bones, the pelvis speed, meteor_dunk's SLAM_SPOT and event frames, the venue's ring. Only the state
windows of FX_STANDINS.md are written here as frames.

How it works: meteor() samples the take once (every frame), then a frame-change handler rebuilds the
stand-in meshes for the current frame from those samples and fixed random tables, so any single
frame renders the same picture in any order. Camera-facing pieces face huss_fx.VIEW["camera"] when
it is set, otherwise the shot camera of that frame (huss_rig.camera_at).

Root space throughout (huss_rig): x = his right, y = up from the stage, z = behind him (the crowd is
at -z). Colours are the sheet's sRGB values; strengths multiply GAIN.
"""
import math
import random

import bpy
from mathutils import Vector
from mathutils.bvhtree import BVHTree

import huss_rig

COLLECTION = "HUSS_FX"
GAIN = 5.0                     # emission of a stand-in at strength 1
FIREBALL_ACROSS = 2.4        # NOTES_v3 item 8
FIREBALL_STRETCH = 1.3       # along the travel, forward only
BOW_SHOCK = 3.0              # the crescent's distance ahead of the ball
BOW_RADIUS = 1.3             # the crescent's own radius
LENS_SECTOR = 55.0           # degrees either side of the impact lens's bearing: no chunks thrown there, crown kept low
LOW = 0.6                    # knee height: the most a floor effect may stand between the lens and him
LAUNCH_WIDTH = 1.0           # NOTES_v3 item 10
POOL_FROM = 70               # NOTES_v3 item 11: the light pool at SLAM_SPOT grows from here to the impact
FLOOR = 0.04                   # flat floor pieces sit this far above the stage top (y = 0)

WHITE, FLAME, ORANGE, EMBER = (255, 244, 214), (255, 196, 84), (255, 110, 40), (214, 52, 18)
SMOKE, GOLD, DUST, CHAR, PALE = (38, 34, 40), (255, 211, 77), (120, 112, 104), (30, 22, 20), (225, 228, 236)
EMBER_GLOW, TRAIL_SMOKE = (255, 150, 60), (150, 140, 135)     # NOTES_v3: the ball's ember glow; the pale smoke the meteor leaves

# The state windows (FX_STANDINS.md). Everything else is read from the scene.
STATES = {
    1: ("EMBER", 2, 33), 2: ("GATHER", 15, 30), 3: ("LAUNCH", 33, 58), 4: ("RING UP", 48, 56),
    5: ("IGNITE", 58, 68), 6: ("METEOR", 68, 90), 7: ("RING DOWN", 77, 88), 8: ("IMPACT", 90, 123),
    9: ("AFTERMATH", 93, 156),
}

VIEW = {"camera": None}        # set to a camera object to face that camera instead of the shot's
_S = {}                        # samples, tables and saved scene state while the stand-ins are on
NOTES = []                     # what was drawn on the last update: (state, what, size dict)


# ---- colour and timing helpers -----------------------------------------------------------------
def _lin(c):
    def one(v):
        v = v / 255.0
        return v / 12.92 if v <= 0.04045 else ((v + 0.055) / 1.055) ** 2.4
    return Vector((one(c[0]), one(c[1]), one(c[2])))


def _mix(a, b, u):
    return a.lerp(b, max(0.0, min(1.0, u)))


def _ramp(stops, u):
    """stops = [(u, colour 0-255), ...] -> a linear colour."""
    u = max(stops[0][0], min(stops[-1][0], u))
    for (u0, c0), (u1, c1) in zip(stops, stops[1:]):
        if u <= u1:
            return _mix(_lin(c0), _lin(c1), (u - u0) / max(1e-6, u1 - u0))
    return _lin(stops[-1][1])


def _clamp(u):
    return max(0.0, min(1.0, u))


def _u(f, a, b):
    return _clamp((f - a) / float(b - a))


def _smooth(u):
    u = _clamp(u)
    return u * u * (3 - 2 * u)


def _out(u, p=2.0):
    return 1 - (1 - _clamp(u)) ** p


# ---- geometry -----------------------------------------------------------------------------------
class _Mesh:
    """Triangles in root space with a linear RGBA per vertex (rgb already times strength)."""

    def __init__(self):
        self.v, self.f, self.c = [], [], []

    def vert(self, p, rgb, s, a):
        self.v.append(Vector(p))
        k = s * GAIN
        self.c.append((rgb[0] * k, rgb[1] * k, rgb[2] * k, _clamp(a)))
        return len(self.v) - 1

    def tri(self, a, b, c):
        self.f.append((a, b, c))

    def quad(self, a, b, c, d):
        self.f.append((a, b, c))
        self.f.append((a, c, d))


def disc(m, centre, u, v, rx, ry, stops, seg=28, ry_back=None):
    """An ellipse in the plane (u, v) with a radial gradient: stops = [(r fraction, rgb, s, a)]."""
    centre, u, v = Vector(centre), Vector(u).normalized(), Vector(v).normalized()
    first = stops[0]
    c0 = m.vert(centre, first[1], first[2], first[3])
    rings = []
    for frac, rgb, s, a in stops[1:]:
        ring = []
        for i in range(seg):
            t = 2 * math.pi * i / seg
            yr = ry if (ry_back is None or math.sin(t) >= 0) else ry_back
            ring.append(m.vert(centre + u * (math.cos(t) * rx * frac) + v * (math.sin(t) * yr * frac), rgb, s, a))
        rings.append(ring)
    for i in range(seg):
        j = (i + 1) % seg
        m.tri(c0, rings[0][i], rings[0][j])
        for inner, outer in zip(rings, rings[1:]):
            m.quad(inner[i], outer[i], outer[j], inner[j])


def annulus(m, centre, u, v, radius, width, rgb, s, a, seg=96, start=0.0, end=2 * math.pi):
    """A soft-edged ring in the plane (u, v): bright on its radius, clear at radius +- width/2."""
    centre, u, v = Vector(centre), Vector(u).normalized(), Vector(v).normalized()
    loops = [(max(0.0, radius - width / 2), 0.0), (radius, a), (radius + width / 2, 0.0)]
    full = end - start >= 2 * math.pi - 1e-6
    n = seg if full else max(2, int(seg * (end - start) / (2 * math.pi)) + 1)
    rows = []
    for r, alpha in loops:
        row = []
        for i in range(n):
            t = start + (end - start) * i / (n if full else n - 1)
            row.append(m.vert(centre + u * (math.cos(t) * r) + v * (math.sin(t) * r), rgb, s, alpha))
        rows.append(row)
    for i in range(n if full else n - 1):
        j = (i + 1) % n
        for inner, outer in zip(rows, rows[1:]):
            m.quad(inner[i], outer[i], outer[j], inner[j])


SOFT = ((-1.0, 0.0), (-0.5, 0.8), (0.0, 1.0), (0.5, 0.8), (1.0, 0.0))
FULL = ((-1.0, 0.0), (-0.85, 0.9), (-0.4, 1.0), (0.0, 1.0), (0.4, 1.0), (0.85, 0.9), (1.0, 0.0))     # reads at its full width


def ribbon(m, points, widths, colours, eye, profile=SOFT):
    """A camera-facing strip through `points`; colours = [(rgb, s, a)] per point. Soft sides."""
    pts = [Vector(p) for p in points]
    across = [k for k, _w in profile]
    fade = [w for _k, w in profile]
    prev = None
    for i, p in enumerate(pts):
        t = (pts[min(i + 1, len(pts) - 1)] - pts[max(i - 1, 0)])
        if t.length < 1e-6:
            t = Vector((0, 1, 0))
        side = t.cross(p - eye)
        if side.length < 1e-6:
            side = t.orthogonal()
        side.normalize()
        rgb, s, a = colours[i]
        row = [m.vert(p + side * (k * widths[i] / 2), rgb, s, a * w) for k, w in zip(across, fade)]
        if prev is not None:
            for k in range(len(across) - 1):
                m.quad(prev[k], row[k], row[k + 1], prev[k + 1])
        prev = row


def outline(m, view, anchor, along, points, centre, stops):
    """A camera-facing shape from an outline [(sx, sy)] in card units (y = `along` on screen) round
    `anchor`, shaded in rings scaled about `centre` (sx, sy); stops = [(fraction, rgb, s, a)]."""
    x, y = view.card_axes(anchor, along)
    anchor = Vector(anchor)

    def at(sx, sy):
        return anchor + x * sx + y * sy
    c0 = m.vert(at(*centre), stops[0][1], stops[0][2], stops[0][3])
    rings = []
    for frac, rgb, s, a in stops[1:]:
        rings.append([m.vert(at(centre[0] + (px - centre[0]) * frac, centre[1] + (py - centre[1]) * frac), rgb, s, a) for px, py in points])
    n = len(points)
    for i in range(n):
        j = (i + 1) % n
        m.tri(c0, rings[0][i], rings[0][j])
        for inner, outer in zip(rings, rings[1:]):
            m.quad(inner[i], outer[i], outer[j], inner[j])


def tube_arc(m, centre, radius, tube, a0, a1, rgb, s, a, seg=8, sides=6, drop=0.0, push=0.0, scale=1.0):
    """A piece of a horizontal torus round `centre` (vertical axis), from angle a0 to a1. `push`
    moves the piece outward, `drop` down, `scale` shrinks it about its own middle."""
    centre = Vector(centre)
    mid = (a0 + a1) / 2
    middle = centre + Vector((math.cos(mid) * (radius + push), -drop, math.sin(mid) * (radius + push)))
    rows = []
    for i in range(seg + 1):
        t = a0 + (a1 - a0) * i / seg
        out = Vector((math.cos(t), 0, math.sin(t)))
        spine = centre + out * (radius + push) + Vector((0, -drop, 0))
        spine = middle + (spine - middle) * scale
        row = []
        for k in range(sides):
            q = 2 * math.pi * k / sides
            row.append(m.vert(spine + (out * math.cos(q) + Vector((0, 1, 0)) * math.sin(q)) * tube * scale, rgb, s, a))
        rows.append(row)
    for r0, r1 in zip(rows, rows[1:]):
        for k in range(sides):
            m.quad(r0[k], r1[k], r1[(k + 1) % sides], r0[(k + 1) % sides])


def cube(m, centre, size, turn, rgb, s, a):
    centre = Vector(centre)
    corners = []
    for x in (-1, 1):
        for y in (-1, 1):
            for z in (-1, 1):
                corners.append(m.vert(centre + turn @ (Vector((x, y, z)) * size / 2), rgb, s, a))
    for q in ((0, 1, 3, 2), (4, 6, 7, 5), (0, 4, 5, 1), (2, 3, 7, 6), (0, 2, 6, 4), (1, 5, 7, 3)):
        m.quad(*[corners[i] for i in q])


class _View:
    def __init__(self, cam):
        mw = cam.matrix_world
        self.eye = huss_rig.to_rbx(mw.translation)
        self.right = huss_rig.to_rbx(mw.col[0].xyz).normalized()
        self.up = huss_rig.to_rbx(mw.col[1].xyz).normalized()

    def card_axes(self, p, along=None):
        """Axes (x, y) of a camera-facing card at p; with `along`, y follows that direction on screen."""
        d = (Vector(p) - self.eye).normalized()
        up = Vector(along) if along is not None and Vector(along).length > 1e-6 else self.up
        y = up - d * up.dot(d)
        if y.length < 1e-4:
            y = self.up - d * self.up.dot(d)
        y.normalize()
        x = y.cross(d).normalized()
        return x, y


def blob(m, view, p, rx, ry, stops, along=None, seg=20, ry_back=None):
    x, y = view.card_axes(p, along)
    disc(m, p, x, y, rx, ry, stops, seg=seg, ry_back=ry_back)


def square(m, view, p, size, rgb, s, a, spin=0.0):
    x, y = view.card_axes(p)
    c, sn = math.cos(spin), math.sin(spin)
    x, y = x * c + y * sn, y * c - x * sn
    h = size / 2
    i = [m.vert(Vector(p) + (x * dx + y * dy) * h, rgb, s, a) for dx, dy in ((-1, -1), (1, -1), (1, 1), (-1, 1))]
    m.quad(*i)


def star(m, view, p, size, rgb, s, a):
    """A white point: a soft core and four thin spikes, `size` across."""
    x, y = view.card_axes(p)
    blob(m, view, p, size * 0.22, size * 0.22, [(0, rgb, s, a), (0.5, rgb, s, a), (1, rgb, s * 0.5, 0.0)])
    for axis, cross in ((x, y), (y, x)):
        c = m.vert(p, rgb, s, a)
        ends = [m.vert(Vector(p) + axis * (k * size / 2), rgb, s, 0.0) for k in (-1, 1)]
        sides = [m.vert(Vector(p) + cross * (k * size * 0.05), rgb, s, a * 0.6) for k in (-1, 1)]
        for e in ends:
            m.tri(c, sides[0], e)
            m.tri(c, e, sides[1])


def flame_stops(core, s, edge_alpha=0.0):
    """White-hot core -> flame -> orange edge, clear at the edge."""
    return [(0, _lin(WHITE), s * 1.4, core), (0.35, _lin(WHITE), s * 1.2, core), (0.6, _lin(FLAME), s, 0.95 * core),
            (0.85, _lin(ORANGE), s * 0.8, 0.6 * core), (1.0, _lin(ORANGE), s * 0.5, edge_alpha)]


def soft_stops(rgb, s, a):
    return [(0, rgb, s, a), (0.5, rgb, s, a * 0.75), (1.0, rgb, s * 0.6, 0.0)]


# ---- sampling the take ----------------------------------------------------------------------------
BODY_BONES = ("LowerTorso", "UpperTorso", "Head", "RightUpperArm", "RightLowerArm", "RightHand", "LeftUpperArm",
              "LeftLowerArm", "LeftHand", "RightUpperLeg", "RightLowerLeg", "RightFoot", "LeftUpperLeg", "LeftLowerLeg", "LeftFoot")


def _sample(scene, rig, ball, last):
    data = {k: [] for k in ("ball", "pelvis", "head", "chest", "shR", "shL", "feet", "points")}
    for f in range(0, last + 1):
        scene.frame_set(f)
        pb = rig.pose.bones
        w = lambda v: huss_rig.to_rbx(rig.matrix_world @ v)
        data["ball"].append(huss_rig.to_rbx(ball.matrix_world.translation))
        data["pelvis"].append(w(pb["LowerTorso"].head))
        data["head"].append((w(pb["Head"].head) + w(pb["Head"].tail)) / 2)
        data["chest"].append((w(pb["UpperTorso"].head) + w(pb["UpperTorso"].tail)) / 2)
        data["shR"].append(w(pb["RightUpperArm"].head))
        data["shL"].append(w(pb["LeftUpperArm"].head))
        data["feet"].append((w(pb["RightFoot"].head) + w(pb["RightFoot"].tail) + w(pb["LeftFoot"].head) + w(pb["LeftFoot"].tail)) / 4)
        data["points"].append([w(pb[b].head) for b in BODY_BONES] + [w(pb[b].tail) for b in BODY_BONES])
    fps = scene.render.fps

    def vel(track):
        out = []
        for f in range(len(track)):
            a, b = track[max(0, f - 1)], track[min(len(track) - 1, f + 1)]
            span = min(len(track) - 1, f + 1) - max(0, f - 1)
            out.append((b - a) * (fps / span) if span else Vector())
        return out
    data["vel"] = vel(data["pelvis"])
    data["bvel"] = vel(data["ball"])
    return data


def _ring_of(name, default):
    """(centre, radius, thickness) of a venue ring object, measured from its mesh."""
    obj = bpy.data.objects.get(name)
    if obj is None or obj.type != "MESH" or not obj.data.vertices:
        return default
    pts = [huss_rig.to_rbx(obj.matrix_world @ v.co) for v in obj.data.vertices]
    lo = Vector((min(p.x for p in pts), min(p.y for p in pts), min(p.z for p in pts)))
    hi = Vector((max(p.x for p in pts), max(p.y for p in pts), max(p.z for p in pts)))
    thick = hi.y - lo.y
    return (lo + hi) / 2, (hi.x - lo.x) / 2 - thick / 2, thick


def _tables(seed=1987):
    rng = random.Random(seed)
    t = {}
    t["ember_sparks"] = [(rng.uniform(-0.35, 0.35), rng.uniform(-0.35, 0.35), rng.uniform(0, 6.28)) for _ in range(64)]
    t["gather"] = [rng.uniform(-0.1, 0.1) for _ in range(10)]
    t["dust"] = [(i * 2 * math.pi / 16 + rng.uniform(-0.12, 0.12), rng.uniform(0.85, 1.15)) for i in range(16)]
    t["ignite_sparks"] = [Vector((rng.uniform(-1, 1), rng.uniform(-0.6, 1), rng.uniform(-1, 1))).normalized() for _ in range(10)]
    t["cracks"] = []
    base = rng.uniform(0, 2 * math.pi)
    for i in range(9):
        a = base + i * 2 * math.pi / 9 + rng.uniform(-0.25, 0.25)
        t["cracks"].append((a, rng.uniform(5, 11), rng.uniform(-0.25, 0.25), rng.uniform(0.35, 0.65)))
    t["chunks"] = []
    for i in range(14):
        a = i * 2 * math.pi / 14 + rng.uniform(-0.15, 0.15)
        t["chunks"].append((a, rng.uniform(30, 45), math.radians(rng.uniform(50, 70)), rng.uniform(0.5, 0.9),
                            Vector((rng.uniform(-1, 1), rng.uniform(-1, 1), rng.uniform(-1, 1))).normalized(), rng.uniform(6, 14)))
    t["impact_dust"] = [(i * 2 * math.pi / 14 + rng.uniform(-0.15, 0.15), rng.uniform(0.8, 1.2)) for i in range(14)]
    t["after_embers"] = sorted([(rng.uniform(94, 132), rng.uniform(0.3, 2.6), rng.uniform(0, 6.28), rng.uniform(1.5, 2.5),
                                 rng.uniform(14, 18)) for _ in range(12)])
    t["pound"] = [(rng.uniform(0, 6.28), rng.uniform(3, 7), rng.uniform(8, 14)) for _ in range(12)]
    t["puff"] = [rng.uniform(-0.08, 0.08) for _ in range(5)]
    return t


# ---- the states ---------------------------------------------------------------------------------
def _note(state, what, **size):
    NOTES.append((state, what, {k: (round(v, 2) if isinstance(v, float) else v) for k, v in size.items()}))


def _trail_anchor(f, d, gap=0.35):
    """The point just behind the body along the travel direction d (the body's trailing extreme),
    centred on the line through the feet."""
    pts = _S["data"]["points"][f]
    feet = _S["data"]["feet"][f]
    depth = max(p.dot(-d) for p in pts)
    return feet + (-d) * (depth - feet.dot(-d) + gap)


def _travel(f, track="vel", minimum=5.0, default=(0, -1, 0)):
    v = _S["data"][track][f]
    return (v.normalized() if v.length > minimum else Vector(default)), v.length


def s1_ember(f, g, sm, view):
    a, b = STATES[1][1], STATES[1][2]
    if not a <= f <= b + 3:
        return
    level = _smooth(_u(f, a, b - 3)) * (1 - _u(f, b, b + 3))
    ball = _S["data"]["ball"][f]
    life, every = 14, 4
    for k, n in enumerate(range(a - life, b + 1, every)):
        age = f - n
        if not 0 <= age < life or n < a:
            continue
        dx, dz, spin = _S["t"]["ember_sparks"][k % 64]
        u = age / life
        p = ball + Vector((dx * (0.5 + u), 0.8 + 2.0 * u, dz * (0.5 + u)))
        square(g, view, p, 0.25, _ramp([(0, FLAME), (1, ORANGE)], u), 1.2 * level, (1 - u) * level, spin + u * 3)
    _note(1, "ball glow orange + point light; sparks", glow=level, spark_size=0.25, spark_rise=2.0)


def s2_gather(f, g, sm, view):
    a, b = STATES[2][1], STATES[2][2]
    hold = _S["ev"]["takeoff"]
    if not a <= f <= hold:
        return
    u = _u(f, a, b)
    mark = _S["mark"]
    flat = (Vector((1, 0, 0)), Vector((0, 0, 1)))
    # the glow disc under him (held to the launch)
    glow = 0.5 * _smooth(u)
    disc(g, mark + Vector((0, FLOOR, 0)), *flat, 3.0, 3.0, soft_stops(_lin(FLAME), glow, min(1, glow * 1.6)))
    if f <= b:
        r = 12.0 + (1.5 - 12.0) * u
        s = 0.5 + 0.5 * u
        annulus(g, mark + Vector((0, FLOOR + 0.01, 0)), *flat, r, 0.35, _lin(FLAME), s, min(1.0, 0.6 + 0.4 * u))
        for i in range(10):
            ang = i * 2 * math.pi / 10 + 0.9 * u + _S["t"]["gather"][i]
            re = 11.0 + (1.6 - 11.0) * _out(u, 1.4)
            p = mark + Vector((math.cos(ang) * re, 0.2, math.sin(ang) * re))
            square(g, view, p, 0.3, _lin(FLAME), 1.0, min(1, 3 * u + 0.2) * (1 - _u(f, b - 1, b + 0.5)), ang)
        _note(2, "floor ring, ten embers, glow disc", ring_radius=r, ring_width=0.35, strength=s, glow_radius=3.0,
              glow_strength=glow, top=0.35)
    else:
        _note(2, "glow disc held to the launch", glow_radius=3.0, glow_strength=glow)


def s3_launch(f, g, sm, view):
    t0 = _S["ev"]["takeoff"]
    a, b = t0, STATES[3][2]
    impact = _S["ev"]["impact"]
    mark = _S["mark"]
    flat = (Vector((1, 0, 0)), Vector((0, 0, 1)))
    if not a <= f < impact:
        return
    # scorch mark: stays until the impact
    disc(sm, mark + Vector((0, FLOOR - 0.01, 0)), *flat, 2.5, 2.5,
         [(0, _lin(CHAR), 1.0 / GAIN, 0.35), (0.7, _lin(CHAR), 1.0 / GAIN, 0.3), (1.0, _lin(CHAR), 1.0 / GAIN, 0.0)])     # a faint mark
    heat = 1 - _u(f, a, b - 1)
    if heat > 0:
        rim = _ramp([(0, WHITE), (0.25, FLAME), (0.6, ORANGE), (1, EMBER)], 1 - heat)
        annulus(g, mark + Vector((0, FLOOR, 0)), *flat, 2.3, 0.6, rim, 0.3 + 0.9 * heat, min(1, 0.2 + heat))
    _note(3, "faint dark mark (stays to impact) with hot rim", radius=2.5, rim_heat=heat)
    if f > b:
        return
    # the ring
    u = _u(f, a, a + 10)
    if f <= a + 10:
        r = 1.5 + (18 - 1.5) * _out(u, 2.5)
        width = 0.4 + (0.15 - 0.4) * u
        annulus(g, mark + Vector((0, FLOOR + 0.02, 0)), *flat, r, width * 2, _ramp([(0, WHITE), (1, FLAME)], u), 1.2, 1 - u)
        _note(3, "floor ring", radius=r, width=width, alpha=1 - u)
    # the dust skirt
    ud = _u(f, a, a + 16)
    if ud < 1:
        for ang, k in _S["t"]["dust"]:
            rr = (2 + 7 * _out(ud, 2)) * k
            rad = 1.2 + 1.0 * ud
            hh = min(0.8, 0.6 * rad)
            p = mark + Vector((math.cos(ang) * rr, hh, math.sin(ang) * rr))
            blob(sm, view, p, rad, hh, soft_stops(_lin(DUST), 0.35 / GAIN * 3, 0.55 * (1 - ud) * min(1, 4 * ud + 0.3)), along=Vector((0, 1, 0)))
        _note(3, "dust skirt (16 blobs)", reach=(2 + 7 * _out(ud, 2)), blob_radius=1.2 + ud, top=2 * min(0.8, 0.6 * (1.2 + ud)))
    # the launch streak: 0.3 s of travel below his feet, while he is fast
    d, speed = _travel(f, default=(0, 1, 0))
    if f >= t0 and speed >= 20 and d.y > 0.3:
        anchor = _trail_anchor(f, d, gap=0.1)
        length = speed * 0.3
        n = 10
        pts, widths, cols = [], [], []
        for i in range(n + 1):
            k = i / n
            pts.append(anchor - d * (length * k))
            widths.append(LAUNCH_WIDTH * (1 - k))
            cols.append((_ramp([(0, WHITE), (0.45, FLAME), (0.75, ORANGE), (1, ORANGE)], k), 1.3, 1 - k ** 1.5))
        ribbon(g, pts, widths, cols, view.eye)
        _note(3, "launch streak", length=length, width=LAUNCH_WIDTH, speed=speed)


def _ring_geometry():
    return _S["ring"]


def s4_ring_up(f, g, sm, view):
    up, down = _S["ev"]["ringup"], _S["ev"]["ringdown"]
    centre, radius, thick = _ring_geometry()
    if _S["venue"] == "party" and up <= f <= down:
        hot = f < up + 2
        rgb = _lin(WHITE) if hot else _lin(FLAME)
        s, a = (1.6, 1.0) if hot else (0.6 * 1.6, 0.9)
        if f >= down and 7 in _S["only"]:
            pass                                   # the ring down state takes over on its frame
        else:
            for k in range(20):
                a0 = k * 2 * math.pi / 20 + 0.04
                tube_arc(g, centre, 13.0 if radius is None else radius, 0.25, a0, a0 + 2 * math.pi / 20 - 0.08, rgb, s, a)
            _note(4, "party ring of fire, twenty segments", radius=radius, tube=0.25, white=hot)
    if _S["venue"] == "overtime" and up <= f <= up + 6:
        u = _u(f, up, up + 6)
        w = math.sin(math.pi * u)
        _gold(w)
        # the chase: a white-gold arc running once round the ring
        head = 2 * math.pi * _out(u, 1.5) - math.pi / 2
        tube_arc(g, centre, radius, thick * 0.7, head - 1.1, head, _lin(WHITE), 1.6 * w + 0.4, 0.9 * w + 0.1, seg=16)
        _note(4, "gold ring flare + chase", flare=w)
    a, b = up, STATES[4][2]
    if a <= f <= b:
        u = _u(f, a, b)
        # it fades in over its first frame: on that frame he is IN the ring plane, his arm out to 3 studs
        annulus(g, centre, Vector((1, 0, 0)), Vector((0, 0, 1)), 3 + 17 * _out(u, 1.6), 0.6, _ramp([(0, WHITE), (1, FLAME)], u), 1.0,
                (1 - u) * _u(f, a, a + 1))
        _note(4, "ripple in the ring plane", radius=3 + 17 * _out(u, 1.6))


def _gold(w, white=0.0):
    mat = bpy.data.materials.get("venue_gold_ring")
    if mat is None:
        return
    shader = next(n for n in mat.node_tree.nodes if n.type == "BSDF_PRINCIPLED")
    base = _S.get("gold_saved")
    if base is None:
        return
    gold, strength = base
    target = _lin((255, 236, 170)) if white == 0 else _lin(WHITE)
    c = _mix(Vector(gold[:3]), target, max(w, white))
    shader.inputs["Emission Color"].default_value = (c.x, c.y, c.z, 1)
    shader.inputs["Emission Strength"].default_value = strength * (1 + 1.5 * max(w, white))


def s5_ignite(f, g, sm, view):
    a, b = STATES[5][1], STATES[5][2]
    ig = _S["ev"]["ignite"]
    if not a <= f <= b:
        return
    ball = _S["data"]["ball"][f]
    if f <= ig:
        u = _u(f, a, ig)
        star(g, view, ball, 1.0, _lin(WHITE), 1.5 + u, 0.6 + 0.4 * u)
        _note(5, "white point on the ball", across=1.0)
        if f < ig:
            return
    full = min(b, ig + 4)                         # NOTES_v3: full size by 64
    u = _smooth(_u(f, ig, full))
    across = 1.5 + 1.5 * u
    # the orange halo behind the ball (further from the lens, so the body in front stays in front): 7 across by 64
    d = (ball - view.eye).normalized()
    behind = ball + d * 2.5
    grow = (ball - view.eye).length
    k = (grow + 2.5) / max(grow, 1e-3)
    gr = (1.5 + 2.0 * u) * k
    blob(g, view, behind, gr, gr, [(0, _lin(ORANGE), 1.0, 0.7), (0.45, _lin(ORANGE), 0.8, 0.55), (1.0, _lin(ORANGE), 0.4, 0.0)])
    blob(g, view, ball + Vector((0, 0.1 * across, 0)), across / 2, across / 2 * 1.15, flame_stops(1.0, 2.4), along=Vector((0, 1, 0)))
    for i, v in enumerate(_S["t"]["ignite_sparks"]):
        for wave in (0, 6):                       # two waves of sparks leaving it
            age = f - (ig + i * 0.7 + wave)
            if 0 <= age <= 9:
                q = age / 9
                square(g, view, ball + v * (across / 2 + 3.0 * q), 0.32, _ramp([(0, WHITE), (0.4, FLAME), (1, ORANGE)], q), 2.2, 1 - q * q, i)
    chest = _S["data"]["chest"][f]
    _note(5, "flame on the ball, glow behind, sparks", across=across, tall=across * 1.15, glow_radius=1.5 + 2.0 * u,
          ball_to_chest=(ball - chest).length, flame_edge_to_chest=(ball - chest).length - across * 1.15 / 2)


def _meteor_head(m, view, ball, bd, bspeed):
    """NOTES_v3: a fireball 2.4 across, stretched FORWARD only, nothing behind the ball's rear
    surface, and a thin bow-shock crescent about 3 studs ahead of the ball."""
    rb = huss_rig.BALL_RADIUS
    across = FIREBALL_ACROSS
    stretch = 1.0 + (FIREBALL_STRETCH - 1.0) * _clamp(bspeed / 40.0)
    half = across / 2
    front = across * stretch - rb                 # how far it reaches ahead of the ball's centre
    # seen along the travel, a forward stretch foreshortens: scale what lies ahead by sin(travel, view)
    look = (Vector(ball) - view.eye).normalized()
    fs = (bd - look * bd.dot(look)).length
    front = max(half, rb + (front - rb) * fs) if fs > 0.05 else half
    pts = []
    for i in range(13):                           # the front: from one side round the nose to the other
        t = math.pi * i / 12
        pts.append((half * math.cos(t), 0.35 * front + 0.65 * front * math.sin(t)))
    for i in range(1, 12):                        # the back: the ball's own outline, never behind it
        t = math.pi + math.pi * i / 12
        pts.append((rb * math.cos(t), rb * math.sin(t)))
    outline(m, view, ball, bd, pts, (0.0, 0.3 * front),
            [(0, _lin(WHITE), 2.6, 1.0), (0.4, _lin(WHITE), 2.2, 1.0), (0.7, _lin(FLAME), 1.8, 0.9), (0.9, _lin(ORANGE), 1.2, 0.6),
             (1.0, _lin(ORANGE), 0.6, 0.0)])
    # the bow shock: a thin crescent ahead of the ball, fading at its horns
    # a small crescent (radius BOW_RADIUS) whose apex is BOW_SHOCK ahead of the ball in 3D: its horns
    # stay ahead of the ball instead of sweeping back round it
    centre = Vector(ball) + bd * (BOW_SHOCK - BOW_RADIUS)
    x, y = view.card_axes(centre, bd)
    for a0, a1, al in ((55, 125, 0.85), (35, 55, 0.4), (125, 145, 0.4)):
        annulus(m, centre, x, y, BOW_RADIUS, 0.3, _lin(WHITE), 1.8, al, seg=72, start=math.radians(a0), end=math.radians(a1))
    return across, stretch, front


def s6_meteor(f, g, sm, view):
    a, b = STATES[6][1], STATES[6][2]
    if a <= f < b:
        ball = _S["data"]["ball"][f]
        bd, bspeed = _travel(f, "bvel")
        across, stretch, nose = _meteor_head(g, view, ball, bd, bspeed)
        d, speed = _travel(f)
        anchor = _trail_anchor(f, d)
        length = speed * 0.18
        if length > 0.5:
            n = 12
            pts, widths, cols = [], [], []
            for i in range(n + 1):
                k = i / n
                pts.append(anchor - d * (length * k))
                widths.append(2.6 * (1 - k ** 1.6))      # full width at the trailing end
                hot = k <= 0.6                            # bright for the first 60% of its length
                cols.append((_ramp([(0, WHITE), (0.3, FLAME), (0.6, ORANGE), (0.85, EMBER), (1, EMBER)], k),
                             1.9 if hot else 1.9 - 3.0 * (k - 0.6), 1.0 if hot else 1 - ((k - 0.6) / 0.4) ** 1.2))
            ribbon(g, pts, widths, cols, view.eye, profile=FULL)
            # two thin streaks on his shoulders' lines, from behind his body, 0.1 s of travel
            for sh in ("shR", "shL"):
                p = _S["data"][sh][f]
                chest = _S["data"]["chest"][f]
                side = (p - chest) - d * (p - chest).dot(d)
                start = anchor + side.normalized() * 2.0       # flanking the tail (2.6 wide), outside it
                ls = speed * 0.1
                spts = [start - d * (ls * i / 6) for i in range(7)]
                ribbon(g, spts, [0.4 * (1 - 0.7 * i / 6) for i in range(7)],
                       [(_ramp([(0, WHITE), (0.5, FLAME), (1, ORANGE)], i / 6), 2.0, 1.0 - 0.8 * (i / 6) ** 2) for i in range(7)],
                       view.eye, profile=FULL)
        _note(6, "fireball, bow shock, tail behind the body, shoulder streaks", fireball_across=across, stretch=stretch,
              fireball_ahead=nose, bow_shock_ahead=BOW_SHOCK, tail_length=length,
              tail_width=2.6, streak_length=speed * 0.1, speed=speed)
    # smoke left on the path every second frame, fading over 25 frames
    for n in range(a, b, 2):
        age = f - n
        if not 0 <= age < 25:
            continue
        d, speed = _travel(n)
        end = _trail_anchor(n, d) - d * (speed * 0.18 * 0.7)
        q = age / 25
        r = 1 + 1.5 * q
        blob(sm, view, end, r, r, soft_stops(_lin(TRAIL_SMOKE), 0.4, 0.45 * (1 - q)))
    # the target (item 11): a pool of warm light growing at SLAM_SPOT, the fireball's own light arriving
    hit = _S["ev"]["impact"]
    if POOL_FROM <= f < hit:
        u = _u(f, POOL_FROM, hit)
        slam = _S["slam"]
        r = 1.0 + 2.2 * u
        s = 0.15 + 0.85 * u * u
        disc(g, Vector((slam.x, FLOOR + 0.005, slam.z)), Vector((1, 0, 0)), Vector((0, 0, 1)), r, r,
             [(0, _lin(FLAME), s, min(1, 0.5 + s)), (0.5, _lin(ORANGE), s * 0.8, min(1, 0.35 + s)), (1, _lin(ORANGE), s * 0.4, 0.0)])
        _note(6, "pool of light at SLAM_SPOT", radius=r, strength=s)


def s7_ring_down(f, g, sm, view):
    down = _S["ev"]["ringdown"]
    a, b = down, STATES[7][2]
    if not a <= f <= b:
        return
    centre, radius, thick = _ring_geometry()
    if _S["venue"] == "party":
        if f < down + 2:
            for k in range(20):
                a0 = k * 2 * math.pi / 20 + 0.04
                tube_arc(g, centre, radius, 0.25, a0, a0 + 2 * math.pi / 20 - 0.08, _lin(WHITE), 2.0, 1.0)
            _note(7, "ring flashes white", radius=radius)
        else:
            u = _u(f, down + 1, b)
            for k in range(20):
                a0 = k * 2 * math.pi / 20 + 0.04
                tube_arc(g, centre, radius, 0.25, a0, a0 + 2 * math.pi / 20 - 0.08, _ramp([(0, WHITE), (0.4, FLAME), (1, ORANGE)], u),
                         1.6 - 0.8 * u, 1 - u, push=5.0 * _out(u), drop=6.5 * u * u, scale=1 - 0.85 * u)
            _note(7, "segments fly outward and down", push=5.0 * _out(u), drop=6.5 * u * u, scale=1 - 0.85 * u)
    else:
        white = 1.0 if f < down + 2 else 1 - _u(f, down + 2, down + 9)
        _gold(0.0, white)
        _note(7, "gold ring flares white", white=white)
    if f <= down + 7:
        u = _u(f, down, down + 7)
        # fades in over its first frame: on that frame he is IN the ring plane
        annulus(g, centre, Vector((1, 0, 0)), Vector((0, 0, 1)), 3 + 20 * _out(u, 1.6), 0.6, _ramp([(0, WHITE), (1, FLAME)], u), 1.0,
                (1 - u) * _u(f, down, down + 1))


def s8_impact(f, g, sm, view):
    hit = _S["ev"]["impact"]
    last = _S["last"]
    if not hit <= f <= last:
        return
    slam = _S["slam"]
    ground = Vector((slam.x, FLOOR, slam.z))
    flat = (Vector((1, 0, 0)), Vector((0, 0, 1)))
    ball = _S["data"]["ball"][f]
    if f <= hit + 1:
        star(g, view, ball, 2.0, _lin(WHITE), 2.5, 1.0)
        _note(8, "white star at the ball", across=2.0)
    if f <= hit + 12:
        u = _u(f, hit, hit + 12)
        annulus(g, ground + Vector((0, 0.02, 0)), *flat, 2 + 28 * _out(u, 3), 0.5 + (0.15 - 0.5) * u, _ramp([(0, WHITE), (1, FLAME)], u), 0.6, 1 - u)
        _note(8, "floor ring", radius=2 + 28 * _out(u, 3), width=0.5 + (0.15 - 0.5) * u)
    if f <= hit + 33:
        u = _u(f, hit, hit + 33)
        annulus(g, ground + Vector((0, 0.015, 0)), *flat, 2 + 38 * u, 1.2, _lin(ORANGE), 0.3, 0.3 * (1 - _u(f, hit + 26, hit + 33)))
        _note(8, "crowd wave band", radius=2 + 38 * u, width=1.2)
    # the crater: a dark floor, a hot disc and nine cracks, cooling to ember red by 150
    cool = _u(f, hit, 150)
    hot = _ramp([(0, FLAME), (0.08, FLAME), (0.35, ORANGE), (1, EMBER)], cool)
    s = 0.6 - 0.3 * cool - 0.1 * _u(f, 150, last)
    disc(sm, ground - Vector((0, 0.01, 0)), *flat, 3.4, 3.4,
         [(0, _lin(CHAR), 1 / GAIN, 0.95), (0.85, _lin(CHAR), 1 / GAIN, 0.9), (1, _lin(CHAR), 1 / GAIN, 0.0)])
    disc(g, ground, *flat, 3.2, 3.2, [(0, hot, s, 0.9), (0.45, hot, s * 0.8, 0.75), (0.8, _ramp([(0, FLAME), (1, EMBER)], cool), s * 0.6, 0.45),
                                      (1, _lin(EMBER), s * 0.3, 0.0)])
    grow = _out(_u(f, hit, hit + 3))
    for ang, length, kink, at in _S["t"]["cracks"]:
        start, reach = 0.9, length * grow
        mid_a = ang + kink
        p0 = ground + Vector((math.cos(ang) * start, 0.005, math.sin(ang) * start))
        p1 = p0 + Vector((math.cos(ang), 0, math.sin(ang))) * (reach * at)
        p2 = p1 + Vector((math.cos(mid_a), 0, math.sin(mid_a))) * (reach * (1 - at))
        _flat_strip(g, [p0, p1, p2], [0.25, 0.2, 0.04], hot, s * 1.1, 0.95)
    _note(8, "crater disc and nine cracks", disc_radius=3.2, crack_lengths=[round(c[1], 1) for c in _S["t"]["cracks"]],
          crack_width=0.25, colour_cool=cool, strength=s)
    # chunks
    g_acc = 120.0
    fps = _S["fps"]
    t = (f - hit) / fps
    for ang, v, elev, size, axis, spin in _S["chunks"]:
        y = v * math.sin(elev) * t - 0.5 * g_acc * t * t
        if t <= 0 or y < 0:
            continue
        r = 2.5 + v * math.cos(elev) * t
        p = ground + Vector((math.cos(ang) * r, y + size / 2, math.sin(ang) * r))
        from mathutils import Matrix
        turn = Matrix.Rotation(spin * t, 3, axis)
        cube(sm, p, size, turn, _lin((52, 40, 36)), 1.0 / GAIN, 1.0)
    if f <= hit + 20:
        _note(8, "twelve dark chunks", size="0.25-0.5", speed="30-45", angle="35-60",
              bearings=[round(math.degrees(c[0])) for c in _S["chunks"]])
    # crown of flame on the rim: low on the crowd side, up by 93, gone by 99
    if f <= hit + 9:
        h_u = _out(_u(f, hit, hit + 3)) * (1 - _smooth(_u(f, hit + 5, hit + 9)))
        n = 28
        for i in range(n):
            ang = i * 2 * math.pi / n
            out = Vector((math.cos(ang), 0, math.sin(ang)))
            front = out.dot(Vector((0, 0, -1))) > math.cos(math.radians(60))
            top = LOW if _before_him(base := ground + out * 3.0) else (1.5 if front else 3.0)
            h = top * h_u * (0.8 + 0.2 * math.sin(i * 2.7))
            base = ground + out * 3.0
            if h < 0.05:
                continue
            pts = [base + Vector((0, h * k / 5, 0)) for k in range(6)]
            ribbon(g, pts, [0.9 * (1 - k / 5) ** 0.7 for k in range(6)],
                   [(_ramp([(0, WHITE), (0.4, FLAME), (1, ORANGE)], k / 5), 1.0, 0.95 * (1 - (k / 5) ** 2)) for k in range(6)], view.eye)
        _note(8, "crown of flame at rim radius 3", front_height=1.5 * h_u, back_height=3.0 * h_u)
    # low dust, gone by 114
    if f <= hit + 24:
        u = _u(f, hit, hit + 24)
        for ang, k in _S["t"]["impact_dust"]:
            rr = (2 + 8 * _out(u, 2)) * k
            rad = 1.0 + 0.8 * u
            p = ground + Vector((math.cos(ang) * rr, 0, math.sin(ang) * rr))
            hh = min(LOW / 2, 0.5 * rad) if _before_him(p) else min(0.65, 0.5 * rad)
            p.y = hh
            blob(sm, view, p, rad, hh, soft_stops(_lin(DUST), 0.35 / GAIN * 3, 0.5 * (1 - u) * min(1, 5 * u + 0.4)), along=Vector((0, 1, 0)))
        _note(8, "low dust", reach=2 + 8 * _out(u, 2), top=2 * min(0.65, 0.5 * (1.0 + 0.8 * u)))


def _before_him(p):
    """True when a floor point lies between the impact lens and him (closer to the lens than his
    pelvis, within 70 degrees of the line to him): such effects stay at knee height."""
    eye = _S.get("lens_eye")
    if eye is None:
        return False
    pel = _S["data"]["pelvis"][_S["ev"]["impact"]]
    flat = lambda v: Vector((v.x, 0, v.z))
    to_him, to_p = flat(pel) - flat(eye), flat(p) - flat(eye)
    if to_p.length < 1e-6 or to_him.length < 1e-6:
        return True
    return to_p.length < to_him.length + 0.5 and to_p.angle(to_him) < math.radians(70)


def _chunks(n=12, seed=4242):
    """NOTES_v3 item 12: twelve chunks, 0.25-0.5 across, 35-60 degrees up, 30-45 studs/s, spread
    over the bearings that are neither the front 100 degrees (the crowd, -z) nor the impact lens's
    sector. Bearings are atan2(z, x) round SLAM_SPOT."""
    rng = random.Random(seed)
    crowd = -math.pi / 2
    free = []
    for i in range(360):
        a = math.radians(i)
        off_crowd = abs((a - crowd + math.pi) % (2 * math.pi) - math.pi)
        if off_crowd > math.radians(50) and _toward_lens(a) >= LENS_SECTOR:
            free.append(a)
    out = []
    for k in range(n):
        a = free[int((k + 0.5) * len(free) / n)] + rng.uniform(-0.04, 0.04) if free else 0.0
        out.append((a, rng.uniform(30, 45), math.radians(rng.uniform(35, 60)), rng.uniform(0.25, 0.5),
                    Vector((rng.uniform(-1, 1), rng.uniform(-1, 1), rng.uniform(-1, 1))).normalized(), rng.uniform(6, 14)))
    return out


def _toward_lens(ang):
    """Degrees between a bearing round the slam spot and the bearing of the impact shot's lens."""
    lens = _S.get("lens_bearing")
    if lens is None:
        return 180.0
    d = abs((ang - lens + math.pi) % (2 * math.pi) - math.pi)
    return math.degrees(d)


def _flat_strip(m, pts, widths, rgb, s, a):
    """A strip lying flat on the floor through pts (soft along its sides)."""
    prev = None
    for i, p in enumerate(pts):
        t = pts[min(i + 1, len(pts) - 1)] - pts[max(i - 1, 0)]
        side = Vector((-t.z, 0, t.x)).normalized()
        row = [m.vert(p + side * (k * widths[i] / 2), rgb, s, a * w) for k, w in ((-1, 0.0), (-0.4, 1.0), (0.4, 1.0), (1, 0.0))]
        if prev is not None:
            for k in range(3):
                m.quad(prev[k], row[k], row[k + 1], prev[k + 1])
        prev = row


def s9_aftermath(f, g, sm, view):
    a, b = STATES[9][1], STATES[9][2]
    if not a <= f <= b:
        return
    slam = _S["slam"]
    ground = Vector((slam.x, FLOOR, slam.z))
    for start, rr, ang, rise, life in _S["t"]["after_embers"]:
        age = f - start
        if 0 <= age <= life and start + life <= 150:
            q = age / life
            p = ground + Vector((math.cos(ang) * rr, 0.3 + rise * q, math.sin(ang) * rr)) + Vector((0.3 * math.sin(age * 0.5 + ang), 0, 0))
            square(g, view, p, 0.2, _ramp([(0, FLAME), (1, EMBER)], q), 1.3, 1 - q, ang + q * 4)
    ball = _S["data"]["ball"][f]
    blow = _S["ev"]["huss2"]
    if f <= blow + 2:
        size = 1.2 * (1 - _smooth(_u(f, blow, blow + 2)))
        # flame and smoke lean away from his head: fire lives on the ball, never on his head
        head = _S["data"]["head"][f]
        look = (ball - view.eye).normalized()
        away = ball - head
        away = away - look * away.dot(look)               # away from his head as the lens sees it
        away = away.normalized() if away.length > 1e-3 else Vector((0, 0, -1))
        rise = (Vector((0, 1, 0)) * 0.6 + away).normalized()
        if size > 0.02:
            blob(g, view, ball + rise * 0.35, size / 2, size / 2 * 1.3, flame_stops(0.9, 1.0), along=rise)
        if f <= blow:
            top = ball + rise * 0.75
            pts = [top + rise * (0.5 * k) + Vector((0.12 * math.sin(f * 0.35 + k), 0, 0)) for k in range(6)]
            ribbon(sm, pts, [0.18 + 0.05 * k for k in range(6)], [(_lin((70, 66, 72)), 1 / GAIN, 0.45 * (1 - k / 6)) for k in range(6)], view.eye)
        _note(9, "small flame on the ball + smoke thread", flame_across=size)
    # the pound: twelve embers jump where the ball hits
    pound = _S["ev"]["huss1"]
    if pound <= f <= pound + 14:
        spot = _S["pound"]
        t = (f - pound) / _S["fps"]
        for ang, up_v, out_v in _S["t"]["pound"]:
            y = up_v * t - 0.5 * 30 * t * t
            if y < 0 and t > 0:
                continue
            p = spot + Vector((math.cos(ang) * out_v * t, 0.15 + y, math.sin(ang) * out_v * t))
            square(g, view, p, 0.2, _lin(FLAME), 1.4, 1 - (f - pound) / 14, ang)
        _note(9, "twelve embers from the pound", size=0.2)
    # the breath puff from his mouth to the ball, then the smoke puff off the ball toward the crowd
    if blow - 2 <= f <= blow + 2:
        head = _S["data"]["head"][f]
        to_ball = ball - head
        mouth = head + to_ball.normalized() * 0.6 - Vector((0, 0.25, 0))
        for i, jitter in enumerate(_S["t"]["puff"]):
            q = _clamp((f - (blow - 2) - i * 0.4) / 3.0)
            if q <= 0 or q >= 1:
                continue
            p = mouth.lerp(ball, q) + Vector((jitter, jitter, 0))
            blob(sm, view, p, 0.18 + 0.1 * q, 0.18 + 0.1 * q, soft_stops(_lin(PALE), 1.2 / GAIN * 3, 0.55 * (1 - q)))
        _note(9, "breath puff mouth -> ball", blobs=5)
    if blow <= f <= blow + 15:
        q = _u(f, blow, blow + 15)
        spot = _S["data"]["ball"][blow]
        for i in range(3):
            qq = _clamp(q * 1.2 - i * 0.1)
            p = spot + Vector((0.3 * (i - 1), 0.3 + 0.8 * qq + 0.3 * i, -3.0 * _out(qq)))
            r = (1 + 2 * qq) / 2
            blob(sm, view, p, r, r, soft_stops(_lin(SMOKE), 1.0 / GAIN, 0.5 * (1 - qq)))
        _note(9, "smoke puff from the ball toward the crowd", across=1 + 2 * q)


DRAW = {1: s1_ember, 2: s2_gather, 3: s3_launch, 4: s4_ring_up, 5: s5_ignite, 6: s6_meteor, 7: s7_ring_down, 8: s8_impact, 9: s9_aftermath}


# ---- lights and the ball ---------------------------------------------------------------------------
def _lights(f):
    only = _S["only"]
    ev = _S["ev"]
    ball = _S["data"]["ball"][f]
    # the ball's light and glow
    energy, colour, glow, glow_c = 0.0, _lin(ORANGE), 0.0, _lin(ORANGE)
    if 1 in only and STATES[1][1] <= f <= STATES[1][2] + 3:
        level = _smooth(_u(f, STATES[1][1], STATES[1][2] - 3)) * (1 - _u(f, STATES[1][2], STATES[1][2] + 3))
        energy, glow, glow_c = 120 * level, 3.0 * level, _lin(EMBER_GLOW)
        colour = glow_c
    if 5 in only and STATES[5][1] <= f <= STATES[5][2]:
        u = _smooth(_u(f, STATES[5][1], STATES[5][2]))
        energy, glow, glow_c = 200 + 2600 * u, 6 + 10 * u, _mix(_lin(WHITE), _lin(FLAME), u)
    if 6 in only and STATES[6][1] < f < STATES[6][2]:
        energy, glow, glow_c = 2800, 16, _lin(FLAME)
    if 9 in only and ev["impact"] < f <= ev["huss2"] + 2:
        k = 1 - _smooth(_u(f, ev["huss2"], ev["huss2"] + 2))
        energy, glow, glow_c = 25 * k, 1.5 * k, _lin(EMBER_GLOW)
    _light("FX_BallLight", ball, energy, colour, 12.0)
    _ball_glow(glow_c, glow)
    # the impact's short strong light
    hit = ev["impact"]
    e = 0.0
    if 8 in only and hit <= f <= hit + 3:
        e = (1500, 500, 100, 0)[f - hit]
    _light("FX_HitLight", ball + Vector((0, 0.8, 0)), e, _lin(WHITE), 30.0)
    # the crater's under-light, gone by 150
    e = 0.0
    if 9 in only and hit < f <= 150:
        e = 220 * (1 - _smooth(_u(f, hit + 2, 150)))
    elif 8 in only and f == hit:
        e = 0.0
    slam = _S["slam"]
    _light("FX_CraterLight", Vector((slam.x, 0.6, slam.z)), e, _lin(ORANGE), 14.0)


def _light(name, where, energy, colour, reach):
    obj = bpy.data.objects.get(name)
    if obj is None:
        data = bpy.data.lights.new(name, "POINT")
        obj = bpy.data.objects.new(name, data)
        huss_rig.collection(COLLECTION).objects.link(obj)
        data.use_shadow = False
        data.shadow_soft_size = 0.4
        if hasattr(data, "use_custom_distance"):
            data.use_custom_distance = True
            data.cutoff_distance = reach
    obj.location = huss_rig.to_bl(where)
    obj.data.energy = energy
    obj.data.color = tuple(colour)
    obj.hide_render = energy <= 0


def _ball_glow(colour, strength):
    mat = _S.get("ball_mat")
    if mat is None:
        return
    shader = next(n for n in mat.node_tree.nodes if n.type == "BSDF_PRINCIPLED")
    shader.inputs["Emission Color"].default_value = (colour.x, colour.y, colour.z, 1)
    shader.inputs["Emission Strength"].default_value = strength
    # the ball's own (pale) colour gives way as it glows, so the glow reads orange, not pink
    base = _S.setdefault("ball_base", tuple(shader.inputs["Base Color"].default_value))
    k = 1 - 0.8 * min(1.0, strength / 3.0)
    shader.inputs["Base Color"].default_value = (base[0] * k, base[1] * k, base[2] * k, base[3])


# ---- the objects ---------------------------------------------------------------------------------
def _material():
    mat = bpy.data.materials.get("FX_StandIn")
    if mat is not None:
        return mat
    mat = bpy.data.materials.new("FX_StandIn")
    mat.use_nodes = True
    nodes, links = mat.node_tree.nodes, mat.node_tree.links
    nodes.clear()
    attr = nodes.new("ShaderNodeAttribute")
    attr.attribute_type = "GEOMETRY"
    attr.attribute_name = "fx"
    emit = nodes.new("ShaderNodeEmission")
    clear = nodes.new("ShaderNodeBsdfTransparent")
    mix = nodes.new("ShaderNodeMixShader")
    out = nodes.new("ShaderNodeOutputMaterial")
    links.new(attr.outputs["Color"], emit.inputs["Color"])
    emit.inputs["Strength"].default_value = 1.0
    links.new(attr.outputs["Alpha"], mix.inputs[0])
    links.new(clear.outputs[0], mix.inputs[1])
    links.new(emit.outputs[0], mix.inputs[2])
    links.new(mix.outputs[0], out.inputs["Surface"])
    mat.surface_render_method = "BLENDED"
    mat.use_backface_culling = False
    if hasattr(mat, "use_transparency_overlap"):
        mat.use_transparency_overlap = True
    return mat


def _object(name):
    obj = bpy.data.objects.get(name)
    if obj is None:
        mesh = bpy.data.meshes.new(name)
        obj = bpy.data.objects.new(name, mesh)
        huss_rig.collection(COLLECTION).objects.link(obj)
        mesh.materials.append(_material())
        obj.visible_shadow = False
        obj.hide_select = True
    return obj


def _write(obj, m):
    mesh = obj.data
    mesh.clear_geometry()
    if not m.f:
        obj.hide_render = True
        obj.location = (0, 0, 0)
        return
    obj.hide_render = False
    centre = sum((p for p in m.v), Vector()) / len(m.v)
    obj.location = huss_rig.to_bl(centre)
    mesh.from_pydata([huss_rig.to_bl(p - centre) for p in m.v], [], m.f)
    attr = mesh.color_attributes.new("fx", "FLOAT_COLOR", "POINT")
    flat = []
    for c in m.c:
        flat.extend(c)
    attr.data.foreach_set("color", flat)
    mesh.update()


def update(scene, depsgraph=None):
    """The frame-change handler: rebuilds every stand-in for the scene's current frame."""
    if not _S:
        return
    f = max(0, min(_S["last"], scene.frame_current))
    cam = VIEW["camera"] or huss_rig.camera_at(scene, f) or scene.camera
    if cam is None:
        return
    view = _View(cam)
    NOTES.clear()
    if _S["venue"] == "overtime":
        _gold(0.0)
    for n in range(1, 10):
        g, sm = _Mesh(), _Mesh()
        if n in _S["only"]:
            DRAW[n](f, g, sm, view)
        _write(_object("FX_%d_smoke" % n), sm)
        _write(_object("FX_%d_fire" % n), g)
    _lights(f)


def meteor(take=None, venue="party", only=None):
    """Adds the stand-ins for the METEOR DUNK to the scene meteor_dunk.build() made (call it after
    huss_venue.party() or overtime()). only = state numbers to draw (default all nine)."""
    import meteor_dunk as md
    off()
    scene = bpy.context.scene
    rig = getattr(take, "rig", None) or bpy.data.objects["R15"]
    ball = getattr(take, "ball", None) or bpy.data.objects["Ball"]
    last = getattr(md, "LAST", scene.frame_end)
    frame = scene.frame_current
    data = _sample(scene, rig, ball, last)
    scene.frame_set(frame)
    ev = dict(md.timeline()["events"])
    slam = Vector(md.SLAM_SPOT)
    pound = data["ball"][ev["huss1"]].copy()
    pound.y = 0.0
    mark = data["pelvis"][ev["takeoff"]].copy()
    mark.y = 0.0
    _S.update({"data": data, "ev": ev, "slam": slam, "mark": mark, "pound": pound, "last": last, "fps": scene.render.fps,
               "venue": venue, "only": set(only or range(1, 10)), "t": _tables()})
    cam = huss_rig.camera_at(scene, ev["impact"] + 1)
    if cam is not None:
        scene.frame_set(ev["impact"] + 1)
        eye = huss_rig.to_rbx(cam.matrix_world.translation)
        scene.frame_set(frame)
        _S["lens_bearing"] = math.atan2(eye.z - slam.z, eye.x - slam.x)
        _S["lens_eye"] = eye
    _S["chunks"] = _chunks()
    if venue == "party":
        _S["ring"] = _ring_of("Venue_RingOfFire", (Vector((0, 44.5, 0)), 13.0, 0.5))
        fire = bpy.data.objects.get("Venue_RingOfFire")
        if fire is not None and (4 in _S["only"] or 7 in _S["only"]):
            _S["fire_saved"] = (fire, fire.animation_data.action if fire.animation_data else None, fire.hide_render)
            if fire.animation_data:
                fire.animation_data.action = None
            fire.hide_render = True
    else:
        _S["ring"] = _ring_of("Venue_GoldRing", (Vector((0, 44.5, 0)), 13.0, 0.5))
        mat = bpy.data.materials.get("venue_gold_ring")
        if mat is not None:
            shader = next(n for n in mat.node_tree.nodes if n.type == "BSDF_PRINCIPLED")
            _S["gold_saved"] = (tuple(shader.inputs["Emission Color"].default_value), shader.inputs["Emission Strength"].default_value)
    # the ball gets a material of its own so its glow can ramp
    slot = ball.material_slots[0] if ball.material_slots else None
    if slot is not None and slot.material is not None:
        _S["ball_saved"] = (ball, slot.material)
        mat = slot.material.copy()
        mat.name = "FX_BallGlow"
        slot.material = mat
        _S["ball_mat"] = mat
    if update not in bpy.app.handlers.frame_change_post:
        bpy.app.handlers.frame_change_post.append(update)
    update(scene)
    return _S


def off():
    """Removes every stand-in and the handler, and puts back what meteor() changed."""
    while update in bpy.app.handlers.frame_change_post:
        bpy.app.handlers.frame_change_post.remove(update)
    for h in list(bpy.app.handlers.frame_change_post):
        if getattr(h, "__name__", "") == "update" and getattr(h, "__module__", "") == __name__:
            bpy.app.handlers.frame_change_post.remove(h)
    try:                                   # what meteor() changed may already be gone with its file
        if "fire_saved" in _S:
            fire, action, hidden = _S["fire_saved"]
            if fire.animation_data is not None:
                fire.animation_data.action = action
            fire.hide_render = hidden
        if "gold_saved" in _S:
            mat = bpy.data.materials.get("venue_gold_ring")
            shader = next(n for n in mat.node_tree.nodes if n.type == "BSDF_PRINCIPLED")
            shader.inputs["Emission Color"].default_value = _S["gold_saved"][0]
            shader.inputs["Emission Strength"].default_value = _S["gold_saved"][1]
        if "ball_saved" in _S:
            ball, mat = _S["ball_saved"]
            ball.material_slots[0].material = mat
    except (ReferenceError, AttributeError, KeyError):
        pass
    coll = bpy.data.collections.get(COLLECTION)
    if coll is not None:
        for obj in list(coll.objects):
            data = obj.data
            bpy.data.objects.remove(obj, do_unlink=True)
            if data is not None and data.users == 0:
                (bpy.data.meshes if isinstance(data, bpy.types.Mesh) else bpy.data.lights).remove(data)
    _S.clear()
    NOTES.clear()


# ---- checks --------------------------------------------------------------------------------------
def covering(scene, frame, body_name="R15_Body", alpha_min=0.2):
    """What stands between the lens and his body on a frame: {state: [body parts]} with the share of
    the body's sample points each state covers. Samples are the body's evaluated faces' centres and
    corners that face the camera, inside the picture, not on the floor and not already hidden by the
    ball; a stand-in covers a point when a ray from the lens to the point
    meets it in front with alpha above alpha_min (interpolated at the hit)."""
    scene.frame_set(frame)
    cam = VIEW["camera"] or huss_rig.camera_at(scene, frame) or scene.camera
    bpy.context.view_layer.update()
    depsgraph = bpy.context.evaluated_depsgraph_get()
    body = bpy.data.objects[body_name].evaluated_get(depsgraph)
    mesh = body.to_mesh()
    eye = cam.matrix_world.translation.copy()
    from bpy_extras.object_utils import world_to_camera_view
    samples = []
    mw = body.matrix_world
    for poly in mesh.polygons:
        centre = mw @ poly.center
        normal = (mw.to_3x3() @ poly.normal).normalized()
        if normal.dot(eye - centre) <= 0:
            continue
        for q in [centre] + [mw @ mesh.vertices[vi].co for vi in poly.vertices]:
            if huss_rig.to_rbx(q).y < 0.12:           # the soles on the floor are contact, not covering
                continue
            v = world_to_camera_view(scene, cam, q)
            if v.z > 0 and 0 <= v.x <= 1 and 0.09 <= v.y <= 0.91:      # inside the picture, between the letterbox bars
                samples.append(q)
    body.to_mesh_clear()
    # points the ball already hides are not the effects' doing
    ball = bpy.data.objects["Ball"].evaluated_get(depsgraph)
    bm = ball.to_mesh()
    bverts = [ball.matrix_world @ v.co for v in bm.vertices]
    ball_tree = BVHTree.FromPolygons(bverts, [tuple(p.vertices) for p in bm.polygons])
    ball.to_mesh_clear()
    kept = []
    for p in samples:
        d = p - eye
        if ball_tree.ray_cast(eye, d.normalized(), d.length - 0.02)[0] is None:
            kept.append(p)
    samples = kept
    rig = bpy.data.objects["R15"]

    def part(p):
        best, name = 1e9, ""
        for b in BODY_BONES:
            pb = rig.pose.bones[b]
            a, c = rig.matrix_world @ pb.head, rig.matrix_world @ pb.tail
            ab = c - a
            t = max(0.0, min(1.0, (p - a).dot(ab) / max(ab.length_squared, 1e-9)))
            d = (a + ab * t - p).length
            if d < best:
                best, name = d, b
        return name
    found = {}
    for n in range(1, 10):
        for kind in ("fire", "smoke"):
            obj = bpy.data.objects.get("FX_%d_%s" % (n, kind))
            if obj is None or obj.hide_render or not obj.data.polygons:
                continue
            verts = [obj.matrix_world @ v.co for v in obj.data.vertices]
            tris = [tuple(p.vertices) for p in obj.data.polygons]
            alpha = [c.color[3] for c in obj.data.color_attributes["fx"].data]
            tree = BVHTree.FromPolygons(verts, tris)
            hit_parts = {}
            for p in samples:
                d = p - eye
                dist = d.length
                d.normalize()
                origin = eye.copy()
                travelled = 0.0
                for _ in range(8):
                    loc, normal, index, h = tree.ray_cast(origin, d, dist - travelled - 0.02)
                    if loc is None:
                        break
                    a, b, c = (verts[i] for i in tris[index])
                    wa, wb, wc = _bary(loc, a, b, c)
                    al = wa * alpha[tris[index][0]] + wb * alpha[tris[index][1]] + wc * alpha[tris[index][2]]
                    if al >= alpha_min:
                        name = part(p)
                        hit_parts[name] = hit_parts.get(name, 0) + 1
                        break
                    travelled += h + 0.01
                    origin = loc + d * 0.01
            if hit_parts:
                total = sum(hit_parts.values())
                found["%d %s %s" % (n, STATES[n][0], kind)] = {"share": round(total / max(1, len(samples)), 3),
                                                              "parts": dict(sorted(hit_parts.items(), key=lambda kv: -kv[1]))}
    return found


def _bary(p, a, b, c):
    v0, v1, v2 = b - a, c - a, p - a
    d00, d01, d11 = v0.dot(v0), v0.dot(v1), v1.dot(v1)
    d20, d21 = v2.dot(v0), v2.dot(v1)
    den = d00 * d11 - d01 * d01
    if abs(den) < 1e-12:
        return 1.0, 0.0, 0.0
    v = (d11 * d20 - d01 * d21) / den
    w = (d00 * d21 - d01 * d20) / den
    return 1 - v - w, v, w
