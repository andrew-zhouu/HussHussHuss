"""Offline pacing simulator for HUSS HUSS HUSS Simulator.

Mirrors ReplicatedStorage/Shared/Config.luau + Formulas.luau so the economy can be tuned in
seconds instead of Studio round trips. Keep the numbers below in sync with the game.
The in-engine cross-check (real formulas) is:  node tools/devlink.js send server sim

    python tools/balance_sim.py          # timeline for run 1, then summaries for later runs
    python tools/balance_sim.py tune     # re-fit ball/move prices + rebirth requirement to TARGET

Simulated player: taps 4.5x/s, needs 15 s per loop to walk over, perform and walk back, always
shows off with a full tank, buys the next ball/move as soon as it can (saving up when one is
within six shows) and otherwise the cheapest upgrade.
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
    balls=[(1, 0), (2, 2500), (4, 2.4e5), (8, 1.7e7), (16, 3.7e8), (35, 1.2e10), (80, 5e11), (180, 2e13),
           (420, 8e14), (1000, 3.5e16), (2500, 1.5e18), (7000, 7e19)],
    # (power, wow, cost)
    moves=[(1, 1, 0), (1.5, 2.5, 450), (2.1, 6, 3.5e4), (3, 15, 3.3e6), (4.2, 40, 1.05e8), (6, 110, 4e9),
           (8.5, 300, 1.6e11), (12, 900, 7e12)],
    ranks=[0, 150, 3e3, 6e4, 1.2e6, 2.5e7, 6e8, 1.5e10, 4e11, 1e13, 4e14],
    rank_bonus=0.1,
    npc_base=6, npc_growth=1.52, npc_count=42,
    full_bonus=1.25, town_bonus=2,
    rebirth_base=6e9, rebirth_growth=10,
    triple_every=3, triple_mult=2,
)

# Target minute marks for a first run (used by `tune`).
TARGET = {("move", 2): 2.2, ("ball", 2): 4.5, ("move", 3): 8, ("ball", 3): 12, ("move", 4): 18,
          ("ball", 4): 25, ("move", 5): 33, ("ball", 5): 41, "lockin": 48}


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


def show(s, spent):
    wow = spent * s["wow"] * P["full_bonus"]
    inspired = 0
    if wow >= P["npc_base"]:
        inspired = min(P["npc_count"], int(math.log(wow / P["npc_base"]) / math.log(P["npc_growth"]) + 1e-9) + 1)
    crowd = 1 + inspired * s["npc_bonus"]
    town = P["town_bonus"] if inspired >= P["npc_count"] else 1
    return math.floor(spent * s["conv"] * s["move"] * crowd * P["full_bonus"] * s["power_mult"] * town), inspired


def fmt(n):
    for suffix, value in (("Qi", 1e18), ("Qa", 1e15), ("T", 1e12), ("B", 1e9), ("M", 1e6), ("K", 1e3)):
        if n >= value:
            return "%.2f%s" % (n / value, suffix)
    return "%d" % n


def clock(t):
    return "%d:%02d" % (t // 60, t % 60) if t < 3600 else "%dh%02dm" % (t // 3600, (t % 3600) // 60)


def simulate(taps=4.5, overhead=15.0, hours=3.0, rebirths=0):
    """Returns (lines, events) where events maps ('ball', n) / ('move', n) / 'lockin' -> seconds."""
    st = dict(up={u: 0 for u in P["upgrades"]}, ball=1, move=1, power=0.0, total=0.0, run=0.0, rebirths=rebirths)
    t, shows, next_report = 0.0, 0, 60
    lines, events = [], {}
    requirement = P["rebirth_base"] * P["rebirth_growth"] ** rebirths
    triple = 1 + (P["triple_mult"] - 1) / P["triple_every"]

    def log(message):
        lines.append("%8s  %s" % (clock(t), message))

    def fill_time(s):
        return s["cap"] / (s["eph"] * (1 + 0.85 * (s["focus"] - 1)) * (taps * triple + s["auto"]))

    while t < hours * 3600:
        s = derive(st)
        t += fill_time(s) + overhead
        shows += 1
        pay, inspired = show(s, s["cap"])
        st["power"] += pay
        st["total"] += pay
        st["run"] += pay
        if shows == 1:
            log("first show: +%s, inspired %d, fill %.0fs" % (fmt(pay), inspired, fill_time(s)))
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
            pay, inspired = show(s, s["cap"])
            log("show %3d | cap %8s | eph %7s | pay %8s | insp %2d | fill %3.0fs | total %8s | rank %2d | lv %s" % (
                shows, fmt(s["cap"]), fmt(s["eph"]), fmt(pay), inspired, fill_time(s), fmt(st["total"]),
                rank_index(st["total"]), "/".join(str(v) for v in st["up"].values())))
            next_report = t + (60 if t < 600 else (300 if t < 3600 else 900))
        if st["run"] >= requirement:
            events["lockin"] = t
            log("LOCK IN available after %d show-offs" % shows)
            break
    return lines, events


def tune(iterations=40):
    """Nudges ball/move prices and the rebirth requirement until run 1 hits TARGET."""
    worst = 1.0
    for _ in range(iterations):
        _, events = simulate(hours=3)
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
        if worst < 0.05:
            break
    return worst


if __name__ == "__main__":
    if len(sys.argv) > 1 and sys.argv[1] == "tune":
        print("worst timing error: %.1f%%" % (tune() * 100))
        print("balls:", ["%.3g" % b[1] for b in P["balls"][:5]])
        print("moves:", ["%.3g" % m[2] for m in P["moves"][:5]])
        print("rebirth_base: %.3g" % P["rebirth_base"])
    print("== run 1 ==")
    lines, _ = simulate()
    print("\n".join(line[:170] for line in lines))
    for r in (1, 2, 4):
        lines, events = simulate(hours=5, rebirths=r)
        bought = ", ".join("%s%d@%dm" % (k[0][0], k[1], v // 60) for k, v in sorted(((k, v) for k, v in events.items() if k != "lockin"), key=lambda kv: kv[1]))
        print("== run %d (after %d LOCK INs): next LOCK IN at %s min | %s" % (r + 1, r, ("%.0f" % (events["lockin"] / 60)) if "lockin" in events else ">300", bought))
