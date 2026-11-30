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
# 4b, the impact (DESIGN_V4.md): sizes in studs, beside a body about 5.3 tall standing, 2.6 in the crouch
CRATER = 4.5                 # the hot disc's radius (9 across); the crown stands on its rim
SHOCK = (3.0, 150.0, 13.5)   # the shockwave ring: across from, across to, frames (0.45 s); the second ring takes twice as long
CROWN_N = 14
CROWN_TALL = (14.0, 18.0)    # the tongues on the side away from the impact lens; under 2 in its quarter
RUN = 30.0                   # the tongue that runs along the floor toward the crowd
CRACKS, PLATES, CHUNKS = 12, 16, 24
GRAVITY = 160.0              # on the chunks, studs/s2: the highest reach 20 and land by 120
SCREEN_FLASH = 0.10          # one frame
REDUCED = False              # 4d: the reduced-effects pass keeps the shapes, 0.4 of the particles


def _n(count):
    return max(1, int(round(count * 0.4))) if REDUCED else count
LOW = 0.6                    # knee height: the most a floor effect may stand between the lens and him
TAIL_ASIDE = 3.2             # how far the meteor tail's root slides away from a lens that is above it
STREAK_ASIDE = 1.6           # the same for the launch streak and a lens under him
LAUNCH_WIDTH = 1.0           # NOTES_v3 item 10
POOL_FROM = 70               # NOTES_v3 item 11: the light pool at SLAM_SPOT grows from here to the impact
FLOOR = 0.04                   # flat floor pieces sit this far above the stage top (y = 0)

WHITE, FLAME, ORANGE, EMBER = (255, 244, 214), (255, 196, 84), (255, 110, 40), (214, 52, 18)
SMOKE, GOLD, DUST, CHAR, PALE = (38, 34, 40), (255, 211, 77), (120, 112, 104), (30, 22, 20), (225, 228, 236)
STAGE_GREY = (86, 86, 104)    # broken stage: plates and chunks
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
    t["after_embers"] = sorted([(rng.uniform(94, 132), rng.uniform(0.5, 4.2), rng.uniform(0, 6.28), rng.uniform(1.5, 2.5),
                                 rng.uniform(14, 18)) for _ in range(12)])
    t["pound"] = [(rng.uniform(0, 6.28), rng.uniform(3, 7), rng.uniform(8, 14)) for _ in range(12)]
    t["puff"] = [rng.uniform(-0.08, 0.08) for _ in range(5)]
    t["ring_pull"] = [(rng.uniform(0, 1), rng.uniform(0, 1), rng.uniform(0.5, 1.0)) for _ in range(20)]
    t["ring_sparks"] = [(k * 2 * math.pi / 30 + rng.uniform(-0.08, 0.08), rng.uniform(6, 14), rng.uniform(-4, 9), rng.uniform(0, 3),
                         rng.uniform(0.3, 0.5)) for k in range(30)]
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
        if not _clear(view, p, 0.15):
            continue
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
        # V5: while the streak points at the lens (the chase camera under him) its root slides aside,
        # away from the lens, just far enough to clear his feet
        to_eye = (view.eye - anchor).normalized()
        toward = _smooth(((-d).dot(to_eye) - 0.3) / 0.4)
        if not _clear(view, anchor - d * 1.0, LAUNCH_WIDTH / 2):
            toward = 1.0                                   # a low lens beside him at the blast: its root would cover his legs
        side = -(to_eye - d * to_eye.dot(d))
        if side.length > 1e-3 and toward > 0:
            anchor = anchor + side.normalized() * (STREAK_ASIDE * toward)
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
    if up <= f <= up + 12:
        n = _ring_sparks(f, g, view, up, _S.get("lens48"), _S["t"]["ring_sparks"], colour=FLAME if _S["venue"] == "party" else GOLD)
        _note(4, "sparks shed from the three quarters away from the lens", sparks=n)
    a, b = up, STATES[4][2]
    if a <= f <= b:
        u = _u(f, a, b)
        # it fades in over its first frame: on that frame he is IN the ring plane, his arm out to 3 studs
        annulus(g, centre, Vector((1, 0, 0)), Vector((0, 0, 1)), 3 + 17 * _out(u, 1.6), 0.6, _ramp([(0, WHITE), (1, FLAME)], u), 1.0,
                (1 - u) * _u(f, a, a + 1), **_far_arc("lens48"))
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
    # V5: both cards are drawn behind the farthest part of him (at least 2.5 / 0.6 behind the ball),
    # grown to the same apparent size, so every part of him is in front of them
    d = (ball - view.eye).normalized()
    dist = (ball - view.eye).length
    push = _behind_body(view, ball, 2.5)
    k = (dist + push) / max(dist, 1e-3)
    gr = (1.5 + 2.0 * u) * k
    blob(g, view, ball + d * push, gr, gr, [(0, _lin(ORANGE), 1.0, 0.7), (0.45, _lin(ORANGE), 0.8, 0.55), (1.0, _lin(ORANGE), 0.4, 0.0)])
    fp = _behind_body(view, ball, 0.6)
    kf = (dist + fp) / max(dist, 1e-3)
    blob(g, view, ball + d * fp + Vector((0, 0.1 * across * kf, 0)), across / 2 * kf, across / 2 * 1.15 * kf, flame_stops(1.0, 2.4), along=Vector((0, 1, 0)))
    for i, v in enumerate(_S["t"]["ignite_sparks"]):
        for wave in (0, 6):                       # two waves of sparks leaving it
            age = f - (ig + i * 0.7 + wave)
            if 0 <= age <= 9:
                q = age / 9
                sp = ball + v * (across / 2 + 3.0 * q)
                if not _clear(view, sp, 0.2):
                    continue
                square(g, view, sp, 0.32, _ramp([(0, WHITE), (0.4, FLAME), (1, ORANGE)], q), 2.2, 1 - q * q, i)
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
    # drawn 1 stud behind the ball (from the lens) at the same apparent size, so a head or hand nearer
    # the lens than the ball stays in front of it (V5)
    look = (Vector(ball) - view.eye).normalized()
    dist = (Vector(ball) - view.eye).length
    push = _behind_body(view, Vector(ball), 1.0)
    grow = (dist + push) / max(dist, 1e-3)
    pts = [(px * grow, py * grow) for px, py in pts]
    outline(m, view, Vector(ball) + look * push, bd, pts, (0.0, 0.3 * front * grow),
            [(0, _lin(WHITE), 2.6, 1.0), (0.4, _lin(WHITE), 2.2, 1.0), (0.7, _lin(FLAME), 1.8, 0.9), (0.9, _lin(ORANGE), 1.2, 0.6),
             (1.0, _lin(ORANGE), 0.6, 0.0)])
    # the bow shock: a thin crescent ahead of the ball, fading at its horns
    # a small crescent (radius BOW_RADIUS) whose apex is BOW_SHOCK ahead of the ball in 3D: its horns
    # stay ahead of the ball instead of sweeping back round it
    centre = Vector(ball) + bd * (BOW_SHOCK - BOW_RADIUS)
    if not _clear(view, centre, BOW_RADIUS):
        return across, stretch, front                 # V5: no bow shock where it would cross him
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
        # V5: once the lens is above the tail's root (the falling camera of B2, after the fold has
        # made his head the trailing point) the root slides sideways, away from the lens, so the
        # tail stands beside and behind him instead of between the lens and his head
        away = anchor - view.eye
        away = Vector((away.x, 0, away.z))
        lift = _smooth((view.eye.y - anchor.y + 4.0) / 5.0)
        if away.length > 1e-3 and lift > 0:
            anchor = anchor + away.normalized() * (TAIL_ASIDE * lift)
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


def _bearing_of(p, centre=None):
    c = centre if centre is not None else Vector((0, 0, 0))
    return math.atan2(p.z - c.z, p.x - c.x)


def _off(a, b):
    """Degrees between two bearings (radians)."""
    return math.degrees(abs((a - b + math.pi) % (2 * math.pi) - math.pi))


def _floor_y(p):
    """The floor under a root-space point: the stage top on the stage, the venue's floor beyond it."""
    return FLOOR if math.hypot(p.x, p.z) <= _S.get("stage_r", 12.0) else _S.get("floor_out", FLOOR)


def _inside(p):
    b = _S.get("bounds")
    return b is None or (b[0] <= p.x <= b[1] and b[2] <= p.z <= b[3])


def floor_ring(m, centre, radius, width, rgb, s, a, seg=160, lift=0.0):
    """A soft ring lying on the floor round `centre`: on the stage top while it is on the stage, on
    the venue's floor beyond it, and only inside the venue's walls."""
    centre = Vector(centre)
    loops = [(max(0.0, radius - width / 2), 0.0), (radius, 1.0), (radius + width / 2, 0.0)]
    rows = []
    for r, alpha in loops:
        row = []
        for i in range(seg):
            t = 2 * math.pi * i / seg
            p = centre + Vector((math.cos(t) * r, 0, math.sin(t) * r))
            p.y = _floor_y(p) + lift
            row.append(m.vert(p, rgb, s, a * alpha * (1.0 if _inside(p) else 0.0)))
        rows.append(row)
    for i in range(seg):
        j = (i + 1) % seg
        for inner, outer in zip(rows, rows[1:]):
            m.quad(inner[i], outer[i], outer[j], inner[j])


def wall_ring(m, centre, radius, height, stops, seg=160, wobble=0.0, phase=0.0, mask=None):
    """A soft vertical band standing on the floor round `centre`: stops = [(height fraction, rgb, s, a)]
    from the floor up. `mask(bearing)` scales its height (0 = nothing there)."""
    centre = Vector(centre)
    rows = []
    for frac, rgb, s, a in stops:
        row = []
        for i in range(seg):
            t = 2 * math.pi * i / seg
            p = centre + Vector((math.cos(t) * radius, 0, math.sin(t) * radius))
            k = 1.0 + wobble * (0.6 * math.sin(5 * t + phase) + 0.4 * math.sin(13 * t + 2.1 * phase))
            if mask is not None:
                k *= mask(t)
            p.y = _floor_y(p) + height * k * frac
            row.append(m.vert(p, rgb, s, a * (1.0 if _inside(p) and k > 0.02 else 0.0)))
        rows.append(row)
    for i in range(seg):
        j = (i + 1) % seg
        for lo, hi in zip(rows, rows[1:]):
            m.quad(lo[i], lo[j], hi[j], hi[i])


def _ring_segments(m, centre, radius, rgb, s, a, tube=0.25):
    for k in range(20):
        a0 = k * 2 * math.pi / 20 + 0.04
        tube_arc(m, centre, radius, tube, a0, a0 + 2 * math.pi / 20 - 0.08, rgb, s, a)


def _ring_sparks(f, g, view, start, lens, table, speed_scale=1.0, colour=FLAME):
    """Sparks shed by the ring from its three quarters away from the lens (4a)."""
    centre, radius, thick = _ring_geometry()
    life = 9
    shown = 0
    for ang, out_v, up_v, delay, size in table[:_n(len(table))]:
        if lens is not None and _off(ang, lens) < 45:
            continue
        age = f - (start + delay)
        if not 0 <= age <= life:
            continue
        q = age / life
        t = age / _S["fps"]
        out = Vector((math.cos(ang), 0, math.sin(ang)))
        p = centre + out * (radius + out_v * speed_scale * t) + Vector((0, up_v * t - 0.5 * 40 * t * t, 0))
        if not _clear(view, p, size):
            continue
        square(g, view, p, size * (1 - 0.5 * q), _ramp([(0, WHITE), (0.4, colour), (1, ORANGE)], q), 2.0, 1 - q * q, ang + q * 5)
        shown += 1
    return shown


def _far_arc(key, spare=60.0):
    """4a: a ripple in the ring's plane leaves out the arc nearest the lens (bearing +- `spare`)."""
    lens = _S.get(key)
    if lens is None:
        return {}
    return {"start": lens + math.radians(spare), "end": lens + 2 * math.pi - math.radians(spare)}


def s7_ring_down(f, g, sm, view):
    """4a, coming down (77): the segments flash white, then the three quarters away from the lens
    are pulled DOWN AND INWARD into his wake; the quarter nearest the lens fades where it is."""
    down = _S["ev"]["ringdown"]
    a, b = down, STATES[7][2]
    if not a <= f <= b:
        return
    centre, radius, thick = _ring_geometry()
    lens = _S.get("lens77")
    flash = f < down + 2
    party = _S["venue"] == "party"
    if party and flash:
        _ring_segments(g, centre, radius, _lin(WHITE), 2.6, 1.0, tube=0.32)
        _note(7, "ring flashes white", radius=radius)
    if not party:
        white = 1.0 if flash else 1 - _u(f, down + 2, down + 9)
        _gold(0.0, white)
        _note(7, "gold ring flares white", white=white)
    if not flash:
        u = _u(f, down + 1, b)
        pulled = 0
        for k in range(20):
            mid = k * 2 * math.pi / 20 + math.pi / 20
            near = lens is not None and _off(mid, lens) < 45
            a0, a1 = mid - math.pi / 20 + 0.04, mid + math.pi / 20 - 0.04
            if near:
                if party:
                    fade = 1 - _u(f, down + 1, down + 6)
                    mid_p = centre + Vector((math.cos(mid), 0, math.sin(mid))) * radius
                    if fade > 0 and _clear(view, mid_p, 1.2):
                        tube_arc(g, centre, radius, 0.25, a0, a1, _ramp([(0, WHITE), (0.5, FLAME), (1, ORANGE)], 1 - fade), 1.4 * fade, fade)
                continue
            pulled += 1
            jit = _S["t"]["ring_pull"][k]
            path = []
            for back in (0.0, 0.7, 1.4, 2.1):              # a short motion trail
                ff = max(down + 1.0, f - back)
                path.append(_pull_point(ff, mid, jit, centre, radius))
            q = _u(f, down + 1, b)
            size = (0.42 if party else 0.3) * (1 - 0.6 * q)
            if not all(_clear(view, p, size) for p in path):
                continue                                   # a lens inside the ring: nothing in the cone between it and him
            col = _ramp([(0, WHITE), (0.35, FLAME if party else (255, 236, 170)), (1, ORANGE)], q)
            ribbon(g, path, [size * 2, size * 1.6, size * 1.1, size * 0.5],
                   [(col, 2.2 - 1.2 * q, (1 - q * q) * w) for w in (1.0, 0.8, 0.5, 0.2)], view.eye, profile=FULL)
        _note(7, "segments pulled down and inward into his wake (three quarters)", pulled=pulled, progress=u)
    if f <= down + 7:
        u = _u(f, down, down + 7)
        annulus(g, centre, Vector((1, 0, 0)), Vector((0, 0, 1)), 3 + 20 * _out(u, 1.6), 0.6, _ramp([(0, WHITE), (1, FLAME)], u), 1.0,
                (1 - u) * _u(f, down, down + 1), **_far_arc("lens77"))
        _note(7, "ripple in the ring plane", across=2 * (3 + 20 * _out(u, 1.6)))


def _pull_point(f, mid, jit, centre, radius):
    """Where a ring segment is on (fractional) frame f as it is drawn into his wake: from its place
    on the ring to a cone above his trailing feet on its own side, accelerating."""
    down = _S["ev"]["ringdown"]
    b = STATES[7][2]
    u = _clamp((f - (down + 1)) / float(b - (down + 1)))
    fi = max(0, min(_S["last"], int(round(f))))
    d, speed = _travel(fi)
    wake = _trail_anchor(fi, d) - d * (2.0 + 4.0 * jit[0])
    out = Vector((math.cos(mid), 0, math.sin(mid)))
    target = wake + out * (1.8 + 1.4 * jit[1])
    start = centre + out * radius
    e = u ** 1.6
    p = start.lerp(target, e)
    p.y -= 3.0 * math.sin(math.pi * e) * jit[2]           # sag below the straight line: pulled DOWN, then in
    return p


# ---- 4b: the impact -------------------------------------------------------------------------------
def _impact_tables():
    """Fixed random tables for the impact, laid out round the lens of the impact shot (B3)."""
    rng = random.Random(9090)
    lens = _S.get("lens_bearing", math.radians(43))
    t = {}
    # the crown: 14 tongues; tall on the side away from the lens, under 2 in its quarter
    t["crown"] = []
    for i in range(CROWN_N):
        ang = i * 2 * math.pi / CROWN_N + rng.uniform(-0.1, 0.1)
        off = _off(ang, lens)
        tall = rng.uniform(*CROWN_TALL)
        if off <= 45:
            h = rng.uniform(1.2, 1.8)
        elif off >= 120:
            h = tall
        else:
            h = 1.8 + (tall - 1.8) * _smooth((off - 45) / 75.0)
        t["crown"].append((ang, h, math.radians(rng.uniform(14, 26)), rng.uniform(0, 6.28), rng.uniform(0.85, 1.15)))
    # 12 cracks, 8 to 18 long, with two kinks each
    t["cracks"] = []
    base = rng.uniform(0, 2 * math.pi)
    for i in range(CRACKS):
        a = base + i * 2 * math.pi / CRACKS + rng.uniform(-0.18, 0.18)
        t["cracks"].append((a, rng.uniform(8, 18), rng.uniform(-0.3, 0.3), rng.uniform(-0.3, 0.3), rng.uniform(0.3, 0.5), rng.uniform(0.6, 0.8)))
    # 16 plates round the crater
    t["plates"] = []
    for i in range(PLATES):
        a = i * 2 * math.pi / PLATES + rng.uniform(-0.08, 0.08)
        t["plates"].append((a, rng.uniform(4.9, 6.2), rng.uniform(1.5, 2.1), rng.uniform(1.1, 1.6), math.radians(rng.uniform(16, 28)),
                            rng.uniform(-0.25, 0.25)))
    # 24 chunks: bearings on the far side and toward the crowd only (150..290 degrees off +x, away
    # from every lens the hit is seen through: B3 behind his right, B4/B5 on his right)
    t["chunks"] = []
    for i in range(CHUNKS):
        a = math.radians(150 + 140 * (i + 0.5) / CHUNKS + rng.uniform(-3, 3))
        kind = i % 3                                       # 0 low, 1 middle, 2 high
        vy = (rng.uniform(26, 38), rng.uniform(40, 64), rng.uniform(68, 80))[kind]
        t["chunks"].append((a, vy, rng.uniform(12, 34), rng.uniform(0.45, 1.15),
                            Vector((rng.uniform(-1, 1), rng.uniform(-1, 1), rng.uniform(-1, 1))).normalized(), rng.uniform(6, 14),
                            rng.uniform(1.8, 3.2)))
    t["run"] = [(rng.uniform(-0.35, 0.35), rng.uniform(0.8, 1.2), rng.uniform(0, 6.28)) for _ in range(24)]
    return t


def _shock_radius(f, frames):
    hit = _S["ev"]["impact"]
    r0, r1 = SHOCK[0] / 2, SHOCK[1] / 2
    return r0 + (r1 - r0) * _out(_clamp((f - hit) / frames), 2.2)


def _sight_cap(view, base):
    """How tall something standing at floor point `base` may be before it enters the current lens's
    view of him: unlimited unless `base` is between the lens and him."""
    eye = view.eye
    f = _S["frame"]
    pel = _S["data"]["pelvis"][f]
    flat = lambda v: Vector((v.x, 0, v.z))
    to_him, to_b = flat(pel) - flat(eye), flat(base) - flat(eye)
    if to_him.length < 1e-3 or to_b.length < 1e-3:
        return 0.0
    if to_b.length > to_him.length + 2.5 or to_b.angle(to_him) > math.radians(45):
        return 1e9
    low = min(p.y for p in _S["data"]["points"][f])
    low = max(0.25, low)
    y_line = eye.y + (low - eye.y) * min(1.0, to_b.length / to_him.length)
    return max(0.0, y_line - 0.5)


def s8_impact(f, g, sm, view):
    hit = _S["ev"]["impact"]
    last = _S["last"]
    if not hit <= f <= last:
        return
    slam = _S["slam"]
    ground = Vector((slam.x, FLOOR, slam.z))
    flat = (Vector((1, 0, 0)), Vector((0, 0, 1)))
    ball = _S["data"]["ball"][f]
    T = _S["it"]
    # -- the flash, 90-91: a white-hot core 2 across at the ball, eight spokes along the floor to the
    # stage's edge, a screen flash of 0.10 on the first frame (the light is in _lights)
    if f <= hit + 1:
        k = 1.0 if f == hit else 0.45
        look = (ball - view.eye).normalized()
        dist = (ball - view.eye).length
        behind = ball + look * 1.2                          # drawn behind the ball, grown to the same apparent size
        grow = (dist + 1.2) / max(dist, 1e-3)
        blob(g, view, behind, 1.0 * grow, 1.0 * grow, [(0, _lin(WHITE), 4.0 * k, 1.0), (0.45, _lin(WHITE), 3.0 * k, 0.9),
                                                         (0.8, _lin(FLAME), 1.5 * k, 0.4), (1, _lin(FLAME), 0.5 * k, 0.0)])
        star(g, view, behind, 4.0 * grow * k, _lin(WHITE), 3.0 * k, 0.9)
        edge = _S.get("stage_r", 12.0)
        for i in range(8):
            ang = (i + 0.5) * 2 * math.pi / 8
            out = Vector((math.cos(ang), 0, math.sin(ang)))
            sp = Vector((slam.x, 0, slam.z))
            b = sp.dot(out)
            reach = -b + math.sqrt(max(0.0, b * b - sp.length_squared + edge * edge)) + 0.6     # to the stage's edge
            pts = [ground + out * (1.0 + (reach - 1.0) * s) + Vector((0, 0.02, 0)) for s in (0, 0.3, 0.7, 1.0)]
            _flat_strip(g, pts, [0.9, 0.7, 0.45, 0.15], _lin(WHITE), 3.2 * k, k)
        if f == hit:
            fwd = view.up.cross(view.right).normalized()
            c = view.eye + fwd * 0.3
            # alpha 0.10 of a dim white: blended in linear light, a full white at 0.10 would lift a dark
            # frame to about 0.4 on screen; this lands near the game's 0.10 screen-space flash
            q = [g.vert(c + (view.right * dx + view.up * dy) * 2.0, _lin(WHITE), 0.2 / GAIN, SCREEN_FLASH) for dx, dy in ((-1, -1), (1, -1), (1, 1), (-1, 1))]
            g.quad(*q)
        _note(8, "flash: core at the ball, eight floor spokes, screen flash", core_across=2.0, star_across=4.0 * k,
              spoke_reach=edge + 0.6, screen_flash=SCREEN_FLASH if f == hit else 0.0)
    # -- the shockwave, 90-104: a thick bright ring 3 -> 150 across in 0.45 s, a thinner second ring at
    # half the speed, and a wall of dust behind the first, ankle high near him, 4 high by 30 out
    frames1 = SHOCK[2]
    if f <= hit + frames1 + 1:
        u = _clamp((f - hit) / frames1)
        r = _shock_radius(f, frames1)
        w = 1.0 + 0.045 * r
        fade = 1 - _smooth(_u(f, hit + 0.55 * frames1, hit + frames1 + 1))
        floor_ring(g, ground, r, w, _ramp([(0, WHITE), (0.5, FLAME), (1, ORANGE)], u), 2.4 - 1.0 * u, fade, lift=0.03)
        floor_ring(g, ground, r - w * 0.4, w * 3.0, _lin(ORANGE), 0.8, 0.3 * fade, lift=0.025)
        _note(8, "shockwave ring", across=2 * r, width=w)
    if f <= hit + 2 * frames1 + 4:
        r2 = _shock_radius(f, 2 * frames1)
        fade2 = 1 - _smooth(_u(f, hit + frames1, hit + 2 * frames1 + 4))
        floor_ring(g, ground, r2, 0.5 + 0.015 * r2, _lin(FLAME), 1.4, 0.75 * fade2, lift=0.035)
        _note(8, "second ring (half speed)", across=2 * r2)
    if f <= hit + frames1 + 8:
        r = _shock_radius(f, frames1)
        rd = max(1.6, r - 0.8 - 0.03 * r)
        late = _u(f, hit + frames1, hit + frames1 + 8)
        rd += 4.0 * late
        hd = 0.4 + 3.6 * _clamp((rd - 6.0) / 24.0) + 1.0 * late
        if rd < 6.0:
            hd = 0.4
        al = (0.6 - 0.2 * _clamp(rd / 75.0)) * (1 - _smooth(late)) * _u(f, hit, hit + 1.5)
        dust = _lin(DUST)
        warm = _mix(_lin(ORANGE), dust, _u(f, hit, hit + 6))
        mask = lambda t: (0.0 if _sight_cap(view, ground + Vector((math.cos(t) * rd, 0, math.sin(t) * rd))) < hd * 0.9 else 1.0)
        wall_ring(sm, ground, rd, hd, [(0, warm, 0.6 / GAIN * 3, al), (0.35, dust, 0.45 / GAIN * 3, al * 0.85), (1, dust, 0.3 / GAIN * 3, 0.0)],
                  wobble=0.25, phase=f * 0.13, mask=mask)
        _note(8, "dust wall behind the first ring", radius=rd, height=hd)
    # -- the crown, 90-100: fourteen tongues from the crater's rim, leaning out; up 90-93, peak 93-95,
    # gone by 100. Tall on the side away from the lens; never between the present lens and him.
    if f < hit + 10:
        up = 0.3 + 0.7 * _out(_u(f, hit, hit + 3), 1.6)
        h_u = up * (1 - _smooth(_u(f, hit + 5, hit + 10)))
        tallest = 0.0
        capped = 0
        for ang, h, lean, phase, wk in T["crown"]:
            out = Vector((math.cos(ang), 0, math.sin(ang)))
            side = Vector((-out.z, 0, out.x))
            base = ground + out * CRATER
            hh = h * h_u
            cap = _sight_cap(view, base)
            if hh > cap:
                hh, capped = cap, capped + 1
            if hh < 0.15:
                continue
            tallest = max(tallest, hh)
            axis = (out * math.sin(lean) + Vector((0, 1, 0)) * math.cos(lean)).normalized()
            n = 9
            pts, widths, cols = [], [], []
            width = max(0.9, min(4.6, 0.27 * hh)) * wk
            for k in range(n + 1):
                q = k / n
                wig = side * (0.08 * hh * q * math.sin(phase + 2.4 * q + 0.9 * f))
                pts.append(base + axis * (hh * q) + wig)
                widths.append(width * (1 - q) ** 0.75 + 0.05)
                cols.append((_ramp([(0, WHITE), (0.35, FLAME), (0.85, ORANGE), (1, EMBER)], q + 0.3 * (1 - h_u)),
                             0.8 - 0.45 * q, 0.97 * (1 - q ** 2.2)))
            ribbon(g, pts, widths, cols, view.eye, profile=FULL)
        # a low skirt of flame round the whole rim, under 1 stud, held down where the lens looks across it
        skirt = 0.9 * h_u
        wall_ring(g, ground, CRATER, skirt, [(0, _lin(WHITE), 1.6, 0.9 * h_u), (0.4, _lin(FLAME), 1.4, 0.8 * h_u), (1, _lin(ORANGE), 0.8, 0.0)],
                  seg=72, wobble=0.35, phase=f * 0.7,
                  mask=lambda t: _clamp(_sight_cap(view, ground + Vector((math.cos(t), 0, math.sin(t))) * CRATER) / max(skirt, 1e-3))
                  * (0.5 if _off(t, _S.get("lens_bearing", 0)) < 45 else 1.0))
        _note(8, "crown of fire, 14 tongues at the rim", rim_radius=CRATER, tallest=tallest, peak_tall=max(c[1] for c in T["crown"]),
              lens_quarter_max=max(c[1] for c in T["crown"] if _off(c[0], _S.get("lens_bearing", 0)) <= 45), capped_by_sight=capped, rise=h_u)
        # one tongue that runs along the floor toward the crowd for 30 studs
        head = CRATER + RUN * _out(_u(f, hit, hit + 6), 1.6)
        out = Vector((0, 0, -1))
        side = Vector((1, 0, 0))
        start = ground + out * CRATER
        for i, (jx, jh, ph) in enumerate(T["run"]):
            d = CRATER + (i + 0.5) * RUN / len(T["run"])
            if d > head:
                break
            born = hit + 6 * _clamp((d - CRATER) / RUN) ** (1 / 1.6)
            age = f - born
            life = 7.0
            if age > life:
                continue
            q = _clamp(age / life)
            p = ground + out * d + side * jx
            p.y = _floor_y(p)
            hh = 2.6 * jh * (1 - 0.4 * (d - CRATER) / RUN) * math.sin(math.pi * min(1.0, 0.15 + q)) * (1 - _smooth(_u(f, hit + 6, hit + 10)))
            if hh < 0.1:
                continue
            pts = [p + Vector((0.2 * math.sin(ph + k + f), hh * k / 5, 0)) for k in range(6)]
            ribbon(g, pts, [1.3 * (1 - k / 5) ** 0.7 + 0.05 for k in range(6)],
                   [(_ramp([(0, WHITE), (0.3, FLAME), (0.7, ORANGE), (1, EMBER)], k / 5 + 0.4 * q), 1.8, 0.9 * (1 - (k / 5) ** 2)) for k in range(6)],
                   view.eye, profile=FULL)
        if head > CRATER + 0.5:
            pts = [ground + out * (CRATER + (head - CRATER) * s) for s in (0, 0.25, 0.5, 0.75, 1.0)]
            for p in pts:
                p.y = _floor_y(p) + 0.03
            _flat_strip(g, pts, [1.6, 1.4, 1.2, 0.9, 0.4], _lin(ORANGE), 1.2 * (1 - _smooth(_u(f, hit + 6, hit + 10))), 0.7)
        _note(8, "the tongue along the floor toward the crowd", reach=head - CRATER)
    # -- the ground: char, a hot disc 9 across, twelve cracks 8 to 18 long over the stage's edge, the
    # plates that tilt up round the crater and drop back by 100
    cool = _u(f, hit, 150)
    hot = _ramp([(0, WHITE), (0.04, FLAME), (0.3, ORANGE), (1, EMBER)], cool)
    s = 0.9 - 0.5 * cool - 0.15 * _u(f, 150, last)
    disc(sm, ground - Vector((0, 0.01, 0)), *flat, CRATER + 0.6, CRATER + 0.6,
         [(0, _lin(CHAR), 1 / GAIN, 0.95), (0.85, _lin(CHAR), 1 / GAIN, 0.9), (1, _lin(CHAR), 1 / GAIN, 0.0)])
    disc(g, ground, *flat, CRATER, CRATER, [(0, hot, s * 1.3, 0.95), (0.3, hot, s, 0.85), (0.7, _ramp([(0, FLAME), (1, EMBER)], cool), s * 0.6, 0.5),
                                            (1, _lin(EMBER), s * 0.3, 0.0)])
    grow = _out(_u(f, hit, hit + 3))
    edge = _S.get("stage_r", 12.0)
    for ang, length, k1, k2, at1, at2 in T["cracks"]:
        reach = length * grow
        pts, dirs = [], []
        p = ground + Vector((math.cos(ang), 0, math.sin(ang))) * 1.0
        heading = ang
        travelled = 0.0
        steps = 14
        for i in range(steps + 1):
            q = i / steps
            if q > at1:
                heading = ang + k1
            if q > at2:
                heading = ang + k1 + k2
            if i:
                p = p + Vector((math.cos(heading), 0, math.sin(heading))) * (reach / steps)
            pts.append(p.copy())
            dirs.append(heading)
        out_pts, widths = [], []
        for i, p in enumerate(pts):
            q = i / steps
            on_stage = math.hypot(p.x, p.z) <= edge
            if i and on_stage != (math.hypot(pts[i - 1].x, pts[i - 1].z) <= edge):
                # over the stage's edge: down its side
                e = pts[i - 1].lerp(p, 0.5)
                out_pts += [Vector((e.x, FLOOR, e.z)), Vector((e.x, _S.get("floor_out", FLOOR), e.z))]
                widths += [0.5 * (1 - q) + 0.06] * 2
            pp = p.copy()
            pp.y = (FLOOR if on_stage else _S.get("floor_out", FLOOR)) + 0.006
            out_pts.append(pp)
            widths.append(0.5 * (1 - q) + 0.06)
        _crack_strip(g, out_pts, widths, ang, hot, s * 1.4, 0.95)
        _crack_strip(g, out_pts, [w * 3.5 for w in widths], ang, _ramp([(0, FLAME), (1, EMBER)], cool), s * 0.5, 0.25)
    _note(8, "crater: hot disc and twelve cracks", disc_across=2 * CRATER, crack_lengths=[round(c[1], 1) for c in T["cracks"]],
          crack_width="0.56 -> 0.06", colour_cool=cool, strength=s)
    if f <= hit + 13:
        tilt_u = _out(_u(f, hit, hit + 3), 2.0) * (1 - _smooth(_u(f, hit + 5, hit + 10)))
        bounce = 0.12 * math.sin(math.pi * _u(f, hit + 10, hit + 12))
        for ang, r_in, length, width, tilt, twist in T["plates"]:
            th = tilt * tilt_u + bounce * tilt
            _plate(g, sm, ground, ang + twist * 0.2, r_in, length, width, th, cool, view, 1 - _u(f, hit + 10, hit + 13))
        _note(8, "sixteen floor plates tilting up round the crater", plate_size="2.0-2.8 x 1.5-2.0 x 0.3",
              max_tilt_deg=round(math.degrees(max(p[4] for p in T["plates"]) * tilt_u), 1),
              inner_edge_up=round(max(p[2] * math.sin(p[4] * tilt_u) for p in T["plates"]), 2))
    # -- debris, 90-120: 24 chunks thrown out and up to 20 studs, with ember trails
    fps = _S["fps"]
    shown, top = 0, 0.0
    for ang, vy, vh, size, axis, spin, trail in T["chunks"][:_n(len(T["chunks"]))]:
        t = (f - hit) / fps
        if t <= 0:
            continue
        land_t = 2 * vy / GRAVITY
        out = Vector((math.cos(ang), 0, math.sin(ang)))

        def at(tt):
            p = ground + out * (CRATER + vh * tt)          # thrown from the rim, not from him
            p.y = 0.4 + vy * tt - 0.5 * GRAVITY * tt * tt
            return p
        if t < land_t:
            p = at(t)
            if p.y < _floor_y(p):
                p.y = _floor_y(p)
            fade = 1 - _u(f, 116, 120)
        else:
            p = at(land_t)
            p.y = _floor_y(p) + size / 2
            fade = 1 - _u(f, hit + land_t * fps, hit + land_t * fps + 5)
        if fade <= 0 or f > 120:
            continue
        shown += 1
        top = max(top, p.y)
        from mathutils import Matrix
        turn = Matrix.Rotation(spin * min(t, land_t), 3, axis)
        cube(sm, p, size, turn, _lin(STAGE_GREY), 1.0 / GAIN, fade)
        cube(g, p, size * 0.55, turn, _lin(ORANGE), 0.9 * (1 - cool), fade * 0.9)
        if t < land_t:
            path = [at(max(0.0, t - trail * k / 5 / fps * 2)) for k in range(6)]
            ribbon(g, path, [size * 0.8 * (1 - k / 5) + 0.03 for k in range(6)],
                   [(_ramp([(0, FLAME), (0.4, ORANGE), (1, EMBER)], k / 5), 0.9, 0.85 * fade * (1 - k / 5)) for k in range(6)], view.eye, profile=FULL)
    _note(8, "chunks with ember trails", count=shown, size="0.45-1.15", highest=top, gravity=GRAVITY)


def _crack_strip(m, pts, widths, ang, rgb, s, a):
    """A strip through pts lying on the floor (or down the stage's side), sideways across `ang`."""
    side = Vector((-math.sin(ang), 0, math.cos(ang)))
    prev = None
    for i, p in enumerate(pts):
        if i + 1 < len(pts):
            t = pts[i + 1] - p
        else:
            t = p - pts[i - 1]
        h = Vector((t.x, 0, t.z))
        sd = Vector((-h.z, 0, h.x)).normalized() if h.length > 1e-4 else side
        row = [m.vert(p + sd * (k * widths[i] / 2), rgb, s, a * w) for k, w in ((-1, 0.0), (-0.4, 1.0), (0.4, 1.0), (1, 0.0))]
        if prev is not None:
            for k in range(3):
                m.quad(prev[k], row[k], row[k + 1], prev[k + 1])
        prev = row


def _plate(g, sm, ground, ang, r_in, length, width, tilt, cool, view, alpha=1.0):
    """A floor plate round the crater, hinged on its outer edge, its inner edge lifted by `tilt`;
    the hole under it glows."""
    out = Vector((math.cos(ang), 0, math.sin(ang)))
    side = Vector((-out.z, 0, out.x))
    hinge = ground + out * (r_in + length)
    lift = Vector((0, 1, 0))
    back = (-out * math.cos(tilt) + lift * math.sin(tilt))      # from the hinge to the inner edge
    th = 0.22
    corners = []
    for d in (0.0, length):
        for sgn in (-1, 1):
            corners.append(hinge + back * d + side * (sgn * width / 2))
    normal = back.cross(side).normalized()
    if normal.y < 0:
        normal = -normal
    a, b, c, d = corners                                         # hinge-left, hinge-right, inner-left, inner-right
    top = [p + normal * th for p in (a, b, d, c)]
    bot = [a, b, d, c]
    col = _lin(STAGE_GREY)
    vs = [sm.vert(p, col, 1.0 / GAIN, alpha) for p in top + bot]       # settled, it fades back into the stage
    for q in ((0, 1, 2, 3), (4, 7, 6, 5), (0, 4, 5, 1), (1, 5, 6, 2), (2, 6, 7, 3), (3, 7, 4, 0)):
        sm.quad(*[vs[i] for i in q])
    if tilt > 0.02:
        hot = _ramp([(0, WHITE), (0.1, FLAME), (0.5, ORANGE), (1, EMBER)], cool)
        # the glowing hole the plate lifted out of, and its hot inner edge
        hole = [ground + out * (r_in + length) + side * (-width / 2), ground + out * (r_in + length) + side * (width / 2),
                ground + out * r_in + side * (width / 2), ground + out * r_in + side * (-width / 2)]
        hv = [g.vert(p + Vector((0, 0.012, 0)), hot, 1.6, 0.9 if i >= 2 else 0.3) for i, p in enumerate(hole)]
        g.quad(*hv)
        ev = [g.vert(p, hot, 2.0, 0.95) for p in (bot[2], bot[3], top[2], top[3])]
        g.quad(ev[0], ev[1], ev[2], ev[3])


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


def _body_samples(f):
    """His bones' ends and middles on frame f (cached)."""
    cache = _S.setdefault("body_samples", {})
    if f not in cache:
        pts = _S["data"]["points"][f]
        n = len(pts) // 2
        out = list(pts)
        for a, b in zip(pts[:n], pts[n:]):
            out += [a.lerp(b, 0.25), a.lerp(b, 0.5), a.lerp(b, 0.75)]
        cache[f] = out
    return cache[f]


def _behind_body(view, p, least):
    """How far behind p (away from the lens) a camera-facing card must go so that all of him is
    in front of it: at least `least`."""
    look = (p - view.eye)
    dist = look.length
    look = look / max(dist, 1e-6)
    far = max((q - view.eye).dot(look) for q in _body_samples(_S["frame"]))
    return max(least, far - dist + 1.2)              # 1.2: the bone ends are inside him; his surface is up to about 1 beyond


def _clear(view, p, margin):
    """True when nothing of his body lies behind root-space point p within `margin` studs of the
    sight line through it (V5: what is drawn there would cover him)."""
    eye = view.eye
    d = p - eye
    dist = d.length
    if dist < 1e-3:
        return False
    d = d / dist
    for q in _body_samples(_S["frame"]):
        v = q - eye
        along = v.dot(d)
        if along <= dist - 0.3:
            continue                                     # that part of him is in front of p
        if (v - d * along).length * dist / max(along, 1e-3) < margin + 0.8:      # 0.8: a limb's half-thickness and some air
            return False
    return True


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
            if p.y + 0.2 > _sight_cap(view, Vector((p.x, 0, p.z))) or not _clear(view, p, 0.15):
                continue                                   # never between the lens and him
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
        away.y = max(0.0, away.y)                         # never down across his legs
        rise = (Vector((0, 1, 0)) + 0.6 * away).normalized()
        if size > 0.02:
            look = (ball - view.eye).normalized()
            dist = (ball - view.eye).length
            grow = (dist + 0.9) / max(dist, 1e-3)            # behind the ball, same apparent size (V5)
            if _clear(view, ball + rise * (0.35 + size * 0.5), size * 0.5):
                blob(g, view, ball + rise * 0.35 + look * 0.9, size / 2 * grow, size / 2 * 1.3 * grow, flame_stops(0.9, 1.0), along=rise)
        if f <= blow:
            top = ball + rise * 0.75
            pts = [top + rise * (0.5 * k) + Vector((0.12 * math.sin(f * 0.35 + k), 0, 0)) for k in range(6)]
            for k, q in enumerate(pts):                   # the thread stops where it would cross him
                if not _clear(view, q, 0.25):
                    pts = pts[:k]
                    break
            if len(pts) >= 2:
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
            if _clear(view, p, 0.12):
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
            if not _clear(view, p, 0.05):
                continue                                  # the breath is seen beside his face, never over it
            if not _clear(view, p, 0.18 + 0.1 * q):
                continue
            blob(sm, view, p, 0.18 + 0.1 * q, 0.18 + 0.1 * q, soft_stops(_lin(PALE), 1.2 / GAIN * 3, 0.55 * (1 - q)))
        _note(9, "breath puff mouth -> ball", blobs=5)
    if blow <= f <= blow + 15:
        q = _u(f, blow, blow + 15)
        spot = _S["data"]["ball"][blow]
        for i in range(3):
            qq = _clamp(q * 1.2 - i * 0.1)
            p = spot + Vector((0.3 * (i - 1), 0.3 + 0.8 * qq + 0.3 * i, -3.0 * _out(qq)))
            r = (1 + 2 * qq) / 2
            if not _clear(view, p, r * 0.7):
                continue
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
    e = wide = 0.0
    if 8 in only and hit <= f <= hit + 3:
        e = (2500, 1000, 250, 0)[f - hit]
        wide = (50000, 28000, 10000, 0)[f - hit]       # 4b: the whole venue and the crowd's faces lit from the stage for 3 frames
    _light("FX_HitLight", ball + Vector((0, 0.8, 0)), e, _lin(WHITE), 30.0)
    slam = _S["slam"]
    _light("FX_HitWide", Vector((slam.x, 12.0, slam.z)), wide, _lin((255, 236, 200)), 60.0)
    _stage_ring(1.0 + (3.0 * (1 - _smooth(_u(f, hit, hit + 12))) if 8 in only and hit <= f <= hit + 12 else 0.0))
    # the crater's under-light, gone by 150
    e = 0.0
    if 9 in only and hit < f <= 150:
        e = 220 * (1 - _smooth(_u(f, hit + 2, 150)))
    elif 8 in only and f == hit:
        e = 0.0
    slam = _S["slam"]
    _light("FX_CraterLight", Vector((slam.x, 0.6, slam.z)), e, _lin(ORANGE), 14.0)


def _stage_ring(k):
    """4b: the stage's own ring flares on the hit (k = 1 is its normal glow)."""
    mat = bpy.data.materials.get("venue_orange")
    saved = _S.get("stage_ring_saved")
    if mat is None or saved is None:
        return
    shader = next(n for n in mat.node_tree.nodes if n.type == "BSDF_PRINCIPLED")
    colour, strength = saved
    c = _mix(Vector(colour[:3]), _lin(FLAME), _clamp(k - 1))
    shader.inputs["Emission Color"].default_value = (c.x, c.y, c.z, 1)
    shader.inputs["Emission Strength"].default_value = strength * k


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
    _S["frame"] = f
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
    _S["lens_bearing"] = math.radians(43)                 # DESIGN_V4 B3, until a camera says otherwise
    for key, at, centre in (("lens48", ev["ringup"], Vector((0, 0, 0))), ("lens77", ev["ringdown"], Vector((0, 0, 0))),
                            ("lens_bearing", ev["impact"] + 2, slam)):
        scene.frame_set(at)
        cam = VIEW["camera"] or huss_rig.camera_at(scene, at)
        if cam is not None:
            eye = huss_rig.to_rbx(cam.matrix_world.translation)
            _S[key] = math.atan2(eye.z - centre.z, eye.x - centre.x)
            if key == "lens_bearing":
                _S["lens_eye"] = eye
    scene.frame_set(frame)
    _floor_and_walls()
    _S["it"] = _impact_tables()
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
    mat = bpy.data.materials.get("venue_orange")
    if mat is not None:
        shader = next(n for n in mat.node_tree.nodes if n.type == "BSDF_PRINCIPLED")
        _S["stage_ring_saved"] = (tuple(shader.inputs["Emission Color"].default_value), shader.inputs["Emission Strength"].default_value)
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


def _floor_and_walls():
    """The stage's radius, the venue's floor beyond it and the inside of its walls, from the scene."""
    def box(name):
        obj = bpy.data.objects.get(name)
        if obj is None or obj.type != "MESH" or not obj.data.vertices:
            return None
        pts = [huss_rig.to_rbx(obj.matrix_world @ v.co) for v in obj.data.vertices]
        return (Vector((min(p.x for p in pts), min(p.y for p in pts), min(p.z for p in pts))),
                Vector((max(p.x for p in pts), max(p.y for p in pts), max(p.z for p in pts))))
    stage = box("Venue_Stage")
    _S["stage_r"] = (stage[1].x - stage[0].x) / 2 if stage else 12.0
    tops = [b[1].y for b in (box(n) for n in ("Venue_Lawn", "Venue_ClubFloor", "Venue_Floor", "Venue_FloorLit")) if b]
    _S["floor_out"] = (max(tops) + 0.03) if tops else FLOOR
    room = box("Venue_ClubFloor")
    lawn = box("Venue_Lawn")
    if room is not None:                                    # inside OVERTIME's walls (3 thick)
        _S["bounds"] = (room[0].x + 3, room[1].x - 3, room[0].z + 3, room[1].z - 3)
    elif lawn is not None:
        _S["bounds"] = (lawn[0].x, lawn[1].x, lawn[0].z, lawn[1].z)
    else:
        _S["bounds"] = None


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
        if "stage_ring_saved" in _S:
            _stage_ring(1.0)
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
