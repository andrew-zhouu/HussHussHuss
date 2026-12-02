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
    python tools/balance_sim.py economy    # the economy PROPOSED on 2026-12-01 (ECONOMY; not in the game)
                                           # against the game today, for three assumed players
    python tools/balance_sim.py economy S  # one section: first meteor balls habits rewards cheers venue
                                           # tail keep lungs camp events; `all` runs every one

Any mode also takes prices to try, for that run only and without changing this file:
    python tools/balance_sim.py pacing ball6=7.5e10 move6=1.4e10 lockin=7.5e10
    python tools/balance_sim.py economy meteor move6=2.4e9 lockin2=4e12   # (economy: on top of the proposal)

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

# The party's thresholdBase (decision 14: 3 if the in-game check of 2026-12-01 passed, else 6) and the LOCK IN
# requirements of runs 1 to 8 (re-fitted on 2026-12-01 for Lung Power x1.10 from the second on; decision 8).
PARTY_BASE = 3
# (fit_time on the ordinary player to the run lengths of ECONOMY.md section 5: 20:36, 25:31, 29:47, 39:05,
# 43:38, 48:54, 56:03; rounded to two digits. The proposal as written had 3.5T, 110T, 980T, 5.3Qa, 28Qa, 140Qa, 840Qa.)
LOCKINS = [6e7, 8.3e12, 3.1e14, 3.9e15, 2.4e16, 1.5e17, 1e18, 8.4e18]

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
    # The economy applied on 2026-12-01 (ECONOMY below, decisions 1 to 8, 10 and 14 of
    # review/progression/ECONOMY.md); the game before it is BEFORE, further down.
    # (multiplier, cost)
    balls=[(1, 0), (2, 86), (4, 440), (8, 1.8e5), (16, 5.5e6), (35, 3.9e9), (80, 1e11), (180, 4e12),
           (420, 2.9e13), (1000, 8.1e14), (2500, 5.3e15), (7000, 2.4e16)],
    # (power, wow, cost)
    moves=[(1, 1, 0), (1.5, 2.5, 170), (2.1, 6, 6.8e4), (3, 15, 1.3e6), (4.2, 40, 1.4e7), (6, 110, 6.8e8),
           (8.5, 300, 9.6e11), (12, 900, 1.6e14)],
    move_seconds=[3.4, 3.8, 4.0, 4.4, 4.8, 5.2, 5.4, 6.2],
    ranks=[0, 150, 3e3, 6e4, 3e6, 9.3e9, 2.2e12, 9.7e13, 8.5e14, 2.2e15, 4.2e17],
    rank_bonus=0.1,
    # Venues, in order. req = all-time HUSS Power to get on the list (kept for good).
    # zone = the training zone you use while playing that venue.
    venues=[
        # walk = seconds from the training zone to the stage and back
        # event = eventMult: the server-wide boost while its whole crowd is locked in (play(events=True))
        dict(name="party", req=0, mult=1, base=PARTY_BASE, growth=1.118, count=42, zone="court", walk=14, event=1.5),
        dict(name="overtime", req=11000, mult=3, base=2.4, growth=1.528, count=54, zone="alley", walk=10, event=2),
    ],
    # A venue's whole crowd converted (PartyService.startVenueEvent): TOWN_EVENT_SECONDS of boost, at most
    # once per TOWN_EVENT_COOLDOWN per venue, WHOLE_TOWN_MULT while every venue is locked in at once.
    event_seconds=60, event_cooldown=240, whole_town_mult=3,
    # Training zones: HUSS Energy multiplier at a full lock-in meter, before the Lock-In Focus
    # upgrade stretches the bonus part. "town" is anywhere that is not a zone (Config.TOWN_HUSS_MULT: the
    # economy of 2026-12-01 proposed a quarter; off, x1, for the launch).
    zones=dict(town=1.0, court=1.5, alley=2.0),
    focus_per_level=0.2,  # each Lock-In Focus level adds this much of the zone's bonus again
    focus_gain=1 / 15,  # lock-in meter gained per manual HUSS (five HUSS-HUSS-HUSSes fill it)
    full_bonus=1.25, town_bonus=2,
    lung_growth=1.10,  # Config.LUNG_POWER_GROWTH: Lung Power multiplies a HUSS by this a level (1.08 before 2026-12-01)
    # HUSS Power to earn in run 1, 2, ... before its LOCK IN (Config.REBIRTH_REQUIREMENTS), then the last one
    # x rebirth_growth a run. rebirth_base is the first one (kept for the older modes).
    rebirth_table=list(LOCKINS), rebirth_base=LOCKINS[0], rebirth_growth=3.0,
    triple_every=3, triple_mult=2,
    # SHOW OFF's minimum and a cheer's refill, as shares of the driven tank (Formulas.derive: the
    # tank, or the tank Lung Capacity would give at the Lung Power level if that is smaller).
    show_min=0.2, cheer=0.15,
    show_min_rule="driven",  # "tank" = the rule before 2026-11-30: shares of the whole tank
    showoff_cooldown=2.5, cheer_cooldown=6, chain_step=0.15, chain_links=5, cheer_bonus=0.04, cheer_max=5, chain_window=25,
    full_fraction=0.995,
    # Rewards (RetentionService): each is a multiple of a best show-off, never less than daily_min.
    # reward_rule "this_run" is the game's since 2026-12-01 (this run's best show-off; before its first, what a
    # full tank would pay); "best_ever" the game's before (the best show-off of any run); "run_best" this run's
    # best; "now" what a full tank would pay right now. reward_flat: the codes' flat amounts are paid.
    reward_rule="this_run", daily_min=20,
    reward_counts=False, reward_flat=False,  # reward_counts: a reward counts towards the LOCK IN requirement (the rule before 2026-12-01)
    # LOCK INs a ball or move asks for before it can be bought (Config: `lockIn` on the ball or move; ShopService)
    gates={("move", 5): 1, ("move", 6): 1, ("ball", 6): 1, ("ball", 7): 1, ("move", 7): 2, ("ball", 8): 2,
           ("ball", 9): 3, ("move", 8): 4, ("ball", 10): 5, ("ball", 11): 6, ("ball", 12): 7},
    passes=set(),  # game passes held: "bigLungs" (Giant Lungs, a tank twice the size) is the one modelled
    daily=[1.5, 2, 3, 4, 6, 8, 15], gifts=[(3, 1), (8, 2), (15, 3), (30, 6), (60, 12)],
    codes=dict(RELEASE=(5, 500), LOCKEDIN=(3, 250), GENKO=(3, 250)),
    welcome_back=24,  # best show-offs after eight hours away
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


def lungs(l): return (1 + 0.25 * l) * P["lung_growth"] ** l
def capacity(l): return P["base_capacity"] * (1 + 0.25 * l) * 1.15 ** l
def auto_rate(l): return 0 if l <= 0 else 0.5 + 0.25 * (l - 1)
def npc_bonus(l): return 0.03 + 0.003 * l
def wow_presence(l): return 1 + 0.12 * l
def conversion(l): return 1 + 0.08 * l
def focus_boost(l): return 1 + P["focus_per_level"] * l
def training_mult(zone, l):
    if zone == "town":
        return P["zones"]["town"]  # flat outside a zone: no meter, no Lock-In Focus stretch (HussService)
    return 1 + (P["zones"][zone] - 1) * focus_boost(l)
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
    cap = math.floor(capacity(up["capacity"]) * g * (2 if "bigLungs" in P["passes"] else 1))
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
    to full (multiplier 1 -> mult) and then stays there. Below x1 (outside a zone) it is flat."""
    if mult < 1:
        return need / mult
    if mult == 1 or taps <= 0:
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
        total = requirement(rebirths - 1)  # at least what the last run needed
    st = dict(up={u: 0 for u in P["upgrades"]}, ball=1, move=1, power=0.0, total=total, run=0.0, rebirths=rebirths)
    t, shows, next_report = 0.0, 0, 60
    lines, events, trace = [], {}, []
    need = requirement(rebirths)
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
            if st["ball"] < len(P["balls"]) and rebirths >= P["gates"].get(("ball", st["ball"] + 1), 0):
                big.append((P["balls"][st["ball"]][1], "ball"))
            if st["move"] < len(P["moves"]) and rebirths >= P["gates"].get(("move", st["move"] + 1), 0):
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
        if st["run"] >= need and "lockin" not in events:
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
    """Seconds of HUSSing, from an empty tank and an empty lock-in meter, to bank `energy`.
    Outside a training zone ("town") a HUSS is worth the flat P["zones"]["town"]: no Lock-In Focus
    stretch and no meter ramp (x1 in the game; a what-if can lower it)."""
    triple = 1 + (P["triple_mult"] - 1) / P["triple_every"]
    if zone == "town":
        return energy / (s["eph"] * (taps * triple + s["auto"])) / P["zones"]["town"]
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


def requirement(rebirths):
    """HUSS Power to earn in the run after `rebirths` LOCK INs before the next LOCK IN. The game's
    formula, or P["rebirth_table"] when a proposal replaces it with a list (geometric after its end)."""
    table = P.get("rebirth_table")
    if table:
        if rebirths < len(table):
            return table[rebirths]
        return table[-1] * P["rebirth_growth"] ** (rebirths - len(table) + 1)
    return P["rebirth_base"] * P["rebirth_growth"] ** rebirths


def new_state(rebirths=0, total=0.0, wallet=0.0, best=0.0):
    if rebirths > 0 and total <= 0:
        total = requirement(rebirths - 1)  # at least what the last run needed
    return dict(up={u: 0 for u in P["upgrades"]}, ball=1, move=1, power=wallet, total=total, run=0.0, rebirths=rebirths,
                best=best, run_best=0.0)


def play(taps=4.5, hours=3.0, rebirths=0, total=0.0, buy="cheapest", fill=1.0, patience=None, idle=0.0, walk=1.0,
         away=0.0, save=6, camp=False, wallet=0.0, first=None, stop_at_lockin=True, max_shows=None, lazy=False,
         sloppy=None, delays=None, claims=None, session=0.0, best=0.0, cheered=0.0, chain=0, cheerers=0,
         split=False, tutorial=False, move=1, events=False):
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
    lazy      stops tapping once Auto-HUSS exists (no manual HUSSes, so no training bonus)
    sloppy    (every, share): every `every`-th show-off is done with only `share` of a tank
    delays    one-time pauses in seconds: start (before the first HUSS: the intro), unlock (each
              ball or move bought: its card), venue (the first show-off at a new venue: finding
              it), lockin (between LOCK IN being available and taking it)
    claims    rewards claimed during the run: [(session seconds, multiple, flat)], each worth
              multiple x a best show-off + flat (RetentionService). Which best show-off is
              P["reward_rule"]: "best_ever" (the game) or "run_best" (this run's).
    session   seconds already played this session when the run starts (for `claims`)
    best      the best show-off before this run (for `claims`)
    cheered   share of each tank that cheering fills instead of HUSSing (other players)
    chain     links of a show-off chain kept up with other players (each adds chain_step)
    cheerers  players cheering each show-off (each adds cheer_bonus)
    move      the move they start the run with (1 in the game: a LOCK IN takes the moves back)
    tutorial  the first payout of a first run buys upgrades whatever is being saved for (the
              tutorial's last step asks for it)
    split     stamp each payout when it lands (after the HUSSing, the walk to the stage and the
              move), with the walk back and the pause after it. False is the reference's
              bookkeeping: the whole loop, then the payout. The totals are the same.
    events    (the habit; the returned `events` below is something else) the server-wide boost of a
              converted venue, for a player alone on a server, in PartyService's order: a show-off that
              converts a venue's whole crowd, when that venue is off its cooldown, starts the venue's
              event three quarters of the way through the move (startVenueEvent); for event_seconds
              from then every payout is multiplied by the best eventMult of the venues locked in (or
              whole_town_mult while every venue is), and the venue's next event can start no sooner
              than event_cooldown after this one began. The show-off that starts an event is priced
              when it starts (stats.powerMult then), so it is not boosted by its own event; one that
              starts inside an event is, at any venue. Rows get `boost`; state gets `venue_events`.
              Not modelled: re-hype (the converted crowd keeps HUSSing), with or without it.
    wallet    HUSS Power in hand before the first HUSS (a reward); first(state) spends it
    events    ('ball', n) / ('move', n) / ('unlock', venue) / ('full', venue) / ('title', n) /
              ('auto', 1) / ('focus', 1) / 'lockin' / 'taken' / 'first' -> seconds
    rows      one dict per show-off: t, shows, venue, cap, eph, spent, pay, inspired, crowd (the
              venue's size), wow, fill (seconds HUSSing for this show), wait (seconds from an empty
              tank until SHOW OFF opens), used (the ball and move it was performed with), and after
              the shopping: up (levels), ball, move, run, power (spendable), total, bought (names)
    """
    venue_events = events  # the habit; `events` is the returned dict from here on
    st = new_state(rebirths, total, wallet, best)
    st["move"] = move
    delays = delays or {}
    locked_until = {v["name"]: -math.inf for v in P["venues"]}  # PartyService venueStates[..].lockedUntil
    cooldown_until = dict(locked_until)  # .cooldownUntil
    if venue_events:
        st["venue_events"] = 0
    t, shows = float(delays.get("start", 0.0)), 0
    events, rows = {}, []
    need = requirement(rebirths)
    pace = 1 / (1 - away)
    pending = sorted(claims or [])
    seen_venues = {P["venues"][0]["name"]} if rebirths == 0 else {v["name"] for v in P["venues"]}
    title = rank_index(st["total"])
    bought = []

    def unlocked(venue):
        return st["total"] >= venue["req"] and st["rebirths"] >= venue.get("lockins", 0)

    def loop(s, venue, share):
        zone = "town" if camp else venue["zone"]
        spent = max(s["cap"] * share, s["show_min"])
        if patience is not None:
            spent = min(spent, max(s["show_min"], energy_after(s, patience, zone, taps)))
        spent = min(spent, s["cap"])
        hussed = spent * (1 - cheered)
        if lazy and s["auto"] > 0:
            husses = hussed / (s["eph"] * s["auto"])
        else:
            husses = huss_seconds(s, hussed, zone, taps)
        if camp:
            return spent, husses, s["move_seconds"] + max(0.0, P["showoff_cooldown"] - husses) + idle
        return spent, husses, venue["walk"] * walk + s["move_seconds"] + idle

    def best_loop(s, share=None):
        share = fill if share is None else share
        best_venue, best_rate = None, -1.0
        for venue in P["venues"]:
            if unlocked(venue):
                spent, husses, rest = loop(s, venue, share)
                rate = show_at(s, spent, venue)[0] / (husses + rest)
                if rate > best_rate:
                    best_venue, best_rate = venue, rate
        return best_venue, best_rate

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
            best_upgrade, best_gain = None, 0.0
            for u in choices:
                price = cost(u, st["up"][u])
                if price <= st["power"]:
                    st["up"][u] += 1
                    gain = (best_loop(derive(st))[1] - before) / price
                    st["up"][u] -= 1
                    if gain > best_gain:
                        best_upgrade, best_gain = u, gain
            return best_upgrade
        options = sorted((cost(u, st["up"][u]), u) for u in choices)
        return options[0][1] if options and st["power"] >= options[0][0] else None

    def spend(pay, whatever=False):
        # The reference's rule for balls and moves: buy the next one when affordable, save up when
        # one is within six shows (`save`), otherwise an upgrade. Returns the seconds its cards took.
        # whatever: buy upgrades even while saving.
        pause = 0.0
        while True:
            big = []
            if st["ball"] < len(P["balls"]) and st["rebirths"] >= P["gates"].get(("ball", st["ball"] + 1), 0):
                big.append((P["balls"][st["ball"]][1], "ball"))
            if st["move"] < len(P["moves"]) and st["rebirths"] >= P["gates"].get(("move", st["move"] + 1), 0):
                big.append((P["moves"][st["move"]][2], "move"))
            big.sort()
            done, saving = False, False
            for price, kind in big:
                if st["power"] >= price:
                    st["power"] -= price
                    st[kind] += 1
                    events[(kind, st[kind])] = t
                    bought.append("%s %d" % (kind, st[kind]))
                    pause += delays.get("unlock", 0.0)
                    done = True
                    break
                if price <= st["power"] + save * pay:
                    saving = True
            if done:
                continue
            if saving and not whatever:
                return pause
            upgrade = pick_upgrade()
            if not upgrade:
                return pause
            st["power"] -= cost(upgrade, st["up"][upgrade])
            st["up"][upgrade] += 1
            if upgrade in ("auto", "focus") and st["up"][upgrade] == 1:
                events.setdefault((upgrade, 1), t)
            bought.append(upgrade)

    def earn(amount, counts=True):
        # counts: whether it counts towards the LOCK IN requirement (show-offs always do)
        nonlocal title
        st["power"] += amount
        st["total"] += amount
        if counts:
            st["run"] += amount
        for other in P["venues"]:
            if (other["req"] > 0 or other.get("lockins", 0) > 0) and unlocked(other):
                events.setdefault(("unlock", other["name"]), t)
        now = rank_index(st["total"])
        if now > title:
            for n in range(title + 1, now + 1):
                events.setdefault(("title", n), t)
            title = now
        if st["run"] >= need and "lockin" not in events:
            events["lockin"] = t

    def server_boost(at):
        # PartyService eventInfo: the best eventMult of the venues locked in at `at`, or WHOLE_TOWN_MULT
        # when every venue is (and there is more than one)
        best_mult, locked = 1, 0
        for other in P["venues"]:
            if at < locked_until[other["name"]]:
                locked += 1
                best_mult = max(best_mult, other.get("event", 1))
        if len(P["venues"]) > 1 and locked >= len(P["venues"]):
            best_mult = max(best_mult, P["whole_town_mult"])
        return best_mult

    def claim_due(pay):
        pause = 0.0
        while pending and pending[0][0] <= session + t:
            _, multiple, flat = pending.pop(0)
            if P["reward_rule"] == "best_ever":
                basis = st["best"]
            elif P["reward_rule"] == "run_best":
                basis = st["run_best"]
            elif P["reward_rule"] == "this_run":
                # This run's best show-off; before the run's first one, what a full tank would have paid as the
                # first reward of the run was claimed (fixed there, so spending one reward does not raise the next).
                if st["run_best"] <= 0 and "run_open" not in st:
                    s_now = derive(st)
                    st["run_open"] = max(show_at(s_now, s_now["cap"], v)[0] for v in P["venues"] if unlocked(v))
                basis = st["run_best"] if st["run_best"] > 0 else st["run_open"]
            else:  # "now": what a full tank would pay at the best venue open to them, right now
                s_now = derive(st)
                basis = max(show_at(s_now, s_now["cap"], v)[0] for v in P["venues"] if unlocked(v))
            earn(math.floor(multiple * max(P["daily_min"], basis)) + (flat if P["reward_flat"] else 0), P["reward_counts"])
            pause += spend(pay)
        return pause

    if first:
        first(st)
    t += claim_due(0.0) * pace
    while t < hours * 3600:
        s = derive(st)
        share = fill
        if sloppy and (shows + 1) % sloppy[0] == 0:
            share = min(fill, sloppy[1])
        venue, _ = best_loop(s, share)
        spent, husses, rest = loop(s, venue, share)
        found = 0.0
        if venue["name"] not in seen_venues:
            seen_venues.add(venue["name"])
            found = delays.get("venue", 0.0)
            rest += found
        wait = huss_seconds(s, min(s["cap"], s["show_min"]), "town" if camp else venue["zone"], taps)
        back = 0.0
        if split and not camp:
            back = venue["walk"] * walk / 2 + idle
            rest -= back
        # when the show-off starts: after the HUSSing, finding a new venue and the walk to its stage
        starts = t + (husses + found + (0.0 if camp else venue["walk"] * walk / 2)) * pace
        t += (husses + rest) * pace
        shows += 1
        used = (st["ball"], st["move"])  # the ball and the move this show-off is performed with
        pay, inspired = show_at(s, spent, venue)
        boost = 1
        if venue_events:
            boost = server_boost(starts)
            pay = math.floor(pay * (1 + chain * P["chain_step"]) * (1 + cheerers * P["cheer_bonus"]) * boost)
            if inspired >= venue["count"] and starts >= cooldown_until[venue["name"]]:
                begins = starts + s["move_seconds"] * 0.75  # "let the show land" (task.delay(duration * 0.75))
                locked_until[venue["name"]] = begins + P["event_seconds"]
                cooldown_until[venue["name"]] = begins + P["event_cooldown"]
                st["venue_events"] += 1
        else:
            pay = math.floor(pay * (1 + chain * P["chain_step"]) * (1 + cheerers * P["cheer_bonus"]))
        st["best"] = max(st["best"], pay)
        st["run_best"] = max(st["run_best"], pay)
        events.setdefault("first", t)
        del bought[:]
        earn(pay)
        if inspired >= venue["count"]:
            events.setdefault(("full", venue["name"]), t)
        pause = spend(pay, tutorial and shows == 1 and rebirths == 0)
        pause += claim_due(pay)
        full = P["full_bonus"] if spent >= s["cap"] * P["full_fraction"] else 1
        rows.append(dict(t=t, shows=shows, venue=venue["name"], cap=s["cap"], eph=s["eph"], spent=spent, pay=pay,
                         inspired=inspired, crowd=venue["count"], wow=spent * s["wow"] * full, fill=husses, wait=wait,
                         up=dict(st["up"]), ball=st["ball"], move=st["move"], used=used,
                         run=st["run"], power=st["power"], total=st["total"], bought=list(bought), boost=boost))
        t += (pause + back) * pace
        if "lockin" in events and "taken" not in events:
            events["taken"] = events["lockin"] + delays.get("lockin", 0.0) * pace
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
        need = requirement(r)
        print("  run %d: %.0f min for %s -> %s/min on average" % (r + 1, minutes, fmt(need), fmt(need / minutes)))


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

    print()
    print("5. FULL SEND still pays. Minutes to LOCK IN in runs 1 / 2 / 4 by how full the tank is when the player walks (this build).")
    print("   %-44s %-18s %s" % ("", "the reference", "Lung Capacity first"))
    for label, share in (("a full tank (FULL SEND)", 1.0), ("nine tenths of a tank (no FULL SEND)", 0.9), ("half a tank", 0.5),
                         ("the moment SHOW OFF opens", 0.0)):
        cells = [minutes_text([play_minutes(r, fill=share, buy=policy) for r in (0, 1, 3)]) for policy in ("cheapest", "capacity_first")]
        print("   %-44s %-18s %s" % (label, cells[0], cells[1]))

    print()
    print("6. The Giant Lungs pass (a tank twice the size; not on sale). Minutes to LOCK IN in runs 1 / 2 / 4, and the longest")
    print("   wait for SHOW OFF from an empty tank in a first run.")
    print("   %-44s %-18s %-18s %-12s %s" % ("", "before, no pass", "before, pass", "now, no pass", "now, pass"))
    rows = [("the reference, full tank", dict()), ("shows off the moment SHOW OFF opens", dict(fill=0)),
            ("HUSSes 20 s a show at most", dict(patience=20))]
    for label, habits in rows:
        cells = []
        for rule, _ in RULES:
            for passes in (set(), {"bigLungs"}):
                P["passes"] = passes
                minutes = minutes_text([with_rule(rule, play_minutes, r, **habits) for r in (0, 1, 3)])
                _, run, _ = with_rule(rule, play, hours=8, **habits)
                cells.append("%s (%s)" % (minutes, clock(max(row["wait"] for row in run))))
        P["passes"] = set()
        print("   %-44s %-18s %-18s %-18s %s" % (label, cells[0], cells[1], cells[2], cells[3]))


def cheer_ring(st, venue, players=3, cheer=None, refill_every=0.0, own_minimum=False, wait=False, taps=4.5, per_show=None):
    """HUSS Power per second for each of `players` who stay on the stage and take turns to show off,
    cheering every show that is not theirs. None if they cannot keep it going.

    Without options (the check of 2026-11-30): they never HUSS, and each shows off with the cheers
    collected since their last turn. `cheer` overrides one cheer's refill.
    refill_every  a player can be refilled by a cheer at most once in this many seconds
    own_minimum   cheers cannot pay SHOW OFF's minimum: each show needs it HUSSed by hand (on the
                  stage, x1) since the last one
    wait          a player may sit out turns to collect more before showing off (the best rate wins)
    per_show      the most cheer refills a player can take between two of their own show-offs (None = no limit)"""
    s = derive(st)
    refill = s["cheer"] if cheer is None else cheer
    cycle = players * P["cheer_cooldown"]  # every player's turn comes round once a cycle
    hussed = s["show_min"] if own_minimum else 0.0
    hussing = huss_seconds(s, hussed, "town", taps) if own_minimum else 0.0
    best = None
    for m in range(1, 31 if wait else 2):
        period = cycle * m
        if hussing + s["move_seconds"] + P["showoff_cooldown"] > period:
            continue
        refills = (players - 1) * m
        if refill_every:
            refills = min(refills, int(period / refill_every + 1e-9))
        if per_show is not None:
            refills = min(refills, per_show)
        spent = min(s["cap"], refills * refill + hussed)
        if spent < s["show_min"] or (own_minimum and spent - refills * refill < s["show_min"] - 1e-9):
            continue
        pay, inspired = show_at(s, spent, venue)
        pay *= (1 + inspired * s["npc_bonus"] * 1.5) / (1 + inspired * s["npc_bonus"])  # the crowd is always re-hyped
        if period / players <= P["chain_window"]:
            pay *= 1 + P["chain_links"] * P["chain_step"]  # a full chain: someone shows off every few seconds
        pay *= 1 + (players - 1) * P["cheer_bonus"]
        rate = pay / period
        best = rate if best is None or rate > best else best
    return best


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
    """ball6=7.5e10 move6=1.4e10 lockin=7.5e10 lockin_growth=10: other prices for this process only.
    Under a requirement table (the `economy` mode's proposal) lockin= is the first run's requirement and
    lockin3= the third's."""
    for text in overrides:
        name, value = text.split("=")
        value = float(value)
        if name == "lockin" or (name.startswith("lockin") and name[6:].isdigit()):
            n = int(name[6:] or 1)
            if P.get("rebirth_table"):
                P["rebirth_table"][n - 1] = value
            elif n == 1:
                P["rebirth_base"] = value
            else:
                raise SystemExit("%s= needs a requirement table (the economy mode's proposal)" % name)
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


# ---- The economy of 2026-12-01 (`economy`) -------------------------------------------------------------
# Proposed on 2026-12-01 (review/progression/ECONOMY.md) and APPLIED the same day: P above is the game as
# applied (the proposal's values, its tiers and rules, Lung Power x1.10 with the requirements from the second
# LOCK IN re-fitted, the party's easier crowd if decision 14 passed). ECONOMY is the proposal AS WRITTEN (its
# base numbers: Lung Power x1.08, a HUSS outside a zone x1, the reward rule of before, the party's
# thresholdBase 6), and BEFORE the game before it; both are overlays that use_economy() puts on P for this
# process only. Aim: a first LOCK IN in eight to ten minutes for the ordinary player below, with the moves
# and balls spread over the runs after it.
ECONOMY = dict(
    balls={2: 86, 3: 440, 4: 1.8e5, 5: 5.5e6, 6: 3.9e9, 7: 1e11, 8: 4e12, 9: 2.9e13, 10: 8.1e14, 11: 5.3e15,
           12: 2.4e16},
    moves={2: 170, 3: 6.8e4, 4: 1.3e6, 5: 1.4e7, 6: 6.8e8, 7: 9.6e11, 8: 1.6e14},
    # HUSS Power to earn in run 1, 2, ... 8 before its LOCK IN (replaces rebirth_base x rebirth_growth^n)
    lockins=[6e7, 3.5e12, 1.1e14, 9.8e14, 5.3e15, 2.8e16, 1.4e17, 8.4e17],
    lockin_growth=3.0,  # every requirement after the table: the one before it x this
    overtime_req=11000,  # OVERTIME's all-time HUSS Power requirement
    party_growth=1.118,  # the party's crowd: each next guest this much harder to impress
    overtime_base=2.4, overtime_growth=1.528,  # the club's crowd
    # LOCK INs a ball or move needs before it can be bought (none in the game)
    gates={("move", 5): 1, ("move", 6): 1, ("ball", 6): 1, ("ball", 7): 1, ("move", 7): 2, ("ball", 8): 2,
           ("ball", 9): 3, ("move", 8): 4, ("ball", 10): 5, ("ball", 11): 6, ("ball", 12): 7},
    ranks=[0, 150, 3e3, 6e4, 3e6, 9.3e9, 2.2e12, 9.7e13, 8.5e14, 2.2e15, 4.2e17],  # title thresholds
    # what the proposal's base numbers assumed of everything else
    lung_growth=1.08, town=1.0, party_base=6,
    rules=dict(reward_rule="best_ever", reward_counts=True, reward_flat=True, daily_min=60),
)
# The game before 2026-12-01 (Config as it was), on the same players.
BEFORE = dict(
    balls={2: 1200, 3: 1.8e6, 4: 2.6e8, 5: 5.7e9, 6: 1.4e11, 7: 6e12, 8: 2.4e14, 9: 9.6e15, 10: 4.2e17, 11: 1.8e19,
           12: 8.4e20},
    moves={2: 420, 3: 2.3e5, 4: 4e7, 5: 1.7e9, 6: 4.8e10, 7: 1.9e12, 8: 8.4e13},
    ranks=[0, 150, 3e3, 6e4, 3e6, 1e8, 3e9, 1e11, 4e12, 1.5e14, 6e15],
    party=dict(base=6, growth=1.52), overtime=dict(req=15000, base=860, growth=1.3),
    rebirth_base=7.5e10, rebirth_growth=10, lung_growth=1.08, town=1.0,
    rules=dict(reward_rule="best_ever", reward_counts=True, reward_flat=True, daily_min=60),
)
# The proposal's rule options (decisions 5 to 7), all applied in P since 2026-12-01; apply_economy(rewards=True,
# camp=True) puts them on the proposal as written.
ECONOMY_RULES = dict(
    # A reward is worth N of this run's best show-off (before the run's first: of what a full tank would pay;
    # claim_due), does not count towards LOCK IN, pays no flat code amounts, and is at least 20.
    rewards=dict(reward_rule="this_run", reward_counts=False, reward_flat=False, daily_min=20),
    # A cheer refills the cheerer at most once between two of their own show-offs: cheer_ring(per_show=1).
    cheers=dict(per_show=1),
    # Stage camping: a HUSS outside a training zone worth a quarter.
    camp=dict(town=0.25),
)
# Three assumed players (assumptions, not measurements):
#   optimized: holds HUSS (5.5 a second), buys whatever adds most HUSS Power per second, no pauses
#   ordinary:  4 taps a second, a walk 15% longer, 4 s a loop on the payout and the menus, a tenth of the time
#              looking around, the cheapest upgrade, every fifth show-off with three quarters of a tank, and a
#              pause for the intro, each unlock card, a new venue and the LOCK IN window
#   casual:    3 taps a second, a walk 30% longer, 7 s a loop, a fifth of the time away, never saves for a ball
#              or move, every third show-off with 60% of a tank, longer pauses
ECONOMY_PLAYERS = (
    ("optimized", dict(taps=5.5, buy="best", save=1, delays=dict(start=3), split=True, tutorial=True)),
    ("ordinary", dict(taps=4.0, walk=1.15, idle=4.0, away=0.10, save=1, sloppy=(5, 0.75),
                      delays=dict(start=10, unlock=3, venue=12, lockin=12), split=True, tutorial=True)),
    ("casual", dict(taps=3.0, walk=1.3, idle=7.0, away=0.20, save=0, sloppy=(3, 0.6),
                    delays=dict(start=20, unlock=5, venue=25, lockin=25), split=True, tutorial=True)),
)
OPTIMIZED, ORDINARY, CASUAL = (habits for _, habits in ECONOMY_PLAYERS)
ECONOMY_FIT = dict(ORDINARY, save=0)  # the player prices are fitted on: ordinary, buying whatever a payout affords
FAR = 1e40
GAME = copy.deepcopy(P)  # the game's tables, to come back to (taken before any command-line override)
ECONOMY_OVERRIDES = []  # name=value from the command line: applied on top of the proposal
ECONOMY_NAMES = dict(now="the game as applied on 2026-12-01 (Config)", proposal="the proposal as written (ECONOMY)",
                     before="the game before 2026-12-01 (BEFORE)")

MOVE_NAMES = ["Basic Crossover", "Spin Cycle", "Ankle Breaker", "Windmill Dunk", "Tornado Handles", "Meteor Dunk",
              "Galaxy Dribble", "ASCENSION"]
BALL_NAMES = ["Worn Rubber", "Street Ball", "Indoor Leather", "Chrome", "Solid Gold", "Inferno", "Frostbite", "Plasma",
              "Galaxy", "Black Hole", "The Sun", "Pure HUSS"]
TITLE_NAMES = ["Benchwarmer", "Rookie", "Hooper", "Locked In", "Dialed", "Certified Bucket", "HIM", "Unguardable",
               "Mythic Husser", "Ascended", "HUSS GOD"]


def restore_game():
    """Puts the game's tables back on P (in place, so every function sees them)."""
    P.clear()
    P.update(copy.deepcopy(GAME))


def venue_named(name):
    return next(v for v in P["venues"] if v["name"] == name)


def apply_economy(rewards=False, camp=False):
    """The game's tables with the proposal as written on top (ECONOMY). rewards / camp also apply those rule options."""
    restore_game()
    for n, price in ECONOMY["balls"].items():
        P["balls"][n - 1] = P["balls"][n - 1][:-1] + (price,)
    for n, price in ECONOMY["moves"].items():
        P["moves"][n - 1] = P["moves"][n - 1][:-1] + (price,)
    P["rebirth_table"] = list(ECONOMY["lockins"])
    P["rebirth_growth"] = ECONOMY["lockin_growth"]
    venue_named("overtime")["req"] = ECONOMY["overtime_req"]
    venue_named("party")["growth"] = ECONOMY["party_growth"]
    venue_named("party")["base"] = ECONOMY["party_base"]
    venue_named("overtime")["base"] = ECONOMY["overtime_base"]
    venue_named("overtime")["growth"] = ECONOMY["overtime_growth"]
    P["gates"] = dict(ECONOMY["gates"])
    P["ranks"] = list(ECONOMY["ranks"])
    P["lung_growth"] = ECONOMY["lung_growth"]
    P["zones"]["town"] = ECONOMY["town"]
    P.update(ECONOMY["rules"])
    if rewards:
        P.update(ECONOMY_RULES["rewards"])
    if camp:
        P["zones"]["town"] = ECONOMY_RULES["camp"]["town"]


def apply_before():
    """The game before 2026-12-01 (BEFORE) on P."""
    restore_game()
    for n, price in BEFORE["balls"].items():
        P["balls"][n - 1] = P["balls"][n - 1][:-1] + (price,)
    for n, price in BEFORE["moves"].items():
        P["moves"][n - 1] = P["moves"][n - 1][:-1] + (price,)
    P["ranks"] = list(BEFORE["ranks"])
    venue_named("party").update(BEFORE["party"])
    venue_named("overtime").update(BEFORE["overtime"])
    P["rebirth_table"] = None
    P["rebirth_base"], P["rebirth_growth"] = BEFORE["rebirth_base"], BEFORE["rebirth_growth"]
    P["gates"] = {}
    P["lung_growth"] = BEFORE["lung_growth"]
    P["zones"]["town"] = BEFORE["town"]
    P.update(BEFORE["rules"])


def use_economy(name):
    """"now" = the game's tables (as applied), with the command line's name=value on top; "proposal" = the
    proposal as written, the same on top; "before" = the game before 2026-12-01."""
    if name == "before":
        apply_before()
        return
    if name == "now":
        restore_game()
    else:
        apply_economy()
    set_prices(ECONOMY_OVERRIDES)


def set_knob(key, value):
    """One of the proposal's values: ("ball", n) / ("move", n) price, ("req", venue), ("lockin", run index),
    ("crowd", venue) growth, ("crowdbase", venue), ("mult", venue), ("gate", kind, n)."""
    kind = key[0]
    if kind in ("ball", "move"):
        table = P["balls"] if kind == "ball" else P["moves"]
        table[key[1] - 1] = table[key[1] - 1][:-1] + (value,)
    elif kind == "req":
        venue_named(key[1])["req"] = value
    elif kind == "lockin":
        table = P.setdefault("rebirth_table", None) or []
        while len(table) <= key[1]:
            table.append(FAR)
        table[key[1]] = value
        P["rebirth_table"] = table
    elif kind == "crowd":
        venue_named(key[1])["growth"] = value
    elif kind == "crowdbase":
        venue_named(key[1])["base"] = value
    elif kind == "mult":
        venue_named(key[1])["mult"] = value
    elif kind == "gate":
        P["gates"][(key[1], key[2])] = value
    else:
        raise KeyError(key)


def get_knob(key):
    kind = key[0]
    if kind in ("ball", "move"):
        return (P["balls"] if kind == "ball" else P["moves"])[key[1] - 1][-1]
    if kind == "req":
        return venue_named(key[1])["req"]
    if kind == "lockin":
        return P["rebirth_table"][key[1]]
    if kind == "crowd":
        return venue_named(key[1])["growth"]
    if kind == "crowdbase":
        return venue_named(key[1])["base"]
    if kind == "mult":
        return venue_named(key[1])["mult"]
    raise KeyError(key)


def knob_event(key):
    if key[0] == "req":
        return ("unlock", key[1])
    if key[0] == "lockin":
        return "lockin"
    return key


def economy_chain(habits, runs=1, hours=8.0, claims_for=None):
    """Runs in a row; each LOCK IN taken when the player gets round to it ('taken'). A list of dicts: run
    (0-based), start (seconds since first join), events, rows, st. claims_for(run index, start, best) -> claims."""
    out, total, start, best = [], 0.0, 0.0, 0.0
    for r in range(runs):
        extra = dict(claims=claims_for(r, start, best)) if claims_for else {}
        events, rows, st = play(hours=hours, rebirths=r, total=total, session=start, best=best, **dict(habits, **extra))
        out.append(dict(run=r, start=start, events=events, rows=rows, st=st))
        if "taken" not in events:
            break
        start += events["taken"]
        total = st["total"]
        best = st["best"]
    return out


def index_of(run, key):
    """1-based payout number at which the event happened in this run (None if it did not)."""
    t = run["events"].get(key)
    if t is None:
        return None
    for row in run["rows"]:
        if row["t"] >= t - 1e-6:
            return row["shows"]
    return None


def fit_index(key, run_index, target, habits, lo=1.0, hi=1e30, iters=40):
    """The largest value of the knob for which its event happens at payout `target` or sooner."""
    event = knob_event(key)
    for _ in range(iters):
        mid = math.sqrt(lo * hi)
        set_knob(key, mid)
        runs = economy_chain(habits, run_index + 1)
        idx = index_of(runs[run_index], event) if len(runs) > run_index else None
        if idx is not None and idx <= target:
            lo = mid
        else:
            hi = mid
    set_knob(key, lo)
    return lo


def fit_time(key, run_index, seconds, habits, lo=1.0, hi=1e40, iters=44):
    """The largest value of the knob for which its event happens `seconds` into that run or sooner."""
    event = knob_event(key)
    for _ in range(iters):
        mid = math.sqrt(lo * hi)
        set_knob(key, mid)
        runs = economy_chain(habits, run_index + 1)
        t = runs[run_index]["events"].get(event) if len(runs) > run_index else None
        if t is not None and t <= seconds:
            lo = mid
        else:
            hi = mid
    set_knob(key, lo)
    return lo


def nice_floor(value, digits=2, down=True):
    """A value cut to `digits` significant digits (rounded instead when down=False). nice() rounds to two."""
    if value <= 0:
        return 0
    scale = 10 ** (math.floor(math.log10(value)) - (digits - 1))
    return (math.floor(value / scale) if down else round(value / scale)) * scale


def economy_marks(run, with_titles=True):
    out = []
    for k, v in run["events"].items():
        if isinstance(k, tuple):
            if k[0] in ("ball", "move"):
                out.append((v, "%s%d" % (k[0][0], k[1])))
            elif k[0] == "unlock":
                out.append((v, k[1].upper()))
            elif k[0] == "full":
                out.append((v, "WHOLE-" + k[1]))
            elif k[0] == "title" and with_titles:
                out.append((v, "T%d" % k[1]))
            elif k[0] in ("auto", "focus"):
                out.append((v, k[0]))
        elif k == "lockin":
            out.append((v, "LOCKIN"))
    return sorted(out)


def economy_line(run, with_titles=True):
    return "  ".join("%s %s" % (name, clock(t)) for t, name in economy_marks(run, with_titles))


def show_rows(run, limit=40):
    """The show-by-show printer: one line per payout of a run."""
    for r in run["rows"][:limit]:
        print("   #%-2d %6s @%-8s ball %d move %d | tank %8s eph %6s | pay %9s insp %2d/%d | fill %4.1fs | run %9s wallet %9s | lv %s | %s" % (
            r["shows"], clock(r["t"]), r["venue"], r["used"][0], r["used"][1], fmt(r["cap"]), fmt(r["eph"]), fmt(r["pay"]), r["inspired"], r["crowd"],
            r["fill"], fmt(r["run"]), fmt(r["power"]), "/".join(str(v) for v in r["up"].values()), ", ".join(x for x in r["bought"] if " " in x)))


def event_label(key):
    if key[0] == "ball":
        return "ball %d %s" % (key[1], BALL_NAMES[key[1] - 1])
    if key[0] == "move":
        return "move %d %s" % (key[1], MOVE_NAMES[key[1] - 1])
    if key[0] == "title":
        return "title %s" % TITLE_NAMES[key[1] - 1]
    if key[0] == "unlock":
        return "OVERTIME opens"
    if key[0] == "full":
        return "whole %s converted" % ("party" if key[1] == "party" else "club")
    if key[0] == "auto":
        return "Auto-HUSS"
    if key[0] == "focus":
        return "Lock-In Focus"
    return str(key)


def timeline(runs, upto=None):
    """[(seconds since join, label)] of everything meaningful, across the runs given."""
    out, seen = [], set()
    for run in runs:
        for key, t in run["events"].items():
            when = run["start"] + t
            if isinstance(key, tuple):
                tag = event_label(key)
                if key[0] in ("ball", "move") and (key in seen):
                    continue  # bought again after a LOCK IN
                if key[0] in ("auto", "focus", "unlock") and key in seen:
                    continue
                seen.add(key)
                out.append((when, tag))
                if key[0] == "move":
                    # first performed at the next payout
                    nxt = next((row for row in run["rows"] if row["t"] > t + 1e-6), None)
                    if nxt:
                        out.append((run["start"] + nxt["t"], "%s first performed" % MOVE_NAMES[key[1] - 1]))
            elif key == "first" and run["run"] == 0:
                out.append((when, "first show-off"))
            elif key == "lockin":
                out.append((when, "LOCK IN %d available" % (run["run"] + 1)))
    out.sort()
    return [x for x in out if upto is None or x[0] <= upto]


def intervals(runs, bounds):
    """Per interval of the session: what the player has and gets."""
    rows = []
    for run in runs:
        for row in run["rows"]:
            rows.append(dict(row, T=run["start"] + row["t"], run_index=run["run"], need=requirement(run["run"])))
    events = timeline(runs)
    for lo, hi in bounds:
        inside = [r for r in rows if lo < r["T"] <= hi]
        before = [r for r in rows if r["T"] <= hi]
        last = before[-1] if before else None
        got = [name for t, name in events if lo < t <= hi]
        nxt = next(((t, name) for t, name in events if t > hi), None)
        print("--- %s to %s" % (clock(lo), clock(hi)))
        if not last:
            print("    (no payout yet)")
            continue
        used = sorted({r["used"][1] for r in inside})
        print("    payouts %d (%s) | moves performed: %s" % (len(inside), ", ".join(fmt(r["pay"]) for r in inside), ", ".join(MOVE_NAMES[m - 1] for m in used) or "-"))
        print("    owns at the end: ball %d of 12 (%s), move %d of 8 (%s) | upgrade levels %s" % (
            last["ball"], BALL_NAMES[last["ball"] - 1], last["move"], MOVE_NAMES[last["move"] - 1], "/".join(str(v) for v in last["up"].values())))
        minutes = max(1e-9, (hi - lo) / 60.0)
        print("    tank %s, a HUSS %s, fills in %.0f s | HUSS Power earned %s (%s a minute) | spendable %s, all-time %s" % (
            fmt(last["cap"]), fmt(last["eph"]), last["fill"], fmt(sum(r["pay"] for r in inside)), fmt(sum(r["pay"] for r in inside) / minutes),
            fmt(last["power"]), fmt(last["total"])))
        print("    LOCK IN %d: %.1f%% of %s | next: %s" % (last["run_index"] + 1, min(100.0, 100.0 * last["run"] / last["need"]), fmt(last["need"]),
                                                    ("%s in %s" % (nxt[1], clock(nxt[0] - hi))) if nxt else "-"))
        print("    in it: %s" % ("; ".join(got) or "nothing new"))


def since_join(runs, key):
    """(seconds since first join, run number) of the first time `key` happened, or (None, None)."""
    for run in runs:
        if key in run["events"]:
            return run["start"] + run["events"][key], run["run"] + 1
    return None, None


def performed_at(runs, key):
    """Seconds since first join of the first payout after a move was bought (it is performed there)."""
    for run in runs:
        if key in run["events"]:
            t = run["events"][key]
            row = next((r for r in run["rows"] if r["t"] > t + 1e-6), None)
            return (run["start"] + row["t"]) if row else None
    return None


def at_text(value):
    t, run = value
    return "%s (run %d)" % (clock(t), run) if t is not None else "never"


def run_lengths(runs, limit, sep=" "):
    return sep.join(clock(r["events"]["lockin"]) if "lockin" in r["events"] else ">%dh" % limit for r in runs)


def economy_compare():
    print("=== A. THE GAME AS APPLIED, THE PROPOSAL AS WRITTEN AND THE GAME BEFORE x THREE PLAYERS (nine runs, 14 h at most each) ===")
    for name in ("now", "proposal", "before"):
        use_economy(name)
        print("--- %s" % ECONOMY_NAMES[name])
        for who, habits in ECONOMY_PLAYERS:
            runs = economy_chain(habits, 9, hours=14)
            first = runs[0]["events"].get("lockin")
            balls_at_first = max(k[1] for k in runs[0]["events"] if isinstance(k, tuple) and k[0] == "ball") if first else None
            moves_at_first = max(k[1] for k in runs[0]["events"] if isinstance(k, tuple) and k[0] == "move") if first else None
            meteor = performed_at(runs, ("move", 6))
            print("  %-10s first LOCK IN %s with ball %s and move %s | Meteor bought %s performed %s | Galaxy %s | ASCENSION %s | ball 9 %s | ball 12 %s" % (
                who, clock(first) if first else ">14h", balls_at_first, moves_at_first, at_text(since_join(runs, ("move", 6))),
                clock(meteor) if meteor else "-", at_text(since_join(runs, ("move", 7))),
                at_text(since_join(runs, ("move", 8))), at_text(since_join(runs, ("ball", 9))), at_text(since_join(runs, ("ball", 12)))))
            print("  %-10s runs: %s" % ("", run_lengths(runs, 14)))
            top = max(k[1] for run in runs for k in run["events"] if isinstance(k, tuple) and k[0] == "ball")
            print("  %-10s last ball reached: ball %d at %s" % ("", top, at_text(since_join(runs, ("ball", top)))))
            if name != "before":
                new, seen = [], set()
                for run in runs:
                    marks = [(t, k) for k, t in run["events"].items() if isinstance(k, tuple) and k[0] in ("ball", "move") and k not in seen]
                    for t, k in sorted(marks):
                        seen.add(k)
                        new.append("%s%d %s (run %d, %s)" % (k[0][0], k[1], clock(run["start"] + t), run["run"] + 1, clock(t)))
                print("  %-10s new: %s" % ("", "; ".join(new)))


def economy_first():
    use_economy("proposal")
    print("=== THE ORDINARY PLAYER'S FIRST TWO RUNS, show-off by show-off (proposal) ===")
    for run in economy_chain(ORDINARY, 2, hours=10):
        print("== %s, run %d (starts %s): %s" % ("ordinary", run["run"] + 1, clock(run["start"]), economy_line(run)))
        show_rows(run, limit=60)
    print()
    print("=== B. THE FIRST TEN MINUTES (intervals), each player (proposal) ===")
    for who, habits in ECONOMY_PLAYERS:
        print("##### %s" % who)
        runs = economy_chain(habits, 2, hours=4)
        intervals(runs, [(0, 30), (30, 120), (120, 180), (180, 300), (300, 480), (480, 600), (600, 1200)])
    print()
    print("=== C. RHYTHM: meaningful events (since join) to the first Meteor Dunk, and gaps (proposal) ===")
    for who, habits in ECONOMY_PLAYERS:
        runs = economy_chain(habits, 2, hours=4)
        events = timeline(runs)
        meteor = next((t for t, n in events if n == "Meteor Dunk first performed"), math.inf)
        shown = [(t, n) for t, n in events if t <= meteor]
        ten = [(t, n) for t, n in events if t <= 600]
        g10 = [ten[i + 1][0] - ten[i][0] for i in range(len(ten) - 1)]
        print("%s: %d events in the first ten minutes (one every %.0f s), longest wait %s" % (
            who, len(ten), 600.0 / max(1, len(ten)), clock(max(g10)) if g10 else "-"))
        print("   " + " | ".join("%s %s" % (clock(t), n) for t, n in shown))
        big = [(t, n) for t, n in shown if any(w in n for w in ("ball", "move", "OVERTIME", "whole", "LOCK IN")) and "performed" not in n]
        gaps = [(big[i + 1][0] - big[i][0], big[i + 1][1]) for i in range(len(big) - 1)]
        print("   big unlocks only, gap before each: " + "; ".join("%s %s" % (clock(g), n) for g, n in gaps))
    use_economy("now")
    for who, habits in ECONOMY_PLAYERS:
        ten = timeline(economy_chain(habits, 1, hours=4), upto=600)
        g10 = [ten[i + 1][0] - ten[i][0] for i in range(len(ten) - 1)]
        print("the game today, %s: %d events in the first ten minutes, longest wait %s" % (who, len(ten), clock(max(g10)) if g10 else "-"))


def economy_meteor():
    print("=== D. METEOR DUNK: three prices (proposal) ===")
    for label, price in (("quick", 1.8e8), ("proposed", None), ("a longer push", 2.4e9)):
        use_economy("proposal")
        if price is not None:
            set_knob(("move", 6), price)
        print("%s: Meteor Dunk %s" % (label, fmt(get_knob(("move", 6)))))
        for who, habits in ECONOMY_PLAYERS:
            runs = economy_chain(habits, 2, hours=4)
            if len(runs) < 2 or ("move", 6) not in runs[1]["events"] or "lockin" not in runs[1]["events"]:
                print("   %-10s Meteor Dunk or LOCK IN 2 not reached within four hours of a run" % who)
                continue
            r1, r2 = runs
            ev = r2["events"]
            first_pay = r2["rows"][0]["t"]
            perf = next(row["t"] for row in r2["rows"] if row["t"] > ev[("move", 6)] + 1e-6)
            print("   %-10s LOCK IN available %s, taken %s | first payout of run 2 +%s | rebuilt (ball 5 again) +%s | Tornado +%s | Meteor bought +%s, performed +%s (%s since join) | LOCK IN 2 +%s" % (
                who, clock(r1["events"]["lockin"]), clock(r1["events"]["taken"]), clock(first_pay), clock(ev[("ball", 5)]),
                clock(ev[("move", 5)]), clock(ev[("move", 6)]), clock(perf), clock(r2["start"] + perf), clock(ev["lockin"])))


def economy_balls():
    print("=== E. BALLS BY THE FIRST LOCK IN: both readings (proposal; the other two re-fitted on the ordinary player) ===")
    for label, setup in (("five owned, the starter included (balls 2-5 bought): the proposal", None),
                         ("four owned, the starter included (ball 5 moves behind the first LOCK IN)", "four"),
                         ("five bought, six owned (ball 6 before the first LOCK IN)", "six")):
        use_economy("proposal")
        if setup == "four":
            P["gates"][("ball", 5)] = 1
            top = fit_index(("lockin", 0), 0, 15, ECONOMY_FIT)
            set_knob(("lockin", 0), nice_floor(top * 0.9))
        elif setup == "six":
            del P["gates"][("ball", 6)]
            top = fit_index(("ball", 6), 0, 16, ECONOMY_FIT)
            set_knob(("ball", 6), nice_floor(top * 0.85))
            top = fit_index(("lockin", 0), 0, 18, ECONOMY_FIT)
            set_knob(("lockin", 0), nice_floor(top * 0.85))
        print("%s: first LOCK IN %s, ball 5 %s, ball 6 %s" % (label, fmt(P["rebirth_table"][0]), fmt(get_knob(("ball", 5))), fmt(get_knob(("ball", 6)))))
        for who, habits in ECONOMY_PLAYERS:
            run = economy_chain(habits, 1, hours=3)[0]
            balls = sorted((k[1], t) for k, t in run["events"].items() if isinstance(k, tuple) and k[0] == "ball")
            print("   %-10s LOCK IN %s | balls %s" % (who, clock(run["events"]["lockin"]) if "lockin" in run["events"] else ">3h",
                                                  "  ".join("%d at %s" % (n, clock(t)) for n, t in balls)))


def economy_habits():
    print("=== F. FIRST LOCK IN SENSITIVITY AND STRATEGIES (proposal; and the game today for the strategies) ===")
    for name in ("proposal", "now"):
        use_economy(name)

        def lockins(habits, n=3, **more):
            return run_lengths(economy_chain(dict(habits, **more), n, hours=10), 10, " / ")

        print("--- %s: normal play, runs 1 / 2 / 3: optimized %s, ordinary %s, casual %s" % (
            "proposal" if name == "proposal" else "the game today", lockins(OPTIMIZED), lockins(ORDINARY), lockins(CASUAL)))
        if name == "proposal":
            for label, more in (("3.5 taps a second", dict(taps=3.5)), ("4.5 taps a second", dict(taps=4.5)), ("holds HUSS (5.5)", dict(taps=5.5)),
                                ("2 s a loop in the menus", dict(idle=2.0)), ("6 s a loop in the menus", dict(idle=6.0)),
                                ("never saves for a ball or move", dict(save=0)), ("saves when three show-offs away", dict(save=3)),
                                ("always a full tank", dict(sloppy=None)), ("every other show-off with half a tank", dict(sloppy=(2, 0.5))),
                                ("no time away", dict(away=0.0)), ("a quarter of the time away", dict(away=0.25)),
                                ("buys Lung Capacity first", dict(buy="capacity_first")), ("buys whatever earns most", dict(buy="best"))):
                run = economy_chain(dict(ORDINARY, **more), 1, hours=3)[0]
                print("   ordinary, %-40s first LOCK IN %s" % (label, clock(run["events"]["lockin"]) if "lockin" in run["events"] else ">3h"))
        for label, base, more in (("ordinary, shows off the moment SHOW OFF opens", ORDINARY, dict(fill=0, sloppy=None)),
                                  ("ordinary, stops tapping once Auto-HUSS exists", ORDINARY, dict(lazy=True)),
                                  ("casual, stops tapping once Auto-HUSS exists", CASUAL, dict(lazy=True)),
                                  ("optimized, camps on the stage, full tank", OPTIMIZED, dict(camp=True)),
                                  ("optimized, camps, shows the moment it opens", OPTIMIZED, dict(camp=True, fill=0)),
                                  ("optimized, twice the taps (11 a second)", OPTIMIZED, dict(taps=11.0)),
                                  ("optimized, Lung Capacity first", OPTIMIZED, dict(buy="capacity_first")),
                                  ("optimized, Lung Capacity only", OPTIMIZED, dict(buy="capacity_only"))):
            print("   %-52s %s" % (label, lockins(base, **more)))
        saved = venue_named("overtime")["req"]
        venue_named("overtime")["req"] = 1e60
        print("   %-52s %s" % ("ordinary, never leaves the party and the court", lockins(ORDINARY)))
        print("   %-52s %s" % ("optimized, never leaves the party and the court", lockins(OPTIMIZED)))
        venue_named("overtime")["req"] = saved
        zones = dict(P["zones"])
        P["zones"]["court"] = P["zones"]["alley"] = 1.0
        print("   %-52s %s" % ("optimized, never trains in a zone", lockins(OPTIMIZED)))
        P["zones"].update(zones)
        for label, share in (("ordinary, nine tenths of a tank (no FULL SEND)", 0.9), ("ordinary, half a tank", 0.5)):
            print("   %-52s %s" % (label, lockins(ORDINARY, fill=share, sloppy=None)))


# Rewards claimed in the `economy rewards` cases: (seconds of the session, multiple of a best show-off, flat amount)
FIRST_SESSION = [(5, 5, 500), (60, 1.5, 0), (180, 1, 0), (360, 5, 0), (480, 2, 0)]  # RELEASE, day one, gift, drill, gift
LATER_REWARDS = dict(start2=[(2, 1.5, 0), (2, 1, 0), (2, 2, 0), (2, 3, 0), (2, 5, 0), (2, 4, 0)],  # a day's daily, gifts and drills at once
                     night3=[(2, 24, 0), (2, 2, 0)])  # welcome back after a night, and the next daily
ON_SCREEN = [(60, 1.5, 0), (180, 1, 0), (360, 5, 0), (480, 2, 0)]  # day one, gift, drill, gift


def reward_claims(kind):
    """claims_for= for economy_chain: which rewards are claimed in which run."""
    def claims_for(run_index, start, best):
        out = []
        if kind in ("first", "all") and run_index == 0:
            out += list(FIRST_SESSION)
        if kind in ("start2", "all") and run_index == 1:
            out += [(start + t, m, f) for t, m, f in LATER_REWARDS["start2"]]
        if kind in ("night3", "all") and run_index == 2:
            out += [(start + t, m, f) for t, m, f in LATER_REWARDS["night3"]]
        if kind in ("day15", "all") and run_index == 1:
            out += [(start + 2, 15, 0), (start + 2, 12, 0)]  # the 7th day's reward and the hour's gift together
        if kind == "day15m15" and run_index == 1:
            out += [(start + 900, 15, 0), (start + 900, 12, 0)]  # the same two, claimed at minute 15 of run 2
        return out
    return claims_for


def economy_rewards():
    print("=== H. REWARDS (ordinary player): the game's rule against the proposed one, on the proposal's prices ===")

    def lockin_text(runs, limit):
        cells = [clock(r["events"]["lockin"]) if "lockin" in r["events"] else ">%dh" % limit for r in runs]
        cells += ["-"] * (3 - len(cells))
        return " / ".join(cells)

    proposed = ECONOMY_RULES["rewards"]
    for label, rule, counts, flat, daily_min in (
            ("(i) the game's rule: best show-off ever, counted towards LOCK IN, flat code amounts, minimum 60", "best_ever", True, True, 60),
            ("(ii) worth N show-offs right now, still counted towards LOCK IN, no flat amounts, minimum 20", "now", True, False, 20),
            ("(iii) worth N show-offs right now, not counted towards LOCK IN, no flat amounts, minimum 20", "now", False, False, 20),
            ("(iv) PROPOSED: worth N of this run's best show-off (before the run's first: of the one a full tank would pay), not counted, no flat amounts, minimum 20",
             proposed["reward_rule"], proposed["reward_counts"], proposed["reward_flat"], proposed["daily_min"]),
            ("(v) as (iv), but counted towards LOCK IN", "this_run", True, False, 20)):
        use_economy("proposal")
        P["reward_rule"], P["reward_counts"], P["reward_flat"], P["daily_min"] = rule, counts, flat, daily_min
        print(label)
        for kind, what in (("none", "no rewards"), ("first", "first session: RELEASE 0:05, day one 1:00, gifts, a drill"),
                           ("start2", "a day's daily, gifts and drills at the start of run 2"),
                           ("day15", "day 7's reward (15) + hour's gift (12), start of run 2"),
                           ("day15m15", "day 7's reward (15) + hour's gift (12), minute 15 of run 2"),
                           ("night3", "back after a night (24) + a daily (2), start of run 3"),
                           ("all", "all of the above except the minute-15 one")):
            runs = economy_chain(ORDINARY, 3, hours=10, claims_for=reward_claims(kind))
            meteor = runs[1]["events"].get(("move", 6)) if len(runs) > 1 else None
            print("   %-60s LOCK INs %s | Meteor %s into run 2" % (what, lockin_text(runs, 10), clock(meteor) if meteor is not None else "-"))
    use_economy("now")  # the game's prices and reward rule (daily_min 60)
    print("the game today, for reference (current prices, the game's reward rule, ordinary player):")
    for kind, what in (("none", "no rewards"), ("start2", "a day's daily, gifts and drills at the start of run 2"), ("night3", "back after a night at the start of run 3")):
        runs = economy_chain(ORDINARY, 3, hours=14, claims_for=reward_claims(kind))
        print("   %-60s LOCK INs %s" % (what, lockin_text(runs, 14)))

    print()
    print("first-session rewards on the proposal's prices: first LOCK IN (and ball 5) of the first run")
    cases = [
        ("no rewards", []),
        ("the rewards on screen (day one 1:00, gift 3:00, drill 6:00, gift 8:00)", ON_SCREEN),
        ("RELEASE typed at 0:05, nothing else", [(5, 5, 500)]),
        ("RELEASE typed at 3:00, nothing else", [(180, 5, 500)]),
        ("RELEASE at 0:05 and the rewards on screen", [(5, 5, 500)] + ON_SCREEN),
        ("all three codes at 0:05 and the rewards on screen", [(5, 5, 500), (5, 3, 250), (5, 3, 250)] + ON_SCREEN),
    ]
    for label, rules in (("the game's rule (best ever, counted, flat amounts, floor 60)", None),
                         ("proposed (this run's best, not counted, no flat amounts, floor 20)", proposed)):
        use_economy("proposal")
        P.update(rules or dict(reward_rule="best_ever", reward_counts=True, reward_flat=True, daily_min=60))
        print(label)
        for what, claims in cases:
            cells = []
            for name, habits in ECONOMY_PLAYERS:
                def claims_for(run_index, start, best, claims=claims):
                    return list(claims) if run_index == 0 else []
                ev = economy_chain(habits, 1, hours=4, claims_for=claims_for)[0]["events"]
                cells.append("%s %s (ball 5 %s)" % (name, clock(ev["lockin"]) if "lockin" in ev else ">4h", clock(ev.get(("ball", 5), 0))))
            print("   %-72s %s" % (what, " | ".join(cells)))


def economy_cheers():
    print("=== I. CHEERS: rings who stay on the stage, HUSS Power per second each against normal play ===")
    print("    rule = a cheer refills the cheerer at most once between two of their own show-offs (per_show=%d); bonus and chain unchanged"
          % ECONOMY_RULES["cheers"]["per_show"])
    for name in ("now", "proposal"):
        use_economy(name)
        print("--- %s" % ECONOMY_NAMES[name])
        for who, habits in (("optimized", OPTIMIZED), ("ordinary", ORDINARY)):
            runs = economy_chain(habits, 5, hours=12)
            for index in (0, 1, 2, 4):
                if index >= len(runs):
                    print("   %-10s end of run %d: run not reached" % (who, index + 1))
                    continue
                run = runs[index]
                st = run["st"]
                s = derive(st)
                venue = venue_named(run["rows"][-1]["venue"])
                taps = habits.get("taps", 4.5)
                loop = huss_seconds(s, s["cap"], venue["zone"], taps) + venue["walk"] * habits.get("walk", 1.0) + s["move_seconds"] + habits.get("idle", 0.0)
                normal = show_at(s, s["cap"], venue)[0] / loop
                cells = ["normal %s/s" % fmt(normal)]
                for rule, opts in (("ring 3 today", dict(players=3)), ("ring 6 today", dict(players=6)),
                                   ("ring 3 rule", dict(players=3, **ECONOMY_RULES["cheers"])), ("ring 6 rule", dict(players=6, **ECONOMY_RULES["cheers"]))):
                    rate = cheer_ring(st, venue, wait=True, taps=taps, **opts)
                    cells.append("%s %s/s x%.2f" % (rule, fmt(rate), rate / normal) if rate else "%s cannot run" % rule)
                print("   %-10s end of run %d (a %.0f s loop): %s" % (who, index + 1, loop, " | ".join(cells)))
    use_economy("proposal")
    print("players who play normally together (full tanks, a chain kept up, cheering each show): LOCK IN of runs 1 / 2 / 3, ordinary, proposal")

    def lockins(n=3, **more):
        return run_lengths(economy_chain(dict(ORDINARY, **more), n, hours=10), 10, " / ")

    print("   %-62s %s" % ("alone", lockins()))
    for players in (2, 3, 6):
        today = 0.15 * (players - 1) if players < 6 else 0.60
        print("   %-62s %s" % ("%d players, today (cheers fill %d%% of each tank)" % (players, round(today * 100)),
                                lockins(cheered=today, chain=5, cheerers=players - 1)))
    for players in (2, 3, 6):
        print("   %-62s %s" % ("%d players, under the rule (cheers fill 15%% of each tank)" % players,
                                lockins(cheered=0.15, chain=5, cheerers=players - 1)))
    print("   %-62s %s" % ("6 players, the chain and the cheer bonus only (no refills)", lockins(cheered=0.0, chain=5, cheerers=5)))


def economy_venue():
    print("=== J. A THIRD VENUE (provisional, not in the proposal): on the list at LOCK IN N, x3 over OVERTIME, a zone of x3, 66 guests ===")
    use_economy("proposal")
    base = economy_chain(ORDINARY, 9, hours=14)
    print("without it: runs %s" % " ".join(clock(r["events"]["lockin"]) for r in base if "lockin" in r["events"]))
    for opens in (4, 5, 7):
        for mult_after in (1.0, None):
            use_economy("proposal")
            P["zones"]["zone3"] = 3.0
            club = venue_named("overtime")
            venue3 = dict(name="venue3", req=0, lockins=opens, mult=9, base=1.0, growth=club["growth"], count=66, zone="zone3", walk=10)
            P["venues"].append(venue3)
            runs = economy_chain(ORDINARY, opens + 1, hours=14)
            first = next(row for row in runs[opens]["rows"] if row["venue"] == "venue3")
            venue3["base"] = float(nice_floor(first["wow"] / venue3["growth"] ** 21.5, 2))
            table = list(P["rebirth_table"])
            if mult_after is None:
                # the factor on every requirement from the venue's run on that keeps that run as long as without it
                target = base[opens]["events"]["lockin"]
                lo, hi = 1.0, 1e6
                for _ in range(30):
                    mid = math.sqrt(lo * hi)
                    P["rebirth_table"] = table[:opens] + [x * mid for x in table[opens:]]
                    run = economy_chain(ORDINARY, opens + 1, hours=14)[opens]
                    if run["events"].get("lockin", 1e9) < target:
                        lo = mid
                    else:
                        hi = mid
                mult_after = lo
            P["rebirth_table"] = table[:opens] + [x * mult_after for x in table[opens:]]
            runs = economy_chain(ORDINARY, 9, hours=14)
            print("opens at LOCK IN %d, requirements from it x%.0f: runs %s" % (opens, mult_after, run_lengths(runs, 14)))


def economy_tail():
    print("=== K. HOW LONG THE MIDDLE AND THE TAIL LAST: requirements from LOCK IN 3 multiplied ===")
    for factor in (1, 3, 10):
        use_economy("proposal")
        table = P["rebirth_table"]
        P["rebirth_table"] = table[:2] + [x * factor for x in table[2:]]
        for key in [("ball", n) for n in range(8, 13)] + [("move", 8)]:
            if P["gates"].get(key, 0) >= 3:
                set_knob(key, get_knob(key) * factor)
        cells = []
        for who, habits in ECONOMY_PLAYERS:
            runs = economy_chain(habits, 9, hours=14)
            cells.append("%s: ASCENSION %s, ball 12 %s, runs %s" % (who, clock(since_join(runs, ("move", 8))[0] or 0), clock(since_join(runs, ("ball", 12))[0] or 0),
                                                                   run_lengths(runs, 14)))
        print("x%d (prices of what those runs bring x%d too):" % (factor, factor))
        for c in cells:
            print("   " + c)


def economy_keep():
    print("=== L. WHAT IF THE MOVES WERE KEPT THROUGH A LOCK IN (ordinary, proposal; nothing re-fitted) ===")
    use_economy("proposal")
    out, total, start, best, move = [], 0.0, 0.0, 0.0, 1
    for r in range(3):
        events, rows, st = play(hours=10, rebirths=r, total=total, session=start, best=best, move=move, **ORDINARY)
        out.append(dict(run=r, start=start, events=events, rows=rows))
        start += events["taken"]
        total, best, move = st["total"], st["best"], st["move"]
    r2 = out[1]
    perf = next(row["t"] for row in r2["rows"] if row["t"] > r2["events"][("move", 6)] + 1e-6)
    print("runs %s | run 2: Tornado %s, Meteor bought %s, performed %s" % (" / ".join(clock(r["events"]["lockin"]) for r in out),
                                                                        clock(r2["events"].get(("move", 5), 0)), clock(r2["events"][("move", 6)]), clock(perf)))


def economy_lungs():
    print("=== M. LUNG POWER GROWING x1.10 / x1.12 A LEVEL INSTEAD OF x1.08 (proposal as written, ordinary, 9 runs, nothing re-fitted) ===")
    print("    (and the game as applied, x1.10 with its requirements re-fitted, and the game before at x1.08, for comparison)")
    for name, f in (("proposal", 1.08), ("proposal", 1.10), ("proposal", 1.12), ("now", None), ("before", None)):
        use_economy(name)
        if f is not None:
            P["lung_growth"] = f
        runs = economy_chain(ORDINARY, 9, hours=14)
        print("x%.2f a level%s:" % (P["lung_growth"], {"proposal": "", "now": ", the game as applied", "before": ", the game before"}[name]))
        print("   runs: %s" % run_lengths(runs, 14))
        print("   tank fill at the end of each run: %s" % " ".join("%.0fs" % r["rows"][-1]["fill"] for r in runs))


def economy_camp():
    print("=== N. STAGE CAMPING (never leaving the stage) ===")
    use_economy("proposal")
    habits = ORDINARY
    taps = habits.get("taps", 4.5)
    town_option = ECONOMY_RULES["camp"]["town"]
    for name in ("proposal", "now"):
        use_economy(name)
        run = economy_chain(habits, 1, hours=3)[0]
        print("(1) %s, ordinary player's first run: one loop in seconds (each includes the player's %.0f s idle a loop)" % (
            "proposal" if name == "proposal" else "the game today", habits.get("idle", 0.0)))
        print("    walking = HUSS in the venue's zone + walk x%.2f + move + idle; camping = HUSS on the stage at the town multiplier + move + idle, at least the %.1f s cooldown" % (
            habits.get("walk", 1.0), P["showoff_cooldown"]))
        for minute in ((1, 3, 5, 7, 9) if name == "proposal" else (1, 3, 5, 10, 20, 40, 60, 80)):
            row = next((r for r in run["rows"] if r["t"] >= minute * 60), None)
            if row is None:
                print("    minute %d: no row" % minute)
                continue
            st = new_state()
            st["up"], st["ball"], st["move"], st["total"] = dict(row["up"]), row["ball"], row["move"], row["total"]
            s = derive(st)
            venue = venue_named(row["venue"])
            walk_huss = huss_seconds(s, s["cap"], venue["zone"], taps)
            walk_loop = walk_huss + venue["walk"] * habits.get("walk", 1.0) + s["move_seconds"] + habits.get("idle", 0.0)
            cells = []
            for town in (1.0, town_option):
                saved_town = P["zones"]["town"]
                P["zones"]["town"] = town
                camp_huss = huss_seconds(s, s["cap"], "town", taps)
                P["zones"]["town"] = saved_town
                camp_loop = camp_huss + s["move_seconds"] + max(0.0, P["showoff_cooldown"] - camp_huss) + habits.get("idle", 0.0)
                cells.append("camping (town x%.2f) %.1f s (HUSS %.1f)" % (town, camp_loop, camp_huss))
            print("    %s (row at %s, @%s, ball %d move %d): walking %.1f s (HUSS %.1f in %s) | %s" % (
                "minute %d" % minute, clock(row["t"]), row["venue"], row["ball"], row["move"], walk_loop, walk_huss, venue["zone"], " | ".join(cells)))

    print("(2) LOCK IN of runs 1 / 2 / 3")
    for name in ("proposal", "now"):
        print("--- %s" % ECONOMY_NAMES[name])
        for who, base in (("optimized", OPTIMIZED), ("ordinary", ORDINARY)):
            for label, more, town in (("normal", dict(), 1.0),
                                      ("camping, full tank, today (town x1)", dict(camp=True), 1.0),
                                      ("camping, full tank, town x%.2f" % town_option, dict(camp=True), town_option),
                                      ("camping, only SHOW OFF's minimum (town x1)", dict(camp=True, fill=0, sloppy=None), 1.0)):
                use_economy(name)
                P["zones"]["town"] = town
                runs = economy_chain(dict(base, **more), 3, hours=10)
                cells = [clock(r["events"]["lockin"]) if "lockin" in r["events"] else ">10h" for r in runs]
                cells += ["-"] * (3 - len(cells))
                print("   %-10s %-46s %s" % (who, label, " / ".join(cells)))


def economy_events():
    print("=== O. A CONVERTED VENUE'S SERVER-WIDE BOOST (play(events=True)), a player alone on a server ===")
    print("    party x%s, OVERTIME x%s for %d s from three quarters into the converting move, once per %d s per venue;" % (
        venue_named("party")["event"], venue_named("overtime")["event"], P["event_seconds"], P["event_cooldown"]))
    print("    the converting show-off itself is not boosted. Nine runs, 14 h at most each; times since first join.")
    for name in ("proposal", "now"):
        print("--- %s" % ECONOMY_NAMES[name])
        for who, habits in ECONOMY_PLAYERS:
            for label, more in (("without", dict()), ("with the boost", dict(events=True))):
                use_economy(name)
                runs = economy_chain(dict(habits, **more), 9, hours=14)
                first = runs[0]["events"].get("lockin")
                meteor = performed_at(runs, ("move", 6))
                shows = sum(len(r["rows"]) for r in runs)
                boosted = sum(1 for r in runs for row in r["rows"] if row["boost"] > 1)
                started = sum(r["st"].get("venue_events", 0) for r in runs)
                print("  %-10s %-15s first LOCK IN %s | Meteor performed %s | ASCENSION %s | runs %s" % (
                    who, label, clock(first) if first else ">14h", clock(meteor) if meteor else "-",
                    at_text(since_join(runs, ("move", 8))), run_lengths(runs, 14)))
                if more:
                    print("  %-10s %-15s events started %d, show-offs boosted %d of %d" % ("", "", started, boosted, shows))


ECONOMY_SECTIONS = dict(compare=economy_compare, first=economy_first, meteor=economy_meteor, balls=economy_balls,
                        habits=economy_habits, rewards=economy_rewards, cheers=economy_cheers, venue=economy_venue,
                        tail=economy_tail, keep=economy_keep, lungs=economy_lungs, camp=economy_camp, events=economy_events)


def economy(section=""):
    """The economy of 2026-12-01 as applied (P), against the proposal as written (ECONOMY) and the game before it,
    for the three assumed players. P is the game's again afterwards."""
    print("ECONOMY: proposed and applied on 2026-12-01; 'now' is the game as applied (Config), 'proposal' the proposal as written.")
    if ECONOMY_OVERRIDES:
        print("on top of the game and the proposal: " + " ".join(ECONOMY_OVERRIDES))
    names = list(ECONOMY_SECTIONS) if section == "all" else [section or "compare"]
    try:
        for i, name in enumerate(names):
            if name not in ECONOMY_SECTIONS:
                raise SystemExit("economy sections: %s, all" % ", ".join(ECONOMY_SECTIONS))
            if i:
                print()
            ECONOMY_SECTIONS[name]()
    finally:
        restore_game()


if __name__ == "__main__":
    # Any mode takes other prices to try (ball6=7.5e10 move6=1.4e10 lockin=8e10), for this run only.
    overrides = [argument for argument in sys.argv[1:] if "=" in argument]
    words = [argument for argument in sys.argv[1:] if "=" not in argument]
    mode = words[0] if words else ""
    if mode == "economy":
        ECONOMY_OVERRIDES[:] = overrides  # on top of the proposal, not the game's tables
        economy(words[1] if len(words) > 1 else "")
        sys.exit(0)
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
