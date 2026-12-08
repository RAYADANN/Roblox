# Weekly-shop boards (WeeklyAurora / WeeklyCandy / WeeklyTiger) in Blender 5.x. Reuses the v4 builder with boardsW_spec.
#   ROOT=r"C:\Projects\Roblox\Snowboard"; exec(open(ROOT+r"\tools\blender\boardsW_build.py").read()); build_all(); export_all(); save_blend()
# Textures first (VM): python3 tools/blender/boardsW_textures.py assets/models/boardsW
import bpy, math, os, sys, importlib
from mathutils import Vector

ROOT = globals().get("ROOT", r"C:\Projects\Roblox\Snowboard")
TOOLS = os.path.join(ROOT, "tools", "blender")
if TOOLS not in sys.path: sys.path.insert(0, TOOLS)
import boardsW_spec as SW; importlib.reload(SW)
G4 = {"ROOT": ROOT, "__name__": "b4x"}
exec(open(os.path.join(TOOLS, "boards4_build.py")).read(), G4)
OUTW = os.path.join(ROOT, "assets", "models", "boardsW")
SHOTSW = os.path.join(ROOT, "docs", "reports", "shots", "boardsW")
BB, B3 = G4["BB"], G4["B3"]
BB["S"] = SW; BB["OUT"] = OUTW; BB["SHOTS"] = SHOTSW; B3["S3"] = SW
G4["S4"] = SW; G4["OUT4"] = OUTW; G4["SHOTS4"] = SHOTSW
MB, TOPZ, sweep, plate, prism, sphere, ring = BB["MB"], BB["TOPZ"], B3["sweep"], B3["plate"], B3["prism"], G4["sphere"], G4["ring"]


def uvsw(sw): return SW.swatch_uv(SW.SW[sw])


def mint_disc(mb, cx, cy, cz, r, h, n, side):
    """flat cylinder whose top face samples the top texture at (cx, cy) (peppermint swirl painted there)"""
    top, bot = [], []
    for k in range(n):
        a = 2 * math.pi * k / n; x, y = cx + r * math.cos(a), cy + r * math.sin(a)
        top.append((mb.vert((x, y, cz + h / 2)), SW.top_uv(x, y))); bot.append(mb.vert((x, y, cz - h / 2)))
    mb.face([t[0] for t in top], [t[1] for t in top])
    u = uvsw(side)
    mb.face(list(reversed(bot)), [u] * n)
    for k in range(n):
        j = (k + 1) % n; mb.face([bot[k], bot[j], top[j][0], top[k][0]], [u] * 4)


def snowflake(mb, c, R, sw):
    c = Vector(c)
    for k in range(6):
        a = math.pi / 6 + k * math.pi / 3; d = Vector((math.cos(a), math.sin(a), 0))
        sweep(mb, [c, c + d * R * 0.6, c + d * R], [0.032, 0.026, 0.0], 6, sw)
        for f in (0.45, 0.68):
            p = c + d * R * f
            for da in (-0.75, 0.75):
                e = Vector((math.cos(a + da), math.sin(a + da), 0))
                sweep(mb, [p, p + e * R * 0.30], [0.018, 0.0], 5, sw)
    sweep(mb, [c - Vector((0, 0, 0.03)), c + Vector((0, 0, 0.03))], [0.07, 0.07], 6, sw)


def extras(bid, mb, nb, nb2, anim, f):
    z = lambda y: f(y) + TOPZ
    if bid == "WeeklyAurora":
        for sd in (-1, 1):  # upright aurora curtains behind the back foot (Neon -> HueCycle)
            for x0, y0, y1, sc in ((0.50, -1.50, -2.50, 1.0), (0.30, -1.62, -2.32, 0.70)):
                us = [y0 + (y1 - y0) * i / 16 for i in range(17)]
                poly = [(u, 0.0) for u in us] + [(u, SW.curtain_h(u, sd) * sc) for u in reversed(us)]
                plate(nb, poly, lambda u, v, d, x0=x0, sd=sd: (sd * x0 + d + sd * v * 0.10, u, z(u) - 0.01 + v), 0.022, "x4")
        for sd in (-1, 1):  # ice-crystal clusters on the nose barbs
            bx, by = sd * 0.74, 2.02
            for ax, h, r in (((sd * 0.45, 0.15, 0.88), 0.34, 0.055), ((sd * 0.75, -0.25, 0.60), 0.24, 0.045), ((sd * 0.05, 0.40, 0.90), 0.22, 0.04)):
                prism(mb, (bx, by, z(by) - 0.02), ax, r, h, 6, "x4", tip=0.35)
        snowflake(anim["Anim1"], (0, 2.42, z(2.42) + 0.50), 0.30, "x1")
        sweep(mb, [(0, 2.42, z(2.42) - 0.01), (0, 2.42, z(2.42) + 0.08)], [0.05, 0.035], 8, "x2")  # little ice pedestal
    elif bid == "WeeklyCandy":
        for k, (cx, cy, r) in SW.MINTS.items():
            zc = z(cy) + 0.11
            mint_disc(anim[k], cx, cy, zc, r, 0.06, 32, "x6" if False else "bhigh")
            sweep(mb, [(cx, cy, z(cy) - 0.01), (cx, cy, zc - 0.03)], [0.06, 0.05], 8, "x5")  # stick stub
        for i, y in enumerate((-0.48, 0.0, 0.48)):  # gumdrops on the rails
            for sd in (-1, 1):
                sw = ("x1", "x2", "x3", "x6")[(i + (sd > 0) * 2) % 4]
                sphere(mb, (sd * 0.55, y, z(y) + 0.01), 0.085, sw, 10, 0.85)
        for sg in (-1, 1):  # wrapper: twist knot + pleat ridges
            yk = sg * 2.28
            sweep(mb, [(-0.44, yk, z(yk) + 0.0), (0, yk, z(yk) + 0.05), (0.44, yk, z(yk) + 0.0)], [0.05, 0.075, 0.05], 8, "x4")
            for x in (-0.62, -0.34, 0.0, 0.34, 0.62):
                y1 = sg * 2.88
                sweep(mb, [(x * 0.35, sg * 2.36, z(sg * 2.36) + 0.01), (x, y1, z(y1) + 0.01)], [0.022, 0.012], 5, "x5")
    elif bid == "WeeklyTiger":
        blk = "x4"
        for sd in (-1, 1):  # ears: raised, tilted outward; pink inner
            ear = [(sd * 0.62, 1.84), (sd * 0.90, 2.27), (sd * 0.60, 2.30)]
            lift = lambda u, v: z(v) + 0.02 + max(0.0, abs(u) - 0.58) * 0.75
            plate(mb, ear, lambda u, v, d: (u, v, lift(u, v) + d), 0.05, blk)
            inner = [(sd * 0.66, 1.98), (sd * 0.82, 2.22), (sd * 0.65, 2.24)]
            plate(mb, inner, lambda u, v, d: (u, v, lift(u, v) + 0.035 + d), 0.02, "x3")
            sphere(nb2, (sd * 0.26, 2.22, z(2.22) + 0.02), 0.085, "x2", 10, 0.45)  # glowing eyes
            sweep(mb, [(sd * 0.10, 2.36, z(2.36) + 0.0), (sd * 0.26, 2.37, z(2.37) + 0.05), (sd * 0.42, 2.31, z(2.31) + 0.0)], [0.025, 0.035, 0.02], 6, blk)  # brow
            for i, y in enumerate((-1.62, -1.90, -2.18)):  # claws out of the rail, hooked back
                y0 = y; zb = z(y0) + 0.03; pts, rad = [], []
                for j in range(9):
                    t = j / 8
                    pts.append((sd * (0.58 + 0.44 * t), y0 + 0.06 * t - 0.26 * t * t, zb + 0.10 * math.sin(math.pi * t * 0.8)))
                    rad.append(0.075 * (1 - t) ** 0.9 + 0.002)
                sweep(mb, pts, rad, 8, "x6", squash=0.75)
                sweep(mb, [(sd * 0.50, y0, zb - 0.01), (sd * 0.62, y0, zb)], [0.07, 0.08], 8, blk, cap1=False)  # knuckle
        sphere(mb, (0, 2.74, z(2.74) + 0.02), 0.065, "x3", 10, 0.6)  # nose
        for sd in (-1, 1):  # fangs under the nose tip
            prism(mb, (sd * 0.10, 2.88, z(2.88) - 0.06), (0, 0.35, -1.0), 0.035, 0.14, 6, "x6", tip=0.8)
        for pts, w in SW.slashes(): BB["ribbon"](nb, pts, w, False, f, h=0.014)


G4["extras"] = extras
_build_board_v4 = G4["build_board"]


def build_board(bid):
    r = _build_board_v4(bid)
    root = bpy.data.objects[bid]
    for o in root.children:
        o["sb_weekly"] = 1
    return r


def build_all():
    for o in list(bpy.data.objects):
        if o.get("sb_board"): bpy.data.objects.remove(o, do_unlink=True)
    for c in list(bpy.data.collections):
        if c.name.startswith("Board_"): bpy.data.collections.remove(c)
    for m in list(bpy.data.meshes):
        if m.users == 0: bpy.data.meshes.remove(m)
    return [build_board(b["Id"]) for b in SW.BOARDS]


def export_all():
    os.makedirs(OUTW, exist_ok=True)
    return {b["Id"]: G4["export_board"](b["Id"]) for b in SW.BOARDS}


def save_blend():
    bpy.ops.wm.save_as_mainfile(filepath=os.path.join(OUTW, "boardsW.blend"))


setup_showcase = G4["setup_showcase"]; render_v4 = G4["render_v4"]
