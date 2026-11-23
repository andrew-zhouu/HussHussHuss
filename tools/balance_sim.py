"""Offline pacing simulator for HUSS HUSS HUSS Simulator.

Mirrors ReplicatedStorage/Shared/Config.luau + Formulas.luau so the economy can be tuned in
seconds instead of Studio round trips. Keep the numbers below in sync with the game.
The in-engine cross-check (real formulas) is:  node tools/devlink.js send server sim

    python tools/balance_sim.py          # timeline for run 1, then summaries for later runs
    python tools/balance_sim.py tune     # re-fit prices, the rebirth requirement and the club's
                                         # crowd to TARGET, and print the numbers to copy over

Simulated player: taps 4.5x/s, needs 15 s per loop to walk to the stage, perform and walk back to
a training spot, always shows off with a full tank at the best venue they are allowed into, buys
the next ball/move as soon as they can (saving up when one is within six shows) and otherwise the
cheapest upgrade.
"""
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
    balls=[(1, 0), (2, 1200), (4, 1.1e6), (8, 1.8e8), (16, 4.5e9), (35, 1.4e11), (80, 6e12), (180, 2.4e14),
           (420, 9.6e15), (1000, 4.2e17), (2500, 1.8e19), (7000, 8.4e20)],
    # (power, wow, cost)
    moves=[(1, 1, 0), (1.5, 2.5, 420), (2.1, 6, 1.3e5), (3, 15, 2.8e7), (4.2, 40, 1.2e9), (6, 110, 4.8e10),
           (8.5, 300, 1.9e12), (12, 900, 8.4e13)],
    ranks=[0, 150, 3e3, 6e4, 3e6, 1e8, 3e9, 1e11, 4e12, 1.5e14, 6e15],
    rank_bonus=0.1,
    # Venues, in order. req = HUSS Power earned this run to perform there.
    venues=[
        dict(name="party", req=0, mult=1, base=6, growth=1.52, count=42),
        dict(name="overtime", req=15000, mult=3, base=860, growth=1.3, count=54),
    ],
    full_bonus=1.25, town_bonus=2,
    rebirth_base=5.5e10, rebirth_growth=10,
    triple_every=3, triple_mult=2,
)

# Target minute marks for a first run (used by `tune`).
TARGET = {("move", 2): 2.2, ("ball", 2): 4.5, ("move", 3): 9, ("ball", 3): 12.5, ("move", 4): 18,
          ("ball", 4): 25, ("move", 5): 33, ("ball", 5): 41, "lockin": 48}
# The club's crowd: how many you reach on your first night there, and when a first run can
# convert all of them (minutes).
CLUB_FIRST_NIGHT = 7
CLUB_FULL_HOUSE = 45.5


def lungs(l): return (1 + 0.25 * l) * 1.08 ** l
def capacity(l): return P["base_capacity"] * (1 + 0.25 * l) * 1.15 ** l
def auto_rate(l): return 0 if l <= 0 else 0.5 + 0.25 * (l - 1)
def npc_bonus(l): return 0.03 + 0.003 * l
def wow_presence(l): return 1 + 0.12 * l
def conversion(l): return 1 + 0.08 * l
def focus_max(l): return 1.5 + 0.1 * l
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
        focus=focus_max(up["focus"]),
        move=move[0],
        power_mult=1 + (rank_index(st["total"]) - 1) * P["rank_bonus"],
    )


def best_venue(run_power):
    best = P["venues"][0]
    for venue in P["venues"]:
        if run_power >= venue["req"]:
            best = venue
    return best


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


def simulate(taps=4.5, overhead=15.0, hours=3.0, rebirths=0, stop_at_lockin=True):
    """Returns (lines, events, trace).

    events maps ('ball', n) / ('move', n) / ('venue', name) / ('full', name) / 'lockin' -> seconds.
    trace is a list of (seconds, wow of a full show-off) for fitting crowds.
    """
    st = dict(up={u: 0 for u in P["upgrades"]}, ball=1, move=1, power=0.0, total=0.0, run=0.0, rebirths=rebirths)
    t, shows, next_report = 0.0, 0, 60
    lines, events, trace = [], {}, []
    requirement = P["rebirth_base"] * P["rebirth_growth"] ** rebirths
    triple = 1 + (P["triple_mult"] - 1) / P["triple_every"]
    venue = P["venues"][0]

    def log(message):
        lines.append("%8s  %s" % (clock(t), message))

    def fill_time(s):
        return s["cap"] / (s["eph"] * (1 + 0.85 * (s["focus"] - 1)) * (taps * triple + s["auto"]))

    while t < hours * 3600:
        s = derive(st)
        t += fill_time(s) + overhead
        shows += 1
        pay, inspired = show(s, s["cap"], venue)
        trace.append((t, wow_of(s, s["cap"])))
        st["power"] += pay
        st["total"] += pay
        st["run"] += pay
        if shows == 1:
            log("first show: +%s, inspired %d, fill %.0fs" % (fmt(pay), inspired, fill_time(s)))
        if inspired >= venue["count"] and ("full", venue["name"]) not in events:
            events[("full", venue["name"])] = t
            log("WHOLE %s LOCKED IN (%d/%d)" % (venue["name"].upper(), inspired, venue["count"]))
        new_venue = best_venue(st["run"])
        if new_venue is not venue:
            venue = new_venue
            events[("venue", venue["name"])] = t
            _, first = show(s, s["cap"], venue)
            log("VENUE %s (x%s)  first night there: %d/%d inspired" % (venue["name"].upper(), venue["mult"], first, venue["count"]))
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
            pay, inspired = show(s, s["cap"], venue)
            log("show %3d @%-8s | cap %8s | eph %7s | pay %8s | insp %2d/%d | fill %3.0fs | run %8s | rank %2d | lv %s" % (
                shows, venue["name"], fmt(s["cap"]), fmt(s["eph"]), fmt(pay), inspired, venue["count"], fill_time(s), fmt(st["run"]),
                rank_index(st["total"]), "/".join(str(v) for v in st["up"].values())))
            next_report = t + (60 if t < 600 else (300 if t < 3600 else 900))
        if st["run"] >= requirement and "lockin" not in events:
            events["lockin"] = t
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


if __name__ == "__main__":
    if len(sys.argv) > 1 and sys.argv[1] == "tune":
        print("worst timing error: %.1f%%" % (tune() * 100))
        print("balls:", ["%.3g" % nice(b[1]) for b in P["balls"][:6]])
        print("moves:", ["%.3g" % nice(m[2]) for m in P["moves"][:6]])
        print("rebirth_base: %.3g" % nice(P["rebirth_base"]))
        print("club crowd: base %s growth %s" % (P["venues"][1]["base"], P["venues"][1]["growth"]))
    print("== run 1 ==")
    lines, _, _ = simulate()
    print("\n".join(line[:190] for line in lines))
    for r in (1, 2, 4):
        lines, events, _ = simulate(hours=5, rebirths=r)
        bought = ", ".join("%s%s@%dm" % (k[0][0], k[1], v // 60) for k, v in sorted(((k, v) for k, v in events.items() if k != "lockin"), key=lambda kv: kv[1]))
        print("== run %d (after %d LOCK INs): next LOCK IN at %s min | %s" % (r + 1, r, ("%.0f" % (events["lockin"] / 60)) if "lockin" in events else ">300", bought))
