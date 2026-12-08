#!/usr/bin/env python3
"""
Crash — CORE v3 balance simulation (game-design agent, 01.11.2026).
Throwaway model, NOT game code. Every number here = [Предложение] until Daniil approves.
Mirrors docs/GDD-core-v3.md and docs/balance/balance-v3.md (same constant names).

Model
  * Zones open by RARITY GATES: gate tier = vehicle rarity tier + mutation bonus + Drill (rebirth).
  * Inside the allowed zone, SPEED (rarity x level x mutation x profile) sets depth-in-zone f
    and therefore money; upgrades only move you deeper inside the zone.
  * Run money = RUN_BASE x ZONE_MULT[zone] x (0.7 + 0.6 f) x (speed/55)^0.5 x profile x mult.
  * Garage: vehicles on slots earn INCOME_PS[tier] x mutation x star x mult per second.
    Cases occupy a slot while unpacking (shared slots).
  * Cases have mixed odds: own tier, +1, +2 (never lower).

Strategies compared (same run behaviour, same upgrades/rebirth rule):
  save  — buys ONLY the next-tier case, saves for it otherwise;
  spam  — buys the best affordable case whenever cash and a slot allow (never saves);
  mixed — buys the next-tier case when affordable; buys a current-tier case only if it pays
          back (garage income) before the next-tier case would be affordable, and the garage
          still has a slot it would improve; otherwise saves.

Run:  python3 sim_core_v3.py          (stdlib only, ~1 min)
Writes next to itself: pacing_v3.md, pacing_v3.csv, strategies_v3.csv, odds_check_v3.csv
"""
import csv, os, random, statistics

# ------------------------------------------------------------------ CONFIG (copy to Balance)
RAR   = ["Common", "Uncommon", "Rare", "Epic", "Legendary", "Mythic"]
CASES = ["Junk Crate", "Toolbox", "Garage Vault", "Nitro Engine", "Crystal Core", "Dragon Egg"]
ZONES = ["Junkyard", "Forest", "Old Mine", "Ice Caves", "Crystal Caves", "Lost City", "Magma", "Core"]

ZONE_MULT  = [1, 2.2, 5, 11, 25, 55, 120, 260]     # money multiplier of the zone
BASE_SPEED = [55, 72, 93, 121, 157, 204]           # launch speed Lv1, studs/s
RUN_BASE   = 150                                   # $ per run: Common Lv1, top of Junkyard, no bonuses
CYCLE_S    = [30, 35, 40, 45, 50, 55, 60, 65]      # seconds per run cycle by deepest zone of the run

CASE_PRICE = [500, 1200, 6000, 35000, 200000, 1500000]
UNPACK_S   = [30, 60, 300, 900, 2700, 5400]
FIRST_CASE_UNPACK_S = 10
CASE_REQ_REBIRTH = [0, 0, 0, 0, 1, 3]
# own / +1 tier / +2 tier  (never lower than own)
CASE_ODDS = [(0.78, 0.17, 0.05), (0.91, 0.07, 0.02), (0.94, 0.05, 0.01),
             (0.96, 0.03, 0.01), (0.97, 0.03, 0.0), (1.0, 0.0, 0.0)]
# LUCKY bar (pity, contracts §25): after PITY_N[t]-1 opens of case t without a rarity upgrade,
# the next open is guaranteed +1 tier. Dragon Egg (top coin case): guaranteed Gold-or-better mutation.
# The bar resets on ANY result better than the case: higher rarity or a gate mutation (Gold/Neon/Rainbow).
PITY_N     = [8, 12, 15, 20, 25, 20]
PITY_ON    = True
VEH_WEIGHTS = [30, 25, 20, 13, 8, 4]               # 6 vehicles inside a case, last = Star

MUT_CHANCE = [("Rainbow", 0.005), ("Neon", 0.02), ("Gold", 0.05)]
MUT_GATE   = {"None": 0, "Gold": 1, "Neon": 1, "Rainbow": 2}
MUT_SPEED  = {"None": 1.0, "Gold": 1.05, "Neon": 1.10, "Rainbow": 1.20}
MUT_INCOME = {"None": 1, "Gold": 2, "Neon": 3, "Rainbow": 5}

PROFILES   = ["Allrounder", "Speedster", "Tank", "Bouncer", "Pinata", "Star"]
PROF_SPEED = {"Allrounder": 1.0, "Speedster": 1.04, "Tank": 0.96, "Bouncer": 1.0, "Pinata": 1.0, "Star": 1.04}
PROF_MONEY = {"Allrounder": 1.0, "Speedster": 0.97, "Tank": 1.05, "Bouncer": 1.08, "Pinata": 1.08, "Star": 1.20}
STAR_INCOME = 1.5

INCOME_PS  = [2, 3, 6, 12, 32, 100]             # garage $/s per vehicle by rarity
OFFLINE_RATE, OFFLINE_CAP_H = 0.25, 8

UP_MAX, UP_STEP, UP_GROWTH = 10, 0.022, 1.45       # Lv10 = +19.8% speed
UP_BASE = [8, 20, 80, 400, 2400, 16000]            # cost Lv1->2; total Lv1->10 = UP_BASE x 60.7

START_SLOTS, MAX_SLOTS = 6, 12
SLOT_PRICE = [3000, 10000, 40000, 150000, 600000, 2500000]

REB_REQ_ZONE = 3                                   # index: Ice Caves reached once
REB_COST   = [1.5e5, 6e5, 3e6, 2e7, 1.2e8, 6e8, 2.5e9, 8e9, 2.5e10, 8e10, 2.5e11, 8e11]
REB_MONEY  = 0.5                                   # +50% money per rebirth (additive)
DRILL      = {6: 1, 12: 2}                         # rebirth count -> +gate tiers

INDEX_PER_VEH, INDEX_PER_SET = 0.02, 0.10
SELL_FRAC, INVENTORY_MAX = 0.2, 40

MIXED_HORIZON = 6     # mixed player counts ~3 stages of slot life when judging payback
SIM_CAP_S = 60 * 3600
SEEDS = 60
SCHEDULES = {"45 min/day": 45, "2 h/day": 120}

# ------------------------------------------------------------------ MODEL
def drill(R): return max([v for k, v in DRILL.items() if R >= k] or [0])
def up_cost(t, lvl): return UP_BASE[t] * UP_GROWTH ** (lvl - 1)

class Veh:
    __slots__ = ("t", "i", "mut", "lvl")
    def __init__(s, t, i, mut="None"): s.t, s.i, s.mut, s.lvl = t, i, mut, 1
    @property
    def prof(s): return PROFILES[s.i]

def band(z):
    t = min(z, 5)
    lo = BASE_SPEED[t] * 0.96
    hi = BASE_SPEED[t] * 1.04 * (1 + UP_STEP * (UP_MAX - 1)) * 1.10
    return lo, hi

class Player:
    def __init__(s, rng, strat):
        s.rng, s.strat = rng, strat
        s.cash = 0.0; s.R = 0; s.slots = START_SLOTS; s.t = 0.0
        s.veh = [Veh(0, 0)]; s.unpack = []; s.index = {(0, 0)}; s.first_case = True
        s.max_zone = 0; s.ev = {}; s.run_inc = 0.0; s.gar_inc = 0.0; s.cases_bought = 0
        s.stage = {}; s.pity = [0] * 6; s.pity_hits = 0
    # derived
    def speed(s, v): return BASE_SPEED[v.t] * PROF_SPEED[v.prof] * (1 + UP_STEP * (v.lvl - 1)) * MUT_SPEED[v.mut]
    def gate(s, v): return min(7, v.t + MUT_GATE[v.mut] + drill(s.R))
    def mult(s):
        sets = sum(1 for t in range(6) if all((t, i) in s.index for i in range(6)))
        return (1 + REB_MONEY * s.R) * (1 + INDEX_PER_VEH * len(s.index) + INDEX_PER_SET * sets)
    def run_val(s, v):
        z = s.gate(v); lo, hi = band(z); sp = s.speed(v)
        f = max(0.0, min(1.0, (sp - lo) / (hi - lo)))
        return RUN_BASE * ZONE_MULT[z] * (0.7 + 0.6 * f) * (sp / 55) ** 0.5 * PROF_MONEY[v.prof] * s.mult(), z
    def best(s): return max(s.veh, key=lambda v: s.run_val(v)[0])
    def inc(s, v): return INCOME_PS[v.t] * MUT_INCOME[v.mut] * (STAR_INCOME if v.i == 5 else 1)
    def garage(s):
        free = max(0, s.slots - len(s.unpack))
        return sorted(s.veh, key=s.inc, reverse=True)[:free]
    def gar_ps(s): return sum(s.inc(v) for v in s.garage()) * s.mult()
    def zone_now(s): return max(s.gate(v) for v in s.veh)
    # events
    def mark(s, k):
        if k not in s.ev: s.ev[k] = s.t / 60
    def roll(s, tier):
        o = CASE_ODDS[tier]; r = s.rng.random()
        t = tier if r < o[0] else (tier + 1 if r < o[0] + o[1] else tier + 2)
        s.pity[tier] += 1
        forced = PITY_ON and s.pity[tier] >= PITY_N[tier]
        if forced and tier < 5 and t == tier: t = tier + 1; s.pity_hits += 1
        t = min(t, 5)
        i = s.rng.choices(range(6), VEH_WEIGHTS)[0]
        mut, acc, r = "None", 0, s.rng.random()
        for m, p in MUT_CHANCE:
            acc += p
            if r < acc: mut = m; break
        if forced and tier == 5 and mut == "None": mut = "Gold"; s.pity_hits += 1
        if t > tier or MUT_GATE[mut] > 0: s.pity[tier] = 0   # any 'better than the case' result resets the bar
        return Veh(t, i, mut)
    def buy(s, tier):
        s.cash -= CASE_PRICE[tier]; s.cases_bought += 1
        s.unpack.append([FIRST_CASE_UNPACK_S if s.first_case else UNPACK_S[tier], s.roll(tier)])
        s.first_case = False
    def tick(s, dt):
        for u in s.unpack: u[0] -= dt
        done = [u for u in s.unpack if u[0] <= 0]
        for u in done:
            s.unpack.remove(u); v = u[1]; s.veh.append(v); s.index.add((v.t, v.i))
            s.mark("first " + RAR[v.t])
        if len(s.veh) > INVENTORY_MAX:
            keep = s.best()
            worst = min((v for v in s.veh if v is not keep), key=s.inc)
            s.veh.remove(worst); s.cash += SELL_FRAC * CASE_PRICE[worst.t]
    def can(s, tier): return s.R >= CASE_REQ_REBIRTH[tier] and s.cash >= CASE_PRICE[tier] and len(s.unpack) < s.slots
    # loop
    def cycle(s):
        v = s.best(); val, z = s.run_val(v); dt = CYCLE_S[z]
        g = s.gar_ps() * dt
        s.cash += val + g; s.run_inc += val; s.gar_inc += g
        st = s.stage.setdefault(z, [0.0, 0.0]); st[0] += val; st[1] += g
        s.t += dt; s.tick(dt)
        s.max_zone = max(s.max_zone, z)
        for zz in range(z + 1): s.mark("zone " + ZONES[zz]); s.mark(f"zone{zz}")
        s.spend(val / dt + s.gar_ps())
    def spend(s, rate):
        z = s.zone_now()
        cur = min(z, 5)                       # case whose own rarity matches the current zone
        while cur > 0 and s.R < CASE_REQ_REBIRTH[cur]: cur -= 1
        tgt = z + 1 if z + 1 <= 5 else None   # case that opens the next zone
        locked = tgt is not None and s.R < CASE_REQ_REBIRTH[tgt]
        if tgt is not None and not locked and s.can(tgt):
            s.buy(tgt); return
        # rebirth: next case locked, or nothing left to buy for the next zone
        if s.max_zone >= REB_REQ_ZONE and s.R < len(REB_COST) and s.cash >= REB_COST[s.R]:
            if locked or tgt is None:
                s.cash = 0; s.R += 1
                for v in s.veh: v.lvl = 1
                s.mark(f"rebirth {s.R}"); return
        goal = CASE_PRICE[tgt] if (tgt is not None and not locked) else (REB_COST[s.R] if s.R < len(REB_COST) else 1e18)
        # cheap upgrades of the run vehicle (all strategies)
        rv = s.best()
        while rv.lvl < UP_MAX and up_cost(rv.t, rv.lvl) <= 0.15 * s.cash:
            s.cash -= up_cost(rv.t, rv.lvl); rv.lvl += 1
        if s.strat == "save":
            return
        n = s.slots - START_SLOTS
        if s.slots < MAX_SLOTS and SLOT_PRICE[n] <= 0.25 * s.cash:
            s.cash -= SLOT_PRICE[n]; s.slots += 1
        if s.strat == "spam":
            while s.can(cur): s.buy(cur)
            return
        # mixed: buy a current-tier case if it pays back before we could afford the goal anyway
        if not s.can(cur) or len(s.unpack) >= max(1, s.slots // 3): return
        # mixed, Lost City and deeper: the next zone needs a mutated Mythic (or Drill) ->
        # Dragon Egg is the lottery ticket (+ LUCKY bar guarantees Gold), keep half the cash for rebirth
        if tgt is None and z < 7 and s.cash - CASE_PRICE[cur] >= 0.5 * min(goal, s.cash):
            s.buy(cur); return
        gar = s.garage()
        weakest = min((s.inc(v) for v in gar), default=0) if len(gar) >= s.slots - len(s.unpack) else 0
        gain = (INCOME_PS[cur] - weakest) * s.mult()
        if gain <= 0: return
        payback = CASE_PRICE[cur] / gain + UNPACK_S[cur]
        save_t = max(1.0, (goal - s.cash + CASE_PRICE[cur]) / max(rate, 1e-9))
        if payback < MIXED_HORIZON * save_t:
            s.buy(cur)

def simulate(seed, strat, per_day=None):
    p = Player(random.Random(seed), strat)
    day_t = 0.0; day = 1
    while p.t < SIM_CAP_S and "zone Core" not in p.ev:
        p.cycle()
        if per_day and p.t - day_t >= per_day * 60:
            off = min(OFFLINE_CAP_H, 24 - per_day / 60) * 3600
            p.cash += p.gar_ps() * off * OFFLINE_RATE; p.tick(off)
            day_t = p.t; day += 1; p.ev.setdefault("_days", {})
            for k, m in list(p.ev.items()):
                if not k.startswith("_") and k not in p.ev["_days"]: p.ev["_days"][k] = day - 1
    if per_day:
        days = p.ev.setdefault("_days", {})
        for k in list(p.ev):
            if not k.startswith("_") and k not in days: days[k] = day
    return p

KEYS = ["zone Forest", "zone Old Mine", "zone Ice Caves", "rebirth 1", "zone Crystal Caves",
        "rebirth 3", "zone Lost City", "zone Magma", "rebirth 6", "zone Core"]
def fmt(m):
    if m != m: return "—"
    return f"{m:.0f} min" if m < 120 else f"{m/60:.1f} h"

def med(ps, k):
    vals = [p.ev[k] for p in ps if k in p.ev]
    return (statistics.median(vals), len(vals)) if vals else (float("nan"), 0)

def odds_check():
    """Expected cost to get >= next gate tier by gambling current cases vs saving for next case."""
    rows = []
    pm = sum(p for _, p in MUT_CHANCE)           # chance of any +gate mutation (Gold/Neon/Rainbow)
    for t in range(5):
        o = CASE_ODDS[t]
        p_up = (o[1] + o[2]) + o[0] * pm
        exp_cost = CASE_PRICE[t] / p_up
        # with pity: opens until first gate success, open N is guaranteed
        e_opens = sum((1 - p_up) ** k for k in range(PITY_N[t]))
        exp_pity = CASE_PRICE[t] * e_opens
        worst = CASE_PRICE[t] * PITY_N[t]
        rows.append([CASES[t], f"{o[0]*100:.1f}/{o[1]*100:.1f}/{o[2]*100:.1f}", f"{p_up*100:.1f}%",
                     round(exp_cost), PITY_N[t], round(exp_pity), worst, CASE_PRICE[t + 1],
                     round(exp_cost / CASE_PRICE[t + 1], 2), round(exp_pity / CASE_PRICE[t + 1], 2)])
    return rows

def main():
    here = os.path.dirname(os.path.abspath(__file__))
    res = {st: [simulate(sd, st) for sd in range(SEEDS)] for st in ("save", "spam", "mixed")}
    # strategies table
    out = ["## Strategies (active play, median of %d seeds)" % SEEDS, "",
           "| Milestone | (a) save only | (b) buy current cases | (c) mixed |", "|---|---|---|---|"]
    srows = []
    for k in KEYS:
        cells = []
        for st in ("save", "spam", "mixed"):
            m, n = med(res[st], k); cells.append(fmt(m) + ("" if n in (0, SEEDS) else f" ({n}/{SEEDS})"))
            srows.append([k, st, round(m, 1) if m == m else "", n])
        out.append(f"| {k} | " + " | ".join(cells) + " |")
    for st in ("save", "spam", "mixed"):
        ps = res[st]
    out.append("| cases bought (whole sim) | " + " | ".join(
        str(int(statistics.median([p.cases_bought for p in res[st]]))) for st in ("save", "spam", "mixed")) + " |")
    # pity effect
    global PITY_ON
    PITY_ON = False
    nop = {st: [simulate(sd, st) for sd in range(SEEDS)] for st in ("spam", "mixed")}
    PITY_ON = True
    out += ["", "## LUCKY bar effect (median active time)", "",
            "| Milestone | (b) no pity | (b) with pity | (c) no pity | (c) with pity |", "|---|---|---|---|---|"]
    for k in KEYS:
        c = [fmt(med(nop["spam"], k)[0]), fmt(med(res["spam"], k)[0]), fmt(med(nop["mixed"], k)[0]), fmt(med(res["mixed"], k)[0])]
        out.append(f"| {k} | " + " | ".join(c) + " |")
    out.append("| LUCKY triggers per player (whole sim) | — | %d | — | %d |" % (
        statistics.median([p.pity_hits for p in res["spam"]]), statistics.median([p.pity_hits for p in res["mixed"]])))
    # mixed: garage share per stage + payback vs save
    mp = res["mixed"]
    out += ["", "## Mixed strategy: run vs garage income per stage (median)", "",
            "| Deepest zone | Garage share | Payback of a current-tier vehicle on a slot | Time to save next case (run+garage) |", "|---|---|---|---|"]
    for z in range(8):
        sh = [p.stage[z][1] / sum(p.stage[z]) for p in mp if z in p.stage and sum(p.stage[z]) > 0]
        if not sh: continue
        t = min(z, 5)
        mult_est = 1 + INDEX_PER_VEH * (6 * t + 3)
        pay = CASE_PRICE[t] / (INCOME_PS[t] * mult_est) / 60
        a = [p.ev.get(f"zone{z}") for p in mp]; b = [p.ev.get(f"zone{z+1}") for p in mp]
        dur = [y - x for x, y in zip(a, b) if x is not None and y is not None]
        out.append(f"| {ZONES[z]} | {statistics.median(sh)*100:.0f}% | {pay:.1f} min | " +
                   (fmt(statistics.median(dur)) if dur and z < 5 else "—") + " |")
    # calendar for mixed
    out += ["", "## Calendar (mixed strategy, with offline garage 25% for up to 8 h)", "",
            "| Milestone | Active time | Day @45 min/day | Day @2 h/day |", "|---|---|---|---|"]
    cal = {name: [simulate(sd, "mixed", per_day=m) for sd in range(SEEDS // 2)] for name, m in SCHEDULES.items()}
    for k in ["first Uncommon"] + KEYS[:]:
        m, n = med(mp, k)
        days = []
        for name in SCHEDULES:
            ds = [p.ev["_days"][k] for p in cal[name] if k in p.ev.get("_days", {})]
            days.append(f"D{int(statistics.median(ds))}" if ds else "—")
        out.append(f"| {k} | {fmt(m)} | {days[0]} | {days[1]} |")
    # odds check
    oc = odds_check()
    out += ["", "## Gamble vs save (expected cost to open the next zone)", "",
            "| Case | Odds own/+1/+2 % | P(next gate) per open incl. mutation | Expected $ (no pity) | LUCKY N | Expected $ with pity | Worst case $ (N opens) | Next case price | Ratio no pity | Ratio with pity |", "|---|---|---|---|---|---|---|---|---|---|"]
    out += ["| " + " | ".join(map(str, r)) + " |" for r in oc]
    # per-rarity reference
    out += ["", "## Reference: one run (Allrounder, no rebirth/Index)", "",
            "| Rarity | Zone | Speed Lv1–Lv10 | $/run Lv1 | $/run Lv10 | Garage $/s | Payback on slot |", "|---|---|---|---|---|---|---|"]
    d = Player(random.Random(0), "mixed"); d.index = set()
    for t in range(6):
        v = Veh(t, 0); a, z = d.run_val(v); v.lvl = 10; b, _ = d.run_val(v)
        out.append(f"| {RAR[t]} | {ZONES[z]} | {BASE_SPEED[t]}–{d.speed(v):.0f} | {a:,.0f} | {b:,.0f} | {INCOME_PS[t]:,} | {CASE_PRICE[t]/INCOME_PS[t]/60:.1f} min |")
    txt = "\n".join(out) + "\n"
    open(os.path.join(here, "pacing_v3.md"), "w").write(txt)
    with open(os.path.join(here, "strategies_v3.csv"), "w", newline="") as f:
        w = csv.writer(f); w.writerow(["milestone", "strategy", "median_active_min", "seeds_reached"]); w.writerows(srows)
    with open(os.path.join(here, "pacing_v3.csv"), "w", newline="") as f:
        w = csv.writer(f); w.writerow(["seed"] + KEYS + ["rebirths", "cases_bought"])
        for i, p in enumerate(mp): w.writerow([i] + [round(p.ev[k], 1) if k in p.ev else "" for k in KEYS] + [p.R, p.cases_bought])
    with open(os.path.join(here, "odds_check_v3.csv"), "w", newline="") as f:
        w = csv.writer(f); w.writerow(["case", "odds", "p_next_gate", "exp_cost_no_pity", "pity_n", "exp_cost_pity", "worst_cost", "next_case_price", "ratio_no_pity", "ratio_pity"]); w.writerows(oc)
    print(txt)

if __name__ == "__main__":
    main()
