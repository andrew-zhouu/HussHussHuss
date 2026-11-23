"""Offline pacing simulator for HUSS HUSS HUSS Simulator.

Mirrors ReplicatedStorage/Shared/Config.luau + Formulas.luau so the economy can be tuned in
seconds instead of Studio round trips. Keep the numbers below in sync with the game.
The in-engine cross-check (real formulas) is:  node tools/devlink.js send server sim [rebirths]

    python tools/balance_sim.py            # timeline for run 1, then summaries for later runs
    python tools/balance_sim.py tune       # re-fit prices, the rebirth requirement and the club's
                                           # crowd to TARGET, and print the numbers to copy over
    python tools/balance_sim.py compare    # what permanent unlocks and zone bonuses change, run by run
    python tools/balance_sim.py exploits   # degenerate strategies that must NOT beat normal play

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
    return dict(
        eph=lungs(up["lungs"]) * g,
        cap=math.floor(capacity(up["capacity"]) * g),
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


if __name__ == "__main__":
    mode = sys.argv[1] if len(sys.argv) > 1 else ""
    if mode == "compare":
        compare()
        sys.exit(0)
    if mode == "exploits":
        exploits()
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
