# Bike STYLE VARIANTS A/B/C for Daniil (MTB + BMX + RampM kicker each) - style exploration, NOT final assets.
# Blender 5.1, Eevee. 1 unit = 1 stud. Z up, FRONT = +Y, drive side (chain) = +X.
# Metrics (wheel radius, axles, BB, steer axis, seat, bars) = bike_kit_build.py, so a chosen style drops into the kit.
# Usage (MCP / console):
#   ROOT = r"C:\Projects\Roblox\Bike"; exec(open(ROOT + r"\tools\blender\bike_variants.py").read())
#   reset(); build_variant("A"); render_variant("A"); save_variant("A")      # same for "B", "C"
# Decals/logos/banner names are fictional (VELTRA, RIDGEPOP, NOVAFORGE). Paint/dirt/wood = procedural render
# materials (for Roblox they get baked to textures / SurfaceAppearance after Daniil picks a style).
import bpy, bmesh, math, os, json
from mathutils import Vector, Matrix, Euler

ROOT = globals().get("ROOT", r"C:\Projects\Roblox\Bike")
OUTM = os.path.join(ROOT, "assets", "models", "variants")
SHOTS = os.path.join(ROOT, "docs", "reports", "3d_variants")
FONTS = r"C:\Windows\Fonts"
V = Vector
X, Y, Z = V((1, 0, 0)), V((0, 1, 0)), V((0, 0, 1))
PARTS = ["Frame", "Fork", "Handlebar", "WheelFront", "WheelBack", "Crank", "PedalL", "PedalR"]
STATS = {}


def _h(h):
    h = h.lstrip("#"); return [int(h[i:i + 2], 16) / 255 for i in (0, 2, 4)]


def lin(h):
    return [x / 12.92 if x <= 0.04045 else ((x + 0.055) / 1.055) ** 2.4 for x in _h(h)] + [1.0]


def _hash(*a):
    s = math.sin(sum((i + 1) * 12.9898 * x for i, x in enumerate(a))) * 43758.5453
    return s - math.floor(s)


# ================================================================== geometry core
class Obj:
    def __init__(s): s.v = []; s.f = []; s.m = []; s.sm = []

    def add(s, verts, faces, mat, smooth=False, mats=None):
        b = len(s.v); s.v += [V(p) for p in verts]
        for i, f in enumerate(faces):
            if len(f) < 3: continue
            s.f.append([b + j for j in f]); s.m.append(mats[i] if mats else mat); s.sm.append(smooth)

    def add_bm(s, bm, mat, M=None, smooth=False):
        M = M or Matrix(); bm.verts.index_update()
        s.add([M @ v.co for v in bm.verts], [[v.index for v in f.verts] for f in bm.faces], mat, smooth); bm.free()


def basis(a):
    a = V(a).normalized(); h = X if abs(a.dot(X)) < 0.9 else Z
    u = a.cross(h).normalized(); return u, a.cross(u)


def rot_from(xa, za):
    xa = V(xa).normalized(); za = (V(za) - xa * V(za).dot(xa)).normalized(); ya = za.cross(xa)
    return Matrix((xa, ya, za)).transposed().to_4x4()


def spline(pts, k):
    P = [V(p) for p in pts]
    if len(P) < 3 or k <= 1: return P
    out = []
    for i in range(len(P) - 1):
        p0 = P[i - 1] if i > 0 else P[i] * 2 - P[i + 1]; p1, p2 = P[i], P[i + 1]
        p3 = P[i + 2] if i + 2 < len(P) else P[i + 1] * 2 - P[i]
        for j in range(k):
            t = j / k; t2 = t * t; t3 = t2 * t
            out.append(0.5 * ((2 * p1) + (-p0 + p2) * t + (2 * p0 - 5 * p1 + 4 * p2 - p3) * t2 + (-p0 + 3 * p1 - 3 * p2 + p3) * t3))
    out.append(P[-1]); return out


def sweep(o, mat, pts, r, n=10, ell=1.0, caps=True, smooth=True, k=1, hint=None, mats_fn=None):
    """tube along a polyline (Catmull-Rom if k>1); r scalar or per-point list; ell = lateral (hint axis) scale"""
    pts = [V(p) for p in pts]; rs = list(r) if isinstance(r, (list, tuple)) else [r] * len(pts)
    if k > 1 and len(pts) > 2:
        P = spline(pts, k); R = []
        for i in range(len(pts) - 1):
            for j in range(k): R.append(rs[i] + (rs[i + 1] - rs[i]) * j / k)
        R.append(rs[-1]); pts, rs = P, R
    elif k > 1:
        P, R = [], []
        for j in range(k + 1): P.append(pts[0].lerp(pts[1], j / k)); R.append(rs[0] + (rs[1] - rs[0]) * j / k)
        pts, rs = P, R
    m = len(pts); T = [(pts[min(m - 1, i + 1)] - pts[max(0, i - 1)]).normalized() for i in range(m)]
    h = V(hint) if hint is not None else (X if abs(T[0].dot(X)) < 0.9 else Z)
    L = (h - T[0] * h.dot(T[0])).normalized(); vs, fs, ms = [], [], []
    for i in range(m):
        L = (L - T[i] * L.dot(T[i])); L = L.normalized() if L.length > 1e-6 else basis(T[i])[0]
        N = T[i].cross(L)
        for j in range(n):
            a = 2 * math.pi * j / n
            vs.append(pts[i] + N * rs[i] * math.cos(a) + L * rs[i] * ell * math.sin(a))
    for i in range(m - 1):
        for j in range(n):
            j2 = (j + 1) % n; fs.append([i * n + j, i * n + j2, (i + 1) * n + j2, (i + 1) * n + j])
            ms.append(mats_fn(i, j) if mats_fn else mat)
    if caps:
        fs.append(list(range(n))[::-1]); ms.append(mat); fs.append([(m - 1) * n + j for j in range(n)]); ms.append(mat)
    o.add(vs, fs, mat, smooth, ms)
    return pts


def cyl(o, mat, c, axis, r, w, n=12, smooth=True):
    c = V(c); a = V(axis).normalized(); sweep(o, mat, [c - a * w / 2, c + a * w / 2], r, n, smooth=smooth)


def torus(o, mat, c, axis, R, r, nu=24, nv=6, sx=1.0, smooth=True, vmat=None):
    """ring around axis; vmat(j, v) -> material of the strip (lets one tire carry tread + skinwall)"""
    c = V(c); a = V(axis).normalized(); u, w = basis(a); vs, fs, ms = [], [], []
    for i in range(nu):
        U = 2 * math.pi * i / nu; rad = u * math.cos(U) + w * math.sin(U)
        for j in range(nv):
            v = 2 * math.pi * j / nv; vs.append(c + rad * (R + r * math.cos(v)) + a * r * math.sin(v) * sx)
    for i in range(nu):
        for j in range(nv):
            i2, j2 = (i + 1) % nu, (j + 1) % nv; fs.append([i * nv + j, i2 * nv + j, i2 * nv + j2, i * nv + j2])
            ms.append(vmat(j, 2 * math.pi * (j + 0.5) / nv) if vmat else mat)
    o.add(vs, fs, mat, smooth, ms)


def gear(o, mat, c, axis, r_out, r_in, w, teeth=0, th=0.03, n=24, side_mat=None):
    c = V(c); a = V(axis).normalized(); u, ww = basis(a)
    ring = [(2 * math.pi * i / (2 * teeth), r_out if i % 2 == 0 else r_out - th) for i in range(2 * teeth)] if teeth \
        else [(2 * math.pi * i / n, r_out) for i in range(n)]
    cnt = len(ring); vs = []
    for s in (-1, 1):
        for ang, rr in ring: vs.append(c + a * s * w / 2 + (u * math.cos(ang) + ww * math.sin(ang)) * rr)
        if r_in > 0:
            for ang, rr in ring: vs.append(c + a * s * w / 2 + (u * math.cos(ang) + ww * math.sin(ang)) * r_in)
    fs, ms = [], []
    sm = side_mat or mat
    if r_in > 0:
        o0, i0, o1, i1 = 0, cnt, 2 * cnt, 3 * cnt
        for k in range(cnt):
            k2 = (k + 1) % cnt
            fs += [[o0 + k, i0 + k, i0 + k2, o0 + k2], [o1 + k, o1 + k2, i1 + k2, i1 + k],
                   [o0 + k, o0 + k2, o1 + k2, o1 + k], [i0 + k, i1 + k, i1 + k2, i0 + k2]]
            ms += [mat, mat, sm, sm]
    else:
        fs += [list(range(cnt))[::-1], [cnt + k for k in range(cnt)]]; ms += [mat, mat]
        for k in range(cnt):
            k2 = (k + 1) % cnt; fs.append([k, k2, cnt + k2, cnt + k]); ms.append(sm)
    o.add(vs, fs, mat, False, ms)


def prism(o, mat, outline, org, ax, ay, w, smooth=False):
    """extrude 2D outline [(a, b)] (plane org + ax*a + ay*b) by thickness w along ax x ay"""
    org, ax, ay = V(org), V(ax).normalized(), V(ay).normalized(); nz = ax.cross(ay).normalized(); n = len(outline)
    vs = [org + ax * a + ay * b + nz * s * w / 2 for s in (-1, 1) for a, b in outline]
    fs = [list(range(n))[::-1], [n + k for k in range(n)]] + [[k, (k + 1) % n, n + (k + 1) % n, n + k] for k in range(n)]
    o.add(vs, fs, mat, smooth)


def box(o, mat, c, size, M=None, bev=0.0, smooth=False):
    bm = bmesh.new(); bmesh.ops.create_cube(bm, size=1.0); bmesh.ops.scale(bm, vec=V(size), verts=bm.verts)
    if bev > 0:
        try:
            bmesh.ops.bevel(bm, geom=list(bm.edges), offset=min(bev, min(size) * 0.45), offset_type="OFFSET",
                            profile_type="SUPERELLIPSE", segments=1, profile=0.5, affect="EDGES", clamp_overlap=True)
        except Exception as e: print("bevel", e)
    R = M if M is not None else Matrix()
    if isinstance(R, Euler): R = R.to_matrix().to_4x4()
    o.add_bm(bm, mat, Matrix.Translation(V(c)) @ R, smooth)


def loft(o, mat, rings, caps=True, smooth=True, mats_fn=None):
    m = len(rings[0]); vs = [V(p) for r in rings for p in r]; fs, ms = [], []
    for i in range(len(rings) - 1):
        for j in range(m):
            j2 = (j + 1) % m; fs.append([i * m + j, i * m + j2, (i + 1) * m + j2, (i + 1) * m + j])
            ms.append(mats_fn(i, j) if mats_fn else mat)
    if caps:
        fs += [list(range(m))[::-1], [(len(rings) - 1) * m + j for j in range(m)]]; ms += [mat, mat]
    o.add(vs, fs, mat, smooth, ms)


def helix(o, mat, p0, p1, R, r, turns, seg=10, n=4):
    p0, p1 = V(p0), V(p1); a = (p1 - p0); L = a.length; a.normalize(); u, w = basis(a); N = int(turns * seg)
    pts = [p0 + a * L * i / N + (u * math.cos(2 * math.pi * i / seg) + w * math.sin(2 * math.pi * i / seg)) * R for i in range(N + 1)]
    sweep(o, mat, pts, r, n, hint=a)


def knob(o, mat, c, out, tan, size, taper=0.75):
    c, out, tan = V(c), V(out).normalized(), V(tan).normalized(); lat = out.cross(tan).normalized()
    sl, st, h = size; vs = []
    for z, f in ((-0.02, 1.0), (h, taper)):
        for a, b in ((-1, -1), (1, -1), (1, 1), (-1, 1)):
            vs.append(c + out * z + lat * a * sl / 2 * f + tan * b * st / 2 * f)
    o.add(vs, [[4, 5, 6, 7], [0, 1, 5, 4], [1, 2, 6, 5], [2, 3, 7, 6], [3, 0, 4, 7]], mat)


def weld(o, mat, c, axis, r, S):
    if S.get("welds", True): torus(o, mat, c, axis, r * 1.03, 0.022 * S["ts"], nu=12, nv=3)


def hardtail_rear(F, S, BB, SJ, aB, hw, ts, wsc):
    """MTB hardtail: rigid chainstays + seatstays to the same rear axle (metrics unchanged), no shock/linkage."""
    m2 = "paint2" if S.get("two_tone") else "paint"
    ST2 = BB.lerp(SJ, 0.9)                                     # seatstay junction just under the seat clamp
    for s in (-1, 1):
        sweep(F, m2, [BB + V((s * 0.17, -0.06, 0.02)), BB.lerp(aB, 0.5) + V((s * 0.27 * wsc, 0, -0.04)), aB + V((s * (hw + 0.04), 0.1, 0.0))],
              [0.085 * ts, 0.075 * ts, 0.06 * ts], 10, k=4)
        sweep(F, m2, [aB + V((s * (hw + 0.03), 0.04, 0.1)), aB.lerp(ST2, 0.45) + V((s * 0.25 * wsc, 0, 0)), ST2 + V((s * 0.11, -0.05, -0.02))],
              [0.055 * ts, 0.058 * ts, 0.062 * ts], 10, k=4)
        prism(F, "paint", [(0.14, -0.1), (0.13, 0.13), (-0.1, 0.18), (-0.2, 0.02), (-0.08, -0.15)], aB + X * s * (hw + 0.05), Y, Z, 0.06)   # dropout
        if S.get("shape") == "blade":
            sweep(F, "neon", [BB + V((s * 0.26, -0.25, -0.02)), BB.lerp(aB, 0.5) + V((s * (0.27 * wsc + 0.07 * ts), 0, -0.04)), aB + V((s * (hw + 0.1), 0.35, 0.0))], 0.02, 5, k=3)
    cyl(F, "paint", aB.lerp(ST2, 0.62), X, 0.05 * ts, 0.3, 8)                    # seatstay bridge
    cyl(F, "paint", BB.lerp(aB, 0.22) + V((0, 0, 0.02)), X, 0.05 * ts, 0.32, 8)  # chainstay yoke
    weld(F, "paint", ST2, (SJ - BB), 0.13 * ts, S)


# ================================================================== bike parts
BIKE = {
    "MTB": dict(R=1.25, tr=0.19, yF=2.3, yB=-2.3, BB=(0, -0.62, 1.12), head=63, off=0.15, hb=2.42, ht=2.98,
                rise=0.2, bw=2.4, stem=0.18, seat=(0, -1.22, 2.72), crank=0.55, ring=0.36, cog=0.27, hubw=0.3),
    "BMX": dict(R=1.0, tr=0.17, yF=1.8, yB=-1.75, BB=(0, -0.42, 1.12), head=75, off=0.1, hb=2.05, ht=2.5,
                rise=0.85, bw=2.2, stem=0.16, seat=(0, -1.08, 2.42), crank=0.52, ring=0.4, cog=0.16, hubw=0.28),
}


def wheel(o, c, kind, S, front):
    p = BIKE[kind]; R = p["R"] * S.get("rs", 1.0); tr = p["tr"] * S.get("trs", 1.0); hw = p["hubw"]; c = V(c)
    Rm = R - tr; sx = 1.12 if kind == "MTB" else 1.0
    skin = S.get("skinwall")
    vm = (lambda j, v: "skin" if j in (2, 5) else "tire") if skin else None
    if S.get("tire_neon"):
        vm = lambda j, v: "neon" if j in (2, 5) else "tire"
    torus(o, "tire", c, X, Rm, tr, nu=28, nv=8, sx=sx, vmat=vm)
    # tread
    ks = S.get("knob", 1.0)
    if kind == "MTB":
        nk = int(26 / max(1.0, ks ** 0.8))
        rows = [(0.0, (0.13 * ks, 0.085 * ks, 0.045 * ks), 0.0), (0.8, (0.085 * ks, 0.1 * ks, 0.045 * ks), 0.5),
                (-0.8, (0.085 * ks, 0.1 * ks, 0.045 * ks), 0.5)]
    else:
        nk = 26
        rows = [(0.35, (0.1 * ks, 0.05 * ks, 0.02 * ks), 0.0), (-0.35, (0.1 * ks, 0.05 * ks, 0.02 * ks), 0.5)]
    for ri, (vv, size, ph) in enumerate(rows):
        nkr = nk if (ri == 0 or kind != "MTB") else max(8, nk - 4)
        for i in range(nkr):
            U = 2 * math.pi * (i + ph) / nkr; rad = V((0, math.cos(U), math.sin(U))); tan = V((0, -math.sin(U), math.cos(U)))
            pos = c + rad * (Rm + tr * math.cos(vv)) + X * tr * math.sin(vv) * sx
            out = (rad * math.cos(vv) + X * math.sin(vv)).normalized()
            knob(o, "tire", pos, out, tan, size)
    # rim
    rr = Rm - tr * 0.82
    rim_v = (lambda j, v: "neon" if abs(math.sin(v)) > 0.7 else "rim") if S.get("rim_neon") else \
        ((lambda j, v: "rim2" if abs(math.sin(v)) > 0.7 else "rim") if S.get("rim_stripe") else None)
    torus(o, "rim", c, X, rr, 0.085 * S.get("rimS", 1.0), nu=28, nv=5, sx=1.45, vmat=rim_v)
    # hub
    cyl(o, "hub", c, X, 0.1, 2 * hw * 0.85, 12)
    for s in (-1, 1): gear(o, "hub", c + X * s * 0.17, X, 0.16, 0.0, 0.025, n=12)
    cyl(o, "anod", c, X, 0.06, 2 * hw + 0.12, 10)
    # spokes
    rim_in = rr - 0.06
    sp = S.get("spokes", "wire")
    if sp == "blade":
        nb = 5
        for i in range(nb):
            U = 2 * math.pi * i / nb + (0.3 if front else 0.0); rad = V((0, math.cos(U), math.sin(U)))
            tan = V((0, -math.sin(U), math.cos(U)))
            pts = [c + rad * 0.12, c + rad * (rim_in * 0.5) + tan * 0.08, c + rad * (rim_in + 0.03)]
            sweep(o, "carbon", pts, [0.1, 0.075, 0.09], 8, ell=0.32, k=3, hint=X)
            sweep(o, "neon", [c + rad * 0.25 + X * 0.04 + tan * 0.04, c + rad * (rim_in * 0.55) + X * 0.04 + tan * 0.085, c + rad * (rim_in - 0.08) + X * 0.04 + tan * 0.03],
                  0.018, 4, k=3)
    else:
        nsp = 28 if sp == "wire" else 20; sr = 0.017 if sp == "wire" else 0.03; smat = "spoke"
        for i in range(nsp):
            U = 2 * math.pi * i / nsp; s = 1 if i % 2 else -1; tw = 0.35 * (1 if (i // 2) % 2 else -1)
            a = c + X * s * 0.17 + V((0, math.cos(U + tw), math.sin(U + tw))) * 0.14
            b = c + X * s * 0.02 + V((0, math.cos(U), math.sin(U))) * rim_in
            sweep(o, smat, [a, b], sr, 3 if sp == "wire" else 4, smooth=False, caps=False)
    # disc rotor (left, -X)
    rs_ = (0.42 if kind == "MTB" else 0.3) * S.get("rotS", 1.0); rx = c - X * (hw * 0.86)
    gear(o, "neon" if S.get("rotor_neon") else "rotor", rx, X, rs_, rs_ - 0.09, 0.025, teeth=0, n=24)
    gear(o, "anod", rx, X, 0.11, 0.0, 0.05, n=10)
    for i in range(5):
        U = 2 * math.pi * i / 5 + 0.3; rad = V((0, math.cos(U), math.sin(U)))
        box(o, "anod", rx + rad * (rs_ - 0.09 + 0.1) / 2, (0.03, 0.05, rs_ - 0.12), rot_from(X, rad))
    return R, rs_


def caliper(o, pos, back_dir, S):
    pos = V(pos); t = V(back_dir).normalized()
    M = rot_from(X, t)
    box(o, "anod2", pos, (0.17, 0.2, 0.34), M, bev=0.04)
    for s in (-1, 1): cyl(o, "dark", pos + X * s * 0.1 + (M.to_3x3() @ V((0, 0, s * 0.08))), X, 0.045, 0.03, 8)
    box(o, "dark", pos - t * 0.12, (0.07, 0.12, 0.3), M, bev=0.02)


def chain(o, BB, rr, cx, aB, rc, xc, mtb, S, pulley=None):
    pts = []
    for i in range(15): a = math.radians(-90 + 180 * i / 14); pts.append(V((0, BB.y + rr * math.cos(a), BB.z + rr * math.sin(a))))
    end = 230 if mtb else 270
    for i in range(12): a = math.radians(90 + (end - 90) * i / 11); pts.append(V((0, aB.y + rc * math.cos(a), aB.z + rc * math.sin(a))))
    if mtb and pulley:
        P1, P2 = pulley
        for P, a0, a1 in ((P1, 200, 330), (P2, 150, 270)):
            for i in range(4): a = math.radians(a0 + (a1 - a0) * i / 3); pts.append(V((0, P.y + 0.07 * math.cos(a), P.z + 0.07 * math.sin(a))))
    pts.append(pts[0].copy())
    # resample
    L = [0.0]
    for a, b in zip(pts, pts[1:]): L.append(L[-1] + (b - a).length)
    pitch = 0.125; nl = int(L[-1] / pitch); k = 0
    for i in range(nl):
        s = i * pitch
        while k < len(L) - 2 and L[k + 1] < s: k += 1
        t = (s - L[k]) / max(1e-6, L[k + 1] - L[k]); p = pts[k].lerp(pts[k + 1], t); d = (pts[k + 1] - pts[k]).normalized()
        f = max(0.0, min(1.0, (BB.y - p.y) / (BB.y - aB.y))); p.x = cx + (xc - cx) * f
        box(o, "chain" if i % 2 else "chain2", p, (0.075 * S["ts"] if i % 2 else 0.06 * S["ts"], 0.13, 0.06), rot_from(X, d.cross(X)))


def saddle(o, S_, L, Wm, H, mat, mat2, kind):
    prof = [0.40, 0.44, 0.42, 0.33, 0.21, 0.14, 0.12] if kind == "MTB" else [0.30, 0.34, 0.33, 0.27, 0.2, 0.15, 0.13]
    lift = [0.06, 0.02, 0.0, 0.0, 0.0, 0.0, 0.02]; rings = []
    for i, w in enumerate(prof):
        t = i / (len(prof) - 1); y = S_.y - L * 0.42 + L * t; z0 = S_.z - H * 0.4 + lift[i]; ww = w * Wm
        ring = []
        for j in range(9):
            a = math.pi * j / 8; ring.append(V((ww / 2 * math.cos(a), y, z0 + H * (0.35 + 0.65 * math.sin(a)) * (1.0 if 0 < i < 6 else 0.8))))
        ring.append(V((-ww * 0.42, y, z0))); ring.append(V((ww * 0.42, y, z0)))
        rings.append(ring)
    loft(o, mat, rings, mats_fn=lambda i, j: mat2 if j in (3, 4) else mat)
    for s in (-1, 1):
        sweep(o, "metal", [V((s * 0.1, S_.y - L * 0.3, S_.z - H * 0.4)), V((s * 0.1, S_.y - L * 0.1, S_.z - H * 0.7)),
                           V((s * 0.09, S_.y + L * 0.15, S_.z - H * 0.7)), V((s * 0.05, S_.y + L * 0.38, S_.z - H * 0.35))], 0.025, 5, k=2)


def bars(o, kind, ST, d, p, S, accent="anod"):
    w = p["bw"] * S.get("bws", 1.0); ts = S["ts"]
    C = ST + V((0, p["stem"], 0.06))
    box(o, "dark", ST.lerp(C, 0.5) + V((0, 0, 0.02)), (0.24 * ts, p["stem"] + 0.26, 0.2 * ts), bev=0.06)
    box(o, accent, C + V((0, 0.13, 0.0)), (0.3 * ts, 0.06, 0.2 * ts), bev=0.02)
    cyl(o, accent, ST + V((0, 0, 0.12)), -d, 0.13 * ts, 0.05, 14)
    if kind == "MTB":
        r = p["rise"]; yb = C.y - 0.1
        pts = [V((-w / 2, yb, C.z + r)), V((-0.8, yb + 0.03, C.z + r * 0.95)), V((-0.42, C.y, C.z + 0.04)), V((0.42, C.y, C.z + 0.04)),
               V((0.8, yb + 0.03, C.z + r * 0.95)), V((w / 2, yb, C.z + r))]
        sweep(o, "bar", pts, 0.06 * ts, 8, k=3)
        cyl(o, "bar", C, X, 0.078 * ts, 0.42, 12)
        tz, ty = C.z + r, yb
    else:
        r = p["rise"]; ty = C.y - 0.12; tz = C.z + r
        pts = [V((-w / 2, ty, tz)), V((-0.55, ty, tz)), V((-0.42, ty + 0.03, tz - 0.12)), V((-0.3, C.y, C.z + 0.06)), V((0.3, C.y, C.z + 0.06)),
               V((0.42, ty + 0.03, tz - 0.12)), V((0.55, ty, tz)), V((w / 2, ty, tz))]
        sweep(o, "bar", pts, 0.062 * ts, 8, k=2)
        sweep(o, "bar", [V((-0.44, ty + 0.03, C.z + r * 0.58)), V((0.44, ty + 0.03, C.z + r * 0.58))], 0.05 * ts, 8)
        cyl(o, "bar", C + V((0, 0, 0.06)), X, 0.078 * ts, 0.42, 12)
    gl = 0.48
    for s in (-1, 1):
        x0, x1 = s * (w / 2 - gl), s * (w / 2 + 0.02)
        g = [V((x0 + (x1 - x0) * i / 7, ty, tz)) for i in range(8)]
        sweep(o, "grip", g, [0.105 * ts if i % 2 else 0.095 * ts for i in range(8)], 8)
        torus(o, accent, V((x0, ty, tz)), X, 0.1 * ts, 0.028, nu=14, nv=4)
        cyl(o, accent, V((x1 + s * 0.02, ty, tz)), X, 0.085 * ts, 0.04, 10)
        if kind == "MTB":
            lx = s * (w / 2 - gl - 0.1)
            cyl(o, "dark", V((lx, ty + 0.02, tz)), X, 0.085, 0.12, 10)
            box(o, "dark", V((lx - s * 0.06, ty + 0.06, tz + 0.1)), (0.16, 0.14, 0.1), bev=0.03)
            sweep(o, "metal", [V((lx, ty + 0.08, tz)), V((lx + s * 0.12, ty + 0.24, tz - 0.06)), V((lx + s * 0.4, ty + 0.27, tz - 0.12))],
                  0.024, 6, ell=2.2, k=3, hint=Z)
            if s > 0: box(o, "dark", V((lx - 0.15, ty - 0.06, tz - 0.1)), (0.14, 0.12, 0.12), bev=0.03)
    return {"HandL": (-(w / 2 - 0.22), ty, tz), "HandR": (w / 2 - 0.22, ty, tz)}, V((-(w / 2 - gl - 0.1), ty + 0.05, tz))


def pedals(P, BB, cl, ax, S, kind):
    pR, pL = BB + V((ax + 0.04, cl, 0)), BB + V((-ax - 0.04, -cl, 0))
    for nm, piv, s in (("PedalR", pR, 1), ("PedalL", pL, -1)):
        Pd = P[nm]; c = piv + V((s * 0.33, 0, 0))
        cyl(Pd, "metal", piv + V((s * 0.06, 0, 0)), X, 0.035, 0.12, 6)
        box(Pd, "pedal", c, (0.5, 0.5, 0.1), bev=0.035)
        for a in (-1, 1):
            for b in (-1, 1):
                for zz in (1, -1): cyl(Pd, "metal", c + V((a * 0.19, b * 0.19, zz * 0.07)), Z, 0.02, 0.05, 4, smooth=False)
    return pR, pL, {"FootR": tuple(pR + V((0.33, 0, 0.06))), "FootL": tuple(pL + V((-0.33, 0, 0.06)))}


def build_bike(kind, S):
    p = BIKE[kind]; P = {k: Obj() for k in PARTS}; ts = S["ts"]; mtb = kind == "MTB"
    R = p["R"] * S.get("rs", 1.0); hw = p["hubw"]
    aF, aB, BB = V((0, p["yF"], R)), V((0, p["yB"], R)), V(p["BB"])
    hd = math.radians(p["head"]); d = V((0, math.cos(hd), -math.sin(hd))); n = V((0, math.sin(hd), math.cos(hd)))
    A = aF - n * p["off"]; on_axis = lambda z: A + d * ((z - A.z) / d.z)
    leg = lambda z: aF + d * ((z - aF.z) / d.z)
    HB, HT = on_axis(p["hb"]), on_axis(p["ht"]); ST = on_axis(p["ht"] + 0.12)
    F = P["Frame"]; shape = S.get("shape", "std"); wsc = max(1.0, S.get("trs", 1.0) * 0.9)
    # ---------------- head tube
    sweep(F, "paint", [HB + d * 0.1, HT - d * 0.1], [0.2 * ts, 0.17 * ts], 16)
    for z, rr in ((HT - d * 0.1, 0.17), (HB + d * 0.1, 0.2)): torus(F, "anod", z, d, rr * ts, 0.035, nu=16, nv=4)
    # head badge (fictional shield)
    bp = on_axis((p["hb"] + p["ht"]) / 2) + n * 0.0 - d * 0.0
    nrm = (n - d * n.dot(d)).normalized()
    prism(F, "badge", [(-0.09, 0.1), (0.09, 0.1), (0.1, -0.02), (0, -0.13), (-0.1, -0.02)], bp + nrm * 0.2 * ts, X, -d, 0.03)
    SJ = V((0, p["seat"][1] + 0.22, p["seat"][2] - (0.5 if mtb else 0.25)))
    if mtb:
        TT0 = HT + d * 0.05; TTJ = BB.lerp(SJ, 0.82); DT0 = on_axis(p["hb"] + 0.12); DT1 = BB + V((0, 0.14, 0.1))
        if shape == "blade":
            spine = [HT - d * 0.02, V((0, 1.05, 2.86)), V((0, 0.1, 2.58)), V((0, -0.75, 2.3)), V((0, -1.25, 2.12)), V((0, -1.55, 2.08))]
            sp = sweep(F, "paint", spine, [0.17 * ts, 0.2 * ts, 0.17 * ts, 0.14 * ts, 0.1 * ts, 0.04], 10, ell=0.9, k=4)
            dbm = [on_axis(p["hb"] + 0.1), V((0, 1.05, 1.95)), V((0, 0.35, 1.32)), BB + V((0, 0.12, 0.05))]
            db = sweep(F, "paint", dbm, [0.2 * ts, 0.23 * ts, 0.2 * ts, 0.17 * ts], 10, ell=1.2, k=4)
            # fin web between spine and down beam
            fin = [(1.15, 2.72), (0.35, 2.5), (-0.2, 2.35), (0.2, 2.05), (0.7, 1.95), (1.25, 2.25)]
            prism(F, "paint2", [(a, b) for a, b in fin], V((0, 0, 0)), Y, Z, 0.07)
            fin_edge = [V((0, a, b)) for a, b in [(-0.2, 2.35), (0.2, 2.05), (0.7, 1.95), (1.25, 2.25)]]
            for s in (-1, 1):
                sweep(F, "neon", [q + X * s * 0.04 for q in fin_edge], 0.022, 5, k=3)
                sweep(F, "neon", [V((s * 0.09 * ts, q.y, q.z + 0.15 * ts)) for q in spine[1:5]], 0.022, 5, k=4)
                sweep(F, "neon", [V((s * 0.12 * ts, q.y, q.z - 0.19 * ts)) for q in dbm[1:3]] + [V((s * 0.1 * ts, BB.y + 0.35, BB.z + 0.05))], 0.022, 5, k=4)
            DT0, DT1 = dbm[0], dbm[-1]; dpath = db
            dec_dt = (dbm[2], dbm[1], 0.22 * ts * 1.2, 0.22 * ts); dec_tt = (spine[3], spine[1], 0.17 * ts * 0.9, 0.17 * ts)
        else:
            sweep(F, "paint", [TT0, TT0.lerp(TTJ, 0.5) + V((0, 0, 0.07)), TTJ], [0.135 * ts, 0.115 * ts, 0.12 * ts], 10, k=5,
                  mats_fn=(lambda i, j: "paint2") if S.get("two_tone") else None)
            dpath = sweep(F, "paint", [DT0, DT0.lerp(DT1, 0.45) + V((0, 0.05, -0.1)), DT1], [0.2 * ts, 0.19 * ts, 0.17 * ts], 10, ell=1.15, k=5)
            dec_dt = (DT1 + V((0, 0.04, -0.09)), DT0 + V((0, 0.04, -0.09)), 0.19 * ts * 1.15, 0.19 * ts)
            dec_tt = (TTJ + V((0, 0, 0.06)), TT0 + V((0, 0, 0.06)), 0.12 * ts, 0.12 * ts)
            weld(F, "paint", TT0 + (TTJ - TT0).normalized() * 0.17 * ts, (TTJ - TT0), 0.13 * ts, S)
            weld(F, "paint", TTJ - (TTJ - TT0).normalized() * 0.1 * ts, (TTJ - TT0), 0.12 * ts, S)
            weld(F, "paint", DT0 + (DT1 - DT0).normalized() * 0.2 * ts, (DT1 - DT0), 0.2 * ts, S)
            if S.get("gusset", True):
                g = [on_axis(p["hb"] + 0.3), TT0 + (TTJ - TT0).normalized() * 0.45, DT0 + (DT1 - DT0).normalized() * 0.55]
                prism(F, "paint", [(q.y, q.z) for q in g], V((0, 0, 0)), Y, Z, 0.09 * ts)
        # seat tube (kinked)
        sweep(F, "paint" if not S.get("two_tone") else "paint2", [BB, BB.lerp(SJ, 0.5) + V((0, -0.05, 0)), SJ], [0.14 * ts, 0.125 * ts, 0.12 * ts], 10, k=4)
        cyl(F, "paint", BB, X, 0.16 * ts, 0.52, 14)
        torus(F, "anod", SJ, (SJ - BB), 0.125 * ts, 0.03, nu=14, nv=4)
        weld(F, "paint", BB + (SJ - BB).normalized() * 0.17, (SJ - BB), 0.14 * ts, S)
        # rear end: S['hardtail'] = rigid stays (no pivots/linkage/shock), otherwise full suspension
        if S.get('hardtail'):
            hardtail_rear(F, S, BB, SJ, aB, hw, ts, wsc)
        else:
            MP = BB + V((0, -0.22, 0.38)); cyl(F, "anod", MP, X, 0.075, 0.5, 10)
            RP = BB.lerp(SJ, 0.72); RF = RP + V((0, 0.32, 0.09)); RB = RP + V((0, -0.3, 0.13))
            for s in (-1, 1):
                sweep(F, "paint2" if S.get("two_tone") else "paint", [MP + X * s * 0.2, MP.lerp(aB, 0.5) + V((s * 0.27 * wsc, 0, -0.06)), aB + V((s * (hw + 0.04), 0.08, 0.03))],
                      [0.09 * ts, 0.08 * ts, 0.065 * ts], 10, k=4)
                sweep(F, "paint2" if S.get("two_tone") else "paint", [aB + V((s * (hw + 0.03), 0.02, 0.1)), aB.lerp(RB, 0.55) + V((s * 0.24 * wsc, 0.05, 0)), RB + X * s * 0.17],
                      [0.06 * ts, 0.065 * ts, 0.07 * ts], 10, k=4)
                prism(F, "paint", [(0.12, -0.1), (0.12, 0.12), (-0.08, 0.2), (-0.2, 0.05), (-0.1, -0.15)], aB + X * s * (hw + 0.05), Y, Z, 0.06)
                prism(F, "anod", [(RF.y, RF.z), (RP.y + 0.05, RP.z + 0.2), (RB.y, RB.z), (RP.y - 0.05, RP.z - 0.08), (RP.y + 0.08, RP.z - 0.08)],
                      V((s * 0.17, 0, 0)), Y, Z, 0.07)
                if shape == "blade": sweep(F, "neon", [MP + V((s * 0.27, -0.2, 0.04)), MP.lerp(aB, 0.5) + V((s * 0.36, 0, -0.0)), aB + V((s * (hw + 0.1), 0.3, 0.06))], 0.02, 5, k=3)
            for q in (RP, RF, RB): cyl(F, "metal", q, X, 0.05, 0.44, 8)
            cyl(F, "paint", aB.lerp(RB, 0.8) + V((0, 0.03, 0)), X, 0.05 * ts, 0.36, 8)
            # shock
            SL = dpath[int(len(dpath) * 0.72)] + V((0, 0, 0.15 * ts)); sa = (RF - SL); sl = sa.length; sa.normalize()
            cyl(F, "metal", SL, X, 0.06, 0.3, 8); cyl(F, "metal", RF, X, 0.06, 0.3, 8)
            if S.get("coil", True):
                cyl(F, "dark", SL + sa * sl * 0.32, sa, 0.075, sl * 0.55, 10)
                cyl(F, "chrome", SL + sa * sl * 0.75, sa, 0.035, sl * 0.4, 8)
                cyl(F, "anod", SL + sa * sl * 0.12, sa, 0.11, 0.06, 10)
                helix(F, "spring", SL + sa * sl * 0.16, RF - sa * 0.1, 0.1 * min(ts, 1.2), 0.02 * min(ts, 1.3), 6 if ts < 1.2 else 5, 8, 4)
                box(F, "dark", SL + sa * sl * 0.3 + V((0, 0, 0.14)), (0.1, 0.36, 0.1), rot_from(X, sa.cross(X) * -1), bev=0.03)
            else:
                cyl(F, "dark", SL + sa * sl * 0.3, sa, 0.06, sl * 0.6, 10)
                cyl(F, "paint2", SL + sa * sl * 0.68, sa, 0.11, sl * 0.45, 14)
                torus(F, "neon", SL + sa * sl * 0.5, sa, 0.11, 0.022, nu=16, nv=4)
                torus(F, "neon", SL + sa * sl * 0.86, sa, 0.11, 0.022, nu=16, nv=4)
    else:  # ---------------- BMX
        SC = V((0, p["seat"][1] + 0.13, p["seat"][2] - 0.22))
        TT0 = HT + d * 0.06
        if shape == "blade":
            tt = [TT0, V((0, 0.75, 2.62)), V((0, -0.35, 2.38)), SC, SC + V((0, -0.55, 0.06))]
            sweep(F, "paint", tt, [0.12 * ts, 0.13 * ts, 0.12 * ts, 0.11 * ts, 0.02], 10, ell=0.9, k=4)
            for s in (-1, 1): sweep(F, "neon", [V((s * 0.06 * ts, q.y, q.z + 0.11 * ts)) for q in tt[1:4]], 0.02, 5, k=4)
            dec_tt = (tt[2], tt[1], 0.125 * ts * 0.9, 0.125 * ts)
        else:
            sweep(F, "paint", [TT0, TT0.lerp(SC, 0.5) + V((0, 0, 0.02)), SC], [0.1 * ts, 0.095 * ts, 0.1 * ts], 10, k=3,
                  mats_fn=(lambda i, j: "paint2") if S.get("two_tone") else None)
            dec_tt = (SC, TT0, 0.1 * ts, 0.1 * ts)
        DT0 = on_axis(p["hb"] + 0.1); DT1 = BB + V((0, 0.1, 0.05))
        sweep(F, "paint", [DT0, DT1], [0.12 * ts, 0.115 * ts], 10, k=1)
        dec_dt = (DT1, DT0, 0.118 * ts, 0.118 * ts)
        sweep(F, "paint", [BB, SC + V((0, -0.02, 0.12))], [0.11 * ts, 0.1 * ts], 10)
        cyl(F, "paint", BB, X, 0.14 * ts, 0.48, 14)
        weld(F, "paint", TT0 + (SC - TT0).normalized() * 0.15 * ts, SC - TT0, 0.1 * ts, S)
        weld(F, "paint", DT0 + (DT1 - DT0).normalized() * 0.15 * ts, DT1 - DT0, 0.12 * ts, S)
        weld(F, "paint", BB + (SC - BB).normalized() * 0.15, SC - BB, 0.11 * ts, S)
        if S.get("gusset", True):
            g = [on_axis(p["hb"] + 0.15), on_axis(p["ht"] - 0.1) + (SC - TT0).normalized() * 0.38, DT0 + (DT1 - DT0).normalized() * 0.42]
            prism(F, "paint", [(q.y, q.z) for q in g], V((0, 0, 0)), Y, Z, 0.07 * ts)
        torus(F, "anod", SC + V((0, -0.02, 0.12)), (SC - BB), 0.11 * ts, 0.03, nu=14, nv=4)
        for s in (-1, 1):
            sweep(F, "paint", [BB + X * s * 0.18, BB.lerp(aB, 0.5) + X * s * 0.24 * wsc, aB + V((s * (hw + 0.03), 0.06, 0.02))], [0.08 * ts, 0.075 * ts, 0.065 * ts], 10, k=3)
            sweep(F, "paint", [aB + V((s * (hw + 0.03), 0.02, 0.08)), aB.lerp(SC, 0.45) + V((s * 0.24 * wsc, 0, 0)), SC + V((s * 0.1, -0.04, -0.06))], [0.06 * ts, 0.063 * ts, 0.065 * ts], 10, k=3)
            prism(F, "paint", [(0.14, -0.08), (0.12, 0.1), (-0.12, 0.12), (-0.16, -0.06)], aB + X * s * (hw + 0.05), Y, Z, 0.06)
            # rear pegs (knurled)
            pg = [aB + X * s * (hw + 0.07 + 0.045 * i) for i in range(11)]
            sweep(F, "peg", pg, [0.12 * ts if i % 2 else 0.112 * ts for i in range(11)], 10)
            if shape == "blade":
                prism(F, "paint2", [(BB.y - 0.2, BB.z + 0.0), (aB.y + 0.35, aB.z + 0.05), (aB.y + 0.6, aB.z - 0.32)], X * s * 0.24, Y, Z, 0.04)
                sweep(F, "neon", [V((s * 0.27, BB.y - 0.2, BB.z - 0.02)), V((s * 0.27, aB.y + 0.6, aB.z - 0.32))], 0.02, 5)
        cyl(F, "paint", SC.lerp(aB, 0.3), X, 0.05 * ts, 0.3, 8)
        if shape == "blade":
            prism(F, "paint2", [(DT0.y - 0.1, DT0.z - 0.4), (0.4, 1.3), (0.9, 1.75)], V((0, 0, 0)), Y, Z, 0.05)
            for s in (-1, 1): sweep(F, "neon", [V((s * 0.03, DT0.y - 0.1, DT0.z - 0.4)), V((s * 0.03, 0.4, 1.3))], 0.02, 5)
        # gyro (detangler)
        GZ = on_axis(p["ht"] + 0.05)
        gear(F, "anod", GZ, -d, 0.3, 0.1, 0.035, teeth=0, n=20)
        for s in (-1, 1):
            box(F, "dark", GZ + V((s * 0.26, -0.12, 0.0)), (0.06, 0.12, 0.08), bev=0.02)
            sweep(F, "cable", [GZ + V((s * 0.26, -0.15, -0.02)), TT0 + V((s * 0.16, -0.25, -0.05)), TT0.lerp(SC, 0.5) + V((s * 0.13 * ts, 0, -0.04)),
                               SC + V((s * 0.13, 0.15, -0.12)), aB.lerp(SC, 0.5) + V((-0.25, 0, 0.05)), aB + V((-hw - 0.08, -0.3, 0.3))], 0.02, 5, k=3)
    # ---------------- seatpost + saddle (both)
    S_ = V(p["seat"]); sdir = (SJ - BB).normalized() if mtb else V((0, -0.2, 1)).normalized()
    top = (SJ if mtb else SC + V((0, -0.02, 0.1)))
    sweep(F, "chrome" if mtb else "dark", [top, S_ - V((0, -0.02, 0.2))], 0.07, 10)
    if mtb: cyl(F, "dark", top + sdir * 0.12, sdir, 0.085, 0.12, 10)
    saddle(F, S_, 1.0 if mtb else 0.95, S.get("sw", 1.0), 0.17, "saddle", "saddle2", kind)
    # ---------------- drivetrain
    cx = 0.36; ax = 0.44
    Cr = P["Crank"]; rr = p["ring"]
    if mtb:
        gear(Cr, "ring", BB + X * cx, X, rr, rr - 0.08, 0.035, teeth=30, th=0.035)
        for i in range(4):
            U = 2 * math.pi * i / 4 + 0.4; rad = V((0, math.cos(U), math.sin(U)))
            box(Cr, "ring", BB + X * cx + rad * (rr - 0.04) / 2, (0.04, 0.08, rr - 0.06), rot_from(X, rad))
        box(F, "dark", BB + V((cx, -0.05, rr + 0.1)), (0.04, 0.4, 0.08), bev=0.02)  # upper chain guide
    else:
        gear(Cr, "ring", BB + X * cx, X, rr, rr - 0.09, 0.04, teeth=25, th=0.035)
        for i in range(5):
            U = 2 * math.pi * i / 5 + 0.3; rad = V((0, math.cos(U), math.sin(U)))
            box(Cr, "ring", BB + X * cx + rad * (rr - 0.05) / 2, (0.04, 0.07, rr - 0.08), rot_from(X, rad))
    cyl(Cr, "ring", BB + X * cx, X, 0.12, 0.05, 10)
    cyl(Cr, "metal", BB, X, 0.06, 2 * ax + 0.1, 8)
    cl = p["crank"]
    for s, sg in ((1, 1), (-1, -1)):
        a0 = BB + X * s * ax; a1 = BB + X * s * (ax + 0.03) + Y * sg * cl
        sweep(Cr, "crank", [a0, a1], [0.09, 0.065], 10, ell=0.55 if mtb else 0.9)
        cyl(Cr, "anod", a0, X, 0.07, 0.05, 10)
    pR, pL, feet = pedals(P, BB, cl, ax, S, kind)
    # rear cogs
    W = P["WheelBack"]
    if mtb:
        radii = [0.12, 0.17, 0.23, 0.3, 0.37, 0.44]
        for i, r_ in enumerate(radii): gear(W, "cog2" if i % 2 else "cog", aB + X * (hw - 0.02 - i * 0.035), X, r_, 0.0, 0.022, n=16 if r_ < 0.25 else 22)
        xc = hw - 0.02 - 2 * 0.035; rc = 0.23
        P1 = aB + V((0, 0.02, -0.42)); P2 = aB + V((0, 0.14, -0.74))
        for q in (P1, P2): cyl(F, "dark", V((xc, q.y, q.z)), X, 0.075, 0.05, 10)
        prism(F, "anod2", [(P1.y - 0.04, P1.z + 0.1), (P1.y + 0.09, P1.z), (P2.y + 0.1, P2.z - 0.02), (P2.y - 0.02, P2.z - 0.1)], V((xc + 0.05, 0, 0)), Y, Z, 0.025)
        box(F, "dark", aB + V((xc + 0.12, -0.05, -0.22)), (0.12, 0.24, 0.22), bev=0.04)
        box(F, "dark", aB + V((hw + 0.07, -0.02, -0.08)), (0.04, 0.12, 0.26), bev=0.02)
        chain(F, BB, rr, cx, aB, rc, xc, True, S, (V((0, P1.y, P1.z)), V((0, P2.y, P2.z))))
    else:
        gear(W, "cog", aB + X * (hw - 0.04), X, p["cog"], 0.0, 0.04, teeth=9, th=0.03)
        chain(F, BB, rr, cx, aB, p["cog"], hw - 0.04, False, S)
    # ---------------- wheels + brakes
    Rw, rotF = wheel(P["WheelFront"], aF, kind, S, True)
    _, rotB = wheel(W, aB, kind, S, False)
    if True:  # rear caliper on left stays
        cposB = aB + V((-hw * 0.86, -0.7071 * rotB, 0.7071 * rotB))
        caliper(F, cposB, V((0, 0.7071, 0.7071)), S)
        box(F, "dark", cposB + V((-0.1, 0.12, 0.08)), (0.05, 0.3, 0.12), rot_from(X, V((0, 0.7, 0.7))), bev=0.02)
    # ---------------- fork
    K = P["Fork"]; lw = (0.36 if mtb else 0.3) * max(1.0, S.get("trs", 1.0))
    cyl(K, "dark", on_axis(p["hb"] + 0.3), d, 0.08, 1.0, 8)
    if mtb:
        zc = p["hb"] - 0.1; zm = aF.z + 0.66 * (R / 1.25)
        box(K, "crown", leg(zc) - d * 0.0, (2 * lw + 0.3 * ts, 0.32, 0.18 * ts), rot_from(X, -d), bev=0.06)
        for s in (-1, 1):
            sweep(K, "stanch", [leg(zc) + X * s * lw, leg(zm) + X * s * lw], 0.088 * ts, 10)
            sweep(K, "lower", [leg(zm + 0.14) + X * s * lw, leg(aF.z - 0.07) + X * s * lw], [0.13 * ts, 0.115 * ts], 10, k=1)
            torus(K, "anod", leg(zm + 0.14) + X * s * lw, d, 0.12 * ts, 0.03, nu=14, nv=4)
            cyl(K, "anod", aF + X * s * (lw + 0.1), X, 0.07, 0.06, 10)
        sweep(K, "lower", [leg(zm + 0.02) + X * -lw + n * 0.13, leg(zm + 0.2) + n * 0.24, leg(zm + 0.02) + X * lw + n * 0.13], 0.075 * ts, 10, ell=0.8, k=4, hint=n)
        if shape == "blade":
            for s in (-1, 1): sweep(K, "neon", [leg(zm + 0.05) + X * s * (lw + 0.12 * ts), leg(aF.z + 0.15) + X * s * (lw + 0.11 * ts)], 0.02, 5)
    else:
        crown = leg(p["hb"] - 0.12)
        box(K, "paint", crown, (2 * lw + 0.24 * ts, 0.26, 0.2), rot_from(X, -d), bev=0.06)
        for s in (-1, 1):
            sweep(K, "paint", [crown + X * s * lw, leg(aF.z + 0.05) + X * s * lw], [0.1 * ts, 0.075 * ts], 10)
            pg = [aF + X * s * (lw + 0.07 + 0.045 * i) for i in range(11)]
            sweep(K, "peg", pg, [0.12 * ts if i % 2 else 0.112 * ts for i in range(11)], 10)
    cyl(K, "metal", aF, X, 0.05, 2 * lw + 0.12, 8)
    if mtb:
        cpos = aF + V((-hw * 0.86, -0.7071 * rotF, 0.7071 * rotF)); caliper(K, cpos, V((0, 0.7071, 0.7071)), S)
        box(K, "dark", cpos.lerp(aF + X * -lw, 0.5) + V((-0.05, 0.05, 0.05)), (0.06, 0.25, 0.14), rot_from(X, V((0, 0.7, 0.7))), bev=0.02)
    # ---------------- handlebar
    Hb = P["Handlebar"]; hands, lev = bars(Hb, kind, ST, d, p, S)
    if mtb:
        sweep(K, "cable", [lev + V((0.0, 0.1, 0.0)), on_axis(p["ht"]) + n * 0.35 + X * -0.15, leg(zm + 0.3) + X * -(lw + 0.12) + n * -0.1,
                           cpos + V((-0.05, 0.1, 0.15))], 0.022, 5, k=3)
        sweep(F, "cable", [on_axis(p["ht"] - 0.1) + n * 0.25 + X * 0.18, DT0 + V((0.18, 0, -0.2)), dpath[int(len(dpath) * 0.6)] + V((0.0, 0, -0.22 * ts)),
                           BB + V((-0.25, -0.1, -0.2)), aB.lerp(BB, 0.5) + V((-0.32, 0, -0.06)), cposB + V((0, 0.15, -0.05))], 0.022, 5, k=3)
    origins = {"Frame": BB, "Fork": HB, "Handlebar": ST, "WheelFront": aF, "WheelBack": aB, "Crank": BB, "PedalL": pL, "PedalR": pR}
    return P, origins, dict(dec_dt=dec_dt, dec_tt=dec_tt, d=d, n=n, R=Rw, hands=hands, feet=feet)


# ================================================================== materials
def mk_mat(name, spec):
    m = bpy.data.materials.get(name)
    if m: bpy.data.materials.remove(m)
    m = bpy.data.materials.new(name); m.use_nodes = True; nt = m.node_tree; N = nt.nodes; Lk = nt.links
    bs = N["Principled BSDF"]; i = bs.inputs
    col = spec.get("c", "#808080")
    if isinstance(col, (list, tuple)):
        tc = N.new("ShaderNodeTexCoord"); sep = N.new("ShaderNodeSeparateXYZ"); cr = N.new("ShaderNodeValToRGB")
        Lk.new(tc.outputs["Generated"], sep.inputs[0])
        axis = spec.get("axis", "Z"); src = sep.outputs[axis]
        if spec.get("diag"):
            add = N.new("ShaderNodeMath"); add.operation = "ADD"; Lk.new(sep.outputs["Z"], add.inputs[0]); Lk.new(sep.outputs["Y"], add.inputs[1])
            mul = N.new("ShaderNodeMath"); mul.operation = "MULTIPLY"; mul.inputs[1].default_value = 0.5; Lk.new(add.outputs[0], mul.inputs[0]); src = mul.outputs[0]
        Lk.new(src, cr.inputs[0]); el = cr.color_ramp.elements
        for k, h in enumerate(col):
            pos = k / (len(col) - 1)
            e = el[k] if k < 2 else el.new(pos)
            e.position = pos; e.color = lin(h)
        Lk.new(cr.outputs[0], i["Base Color"])
    else:
        i["Base Color"].default_value = lin(col)
    i["Metallic"].default_value = spec.get("met", 0.0); i["Roughness"].default_value = spec.get("rough", 0.5)
    if spec.get("coat"): i["Coat Weight"].default_value = spec["coat"]; i["Coat Roughness"].default_value = 0.05
    if spec.get("emit"):
        i["Emission Color"].default_value = lin(spec.get("ec", col if isinstance(col, str) else col[0])); i["Emission Strength"].default_value = spec["emit"]
    if spec.get("noise"):  # subtle grain for rubber / grips / saddle
        tx = N.new("ShaderNodeTexNoise"); tx.inputs["Scale"].default_value = spec["noise"]
        bp = N.new("ShaderNodeBump"); bp.inputs["Strength"].default_value = 0.25
        Lk.new(tx.outputs["Fac"], bp.inputs["Height"]); Lk.new(bp.outputs[0], i["Normal"])
    if spec.get("carbon"):
        tc = N.new("ShaderNodeTexCoord"); ck = N.new("ShaderNodeTexChecker"); ck.inputs["Scale"].default_value = 60
        ck.inputs["Color1"].default_value = lin("#1A1B1F"); ck.inputs["Color2"].default_value = lin("#2A2C33")
        Lk.new(tc.outputs["Object"], ck.inputs["Vector"]); Lk.new(ck.outputs["Color"], i["Base Color"])
    return m


BASE = {  # shared defaults; variants override
    "tire": dict(c="#1B1B1E", rough=0.85, noise=180), "skin": dict(c="#9B7650", rough=0.8, noise=180),
    "metal": dict(c="#B9BEC7", met=1.0, rough=0.28), "chrome": dict(c="#DDE2EA", met=1.0, rough=0.08),
    "dark": dict(c="#1E2026", rough=0.45), "hub": dict(c="#2A2D34", met=0.8, rough=0.35),
    "spoke": dict(c="#C9CDD4", met=1.0, rough=0.25), "rotor": dict(c="#C4C8CF", met=1.0, rough=0.22),
    "chain": dict(c="#9EA3AB", met=1.0, rough=0.3), "chain2": dict(c="#4A4E57", met=1.0, rough=0.35),
    "cog": dict(c="#C8CCD3", met=1.0, rough=0.2), "cog2": dict(c="#8E939C", met=1.0, rough=0.25),
    "ring": dict(c="#1E2026", met=0.7, rough=0.3), "crank": dict(c="#1E2026", met=0.6, rough=0.3),
    "pedal": dict(c="#1E2026", met=0.6, rough=0.4), "grip": dict(c="#1C1D21", rough=0.8, noise=300),
    "bar": dict(c="#1E2026", met=0.6, rough=0.3), "saddle": dict(c="#16171B", rough=0.6, noise=250),
    "saddle2": dict(c="#2C2E35", rough=0.55), "cable": dict(c="#141518", rough=0.4), "crown": dict(c="#16171B", met=0.5, rough=0.3),
    "lower": dict(c="#16171B", rough=0.35, coat=0.6), "stanch": dict(c="#C9A04A", met=1.0, rough=0.2),
    "spring": dict(c="#E4572E", rough=0.3, coat=0.8), "peg": dict(c="#C9CDD4", met=1.0, rough=0.25),
    "carbon": dict(c="#1A1B1F", rough=0.3, coat=1.0, carbon=True), "neon": dict(c="#2EF9FF", emit=6.0),
    "rim": dict(c="#1E2026", met=0.5, rough=0.3), "rim2": dict(c="#E4572E", met=0.9, rough=0.3),
    "badge": dict(c="#D9DDE4", met=1.0, rough=0.2), "decal": dict(c="#FFFFFF", rough=0.35), "decal2": dict(c="#E4572E", rough=0.35),
}

VARIANTS = {
    "A": dict(title="A — Реализм-премиум",
              MTB=dict(ts=1.0, skinwall=True, spokes="wire", coil=True, gusset=True,
                       mats={"paint": dict(c=["#0B1E3A", "#136F84", "#3FC1C9", "#EEF6F7"], axis="Z", met=0.55, rough=0.22, coat=1.0),
                             "paint2": dict(c="#0B1E3A", met=0.55, rough=0.22, coat=1.0),
                             "anod": dict(c="#E4572E", met=1.0, rough=0.3), "anod2": dict(c="#E4572E", met=1.0, rough=0.3),
                             "decal": dict(c="#FFFFFF", rough=0.3), "decal2": dict(c="#E4572E", met=0.6, rough=0.3)},
                       brand=("VELTRA", "APEX 29"), font="segoeuib.ttf"),
              BMX=dict(ts=1.0, skinwall=True, spokes="wire", gusset=True,
                       mats={"paint": dict(c=["#4B1D7A", "#1F6F9C", "#2FA36B", "#D9B23A", "#C2402A", "#7A1D6E"], axis="Y", diag=True, met=1.0, rough=0.14, coat=1.0),
                             "paint2": dict(c="#1E2026", rough=0.3), "anod": dict(c="#D9A43A", met=1.0, rough=0.22), "anod2": dict(c="#D9A43A", met=1.0, rough=0.22),
                             "chain": dict(c="#D9A43A", met=1.0, rough=0.25), "chain2": dict(c="#8A6A22", met=1.0, rough=0.3),
                             "ring": dict(c="#1E2026", met=0.6, rough=0.3), "decal": dict(c="#F4F4F6", rough=0.3), "decal2": dict(c="#1E2026", rough=0.3)},
                       brand=("VELTRA", "OILSLICK PRO"), font="segoeuib.ttf"),
              ramp=dict(dirt=("#7A5534", "#A4774C", "#5C3E25"), wood=("#9C6B3E", "#7A4F2B"), grass="#5D7A35",
                        sky=("#F6D3A1", "#5E9BD6"), sun=(1.0, 0.86, 0.68), banner=("#0B1E3A", "#E4572E", "#FFFFFF"),
                        text="VELTRA DIRT TOUR", flags=["#E4572E", "#0B1E3A", "#EEF6F7", "#3FC1C9"], props="hay", font="segoeuib.ttf"),
              studio=("#1A222C", "#5E7286"), look="AgX - Medium High Contrast"),
    "B": dict(title="B — Стилизованный игровой",
              MTB=dict(ts=1.4, rs=1.04, trs=1.35, knob=1.45, spokes="thick", coil=True, gusset=True, two_tone=True, bws=1.05, sw=1.15, rimS=1.25, rim_stripe=True, rotS=1.1,
                       mats={"paint": dict(c="#7BE01A", rough=0.35, coat=0.4), "paint2": dict(c="#7B2FF7", rough=0.35, coat=0.4),
                             "anod": dict(c="#FF2E88", met=0.3, rough=0.35), "anod2": dict(c="#FF2E88", met=0.3, rough=0.35),
                             "stanch": dict(c="#FFD23F", met=0.4, rough=0.25), "spring": dict(c="#FFD23F", rough=0.35),
                             "rim": dict(c="#7B2FF7", rough=0.35), "rim2": dict(c="#FFD23F", rough=0.35), "spoke": dict(c="#FFD23F", rough=0.35),
                             "tire": dict(c="#26262C", rough=0.8), "grip": dict(c="#FF2E88", rough=0.7), "saddle2": dict(c="#7BE01A", rough=0.5),
                             "decal": dict(c="#FFFFFF", rough=0.4), "decal2": dict(c="#1B1530", rough=0.4)},
                       brand=("RIDGEPOP", "MONSTA"), font="impact.ttf"),
              BMX=dict(ts=1.4, rs=1.04, trs=1.3, knob=1.4, spokes="thick", gusset=True, two_tone=True, bws=1.05, sw=1.2, rimS=1.25, rim_stripe=True, rotS=1.1,
                       mats={"paint": dict(c="#FF7A00", rough=0.35, coat=0.4), "paint2": dict(c="#00B8F5", rough=0.35, coat=0.4),
                             "anod": dict(c="#00B8F5", met=0.3, rough=0.35), "anod2": dict(c="#00B8F5", met=0.3, rough=0.35),
                             "peg": dict(c="#00B8F5", met=0.4, rough=0.3), "rim": dict(c="#00B8F5", rough=0.35), "rim2": dict(c="#FFFFFF", rough=0.35),
                             "spoke": dict(c="#FFFFFF", rough=0.35), "ring": dict(c="#00B8F5", met=0.3, rough=0.3),
                             "grip": dict(c="#00B8F5", rough=0.7), "saddle2": dict(c="#FF7A00", rough=0.5),
                             "decal": dict(c="#FFFFFF", rough=0.4), "decal2": dict(c="#1B1530", rough=0.4)},
                       brand=("RIDGEPOP", "BLAZER"), font="impact.ttf"),
              ramp=dict(dirt=("#C8642C", "#E8894A", "#9A4A22"), wood=("#E0A050", "#C47A34"), grass="#5BC236",
                        sky=("#C9F2FF", "#3FB6F2"), sun=(1.0, 0.95, 0.85), banner=("#7B2FF7", "#FFD23F", "#FFFFFF"),
                        text="RIDGEPOP JAM", flags=["#FF2E88", "#FFD23F", "#7BE01A", "#00B8F5", "#7B2FF7"], props="tires", font="impact.ttf", chunky=True),
              studio=("#3B3FC4", "#9AA8FF"), look="AgX - Punchy"),
    "C": dict(title="C — Фантазийный легендарный",
              MTB=dict(ts=1.12, shape="blade", spokes="blade", coil=False, gusset=False, welds=False, rim_neon=True, rotor_neon=True,
                       mats={"paint": dict(c=["#07040F", "#2B0B6B", "#7A1FD1", "#F72585"], axis="Y", diag=True, met=0.7, rough=0.16, coat=1.0),
                             "paint2": dict(c="#0B0716", met=0.6, rough=0.2, coat=1.0),
                             "neon": dict(c="#2EF9FF", emit=3.5), "anod": dict(c="#F2C14E", met=1.0, rough=0.2), "anod2": dict(c="#F2C14E", met=1.0, rough=0.2),
                             "stanch": dict(c="#F2C14E", met=1.0, rough=0.15), "rim": dict(c="#0B0716", met=0.6, rough=0.2),
                             "ring": dict(c="#F2C14E", met=1.0, rough=0.2), "crank": dict(c="#0B0716", met=0.7, rough=0.2),
                             "badge": dict(c="#2EF9FF", emit=6.0), "decal": dict(c="#2EF9FF", emit=5.0), "decal2": dict(c="#F2C14E", met=1.0, rough=0.2)},
                       brand=("NOVAFORGE", "VOID COMET"), font="bahnschrift.ttf"),
              BMX=dict(ts=1.12, shape="blade", spokes="blade", gusset=False, welds=False, rim_neon=True, rotor_neon=True,
                       mats={"paint": dict(c=["#0A0606", "#4A0A0A", "#C21F1F", "#FF8A00", "#FFD15C"], axis="Y", diag=True, met=0.8, rough=0.15, coat=1.0),
                             "paint2": dict(c="#120808", met=0.6, rough=0.2, coat=1.0),
                             "neon": dict(c="#FF7A1A", emit=3.5), "anod": dict(c="#F2C14E", met=1.0, rough=0.18), "anod2": dict(c="#F2C14E", met=1.0, rough=0.18),
                             "peg": dict(c="#F2C14E", met=1.0, rough=0.2), "ring": dict(c="#F2C14E", met=1.0, rough=0.2), "rim": dict(c="#120808", met=0.6, rough=0.2),
                             "badge": dict(c="#FF7A1A", emit=6.0), "decal": dict(c="#FFB23A", emit=4.0), "decal2": dict(c="#F2C14E", met=1.0, rough=0.2)},
                       brand=("NOVAFORGE", "SOLAR DRAKE"), font="bahnschrift.ttf"),
              ramp=dict(dirt=("#3A2A3A", "#5A4058", "#251A28"), wood=("#2A1E1E", "#3A2A26"), grass="#1F3A3A",
                        sky=("#FF7A5C", "#1A0B3A"), sun=(1.0, 0.55, 0.6), banner=("#0B0716", "#2EF9FF", "#F2C14E"),
                        text="NOVAFORGE LEGENDS", flags=["#2EF9FF", "#F72585", "#F2C14E"], props="crystal", font="bahnschrift.ttf", neon="#2EF9FF", neon2="#F72585"),
              studio=("#06030C", "#2A1450"), look="AgX - Medium High Contrast"),
}


# ================================================================== scene objects
def coll(name, parent=None):
    c = bpy.data.collections.get(name) or bpy.data.collections.new(name)
    par = parent or bpy.context.scene.collection
    if c.name not in [x.name for x in par.children]: par.children.link(c)
    return c


def finish(o, name, col, mats, origin=V()):
    me = bpy.data.meshes.new(name); me.from_pydata([tuple(v - origin) for v in o.v], [], o.f)
    keys = []
    for k in o.m:
        if k not in keys: keys.append(k)
    for k in keys: me.materials.append(mats[k])
    for pl in me.polygons:
        pl.material_index = keys.index(o.m[pl.index]); pl.use_smooth = o.sm[pl.index]
    bm = bmesh.new(); bm.from_mesh(me); bmesh.ops.recalc_face_normals(bm, faces=bm.faces); bm.to_mesh(me); bm.free()
    try: me.set_sharp_from_angle(angle=math.radians(40))
    except Exception: pass
    ob = bpy.data.objects.new(name, me); ob.location = origin; col.objects.link(ob)
    return ob


def tris(ob):
    return sum(len(p.vertices) - 2 for p in ob.data.polygons)


def text_mesh(txt, font, size, col, name, mat, place, extrude=0.0, maxw=None):
    """flat text -> mesh; place(x, y) -> world point (wraps text on a surface)"""
    cu = bpy.data.curves.new(name, "FONT"); cu.body = txt; cu.size = size; cu.align_x = "CENTER"; cu.align_y = "CENTER"
    cu.resolution_u = 2; cu.extrude = extrude
    fp = os.path.join(FONTS, font)
    if os.path.exists(fp): cu.font = bpy.data.fonts.load(fp, check_existing=True)
    tob = bpy.data.objects.new(name + "_tmp", cu); bpy.context.scene.collection.objects.link(tob)
    dg = bpy.context.evaluated_depsgraph_get(); me0 = bpy.data.meshes.new_from_object(tob.evaluated_get(dg))
    xs = [v.co.x for v in me0.vertices]; f = 1.0
    if maxw and xs and max(xs) - min(xs) > maxw: f = maxw / (max(xs) - min(xs))
    o = Obj(); o.add([place(v.co.x * f, v.co.y * f) for v in me0.vertices], [list(p.vertices) for p in me0.polygons], "decal")
    bpy.data.objects.remove(tob); bpy.data.curves.remove(cu); bpy.data.meshes.remove(me0)
    ob = finish(o, name, col, {"decal": mat}); return ob


def tube_decal(txt, font, size, a, b, r_lat, r_n, side, col, name, mat, shift=0.0):
    a, b = V(a), V(b); D = (b - a).normalized()
    if side < 0: D = -D
    Nn = X * side; Up = Nn.cross(D).normalized(); c = a.lerp(b, 0.5 + shift)
    def place(x, y):
        yy = max(-0.98, min(0.98, y / r_n)); lat = r_lat * math.sqrt(1 - yy * yy) + 0.006
        return c + D * x + Up * y + Nn * lat
    return text_mesh(txt, font, size, col, name, mat, place, maxw=(V(b) - V(a)).length * 0.8)


def build_bike_asset(var, kind):
    cfg = VARIANTS[var][kind]; S = dict(cfg); S.setdefault("ts", 1.0)
    spec = dict(BASE); spec.update(cfg["mats"])
    mats = {k: mk_mat(f"{var}_{kind}_{k}", v) for k, v in spec.items()}
    col = coll(f"{var}_{kind}", coll(f"Variant_{var}"))
    P, origins, info = build_bike(kind, S)
    root = bpy.data.objects.new(f"{var}_{kind}", None); col.objects.link(root)
    obs = []
    for k in PARTS:
        ob = finish(P[k], f"{var}_{kind}_{k}", col, mats, origins[k]); ob.parent = root; obs.append(ob)
    # decals (flat text wrapped on the tubes, both sides) - become a texture in Roblox
    fr = obs[0]; dec = []
    for side in (1, -1):
        a_, b_, rl, rn = info["dec_dt"]
        dec.append(tube_decal(cfg["brand"][0], cfg["font"], rn * 1.3, a_, b_, rl, rn, side, col, f"{var}_{kind}_Decal{side}", mats["decal"], 0.0))
        a_, b_, rl, rn = info["dec_tt"]
        dec.append(tube_decal(cfg["brand"][1], cfg["font"], rn * 0.95, a_, b_, rl, rn, side, col, f"{var}_{kind}_Model{side}", mats["decal2"], 0.0))
    for d_ in dec: d_.parent = root; d_.matrix_parent_inverse = root.matrix_world.inverted()
    STATS[f"{var}_{kind}"] = dict(tris={o.name.split("_")[-1]: tris(o) for o in obs}, total=sum(tris(o) for o in obs),
                                  decal_tris=sum(tris(o) for o in dec))
    return root


# ------------------------------------------------------------------ ramp
def kicker_stations(H, theta, crest, back, N):
    th = math.radians(theta); R = H / (1 - math.cos(th))
    st = [(R * math.sin(th * i / N), R * (1 - math.cos(th * i / N))) for i in range(N + 1)]
    yL = st[-1][0]; st.append((yL + crest, H)); st.append((yL + crest + 0.4, H - 0.15))
    st.append((yL + crest + 0.4 + (H - 0.15) / math.tan(math.radians(back)), 0.0))
    return st, N, yL, R


def dirt_mat(name, cfg):
    m = bpy.data.materials.get(name)
    if m: bpy.data.materials.remove(m)
    m = bpy.data.materials.new(name); m.use_nodes = True; nt = m.node_tree; N = nt.nodes; L = nt.links
    bs = N["Principled BSDF"]; bs.inputs["Roughness"].default_value = 0.92
    tc = N.new("ShaderNodeTexCoord"); sep = N.new("ShaderNodeSeparateXYZ"); L.new(tc.outputs["Object"], sep.inputs[0])
    nz = N.new("ShaderNodeTexNoise"); nz.inputs["Scale"].default_value = 1.6; nz.inputs["Detail"].default_value = 8; L.new(tc.outputs["Object"], nz.inputs["Vector"])
    nz2 = N.new("ShaderNodeTexNoise"); nz2.inputs["Scale"].default_value = 14; nz2.inputs["Detail"].default_value = 4; L.new(tc.outputs["Object"], nz2.inputs["Vector"])
    cr = N.new("ShaderNodeValToRGB"); L.new(nz.outputs["Fac"], cr.inputs[0])
    cr.color_ramp.elements[0].position = 0.35; cr.color_ramp.elements[0].color = lin(cfg["dirt"][0])
    cr.color_ramp.elements[1].position = 0.7; cr.color_ramp.elements[1].color = lin(cfg["dirt"][1])
    # tyre tracks: grooves along Y at several x lines (riding face only)
    track = None
    for xt, wdt in ((-0.55, 0.16), (0.35, 0.14), (0.05, 0.12), (1.3, 0.12), (-1.5, 0.12)):
        sb = N.new("ShaderNodeMath"); sb.operation = "SUBTRACT"; sb.inputs[1].default_value = xt; L.new(sep.outputs["X"], sb.inputs[0])
        ab = N.new("ShaderNodeMath"); ab.operation = "ABSOLUTE"; L.new(sb.outputs[0], ab.inputs[0])
        mr = N.new("ShaderNodeMapRange"); mr.inputs["From Min"].default_value = wdt * 0.4; mr.inputs["From Max"].default_value = wdt
        mr.inputs["To Min"].default_value = 1.0; mr.inputs["To Max"].default_value = 0.0; L.new(ab.outputs[0], mr.inputs["Value"])
        if track is None: track = mr.outputs[0]
        else:
            mx = N.new("ShaderNodeMath"); mx.operation = "MAXIMUM"; L.new(track, mx.inputs[0]); L.new(mr.outputs[0], mx.inputs[1]); track = mx.outputs[0]
    geo = N.new("ShaderNodeNewGeometry"); sn = N.new("ShaderNodeSeparateXYZ"); L.new(geo.outputs["Normal"], sn.inputs[0])
    top = N.new("ShaderNodeMapRange"); top.inputs["From Min"].default_value = 0.35; top.inputs["From Max"].default_value = 0.6; L.new(sn.outputs["Z"], top.inputs["Value"])
    tm = N.new("ShaderNodeMath"); tm.operation = "MULTIPLY"; L.new(track, tm.inputs[0]); L.new(top.outputs[0], tm.inputs[1])
    # side darker + grass at the foot of the sides
    side = N.new("ShaderNodeMath"); side.operation = "SUBTRACT"; side.inputs[0].default_value = 1.0; L.new(top.outputs[0], side.inputs[1])
    mix1 = N.new("ShaderNodeMix"); mix1.data_type = "RGBA"; L.new(side.outputs[0], mix1.inputs["Factor"]); L.new(cr.outputs[0], mix1.inputs[6])
    mix1.inputs[7].default_value = lin(cfg["dirt"][2])
    mix2 = N.new("ShaderNodeMix"); mix2.data_type = "RGBA"; L.new(tm.outputs[0], mix2.inputs["Factor"]); L.new(mix1.outputs[2], mix2.inputs[6])
    mix2.inputs[7].default_value = lin(cfg["dirt"][2])
    gz = N.new("ShaderNodeMapRange"); gz.inputs["From Min"].default_value = 1.4; gz.inputs["From Max"].default_value = 0.3; L.new(sep.outputs["Z"], gz.inputs["Value"])
    gn = N.new("ShaderNodeMath"); gn.operation = "MULTIPLY"; L.new(gz.outputs[0], gn.inputs[0]); L.new(nz2.outputs["Fac"], gn.inputs[1])
    gs = N.new("ShaderNodeMath"); gs.operation = "MULTIPLY"; L.new(gn.outputs[0], gs.inputs[0]); L.new(side.outputs[0], gs.inputs[1])
    gt = N.new("ShaderNodeMapRange"); gt.inputs["From Min"].default_value = 0.25; gt.inputs["From Max"].default_value = 0.45; L.new(gs.outputs[0], gt.inputs["Value"])
    mix3 = N.new("ShaderNodeMix"); mix3.data_type = "RGBA"; L.new(gt.outputs[0], mix3.inputs["Factor"]); L.new(mix2.outputs[2], mix3.inputs[6])
    mix3.inputs[7].default_value = lin(cfg["grass"])
    L.new(mix3.outputs[2], bs.inputs["Base Color"])
    # bump: noise + grooves
    bsum = N.new("ShaderNodeMath"); bsum.operation = "MULTIPLY_ADD"; bsum.inputs[1].default_value = -0.6
    L.new(tm.outputs[0], bsum.inputs[0]); L.new(nz2.outputs["Fac"], bsum.inputs[2])
    bp = N.new("ShaderNodeBump"); bp.inputs["Strength"].default_value = 0.6 if not cfg.get("chunky") else 0.35; bp.inputs["Distance"].default_value = 0.05
    L.new(bsum.outputs[0], bp.inputs["Height"]); L.new(bp.outputs[0], bs.inputs["Normal"])
    if cfg.get("neon"):  # glowing cracks on the sides
        vr = N.new("ShaderNodeTexVoronoi"); vr.feature = "DISTANCE_TO_EDGE"; vr.inputs["Scale"].default_value = 0.9; L.new(tc.outputs["Object"], vr.inputs["Vector"])
        ce = N.new("ShaderNodeMapRange"); ce.inputs["From Min"].default_value = 0.03; ce.inputs["From Max"].default_value = 0.0; L.new(vr.outputs["Distance"], ce.inputs["Value"])
        cm = N.new("ShaderNodeMath"); cm.operation = "MULTIPLY"; L.new(ce.outputs[0], cm.inputs[0]); L.new(side.outputs[0], cm.inputs[1])
        cs = N.new("ShaderNodeMath"); cs.operation = "MULTIPLY"; cs.inputs[1].default_value = 6.0; L.new(cm.outputs[0], cs.inputs[0])
        bs.inputs["Emission Color"].default_value = lin(cfg["neon2"]); L.new(cs.outputs[0], bs.inputs["Emission Strength"])
    return m


def wood_mat(name, c1, c2, painted=False):
    m = bpy.data.materials.get(name)
    if m: bpy.data.materials.remove(m)
    m = bpy.data.materials.new(name); m.use_nodes = True; nt = m.node_tree; N = nt.nodes; L = nt.links
    bs = N["Principled BSDF"]; bs.inputs["Roughness"].default_value = 0.7 if not painted else 0.45
    tc = N.new("ShaderNodeTexCoord"); mp = N.new("ShaderNodeMapping"); mp.inputs["Scale"].default_value = (1.0, 1.0, 6.0)
    L.new(tc.outputs["Object"], mp.inputs["Vector"])
    wv = N.new("ShaderNodeTexWave"); wv.wave_type = "BANDS"; wv.inputs["Scale"].default_value = 3.0; wv.inputs["Distortion"].default_value = 6.0
    wv.inputs["Detail"].default_value = 3; L.new(mp.outputs[0], wv.inputs["Vector"])
    cr = N.new("ShaderNodeValToRGB"); L.new(wv.outputs["Fac"], cr.inputs[0])
    cr.color_ramp.elements[0].color = lin(c2); cr.color_ramp.elements[1].color = lin(c1)
    if painted: cr.color_ramp.elements[0].position = 0.6
    L.new(cr.outputs[0], bs.inputs["Base Color"])
    bp = N.new("ShaderNodeBump"); bp.inputs["Strength"].default_value = 0.3; L.new(wv.outputs["Fac"], bp.inputs["Height"]); L.new(bp.outputs[0], bs.inputs["Normal"])
    return m


def straw_mat(name, c1="#D9B45A", c2="#A07A2E"):
    m = bpy.data.materials.get(name)
    if m: bpy.data.materials.remove(m)
    m = bpy.data.materials.new(name); m.use_nodes = True; nt = m.node_tree; N = nt.nodes; L = nt.links
    bs = N["Principled BSDF"]; bs.inputs["Roughness"].default_value = 0.9
    tc = N.new("ShaderNodeTexCoord"); mp = N.new("ShaderNodeMapping"); mp.inputs["Scale"].default_value = (2.0, 2.0, 30.0)
    L.new(tc.outputs["Object"], mp.inputs["Vector"]); nz = N.new("ShaderNodeTexNoise"); nz.inputs["Scale"].default_value = 6; nz.inputs["Detail"].default_value = 10
    L.new(mp.outputs[0], nz.inputs["Vector"]); cr = N.new("ShaderNodeValToRGB"); L.new(nz.outputs["Fac"], cr.inputs[0])
    cr.color_ramp.elements[0].color = lin(c2); cr.color_ramp.elements[1].color = lin(c1)
    L.new(cr.outputs[0], bs.inputs["Base Color"])
    bp = N.new("ShaderNodeBump"); bp.inputs["Strength"].default_value = 0.7; L.new(nz.outputs["Fac"], bp.inputs["Height"]); L.new(bp.outputs[0], bs.inputs["Normal"])
    return m


def build_ramp(var):
    cfg = VARIANTS[var]["ramp"]; col = coll(f"{var}_RampM", coll(f"Variant_{var}"))
    H, theta, W, flare, crest, back, Nst = 8.0, 55, 8.0, 0.5, 0.6, 52, 18
    st, n_arc, yL, Rt = kicker_stations(H, theta, crest, back, Nst)
    ymid = (st[0][0] + st[-1][0]) / 2
    chunky = cfg.get("chunky", False)
    o = Obj(); rings = []
    for i, (y, z) in enumerate(st):
        fl = flare * z; k = min(1.0, z / 1.2); c = 0.55 * k
        sec = [(-W / 2 - fl, 0.0), (-W / 2 - fl * 0.55, z * 0.5), (-W / 2 - 0.05, z - c), (-W / 2 + c * 0.6, z - 0.04), (-W / 4, z), (0, z), (W / 4, z),
               (W / 2 - c * 0.6, z - 0.04), (W / 2 + 0.05, z - c), (W / 2 + fl * 0.55, z * 0.5), (W / 2 + fl, 0.0)]
        ring = []
        for j, (x, zz) in enumerate(sec):
            jit = 0.0 if j in (4, 5, 6) else (_hash(i, j) - 0.5) * (0.25 if not chunky else 0.1) * min(1.0, z / 2)
            ring.append(V((x + jit * (1 if x > 0 else -1), y - ymid, max(0.0, zz + jit * 0.5))))
        ring.append(V((0, y - ymid, 0.0)))
        rings.append(ring)
    loft(o, "dirt", rings, caps=True, smooth=True)
    mats = {"dirt": dirt_mat(f"{var}_dirt", cfg), "wood": wood_mat(f"{var}_wood", cfg["wood"][0], cfg["wood"][1], chunky),
            "wood2": wood_mat(f"{var}_wood2", cfg["wood"][1], cfg["wood"][0], chunky),
            "metal": mk_mat(f"{var}_r_metal", dict(c="#6E737C", met=1.0, rough=0.4))}
    if cfg.get("neon"): mats["neon"] = mk_mat(f"{var}_r_neon", dict(c=cfg["neon"], emit=8.0)); mats["neon2"] = mk_mat(f"{var}_r_neon2", dict(c=cfg["neon2"], emit=8.0))
    ramp = finish(o, f"{var}_RampM_Dirt", col, mats)
    # lip planks over the top 40% of the transition + coping beam + posts + side boards
    w = Obj(); arc = st[:n_arc + 1]; i0 = int(n_arc * 0.7)
    pl = (0.12 if not chunky else 0.2)
    for i in range(i0, n_arc):
        (y0, z0), (y1, z1) = arc[i], arc[i + 1]; c = V((0, (y0 + y1) / 2 - ymid, (z0 + z1) / 2)); t = V((0, y1 - y0, z1 - z0)); seg = t.length; t.normalize()
        nrm = X.cross(t) * -1
        if nrm.z < 0: nrm = -nrm
        jitw = (_hash(i, 3) - 0.5) * 0.12
        for q in range(2):
            cq = c + t * (q - 0.5) * seg * 0.5
            box(w, "wood" if (i + q) % 2 else "wood2", cq + nrm * (pl / 2 + 0.01) + X * jitw * (1 - 2 * q), (W - 0.15 + abs(jitw), seg * 0.47, pl), rot_from(X, nrm), bev=0.025)
    yc = yL + crest / 2 - ymid
    sweep(w, "wood", [V((-W / 2 - 0.5, yc + 0.05, H + 0.15)), V((W / 2 + 0.5, yc + 0.05, H + 0.15))], 0.24 if not chunky else 0.32, 10)
    if cfg.get("neon"): sweep(w, "neon", [V((-W / 2 - 0.4, yc - 0.18, H + 0.2)), V((W / 2 + 0.4, yc - 0.18, H + 0.2))], 0.05, 6)
    for s in (-1, 1):
        for dy in (-0.3, 0.6):
            box(w, "wood2", V((s * (W / 2 + 0.3), yc + dy, (H + 0.5) / 2)), (0.32 if not chunky else 0.45, 0.32 if not chunky else 0.45, H + 0.5), bev=0.04)
        for zz in (H * 0.35, H * 0.7):
            box(w, "wood", V((s * (W / 2 + 0.48), yc + 0.15, zz)), (0.12, 1.4, 0.32), bev=0.03)
        # side retaining boards along the upper lip edge
        for i in range(i0, n_arc, 2):
            (y0, z0) = arc[i]
            box(w, "wood2", V((s * (W / 2 + 0.12), y0 - ymid, z0 / 2 + 0.2)), (0.1, 0.3, z0 + 0.4), bev=0.02)
        box(w, "metal", V((s * (W / 2 + 0.36), yc + 0.15, H * 0.53)), (0.05, 0.08, 0.6))
    finish(w, f"{var}_RampM_Lip", col, mats)
    STATS[f"{var}_RampM"] = dict(dirt=tris(ramp), lip=tris(bpy.data.objects[f"{var}_RampM_Lip"]))
    entry_y = st[0][0] - ymid; land_y = st[-1][0] - ymid
    props(var, cfg, col, entry_y, yc, H, W, chunky)
    return entry_y, yc, H


def props(var, cfg, col, entry_y, yc, H, W, chunky):
    k = 1.25 if chunky else 1.0
    mats = {"pole": mk_mat(f"{var}_pole", dict(c="#2A2D34" if var != "B" else "#FFFFFF", met=0.6, rough=0.35)),
            "ban": mk_mat(f"{var}_ban", dict(c=[cfg["banner"][0], cfg["banner"][0], cfg["banner"][1]], axis="X", rough=0.6)),
            "ban2": mk_mat(f"{var}_ban2", dict(c=cfg["banner"][1], rough=0.5, **({"emit": 4.0} if cfg.get("neon") else {}))),
            "txt": mk_mat(f"{var}_bantxt", dict(c=cfg["banner"][2], rough=0.4, **({"emit": 3.0} if cfg.get("neon") else {}))),
            "rope": mk_mat(f"{var}_rope", dict(c="#2A2A2A", rough=0.8)),
            "tire": mk_mat(f"{var}_ptire", dict(c="#1C1C1F", rough=0.85, noise=120)),
            "straw": straw_mat(f"{var}_straw"), "rock": mk_mat(f"{var}_rock", dict(c="#7D7A74" if var != "C" else "#3A3346", rough=0.85, noise=8)), "strap": mk_mat(f"{var}_strap", dict(c="#E4572E" if var != "B" else "#7B2FF7", rough=0.6))}
    for i, fc in enumerate(cfg["flags"]):
        mats[f"f{i}"] = mk_mat(f"{var}_flag{i}", dict(c=fc, rough=0.55, **({"emit": 2.5} if cfg.get("neon") else {})))
    o = Obj()
    # banner (left of the takeoff), angled to the approach
    bx, by = -W / 2 - 7.5, entry_y + 4.5
    bw, bh = 7.0 * k, 1.6 * k
    rot = Matrix.Rotation(math.radians(40), 4, "Z")
    def Rp(p): return (rot @ V(p).to_4d()).to_3d() + V((bx, by, 0))
    for s in (-1, 1): sweep(o, "pole", [Rp((s * bw / 2, 0, 0)), Rp((s * bw / 2, 0, 3.4 * k))], 0.09 * k, 10)
    box(o, "ban", Rp((0, 0, 3.4 * k - bh / 2 - 0.1)), (bw, 0.06, bh), rot)
    box(o, "ban2", Rp((0, -0.02, 3.4 * k - 0.12)), (bw + 0.1, 0.09, 0.16), rot)
    box(o, "ban2", Rp((0, -0.02, 3.4 * k - bh - 0.08)), (bw + 0.1, 0.09, 0.12), rot)
    finish(o, f"{var}_Banner", col, mats)
    tdir = (rot @ V((1, 0, 0, 0))).to_3d(); tnorm = (rot @ V((0, -1, 0, 0))).to_3d()
    c0 = Rp((0, -0.05, 3.4 * k - bh / 2 - 0.1))
    text_mesh(cfg["text"], cfg["font"], bh * 0.5, col, f"{var}_BannerText", mats["txt"], lambda x, y: c0 + tdir * x + Z * y + tnorm * 0.0)
    # pennant string between two poles on the right side
    o = Obj(); px = W / 2 + 6.0
    P0, P1 = V((px - 0.5, entry_y + 1.0, 0)), V((px + 1.5, yc + 0.5, 0))
    hgt = 4.2 * k
    for P in (P0, P1): sweep(o, "pole", [P, P + Z * hgt], 0.07 * k, 8)
    rope = [P0.lerp(P1, t) + Z * (hgt - 0.1 - 0.7 * math.sin(math.pi * t)) for t in [i / 16 for i in range(17)]]
    sweep(o, "rope", rope, 0.025, 4, k=1)
    nf = 14
    for i in range(nf):
        t = (i + 0.5) / nf; a = P0.lerp(P1, t) + Z * (hgt - 0.1 - 0.7 * math.sin(math.pi * t))
        dirv = (P1 - P0).normalized(); fw = 0.32 * k
        side = dirv.cross(Z).normalized()
        o.add([a - dirv * fw, a + dirv * fw, a - Z * 0.7 * k + side * 0.08 * math.sin(i)], [[0, 1, 2]], f"f{i % len(cfg['flags'])}")
    # feather flags near the lip
    for j, (fx, fy) in enumerate(((-W / 2 - 5.0, yc + 1.5), (W / 2 + 5.4, yc + 3.0), (-W / 2 - 4.0, entry_y - 2))):
        base = V((fx, fy, 0)); sweep(o, "pole", [base, base + Z * 5.0 * k], 0.06 * k, 8)
        prof = [(0.0, 5.0), (0.9, 4.7), (1.05, 3.6), (0.8, 2.0), (0.0, 1.4)]
        prism(o, f"f{j % 2}", [(a * k, b * k) for a, b in prof], base + V((0.06, 0, 0)), Y if j != 1 else -Y, Z, 0.03)
    finish(o, f"{var}_Flags", col, mats)
    # props: hay bales / tire stacks / crystals
    o = Obj()
    def bale(c, r=0.0, s=1.0):
        M = Matrix.Rotation(r, 4, "Z")
        box(o, "straw", c + Z * 0.45 * s * k, (1.7 * s * k, 0.95 * s * k, 0.9 * s * k), M, bev=0.18 * s)
        for dx in (-0.45, 0.45):
            box(o, "strap", c + Z * 0.45 * s * k + (M @ V((dx * s * k, 0, 0, 0))).to_3d(), (0.06, 0.98 * s * k, 0.93 * s * k), M)
    def tires(c, nt=3, s=1.0):
        for i in range(nt):
            torus(o, "tire", c + Z * (0.22 + 0.42 * i) * s * k, Z, 0.55 * s * k, 0.22 * s * k, nu=20, nv=8, sx=1.0)
    lx = W / 2 + H * 0.5 + 1.6
    if cfg["props"] == "hay":
        bale(V((lx, yc - 1.5, 0)), 0.1); bale(V((lx + 0.2, yc + 0.2, 0)), -0.05); bale(V((lx + 0.1, yc - 0.65, 0.9 * k)), 0.05)
        bale(V((-lx, yc - 1.0, 0)), -0.1); bale(V((-lx - 1.9, entry_y + 1.5, 0)), 1.2)
        tires(V((-lx - 1.2, yc + 1.4, 0)), 3)
    elif cfg["props"] == "tires":
        for i, (dx, dy) in enumerate(((0, 0), (1.3, 0.9), (0.2, 1.9))): tires(V((lx + dx, yc - 1.5 + dy, 0)), 3 - (i == 2))
        tires(V((-lx - 0.6, yc - 0.5, 0)), 4); bale(V((-lx - 1.6, entry_y + 2.0, 0)), 1.1); bale(V((-lx, yc + 1.5, 0)), 0.1)
    else:  # crystal: glowing shards + tire stacks with neon rings
        tires(V((lx + 0.3, yc - 1.2, 0)), 3)
        torus(o, "f0", V((lx + 0.3, yc - 1.2, 1.15)), Z, 0.55, 0.05, nu=20, nv=4)
        bale(V((-lx - 1.5, entry_y + 2.0, 0)), 1.0)
        for j, (cx_, cy_, hh, tilt) in enumerate(((-lx, yc - 0.6, 2.6, 0.2), (-lx - 0.7, yc + 0.3, 1.7, -0.3), (-lx + 0.3, yc + 0.6, 1.2, 0.5),
                                                   (lx + 1.6, yc + 1.2, 2.2, -0.25), (lx + 2.2, yc + 0.4, 1.3, 0.35))):
            base = V((cx_, cy_, -0.2)); ax = V((math.sin(tilt), 0.15, 1)).normalized()
            sweep(o, f"f{j % 2}", [base, base + ax * hh * 0.7, base + ax * hh], [0.32, 0.3, 0.02], 6, smooth=False)
    for i in range(14):
        sd = -1 if i % 2 else 1; yy = entry_y + 3 + (yc + 4 - entry_y) * _hash(i, 21); xx = sd * (W / 2 + 0.5 + 4.2 * min(1, max(0, (yy - entry_y) / 12)) + 1.2 * _hash(i, 22))
        sz = (0.35 + 0.6 * _hash(i, 23)) * k
        box(o, "rock", V((xx, yy, sz * 0.25)), (sz * 1.3, sz, sz * 0.8), Euler((0.3 * _hash(i, 24), 0.4 * _hash(i, 25), 6 * _hash(i, 26))), bev=sz * 0.3)
    finish(o, f"{var}_Props", col, mats)


# ------------------------------------------------------------------ render rig
def reset():
    bpy.ops.wm.read_homefile(use_empty=True); STATS.clear()


def world(sky_lo, sky_hi, strength=1.0, hdri_str=0.6, hdri="sunset.exr", hi_pos=0.55):
    sc = bpy.context.scene; w = bpy.data.worlds.get("W") or bpy.data.worlds.new("W"); sc.world = w; w.use_nodes = True
    nt = w.node_tree; N = nt.nodes; L = nt.links; N.clear()
    out = N.new("ShaderNodeOutputWorld")
    env = N.new("ShaderNodeTexEnvironment")
    path = os.path.join(bpy.utils.system_resource('DATAFILES', path="studiolights/world"), hdri)
    env.image = bpy.data.images.load(path, check_existing=True)
    bg1 = N.new("ShaderNodeBackground"); bg1.inputs[1].default_value = hdri_str; L.new(env.outputs[0], bg1.inputs[0])
    tc = N.new("ShaderNodeTexCoord"); sep = N.new("ShaderNodeSeparateXYZ"); L.new(tc.outputs["Generated"], sep.inputs[0])
    cr = N.new("ShaderNodeValToRGB"); L.new(sep.outputs["Z"], cr.inputs[0])
    cr.color_ramp.elements[0].position = 0.0; cr.color_ramp.elements[0].color = lin(sky_lo)
    cr.color_ramp.elements[1].position = hi_pos; cr.color_ramp.elements[1].color = lin(sky_hi)
    bg2 = N.new("ShaderNodeBackground"); bg2.inputs[1].default_value = strength; L.new(cr.outputs[0], bg2.inputs[0])
    lp = N.new("ShaderNodeLightPath"); mx = N.new("ShaderNodeMixShader")
    L.new(lp.outputs["Is Camera Ray"], mx.inputs[0]); L.new(bg1.outputs[0], mx.inputs[1]); L.new(bg2.outputs[0], mx.inputs[2])
    L.new(mx.outputs[0], out.inputs[0])


def render_setup(look):
    sc = bpy.context.scene; sc.render.engine = "BLENDER_EEVEE"; sc.eevee.taa_render_samples = 64
    try: sc.eevee.use_raytracing = True; sc.eevee.use_shadows = True; sc.eevee.use_fast_gi = True
    except Exception: pass
    sc.view_settings.view_transform = "AgX"
    try: sc.view_settings.look = look
    except Exception: pass
    sc.render.film_transparent = False
    # glare for emissive parts
    try:
        ng = bpy.data.node_groups.get("Comp") or bpy.data.node_groups.new("Comp", "CompositorNodeTree")
        ng.nodes.clear()
        if not ng.interface.items_tree: ng.interface.new_socket("Image", in_out="OUTPUT", socket_type="NodeSocketColor")
        rl = ng.nodes.new("CompositorNodeRLayers"); gl = ng.nodes.new("CompositorNodeGlare"); out = ng.nodes.new("NodeGroupOutput")
        gl.inputs["Type"].default_value = "Bloom"; gl.inputs["Threshold"].default_value = 1.0; gl.inputs["Strength"].default_value = 0.6 if bpy.context.scene.get("glare") is None else bpy.context.scene["glare"]
        gl.inputs["Size"].default_value = 0.6
        ng.links.new(rl.outputs["Image"], gl.inputs["Image"]); ng.links.new(gl.outputs[0], out.inputs[0])
        sc.compositing_node_group = ng; sc.render.use_compositing = True
    except Exception as e: print("glare", e)


def light(name, kind, energy, loc, tgt, col=(1, 1, 1), size=1.0, angle=3.0):
    ob = bpy.data.objects.get(name)
    if ob: bpy.data.objects.remove(ob)
    d = bpy.data.lights.new(name, kind); d.energy = energy; d.color = col
    if kind == "SUN": d.angle = math.radians(angle)
    if kind == "AREA": d.size = size
    ob = bpy.data.objects.new(name, d); coll("Rig").objects.link(ob); ob.location = V(loc)
    ob.rotation_euler = (V(tgt) - V(loc)).to_track_quat("-Z", "Y").to_euler(); return ob


def cyclorama(name, c_lo, c_hi, face_dir, rough=0.5):
    """floor + curved back wall; the wall stands opposite face_dir (camera look direction)"""
    ob = bpy.data.objects.get(name)
    if ob: bpy.data.objects.remove(ob)
    o = Obj(); rings = []
    prof = [(-30, 0)] + [(8 + 6 * math.sin(math.pi / 2 * i / 8), 6 - 6 * math.cos(math.pi / 2 * i / 8)) for i in range(9)] + [(14, 30)]
    for x in (-40, 40): rings.append([V((x, y, z)) for y, z in prof])
    vs = [p for r in rings for p in r]; m = len(prof); fs = [[j, j + 1, m + j + 1, m + j] for j in range(m - 1)]
    o.add(vs, fs, "bg", True)
    mt = mk_mat(name + "_m", dict(c=[c_lo, c_lo, c_hi], axis="Z", rough=rough))
    ob = finish(o, name, coll("Rig"), {"bg": mt})
    ang = math.atan2(-face_dir.x, face_dir.y); ob.rotation_euler = (0, 0, ang)
    return ob


def cam(loc, tgt, lens):
    c = bpy.data.objects.get("Cam")
    if not c: c = bpy.data.objects.new("Cam", bpy.data.cameras.new("Cam")); coll("Rig").objects.link(c)
    c.location = V(loc); c.data.lens = lens; c.data.clip_end = 2000; c.rotation_euler = (V(tgt) - V(loc)).to_track_quat("-Z", "Y").to_euler()
    bpy.context.scene.camera = c; return c


def shot(path, rx, ry):
    sc = bpy.context.scene; sc.render.resolution_x = rx; sc.render.resolution_y = ry; sc.render.resolution_percentage = 100
    sc.render.image_settings.file_format = "PNG"; sc.render.filepath = path; bpy.ops.render.render(write_still=True)


def show_only(names):
    for c in bpy.context.scene.collection.children:
        if c.name.startswith("Variant_"):
            for cc in c.children: cc.hide_render = cc.name not in names


def build_variant(var):
    a = build_bike_asset(var, "MTB"); b = build_bike_asset(var, "BMX"); r = build_ramp(var)
    STATS[f"{var}_ramp_pts"] = r
    return {k: v for k, v in STATS.items() if k.startswith(var)}


def render_bike(var, kind, out):
    bpy.context.scene["glare"] = 0.3 if var == "C" else 0.6
    v = VARIANTS[var]; show_only({f"{var}_{kind}"})
    root = bpy.data.objects[f"{var}_{kind}"]; root.location = (0, 0, 0); root.rotation_euler = (0, 0, 0)
    world(v["studio"][0], v["studio"][1], 0.4, 0.7, "studio.exr" if var != "C" else "night.exr")
    render_setup(v["look"])
    cp = V((8.6, 6.2, 3.2)) if kind == "MTB" else V((7.4, 5.4, 2.9)); tg = V((0, 0.15, 1.45 if kind == "MTB" else 1.35))
    cyclorama("Cyc", v["studio"][0], v["studio"][1], (tg - cp).normalized() * V((1, 1, 0)), rough=0.35 if var == "C" else 0.6)
    bpy.data.objects["Cyc"].location = (0, 0, 0)
    warm = (1.0, 0.92, 0.82)
    light("Key", "AREA", 900, (6, -3, 7), (0, 0, 1.3), warm, 5)
    light("Fill", "AREA", 250, (2, 8, 3), (0, 0, 1.3), (0.8, 0.88, 1.0), 6)
    rim = {"A": (0.6, 0.85, 1.0), "B": (1.0, 0.6, 0.95), "C": (0.3, 0.95, 1.0) if kind == "MTB" else (1.0, 0.5, 0.2)}[var]
    light("Rim", "AREA", 1200 if var == "C" else 700, (-6, -2, 4), (0, 0, 1.5), rim, 4)
    light("Top", "AREA", 300, (0, 0, 9), (0, 0, 0), (1, 1, 1), 8)
    cam(cp, tg, 42); shot(out, 1400, 900)


def render_ramp(var, out):
    v = VARIANTS[var]; cfg = v["ramp"]; show_only({f"{var}_RampM", f"{var}_MTB"})
    entry_y, yc, H = STATS[f"{var}_ramp_pts"]
    world(cfg["sky"][0], cfg["sky"][1], 1.0, 0.8, "sunset.exr" if var != "B" else "sunrise.exr", hi_pos=0.28)
    render_setup(v["look"])
    o = bpy.data.objects.get("Cyc")
    if o: bpy.data.objects.remove(o)
    g = bpy.data.objects.get("Ground")
    if g: bpy.data.objects.remove(g)
    # ground: grass with a ridden dirt strip on the approach
    gd = Obj(); gd.add([(-200, -200, 0), (200, -200, 0), (200, 200, 0), (-200, 200, 0)], [[0, 1, 2, 3]], "g")
    G = finish(gd, "Ground", coll("Rig"), {"g": ground_mat(var, cfg)})
    # bike on the approach (for scale)
    scenery(var, cfg, entry_y)
    b = bpy.data.objects[f"{var}_MTB"]; b.location = (3.2, entry_y - 3.0, 0); b.rotation_euler = (0, 0, math.radians(22))
    s = cfg["sun"]
    for nm in ("Key", "Fill", "Rim", "Top"):
        ob = bpy.data.objects.get(nm)
        if ob: bpy.data.objects.remove(ob)
    light("Sun", "SUN", 4.0 if var != "C" else 3.4, (30, -12, 13), (0, 0, 0), s, angle=2.0)
    light("Fill", "SUN", 0.7, (-25, 20, 25), (0, 0, 0), (0.7, 0.8, 1.0), angle=20.0)
    cam((15.5, entry_y - 12.5, 3.6), (-2.5, yc - 3.0, 5.2), 24); shot(out, 1600, 1000)
    b.location = (0, 0, 0); b.rotation_euler = (0, 0, 0)


SCEN = {"A": dict(tree="#2E4A2C", tree2="#3D5E34", mount=("#5E7458", "#A9BCC8"), round=False),
        "B": dict(tree="#2FA84F", tree2="#7BE01A", mount=("#4FA06A", "#9FDcF5"), round=True),
        "C": dict(tree="#14262E", tree2="#1E3A44", mount=("#2A1A3E", "#8A3A6A"), round=False)}


def scenery(var, cfg, entry_y):
    """render-only backdrop: mountain ring + pine clusters (not part of the ramp asset)"""
    for nm in ("Scenery",):
        ob = bpy.data.objects.get(nm)
        if ob: bpy.data.objects.remove(ob)
    sc_ = SCEN[var]; o = Obj()
    mats = {"m0": mk_mat(f"{var}_mount0", dict(c=sc_["mount"][0], rough=0.9)), "m1": mk_mat(f"{var}_mount1", dict(c=sc_["mount"][1], rough=0.9)),
            "t": mk_mat(f"{var}_tree", dict(c=sc_["tree"], rough=0.8)), "t2": mk_mat(f"{var}_tree2", dict(c=sc_["tree2"], rough=0.8)),
            "tr": mk_mat(f"{var}_trunk", dict(c="#4A3424", rough=0.9))}
    for i in range(18):
        a = math.radians(-70 + 220 * i / 17 + (_hash(i, 1) - 0.5) * 8); dist = 150 + 50 * _hash(i, 2)
        c = V((math.sin(a) * dist, math.cos(a) * dist, -2)); r = 35 + 30 * _hash(i, 3); h = 22 + 30 * _hash(i, 4)
        far = dist > 175
        h *= 0.75; r *= 1.3
        sweep(o, "m1" if far else "m0", [c, c + Z * h * 0.45, c + Z * h * 0.85, c + Z * h], [r, r * 0.55, r * 0.18, 0.5], 12, smooth=True)
    for i in range(70):
        a = 2 * math.pi * _hash(i, 7); dist = 24 + 45 * _hash(i, 8)
        c = V((math.sin(a) * dist, math.cos(a) * dist, 0))
        if c.y < entry_y - 6 and c.x > -12: continue          # keep the camera corridor clear
        h = 6 + 6 * _hash(i, 9); m = "t" if i % 3 else "t2"
        sweep(o, "tr", [c, c + Z * h * 0.25], 0.25, 5, smooth=False)
        if sc_["round"]:
            sweep(o, m, [c + Z * h * 0.2, c + Z * h * 0.55, c + Z * h * 0.95], [h * 0.22, h * 0.3, 0.3], 8)
        else:
            for t0, t1, rr in ((0.18, 0.55, 0.3), (0.42, 0.78, 0.23), (0.65, 1.0, 0.15)):
                sweep(o, m, [c + Z * h * t0, c + Z * h * t1], [h * rr, 0.05], 7, smooth=False)
    finish(o, "Scenery", coll("Rig"), mats)


def ground_mat(var, cfg):
    name = f"{var}_groundmat"; m = bpy.data.materials.get(name)
    if m: bpy.data.materials.remove(m)
    m = bpy.data.materials.new(name); m.use_nodes = True; nt = m.node_tree; N = nt.nodes; L = nt.links
    bs = N["Principled BSDF"]; bs.inputs["Roughness"].default_value = 0.95
    tc = N.new("ShaderNodeTexCoord"); sep = N.new("ShaderNodeSeparateXYZ"); L.new(tc.outputs["Object"], sep.inputs[0])
    nz = N.new("ShaderNodeTexNoise"); nz.inputs["Scale"].default_value = 0.35; nz.inputs["Detail"].default_value = 6; L.new(tc.outputs["Object"], nz.inputs["Vector"])
    ab = N.new("ShaderNodeMath"); ab.operation = "ABSOLUTE"; L.new(sep.outputs["X"], ab.inputs[0])
    mr = N.new("ShaderNodeMapRange"); mr.inputs["From Min"].default_value = 3.5; mr.inputs["From Max"].default_value = 7.0; L.new(ab.outputs[0], mr.inputs["Value"])
    mn = N.new("ShaderNodeMath"); mn.operation = "MULTIPLY_ADD"; mn.inputs[1].default_value = 0.6; L.new(nz.outputs["Fac"], mn.inputs[0]); L.new(mr.outputs[0], mn.inputs[2])
    mx = N.new("ShaderNodeMath"); mx.operation = "SUBTRACT"; mx.inputs[1].default_value = 0.3; L.new(mn.outputs[0], mx.inputs[0])
    cl = N.new("ShaderNodeClamp"); L.new(mx.outputs[0], cl.inputs[0])
    mix = N.new("ShaderNodeMix"); mix.data_type = "RGBA"; L.new(cl.outputs[0], mix.inputs["Factor"])
    mix.inputs[6].default_value = lin(cfg["dirt"][0]); mix.inputs[7].default_value = lin(cfg["grass"])
    n2 = N.new("ShaderNodeTexNoise"); n2.inputs["Scale"].default_value = 3; L.new(tc.outputs["Object"], n2.inputs["Vector"])
    mix2 = N.new("ShaderNodeMix"); mix2.data_type = "RGBA"; mix2.blend_type = "MULTIPLY"; mix2.inputs["Factor"].default_value = 0.35
    L.new(mix.outputs[2], mix2.inputs[6]); L.new(n2.outputs["Color"], mix2.inputs[7]); L.new(mix2.outputs[2], bs.inputs["Base Color"])
    bp = N.new("ShaderNodeBump"); bp.inputs["Strength"].default_value = 0.4; L.new(n2.outputs["Fac"], bp.inputs["Height"]); L.new(bp.outputs[0], bs.inputs["Normal"])
    return m


def render_variant(var):
    os.makedirs(SHOTS, exist_ok=True)
    render_bike(var, "MTB", os.path.join(SHOTS, f"_{var}_mtb.png"))
    render_bike(var, "BMX", os.path.join(SHOTS, f"_{var}_bmx.png"))
    render_ramp(var, os.path.join(SHOTS, f"_{var}_ramp.png"))


def save_variant(var):
    d = os.path.join(OUTM, var); os.makedirs(d, exist_ok=True)
    bpy.ops.wm.save_as_mainfile(filepath=os.path.join(d, f"bike_variant_{var}.blend"), copy=True)
    with open(os.path.join(d, f"variant_{var}_stats.json"), "w", encoding="utf-8") as f:
        json.dump({k: v for k, v in STATS.items() if k.startswith(var)}, f, indent=1, ensure_ascii=False, default=str)
