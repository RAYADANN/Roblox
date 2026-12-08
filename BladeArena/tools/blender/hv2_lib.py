# BladeArena — Hunter v2: 5 final skins for I Hunter v5 (Vampire, Snow Globe, Champion, Eye Monster, UFO), masterpiece level.
# Pipeline = approved masterpiece/batch pipeline (hs1_lib -> ts1 -> ks1 -> kv4 -> kv3 -> kv2): hand-painted bake 2048, inverted-hull ink
# outline, ink seams/AO in the bake, separate Neon glow + gem meshes, animated sub-parts (k.begin/end -> <tag>_Anim_<Name>).
# Anchors = Knife_I v5 (pre-shift coords): Grip (0,-0.040) -> (0,0,0), Trail y -0.118 -> TrailA/B (+-0.007,-0.078); Tip = actual point.
# Units m, +Y = tip, +X = edge = bottom in the side view (screen up = -X), Z = thickness (x FAT=1.4 in finishT). exec() in bpy.
import bpy, bmesh, math, json, os
from mathutils import Vector, Matrix
_D = r"/home/claude/HUNT/tools/blender"
exec(open(_D + r"/ds1_lib.py", encoding="utf-8").read())
OUT_TEX = ROOT + r"/assets/models/hunter_v2"
OUT_IMG = ROOT + r"/docs/references/weapons/hunter_v2"
MOD = OUT_TEX
GY = 0.040            # pre-shift -> object coords offset used by ramp_tweak (object Y = pre + GY after finishT)
for _s in ("MINT", "VIOL", "PEACH"):
    if _s not in SLOTS: SLOTS.append(_s)
MINT, VIOL, PEACH = SLOTS.index("MINT"), SLOTS.index("VIOL"), SLOTS.index("PEACH")
_PAL0.setdefault("MINT", ("#035A48", "#14C89A", "#5CF5C8", "#E0FFF4")); PAL.setdefault("MINT", _PAL0["MINT"])
_PAL0.setdefault("VIOL", ("#3A0E8A", "#8A3CF0", "#BE8AFF", "#F2E6FF")); PAL.setdefault("VIOL", _PAL0["VIOL"])
_PAL0.setdefault("PEACH", ("#8A3A00", "#FF8A1E", "#FFC060", "#FFF2D8")); PAL.setdefault("PEACH", _PAL0["PEACH"])

class KitHV(KitHS):
    def __init__(self, tag, skin):
        self.tag = tag; self.parts = []; self.hull = []; self.glow = []; self.gems = []; self.n = 0
        self.c = coll(f"HV2_{tag}"); self.mats = skin_mats(skin); self.skin = skin
        self.gem_col = SKINS[skin]["gem"]; self.glow_key = SKINS[skin]["glow"]; self.fx = {}
        self.grp = ""; self.groups = {}

def ramp_tweak(skin, slot, y0, y1, stops, scr=None, axis="Y", gy=GY):
    """multiply a painted slot by a colour ramp along object axis (pre-shift y0 -> y1); scr=(hex, amt, f_from) screens towards y1."""
    m = bpy.data.materials[f"KS1_{skin}_{slot}"]; nt = m.node_tree; N = nt.nodes; L = nt.links.new
    em = [n for n in N if n.type == 'EMISSION'][0]; src = em.inputs['Color'].links[0].from_socket
    tc = [n for n in N if n.type == 'TEX_COORD'][0]
    sp = N.new('ShaderNodeSeparateXYZ'); L(tc.outputs['Object'], sp.inputs[0])
    off = gy if axis == "Y" else 0.0
    mr = N.new('ShaderNodeMapRange'); mr.inputs['From Min'].default_value = y0 + off; mr.inputs['From Max'].default_value = y1 + off
    L(sp.outputs[axis], mr.inputs['Value'])
    rp = N.new('ShaderNodeValToRGB'); cr = rp.color_ramp; cr.interpolation = 'EASE'
    cr.elements[0].position = stops[0][0]; cr.elements[0].color = (*srgb(stops[0][1]), 1)
    cr.elements[1].position = stops[-1][0]; cr.elements[1].color = (*srgb(stops[-1][1]), 1)
    for p_, c_ in stops[1:-1]:
        e = cr.elements.new(p_); e.color = (*srgb(c_), 1)
    L(mr.outputs['Result'], rp.inputs['Fac'])
    mul = N.new('ShaderNodeMix'); mul.data_type = 'RGBA'; mul.blend_type = 'MULTIPLY'; mul.inputs[0].default_value = 1.0
    L(src, mul.inputs[6]); L(rp.outputs['Color'], mul.inputs[7]); out = mul.outputs[2]
    if scr:
        col, amt, ff = scr
        tm = N.new('ShaderNodeMapRange'); tm.inputs['From Min'].default_value = ff; tm.inputs['From Max'].default_value = 1.0
        tm.inputs['To Max'].default_value = amt; L(mr.outputs['Result'], tm.inputs['Value'])
        s_ = N.new('ShaderNodeMix'); s_.data_type = 'RGBA'; s_.blend_type = 'SCREEN'
        L(tm.outputs['Result'], s_.inputs[0]); L(out, s_.inputs[6]); s_.inputs[7].default_value = (*srgb(col), 1); out = s_.outputs[2]
    L(out, em.inputs['Color'])

def hfx(tip, extra=None):
    fx = {"Aura": (0, 0.020), "EdgeA": (0.014, Yi(0.10)), "EdgeB": tip, "EdgeC": (-0.012, Yi(0.10)),
          "EnergyA": (0, Yi(0.20), 0.006), "EnergyB": (0, Yi(0.70), 0.003), "Spark": tip}
    if extra: fx.update(extra)
    return fx
def finishHV(k, fx, tip):
    TIPS[k.tag] = tip
    return finishT(k, fx, grip=GRIP_I, tip=tip, trail_y=TRAIL_I)
TIPS = {}

def rnd(i, s=0.0): return (math.sin(i * 12.9898 + s * 78.233) * 43758.5453) % 1.0
def rect(x0, y0, x1, y1): return ccw([(x0, y0), (x1, y0), (x1, y1), (x0, y1)])
def U(cx, cy, u, v): return (cx - v, cy + u)          # upright picture coords in the side view (u = right/+Y, v = up/-X)
def Upoly(cx, cy, pts): return ccw([U(cx, cy, u, v) for (u, v) in pts])
def rot2(p, c, a):
    x, y = p[0] - c[0], p[1] - c[1]; ca, sa = math.cos(a), math.sin(a); return (c[0] + x * ca - y * sa, c[1] + x * sa + y * ca)
def smooth_closed(pts, it=2):
    """Chaikin corner cutting for a closed polyline (round, no spikes)."""
    for _ in range(it):
        out = []; n = len(pts)
        for i in range(n):
            p, q = Vector(pts[i]), Vector(pts[(i + 1) % n]); out += [tuple(p.lerp(q, 0.25)), tuple(p.lerp(q, 0.75))]
        pts = out
    return ccw(pts)
def smooth_open(pts, it=2):
    for _ in range(it):
        out = [pts[0]]
        for i in range(len(pts) - 1):
            p, q = Vector(pts[i]), Vector(pts[i + 1]); out += [tuple(p.lerp(q, 0.25)), tuple(p.lerp(q, 0.75))]
        out.append(pts[-1]); pts = out
    return pts
def dome(k, cx, cy, r, z0, h, mat, n=16, rings=4, glow=False, gem=False, hull=False, sx=1.0, both=True, sides=None):
    """spherical cap lying on the plane z=z0 (and mirrored), radius r, height h (cap normal = Z). sides=(-1,) -> only the back cap at -z0."""
    out = []
    for s in (sides or ((1, -1) if both else (1,))):
        verts = []; faces = []
        for j in range(rings + 1):
            f = j / rings; rr = r * math.cos(0.5 * math.pi * f); zz = z0 + h * math.sin(0.5 * math.pi * f)
            if j == rings: verts.append((cx, cy, s * (z0 + h))); break
            verts += [(cx + rr * sx * math.cos(2 * math.pi * i / n), cy + rr * math.sin(2 * math.pi * i / n), s * zz) for i in range(n)]
        for j in range(rings - 1):
            for i in range(n):
                a = j * n + i; b = j * n + (i + 1) % n; faces.append((a, b, b + n, a + n))
        top = rings * n
        for i in range(n): faces.append(((rings - 1) * n + i, (rings - 1) * n + (i + 1) % n, top))
        faces.append(tuple(reversed(range(n))))
        if s < 0: faces = [tuple(reversed(f)) for f in faces]
        ob = k._mk(verts, faces, [mat] * len(faces), hull, glow or gem)
        if gem: k.glow.remove(ob); k.gems.append(ob)
        out.append(ob)
    return out
def ball(k, cx, cy, r, mat=WHITE, n=14, rings=7, rzk=0.72, glow=False, gem=False, hull=True):
    """sphere centred at (cx, cy) built along Y (lathe)."""
    return sphere(k, cy, r, n=n, rings=rings, cx=cx, glow=glow, gem=gem, mat=mat, rzk=rzk)
def tubeXY(k, pts, r, mat, n=8, rzk=0.8, hull=True, glow=False, caps=True, taper=None):
    """round tube along a polyline in the XY plane (radius r or per-point list), ring in (N, Z)."""
    rings = []; m = len(pts)
    rs = r if isinstance(r, (list, tuple)) else [r] * m
    for i, p in enumerate(pts):
        a = Vector(pts[max(0, i - 1)][:2]); b = Vector(pts[min(m - 1, i + 1)][:2]); d = (b - a).normalized(); nn = Vector((-d.y, d.x))
        z0 = p[2] if len(p) > 2 else 0.0
        rings.append([(p[0] + nn.x * rs[i] * math.cos(2 * math.pi * q / n), p[1] + nn.y * rs[i] * math.cos(2 * math.pi * q / n),
                       z0 + rzk * rs[i] * math.sin(2 * math.pi * q / n)) for q in range(n)])
    return k.loft(rings, mat, cap0=mat if caps else None, cap1=mat if caps else None, hull=hull, glow=glow)
