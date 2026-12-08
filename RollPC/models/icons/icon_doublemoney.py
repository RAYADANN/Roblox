# DoubleMoney gamepass icon: gold brick-coin pile, big voxel "x2" (geometry), floppy robot head peeking.
import sys, os, math, random; sys.path.insert(0, os.path.dirname(os.path.abspath(__file__))); import icolib as L
from mathutils import Vector
OUT = sys.argv[-1]
X2 = {'x': ["XX...XX", ".XX.XX.", "..XXX..", ".XX.XX.", "XX...XX"],
      '2': [".XXXX.", "XX..XX", "....XX", "..XXX.", ".XX...", "XX....", "XXXXXX"]}

def build():
    rnd = random.Random(7)
    gold = L.mat((1.0, 0.76, 0.1), 'Body', rough=0.3, metal=0.35)
    goldd = L.mat((0.86, 0.48, 0.03), 'Body', rough=0.35, metal=0.35, studs=False)
    goldh = L.mat((1.0, 0.93, 0.5), 'Glow', emit=1.4)
    # ---- coin pile: stacks + loose coins on a mound
    stacks = [(-1.5, 0.2, 5), (-0.6, -0.5, 7), (0.5, -0.6, 6), (1.4, 0.1, 8), (0.0, 0.5, 9), (-1.0, 0.8, 4), (1.1, 0.9, 5),
              (2.2, -0.5, 3), (-2.3, -0.4, 2)]
    for si, (x, y, n) in enumerate(stacks):
        for k in range(n):
            o = L.cyl(f's{si}_{k}', 0.48, 0.17, gold, verts=12, loc=(x + rnd.uniform(-0.05, 0.05), y + rnd.uniform(-0.05, 0.05), 0.09 + k * 0.18))
            o.rotation_euler.z = rnd.uniform(0, 1)
            r = L.cyl(f's{si}_{k}r', 0.36, 0.19, goldd, verts=12, loc=o.location); r.rotation_euler.z = o.rotation_euler.z
        top = L.box(f's{si}_t', -0.15, 0.15, -0.15, 0.15, 0, 0.06, goldh)
        top.location = (x, y, 0.09 + (n - 1) * 0.18 + 0.06); top.rotation_euler.z = 0.785
    for k in range(9):                                   # loose tilted coins in front
        a = -2.4 + k * 0.6
        L.brick_coin(f'lc{k}', (a, -1.3 + rnd.uniform(-0.25, 0.25), 0.35 + rnd.uniform(0, 0.2)),
                     (math.radians(rnd.uniform(40, 80)), math.radians(rnd.uniform(-25, 25)), math.radians(rnd.uniform(-30, 30))),
                     r=0.48, m_gold=gold, m_dark=goldd, m_hi=goldh)
    # ---- voxel "x2"
    g1 = L.mat((0.35, 1.0, 0.25), 'Body', rough=0.35)
    g2 = L.mat((0.04, 0.32, 0.08), 'Dark', rough=0.5)
    edge = L.mat((0.6, 1.0, 0.35), 'Glow', emit=4.0)
    v = 0.36; grp = L.bpy.data.objects.new('x2', None); L.bpy.context.scene.collection.objects.link(grp)
    x0 = 0.0
    for ch, gap in (('x', 0.0), ('2', 0.5)):
        rows = X2[ch]; H = len(rows)
        for r, row in enumerate(rows):
            for c, cc in enumerate(row):
                if cc != 'X': continue
                X = x0 + c * v; Z = (H - 1 - r) * v
                a = L.box(f'v{ch}{r}{c}', X, X + v, -v * 0.5, v * 0.5, Z, Z + v, g1); a.parent = grp
                b = L.box(f'o{ch}{r}{c}', X - 0.07, X + v + 0.07, v * 0.5 - 0.02, v * 0.5 + 0.26, Z - 0.07, Z + v + 0.07, g2); b.parent = grp
        x0 += len(rows[0]) * v + v * 0.8
    # neon strip under the digits
    grp.location = (-(x0 - v * 0.8) / 2 - 0.35, -0.7, 1.45)
    grp.rotation_euler = (math.radians(8), 0, math.radians(14))
    # ---- floppy robot head peeking from behind the pile (left)
    head = L.load_blend(f'{L.UP}/themes/out/floppy/theme_floppy.blend', f'{L.UP}/themes/out/floppy/parts.json', prefix='cpu_')
    hg = L.group(head, 'head')
    hg.location = (2.55, 0.05, 0.55); hg.rotation_euler = (math.radians(4), math.radians(-16), math.radians(22))
    hg.scale = (1.25, 1.25, 1.25)
    L.rig_lights((0, 0, 1.8), rim_col=(0.5, 1.0, 0.5), rim2_col=(1.0, 0.8, 0.35), s=1.4)
    L.camera((0, 0, 1.8), 20, 14, 30, lens=55)
    L.fit(1.04)
L.run(build, 'doublemoney', OUT)
