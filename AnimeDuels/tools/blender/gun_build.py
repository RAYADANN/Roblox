"""GunBase — аниме-револьвер серии Kageboshi. Blender 5.1.
Ствол в -Y, верх +Z. Точка хвата GRIP — центр рукояти.
"""
exec(open("C:/Projects/Roblox/AnimeDuels/tools/blender/weapons_common.py").read())
import math
from mathutils import Vector

C = "GunBase"
ZB = 0.52          # ось ствола
ZC = 0.425         # ось барабана
RC = 0.145
CY0, CY1 = -0.07, -0.37
POINTS = {}

def mirror_pair(name, pts, x0, x1, mat, smooth=35):
    return [prism(f"{name}R", pts, 'X', x0, x1, C, mat, smooth), prism(f"{name}L", pts, 'X', -x1, -x0, C, mat, smooth)]

def build():
    clear_coll(C)
    m_steel = mat_metal("R_Frame", "#23262e", rough=0.34, engrave=SRC + "/seigaiha.png", proj='YZ', escale=8.0)
    m_plain = mat_metal("R_Steel", "#262a33", rough=0.30)
    m_barrel = mat_metal("R_Barrel", "#22252d", rough=0.28, scratch=False, runes=(-0.60, -1.08, 0.535, 0.612))
    m_cyl = mat_metal("R_Cylinder", "#2c3039", rough=0.24)
    m_brass = mat_metal("K_Brass", "#b8964a", rough=0.30, scratch=False)
    m_lac = mat_metal("R_Lacquer", "#151a2a", rough=0.24, metal=0.0, engrave=SRC + "/seigaiha.png", proj='YZ', escale=5.0, inlay="#b8964a", scratch=False)
    m_bore = mat_plain("R_Bore", "#050506", rough=0.6)
    m_glow = mat_glow("K_Glow")
    P, G = [], []

    # рама с окном под барабан
    rear = [(-0.07, 0.66), (0.13, 0.66), (0.22, 0.60), (0.26, 0.52), (0.24, 0.40), (0.14, 0.30), (0.02, 0.265), (-0.07, 0.265)]
    o = prism("F_FrameRear", rear, 'X', -0.075, 0.075, C, m_steel); bevel(o, 0.012, 2); P.append(o)
    o = prism("F_TopStrap", [(-0.07, 0.585), (-0.38, 0.585), (-0.38, 0.66), (-0.07, 0.66)], 'X', -0.056, 0.056, C, m_plain); bevel(o, 0.010, 2); P.append(o)
    o = prism("F_BottomStrap", [(-0.07, 0.255), (-0.38, 0.27), (-0.38, 0.29), (-0.07, 0.29)], 'X', -0.056, 0.056, C, m_plain); bevel(o, 0.008, 1); P.append(o)
    front = [(-0.37, 0.66), (-0.43, 0.66), (-0.47, 0.62), (-0.47, 0.40), (-0.42, 0.33), (-0.37, 0.27)]
    o = prism("F_FrameFront", front, 'X', -0.072, 0.072, C, m_plain); bevel(o, 0.010, 2); P.append(o)
    # ствол-плита с подствольным приливом
    bar = [(-0.455, 0.625), (-1.17, 0.625), (-1.20, 0.60), (-1.20, 0.45), (-1.16, 0.415), (-0.455, 0.415)]
    o = prism("F_Barrel", bar, 'X', -0.058, 0.058, C, m_barrel); bevel(o, 0.022, 3); P.append(o)
    # вентилируемая планка
    o = prism("F_RibTop", [(-0.49, 0.640), (-1.16, 0.640), (-1.16, 0.658), (-0.49, 0.658)], 'X', -0.030, 0.030, C, m_plain); bevel(o, 0.004, 1); P.append(o)
    for k in range(9):
        y = -0.53 - k * 0.075
        P.append(prism(f"F_RibPost{k}", [(y, 0.62), (y - 0.03, 0.62), (y - 0.03, 0.642), (y, 0.642)], 'X', -0.022, 0.022, C, m_plain))
    # мушка и целик
    o = prism("F_FrontSight", [(-1.095, 0.655), (-1.17, 0.655), (-1.17, 0.725), (-1.125, 0.725)], 'X', -0.013, 0.013, C, m_plain); bevel(o, 0.003, 1); P.append(o)
    G.append(prism("G_Sight", [(-1.124, 0.692), (-1.129, 0.692), (-1.129, 0.716), (-1.124, 0.716)], 'X', -0.0135, 0.0135, C, m_glow, None))
    rs = [(-0.04, 0.66), (0.04, 0.66), (0.04, 0.698), (0.013, 0.698), (0.013, 0.676), (-0.013, 0.676), (-0.013, 0.698), (-0.04, 0.698)]
    o = prism("F_RearSight", rs, 'Y', 0.05, 0.115, C, m_plain); bevel(o, 0.003, 1); P.append(o)
    # дуло: срез, канал, неоновое кольцо
    P.append(cyl("F_Crown", 0.056, -1.195, -1.228, C, m_plain, seg=28, center=(0, ZB)))
    P.append(cyl("F_CrownLip", 0.056, -1.228, -1.236, C, m_plain, seg=28, center=(0, ZB), r1=0.050))
    P.append(cyl("F_Bore", 0.034, -1.20, -1.240, C, m_bore, seg=20, center=(0, ZB)))
    ring = []
    for y, r0, r1 in ((-1.236, 0.038, 0.047), (-1.243, 0.038, 0.047)):
        pass
    gr = []
    for (y, rr) in ((-1.2365, 0.0375), (-1.2425, 0.0400), (-1.2425, 0.0455), (-1.2365, 0.0475)):
        gr.append([Vector((math.sin(2 * math.pi * k / 28) * rr, y, ZB + math.cos(2 * math.pi * k / 28) * rr)) for k in range(28)])
    G.append(loft("G_Muzzle", gr + [gr[0]], C, m_glow, cap0=False, cap1=False, smooth_angle=None))
    # подствольные неоновые линии (с двух сторон)
    for sgn in (1, -1):
        pts = [(-0.56, 0.458), (-1.10, 0.458), (-1.12, 0.467), (-1.10, 0.476), (-0.56, 0.476), (-0.545, 0.467)]
        x0, x1 = (0.0555, 0.0605) if sgn > 0 else (-0.0605, -0.0555)
        G.append(prism(f"G_Lug{sgn}", pts, 'X', x0, x1, C, m_glow, None))

    # барабан: «цветок» с 6 долами
    NA = 48
    def cyl_ring(y, r, fd):
        pts = []
        for k in range(NA):
            th = 2 * math.pi * k / NA
            d = 0.0
            for f in range(6):
                c = math.radians(30 + 60 * f)
                a = (th - c + math.pi) % (2 * math.pi) - math.pi
                if abs(a) < math.radians(15):
                    d = max(d, math.cos(a / math.radians(15) * math.pi / 2))
            rr = r - 0.030 * fd * d
            pts.append(Vector((math.sin(th) * rr, y, ZC + math.cos(th) * rr)))
        return pts
    def fdepth(y):
        a = (CY0 - y) / (CY0 - CY1)  # 0..1
        def sm(e0, e1, x):
            t = max(0.0, min(1.0, (x - e0) / (e1 - e0))); return t * t * (3 - 2 * t)
        return sm(0.12, 0.24, a) * (1 - sm(0.80, 0.92, a))
    ys = [CY0, CY0 - 0.012] + [CY0 - (CY0 - CY1) * a for a in (0.08, 0.14, 0.20, 0.26, 0.40, 0.55, 0.70, 0.80, 0.86, 0.92)] + [CY1 + 0.012, CY1]
    rings = []
    for i, y in enumerate(ys):
        r = RC - (0.013 if i in (0, len(ys) - 1) else 0.0)
        rings.append(cyl_ring(y, r, fdepth(y)))
    P.append(loft("F_Cylinder", rings, C, m_cyl, smooth_angle=40))
    # неон в долах
    for f in range(6):
        c = math.radians(30 + 60 * f)
        rr = RC - 0.030 + 0.0025
        rings = []
        for y in [CY0 - (CY0 - CY1) * a for a in (0.25, 0.4, 0.55, 0.70, 0.79)]:
            ring = []
            for da, dr in ((-0.075, 0.0), (0.075, 0.0), (0.075, -0.004), (-0.075, -0.004)):
                th = c + da
                ring.append(Vector((math.sin(th) * (rr + dr), y, ZC + math.cos(th) * (rr + dr))))
            rings.append(ring)
        G.append(loft(f"G_Flute{f}", rings, C, m_glow, smooth_angle=None))
    # каморы спереди + ось
    for k in range(6):
        th = math.radians(60 * k)
        P.append(cyl(f"F_Chamber{k}", 0.031, CY1 + 0.004, CY1 - 0.003, C, m_bore, seg=12, center=(math.sin(th) * 0.092, ZC + math.cos(th) * 0.092)))
    P.append(cyl("F_Pin", 0.022, CY1, CY1 - 0.035, C, m_brass, seg=14, center=(0, ZC)))

    # курок
    hm = [(0.18, 0.50), (0.23, 0.60), (0.27, 0.665), (0.315, 0.69), (0.312, 0.655), (0.27, 0.59), (0.245, 0.49)]
    o = prism("F_Hammer", hm, 'X', -0.028, 0.028, C, m_plain); bevel(o, 0.006, 2); P.append(o)
    # спусковая скоба и крючок
    path = [Vector((0, y, z)) for y, z in ((-0.12, 0.285), (-0.135, 0.235), (-0.13, 0.18), (-0.105, 0.135), (-0.06, 0.112), (-0.005, 0.110), (0.045, 0.13), (0.08, 0.18), (0.10, 0.25), (0.11, 0.30))]
    P.append(sweep("F_Guard", path, 0.019, C, m_plain, seg=10))
    tpath = [Vector((0, y, z)) for y, z in ((-0.02, 0.28), (-0.04, 0.24), (-0.045, 0.20), (-0.035, 0.165), (-0.015, 0.15))]
    P.append(sweep("F_Trigger", tpath, 0.013, C, m_brass, seg=8))

    # рукоять
    grip = [(0.02, 0.28), (0.14, 0.30), (0.25, 0.42), (0.27, 0.30), (0.29, 0.10), (0.31, -0.10), (0.33, -0.26), (0.315, -0.335),
            (0.12, -0.355), (0.08, -0.30), (0.064, -0.18), (0.075, -0.07), (0.052, 0.02), (0.058, 0.12), (0.035, 0.21)]
    o = prism("F_Grip", grip, 'X', -0.072, 0.072, C, m_plain); bevel(o, 0.016, 2); P.append(o)
    panel = [(0.10, 0.22), (0.23, 0.31), (0.25, 0.10), (0.27, -0.10), (0.285, -0.24), (0.27, -0.29), (0.14, -0.30), (0.11, -0.25), (0.098, -0.15), (0.105, -0.06), (0.088, 0.03), (0.092, 0.13)]
    for o in mirror_pair("F_Panel", panel, 0.060, 0.086, m_lac):
        bevel(o, 0.008, 2); P.append(o)
    # латунные винты панелей
    for sgn in (1, -1):
        P.append(cyl(f"F_Screw{sgn}", 0.016, 0, 0, C, m_brass, seg=12, center=(0.185, 0.15), axis='X'))
        o = P[-1]
        for v in o.data.vertices:
            v.co.x = sgn * (0.086 + (0.006 if v.index >= 12 else 0.0))
    # неоновый полумесяц на панелях (мотив серии)
    cr = crescent(R=0.072, off=0.028, r2=0.062, n=22, rot=math.radians(200))
    cr = [(0.195 + a * 0.95, -0.065 + b) for a, b in cr]
    G.append(prism("G_PanelR", cr, 'X', 0.084, 0.090, C, m_glow, None))
    G.append(prism("G_PanelL", cr, 'X', -0.090, -0.084, C, m_glow, None))
    # затыльник + антабка
    o = prism("F_Butt", [(0.32, -0.325), (0.115, -0.348), (0.11, -0.385), (0.33, -0.36)], 'X', -0.076, 0.076, C, m_brass); bevel(o, 0.006, 1); P.append(o)
    ring = [Vector((0, 0.22 + 0.034 * math.cos(2 * math.pi * k / 16), -0.41 + 0.034 * math.sin(2 * math.pi * k / 16))) for k in range(17)]
    P.append(sweep("F_Lanyard", ring, 0.008, C, m_brass, seg=8))

    body = join(P, "Handle")
    g = join(G, "Glow"); g.data.materials.clear(); g.data.materials.append(m_glow)
    POINTS["Grip"] = (0.0, 0.19, -0.02)
    POINTS["Muzzle"] = (0.0, -1.245, ZB)
    POINTS["Pivot"] = (0.0, 0.19, -0.02)
    return body, g

def build_gun():
    body, g = build()
    return {"tris_body": tri_count(body), "tris_glow": tri_count(g), "points": POINTS}
