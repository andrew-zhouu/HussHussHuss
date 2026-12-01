"""Sight check: can the camera actually SEE the performer, in the real venue? (plain Python 3)

    python tools/lab/sight.py <frames> <venue.json> [options]

<frames> is one of
  * a clip: assets/exports/animations/<move>.json or StarterPlayerScripts/Client/Clips/<Move>.luau
    (replayed with tools/blender/huss_replay.py on --rig, the way the game plays it: body parts,
    ball, and the clip's own camera, offsets x reach; the ball at its size on each frame also hides
    the body points behind it, as "PerformerBall");
  * a camera-keys file (*.keys.json, see KEYS below): hand-written camera keys plus a flight path,
    for testing a camera idea before a clip exists;
  * a live recording from tools/studio/sight_probe.luau (JSON with "meta" and "frames"): the real
    camera and the real body, re-tested here against the dumped venue.
<venue.json> is a dump from review/showoff-advanced/venues/ (sight_probe dumpVenue + build_venues.py).

Everything is in the performer's space: x = his right, y = up from the stage top, z = behind him
(the venue's "frame"; a live recording is converted with it). For every frame it reports which of
the points head, upper torso, lower torso, both hands, both feet and the ball are hidden and by
which named parts (segment from the camera to the point against every visible part's real shape:
box, ball, cylinder; MeshParts, unions and wedges as their oriented boxes), whether each point is in
the picture and in the band the letterbox leaves (bars of --bar of the height, top and bottom) at
4:3, 16:10, 16:9, 19.5:9 and 21:9 (Roblox's field of view is vertical, so only the width changes),
the performer's height in the frame (top of the Head part to the lowest foot corner, share of the
picture height), whether the camera is inside or within 1 stud of a part, and the share of the
visible band covered by each named part (rays on a grid, nearest hit; above --threshold).

Exit status: 1 if any head, torso or ball point is hidden or outside the visible band (at any of
the --aspects) on any checked frame, else 0. 2 on bad input.

Options
  --rig PATH           avatar rig spec (default assets/blender/rigs/avatar_andrew.json)
  --rig-scale K        scale the rig uniformly (Model:ScaleTo), e.g. 1.48 for a transformed avatar
  --bar B              letterbox bar share (default 0.089 = 16:9 desktop; 0.1084 = 750 x 381 phone)
  --aspects LIST       comma list of names (default 4:3,16:10,16:9,19.5:9,21:9)
  --frames A-B         clip frames to check (default all)
  --fps F              keys/clip sampling rate (default 30)
  --grid ROWS          coverage rays over the picture height (default 36; 0 = no coverage)
  --threshold S        list parts covering at least this share (default 0.05)
  --crowd              count the crowd (ClientFX.Crowd) as occluders; off by default because a
                       dump holds them where they stood, not where they are during a show-off
  --out PATH           JSON output (default: next to <frames>, .sight.json)
  --compare LIVE.json  compare these frames with a live sight_probe recording point by point
  --quiet              no table

KEYS (a *.keys.json file):
  {"fps": 30, "duration": 5.2,
   "camera": [{"t": 0.0, "pos": [x, y, z], "look": [x, y, z], "fov": 50},
              {"t": 1.2, "pos": [...], "look": [...], "fov": 45, "cut": true}, ...],
   "points": {"from_live": "rec.json"}                     # the real body, nearest time
          or {"trails": "path/trails.txt", "rig": "..."}   # pelvis + ball path, upright body
          or [{"t": 0.0, "head": [x, y, z], "utorso": [...], ...}, ...]}
  Between keys position, look-at point and fov are linear; a key with "cut": true starts a new
  shot (the previous key holds until it). "rot": [qx, qy, qz, qw] may replace "look".
"""
import json
import math
import os
import sys

HERE = os.path.dirname(os.path.abspath(__file__))
REPO = os.path.dirname(os.path.dirname(HERE))
sys.path.insert(0, os.path.join(REPO, "tools", "blender"))
import huss_replay as R  # noqa: E402

ASPECTS = {"4:3": 4 / 3, "16:10": 16 / 10, "16:9": 16 / 9, "19.5:9": 19.5 / 9, "21:9": 21 / 9}
POINTS = ("head", "utorso", "ltorso", "rhand", "lhand", "rfoot", "lfoot", "ball")
PART_OF = {"head": "Head", "utorso": "UpperTorso", "ltorso": "LowerTorso", "rhand": "RightHand",
           "lhand": "LeftHand", "rfoot": "RightFoot", "lfoot": "LeftFoot"}
KEY_POINTS = ("head", "utorso", "ltorso", "ball")       # the exit status is about these
GATE = {"names": {"GateSign", "SignFrame", "GateBeam", "GatePillar", "GateTrim", "Balloon", "BalloonString"},
        "near_world": (0.0, 19.0, -86.0), "radius": 26.0}


# ---- small vector helpers ------------------------------------------------------------------------

def sub(a, b):
    return (a[0] - b[0], a[1] - b[1], a[2] - b[2])


def dot(a, b):
    return a[0] * b[0] + a[1] * b[1] + a[2] * b[2]


def unit(a):
    n = math.sqrt(dot(a, a)) or 1.0
    return (a[0] / n, a[1] / n, a[2] / n)


def cross(a, b):
    return (a[1] * b[2] - a[2] * b[1], a[2] * b[0] - a[0] * b[2], a[0] * b[1] - a[1] * b[0])


def look_at(pos, target):
    """CFrame.lookAt(pos, target) with world up, as huss_replay.CF."""
    f = unit(sub(target, pos))
    right = cross(f, (0.0, 1.0, 0.0))
    if dot(right, right) < 1e-12:
        right = (1.0, 0.0, 0.0)
    right = unit(right)
    up = cross(right, f)
    back = (-f[0], -f[1], -f[2])
    return R.CF(((right[0], up[0], back[0]), (right[1], up[1], back[1]), (right[2], up[2], back[2])), pos)


# ---- the venue -------------------------------------------------------------------------------------

class Shape:
    __slots__ = ("name", "kind", "cat", "path", "R", "p", "h", "rad", "approx", "world")

    def to_local(self, x):
        d = (x[0] - self.p[0], x[1] - self.p[1], x[2] - self.p[2])
        R_ = self.R
        return (R_[0][0] * d[0] + R_[1][0] * d[1] + R_[2][0] * d[2],
                R_[0][1] * d[0] + R_[1][1] * d[1] + R_[2][1] * d[2],
                R_[0][2] * d[0] + R_[1][2] * d[1] + R_[2][2] * d[2])

    def corners(self):
        hx, hy, hz = self.h
        R_, p = self.R, self.p
        out = []
        for sx in (-hx, hx):
            for sy in (-hy, hy):
                for sz in (-hz, hz):
                    out.append((R_[0][0] * sx + R_[0][1] * sy + R_[0][2] * sz + p[0],
                                R_[1][0] * sx + R_[1][1] * sy + R_[1][2] * sz + p[1],
                                R_[2][0] * sx + R_[2][1] * sy + R_[2][2] * sz + p[2]))
        return out


def load_venue(path, crowd=False):
    with open(path, encoding="utf-8") as f:
        venue = json.load(f)
    shapes = []
    for row in venue["parts"]:
        if row["transparency"] >= 0.95:
            continue
        if row["category"] == "crowd" and not crowd:
            continue
        c = row["local_cf"]
        s = Shape()
        s.name = row["name"] if row["category"] == "world" else row["category"] + ":" + row["name"]
        s.cat = row["category"]
        s.path = row["path"]
        s.R = ((c[3], c[4], c[5]), (c[6], c[7], c[8]), (c[9], c[10], c[11]))
        s.p = (c[0], c[1], c[2])
        s.h = (row["size"][0] / 2, row["size"][1] / 2, row["size"][2] / 2)
        s.rad = math.sqrt(dot(s.h, s.h))
        shape = row.get("shape")
        s.kind = {"Ball": "ball", "Cylinder": "cyl", "Block": "box"}.get(shape, "approx") if row["class"] == "Part" else "approx"
        s.approx = s.kind == "approx"
        s.world = row["cf"][:3]
        shapes.append(s)
    frame = R.CF.from12(venue["frame"])
    return venue, shapes, frame


def enter(s, a, b):
    """Where the segment a -> b enters the shape (0..1), -1 if it starts inside, None if it misses.
    The same test as tools/studio/sight_probe.luau."""
    p0 = s.to_local(a)
    p1 = s.to_local(b)
    d = (p1[0] - p0[0], p1[1] - p0[1], p1[2] - p0[2])
    h = s.h
    if s.kind == "ball":
        rr = min(h)
        A = dot(d, d)
        B = dot(p0, d)
        C = dot(p0, p0) - rr * rr
        if C <= 0:
            return -1
        disc = B * B - A * C
        if disc < 0 or A < 1e-12:
            return None
        t = (-B - math.sqrt(disc)) / A
        return t if 0 <= t <= 1 else None
    t0, t1 = 0.0, 1.0
    axes = (0,) if s.kind == "cyl" else (0, 1, 2)
    for ax in axes:
        o, dd, hh = p0[ax], d[ax], h[ax]
        if abs(dd) < 1e-9:
            if o < -hh or o > hh:
                return None
        else:
            ta, tb = (-hh - o) / dd, (hh - o) / dd
            if ta > tb:
                ta, tb = tb, ta
            if ta > t0:
                t0 = ta
            if tb < t1:
                t1 = tb
            if t0 > t1:
                return None
    if s.kind == "cyl":
        rr = min(h[1], h[2])
        A = d[1] * d[1] + d[2] * d[2]
        B = p0[1] * d[1] + p0[2] * d[2]
        C = p0[1] * p0[1] + p0[2] * p0[2] - rr * rr
        if A < 1e-12:
            if C > 0:
                return None
        else:
            disc = B * B - A * C
            if disc < 0:
                return None
            sq = math.sqrt(disc)
            ta, tb = (-B - sq) / A, (-B + sq) / A
            t0, t1 = max(t0, ta), min(t1, tb)
            if t0 > t1:
                return None
    if t0 <= 0:
        if s.kind == "cyl":
            inside = abs(p0[0]) <= h[0] and p0[1] * p0[1] + p0[2] * p0[2] <= min(h[1], h[2]) ** 2
        else:
            inside = abs(p0[0]) <= h[0] and abs(p0[1]) <= h[1] and abs(p0[2]) <= h[2]
        return -1 if inside else 0
    return t0


def blockers(shapes, a, b):
    ab = sub(b, a)
    len2 = dot(ab, ab)
    hits = []
    for s in shapes:
        w = sub(s.p, a)
        t = min(1.0, max(0.0, dot(w, ab) / len2)) if len2 > 0 else 0.0
        q = (a[0] + ab[0] * t - s.p[0], a[1] + ab[1] * t - s.p[1], a[2] + ab[2] * t - s.p[2])
        if dot(q, q) <= s.rad * s.rad:
            te = enter(s, a, b)
            if te is not None and 0 <= te < 0.999:
                hits.append((te, s))
    hits.sort(key=lambda x: x[0])
    return hits


def box_distance(s, x):
    p = s.to_local(x)
    dx = max(abs(p[0]) - s.h[0], 0.0)
    dy = max(abs(p[1]) - s.h[1], 0.0)
    dz = max(abs(p[2]) - s.h[2], 0.0)
    return math.sqrt(dx * dx + dy * dy + dz * dz)


# ---- the picture -----------------------------------------------------------------------------------

def ndc(cam, k, x):
    """(nx, ny, depth): ny in -1..1 over the picture's height; nx in the same units (the picture is
    -aspect..aspect wide). None, None, depth when behind the camera. cam is a Cam (inverse cached)."""
    l = cam.inv_cf.point(x)
    depth = -l[2]
    if depth <= 1e-4:
        return None, None, depth
    return l[0] / (depth * k), l[1] / (depth * k), depth


class Cam(R.CF):
    __slots__ = ("inv_cf",)


def as_cam(cf):
    c = Cam(cf.R, cf.p)
    c.inv_cf = cf.inv()
    return c


def coverage(cam, fov, shapes, rows, bar, aspects, threshold, gate_local):
    if rows <= 0:
        return None
    A = max(ASPECTS[a] for a in aspects)
    C = int(round(A * rows))
    k = math.tan(math.radians(fov) / 2)
    cw, ch = 2 * A / C, 2.0 / rows
    bins = {}
    for s in shapes:
        behind = front = 0
        x0 = y0 = float("inf")
        x1 = y1 = float("-inf")
        for x in s.corners():
            nx, ny, depth = ndc(cam, k, x)
            if depth <= 0.05:
                behind += 1
            else:
                front += 1
                x0, x1, y0, y1 = min(x0, nx), max(x1, nx), min(y0, ny), max(y1, ny)
        if not front:
            continue
        if behind:
            c0, c1, r0, r1 = 0, C - 1, 0, rows - 1
        else:
            if x1 < -A or x0 > A or y1 < -1 or y0 > 1:
                continue
            c0, c1 = max(0, int(math.floor((x0 + A) / cw))), min(C - 1, int(math.floor((x1 + A) / cw)))
            r0, r1 = max(0, int(math.floor((1 - y1) / ch))), min(rows - 1, int(math.floor((1 - y0) / ch)))
        for r in range(r0, r1 + 1):
            for c in range(c0, c1 + 1):
                bins.setdefault(r * C + c, []).append(s)
    band = 1 - 2 * bar
    acc = {a: {"n": 0, "sky": 0, "names": {}, "gate": 0} for a in aspects}
    origin = cam.p
    for r in range(rows):
        ny = 1 - (r + 0.5) * ch
        if abs(ny) > band:
            continue
        for c in range(C):
            nx = -A + (c + 0.5) * cw
            d = cam.vector(unit((nx * k, ny * k, -1.0)))
            b = (origin[0] + d[0] * 2000, origin[1] + d[1] * 2000, origin[2] + d[2] * 2000)
            best, bt = None, float("inf")
            for s in bins.get(r * C + c, ()):
                te = enter(s, origin, b)
                if te is not None and 0 <= te < bt:
                    best, bt = s, te
            for a in aspects:
                if abs(nx) <= ASPECTS[a]:
                    o = acc[a]
                    o["n"] += 1
                    if best is None:
                        o["sky"] += 1
                    else:
                        o["names"][best.name] = o["names"].get(best.name, 0) + 1
                        if gate_local and best.name in GATE["names"] and math.dist(best.p, gate_local) <= GATE["radius"]:
                            o["gate"] += 1
    out = {}
    for a in aspects:
        o = acc[a]
        n = max(o["n"], 1)
        top = sorted(((name, round(v / n, 3)) for name, v in o["names"].items() if v / n >= threshold), key=lambda x: -x[1])
        out[a] = {"sky": round(o["sky"] / n, 3), "top": top, "gate": round(o["gate"] / n, 3) if gate_local else None}
    return out


def analyse(frame, shapes, opts, gate_local):
    """frame: {t, f, cam: CF, fov, pts: {name: (x, y, z)}, head_box: (CF, size), feet: [(CF, size)]}."""
    cam = as_cam(frame["cam"])
    fov = frame["fov"]
    k = math.tan(math.radians(fov) / 2)
    band = 1 - 2 * opts["bar"]
    row = {"f": frame["f"], "t": round(frame["t"], 4), "cam": [round(v, 3) for v in cam.p],
           "rot": [round(v, 5) for v in cam.q()], "fov": round(fov, 3), "pts": {}}
    for name in POINTS:
        x = frame["pts"].get(name)
        if x is None:
            continue
        nx, ny, depth = ndc(cam, k, x)
        hits = blockers(shapes, cam.p, x)
        ball = frame.get("ball_shape")
        if ball is not None and name != "ball":
            # The performer's own ball, at its size on this frame, can hide him (a clip's size track).
            te = enter(ball, cam.p, x)
            if te is not None and 0 <= te < 0.999:
                hits = sorted(hits + [(te, ball)], key=lambda h: h[0])
        inside = {a: (nx is not None and abs(nx) <= ASPECTS[a] and abs(ny) <= 1) for a in opts["aspects"]}
        inband = {a: (nx is not None and abs(nx) <= ASPECTS[a] and abs(ny) <= band) for a in opts["aspects"]}
        row["pts"][name] = {"p": [round(v, 3) for v in x], "nx": None if nx is None else round(nx, 4),
                            "ny": None if ny is None else round(ny, 4), "d": round(depth, 2),
                            "hid": [s.name for _t, s in hits[:4]], "nhid": len(hits),
                            "approx": any(s.approx for _t, s in hits), "in": inside, "band": inband}
    if frame.get("head_box") and frame.get("feet"):
        top, low, ok = float("-inf"), float("inf"), True
        cf, size = frame["head_box"]
        for x in cf.corners(size):
            _, ny, _ = ndc(cam, k, x)
            if ny is None:
                ok = False
                break
            top = max(top, ny)
        for cf, size in frame["feet"]:
            for x in cf.corners(size):
                _, ny, _ = ndc(cam, k, x)
                if ny is None:
                    ok = False
                    break
                low = min(low, ny)
        if ok:
            row["headTop"], row["footLow"], row["height"] = round(top, 4), round(low, 4), round((top - low) / 2, 4)
    # without part boxes (a keys file with bare points): head centre to the lower foot centre
    hp, feet = row["pts"].get("head"), [row["pts"].get(n) for n in ("rfoot", "lfoot")]
    if hp and hp["ny"] is not None and all(f and f["ny"] is not None for f in feet):
        row["heightPts"] = round((hp["ny"] - min(f["ny"] for f in feet)) / 2, 4)
    row["camIn"], row["camNear"] = [], []
    for s in shapes:
        w = sub(s.p, cam.p)
        if dot(w, w) <= (s.rad + 1) ** 2:
            dist = box_distance(s, cam.p)
            if dist <= 0:
                row["camIn"].append(s.name)
            elif dist <= 1:
                row["camNear"].append(s.name)
    row["cov"] = coverage(cam, fov, shapes, opts["grid"], opts["bar"], opts["aspects"], opts["threshold"], gate_local)
    bad = []
    for name in KEY_POINTS:
        p = row["pts"].get(name)
        if not p:
            continue
        if p["nhid"]:
            bad.append(name + " hidden")
        out = [a for a in opts["aspects"] if not p["band"][a]]
        if out:
            bad.append(name + " out " + ",".join(out))
    row["fail"] = bad
    return row


# ---- where the frames come from --------------------------------------------------------------------

def scale_rig(rig, k):
    """Model:ScaleTo(k) on a rig spec: every length x k."""
    if abs(k - 1) < 1e-9:
        return rig
    out = dict(rig)
    out["hipHeight"] = rig["hipHeight"] * k
    out["rootSize"] = tuple(v * k for v in rig["rootSize"])
    out["scale"] = rig["scale"] * k
    out["sizes"] = {n: tuple(v * k for v in s) for n, s in rig["sizes"].items()}
    out["joints"] = [dict(j, f0=R.CF(j["f0"].R, tuple(v * k for v in j["f0"].p)),
                          f1inv=R.CF(j["f1inv"].R, tuple(v * k for v in j["f1inv"].p))) for j in rig["joints"]]
    out["accessories"] = [dict(a, size=tuple(v * k for v in a["size"]), cf=R.CF(a["cf"].R, tuple(v * k for v in a["cf"].p)))
                          for a in rig["accessories"]]
    return out


def frames_from_clip(path, rig, opts):
    clip = R.load_clip(path)
    if not clip["camera"]:
        raise SystemExit("the clip has no camera: write a keys file instead")
    lo, hi = opts["frames"] or (0, clip["frames"] - 1)
    out = []
    times = opts.get("times") or {}
    for f in range(lo, min(hi, clip["frames"] - 1) + 1):
        t = times.get(f, R.frame_time(f))
        s = R.pose(clip, rig, t)
        cam, fov = s["camera"]
        pts = {name: s["parts"][part].p for name, part in PART_OF.items()}
        ball = None
        if s["ball"]:
            pts["ball"] = s["ball"][0]
            ball = Shape()
            ball.name, ball.kind, ball.cat, ball.path, ball.approx = "PerformerBall", "ball", "performer", "", False
            ball.R, ball.p = ((1, 0, 0), (0, 1, 0), (0, 0, 1)), tuple(s["ball"][0])
            ball.h = (s["ball"][1],) * 3
            ball.rad, ball.world = s["ball"][1], tuple(s["ball"][0])
        out.append({"f": f, "t": t, "cam": cam, "fov": fov, "pts": pts, "exact": s["exact"], "ball_shape": ball,
                    "head_box": (s["parts"]["Head"], s["sizes"]["Head"]),
                    "feet": [(s["parts"][n], s["sizes"][n]) for n in ("RightFoot", "LeftFoot")]})
    return out, {"source": "clip", "clip": clip["source"], "reach": round(rig["hipHeight"] / clip["hipHeight"], 4)}


def live_to_local(rec, frame_cf):
    """A sight_probe recording, converted into the venue's performer space."""
    inv = frame_cf.inv()
    out = []
    for s in rec["frames"]:
        r = s["rot"]
        world = R.CF(((r[0], r[1], r[2]), (r[3], r[4], r[5]), (r[6], r[7], r[8])), s["cam"])
        cam = inv * world
        pts = {name: inv.point(p["w"]) for name, p in s["pts"].items()}
        out.append({"f": s["f"], "t": s["t"], "cam": cam, "fov": s["fov"], "pts": pts, "live": s})
    return out


def rest_offsets(rig):
    """Body part centres relative to the LowerTorso, standing (every joint Transform = identity)."""
    rs = rig["rootSize"]
    parts = {"HumanoidRootPart": R.CF(p=(0.0, rig["hipHeight"] + rs[1] / 2, 0.0))}
    for j in rig["joints"]:
        parts[j["child"]] = parts[j["parent"]] * j["f0"] * j["f1inv"]
    base = parts["LowerTorso"].p
    return {name: sub(parts[part].p, base) for name, part in PART_OF.items()}, parts, base


def read_trails(path):
    rows = []
    for line in open(path, encoding="utf-8"):
        bits = line.replace("|", " ").split()
        if len(bits) == 8 and bits[0].isdigit():
            f, t, py, _sp, bx, by, bz, _bs = bits
            rows.append({"f": int(f), "t": float(t), "pelvis": float(py), "ball": (float(bx), float(by), float(bz))})
    return rows


def resolve(p, beside):
    """A path as given, else beside the keys file, else from the repo root."""
    for c in (p, os.path.join(os.path.dirname(os.path.abspath(beside)), p), os.path.join(REPO, p)):
        if os.path.exists(c):
            return c
    raise SystemExit("not found: " + p)


def frames_from_keys(path, rig, venue_frame, opts):
    keys = json.load(open(path, encoding="utf-8"))
    fps = keys.get("fps", opts["fps"])
    cams = sorted(keys["camera"], key=lambda k: k["t"])
    duration = keys.get("duration", cams[-1]["t"])
    n = int(round(duration * fps))
    src = keys.get("points")
    live, trails = None, None
    if isinstance(src, dict) and src.get("from_live"):
        live = live_to_local(json.load(open(resolve(src["from_live"], path), encoding="utf-8")), venue_frame)
    elif isinstance(src, dict) and src.get("trails"):
        trails = read_trails(resolve(src["trails"], path))
        offsets, rest, _base = rest_offsets(rig)
        reach = rig["hipHeight"] / 2.1924     # the stand-in's hip height (r15_default.json)
    explicit = src if isinstance(src, list) else None

    def cam_at(t):
        prev, nxt = cams[0], (cams[1] if len(cams) > 1 else None)
        for i, key in enumerate(cams):
            if key["t"] <= t + 1e-9:
                prev = key
                nxt = cams[i + 1] if i + 1 < len(cams) else None
        if nxt is None or nxt.get("cut") or nxt["t"] <= prev["t"]:
            a, b, u = prev, prev, 0.0
        else:
            a, b, u = prev, nxt, (t - prev["t"]) / (nxt["t"] - prev["t"])
        pos = R._lerp3(a["pos"], b["pos"], u)
        fov = a["fov"] + (b["fov"] - a["fov"]) * u
        if "look" in a:
            cf = look_at(pos, R._lerp3(a["look"], b.get("look", a["look"]), u))
        else:
            cf = R.CF.of(R.slerp(a["rot"], b.get("rot", a["rot"]), u), pos)
        return cf, fov

    out = []
    lo, hi = opts["frames"] or (0, n)
    for f in range(lo, min(hi, n) + 1):
        t = f / fps
        cam, fov = cam_at(t)
        frame = {"f": f, "t": t, "cam": cam, "fov": fov, "pts": {}}
        if live:
            best = min(live, key=lambda r: abs(r["t"] - t))
            frame["pts"] = best["pts"]
            frame["live"] = best["live"]
        elif trails:
            tr = min(trails, key=lambda r: abs(r["t"] - t))
            pelvis = (0.0, tr["pelvis"] * reach, 0.0)
            frame["pts"] = {name: tuple(pelvis[i] + off[i] for i in range(3)) for name, off in offsets.items()}
            frame["pts"]["ball"] = tuple(v * reach for v in tr["ball"])
            lift = pelvis[1] - _base[1]
            frame["head_box"] = (R.CF(rest["Head"].R, (rest["Head"].p[0], rest["Head"].p[1] + lift, rest["Head"].p[2])), rig["sizes"]["Head"])
            frame["feet"] = [(R.CF(rest[nm].R, (rest[nm].p[0], rest[nm].p[1] + lift, rest[nm].p[2])), rig["sizes"][nm]) for nm in ("RightFoot", "LeftFoot")]
        elif explicit:
            best = min(explicit, key=lambda r: abs(r["t"] - t))
            frame["pts"] = {name: tuple(v) for name, v in best.items() if name in POINTS}
        out.append(frame)
    return out, {"source": "keys", "keys": os.path.relpath(path, REPO).replace(os.sep, "/"),
                 "points": "live" if live else ("trails (upright body, approximate)" if trails else "explicit")}


# ---- comparing with a live recording ---------------------------------------------------------------

def angle_deg(Ra, Rb):
    return R.angle_between(R.matq(Ra), R.matq(Rb))


def live_verdicts(live, bar, aspects):
    """The live probe's own verdicts, in this tool's terms."""
    band = 1 - 2 * bar
    out = {}
    for name, p in live["pts"].items():
        nx, ny = p.get("nx"), p.get("ny")
        out[name] = {"hidden": p["nhid"] > 0, "hid": p["hid"],
                     "band": {a: (nx is not None and abs(nx) <= ASPECTS[a] and abs(ny) <= band) for a in aspects}}
    return out


def compare(rows, frames, live_rec, frame_cf, opts):
    """Point by point: this run's inputs (camera, body, ball) against the live recording's, and this
    run's verdicts against the live probe's verdicts."""
    live = {r["f"]: r for r in live_to_local(live_rec, frame_cf)}
    rep = {"frames": 0, "cam_pos": [], "cam_rot": [], "fov": [], "point_pos": [], "height": [], "gate": [], "sky": [],
           "hidden_agree": 0, "hidden_total": 0, "band_agree": 0, "band_total": 0, "disagreements": [], "per_frame": []}
    for row, fr in zip(rows, frames):
        lv = live.get(row["f"])
        if not lv:
            continue
        rep["frames"] += 1
        s = lv["live"]
        dp = math.dist(fr["cam"].p, lv["cam"].p)
        dr = angle_deg(fr["cam"].R, lv["cam"].R)
        df = abs(fr["fov"] - lv["fov"])
        rep["cam_pos"].append(dp)
        rep["cam_rot"].append(dr)
        rep["fov"].append(df)
        worst = 0.0
        verdict = live_verdicts(s, opts["bar"], opts["aspects"])
        for name, p in row["pts"].items():
            if name not in lv["pts"]:
                continue
            d = math.dist(p["p"], lv["pts"][name])
            worst = max(worst, d)
            rep["point_pos"].append(d)
            v = verdict[name]
            rep["hidden_total"] += 1
            if (p["nhid"] > 0) == v["hidden"]:
                rep["hidden_agree"] += 1
            else:
                rep["disagreements"].append({"f": row["f"], "point": name, "offline": p["hid"], "live": v["hid"]})
            for a in opts["aspects"]:
                rep["band_total"] += 1
                if p["band"][a] == v["band"][a]:
                    rep["band_agree"] += 1
                else:
                    rep["disagreements"].append({"f": row["f"], "point": name, "aspect": a, "offline_in_band": p["band"][a],
                                                 "offline_ny": p["ny"], "live_ny": s["pts"][name].get("ny")})
        if row.get("height") is not None and s.get("height") is not None and row.get("height_from") != "live":
            rep["height"].append(abs(row["height"] - s["height"]))
        lc = (s.get("cov") or {}).get("16:9")
        oc = (row.get("cov") or {}).get("16:9")
        if lc and oc:
            g_live = (lc.get("groups") or {}).get("gate")
            if oc.get("gate") is not None and g_live is not None:
                rep["gate"].append(abs(oc["gate"] - g_live))
            rep["sky"].append(abs(oc["sky"] - lc["sky"]))
        rep["per_frame"].append({"f": row["f"], "cam_pos": round(dp, 4), "cam_rot": round(dr, 3), "fov": round(df, 3),
                                 "worst_point": round(worst, 4), "height": [row.get("height"), s.get("height")],
                                 "gate": [oc and oc.get("gate"), lc and (lc.get("groups") or {}).get("gate")],
                                 "sky": [oc and oc.get("sky"), lc and lc.get("sky")]})

    def stat(xs):
        return {"max": round(max(xs), 4), "mean": round(sum(xs) / len(xs), 4), "n": len(xs)} if xs else None
    for key in ("cam_pos", "cam_rot", "fov", "point_pos", "height", "gate", "sky"):
        rep[key] = stat(rep[key])
    return rep


# ---- main --------------------------------------------------------------------------------------------

def mark(p, aspect):
    if not p:
        return "-"
    m = "o" if p["band"][aspect] else ("^" if p["ny"] is not None and p["ny"] > 0 else "x")
    return ("#" if p["nhid"] else "") + m


def table(rows, aspect):
    print("o = in the visible band at %s, ^ above it, x elsewhere out, # = hidden by a part" % aspect)
    print("f    t      cam x      y      z  fov  h     " + " ".join(n[:5].ljust(5) for n in POINTS) + " gate  top / blockers")
    for r in rows:
        c = (r.get("cov") or {}).get(aspect) or {}
        top = ", ".join("%s %.2f" % x for x in c.get("top", [])[:2])
        blk = sorted({n for p in r["pts"].values() for n in p["hid"]})
        h = r.get("height")
        print("%4d %.3f %6.1f %6.1f %6.1f %4.0f %5s " % (r["f"], r["t"], r["cam"][0], r["cam"][1], r["cam"][2], r["fov"],
                                                    "%.2f" % h if h is not None else "?")
              + " ".join(mark(r["pts"].get(n), aspect).ljust(5) for n in POINTS)
              + " %5s %s%s%s" % ("%.2f" % c["gate"] if c.get("gate") is not None else "", top,
                                  (" | " + ",".join(blk)) if blk else "", (" | camIn " + ",".join(r["camIn"])) if r["camIn"] else ""))


def kind_of(path):
    if path.endswith(".luau"):
        return "clip"
    if path.endswith(".keys.json"):
        return "keys"
    with open(path, encoding="utf-8") as f:
        data = json.load(f)
    if "meta" in data and "frames" in data:
        return "live"
    if "rot" in data and "joints" in data:
        return "clip"
    return None


def main(argv):
    import argparse
    ap = argparse.ArgumentParser(description="Sight check of a clip, camera keys or a live recording in a venue dump.")
    ap.add_argument("frames")
    ap.add_argument("venue")
    ap.add_argument("--rig", default="assets/blender/rigs/avatar_andrew.json")
    ap.add_argument("--rig-scale", type=float, default=1.0)
    ap.add_argument("--bar", type=float, default=0.089)
    ap.add_argument("--aspects", default="4:3,16:10,16:9,19.5:9,21:9")
    ap.add_argument("--frames", dest="range", default=None)
    ap.add_argument("--fps", type=float, default=30)
    ap.add_argument("--grid", type=int, default=36)
    ap.add_argument("--threshold", type=float, default=0.05)
    ap.add_argument("--crowd", action="store_true")
    ap.add_argument("--out", default=None)
    ap.add_argument("--compare", default=None)
    ap.add_argument("--quiet", action="store_true")
    ap.add_argument("--times-from", default=None, help="clip only: take each frame's clip time from this live recording "
                    "(its rendered sample nearest the frame), so the comparison is not about sampling time")
    a = ap.parse_args(argv)
    aspects = [x for x in a.aspects.split(",") if x]
    for x in aspects:
        if x not in ASPECTS:
            print("unknown aspect " + x, file=sys.stderr)
            return 2
    rng = None
    if a.range:
        lo, _, hi = a.range.partition("-")
        rng = (int(lo), int(hi or lo))
    opts = {"bar": a.bar, "aspects": aspects, "frames": rng, "fps": a.fps, "grid": a.grid, "threshold": a.threshold}
    if a.times_from:
        opts["times"] = {r["f"]: r["t"] for r in json.load(open(R._absolute(a.times_from), encoding="utf-8"))["frames"]}
    venue, shapes, vframe = load_venue(R._absolute(a.venue), crowd=a.crowd)
    gate_local = vframe.inv().point(GATE["near_world"]) if venue.get("venue") == "party" else None
    rig = scale_rig(R.load_rig(a.rig), a.rig_scale)
    path = R._absolute(a.frames)
    kind = kind_of(path)
    if kind == "clip":
        frames, info = frames_from_clip(path, rig, opts)
    elif kind == "keys":
        frames, info = frames_from_keys(path, rig, vframe, opts)
    elif kind == "live":
        rec = json.load(open(path, encoding="utf-8"))
        frames = live_to_local(rec, vframe)
        if rng:
            frames = [f for f in frames if rng[0] <= f["f"] <= rng[1]]
        info = {"source": "live", "recording": rec["meta"]}
    else:
        print("not a clip, keys file or sight_probe recording: " + a.frames, file=sys.stderr)
        return 2
    rows = [analyse(fr, shapes, opts, gate_local) for fr in frames]
    for fr, row in zip(frames, rows):
        if row.get("height") is None and fr.get("live") and fr["live"].get("height") is not None:
            row["height"] = fr["live"]["height"]
            row["height_from"] = "live"
    out = {"format": "sight/1", "venue": venue.get("venue"), "input": info, "bar": a.bar, "aspects": aspects,
           "rig": rig["name"], "rig_scale": a.rig_scale, "crowd": a.crowd, "parts": len(shapes), "frames": rows}
    failing = [r["f"] for r in rows if r["fail"]]
    out["failing_frames"] = failing
    if a.compare:
        out["compare"] = compare(rows, frames, json.load(open(R._absolute(a.compare), encoding="utf-8")), vframe, opts)
    target = a.out or os.path.splitext(path)[0] + ".sight.json"
    with open(target, "w", encoding="utf-8") as f:
        json.dump(out, f, separators=(",", ":"))
    if not a.quiet:
        table(rows, "16:9" if "16:9" in aspects else aspects[0])
    print("%d frames, %d failing (head/torso/ball hidden or outside the band at %s, bar %.4f) -> %s"
          % (len(rows), len(failing), "/".join(aspects), a.bar, os.path.relpath(target, REPO)))
    if a.compare:
        c = out["compare"]
        print("vs live (%d frames): camera %s studs, %s deg, fov %s; points %s studs; height %s; "
              "hidden verdicts %d/%d agree; in-band verdicts %d/%d agree; gate share %s; sky share %s"
              % (c["frames"], c["cam_pos"], c["cam_rot"], c["fov"], c["point_pos"], c["height"],
                 c["hidden_agree"], c["hidden_total"], c["band_agree"], c["band_total"], c["gate"], c["sky"]))
    return 1 if failing else 0


if __name__ == "__main__":
    sys.exit(main(sys.argv[1:]))
