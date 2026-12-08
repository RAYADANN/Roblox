# BladeArena — v3 final skins (Twin Fang «Fire & Ice», Royal Stiletto «Phoenix Feather», Royal Stiletto «Gargoyle»).
# Same approved masterpiece pipeline as Hunter v2 (hv2_lib -> ds1_lib -> kn2 -> fs1 -> hs1 -> ts1 -> ks1 -> kv4 -> kv3 -> kv2):
# hand-painted bake 2048, inverted-hull ink outline, ink seams/AO in the bake, separate Neon glow + gem meshes,
# animated sub-parts (k.begin/end -> <tag>_Anim_<Name>, origin = pivot) + anim_parts.json.
# Anchors: Twin Fang = L v5 (pre-shift Grip (0,-0.007), Trail y -0.1495, Tip = FRONT point, Spark2 = rear point);
#          Royal Stiletto = H v4 (pre-shift Grip (0,-0.020), Trail y -0.124, Tip = point).
# Units m, +Y = tip, +X = bottom in the side view (screen up = -X), Z = thickness (x FAT=1.4 in finishT). exec() in bpy.
import bpy, bmesh, math, json, os
from mathutils import Vector, Matrix
_D = r"/home/claude/V3FIN/tools/blender"
exec(open(_D + r"/hv2_lib.py", encoding="utf-8").read())
OUT_TEX = ROOT + r"/assets/models/v3_final"
OUT_IMG = ROOT + r"/docs/references/weapons/v3_final"
MOD = OUT_TEX
for _s in ("FIREY", "STONE2"):
    if _s not in SLOTS: SLOTS.append(_s)
FIREY, STONE2 = SLOTS.index("FIREY"), SLOTS.index("STONE2")
_PAL0.setdefault("FIREY", ("#8A4A00", "#FFC21E", "#FFE870", "#FFFCE0")); PAL.setdefault("FIREY", _PAL0["FIREY"])
_PAL0.setdefault("STONE2", ("#2A2A3A", "#5A5A70", "#8A8AA0", "#C8C8DA")); PAL.setdefault("STONE2", _PAL0["STONE2"])

GRIP_L, TRAIL_L, YC = (0.0, -0.007), -0.1495, -0.007
GRIP_H, TRAIL_H = (0.0, -0.020), -0.124

class KitV3(KitHS):
    def __init__(self, tag, skin):
        self.tag = tag; self.parts = []; self.hull = []; self.glow = []; self.gems = []; self.n = 0
        self.c = coll(f"V3F_{tag}"); self.mats = skin_mats(skin); self.skin = skin
        self.gem_col = SKINS[skin]["gem"]; self.glow_key = SKINS[skin]["glow"]; self.fx = {}
        self.grp = ""; self.groups = {}

TIPS = {}
def finishV(k, fx, tip, kind):
    TIPS[k.tag] = tip
    if kind == "TW": return finishT(k, fx, grip=GRIP_L, tip=tip, trail_y=TRAIL_L)
    return finishT(k, fx, grip=GRIP_H, tip=tip, trail_y=TRAIL_H)

def vfx(tip, extra=None, aura=(0, 0.020), ew=0.014, ey=0.10, ea=None, eb=None):
    fx = {"Aura": aura, "EdgeA": (ew, ey), "EdgeB": tip, "EdgeC": (-ew, ey), "Spark": tip}
    if ea: fx["EnergyA"] = ea
    if eb: fx["EnergyB"] = eb
    if extra: fx.update(extra)
    return fx

def lin_(a, b, n): return [a + (b - a) * i / n for i in range(n + 1)]

def glow_plate(k, poly, z0, h=0.0005, gem=False, both=True):
    """flat neon inlay lying on z0 (both faces): glow (or gem) mesh."""
    obs = k.plate(poly, z0, h, 0.0, BLUE, both=both, ink=False, glow=True)
    if gem: to_gem(k, obs)
    return obs

def zline(k, pts, w, gem=False, both=True, lift=0.00015):
    """thin neon strip through 3D points (x, y, z) lying on a surface of varying depth; width w (or per-point list)."""
    out = []
    ws = w if isinstance(w, (list, tuple)) else [w] * len(pts)
    for s in ((1, -1) if both else (1,)):
        rings = []
        for i, p in enumerate(pts):
            a = Vector(pts[max(0, i - 1)][:2]); b = Vector(pts[min(len(pts) - 1, i + 1)][:2]); d = (b - a).normalized(); nn = Vector((-d.y, d.x))
            z = s * (p[2] + lift); hw = ws[i] / 2
            rings.append([(p[0] + nn.x * hw, p[1] + nn.y * hw, z + s * 0.00015), (p[0] + nn.x * hw, p[1] + nn.y * hw, z - s * 0.00030),
                          (p[0] - nn.x * hw, p[1] - nn.y * hw, z - s * 0.00030), (p[0] - nn.x * hw, p[1] - nn.y * hw, z + s * 0.00015)])
        ob = k.loft(rings, BLUE, cap0=BLUE, cap1=BLUE, hull=False, glow=True)
        if gem: to_gem(k, ob)
        out.append(ob)
    return out

def crystal(k, prof, n=6, rzk=0.62, mats=None, a0=0.0, hull=True, glow=False, axis_pts=None):
    """faceted crystal along a path: prof = [(y, r)] (straight, along Y) ; mats per SIDE (len n). Vertex 0 points to +X (screen down)."""
    mats = mats or [BLUE] * n
    rings = [[(r * math.cos(a0 + 2 * math.pi * i / n), y, rzk * r * math.sin(a0 + 2 * math.pi * i / n)) for i in range(n)] for (y, r) in prof]
    ob = k.loft(rings, lambda i: mats[i], cap0=mats[0] if prof[0][1] > 1e-5 else None, cap1=mats[0] if prof[-1][1] > 1e-5 else None,
                hull=hull, glow=glow, sa=20)
    return ob

def flame_poly(base, d, L, W, curl=0.25, n=9, lean=0.0):
    """flame tongue / teardrop: round base cap at `base`, pointed tip after length L along unit dir d (max width W), tip curling by curl*L."""
    b = Vector(base); dd = Vector(d).normalized(); nn = Vector((-dd.y, dd.x)); Ls, Rs = [], []
    for i in range(n + 1):
        f = i / n
        c = b + dd * (L * f) + nn * (curl * L * f * f + lean * L * f)
        hw = 0.5 * W * min(1.0, 0.78 * (1 - f) ** 1.5 * (1 + 2.0 * f))
        Ls.append(c + nn * hw); Rs.append(c - nn * hw)
    cap = [b - dd * (0.5 * W * 0.78 * math.sin(math.pi * j / 4)) + nn * (0.5 * W * 0.78 * math.cos(math.pi * j / 4)) for j in (1, 2, 3)]
    pts = [tuple(p) for p in Rs[:-1]] + [tuple(Rs[-1])] + [tuple(p) for p in Ls[::-1][1:]] + [tuple(p) for p in cap]
    return ccw(pts)

def stone_tweak(skin, slot, scale=160.0, crack=0.55, mott=0.22, crack_w=0.035, tint="#FFFFFF"):
    """painted stone: Voronoi crack lines (ink-dark) + mottled noise, multiplied into the painted slot (object coords)."""
    m = bpy.data.materials[f"KS1_{skin}_{slot}"]; nt = m.node_tree; N = nt.nodes; L = nt.links.new
    em = [n for n in N if n.type == 'EMISSION'][0]; src = em.inputs['Color'].links[0].from_socket
    tc = [n for n in N if n.type == 'TEX_COORD'][0]
    vs = N.new('ShaderNodeVectorMath'); vs.operation = 'MULTIPLY'; vs.inputs[1].default_value = (scale, scale * 0.8, scale)
    L(tc.outputs['Object'], vs.inputs[0])
    vo = N.new('ShaderNodeTexVoronoi'); vo.feature = 'DISTANCE_TO_EDGE'; vo.inputs['Scale'].default_value = 1.0
    try: vo.inputs['Randomness'].default_value = 0.9
    except Exception: pass
    L(vs.outputs[0], vo.inputs['Vector'])
    cr_ = N.new('ShaderNodeMapRange'); cr_.inputs['From Min'].default_value = 0.0; cr_.inputs['From Max'].default_value = crack_w
    cr_.inputs['To Min'].default_value = 1.0 - crack; cr_.inputs['To Max'].default_value = 1.0
    L(vo.outputs['Distance'], cr_.inputs['Value'])
    nz = N.new('ShaderNodeTexNoise'); nz.inputs['Scale'].default_value = 0.35; nz.inputs['Detail'].default_value = 4.0
    L(vs.outputs[0], nz.inputs['Vector'])
    nm = N.new('ShaderNodeMapRange'); nm.inputs['From Min'].default_value = 0.30; nm.inputs['From Max'].default_value = 0.70
    nm.inputs['To Min'].default_value = 1.0 - mott; nm.inputs['To Max'].default_value = 1.0 + mott * 0.4
    L(nz.outputs['Fac'], nm.inputs['Value'])
    mm = N.new('ShaderNodeMath'); mm.operation = 'MULTIPLY'; L(cr_.outputs['Result'], mm.inputs[0]); L(nm.outputs['Result'], mm.inputs[1])
    cc = N.new('ShaderNodeCombineColor'); L(mm.outputs[0], cc.inputs[0]); L(mm.outputs[0], cc.inputs[1]); L(mm.outputs[0], cc.inputs[2])
    mul = N.new('ShaderNodeMix'); mul.data_type = 'RGBA'; mul.blend_type = 'MULTIPLY'; mul.inputs[0].default_value = 1.0
    L(src, mul.inputs[6]); L(cc.outputs[0], mul.inputs[7]); out = mul.outputs[2]
    if tint != "#FFFFFF":
        t2 = N.new('ShaderNodeMix'); t2.data_type = 'RGBA'; t2.blend_type = 'MULTIPLY'; t2.inputs[0].default_value = 1.0
        L(out, t2.inputs[6]); t2.inputs[7].default_value = (*srgb(tint), 1); out = t2.outputs[2]
    L(out, em.inputs['Color'])

def xf(ob, M):
    ob.data.transform(M); return ob
