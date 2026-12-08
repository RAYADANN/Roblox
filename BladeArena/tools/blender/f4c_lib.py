# BladeArena — v4 final C (3d, 23.11): 8 final skins from approved concepts v4.
#   Twin Fang (base L v5): Sun & Moon, Bat Wings, Ocean Wave, Plasma Staff
#   Royal Stiletto (base H v4): Ice Queen, Cupid, Wishing Star, Poison Apple
# Pipeline = approved masterpiece / Hunter v2 pipeline (ds1_lib -> kn2 -> fs1 -> hs1 -> ts1 -> ks1 -> kv4 -> kv3 -> kv2 + hv2_lib helpers):
# hand-painted bake 2048, inverted-hull ink outline, ink seams/AO in the bake, separate Neon glow + gem meshes,
# animated sub-parts (k.begin/end -> <tag>_Anim_<Name>), anchors identical to the base knives.
# Twin Fang  (pre-shift): Grip (0,-0.007), Trail y -0.1495 -> TrailA/B (+-0.007,-0.1425); Tip = front point (like Rainbow Crystal).
#                         Screen coords P(sy, up) -> world (x=-up, y=sy).
# Royal Stiletto (pre-shift): Grip (0,-0.020), Trail y -0.124 -> (+-0.007,-0.104); blade 0.050..0.230, Tip = point.
import bpy, bmesh, math, json, os
from mathutils import Vector, Matrix
_D = r"/home/claude/F4C/tools/blender"
exec(open(_D + r"/tw1_lib.py", encoding="utf-8").read())                       # -> ds1_lib chain + Twin Fang helpers
_hv = open(_D + r"/hv2_lib.py", encoding="utf-8").read().replace('exec(open(_D + r"/ds1_lib.py", encoding="utf-8").read())', "")
exec(_hv)                                                                      # Hunter v2 helpers (ramp_tweak, dome, tubeXY, smooth_*)
OUT_TEX = ROOT + r"/assets/models/v4_final_c"
OUT_IMG = ROOT + r"/docs/references/weapons/v4_final_c"
MOD = OUT_TEX

class KitF(KitHS):
    def __init__(self, tag, skin):
        self.tag = tag; self.parts = []; self.hull = []; self.glow = []; self.gems = []; self.n = 0
        self.c = coll(f"F4C_{tag}"); self.mats = skin_mats(skin); self.skin = skin
        self.gem_col = SKINS[skin]["gem"]; self.glow_key = SKINS[skin]["glow"]; self.fx = {}
        self.grp = ""; self.groups = {}

TIPS = {}; GYS = {}
# ---------- Twin Fang ----------
def finishTW(k, fx, tip):
    TIPS[k.tag] = tip; GYS[k.tag] = 0.007
    return finishT(k, fx, grip=GRIP_L, tip=tip, trail_y=TRAIL_L)
# ---------- Royal Stiletto ----------
Y0H, LH = 0.050, 0.180
GRIP_H, TIP_H, TRAIL_H = (0.0, -0.020), (0.0, 0.230), -0.124
def Yh(t): return Y0H + LH * t
def finishSS(k, fx, tip=TIP_H):
    TIPS[k.tag] = tip; GYS[k.tag] = 0.020
    return finishT(k, fx, grip=GRIP_H, tip=tip, trail_y=TRAIL_H)
def sblade(k, w, face, edge=STEEL, inlay=NAVY, glow_ts=(.14, .24, .36, .48, .6, .72, .80), Th=0.0048, y0=Y0H, L=LH, ts=None):
    """H v4 stiletto blade (diamond section) with a custom width law w(t)."""
    path = lambda t: (0.0, y0 + L * t)
    T = lambda t: Th * (1 - t) ** 0.55 + 0.0004
    R = lambda t: min(0.0026 * (1 - t) ** 0.6, w(t) * 0.28)
    def sec(t):
        W = w(t)
        return dsec(W, T(t), min(0.0040, W * 0.36), R(t), ew=0.0, lift=0.0005 * (1 - t), edge=edge, face=face, inlay=inlay, tg=0.42)
    k.blade(path, ts or [0, .05, .12, .2, .3, .4, .5, .6, .7, .78, .85, .91, .95, .98, 1.0], sec, cap0=face)
    if glow_ts:
        k.gline(path, list(glow_ts), lambda t: R(t) * 0.60, lambda t: T(t) + 0.0005 * (1 - t))
    return path, T, R
def sfx(w, T, ea=0.14, eb=0.80, extra=None, y0=Y0H, L=LH):
    Y = lambda t: y0 + L * t
    fx = {"Aura": (0, -0.020), "EdgeA": (w(0.05), Y(0.05)), "EdgeB": (0, Y(1)), "EdgeC": (-w(0.05), Y(0.05)),
          "EnergyA": (0, Y(ea), T(ea) + 0.0005), "EnergyB": (0, Y(eb), T(eb) + 0.0002), "Spark": (0, Y(1))}
    if extra: fx.update(extra)
    return fx

def ramp_k(k, slot, y0, y1, stops, scr=None, axis="Y"):
    """ramp_tweak with the right grip offset for this knife (call AFTER finish*)."""
    ramp_tweak(k.skin, slot, y0, y1, stops, scr=scr, axis=axis, gy=GYS[k.tag] if axis == "Y" else 0.0)

def pal(*hexes): return tuple(hexes)
def star4(cx, cy, r, ri=None, a0=0.0):
    return star_poly(cx, cy, [r] * 4, ri or r * 0.34, a0=a0)
def star5(cx, cy, r, ri=None, a0=math.pi / 2):
    return star_poly(cx, cy, [r] * 5, ri or r * 0.46, a0=a0)
def mirror_y(pts, yc):
    return [(x, 2 * yc - y) for (x, y) in pts]

def grow(k, s0, c, f, dy=0.0, groups=()):
    """scale everything built since snap s0 by f about c=(x,y) (z too), then shift along +Y by dy; fix anim pivots of 'groups'."""
    M = Matrix.Translation((0, dy, 0)) @ scl_about(c, f)
    xform_since(k, s0, M)
    for g in groups:
        pv = k.groups[g]["pivot"]; v = M @ Vector((pv[0], pv[1], pv[2] if len(pv) > 2 else 0.0))
        k.groups[g]["pivot"] = (v.x, v.y, v.z)
    return M
