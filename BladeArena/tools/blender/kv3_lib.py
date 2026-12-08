# BladeArena knife v3 — extends kv2_lib (same painted RA language) with: BLUE slot, stronger painted light
# (wider edge highlight, cool rim, contrastier sheen), faceted gems (2nd neon mesh), FX attachment empties.
# exec() in Blender: exec(kv2_lib) is done here first, then overrides.
import bpy, bmesh, math
from mathutils import Vector, Matrix
_D = r"C:\Projects\Roblox\BladeArena\tools\blender"
exec(open(_D + r"\kv2_lib.py", encoding="utf-8").read())

OUT_TEX = ROOT + r"\assets\models\knife_v3"
SLOTS = ["INK", "BRASS", "NAVY", "STEEL", "WHITE", "WRAP", "RED", "GUN", "BLUE"]
INK, BRASS, NAVY, STEEL, WHITE, WRAP, RED, GUN, BLUE = range(9)
PAL.update({
    "BRASS": ("#8E3204", "#EE9216", "#FFD84A", "#FFFBD0"),
    "NAVY":  ("#0A1236", "#1E3A98", "#4677E8", "#B4D2FF"),
    "STEEL": ("#56628A", "#B0BEDC", "#F2F7FF", "#FFFFFF"),
    "WHITE": ("#9AA6D2", "#E2E8F8", "#FFFFFF", "#FFFFFF"),
    "RED":   ("#560818", "#D0182C", "#FF5248", "#FFC8A8"),
    "BLUE":  ("#0A2A9E", "#1C6CFF", "#5CB4FF", "#D6F2FF"),
    "GUN":   ("#161A2C", "#323A58", "#5C6896", "#B4C2EE"),
})
RIM_COL = "#A8F0FF"
GLOW_COL = {"cyan": ("#30E2FF", "#E0FFFF"), "magenta": ("#FF38D2", "#FFE0FA"),
            "amber": ("#FF8A1C", "#FFF2C8"), "orange": ("#FF4A1A", "#FFE2C0"), "red": ("#FF2440", "#FFD8D0")}

class Kit3(Kit):
    def __init__(self, tag, gem="magenta"):
        self.tag = tag; self.parts = []; self.hull = []; self.glow = []; self.gems = []; self.n = 0
        self.c = coll(f"KV3_{tag}"); self.mats = paint_mats(); self.gem_col = gem; self.fx = {}
    def gem(self, cx, cy, r, z0, h=0.0018, n=8, both=True, bezel=BRASS, bezel_w=0.0011, a0=0.0, sx=1.0):
        """faceted cabochon gem (neon mesh) sitting in a brass bezel cup (painted mesh)."""
        if bezel is not None:
            poly = circle(cx, cy, r + bezel_w, max(10, n + 2), sx, a0)
            self.plate(poly, z0, h * 0.55, 0.0005, bezel, both=both)
        for s in ((1, -1) if both else (1,)):
            rings = [(r * 1.0, z0 + h * 0.15), (r * 0.82, z0 + h * 0.75), (r * 0.42, z0 + h * 1.15)]
            verts = []; faces = []
            for (rr, zz) in rings:
                verts += [(cx + rr * sx * math.cos(a0 + 2 * math.pi * k / n), cy + rr * math.sin(a0 + 2 * math.pi * k / n), s * zz) for k in range(n)]
            for kk in range(2):
                for i in range(n):
                    j = (i + 1) % n
                    faces.append((kk * n + i, kk * n + j, (kk + 1) * n + j, (kk + 1) * n + i))
            faces.append(tuple(range(2 * n, 3 * n)))
            faces.append(tuple(reversed(range(n))))
            ob = self._mk(verts, faces, [0] * len(faces), False, True, smooth_angle=5)
            self.glow.remove(ob); self.gems.append(ob)
            for f in ob.data.polygons: f.use_smooth = False
        self.fx.setdefault("gems", []).append((cx, cy, z0 + h))

def glow_mat3(name, key):
    col, core = GLOW_COL[key]
    m = bpy.data.materials.get(name) or bpy.data.materials.new(name)
    m.use_nodes = True; nt = m.node_tree; nt.nodes.clear(); N = nt.nodes; L = nt.links.new
    out = N.new('ShaderNodeOutputMaterial'); em = N.new('ShaderNodeEmission')
    lw = N.new('ShaderNodeLayerWeight'); lw.inputs['Blend'].default_value = 0.42
    mix = N.new('ShaderNodeMix'); mix.data_type = 'RGBA'
    mix.inputs['A'].default_value = (*srgb(col), 1); mix.inputs['B'].default_value = (*srgb(core), 1)
    L(lw.outputs['Facing'], mix.inputs['Factor']); L(mix.outputs['Result'], em.inputs['Color'])
    em.inputs['Strength'].default_value = 2.2
    L(em.outputs[0], out.inputs[0])
    return m

def paint_mat(slot):
    """v3 painted bake: 3-tone ramp, contrastier comic sheen + glint, wide edge highlight, cool rim, AO ink seams."""
    name = f"KV3_Paint_{slot}"
    m = bpy.data.materials.get(name) or bpy.data.materials.new(name)
    m.use_nodes = True; nt = m.node_tree; nt.nodes.clear(); N = nt.nodes; Lk = nt.links.new
    out = N.new('ShaderNodeOutputMaterial'); em = N.new('ShaderNodeEmission'); Lk(em.outputs[0], out.inputs[0])
    dark, mid, light, edge = [srgb(h) for h in PAL[slot]]
    final = N.new('ShaderNodeMix'); final.data_type = 'RGBA'; final.inputs['Factor'].default_value = 0
    if slot == "INK":
        final.inputs['A'].default_value = (*dark, 1); Lk(final.outputs['Result'], em.inputs['Color']); return m
    tc = N.new('ShaderNodeTexCoord'); geo = N.new('ShaderNodeNewGeometry')
    bev = N.new('ShaderNodeBevel'); bev.inputs['Radius'].default_value = 0.0012; bev.samples = 8
    bev2 = N.new('ShaderNodeBevel'); bev2.inputs['Radius'].default_value = 0.010; bev2.samples = 8
    sn = N.new('ShaderNodeSeparateXYZ'); Lk(bev2.outputs[0], sn.inputs[0])
    az = N.new('ShaderNodeMath'); az.operation = 'ABSOLUTE'; Lk(sn.outputs['Z'], az.inputs[0])
    cn = N.new('ShaderNodeCombineXYZ'); Lk(sn.outputs['X'], cn.inputs['X']); Lk(sn.outputs['Y'], cn.inputs['Y']); Lk(az.outputs[0], cn.inputs['Z'])
    ld = N.new('ShaderNodeVectorMath'); ld.operation = 'DOT_PRODUCT'; ld.inputs[1].default_value = L_DIR
    Lk(cn.outputs[0], ld.inputs[0])
    mr = N.new('ShaderNodeMapRange'); mr.inputs['From Min'].default_value = -0.15; mr.inputs['From Max'].default_value = 1.0
    Lk(ld.outputs['Value'], mr.inputs['Value'])
    sc = N.new('ShaderNodeVectorMath'); sc.operation = 'MULTIPLY'; sc.inputs[1].default_value = (260, 55, 260)
    Lk(tc.outputs['Object'], sc.inputs[0])
    nz = N.new('ShaderNodeTexNoise'); nz.inputs['Scale'].default_value = 1.0; nz.inputs['Detail'].default_value = 3.0
    Lk(sc.outputs[0], nz.inputs['Vector'])
    nzr = N.new('ShaderNodeMapRange'); nzr.inputs['From Min'].default_value = 0.3; nzr.inputs['From Max'].default_value = 0.7
    nzr.inputs['To Min'].default_value = -0.06; nzr.inputs['To Max'].default_value = 0.06
    Lk(nz.outputs['Fac'], nzr.inputs['Value'])
    metal = slot in ("BRASS", "STEEL", "GUN")
    sd = N.new('ShaderNodeVectorMath'); sd.operation = 'DOT_PRODUCT'; sd.inputs[1].default_value = (95.0, 38.0, 0.0)
    Lk(tc.outputs['Object'], sd.inputs[0])
    ss = N.new('ShaderNodeMath'); ss.operation = 'SINE'; Lk(sd.outputs['Value'], ss.inputs[0])
    sa = N.new('ShaderNodeMath'); sa.operation = 'MULTIPLY'; sa.inputs[1].default_value = 0.30 if metal else 0.13
    Lk(ss.outputs[0], sa.inputs[0])
    ad0 = N.new('ShaderNodeMath'); ad0.operation = 'ADD'
    Lk(mr.outputs['Result'], ad0.inputs[0]); Lk(sa.outputs[0], ad0.inputs[1])
    ad = N.new('ShaderNodeMath'); ad.operation = 'ADD'; ad.use_clamp = True
    Lk(ad0.outputs[0], ad.inputs[0]); Lk(nzr.outputs['Result'], ad.inputs[1])
    ramp = N.new('ShaderNodeValToRGB'); cr = ramp.color_ramp; cr.interpolation = 'EASE'
    cr.elements[0].position = 0.16; cr.elements[0].color = (*dark, 1)
    e = cr.elements.new(0.50); e.color = (*mid, 1)
    cr.elements[1].position = 0.82; cr.elements[1].color = (*light, 1)
    Lk(ad.outputs[0], ramp.inputs['Fac'])
    col = ramp.outputs['Color']
    st = N.new('ShaderNodeMapRange'); st.inputs['From Min'].default_value = 0.88; st.inputs['From Max'].default_value = 0.93
    Lk(ld.outputs['Value'], st.inputs['Value'])
    if metal:
        gl = N.new('ShaderNodeMapRange'); gl.inputs['From Min'].default_value = 0.92; gl.inputs['From Max'].default_value = 0.96
        Lk(ss.outputs[0], gl.inputs['Value'])
        gm = N.new('ShaderNodeMath'); gm.operation = 'MAXIMUM'; Lk(st.outputs['Result'], gm.inputs[0]); Lk(gl.outputs['Result'], gm.inputs[1])
        st = gm
    stm = N.new('ShaderNodeMix'); stm.data_type = 'RGBA'; Lk(st.outputs[0], stm.inputs['Factor'])
    Lk(col, stm.inputs['A']); stm.inputs['B'].default_value = (*edge, 1)
    col = stm.outputs['Result']
    # cool rim on faces turned away from the key light (sides of parts) — painted "rim light"
    rd = N.new('ShaderNodeVectorMath'); rd.operation = 'DOT_PRODUCT'; rd.inputs[1].default_value = (-0.55, -0.65, 0.0)
    Lk(cn.outputs[0], rd.inputs[0])
    rr = N.new('ShaderNodeMapRange'); rr.inputs['From Min'].default_value = 0.15; rr.inputs['From Max'].default_value = 0.55
    Lk(rd.outputs['Value'], rr.inputs['Value'])
    rz = N.new('ShaderNodeMapRange'); rz.inputs['From Min'].default_value = 0.75; rz.inputs['From Max'].default_value = 0.30
    Lk(az.outputs[0], rz.inputs['Value'])
    rm = N.new('ShaderNodeMath'); rm.operation = 'MULTIPLY'; Lk(rr.outputs['Result'], rm.inputs[0]); Lk(rz.outputs['Result'], rm.inputs[1])
    rk = N.new('ShaderNodeMath'); rk.operation = 'MULTIPLY'; rk.inputs[1].default_value = 0.55; Lk(rm.outputs[0], rk.inputs[0])
    rim = N.new('ShaderNodeMix'); rim.data_type = 'RGBA'; Lk(rk.outputs[0], rim.inputs['Factor'])
    Lk(col, rim.inputs['A']); rim.inputs['B'].default_value = (*srgb(RIM_COL), 1); col = rim.outputs['Result']
    if metal:
        sc2 = N.new('ShaderNodeVectorMath'); sc2.operation = 'MULTIPLY'; sc2.inputs[1].default_value = (900, 90, 900)
        Lk(tc.outputs['Object'], sc2.inputs[0])
        wv = N.new('ShaderNodeTexNoise'); wv.inputs['Scale'].default_value = 1.0; wv.inputs['Detail'].default_value = 1.0
        Lk(sc2.outputs[0], wv.inputs['Vector'])
        wr = N.new('ShaderNodeMapRange'); wr.inputs['From Min'].default_value = 0.70; wr.inputs['From Max'].default_value = 0.74
        wr.inputs['To Max'].default_value = 0.30
        Lk(wv.outputs['Fac'], wr.inputs['Value'])
        scm = N.new('ShaderNodeMix'); scm.data_type = 'RGBA'; Lk(wr.outputs['Result'], scm.inputs['Factor'])
        Lk(col, scm.inputs['A']); scm.inputs['B'].default_value = (*edge, 1); col = scm.outputs['Result']
    dt = N.new('ShaderNodeVectorMath'); dt.operation = 'DOT_PRODUCT'
    Lk(geo.outputs['Normal'], dt.inputs[0]); Lk(bev.outputs[0], dt.inputs[1])
    inv = N.new('ShaderNodeMath'); inv.operation = 'SUBTRACT'; inv.inputs[0].default_value = 1.0; Lk(dt.outputs['Value'], inv.inputs[1])
    eg = N.new('ShaderNodeMath'); eg.operation = 'MULTIPLY'; eg.use_clamp = True; eg.inputs[1].default_value = 60.0
    Lk(inv.outputs[0], eg.inputs[0])
    ao = N.new('ShaderNodeAmbientOcclusion'); ao.inputs['Distance'].default_value = 0.0012; ao.samples = 16; ao.only_local = True
    aop = N.new('ShaderNodeMath'); aop.operation = 'POWER'; aop.inputs[1].default_value = 6.0; Lk(ao.outputs['AO'], aop.inputs[0])
    em_e = N.new('ShaderNodeMath'); em_e.operation = 'MULTIPLY'; em_e.use_clamp = True
    Lk(eg.outputs[0], em_e.inputs[0]); Lk(aop.outputs[0], em_e.inputs[1])
    ed = N.new('ShaderNodeMix'); ed.data_type = 'RGBA'; Lk(em_e.outputs[0], ed.inputs['Factor'])
    Lk(col, ed.inputs['A']); ed.inputs['B'].default_value = (*edge, 1); col = ed.outputs['Result']
    ao3 = N.new('ShaderNodeAmbientOcclusion'); ao3.inputs['Distance'].default_value = 0.005; ao3.samples = 16; ao3.only_local = True
    so = N.new('ShaderNodeMapRange'); so.inputs['From Min'].default_value = 0.35; so.inputs['From Max'].default_value = 1.0
    Lk(ao3.outputs['AO'], so.inputs['Value'])
    sm = N.new('ShaderNodeMix'); sm.data_type = 'RGBA'; Lk(so.outputs['Result'], sm.inputs['Factor'])
    sm.inputs['A'].default_value = (*[c * 0.42 for c in dark], 1); Lk(col, sm.inputs['B']); col = sm.outputs['Result']
    ao2 = N.new('ShaderNodeAmbientOcclusion'); ao2.inputs['Distance'].default_value = 0.0009; ao2.samples = 24; ao2.only_local = True
    cv = N.new('ShaderNodeMapRange'); cv.inputs['From Min'].default_value = 0.62; cv.inputs['From Max'].default_value = 0.78
    Lk(ao2.outputs['AO'], cv.inputs['Value'])
    final.inputs['A'].default_value = (*srgb(INK_COL), 1)
    Lk(cv.outputs['Result'], final.inputs['Factor']); Lk(col, final.inputs['B'])
    Lk(final.outputs['Result'], em.inputs['Color'])
    return m

def paint_mats():
    return [paint_mat(s) for s in SLOTS]

def use_preview(tag, on=True):
    body = bpy.data.objects[f"{tag}_Body"]; im = bpy.data.images[f"T_{tag}_v3_COLOR"]
    body.data.materials[0] = preview_mat(f"M_{tag}_v3_preview", im) if on else final_mat(f"M_{tag}_v3", im)
