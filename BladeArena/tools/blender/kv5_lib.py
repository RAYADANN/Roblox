# BladeArena knives v5 — full detail for the 5 shapes Daniil picked from shapes_v5 (1 Hunter, 2 Fang, 4 Tanto,
# 5 Twin Fang, 10 Dragon). Same painted pipeline as A/B v3 + H v4 (kv3_lib.paint_mat, inverted hull, AO seams).
# Adds: Kit5 (collection KV5_*), strip() = inlay that follows a (tapering) blade surface, single-edge section ssec(),
# face_rng(), stadium half-width env(). exec() in Blender.
import bpy, bmesh, math
from mathutils import Vector, Matrix
_D = r"C:\Projects\Roblox\BladeArena\tools\blender"
exec(open(_D + r"\kv4_lib.py", encoding="utf-8").read())
exec(open(_D + r"\kv4_knives.py", encoding="utf-8").read())   # helpers: chevrons, wraps
OUT_TEX = ROOT + r"\assets\models\knives_v5"

class Kit5(Kit4):
    def __init__(self, tag, gem="magenta"):
        self.tag = tag; self.parts = []; self.hull = []; self.glow = []; self.gems = []; self.n = 0
        self.c = coll(f"KV5_{tag}"); self.mats = paint_mats(); self.gem_col = gem; self.fx = {}

    def strip(self, path, ts, lo, hi, zf, mat=NAVY, h=0.0004, sink=0.0004, ink=True, glow=False, gem=False, both=True):
        """inlay lying on a blade face: between u=lo(t)..hi(t) (across the path), top at zf(t)+h, both faces."""
        out = []
        for s in ((1, -1) if both else (1,)):
            rings = []
            for t in ts:
                d = 1e-4
                p0 = Vector(path(max(0, t - d))); p1 = Vector(path(min(1, t + d)))
                T = (p1 - p0).normalized(); Nn = Vector((T.y, -T.x)); c = Vector(path(t))
                a, b, z = lo(t), hi(t), zf(t)
                if b - a < 0.00008: m = 0.5 * (a + b); a, b = m - 0.00004, m + 0.00004
                rings.append([(c.x + u * Nn.x, c.y + u * Nn.y, s * zz) for (u, zz) in ((b, z - sink), (b, z + h), (a, z + h), (a, z - sink))])
            sm = INK if ink else mat
            mats = [sm, mat, sm, sm]
            ob = self.loft(rings, lambda i: mats[i], cap0=mat, cap1=mat, hull=False, glow=(glow or gem))
            if gem: self.glow.remove(ob); self.gems.append(ob)
            out.append(ob)
        return out

    def stadstrip(self, path, t0, t1, cfun, r, zf, n=6, cap=0.14, **kw):
        ts = [t0 + (t1 - t0) * f for f in ([0, 0.012, 0.04, 0.08, 0.13] + [0.13 + 0.74 * i / n for i in range(1, n)] + [0.87, 0.92, 0.96, 0.988, 1.0])]
        rr = r if callable(r) else (lambda t, r=r: r)
        def hw(t):
            f = (t - t0) / max(1e-6, t1 - t0); d = max(0.0, max(cap - f, f - (1 - cap))) / cap
            return max(0.00004, rr(t) * math.sqrt(max(0.0, 1 - d * d)))
        return self.strip(path, ts, lambda t: cfun(t) - hw(t), lambda t: cfun(t) + hw(t), zf, **kw)

SS = dict(g=0.0062, sb=0.0034)
def _ssp(a, b, g):
    av = max(1e-5, a - b)
    return av, min(g, av * 0.38), min(0.0007, av * 0.05), min(SS["sb"], av * 0.2), min(0.0008, av * 0.06)

def ssec(a, b, T, g=0.0062, face=STEEL, spine=BRASS, sedge=GUN, edge=STEEL):
    """single-edge blade section (generalised from tactical B v3): edge at u=a (bright bevel), spine at u=b (brass cap)."""
    av, g, iw, sb, sw = _ssp(a, b, g)
    top = [(a, 0, edge), (a - g, T * 0.9, INK), (a - g - iw, T, face), (b + sb + iw, T, INK), (b + sb, T + 0.0003, spine),
           (b + sw, T + 0.0003, INK), (b, T - sw, sedge)]
    bot = [(b, -(T - sw), INK)]
    seq = [(b + sw, -(T + 0.0003)), (b + sb, -(T + 0.0003)), (b + sb + iw, -T), (a - g - iw, -T), (a - g, -T * 0.9)]
    bot += [(u, z, m) for (u, z), m in zip(seq, [spine, INK, face, INK, edge])]
    return top + bot

def face_rng(a, b, g=0.0062):
    """(lo, hi) of the flat face of ssec(a, b, ...)"""
    av, g, iw, sb, sw = _ssp(a, b, g)
    return b + sb + iw, a - g - iw

def finish5(k, grip, tip, trail_y, fx, trail_x=0.0):
    return finish3(k, grip, tip, trail_y, fx, trail_x)

def use_preview(tag, on=True):
    body = bpy.data.objects[f"{tag}_Body"]; im = bpy.data.images[f"T_{tag}_v5_COLOR"]
    body.data.materials[0] = preview_mat(f"M_{tag}_v5_preview", im) if on else final_mat(f"M_{tag}_v5", im)
