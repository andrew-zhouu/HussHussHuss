"""The HUSS HUSS HUSS icon set, as SVG. Run it to (re)write one .svg per icon next to this file.

    python assets/ui/icons/make_icons.py

One style for every icon so they read as a family: a chunky shape with a thick ink outline drawn
outside the fill, a two- or three-stop vertical gradient, a soft white highlight on the upper left
and a short hard shadow underneath. 128 x 128 units, with room left for the outline and shadow.
tools/ui/atlas.html renders them into the texture atlas the game uses.
"""
import os

INK = "#1b1035"
HERE = os.path.dirname(os.path.abspath(__file__))


def grad(gid, *stops, x2=0, y2=1):
    parts = "".join('<stop offset="%s" stop-color="%s"/>' % (o, c) for o, c in stops)
    return '<linearGradient id="%s" x1="0" y1="0" x2="%s" y2="%s">%s</linearGradient>' % (gid, x2, y2, parts)


def radial(gid, *stops, cx=0.35, cy=0.3, r=0.8):
    parts = "".join('<stop offset="%s" stop-color="%s"/>' % (o, c) for o, c in stops)
    return '<radialGradient id="%s" cx="%s" cy="%s" r="%s">%s</radialGradient>' % (gid, cx, cy, r, parts)


SHADOW = '<filter id="sh" x="-30%" y="-30%" width="160%" height="170%"><feDropShadow dx="0" dy="5" stdDeviation="0.6" flood-color="' + INK + '" flood-opacity="0.45"/></filter>'


def svg(defs, body):
    return ('<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 128 128" width="128" height="128">'
            '<defs>%s%s</defs><g filter="url(#sh)">%s</g></svg>' % (SHADOW, defs, body))


def outlined(shape, fill, width=8):
    """The shape drawn twice: a fat ink copy behind, the filled copy on top (an outside outline)."""
    return ('<g fill="%s" stroke="%s" stroke-width="%s" stroke-linejoin="round" stroke-linecap="round">%s</g>'
            '<g fill="%s">%s</g>') % (INK, INK, width * 2, shape, fill, shape)


def shine(shape, opacity=0.55):
    return '<g fill="#ffffff" opacity="%s">%s</g>' % (opacity, shape)


ICONS = {}

# HUSS Power: the currency. A lightning bolt in hot gold.
ICONS["power"] = svg(
    grad("g", ("0", "#fff7a8"), ("0.45", "#ffd21f"), ("1", "#ff8f00")),
    outlined('<path d="M78 8 L28 70 H58 L44 120 L102 52 H70 L86 8 Z"/>', "url(#g)")
    + shine('<path d="M74 16 L38 63 H50 Z"/>', 0.6),
)

# HUSS Energy: a breath puff. Cyan, with motion lines.
cloud = ('<circle cx="62" cy="70" r="28"/><circle cx="88" cy="60" r="22"/><circle cx="96" cy="82" r="18"/>'
         '<circle cx="44" cy="84" r="18"/><circle cx="72" cy="90" r="20"/>')
ICONS["energy"] = svg(
    grad("g", ("0", "#e9feff"), ("0.5", "#5fe6ff"), ("1", "#1d8fff")),
    '<g stroke="%s" stroke-width="15" stroke-linecap="round"><path d="M10 52 H32 M4 74 H20 M12 96 H26"/></g>' % INK
    + '<g stroke="#8ff0ff" stroke-width="6" stroke-linecap="round"><path d="M10 52 H32 M4 74 H20 M12 96 H26"/></g>'
    + outlined(cloud, "url(#g)")
    + shine('<ellipse cx="54" cy="58" rx="12" ry="7" transform="rotate(-20 54 58)"/><ellipse cx="86" cy="50" rx="7" ry="4" transform="rotate(-20 86 50)"/>', 0.7),
)

# A basketball.
ICONS["ball"] = svg(
    radial("g", ("0", "#ffc07a"), ("0.55", "#ff7a1a"), ("1", "#c84300")),
    outlined('<circle cx="64" cy="64" r="50"/>', "url(#g)")
    + '<g fill="none" stroke="%s" stroke-width="5" stroke-linecap="round">' % INK
    + '<path d="M64 14 V114"/><path d="M14 64 H114"/>'
    + '<path d="M30 26 Q50 64 30 102"/><path d="M98 26 Q78 64 98 102"/></g>'
    + shine('<ellipse cx="44" cy="36" rx="14" ry="8" transform="rotate(-30 44 36)"/>', 0.55),
)

# Upgrades: a fat arrow, up.
ICONS["upgrades"] = svg(
    grad("g", ("0", "#c8ff7a"), ("0.5", "#4fdc2f"), ("1", "#159a2a")),
    outlined('<path d="M64 10 L114 62 H86 V114 H42 V62 H14 Z"/>', "url(#g)")
    + shine('<path d="M62 22 L30 54 H42 Z"/><rect x="50" y="66" width="8" height="38" rx="4"/>', 0.55),
)

# Show-off moves: a high-top, mid-step.
upper = ('<path d="M24 90 L25 32 Q26 22 36 22 H56 Q63 22 63 30 V50 Q72 56 86 62 L104 68 Q116 72 116 84 V90 Z"/>')
sole = '<path d="M14 90 H118 Q122 90 122 96 V100 Q122 108 114 108 H22 Q12 108 12 98 Z"/>'
ICONS["moves"] = svg(
    grad("g", ("0", "#d2a6ff"), ("0.5", "#8a4dff"), ("1", "#5420c9")) + grad("s", ("0", "#ffffff"), ("1", "#cfc8ea")),
    outlined(upper, "url(#g)") + outlined(sole, "url(#s)", 7)
    + '<g stroke="#ffffff" stroke-width="5" stroke-linecap="round"><path d="M60 40 L70 36 M64 50 L76 46 M70 59 L82 55"/></g>'
    + '<path d="M38 50 L44 60 L56 62 L47 69 L50 81 L38 74 L27 81 L30 69 L21 62 L33 60 Z" fill="#ffd21f" stroke="%s" stroke-width="4" stroke-linejoin="round"/>' % INK
    + shine('<path d="M31 30 Q32 26 37 26 H52 Q46 30 40 34 Z"/>', 0.6),
)

# Venues: a guest-list ticket.
ticket = ('<path d="M12 36 Q12 28 20 28 H108 Q116 28 116 36 V54 A11 11 0 0 0 116 76 V94 Q116 102 108 102 H20 '
          'Q12 102 12 94 V76 A11 11 0 0 0 12 54 Z"/>')
ICONS["venues"] = svg(
    grad("g", ("0", "#ffa8df"), ("0.5", "#ff3fae"), ("1", "#c4107a")),
    '<g transform="rotate(-12 64 64)">' + outlined(ticket, "url(#g)")
    + '<path d="M90 34 V96" stroke="#ffffff" stroke-width="4" stroke-dasharray="6 6" stroke-linecap="round"/>'
    + '<path d="M50 44 L56 56 L69 58 L60 67 L62 80 L50 74 L38 80 L40 67 L31 58 L44 56 Z" fill="#ffd21f" stroke="%s" stroke-width="5" stroke-linejoin="round"/>' % INK
    + shine('<rect x="20" y="34" width="60" height="7" rx="3.5"/>', 0.5) + '</g>',
)

# LOCK IN: a padlock with a bolt for a keyhole.
ICONS["lockin"] = svg(
    grad("g", ("0", "#ffa0a0"), ("0.5", "#ff3b4f"), ("1", "#b8102b")) + grad("m", ("0", "#ffffff"), ("1", "#9aa3c2")),
    '<path d="M38 60 V42 A26 26 0 0 1 90 42 V60" fill="none" stroke="%s" stroke-width="24" stroke-linecap="round"/>' % INK
    + '<path d="M38 60 V42 A26 26 0 0 1 90 42 V60" fill="none" stroke="url(#m)" stroke-width="9" stroke-linecap="round"/>'
    + outlined('<rect x="20" y="54" width="88" height="64" rx="16"/>', "url(#g)")
    + '<path d="M70 66 L52 90 H64 L58 108 L78 82 H66 Z" fill="#ffd21f" stroke="%s" stroke-width="4" stroke-linejoin="round"/>' % INK
    + shine('<rect x="28" y="61" width="44" height="8" rx="4"/>', 0.5),
)

# Rewards: a gift.
ICONS["rewards"] = svg(
    grad("g", ("0", "#ff9ad0"), ("0.5", "#ff4f9e"), ("1", "#c2186a")) + grad("r", ("0", "#fff4a0"), ("1", "#ffb300")),
    outlined('<rect x="20" y="58" width="88" height="58" rx="9"/>', "url(#g)")
    + outlined('<rect x="12" y="40" width="104" height="24" rx="9"/>', "url(#g)")
    + '<g fill="url(#r)" stroke="%s" stroke-width="4"><rect x="55" y="40" width="18" height="76"/></g>' % INK
    + '<g fill="url(#r)" stroke="%s" stroke-width="5" stroke-linejoin="round">' % INK
    + '<path d="M64 40 Q42 14 30 24 Q24 34 44 40 Z"/><path d="M64 40 Q86 14 98 24 Q104 34 84 40 Z"/></g>'
    + shine('<rect x="18" y="45" width="30" height="6" rx="3"/>', 0.55),
)

# A boost's clock.
ICONS["timer"] = svg(
    grad("g", ("0", "#ffffff"), ("1", "#d9dcf0")) + grad("r", ("0", "#8ff0ff"), ("1", "#1d8fff")),
    outlined('<rect x="54" y="6" width="20" height="16" rx="5"/>', "url(#r)", 6)
    + outlined('<circle cx="64" cy="72" r="46"/>', "url(#r)")
    + '<circle cx="64" cy="72" r="34" fill="url(#g)" stroke="%s" stroke-width="4"/>' % INK
    + '<path d="M64 72 V48 M64 72 L80 82" stroke="%s" stroke-width="7" stroke-linecap="round"/>' % INK
    + shine('<ellipse cx="44" cy="44" rx="10" ry="6" transform="rotate(-35 44 44)"/>', 0.7),
)

# Rank: a trophy.
ICONS["trophy"] = svg(
    grad("g", ("0", "#fff6a6"), ("0.5", "#ffcc1f"), ("1", "#e08a00")),
    '<path d="M30 30 Q8 30 12 52 Q16 70 40 70 M98 30 Q120 30 116 52 Q112 70 88 70" fill="none" stroke="%s" stroke-width="18" stroke-linecap="round"/>' % INK
    + '<path d="M30 30 Q8 30 12 52 Q16 70 40 70 M98 30 Q120 30 116 52 Q112 70 88 70" fill="none" stroke="#ffcc1f" stroke-width="7" stroke-linecap="round"/>'
    + outlined('<path d="M28 18 H100 V46 Q100 84 64 86 Q28 84 28 46 Z"/><rect x="54" y="82" width="20" height="18"/><rect x="34" y="98" width="60" height="18" rx="6"/>', "url(#g)")
    + shine('<path d="M38 26 H56 Q50 46 54 66 Q38 58 38 40 Z"/>', 0.55),
)

# A star.
star = '<path d="M64 8 L80 44 L120 48 L90 74 L99 114 L64 93 L29 114 L38 74 L8 48 L48 44 Z"/>'
ICONS["star"] = svg(
    grad("g", ("0", "#fff6a6"), ("0.5", "#ffcc1f"), ("1", "#f08c00")),
    outlined(star, "url(#g)") + shine('<path d="M64 22 L74 46 L54 46 Z"/>', 0.6),
)

# Heat / streak: a flame.
ICONS["fire"] = svg(
    grad("g", ("0", "#fff38a"), ("0.45", "#ffa31f"), ("1", "#ff3d1f")) + grad("c", ("0", "#ffffff"), ("1", "#ffe14d")),
    outlined('<path d="M66 8 Q72 34 92 50 Q114 70 104 94 Q94 120 64 120 Q32 120 24 94 Q18 72 36 54 Q38 70 50 72 Q42 44 66 8 Z"/>', "url(#g)")
    + '<path d="M64 116 Q44 114 44 96 Q44 80 58 70 Q58 84 70 86 Q84 90 82 102 Q80 116 64 116 Z" fill="url(#c)"/>'
    + shine('<path d="M58 30 Q54 46 58 58 Q48 50 58 30 Z"/>', 0.6),
)

# Owned / done.
ICONS["check"] = svg(
    grad("g", ("0", "#c8ff7a"), ("0.5", "#4fdc2f"), ("1", "#159a2a")),
    outlined('<circle cx="64" cy="64" r="50"/>', "url(#g)")
    + '<path d="M38 66 L56 84 L92 44" fill="none" stroke="%s" stroke-width="22" stroke-linecap="round" stroke-linejoin="round"/>' % INK
    + '<path d="M38 66 L56 84 L92 44" fill="none" stroke="#ffffff" stroke-width="10" stroke-linecap="round" stroke-linejoin="round"/>'
    + shine('<ellipse cx="44" cy="36" rx="13" ry="7" transform="rotate(-30 44 36)"/>', 0.5),
)

# Locked: a plain grey padlock (for locked cards and buttons).
ICONS["locked"] = svg(
    grad("g", ("0", "#e6e8f4"), ("0.5", "#a7adc8"), ("1", "#6c7395")),
    '<path d="M40 60 V44 A24 24 0 0 1 88 44 V60" fill="none" stroke="%s" stroke-width="24" stroke-linecap="round"/>' % INK
    + '<path d="M40 60 V44 A24 24 0 0 1 88 44 V60" fill="none" stroke="#c9cde0" stroke-width="9" stroke-linecap="round"/>'
    + outlined('<rect x="22" y="56" width="84" height="62" rx="16"/>', "url(#g)")
    + '<circle cx="64" cy="82" r="9" fill="%s"/><rect x="60" y="84" width="8" height="18" rx="3" fill="%s"/>' % (INK, INK)
    + shine('<rect x="30" y="63" width="40" height="8" rx="4"/>', 0.55),
)


# ---- upgrades ------------------------------------------------------------------------------------
# Lung Power.
lobe_l = '<path d="M57 42 Q30 34 20 62 Q12 94 28 110 Q44 120 56 106 Q62 88 57 42 Z"/>'
lobe_r = '<path d="M71 42 Q98 34 108 62 Q116 94 100 110 Q84 120 72 106 Q66 88 71 42 Z"/>'
ICONS["lungs"] = svg(
    grad("g", ("0", "#ffc2d4"), ("0.5", "#ff6b96"), ("1", "#cf2b5c")) + grad("w", ("0", "#ffffff"), ("1", "#c9cde0")),
    outlined('<rect x="56" y="8" width="16" height="40" rx="7"/>', "url(#w)", 7)
    + outlined(lobe_l + lobe_r, "url(#g)")
    + '<g fill="none" stroke="%s" stroke-width="5" stroke-linecap="round"><path d="M64 44 L50 60 M64 44 L78 60 M48 64 L38 78 M80 64 L90 78"/></g>' % INK
    + shine('<ellipse cx="34" cy="66" rx="7" ry="13" transform="rotate(20 34 66)"/><ellipse cx="94" cy="66" rx="7" ry="13" transform="rotate(-20 94 66)"/>', 0.55),
)

# Lung Capacity: a battery, filling.
ICONS["battery"] = svg(
    grad("b", ("0", "#ffffff"), ("1", "#c3c8e0")) + grad("e", ("0", "#c8ff7a"), ("1", "#1fa52a")),
    outlined('<rect x="48" y="6" width="32" height="16" rx="5"/>', "url(#b)", 6)
    + outlined('<rect x="26" y="18" width="76" height="102" rx="16"/>', "url(#b)")
    + '<g fill="url(#e)" stroke="%s" stroke-width="4"><rect x="36" y="82" width="56" height="26" rx="7"/><rect x="36" y="52" width="56" height="26" rx="7"/></g>' % INK
    + '<rect x="36" y="28" width="56" height="20" rx="7" fill="#e6e8f4" stroke="%s" stroke-width="4"/>' % INK
    + shine('<rect x="32" y="24" width="10" height="88" rx="5"/>', 0.5),
)

# Auto-HUSS: a little robot that HUSSes for you.
ICONS["auto"] = svg(
    grad("g", ("0", "#bfe9ff"), ("0.5", "#5aa8ff"), ("1", "#2a5fd6")) + grad("y", ("0", "#ffffff"), ("1", "#8ff0ff")),
    '<path d="M64 26 V12" stroke="%s" stroke-width="12" stroke-linecap="round"/><path d="M64 26 V12" stroke="#c9cde0" stroke-width="4" stroke-linecap="round"/>' % INK
    + outlined('<circle cx="64" cy="12" r="7"/>', "#ff3b4f", 5)
    + outlined('<rect x="10" y="54" width="14" height="30" rx="6"/><rect x="104" y="54" width="14" height="30" rx="6"/>', "url(#g)", 6)
    + outlined('<rect x="20" y="28" width="88" height="84" rx="24"/>', "url(#g)")
    + '<rect x="32" y="46" width="64" height="40" rx="14" fill="%s"/>' % INK
    + '<g fill="url(#y)"><circle cx="50" cy="64" r="9"/><circle cx="78" cy="64" r="9"/></g>'
    + '<path d="M50 96 Q64 104 78 96" fill="none" stroke="%s" stroke-width="5" stroke-linecap="round"/>' % INK
    + shine('<rect x="28" y="34" width="34" height="7" rx="3.5"/>', 0.55),
)

# Aura: sparkles.
def sparkle(cx, cy, r):
    k = r * 0.28
    return ('<path d="M{x} {t} Q{xa} {ya} {r_} {y} Q{xa} {yb} {x} {b} Q{xb} {yb} {l} {y} Q{xb} {ya} {x} {t} Z"/>'
            .format(x=cx, y=cy, t=cy - r, b=cy + r, l=cx - r, r_=cx + r, xa=cx + k, xb=cx - k, ya=cy - k, yb=cy + k))

ICONS["aura"] = svg(
    grad("g", ("0", "#fff6a6"), ("0.5", "#ffcc1f"), ("1", "#f08c00")) + grad("p", ("0", "#e2c2ff"), ("1", "#8a4dff")),
    outlined(sparkle(56, 66, 46), "url(#g)")
    + outlined(sparkle(100, 30, 20), "url(#p)", 6)
    + outlined(sparkle(102, 98, 14), "url(#p)", 6)
    + shine('<path d="M56 30 Q58 54 50 60 Q54 48 56 30 Z"/>', 0.7),
)

# Showmanship: a microphone.
ICONS["mic"] = svg(
    grad("h", ("0", "#ffffff"), ("0.5", "#c9cde0"), ("1", "#7f86a8")) + grad("r", ("0", "#ff9a9a"), ("1", "#c4122e")),
    outlined('<path d="M52 66 L64 120 L76 66 Z"/>', "url(#r)", 7)
    + outlined('<rect x="42" y="58" width="44" height="14" rx="6"/>', "url(#h)", 6)
    + outlined('<circle cx="64" cy="38" r="30"/>', "url(#h)")
    + '<g fill="none" stroke="%s" stroke-width="3" opacity="0.55"><path d="M40 30 H88 M36 42 H92 M42 54 H86 M52 12 V64 M64 8 V68 M76 12 V64"/></g>' % INK
    + shine('<ellipse cx="52" cy="24" rx="9" ry="5" transform="rotate(-30 52 24)"/>', 0.8),
)

# Lock-In Focus: a target.
ICONS["focus"] = svg(
    grad("g", ("0", "#ff9a9a"), ("1", "#d1162f")),
    outlined('<circle cx="64" cy="64" r="52"/>', "url(#g)")
    + '<circle cx="64" cy="64" r="36" fill="#ffffff" stroke="%s" stroke-width="4"/>' % INK
    + '<circle cx="64" cy="64" r="20" fill="url(#g)" stroke="%s" stroke-width="4"/>' % INK
    + '<circle cx="64" cy="64" r="7" fill="#ffffff" stroke="%s" stroke-width="3"/>' % INK
    + shine('<ellipse cx="40" cy="30" rx="12" ry="6" transform="rotate(-30 40 30)"/>', 0.6),
)

# ---- rewards, store, settings ---------------------------------------------------------------------
ICONS["crown"] = svg(
    grad("g", ("0", "#fff6a6"), ("0.5", "#ffcc1f"), ("1", "#e08a00")),
    outlined('<path d="M14 40 L40 66 L64 22 L88 66 L114 40 L104 104 H24 Z"/>', "url(#g)")
    + '<g fill="#ff3fae" stroke="%s" stroke-width="4"><circle cx="64" cy="82" r="9"/></g>' % INK
    + '<g fill="#33d6ff" stroke="%s" stroke-width="4"><circle cx="38" cy="86" r="6"/><circle cx="90" cy="86" r="6"/></g>' % INK
    + shine('<path d="M26 54 L34 62 L30 92 Z"/>', 0.55),
)

ICONS["gem"] = svg(
    grad("g", ("0", "#e6feff"), ("0.5", "#5fe6ff"), ("1", "#1d6dff")),
    outlined('<path d="M30 20 H98 L120 48 L64 116 L8 48 Z"/>', "url(#g)")
    + '<g fill="none" stroke="%s" stroke-width="4" stroke-linejoin="round" opacity="0.8"><path d="M8 48 H120 M30 20 L46 48 L64 116 L82 48 L98 20 M46 48 L64 20 L82 48"/></g>' % INK
    + shine('<path d="M32 26 H54 L44 44 H20 Z"/>', 0.7),
)

ICONS["calendar"] = svg(
    grad("p", ("0", "#ffffff"), ("1", "#dfe2f2")) + grad("r", ("0", "#ff9a9a"), ("1", "#d1162f")),
    outlined('<rect x="14" y="22" width="100" height="94" rx="16"/>', "url(#p)")
    + '<path d="M14 38 Q14 22 30 22 H98 Q114 22 114 38 V50 H14 Z" fill="url(#r)" stroke="%s" stroke-width="4"/>' % INK
    + '<g stroke="%s" stroke-width="12" stroke-linecap="round"><path d="M40 12 V30 M88 12 V30"/></g>' % INK
    + '<g stroke="#c9cde0" stroke-width="5" stroke-linecap="round"><path d="M40 12 V30 M88 12 V30"/></g>'
    + '<g fill="#c3c8e0" stroke="%s" stroke-width="3"><rect x="28" y="62" width="18" height="16" rx="4"/><rect x="55" y="62" width="18" height="16" rx="4"/><rect x="28" y="86" width="18" height="16" rx="4"/><rect x="55" y="86" width="18" height="16" rx="4"/></g>' % INK
    + '<g fill="#4fdc2f" stroke="%s" stroke-width="3"><rect x="82" y="62" width="18" height="16" rx="4"/></g>' % INK
    + '<path d="M82 92 L90 100 L104 84" fill="none" stroke="%s" stroke-width="7" stroke-linecap="round" stroke-linejoin="round"/>' % INK,
)

# Drills: a coach's whistle.
ICONS["whistle"] = svg(
    grad("g", ("0", "#ffffff"), ("0.5", "#c9cde0"), ("1", "#7f86a8")),
    '<g transform="translate(4 6) scale(0.86)"><path d="M104 30 Q120 60 92 92" fill="none" stroke="%s" stroke-width="10" stroke-linecap="round"/>' % INK
    + '<path d="M104 30 Q120 60 92 92" fill="none" stroke="#ff3b4f" stroke-width="4" stroke-linecap="round"/>'
    + outlined('<path d="M18 52 H74 Q88 52 92 62 L100 40 H112 V60 Q104 64 102 78 Q98 110 64 110 Q30 110 26 80 Q24 62 18 60 Z"/>', "url(#g)")
    + '<circle cx="62" cy="80" r="14" fill="%s"/>' % INK
    + shine('<rect x="22" y="58" width="44" height="7" rx="3.5"/>', 0.7) + '</g>',
)

ICONS["key"] = svg(
    grad("g", ("0", "#fff6a6"), ("0.5", "#ffcc1f"), ("1", "#e08a00")),
    outlined('<circle cx="42" cy="44" r="30"/><path d="M58 60 L108 110 L118 100 L110 92 L118 84 L108 74 L100 82 L74 56 Z"/>', "url(#g)")
    + '<circle cx="38" cy="40" r="10" fill="%s"/>' % INK
    + shine('<ellipse cx="30" cy="26" rx="10" ry="5" transform="rotate(-35 30 26)"/>', 0.65),
)

gear_teeth = "".join('<rect x="56" y="6" width="16" height="26" rx="5" transform="rotate(%d 64 64)"/>' % a for a in range(0, 360, 45))
ICONS["gear"] = svg(
    grad("g", ("0", "#e6e8f4"), ("0.5", "#a7adc8"), ("1", "#5d6487")),
    outlined(gear_teeth + '<circle cx="64" cy="64" r="40"/>', "url(#g)")
    + '<circle cx="64" cy="64" r="16" fill="#3a3f5c" stroke="%s" stroke-width="5"/>' % INK
    + shine('<ellipse cx="48" cy="40" rx="12" ry="6" transform="rotate(-35 48 40)"/>', 0.6),
)

ICONS["music"] = svg(
    grad("g", ("0", "#e2c2ff"), ("0.5", "#9a5bff"), ("1", "#5420c9")),
    outlined('<path d="M44 96 V30 L104 14 V82"/><ellipse cx="32" cy="96" rx="20" ry="15"/><ellipse cx="92" cy="82" rx="20" ry="15"/>', "url(#g)", 7)
    + '<path d="M44 30 L104 14" stroke="%s" stroke-width="16" stroke-linecap="round"/>' % INK
    + shine('<ellipse cx="26" cy="90" rx="7" ry="4"/><ellipse cx="86" cy="76" rx="7" ry="4"/>', 0.7),
)

ICONS["speaker"] = svg(
    grad("g", ("0", "#bfe9ff"), ("0.5", "#5aa8ff"), ("1", "#2a5fd6")),
    '<g fill="none" stroke="%s" stroke-width="14" stroke-linecap="round"><path d="M86 44 Q98 64 86 84 M100 30 Q122 64 100 98"/></g>' % INK
    + '<g fill="none" stroke="#8ff0ff" stroke-width="6" stroke-linecap="round"><path d="M86 44 Q98 64 86 84 M100 30 Q122 64 100 98"/></g>'
    + outlined('<path d="M12 48 H34 L66 20 V108 L34 80 H12 Z"/>', "url(#g)")
    + shine('<rect x="18" y="54" width="14" height="6" rx="3"/>', 0.6),
)

# ---- places --------------------------------------------------------------------------------------
ICONS["party"] = svg(
    grad("w", ("0", "#ffffff"), ("1", "#d6dbf0")) + grad("r", ("0", "#ff9ce0"), ("1", "#c4107a")),
    outlined('<rect x="22" y="56" width="84" height="60" rx="6"/>', "url(#w)")
    + outlined('<path d="M8 62 L64 16 L120 62 Z"/>', "url(#r)")
    + '<g stroke="%s" stroke-width="4"><rect x="34" y="70" width="22" height="18" rx="3" fill="#33d6ff"/><rect x="72" y="70" width="22" height="18" rx="3" fill="#ffd21f"/><rect x="54" y="92" width="20" height="24" rx="3" fill="#8a4dff"/></g>' % INK
    + '<circle cx="64" cy="46" r="9" fill="#e6e8f4" stroke="%s" stroke-width="4"/>' % INK,
)

ICONS["headphones"] = svg(
    grad("g", ("0", "#ffe36b"), ("0.5", "#ffb21f"), ("1", "#e07800")) + grad("d", ("0", "#5a4b8a"), ("1", "#2a1f52")),
    '<path d="M22 74 V62 A42 42 0 0 1 106 62 V74" fill="none" stroke="%s" stroke-width="22" stroke-linecap="round"/>' % INK
    + '<path d="M22 74 V62 A42 42 0 0 1 106 62 V74" fill="none" stroke="url(#d)" stroke-width="9" stroke-linecap="round"/>'
    + outlined('<rect x="10" y="62" width="30" height="48" rx="12"/><rect x="88" y="62" width="30" height="48" rx="12"/>', "url(#g)")
    + shine('<rect x="15" y="68" width="7" height="30" rx="3.5"/><rect x="93" y="68" width="7" height="30" rx="3.5"/>', 0.6),
)

# The Lonely Court: a hoop.
ICONS["hoop"] = svg(
    grad("w", ("0", "#ffffff"), ("1", "#d6dbf0")) + grad("o", ("0", "#ffb36b"), ("1", "#e04a00")),
    outlined('<rect x="18" y="8" width="92" height="62" rx="8"/>', "url(#w)")
    + '<rect x="44" y="26" width="40" height="28" rx="3" fill="none" stroke="#ff3b4f" stroke-width="5"/>'
    + '<g fill="none" stroke="%s" stroke-width="4" stroke-linecap="round"><path d="M36 64 L46 112 M52 64 L56 112 M76 64 L72 112 M92 64 L82 112 M40 84 H88 M44 100 H84"/></g>' % INK
    + '<g fill="none" stroke="#ffffff" stroke-width="2" stroke-linecap="round"><path d="M36 64 L46 112 M52 64 L56 112 M76 64 L72 112 M92 64 L82 112 M40 84 H88 M44 100 H84"/></g>'
    + outlined('<rect x="28" y="56" width="72" height="12" rx="6"/>', "url(#o)", 6),
)

# The Alley Court: bricks.
ICONS["bricks"] = svg(
    grad("b", ("0", "#ffa07a"), ("0.5", "#e0603a"), ("1", "#a8361c")),
    outlined('<rect x="10" y="20" width="108" height="88" rx="10"/>', "url(#b)")
    + '<g fill="none" stroke="%s" stroke-width="5" stroke-linecap="round"><path d="M10 50 H118 M10 79 H118 M52 20 V50 M88 50 V79 M40 79 V108 M84 79 V108 M30 50 V79"/></g>' % INK
    + shine('<rect x="16" y="26" width="30" height="7" rx="3.5"/><rect x="58" y="26" width="52" height="7" rx="3.5"/>', 0.45),
)

ICONS["megaphone"] = svg(
    grad("g", ("0", "#ffe36b"), ("0.5", "#ffb21f"), ("1", "#e07800")) + grad("r", ("0", "#ff9a9a"), ("1", "#c4122e")),
    outlined('<path d="M16 50 H40 L96 18 V110 L40 78 H16 Z"/>', "url(#g)")
    + outlined('<rect x="30" y="76" width="18" height="34" rx="6"/>', "url(#r)", 6)
    + outlined('<rect x="92" y="34" width="20" height="60" rx="10"/>', "url(#r)", 6)
    + shine('<path d="M22 56 H40 L84 30 V40 L42 62 H22 Z"/>', 0.5),
)

ICONS["drink"] = svg(
    grad("c", ("0", "#bfe9ff"), ("0.5", "#3aa0ff"), ("1", "#1a52c8")) + grad("y", ("0", "#fff7a8"), ("1", "#ff8f00")),
    outlined('<rect x="30" y="16" width="68" height="102" rx="14"/>', "url(#c)")
    + '<rect x="34" y="12" width="60" height="12" rx="6" fill="#d6dbf0" stroke="%s" stroke-width="4"/>' % INK
    + '<path d="M70 38 L46 72 H62 L54 98 L82 60 H66 Z" fill="url(#y)" stroke="%s" stroke-width="5" stroke-linejoin="round"/>' % INK
    + shine('<rect x="38" y="30" width="9" height="78" rx="4.5"/>', 0.5),
)

ICONS["moneybag"] = svg(
    grad("g", ("0", "#c8ff7a"), ("0.5", "#4fdc2f"), ("1", "#159a2a")),
    outlined('<path d="M44 34 Q30 20 40 10 Q52 14 64 10 Q76 14 88 10 Q98 20 84 34 Q120 56 116 92 Q112 120 64 120 Q16 120 12 92 Q8 56 44 34 Z"/>', "url(#g)")
    + '<path d="M44 34 H84" stroke="%s" stroke-width="8" stroke-linecap="round"/>' % INK
    + '<path d="M72 54 L50 84 H64 L58 106 L82 74 H68 Z" fill="#ffd21f" stroke="%s" stroke-width="5" stroke-linejoin="round"/>' % INK
    + shine('<ellipse cx="38" cy="66" rx="8" ry="16" transform="rotate(20 38 66)"/>', 0.5),
)

# Shop: a shopping bag with a star on it (the Glaze redesign; review/ui2/round2/art/shopbag.svg).
# Only the Glaze atlas has it; the classic atlas (atlas.html's own list) does not.
bag_back = "M48 52 V38 C48 8 92 8 92 38 V52"
bag_front = "M36 60 V40 C36 10 80 10 80 40 V60"
ICONS["shopbag"] = svg(
    grad("g", ("0", "#ffe98a"), ("0.5", "#ffb81f"), ("1", "#f27a00")) + grad("r", ("0", "#fffbe0"), ("1", "#ffd84a"))
    + grad("h", ("0", "#ff9ad0"), ("1", "#e02486")),
    '<path d="%s" fill="none" stroke="%s" stroke-width="18" stroke-linecap="round"/>' % (bag_back, INK)
    + '<path d="%s" fill="none" stroke="#b3125f" stroke-width="8" stroke-linecap="round"/>' % bag_back
    + outlined('<path d="M24 46 H104 L112 110 Q113 118 104 118 H24 Q15 118 16 110 Z"/>', "url(#g)")
    + '<path d="M24 46 H104 L106 62 H22 Z" fill="url(#r)"/>'
    + '<path d="M22 62 H106" fill="none" stroke="%s" stroke-width="4"/>' % INK
    + '<path d="%s" fill="none" stroke="%s" stroke-width="18" stroke-linecap="round"/>' % (bag_front, INK)
    + '<path d="%s" fill="none" stroke="url(#h)" stroke-width="8" stroke-linecap="round"/>' % bag_front
    + '<g fill="%s"><circle cx="36" cy="60" r="5"/><circle cx="80" cy="60" r="5"/></g>' % INK
    + '<path d="M64 68 L69.6 80.3 L83 81.8 L73 90.9 L75.8 104.2 L64 97.5 L52.2 104.2 L55 90.9 L45 81.8 L58.4 80.3 Z" fill="#ffffff" stroke="%s" stroke-width="5" stroke-linejoin="round"/>' % INK
    + shine('<rect x="24" y="70" width="8" height="34" rx="4"/>', 0.55),
)

ICONS["vault"] = svg(
    grad("g", ("0", "#e6e8f4"), ("0.5", "#a7adc8"), ("1", "#5d6487")) + grad("y", ("0", "#fff6a6"), ("1", "#f08c00")),
    outlined('<rect x="12" y="14" width="104" height="98" rx="14"/>', "url(#g)")
    + '<circle cx="64" cy="62" r="30" fill="url(#y)" stroke="%s" stroke-width="5"/>' % INK
    + '<g stroke="%s" stroke-width="6" stroke-linecap="round"><path d="M64 42 V82 M44 62 H84"/></g>' % INK
    + '<g fill="%s"><rect x="24" y="106" width="16" height="14" rx="3"/><rect x="88" y="106" width="16" height="14" rx="3"/></g>' % INK
    + shine('<rect x="20" y="22" width="40" height="7" rx="3.5"/>', 0.6),
)

# ---- small symbols ---------------------------------------------------------------------------------
ICONS["plus"] = svg(
    grad("g", ("0", "#c8ff7a"), ("0.5", "#4fdc2f"), ("1", "#159a2a")),
    outlined('<path d="M50 14 H78 V50 H114 V78 H78 V114 H50 V78 H14 V50 H50 Z"/>', "url(#g)")
    + shine('<rect x="56" y="20" width="8" height="26" rx="4"/>', 0.55),
)

ICONS["close"] = svg(
    "",
    outlined('<path d="M30 16 L64 50 L98 16 L112 30 L78 64 L112 98 L98 112 L64 78 L30 112 L16 98 L50 64 L16 30 Z"/>', "#ffffff"),
)

ICONS["arrow"] = svg(
    grad("g", ("0", "#ffffff"), ("1", "#dfe2f2")),
    outlined('<path d="M40 14 L94 64 L40 114 L24 98 L62 64 L24 30 Z"/>', "url(#g)"),
)

# The plain ball, in greys: tinted in the game for each basketball's colour.
ICONS["ballwhite"] = svg(
    radial("g", ("0", "#ffffff"), ("0.55", "#d0d0d0"), ("1", "#8a8a8a")),
    outlined('<circle cx="64" cy="64" r="50"/>', "url(#g)")
    + '<g fill="none" stroke="%s" stroke-width="5" stroke-linecap="round">' % INK
    + '<path d="M64 14 V114"/><path d="M14 64 H114"/>'
    + '<path d="M30 26 Q50 64 30 102"/><path d="M98 26 Q78 64 98 102"/></g>'
    + shine('<ellipse cx="44" cy="36" rx="14" ry="8" transform="rotate(-30 44 36)"/>', 0.6),
)

# ---- effect sprites (no outline): drawn white so the game can tint them -------------------------------
EFFECTS = {}
rays = "".join('<path d="M128 128 L%0.1f %0.1f A128 128 0 0 1 %0.1f %0.1f Z"/>' % (
    128 + 128 * __import__("math").cos(__import__("math").radians(a - 6)), 128 + 128 * __import__("math").sin(__import__("math").radians(a - 6)),
    128 + 128 * __import__("math").cos(__import__("math").radians(a + 6)), 128 + 128 * __import__("math").sin(__import__("math").radians(a + 6)))
    for a in range(0, 360, 30))
EFFECTS["rays"] = ('<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 256 256" width="256" height="256"><defs>'
                   '<radialGradient id="f" cx="0.5" cy="0.5" r="0.5"><stop offset="0" stop-color="#fff" stop-opacity="1"/><stop offset="1" stop-color="#fff" stop-opacity="0"/></radialGradient>'
                   '<mask id="m"><rect width="256" height="256" fill="url(#f)"/></mask></defs><g fill="#fff" mask="url(#m)">%s</g></svg>' % rays)
EFFECTS["glow"] = ('<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 256 256" width="256" height="256"><defs>'
                   '<radialGradient id="f" cx="0.5" cy="0.5" r="0.5"><stop offset="0" stop-color="#fff" stop-opacity="1"/><stop offset="0.35" stop-color="#fff" stop-opacity="0.55"/><stop offset="1" stop-color="#fff" stop-opacity="0"/></radialGradient>'
                   '</defs><rect width="256" height="256" fill="url(#f)"/></svg>')
# Diagonal stripes for panel bodies: tiles seamlessly at 64 x 64.
EFFECTS["stripes"] = ('<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 64 64" width="64" height="64">'
                      '<g fill="#fff"><path d="M0 0 H16 L0 16 Z M0 32 L32 0 H48 L0 48 Z M0 64 L64 0 V16 L16 64 Z M48 64 L64 48 V64 Z"/></g></svg>')


def main():
    for name, text in EFFECTS.items():
        with open(os.path.join(HERE, "fx_" + name + ".svg"), "w", encoding="utf-8", newline="\n") as f:
            f.write(text)
    for name, text in ICONS.items():
        with open(os.path.join(HERE, name + ".svg"), "w", encoding="utf-8", newline="\n") as f:
            f.write(text)
    print("wrote %d icons: %s" % (len(ICONS), ", ".join(ICONS)))


if __name__ == "__main__":
    main()
