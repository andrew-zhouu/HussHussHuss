"""Offline pacing simulator for HUSS HUSS HUSS Simulator.

Mirrors ReplicatedStorage/Shared/Config.luau + Formulas.luau so the economy can be tuned in
seconds instead of Studio round trips. Keep the numbers below in sync with the game.
The in-engine cross-check (real formulas) is:  node tools/devlink.js send server sim [rebirths]

    python tools/balance_sim.py            # timeline for run 1, then summaries for later runs
    python tools/balance_sim.py tune       # re-fit prices, the rebirth requirement and the club's
                                           # crowd to TARGET, and print the numbers to copy over
    python tools/balance_sim.py compare    # what permanent unlocks and zone bonuses change, run by run
    python tools/balance_sim.py exploits   # degenerate strategies that must NOT beat normal play
    python tools/balance_sim.py trap       # the Lung Capacity trap at SHOW OFF's minimum, before and after its fix
    python tools/balance_sim.py pacing     # when each ball and move unlocks, run by run, for the reference
                                           # player and a casual one

Any mode also takes prices to try, for that run only and without changing this file:
    python tools/balance_sim.py pacing ball6=7.5e10 move6=1.4e10 lockin=7.5e10

Simulated player: taps 4.5x/s, walks between the venue's training zone and its stage (14 s there
and back at the party, 10 s at the club), performs for the length of their move, always shows off
with a full tank, plays whichever unlocked venue earns the most per second (its payout against
the time its training zone takes to refill), buys the next ball/move as soon as they can (saving
up when one is within six shows) and otherwise the cheapest upgrade.

Refills start with an empty lock-in meter (it drains on the way to the stage) and ramp up to the
zone's multiplier as the player taps, exactly like HussService does it.

Venues stay unlocked for good once their requirement is met (all-time HUSS Power), so every run
after the first starts with the whole ladder open.
"""
import copy
import math
import sys

P = dict(
    base_capacity=30,
    upgrades=dict(  # cost(level) = base * growth ** level
        lungs=dict(base=12, growth=1.5, max=250),
        capacity=dict(base=16, growth=1.5, max=250),
        auto=dict(base=300, growth=2.0, max=20),
        presence=dict(base=150, growth=1.8, max=100),
        showmanship=dict(base=200, growth=1.8, max=100),
        focus=dict(base=600, growth=2.2, max=25),
    ),
    # (multiplier, cost)
    balls=[(1, 0), (2, 1200), (4, 1.8e6), (8, 2.6e8), (16, 5.7e9), (35, 1.4e11), (80, 6e12), (180, 2.4e14),
           (420, 9.6e15), (1000, 4.2e17), (2500, 1.8e19), (7000, 8.4e20)],
    # (power, wow, cost)
    moves=[(1, 1, 0), (1.5, 2.5, 420), (2.1, 6, 2.3e5), (3, 15, 4e7), (4.2, 40, 1.7e9), (6, 110, 4.8e10),
           (8.5, 300, 1.9e12), (12, 900, 8.4e13)],
    move_seconds=[3.4, 3.8, 4.0, 4.4, 4.8, 5.2, 5.4, 6.2],
    ranks=[0, 150, 3e3, 6e4, 3e6, 1e8, 3e9, 1e11, 4e12, 1.5e14, 6e15],
    rank_bonus=0.1,
    # Venues, in order. req = all-time HUSS Power to get on the list (kept for good).
    # zone = the training zone you use while playing that venue.
    venues=[
        # walk = seconds from the training zone to the stage and back
        dict(name="party", req=0, mult=1, base=6, growth=1.52, count=42, zone="court", walk=14),
        dict(name="overtime", req=15000, mult=3, base=860, growth=1.3, count=54, zone="alley", walk=10),
    ],
    # Training zones: HUSS Energy multiplier at a full lock-in meter, before the Lock-In Focus
    # upgrade stretches the bonus part. "town" is anywhere that is not a zone.
    zones=dict(town=1.0, court=1.5, alley=2.0),
    focus_per_level=0.2,  # each Lock-In Focus level adds this much of the zone's bonus again
    focus_gain=1 / 15,  # lock-in meter gained per manual HUSS (five HUSS-HUSS-HUSSes fill it)
    full_bonus=1.25, town_bonus=2,
    rebirth_base=7.5e10, rebirth_growth=10,
    triple_every=3, triple_mult=2,
    # SHOW OFF's minimum and a cheer's refill, as shares of the driven tank (Formulas.derive: the
    # tank, or the tank Lung Capacity would give at the Lung Power level if that is smaller).
    show_min=0.2, cheer=0.15,
    show_min_rule="driven",  # "tank" = the rule before 2026-11-30: shares of the whole tank
    showoff_cooldown=2.5, cheer_cooldown=6, chain_step=0.15, chain_links=5, cheer_bonus=0.04,
    full_fraction=0.995,
)

# Target minute marks for a first run (used by `tune`).
TARGET = {("move", 2): 2.8, ("ball", 2): 5, ("move", 3): 10, ("ball", 3): 13.5, ("move", 4): 19,
          ("ball", 4): 26, ("move", 5): 34, ("ball", 5): 42, "lockin": 48}
# Everything before the club is already validated in playtests: `tune` leaves it alone.
FROZEN = {("move", 2), ("ball", 2)}
# The club's crowd: how many you reach on your first night there, and when a first run can
# convert all of them (minutes).
CLUB_FIRST_NIGHT = 8
CLUB_FULL_HOUSE = 45.5


def lungs(l): return (1 + 0.25 * l) * 1.08 ** l
def capacity(l): return P["base_capacity"] * (1 + 0.25 * l) * 1.15 ** l
def auto_rate(l): return 0 if l <= 0 else 0.5 + 0.25 * (l - 1)
def npc_bonus(l): return 0.03 + 0.003 * l
def wow_presence(l): return 1 + 0.12 * l
def conversion(l): return 1 + 0.08 * l
def focus_boost(l): return 1 + P["focus_per_level"] * l
def training_mult(zone, l): return 1 + (P["zones"][zone] - 1) * focus_boost(l)
def cost(u, l): return math.floor(P["upgrades"][u]["base"] * P["upgrades"][u]["growth"] ** l + 0.5)


def rank_index(total):
    index = 1
    for i, need in enumerate(P["ranks"], 1):
        if total >= need:
            index = i
    return index


def derive(st):
    up = st["up"]
    move = P["moves"][st["move"] - 1]
    g = P["balls"][st["ball"] - 1][0] * (1 + st["rebirths"])
    cap = math.floor(capacity(up["capacity"]) * g)
    driven = cap
    if P["show_min_rule"] == "driven":
        driven = min(cap, math.floor(capacity(min(up["capacity"], up["lungs"])) * g))
    return dict(
        eph=lungs(up["lungs"]) * g,
        cap=cap,
        show_min=driven * P["show_min"],
        cheer=driven * P["cheer"],
        auto=auto_rate(up["auto"]),
        npc_bonus=npc_bonus(up["presence"]),
        wow=wow_presence(up["presence"]) * move[1],
        conv=conversion(up["showmanship"]),
        focus_level=up["focus"],
        move=move[0],
        move_seconds=P["move_seconds"][st["move"] - 1],
        power_mult=1 + (rank_index(st["total"]) - 1) * P["rank_bonus"],
    )


def wow_of(s, spent):
    return spent * s["wow"] * P["full_bonus"]


def show(s, spent, venue):
    wow = wow_of(s, spent)
    inspired = 0
    if wow >= venue["base"]:
        inspired = min(venue["count"], int(math.log(wow / venue["base"]) / math.log(venue["growth"]) + 1e-9) + 1)
    crowd = 1 + inspired * s["npc_bonus"]
    town = P["town_bonus"] if inspired >= venue["count"] else 1
    return math.floor(spent * s["conv"] * s["move"] * crowd * P["full_bonus"] * s["power_mult"] * town * venue["mult"]), inspired


def fmt(n):
    for suffix, value in (("Qi", 1e18), ("Qa", 1e15), ("T", 1e12), ("B", 1e9), ("M", 1e6), ("K", 1e3)):
        if n >= value:
            return "%.2f%s" % (n / value, suffix)
    return "%d" % n


def clock(t):
    return "%d:%02d" % (t // 60, t % 60) if t < 3600 else "%dh%02dm" % (t // 3600, (t % 3600) // 60)


def refill_seconds(need, mult, taps):
    """Seconds to bank `need` seconds' worth of x1 energy while the lock-in meter climbs from empty
    to full (multiplier 1 -> mult) and then stays there."""
    if mult <= 1 or taps <= 0:
        return need
    ramp = 1 / (P["focus_gain"] * taps)  # seconds of tapping to fill the meter
    banked = ramp * (1 + (mult - 1) / 2)  # what the ramp itself is worth
    if need <= banked:
        a = (mult - 1) / (2 * ramp)
        return (-1 + math.sqrt(1 + 4 * a * need)) / (2 * a)
    return ramp + (need - banked) / mult


def simulate(taps=4.5, hours=3.0, rebirths=0, stop_at_lockin=True, permanent=True, zone_override=None,
             venue_override=None, total=0.0, lazy=False):
    """Returns (lines, events, trace).

    events maps ('ball', n) / ('move', n) / ('venue', name) / ('full', name) / 'lockin' -> seconds.
    trace is a list of (seconds, wow of a full show-off) for fitting crowds.

    permanent      venues stay unlocked across LOCK INs (the game's rule). False = the old rule,
                   where the requirement counted HUSS Power earned in the current run.
    zone_override  force every refill to happen in this zone (exploit checks)
    venue_override force every show-off to happen at this venue
    total          all-time HUSS Power carried in from earlier runs
    lazy           stops tapping once Auto-HUSS exists: no manual HUSSes, so no zone bonus
    """
    if rebirths > 0 and total <= 0:
        total = P["rebirth_base"] * P["rebirth_growth"] ** (rebirths - 1)  # at least what the last run needed
    st = dict(up={u: 0 for u in P["upgrades"]}, ball=1, move=1, power=0.0, total=total, run=0.0, rebirths=rebirths)
    t, shows, next_report = 0.0, 0, 60
    lines, events, trace = [], {}, []
    requirement = P["rebirth_base"] * P["rebirth_growth"] ** rebirths
    triple = 1 + (P["triple_mult"] - 1) / P["triple_every"]
    current = None

    def log(message):
        lines.append("%8s  %s" % (clock(t), message))

    def unlocked(venue):
        return (st["total"] if permanent else st["run"]) >= venue["req"]

    def fill_time(s, venue):
        zone = zone_override or venue["zone"]
        if lazy and s["auto"] > 0:
            return s["cap"] / (s["eph"] * s["auto"])
        need = s["cap"] / (s["eph"] * (taps * triple + s["auto"]))
        return refill_seconds(need, training_mult(zone, s["focus_level"]), taps)

    def overhead(s, venue):
        return venue["walk"] + s["move_seconds"]

    def best_loop(s):
        best, best_rate = None, -1.0
        for venue in P["venues"]:
            if venue_override and venue["name"] != venue_override:
                continue
            if not unlocked(venue) and not venue_override:
                continue
            pay, _ = show(s, s["cap"], venue)
            rate = pay / (fill_time(s, venue) + overhead(s, venue))
            if rate > best_rate:
                best, best_rate = venue, rate
        return best

    while t < hours * 3600:
        s = derive(st)
        venue = best_loop(s)
        if venue is not current:
            if current is not None or venue is not P["venues"][0]:
                events.setdefault(("venue", venue["name"]), t)
                _, first = show(s, s["cap"], venue)
                log("VENUE %s (x%s, training x%.2f)  first night there: %d/%d inspired" % (
                    venue["name"].upper(), venue["mult"], training_mult(zone_override or venue["zone"], s["focus_level"]), first, venue["count"]))
            current = venue
        wait = fill_time(s, venue)
        t += wait + overhead(s, venue)
        shows += 1
        pay, inspired = show(s, s["cap"], venue)
        trace.append((t, wow_of(s, s["cap"])))
        st["power"] += pay
        st["total"] += pay
        st["run"] += pay
        if shows == 1:
            log("first show: +%s at %s, inspired %d, fill %.0fs" % (fmt(pay), venue["name"], inspired, wait))
        if inspired >= venue["count"] and ("full", venue["name"]) not in events:
            events[("full", venue["name"])] = t
            log("WHOLE %s LOCKED IN (%d/%d)" % (venue["name"].upper(), inspired, venue["count"]))
        for other in P["venues"]:
            if other["req"] > 0 and unlocked(other) and ("unlock", other["name"]) not in events:
                events[("unlock", other["name"])] = t if (st["total"] - pay if permanent else st["run"] - pay) < other["req"] else 0.0
                if events[("unlock", other["name"])] > 0:
                    log("UNLOCKED %s for good" % other["name"].upper())
        while True:
            big = []
            if st["ball"] < len(P["balls"]):
                big.append((P["balls"][st["ball"]][1], "ball"))
            if st["move"] < len(P["moves"]):
                big.append((P["moves"][st["move"]][2], "move"))
            big.sort()
            bought, saving = False, False
            for price, kind in big:
                if st["power"] >= price:
                    st["power"] -= price
                    st[kind] += 1
                    events[(kind, st[kind])] = t
                    log("%s %d  (cost %s)" % (kind.upper(), st[kind], fmt(price)))
                    bought = True
                    break
                if price <= st["power"] + 6 * pay:
                    saving = True
            if bought:
                continue
            if saving:
                break
            options = sorted((cost(u, st["up"][u]), u) for u, spec in P["upgrades"].items() if st["up"][u] < spec["max"])
            if options and st["power"] >= options[0][0]:
                st["power"] -= options[0][0]
                st["up"][options[0][1]] += 1
                continue
            break
        if t >= next_report:
            s = derive(st)
            venue = best_loop(s)
            pay, inspired = show(s, s["cap"], venue)
            log("show %3d @%-8s | cap %8s | eph %7s | pay %8s | insp %2d/%d | fill %3.0fs | train x%.2f | run %8s | rank %2d | lv %s" % (
                shows, venue["name"], fmt(s["cap"]), fmt(s["eph"]), fmt(pay), inspired, venue["count"], fill_time(s, venue),
                training_mult(zone_override or venue["zone"], s["focus_level"]), fmt(st["run"]),
                rank_index(st["total"]), "/".join(str(v) for v in st["up"].values())))
            next_report = t + (60 if t < 600 else (300 if t < 3600 else 900))
        if st["run"] >= requirement and "lockin" not in events:
            events["lockin"] = t
            events["shows"] = shows
            events["total"] = st["total"]
            log("LOCK IN available after %d show-offs" % shows)
            if stop_at_lockin:
                break
    return lines, events, trace


# ---- Players with habits ---------------------------------------------------------------------------
# simulate() above is the reference player the prices are fitted to, and is left exactly as it is.
# play() is the same loop with the habits spelled out, for the players the reference does not cover:
# one who buys Lung Capacity ahead of Lung Power, one who shows off the moment SHOW OFF opens, one
# who spends a reward with the UPGRADES window's MAX.

def show_at(s, spent, venue):
    """A show-off with any amount of energy (FULL SEND only with a full tank): payout, inspired."""
    full = P["full_bonus"] if spent >= s["cap"] * P["full_fraction"] else 1
    wow = spent * s["wow"] * full
    inspired = 0
    if wow >= venue["base"]:
        inspired = min(venue["count"], int(math.log(wow / venue["base"]) / math.log(venue["growth"]) + 1e-9) + 1)
    crowd = 1 + inspired * s["npc_bonus"]
    town = P["town_bonus"] if inspired >= venue["count"] else 1
    return math.floor(spent * s["conv"] * s["move"] * crowd * full * s["power_mult"] * town * venue["mult"]), inspired


def huss_seconds(s, energy, zone, taps):
    """Seconds of HUSSing, from an empty tank and an empty lock-in meter, to bank `energy`."""
    triple = 1 + (P["triple_mult"] - 1) / P["triple_every"]
    return refill_seconds(energy / (s["eph"] * (taps * triple + s["auto"])), training_mult(zone, s["focus_level"]), taps)


def energy_after(s, seconds, zone, taps):
    """The reverse of huss_seconds: the energy banked after `seconds` of HUSSing (no more than the tank)."""
    low, high = 0.0, float(s["cap"])
    if huss_seconds(s, high, zone, taps) <= seconds:
        return high
    for _ in range(60):
        mid = (low + high) / 2
        if huss_seconds(s, mid, zone, taps) <= seconds:
            low = mid
        else:
            high = mid
    return low


def buy_max(st, upgrade):
    """The UPGRADES window's MAX: as many levels of one upgrade as the wallet covers. Returns the count."""
    bought = 0
    while st["up"][upgrade] < P["upgrades"][upgrade]["max"] and st["power"] >= cost(upgrade, st["up"][upgrade]):
        st["power"] -= cost(upgrade, st["up"][upgrade])
        st["up"][upgrade] += 1
        bought += 1
    return bought


def new_state(rebirths=0, total=0.0, wallet=0.0):
    if rebirths > 0 and total <= 0:
        total = P["rebirth_base"] * P["rebirth_growth"] ** (rebirths - 1)  # at least what the last run needed
    return dict(up={u: 0 for u in P["upgrades"]}, ball=1, move=1, power=wallet, total=total, run=0.0, rebirths=rebirths)


def play(taps=4.5, hours=3.0, rebirths=0, total=0.0, buy="cheapest", fill=1.0, patience=None, idle=0.0, walk=1.0,
         away=0.0, save=6, camp=False, wallet=0.0, first=None, stop_at_lockin=True, max_shows=None):
    """simulate() for a player with habits. Returns (events, rows, state).

    buy       where spare HUSS Power goes: "cheapest" (the reference), "capacity_first" (Lung
              Capacity whenever it is affordable, otherwise the cheapest of the others),
              "capacity_only", or "best" (whatever adds most HUSS Power per second for its price)
    fill      how full the tank is when they walk to the stage: 1 = a FULL SEND, 0 = the moment
              SHOW OFF opens. Never less than SHOW OFF's minimum.
    patience  seconds of HUSSing they will do for one show-off: they walk when the tank is as
              full as `fill` asks or this runs out, whichever is first (but never before SHOW OFF
              opens: until then they have to keep HUSSing)
    idle      seconds a loop spent on something else (the payout card, the menus)
    walk      their walking time against the reference's
    away      share of the session spent not playing the loop at all
    save      holds back from upgrades when the next ball or move is within this many show-offs
    camp      never leaves the stage: HUSSes there at x1 and shows off again after the cooldown
    wallet    HUSS Power in hand before the first HUSS (a reward); first(state) spends it
    events    ('ball', n) / ('move', n) / ('unlock', venue) / ('full', venue) / 'lockin' / 'first'
              -> seconds
    rows      one dict per show-off: t, shows, venue, cap, eph, spent, pay, inspired, fill (seconds
              HUSSing for this show), wait (seconds from an empty tank until SHOW OFF opens), up
              (levels), ball, move, run
    """
    st = new_state(rebirths, total, wallet)
    t, shows = 0.0, 0
    events, rows = {}, []
    requirement = P["rebirth_base"] * P["rebirth_growth"] ** rebirths
    pace = 1 / (1 - away)

    def unlocked(venue):
        return st["total"] >= venue["req"]

    def loop(s, venue):
        zone = "town" if camp else venue["zone"]
        spent = max(s["cap"] * fill, s["show_min"])
        if patience is not None:
            spent = min(spent, max(s["show_min"], energy_after(s, patience, zone, taps)))
        spent = min(spent, s["cap"])
        husses = huss_seconds(s, spent, zone, taps)
        if camp:
            return spent, husses, s["move_seconds"] + max(0.0, P["showoff_cooldown"] - husses) + idle
        return spent, husses, venue["walk"] * walk + s["move_seconds"] + idle

    def best_loop(s):
        best, best_rate = None, -1.0
        for venue in P["venues"]:
            if unlocked(venue):
                spent, husses, rest = loop(s, venue)
                rate = show_at(s, spent, venue)[0] / (husses + rest)
                if rate > best_rate:
                    best, best_rate = venue, rate
        return best, best_rate

    def pick_upgrade():
        choices = [u for u, spec in P["upgrades"].items() if st["up"][u] < spec["max"]]
        if buy == "capacity_only":
            choices = [u for u in choices if u == "capacity"]
        elif buy == "capacity_first" and "capacity" in choices and st["power"] >= cost("capacity", st["up"]["capacity"]):
            return "capacity"
        elif buy == "capacity_first":
            choices = [u for u in choices if u != "capacity"]
        elif buy == "best":
            _, before = best_loop(derive(st))
            best, best_gain = None, 0.0
            for u in choices:
                price = cost(u, st["up"][u])
                if price <= st["power"]:
                    st["up"][u] += 1
                    gain = (best_loop(derive(st))[1] - before) / price
                    st["up"][u] -= 1
                    if gain > best_gain:
                        best, best_gain = u, gain
            return best
        options = sorted((cost(u, st["up"][u]), u) for u in choices)
        return options[0][1] if options and st["power"] >= options[0][0] else None

    def spend(pay):
        # The reference's rule for balls and moves: buy the next one when affordable, save up when
        # one is within six shows (`save`), otherwise an upgrade.
        while True:
            big = []
            if st["ball"] < len(P["balls"]):
                big.append((P["balls"][st["ball"]][1], "ball"))
            if st["move"] < len(P["moves"]):
                big.append((P["moves"][st["move"]][2], "move"))
            big.sort()
            bought, saving = False, False
            for price, kind in big:
                if st["power"] >= price:
                    st["power"] -= price
                    st[kind] += 1
                    events[(kind, st[kind])] = t
                    bought = True
                    break
                if price <= st["power"] + save * pay:
                    saving = True
            if bought:
                continue
            if saving:
                return
            upgrade = pick_upgrade()
            if not upgrade:
                return
            st["power"] -= cost(upgrade, st["up"][upgrade])
            st["up"][upgrade] += 1

    if first:
        first(st)
    while t < hours * 3600:
        s = derive(st)
        venue, _ = best_loop(s)
        spent, husses, rest = loop(s, venue)
        wait = huss_seconds(s, min(s["cap"], s["show_min"]), "town" if camp else venue["zone"], taps)
        t += (husses + rest) * pace
        shows += 1
        pay, inspired = show_at(s, spent, venue)
        st["power"] += pay
        st["total"] += pay
        st["run"] += pay
        events.setdefault("first", t)
        rows.append(dict(t=t, shows=shows, venue=venue["name"], cap=s["cap"], eph=s["eph"], spent=spent, pay=pay,
                         inspired=inspired, fill=husses, wait=wait, up=dict(st["up"]), ball=st["ball"], move=st["move"],
                         run=st["run"]))
        for other in P["venues"]:
            if other["req"] > 0 and unlocked(other):
                events.setdefault(("unlock", other["name"]), t)
        if inspired >= venue["count"]:
            events.setdefault(("full", venue["name"]), t)
        spend(pay)
        if st["run"] >= requirement and "lockin" not in events:
            events["lockin"] = t
            events["shows"] = shows
            if stop_at_lockin:
                break
        if max_shows and shows >= max_shows:
            break
    return events, rows, st


def play_minutes(rebirths, **habits):
    events, _, _ = play(hours=8, rebirths=rebirths, **habits)
    return events["lockin"] / 60 if "lockin" in events else float("inf")


def with_rule(rule, function, *args, **kwargs):
    """Runs function under one rule for SHOW OFF's minimum ("tank" = before the fix, "driven" = this build)."""
    saved = P["show_min_rule"]
    P["show_min_rule"] = rule
    try:
        return function(*args, **kwargs)
    finally:
        P["show_min_rule"] = saved


def minutes_text(values):
    return " / ".join(("%.0f" % m) if m < 1e9 else ">480" for m in values)


def wow_at(trace, seconds):
    for t, wow in trace:
        if t >= seconds:
            return wow
    return trace[-1][1]


def fit_club(trace, events):
    """Sets the club's crowd so a new arrival reaches CLUB_FIRST_NIGHT of them and a first run
    can convert everyone around CLUB_FULL_HOUSE minutes."""
    club = P["venues"][1]
    unlock = events.get(("venue", club["name"]))
    if not unlock:
        return
    wow_first = wow_at(trace, unlock)
    wow_full = wow_at(trace, CLUB_FULL_HOUSE * 60)
    growth = (wow_full / wow_first) ** (1.0 / (club["count"] - CLUB_FIRST_NIGHT - 0.5))
    club["growth"] = round(max(1.1, growth), 3)
    club["base"] = round(wow_first / club["growth"] ** (CLUB_FIRST_NIGHT - 0.5), -1)


def tune(iterations=60):
    """Nudges ball/move prices, the rebirth requirement and the club's crowd until run 1 hits TARGET."""
    worst = 1.0
    for i in range(iterations):
        _, events, trace = simulate(hours=3)
        worst = 0.0
        for key, minutes in TARGET.items():
            if key in FROZEN:
                continue
            got, target = events.get(key), minutes * 60
            factor = max(0.3, min(3.0, ((target / got) if got else 0.5) ** 2.5))
            if key == "lockin":
                P["rebirth_base"] *= factor
            else:
                kind, n = key
                table = P["balls"] if kind == "ball" else P["moves"]
                entry = list(table[n - 1])
                entry[-1] *= factor
                table[n - 1] = tuple(entry)
            worst = max(worst, abs(got - target) / target if got else 1.0)
        if i % 4 == 3:
            fit_club(trace, events)
        if worst < 0.04 and i > 8:
            break
    return worst


def nice(n):
    """Rounds a price to two significant digits."""
    if n <= 0:
        return 0
    digits = 10 ** (math.floor(math.log10(n)) - 1)
    return round(n / digits) * digits


def run_minutes(rebirths, **options):
    """Minutes until LOCK IN is available in the run after `rebirths` LOCK INs, and the events."""
    _, events, _ = simulate(hours=8, rebirths=rebirths, **options)
    return (events["lockin"] / 60 if "lockin" in events else float("inf")), events


def summary(rebirths, **options):
    minutes, events = run_minutes(rebirths, **options)
    marks = sorted(((k, v) for k, v in events.items() if isinstance(k, tuple) and k[0] in ("ball", "move", "venue", "full")), key=lambda kv: kv[1])
    bought = ", ".join("%s%s@%dm" % (k[0][0], k[1] if k[0] in ("ball", "move") else ":" + k[1], v // 60) for k, v in marks)
    return "run %d (after %d LOCK INs): next LOCK IN at %s min | %s" % (rebirths + 1, rebirths, ("%.0f" % minutes) if minutes < 1e9 else ">480", bought)


# The build before permanent unlocks and zone bonuses, for `compare`.
LAST_BUILD = dict(
    balls={3: 1.1e6, 4: 1.8e8, 5: 4.5e9}, moves={3: 1.3e5, 4: 2.8e7, 5: 1.2e9}, rebirth_base=5.5e10,
    focus_gain=0.032, alley=1.5, permanent=False,
)


def compare():
    """What each change does, run by run (minutes to the club in run 1, then to each LOCK IN)."""
    global P
    saved = copy.deepcopy(P)

    def configure(prices_old, focus_old, alley_old):
        global P
        P = copy.deepcopy(saved)
        if prices_old:
            for n, price in LAST_BUILD["balls"].items():
                P["balls"][n - 1] = (P["balls"][n - 1][0], price)
            for n, price in LAST_BUILD["moves"].items():
                P["moves"][n - 1] = P["moves"][n - 1][:2] + (price,)
            P["rebirth_base"] = LAST_BUILD["rebirth_base"]
        if focus_old:
            P["focus_gain"] = LAST_BUILD["focus_gain"]
        if alley_old:
            P["zones"]["alley"] = LAST_BUILD["alley"]

    rows = [
        ("last build: club re-earned each run, alley x1.5, slow meter", (True, True, True), False),
        ("+ venues stay unlocked", (True, True, True), True),
        ("+ lock-in meter fills in 15 HUSSes instead of 31", (True, False, True), True),
        ("+ alley court x%s" % saved["zones"]["alley"], (True, False, False), True),
        ("+ prices re-fitted (this build)", (False, False, False), True),
    ]
    runs = (0, 1, 2, 3, 4, 6)
    print("%-60s %5s  %s" % ("minutes to:", "club", "   ".join("LI %d" % (r + 1) for r in runs)))
    for label, flags, permanent in rows:
        configure(*flags)
        _, events = run_minutes(0, permanent=permanent)
        club = events.get(("venue", "overtime"), 0) / 60
        print("%-60s %5.1f  %s" % (label, club, "   ".join("%4.0f" % run_minutes(r, permanent=permanent)[0] for r in runs)))
    P = saved


def exploits():
    """Strategies that should never beat playing normally."""
    base = {r: run_minutes(r)[0] for r in (0, 1, 3)}
    print("normal play, minutes to LOCK IN (runs 1 / 2 / 4): %.0f / %.0f / %.0f" % (base[0], base[1], base[3]))
    checks = [
        ("never leave the starter party and court", dict(venue_override="party")),
        ("perform at OVERTIME but refill on the street (no zone)", dict(zone_override="town")),
        ("stop tapping once Auto-HUSS exists (no zone bonus)", dict(lazy=True)),
        ("tap twice as fast (9/s, near the server's cap of 12)", dict(taps=9.0)),
    ]
    for label, options in checks:
        times = [run_minutes(r, **options)[0] for r in (0, 1, 3)]
        print("  %-58s %s" % (label, " / ".join(("%.0f" % m) if m < 1e9 else ">480" for m in times)))
    # Rebirth farming: is it ever faster to LOCK IN than to keep going? Power earned per minute at
    # the end of a run against the average of the next one.
    for r in (0, 1, 2, 3):
        minutes, events = run_minutes(r)
        requirement = P["rebirth_base"] * P["rebirth_growth"] ** r
        print("  run %d: %.0f min for %s -> %s/min on average" % (r + 1, minutes, fmt(requirement), fmt(requirement / minutes)))


# ---- SHOW OFF's minimum and Lung Capacity ------------------------------------------------------------
# Before 2026-11-30 a show-off needed 20% of the whole tank ("tank"). Lung Capacity grows the tank
# and nothing else, so every level put the next show-off further away. Now the minimum (and a
# cheer's refill) is taken on the driven tank ("driven", Formulas.derive).

RULES = (("tank", "before"), ("driven", "this build"))
SENSIBLE = dict(buy="cheapest", patience=20)  # HUSSes 20 s for a show at most, buys the cheapest upgrade


def best_show(rebirths=0):
    """The reference player's best show-off by the end of the run after `rebirths` LOCK INs."""
    _, rows, _ = play(hours=8, rebirths=rebirths)
    return max(row["pay"] for row in rows)


def max_on(upgrade, then=None):
    """first= for play(): MAX on one card of the UPGRADES window, then perhaps on another."""
    def press(st):
        buy_max(st, upgrade)
        if then:
            buy_max(st, then)
    return press


def trap():
    """Reproduces the trap, and shows what the rule for SHOW OFF's minimum changes."""
    def need(st, rule, zone):
        s = with_rule(rule, derive, st)
        return s["show_min"] / s["eph"], huss_seconds(s, s["show_min"], zone, 4.5), s

    def levels(lungs_level, capacity_level, rebirths=0):
        st = new_state(rebirths)
        st["up"]["lungs"], st["up"]["capacity"] = lungs_level, capacity_level
        return st

    print("1. What SHOW OFF asks for before it opens: 20% of the tank (before), 20% of the driven tank (this build).")
    print("   HUSSes = the energy of that many plain HUSSes; time = HUSSing from empty on the lonely court, 4.5 taps a second.")
    print("   %-36s %13s %8s   %13s %8s   %13s" % ("Lung Power / Lung Capacity", "before HUSSes", "time", "now HUSSes", "time", "tank HUSSes"))
    groups = [("level with each other", [(0, 0), (10, 10), (20, 20), (30, 30), (49, 49)]),
              ("Lung Capacity ahead", [(10, 15), (10, 20), (10, 30), (0, 10), (0, 20), (0, 30)]),
              ("the lab's `late` and `max` presets", [(160, 150), (250, 250)])]
    for title, pairs in groups:
        print("   " + title)
        for lungs_level, capacity_level in pairs:
            st = levels(lungs_level, capacity_level)
            old, old_seconds, s = need(st, "tank", "court")
            new, new_seconds, _ = need(st, "driven", "court")
            print("     %3d / %-28d %13.0f %8s   %13.0f %8s   %13.0f" % (
                lungs_level, capacity_level, old, clock(old_seconds), new, clock(new_seconds), s["cap"] / s["eph"]))

    print()
    print("2. One press of MAX on Lung Capacity with a reward in hand, every other upgrade at zero.")
    best = best_show(0)
    cases = [
        ("a new player, the RELEASE code (800)", 0, 800.0, "court"),
        ("after LOCK IN 1, day-one reward (1.5 best shows)", 1, 1.5 * best, "alley"),
        ("after LOCK IN 1, the hour's gift (12 best shows)", 1, 12 * best, "alley"),
        ("after LOCK IN 1, back after a night (24 best shows)", 1, 24 * best, "alley"),
    ]
    print("   (best show-off of a first run: %s; after a LOCK IN the club's alley court is open)" % fmt(best))
    print("   %-52s %9s %10s %12s   %14s %10s" % ("", "wallet", "Capacity", "left over", "before: opens", "now: opens"))
    for label, rebirths, wallet, zone in cases:
        st = new_state(rebirths, wallet=wallet)
        bought = buy_max(st, "capacity")
        _, old_seconds, _ = need(st, "tank", zone)
        _, new_seconds, _ = need(st, "driven", zone)
        print("   %-52s %9s %10s %12s   %14s %10s" % (label, fmt(wallet), "0 -> %d" % bought, fmt(st["power"]), clock(old_seconds), clock(new_seconds)))
        lungs_bought = buy_max(st, "lungs")
        _, old_seconds, _ = need(st, "tank", zone)
        _, new_seconds, _ = need(st, "driven", zone)
        print("   %-52s %9s %10s %12s   %14s %10s" % ("   ...then MAX on Lung Power with what is left", "", "LP 0 -> %d" % lungs_bought, fmt(st["power"]), clock(old_seconds), clock(new_seconds)))

    print()
    print("3. A first run buying nothing but Lung Capacity (balls and moves as usual), always a full tank.")
    print("   %8s %10s %10s %12s   %22s %12s" % ("minute", "Capacity", "tank", "fills in", "before: SHOW OFF opens", "now: opens"))
    _, old_rows, _ = with_rule("tank", play, hours=4, buy="capacity_only", stop_at_lockin=False)
    _, new_rows, _ = with_rule("driven", play, hours=4, buy="capacity_only", stop_at_lockin=False)
    marks = [5, 10, 20, 30, 60, 120, 240]
    for old_row, new_row in zip(old_rows, new_rows):
        if marks and old_row["t"] >= marks[0] * 60:
            marks.pop(0)
            print("   %8s %10d %10s %12s   %22s %12s" % (clock(old_row["t"]), old_row["up"]["capacity"], fmt(old_row["cap"]),
                                                   clock(old_row["fill"]), clock(old_row["wait"]), clock(new_row["wait"])))

    print()
    print("4. Getting out again: the same press of MAX, then sensible play (20 s of HUSSing a show at most, the cheapest upgrade first).")
    print("   %-52s %-22s %-22s %s" % ("", "first show-off", "LOCK IN", "normal run"))
    for label, rebirths, wallet, _ in cases:
        cells = []
        for rule, _ in RULES:
            events, _, _ = with_rule(rule, play, hours=12, rebirths=rebirths, wallet=wallet, first=max_on("capacity"), **SENSIBLE)
            cells.append((clock(events["first"]), clock(events["lockin"]) if "lockin" in events else ">12h"))
        normal, _, _ = play(hours=8, rebirths=rebirths)
        print("   %-52s %-22s %-22s %s" % (label, "%s -> %s" % (cells[0][0], cells[1][0]), "%s -> %s" % (cells[0][1], cells[1][1]),
                                        "%s, LOCK IN %s" % (clock(normal["first"]), clock(normal["lockin"]))))
    print("   (before -> this build)")


def cheer_ring(st, venue, players=3, cheer=None):
    """HUSS Power per second for each of `players` who never HUSS: they take turns to show off
    and cheer every show that is not theirs. None if the cheers between two of a player's shows
    do not reach SHOW OFF's minimum. `cheer` overrides one cheer's refill."""
    s = derive(st)
    refill = s["cheer"] if cheer is None else cheer
    spent = min(s["cap"], (players - 1) * refill)
    if spent < s["show_min"]:
        return None
    pay, inspired = show_at(s, spent, venue)
    pay *= (1 + inspired * s["npc_bonus"] * 1.5) / (1 + inspired * s["npc_bonus"])  # the crowd is always re-hyped
    pay *= 1 + P["chain_links"] * P["chain_step"]  # a full chain
    pay *= 1 + (players - 1) * P["cheer_bonus"]
    return pay / (players * P["cheer_cooldown"])  # one show every cheer cooldown, a turn each


def cheers():
    """Cheer loops: players who pass energy round by cheering and never HUSS."""
    print("  cheers: one refills %d%% of the driven tank; SHOW OFF's minimum is %d%% of it, at any levels," % (P["cheer"] * 100, P["show_min"] * 100))
    print("  so one cheer never opens SHOW OFF, and two players cannot feed each other without HUSSing.")
    print("  Three can, before this build and now (found 2026-11-30, not changed by it): HUSS Power per second each")
    print("  %-44s %14s %22s %22s" % ("", "normal play", "ring of 3, before", "ring of 3, this build"))
    for label, rebirths in (("end of run 1", 0), ("end of run 5", 4), ("end of run 7", 6)):
        _, rows, st = play(hours=8, rebirths=rebirths)
        last = rows[-1]
        venue = next(v for v in P["venues"] if v["name"] == last["venue"])
        normal = last["pay"] / (last["fill"] + venue["walk"] + P["move_seconds"][st["move"] - 1])
        heavy = copy.deepcopy(st)
        heavy["power"] = sum(cost("lungs", level) for level in range(heavy["up"]["lungs"]))
        heavy["up"]["lungs"] = 0
        buy_max(heavy, "capacity")
        for name, state in (("the reference's upgrades", st), ("Lung Power's price put into Lung Capacity", heavy)):
            cells = []
            for rule, _ in RULES:
                rate = with_rule(rule, cheer_ring, state, venue)
                cells.append("%s (x%.2f)" % (fmt(rate), rate / normal) if rate else "cannot run")
            print("  %-44s %14s %22s %22s" % ("%s, %s" % (label, name) if state is st else "   " + name, fmt(normal), cells[0], cells[1]))
    # Why the cheer is tied to the same tank as the minimum: with the minimum lowered and the cheer
    # left on the whole tank, two players with Lung Capacity ahead need no HUSSing at all.
    _, _, st = play(hours=8)
    st["up"]["capacity"] += 5
    s = derive(st)
    venue = P["venues"][1]
    untied = cheer_ring(st, venue, players=2, cheer=math.floor(capacity(st["up"]["capacity"]) * P["balls"][st["ball"] - 1][0] * (1 + st["rebirths"])) * P["cheer"])
    tied = cheer_ring(st, venue, players=2)
    print("  If a cheer still refilled %d%% of the whole tank: two players, Lung Capacity five levels ahead, no HUSSing: %s a second each. Tied to the driven tank: %s." % (
        P["cheer"] * 100, fmt(untied) if untied else "cannot run", fmt(tied) if tied else "cannot run"))


def minimum_checks():
    """What the rule for SHOW OFF's minimum must not make better than normal play."""
    print("  SHOW OFF's minimum (this build: 20% of the driven tank), minutes to LOCK IN in runs 1 / 2 / 4:")
    checks = [
        ("show off the moment SHOW OFF opens", dict(fill=0)),
        ("camp on the stage, show off the moment it opens", dict(fill=0, camp=True)),
        ("Lung Capacity first, show off the moment it opens", dict(fill=0, buy="capacity_first")),
        ("Lung Capacity first, HUSS 20 s a show", dict(buy="capacity_first", patience=20)),
        ("Lung Capacity only, HUSS 20 s a show", dict(buy="capacity_only", patience=20)),
    ]
    for label, habits in checks:
        print("  %-58s %s" % (label, minutes_text([play_minutes(r, **habits) for r in (0, 1, 3)])))


def compare_minimum():
    """What the rule for SHOW OFF's minimum changes, player by player."""
    print()
    print("SHOW OFF's minimum: 20% of the tank (before) against 20% of the driven tank (this build)")
    print("%-60s %-18s %s" % ("minutes to LOCK IN, runs 1 / 2 / 4:", "before", "this build"))
    players = [
        ("the reference player (cheapest upgrade, full tank)", dict()),
        ("whatever earns most per HUSS Power spent, full tank", dict(buy="best")),
        ("Lung Capacity first, full tank", dict(buy="capacity_first")),
        ("Lung Capacity first, HUSS 20 s a show", dict(buy="capacity_first", patience=20)),
        ("shows off the moment SHOW OFF opens", dict(fill=0)),
        ("Lung Capacity first, shows off the moment it opens", dict(fill=0, buy="capacity_first")),
    ]
    for label, habits in players:
        cells = [minutes_text([with_rule(rule, play_minutes, r, **habits) for r in (0, 1, 3)]) for rule, _ in RULES]
        print("%-60s %-18s %s" % (label, cells[0], cells[1]))
    print("%-60s %-18s %s" % ("longest wait for SHOW OFF from an empty tank, run 1:", "before", "this build"))
    for label, habits in players[:3] + [("Lung Capacity only, full tank (four hours)", dict(buy="capacity_only", hours=4, stop_at_lockin=False))]:
        cells = []
        for rule, _ in RULES:
            _, rows, _ = with_rule(rule, play, **dict(dict(hours=8), **habits))
            cells.append(clock(max(row["wait"] for row in rows)))
        print("%-60s %-18s %s" % (label, cells[0], cells[1]))
    best = best_show(0)
    print("%-60s %-18s %s" % ("MAX on Lung Capacity with a reward, then sensible play:", "before", "this build"))
    for label, rebirths, wallet in (("a new player with the RELEASE code: first show-off", 0, 800.0),
                                    ("after LOCK IN 1, day-one reward: first show-off", 1, 1.5 * best),
                                    ("after LOCK IN 1, day-one reward: LOCK IN 2", 1, 1.5 * best)):
        cells = []
        for rule, _ in RULES:
            events, _, _ = with_rule(rule, play, hours=12, rebirths=rebirths, wallet=wallet, first=max_on("capacity"), **SENSIBLE)
            key = "lockin" if label.endswith("LOCK IN 2") else "first"
            cells.append(clock(events[key]) if key in events else ">12h")
        print("%-60s %-18s %s" % (label, cells[0], cells[1]))


# ---- Unlock pacing: when each ball and move arrives ---------------------------------------------------
# The reference player ("greedy") is simulate()'s. "casual" is an assumption, not a measurement: slower
# taps, a longer walk, a pause each loop for the payout card and the menus, a fifth of the session
# spent on something else, and saving for a ball or move only when it is two show-offs away. Both
# LOCK IN the moment they can. Not modelled for either (all of it makes real play faster): daily
# rewards, playtime gifts, drills and codes, re-hype, a venue's lock-in boost, other players.
PLAYERS = (("greedy", dict()), ("casual", dict(taps=3.0, walk=1.3, idle=6.0, away=0.2, save=2)))


def chain(habits, runs=9, hours=12):
    """Run after run, each LOCK IN taken the moment it is available. A list of dicts: run, start
    (seconds since first join), events, rows. The last run has no 'lockin' if it took over `hours`."""
    out, total, start = [], 0.0, 0.0
    for r in range(runs):
        events, rows, st = play(hours=hours, rebirths=r, total=total, **habits)
        out.append(dict(run=r + 1, start=start, events=events, rows=rows))
        if "lockin" not in events:
            break
        start += events["lockin"]
        total = st["total"]
    return out


def unlock_marks(run):
    """A run's ball and move purchases in order: [(seconds, kind, n)]."""
    return sorted((v, k[0], k[1]) for k, v in run["events"].items() if isinstance(k, tuple) and k[0] in ("ball", "move"))


def first_unlocks(runs):
    """(kind, n) -> (run number, seconds into that run, seconds since first join)."""
    first = {}
    for run in runs:
        for seconds, kind, n in unlock_marks(run):
            first.setdefault((kind, n), (run["run"], seconds, run["start"] + seconds))
    return first


def set_prices(overrides):
    """ball6=7.5e10 move6=1.4e10 lockin=7.5e10 lockin_growth=10: other prices for this process only."""
    for text in overrides:
        name, value = text.split("=")
        value = float(value)
        if name == "lockin":
            P["rebirth_base"] = value
        elif name == "lockin_growth":
            P["rebirth_growth"] = value
        else:
            kind, n = ("ball", int(name[4:])) if name.startswith("ball") else ("move", int(name[4:]))
            table = P["balls"] if kind == "ball" else P["moves"]
            table[n - 1] = table[n - 1][:-1] + (value,)


def pacing():
    """When each ball and move unlocks: since first join and since each LOCK IN, for both players."""
    names = dict(ball="b", move="m")
    chains = {name: chain(habits) for name, habits in PLAYERS}
    for name, habits in PLAYERS:
        print("== %s%s" % (name, (" (%s)" % ", ".join("%s %s" % kv for kv in habits.items())) if habits else " (the reference player)"))
        print("   %-4s %-9s %-11s %-9s %-11s %s" % ("run", "LOCK IN", "since join", "tank fill", "longest gap", "new this run (minute of the run)"))
        seen = set()
        for run in chains[name]:
            events = run["events"]
            marks = unlock_marks(run)
            new = [(s, kind, n) for s, kind, n in marks if (kind, n) not in seen]
            seen.update((kind, n) for _, kind, n in marks)
            times = [0.0] + [s for s, _, _ in marks] + ([events["lockin"]] if "lockin" in events else [])
            gap = max(times[i + 1] - times[i] for i in range(len(times) - 1)) if len(times) > 1 else 0.0
            lockin = events.get("lockin")
            print("   %-4d %-9s %-11s %-9s %-11s %s" % (
                run["run"], clock(lockin) if lockin else ">12h", clock(run["start"] + lockin) if lockin else "-",
                "%.0fs" % run["rows"][-1]["fill"], clock(gap), "  ".join("%s%d %s" % (names[kind], n, clock(s)) for s, kind, n in new) or "nothing"))
    print("== each ball and move: price, first unlock (run, minute of that run, time since first join)")
    firsts = {name: first_unlocks(chains[name]) for name, _ in PLAYERS}
    print("   %-9s %10s   %-28s %-28s" % ("", "price", "greedy", "casual"))
    items = [("move", n) for n in range(2, len(P["moves"]) + 1)] + [("ball", n) for n in range(2, len(P["balls"]) + 1)]
    for kind, n in items:
        price = (P["balls"] if kind == "ball" else P["moves"])[n - 1][-1]
        cells = []
        for name, _ in PLAYERS:
            got = firsts[name].get((kind, n))
            cells.append("run %d at %s, %s in" % (got[0], clock(got[1]), clock(got[2])) if got else "not within the runs above")
        print("   %-9s %10s   %-28s %-28s" % ("%s %d" % (kind, n), fmt(price), cells[0], cells[1]))
    for name, _ in PLAYERS:
        print("== %s: the minute of each run at which it is bought (everything resets at a LOCK IN)" % name)
        runs = chains[name]
        print("   %-9s %s" % ("", " ".join("%7s" % ("run %d" % run["run"]) for run in runs)))
        for kind, n in items:
            row = []
            for run in runs:
                seconds = run["events"].get((kind, n))
                row.append("%7s" % (clock(seconds) if seconds is not None else "-"))
            print("   %-9s %s" % ("%s %d" % (kind, n), " ".join(row)))
        print("   %-9s %s" % ("LOCK IN", " ".join("%7s" % (clock(run["events"]["lockin"]) if "lockin" in run["events"] else ">12h") for run in runs)))


if __name__ == "__main__":
    # Any mode takes other prices to try (ball6=7.5e10 move6=1.4e10 lockin=8e10), for this run only.
    overrides = [argument for argument in sys.argv[1:] if "=" in argument]
    words = [argument for argument in sys.argv[1:] if "=" not in argument]
    mode = words[0] if words else ""
    set_prices(overrides)
    if overrides:
        print("with other prices: " + " ".join(overrides))
    if mode == "pacing":
        pacing()
        sys.exit(0)
    if mode == "compare":
        compare()
        compare_minimum()
        sys.exit(0)
    if mode == "exploits":
        exploits()
        minimum_checks()
        cheers()
        sys.exit(0)
    if mode == "trap":
        trap()
        sys.exit(0)
    if mode == "tune":
        print("worst timing error: %.1f%%" % (tune() * 100))
        print("balls:", ["%.3g" % nice(b[1]) for b in P["balls"][:6]])
        print("moves:", ["%.3g" % nice(m[2]) for m in P["moves"][:6]])
        print("rebirth_base: %.3g" % nice(P["rebirth_base"]))
        print("club crowd: base %s growth %s" % (P["venues"][1]["base"], P["venues"][1]["growth"]))
    print("== run 1 ==")
    lines, _, _ = simulate()
    print("\n".join(line[:210] for line in lines))
    for r in (1, 2, 3, 4, 6):
        print("== " + summary(r))
