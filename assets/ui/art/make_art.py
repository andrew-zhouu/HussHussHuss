"""The HUSS HUSS HUSS collection art, as SVG. Run it to (re)write one .svg per basketball in balls/
one per SHOW OFF move in moves/ and one per LOCK IN form in forms/, and sheet.html, a contact sheet for looking at them.

    python assets/ui/art/make_art.py

Every ball is an original illustration of the ball the game really gives you (the colour, the
material and the effects of CharacterFX.BALL_LOOKS, the name and the line of Config.Balls), drawn
as one family:

  * 512 x 512 units. The ball itself is always the same circle (centre 256, 282, radius 150), so
    twelve of them line up on a shelf; what makes each one its own shape is what it wears.
  * One key light from the upper left, a soft reflected light from the lower right.
  * The game's ink (#1b1035) as a thick outline round the whole silhouette and for the seams.
  * A transparent background, no sticker edge and no drop shadow: the interface puts each ball
    on its own stage.

tools/ui/art_atlas.py renders them into the atlases the game uses.
"""
import math
import os

INK = "#1b1035"
HERE = os.path.dirname(os.path.abspath(__file__))
CX, CY, R = 256, 282, 150
OUT = 11  # the outline's visible width


def pt(deg, r=R, cx=CX, cy=CY):
    a = math.radians(deg)
    return cx + r * math.cos(a), cy + r * math.sin(a)


def P(deg, r=R, cx=CX, cy=CY):
    x, y = pt(deg, r, cx, cy)
    return "%.1f %.1f" % (x, y)


def stops(*items):
    out = []
    for item in items:
        o, c = item[0], item[1]
        a = ' stop-opacity="%s"' % item[2] if len(item) > 2 else ""
        out.append('<stop offset="%s" stop-color="%s"%s/>' % (o, c, a))
    return "".join(out)


def radial(gid, *items, cx=0.36, cy=0.28, r=0.82, fx=None, fy=None):
    f = ' fx="%s" fy="%s"' % (fx, fy) if fx is not None else ""
    return '<radialGradient id="%s" cx="%s" cy="%s" r="%s"%s>%s</radialGradient>' % (gid, cx, cy, r, f, stops(*items))


def linear(gid, *items, x1=0, y1=0, x2=0, y2=1, user=False):
    u = ' gradientUnits="userSpaceOnUse"' if user else ""
    return '<linearGradient id="%s" x1="%s" y1="%s" x2="%s" y2="%s"%s>%s</linearGradient>' % (gid, x1, y1, x2, y2, u, stops(*items))


COMMON = (
    '<clipPath id="ball"><circle cx="256" cy="282" r="150"/></clipPath>'
    '<filter id="b2" x="-20%" y="-20%" width="140%" height="140%"><feGaussianBlur stdDeviation="2"/></filter>'
    '<filter id="b4" x="-30%" y="-30%" width="160%" height="160%"><feGaussianBlur stdDeviation="4"/></filter>'
    '<filter id="b9" x="-40%" y="-40%" width="180%" height="180%"><feGaussianBlur stdDeviation="9"/></filter>'
    '<filter id="b20" x="-60%" y="-60%" width="220%" height="220%"><feGaussianBlur stdDeviation="20"/></filter>'
    # The shared light on every ball: where the form turns away from the key light, and the dark
    # line where it meets the outline.
    + radial("shade", (0, "#000", 0), (0.5, "#000", 0), (0.78, "#1b0a3a", 0.3), (1, "#1b0a3a", 0.68), cx=0.36, cy=0.3, r=0.86)
    + radial("edge", (0, "#000", 0), (0.82, "#000", 0), (1, "#0b0520", 0.4), cx=0.5, cy=0.5, r=0.5)
    + linear("spec", (0, "#fff", 0.95), (1, "#fff", 0.05))
)


def pebble(fid, freq, depth, seed=7):
    """A pebbled skin: noise lit from the upper left, to lay over a ball."""
    return ('<filter id="%s" x="0" y="0" width="100%%" height="100%%" color-interpolation-filters="sRGB">'
            '<feTurbulence type="fractalNoise" baseFrequency="%s" numOctaves="2" seed="%s" result="n"/>'
            '<feDiffuseLighting in="n" surfaceScale="%s" diffuseConstant="1.25" lighting-color="#ffffff" result="l"><feDistantLight azimuth="225" elevation="52"/></feDiffuseLighting>'
            '<feComposite in="l" in2="SourceAlpha" operator="in"/></filter>') % (fid, freq, seed, depth)


def svg(defs, body):
    return ('<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 512 512" width="512" height="512">'
            '<defs>%s%s</defs>%s</svg>') % (COMMON, defs, body)


def disc(fill, r=R, extra=""):
    return '<circle cx="256" cy="282" r="%s" fill="%s"%s/>' % (r, fill, extra)


def ink_disc(r=R):
    return '<circle cx="256" cy="282" r="%s" fill="%s" stroke="%s" stroke-width="%s"/>' % (r, INK, INK, OUT * 2)


def crescent(color, opacity, dx=-7, dy=-7, blur="b2"):
    """Light catching one edge of the ball: the ball, less the same circle moved away from that edge."""
    return ('<g clip-path="url(#ball)"><path fill-rule="evenodd" fill="%s" opacity="%s" filter="url(#%s)" '
            'd="M106 282a150 150 0 1 0 300 0a150 150 0 1 0 -300 0ZM%s %sa150 150 0 1 0 300 0a150 150 0 1 0 -300 0Z"/></g>'
            % (color, opacity, blur, 106 + dx, 282 + dy))


def light(spec=0.9, rim="#8fe9ff", rim_op=0.85, kick="#ff9ae0", kick_op=0.4, shade=1.0, glint=True, soft=False):
    """The shared lighting pass over a ball's base coat: the form shadow, a cool light catching the
    lower right edge (the party behind it), a warm one on the left, and the key light's highlight."""
    out = [disc("url(#shade)", extra=' opacity="%s"' % shade), disc("url(#edge)")]
    out.append(crescent(rim, rim_op * 0.55, -13, -13, "b4") + crescent(rim, rim_op, -6, -6) + crescent(kick, kick_op, 8, 1, "b4"))
    if spec > 0:
        out.append('<g clip-path="url(#ball)"><ellipse cx="204" cy="212" rx="78" ry="46" fill="#fff" opacity="%s" transform="rotate(-38 204 212)" filter="url(#b20)"/>' % (spec * 0.42))
        out.append('<ellipse cx="194" cy="202" rx="%s" ry="%s" fill="url(#spec)" opacity="%s" transform="rotate(-38 194 202)" filter="url(#%s)"/></g>' % (58 if soft else 46, 30 if soft else 21, spec, "b9" if soft else "b2"))
        if glint:
            out.append('<ellipse cx="182" cy="194" rx="19" ry="8.5" fill="#fff" opacity="%s" transform="rotate(-38 182 194)"/>' % min(1, spec + 0.08))
            out.append('<circle cx="221" cy="168" r="5" fill="#fff" opacity="%s"/>' % min(1, spec))
    return "".join(out)


SEAMS = ("M0 -150 Q40 0 0 150", "M-150 0 Q0 52 150 0", "M-108 -104 Q-34 0 -108 104", "M108 -104 Q66 0 108 104")


def seams(color=INK, width=9, rot=-20, groove="#ffffff", groove_op=0.3, dark_op=0.0, opacity=1, extra=""):
    d = " ".join(SEAMS)
    out = ['<g clip-path="url(#ball)"><g transform="translate(256 282) rotate(%s)" fill="none" stroke-linecap="round"%s>' % (rot, extra)]
    if groove_op > 0:
        out.append('<path d="%s" stroke="%s" stroke-width="%s" opacity="%s" transform="translate(2.5 3.5)"/>' % (d, groove, width * 0.7, groove_op))
    if dark_op > 0:
        out.append('<path d="%s" stroke="#000" stroke-width="%s" opacity="%s" transform="translate(-2 -2.5)"/>' % (d, width, dark_op))
    out.append('<path d="%s" stroke="%s" stroke-width="%s" opacity="%s"/>' % (d, color, width, opacity))
    out.append("</g></g>")
    return "".join(out)


def spark(x, y, r, fill="#ffffff", ink=True, rot=0):
    k = r * 0.22
    d = "M%.1f %.1f Q%.1f %.1f %.1f %.1f Q%.1f %.1f %.1f %.1f Q%.1f %.1f %.1f %.1f Q%.1f %.1f %.1f %.1fZ" % (
        x, y - r, x + k, y - k, x + r, y, x + k, y + k, x, y + r, x - k, y + k, x - r, y, x - k, y - k, x, y - r)
    t = ' transform="rotate(%s %s %s)"' % (rot, x, y) if rot else ""
    s = ""
    if ink:
        s += '<path d="%s" fill="%s" stroke="%s" stroke-width="%s" stroke-linejoin="round"%s/>' % (d, INK, INK, max(6, r * 0.45), t)
    return s + '<path d="%s" fill="%s"%s/>' % (d, fill, t)


def outlined(shape, fill, width=OUT, join="round"):
    """A shape with the ink outline outside it: a fat ink copy, then the fill on top."""
    return ('<g fill="%s" stroke="%s" stroke-width="%s" stroke-linejoin="%s" stroke-linecap="round">%s</g><g fill="%s">%s</g>'
            % (INK, INK, width * 2, join, shape, fill, shape))


BALLS = {}


def bez(t, p0, p1, p2):
    u = 1 - t
    return u * u * p0[0] + 2 * u * t * p1[0] + t * t * p2[0], u * u * p0[1] + 2 * u * t * p1[1] + t * t * p2[1]


# ---- 1. Worn Rubber: "Found in a bush. It's flat on one side." -------------------------------------
# Faded matte rubber with one side gone flat, a taped patch, scuffs and a leaf it brought with it.
def worn_rubber():
    x1, y1 = pt(110)
    x2, y2 = pt(172)  # the flat, lower left
    shape = "M%.1f %.1f A150 150 0 1 0 %.1f %.1f Z" % (x1, y1, x2, y2)
    defs = ('<clipPath id="worn"><path d="%s"/></clipPath>' % shape
            + radial("g", (0, "#dfb698"), (0.42, "#b06f4a"), (0.82, "#7c4a2e"), (1, "#4c2916"))
            + pebble("peb", 0.17, 2.4, 11)
            + linear("tape", (0, "#fff6e0"), (1, "#e3c9a0"))
            + linear("leaf", (0, "#b4f478"), (1, "#36a02c")))
    body = [
        '<path d="%s" fill="%s" stroke="%s" stroke-width="%s" stroke-linejoin="round"/>' % (shape, INK, INK, OUT * 2),
        '<g clip-path="url(#worn)">',
        disc("url(#g)"),
        '<circle cx="256" cy="282" r="150" fill="#fff" filter="url(#peb)" style="mix-blend-mode:multiply" opacity="0.5"/>',
        # sun-bleached patches and ground-in dirt
        '<ellipse cx="312" cy="222" rx="74" ry="46" fill="#f4dcc4" opacity="0.30" transform="rotate(-24 312 222)" filter="url(#b9)"/>',
        '<ellipse cx="206" cy="376" rx="90" ry="42" fill="#33190b" opacity="0.32" transform="rotate(28 206 376)" filter="url(#b9)"/>',
        '<ellipse cx="330" cy="372" rx="50" ry="26" fill="#5a6a3a" opacity="0.22" transform="rotate(-30 330 372)" filter="url(#b9)"/>',
        seams(color="#38201a", width=8, groove="#f4dcc4", groove_op=0.2, opacity=0.9),
        # cracks where the rubber has dried out
        '<g fill="none" stroke="#38201a" stroke-width="3" stroke-linecap="round" stroke-linejoin="round" opacity="0.78">'
        '<path d="M318 322l14 10 -4 14 12 8"/><path d="M332 332l14 -4"/><path d="M148 246l12 12 -6 12"/><path d="M290 398l10 -12 14 2"/><path d="M362 262l-12 8 4 12"/></g>',
        # scuffs
        '<g fill="none" stroke="#f8e2cc" stroke-width="5" stroke-linecap="round" opacity="0.55">'
        '<path d="M332 244l34 -16"/><path d="M340 262l22 -10"/><path d="M186 338l18 22"/></g>',
        light(spec=0.36, rim="#f0d2b4", rim_op=0.5, kick_op=0.12, glint=False, soft=True),
        # the crease where it has gone flat
        '<path d="M%.1f %.1fL%.1f %.1f" fill="none" stroke="#2c160c" stroke-width="12" stroke-linecap="round" opacity="0.4" transform="translate(12 -11)" filter="url(#b4)"/>' % (x2, y2, x1, y1),
        '<path d="M%.1f %.1fL%.1f %.1f" fill="none" stroke="#f4dcc4" stroke-width="4" stroke-linecap="round" opacity="0.5" transform="translate(7 -6)"/>' % (x2 + 14, y2 + 12, x1 - 12, y1 - 10),
        "</g>",
        # the patch: two strips of tape
        '<g transform="rotate(-22 236 258)">'
        + outlined('<rect x="194" y="244" width="84" height="28" rx="6"/>', "url(#tape)", 6)
        + '</g><g transform="rotate(68 236 258)">'
        + outlined('<rect x="194" y="244" width="84" height="28" rx="6"/>', "url(#tape)", 6)
        + '<g stroke="#b9966a" stroke-width="3" stroke-linecap="round"><path d="M206 251v14M266 251v14"/></g></g>'
        '<g transform="rotate(-22 236 258)" stroke="#b9966a" stroke-width="3" stroke-linecap="round"><path d="M206 251v14M266 251v14"/></g>'
        '<path d="M214 240l40 -16" stroke="#fff" stroke-width="4" stroke-linecap="round" opacity="0.7"/>',
        # the leaf
        '<g transform="rotate(24 352 150)">'
        + outlined('<path d="M352 100C394 108 402 160 356 192C316 164 316 114 352 100Z"/>', "url(#leaf)", 7)
        + '<path d="M354 114Q360 150 356 184" fill="none" stroke="#1f7a22" stroke-width="4" stroke-linecap="round"/>'
        '<path d="M357 138l14 -8M356 156l16 -6M355 140l-12 -6M355 160l-13 -4" fill="none" stroke="#1f7a22" stroke-width="3" stroke-linecap="round"/>'
        '<path d="M344 116Q334 136 340 158" fill="none" stroke="#eaffd0" stroke-width="4.5" stroke-linecap="round" opacity="0.75"/></g>',
    ]
    return svg(defs, "".join(body))


BALLS["worn_rubber"] = worn_rubber

# ---- 2. Street Ball: "Still has grip. Mostly." ------------------------------------------------------
# The orange outdoor ball: loud colour, deep pebbling, fat seams with a pinstripe, court dust.
def street_ball():
    defs = (radial("g", (0, "#ffd08c"), (0.36, "#ff9230"), (0.78, "#e05c0c"), (1, "#963604"))
            + pebble("peb", 0.2, 3.2, 3))
    body = [
        ink_disc(),
        disc("url(#g)"),
        '<circle cx="256" cy="282" r="150" fill="#fff" filter="url(#peb)" style="mix-blend-mode:multiply" opacity="0.62"/>',
        '<circle cx="256" cy="282" r="150" fill="#ffb060" opacity="0.2"/>',
        # pinstripes either side of the seams
        seams(color="#ffeccb", width=21, groove_op=0, opacity=0.92),
        seams(color="#e05c0c", width=14, groove_op=0, opacity=1),
        seams(width=10, groove_op=0),
        # dust from the court, low on the ball
        '<g clip-path="url(#ball)"><ellipse cx="262" cy="426" rx="120" ry="40" fill="#f4e6d2" opacity="0.3" filter="url(#b9)"/>'
        '<g fill="#fff3e0" opacity="0.8"><circle cx="196" cy="394" r="3"/><circle cx="222" cy="410" r="2.4"/><circle cx="300" cy="414" r="3"/><circle cx="330" cy="398" r="2.2"/><circle cx="258" cy="420" r="2.6"/><circle cx="352" cy="378" r="2"/></g>'
        # scuffs
        '<g fill="none" stroke="#ffe6c4" stroke-width="5" stroke-linecap="round" opacity="0.62"><path d="M322 206l30 -12"/><path d="M330 222l18 -7"/><path d="M148 300l14 20"/></g></g>',
        light(spec=0.88, rim="#9fe9ff", rim_op=0.8, kick="#ffd0a0", kick_op=0.45),
    ]
    return svg(defs, "".join(body))


BALLS["street_ball"] = street_ball

# ---- 3. Indoor Leather: "Never touched asphalt." ----------------------------------------------------
# A game ball: deep brown leather, fine grain, a satin shine, clean seams and a gold maker's stamp.
def indoor_leather():
    defs = (radial("g", (0, "#f6c092"), (0.34, "#cf6f3a"), (0.76, "#93401e"), (1, "#571f0c"))
            + pebble("peb", 0.34, 1.7, 21)
            + linear("gold", (0, "#fff6b8"), (0.5, "#ffc93a"), (1, "#c98200")))
    body = [
        ink_disc(),
        disc("url(#g)"),
        '<circle cx="256" cy="282" r="150" fill="#fff" filter="url(#peb)" style="mix-blend-mode:multiply" opacity="0.5"/>',
        # the broad satin band of a polished leather ball
        '<g clip-path="url(#ball)"><ellipse cx="236" cy="236" rx="150" ry="58" fill="#ffe6cc" opacity="0.34" transform="rotate(-34 236 236)" filter="url(#b20)"/></g>',
        seams(width=10, groove="#ffdcbc", groove_op=0.45, dark_op=0.25),
        # stitching along the seam that runs across
        '<g clip-path="url(#ball)"><g transform="translate(256 282) rotate(-20)" fill="none" stroke="#ffe6cc" stroke-width="3" stroke-linecap="round" stroke-dasharray="7 9" opacity="0.7"><path d="M-150 -12 Q0 40 150 -12"/><path d="M-150 12 Q0 64 150 12"/></g></g>',
        # the maker's stamp, pressed in gold
        '<g transform="rotate(-20 256 282)"><g transform="translate(306 224)">'
        '<circle r="28" fill="#5a2610" opacity="0.6" transform="translate(2 3)"/>'
        '<circle r="27" fill="url(#gold)" stroke="%s" stroke-width="5"/>'
        '<circle r="19" fill="none" stroke="#8a5200" stroke-width="2.5" opacity="0.8"/>'
        '<path d="M-8.5 -11v22M8.5 -11v22M-8.5 0h17" fill="none" stroke="%s" stroke-width="6" stroke-linecap="round"/>'
        '<path d="M-18 -17q9 -9 21 -9" fill="none" stroke="#fff" stroke-width="3" stroke-linecap="round" opacity="0.9"/></g></g>' % (INK, INK),
        light(spec=0.7, rim="#9fe9ff", rim_op=0.7, kick="#ffc9a0", kick_op=0.45, soft=True),
        spark(388, 150, 20),
    ]
    return svg(defs, "".join(body))


BALLS["indoor_leather"] = indoor_leather

# ---- 4. Chrome: "You can see the party in it." ------------------------------------------------------
# A mirror ball: bright sky over a dark horizon, and on that horizon the party itself, its lights
# running down the lower half.
HORIZON = ((96, 290), (256, 356), (416, 290))
PARTY = ("#ff3fae", "#33d6ff", "#ffe14a", "#7dff5a")


def mirror(sky, floor, line, skyline=None):
    """The inside of a mirror ball: sky, a curved horizon, the floor's reflection."""
    out = ['<rect x="96" y="122" width="320" height="330" fill="url(#%s)"/>' % sky,
           '<path d="M96 290Q256 356 416 290V452H96Z" fill="url(#%s)"/>' % floor]
    if skyline:
        blocks = [(0.22, 18, 12), (0.29, 22, 24), (0.36, 16, 12), (0.44, 28, 32), (0.52, 18, 16), (0.59, 22, 26), (0.66, 16, 12), (0.73, 22, 20), (0.80, 16, 10)]
        streaks, shapes, lamps = [], [], []
        for i, (t, w, h) in enumerate(blocks):
            x, y = bez(t, *HORIZON)
            shapes.append('<rect x="%.1f" y="%.1f" width="%s" height="%s" rx="3"/>' % (x - w / 2, y - h - 3, w, h + 10))
            c = PARTY[i % 4]
            lamps.append('<rect x="%.1f" y="%.1f" width="6" height="6" rx="1" fill="%s"/>' % (x - 3, y - h * 0.62, c))
            streaks.append('<ellipse cx="%.1f" cy="%.1f" rx="8" ry="%s" fill="%s"/>' % (x, y + 40 + (i % 3) * 7, 24 + (i % 2) * 10, c))
        out.append('<g clip-path="url(#lower)" filter="url(#b4)" opacity="0.92">%s</g>' % "".join(streaks))
        out.append('<path d="M96 290Q256 356 416 290" fill="none" stroke="%s" stroke-width="11"/>' % line)
        out.append('<g fill="%s">%s</g>%s' % (line, "".join(shapes), "".join(lamps)))
    else:
        out.append('<path d="M96 290Q256 356 416 290" fill="none" stroke="%s" stroke-width="11"/>' % line)
    out.append('<path d="M100 305Q256 371 412 305" fill="none" stroke="#ffffff" stroke-width="4" opacity="0.55" filter="url(#b2)"/>')
    # the window the key light comes through
    out.append('<path d="M150 224Q166 180 196 158L216 188Q190 206 178 240Z" fill="#fff" opacity="0.95"/><path d="M206 152Q226 140 250 136L258 168Q240 172 224 182Z" fill="#fff" opacity="0.95"/>')
    return "".join(out)


def chrome():
    defs = (linear("sky", (0, "#ffffff"), (0.4, "#d4ebff"), (0.85, "#86b8f6"), (1, "#eef8ff"), x1=0, y1=132, x2=0, y2=318, user=True)
            + linear("floor", (0, "#0f1440"), (0.2, "#2c3186"), (0.55, "#7a6ed2"), (0.85, "#cfc4f8"), (1, "#ffffff"), x1=0, y1=300, x2=0, y2=432, user=True)
            + '<clipPath id="lower"><path d="M96 290Q256 356 416 290V452H96Z"/></clipPath>')
    body = [
        ink_disc(),
        '<g clip-path="url(#ball)">',
        mirror("sky", "floor", "#10143c", skyline=True),
        "</g>",
        seams(color="#141a4a", width=9, groove="#ffffff", groove_op=0.9),
        # a mirror goes dark at its edge, with one hard bright line
        '<circle cx="256" cy="282" r="144" fill="none" stroke="#141a4a" stroke-width="13" opacity="0.42" filter="url(#b4)" clip-path="url(#ball)"/>',
        crescent("#9fe9ff", 0.95, -7, -7) + crescent("#ff9ae0", 0.5, 7, 1, "b4"),
        spark(374, 170, 32),
        spark(134, 352, 14),
    ]
    return svg(defs, "".join(body))


BALLS["chrome"] = chrome

# ---- 5. Solid Gold: "Weighs 400 pounds. Great for the lungs." ---------------------------------------
# Polished gold: a mirror in warm metal, seams engraved, hallmarked.
def solid_gold():
    defs = (linear("sky", (0, "#fffef0"), (0.35, "#fff09a"), (0.8, "#ffcf3a"), (1, "#fff6c4"), x1=0, y1=132, x2=0, y2=318, user=True)
            + linear("floor", (0, "#5e3200"), (0.18, "#a86400"), (0.5, "#f2a516"), (0.82, "#ffd84a"), (1, "#fff8d0"), x1=0, y1=300, x2=0, y2=432, user=True)
            + '<clipPath id="lower"><path d="M96 290Q256 356 416 290V452H96Z"/></clipPath>'
            + linear("plate", (0, "#fff6b8"), (1, "#e0a000")))
    body = [
        ink_disc(),
        '<g clip-path="url(#ball)">',
        mirror("sky", "floor", "#5a3000"),
        # light running down the lower half
        '<g clip-path="url(#lower)" filter="url(#b4)" fill="#fff8c8" opacity="0.6"><ellipse cx="190" cy="372" rx="10" ry="34"/><ellipse cx="256" cy="392" rx="12" ry="30"/><ellipse cx="324" cy="370" rx="9" ry="30"/></g>',
        "</g>",
        seams(color="#5a3000", width=9, groove="#fff8c8", groove_op=0.95),
        # the hallmark
        '<g transform="rotate(-20 256 282)"><g transform="translate(320 228)">'
        '<rect x="-31" y="-16" width="62" height="32" rx="8" fill="url(#plate)" stroke="#5a3000" stroke-width="4.5"/>'
        '<text x="0" y="8" text-anchor="middle" font-family="Arial Black, Arial, sans-serif" font-weight="900" font-size="21" fill="#5a3000">24K</text>'
        '<path d="M-22 -9h18" stroke="#fff" stroke-width="3" stroke-linecap="round" opacity="0.8"/></g></g>',
        '<circle cx="256" cy="282" r="144" fill="none" stroke="#6b3a00" stroke-width="13" opacity="0.42" filter="url(#b4)" clip-path="url(#ball)"/>',
        crescent("#fffbe0", 0.95, -7, -7) + crescent("#ffb86a", 0.6, 7, 1, "b4"),
        spark(382, 158, 36, "#fffbe0"),
        spark(118, 210, 18, "#fffbe0"),
        spark(408, 356, 15, "#fffbe0"),
    ]
    return svg(defs, "".join(body))


BALLS["solid_gold"] = solid_gold

# ---- 6. Inferno: "Do not dribble indoors." ----------------------------------------------------------
# A ball that is on fire: a crown of flame behind it, plates of crust with molten light between
# them, flames licking up the front.
FLAME = ("M112 338C74 268 96 204 138 172C128 132 150 92 176 58C186 100 204 122 222 130C222 82 246 42 276 16"
         "C282 60 300 92 318 106C330 82 350 64 374 52C372 100 392 132 404 162C442 214 442 284 400 344Z")


def inferno():
    defs = (radial("g", (0, "#ff9a2a"), (0.4, "#f25a12"), (0.76, "#c22a08"), (1, "#7e0e04"), cx=0.42, cy=0.38, r=0.72)
            + linear("f1", (0, "#ff5a1f"), (1, "#c2160a"))
            + linear("f2", (0, "#ffb52e"), (1, "#ff6a1a"))
            + linear("f3", (0, "#fff6b0"), (1, "#ffd23f"))
            + radial("glow", (0, "#ff7a1a", 0.75), (1, "#ff7a1a", 0), cx=0.5, cy=0.5, r=0.5))
    front = ("M118 404C92 366 110 330 146 308C146 338 164 350 178 366C186 346 198 336 214 330C214 366 240 398 224 436"
             "C196 462 146 446 118 404Z")
    cracks = '<path d="M196 216l14 20 -8 18 16 14"/><path d="M318 226l-10 18 14 14 -6 18"/><path d="M186 344l20 -8 12 16"/><path d="M322 350l-18 6 -4 20"/><path d="M262 196l-8 22"/>'
    body = [
        '<circle cx="256" cy="262" r="238" fill="url(#glow)"/>',
        '<path d="%s" fill="%s" stroke="%s" stroke-width="%s" stroke-linejoin="round"/>' % (FLAME, INK, INK, OUT * 2),
        '<path d="%s" fill="url(#f1)"/>' % FLAME,
        '<path d="%s" fill="url(#f2)" transform="translate(256 330) scale(0.84 0.80) translate(-256 -330)"/>' % FLAME,
        '<path d="%s" fill="url(#f3)" transform="translate(256 340) scale(0.66 0.58) translate(-256 -340)"/>' % FLAME,
        ink_disc(),
        disc("url(#g)"),
        # heat between the plates: the seams and the cracks run with molten light
        seams(color="#ffa62a", width=34, groove_op=0, opacity=0.8, extra=' filter="url(#b9)"'),
        '<g clip-path="url(#ball)" fill="none" stroke-linecap="round" stroke-linejoin="round"><g stroke="#ffa62a" stroke-width="12" opacity="0.7" filter="url(#b4)">%s</g><g stroke="#fff2a0" stroke-width="4">%s</g></g>' % (cracks, cracks),
        seams(color="#fff2a0", width=8, groove_op=0),
        seams(color="#ffffff", width=3, groove_op=0, opacity=0.9),
        disc("url(#edge)", extra=' opacity="0.8"'),
        '<g clip-path="url(#ball)"><ellipse cx="200" cy="208" rx="52" ry="24" fill="#fffbe0" opacity="0.55" transform="rotate(-38 200 208)" filter="url(#b4)"/></g>',
        crescent("#ffe873", 0.8, -7, -7),
        # flames in front
        outlined('<path d="%s"/>' % front, "url(#f1)", 9),
        '<path d="%s" fill="url(#f2)" transform="translate(170 400) scale(0.74) translate(-170 -400)"/>' % front,
        '<path d="%s" fill="url(#f3)" transform="translate(172 412) scale(0.44) translate(-172 -412)"/>' % front,
        '<g transform="translate(512 0) scale(-1 1)">'
        + outlined('<path d="%s" transform="translate(158 420) scale(0.8) translate(-158 -420)"/>' % front, "url(#f1)", 9)
        + '<path d="%s" fill="url(#f2)" transform="translate(162 414) scale(0.58) translate(-162 -414)"/>' % front
        + '<path d="%s" fill="url(#f3)" transform="translate(166 424) scale(0.34) translate(-166 -424)"/></g>' % front,
        # embers
        '<g fill="#ffd23f"><circle cx="86" cy="150" r="7"/><circle cx="430" cy="118" r="6"/><circle cx="452" cy="232" r="5"/><circle cx="62" cy="262" r="4.5"/><circle cx="318" cy="34" r="5"/></g>'
        '<g fill="#fff6b0"><circle cx="86" cy="150" r="3"/><circle cx="430" cy="118" r="2.6"/></g>',
    ]
    return svg(defs, "".join(body))


BALLS["inferno"] = inferno

# ---- 7. Frostbite: "Ice in the veins. And the hands." -----------------------------------------------
# A ball of clear ice: crystals growing out of it, icicles under it, frost along the seams.
def crystal(angle, length, width, base=92):
    """A crystal growing out from the ball: its outline, its lit face and its shaded face."""
    bx, by = pt(angle, base)
    tx, ty = pt(angle, base + length)
    px, py = -math.sin(math.radians(angle)) * width / 2, math.cos(math.radians(angle)) * width / 2
    sx, sy = bx + (tx - bx) * 0.7, by + (ty - by) * 0.7
    f = lambda *p: "M" + "L".join("%.1f %.1f" % q for q in p) + "Z"
    whole = f((tx, ty), (sx + px, sy + py), (bx + px, by + py), (bx - px, by - py), (sx - px, sy - py))
    lit = f((tx, ty), (sx - px, sy - py), (bx - px, by - py), (bx, by))
    dark = f((tx, ty), (bx, by), (bx + px, by + py), (sx + px, sy + py))
    return whole, lit, dark


def frostbite():
    defs = (radial("g", (0, "#ffffff"), (0.28, "#d6f7ff"), (0.6, "#84d8ff"), (0.9, "#2f8fe6"), (1, "#1a54a4"))
            + linear("ice2", (0, "#e8fbff"), (1, "#7fd0ff"))
            + radial("glow", (0, "#aee9ff", 0.6), (1, "#aee9ff", 0), cx=0.5, cy=0.5, r=0.5))
    crystals = [(-154, 138, 42), (-128, 176, 52), (-102, 128, 40), (-44, 170, 50), (-18, 124, 40), (170, 118, 38), (22, 104, 34)]
    whole, lit, dark = [], [], []
    for a, length, width in crystals:
        w, l, d = crystal(a, length, width)
        whole.append('<path d="%s"/>' % w)
        lit.append('<path d="%s"/>' % l)
        dark.append('<path d="%s"/>' % d)
    icicles = '<path d="M178 396L196 472L220 404Z"/><path d="M234 414L254 494L274 416Z"/><path d="M292 408L310 458L332 396Z"/>'
    body = [
        '<circle cx="256" cy="268" r="236" fill="url(#glow)"/>',
        '<g fill="%s" stroke="%s" stroke-width="%s" stroke-linejoin="round">%s</g>' % (INK, INK, OUT * 2, "".join(whole)),
        '<g fill="#f2fdff">%s</g><g fill="#7fcfff">%s</g>' % ("".join(lit), "".join(dark)),
        '<g fill="none" stroke="#ffffff" stroke-width="3" stroke-linejoin="round" opacity="0.9">%s</g>' % "".join(lit),
        outlined(icicles, "url(#ice2)", OUT - 2, "round"),
        '<g fill="#fff" opacity="0.8"><path d="M188 404L196 456L204 406Z"/><path d="M244 422L254 478L260 424Z"/><path d="M300 412L310 444L316 406Z"/></g>',
        ink_disc(),
        disc("url(#g)"),
        # planes of light inside the ice
        '<g clip-path="url(#ball)" fill="#ffffff"><path d="M150 300L236 216L286 300L210 372Z" opacity="0.24"/><path d="M286 300L352 236L392 320L330 392Z" opacity="0.16"/><path d="M236 216L300 160L352 236L286 300Z" opacity="0.30"/><path d="M210 372L286 300L330 392L262 428Z" opacity="0.10"/>'
        '<g fill="none" stroke="#fff" stroke-width="3" stroke-linejoin="round" opacity="0.6"><path d="M150 300L236 216L286 300L210 372Z"/><path d="M286 300L352 236L392 320L330 392"/><path d="M236 216L300 160L352 236"/></g></g>',
        # frost along the seams
        seams(color="#1a54a4", width=11, groove_op=0, opacity=0.8),
        seams(color="#ffffff", width=5, groove_op=0, opacity=0.95),
        light(spec=0.95, rim="#ffffff", rim_op=0.9, kick="#c8f4ff", kick_op=0.6, shade=0.8),
        # a cap of snow
        '<g clip-path="url(#ball)"><path d="M112 222Q160 138 256 130Q352 138 400 222Q376 198 354 214Q334 186 306 204Q282 178 256 200Q226 176 204 206Q182 188 160 214Q136 198 112 222Z" fill="#ffffff" opacity="0.95"/>'
        '<path d="M150 176Q196 140 256 136" fill="none" stroke="#d6f7ff" stroke-width="6" stroke-linecap="round" opacity="0.9"/></g>',
        spark(86, 322, 22),
        spark(430, 318, 16),
        spark(408, 84, 13),
        '<g fill="#ffffff"><circle cx="66" cy="196" r="5"/><circle cx="452" cy="206" r="4"/><circle cx="130" cy="452" r="4.5"/><circle cx="386" cy="444" r="5.5"/></g>',
    ]
    return svg(defs, "".join(body))


BALLS["frostbite"] = frostbite

# ---- 8. Plasma: "Technically not a solid." ----------------------------------------------------------
# A globe of charged gas: a white-hot heart, filaments reaching for the skin, bolts that get out.
def bolt(points, core="#ffffff", glow="#ff7bff", w=6):
    d = "M" + "L".join("%s %s" % p for p in points)
    return ('<path d="%s" fill="none" stroke="%s" stroke-width="%s" stroke-linejoin="round" stroke-linecap="round"/>' % (d, INK, w + OUT * 2 + 4)
            + '<path d="%s" fill="none" stroke="%s" stroke-width="%s" stroke-linejoin="round" stroke-linecap="round"/>' % (d, glow, w + 8)
            + '<path d="%s" fill="none" stroke="%s" stroke-width="%s" stroke-linejoin="round" stroke-linecap="round"/>' % (d, core, w))


def plasma():
    defs = (radial("g", (0, "#ffffff"), (0.16, "#ffd6ff"), (0.44, "#f25cff"), (0.78, "#9a22e6"), (1, "#4c0d96"), cx=0.5, cy=0.5, r=0.52)
            + radial("glow", (0, "#f25cff", 0.75), (1, "#f25cff", 0), cx=0.5, cy=0.5, r=0.5)
            + radial("heart", (0, "#ffffff", 1), (0.5, "#ffd6ff", 0.8), (1, "#ffd6ff", 0), cx=0.5, cy=0.5, r=0.5))
    inside = [
        [(256, 282), (228, 250), (236, 226), (196, 196), (170, 160)],
        [(256, 282), (296, 262), (300, 232), (344, 214), (372, 176)],
        [(256, 282), (232, 320), (198, 326), (176, 370), (140, 380)],
        [(256, 282), (290, 318), (322, 322), (338, 366), (372, 392)],
        [(256, 282), (262, 236), (246, 204), (262, 168), (252, 136)],
        [(256, 282), (254, 332), (276, 360), (262, 396), (272, 430)],
        [(256, 282), (208, 286), (176, 272), (140, 286), (108, 276)],
        [(256, 282), (310, 286), (340, 300), (374, 288), (406, 296)],
        [(236, 226), (212, 232), (196, 252)], [(300, 232), (322, 244), (330, 266)], [(198, 326), (206, 350), (228, 366)], [(322, 322), (346, 330), (366, 322)],
    ]
    fil = "".join('<path d="M%s"/>' % "L".join("%s %s" % p for p in pts) for pts in inside)
    body = [
        '<circle cx="256" cy="282" r="226" fill="url(#glow)"/>',
        # the bolts that escape
        bolt([(366, 180), (402, 150), (390, 126), (436, 92)]),
        bolt([(390, 126), (414, 122)]),
        bolt([(140, 196), (104, 178), (116, 150), (72, 122)]),
        bolt([(116, 150), (98, 136)]),
        bolt([(150, 388), (116, 410), (128, 434), (88, 462)]),
        bolt([(380, 370), (420, 384), (410, 412), (456, 432)]),
        ink_disc(),
        disc("url(#g)"),
        '<g clip-path="url(#ball)" fill="none" stroke-linejoin="round" stroke-linecap="round">'
        '<g stroke="#ff9dff" stroke-width="11" opacity="0.6" filter="url(#b4)">%s</g><g stroke="#ffffff" stroke-width="3.6">%s</g></g>' % (fil, fil),
        '<circle cx="256" cy="282" r="64" fill="url(#heart)"/>',
        # the seams, faint, as they are on the glowing balls in the game
        seams(color="#ffe0ff", width=6, groove_op=0, opacity=0.45),
        # the glass skin
        '<circle cx="256" cy="282" r="150" fill="none" stroke="#3a0878" stroke-width="20" opacity="0.5" filter="url(#b4)" clip-path="url(#ball)"/>',
        crescent("#ffd6ff", 0.9, -7, -7) + crescent("#8fe9ff", 0.55, 7, 1, "b4"),
        '<g clip-path="url(#ball)"><ellipse cx="196" cy="206" rx="54" ry="24" fill="url(#spec)" opacity="0.85" transform="rotate(-38 196 206)" filter="url(#b2)"/></g>',
        '<ellipse cx="184" cy="196" rx="18" ry="8" fill="#fff" opacity="0.95" transform="rotate(-38 184 196)"/><circle cx="221" cy="168" r="5" fill="#fff"/>',
        spark(86, 300, 15, "#ffe0ff"),
        spark(442, 250, 18, "#ffe0ff"),
        '<g fill="#ffd6ff"><circle cx="318" cy="70" r="5"/><circle cx="204" cy="84" r="4"/><circle cx="64" cy="216" r="4"/><circle cx="330" cy="474" r="5"/></g>',
    ]
    return svg(defs, "".join(body))


BALLS["plasma"] = plasma

# ---- 9. Galaxy: "Contains several small leagues." ---------------------------------------------------
# Deep space in a ball: a spiral of stars inside it, a ring of dust round it, and its own tiny moons.
def galaxy():
    defs = (radial("g", (0, "#8f78ff"), (0.34, "#4d2cc4"), (0.74, "#24126e"), (1, "#110640"))
            + linear("ring", (0, "#fff0ff"), (0.5, "#d6b8ff"), (1, "#8f78ff"), x2=1, y2=0)
            + radial("glow", (0, "#8f78ff", 0.7), (1, "#8f78ff", 0), cx=0.5, cy=0.5, r=0.5)
            + radial("moon", (0, "#ffc27a"), (0.6, "#ff8a1f"), (1, "#b84a0c"))
            + '<clipPath id="front"><rect x="0" y="294" width="512" height="230"/></clipPath>')
    stars = [(190, 214, 3.2), (228, 186, 2), (300, 204, 2.6), (340, 250, 3.4), (364, 304, 2), (318, 352, 3), (270, 400, 2.2), (206, 384, 3),
             (168, 330, 2.2), (154, 276, 3), (250, 250, 2), (286, 300, 2.4), (222, 314, 1.8), (332, 392, 2), (378, 238, 2.2), (296, 150, 2.4), (212, 150, 1.8),
             (236, 348, 1.6), (306, 262, 1.6), (182, 248, 1.6), (350, 340, 1.8), (262, 170, 1.6)]
    arms = ('<path d="M256 286C292 256 344 268 356 308"/><path d="M256 286C220 316 168 304 156 264"/>'
            '<path d="M256 286C280 314 268 358 228 368"/><path d="M256 286C232 258 244 214 284 204"/>')
    body = [
        '<circle cx="256" cy="282" r="226" fill="url(#glow)"/>',
        # the far side of the ring, and a moon behind
        '<g transform="rotate(-18 256 294)">'
        '<ellipse cx="256" cy="294" rx="232" ry="56" fill="none" stroke="%s" stroke-width="%s"/>'
        '<ellipse cx="256" cy="294" rx="232" ry="56" fill="none" stroke="url(#ring)" stroke-width="13"/>'
        '<ellipse cx="256" cy="294" rx="232" ry="56" fill="none" stroke="#fff" stroke-width="3" opacity="0.8" stroke-dasharray="3 15"/>'
        '<circle cx="430" cy="258" r="13" fill="%s" stroke="%s" stroke-width="8"/><circle cx="430" cy="258" r="11" fill="#fff3c8"/><circle cx="426" cy="254" r="4" fill="#fff"/></g>' % (INK, 13 + OUT * 2, INK, INK),
        ink_disc(),
        disc("url(#g)"),
        # the nebula and the spiral
        '<g clip-path="url(#ball)">'
        '<g filter="url(#b20)"><ellipse cx="212" cy="246" rx="100" ry="42" fill="#ff5cc8" opacity="0.8" transform="rotate(-32 212 246)"/><ellipse cx="308" cy="332" rx="104" ry="44" fill="#4fd8ff" opacity="0.75" transform="rotate(-32 308 332)"/></g>'
        '<g fill="none" stroke-linecap="round" transform="rotate(-32 256 286)"><g stroke="#ffffff" stroke-width="20" opacity="0.4" filter="url(#b9)">%s</g><g stroke="#fff6e0" stroke-width="7" opacity="0.6" filter="url(#b4)">%s</g></g>'
        '<ellipse cx="256" cy="286" rx="40" ry="28" fill="#fffbe8" filter="url(#b9)" transform="rotate(-32 256 286)"/>'
        '<g fill="#ffffff">%s</g>' % (arms, arms, "".join('<circle cx="%s" cy="%s" r="%s"/>' % st for st in stars))
        + spark(338, 252, 9, "#ffffff", False) + spark(170, 330, 7, "#ffffff", False) + "</g>",
        seams(color="#d6c4ff", width=6, groove_op=0, opacity=0.45),
        light(spec=0.72, rim="#8fe9ff", rim_op=0.85, kick="#ff9ae0", kick_op=0.6, shade=0.9),
        # the near side of the ring, and a moon that is a basketball
        '<g clip-path="url(#front)" transform="rotate(-18 256 294)">'
        '<ellipse cx="256" cy="294" rx="232" ry="56" fill="none" stroke="%s" stroke-width="%s"/>'
        '<ellipse cx="256" cy="294" rx="232" ry="56" fill="none" stroke="url(#ring)" stroke-width="13"/>'
        '<ellipse cx="256" cy="294" rx="232" ry="56" fill="none" stroke="#fff" stroke-width="3" opacity="0.85" stroke-dasharray="3 15"/></g>' % (INK, 13 + OUT * 2),
        '<g transform="translate(96 372)"><circle r="21" fill="%s" stroke="%s" stroke-width="12"/><circle r="21" fill="url(#moon)"/><path d="M0 -21V21M-21 0H21" fill="none" stroke="%s" stroke-width="3.5"/><ellipse cx="-7" cy="-9" rx="7" ry="4" fill="#fff" opacity="0.8" transform="rotate(-30 -7 -9)"/></g>' % (INK, INK, INK),
        spark(398, 132, 22),
        spark(118, 176, 13),
        '<g fill="#fff"><circle cx="64" cy="250" r="4"/><circle cx="450" cy="372" r="4.5"/><circle cx="330" cy="62" r="3.5"/><circle cx="180" cy="96" r="3"/></g>',
    ]
    return svg(defs, "".join(body))


BALLS["galaxy"] = galaxy

# ---- 10. Black Hole: "The rim fears it." ------------------------------------------------------------
# Nothing, with a burning disc round it. The light bends over the top, and a hoop is on its way in.
def black_hole():
    defs = (radial("g", (0, "#2e2250"), (0.38, "#0f0a1c"), (1, "#000000"))
            + radial("glow", (0, "#b04cff", 0.8), (0.6, "#7a2be2", 0.35), (1, "#7a2be2", 0), cx=0.5, cy=0.5, r=0.5)
            + linear("hoop", (0, "#ffb347"), (1, "#f2500f"))
            + '<clipPath id="front"><rect x="0" y="292" width="512" height="230"/></clipPath>')

    def disc_ring(clip=""):
        return ('<g transform="rotate(-14 256 292)"%s>'
                '<ellipse cx="256" cy="292" rx="226" ry="58" fill="none" stroke="%s" stroke-width="%s"/>'
                '<ellipse cx="256" cy="292" rx="226" ry="58" fill="none" stroke="#7a2be2" stroke-width="38"/>'
                '<ellipse cx="256" cy="292" rx="222" ry="56" fill="none" stroke="#d05cff" stroke-width="22"/>'
                '<ellipse cx="256" cy="292" rx="216" ry="53" fill="none" stroke="#ffb8ff" stroke-width="10"/>'
                '<ellipse cx="256" cy="292" rx="211" ry="51" fill="none" stroke="#ffffff" stroke-width="4"/></g>') % (clip, INK, 38 + OUT * 2)

    arc = "M%s A166 166 0 0 1 %s" % (P(196, 166), P(344, 166))
    body = [
        '<circle cx="256" cy="282" r="226" fill="url(#glow)"/>',
        disc_ring(),
        # light bent over the top
        '<path d="%s" fill="none" stroke="%s" stroke-width="%s" stroke-linecap="round"/>' % (arc, INK, 22 + OUT * 2),
        '<path d="%s" fill="none" stroke="#7a2be2" stroke-width="22" stroke-linecap="round"/>' % arc,
        '<path d="%s" fill="none" stroke="#d05cff" stroke-width="12" stroke-linecap="round"/>' % arc,
        '<path d="%s" fill="none" stroke="#ffe0ff" stroke-width="4.5" stroke-linecap="round"/>' % arc,
        ink_disc(),
        disc("url(#g)"),
        seams(color="#553a8a", width=6, groove_op=0, opacity=0.85),
        '<circle cx="256" cy="282" r="146" fill="none" stroke="#c77dff" stroke-width="6" opacity="0.9" filter="url(#b2)"/>',
        '<g clip-path="url(#ball)"><ellipse cx="200" cy="210" rx="48" ry="20" fill="#b9a2ff" opacity="0.32" transform="rotate(-38 200 210)" filter="url(#b4)"/></g>',
        disc_ring(' clip-path="url(#front)"'),
        # the hoop, on its way in
        '<g transform="rotate(34 428 196)"><ellipse cx="428" cy="196" rx="32" ry="13" fill="none" stroke="%s" stroke-width="18"/><ellipse cx="428" cy="196" rx="32" ry="13" fill="none" stroke="url(#hoop)" stroke-width="8"/>'
        '<path d="M404 204l6 22M420 209l2 24M436 209l-2 24M452 204l-6 22" stroke="#ffffff" stroke-width="3.5" stroke-linecap="round" fill="none" opacity="0.9"/></g>' % INK,
        '<g fill="none" stroke="#ffe0ff" stroke-width="4" stroke-linecap="round" opacity="0.8"><path d="M392 236q-14 6 -24 16"/><path d="M406 250q-12 4 -20 12"/></g>',
        spark(92, 300, 14, "#ffe0ff"),
        spark(360, 76, 12, "#ffe0ff"),
        '<g fill="#ffd6ff"><circle cx="150" cy="96" r="4"/><circle cx="462" cy="330" r="4.5"/><circle cx="60" cy="372" r="3.5"/><circle cx="250" cy="482" r="4"/></g>',
    ]
    return svg(defs, "".join(body))


BALLS["black_hole"] = black_hole

# ---- 11. The Sun: "Outshines every party in town." --------------------------------------------------
# A star: a full corona, a surface that boils, and a tongue of fire curling off the limb.
def corona(tips, base=140, lean=7, half=13):
    out = []
    n = len(tips)
    for i, tip in enumerate(tips):
        a = -90 + i * 360.0 / n
        out.append("M%s Q%s %s Q%s %sZ" % (P(a - half, base), P(a - half * 0.45 + lean * 0.4, base + (tip - base) * 0.62), P(a + lean, tip),
                                           P(a + half * 0.9 + lean * 0.5, base + (tip - base) * 0.66), P(a + half, base)))
    return " ".join(out)


def the_sun():
    defs = (radial("g", (0, "#ffffff"), (0.34, "#fff6a8"), (0.7, "#ffd23f"), (1, "#ff9a14"), cx=0.46, cy=0.44, r=0.6)
            + linear("c1", (0, "#ffb52e"), (1, "#f2500f"))
            + radial("c2", (0, "#fff6a8"), (1, "#ffc21f"), cx=0.5, cy=0.5, r=0.5)
            + radial("glow", (0, "#ffd23f", 0.85), (0.6, "#ff9a14", 0.3), (1, "#ff9a14", 0), cx=0.5, cy=0.5, r=0.5)
            + '<filter id="boil" x="0" y="0" width="100%" height="100%" color-interpolation-filters="sRGB"><feTurbulence type="fractalNoise" baseFrequency="0.045" numOctaves="3" seed="5" result="n"/>'
              '<feColorMatrix in="n" type="matrix" values="0 0 0 0 1  0 0 0 0 0.55  0 0 0 0 0.05  1.8 0 0 0 -0.72"/><feComposite in2="SourceAlpha" operator="in"/></filter>')
    long_short = [208, 178, 200, 176, 210, 180, 198, 176, 206, 178, 200, 176, 208, 180, 198, 176]
    back = corona(long_short)
    mid = corona([t - 26 for t in long_short], base=134, lean=-5, half=11)
    # a tongue of fire curling off the upper right
    tongue = "M%s C%s %s %s C%s %s %s C%s %s %sZ" % (P(-78, 140), P(-86, 214), P(-58, 262), P(-36, 252), P(-48, 234), P(-46, 206), P(-26, 196),
                                                     P(-36, 180), P(-40, 162), P(-34, 140))
    body = [
        '<circle cx="256" cy="282" r="226" fill="url(#glow)"/>',
        '<path d="%s" fill="%s" stroke="%s" stroke-width="%s" stroke-linejoin="round"/>' % (back + " " + tongue, INK, INK, OUT * 2),
        '<path d="%s" fill="url(#c1)"/>' % back,
        '<path d="%s" fill="url(#c1)"/>' % tongue,
        '<path d="%s" fill="url(#c2)"/>' % mid,
        '<path d="M%s Q%s %s" fill="none" stroke="#ffe873" stroke-width="10" stroke-linecap="round"/>' % (P(-66, 160), P(-66, 214), P(-46, 236)),
        ink_disc(),
        disc("url(#g)"),
        '<circle cx="256" cy="282" r="150" fill="#fff" filter="url(#boil)" opacity="0.55"/>',
        # sunspots
        '<g clip-path="url(#ball)" fill="#e2710a" opacity="0.6"><ellipse cx="320" cy="336" rx="15" ry="9" transform="rotate(-20 320 336)"/><ellipse cx="346" cy="318" rx="7" ry="4.5" transform="rotate(-20 346 318)"/><ellipse cx="196" cy="350" rx="10" ry="6" transform="rotate(14 196 350)"/></g>',
        seams(color="#ff9a14", width=12, groove_op=0, opacity=0.55, extra=' filter="url(#b2)"'),
        seams(color="#ffffff", width=5, groove_op=0, opacity=0.95),
        '<circle cx="256" cy="282" r="150" fill="none" stroke="#ff7a0a" stroke-width="20" opacity="0.45" filter="url(#b4)" clip-path="url(#ball)"/>',
        '<g clip-path="url(#ball)"><ellipse cx="204" cy="212" rx="62" ry="34" fill="#ffffff" opacity="0.85" transform="rotate(-38 204 212)" filter="url(#b9)"/></g>',
        spark(66, 118, 16, "#fff6a8"),
        spark(456, 424, 14, "#fff6a8"),
    ]
    return svg(defs, "".join(body))


BALLS["the_sun"] = the_sun

# ---- 12. Pure HUSS: "The ball is breathing." --------------------------------------------------------
# The last ball: pearl-white light with every colour moving in it, seams of rainbow, and its own breath.
RAINBOW = ((0, "#ff5cc8"), (0.2, "#ff9a3c"), (0.4, "#ffe14a"), (0.6, "#5fe08a"), (0.8, "#4fc3ff"), (1, "#a070ff"))


def pure_huss():
    defs = (radial("g", (0, "#ffffff"), (0.5, "#f6fcff"), (0.82, "#d6f0ff"), (1, "#a8d4ff"))
            + linear("rb", *RAINBOW, x1=106, y1=132, x2=406, y2=432, user=True)
            + linear("rb2", *RAINBOW, x1=40, y1=420, x2=470, y2=120, user=True)
            + linear("pearl", (0, "#ffd0f0", 0.9), (0.25, "#fff2b8", 0.8), (0.5, "#c8ffd8", 0.8), (0.75, "#bfeaff", 0.9), (1, "#dcc8ff", 0.9), x1=0, y1=1, x2=1, y2=0)
            + radial("glow", (0, "#ffffff", 0.95), (0.55, "#d6f0ff", 0.45), (1, "#d6f0ff", 0), cx=0.5, cy=0.5, r=0.5)
            + linear("cloud", (0, "#ffffff"), (1, "#bfeaff")))
    puff = '<circle cx="380" cy="146" r="27"/><circle cx="412" cy="124" r="32"/><circle cx="446" cy="148" r="25"/><circle cx="412" cy="156" r="28"/>'
    wisp = '<path d="M%sC338 176 350 150 378 140L392 170C366 172 356 186 %sZ"/>' % (P(-60, 148), P(-44, 150))
    body = [
        '<circle cx="256" cy="282" r="226" fill="url(#glow)"/>',
        # rings of colour breathing out of it
        '<circle cx="256" cy="282" r="210" fill="none" stroke="url(#rb2)" stroke-width="5" opacity="0.5" filter="url(#b2)"/>',
        '<circle cx="256" cy="282" r="186" fill="none" stroke="url(#rb2)" stroke-width="9" opacity="0.85"/>',
        '<circle cx="256" cy="282" r="186" fill="none" stroke="#ffffff" stroke-width="3" opacity="0.9"/>',
        # its breath
        outlined(wisp + puff, "url(#cloud)", 9),
        '<g fill="#ffffff"><circle cx="402" cy="118" r="17"/><circle cx="376" cy="138" r="12"/></g>'
        '<path d="M398 146q14 -14 28 -2q-2 12 -14 12" fill="none" stroke="#8fd0f2" stroke-width="5" stroke-linecap="round"/>',
        ink_disc(),
        disc("url(#g)"),
        # every colour, moving under the surface
        '<g clip-path="url(#ball)"><circle cx="256" cy="282" r="150" fill="url(#pearl)" opacity="0.55"/>'
        '<circle cx="256" cy="282" r="132" fill="none" stroke="url(#rb)" stroke-width="30" opacity="0.42" filter="url(#b9)"/>'
        '<circle cx="262" cy="290" r="96" fill="none" stroke="url(#rb2)" stroke-width="14" opacity="0.3" filter="url(#b9)" stroke-dasharray="210 400" transform="rotate(100 262 290)"/>'
        '<circle cx="246" cy="268" r="92" fill="#ffffff" opacity="0.8" filter="url(#b20)"/></g>',
        seams(color="url(#rb)", width=11, groove_op=0),
        seams(color="#ffffff", width=3.5, groove_op=0, opacity=0.9),
        '<circle cx="256" cy="282" r="150" fill="none" stroke="#7fb8ff" stroke-width="16" opacity="0.5" filter="url(#b4)" clip-path="url(#ball)"/>',
        crescent("#ffffff", 0.95, -7, -7) + crescent("#ffc8f0", 0.6, 7, 1, "b4"),
        '<g clip-path="url(#ball)"><ellipse cx="196" cy="206" rx="54" ry="26" fill="#ffffff" opacity="0.95" transform="rotate(-38 196 206)" filter="url(#b4)"/></g>',
        '<g fill="none" stroke="%s" stroke-width="5" stroke-linecap="round"><path d="M468 112l18 -10"/><path d="M476 138l22 0"/><path d="M454 92l10 -18"/></g>' % INK,
        spark(84, 176, 24),
        spark(440, 338, 18),
        spark(112, 404, 13),
        spark(252, 60, 11),
    ]
    return svg(defs, "".join(body))


BALLS["pure_huss"] = pure_huss

ORDER = ["worn_rubber", "street_ball", "indoor_leather", "chrome", "solid_gold", "inferno", "frostbite", "plasma", "galaxy", "black_hole", "the_sun", "pure_huss"]

# =====================================================================================================
# The eight SHOW OFF moves. Each picture is the instant a poster would use, as the move really plays
# (the Shows/ choreography for moves 1 to 3, the Windmill clip, and Moves.luau for 5 to 8), in the
# move's own colour (Moves.luau). The performer is a plain blocky figure, because in the game it is
# whoever is playing; the ball is the ordinary one, because the player's ball changes.
# =====================================================================================================
SKIN = "#fff6e6"
SHORTS = "#2a2470"
# The stand-in rig wears red on one side and blue on the other (tools/blender/huss_rig.py).
KIT = {"arm_l": "#ff4b5c", "leg_l": "#ff4b5c", "arm_r": "#3aa0ff", "leg_r": "#3aa0ff"}


def rot(angle, lx, ly, x0=0.0, y0=0.0):
    """A point in a part's own frame (y runs along the part, 0 = straight down) put on the picture."""
    a = math.radians(angle)
    return x0 + lx * math.cos(a) + ly * math.sin(a), y0 - lx * math.sin(a) + ly * math.cos(a)


def figure(hx, hy, s=1.0, torso=0.0, head=0.0, arm_l=(20, 0), arm_r=(-20, 0), leg_l=(6, 0), leg_r=(-6, 0),
           jersey="#ffffff", behind=("leg_l", "leg_r"), dark=False, toe_l=None, toe_r=None, band=None, kit=True):
    """A blocky performer from joint angles (0 = hanging straight down, 90 = out to the picture's right,
    180 = straight up). arm and leg: (angle, bend at the elbow or knee). l and r are the PICTURE's left
    and right. torso: lean to the right in degrees. kit: wristbands, shoe caps and a jersey patch
    (the stand-in rig's red and blue). Returns (svg, joints)."""
    parts = {}
    j = {}

    def seg(name, x, y, angle, length, width, fill, extra=None, r=None):
        r = r if r is not None else width * 0.36
        shapes = [('<rect x="%.1f" y="%.1f" width="%.1f" height="%.1f" rx="%.1f"/>' % (-width / 2, -width * 0.28, width, length + width * 0.56, r), fill)]
        shapes += extra or []
        parts.setdefault(name, []).append((x, y, angle, shapes, width, length))
        return rot(angle, 0, length, x, y)

    ta = 180 - torso
    # torso and shorts
    tw, tl = 62 * s, 84 * s
    neck = seg("torso", hx, hy + 6 * s, ta, tl, tw, jersey,
               [('<rect x="%.1f" y="%.1f" width="%.1f" height="%.1f" rx="%.1f"/>' % (-tw / 2, -tw * 0.14, tw, 30 * s, 9 * s), SHORTS)]
               + ([('<rect x="%.1f" y="%.1f" width="%.1f" height="%.1f" rx="%.1f"/>' % (-12 * s, 44 * s, 24 * s, 22 * s, 6 * s), "#ffffff")] if kit else []), r=13 * s)
    # head and headband
    ha = ta - head
    hw = 46 * s
    top = seg("head", neck[0], neck[1], ha, 40 * s, hw, SKIN,
              [('<rect x="%.1f" y="%.1f" width="%.1f" height="%.1f"/>' % (-hw / 2, 22 * s, hw, 9 * s), band or jersey)], r=13 * s)
    j["head"] = rot(ha, 0, 20 * s, neck[0], neck[1])
    j["top"] = top
    # shoulders: the two upper corners of the torso
    sh = [rot(ta, -29 * s, 70 * s, hx, hy + 6 * s), rot(ta, 29 * s, 70 * s, hx, hy + 6 * s)]
    sh.sort(key=lambda p: p[0])
    for name, (angle, bend), (sx, sy) in (("arm_l", arm_l, sh[0]), ("arm_r", arm_r, sh[1])):
        elbow = seg(name, sx, sy, angle, 44 * s, 20 * s, SKIN)
        wrist = [('<rect x="%.1f" y="%.1f" width="%.1f" height="%.1f"/>' % (-9.5 * s, 25 * s, 19 * s, 9 * s), KIT[name])] if kit else []
        hand = seg(name, elbow[0], elbow[1], angle + bend, 44 * s, 19 * s, SKIN,
                   wrist + [('<rect x="%.1f" y="%.1f" width="%.1f" height="%.1f" rx="%.1f"/>' % (-11.5 * s, 36 * s, 23 * s, 20 * s, 8 * s), SKIN)])
        j[name] = rot(angle + bend, 0, 50 * s, elbow[0], elbow[1])
        j[name + "_elbow"] = elbow
    for name, (angle, bend), dx, toe in (("leg_l", leg_l, -15, toe_l), ("leg_r", leg_r, 15, toe_r)):
        x, y = hx + dx * s, hy
        knee = seg(name, x, y, angle, 50 * s, 25 * s, SKIN)
        ankle = seg(name, knee[0], knee[1], angle + bend, 50 * s, 23 * s, SKIN)
        fa = toe if toe is not None else angle + bend + (78 if dx > 0 else -78)
        cap = [('<rect x="%.1f" y="%.1f" width="%.1f" height="%.1f" rx="%.1f"/>' % (-8 * s, 13 * s, 16 * s, 13.5 * s, 5.8 * s), KIT[name])] if kit else []
        j[name] = seg(name, ankle[0], ankle[1], fa, 22 * s, 16 * s, "#ffffff" if not dark else SKIN, cap)
        j[name + "_ankle"] = ankle
    order = [n for n in ("arm_l", "arm_r", "leg_l", "leg_r") if n in behind] + ["torso", "head"] + [n for n in ("leg_l", "leg_r", "arm_l", "arm_r") if n not in behind]

    def draw(name, ink):
        out = []
        for x, y, angle, shapes, width, length in parts[name]:
            inner = []
            for shape, fill in shapes:
                if ink:
                    inner.append(shape)
                else:
                    f = "#4a36b4" if dark else fill
                    inner.append(shape.replace("/>", ' fill="%s"/>' % f))
            if not ink:
                # the side away from the key light
                inner.append('<rect x="%.1f" y="%.1f" width="%.1f" height="%.1f" fill="%s" opacity="%s"/>' % (width * 0.12, -width * 0.2, width * 0.38, length + width * 0.4, "#1f1260" if dark else INK, 0.55 if dark else 0.13))
            g = '<g transform="translate(%.1f %.1f) rotate(%.1f)"%s>%s</g>' % (x, y, -angle, ' fill="%s" stroke="%s" stroke-width="%s" stroke-linejoin="round"' % (INK, INK, 9 * 2) if ink else "", "".join(inner))
            out.append(g)
        return "".join(out)

    svg_out = "".join(draw(n, True) for n in order) + "".join(draw(n, False) for n in order)
    return svg_out, j


MB = radial("mb", (0, "#ffd08c"), (0.4, "#ff8f2e"), (0.82, "#d85a0e"), (1, "#8e3204"))


def mini_ball(x, y, r, rot_deg=-20):
    k = r / 150.0
    seam = " ".join(SEAMS)
    return ('<circle cx="%.1f" cy="%.1f" r="%.1f" fill="%s" stroke="%s" stroke-width="%s"/><circle cx="%.1f" cy="%.1f" r="%.1f" fill="url(#mb)"/>'
            '<g transform="translate(%.1f %.1f) rotate(%s) scale(%.4f)" fill="none" stroke="%s" stroke-width="%.1f" stroke-linecap="round"><path d="%s"/></g>'
            '<ellipse cx="%.1f" cy="%.1f" rx="%.1f" ry="%.1f" fill="#fff" opacity="0.8" transform="rotate(-38 %.1f %.1f)"/>'
            % (x, y, r, INK, INK, 16, x, y, r, x, y, rot_deg, k, INK, 4.2 / k, seam, x - r * 0.36, y - r * 0.42, r * 0.3, r * 0.15, x - r * 0.36, y - r * 0.42))


def burst(color, color2, cx=256, cy=268, r=206, n=18, inner=0.86):
    """A sunburst backdrop in the move's colour."""
    pts = []
    for i in range(n * 2):
        a = math.radians(i * 180.0 / n - 90)
        rr = r if i % 2 == 0 else r * inner
        pts.append("%.1f %.1f" % (cx + rr * math.cos(a), cy + rr * math.sin(a)))
    d = "M" + "L".join(pts) + "Z"
    return ('<path d="%s" fill="%s" stroke="%s" stroke-width="%s" stroke-linejoin="round"/><path d="%s" fill="%s"/>'
            '<circle cx="%s" cy="%s" r="%.1f" fill="%s" opacity="0.55"/>' % (d, INK, INK, OUT * 2, d, color, cx, cy, r * 0.66, color2))


def dust(x, y, s=1.0, fill="#d8d8ea"):
    c = '<circle cx="%.1f" cy="%.1f" r="%.1f"/><circle cx="%.1f" cy="%.1f" r="%.1f"/><circle cx="%.1f" cy="%.1f" r="%.1f"/>' % (x - 18 * s, y, 16 * s, x + 4 * s, y - 9 * s, 20 * s, x + 26 * s, y + 2 * s, 14 * s)
    return outlined(c, fill, 7)


def floor_ring(x, y, rx, color, w=9):
    ry = rx * 0.26
    return ('<ellipse cx="%s" cy="%s" rx="%s" ry="%.1f" fill="none" stroke="%s" stroke-width="%s"/><ellipse cx="%s" cy="%s" rx="%s" ry="%.1f" fill="none" stroke="%s" stroke-width="%s"/>'
            % (x, y, rx, ry, INK, w + 12, x, y, rx, ry, color, w))


MOVES = {}

# ---- 1. Basic Crossover: "Left. Right. That's it." -- the long low lean, ball at the end of a straight arm
def basic_crossover():
    c, c2 = "#ffaa46", "#ffd58a"
    fig, j = figure(238, 322, 1.0, torso=30, head=-12, arm_l=(-6, -6), arm_r=(98, 0), leg_l=(-60, -6), leg_r=(52, -46),
                    jersey=c, behind=("arm_l", "leg_l"), toe_l=-70)
    bx, by = j["arm_r"][0] + 26, j["arm_r"][1] + 2
    body = [
        burst(c, c2),
        # the ball's path: off the floor under him and out to the other hand
        '<path d="M150 446Q250 470 %.1f %.1f" fill="none" stroke="%s" stroke-width="34" stroke-linecap="round"/>' % (bx - 20, by + 30, INK),
        '<path d="M150 446Q250 470 %.1f %.1f" fill="none" stroke="#fff3d6" stroke-width="16" stroke-linecap="round"/>' % (bx - 20, by + 30),
        '<path d="M150 446Q250 470 %.1f %.1f" fill="none" stroke="%s" stroke-width="7" stroke-linecap="round" stroke-dasharray="2 16"/>' % (bx - 20, by + 30, c),
        floor_ring(330, 452, 96, c),
        fig,
        mini_ball(bx, by, 36),
        dust(102, 442, 0.8),
        '<g fill="none" stroke="#fff" stroke-width="7" stroke-linecap="round"><path d="M60 250h46"/><path d="M44 286h60"/><path d="M70 322h36"/></g>',
        spark(424, 150, 20),
    ]
    return svg(MB, "".join(body))


MOVES["basic_crossover"] = basic_crossover

# ---- 2. Spin Cycle: "Spin until someone notices." -- tall and thin on one toe, the ball hugged in
def spin_cycle():
    c, c2 = "#5adcff", "#c4f4ff"
    fig, j = figure(256, 310, 1.0, torso=0, head=0, arm_l=(34, 104), arm_r=(-34, -104), leg_l=(3, 0), leg_r=(64, -122),
                    jersey=c, behind=("leg_r",), toe_l=6, toe_r=-150)
    ribbon = lambda cy, rx, ry, w, dash, r0: (
        '<ellipse cx="256" cy="%s" rx="%s" ry="%s" fill="none" stroke="%s" stroke-width="%s" stroke-dasharray="%s" stroke-linecap="round" transform="rotate(%s 256 %s)"/>' % (cy, rx, ry, INK, w + 14, dash, r0, cy)
        + '<ellipse cx="256" cy="%s" rx="%s" ry="%s" fill="none" stroke="#ffffff" stroke-width="%s" stroke-dasharray="%s" stroke-linecap="round" transform="rotate(%s 256 %s)"/>' % (cy, rx, ry, w, dash, r0, cy))
    body = [
        '<ellipse cx="256" cy="262" rx="150" ry="212" fill="%s" stroke="%s" stroke-width="%s"/><ellipse cx="256" cy="262" rx="150" ry="212" fill="%s"/><ellipse cx="256" cy="262" rx="104" ry="160" fill="%s" opacity="0.6"/>' % (INK, INK, OUT * 2, c, c2),
        # the far side of the spin
        ribbon(180, 150, 34, 12, "210 800", 200),
        ribbon(300, 168, 38, 12, "230 800", 210),
        floor_ring(256, 470, 110, "#ffffff"),
        fig,
        mini_ball(256, 248, 33),
        # the forearms close over the ball
        '<g fill="%s" stroke="%s" stroke-width="7" stroke-linejoin="round"><rect x="214" y="250" width="50" height="20" rx="9" transform="rotate(-14 240 260)"/><rect x="250" y="262" width="50" height="20" rx="9" transform="rotate(12 276 272)"/></g>' % (SKIN, INK),
        # the near side of the spin
        ribbon(180, 150, 34, 12, "150 900", 20),
        ribbon(300, 168, 38, 12, "170 900", 30),
        ribbon(400, 120, 26, 10, "120 900", 10),
        spark(412, 112, 20),
        spark(96, 380, 14),
    ]
    return svg(MB, "".join(body))


MOVES["spin_cycle"] = spin_cycle

# ---- 3. Ankle Breaker: "The floor moves. Not you." -- standing still, pointing at where they fell
def ankle_breaker():
    c, c2 = "#ff5a5a", "#ffb0a8"
    fig, j = figure(290, 318, 1.0, torso=-3, head=26, arm_l=(-50, 0), arm_r=(16, -84), leg_l=(-7, 0), leg_r=(9, 0),
                    jersey=c, behind=("arm_r",))
    px, py = 116, 440
    body = [
        burst(c, c2, 276, 250, 200),
        # the empty spot on the floor
        floor_ring(px, py, 92, c),
        '<g fill="none" stroke="%s" stroke-width="7" stroke-linecap="round" stroke-linejoin="round"><path d="M%s %sl-34 -22 10 -22"/><path d="M%s %sl30 -30 26 6"/><path d="M%s %sl-40 10"/><path d="M%s %sl34 16"/></g>' % (INK, px, py, px, py, px, py, px, py),
        dust(px - 6, py - 38, 0.9),
        fig,
        mini_ball(j["arm_r"][0] + 6, j["arm_r"][1] + 8, 33),
        # the pointing finger
        '<g transform="translate(%.1f %.1f) rotate(50)"><rect x="-6" y="-2" width="12" height="30" rx="6" fill="%s" stroke="%s" stroke-width="7"/></g>' % (j["arm_l"][0], j["arm_l"][1], SKIN, INK),
        '<g fill="none" stroke="#fff" stroke-width="7" stroke-linecap="round"><path d="M%.1f %.1fl-22 26"/><path d="M%.1f %.1fl-30 14"/></g>' % (j["arm_l"][0] - 34, j["arm_l"][1] + 26, j["arm_l"][0] - 16, j["arm_l"][1] + 44),
        spark(430, 120, 18),
    ]
    return svg(MB, "".join(body))


MOVES["ankle_breaker"] = ankle_breaker

# ---- 4. Windmill Dunk: "There is no hoop here. Doesn't matter." -- the hammer: two body heights
# up, the ball at the top of its circle on a straight arm, the other hand on the spot, in front of
# the pale disc the game hangs behind him
def windmill_dunk():
    c = "#ff8c28"
    fig, j = figure(246, 300, 1.0, torso=10, head=14, arm_l=(188, 0), arm_r=(52, 6), leg_l=(8, -94), leg_r=(36, -108),
                    jersey=c, behind=("leg_l", "arm_r"), toe_l=-160, toe_r=-172)
    bx, by = j["arm_l"][0] - 4, j["arm_l"][1] - 22
    # the windmill: the circle the ball has swept round his shoulder, down past the knee, back and up
    sx, sy, r = j["arm_l_elbow"][0] + 4, j["arm_l_elbow"][1] + 44, 128
    p0 = (sx + r * math.cos(math.radians(52)), sy + r * math.sin(math.radians(52)))
    p1 = (sx + r * math.cos(math.radians(-96)), sy + r * math.sin(math.radians(-96)))
    arc = "M%.1f %.1fA%s %s 0 1 1 %.1f %.1f" % (p0[0], p0[1], r, r, p1[0], p1[1])
    body = [
        '<circle cx="256" cy="232" r="198" fill="%s" stroke="%s" stroke-width="%s"/>' % (INK, INK, OUT * 2),
        '<circle cx="256" cy="232" r="198" fill="#ffd696"/><circle cx="232" cy="208" r="150" fill="#fff0cf" opacity="0.8"/>',
        '<g fill="#f0b46a" opacity="0.6"><circle cx="372" cy="140" r="22"/><circle cx="112" cy="250" r="26"/><circle cx="386" cy="300" r="14"/><circle cx="150" cy="120" r="12"/></g>',
        '<path d="%s" fill="none" stroke="%s" stroke-width="34" stroke-linecap="round"/>' % (arc, INK),
        '<path d="%s" fill="none" stroke="%s" stroke-width="16" stroke-linecap="round"/>' % (arc, c),
        '<path d="%s" fill="none" stroke="#fff3d6" stroke-width="6" stroke-linecap="round" stroke-dasharray="3 18"/>' % arc,
        fig,
        mini_ball(bx, by, 38),
        # where it is going to land
        floor_ring(412, 468, 70, c),
        '<path d="M412 468V424" stroke="#fff3d6" stroke-width="7" stroke-linecap="round"/>',
        '<g fill="none" stroke="#fff" stroke-width="7" stroke-linecap="round"><path d="M150 400v44"/><path d="M186 420v36"/><path d="M118 392v30"/></g>',
        spark(86, 96, 18),
        spark(446, 66, 13),
    ]
    return svg(MB, "".join(body))


MOVES["windmill_dunk"] = windmill_dunk

# ---- 5. Tornado Handles: "Weather warning issued." -- hovering on one leg inside a funnel, the ball
# spiralling up round him
def tornado_handles():
    c, c2 = "#96ffc8", "#dcfff0"
    fig, j = figure(256, 300, 0.86, torso=0, head=4, arm_l=(-138, -14), arm_r=(138, 14), leg_l=(0, 0), leg_r=(57, -86),
                    jersey=c, behind=(), toe_l=4, toe_r=-140)
    band = lambda y, rx, ry, col: '<ellipse cx="256" cy="%s" rx="%s" ry="%s" fill="%s"/>' % (y, rx, ry, col)
    funnel = "M60 92Q256 40 452 92Q420 240 318 430Q256 482 194 430Q92 240 60 92Z"
    body = [
        '<path d="%s" fill="%s" stroke="%s" stroke-width="%s" stroke-linejoin="round"/><path d="%s" fill="%s"/>' % (funnel, INK, INK, OUT * 2, funnel, c),
        '<g opacity="0.8">' + band(96, 190, 34, c2) + band(170, 158, 30, "#ffffff") + band(250, 122, 26, c2) + band(330, 86, 22, "#ffffff") + band(404, 56, 18, c2) + "</g>",
        '<g fill="none" stroke="#3fbf8a" stroke-width="6" stroke-linecap="round" opacity="0.7"><path d="M92 120Q256 160 420 118"/><path d="M118 206Q256 240 396 200"/><path d="M152 290Q256 318 362 284"/><path d="M190 372Q256 392 324 366"/></g>',
        floor_ring(256, 462, 120, "#ffffff"),
        fig,
        # the ball's spiral, and the ball at the top of it
        '<path d="M150 380Q256 430 362 356Q420 300 392 236Q340 150 404 110" fill="none" stroke="%s" stroke-width="26" stroke-linecap="round"/>' % INK,
        '<path d="M150 380Q256 430 362 356Q420 300 392 236Q340 150 404 110" fill="none" stroke="#ffffff" stroke-width="12" stroke-linecap="round"/>',
        mini_ball(408, 100, 34),
        '<g fill="none" stroke="#fff" stroke-width="7" stroke-linecap="round"><path d="M70 300q-16 30 -6 60"/><path d="M446 268q14 30 4 62"/></g>',
        spark(84, 60, 16),
    ]
    return svg(MB, "".join(body))


MOVES["tornado_handles"] = tornado_handles

# ---- 6. Meteor Dunk: "Re-entry from low orbit." -- head first out of the sky behind a burning ball
def meteor_dunk():
    c = "#ff6e28"
    fig, j = figure(206, 196, 0.84, torso=128, head=-6, arm_l=(48, 0), arm_r=(60, -30), leg_l=(232, -16), leg_r=(214, 44),
                    jersey="#ffd23f", behind=("arm_r", "leg_r"), toe_l=250, toe_r=276)
    bx, by = j["arm_l"][0] + 20, j["arm_l"][1] + 22
    tail = "M%.1f %.1fC300 300 190 150 40 20C140 40 300 90 %.1f %.1fC%.1f %.1f %.1f %.1f %.1f %.1fZ" % (bx - 30, by + 40, bx + 44, by - 26, bx + 60, by, bx + 30, by + 50, bx - 30, by + 40)
    body = [
        '<path d="%s" fill="%s" stroke="%s" stroke-width="%s" stroke-linejoin="round"/>' % (tail, INK, INK, OUT * 2),
        '<path d="%s" fill="url(#mt1)"/>' % tail,
        '<path d="%s" fill="url(#mt2)" transform="translate(%.1f %.1f) scale(0.7 0.62) translate(%.1f %.1f)"/>' % (tail, bx, by, -bx, -by),
        '<g fill="none" stroke="#fff3d6" stroke-width="7" stroke-linecap="round" opacity="0.9"><path d="M60 150l60 50"/><path d="M150 60l70 60"/><path d="M40 250l50 40"/></g>',
        # the spot it is aimed at
        floor_ring(410, 462, 84, "#ffd23f"),
        '<path d="M410 462L396 300H424Z" fill="#ffd23f" opacity="0.55"/>',
        fig,
        # the ball, alight
        '<circle cx="%.1f" cy="%.1f" r="58" fill="#ffd23f" opacity="0.55" filter="url(#b9)"/>' % (bx, by),
        mini_ball(bx, by, 37, 30),
        outlined('<path d="M%.1f %.1fq-34 -26 -30 -64q22 14 30 34q0 -34 26 -56q8 40 30 58q-6 32 -56 28z"/>' % (bx + 2, by - 16), "#ff7a1a", 7),
        '<path d="M%.1f %.1fq-18 -14 -16 -34q12 8 16 18q0 -18 14 -30q4 22 16 30q-4 18 -30 16z" fill="#ffe873"/>' % (bx + 2, by - 14),
        spark(446, 150, 16, "#fff3d6"),
        spark(300, 60, 12, "#fff3d6"),
    ]
    body = [b for b in body if b]
    return svg(MB + linear("mt1", (0, "#c2160a"), (0.5, "#ff6e28"), (1, "#ffb52e"), x1=40, y1=20, x2=420, y2=420, user=True)
               + linear("mt2", (0, "#ff9a1f"), (1, "#fff6b0"), x1=40, y1=20, x2=420, y2=420, user=True), "".join(body))


MOVES["meteor_dunk"] = meteor_dunk

# ---- 7. Galaxy Dribble: "Each bounce is a star being born." -- sitting on nothing, the ball and eight
# small planets going round him
PLANETS = ("#5ac8ff", "#ffdc6e", "#c878ff", "#78ffbe", "#ff5aa0", "#ff783c", "#5ac8ff", "#ffdc6e")


def galaxy_dribble():
    c = "#aa78ff"
    fig, j = figure(256, 300, 0.92, torso=0, head=0, arm_l=(-30, 44), arm_r=(30, -44), leg_l=(-80, 126), leg_r=(80, -126),
                    jersey=c, behind=(), toe_l=96, toe_r=-96)
    orbit = lambda rx, ry, r0, w=4: '<ellipse cx="256" cy="262" rx="%s" ry="%s" fill="none" stroke="#e6d8ff" stroke-width="%s" stroke-dasharray="3 12" stroke-linecap="round" opacity="0.9" transform="rotate(%s 256 262)"/>' % (rx, ry, w, r0)

    def planet(x, y, r, col):
        return ('<circle cx="%s" cy="%s" r="%s" fill="%s" stroke="%s" stroke-width="10"/><circle cx="%s" cy="%s" r="%s" fill="%s"/><circle cx="%.1f" cy="%.1f" r="%.1f" fill="#fff" opacity="0.75"/>'
                % (x, y, r, INK, INK, x, y, r, col, x - r * 0.34, y - r * 0.36, r * 0.3))

    where = [(84, 214, 15), (150, 96, 11), (300, 56, 14), (428, 150, 17), (452, 318, 11), (372, 430, 15), (160, 428, 12), (60, 340, 10)]
    body = [
        '<circle cx="256" cy="262" r="214" fill="%s" stroke="%s" stroke-width="%s"/><circle cx="256" cy="262" r="214" fill="#3a1f9a"/>' % (INK, INK, OUT * 2),
        '<g filter="url(#b20)"><ellipse cx="200" cy="210" rx="120" ry="60" fill="#ff5cc8" opacity="0.5" transform="rotate(-30 200 210)"/><ellipse cx="320" cy="320" rx="120" ry="60" fill="#4fd8ff" opacity="0.45" transform="rotate(-30 320 320)"/></g>',
        orbit(196, 70, -18), orbit(150, 190, 24), orbit(206, 120, 40),
        '<g fill="#fff"><circle cx="118" cy="150" r="3"/><circle cx="392" cy="96" r="3.5"/><circle cx="420" cy="250" r="2.5"/><circle cx="96" cy="300" r="3"/><circle cx="330" cy="392" r="3"/><circle cx="210" cy="60" r="2.5"/><circle cx="206" cy="410" r="2.5"/></g>',
        "".join(planet(x, y, r, PLANETS[i]) for i, (x, y, r) in enumerate(where[:4])),
        fig,
        # the ball going round him at chest height
        '<path d="M150 262Q256 330 372 250" fill="none" stroke="%s" stroke-width="24" stroke-linecap="round"/><path d="M150 262Q256 330 372 250" fill="none" stroke="#e6d8ff" stroke-width="10" stroke-linecap="round"/>' % INK,
        mini_ball(382, 244, 31),
        "".join(planet(x, y, r, PLANETS[i + 4]) for i, (x, y, r) in enumerate(where[4:])),
        spark(96, 96, 18),
        spark(440, 404, 14),
    ]
    return svg(MB, "".join(body))


MOVES["galaxy_dribble"] = galaxy_dribble

# ---- 8. ASCENSION: "You are no longer at the party. You ARE the party." -- arms wide in a column of
# light, the ball grown huge above him
def ascension():
    c = "#fff4c8"
    fig, j = figure(256, 330, 0.74, torso=0, head=0, arm_l=(-112, 0), arm_r=(112, 0), leg_l=(2, 0), leg_r=(-2, 0),
                    jersey="#ffd23f", behind=(), toe_l=3, toe_r=-3, band="#ffffff")
    beam = "M180 24H332L384 484H128Z"
    body = [
        '<path d="%s" fill="%s" stroke="%s" stroke-width="%s" stroke-linejoin="round"/><path d="%s" fill="url(#beam)"/>' % (beam, INK, INK, OUT * 2, beam),
        '<path d="M216 24H296L318 484H194Z" fill="#ffffff" opacity="0.55"/>',
        floor_ring(256, 450, 150, "#ffd23f"),
        floor_ring(256, 454, 96, "#ffffff", 7),
        # the ball, grown
        '<circle cx="256" cy="130" r="112" fill="#fff6b0" opacity="0.8" filter="url(#b9)"/>',
        '<circle cx="256" cy="130" r="84" fill="%s" stroke="%s" stroke-width="%s"/><circle cx="256" cy="130" r="84" fill="url(#mb)"/>' % (INK, INK, OUT * 2),
        '<g transform="translate(256 130) rotate(-20) scale(0.56)" fill="none" stroke="%s" stroke-width="13" stroke-linecap="round"><path d="%s"/></g>' % (INK, " ".join(SEAMS)),
        '<ellipse cx="226" cy="94" rx="27" ry="13" fill="#fff" opacity="0.85" transform="rotate(-38 226 94)"/>',
        '<circle cx="256" cy="130" r="80" fill="none" stroke="#fff6b0" stroke-width="7" opacity="0.8"/>',
        fig,
        '<g fill="none" stroke="#fff" stroke-width="7" stroke-linecap="round"><path d="M84 300v-50"/><path d="M60 360v-34"/><path d="M428 300v-50"/><path d="M452 360v-34"/><path d="M110 200v-28"/><path d="M402 200v-28"/></g>',
        spark(86, 120, 20),
        spark(430, 96, 16),
        spark(440, 420, 12),
    ]
    return svg(MB + linear("beam", (0, "#fff8d8"), (0.6, "#ffe28a"), (1, "#ffc93a")), "".join(body))


MOVES["ascension"] = ascension

# =====================================================================================================
# The seven LOCK IN forms. Each picture is the same performer, standing, wearing exactly what the
# game puts on a character at that form (ServerScriptService/Server/Cosmetics.luau), and as much
# bigger as the game makes them (Formulas.characterScale). The forms stack: a later form keeps
# everything the earlier ones had. Nothing is drawn that the game does not show: Thunder Chest is
# cyan sparkles, not lightning; the halo is ten beads, not a ring; Final Form adds only a warm light.
# The performer is the project's stand-in (teal jersey), because in the game it is the player's own
# avatar, and the ball is the ordinary one, because the form does not change the ball.
# =====================================================================================================
FORM_SCALE = (1.00, 1.04, 1.08, 1.12, 1.20, 1.32, 1.48)
BAND = "#eb323c"
FLICK = "M0 40C-34 20 -30 -20 -6 -52C-6 -30 8 -22 16 -12C20 -30 30 -44 44 -54C40 -24 62 0 46 30C30 52 8 52 0 40Z"


def flick(x, y, k, flip=False):
    """A small flame standing on (x, y)."""
    t = "translate(%.1f %.1f) scale(%.3f %.3f) translate(-18 -44)" % (x, y, -k if flip else k, k)

    def inner(sc, fill):
        return '<path d="%s" fill="%s" transform="translate(18 40) scale(%s) translate(-18 -40)"/>' % (FLICK, fill, sc)

    return ('<g transform="%s"><path d="%s" fill="%s" stroke="%s" stroke-width="%.1f" stroke-linejoin="round"/>%s%s%s</g>'
            % (t, FLICK, INK, INK, 16 / k, inner(1, "url(#ff1)"), inner(0.7, "url(#ff2)"), inner(0.4, "#fff6b0")))


def puff(x, y, k):
    c = '<circle cx="%.1f" cy="%.1f" r="%.1f"/><circle cx="%.1f" cy="%.1f" r="%.1f"/><circle cx="%.1f" cy="%.1f" r="%.1f"/>' % (
        x - 15 * k, y + 3 * k, 14 * k, x + 3 * k, y - 6 * k, 18 * k, x + 22 * k, y + 4 * k, 12 * k)
    return outlined(c, "#eef4ff", 6) + '<circle cx="%.1f" cy="%.1f" r="%.1f" fill="#ffffff"/>' % (x, y - 9 * k, 8 * k)


def form(n):
    """Form n of 7 (1 = Just A Guy)."""
    s = 1.014 * FORM_SCALE[n - 1]
    hx, hy = 250, 480 - 112 * s
    strong = n >= 4
    fig, j = figure(hx, hy, s, torso=0, head=0,
                    arm_l=(-30, 26) if strong else (-14, 6), arm_r=(36, -30),
                    leg_l=(-11, 0) if strong else (-7, 0), leg_r=(11, 0) if strong else (7, 0),
                    jersey="#2fc4b2", behind=(), band=BAND if n >= 2 else SKIN, kit=False)
    cx, cy = hx, hy - 46 * s  # the chest
    head = j["head"]
    at = lambda x, y: (cx + x * s, cy + y * s)
    back, front = [], []
    if n >= 7:
        # the warm light of the last form, on everything round it and on the floor
        back.append('<circle cx="256" cy="%.1f" r="236" fill="url(#fglow)"/>' % (cy + 10))
        back.append('<ellipse cx="256" cy="474" rx="200" ry="18" fill="#ffc878" opacity="0.8" filter="url(#b9)"/>')
    back.append('<ellipse cx="%.1f" cy="484" rx="%.1f" ry="%.1f" fill="%s" opacity="0.3"/>' % (hx + 10 * s, 92 * s, 12 * s, INK))
    if n >= 4:
        # flames from the chest, behind the shoulders
        for x, y, k, flip in ((-64, -2, 1.05, False), (66, 2, 0.95, True), (-108, 54, 0.6, False), (112, 60, 0.54, True)):
            px, py = at(x, y)
            back.append(flick(px, py, k * s, flip))
    if n == 3:
        # steam off the chest
        back.append('<g opacity="0.55" filter="url(#b9)"><circle cx="%.1f" cy="%.1f" r="%.1f" fill="#fff"/><circle cx="%.1f" cy="%.1f" r="%.1f" fill="#fff"/></g>'
                    % (at(-70, -60) + (36 * s,) + at(74, -70) + (32 * s,)))
        for x, y, k in ((-94, -66, 0.95), (88, -96, 0.8)):
            back.append(puff(*at(x, y), k * s))
        for x, y, k in ((-66, -128, 0.62), (114, -38, 0.6)):
            front.append(puff(*at(x, y), k * s))
    elif n >= 4:
        # the steam is still there, above the flames
        for x, y, k in ((-104, -122, 0.72), (108, -128, 0.64)):
            front.append(puff(*at(x, y), k * s))
    if n >= 2:
        # the two tails of the sweatband, off the back of the head
        tx, ty = head[0] - 23 * s, head[1] - 7 * s

        def tail(ang, ln):
            return '<rect x="%.1f" y="%.1f" width="%.1f" height="%.1f" rx="%.1f" transform="rotate(%s %.1f %.1f)"/>' % (tx - ln, ty - 5 * s, ln, 10 * s, 4 * s, ang, tx, ty)

        back.append(outlined(tail(18, 34 * s) + tail(-14, 30 * s), BAND, 7))
    if n >= 5:
        # cyan sparkles bursting from the chest in every direction
        k = min(s, 1.2)  # the biggest forms would throw them out of the picture
        for x, y, r in ((-152, -34, 15), (150, -48, 13), (-140, 96, 10), (150, 112, 11), (-48, -182, 10), (74, -176, 12), (-176, 30, 8), (184, 36, 8)):
            front.append(spark(cx + x * k, cy + y * k, r * s, "#8cdcff"))
        dots = ((-126, -96), (128, -104), (-166, 78), (186, -18), (20, -184))
        front.append('<g fill="#d6f4ff">%s</g>' % "".join('<circle cx="%.1f" cy="%.1f" r="%.1f"/>' % (cx + x * k, cy + y * k, 3.2 * s) for x, y in dots))
    if n >= 6:
        # the halo: ten gold beads in a ring floating over the head
        hy0 = j["top"][1] - 44 * s
        beads = [(hx + 38 * s * math.cos(math.radians(a)), hy0 + 10 * s * math.sin(math.radians(a)), a % 360) for a in range(18, 378, 36)]

        def bead(x, y):
            return ('<circle cx="%.1f" cy="%.1f" r="%.1f" fill="%s" stroke="%s" stroke-width="7"/><circle cx="%.1f" cy="%.1f" r="%.1f" fill="url(#fbead)"/><circle cx="%.1f" cy="%.1f" r="%.1f" fill="#fff"/>'
                    % (x, y, 6.4 * s, INK, INK, x, y, 6.4 * s, x - 2 * s, y - 2 * s, 2 * s))

        front.append('<ellipse cx="%.1f" cy="%.1f" rx="%.1f" ry="%.1f" fill="#ffe278" opacity="0.55" filter="url(#b9)"/>' % (hx, hy0, 50 * s, 16 * s))
        front.append("".join(bead(x, y) for x, y, a in beads if a > 180) + "".join(bead(x, y) for x, y, a in beads if a <= 180))
    body = fig
    if n >= 7:
        body = '<g filter="url(#faura)">%s</g>' % fig
    defs = (MB + linear("ff1", (0, "#ff7a28"), (1, "#d42a0a")) + linear("ff2", (0, "#ffd23f"), (1, "#ff8a1f"))
            + radial("fbead", (0, "#fff7b0"), (0.6, "#ffe278"), (1, "#f2a516"), cx=0.4, cy=0.35, r=0.7)
            + radial("fglow", (0, "#ffc878", 0.95), (0.55, "#ffb04a", 0.4), (1, "#ffb04a", 0), cx=0.5, cy=0.5, r=0.5)
            + '<filter id="faura" x="-30%" y="-30%" width="160%" height="160%"><feMorphology in="SourceAlpha" operator="dilate" radius="7" result="d"/>'
              '<feGaussianBlur in="d" stdDeviation="7" result="b"/><feFlood flood-color="#ffd27a"/><feComposite in2="b" operator="in" result="g"/>'
              '<feMerge><feMergeNode in="g"/><feMergeNode in="g"/><feMergeNode in="SourceGraphic"/></feMerge></filter>')
    # the ball, held at the hip
    ball = mini_ball(hx + 76 * s, hy + 2 * s, 34 * s)
    return svg(defs, "".join(back) + body + ball + "".join(front))


FORM_ORDER = ["just_a_guy", "sweatband_mode", "steam_lungs", "flame_on", "thunder_chest", "halo_hooper", "final_form"]
FORMS = {name: (lambda i=i: form(i)) for i, name in enumerate(FORM_ORDER, 1)}

MOVE_ORDER = ["basic_crossover", "spin_cycle", "ankle_breaker", "windmill_dunk", "tornado_handles", "meteor_dunk", "galaxy_dribble", "ascension"]


def file_name(index, name):
    return "%02d_%s.svg" % (index, name)


def sheet():
    def block(folder, order):
        cells = "".join('<figure><img src="%s/%s"><figcaption>%d %s</figcaption></figure>' % (folder, file_name(i, n), i, n.replace("_", " ")) for i, n in enumerate(order, 1))
        small = "".join('<img src="%s/%s">' % (folder, file_name(i, n)) for i, n in enumerate(order, 1))
        return '<div class="big">%s</div><div class="row dark">%s</div><div class="row cream">%s</div><div class="row blue s">%s</div>' % (cells, small, small, small)

    return ('<!doctype html><html lang="en"><head><meta charset="utf-8"><title>HUSS collection art</title><style>'
            "body{margin:0;background:#1a1242;color:#cfd4ff;font:700 13px system-ui,sans-serif;padding:18px;width:1484px}"
            ".big{display:grid;grid-template-columns:repeat(6,1fr);gap:10px;margin-top:10px}figure{margin:0;background:radial-gradient(circle at 50%% 55%%,#3a2c8a,#1b1450);border-radius:14px;padding:6px;text-align:center}"
            "figure img{width:100%%;display:block}figcaption{padding:2px 0 6px;text-transform:uppercase;letter-spacing:.08em;font-size:11px}"
            ".row{display:flex;gap:6px;padding:10px;border-radius:12px;margin-top:10px;align-items:center}.row img{width:110px}.row.s img{width:64px}.cream{background:#fff3da}.dark{background:#141033}.blue{background:#2f6ef0}"
            "</style></head><body>%s%s%s</body></html>") % (block("balls", ORDER), block("moves", MOVE_ORDER), block("forms", FORM_ORDER))


def main():
    for folder, order, table in (("balls", ORDER, BALLS), ("moves", MOVE_ORDER, MOVES), ("forms", FORM_ORDER, FORMS)):
        out = os.path.join(HERE, folder)
        os.makedirs(out, exist_ok=True)
        for index, name in enumerate(order, 1):
            with open(os.path.join(out, file_name(index, name)), "w", encoding="utf-8", newline="\n") as f:
                f.write(table[name]())
    with open(os.path.join(HERE, "sheet.html"), "w", encoding="utf-8", newline="\n") as f:
        f.write(sheet())
    print("wrote %d balls, %d moves and %d forms" % (len(ORDER), len(MOVE_ORDER), len(FORM_ORDER)))


if __name__ == "__main__":
    main()
