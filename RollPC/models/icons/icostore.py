# Store icons for all monetization items (Make a Robot). Same look as icons_trial (icolib + post_store).
# usage: python3 icostore.py OUTDIR key [key ...]   (Blender bpy module, Eevee). Env ROLLPC_MODELS = models folder.
import sys, os, math, random
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__))); import icolib as L
from mathutils import Vector, Euler
bpy = L.bpy
CB = f'{L.UP}/cores_top/out/top'

# ---------------------------------------------------------------- materials
def M():
    return dict(
        gold=L.mat((1.0, 0.76, 0.1), 'Body', rough=0.3, metal=0.35),
        goldd=L.mat((0.86, 0.48, 0.03), 'Body', rough=0.35, metal=0.35, studs=False),
        goldh=L.mat((1.0, 0.93, 0.5), 'Glow', emit=1.4),
        dark=L.mat((0.12, 0.13, 0.17), 'Dark'),
        dk2=L.mat((0.2, 0.18, 0.3), 'Body'),
    )

def link(o, parent):
    o.parent = parent; return o

def empty(name, loc=(0, 0, 0)):
    e = bpy.data.objects.new(name, None); bpy.context.scene.collection.objects.link(e); e.location = loc; return e

# ---------------------------------------------------------------- generic geometry
def glyph(name, rows, v, mf, mb=None, depth=1.0, back=0.26, pad=0.07):
    """Voxel glyph in local XZ (front faces -Y), centred on origin. Returns empty."""
    g = empty(name); H = len(rows); Wd = max(len(r) for r in rows)
    ox, oz = -Wd * v / 2, -H * v / 2
    for r, row in enumerate(rows):
        for c, cc in enumerate(row):
            if cc not in 'X#': continue
            X = ox + c * v; Z = oz + (H - 1 - r) * v
            link(L.box(f'{name}v{r}_{c}', X, X + v, -v * 0.5 * depth, v * 0.5 * depth, Z, Z + v, mf), g)
            if mb is not None:
                link(L.box(f'{name}o{r}_{c}', X - pad, X + v + pad, v * 0.5 * depth - 0.02, v * 0.5 * depth + back, Z - pad, Z + v + pad, mb), g)
    return g

def raster(fn, n, m=None):
    """rows from implicit fn(x,y) on [-1,1]^2 grid n x m."""
    m = m or n
    return [''.join('X' if fn(-1 + (c + 0.5) * 2 / m, 1 - (r + 0.5) * 2 / n) else '.' for c in range(m)) for r in range(n)]

def place(o, loc=(0, 0, 0), rot=(0, 0, 0), s=1.0):
    o.location = loc; o.rotation_euler = [math.radians(a) for a in rot]; o.scale = (s, s, s) if not isinstance(s, tuple) else s
    return o

def sparkle(name, loc, size, m):
    e = empty(name, loc)
    link(L.box(name + 'a', -size, size, -0.035, 0.035, -0.07, 0.07, m), e)
    link(L.box(name + 'b', -0.07, 0.07, -0.035, 0.035, -size, size, m), e)
    c = link(L.box(name + 'c', -0.12, 0.12, -0.05, 0.05, -0.12, 0.12, m), e); c.rotation_euler.y = 0.785
    return e

def sparkles(pts, cols=((1.0, 0.85, 0.2), (0.45, 0.8, 1.0), (1.0, 0.3, 0.75))):
    for i, (x, y, z, s, k) in enumerate(pts):
        sparkle(f'sp{i}', (x, y, z), s, L.mat(cols[k % len(cols)], 'Glow', emit=4.5))

def robot(theme, prefixes=None, glow_emit=3.0):
    objs = L.load_blend(f'{L.UP}/themes/out/{theme}/theme_{theme}.blend', f'{L.UP}/themes/out/{theme}/parts.json', emit=glow_emit)
    if prefixes:
        keep = [o for o in objs if any(o.name.startswith(p) for p in prefixes)]
        for o in objs:
            if o not in keep: bpy.data.objects.remove(o, do_unlink=True)
        objs = keep
    return objs

def core(nm, emit=4.0):
    objs = L.load_blend(f'{CB}/cores_top_v2.blend', f'{CB}/parts.json', prefix=f'case_{nm}_', glow_kinds=('Glow', 'Eyes'), emit=emit)
    return L.group(objs, nm)

def coin(name, loc, rot, r=0.5, mm=None):
    mm = mm or M()
    return L.brick_coin(name, loc, [math.radians(a) for a in rot], r=r, m_gold=mm['gold'], m_dark=mm['goldd'], m_hi=mm['goldh'])

def coin_stack(name, x, y, n, mm, rnd, r=0.48):
    for k in range(n):
        o = L.cyl(f'{name}_{k}', r, 0.17, mm['gold'], verts=12, loc=(x + rnd.uniform(-0.05, 0.05), y + rnd.uniform(-0.05, 0.05), 0.09 + k * 0.18))
        o.rotation_euler.z = rnd.uniform(0, 1)
        q = L.cyl(f'{name}_{k}r', r * 0.75, 0.19, mm['goldd'], verts=12, loc=o.location); q.rotation_euler.z = o.rotation_euler.z
    t = L.box(f'{name}_t', -0.15, 0.15, -0.15, 0.15, 0, 0.06, mm['goldh'])
    t.location = (x, y, 0.09 + (n - 1) * 0.18 + 0.06); t.rotation_euler.z = 0.785

def cash_brick(name, loc, rotz, s=1.0):
    """green bill stack brick with a gold band."""
    gr = L.mat((0.3, 0.85, 0.35), 'Body', rough=0.45); grd = L.mat((0.08, 0.45, 0.14), 'Body', studs=False)
    band = L.mat((1.0, 0.8, 0.2), 'Body', rough=0.3, metal=0.3, studs=False)
    e = empty(name, loc)
    link(L.box(name + 'b', -0.75 * s, 0.75 * s, -0.4 * s, 0.4 * s, 0, 0.42 * s, gr, 0.02), e)
    link(L.box(name + 'e', -0.77 * s, 0.77 * s, -0.42 * s, 0.42 * s, 0.12 * s, 0.17 * s, grd), e)
    link(L.box(name + 'g', -0.17 * s, 0.17 * s, -0.43 * s, 0.43 * s, -0.01, 0.44 * s, band), e)
    e.rotation_euler.z = math.radians(rotz); return e

X2 = {'x': ["XX...XX", ".XX.XX.", "..XXX..", ".XX.XX.", "XX...XX"],
      '2': [".XXXX.", "XX..XX", "....XX", "..XXX.", ".XX...", "XX....", "XXXXXX"]}

def x2_glyph(name, v=0.36, col=(0.35, 1.0, 0.25), dcol=(0.04, 0.32, 0.08)):
    g1 = L.mat(col, 'Body', rough=0.35); g2 = L.mat(dcol, 'Dark', rough=0.5)
    rows = [a + '...' + b for a, b in zip(['.' * 7, '.' * 7] + X2['x'], X2['2'])]
    return glyph(name, rows, v, g1, g2)

def chevrons(name, n=2, s=1.0, col=(1.0, 0.85, 0.15), dcol=(0.55, 0.3, 0.02)):
    """fast-forward >> as voxel glyph"""
    rows = ["XX.....XX.....", ".XX.....XX....", "..XX.....XX...", "...XX.....XX..", "....XX.....XX.",
            "...XX.....XX..", "..XX.....XX...", ".XX.....XX....", "XX.....XX....."]
    if n == 1: rows = [r[:7] for r in rows]
    return glyph(name, rows, 0.3 * s, L.mat(col, 'Glow', emit=2.2), L.mat(dcol, 'Dark'))

def plus_glyph(name, v=0.4, col=(0.35, 1.0, 0.3), dcol=(0.04, 0.3, 0.08)):
    rows = ["..XX..", "..XX..", "XXXXXX", "XXXXXX", "..XX..", "..XX.."]
    return glyph(name, rows, v, L.mat(col, 'Body', rough=0.35), L.mat(dcol, 'Dark'))

def magnet(name='magnet'):
    red = L.mat((0.92, 0.10, 0.12), 'Body', rough=0.45); redd = L.mat((0.55, 0.04, 0.06), 'Dark', rough=0.5)
    steel = L.mat((0.92, 0.94, 0.98), 'Body', rough=0.25, metal=0.6, studs=False); tipg = L.mat((0.45, 0.95, 1.0), 'Glow', emit=6.0)
    mg = empty(name); T, W, D = 0.78, 1.45, 0.48
    for p in [L.box(name + 'br', -0.1, T, -D, D, -W, W, red, 0.03), L.box(name + 'pt', T, 2.05, -D, D, W - T, W, red, 0.03),
              L.box(name + 'pb', T, 2.05, -D, D, -W, -W + T, red, 0.03),
              L.box(name + 'tt', 2.05, 2.75, -D - 0.04, D + 0.04, W - T - 0.04, W + 0.04, steel, 0.04),
              L.box(name + 'tb', 2.05, 2.75, -D - 0.04, D + 0.04, -W - 0.04, -W + T + 0.04, steel, 0.04),
              L.box(name + 'gt', 2.75, 2.85, -D + 0.1, D - 0.1, W - T + 0.1, W - 0.1, tipg),
              L.box(name + 'gb', 2.75, 2.85, -D + 0.1, D - 0.1, -W + 0.1, -W + T - 0.1, tipg),
              L.box(name + 'bd', 0.3, 0.42, -D - 0.03, D + 0.03, -W + 0.05, W - 0.05, redd)]:
        link(p, mg)
    return mg

def turbo_kit(name, loc, rot=(0, 0, 0), s=1.0):
    """Turbo Kit: chunky nitro tank (red-orange), glowing band, flame emblem on the front, nozzle on top."""
    org = L.mat((1.0, 0.5, 0.05), 'Glow', emit=4.0); dk = L.mat((0.16, 0.16, 0.22), 'Dark')
    body = L.mat((0.95, 0.22, 0.12), 'Body', rough=0.4); fl = L.mat((1.0, 0.88, 0.25), 'Glow', emit=4.0)
    steel = L.mat((0.85, 0.88, 0.95), 'Body', rough=0.25, metal=0.6, studs=False)
    e = empty(name)
    link(L.box(name + 'b', -0.6, 0.6, -0.6, 0.6, 0.0, 1.9, body, 0.04), e)
    link(L.box(name + 'c0', -0.66, 0.66, -0.66, 0.66, -0.1, 0.2, dk, 0.03), e)
    link(L.box(name + 'c1', -0.66, 0.66, -0.66, 0.66, 1.75, 2.05, dk, 0.03), e)
    link(L.box(name + 'bd', -0.63, 0.63, -0.63, 0.63, 0.32, 0.45, org), e)
    link(L.box(name + 'nz', -0.22, 0.22, -0.22, 0.22, 2.0, 2.4, steel, 0.02), e)
    link(L.box(name + 'nz2', -0.32, 0.32, -0.32, 0.32, 2.35, 2.5, dk, 0.02), e)
    fg = glyph(name + 'f', ["..X..", ".XX..", ".XXX.", "XXXXX", "XXXXX", ".XXX."], 0.17, fl, None, depth=0.6)
    fg.parent = e; fg.location = (0, -0.62, 1.12)
    e.location = loc; e.rotation_euler = [math.radians(a) for a in rot]; e.scale = (s, s, s)
    return e

def potion(name, loc, rot=(0, 0, 0), s=1.0, liquid=(0.3, 1.0, 0.3), emblem='coin'):
    """Brick potion bottle: glass shoulders, glowing liquid, cork, emblem on the front."""
    liq = L.mat(liquid, 'Glow', emit=2.2); liqd = L.mat(tuple(c * 0.45 for c in liquid), 'Body', studs=False)
    glass = L.mat((0.75, 0.92, 1.0), 'Body', rough=0.15, metal=0.1, studs=False)
    cork = L.mat((0.6, 0.36, 0.16), 'Body', rough=0.7); dk = L.mat((0.1, 0.12, 0.18), 'Dark')
    e = empty(name)
    link(L.box(name + 'base', -0.95, 0.95, -0.95, 0.95, 0.0, 0.18, dk, 0.03), e)
    link(L.box(name + 'liq', -0.85, 0.85, -0.85, 0.85, 0.15, 1.55, liq, 0.03), e)
    for sx in (-1, 1):   # glass edge pillars
        for sy in (-1, 1):
            link(L.box(name + f'p{sx}{sy}', sx * 0.95 - 0.12, sx * 0.95 + 0.12, sy * 0.95 - 0.12, sy * 0.95 + 0.12, 0.1, 1.95, glass), e)
    link(L.box(name + 'sh', -0.95, 0.95, -0.95, 0.95, 1.55, 1.95, glass, 0.03), e)
    link(L.box(name + 'nk', -0.42, 0.42, -0.42, 0.42, 1.95, 2.5, glass, 0.02), e)
    link(L.box(name + 'ck', -0.5, 0.5, -0.5, 0.5, 2.45, 2.95, cork, 0.04), e)
    link(L.box(name + 'hl', -0.7, -0.5, -0.99, -0.93, 0.35, 1.4, L.mat((1, 1, 1), 'Glow', emit=1.5)), e)   # highlight strip
    for k, (x, z, r) in enumerate([(0.4, 1.25, 0.12), (-0.25, 0.9, 0.09), (0.55, 0.55, 0.08)]):            # bubbles
        link(L.box(name + f'bb{k}', x - r, x + r, -0.98, -0.86, z - r, z + r, L.mat((1, 1, 1), 'Glow', emit=2.5)), e)
    if emblem == 'coin':
        c = coin(name + 'em', (0.1, -1.05, 0.85), (90, 0, 0), r=0.5); c.parent = e
    elif emblem == 'clover':
        g = clover(name + 'em', v=0.11); g.parent = e; g.location = (0.1, -1.0, 0.85)
    e.location = loc; e.rotation_euler = [math.radians(a) for a in rot]; e.scale = (s, s, s)
    return e

def clover(name, v=0.22):
    def f(x, y):
        if abs(abs(x) - abs(y)) < 0.1 and x * x + y * y > 0.03: return False   # gaps between leaves
        for cx, cy in ((0, 0.5), (0, -0.5), (0.5, 0), (-0.5, 0)):
            if (x - cx) ** 2 + (y - cy) ** 2 < 0.44 ** 2:
                if cx == 0 and abs(x) < 0.07 and abs(y) > 0.62: return False   # heart notch
                if cy == 0 and abs(y) < 0.07 and abs(x) > 0.62: return False
                return True
        return False
    rows = raster(f, 17)
    g = glyph(name, rows, v, L.mat((0.25, 0.95, 0.35), 'Body', rough=0.35), L.mat((0.03, 0.3, 0.1), 'Dark'))
    st = glyph(name + 's', ["X.", "XX", ".X", ".X"], v, L.mat((0.2, 0.7, 0.25), 'Body'), L.mat((0.03, 0.3, 0.1), 'Dark'))
    st.parent = g; st.location = (v * 1.0, 0, -v * 8.5)
    link(L.box(name + 'ctr', -v * 0.6, v * 0.6, -v * 0.62, -v * 0.5, -v * 0.6, v * 0.6, L.mat((0.85, 1.0, 0.5), 'Glow', emit=2.5)), g)
    return g

def crown(name, s=1.0):
    """3D brick crown: square band, 3 points per side, gems."""
    gold = L.mat((1.0, 0.78, 0.12), 'Body', rough=0.28, metal=0.45); goldd = L.mat((0.8, 0.45, 0.03), 'Body', rough=0.3, metal=0.4, studs=False)
    gems = [L.mat((1.0, 0.1, 0.25), 'Glow', emit=3.5), L.mat((0.2, 0.6, 1.0), 'Glow', emit=3.5), L.mat((0.3, 1.0, 0.4), 'Glow', emit=3.5)]
    e = empty(name); R, T = 1.5, 0.32
    for k in range(4):
        side = empty(name + f's{k}'); side.parent = e
        link(L.box(name + f'b{k}', -R, R, -R, -R + T, 0, 0.75, gold, 0.03), side)
        link(L.box(name + f'r{k}', -R - 0.05, R + 0.05, -R - 0.06, -R + T + 0.06, 0.0, 0.16, goldd, 0.02), side)
        for j, x in enumerate((-1.1, 0.0, 1.1)):
            hgt = 1.75 if j == 1 else 1.35; w = 0.4 if j == 1 else 0.34
            for q in range(3):   # tapering spike
                z0 = 0.7 + (hgt - 0.7) * q / 3; z1 = 0.7 + (hgt - 0.7) * (q + 1) / 3; ww = w * (1 - 0.3 * q)
                link(L.box(name + f'p{k}{j}{q}', x - ww, x + ww, -R, -R + T, z0, z1 + 0.02, gold, 0.03), side)
            ball = link(L.box(name + f't{k}{j}', x - 0.16, x + 0.16, -R - 0.02, -R + T + 0.02, hgt, hgt + 0.3, gems[(j + k + 1) % 3]), side)
            gb = link(L.box(name + f'tg{k}{j}', -0.13, 0.13, -R - 0.08, -R + 0.05, -0.13, 0.13, gems[(j + k) % 3]), side)
            gb.location = (x, 0, hgt + 0.45 if False else 0.42); gb.rotation_euler.y = 0.785
        side.rotation_euler.z = math.radians(90 * k)
    link(L.box(name + 'in', -R + T, R - T, -R + T, R - T, 0, 0.5, L.mat((0.55, 0.05, 0.12), 'Body')), e)
    e.scale = (s, s, s); return e

def moon(name, v=0.2):
    rows = raster(lambda x, y: x * x + y * y < 0.95 ** 2 and (x - 0.42) ** 2 + (y - 0.25) ** 2 > 0.72 ** 2, 16)
    return glyph(name, rows, v, L.mat((1.0, 0.86, 0.35), 'Body', rough=0.35), L.mat((0.25, 0.2, 0.55), 'Dark'))

def star_glyph(name, v=0.12, col=(1.0, 0.95, 0.6)):
    rows = ["..X..", "..X..", "XXXXX", ".XXX.", ".X.X."]
    return glyph(name, rows, v, L.mat(col, 'Glow', emit=4.0), None)

def arrow_ring(name, R=2.4, col=(0.3, 1.0, 0.6), dcol=(0.03, 0.35, 0.18), th=0.36):
    """two curved brick arrows chasing each other (auto / loop symbol) in XZ plane."""
    mf = L.mat(col, 'Glow', emit=2.0); mb = L.mat(dcol, 'Dark')
    e = empty(name)
    for half in (0, 1):
        a0 = math.radians(20 + 180 * half); n = 11
        for j in range(n):
            a = a0 + math.radians(130) * j / (n - 1)
            b = link(L.box(f'{name}{half}_{j}', -0.2, 0.2, -th / 2, th / 2, -th / 2, th / 2, mf, 0.02), e)
            b.location = (R * math.cos(a), 0, R * math.sin(a)); b.rotation_euler.y = -a
            k = link(L.box(f'{name}{half}_{j}k', -0.26, 0.26, th / 2 - 0.02, th / 2 + 0.2, -th / 2 - 0.07, th / 2 + 0.07, mb), e)
            k.location = b.location; k.rotation_euler.y = -a
        # arrow head at end of arc
        a = a0 + math.radians(140)
        head = glyph(f'{name}h{half}', ["X....", "XXX..", "XXXXX", "XXX..", "X...."], 0.2, mf, mb, depth=1.8)
        head.parent = e; head.location = (R * math.cos(a), 0, R * math.sin(a))
        head.rotation_euler.y = -(a + math.pi / 2)
    return e

def gift_box(name='gift'):
    red = L.mat((0.95, 0.15, 0.25), 'Body', rough=0.4); redd = L.mat((0.6, 0.05, 0.14), 'Body', studs=False)
    rib = L.mat((1.0, 0.82, 0.2), 'Body', rough=0.3, metal=0.35, studs=False); ribg = L.mat((1.0, 0.9, 0.4), 'Glow', emit=1.6)
    e = empty(name)
    link(L.box(name + 'b', -1.0, 1.0, -1.0, 1.0, 0, 1.6, red, 0.03), e)
    link(L.box(name + 'l', -1.12, 1.12, -1.12, 1.12, 1.5, 1.95, redd, 0.03), e)
    link(L.box(name + 'lt', -1.08, 1.08, -1.08, 1.08, 1.9, 1.98, red), e)
    link(L.box(name + 'r1', -0.24, 0.24, -1.15, 1.15, -0.01, 2.02, rib, 0.02), e)
    link(L.box(name + 'r2', -1.15, 1.15, -0.24, 0.24, -0.01, 2.02, rib, 0.02), e)
    link(L.box(name + 'r1g', -0.08, 0.08, -1.17, 1.17, 0.05, 2.03, ribg), e)
    for k, a in enumerate((35, 145)):   # bow loops
        lp = empty(name + f'bow{k}'); lp.parent = e
        link(L.box(name + f'bl{k}a', 0.0, 0.85, -0.18, 0.18, 0.0, 0.2, rib, 0.02), lp)
        link(L.box(name + f'bl{k}b', 0.65, 0.95, -0.18, 0.18, 0.0, 0.75, rib, 0.02), lp)
        link(L.box(name + f'bl{k}c', 0.15, 0.95, -0.18, 0.18, 0.6, 0.8, rib, 0.02), lp)
        lp.location = (0, 0, 2.0); lp.rotation_euler = (0, math.radians(-25), math.radians(a))
    link(L.box(name + 'kn', -0.26, 0.26, -0.26, 0.26, 1.95, 2.4, rib, 0.03), e)
    for k, a in enumerate((-60, 240)):   # tails
        t = link(L.box(name + f'tl{k}', 0, 0.8, -0.13, 0.13, -0.05, 0.08, rib), e)
        t.location = (0, 0, 2.0); t.rotation_euler = (0, math.radians(-12), math.radians(a))
    return e

def lucky_block(name, body, dark, qcol, trim, emit_beams=(1.0, 0.95, 0.5), beams=10, lid_up=0.9):
    e = empty(name); S = 1.5
    link(L.box(name + 'b', -S, S, -S, S, 0, 2 * S - 0.2, body, 0.03), e)
    for (x0, x1, y0, y1) in ((-S - 0.06, -S + 0.24, -S - 0.06, -S + 0.24), (S - 0.24, S + 0.06, -S - 0.06, -S + 0.24),
                             (-S - 0.06, -S + 0.24, S - 0.24, S + 0.06), (S - 0.24, S + 0.06, S - 0.24, S + 0.06)):
        link(L.box(name + f'e{x0}{y0}', x0, x1, y0, y1, -0.05, 2 * S - 0.15, trim, 0.02), e)
    link(L.box(name + 'bt', -S - 0.06, S + 0.06, -S - 0.06, S + 0.06, -0.05, 0.22, trim, 0.02), e)
    Q = [".XXX.", "XX.XX", "...XX", "..XX.", "..X..", ".....", "..X.."]
    qm = L.mat(qcol, 'Glow', emit=2.0); qd = L.mat((0.05, 0.05, 0.08), 'Dark')
    for k, (rz) in enumerate((0, 90)):
        g = glyph(name + f'q{k}', Q, 0.3, qm, None, depth=0.5); hold = empty(name + f'qh{k}'); g.parent = hold
        g.location = (0, -S - 0.04, S - 0.1); hold.rotation_euler.z = math.radians(rz); hold.parent = e
    # lid floating above + light beams out of the gap
    lid = empty(name + 'lid'); lid.parent = e
    link(L.box(name + 'lt', -S - 0.08, S + 0.08, -S - 0.08, S + 0.08, 0, 0.45, trim, 0.03), lid)
    link(L.box(name + 'lt2', -S + 0.1, S - 0.1, -S + 0.1, S - 0.1, 0.4, 0.55, body), lid)
    lid.location = (0.15, 0.1, 2 * S - 0.2 + lid_up); lid.rotation_euler = (math.radians(-12), math.radians(14), 0)
    bm = L.mat(emit_beams, 'Glow', emit=4.0)
    link(L.box(name + 'gl', -S + 0.1, S - 0.1, -S + 0.1, S - 0.1, 2 * S - 0.3, 2 * S - 0.12, L.mat(emit_beams, 'Glow', emit=6.0)), e)
    for k in range(beams):
        a = 2 * math.pi * k / beams + 0.3
        ln = 1.3 + 0.9 * ((k * 7) % 3) / 2
        b = link(L.box(name + f'bm{k}', -0.09, 0.09, -0.09, 0.09, 0, ln, bm), e)
        b.location = (0.9 * math.cos(a), 0.9 * math.sin(a), 2 * S - 0.1)
        b.rotation_euler = (math.radians(-38) * math.sin(a), math.radians(38) * math.cos(a), 0)
    return e

def pedestal(w=2.55, d=1.7, neon=(1.0, 0.1, 0.6), name='ped'):
    dk2 = L.mat((0.2, 0.18, 0.3), 'Body'); n = L.mat(neon, 'Glow', emit=5.0)
    L.box(name, -w, w, -d, d, -0.42, 0.0, dk2, 0.03)
    L.box(name + 'n', -w + 0.1, w - 0.1, -d - 0.07, -d + 0.01, -0.3, -0.18, n)

def heads_row(themes=('floppy', 'bunny', 'hardhat'), xs=(-2.0, 0, 2.0), s=1.6, yaw=(18, 0, -18), zs=(0, -0.25, 0)):
    for t, x, y, z in zip(themes, xs, yaw, zs):
        h = L.group(robot(t, ['cpu_']), 'h' + t)
        h.location = (x, -0.6 if x == 0 else 0, z); h.scale = (s, s, s); h.rotation_euler.z = math.radians(y)

def rays(name, center, n, r0, r1, col, th=0.12, plane='XZ', a0=0, a1=360):
    m = L.mat(col, 'Glow', emit=3.0)
    for k in range(n):
        a = math.radians(a0 + (a1 - a0) * (k + 0.5) / n)
        ln = (r1 - r0) * (0.6 + 0.4 * ((k * 5) % 3) / 2)
        b = L.box(f'{name}{k}', r0, r0 + ln, -th / 2, th / 2, -th / 2, th / 2, m)
        b.location = center; b.rotation_euler.y = -a

def lights(t, rim=(0.5, 0.8, 1.0), rim2=(1.0, 0.75, 0.35), s=1.4):
    L.rig_lights(t, rim_col=rim, rim2_col=rim2, s=s)

# ================================================================ items
B = {}
def item(k):
    def d(f): B[k] = f; return f
    return d

@item('SkipBuild')
def _():
    h = L.group(robot('hardhat', ['cpu_']), 'head'); place(h, (-1.25, 0.4, 0.0), (0, 0, 22), 1.9)
    ch = chevrons('ff', 2, 0.85); place(ch, (1.75, -1.4, 0.35), (8, 0, 8))
    sparkles([(-2.9, 0, 3.4, 0.22, 0), (2.4, -1, 2.6, 0.2, 1), (2.9, -1, 0.2, 0.16, 0)])
    lights((0, 0, 1.5), rim=(1.0, 0.85, 0.3), rim2=(0.4, 0.8, 1.0))
    L.camera((0.2, 0, 1.5), 12, 8, 30, lens=55); L.fit(1.03)

@item('DoubleMoney')
def _():
    rnd = random.Random(7); mm = M()
    for si, (x, y, n) in enumerate([(-1.5, 0.2, 5), (-0.6, -0.5, 7), (0.5, -0.6, 6), (1.4, 0.1, 8), (0.0, 0.5, 9), (-1.0, 0.8, 4),
                                     (1.1, 0.9, 5), (2.2, -0.5, 3), (-2.3, -0.4, 2)]):
        coin_stack(f's{si}', x, y, n, mm, rnd)
    for k in range(9):
        coin(f'lc{k}', (-2.4 + k * 0.6, -1.3 + rnd.uniform(-0.25, 0.25), 0.35 + rnd.uniform(0, 0.2)),
             (rnd.uniform(40, 80), rnd.uniform(-25, 25), rnd.uniform(-30, 30)), r=0.48, mm=mm)
    g = x2_glyph('x2'); place(g, (-0.35, -0.7, 2.75), (8, 0, 14))
    hg = L.group(robot('floppy', ['cpu_']), 'head'); place(hg, (2.55, 0.05, 0.55), (4, -16, 22), 1.25)
    lights((0, 0, 1.8), rim=(0.5, 1.0, 0.5), rim2=(1.0, 0.8, 0.35))
    L.camera((0, 0, 1.8), 20, 14, 30, lens=55); L.fit(1.04)

@item('AutoCollect')
def _():
    objs = robot('floppy')
    for o in [o for o in objs if o.name.split('_')[0] in ('gpu',)]:
        bpy.data.objects.remove(o, do_unlink=True)
    objs = [o for o in bpy.context.scene.objects if o.type == 'MESH']
    arm = [o for o in objs if '_ArmL' in o.name]
    e = empty('armpiv', (1.30, 0.0, 3.45)); bpy.context.view_layer.update()
    for o in arm:
        mw = o.matrix_world.copy(); o.parent = e; o.matrix_parent_inverse = e.matrix_world.inverted(); o.matrix_world = mw
    e.rotation_euler = (math.radians(-25), math.radians(-150), 0); bpy.context.view_layer.update()
    hand = e.matrix_world @ Vector((0.5, 0, -2.25))
    mg = magnet(); mg.scale = (0.5,) * 3; mg.rotation_euler = (0, math.radians(-62), math.radians(-25))
    mg.location = hand + Vector((0.05, -0.05, 0.1)); bpy.context.view_layer.update()
    R3 = mg.matrix_world.to_3x3(); mouth = mg.matrix_world @ Vector((2.9, 0, 0))
    axis = (R3 @ Vector((1, 0, 0))).normalized(); up = (R3 @ Vector((0, 0, 1))).normalized()
    fld = L.mat((0.35, 0.9, 1.0), 'Glow', emit=5.0)
    for k, rad in enumerate((0.55, 1.0)):
        n = 5
        for j in range(n):
            a = math.radians(-50 + 100 * j / (n - 1))
            b = L.box(f'f{k}{j}', -0.07, 0.07, -0.07, 0.07, -0.12, 0.12, fld)
            b.location = mouth - axis * 0.45 + axis * (rad * math.cos(a)) + up * (rad * math.sin(a))
            b.rotation_euler = mg.rotation_euler.copy(); b.rotation_euler.y += -a
    mm = M(); trail = L.mat((1.0, 0.85, 0.3), 'Glow', emit=4.0)
    for n, off in enumerate([(0.45, -0.5, -0.75), (1.15, -0.5, -0.15), (1.05, -0.5, -1.45)]):
        p = mouth + Vector(off); dirv = (p - mouth).normalized()
        coin(f'coin{n}', p, (70 + 23 * n, 15 * n, 30 * n), r=0.46, mm=mm)
        t = L.box(f'tr{n}', 0.0, 0.4, -0.035, 0.035, -0.035, 0.035, trail); t.location = p + dirv * 0.5
        t.rotation_euler = dirv.to_track_quat('X', 'Z').to_euler()
    lights((1.2, 0, 4.0), rim=(0.45, 0.8, 1.0), rim2=(1.0, 0.75, 0.35), s=1.5)
    L.camera((1.0, 0, 3.9), 12, 2, 30, lens=50); L.fit(1.04, exclude=('tr', 'f0', 'f1'))

@item('AutoBuy')
def _():
    c = core('hornet', emit=4.5); place(c, (0, 0, 0.0), (0, 0, 10), 4.0)
    bpy.context.view_layer.update(); lo, hi = L.bbox([o for o in c.children_recursive if o.type == 'MESH'])
    cz = (lo.z + hi.z) / 2
    r = arrow_ring('loop', R=2.7, th=0.42); place(r, (0, -1.2, cz), (0, 0, 0))
    coin('cn', (2.25, -1.6, cz - 2.0), (80, 0, 20), r=0.55)
    sparkles([(-2.7, -0.5, cz + 2.3, 0.2, 0), (2.6, -0.5, cz + 2.4, 0.18, 1)])
    lights((0, 0, cz), rim=(0.3, 1.0, 0.6), rim2=(1.0, 0.8, 0.3))
    L.camera((0, 0, cz), 0, 6, 30, lens=55); L.fit(1.03)

@item('OfflinePlus')
def _():
    m = moon('moon', 0.24); place(m, (-0.4, 0, 2.0), (0, 0, 14))
    p = plus_glyph('plus', 0.36); place(p, (1.75, -1.2, 0.55), (0, 0, -10))
    for i, (x, z, s) in enumerate([(1.6, 3.6, 0.17), (2.4, 2.6, 0.12), (-2.4, 3.7, 0.1), (0.9, 4.2, 0.09)]):
        g = star_glyph(f'st{i}', s); place(g, (x, -0.3, z), (0, 0, 10 * i))
    lights((0, 0, 2.0), rim=(0.5, 0.6, 1.0), rim2=(0.9, 0.5, 1.0))
    L.camera((0.3, 0, 2.1), 10, 6, 30, lens=55); L.fit(1.03)

@item('VIP')
def _():
    c = crown('crown', 1.15); place(c, (0, 0, 0), (0, 0, 30), 1.15)
    sparkles([(-2.2, -0.5, 2.6, 0.26, 0), (2.3, -0.3, 2.9, 0.22, 2), (0.3, -0.4, 3.4, 0.18, 1), (2.4, -1, 0.3, 0.16, 0)])
    lights((0, 0, 1.0), rim=(1.0, 0.8, 0.3), rim2=(1.0, 0.35, 0.8))
    L.camera((0, 0, 1.05), 0, 10, 30, lens=55); L.fit(1.03)

@item('BoostArgent')
def _():
    potion('pot', (0, 0, 0), (0, 0, 18), 1.0, liquid=(0.3, 1.0, 0.25))
    sparkles([(-1.7, -0.4, 2.8, 0.2, 0), (1.6, -0.4, 3.1, 0.17, 1)])
    lights((0, 0, 1.5), rim=(0.5, 1.0, 0.5), rim2=(1.0, 0.8, 0.35))
    L.camera((0, 0, 1.5), 8, 12, 30, lens=55); L.fit(1.04)

@item('BoostArgent1h')
def _():
    potion('pot', (0, 0.4, 0), (0, 0, 14), 1.25, liquid=(0.3, 1.0, 0.25))
    potion('pl', (-2.05, -0.7, 0), (0, 0, 28), 0.72, liquid=(0.3, 1.0, 0.25), emblem=None)
    potion('pr', (2.05, -0.7, 0), (0, 0, -8), 0.72, liquid=(0.3, 1.0, 0.25), emblem=None)
    sparkles([(-2.0, -0.4, 3.4, 0.22, 0), (1.9, -0.4, 3.6, 0.2, 1), (0.3, -1, 4.3, 0.15, 0)])
    lights((0, 0, 1.8), rim=(0.5, 1.0, 0.5), rim2=(1.0, 0.8, 0.35))
    L.camera((0, 0, 1.8), 6, 12, 30, lens=55); L.fit(1.03)

@item('ServerMoney')
def _():
    heads_row(); mm = M()
    c = coin('big', (0, -0.2, 3.75), (90, 0, 8), r=1.6, mm=mm)
    g = x2_glyph('x2', v=0.19); place(g, (0, -0.62, 3.75), (0, 0, 8))
    rays('ray', (0, 0.1, 3.75), 12, 1.8, 2.6, (1.0, 0.85, 0.3), a0=-20, a1=200)
    lights((0, 0, 2.6), rim=(1.0, 0.85, 0.3), rim2=(0.45, 0.85, 1.0))
    L.camera((0, 0, 2.6), 0, 6, 30, lens=55); L.fit(1.03)

@item('ServerLuck')
def _():
    heads_row()
    g = clover('clv', 0.23); place(g, (0, -0.2, 3.9), (0, 0, 8))
    rays('ray', (0, 0.2, 3.9), 12, 1.8, 2.6, (0.5, 1.0, 0.45), a0=-20, a1=200)
    sparkles([(-2.6, -0.6, 5.0, 0.2, 0), (2.6, -0.6, 5.0, 0.2, 1)], cols=((0.6, 1.0, 0.4), (1.0, 0.95, 0.5)))
    lights((0, 0, 2.6), rim=(0.4, 1.0, 0.5), rim2=(1.0, 0.85, 0.4))
    L.camera((0, 0, 2.6), 0, 6, 30, lens=55); L.fit(1.03)

def cash_pile(stacks, loose, bricks, seed):
    rnd = random.Random(seed); mm = M()
    for si, (x, y, n) in enumerate(stacks): coin_stack(f's{si}', x, y, n, mm, rnd)
    for k, (x, y, z) in enumerate(loose):
        coin(f'lc{k}', (x, y, z), (rnd.uniform(40, 80), rnd.uniform(-25, 25), rnd.uniform(-30, 30)), r=0.48, mm=mm)
    for k, (x, y, z, rz) in enumerate(bricks): cash_brick(f'cb{k}', (x, y, z), rz)

@item('SmallCash')
def _():
    cash_pile([(-0.5, 0.1, 4), (0.45, 0.2, 6), (0.0, -0.6, 2)], [(-0.95, -0.9, 0.3), (0.95, -0.85, 0.32)], [], 3)
    lights((0, 0, 0.6))
    L.camera((0, 0, 0.6), 18, 18, 30, lens=55); L.fit(1.55)

@item('MediumCash')
def _():
    cash_pile([(-1.1, 0.1, 6), (-0.3, -0.5, 8), (0.6, -0.3, 10), (1.3, 0.4, 7), (0.1, 0.6, 12), (-0.6, 0.9, 9)],
              [(-1.7, -1.0, 0.3), (-0.9, -1.3, 0.35), (1.3, -1.1, 0.3)],
              [(-1.9, 0.6, 0.0, 15), (-1.9, 0.6, 0.42, 5), (-1.9, 0.6, 0.84, 20), (1.9, -0.6, 0.0, -20), (1.95, -0.55, 0.42, -8)], 5)
    lights((0, 0, 1.2))
    L.camera((0, 0, 1.2), 18, 14, 30, lens=55); L.fit(1.08)

@item('BigCash')
def _():
    mm = M(); rnd = random.Random(11)
    wood = L.mat((0.55, 0.28, 0.12), 'Body', rough=0.6); woodd = L.mat((0.32, 0.14, 0.06), 'Dark')
    band = L.mat((1.0, 0.78, 0.15), 'Body', rough=0.3, metal=0.45, studs=False)
    W, D, H = 2.3, 1.45, 1.9
    L.box('ch', -W, W, -D, D, 0, H, wood, 0.03)
    for x in (-W - 0.05, W - 0.3): L.box(f'chb{x}', x, x + 0.35, -D - 0.06, D + 0.06, -0.03, H + 0.03, band, 0.02)
    L.box('chr', -W - 0.05, W + 0.05, -D - 0.06, D + 0.06, H - 0.3, H, band, 0.02)
    L.box('lock', -0.35, 0.35, -D - 0.16, -D, H - 0.85, H - 0.05, band, 0.03)
    # open lid tilted back
    lid = empty('lid', (0, D, H))
    for o in (L.box('ld', -W, W, -2 * D, 0, 0, 0.55, wood, 0.03), L.box('ldb', -W - 0.05, W + 0.05, -2 * D - 0.06, -2 * D + 0.3, -0.02, 0.58, band, 0.02)):
        o.parent = lid
    lid.rotation_euler.x = math.radians(-105)
    L.box('glow', -W + 0.2, W - 0.2, -D + 0.2, D - 0.2, H - 0.2, H + 0.05, L.mat((1.0, 0.85, 0.3), 'Glow', emit=5.0))
    # overflowing coins: mound of coins on top + spilled in front
    for k in range(26):
        x = rnd.uniform(-W + 0.4, W - 0.4); y = rnd.uniform(-D + 0.3, D - 0.4)
        z = H + 0.15 + 0.75 * (1 - (x / W) ** 2) * (1 - (y / D) ** 2) + rnd.uniform(0, 0.2)
        coin(f'm{k}', (x, y, z), (rnd.uniform(-35, 35), rnd.uniform(-35, 35), rnd.uniform(0, 90)), r=0.45, mm=mm)
    for k in range(7):
        coin(f'sp{k}', (-2.6 + k * 0.85 + rnd.uniform(-0.2, 0.2), -D - 0.6 + rnd.uniform(-0.3, 0.2), 0.3), (rnd.uniform(45, 85), rnd.uniform(-25, 25), rnd.uniform(-30, 30)), r=0.46, mm=mm)
    cash_brick('cb0', (2.6, -1.0, 0.0), -25); cash_brick('cb1', (-2.75, -0.6, 0.0), 30)
    rays('ray', (0, 0.4, H + 0.5), 9, 1.3, 2.4, (1.0, 0.9, 0.45), a0=15, a1=165)
    sparkles([(-2.8, -0.6, 3.9, 0.22, 0), (2.8, -0.6, 4.1, 0.22, 0), (0.4, -0.6, 4.6, 0.16, 1)])
    lights((0, 0, 1.6), rim=(1.0, 0.8, 0.35), rim2=(1.0, 0.6, 0.3))
    L.camera((0, 0, 1.7), 16, 20, 30, lens=55); L.fit(1.02)

@item('StarterPack')
def _():
    objs = robot('bunny'); g = L.group(objs, 'rb'); place(g, (0, 0.4, 0), (0, 0, 14), 1.0)
    mg = magnet(); place(mg, (-2.2, -1.0, 1.25), (0, -90, 25), 0.55)
    turbo_kit('tk1', (1.75, -1.0, 0), (0, 0, -20), 0.75); turbo_kit('tk2', (2.6, -0.2, 0), (0, 0, -35), 0.75)
    pedestal(3.1, 1.85, neon=(0.75, 0.3, 1.0))
    sparkles([(-2.6, -0.5, 4.6, 0.24, 2), (2.6, -0.5, 4.3, 0.2, 0)])
    lights((0, 0, 2.4), rim=(0.75, 0.4, 1.0), rim2=(1.0, 0.7, 0.3), s=1.5)
    L.camera((0, 0, 2.4), 10, 8, 30, lens=55); L.fit(1.02)

@item('BuilderPack')
def _():
    h = L.group(robot('hardhat', ['cpu_']), 'head'); place(h, (-0.2, 0.3, 0.0), (0, 0, 10), 1.9)
    bpy.context.view_layer.update(); lo, hi = L.bbox([o for o in h.children if o.type == 'MESH'])
    c = crown('crown'); place(c, (-0.2, 0.3, hi.z - 0.2), (0, 0, 10), 0.62)
    potion('pot', (-2.1, -1.0, 0), (0, 0, 22), 0.85, liquid=(0.3, 1.0, 0.25))
    for k, (x, y, rz) in enumerate([(1.5, -1.3, -20), (2.35, -0.4, -30), (2.6, -1.7, -10)]):
        turbo_kit(f'tk{k}', (x, y, 0), (0, 0, rz), 0.62)
    sparkles([(-2.6, -0.5, 4.2, 0.22, 0), (2.7, -0.5, 3.9, 0.2, 1)])
    lights((0.2, 0, 1.6), rim=(1.0, 0.8, 0.3), rim2=(0.4, 0.9, 0.5))
    L.camera((0.3, 0, 1.6), 8, 10, 30, lens=55); L.fit(1.02)

@item('AllGamepassesBundle')
def _():
    pur = L.mat((0.45, 0.2, 0.85), 'Body', rough=0.45); band = L.mat((1.0, 0.78, 0.15), 'Body', rough=0.3, metal=0.45, studs=False)
    W, D, H = 2.4, 1.4, 1.7
    L.box('ch', -W, W, -D, D, 0, H, pur, 0.03)
    for x in (-W - 0.05, -0.18, W - 0.3): L.box(f'chb{x}', x, x + 0.36, -D - 0.06, D + 0.06, -0.03, H + 0.03, band, 0.02)
    L.box('chr', -W - 0.05, W + 0.05, -D - 0.06, D + 0.06, H - 0.28, H, band, 0.02)
    L.box('nn', -W + 0.1, W - 0.1, -D - 0.08, -D - 0.02, 0.25, 0.4, L.mat((0.3, 0.9, 1.0), 'Glow', emit=5.0))
    L.box('glow', -W + 0.2, W - 0.2, -D + 0.2, D - 0.2, H - 0.2, H + 0.05, L.mat((0.85, 0.6, 1.0), 'Glow', emit=5.0))
    # the 6 perks popping out
    c = crown('crown'); place(c, (0, 0.2, H + 1.1), (-6, 0, 18), 0.62)                     # VIP
    mg = magnet(); place(mg, (-1.75, -0.3, H + 1.25), (0, -110, 15), 0.42)                   # AutoCollect
    m = moon('moon', 0.1); place(m, (1.75, -0.2, H + 1.5), (0, 0, -10))                    # Offline+
    x2 = x2_glyph('x2', v=0.14); place(x2, (-1.3, -1.6, H + 0.15), (10, 0, 6))                # 2x Money
    ff = chevrons('ff', 2, 0.42); place(ff, (1.45, -1.6, H + 0.2), (10, 0, -6))              # Skip Build
    rays('ray', (0, 0.6, H + 0.6), 11, 1.6, 2.7, (0.85, 0.55, 1.0), a0=10, a1=170)
    sparkles([(-2.8, -0.6, 4.2, 0.22, 0), (2.8, -0.6, 4.3, 0.22, 2)])
    lights((0, 0, 1.9), rim=(0.8, 0.45, 1.0), rim2=(1.0, 0.8, 0.3))
    L.camera((0, 0, 1.9), 8, 14, 30, lens=55); L.fit(1.02)

def _lucky(body, dark, q, trim, beam, n, extra=False):
    lucky_block('lb', L.mat(body, 'Body', rough=0.35), L.mat(dark, 'Dark'), q, L.mat(trim, 'Body', rough=0.3, metal=0.3, studs=False), beam, n)
    if extra:
        sparkles([(-2.4, -0.5, 4.6, 0.26, 0), (2.4, -0.5, 4.9, 0.26, 0), (-2.6, -0.5, 1.2, 0.2, 1), (2.6, -0.5, 1.5, 0.2, 2)],
                 cols=((1.0, 0.85, 0.25), (1.0, 0.5, 0.2), (1.0, 0.95, 0.6)))
    lights((0, 0, 2.0), rim=beam, rim2=(0.5, 0.7, 1.0))
    L.camera((0, 0, 2.2), 32, 18, 30, lens=55); L.fit(1.03)

@item('LuckyBlockOpen')
def _(): _lucky((1.0, 0.8, 0.12), (0.4, 0.25, 0.02), (1.0, 1.0, 1.0), (0.85, 0.5, 0.05), (1.0, 0.95, 0.55), 8)

@item('LuckyBlockOpenEpic')
def _(): _lucky((0.6, 0.22, 0.95), (0.2, 0.05, 0.35), (1.0, 0.75, 1.0), (0.3, 0.08, 0.55), (0.85, 0.5, 1.0), 10)

@item('LuckyBlockOpenLegendary')
def _(): _lucky((0.95, 0.2, 0.05), (0.4, 0.05, 0.0), (1.0, 0.92, 0.4), (1.0, 0.8, 0.15), (1.0, 0.75, 0.25), 14, extra=True)

@item('FuseSkip')
def _():
    a = core('waffle'); place(a, (-1.75, 0, 0.1), (0, -18, 25), 2.9)
    b = core('coolant'); place(b, (1.75, 0, 0.1), (0, 18, -25), 2.9)
    fl = L.mat((1.0, 1.0, 0.85), 'Glow', emit=8.0)
    bolt = glyph('bolt', ["...XXX", "..XXX.", ".XXX..", "XXXXXX", "..XXX.", ".XXX..", "XXX...", "XX...."], 0.27,
                 L.mat((1.0, 0.9, 0.2), 'Glow', emit=3.0), L.mat((0.6, 0.3, 0.02), 'Dark'))
    place(bolt, (0, -1.6, 2.1), (0, 0, 0))
    rays('ray', (0, 0.2, 2.1), 10, 0.9, 1.9, (1.0, 0.95, 0.7))
    ff = chevrons('ff', 2, 0.65, col=(0.35, 0.95, 1.0), dcol=(0.03, 0.25, 0.45)); place(ff, (0, -1.9, -0.75), (12, 0, 0))
    lights((0, 0, 1.6), rim=(0.6, 0.4, 1.0), rim2=(1.0, 0.7, 0.2))
    L.camera((0, 0, 1.6), 0, 8, 30, lens=55); L.fit(1.03)

@item('_giftbox')
def _():
    g = gift_box(); g.rotation_euler.z = math.radians(28)
    sparkles([(-1.5, -0.5, 2.7, 0.18, 0), (1.5, -0.5, 2.9, 0.15, 1)])
    lights((0, 0, 1.2), rim=(1.0, 0.5, 0.7), rim2=(1.0, 0.85, 0.35), s=1.0)
    L.camera((0, 0, 1.2), 0, 16, 30, lens=55); L.fit(1.02)

if __name__ == '__main__':
    out = sys.argv[1]; os.makedirs(out, exist_ok=True)
    keys = sys.argv[2:] or list(B)
    fast = os.environ.get('ICON_FAST')
    for k in keys:
        if fast:   # quick layout preview: colour pass only, low res
            L.GLOW_ONLY = False; L._cache.clear(); L._img.clear(); sc = L.reset(256)
            sc.eevee.taa_render_samples = 6; B[k](); L.render(os.path.join(out, f'{k}_prev.png'))
        else:
            L.run(B[k], k, out)
        print('DONE', k, flush=True)
