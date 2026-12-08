# shapes v5: 10 silhouette blockouts (flat colours, base-skin palette). Length +Y, tip +Y, side = XY plane.
# run inside Blender:  exec(open(r"C:\Projects\Roblox\BladeArena\tools\blender\sv5_build.py").read())
import bpy, bmesh, math
ROOT = r"C:\Projects\Roblox\BladeArena"
HEX = dict(STEEL="#B0BEDC", STEEL_L="#EEF3FF", STEEL_D="#7E8AB0", BRASS="#EE9216", BRASS_L="#FFD84A", BRASS_D="#B45A0C",
           NAVY="#1E3A98", NAVY_L="#4677E8", GUN="#323A58", CYAN="#30E2FF", BLUE="#1C6CFF", RED="#D0182C",
           EMER="#18F08A", AMBER="#FF8A1C", VIOL="#A04CFF", PINK="#FF3C8C", WHITE="#E2E8F8")
def lin(h):
    c = [int(h[i:i+2], 16) / 255 for i in (1, 3, 5)]
    return [x / 12.92 if x <= 0.04045 else ((x + 0.055) / 1.055) ** 2.4 for x in c]
MATS = {}
def mat(k):
    if k not in MATS:
        m = bpy.data.materials.new("SV5_" + k); m.diffuse_color = (*lin(HEX[k]), 1); MATS[k] = m
    return MATS[k]
COLL = None; CUR = ""; CNT = [0]
def _obj(me, col):
    CNT[0] += 1
    o = bpy.data.objects.new(f"{CUR}_{CNT[0]:02d}_{col}", me); o.data.materials.append(mat(col)); COLL.objects.link(o); return o
def poly(pts, col, z=0.0):
    me = bpy.data.meshes.new("m"); bm = bmesh.new()
    vs = [bm.verts.new((x, y, z)) for x, y in pts]; bm.faces.new(vs); bm.to_mesh(me); bm.free(); return _obj(me, col)
def sym(half, cx=0.0):  # half: right-side points (x>=0) from tip down to base; returns full mirrored polygon
    r = [(cx + x, y) for x, y in half]; l = [(cx - x, y) for x, y in reversed(half) if x > 1e-6]
    return r + l
def circ(cx, cy, r, n=28, sx=1.0):
    return [(cx + sx * r * math.cos(2 * math.pi * i / n), cy + r * math.sin(2 * math.pi * i / n)) for i in range(n)]
def ring(cx, cy, ro, ri, col, z, n=32):
    me = bpy.data.meshes.new("m"); bm = bmesh.new()
    o = [bm.verts.new((cx + ro * math.cos(2 * math.pi * i / n), cy + ro * math.sin(2 * math.pi * i / n), z)) for i in range(n)]
    i_ = [bm.verts.new((cx + ri * math.cos(2 * math.pi * i / n), cy + ri * math.sin(2 * math.pi * i / n), z)) for i in range(n)]
    for k in range(n): bm.faces.new((o[k], o[(k + 1) % n], i_[(k + 1) % n], i_[k]))
    bm.to_mesh(me); bm.free(); return _obj(me, col)
def rect(x0, y0, x1, y1, col, z, sl=0.0):  # sl: slant (x offset of top edge)
    return poly([(x0, y0), (x1, y0), (x1 + sl, y1), (x0 + sl, y1)], col, z)
def gem(cx, cy, r, col, z, bez="BRASS_L"):
    poly(circ(cx, cy, r * 1.35, 24), bez, z); poly(circ(cx, cy, r, 6), col, z + 0.001); poly(circ(cx - r * .3, cy + r * .3, r * .3, 8), "WHITE", z + 0.002)
def curve_blade(y0, y1, wfun, cfun, n=24):  # centreline cfun(t), half-width wfun(t), t 0..1 base->tip
    R, L = [], []
    for i in range(n + 1):
        t = i / n; y = y0 + (y1 - y0) * t; c = cfun(t); w = wfun(t); R.append((c + w, y)); L.append((c - w, y))
    return R + list(reversed(L[:-1]))
def strip(y0, y1, cfun, wfun, col, z, n=16):
    return poly(curve_blade(y0, y1, wfun, cfun, n), col, z)
def bands(x0, x1, y0, y1, col, z, step=0.014, th=0.005, sl=0.006):
    y = y0
    while y + th + 0.001 < y1: rect(x0, y, x1, y + th, col, z, sl); y += step

# ---------------- knives ----------------
def k1_hunter():
    blade = [(-0.026, 0.050), (0.036, 0.050), (0.040, 0.100), (0.039, 0.150), (0.033, 0.195), (0.019, 0.232), (-0.004, 0.262),
             (-0.012, 0.240), (-0.020, 0.215), (-0.026, 0.190)]
    poly(blade, "STEEL", 0)
    poly([(0.026, 0.056), (0.036, 0.056), (0.040, 0.100), (0.039, 0.150), (0.033, 0.195), (0.019, 0.232), (0.006, 0.249),
          (0.012, 0.228), (0.024, 0.193), (0.029, 0.150), (0.030, 0.100)], "STEEL_L", .001)
    poly([(-0.026, 0.050), (-0.006, 0.050), (-0.006, 0.105), (-0.026, 0.125)], "NAVY", .001)
    poly(circ(-0.016, 0.068, 0.0045, 12), "BRASS_L", .002)
    poly([(-0.003, 0.070), (0.003, 0.070), (0.003, 0.200), (0.000, 0.214), (-0.003, 0.200)], "CYAN", .002)
    poly([(-0.060, 0.022), (-0.070, 0.044), (-0.056, 0.062), (0.064, 0.062), (0.078, 0.044), (0.068, 0.022), (0.044, 0.034), (-0.036, 0.034)], "BRASS", .003)
    poly([(-0.030, 0.038), (0.038, 0.038), (0.046, 0.048), (0.038, 0.058), (-0.030, 0.058), (-0.038, 0.048)], "NAVY", .004)
    gem(0.004, 0.048, 0.0085, "AMBER", .005)
    poly([(-0.016, 0.034), (0.024, 0.034), (0.020, -0.010), (0.024, -0.060), (-0.016, -0.060), (-0.012, -0.010)], "NAVY", .002)
    for y in (-0.004, -0.032): rect(-0.016, y, 0.024, y + 0.008, "BRASS", .003)
    poly([(-0.022, -0.058), (0.030, -0.058), (0.034, -0.074), (0.020, -0.098), (-0.012, -0.098), (-0.026, -0.074)], "BRASS", .003)
    ring(0.004, -0.076, 0.0125, 0.0085, "CYAN", .004); gem(0.004, -0.076, 0.006, "AMBER", .005, bez="BRASS_D")

def k2_fang():
    c = lambda t: 0.004 + 0.034 * t ** 2.2
    strip(0.045, 0.268, c, lambda t: 0.034 * (1 - t ** 1.5) ** 0.9, "STEEL", 0, 28)
    strip(0.052, 0.250, lambda t: c(t) + 0.020 * (1 - t ** 1.5) ** 0.9, lambda t: 0.009 * (1 - t ** 1.5), "STEEL_L", .001, 24)
    strip(0.070, 0.200, lambda t: c(0.11 + 0.69 * t) - 0.004, lambda t: 0.0028 * (1 - t * .5), "CYAN", .002)
    poly([(-0.044, 0.026), (0.050, 0.026), (0.054, 0.042), (0.036, 0.060), (-0.030, 0.060), (-0.048, 0.042)], "BRASS", .003)
    poly([(-0.030, 0.034), (0.036, 0.034), (0.040, 0.044), (0.030, 0.053), (-0.024, 0.053), (-0.034, 0.044)], "NAVY", .004)
    gem(0.003, 0.044, 0.0075, "RED", .005)
    poly([(-0.018, 0.028), (0.022, 0.028), (0.017, -0.072), (-0.015, -0.072)], "GUN", .002)
    bands(-0.017, 0.020, -0.066, 0.024, "NAVY_L", .003, 0.016, 0.007, 0.008)
    poly([(-0.022, -0.068), (0.024, -0.068), (0.026, -0.080), (-0.024, -0.080)], "BRASS", .003)
    c2 = lambda t: 0.001 - 0.020 * t ** 2
    poly(curve_blade(-0.078, -0.112, lambda t: 0.020 * (1 - t ** 1.4), c2, 14), "BRASS_L", .004)

def k3_feather():
    c = lambda t: 0.002 + 0.010 * t ** 2
    R = lambda t: 0.036 * math.sin(math.pi * min(1, t) ** 0.75) ** 0.8 + 0.006 * (1 - t)
    L = lambda t: 0.020 * math.sin(math.pi * min(1, t) ** 0.85) ** 0.8 + 0.006 * (1 - t)
    pts = []; n = 30; y0, y1 = 0.045, 0.285
    for i in range(n + 1): t = i / n; pts.append((c(t) + R(t), y0 + (y1 - y0) * t))
    for i in range(n - 1, -1, -1): t = i / n; pts.append((c(t) - L(t), y0 + (y1 - y0) * t))
    poly(pts, "STEEL", 0)
    lp = []
    for i in range(n + 1): t = i / n; lp.append((c(t), y0 + (y1 - y0) * t))
    for i in range(n - 1, -1, -1): t = i / n; lp.append((c(t) - L(t), y0 + (y1 - y0) * t))
    poly(lp, "NAVY_L", .001)
    for k, tt in enumerate((0.22, 0.38, 0.54, 0.70)):
        y = y0 + (y1 - y0) * tt; x = c(tt); w = R(tt + 0.05) * 0.75
        poly([(x, y - 0.006), (x, y - 0.002), (x + w, y - 0.020), (x + w, y - 0.024)], "CYAN", .002)
    strip(y0 - 0.005, y0 + (y1 - y0) * 0.93, lambda t: c(t * 0.93), lambda t: 0.0032 * (1 - t) + 0.0008, "BRASS_L", .003)
    rect(-0.020, 0.030, 0.024, 0.046, "BRASS", .004)
    rect(-0.016, 0.035, 0.020, 0.041, "CYAN", .005)
    poly([(-0.015, 0.032), (0.019, 0.032), (0.011, -0.075), (-0.007, -0.075)], "NAVY", .002)
    for i in range(6):
        y = 0.020 - i * 0.016; rect(-0.016 + i * .0013, y, 0.020 - i * .0013, y + 0.005, "BRASS", .003, 0.007)
    ring(0.002, -0.090, 0.018, 0.0095, "BRASS", .003); ring(0.002, -0.090, 0.0095, 0.0065, "CYAN", .004)

def k4_tanto():
    poly([(-0.021, 0.055), (0.025, 0.055), (0.025, 0.212), (-0.016, 0.266), (-0.021, 0.258)], "STEEL", 0)
    poly([(0.025, 0.212), (-0.016, 0.266), (-0.021, 0.258), (-0.021, 0.222)], "STEEL_L", .001)
    poly([(-0.021, 0.055), (-0.012, 0.055), (-0.012, 0.215), (-0.021, 0.222)], "STEEL_D", .001)
    rect(0.012, 0.068, 0.016, 0.205, "CYAN", .002)
    poly([(-0.023, 0.046), (0.027, 0.046), (0.029, 0.064), (-0.025, 0.064)], "BRASS_L", .003)
    poly([(-0.046, 0.030), (0.050, 0.030), (0.054, 0.036), (0.054, 0.044), (0.050, 0.049), (-0.046, 0.049), (-0.050, 0.044), (-0.050, 0.036)], "BRASS", .004)
    rect(-0.048, 0.037, 0.052, 0.042, "NAVY", .005)
    poly([(-0.018, 0.032), (0.022, 0.032), (0.021, -0.098), (-0.017, -0.098)], "NAVY", .002)
    y = 0.020
    while y > -0.090:
        poly([(0.002, y + 0.007), (0.013, y), (0.002, y - 0.007), (-0.009, y)], "BRASS_L", .003); y -= 0.018
    poly([(-0.020, -0.096), (0.024, -0.096), (0.024, -0.106), (0.018, -0.112), (-0.014, -0.112), (-0.020, -0.106)], "BRASS", .003)
    gem(0.002, -0.104, 0.004, "PINK", .004, bez="BRASS_D")

def k5_twin():
    c = lambda t: 0.010 * t ** 2
    poly(curve_blade(0.048, 0.250, lambda t: 0.028 * (1 - t ** 1.3) ** 0.85, c, 24), "STEEL", 0)
    strip(0.060, 0.215, lambda t: c(t * 0.8) + 0.002, lambda t: 0.0025, "CYAN", .002)
    c2 = lambda t: -0.012 * t ** 2
    poly(curve_blade(-0.050, -0.160, lambda t: 0.022 * (1 - t ** 1.3) ** 0.85, c2, 20), "STEEL", 0)
    strip(-0.060, -0.140, lambda t: c2(t * 0.8), lambda t: 0.002, "CYAN", .002)
    for s in (1, -1):
        yb = 0.040 if s > 0 else -0.042
        poly([(-0.040, yb), (-0.030, yb + s * 0.012), (0.030, yb + s * 0.012), (0.040, yb), (0.020, yb - s * 0.006), (-0.020, yb - s * 0.006)], "BRASS", .003)
    poly([(-0.016, 0.036), (0.016, 0.036), (0.016, -0.038), (-0.016, -0.038)], "NAVY", .002)
    bands(-0.016, 0.016, -0.034, 0.032, "BLUE", .003, 0.012, 0.005, 0.0)
    poly(sym([(0, 0.016), (0.020, 0), (0, -0.016)]), "BRASS", .004); gem(0, 0, 0.007, "VIOL", .005)

def k6_crescent():
    poly(sym([(0, 0.275), (0.020, 0.115), (0.013, 0.050)]), "STEEL", .002)
    poly([(0, 0.275), (0.0035, 0.115), (0, 0.060), (-0.0035, 0.115)], "NAVY", .003)
    poly([(0, 0.245), (0.0015, 0.130), (0, 0.090), (-0.0015, 0.130)], "CYAN", .004)
    R = 0.064; cy = 0.006; pts_o, pts_i = [], []
    for i in range(41):
        t = i / 40; a = math.radians(12 + 156 * t); th = 0.020 * math.sin(math.pi * t) ** 0.75 + 0.0008
        pts_o.append((R * math.cos(a), cy + R * math.sin(a))); pts_i.append(((R - th) * math.cos(a), cy + (R - th) * math.sin(a)))
    poly(pts_o + list(reversed(pts_i)), "BRASS", 0)
    pts_o2 = [(x * 0.97, cy + (y - cy) * 0.97) for x, y in pts_o[8:33]]; pts_i2 = [(x * 1.03, cy + (y - cy) * 1.03) for x, y in pts_i[8:33]]
    poly(pts_o2 + list(reversed(pts_i2)), "NAVY", .001)
    poly(circ(0, 0.040, 0.017, 24), "BRASS", .005); gem(0, 0.040, 0.008, "EMER", .006)
    poly([(-0.011, 0.026), (0.011, 0.026), (0.010, -0.072), (-0.010, -0.072)], "GUN", .002)
    bands(-0.011, 0.011, -0.070, 0.024, "BLUE", .003, 0.011, 0.006, 0.006)
    ring(0, -0.090, 0.021, 0.012, "BRASS", .003); ring(0, -0.090, 0.012, 0.0085, "CYAN", .004)

def k7_wing():
    poly(sym([(0, 0.265), (0.021, 0.170), (0.020, 0.110), (0.015, 0.055)]), "STEEL", .002)
    poly([(0, 0.265), (0.021, 0.170), (0.020, 0.110), (0.015, 0.055), (0.008, 0.055), (0.012, 0.115), (0.012, 0.170)], "STEEL_L", .003)
    poly([(-0.0025, 0.07), (0.0025, 0.07), (0.0025, 0.215), (0, 0.228), (-0.0025, 0.215)], "CYAN", .004)
    for s in (1, -1):
        W = [(0.010, 0.064), (0.040, 0.077), (0.068, 0.068), (0.088, 0.044), (0.098, 0.006), (0.098, -0.022),
             (0.080, 0.006), (0.076, -0.018), (0.062, 0.016), (0.056, -0.008), (0.046, 0.024), (0.024, 0.032), (0.010, 0.036)]
        poly([(s * x, y) for x, y in W], "BRASS", 0)
        I = [(0.016, 0.058), (0.040, 0.067), (0.062, 0.058), (0.078, 0.038), (0.084, 0.016), (0.066, 0.030), (0.044, 0.036), (0.016, 0.042)]
        poly([(s * x, y) for x, y in I], "NAVY", .001)
        L = [(0.040, 0.071), (0.066, 0.062), (0.084, 0.040), (0.092, 0.008), (0.088, 0.008), (0.080, 0.038), (0.062, 0.056), (0.040, 0.065)]
        poly([(s * x, y) for x, y in L], "CYAN", .002)
    poly(sym([(0, 0.068), (0.020, 0.050), (0.016, 0.030), (0, 0.024)]), "BRASS_L", .003); gem(0, 0.047, 0.0085, "VIOL", .004)
    poly([(-0.014, 0.030), (0.014, 0.030), (0.012, -0.070), (-0.012, -0.070)], "NAVY", .002)
    bands(-0.014, 0.014, -0.064, 0.026, "BRASS", .003, 0.018, 0.005, 0.0)
    poly(sym([(0, -0.064), (0.020, -0.078), (0, -0.100)]), "BRASS", .003); poly(sym([(0, -0.071), (0.009, -0.078), (0, -0.088)]), "CYAN", .004)

def k8_shard():
    S = [(-0.020, 0.050), (0.026, 0.050), (0.037, 0.115), (0.031, 0.190), (0.004, 0.274), (-0.022, 0.200), (-0.031, 0.130)]
    poly(S, "STEEL", 0)
    poly([(-0.031, 0.130), (-0.022, 0.200), (0.004, 0.274), (-0.004, 0.165)], "STEEL_L", .001)
    poly([(0.037, 0.115), (0.031, 0.190), (0.004, 0.274), (0.014, 0.160)], "STEEL_D", .001)
    poly([(-0.020, 0.050), (0.026, 0.050), (0.037, 0.115), (0.014, 0.160), (-0.004, 0.165), (-0.031, 0.130)], "STEEL", .001)
    poly([(-0.008, 0.066), (0.012, 0.066), (0.016, 0.150), (0.004, 0.222), (-0.010, 0.150)], "CYAN", .002)
    poly([(-0.002, 0.090), (0.006, 0.090), (0.008, 0.150), (0.004, 0.190), (-0.002, 0.150)], "WHITE", .003)
    poly([(-0.050, 0.028), (0.056, 0.028), (0.066, 0.044), (0.042, 0.058), (-0.036, 0.058), (-0.060, 0.044)], "BRASS", .004)
    for s in (1, -1):
        bx = 0.003 + s * 0.052
        poly([(bx, 0.050), (bx + s * 0.012, 0.064), (bx + s * 0.022, 0.092), (bx + s * 0.002, 0.066)], "CYAN", .005)
    poly([(-0.024, 0.036), (0.030, 0.036), (0.034, 0.044), (0.026, 0.052), (-0.020, 0.052), (-0.028, 0.044)], "NAVY", .005)
    gem(0.003, 0.044, 0.0065, "EMER", .006)
    poly([(-0.016, 0.030), (0.022, 0.030), (0.024, -0.020), (0.018, -0.068), (-0.012, -0.068), (-0.018, -0.020)], "GUN", .002)
    for y in (0.006, -0.030): poly([(-0.018, y), (0.024, y), (0.024, y + 0.010), (-0.018, y + 0.010)], "NAVY_L", .003)
    poly([(-0.018, -0.064), (0.024, -0.064), (0.016, -0.076), (-0.010, -0.076)], "BRASS", .003)
    poly([(0.003, -0.072), (0.016, -0.086), (0.003, -0.114), (-0.010, -0.086)], "CYAN", .004)
    poly([(0.003, -0.080), (0.007, -0.088), (0.003, -0.100), (-0.001, -0.088)], "WHITE", .005)

def k9_leaf():
    w = lambda t: 0.014 * (1 - t) + 0.034 * math.sin(math.pi * t ** 0.8) ** 0.9 * (1 - t ** 6) + 0.0
    poly(curve_blade(0.045, 0.260, lambda t: w(t) if t < 1 else 0.0, lambda t: 0.0, 30), "STEEL", 0)
    poly(curve_blade(0.050, 0.245, lambda t: (w(t * 0.93 + 0.03) - 0.008) * 0.9 if t < 1 else 0, lambda t: 0.0, 30), "STEEL_L", .001)
    poly(curve_blade(0.045, 0.258, lambda t: 0.010 * (1 - t ** 1.2) + 0.001, lambda t: 0.0, 16), "NAVY", .002)
    strip(0.060, 0.235, lambda t: 0.0, lambda t: 0.0022 * (1 - t * 0.6), "CYAN", .003)
    poly(sym([(0.016, 0.060), (0.026, 0.044), (0.020, 0.024)]), "BRASS", .004); gem(0, 0.044, 0.0065, "AMBER", .005)
    poly([(-0.019, 0.026), (0.019, 0.026), (0.019, -0.052), (-0.019, -0.052)], "NAVY", .002)
    for y in (0.004, -0.022): rect(-0.020, y, 0.020, y + 0.009, "BRASS", .003)
    poly(circ(0, -0.074, 0.027, 32), "BRASS", .003); ring(0, -0.074, 0.016, 0.011, "CYAN", .004); gem(0, -0.074, 0.007, "AMBER", .005, bez="BRASS_D")

def k10_dragon():
    poly([(-0.022, 0.058), (0.025, 0.058), (0.032, 0.130), (0.028, 0.200), (0.012, 0.265), (-0.010, 0.218), (-0.022, 0.160)], "STEEL", 0)
    poly([(0.016, 0.062), (0.025, 0.058), (0.032, 0.130), (0.028, 0.200), (0.012, 0.265), (0.018, 0.200), (0.022, 0.130)], "STEEL_L", .001)
    strip(0.070, 0.215, lambda t: 0.004 + 0.004 * t, lambda t: 0.0026 * (1 - 0.5 * t), "RED", .002)
    poly([(-0.032, 0.040), (0.036, 0.040), (0.054, 0.052), (0.064, 0.082), (0.044, 0.064), (0.028, 0.062), (-0.024, 0.062), (-0.040, 0.064), (-0.060, 0.082), (-0.050, 0.052)], "BRASS", .003)
    poly(sym([(0, 0.064), (0.018, 0.052), (0.000, 0.040)], 0.002), "NAVY", .004); gem(0.002, 0.052, 0.0065, "RED", .005)
    poly([(-0.016, 0.042), (0.020, 0.042), (0.018, -0.056), (-0.014, -0.056)], "NAVY", .002)
    y = 0.030
    while y > -0.050:
        poly([(-0.016, y), (0.002, y - 0.008), (0.020, y), (0.020, y - 0.004), (0.002, y - 0.012), (-0.016, y - 0.004)], "BRASS", .003); y -= 0.016
    H = [(-0.016, -0.054), (0.020, -0.054), (0.030, -0.066), (0.050, -0.040), (0.036, -0.074), (0.030, -0.092), (0.020, -0.120),
         (0.006, -0.132), (-0.004, -0.126), (-0.010, -0.112), (-0.020, -0.100), (-0.024, -0.078), (-0.042, -0.046), (-0.022, -0.064)]
    poly(H, "BRASS", .003)
    poly([(0.006, -0.112), (0.016, -0.112), (0.012, -0.124), (0.004, -0.128)], "BRASS_D", .004)
    poly([(-0.010, -0.070), (0.020, -0.070), (0.012, -0.080), (-0.012, -0.082)], "NAVY", .004)
    poly([(0.026, -0.084), (0.010, -0.084), (0.004, -0.096), (0.020, -0.096)], "RED", .005)
    poly([(-0.004, -0.120), (-0.016, -0.100), (-0.012, -0.100), (0.000, -0.118)], "BRASS_D", .004)

KNIVES = [("01", "Hunter", k1_hunter), ("02", "Fang", k2_fang), ("03", "Feather", k3_feather), ("04", "Tanto", k4_tanto),
          ("05", "Twin Fang", k5_twin), ("06", "Crescent Kunai", k6_crescent), ("07", "Wing Blade", k7_wing),
          ("08", "Shard", k8_shard), ("09", "Leaf Heavy", k9_leaf), ("10", "Dragon", k10_dragon)]

def build_all(spacing=0.22):
    global COLL, CUR
    sc = bpy.context.scene
    for i, (num, name, fn) in enumerate(KNIVES):
        COLL = bpy.data.collections.new(f"S{num}_{name.replace(' ', '')}"); sc.collection.children.link(COLL)
        CUR = f"S{num}"; CNT[0] = 0; fn()
        for o in COLL.objects: o.location.x = i * spacing
    return sc

def setup_render(res=(2000, 860), oscale=0.46):
    sc = bpy.context.scene
    sc.render.engine = 'BLENDER_WORKBENCH'
    sh = sc.display.shading; sh.light = 'FLAT'; sh.color_type = 'MATERIAL'; sh.show_object_outline = False
    sc.view_settings.view_transform = 'Standard'; sc.render.film_transparent = True
    sc.render.resolution_x, sc.render.resolution_y = res; sc.render.resolution_percentage = 100
    sc.display.render_aa = '16'
    cam = bpy.data.objects.get("SV5_Cam")
    if not cam:
        cam = bpy.data.objects.new("SV5_Cam", bpy.data.cameras.new("SV5_Cam")); sc.collection.objects.link(cam)
    cam.data.type = 'ORTHO'; cam.data.ortho_scale = oscale; cam.rotation_euler = (0, 0, math.radians(90))
    sc.camera = cam; return cam

def render_each(outdir, spacing=0.22):
    import os
    cam = setup_render(); sc = bpy.context.scene; out = []
    for i, (num, name, fn) in enumerate(KNIVES):
        cam.location = (i * spacing, 0.055, 1.0)
        for c in sc.collection.children: c.hide_render = not c.name.startswith(f"S{num}_")
        p = os.path.join(outdir, f"S{num}.png"); sc.render.filepath = p; bpy.ops.render.render(write_still=True); out.append(p)
    for c in sc.collection.children: c.hide_render = False
    return out
