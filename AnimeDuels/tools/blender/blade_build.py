"""BladeBase — кодати серии Kageboshi (тёмная сталь + циан). Blender 5.1.
exec(open('C:/Projects/Roblox/AnimeDuels/tools/blender/blade_build.py').read()); build_blade()
Ось: остриё в -Y, обух вверх (+Z), лезвие вниз. Точка хвата GRIP = (0, 0.17, 0).
"""
exec(open("C:/Projects/Roblox/AnimeDuels/tools/blender/weapons_common.py").read())
import math
from mathutils import Vector

C = "BladeBase"
BL = 2.40          # длина клинка
Y0 = -0.04         # начало клинка (перед цубой)
GRIP = (0.0, 0.17, 0.0)
POINTS = {}        # Blender-координаты точек для Roblox

def smooth(e0, e1, x):
    t = max(0.0, min(1.0, (x - e0) / (e1 - e0))); return t * t * (3 - 2 * t)

def blade_frame(t):
    h = 0.255 - 0.065 * t
    tk = 0.072 - 0.034 * t
    zc = 0.10 * t * t - 0.012
    ze, zs = zc - h * 0.56, zc + h * 0.44
    t0 = 0.875
    if t > t0:
        u = (t - t0) / (1 - t0)
        ztip = zc + h * 0.18
        ze = ztip - (ztip - ze) * math.sqrt(max(0.0, 1 - u * u))
        zs = ztip + (zs - ztip) * (1 - u ** 2.4)
        tk *= (1 - 0.55 * u)
    return ze, zs, tk

def groove_depth(t):
    return 0.0135 * smooth(0.02, 0.07, t) * (1 - smooth(0.66, 0.72, t))

F = [0.0, 0.07, 0.40, 0.66, 0.70, 0.725, 0.855, 0.88, 0.94, 1.0]
def xs(f, tk):
    if f <= 0.0: return 0.0
    if f <= 0.07: return tk * 0.12 * f / 0.07
    if f <= 0.66: return tk * (0.12 + (0.5 - 0.12) * (f - 0.07) / 0.59)
    if f < 1.0: return tk * (0.5 + (0.30 - 0.5) * (f - 0.66) / 0.34)
    return 0.0

def section(t):
    ze, zs, tk = blade_frame(t)
    y = Y0 - BL * t
    d = groove_depth(t)
    right = []
    for i, f in enumerate(F):
        x = xs(f, tk)
        if i in (5, 6): x = max(0.004, x - d)
        right.append((x, ze + (zs - ze) * f, f))
    ring = [Vector((x, y, z)) for x, z, f in right]
    par = [(t, f) for x, z, f in right]
    for x, z, f in right[-2:0:-1]:
        ring.append(Vector((-x, y, z))); par.append((t, f))
    return ring, par

def build_blade_mesh(mat):
    ts = []
    n = 64
    for i in range(n):
        t = (i / n)
        ts.append(t)
    # уплотнить у кончика
    ts = [t for t in ts if t < 0.86] + [0.86 + 0.14 * (k / 14) ** 0.8 for k in range(14)]
    rings, params = [], []
    for t in ts:
        r, p = section(t); rings.append(r); params.append(p)
    ze, zs, tk = blade_frame(1.0)
    tip = Vector((0, Y0 - BL, ze))
    rings.append([tip]); params.append([(1.0, 0.5)])
    o = loft("B_Blade", rings, C, mat, params=params, smooth_angle=28)
    POINTS["BladeTip"] = tuple(tip)
    return o

def build_glow_grooves(mat):
    objs = []
    for sgn in (1, -1):
        rings = []
        ts = [0.075 + (0.645 - 0.075) * k / 40 for k in range(41)]
        for t in ts:
            ze, zs, tk = blade_frame(t)
            y = Y0 - BL * t
            d = groove_depth(t)
            w = min(1.0, (t - 0.075) / 0.03, (0.645 - t) / 0.05)
            w = max(0.15, w)
            fa, fb = 0.79 - 0.05 * w, 0.79 + 0.05 * w
            xa = max(0.004, xs(fa, tk) - d) + 0.0015
            xb = max(0.004, xs(fb, tk) - d) + 0.0015
            za, zb = ze + (zs - ze) * fa, ze + (zs - ze) * fb
            th = 0.003
            ring = [Vector((sgn * xa, y, za)), Vector((sgn * xb, y, zb)), Vector((sgn * (xb - th), y, zb)), Vector((sgn * (xa - th), y, za))]
            rings.append(ring)
        objs.append(loft(f"G_Groove{sgn}", rings, C, mat, smooth_angle=None))
    return objs

def oval_ring(y, a, b, n=20, open_seam=False, z0=0.0, pinch=1.0):
    pts = []
    m = n + 1 if open_seam else n
    for k in range(m):
        th = 2 * math.pi * k / n
        # «суперэллипс» — плоские бока как у цуки
        s, c = math.sin(th), math.cos(th)
        ex = 2.6
        x = a * math.copysign(abs(s) ** (2 / ex), s)
        z = b * math.copysign(abs(c) ** (2 / ex), c)
        pts.append(Vector((x, y, z0 + z)))
    return pts

def build():
    clear_coll(C)
    m_blade = blade_material()
    m_dark = mat_metal("K_DarkSteel", "#22252d", rough=0.36, engrave=SRC + "/seigaiha.png", proj='XZ', escale=7.0)
    m_brass = mat_metal("K_Brass", "#b8964a", rough=0.30, scratch=False)
    m_wrap = wrap_material()
    m_glow = mat_glow("K_Glow")
    parts, glow = [], []

    parts.append(build_blade_mesh(m_blade))
    glow += build_glow_grooves(m_glow)

    # habaki (латунная муфта)
    hr = []
    for y, grow in ((Y0 + 0.002, 0.016), (Y0 - 0.10, 0.014), (Y0 - 0.125, 0.004)):
        t = 0.0
        ze, zs, tk = blade_frame(0.0)
        pts2 = [(0, ze - grow), (tk * 0.5 + grow, ze + (zs - ze) * 0.12), (tk * 0.5 + grow, ze + (zs - ze) * 0.88), (0, zs + grow * 0.8),
                (-(tk * 0.5 + grow), ze + (zs - ze) * 0.88), (-(tk * 0.5 + grow), ze + (zs - ze) * 0.12)]
        hr.append([Vector((x, y, z)) for x, z in pts2])
    habaki = loft("B_Habaki", hr, C, m_brass, smooth_angle=30)
    bevel(habaki, 0.005, 2, angle=40)
    parts.append(habaki)

    # цуба: «мокко» (4 лепестка), тёмная сталь + латунный кант
    def mokko(sc=1.0, n=64):
        pts = []
        for k in range(n):
            th = 2 * math.pi * k / n
            r = 0.200 * (1 + 0.085 * math.cos(4 * th) + 0.02 * math.cos(8 * th)) * sc
            pts.append((math.sin(th) * r * 0.92, math.cos(th) * r * 1.06 - 0.012))
        return pts
    tsuba = prism("B_Tsuba", mokko(1.0), 'Y', -0.045, -0.002, C, m_dark)
    bevel(tsuba, 0.006, 2)
    rim = prism("B_TsubaRim", mokko(1.045), 'Y', -0.036, -0.011, C, m_brass)
    bevel(rim, 0.004, 1)
    parts += [tsuba, rim]
    # полумесяц-неон на обеих сторонах цубы (мотив серии)
    cr = crescent(R=0.168, off=0.045, r2=0.150, n=28, rot=-math.pi / 2)
    cr = [(x, z - 0.012) for x, z in cr]
    glow.append(prism("G_TsubaBack", cr, 'Y', 0.0, 0.006, C, m_glow, smooth_angle=None))
    glow.append(prism("G_TsubaFront", cr, 'Y', -0.053, -0.043, C, m_glow, smooth_angle=None))

    # цука с обмоткой
    TL = 0.84
    rings, params = [], []
    nr = 24
    for i in range(nr + 1):
        y = TL * i / nr
        f = 1 - 0.06 * math.sin(math.pi * i / nr)
        rings.append(oval_ring(y, 0.060 * f, 0.080 * f, n=20, open_seam=True))
        params.append([(y / TL, k / 20) for k in range(21)])
    tsuka = loft("B_Tsuka", rings, C, m_wrap, closed=False, params=params, smooth_angle=60)
    parts.append(tsuka)
    # fuchi (латунный ворот у цубы)
    fu = loft("B_Fuchi", [oval_ring(-0.002, 0.069, 0.090), oval_ring(0.055, 0.067, 0.088), oval_ring(0.065, 0.062, 0.083)], C, m_brass)
    parts.append(fu)
    # kashira (навершие): тёмная сталь, купол
    kr = []
    for y, s in ((0.80, 1.03), (0.83, 1.10), (0.90, 1.10), (0.925, 0.98), (0.94, 0.78), (0.948, 0.45)):
        kr.append(oval_ring(y, 0.060 * s, 0.080 * s))
    kashira = loft("B_Kashira", kr, C, m_dark)
    parts.append(kashira)
    # латунное кольцо на навершии
    parts.append(loft("B_KashiraRing", [oval_ring(0.832, 0.071, 0.093), oval_ring(0.846, 0.073, 0.095), oval_ring(0.860, 0.071, 0.093)], C, m_brass))
    # неоновое кольцо
    glow.append(loft("G_KashiraRing", [oval_ring(0.882, 0.0675, 0.0895), oval_ring(0.888, 0.069, 0.091), oval_ring(0.894, 0.0675, 0.0895)], C, m_glow, smooth_angle=None))
    # менуки — латунные полумесяцы на боках обмотки
    mk = crescent(R=0.045, off=0.018, r2=0.040, n=14, rot=0.0)
    for sgn in (1, -1):
        pts = [(0.46 + x, z) for x, z in mk]
        o = prism(f"B_Menuki{sgn}", pts, 'X', sgn * 0.052, sgn * 0.068, C, m_brass)
        parts.append(o)

    # объединение
    body = join(parts, "Handle")
    g = join(glow, "Glow")
    g.data.materials.clear(); g.data.materials.append(m_glow)
    POINTS["Grip"] = GRIP
    ze, zs, tk = blade_frame(0.12); POINTS["TrailA"] = (0.0, Y0 - BL * 0.12, (ze + zs) / 2)
    ze, zs, tk = blade_frame(0.95); POINTS["TrailB"] = (0.0, Y0 - BL * 0.95, (ze + zs) / 2)
    POINTS["Pivot"] = (0.0, -0.62, 0.0)
    return body, g

def blade_material():
    m, nt, bs = mat_base("K_BladeSteel")
    uvm = nt.nodes.new('ShaderNodeUVMap'); uvm.uv_map = "Param"
    sep = nt.nodes.new('ShaderNodeSeparateXYZ'); nt.links.new(uvm.outputs[0], sep.inputs[0])
    u, v = sep.outputs[0], sep.outputs[1]
    def math_(op, a, b=None, val=None):
        n = nt.nodes.new('ShaderNodeMath'); n.operation = op
        if isinstance(a, float): n.inputs[0].default_value = a
        else: nt.links.new(a, n.inputs[0])
        if b is not None:
            if isinstance(b, float): n.inputs[1].default_value = b
            else: nt.links.new(b, n.inputs[1])
        return n.outputs[0]
    # граница хамона
    s1 = math_('SINE', math_('MULTIPLY', u, 62.0))
    nz = nt.nodes.new('ShaderNodeTexNoise'); nz.noise_dimensions = '1D'; nz.inputs['Scale'].default_value = 18.0; nz.inputs['Detail'].default_value = 3
    nt.links.new(u, nz.inputs['W'])
    hb = math_('ADD', math_('MULTIPLY', s1, 0.035), math_('ADD', math_('MULTIPLY', nz.outputs['Fac'], 0.09), 0.245))
    lo = math_('SUBTRACT', hb, 0.02); hi = math_('ADD', hb, 0.02)
    mr = nt.nodes.new('ShaderNodeMapRange'); nt.links.new(v, mr.inputs[0]); nt.links.new(lo, mr.inputs[1]); nt.links.new(hi, mr.inputs[2]); mr.inputs[3].default_value = 1.0; mr.inputs[4].default_value = 0.0
    edge = mr.outputs[0]
    # линия ниои (светлая кромка с циановым оттенком)
    dl = math_('ABSOLUTE', math_('SUBTRACT', v, hb))
    line = nt.nodes.new('ShaderNodeMapRange'); nt.links.new(dl, line.inputs[0]); line.inputs[1].default_value = 0.0; line.inputs[2].default_value = 0.014; line.inputs[3].default_value = 1.0; line.inputs[4].default_value = 0.0
    groove = math_('MULTIPLY', math_('GREATER_THAN', v, 0.715), math_('LESS_THAN', v, 0.865))
    mune = math_('GREATER_THAN', v, 0.885)
    c = _mixcol(nt, edge, srgb("#2b3039"), srgb("#c3ccd6"))
    c = _mixcol(nt, line.outputs[0], c, srgb("#bfefff"))
    c = _mixcol(nt, mune, c, srgb("#3b404a"))
    c = _mixcol(nt, groove, c, srgb("#0b0d11"))
    # руны у основания (золотая инкрустация)
    comb = nt.nodes.new('ShaderNodeCombineXYZ')
    nt.links.new(math_('DIVIDE', math_('SUBTRACT', u, 0.05), 0.24), comb.inputs[0])
    nt.links.new(math_('DIVIDE', math_('SUBTRACT', v, 0.405), 0.21), comb.inputs[1])
    rim = nt.nodes.new('ShaderNodeTexImage'); rim.image = _img(SRC + "/runes.png", True); rim.extension = 'CLIP'
    nt.links.new(comb.outputs[0], rim.inputs[0])
    rmask = rim.outputs['Color']
    c = _mixcol(nt, rmask, c, srgb("#c99a45"))
    nt.links.new(c, bs.inputs['Base Color'])
    r = math_('ADD', math_('MULTIPLY', edge, 0.05), 0.17)
    r = math_('ADD', r, math_('MULTIPLY', groove, 0.2))
    nt.links.new(r, bs.inputs['Roughness'])
    bs.inputs['Metallic'].default_value = 1.0
    h = math_('SUBTRACT', 1.0, math_('MULTIPLY', rmask, 1.0))
    h = math_('ADD', h, math_('MULTIPLY', line.outputs[0], 0.15))
    _bevel_bump(nt, bs, h, strength=0.6, dist=0.002, bevel_r=0.003)
    return m

def wrap_material():
    m, nt, bs = mat_base("K_Wrap")
    uvm = nt.nodes.new('ShaderNodeUVMap'); uvm.uv_map = "Param"
    mp = nt.nodes.new('ShaderNodeMapping'); mp.inputs['Scale'].default_value = (6.0, 1.0, 1.0)
    nt.links.new(uvm.outputs[0], mp.inputs[0])
    ic = nt.nodes.new('ShaderNodeTexImage'); ic.image = _img(SRC + "/ito_color.png")
    ih = nt.nodes.new('ShaderNodeTexImage'); ih.image = _img(SRC + "/ito_height.png", True)
    nt.links.new(mp.outputs[0], ic.inputs[0]); nt.links.new(mp.outputs[0], ih.inputs[0])
    nt.links.new(ic.outputs[0], bs.inputs['Base Color'])
    mr = _maprange(nt, ih.outputs[0], 0.0, 1.0, 0.62, 0.86)
    nt.links.new(mr, bs.inputs['Roughness'])
    bs.inputs['Metallic'].default_value = 0.0
    bs.inputs['Specular IOR Level'].default_value = 0.18
    _bevel_bump(nt, bs, ih.outputs[0], strength=1.0, dist=0.006, bevel_r=0.002)
    return m

def build_blade():
    body, g = build()
    return {"tris_body": tri_count(body), "tris_glow": tri_count(g), "points": POINTS}
