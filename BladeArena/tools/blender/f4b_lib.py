# BladeArena — v4 final batch B (8 skins): Fang (J v5) x6 + Dragon (M v5) x2. Same final pipeline as Hunter v2 (hv2_lib -> ds1 -> kn2 -> fs1
# -> hs1 -> ts1 -> ks1 -> kv4 -> kv3 -> kv2): hand-painted bake 2048, inverted-hull ink outline, ink seams/AO in the bake, Neon glow/gem meshes,
# animated sub-parts (k.begin/end -> <tag>_Anim_<Name>). Pre-shift coords: +Y = tip, +X = edge (= DOWN in the side view), Z = thickness.
# Fang J: Grip (0,-0.038), Trail y -0.112. Dragon M: Grip (0,-0.030), Trail y -0.140. Tip = the real point of each new blade.
import bpy, bmesh, math, json, os
from mathutils import Vector, Matrix
_D = r"/home/claude/F4B/tools/blender"
exec(open(_D + r"/hv2_lib.py", encoding="utf-8").read())
OUT_TEX = ROOT + r"/assets/models/v4_final_b"
OUT_IMG = ROOT + r"/docs/references/weapons/v4_final_b"
MOD = OUT_TEX
os.makedirs(MOD, exist_ok=True); os.makedirs(OUT_IMG + "/_wip", exist_ok=True)
for _s in ("PINK", "LIME", "ORNG"):
    if _s not in SLOTS: SLOTS.append(_s)
PINK, LIME, ORNG = SLOTS.index("PINK"), SLOTS.index("LIME"), SLOTS.index("ORNG")
_PAL0.setdefault("PINK", ("#8A0A4A", "#F0409A", "#FF9AD0", "#FFF0F8")); PAL.setdefault("PINK", _PAL0["PINK"])
_PAL0.setdefault("LIME", ("#2A5A00", "#7AD810", "#C8FF4A", "#F4FFD8")); PAL.setdefault("LIME", _PAL0["LIME"])
_PAL0.setdefault("ORNG", ("#7A2A00", "#F07010", "#FFB040", "#FFF0C8")); PAL.setdefault("ORNG", _PAL0["ORNG"])

class KitF4(KitHS):
    def __init__(self, tag, skin):
        self.tag = tag; self.parts = []; self.hull = []; self.glow = []; self.gems = []; self.n = 0
        self.c = coll(f"F4B_{tag}"); self.mats = skin_mats(skin); self.skin = skin
        self.gem_col = SKINS[skin]["gem"]; self.glow_key = SKINS[skin]["glow"]; self.fx = {}
        self.grp = ""; self.groups = {}

TIPS = {}
def finishF(k, fx, tip):
    TIPS[k.tag] = tip; return finishT(k, fx, grip=GRIP_J, tip=tip, trail_y=TRAIL_J)
def finishD(k, fx, tip):
    TIPS[k.tag] = tip; return finishT(k, fx, grip=GRIP_M, tip=tip, trail_y=TRAIL_M)
def ffx(tip, gc, extra=None, ea=0.08, eb=0.15):
    fx = {"Aura": (0, gc), "EdgeA": (0.012, gc + ea), "EdgeB": tip, "EdgeC": (-0.010, gc + ea),
          "EnergyA": (0, gc + eb, 0.006), "EnergyB": (tip[0] * 0.6, gc + 0.62 * (tip[1] - gc), 0.003), "Spark": tip}
    if extra: fx.update(extra)
    return fx

def _paint_nodes(skin, slot):
    m = bpy.data.materials[f"KS1_{skin}_{slot}"]; nt = m.node_tree; N = nt.nodes
    em = [n for n in N if n.type == 'EMISSION'][0]; src = em.inputs['Color'].links[0].from_socket
    tc = [n for n in N if n.type == 'TEX_COORD'][0]
    return nt, N, nt.links.new, em, src, tc
def stripe_tweak(skin, slot, ang_deg, period, cols, gy, soft=0.04, mode="MULTIPLY"):
    """diagonal candy stripes painted into a slot (baked): v = frac((x*cos a + y*sin a)/period) -> constant ramp of cols (equal parts).
    gy = object-Y offset (pre-shift -> object = pre + |grip y|)."""
    nt, N, L, em, src, tc = _paint_nodes(skin, slot)
    sp = N.new('ShaderNodeSeparateXYZ'); L(tc.outputs['Object'], sp.inputs[0])
    a = math.radians(ang_deg)
    m1 = N.new('ShaderNodeMath'); m1.operation = 'MULTIPLY'; m1.inputs[1].default_value = math.cos(a) / period; L(sp.outputs['X'], m1.inputs[0])
    m2 = N.new('ShaderNodeMath'); m2.operation = 'MULTIPLY'; m2.inputs[1].default_value = math.sin(a) / period; L(sp.outputs['Y'], m2.inputs[0])
    ad = N.new('ShaderNodeMath'); ad.operation = 'ADD'; L(m1.outputs[0], ad.inputs[0]); L(m2.outputs[0], ad.inputs[1])
    fr = N.new('ShaderNodeMath'); fr.operation = 'FRACT'; L(ad.outputs[0], fr.inputs[0])
    rp = N.new('ShaderNodeValToRGB'); cr = rp.color_ramp; cr.interpolation = 'LINEAR'; n = len(cols)
    els = []
    for i, c in enumerate(cols):
        els += [(i / n + soft * 0.5, c), ((i + 1) / n - soft * 0.5, c)]
    cr.elements[0].position = els[0][0]; cr.elements[0].color = (*srgb(els[0][1]), 1)
    cr.elements[1].position = els[-1][0]; cr.elements[1].color = (*srgb(els[-1][1]), 1)
    for p_, c_ in els[1:-1]:
        e = cr.elements.new(p_); e.color = (*srgb(c_), 1)
    L(fr.outputs[0], rp.inputs['Fac'])
    mul = N.new('ShaderNodeMix'); mul.data_type = 'RGBA'; mul.blend_type = mode; mul.inputs[0].default_value = 1.0
    L(src, mul.inputs[6]); L(rp.outputs['Color'], mul.inputs[7]); L(mul.outputs[2], em.inputs['Color'])

def segtube(k, pts, r, mats, n=8, rzk=0.8, per=1):
    """round tube along an XY polyline split in pieces with alternating materials (candy stripes on a crook)."""
    out = []; i = 0; j = 0
    while i < len(pts) - 1:
        seg = pts[i:i + per + 1]
        out.append(tubeXY(k, seg, r if not isinstance(r, (list, tuple)) else r[i:i + per + 1], mats[j % len(mats)], n=n, rzk=rzk, caps=True))
        i += per; j += 1
    return out

def noise_tweak(skin, slot, scale, c0, c1, lo=0.40, hi=0.62, detail=3.0):
    """mottled stone / speckle: multiply a painted slot by a noise ramp c0 -> c1 (baked)."""
    nt, N, L, em, src, tc = _paint_nodes(skin, slot)
    nz = N.new('ShaderNodeTexNoise'); nz.inputs['Scale'].default_value = scale; nz.inputs['Detail'].default_value = detail
    L(tc.outputs['Object'], nz.inputs['Vector'])
    rp = N.new('ShaderNodeValToRGB'); cr = rp.color_ramp
    cr.elements[0].position = lo; cr.elements[0].color = (*srgb(c0), 1); cr.elements[1].position = hi; cr.elements[1].color = (*srgb(c1), 1)
    L(nz.outputs['Fac'], rp.inputs['Fac'])
    mul = N.new('ShaderNodeMix'); mul.data_type = 'RGBA'; mul.blend_type = 'MULTIPLY'; mul.inputs[0].default_value = 1.0
    L(src, mul.inputs[6]); L(rp.outputs['Color'], mul.inputs[7]); L(mul.outputs[2], em.inputs['Color'])
def glowshape(k, poly, z0, h, d, both=True):
    """gemshape that uses the skin's GLOW colour instead of the gem colour."""
    obs = gemshape(k, poly, z0, h, d, both)
    for o in obs:
        if o in k.gems: k.gems.remove(o)
        k.glow.append(o)
    return obs
GYF, GYD = 0.038, 0.030
