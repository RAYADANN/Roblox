# BladeArena knives v4 — 5 new throwing knives in the approved v3 painted style (A/B v3).
# Reuses kv3_lib (paint_mat, outline, gems, bake) + kv3_knives helpers (finish3, ease, ccw, mirror_sec).
# Adds: Kit4 (collection KV4_*), generic diamond blade section dsec(), lathe(), standalone band slab,
# glow line on an inlay, Y-rotated parts (Z fins), more gem colours. exec() in Blender.
import bpy, bmesh, math
from mathutils import Vector, Matrix
_D = r"C:\Projects\Roblox\BladeArena\tools\blender"
exec(open(_D + r"\kv3_lib.py", encoding="utf-8").read())
exec(open(_D + r"\kv3_knives.py", encoding="utf-8").read())   # defines only functions (finish3, build_A..C)
OUT_TEX = ROOT + r"\assets\models\knives_v4"
GLOW_COL.update({"emerald": ("#18F08A", "#D8FFEA"), "violet": ("#A04CFF", "#F0E0FF"), "rose": ("#FF3C8C", "#FFE0EE")})

class Kit4(Kit3):
    def __init__(self, tag, gem="magenta"):
        self.tag = tag; self.parts = []; self.hull = []; self.glow = []; self.gems = []; self.n = 0
        self.c = coll(f"KV4_{tag}"); self.mats = paint_mats(); self.gem_col = gem; self.fx = {}

    def lathe(self, prof, mats, n=12, rzk=0.72, hull=True, glow=False, rot=None, cx=0.0):
        """surface of revolution around Y. prof=[(y, r)], mats[k] = material of segment k->k+1 (INK = seam)."""
        rot = math.pi / n if rot is None else rot
        rings = [[(cx + r * math.cos(rot + 2 * math.pi * i / n), y, rzk * r * math.sin(rot + 2 * math.pi * i / n)) for i in range(n)] for (y, r) in prof]
        verts = []; faces = []; fm = []
        for rg in rings: verts += rg
        for kk in range(len(rings) - 1):
            for i in range(n):
                j = (i + 1) % n
                faces.append((kk * n + i, (kk + 1) * n + i, (kk + 1) * n + j, kk * n + j)); fm.append(mats[kk])
        if prof[0][1] > 1e-5: faces.append(tuple(reversed(range(n)))); fm.append(mats[0])
        if prof[-1][1] > 1e-5: faces.append(tuple(range((len(rings) - 1) * n, len(rings) * n))); fm.append(mats[-1])
        return self._mk(verts, faces, fm, hull, glow)

    def bandslab(self, pts, ws, h, ch=0.0007, mat=BRASS, zc=0.0, hull=True, glow=False, ink=True):
        """thick standalone curve (quillon, tassel strand): centre pts, per-point width ws."""
        poly = band(pts, ws)
        return self.slab(poly, h, ch, mat, zc=zc, hull=hull, glow=glow, ink=ink)

    def gline(self, path, ts, rfun, zfun):
        """cyan energy line lying on the blade inlay (both faces)."""
        for s in (1, -1):
            def gs(t, s=s):
                r = rfun(t); z = zfun(t)
                return [(r, s * (z + 0.0004), 0), (-r, s * (z + 0.0004), 0), (-r, s * (z - 0.0006), 0), (r, s * (z - 0.0006), 0)]
            self.blade(path, ts, gs, glow=True, hull=False, cap0=0)

    def rot_y(self, ob, sx=1.0):
        ob.data.transform(Matrix.Rotation(math.pi / 2, 4, 'Y') @ Matrix.Diagonal((sx, 1, 1, 1)))
        return ob

def band(pts, ws):
    if not isinstance(ws, (list, tuple)): ws = [ws] * len(pts)
    L = []; R = []
    for i, p in enumerate(pts):
        a = Vector(pts[max(0, i - 1)]); b = Vector(pts[min(len(pts) - 1, i + 1)])
        d = (b - a).normalized(); nn = Vector((-d.y, d.x)) * (ws[i] / 2)
        L.append((p[0] + nn.x, p[1] + nn.y)); R.append((p[0] - nn.x, p[1] - nn.y))
    return ccw(R + L[::-1])

def dsec(W, Th, g, r, ew=0.0, lift=0.0005, edge=STEEL, face=BRASS, inlay=NAVY, tg=0.5):
    """diamond/lens blade section (generalised from kunai A v3): bright edge bevel | ink seam | painted face
    (+optional engraved line) | ink | raised inlay on the ridge. Constant vertex count (ew may be 0)."""
    W = max(W, 1e-5); Tg = Th * tg
    g = min(g, W * 0.32); iw = min(0.0007, W * 0.05); r = min(r, W * 0.30)
    a = W - g - iw; f = 0.5 * (a + r + iw); den = max(1e-6, a - r - iw)
    zf = lambda u: Tg + (Th - Tg) * (a - u) / den
    top = [(W, 0, edge), (W - g, Tg, INK), (a, Tg + 0.00005, face), (f + ew / 2, zf(f + ew / 2), INK), (f - ew / 2, zf(f - ew / 2), face),
           (r + iw, Th, INK), (r, Th + lift, inlay), (-r, Th + lift, INK), (-r - iw, Th, face),
           (-f + ew / 2, zf(f - ew / 2), INK), (-f - ew / 2, zf(f + ew / 2), face), (-a, Tg + 0.00005, INK), (-(W - g), Tg, edge)]
    mats_top = [m for (_, _, m) in top]
    mir = [(u, -z) for (u, z, _) in reversed(top[1:])]
    mm = list(reversed(mats_top[:-1]))
    return top + [(-W, 0, edge)] + [(u, z, m) for (u, z), m in zip(mir, mm)]

def finish4(k, grip, tip, trail_y, fx, trail_x=0.0):
    return finish3(k, grip, tip, trail_y, fx, trail_x)

def use_preview(tag, on=True):
    body = bpy.data.objects[f"{tag}_Body"]; im = bpy.data.images[f"T_{tag}_v4_COLOR"]
    body.data.materials[0] = preview_mat(f"M_{tag}_v4_preview", im) if on else final_mat(f"M_{tag}_v4", im)
