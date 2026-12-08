# BladeArena — masterpiece step 2: 3 concepts of ONE legendary skin for each of Tactical (B v3), Royal Stiletto (H v4), Dragon (M v5).
# Quick but expressive concept builds (silhouette, colours, glow, key wow element, transformed blade, motion parts). NOT final models.
# Run (background Blender, own files in assets/models/masterpiece/concepts2):
#   exec kn2_run.py -> exec mp1_concepts.py (helpers) -> exec mp2_concepts.py -> mp2_build([...]); mp2_render(tag)
# Units m. +Y = to the tip, +X = DOWN in the side view (edge side of the Tactical), Z = thickness (x FAT in finishT).
import bpy, math
from mathutils import Vector, Matrix
OUT2 = ROOT + r"\docs\references\weapons\masterpiece\_wip2"

def P4(a, b, c, d): return (a, b, c, d)
GLOW_COL.update({"chainhot": ("#FF5A14", "#FFF0D0"), "fuel": ("#FFD21E", "#FFFBE0"),
                 "trapred": ("#FF2A1E", "#FFE0D8"), "trapgem": ("#FFB01E", "#FFF6D8"),
                 "laser": ("#FF1E3A", "#FFE6EA"), "lens": ("#3AE8FF", "#E6FFFF"),
                 "gorget": ("#FF2EB8", "#FFE6F6"), "goldeye": ("#FFD84A", "#FFFCE6"),
                 "candle": ("#FFB43A", "#FFF6DC"), "prism": ("#7CE8FF", "#F0FFFF"),
                 "sparkle": ("#7CF0FF", "#F0FFFF"), "unipink": ("#FF5AD2", "#FFE8F8"),
                 "wyrmfire": ("#8A2BFF", "#EAD8FF"), "firecore": ("#FF9AF0", "#FFFFFF"),
                 "ourglow": ("#2EF0B4", "#E0FFF4"), "oureye": ("#FF2E3E", "#FFE0E0"),
                 "acid": ("#9CFF2A", "#F2FFE0"), "hydraeye": ("#FFB01E", "#FFF6D8")})
SKINS.update({
 "ripper": dict(glow="chainhot", gem="fuel", rim="#FFE0C0", pal={
    "BRASS": ("#7A2E00", "#F07A0A", "#FFB040", "#FFF0C8"), "GUN": ("#08080A", "#1C1C22", "#3A3A44", "#9A9AA8"),
    "STEEL": ("#5A606C", "#C4CAD4", "#F6F8FC", "#FFFFFF"), "RED": ("#5A0606", "#D01E1E", "#FF5A40", "#FFD8C8"),
    "NAVY": ("#0A0A0E", "#202028", "#40404C", "#8A8A9A"), "WRAP": ("#0C0C0E", "#26262C", "#46464E", "#9A9AA4"),
    "WHITE": ("#8A8A80", "#E6E6DC", "#FFFFFF", "#FFFFFF"), "BLUE": ("#6A5A00", "#E8C800", "#FFF04A", "#FFFFD8")}),
 "trap": dict(glow="trapred", gem="trapgem", rim="#FFC8B0", pal={
    "GUN": ("#0E0A0A", "#2A2222", "#4E4242", "#A89494"), "BRASS": ("#4A1E06", "#9A4A1A", "#D88040", "#FFD0A0"),
    "STEEL": ("#5E6066", "#C8CACE", "#F8F8FA", "#FFFFFF"), "RED": ("#4A0404", "#B01414", "#FF4A3A", "#FFD0C0"),
    "NAVY": ("#120C0A", "#30241E", "#584436", "#B09880"), "WRAP": ("#1A0E06", "#4A2A12", "#7A4A22", "#C89A6A"),
    "WHITE": ("#7A6A50", "#D8C8A4", "#FFF4DA", "#FFFFFF"), "BLUE": ("#4A1E06", "#9A4A1A", "#D88040", "#FFD0A0")}),
 "deadeye": dict(glow="laser", gem="lens", rim="#FFD0D8", pal={
    "GUN": ("#060708", "#18191C", "#34363C", "#8A8E98"), "NAVY": ("#141808", "#343C1A", "#5A6632", "#B4C08A"),
    "BRASS": ("#6A3E00", "#D8A020", "#FFDA60", "#FFF8D8"), "STEEL": ("#4A4E58", "#A8AEBA", "#EEF2F8", "#FFFFFF"),
    "RED": ("#5A0410", "#D0142C", "#FF4A5A", "#FFD0D8"), "WRAP": ("#0A0A08", "#22221C", "#424238", "#9A9A8A"),
    "WHITE": ("#8A8E94", "#E4E8EE", "#FFFFFF", "#FFFFFF"), "BLUE": ("#04306A", "#108AE0", "#50D0FF", "#E0F8FF")}),
 "humming": dict(glow="gorget", gem="goldeye", rim="#D8FFE8", pal={
    "BLUE": ("#03402A", "#0CA060", "#40F09A", "#D8FFEA"), "NAVY": ("#02160E", "#083A26", "#147050", "#7AD0A8"),
    "RED": ("#5A0438", "#D0187A", "#FF5AB8", "#FFE0F0"), "BRASS": ("#7A4A00", "#E8B020", "#FFE070", "#FFFCE0"),
    "STEEL": ("#2A2A34", "#5A5A6E", "#A0A0B8", "#F0F0FF"), "GUN": ("#06060A", "#16161E", "#30303C", "#8A8A9A"),
    "WHITE": ("#7A8A86", "#E0ECE8", "#FFFFFF", "#FFFFFF"), "WRAP": ("#1A0A3A", "#3A1A7A", "#6A40C8", "#C8B0FF")}),
 "chandelier": dict(glow="candle", gem="prism", rim="#FFF0D0", pal={
    "BRASS": ("#7A4A00", "#E8B020", "#FFE070", "#FFFCE0"), "WHITE": ("#8EA6C8", "#E6F2FF", "#FFFFFF", "#FFFFFF"),
    "BLUE": ("#2A6A9A", "#8ACEF4", "#DAF6FF", "#FFFFFF"), "NAVY": ("#2A0612", "#5E0E2A", "#9A2448", "#E890A8"),
    "WRAP": ("#20040E", "#4E0C22", "#86203E", "#D884A0"), "RED": ("#8A7A66", "#F2E8D6", "#FFFFF4", "#FFFFFF"),
    "STEEL": ("#6A7A9A", "#C8D8F2", "#FAFCFF", "#FFFFFF"), "GUN": ("#14080C", "#30161E", "#56303C", "#B08A96")}),
 "unicorn": dict(glow="sparkle", gem="unipink", rim="#FFF0FF", pal={
    "WHITE": ("#9A92B4", "#F0ECFA", "#FFFFFF", "#FFFFFF"), "BRASS": ("#8A5A10", "#F2C040", "#FFEE88", "#FFFFE6"),
    "RED": ("#8A1A6A", "#FF6AC8", "#FFB0E4", "#FFF0FA"), "BLUE": ("#1A6AA8", "#4CC8FF", "#A8ECFF", "#F0FFFF"),
    "NAVY": ("#3A1A8A", "#8A5AF0", "#C4A8FF", "#F2EAFF"), "WRAP": ("#8A8AB0", "#DCDCF4", "#FAFAFF", "#FFFFFF"),
    "STEEL": ("#8A8AB0", "#E0E0F8", "#FFFFFF", "#FFFFFF"), "GUN": ("#2A1A4A", "#4E3A80", "#7A66B4", "#D0C4F0")}),
 "breath": dict(glow="wyrmfire", gem="firecore", rim="#EAD0FF", pal={
    "GUN": ("#06040A", "#16101E", "#2E2440", "#8A7AA8"), "NAVY": ("#120628", "#2E1260", "#5428A8", "#B898F0"),
    "BRASS": ("#7A4A00", "#E8B020", "#FFE070", "#FFFCE0"), "WHITE": ("#7E705A", "#E2D6BC", "#FFF8E8", "#FFFFFF"),
    "RED": ("#5A0438", "#C8188A", "#FF5AC8", "#FFE0F4"), "BLUE": ("#2A0A5A", "#7A28E0", "#B070FF", "#F0E0FF"),
    "STEEL": ("#4E4A62", "#B4AECC", "#F2F0FF", "#FFFFFF"), "WRAP": ("#0E0816", "#241838", "#44325E", "#9A88B8")}),
 "ouro": dict(glow="ourglow", gem="oureye", rim="#D0FFF0", pal={
    "BRASS": ("#7A4A00", "#E8B020", "#FFE070", "#FFFCE0"), "NAVY": ("#021E1A", "#064A40", "#108474", "#7AD8C4"),
    "BLUE": ("#03483E", "#0EA88A", "#4CF0CC", "#DAFFF4"), "GUN": ("#060A0A", "#141E1E", "#2A3C3A", "#86A8A2"),
    "RED": ("#5A0410", "#C8102E", "#FF4A5A", "#FFD6D6"), "WHITE": ("#8A7E5E", "#EAE0C4", "#FFFAEA", "#FFFFFF"),
    "STEEL": ("#4A6A64", "#B4D8CC", "#F0FFF8", "#FFFFFF"), "WRAP": ("#0A0E0C", "#1C2622", "#38463F", "#8AA096")}),
 "hydra": dict(glow="acid", gem="hydraeye", rim="#E8FFC8", pal={
    "NAVY": ("#04140E", "#0C3424", "#1E6046", "#86C8A8"), "BLUE": ("#1E4A04", "#4E9A10", "#98E040", "#E8FFC8"),
    "BRASS": ("#6E5E3A", "#D2C29A", "#F6EED6", "#FFFFFF"), "GUN": ("#040806", "#101A14", "#24382C", "#7A9A86"),
    "RED": ("#2E0A3E", "#6A1A8A", "#A850D0", "#EAC8FF"), "WHITE": ("#7A7058", "#DCD2B4", "#FFF8E4", "#FFFFFF"),
    "STEEL": ("#4A6058", "#AEC8BC", "#EEFFF6", "#FFFFFF"), "WRAP": ("#0A0E06", "#1E2812", "#3A4A24", "#90A870")}),
})

# ----------------------------------------------------------------- helpers
def fin(k, tip, grip=(0.0, -0.030), trail=-0.100, extra=None):
    fx = {"Aura": (0, 0.0), "EdgeB": tip, "Spark": tip}
    if extra: fx.update(extra)
    return finishT(k, fx, grip=grip, tip=tip, trail_y=trail)

def tri(a, b, c): return ccw([a, b, c])

def band_loop(k, pts, w, h, mat=BLUE, glow=True, hull=False):
    """closed band (rect section) following a closed CCW polyline."""
    n = len(pts); rings = []
    for i in range(n):
        a = Vector(pts[i - 1]); b = Vector(pts[(i + 1) % n]); d = (b - a).normalized(); nn = Vector((d.y, -d.x))
        p = Vector(pts[i])
        rings.append([tuple((p + nn * (w / 2)).to_3d() + Vector((0, 0, h))), tuple((p + nn * (w / 2)).to_3d() - Vector((0, 0, h))),
                      tuple((p - nn * (w / 2)).to_3d() - Vector((0, 0, h))), tuple((p - nn * (w / 2)).to_3d() + Vector((0, 0, h)))])
    return k.loft(rings, mat, closed=True, hull=hull, glow=glow)

def resample(poly, n):
    """evenly spaced points (and tangents) along a closed polyline."""
    P = [Vector(p) for p in poly]; segs = [(P[i], P[(i + 1) % len(P)]) for i in range(len(P))]
    L = sum((b - a).length for a, b in segs); out = []
    for j in range(n):
        s = L * j / n
        for a, b in segs:
            l = (b - a).length
            if s <= l: out.append((a + (b - a) * (s / l), (b - a).normalized())); break
            s -= l
    return out

def taper_strip(k, pts, w0, w1, h, mat, pw=1.0, ch=0.0006, hull=True):
    n = len(pts); ws = [w0 + (w1 - w0) * (i / (n - 1)) ** pw for i in range(n)]
    return curve_strip(k, pts, ws, h, ch, mat, hull)

def glow_strip(k, pts, ws, h):
    """glowing curved strip (no ink)."""
    P = []; N = []
    for i, p in enumerate(pts):
        a = Vector(pts[max(0, i - 1)]); b = Vector(pts[min(len(pts) - 1, i + 1)]); d = (b - a).normalized()
        P.append(p); N.append((-d.y, d.x))
    ws = ws if isinstance(ws, (list, tuple)) else [ws] * len(pts)
    rings = [[(p[0] + nv[0] * u * w / 2, p[1] + nv[1] * u * w / 2, z) for (u, z) in ((1, h), (1, -h), (-1, -h), (-1, h))]
             for p, nv, w in zip(P, N, ws)]
    return k.loft(rings, BLUE, cap0=BLUE, cap1=BLUE, hull=False, glow=True)

def grip(k, y0, y1, core, wrap, ring, rx=0.0118, rz=0.0104, count=6, tilts=(0.30,), ring_at=3):
    k.tube(y0, y1, rx - 0.0012, rz - 0.0012, core, n=10, ink=False)
    L = (y1 - y0 - 0.0090 - (count - 1) * 0.0022) / (count - 1)
    k.wraps2(y0 + 0.0010, count, L, 0.0022, rx, rz, wrap, ring_at=ring_at, ring_mat=ring, tilts=tilts)

def XF(O, ang, s=1.0):
    """local (x,y) -> world: scale s, rotate ang about origin, translate O."""
    ca, sa = math.cos(ang), math.sin(ang)
    return lambda p: (O[0] + s * (p[0] * ca - p[1] * sa), O[1] + s * (p[0] * sa + p[1] * ca))

def dhead(k, O, ang=0.0, s=1.0, g=0.010, skull=BRASS, jaw=NAVY, horn=WHITE, teeth=WHITE, crest=RED, h=0.0062, horns=True):
    """stylised dragon head, side profile, mouth open towards local +Y at origin O; g = half mouth gap."""
    T = XF(O, ang, s); TP = lambda pts: ccw([T(p) for p in pts])
    up = [(-0.002 - g, 0.008), (-0.009 - g, 0.006), (-0.017 - g, -0.004), (-0.026 - g, -0.018), (-0.031 - g, -0.034),
          (-0.027 - g, -0.050), (-0.012 - g, -0.056), (-0.002 - g, -0.050), (-g + 0.002, -0.030), (-g, -0.006)]
    lo = [(g + 0.001, 0.002), (g + 0.003, -0.018), (g + 0.007, -0.040), (g + 0.016, -0.046), (g + 0.019, -0.034),
          (g + 0.013, -0.014), (g + 0.007, -0.001)]
    k.slab(TP(up), h * s / 1.0, 0.0008, skull)
    k.slab(TP(lo), h * s * 0.85, 0.0008, jaw)
    k.plate(TP([(-0.006 - g, -0.004), (-0.016 - g, -0.012), (-0.022 - g, -0.030), (-0.012 - g, -0.040), (-0.004 - g, -0.026)]),
            h * s, 0.0006, 0.0004, jaw)                                                     # snout scale plate
    for i in range(4):                                                                       # upper teeth
        f = 0.002 - 0.009 * i
        k.slab(TP([(-g + 0.0004, f), (-g + 0.0004, f - 0.006), (-g + 0.0055, f - 0.003)]), h * s * 0.6, 0.0004, teeth)
    for i in range(3):                                                                       # lower teeth
        f = -0.002 - 0.010 * i
        k.slab(TP([(g + 0.0018, f), (g + 0.0018, f - 0.006), (g - 0.0030, f - 0.003)]), h * s * 0.55, 0.0004, teeth)
    ex, ey = T((-0.019 - g, -0.036))
    k.plate(ell(ex, ey, 0.0062 * s, 0.0046 * s, ang + 0.3, 10), h * s, 0.0006, 0.0004, horn)  # eye socket
    gm = k.plate(circle(ex, ey, 0.0034 * s, 10), h * s + 0.0006, 0.0008, 0.0, RED, ink=False, glow=True); to_gem(k, gm)
    k.plate(TP([(-0.026 - g, -0.030), (-0.031 - g, -0.040), (-0.020 - g, -0.034)]), h * s + 0.0004, 0.0008, 0.0005, crest)  # brow
    nx, ny = T((-0.008 - g, 0.000))
    k.plate(circle(nx, ny, 0.0018 * s, 8), h * s, 0.0005, 0.0, BLUE, ink=False, glow=True)         # glowing nostril
    for i, (f, L) in enumerate(((-0.020, 0.010), (-0.030, 0.012), (-0.042, 0.010))):         # head spikes
        b0 = (-0.026 - g - 0.002 * i, f + 0.004); b1 = (-0.026 - g - 0.002 * i, f - 0.005)
        tp = (-0.026 - g - 0.002 * i - L, f - 0.010)
        k.slab(TP([b0, tp, b1]), h * s * 0.55, 0.0005, crest)
    if horns:
        hp = [T((-0.020 - g, -0.050)), T((-0.028 - g, -0.064)), T((-0.031 - g, -0.080)), T((-0.028 - g, -0.094))]
        taper_strip(k, hp, 0.0080 * s, 0.0012 * s, h * s * 0.7, horn, pw=1.2)
    fr = [T((g + 0.012, -0.044)), T((g + 0.016, -0.058)), T((g + 0.012, -0.072))]                 # jaw frill
    taper_strip(k, fr, 0.0060 * s, 0.0010 * s, h * s * 0.5, crest)

def kris_W(wmax, t0=0.08):
    return lambda t: wmax * (0.62 + 0.38 * sm(t / 0.25)) * (1 - max(0.0, (t - 0.55) / 0.45) ** 1.3) + 0.0003

# =====================================================================================================
# TACTICAL (base B v3: single edge, clip point, spine on top = -X). Tip ~ (0.002, 0.215)
# =====================================================================================================
# T-A RIPPER: the blade IS a chainsaw bar — a glowing chain of hook teeth runs round it; guard = orange 2-stroke engine housing.
def build_ripper():
    k = KitK2("Tac_MP_Ripper", "ripper"); TIP = (0.0, 0.222)
    bar = stadium(0.0, 0.040, 0.0, 0.203, 0.0170, n=8)
    k.slab(bar, 0.0034, 0.0008, STEEL)
    k.plate(stadium(0.0, 0.052, 0.0, 0.196, 0.0108, n=6), 0.0034, 0.0006, 0.0004, GUN)
    for i in range(5):                                                                   # hazard chevrons on the bar
        y = 0.070 + 0.022 * i
        k.plate(ccw([(-0.0078, y), (0.0, y + 0.007), (0.0078, y), (0.0078, y + 0.0045), (0.0, y + 0.0115), (-0.0078, y + 0.0045)]),
                0.0034, 0.0006, 0.0, BRASS, ink=False)
    gm = k.plate(circle(0.0, 0.196, 0.0062, 8), 0.0036, 0.0008, 0.0004, BRASS)          # nose sprocket
    k.plate(star_poly(0.0, 0.196, [0.0055] * 6, 0.0032), 0.0040, 0.0006, 0.0, BLUE, ink=False, glow=True)
    k.begin("Chain", anim="ChainRun", speed=0.6, pivot=(0.0, 0.120, 0.0), note="chain teeth run round the bar 0.6 m/s (step tooth-by-tooth or UV scroll); x3 on throw")
    pts = [p for p, t in resample(bar, 48)]
    band_loop(k, [(p.x, p.y) for p in pts], 0.0030, 0.0040)                               # hot chain
    for i, (p, t) in enumerate(resample(bar, 24)):
        nn = Vector((t.y, -t.x)); a = p - t * 0.0026; b = p + t * 0.0020
        L = 0.0060 if i % 2 == 0 else 0.0045
        k.slab(ccw([tuple(a), tuple(b), tuple(p + t * 0.0034 + nn * L), tuple(p + t * 0.0008 + nn * (L * 0.80)), tuple(p - t * 0.0012 + nn * 0.0016)]),
               0.0024, 0.0005, STEEL)
    k.end()
    # engine housing (guard): big orange shell with black cover, cooling fins, glowing exhaust and fuel window
    sh = ccw([(-0.036, 0.000), (-0.040, 0.016), (-0.034, 0.038), (-0.020, 0.046), (0.018, 0.046), (0.028, 0.036), (0.030, 0.010),
              (0.022, -0.012), (-0.024, -0.014)])
    k.slab(sh, 0.0100, 0.0012, BRASS)
    k.plate(ccw([(-0.033, 0.004), (-0.036, 0.018), (-0.031, 0.034), (-0.019, 0.040), (-0.008, 0.040), (-0.010, 0.002)]), 0.0100, 0.0008, 0.0005, GUN)
    for i in range(4):
        y = 0.008 + 0.0085 * i
        k.ribbon([(-0.030, y), (-0.013, y + 0.003)], 0.0022, 0.0108, 0.0004, BRASS)
    for i in range(3):                                                                     # hazard stripes on the lower shell
        x = 0.004 + 0.0075 * i
        k.plate(ccw([(x, -0.008), (x + 0.004, -0.008), (x + 0.010, 0.006), (x + 0.006, 0.006)]), 0.0100, 0.0006, 0.0, NAVY, ink=False)
    k.plate(stadium(0.006, 0.016, 0.006, 0.036, 0.0055, n=5), 0.0100, 0.0008, 0.0005, GUN)
    gm = k.plate(stadium(0.006, 0.019, 0.006, 0.033, 0.0034, n=5), 0.0108, 0.0006, 0.0, RED, ink=False, glow=True); to_gem(k, gm)
    k.slab(ccw([(0.024, 0.030), (0.036, 0.034), (0.038, 0.044), (0.030, 0.046), (0.022, 0.040)]), 0.0060, 0.0008, STEEL)   # exhaust
    for i in range(3):
        k.plate(stadium(0.030, 0.037 + 0.0 * i, 0.034, 0.041, 0.0010 + 0.0004 * i), 0.0062, 0.0004, 0.0, BLUE, ink=False, glow=True)
    k.slab(ccw([(-0.040, 0.018), (-0.050, 0.022), (-0.050, 0.030), (-0.040, 0.030)]), 0.0050, 0.0008, GUN)   # pull-start hub
    k.ring(-0.050, 0.026, 0.0068, 0.0030, 0.0052, 0.0008, STEEL, n=12)
    # rear handle: black grip + orange trigger loop below
    grip(k, -0.104, -0.012, GUN, WRAP, BRASS, rx=0.0122, rz=0.0108)
    loop = [(0.012, -0.012), (0.026, -0.024), (0.030, -0.056), (0.026, -0.088), (0.012, -0.100)]
    taper_strip(k, loop, 0.0068, 0.0060, 0.0058, BRASS)
    k.slab(ccw([(0.010, -0.030), (0.020, -0.034), (0.020, -0.046), (0.010, -0.044)]), 0.0060, 0.0007, RED)   # throttle trigger
    k.tube(-0.116, -0.102, 0.0136, 0.0124, BRASS, n=10)
    k.begin("Cord", anim="Sway", axis="Z", amp=12, freq=1.2, pivot=(-0.050, 0.026, 0.0), note="pull-start cord + T-handle swing +-12 deg; jerk on throw")
    cord = [(-0.050, 0.026), (-0.056, 0.000), (-0.054, -0.030), (-0.046, -0.058)]
    curve_strip(k, cord, 0.0018, 0.0016, 0.0004, WHITE)
    k.slab(stadium(-0.046, -0.058, -0.044, -0.064, 0.0022, n=4), 0.0040, 0.0006, RED)
    k.slab(stadium(-0.054, -0.066, -0.036, -0.066, 0.0038, n=5), 0.0058, 0.0008, GUN)
    k.end()
    return fin(k, TIP)

# T-B BEAR TRAP: guard = an open steel bear trap (two toothed jaws ring the blade root, glowing pan in the centre), blade = trap jaw with fangs.
def build_trap():
    k = KitK2("Tac_MP_Trap", "trap"); TIP = (0.002, 0.226)
    ue = mk_ue(w=0.0150, belly=0.0020, tb=0.70, tipx=0.002); us = mk_us(s=-0.0115, tc=0.56, p=1.6, tipx=0.002); Tt = mk_Tt(0.0042)
    path = lambda t: (0.0, 0.040 + 0.186 * t)
    k.blade(path, TS_T, lambda t: tsec(ue(t), us(t), Tt(t), GUN, BRASS, GUN, STEEL), cap0=GUN)
    k.gline(path, [0.05, 0.2, 0.35, 0.5, 0.62], lambda t: 0.0012, lambda t: Tt(t) + 0.0005)        # red-hot seam
    for (y, L) in ((0.070, 0.012), (0.096, 0.014), (0.122, 0.011)):                                # fangs on the spine
        k.slab(ccw([(-0.0105, y - 0.008), (-0.0105, y + 0.007), (-0.0105 - L, y + 0.003)]), 0.0034, 0.0006, STEEL)
    C = (0.0, 0.020); R = 0.040
    k.begin("Jaws", anim="Sway", axis="Y", amp=10, freq=0.8, pivot=(C[0], C[1], 0.0), note="jaws breathe open +-10 deg; SNAP shut (both halves to the blade) on hit, 0.08 s")
    for (a0, a1) in ((math.radians(108), math.radians(252)), (math.radians(-72), math.radians(72))):
        arc = arcpts(C[0], C[1], R, a0, a1, 18)
        curve_strip(k, arc, 0.0070, 0.0042, 0.0008, BRASS)
        curve_strip(k, arcpts(C[0], C[1], R + 0.0002, a0 + 0.05, a1 - 0.05, 16), 0.0022, 0.0046, 0.0004, NAVY, hull=False)
        n = 7
        for i in range(n):
            a = a0 + (a1 - a0) * (i + 0.5) / n; d = Vector((math.cos(a), math.sin(a))); tg = Vector((-d.y, d.x))
            b = Vector(C) + d * (R - 0.0030); L = 0.0125 if i % 2 == 0 else 0.0095
            k.slab(ccw([tuple(b + tg * 0.0042), tuple(b - tg * 0.0042), tuple(b - d * L)]), 0.0030, 0.0005, STEEL)
    k.end()
    for a in (math.radians(90), math.radians(270)):                                                # hinge posts
        p = (C[0] + R * math.cos(a), C[1] + R * math.sin(a))
    k.ring(C[0], C[1], 0.0165, 0.0, 0.0050, 0.0008, GUN, n=20)                                   # trigger pan
    k.ring(C[0], C[1], 0.0150, 0.0118, 0.0056, 0.0, n=20, ink=False, glow=True, hull=False)
    gm = k.plate(circle(C[0], C[1], 0.0060, 10), 0.0054, 0.0010, 0.0, RED, ink=False, glow=True); to_gem(k, gm)
    for s in (1, -1):                                                                              # leaf springs along the handle
        sp = [(s * 0.016, 0.004), (s * 0.024, -0.016), (s * 0.024, -0.044), (s * 0.016, -0.060)]
        taper_strip(k, sp, 0.0056, 0.0040, 0.0040, GUN)
        k.ring(s * 0.016, -0.064, 0.0058, 0.0028, 0.0042, 0.0007, BRASS, n=12)
    grip(k, -0.104, -0.004, NAVY, WRAP, BRASS, rx=0.0116, rz=0.0102)
    k.tube(-0.114, -0.102, 0.0132, 0.0120, GUN, n=10)
    k.ring(0.0, -0.124, 0.0100, 0.0052, 0.0050, 0.0008, BRASS, inner=GUN, n=14)
    k.begin("Chain", anim="Sway", axis="Z", amp=7, freq=0.9, pivot=(0.0, -0.124, 0.0), note="anchor chain + stake swing +-7 deg")
    cp = [(0.004 + 0.012 * math.sin(math.pi * f) + 0.020 * f, -0.124 + 0.050 * f) for f in [i / 8 for i in range(9)]]
    chain(k, cp)
    k.slab(ccw([(0.022, -0.074), (0.030, -0.074), (0.031, -0.068), (0.029, -0.040), (0.026, -0.030), (0.023, -0.040), (0.021, -0.068)]), 0.0040, 0.0007, GUN)
    k.end()
    return fin(k, TIP)

# T-C DEADEYE: guard = a sniper-scope reticle ring the blade passes through; red laser runs the edge; pommel = big cartridge.
def build_deadeye():
    k = KitK2("Tac_MP_Deadeye", "deadeye"); TIP = (0.002, 0.224)
    ue = mk_ue(w=0.0150, belly=0.0012, tb=0.74, tipx=0.002); us = mk_us(s=-0.0118, tc=0.62, p=1.3, tipx=0.002); Tt = mk_Tt(0.0040)
    path = lambda t: (0.0, 0.038 + 0.186 * t)
    k.blade(path, TS_T, lambda t: tsec(ue(t), us(t), Tt(t), GUN, BRASS, GUN, STEEL), cap0=GUN)
    # laser line along the edge bevel + range ticks along the spine
    lp = [(ue(t) - 0.0050, 0.038 + 0.186 * t) for t in [0.0, 0.3, 0.6, 0.78, 0.9, 0.97]]
    for z in (1, -1):
        o = glow_strip(k, lp, [0.0020, 0.0020, 0.0018, 0.0014, 0.0010, 0.0006], 0.0003)
        o.data.transform(Matrix.Translation((0, 0, z * (Tt(0.3) * 0.80))))
    for i in range(9):
        y = 0.050 + 0.011 * i; L = 0.0050 if i % 2 == 0 else 0.0030
        k.ribbon([(-0.0100, y), (-0.0100 + L, y)], 0.0010, 0.0040, 0.0003, WHITE)
    C = (0.0, 0.030)
    k.begin("Reticle", anim="Spin", axis="Z", speed=40, pivot=(C[0], C[1], 0.0), note="reticle ring turns 40 deg/s, snaps 90 deg + zoom pulse when the knife locks a target")
    k.ring(C[0], C[1], 0.0400, 0.0330, 0.0056, 0.0009, GUN, inner=NAVY, n=40)
    k.ring(C[0], C[1], 0.0412, 0.0390, 0.0060, 0.0, BRASS, n=40, ink=False)
    k.ring(C[0], C[1], 0.0322, 0.0306, 0.0050, 0.0, n=40, ink=False, glow=True, hull=False)
    for i in range(4):                                                                       # 4 cross posts + mil dots
        a = math.pi / 4 + math.pi / 2 * i; d = Vector((math.cos(a), math.sin(a))); tg = Vector((-d.y, d.x)); c = Vector(C)
        k.slab(ccw([tuple(c + d * 0.0330 + tg * 0.0024), tuple(c + d * 0.0330 - tg * 0.0024), tuple(c + d * 0.0175)]), 0.0040, 0.0006, BRASS)
        k.slab(ccw([tuple(c + d * 0.0400 + tg * 0.0040), tuple(c + d * 0.0400 - tg * 0.0040), tuple(c + d * 0.0470 - tg * 0.0024), tuple(c + d * 0.0470 + tg * 0.0024)]), 0.0060, 0.0008, GUN)
        for r in (0.0215, 0.0265):
            p = c + d * r
            k.plate(circle(p.x, p.y, 0.0012, 6), 0.0042, 0.0004, 0.0, BLUE, ink=False, glow=True)
    k.end()
    k.ring(C[0], C[1], 0.0120, 0.0, 0.0060, 0.0008, GUN, n=16)
    k.ring(C[0], C[1], 0.0108, 0.0086, 0.0066, 0.0, BRASS, n=16, ink=False)
    gm = k.plate(circle(C[0], C[1], 0.0062, 12), 0.0064, 0.0008, 0.0, RED, ink=False, glow=True); to_gem(k, gm)
    k.plate(circle(C[0], C[1], 0.0024, 8), 0.0072, 0.0006, 0.0, BLUE, ink=False, glow=True)
    grip(k, -0.098, 0.000, GUN, NAVY, BRASS, rx=0.0120, rz=0.0106, tilts=(0.0,))
    for s in (1,):                                                                            # cartridge bandolier
        for i in range(3):
            y = -0.020 - 0.022 * i
            k.slab(stadium(0.0128, y, 0.0128, y - 0.014, 0.0034, n=4), 0.0040, 0.0006, BRASS)
            k.slab(ccw([(0.0100, y + 0.0, ), (0.0156, y), (0.0150, y + 0.004), (0.0128, y + 0.008), (0.0106, y + 0.004)]), 0.0042, 0.0005, RED)
    # pommel: big cartridge base
    k.tube(-0.112, -0.096, 0.0130, 0.0118, BRASS, n=14)
    k.tube(-0.118, -0.112, 0.0146, 0.0132, BRASS, n=14)
    k.plate(circle(0.0, -0.110, 0.0050, 10), 0.0124, 0.0008, 0.0004, STEEL)
    return fin(k, TIP)

# =====================================================================================================
# ROYAL STILETTO (base H v4: long thin double edge, ornate guard). Tip ~ (0, 0.236)
# =====================================================================================================
# S-A HUMMINGBIRD: the stiletto IS the beak of a jewel hummingbird; wings buzz at the guard, forked tail = pommel.
def build_humming():
    k = KitK2("Sti_MP_Humming", "humming"); TIP = (0.006, 0.238)
    path = lambda t: (0.006 * t ** 2, 0.036 + 0.202 * t)
    W = lambda t: 0.0082 * (1 - t ** 1.4) * (0.75 + 0.25 * sm(t / 0.12)) + 0.0002
    T = lambda t: 0.0036 * (1 - t) ** 0.6 + 0.0004
    cblade(k, path, [0, .05, .12, .22, .34, .46, .58, .7, .8, .88, .94, 1], W, W, T, edge=STEEL, face=GUN, inlay=BRASS)
    k.gline(path, [0.05, 0.2, 0.4, 0.6, 0.75], lambda t: 0.0011, lambda t: T(t) + 0.0006)
    k.plate(ccw([(0.0045, 0.214), (0.006, 0.238), (0.0075, 0.214)]), T(0.9), 0.0004, 0.0, BRASS, ink=False)
    # head
    k.slab(ell(0.0, 0.018, 0.0205, 0.0230, 0.0, 18), 0.0095, 0.0012, BLUE)
    k.plate(ell(-0.006, 0.022, 0.0100, 0.0130, 0.3, 12), 0.0090, 0.0006, 0.0004, NAVY)
    k.plate(ell(0.0105, 0.016, 0.0085, 0.0140, -0.35, 14), 0.0090, 0.0010, 0.0, RED, ink=False, glow=True)     # gorget
    k.plate(ell(-0.005, 0.026, 0.0052, 0.0052, 0.0, 12), 0.0096, 0.0006, 0.0004, WHITE)
    gm = k.plate(circle(-0.005, 0.026, 0.0034, 10), 0.0100, 0.0008, 0.0, RED, ink=False, glow=True); to_gem(k, gm)
    k.slab(ccw([(-0.0045, 0.032), (0.0045, 0.032), (0.0060, 0.040), (0.0, 0.044), (-0.0060, 0.040)]), 0.0052, 0.0008, BRASS)  # beak collar
    # body = handle (emerald scale wraps), tail fork = pommel
    grip(k, -0.092, 0.000, NAVY, BLUE, BRASS, rx=0.0118, rz=0.0104, count=6, tilts=(-0.35,))
    k.tube(-0.100, -0.090, 0.0124, 0.0110, BRASS, n=12)
    for (a, L, m) in ((math.radians(-120), 0.040, NAVY), (math.radians(-60), 0.040, NAVY), (math.radians(-100), 0.034, BLUE), (math.radians(-80), 0.034, BLUE)):
        b = (0.0, -0.098); tp = (b[0] + L * math.cos(a), b[1] + L * math.sin(a))
        lp, _ = leaf_poly(b, tp, 0.0110, bend=0.0, n=7)
        k.slab(lp, 0.0030, 0.0006, m)
        k.plate(leaf_poly(b, tp, 0.0040, n=6)[0], 0.0032, 0.0004, 0.0, BRASS, ink=False)
    # wings: two raised wings at the back of the head + glowing motion-blur fans
    k.begin("Wings", anim="Sway", axis="Y", amp=35, freq=14, pivot=(-0.014, 0.004, 0.0), note="wings flutter +-35 deg 14 Hz (blur): in hand slow 3 Hz, on throw fast")
    b = Vector((-0.014, 0.004))
    for (z, sc, m1, m2) in ((0.0046, 1.0, BLUE, NAVY), (-0.0046, 0.86, NAVY, GUN)):
        for j, (ang, L, W_) in enumerate(((-2.30, 0.064, 0.018), (-2.00, 0.058, 0.016), (-1.72, 0.046, 0.014), (-1.45, 0.034, 0.012))):
            t_ = b + Vector((math.cos(ang), math.sin(ang))) * L * sc
            lp, mid = leaf_poly(tuple(b), tuple(t_), W_ * sc, bend=0.12, n=9, pw=0.55)
            k.slab(lp, 0.0012, 0.0004, m1 if j % 2 == 0 else m2, zc=z + 0.0006 * j * (1 if z > 0 else -1))
            k.plate(leaf_poly(tuple(b + (t_ - b) * 0.15), tuple(t_), W_ * sc * 0.30, bend=0.12, n=7)[0], abs(z) + 0.0012 + 0.0006 * j, 0.0003, 0.0, BRASS, ink=False, both=(z > 0))
        tip_ = b + Vector((math.cos(-2.15), math.sin(-2.15))) * 0.070 * sc
        glow_strip(k, [tuple(b + (tip_ - b) * f + Vector((-0.004, 0.003)) * math.sin(math.pi * f)) for f in (0.35, 0.55, 0.75, 0.92)], [0.0016, 0.0020, 0.0016, 0.0006], 0.0004).data.transform(Matrix.Translation((0, 0, z * 1.8)))
    k.end()
    return fin(k, TIP, grip=(0.0, -0.040))

# S-B CHANDELIER: guard = a palace crystal chandelier (gold arms, candle flames, hanging prisms); crystal blade; crystal-drop pommel.
def build_chandelier():
    k = KitK2("Sti_MP_Chandelier", "chandelier"); TIP = (0.0, 0.238)
    path = lambda t: (0.0, 0.036 + 0.202 * t)
    W = lambda t: 0.0098 * (1 - t ** 1.25) + 0.0002
    T = lambda t: 0.0044 * (1 - t) ** 0.5 + 0.0004
    cblade(k, path, [0, .06, .14, .26, .4, .54, .68, .8, .9, .96, 1], W, W, T, edge=WHITE, face=BLUE, inlay=WHITE)
    k.gline(path, [0.04, 0.2, 0.4, 0.6, 0.78], lambda t: 0.0010, lambda t: T(t) + 0.0006)
    C = (0.0, 0.022)
    k.ring(C[0], C[1], 0.0130, 0.0, 0.0070, 0.0009, BRASS, n=20)
    k.ring(C[0], C[1], 0.0100, 0.0070, 0.0076, 0.0, NAVY, n=20, ink=False)
    gm = k.plate(circle(C[0], C[1], 0.0062, 8, a0=math.pi / 8), 0.0076, 0.0012, 0.0, RED, ink=False, glow=True); to_gem(k, gm)
    for s in (1, -1):
        for (a_end, yend) in ((0.034, 0.030), (0.046, 0.004)):
            arm = [(s * 0.010, C[1] + 0.000), (s * 0.020, C[1] - 0.010), (s * (a_end - 0.006), yend - 0.012), (s * a_end, yend - 0.004), (s * a_end, yend)]
            taper_strip(k, arm, 0.0056, 0.0042, 0.0036, BRASS)
            k.slab(stadium(s * a_end, yend, s * a_end, yend + 0.004, 0.0038, n=5), 0.0040, 0.0007, BRASS)       # candle cup
            k.slab(rect(s * a_end - 0.0028, yend + 0.004, s * a_end + 0.0028, yend + 0.014), 0.0030, 0.0005, RED)  # candle
            fl = leaf_poly((s * a_end, yend + 0.014), (s * a_end, yend + 0.030), 0.0084, n=7)[0]
            g = k.slab(fl, 0.0018, 0.0, BLUE, hull=False, glow=True, ink=False)
        k.slab(ccw([(s * 0.010, C[1] - 0.004), (s * 0.030, C[1] - 0.022), (s * 0.026, C[1] - 0.024), (s * 0.008, C[1] - 0.010)]), 0.0028, 0.0005, BRASS)
    k.begin("Prisms", anim="Sway", axis="Z", amp=8, freq=1.1, pivot=(0.0, 0.010, 0.0), note="crystal drops swing +-8 deg 1.1 Hz, chime + glint on throw")
    for s in (1, -1):
        for (x0, y0, L) in ((0.026, 0.008, 0.020), (0.042, -0.008, 0.024), (0.014, -0.004, 0.015)):
            k.ribbon([(s * x0, y0), (s * x0, y0 - 0.006)], 0.0008, 0.0010, 0.0003, BRASS)
            cp = ccw([(s * x0, y0 - 0.006), (s * x0 + 0.0046, y0 - 0.006 - L * 0.35), (s * x0, y0 - 0.006 - L), (s * x0 - 0.0046, y0 - 0.006 - L * 0.35)])
            k.slab(cp, 0.0022, 0.0005, WHITE)
            g = k.plate(ccw([(s * x0, y0 - 0.008), (s * x0 + 0.0020, y0 - 0.006 - L * 0.35), (s * x0, y0 - 0.006 - L * 0.8)]), 0.0024, 0.0004, 0.0, RED, ink=False, glow=True)
            to_gem(k, g)
        sw = [(s * (0.012 + 0.030 * f), C[1] - 0.012 - 0.012 * math.sin(math.pi * f) - 0.006 * f) for f in [i / 7 for i in range(8)]]
        for p in sw: k.slab(circle(p[0], p[1], 0.0016, 6), 0.0018, 0.0004, WHITE)
    k.end()
    grip(k, -0.090, 0.006, NAVY, WRAP, BRASS, rx=0.0108, rz=0.0096, tilts=(0.4, -0.4))
    k.tube(-0.100, -0.088, 0.0122, 0.0110, BRASS, n=12)
    k.slab(ccw([(0.0, -0.100), (0.0120, -0.110), (0.0, -0.132), (-0.0120, -0.110)]), 0.0070, 0.0010, WHITE)   # crystal drop pommel
    g = k.plate(ccw([(0.0, -0.104), (0.0070, -0.111), (0.0, -0.126), (-0.0070, -0.111)]), 0.0070, 0.0008, 0.0, RED, ink=False, glow=True); to_gem(k, g)
    return fin(k, TIP, grip=(0.0, -0.040))

# S-C UNICORN: the stiletto IS a spiral unicorn horn (pearl + gold twist, sparkle helix); guard = unicorn head; rainbow mane streams back.
def build_unicorn():
    k = KitK2("Sti_MP_Unicorn", "unicorn"); TIP = (0.0, 0.240)
    y0, y1 = 0.030, 0.240; n = 16; rings2 = []; ts = [i / 22 for i in range(23)]
    for t in ts:
        r = 0.0110 * (1 - t) ** 0.85 + 0.0003; tw = 2.75 * 2 * math.pi * t; ring = []
        for i in range(n):
            a0_ = 2 * math.pi * i / n; rr = r * (1.0 + 0.16 * math.cos(2 * a0_))
            ring.append((rr * math.cos(a0_ + tw), y0 + (y1 - y0) * t, rr * math.sin(a0_ + tw) * 0.80))
        rings2.append(ring)
    mats = [WHITE, WHITE, WHITE, BRASS] * 4
    k.loft(rings2, lambda i: mats[i], cap0=WHITE, cap1=None)
    ghelix(k, 0.040, 0.226, 2.4, lambda f: 0.0118 * (1 - f) ** 0.85 + 0.0015, lambda f: (0.0118 * (1 - f) ** 0.85 + 0.0015) * 0.8,
           0.0011, a0=0.5, taper=lambda f: (1.0 - 0.6 * f))
    # head: profile facing +Y, horn from the forehead, muzzle forward-down, ear back
    hd = ccw([(-0.014, 0.032), (-0.004, 0.034), (0.008, 0.040), (0.022, 0.048), (0.032, 0.050), (0.038, 0.044), (0.036, 0.034),
              (0.026, 0.024), (0.022, 0.008), (0.016, -0.008), (0.004, -0.014), (-0.012, -0.010), (-0.020, 0.004), (-0.020, 0.020)])
    k.slab(hd, 0.0080, 0.0012, WHITE)
    k.plate(ccw([(0.022, 0.044), (0.032, 0.048), (0.036, 0.042), (0.034, 0.034), (0.026, 0.032)]), 0.0080, 0.0006, 0.0004, RED)   # muzzle blush
    k.plate(circle(0.030, 0.043, 0.0016, 8), 0.0086, 0.0004, 0.0, NAVY, ink=False)
    k.plate(ell(0.004, 0.024, 0.0062, 0.0046, -0.5, 12), 0.0080, 0.0006, 0.0004, GUN)                                          # eye
    gm = k.plate(circle(0.0045, 0.0245, 0.0028, 10), 0.0086, 0.0008, 0.0, RED, ink=False, glow=True); to_gem(k, gm)
    k.plate(circle(0.0025, 0.0265, 0.0010, 6), 0.0096, 0.0004, 0.0, WHITE, ink=False)
    k.slab(ccw([(-0.016, 0.012), (-0.030, 0.006), (-0.036, -0.004), (-0.024, 0.000), (-0.014, 0.004)]), 0.0050, 0.0007, WHITE)   # ear
    k.plate(ccw([(-0.018, 0.010), (-0.030, 0.005), (-0.022, 0.003)]), 0.0052, 0.0004, 0.0, RED, ink=False)
    k.slab(ccw([(-0.012, 0.030), (0.010, 0.030), (0.012, 0.036), (-0.010, 0.038)]), 0.0090, 0.0008, BRASS)                      # gold browband
    for x in (-0.006, 0.004):
        k.plate(circle(x, 0.034, 0.0020, 6), 0.0094, 0.0005, 0.0, BLUE, ink=False, glow=True)
    k.slab(ccw([(0.014, -0.010), (0.020, 0.004), (0.010, 0.010), (-0.006, 0.006), (-0.010, -0.010)]), 0.0060, 0.0008, BRASS)     # gold bridle cheek
    # mane: rainbow locks streaming back along the top of the handle (close)
    k.begin("Mane", anim="Sway", axis="Z", amp=6, freq=1.3, pivot=(-0.018, 0.000, 0.0), note="mane locks ripple +-6 deg 1.3 Hz (staggered phase per lock); stream straight back on throw")
    for (x0, y0_, L, w, m, ph) in ((-0.016, 0.026, 0.092, 0.016, RED, 0.0), (-0.022, 0.012, 0.086, 0.015, BRASS, 1.0),
                                     (-0.026, -0.002, 0.080, 0.014, BLUE, 2.0), (-0.026, -0.016, 0.070, 0.012, NAVY, 3.0)):
        pts = [(x0 - 0.012 * f - 0.006 * math.sin(2 * math.pi * 1.1 * f + ph), y0_ - L * f) for f in [i / 12 for i in range(13)]]
        curve_strip(k, pts, [w * (1 - 0.75 * (i / 12)) + 0.0015 for i in range(13)], 0.0052 - 0.0006 * ph, 0.0006, m)
        glow_strip(k, [(p[0] - 0.0, p[1]) for p in pts[2:10]], 0.0012, 0.0052 - 0.0006 * ph + 0.0004)
    k.end()
    grip(k, -0.092, -0.010, WHITE, WRAP, BRASS, rx=0.0106, rz=0.0094, tilts=(0.35,))
    k.tube(-0.102, -0.090, 0.0118, 0.0106, BRASS, n=12)
    k.slab(star_poly(0.0, -0.114, [0.0130, 0.0100] * 2 + [0.0130], 0.0058, a0=-math.pi / 2), 0.0056, 0.0009, BRASS)
    g = k.plate(circle(0.0, -0.114, 0.0040, 10), 0.0058, 0.0008, 0.0, RED, ink=False, glow=True); to_gem(k, g)
    return fin(k, TIP, grip=(0.0, -0.040))

# =====================================================================================================
# DRAGON (base M v5: double-edged dagger, wing guard, dragon-head pommel). Tip ~ (0, 0.230)
# =====================================================================================================
# D-A BREATH: the dragon head moves to the guard and BREATHES the blade — a steel spike wrapped in violet flame tongues.
def build_breath():
    k = KitK2("Dra_MP_Breath", "breath"); TIP = (0.0, 0.236)
    path = lambda t: (0.0, 0.030 + 0.206 * t)
    W0 = lambda t: 0.0072 * (1 - t ** 1.2) + 0.0002
    T = lambda t: 0.0036 * (1 - t) ** 0.5 + 0.0004
    cblade(k, path, [0, .08, .2, .35, .5, .65, .8, .9, 1], W0, W0, T, edge=STEEL, face=NAVY, inlay=BRASS)
    # flame jet: wavy glowing envelope + white-pink core
    Wf = lambda t: (0.0190 * (1 - t ** 1.25) * (0.50 + 0.50 * sm(t / 0.16)) * (0.80 + 0.32 * abs(math.sin(9 * math.pi * t)) ** 2 * (1 - t))) + 0.0003
    ts = [i / 60 for i in range(61)]
    k.blade(path, ts, lambda t: asec(Wf(t), Wf(t), T(t) * 0.55 + 0.0008), hull=False, glow=True)
    for s in (1, -1):                                                                              # flame tongues peeling back
        for (y, L, a) in ((0.062, 0.030, 0.75), (0.094, 0.028, 0.70), (0.128, 0.024, 0.65), (0.162, 0.018, 0.6)):
            w = Wf((y - 0.030) / 0.206)
            b = (s * w * 0.8, y); tp = (s * (w * 0.8 + L * math.sin(a)), y - L * math.cos(a) * 0.6)
            g = k.slab(leaf_poly(b, tp, 0.0070, bend=-0.25 * s, n=7)[0], 0.0010, 0.0, BLUE, hull=False, glow=True, ink=False)
    core = k.blade(path, ts[:-3] + [0.92], lambda t: asec(Wf(t) * 0.16 + 0.0005, Wf(t) * 0.16 + 0.0005, T(t) + 0.0004), hull=False, glow=True)
    to_gem(k, core)
    k.begin("Jaw", anim="Sway", axis="Z", amp=4, freq=0.6, pivot=(0.0, 0.0, 0.0), note="head breathes: jaw/flame scale pulse 1.0<->1.08, flames flicker; ROAR burst on throw")
    dhead(k, (0.0, 0.040), 0.0, 1.0, g=0.010, skull=GUN, jaw=NAVY, horn=BRASS, teeth=WHITE, crest=RED, h=0.0070)
    k.end()
    grip(k, -0.100, -0.012, GUN, NAVY, BRASS, rx=0.0112, rz=0.0100, tilts=(0.45,), count=7, ring_at=4)
    for i in range(6):                                                                        # gold chevron scales on the grip
        y = -0.020 - 0.013 * i
        k.ribbon([(-0.0110, y), (0.0, y - 0.004), (0.0110, y)], 0.0018, 0.0108, 0.0004, BRASS)
    # tail pommel: curled spade tail
    tail = [(0.0, -0.100), (0.006, -0.114), (0.016, -0.120), (0.024, -0.112)]
    taper_strip(k, tail, 0.0110, 0.0060, 0.0050, GUN)
    k.slab(ccw([(0.020, -0.110), (0.034, -0.104), (0.036, -0.094), (0.026, -0.100), (0.024, -0.090), (0.018, -0.104)]), 0.0042, 0.0007, RED)
    k.plate(ccw([(0.022, -0.108), (0.032, -0.104), (0.026, -0.102)]), 0.0044, 0.0004, 0.0, BLUE, ink=False, glow=True)
    return fin(k, TIP, grip=(0.0, -0.040))

# D-B OUROBOROS: a golden dragon coils into a ring around the blade root, biting its own tail — the ring spins (endless chase).
def build_ouro():
    k = KitK2("Dra_MP_Ouro", "ouro"); TIP = (0.0, 0.230)
    path = lambda t: (0.0, 0.036 + 0.194 * t)
    W = lambda t: 0.0150 * (1 - t ** 1.15) * (0.8 + 0.2 * sm(t / 0.2)) + 0.0002
    T = lambda t: 0.0044 * (1 - t) ** 0.5 + 0.0004
    cblade(k, path, [0, .06, .14, .26, .4, .54, .68, .8, .9, .96, 1], W, W, T, edge=STEEL, face=NAVY, inlay=BRASS)
    for i in range(6):                                                                            # gold scale chevrons on the blade
        y = 0.060 + 0.020 * i; w = W((y - 0.036) / 0.194) * 0.55
        k.ribbon([(-w, y), (0.0, y + 0.006), (w, y)], 0.0016, T((y - 0.036) / 0.194) * 0.95, 0.0003, BRASS)
    k.gline(path, [0.05, 0.25, 0.45, 0.65, 0.8], lambda t: 0.0011, lambda t: T(t) + 0.0007)
    C = (0.0, 0.030); R = 0.040
    k.begin("Ouroboros", anim="Spin", axis="Z", speed=50, pivot=(C[0], C[1], 0.0), note="the coiled dragon ring turns 50 deg/s (chasing its tail); x4 on throw")
    a1 = math.radians(205); a0 = a1 - math.radians(318)
    body = arcpts(C[0], C[1], R, a1, a0, 40)                                                      # from neck (thick) to tail tip
    ws = [0.0130 * (1 - 0.78 * (i / 39)) + 0.0020 for i in range(40)]
    curve_strip(k, body, ws, 0.0060, 0.0009, BRASS)
    belly = arcpts(C[0], C[1], R - 0.0030, a1 - 0.06, a0 + 0.10, 34)
    curve_strip(k, belly, [0.0045 * (1 - 0.7 * (i / 33)) + 0.0010 for i in range(34)], 0.0064, 0.0004, NAVY, hull=False)
    for i in range(14):                                                                           # dorsal fins outward
        a = a1 - (a1 - a0) * (i + 0.5) / 15; d = Vector((math.cos(a), math.sin(a))); tg = Vector((-d.y, d.x))
        wloc = 0.0130 * (1 - 0.78 * (i + 0.5) / 15) + 0.002; b = Vector(C) + d * (R + wloc * 0.40)
        L = 0.0085 * (1 - 0.6 * i / 14) + 0.002
        k.slab(ccw([tuple(b + tg * 0.0040), tuple(b - tg * 0.0030), tuple(b + d * L + tg * 0.0046)]), 0.0032, 0.0005, RED)
    for i in range(10):
        a = a1 - (a1 - a0) * (i + 0.5) / 10; p = Vector(C) + Vector((math.cos(a), math.sin(a))) * (R + 0.0010)
        k.plate(circle(p.x, p.y, 0.0014, 6), 0.0068, 0.0004, 0.0, BLUE, ink=False, glow=True)
    # head at a1 end, facing along the ring (towards the tail at a0)
    hp = Vector(C) + Vector((math.cos(a1), math.sin(a1))) * R
    ang = a1 + math.pi / 2 - math.pi / 2
    tg = Vector((-math.sin(a1), math.cos(a1)))           # direction of increasing angle -> towards the tail tip
    dhead(k, tuple(hp + tg * 0.030), math.atan2(tg.y, tg.x) - math.pi / 2, 0.80, g=0.004, skull=BRASS, jaw=NAVY, horn=WHITE,
          teeth=WHITE, crest=RED, h=0.0090)
    k.end()
    grip(k, -0.096, 0.000, GUN, BRASS, BRASS, rx=0.0112, rz=0.0100, tilts=(0.35, -0.35))
    k.tube(-0.106, -0.094, 0.0124, 0.0112, BRASS, n=12)
    for i in range(3):                                                                            # talons holding the pearl
        a = math.radians(-90 + (i - 1) * 55); b = Vector((0.0, -0.106)); d = Vector((math.cos(a), math.sin(a)))
        pts = [tuple(b + d * 0.004), tuple(b + d * 0.014 + Vector((0, -0.004))), tuple(b + d * 0.020 + Vector((0, -0.012)))]
        taper_strip(k, pts, 0.0050, 0.0012, 0.0040, BRASS)
    k.begin("Pearl", anim="Pulse", amp=0.10, freq=0.8, pivot=(0.0, -0.122, 0.0), note="dragon pearl pulses 1.00<->1.10 0.8 Hz")
    k.ring(0.0, -0.122, 0.0110, 0.0, 0.0070, 0.0008, WHITE, n=18)
    g = k.plate(circle(0.0, -0.122, 0.0072, 14), 0.0072, 0.0010, 0.0, BLUE, ink=False, glow=True)
    k.end()
    return fin(k, TIP, grip=(0.0, -0.040))

# D-C HYDRA: three dragon heads burst from the guard; the blade is a wavy kris dripping acid from the centre maw.
def build_hydra():
    k = KitK2("Dra_MP_Hydra", "hydra"); TIP = (0.0, 0.232)
    path = lambda t: (0.0042 * math.sin(4.5 * math.pi * t) * (1 - t) ** 0.8, 0.040 + 0.192 * t)
    W = lambda t: 0.0115 * (1 - t ** 1.2) * (0.8 + 0.2 * sm(t / 0.15)) + 0.0002
    T = lambda t: 0.0042 * (1 - t) ** 0.5 + 0.0004
    cblade(k, path, [i / 24 for i in range(25)], W, W, T, edge=STEEL, face=NAVY, inlay=BLUE)
    k.gline(path, [i / 12 for i in range(1, 11)], lambda t: 0.0013, lambda t: T(t) + 0.0006)
    for (x, y, L) in ((0.010, 0.082, 0.014), (-0.009, 0.120, 0.010), (0.008, 0.160, 0.008)):          # acid drips off the edge
        g = k.slab(ccw([(x - 0.0016, y), (x + 0.0016 * (1 if x > 0 else -1) + (0.0 if x > 0 else 0.0), y + 0.002), (x + (L if x > 0 else -L) * 0.4, y - 0.004),
                        (x + (L if x > 0 else -L), y - 0.008), (x + (L if x > 0 else -L) * 0.4, y - 0.010)]), 0.0014, 0.0, BLUE, hull=False, glow=True, ink=False)
    dhead(k, (0.0, 0.048), 0.0, 0.92, g=0.010, skull=NAVY, jaw=GUN, horn=BRASS, teeth=WHITE, crest=RED, h=0.0068)
    for (nm, s) in (("HeadUp", -1), ("HeadDown", 1)):
        k.begin(nm, anim="Sway", axis="Z", amp=6, freq=0.9 if s < 0 else 1.1, pivot=(s * 0.016, 0.004, 0.0),
                note="side head sways +-6 deg (own phase); snaps forward + hiss on throw")
        neck = [(s * 0.012, -0.004), (s * 0.028, 0.002), (s * 0.038, 0.016), (s * 0.040, 0.030)]
        taper_strip(k, neck, 0.0120, 0.0090, 0.0050, NAVY)
        for i in range(3):
            p = Vector(neck[i]).lerp(Vector(neck[i + 1]), 0.5)
            k.plate(circle(p.x, p.y, 0.0022, 6), 0.0052, 0.0005, 0.0003, BLUE)
        dhead(k, (s * 0.040, 0.052), s * -0.35, 0.62, g=0.003, skull=NAVY, jaw=GUN, horn=BRASS, teeth=WHITE, crest=RED, h=0.0068, horns=False)
        k.end()
    grip(k, -0.098, -0.006, GUN, NAVY, BRASS, rx=0.0114, rz=0.0102, tilts=(0.4,))
    for i in range(6):
        y = -0.014 - 0.013 * i
        k.ribbon([(-0.0110, y), (0.0, y - 0.004), (0.0110, y)], 0.0018, 0.0108, 0.0004, BLUE)
    k.tube(-0.108, -0.096, 0.0126, 0.0114, BRASS, n=12)
    k.slab(ccw([(0.0, -0.106), (0.012, -0.116), (0.006, -0.130), (0.0, -0.124), (-0.006, -0.130), (-0.012, -0.116)]), 0.0060, 0.0008, RED)
    g = k.plate(circle(0.0, -0.117, 0.0038, 10), 0.0064, 0.0008, 0.0, RED, ink=False, glow=True); to_gem(k, g)
    return fin(k, TIP, grip=(0.0, -0.040))

MP2 = {"Tac_MP_Ripper": (build_ripper, "T1_ripper"), "Tac_MP_Trap": (build_trap, "T2_trap"), "Tac_MP_Deadeye": (build_deadeye, "T3_deadeye"),
       "Sti_MP_Humming": (build_humming, "S1_hummingbird"), "Sti_MP_Chandelier": (build_chandelier, "S2_chandelier"), "Sti_MP_Unicorn": (build_unicorn, "S3_unicorn"),
       "Dra_MP_Breath": (build_breath, "D1_breath"), "Dra_MP_Ouro": (build_ouro, "D2_ouroboros"), "Dra_MP_Hydra": (build_hydra, "D3_hydra")}
def mp2_build(tags):
    for c in list(bpy.data.collections):
        if c.name.startswith("KN2_") and c.name[4:] in tags:
            for o in list(c.objects): bpy.data.objects.remove(o, do_unlink=True)
    for m in list(bpy.data.meshes):
        if m.users == 0: bpy.data.meshes.remove(m)
    st = {}
    for t in tags:
        MP2[t][0](); st[t] = stats(t)
    return st
def mp2_render(tag, samples=24, res=(1600, 1000), modes=("hero", "side")):
    for mode in modes:
        render(tag, mode, OUT2 + rf"\{MP2[tag][1]}_{mode}.png", res=res, samples=samples)
