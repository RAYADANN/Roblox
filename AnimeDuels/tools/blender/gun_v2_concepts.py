"""GunBase v2 — 3 концепта силуэта (A/B/C) серии Kageboshi. Blender 5.1.
Ствол в -Y, верх +Z, 1 unit = 1 stud. exec(open(...).read()); build_all(); render_all()
"""
exec(open("C:/Projects/Roblox/AnimeDuels/tools/blender/weapons_common.py").read())
exec(open("C:/Projects/Roblox/AnimeDuels/tools/blender/weapons_preview.py").read())
import math, bmesh
from mathutils import Vector

# ---------- помощники ----------
def sec(y, w, zb, zs, zt, wt):
    c = min(0.016, max(0.001, (zs - zb) * 0.3))
    pts = [(w * 0.72, zb), (w, zb + c), (w, zs), (wt, zt), (-wt, zt), (-w, zs), (-w, zb + c), (-w * 0.72, zb)]
    return [Vector((x, y, z)) for x, z in pts]

def sec_loft(name, st, C, mat, smooth=30):
    return loft(name, [sec(*s) for s in st], C, mat, smooth_angle=smooth)

def lerp_st(st, y, idx):
    for a, b in zip(st, st[1:]):
        if (a[0] - y) * (b[0] - y) <= 0:
            t = 0 if a[0] == b[0] else (y - a[0]) / (b[0] - a[0])
            return a[idx] + (b[idx] - a[idx]) * t
    return st[-1][idx]

def ring_prism(name, outer, inner, x0, x1, C, mat, smooth=35):
    bm = bmesh.new()
    n = len(outer)
    O0 = [bm.verts.new((x0, a, b)) for a, b in outer]; O1 = [bm.verts.new((x1, a, b)) for a, b in outer]
    I0 = [bm.verts.new((x0, a, b)) for a, b in inner]; I1 = [bm.verts.new((x1, a, b)) for a, b in inner]
    for j in range(n):
        k = (j + 1) % n
        bm.faces.new((O0[j], O0[k], I0[k], I0[j])); bm.faces.new((O1[j], I1[j], I1[k], O1[k]))
        bm.faces.new((O0[j], O1[j], O1[k], O0[k])); bm.faces.new((I0[j], I0[k], I1[k], I1[j]))
    bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
    bm.loops.layers.uv.new("Param")
    return new_obj(name, bm, C, mat, smooth)

def band_poly(outer_pts, inner_pts):
    return list(outer_pts) + list(reversed(inner_pts))

def surf_strip(name, samples, h, d, C, mat, sgn=1):
    """samples: [(y, x_surface, z)] — неоновая полоса по поверхности борта."""
    rings = []
    for y, x, z in samples:
        x0, x1 = sgn * (x - 0.003), sgn * (x + d)
        rings.append([Vector((x0, y, z - h)), Vector((x1, y, z - h)), Vector((x1, y, z + h)), Vector((x0, y, z + h))])
    return loft(name, rings, C, mat, smooth_angle=None)

def mirror_prism(name, pts, x0, x1, C, mat, smooth=35):
    return [prism(name + "R", pts, 'X', x0, x1, C, mat, smooth), prism(name + "L", pts, 'X', -x1, -x0, C, mat, smooth)]

def taper_x(o, fn):
    for v in o.data.vertices:
        v.co.x *= fn(v.co.y, v.co.z)

def muzzle_ring(name, y, zc, r0, r1, C, mat):
    gr = []
    for (yy, rr) in ((y, r0), (y - 0.006, r0 + 0.0025), (y - 0.006, r1 - 0.0015), (y, r1)):
        gr.append([Vector((math.sin(2 * math.pi * k / 28) * rr, yy, zc + math.cos(2 * math.pi * k / 28) * rr)) for k in range(28)])
    return loft(name, gr + [gr[0]], C, mat, cap0=False, cap1=False, smooth_angle=None)

def flower_cylinder(pref, C, ZC, RC, CY0, CY1, m_cyl, m_bore, m_brass, m_glow, P, G, fl=0.026, choff=0.080):
    NA = 48
    def sm(e0, e1, x):
        t = max(0.0, min(1.0, (x - e0) / (e1 - e0))); return t * t * (3 - 2 * t)
    def fdepth(y):
        a = (CY0 - y) / (CY0 - CY1)
        return sm(0.12, 0.24, a) * (1 - sm(0.80, 0.92, a))
    def ring(y, r, fd):
        pts = []
        for k in range(NA):
            th = 2 * math.pi * k / NA; d = 0.0
            for f in range(6):
                c = math.radians(30 + 60 * f); a = (th - c + math.pi) % (2 * math.pi) - math.pi
                if abs(a) < math.radians(15): d = max(d, math.cos(a / math.radians(15) * math.pi / 2))
            rr = r - fl * fd * d
            pts.append(Vector((math.sin(th) * rr, y, ZC + math.cos(th) * rr)))
        return pts
    ys = [CY0, CY0 - 0.010] + [CY0 - (CY0 - CY1) * a for a in (0.08, 0.14, 0.20, 0.26, 0.40, 0.55, 0.70, 0.80, 0.86, 0.92)] + [CY1 + 0.010, CY1]
    P.append(loft(pref + "Cyl", [ring(y, RC - (0.011 if i in (0, len(ys) - 1) else 0.0), fdepth(y)) for i, y in enumerate(ys)], C, m_cyl, smooth_angle=40))
    for f in range(6):
        c = math.radians(30 + 60 * f); rr = RC - fl + 0.0025; rings = []
        for y in [CY0 - (CY0 - CY1) * a for a in (0.25, 0.4, 0.55, 0.70, 0.79)]:
            rings.append([Vector((math.sin(c + da) * (rr + dr), y, ZC + math.cos(c + da) * (rr + dr))) for da, dr in ((-0.07, 0), (0.07, 0), (0.07, -0.004), (-0.07, -0.004))])
        G.append(loft(f"{pref}GFlute{f}", rings, C, m_glow, smooth_angle=None))
    for k in range(6):
        th = math.radians(60 * k)
        P.append(cyl(f"{pref}Ch{k}", 0.026, CY1 + 0.004, CY1 - 0.003, C, m_bore, seg=12, center=(math.sin(th) * choff, ZC + math.cos(th) * choff)))
    P.append(cyl(pref + "Pin", 0.019, CY1, CY1 - 0.030, C, m_brass, seg=14, center=(0, ZC)))

def mats(tag, runes):
    return dict(
        steel=mat_metal("R_Frame", "#23262e", rough=0.34, engrave=SRC + "/seigaiha.png", proj='YZ', escale=8.0),
        plain=mat_metal("R_Steel", "#262a33", rough=0.30),
        runes=mat_metal(f"V2{tag}_Runes", "#22252d", rough=0.28, scratch=False, runes=runes),
        cyl=mat_metal("R_Cylinder", "#2c3039", rough=0.24),
        brass=mat_metal("K_Brass", "#b8964a", rough=0.30, scratch=False),
        lac=mat_metal("R_Lacquer", "#151a2a", rough=0.24, metal=0.0, engrave=SRC + "/seigaiha.png", proj='YZ', escale=5.0, inlay="#b8964a", scratch=False),
        bore=mat_plain("R_Bore", "#050506", rough=0.6),
        glow=mat_glow("K_Glow"))

def wrap_mat():
    m, nt, bs = mat_base("K_Wrap")
    uvm = nt.nodes.new('ShaderNodeUVMap'); uvm.uv_map = "Param"
    mp = nt.nodes.new('ShaderNodeMapping'); mp.inputs['Scale'].default_value = (6.0, 1.0, 1.0)
    nt.links.new(uvm.outputs[0], mp.inputs[0])
    ic = nt.nodes.new('ShaderNodeTexImage'); ic.image = _img(SRC + "/ito_color.png")
    ih = nt.nodes.new('ShaderNodeTexImage'); ih.image = _img(SRC + "/ito_height.png", True)
    nt.links.new(mp.outputs[0], ic.inputs[0]); nt.links.new(mp.outputs[0], ih.inputs[0])
    nt.links.new(ic.outputs[0], bs.inputs['Base Color'])
    nt.links.new(_maprange(nt, ih.outputs[0], 0.0, 1.0, 0.62, 0.86), bs.inputs['Roughness'])
    bs.inputs['Metallic'].default_value = 0.0; bs.inputs['Specular IOR Level'].default_value = 0.18
    _bevel_bump(nt, bs, ih.outputs[0], strength=1.0, dist=0.006, bevel_r=0.002)
    return m

def finish(C, P, G):
    body = join(P, C + "_Body"); g = join(G, C + "_Glow")
    g.data.materials.clear(); g.data.materials.append(bpy.data.materials["K_Glow"])
    return {"tris_body": tri_count(body), "tris_glow": tri_count(g)}

# ================= A — длинный изящный аниме-револьвер =================
def build_A():
    C = "GunV2_A"; coll(C); clear_coll(C)
    ZB = 0.50
    M = mats("A", (-0.50, -1.16, 0.468, 0.532)); P, G = [], []
    # рама
    o = prism("A_FrameRear", [(-0.05, 0.60), (0.10, 0.60), (0.17, 0.575), (0.20, 0.52), (0.19, 0.43), (0.12, 0.33), (0.02, 0.30), (-0.05, 0.30)], 'X', -0.060, 0.060, C, M['steel']); bevel(o, 0.010, 2); P.append(o)
    o = prism("A_TopStrap", [(-0.05, 0.545), (-0.33, 0.545), (-0.33, 0.60), (-0.05, 0.60)], 'X', -0.046, 0.046, C, M['plain']); bevel(o, 0.008, 2); P.append(o)
    o = prism("A_BotStrap", [(-0.05, 0.285), (-0.33, 0.30), (-0.33, 0.312), (-0.05, 0.30)], 'X', -0.046, 0.046, C, M['plain']); P.append(o)
    o = prism("A_FrameFront", [(-0.31, 0.60), (-0.38, 0.585), (-0.40, 0.55), (-0.40, 0.45), (-0.37, 0.40), (-0.33, 0.33), (-0.31, 0.30)], 'X', -0.058, 0.058, C, M['plain']); bevel(o, 0.008, 2); P.append(o)
    # ствол — вытянутая грань-плита с острым верхом
    st = [(-0.36, 0.050, 0.452, 0.535, 0.562, 0.018), (-0.90, 0.046, 0.452, 0.535, 0.560, 0.016), (-1.40, 0.042, 0.452, 0.533, 0.556, 0.014), (-1.43, 0.040, 0.456, 0.530, 0.552, 0.013)]
    P.append(sec_loft("A_Barrel", st, C, M['runes']))
    # верхний «гребень» по всей длине
    rib = [(0.10, 0.026, 0.58, 0.600, 0.615, 0.004), (-0.33, 0.024, 0.585, 0.603, 0.620, 0.004), (-0.42, 0.020, 0.545, 0.568, 0.592, 0.003), (-1.30, 0.016, 0.545, 0.563, 0.578, 0.003), (-1.42, 0.010, 0.545, 0.553, 0.560, 0.002)]
    P.append(sec_loft("A_Rib", rib, C, M['plain']))
    # подствольное «лезвие» — выходит за дуло острым жалом
    lug = [(-0.40, 0.462), (-1.42, 0.462), (-1.47, 0.466), (-1.63, 0.478), (-1.44, 0.432), (-1.10, 0.405), (-0.70, 0.385), (-0.45, 0.372), (-0.40, 0.380)]
    o = prism("A_Lug", lug, 'X', -0.034, 0.034, C, M['plain'], 30)
    taper_x(o, lambda y, z: max(0.25, min(1.0, 0.25 + (z - 0.375) / 0.085 * 0.75)) * (1.0 if y > -1.44 else 0.35)); bevel(o, 0.004, 1); P.append(o)
    for s in (1, -1):
        smp = [(-0.52 - 0.84 * t, 0.0, 0.447 - 0.012 * t) for t in [i / 10 for i in range(11)]]
        smp = [(y, 0.034 * (0.25 + (z - 0.375) / 0.085 * 0.75), z) for y, x, z in smp]
        G.append(surf_strip(f"A_GLug{s}", smp, 0.0035, 0.002, C, M['glow'], s))
    # дуло
    P.append(cyl("A_Crown", 0.044, -1.425, -1.455, C, M['plain'], seg=24, center=(0, ZB)))
    P.append(cyl("A_Bore", 0.027, -1.43, -1.462, C, M['bore'], seg=16, center=(0, ZB)))
    G.append(muzzle_ring("A_GMuzzle", -1.456, ZB, 0.030, 0.039, C, M['glow']))
    # прицелы
    o = prism("A_FSight", [(-1.30, 0.575), (-1.37, 0.570), (-1.37, 0.605), (-1.33, 0.612)], 'X', -0.009, 0.009, C, M['plain']); P.append(o)
    G.append(prism("A_GSight", [(-1.33, 0.595), (-1.336, 0.595), (-1.336, 0.609), (-1.33, 0.610)], 'X', -0.0095, 0.0095, C, M['glow'], None))
    o = prism("A_RSight", [(0.00, 0.612), (0.07, 0.610), (0.07, 0.635), (0.03, 0.635)], 'X', -0.022, 0.022, C, M['plain']); P.append(o)
    # барабан
    flower_cylinder("A_", C, 0.422, 0.116, -0.055, -0.305, M['cyl'], M['bore'], M['brass'], M['glow'], P, G)
    # курок с длинной шпорой
    o = prism("A_Hammer", [(0.14, 0.52), (0.20, 0.60), (0.26, 0.655), (0.315, 0.68), (0.31, 0.66), (0.25, 0.585), (0.20, 0.48)], 'X', -0.022, 0.022, C, M['plain']); bevel(o, 0.005, 2); P.append(o)
    # скоба и спуск
    P.append(sweep("A_Guard", [Vector((0, y, z)) for y, z in ((-0.14, 0.30), (-0.155, 0.24), (-0.135, 0.18), (-0.085, 0.145), (-0.02, 0.14), (0.03, 0.165), (0.062, 0.21))], 0.015, C, M['plain'], seg=10))
    P.append(sweep("A_Trigger", [Vector((0, y, z)) for y, z in ((-0.03, 0.29), (-0.05, 0.25), (-0.055, 0.21), (-0.045, 0.18), (-0.025, 0.17))], 0.011, C, M['brass'], seg=8))
    # рукоять — наклонная, плавная, с острой латунной шпорой
    grip = [(0.02, 0.31), (0.05, 0.20), (0.085, 0.08), (0.125, -0.04), (0.165, -0.15), (0.20, -0.235), (0.26, -0.27), (0.33, -0.265), (0.40, -0.245), (0.43, -0.225),
            (0.36, -0.19), (0.30, -0.10), (0.255, 0.02), (0.225, 0.14), (0.205, 0.26), (0.20, 0.36), (0.17, 0.42), (0.10, 0.36)]
    o = prism("A_Grip", grip, 'X', -0.058, 0.058, C, M['plain']); bevel(o, 0.014, 2); P.append(o)
    pan = [(0.06, 0.27), (0.09, 0.16), (0.12, 0.05), (0.16, -0.07), (0.20, -0.17), (0.25, -0.205), (0.31, -0.20), (0.29, -0.12), (0.245, 0.0), (0.215, 0.12), (0.195, 0.24), (0.18, 0.31), (0.12, 0.31)]
    for o in mirror_prism("A_Panel", pan, 0.048, 0.066, C, M['lac']): bevel(o, 0.006, 2); P.append(o)
    o = prism("A_Pommel", [(0.20, -0.235), (0.26, -0.27), (0.33, -0.265), (0.40, -0.245), (0.445, -0.222), (0.42, -0.255), (0.33, -0.292), (0.26, -0.297), (0.19, -0.258)], 'X', -0.060, 0.060, C, M['brass']); bevel(o, 0.005, 1); P.append(o)
    cr = [(0.205 + a, 0.03 + b) for a, b in crescent(R=0.058, off=0.022, r2=0.050, n=22, rot=math.radians(205))]
    G += mirror_prism("A_GPanel", cr, 0.064, 0.070, C, M['glow'], None)
    return finish(C, P, G)

# ================= B — компактный «самурайский» пистолет =================
def build_B():
    C = "GunV2_B"; coll(C); clear_coll(C)
    ZB = 0.47
    M = mats("B", (0.14, -0.36, 0.455, 0.52)); P, G = [], []
    # кожух-клинок: сори (изгиб) сверху, кисаки спереди, «шиноги»-ребро
    st = [(0.27, 0.036, 0.47, 0.535, 0.556, 0.010), (0.24, 0.050, 0.445, 0.552, 0.575, 0.014), (0.10, 0.053, 0.44, 0.556, 0.588, 0.014),
          (-0.20, 0.053, 0.44, 0.560, 0.598, 0.014), (-0.40, 0.053, 0.44, 0.558, 0.596, 0.014), (-0.405, 0.053, 0.505, 0.558, 0.596, 0.014),
          (-0.60, 0.050, 0.508, 0.552, 0.590, 0.013), (-0.70, 0.046, 0.518, 0.550, 0.586, 0.012), (-0.78, 0.034, 0.542, 0.560, 0.582, 0.010),
          (-0.84, 0.018, 0.562, 0.570, 0.580, 0.005), (-0.875, 0.003, 0.574, 0.576, 0.578, 0.001)]
    P.append(sec_loft("B_Slide", st, C, M['runes']))
    # хамон — волнистая неоновая линия по борту
    for s in (1, -1):
        smp = []
        for i in range(41):
            y = 0.20 - (0.20 + 0.76) * i / 40
            w = lerp_st(st, y, 1)
            z = 0.534 + 0.006 * math.sin(i * 1.3) + (0.002 if y < -0.42 else 0.0)
            smp.append((y, w, z))
        G.append(surf_strip(f"B_GHamon{s}", smp, 0.0032, 0.002, C, M['glow'], s))
    # ствол под кисаки + латунная хабаки
    P.append(cyl("B_Barrel", 0.036, -0.30, -0.745, C, M['plain'], seg=20, center=(0, ZB)))
    P.append(cyl("B_Crown", 0.042, -0.735, -0.765, C, M['plain'], seg=24, center=(0, ZB)))
    P.append(cyl("B_Bore", 0.024, -0.74, -0.772, C, M['bore'], seg=16, center=(0, ZB)))
    G.append(muzzle_ring("B_GMuzzle", -0.766, ZB, 0.027, 0.037, C, M['glow']))
    o = prism("B_Habaki", [(-0.395, 0.425), (-0.455, 0.425), (-0.47, 0.44), (-0.47, 0.505), (-0.395, 0.505)], 'X', -0.050, 0.050, C, M['brass']); bevel(o, 0.004, 1); P.append(o)
    # рама
    o = prism("B_Frame", [(0.22, 0.445), (-0.40, 0.445), (-0.43, 0.425), (-0.42, 0.395), (-0.36, 0.37), (0.05, 0.37), (0.18, 0.37), (0.24, 0.40)], 'X', -0.046, 0.046, C, M['steel']); bevel(o, 0.008, 2); P.append(o)
    # цуба-скоба (мокко с окном под палец) + латунный кант
    def mokko(cy, cz, ry, rz, n=36, lobe=0.07):
        out = []
        for k in range(n):
            th = 2 * math.pi * k / n
            f = 1 - lobe * math.cos(4 * th) ** 2
            out.append((cy + math.cos(th) * ry * f, cz + math.sin(th) * rz * f))
        return out
    outer = mokko(-0.085, 0.275, 0.150, 0.118); inner = mokko(-0.068, 0.262, 0.088, 0.070, lobe=0.0)
    o = ring_prism("B_Tsuba", outer, inner, -0.026, 0.026, C, M['steel']); bevel(o, 0.004, 1); P.append(o)
    rim_o = mokko(-0.085, 0.275, 0.158, 0.125); rim_i = mokko(-0.085, 0.275, 0.144, 0.112)
    o = ring_prism("B_TsubaRim", rim_o, rim_i, -0.019, 0.019, C, M['brass']); P.append(o)
    cr = [(-0.198 + a, 0.272 + b) for a, b in crescent(R=0.030, off=0.012, r2=0.026, n=18, rot=math.radians(0))]
    G += mirror_prism("B_GTsuba", cr, 0.024, 0.030, C, M['glow'], None)
    P.append(sweep("B_Trigger", [Vector((0, y, z)) for y, z in ((-0.055, 0.37), (-0.072, 0.33), (-0.078, 0.29), (-0.068, 0.258), (-0.048, 0.245))], 0.011, C, M['brass'], seg=8))
    # цука-рукоять с обмоткой ито
    top, bot = Vector((0, 0.135, 0.40)), Vector((0, 0.245, -0.17))
    ax = (bot - top); L = ax.length; ax.normalize(); nrm = Vector((0, ax.z, -ax.y))
    if nrm.y < 0: nrm = -nrm
    def oring(t, a, b, n=20, seam=True):
        c = top + ax * (L * t)
        rng = range(n + 1) if seam else range(n)
        return [c + Vector((math.sin(2 * math.pi * k / n) * a, 0, 0)) + nrm * (math.cos(2 * math.pi * k / n) * b) for k in rng]
    rings, params = [], []
    for i in range(17):
        t = i / 16; f = 1 - 0.07 * math.sin(math.pi * t)
        rings.append(oring(t, 0.052 * f, 0.074 * f)); params.append([(t, k / 20) for k in range(21)])
    P.append(loft("B_Tsuka", rings, C, wrap_mat(), closed=False, params=params, smooth_angle=60))
    P.append(loft("B_Fuchi", [oring(-0.06, 0.056, 0.080, seam=False), oring(0.05, 0.058, 0.081, seam=False), oring(0.07, 0.054, 0.077, seam=False)], C, M['brass']))
    P.append(loft("B_Kashira", [oring(0.97, 0.055, 0.078, seam=False), oring(1.05, 0.058, 0.082, seam=False), oring(1.10, 0.050, 0.072, seam=False), [top + ax * (L * 1.13)]], C, M['brass']))
    # менуки-полумесяц на цуке
    cm = top + ax * (L * 0.52)
    cr = [(cm.y + a, cm.z + b) for a, b in crescent(R=0.034, off=0.013, r2=0.029, n=18, rot=math.radians(110))]
    G += mirror_prism("B_GMenuki", cr, 0.046, 0.056, C, M['glow'], None)
    # прицелы и латунный торец
    o = prism("B_RSight", [(0.15, 0.575), (0.22, 0.570), (0.22, 0.60), (0.17, 0.605)], 'X', -0.020, 0.020, C, M['plain']); P.append(o)
    o = prism("B_FSight", [(-0.58, 0.585), (-0.63, 0.583), (-0.63, 0.606), (-0.60, 0.608)], 'X', -0.008, 0.008, C, M['plain']); P.append(o)
    G.append(prism("B_GSight", [(-0.60, 0.594), (-0.606, 0.594), (-0.606, 0.606), (-0.60, 0.607)], 'X', -0.0085, 0.0085, C, M['glow'], None))
    o = prism("B_RearCap", [(0.255, 0.45), (0.285, 0.47), (0.285, 0.53), (0.265, 0.565), (0.24, 0.57)], 'X', -0.038, 0.038, C, M['brass']); bevel(o, 0.004, 1); P.append(o)
    return finish(C, P, G)

# ================= C — премиум «Цукуёми»: полумесяц-гарда =================
def build_C():
    C = "GunV2_C"; coll(C); clear_coll(C)
    ZB = 0.48
    M = mats("C", (0.12, -0.40, 0.448, 0.512)); P, G = [], []
    st = [(0.22, 0.040, 0.44, 0.515, 0.530, 0.030), (0.18, 0.050, 0.43, 0.523, 0.543, 0.042), (-0.30, 0.051, 0.425, 0.523, 0.543, 0.043), (-0.70, 0.050, 0.43, 0.523, 0.543, 0.042),
          (-0.84, 0.049, 0.44, 0.523, 0.543, 0.040), (-0.93, 0.044, 0.462, 0.520, 0.540, 0.036), (-0.985, 0.036, 0.49, 0.515, 0.534, 0.030)]
    P.append(sec_loft("C_Slide", st, C, M['runes']))
    # неоновое «ядро» между корпусом и верхней бронепластиной
    G.append(prism("C_GCore", [(0.15, 0.541), (-0.96, 0.541), (-0.96, 0.557), (0.15, 0.557)], 'X', -0.030, 0.030, C, M['glow'], None))
    top = [(0.32, 0.006, 0.640, 0.645, 0.650, 0.003), (0.20, 0.038, 0.556, 0.590, 0.613, 0.010), (-0.20, 0.044, 0.556, 0.592, 0.616, 0.010),
           (-0.80, 0.042, 0.556, 0.585, 0.606, 0.010), (-1.00, 0.030, 0.556, 0.572, 0.588, 0.008), (-1.13, 0.003, 0.552, 0.555, 0.558, 0.002)]
    P.append(sec_loft("C_TopPlate", top, C, M['plain']))
    # латунная полоса по кромке пластины
    for s in (1, -1):
        smp = [(y, lerp_st(top, y, 1), 0.572 + 0.0) for y in [0.15 - 1.0 * i / 14 for i in range(15)]]
        smp = [(y, w, min(lerp_st(top, y, 3) - 0.004, 0.585)) for y, w, z in smp]
    # косые неоновые прорези
    for i, y in enumerate((-0.56, -0.645, -0.73)):
        G += mirror_prism(f"C_GVent{i}", [(y, 0.452), (y - 0.026, 0.452), (y - 0.066, 0.508), (y - 0.040, 0.508)], 0.047, 0.053, C, M['glow'], None)
    # дуло
    P.append(cyl("C_Crown", 0.036, -0.975, -1.0, C, M['plain'], seg=24, center=(0, ZB)))
    P.append(cyl("C_Bore", 0.022, -0.98, -1.006, C, M['bore'], seg=16, center=(0, ZB)))
    G.append(muzzle_ring("C_GMuzzle", -1.001, ZB, 0.024, 0.032, C, M['glow']))
    # рама
    o = prism("C_Frame", [(0.18, 0.435), (-0.62, 0.435), (-0.66, 0.415), (-0.64, 0.375), (-0.20, 0.36), (0.05, 0.36), (0.20, 0.39)], 'X', -0.044, 0.044, C, M['plain']); bevel(o, 0.008, 2); P.append(o)
    # рукоять — угловатая, с латунной шпорой
    grip = [(0.05, 0.37), (0.07, 0.24), (0.10, 0.10), (0.14, -0.04), (0.17, -0.16), (0.19, -0.215), (0.33, -0.215), (0.37, -0.19), (0.33, -0.12), (0.29, 0.0), (0.255, 0.14), (0.23, 0.28), (0.22, 0.39), (0.17, 0.435)]
    o = prism("C_Grip", grip, 'X', -0.056, 0.056, C, M['plain']); bevel(o, 0.010, 2); P.append(o)
    pan = [(0.10, 0.30), (0.12, 0.18), (0.15, 0.05), (0.18, -0.07), (0.21, -0.16), (0.30, -0.16), (0.275, -0.06), (0.245, 0.06), (0.22, 0.18), (0.20, 0.30)]
    for o in mirror_prism("C_Panel", pan, 0.046, 0.064, C, M['lac']): bevel(o, 0.005, 2); P.append(o)
    o = prism("C_Pommel", [(0.18, -0.21), (0.34, -0.21), (0.42, -0.18), (0.36, -0.245), (0.20, -0.25)], 'X', -0.058, 0.058, C, M['brass']); bevel(o, 0.005, 1); P.append(o)
    P.append(sweep("C_Trigger", [Vector((0, y, z)) for y, z in ((-0.02, 0.36), (-0.045, 0.32), (-0.05, 0.28), (-0.035, 0.25), (-0.015, 0.243))], 0.011, C, M['brass'], seg=8))
    # полумесяц-гарда: от дула вниз-вперёд и назад к низу рукояти
    A0, A1 = Vector((-0.90, 0.445)), Vector((0.17, -0.19))
    ch = A1 - A0; n = Vector((ch.y, -ch.x)).normalized()
    if n.y > 0: n = -n
    so, si, N = 0.23, 0.12, 36
    def arc(sag, t0=0.0, t1=1.0):
        return [tuple(A0 + ch * t + n * (4 * sag * t * (1 - t))) for t in [t0 + (t1 - t0) * k / N for k in range(N + 1)]]
    poly = arc(so) + list(reversed(arc(si)))[1:-1]
    o = prism("C_Moon", poly, 'X', -0.020, 0.020, C, M['steel'], 30); P.append(o)
    ob = band_poly(arc(so, 0.03, 0.97), [(a - n.x * 0.014 * 0, b) for a, b in arc(so - 0.016, 0.03, 0.97)])
    for o in mirror_prism("C_MoonBrass", ob, 0.019, 0.024, C, M['brass'], 30): P.append(o)
    gb = band_poly(arc(si + 0.014, 0.06, 0.94), arc(si, 0.06, 0.94))
    G += mirror_prism("C_GMoon", gb, 0.018, 0.024, C, M['glow'], None)
    return finish(C, P, G)

# ---------------- рендер ----------------
def bbox(C):
    pts = [o.matrix_world @ Vector(c) for o in bpy.data.collections[C].objects for c in o.bound_box]
    lo = Vector((min(p.x for p in pts), min(p.y for p in pts), min(p.z for p in pts)))
    hi = Vector((max(p.x for p in pts), max(p.y for p in pts), max(p.z for p in pts)))
    return lo, hi

def render_one(C, path, dirv=(2.0, -0.95, 0.85), k=1.30, lens=50):
    for c in bpy.data.collections:
        c.hide_render = (c.name != C) and c.name != "Collection"
    lo, hi = bbox(C); ctr = (lo + hi) / 2
    size = max(hi.y - lo.y, (hi.z - lo.z) * 16 / 9)
    d = Vector(dirv).normalized() * size * k * (50 / lens)
    return shot(path, tuple(ctr + d), tuple(ctr), lens)
