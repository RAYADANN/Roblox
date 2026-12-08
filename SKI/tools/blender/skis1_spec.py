# SKI batch 1 (3d-skis1, 15.11.2026): shared spec for textures (PIL, VM) and build (Blender).
# Ski space (Blender): 1 BU = 1 stud, X along ski, NOSE = -X (contract GDD 3.3: nose = -X in Roblox too),
# Y across (+Y Blender = Roblox -Z), Z up. Roblox = (x, z, -y).
import math

L = 5.6            # ski length (studs)
XN, XE = -2.8, 2.8 # nose / tail ends
W_SCALE = 1.6      # 21:03 Daniil: wider skis (~0.6 stud). All half widths x W_SCALE (waist 0.54-0.61, shovel 0.64-0.74)
WMAX = 0.235 * W_SCALE  # max half width used for topsheet UV mapping
BOOT_X = 0.06      # boot centre (slightly tail-side, park mount ~centre)
PLATE_H = 0.045    # binding plate height above topsheet
POLE_L = 3.4

ATLAS = 1024
BAND_L, BAND_R, BAND_BASE, BAND_H = 0, 168, 336, 160   # rows (PIL, top = 0)
POLE_ROW, POLE_H = 504, 64
SW_ROW, SW_COLS, SW_ROWS = 576, 8, 3
SW_W, SW_HPX = 128, (1024 - 576) // 3
SWATCHES = ["side", "steel", "bind_dark", "bind_main", "bind_acc", "grip", "grip2", "strap",
            "basket", "tipmetal", "basket2", "cap", "logo", "white", "black", "spare"]


def swatch_uv(name):
    i = SWATCHES.index(name); c, r = i % SW_COLS, i // SW_COLS
    px = c * SW_W + SW_W / 2; row = SW_ROW + r * SW_HPX + SW_HPX / 2
    return (px / ATLAS, 1 - row / ATLAS)


# ---------------------------------------------------------------- pairs (batch 1 = Order 1..8)
# wn/ww/wt half widths (shovel/waist/tail), p tip superellipse (2 round, 3+ square), hn/ht rocker heights
PAIRS = [
    dict(Id="Ski01", Name="First Tracks", Rarity="Common", Order=1, wn=0.200, ww=0.170, wt=0.192, p=2.0, hn=0.30, ht=0.22),
    dict(Id="Ski02", Name="Mango Pop", Rarity="Common", Order=2, wn=0.205, ww=0.175, wt=0.198, p=2.4, hn=0.30, ht=0.24),
    dict(Id="Ski03", Name="Rime Runner", Rarity="Uncommon", Order=3, wn=0.205, ww=0.168, wt=0.195, p=2.2, hn=0.28, ht=0.22),
    dict(Id="Ski04", Name="Comic Blast", Rarity="Uncommon", Order=4, wn=0.212, ww=0.180, wt=0.205, p=2.0, hn=0.32, ht=0.26),
    dict(Id="Ski05", Name="Arcade 8-Bit", Rarity="Uncommon", Order=5, wn=0.210, ww=0.178, wt=0.205, p=3.2, hn=0.30, ht=0.26),
    dict(Id="Ski06", Name="Drip Tag", Rarity="Uncommon", Order=6, wn=0.215, ww=0.182, wt=0.208, p=2.2, hn=0.33, ht=0.28),
    dict(Id="Ski07", Name="Koi Current", Rarity="Rare", Order=7, wn=0.222, ww=0.190, wt=0.212, p=1.8, hn=0.34, ht=0.28),
    dict(Id="Ski08", Name="Carbon Volt", Rarity="Rare", Order=8, wn=0.218, ww=0.186, wt=0.210, p=3.6, hn=0.30, ht=0.27),
]
# batch 2 = Order 9..19 (3d-skis2). Fx = fantasy add-on geometry key in skis1_build.FX (binding zone untouched)
PAIRS2 = [
    dict(Id="Ski09", Name="Chrome Flame", Rarity="Rare", Order=9, wn=0.215, ww=0.182, wt=0.205, p=2.0, hn=0.31, ht=0.26),
    dict(Id="Ski10", Name="Toxic Ooze", Rarity="Rare", Order=10, wn=0.218, ww=0.184, wt=0.208, p=2.6, hn=0.30, ht=0.27),
    dict(Id="Ski11", Name="Royal Velvet", Rarity="Legendary", Order=11, wn=0.222, ww=0.186, wt=0.210, p=2.0, hn=0.30, ht=0.25, Fx="crown"),
    dict(Id="Ski12", Name="Hologram", Rarity="Epic", Order=12, wn=0.220, ww=0.186, wt=0.210, p=1.6, hn=0.33, ht=0.28),
    dict(Id="Ski13", Name="Kintsugi", Rarity="Epic", Order=13, wn=0.218, ww=0.184, wt=0.208, p=2.2, hn=0.30, ht=0.26),
    dict(Id="Ski14", Name="Circuit Pulse", Rarity="Epic", Order=14, wn=0.218, ww=0.186, wt=0.210, p=3.4, hn=0.30, ht=0.27),
    dict(Id="Ski15", Name="Afterburner", Rarity="Legendary", Order=15, wn=0.225, ww=0.190, wt=0.222, p=2.2, hn=0.30, ht=0.16, Fx="jets"),
    dict(Id="Ski16", Name="Twin Sabers", Rarity="Legendary", Order=16, wn=0.215, ww=0.182, wt=0.205, p=0.85, hn=0.30, ht=0.24, Fx="sabers"),
    dict(Id="Ski17", Name="Quartz Spire", Rarity="Legendary", Order=17, wn=0.222, ww=0.188, wt=0.212, p=1.15, hn=0.32, ht=0.27, Fx="crystal"),
    dict(Id="Ski18", Name="Wyrmbone", Rarity="Mythic", Order=18, wn=0.228, ww=0.190, wt=0.214, p=1.6, hn=0.30, ht=0.27, Fx="bone"),
    dict(Id="Ski19", Name="Turbo Livery", Rarity="Epic", Order=19, wn=0.216, ww=0.184, wt=0.206, p=2.0, hn=0.30, ht=0.26),
]
ALL = PAIRS + PAIRS2
BY_ID = {p["Id"]: p for p in ALL}
BATCH = {p["Id"]: (1 if p in PAIRS else 2) for p in ALL}


def half_width(x, P): return W_SCALE * _half_width(x, P)


def _half_width(x, P):
    wn, ww, wt, p = P["wn"], P["ww"], P["wt"], P["p"]
    xs, xt = -2.15, 2.2
    if x < xs:
        t = min(1.0, (xs - x) / (xs - XN)); return wn * max(0.0, 1 - t ** p) ** (1 / p)
    if x <= 0:
        u = (x - xs) / (0 - xs); return ww + (wn - ww) * (math.cos(math.pi * u) + 1) / 2
    if x <= xt:
        u = x / xt; return wt + (ww - wt) * (math.cos(math.pi * u) + 1) / 2
    t = min(1.0, (x - xt) / (XE - xt)); return wt * max(0.0, 1 - t ** p) ** (1 / p)


def z_bottom(x, P):
    if x < -1.85: t = (-1.85 - x) / (-1.85 - XN); return P["hn"] * t ** 2.1
    if x > 1.9: t = (x - 1.9) / (XE - 1.9); return P["ht"] * t ** 2.1
    return 0.0


def dz(x, P, e=1e-4): return (z_bottom(x + e, P) - z_bottom(x - e, P)) / (2 * e)


def thick(x):
    f = min(1.0, (XE - abs(x)) / 0.9); return 0.04 + 0.04 * f


def normal(x, P):
    d = dz(x, P); n = math.hypot(d, 1.0); return (-d / n, 1.0 / n)


def top_point(x, P):
    nx, nz = normal(x, P); t = thick(x); return (x + nx * t, z_bottom(x, P) + nz * t)


def sections(P):
    xs = []
    def cosr(a, b, n, end_dense_at_a):
        out = []
        for i in range(n):
            t = i / (n - 1)
            tt = 1 - math.cos(t * math.pi / 2) if not end_dense_at_a else math.sin(t * math.pi / 2)
            out.append(a + (b - a) * tt)
        return out
    x0 = XN + 0.0012; x1 = XE - 0.0012
    xs += cosr(x0, -2.15, 14, False)[:-1]
    xs += [-2.15 + (2.15 + 2.2) * i / 23 for i in range(23)]
    xs += cosr(2.2, x1, 14, True)
    # keep binding edges exact-ish
    return sorted(set(round(x, 5) for x in xs))


def arc_table(P):
    xs = sections(P); s = [0.0]
    for a, b in zip(xs, xs[1:]):
        pa, pb = top_point(a, P), top_point(b, P); s.append(s[-1] + math.hypot(pb[0] - pa[0], pb[1] - pa[1]))
    return xs, s


def total_s(P): return arc_table(P)[1][-1]


def s_of_x(x, P):
    xs, s = arc_table(P)
    for i in range(len(xs) - 1):
        if xs[i] <= x <= xs[i + 1]:
            t = (x - xs[i]) / (xs[i + 1] - xs[i]); return s[i] + t * (s[i + 1] - s[i])
    return s[-1] if x > 0 else 0.0


def top_uv(s, y, P, side):
    S = total_s(P); band = BAND_L if side == "L" else BAND_R
    row = band + (WMAX - y) / (2 * WMAX) * BAND_H
    return (s / S, 1 - row / ATLAS)


def base_uv(s, y, P):
    S = total_s(P); row = BAND_BASE + (WMAX - y) / (2 * WMAX) * BAND_H
    return (s / S, 1 - row / ATLAS)


def pole_uv(z, a):  # z along pole 0..POLE_L, a angle 0..2pi
    return (z / POLE_L, 1 - (POLE_ROW + a / (2 * math.pi) * POLE_H) / ATLAS)
