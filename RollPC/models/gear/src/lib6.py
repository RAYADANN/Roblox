# lib6: lib3 + 'flat' UV option (smooth tile, no stud) + detail builder helpers. Coords in GAME studs.
import bpy, bmesh, math
import numpy as np
from mathutils import Vector
import lib2
from lib2 import Part, H
from lib2 import bx, strip, mirror
SC = 1 / 1.6
STUD = 1.6
GLOWK = ('Glow', 'Eyes')

def add_uv(me, flat=False):
    co = np.array([v.co[:] for v in me.vertices]) * STUD
    mn = co.min(0)
    uv = me.uv_layers.new(name='UVMap')
    for p in me.polygons:
        n = p.normal; a = int(np.argmax(np.abs(n)))
        for li in p.loop_indices:
            if flat:
                uv.data[li].uv = (0.015, 0.015); continue
            c = co[me.loops[li].vertex_index] - mn
            if a == 0: u, v = (c[1] if n[0] < 0 else -c[1]), c[2]
            elif a == 1: u, v = (c[0] if n[1] > 0 else -c[0]), c[2]
            else: u, v = c[0], (c[1] if n[2] > 0 else -c[1])
            uv.data[li].uv = (u, v)

def build_object(name, pcs):
    bm = bmesh.new()
    for pc in pcs:
        me = lib2.piece_mesh(pc)
        if len(me.vertices) < 4 or len(me.polygons) < 4:
            print('DEGENERATE', name, pc.get('pts', [])[:3]); bpy.data.meshes.remove(me); continue
        add_uv(me, pc.get('flat', False))
        bm.from_mesh(me); bpy.data.meshes.remove(me)
    me = bpy.data.meshes.new(name); bm.to_mesh(me); bm.free()
    ob = bpy.data.objects.new(name, me)
    bpy.context.scene.collection.objects.link(ob)
    for p in me.polygons: p.use_smooth = False
    t = ob.modifiers.new('tri', 'TRIANGULATE')
    dg = bpy.context.evaluated_depsgraph_get()
    me2 = bpy.data.meshes.new_from_object(ob.evaluated_get(dg), preserve_all_data_layers=True, depsgraph=dg)
    ob.modifiers.clear(); old = ob.data; ob.data = me2; bpy.data.meshes.remove(old); me2.name = name
    return ob

def realize(part):
    groups = {}
    for side, kind, pc in part.pieces:
        if part.paired and side is None:
            for sd in ('L', 'R'):
                groups.setdefault((sd, kind), []).append(pc if sd == 'L' else mirror(pc))
        else:
            groups.setdefault((side, kind), []).append(pc)
    out = []
    for (side, kind), pl in sorted(groups.items(), key=lambda kv: (str(kv[0][0]), kv[0][1])):
        seg = part.name + '_' + (part.sidename + side + '_' if side else '') + kind
        ob = build_object(seg, pl)
        ob['kind'] = kind; ob['side'] = side or ''; ob['part'] = part.name
        out.append(ob)
    return out

# ---------------------------------------------------------------- geometry helpers (game studs)
def fb(face, pl, u0, u1, v0, v1, t0, t1):
    if face == 'F': return (u0, u1, v0, v1, pl + t0, pl + t1)
    if face == 'K': return (u0, u1, v0, v1, pl - t1, pl - t0)
    if face == 'S': return (pl + t0, pl + t1, v0, v1, u0, u1)
    if face == 'N': return (pl - t1, pl - t0, v0, v1, u0, u1)
    if face == 'T': return (u0, u1, pl + t0, pl + t1, v0, v1)
    if face == 'D': return (u0, u1, pl - t1, pl - t0, v0, v1)
    raise ValueError(face)

def fp(face, pl, u, v, t):
    return {'F': (u, v, pl + t), 'K': (u, v, pl - t), 'S': (pl + t, v, u), 'N': (pl - t, v, u),
            'T': (u, pl + t, v), 'D': (u, pl - t, v)}[face]

def _clip(poly, lo, hi):
    def cut(poly, keep):
        out = []
        n = len(poly)
        for i in range(n):
            a, b = poly[i], poly[(i + 1) % n]
            ka, kb = keep(a), keep(b)
            if ka: out.append(a)
            if ka != kb:
                fa, fb_ = keep.f(a), keep.f(b)
                t = fa / (fa - fb_)
                out.append((a[0] + (b[0] - a[0]) * t, a[1] + (b[1] - a[1]) * t))
        return out
    class Kp:
        def __init__(s, f): s.f = f
        def __call__(s, p): return s.f(p) >= 0
    poly = cut(poly, Kp(lambda p: p[0] - lo))
    if poly: poly = cut(poly, Kp(lambda p: hi - p[0]))
    return poly

class Bld:
    def __init__(s, part): s.p = part; s.n = 0
    def _put(s, kind, pc, sym):
        s.n += 1
        (s.p.sym if sym else s.p.add)(kind, pc)
    def b(s, kind, x0, x1, y0, y1, z0, z1, sym=False, flat=False):
        x0, x1 = sorted((x0, x1)); y0, y1 = sorted((y0, y1)); z0, z1 = sorted((z0, z1))
        pts = [(x * SC, y * SC, z * SC) for (x, y, z) in bx(x0, x1, y0, y1, z0, z1)]
        pc = H(pts, bw=0)
        if flat and kind not in GLOWK: pc['flat'] = True
        s._put(kind, pc, sym)
    def f(s, kind, face, pl, u0, u1, v0, v1, t0, t1, sym=False, flat=False):
        s.b(kind, *fb(face, pl, u0, u1, v0, v1, t0, t1), sym=sym, flat=flat)
    def st(s, kind, a, b, w, t, up=(0, 0, 1), sym=False, flat=False):
        pts = [tuple(c * SC for c in p) for p in strip(a, b, w, t, up)]
        pc = H(pts, bw=0)
        if flat and kind not in GLOWK: pc['flat'] = True
        s._put(kind, pc, sym)
    def hull(s, kind, pts, sym=False, flat=False):
        pc = H([tuple(c * SC for c in p) for p in pts], bw=0)
        if flat and kind not in GLOWK: pc['flat'] = True
        s._put(kind, pc, sym)
    # ---------- details
    def rivets(s, kind, face, pl, u0, u1, v, n, sz=0.12, t=0.05, sym=False):
        for i in range(n):
            u = u0 + (u1 - u0) * (i + 0.5) / n
            s.f(kind, face, pl, u - sz / 2, u + sz / 2, v - sz / 2, v + sz / 2, 0, t, sym, flat=True)
    def panel(s, face, pl, u0, u1, v0, v1, fk='Dark', ik='Body', d=0.08, fw=0.1, rk=None, glow=None, sym=False):
        s.f(fk, face, pl, u0, u1, v1 - fw, v1, 0, d, sym)
        s.f(fk, face, pl, u0, u1, v0, v0 + fw, 0, d, sym)
        s.f(fk, face, pl, u0, u0 + fw, v0 + fw, v1 - fw, 0, d, sym)
        s.f(fk, face, pl, u1 - fw, u1, v0 + fw, v1 - fw, 0, d, sym)
        s.f(ik, face, pl, u0 + fw, u1 - fw, v0 + fw, v1 - fw, 0, d * 0.4, sym)
        if rk:
            r = 0.05
            for (u, v) in ((u0 + fw / 2, v0 + fw / 2), (u1 - fw / 2, v0 + fw / 2), (u0 + fw / 2, v1 - fw / 2), (u1 - fw / 2, v1 - fw / 2)):
                s.f(rk, face, pl, u - r, u + r, v - r, v + r, d, d + 0.035, sym, flat=True)
        if glow:
            gu = (u1 - u0) * glow[0]; gv = (v1 - v0) * glow[1]
            cu, cv = (u0 + u1) / 2, (v0 + v1) / 2
            s.f('Glow', face, pl, cu - gu / 2, cu + gu / 2, cv - gv / 2, cv + gv / 2, d * 0.4, d * 0.4 + 0.03, sym)
    def vent(s, face, pl, u0, u1, v0, v1, n, fk='Dark', sk='Body', back='Dark', d=0.08, fw=0.08, sym=False):
        s.f(fk, face, pl, u0, u1, v1 - fw, v1, 0, d, sym)
        s.f(fk, face, pl, u0, u1, v0, v0 + fw, 0, d, sym)
        s.f(fk, face, pl, u0, u0 + fw, v0 + fw, v1 - fw, 0, d, sym)
        s.f(fk, face, pl, u1 - fw, u1, v0 + fw, v1 - fw, 0, d, sym)
        s.f(back, face, pl, u0 + fw, u1 - fw, v0 + fw, v1 - fw, 0, 0.015, sym, flat=True)
        h = (v1 - v0 - 2 * fw) / n
        for i in range(n):
            a = v0 + fw + i * h + h * 0.25
            s.f(sk, face, pl, u0 + fw, u1 - fw, a, a + h * 0.5, 0, d * 0.75, sym, flat=True)
    def hazard(s, face, pl, u0, u1, v0, v1, n, t=0.04, k1='Accent', k2='Dark', sym=False):
        h = v1 - v0; w = (u1 - u0) / n
        s.f(k2, face, pl, u0, u1, v0, v1, 0, t * 0.6, sym, flat=True)
        i = -2
        while u0 + i * 2 * w < u1 + h:
            a = u0 + i * 2 * w
            poly = [(a, v0), (a + w, v0), (a + w + h, v1), (a + h, v1)]
            poly = [(u, v) for (u, v) in poly]
            cp = _clip(poly, u0, u1)
            if len(cp) >= 3:
                pts = [fp(face, pl, u, v, 0) for (u, v) in cp] + [fp(face, pl, u, v, t) for (u, v) in cp]
                s.hull(k1, pts, sym, flat=True)
            i += 1
    def cable(s, pts, sz=0.12, kinds=('Dark', 'Dark', 'Accent'), sym=False):
        k = 0
        for a, b in zip(pts[:-1], pts[1:]):
            a, b = Vector(a), Vector(b); L = (b - a).length
            m = max(1, int(L / (sz * 1.15)))
            for i in range(m):
                c = a.lerp(b, (i + 0.5) / m)
                kd = kinds[k % len(kinds)]; r = sz / 2 * (1.25 if kd != kinds[0] else 1.0)
                s.b(kd, c.x - r, c.x + r, c.y - r, c.y + r, c.z - r, c.z + r, sym=sym, flat=True)
                k += 1
    def piston(s, a, b, w, sk='Dark', rk='Body', ck='Accent', sym=False):
        a, b = Vector(a), Vector(b); d = b - a
        up = (0, 0, 1) if abs(d.normalized().z) < 0.9 else (1, 0, 0)
        m = a.lerp(b, 0.55)
        s.st(sk, tuple(a), tuple(m), w, w, up, sym)
        s.st(rk, tuple(a.lerp(b, 0.5)), tuple(b), w * 0.5, w * 0.5, up, sym, flat=True)
        for c, r in ((a, w * 0.7), (b, w * 0.6)):
            s.b(ck, c.x - r, c.x + r, c.y - r, c.y + r, c.z - r, c.z + r, sym=sym, flat=True)
