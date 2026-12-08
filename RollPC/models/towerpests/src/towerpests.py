# Tower Pests (Roll A Plant! towers / card duels): 28 enemies (7 families x 4 variants) + 8 tower bosses + hidden "?".
# Brick + studs via models/themes/src (tlib/lib6). GAME studs, +Y up, +Z = face (authoring), origin = ground under body.
# Each model = 2..5 named animation parts (MB.part / MB.pair). Pairs are authored on +X (= L) and mirrored to R.
# Kinds: Body Body2 Body3 Dark Crown (opaque, studded) | Glow Eyes Glow2 (Neon). Colours per model in COLS.
import math
from mathutils import Vector
from tlib import make, TB
from lib2 import mirror

B, B2, B3, D, G, E, W, K = 'Body', 'Body2', 'Body3', 'Dark', 'Glow', 'Eyes', 'Glow2', 'Crown'
KINDS = (B, B2, B3, D, K, G, E, W)
NEON = (G, E, W)
BASE = {D: '#24242B', W: '#FFFFFF', K: '#FFC83D'}


def bx(g, k, c, h, sym=False, flat=False):
    g.b(k, c[0] - h[0], c[0] + h[0], c[1] - h[1], c[1] + h[1], c[2] - h[2], c[2] + h[2], sym=sym, flat=flat)


def eye(g, x, y, z, s, brow=True, ang=0.42, sym=True):
    d = max(0.08, s * 0.3)
    bx(g, D, (x, y, z + d * 0.5), (s * 1.3, s * 1.3, d * 0.5), sym=sym)
    bx(g, E, (x, y - s * 0.05, z + d + s * 0.06), (s, s * 0.95, s * 0.08), sym=sym)
    bx(g, W, (x - s * 0.35 * (1 if x >= 0 else -1), y + s * 0.35, z + d + s * 0.16), (s * 0.28, s * 0.28, s * 0.04), sym=sym)
    if brow:
        g.ob(D, (x, y + s * 1.45, z + d), (s * 1.5, s * 0.32, d * 0.9), rot=(0, 0, ang if x >= 0 else -ang), sym=sym)


def eyes2(g, x, y, z, s, sep, brow=True):
    eye(g, x + sep, y, z, s, brow, sym=False)
    eye(g, x - sep, y, z, s, brow, sym=False)


def lerp(a, b, t):
    return tuple(Vector(a).lerp(Vector(b), t))


def seg_line(a, b, n):
    return [lerp(a, b, (i + 0.5) / n) for i in range(n)]


def Rot(axis, amp, freq, phase=0.0, rphase=0.0):
    return {'t': 'rot', 'axis': axis, 'amp': amp, 'freq': freq, 'phase': phase, 'rphase': rphase}


def Spin(axis, rate):
    return {'t': 'spin', 'axis': axis, 'rate': rate}


class MirTB(TB):
    def __init__(s, p, o):
        TB.__init__(s, p); s.o = o

    def _put(s, kind, pc, sym):
        s.n += 1; s.p.add(kind, pc); s.o.add(kind, mirror(pc))


class MB:
    def __init__(s, mid):
        s.id = mid; s.parts = []

    def part(s, name, pivot=(0, 0, 0), mo=None, parent=None):
        p, g = make(f'TP_{s.id}_{name}')
        s.parts.append({'name': name, 'p': p, 'pivot': tuple(pivot), 'mo': mo, 'parent': parent})
        return g

    def pair(s, name, pivot, mo=None, parent=None):
        pl, _ = make(f'TP_{s.id}_{name}L')
        pr, _ = make(f'TP_{s.id}_{name}R')
        mr = None
        if mo:
            mr = dict(mo)
            if mo['t'] == 'rot' and mo['axis'] in ('Y', 'Z'): mr['amp'] = -mo['amp']
            if mo['t'] == 'spin' and mo['axis'] in ('Y', 'Z'): mr['rate'] = -mo['rate']
            mr['phase'] = (mo.get('phase', 0) + mo.get('rphase', 0)) % 1
        s.parts.append({'name': name + 'L', 'p': pl, 'pivot': tuple(pivot), 'mo': mo, 'parent': (parent + 'L') if parent and parent.endswith('_') else parent})
        s.parts.append({'name': name + 'R', 'p': pr, 'pivot': (-pivot[0], pivot[1], pivot[2]), 'mo': mr, 'parent': parent})
        return MirTB(pl, pr)


MODELS = []


def model(mid, kind, name, family=None, variant=None, tower=None, cols=None, names=None, bob=(0.12, 1.1)):
    def deco(fn):
        MODELS.append(dict(id=mid, kind=kind, name=name, family=family, variant=variant, tower=tower,
                           cols=cols or {}, names=names or [name], bob=bob, fn=fn))
        return fn
    return deco


FAMS = {
    'locust': dict(key='botnet', forme='cluster', nom='Locust Swarm', cols={B: '#FF8A3D', B2: '#6E9A2E', B3: '#F2CF73', E: '#FF2E2E', G: '#FFD25A'}),
    'beetle': dict(key='cryptojacker', forme='coin', nom='Gold Beetles', cols={B: '#F2C230', B2: '#13806A', B3: '#8A4B1E', E: '#FF2E2E', G: '#FFF27A'}),
    'snail': dict(key='ransomware', forme='lock', nom='Shell Snails', cols={B: '#B05CFF', B2: '#EBD6FF', B3: '#A9C95A', E: '#FFE14A', G: '#E0B3FF'}),
    'cater': dict(key='memoryleak', forme='worm', nom='Caterpillars', cols={B: '#36D6E7', B2: '#FFD23F', B3: '#2B3A7A', E: '#FF3DCF', G: '#A6F7FF'}),
    'wasp': dict(key='surge', forme='bolt', nom='Spark Wasps', cols={B: '#9DFF3A', B2: '#BFE6FF', B3: '#3A2D57', E: '#FF2E2E', G: '#F4FF7A'}),
    'slug': dict(key='meltdown', forme='flame', nom='Magma Slugs', cols={B: '#FF4040', B2: '#FFB52E', B3: '#3E3330', E: '#FFF07A', G: '#FF9A2E'}),
    'weed': dict(key='rootkit', forme='roots', nom='Weed Creepers', cols={B: '#3DFF9E', B2: '#2F8F3A', B3: '#6B4528', E: '#FF3B2F', G: '#E4FF5A'}),
}
FAM_ORDER = ['locust', 'beetle', 'snail', 'cater', 'wasp', 'slug', 'weed']
# VirusFamilies.noms (5 per family) -> 4 models: rank 1..5 in a sector -> variant RANK_VARIANT[rank]
RANK_VARIANT = [1, 2, 3, 3, 4]
TOWERS = [('cyber', 'The Weedy Yard'), ('gaming', 'The Thorn Arena'), ('hacking', 'The Shadow Swamp'),
          ('crypto', 'The Root Mines'), ('thermique', 'The Scorched Meadow'), ('nightmare', 'The Withered Grove'),
          ('infinite', 'The Endless Hedge Maze'), ('zeroday', 'Blight Tower')]


def colours(md):
    c = dict(BASE)
    if md['family']:
        c.update(FAMS[md['family']]['cols'])
    c.update(md['cols'])
    for k in KINDS:
        c.setdefault(k, '#888888')
    return c


def crown(g, x, y, z, w, h=0.6, n=3, gem=True):
    bx(g, K, (x, y, z), (w, h * 0.22, w * 0.7))
    for i in range(n):
        xx = x - w * 0.75 + w * 1.5 * i / max(1, n - 1)
        hh = h * (1.25 if (n % 2 == 1 and i == n // 2) else 1.0)
        g.spike(K, (xx, y + h * 0.15, z), (xx, y + h * 0.2 + hh, z), w * 0.42)
    if gem:
        bx(g, G, (x, y, z + w * 0.72), (w * 0.2, h * 0.2, 0.05))


# ============================================================================ LOCUST SWARM (cluster)
def _locust_head(g, z0, y, s=1.0, es=0.38):
    bx(g, B, (0, y, z0 + 0.7 * s), (1.15 * s, 1.05 * s, 0.75 * s))
    bx(g, B3, (0, y - 0.85 * s, z0 + 0.9 * s), (0.8 * s, 0.25 * s, 0.55 * s))
    zf = z0 + 1.45 * s
    eye(g, 0.55 * s, y + 0.2 * s, zf, es)
    bx(g, D, (0, y - 0.6 * s, zf + 0.03), (0.45 * s, 0.1 * s, 0.05))
    for x in (-0.22, 0.22):
        bx(g, W, (x * s, y - 0.7 * s, zf + 0.05), (0.08 * s, 0.08 * s, 0.04))


def _hind_leg(l, hip, knee, foot, w=0.75, spikes=0):
    l.taper(B, hip, knee, w, w * 0.75, w * 0.66, w * 0.55, up=(1, 0, 0))
    for i in range(spikes):
        p = lerp(hip, knee, 0.35 + 0.3 * i)
        l.spike(D, p, (p[0] + 0.15, p[1] + 0.7, p[2] + 0.3), 0.28)
    bx(l, D, knee, (w * 0.4, w * 0.4, w * 0.4))
    l.taper(B3, knee, foot, 0.32, 0.3, 0.24, 0.24, up=(1, 0, 0))
    bx(l, D, (foot[0], foot[1] - 0.05, foot[2] + 0.15), (0.25, 0.15, 0.45))


@model('locust_1', 'enemy', 'Buzz Hopper', 'locust', 1, names=['Buzz Hopper'])
def locust_1(m):
    g = m.part('Body')
    bx(g, B, (0, 1.55, -0.7), (0.85, 0.75, 1.5))
    bx(g, B3, (0, 0.78, -0.6), (0.7, 0.12, 1.3))
    for z in (-1.7, -1.1, -0.5):
        bx(g, D, (0, 2.32, z), (0.65, 0.06, 0.1))
    bx(g, G, (0.88, 1.55, -0.8), (0.05, 0.12, 0.9), sym=True)
    g.ob(B2, (0.42, 2.38, -1.2), (0.42, 0.07, 1.3), rot=(0.12, 0, 0.18), sym=True)
    for z in (0.3, -0.5):
        g.chain(D, [(0.7, 1.0, z), (1.15, 0.55, z + 0.25), (1.2, 0.05, z + 0.35)], 0.11, 0.09, step=0.2, sym=True)
    h = m.part('Head', (0, 1.9, 0.7), Rot('X', 6, 1.4))
    _locust_head(h, 0.6, 2.2)
    h.chain(D, [(0.35, 3.1, 1.5), (0.75, 3.9, 1.2), (1.2, 4.3, 0.5)], 0.09, 0.07, step=0.18, sym=True)
    bx(h, G, (1.25, 4.35, 0.45), (0.15, 0.15, 0.15), sym=True)
    l = m.pair('Leg', (0.85, 1.7, -0.6), Rot('X', 10, 2.0, rphase=0.5))
    _hind_leg(l, (0.9, 1.7, -0.4), (1.45, 2.9, -1.7), (1.55, 0.2, -2.2))


@model('locust_2', 'enemy', 'Leaf Nibbler', 'locust', 2, names=['Leaf Nibbler'])
def locust_2(m):
    g = m.part('Body')
    bx(g, B, (0, 1.6, -0.7), (0.95, 0.85, 1.6))
    bx(g, B3, (0, 0.75, -0.6), (0.8, 0.12, 1.4))
    for i, z in enumerate((-1.9, -1.15, -0.4)):
        g.ob(B2, (0, 2.45, z), (1.0, 0.18, 0.42), rot=(-0.25, 0, 0))
        g.spike(D, (0, 2.55, z), (0, 3.45 - 0.15 * i, z - 0.55), 0.42)
        bx(g, B2, (0.98, 1.75, z), (0.08, 0.45, 0.3), sym=True)
    bx(g, G, (0.99, 1.15, -0.8), (0.05, 0.1, 1.1), sym=True)
    for z in (0.3, -0.5):
        g.chain(D, [(0.75, 1.0, z), (1.2, 0.55, z + 0.25), (1.25, 0.05, z + 0.35)], 0.12, 0.1, step=0.2, sym=True)
    h = m.part('Head', (0, 1.9, 0.7), Rot('X', 5, 1.2))
    _locust_head(h, 0.6, 2.25, 1.05)
    bx(h, B2, (0, 3.35, 1.25), (1.0, 0.14, 0.7))
    h.spike(D, (0.55, 3.4, 1.3), (0.95, 4.2, 0.8), 0.38, sym=True)
    h.chain(D, [(0.3, 3.4, 1.7), (0.6, 4.1, 1.9), (0.9, 4.4, 2.4)], 0.08, 0.06, step=0.16, sym=True)
    bx(h, G, (0.92, 4.45, 2.45), (0.13, 0.13, 0.13), sym=True)
    j = m.part('Jaw', (0, 1.55, 1.9), Rot('X', 14, 3.0), parent='Head')
    j.taper(B3, (0.45, 1.5, 1.95), (0.2, 1.3, 2.8), 0.42, 0.3, 0.15, 0.15, up=(0, 1, 0), sym=True)
    j.spike(D, (0.2, 1.3, 2.75), (0.0, 1.25, 3.05), 0.16, sym=True)
    j.plate(B2, 'XZ', [(-0.5, 2.6), (0.0, 2.4), (0.6, 2.7), (0.7, 3.3), (0.1, 3.7), (-0.5, 3.3)], 1.18, 1.26)
    l = m.pair('Leg', (0.95, 1.75, -0.6), Rot('X', 10, 2.0, rphase=0.5))
    _hind_leg(l, (1.0, 1.75, -0.4), (1.6, 3.0, -1.8), (1.7, 0.2, -2.3), 0.8, spikes=2)


@model('locust_3', 'enemy', 'Hopper Pack', 'locust', 3, names=['Hopper Pack', 'Hopper Cloud'], bob=(0.3, 1.6))
def locust_3(m):
    g = m.part('Body')
    bx(g, B, (0, 1.7, -0.9), (0.7, 0.6, 1.5))
    g.spike(B, (0, 1.65, -2.3), (0, 1.95, -3.3), 0.9, 0.8)
    for z in (-2.0, -1.3, -0.6):
        bx(g, B3, (0, 2.32, z), (0.5, 0.05, 0.18))
    bx(g, G, (0.72, 1.7, -1.0), (0.04, 0.1, 1.2), sym=True)
    bx(g, B, (0, 2.0, 0.4), (0.8, 0.7, 0.6))
    _locust_head(g, 0.75, 2.45, 0.95)
    g.taper(B, (0.7, 1.6, -0.3), (1.1, 2.5, -1.5), 0.55, 0.45, 0.4, 0.35, up=(1, 0, 0), sym=True)
    g.taper(B3, (1.1, 2.5, -1.5), (1.0, 0.3, -2.2), 0.25, 0.25, 0.2, 0.2, up=(1, 0, 0), sym=True)
    g.chain(D, [(0.6, 1.4, 0.4), (1.0, 0.7, 0.8), (1.0, 0.1, 1.0)], 0.1, 0.08, step=0.2, sym=True)
    a = m.pair('Antenna', (0.3, 3.3, 1.6), Rot('Z', 8, 3.0))
    a.chain(D, [(0.3, 3.3, 1.6), (0.9, 4.0, 0.9), (1.3, 4.3, -0.4), (1.5, 4.2, -1.4)], 0.09, 0.06, step=0.18)
    bx(a, G, (1.5, 4.2, -1.5), (0.14, 0.14, 0.14))
    w = m.pair('Wing', (0.45, 2.55, -0.2), Rot('Z', 28, 9.0))
    w.plate(B2, 'XY', [(0.45, 2.5), (2.4, 4.6), (3.3, 4.4), (3.6, 3.6), (1.0, 2.3)], -0.5, -0.38)
    w.st(D, (0.6, 2.55, -0.34), (3.2, 4.3, -0.34), 0.12, 0.06)
    w.st(G, (2.4, 4.65, -0.34), (3.4, 4.35, -0.34), 0.14, 0.06)
    w.plate(B3, 'XY', [(0.5, 2.3), (2.6, 3.1), (2.9, 2.4), (0.8, 2.0)], -0.9, -0.8)


@model('locust_4', 'enemy', 'Plague Carrier', 'locust', 4, names=['Plague Carrier'], cols={B: '#F06A28'})
def locust_4(m):
    g = m.part('Body')
    g.vsphere(B, (0, 1.9, -0.9), (1.15, 1.05, 1.7), n=3)
    bx(g, B2, (0, 0.95, -0.8), (0.95, 0.14, 1.5))
    for (x, z) in ((0.55, -0.4), (-0.5, -1.2), (0.4, -1.9)):
        bx(g, D, (x, 2.85, z), (0.45, 0.1, 0.45))
        g.vsphere(G, (x, 3.15, z), (0.35, 0.3, 0.35), n=2)
    for z in (-0.2, -1.0, -1.8):
        bx(g, D, (1.17, 1.9, z), (0.05, 0.5, 0.12), sym=True)
    g.taper(B, (0.9, 1.8, -0.6), (1.5, 3.1, -1.9), 0.8, 0.6, 0.55, 0.45, up=(1, 0, 0), sym=True)
    g.spike(D, (1.4, 2.7, -1.4), (1.7, 3.5, -1.1), 0.3, sym=True)
    g.taper(B2, (1.5, 3.1, -1.9), (1.6, 0.25, -2.4), 0.32, 0.3, 0.25, 0.25, up=(1, 0, 0), sym=True)
    bx(g, D, (1.6, 0.15, -2.25), (0.25, 0.15, 0.45), sym=True)
    g.chain(D, [(0.8, 1.2, 0.3), (1.3, 0.6, 0.7), (1.3, 0.05, 0.9)], 0.12, 0.1, step=0.2, sym=True)
    h = m.part('Head', (0, 2.0, 0.6), Rot('X', 5, 1.0))
    _locust_head(h, 0.5, 2.4, 1.15, 0.42)
    h.spike(D, (0.75, 3.4, 1.2), (1.6, 4.4, 0.5), 0.45, sym=True)
    crown(h, 0, 3.65, 1.15, 0.75, 0.6)
    w = m.pair('Wing', (0.6, 2.8, -0.4), Rot('Z', 16, 4.0))
    w.plate(B2, 'XY', [(0.6, 2.8), (2.8, 4.8), (3.4, 4.2), (3.0, 3.4), (1.0, 2.6)], -0.75, -0.62)
    w.plate(B2, 'XY', [(2.9, 3.6), (3.9, 3.3), (3.4, 4.2)], -0.75, -0.62)
    w.st(G, (0.8, 2.85, -0.58), (3.2, 4.4, -0.58), 0.12, 0.05)
    w.st(G, (1.6, 3.3, -0.58), (3.1, 3.5, -0.58), 0.1, 0.05)
    bx(w, D, (2.2, 3.5, -0.68), (0.18, 0.18, 0.1))


# ============================================================================ GOLD BEETLES (coin)
def _beetle_legs(l, z0=(0.6, -0.4, -1.4), x=1.3, y=0.9, spade=False):
    for i, z in enumerate(z0):
        if spade and i == 0:
            l.chain(B3, [(x, y, z), (x + 0.7, y - 0.3, z + 0.6), (x + 0.7, 0.15, z + 1.0)], 0.15, 0.12, step=0.2)
            bx(l, D, (x + 0.7, 0.1, z + 1.2), (0.45, 0.1, 0.38))
        else:
            l.chain(B3, [(x, y, z), (x + 0.7, y - 0.2, z + 0.15), (x + 0.85, 0.08, z + 0.3)], 0.13, 0.1, step=0.2)


def _coin(g, y, z, r=0.7):
    bx(g, B3, (0, y, z), (r, 0.06, r))
    bx(g, G, (0, y + 0.05, z), (r * 0.72, 0.06, r * 0.72))
    bx(g, B3, (0, y + 0.1, z), (0.12, 0.04, r * 0.5))


@model('beetle_1', 'enemy', 'Coin Beetle', 'beetle', 1, names=['Coin Beetle'], bob=(0.08, 1.6))
def beetle_1(m):
    g = m.part('Body')
    g.vsphere(B, (0, 1.45, -0.4), (1.55, 1.0, 1.75), n=3)
    bx(g, B2, (0, 0.72, -0.4), (1.6, 0.16, 1.8))
    bx(g, D, (0, 2.42, -0.4), (0.09, 0.1, 1.45))
    _coin(g, 2.5, -0.4)
    h = m.part('Head', (0, 1.3, 1.2), Rot('X', 6, 1.5))
    bx(h, B2, (0, 1.35, 1.75), (1.0, 0.8, 0.6))
    eye(h, 0.48, 1.5, 2.35, 0.34)
    h.spike(B3, (0.35, 0.85, 2.3), (0.15, 0.7, 2.9), 0.3, sym=True)
    h.chain(D, [(0.4, 2.1, 2.0), (0.7, 2.8, 2.4), (0.6, 3.1, 2.8)], 0.08, 0.06, step=0.15, sym=True)
    bx(h, G, (0.6, 3.15, 2.85), (0.13, 0.13, 0.13), sym=True)
    _beetle_legs(m.pair('Leg', (1.3, 0.9, -0.4), Rot('X', 14, 4.0, rphase=0.5)))


@model('beetle_2', 'enemy', 'Shiny Digger', 'beetle', 2, names=['Shiny Digger'], bob=(0.08, 1.4))
def beetle_2(m):
    g = m.part('Body')
    g.vsphere(B, (0, 1.5, -0.5), (1.6, 1.05, 1.8), n=3)
    bx(g, B2, (0, 0.72, -0.5), (1.65, 0.16, 1.85))
    for z in (0.5, -0.4, -1.3):
        g.ob(B2, (0, 2.48, z), (1.2, 0.12, 0.36), rot=(-0.15, 0, 0))
        g.spike(D, (1.45, 1.75, z), (2.1, 2.3, z - 0.2), 0.38, sym=True)
    _coin(g, 2.66, -0.4, 0.45)
    h = m.part('Head', (0, 1.3, 1.2), Rot('X', 7, 1.2))
    bx(h, B2, (0, 1.35, 1.8), (1.05, 0.85, 0.6))
    eye(h, 0.5, 1.45, 2.4, 0.34)
    h.taper(B, (0, 2.0, 1.9), (0, 3.4, 2.8), 0.9, 0.5, 0.6, 0.35, up=(0, 0, 1))
    bx(h, D, (0, 3.5, 2.95), (0.75, 0.12, 0.45))
    bx(h, G, (0, 3.62, 2.95), (0.5, 0.05, 0.3))
    h.spike(B3, (0.35, 0.85, 2.35), (0.2, 0.7, 2.9), 0.3, sym=True)
    _beetle_legs(m.pair('Leg', (1.35, 0.9, -0.5), Rot('X', 14, 3.5, rphase=0.5)), spade=True)


@model('beetle_3', 'enemy', 'Gem Hog', 'beetle', 3, names=['Gem Hog', 'Tunnel Grub'], bob=(0.3, 1.8))
def beetle_3(m):
    g = m.part('Body')
    bx(g, B3, (0, 1.4, -0.6), (0.95, 0.7, 1.5))
    for z in (-1.6, -0.9, -0.2):
        bx(g, B, (0, 1.4, z), (1.0, 0.72, 0.12))
    bx(g, B2, (0, 1.55, 0.9), (0.95, 0.75, 0.55))
    bx(g, B2, (0, 1.45, 1.6), (0.9, 0.72, 0.45))
    eye(g, 0.45, 1.55, 2.05, 0.32)
    g.ob(G, (0, 2.45, 1.7), (0.3, 0.3, 0.3), rot=(0.785, 0, 0.785))
    g.spike(B, (0, 2.1, 1.9), (0, 2.6, 2.6), 0.4)
    g.chain(D, [(0.7, 1.0, 0.8), (1.1, 0.5, 1.1), (1.1, 0.05, 1.3)], 0.1, 0.08, step=0.2, sym=True)
    g.chain(D, [(0.8, 1.0, -0.5), (1.2, 0.5, -0.6), (1.2, 0.05, -0.7)], 0.1, 0.08, step=0.2, sym=True)
    s = m.pair('Shell', (0.15, 2.1, 0.6), Rot('Z', 6, 2.0))
    s.ob(B, (0.95, 2.55, -0.5), (0.7, 0.18, 1.45), rot=(0.25, 0, 0.75))
    s.ob(G, (1.0, 2.68, -0.5), (0.12, 0.08, 1.1), rot=(0.25, 0, 0.75))
    s.ob(D, (1.45, 3.0, -0.45), (0.12, 0.15, 1.4), rot=(0.25, 0, 0.75))
    w = m.pair('Wing', (0.3, 2.1, 0.2), Rot('Z', 30, 12.0))
    w.plate(B2, 'XY', [(0.3, 2.1), (2.2, 3.6), (3.0, 3.2), (2.6, 2.4), (0.6, 1.9)], -1.15, -1.05)
    w.st(D, (0.5, 2.15, -1.02), (2.8, 3.25, -1.02), 0.1, 0.05)


@model('beetle_4', 'enemy', 'Mega Scarab', 'beetle', 4, names=['Mega Scarab'], bob=(0.08, 1.0))
def beetle_4(m):
    g = m.part('Body')
    g.vsphere(B, (0, 1.6, -0.6), (1.75, 1.15, 1.95), n=4)
    bx(g, B2, (0, 0.75, -0.6), (1.8, 0.18, 2.0))
    bx(g, D, (0, 2.72, -0.6), (0.1, 0.1, 1.6))
    _coin(g, 2.8, -0.6, 0.8)
    for z in (0.4, -1.6):
        bx(g, G, (1.76, 1.7, z), (0.06, 0.25, 0.25), sym=True)
    for i, z in enumerate((0.6, -0.6, -1.8)):
        g.chain(B3, [(1.4, 1.0, z), (2.2, 0.8, z + 0.15), (2.35, 0.08, z + 0.3)], 0.15, 0.11, step=0.2, sym=True)
        g.spike(D, (2.2, 0.8, z + 0.15), (2.6, 1.3, z), 0.2, sym=True)
    h = m.part('Head', (0, 1.5, 1.2), Rot('X', 5, 1.0))
    bx(h, B2, (0, 1.55, 1.85), (1.1, 0.9, 0.65))
    eye(h, 0.52, 1.65, 2.5, 0.36)
    crown(h, 0, 2.6, 1.8, 0.8, 0.65)
    md = m.pair('Mandible', (0.5, 1.3, 2.3), Rot('Y', 12, 2.5), parent='Head')
    md.chain(B, [(0.5, 1.3, 2.3), (1.2, 1.4, 3.0), (1.15, 1.55, 3.8), (0.5, 1.7, 4.2)], 0.28, 0.14, step=0.28)
    md.spike(D, (1.15, 1.45, 3.2), (0.65, 1.45, 3.4), 0.2)
    md.spike(D, (1.0, 1.6, 3.9), (0.6, 1.6, 3.8), 0.16)


# ============================================================================ SHELL SNAILS (lock)
def _snail_body(g, L=2.0, lean=0.0):
    bx(g, B3, (0, 0.32, -0.1), (0.85, 0.32, L))
    bx(g, D, (0, 0.05, -0.1), (0.9, 0.05, L + 0.05))
    g.taper(B3, (0, 0.5, 0.9), (0, 1.75, 1.9 + lean), 1.5, 1.2, 1.4, 1.1, up=(0, 0, 1))
    g.vsphere(B3, (0, 2.05, 2.0 + lean), (0.85, 0.65, 0.7), n=3)
    bx(g, B3, (0, 1.95, 2.55 + lean), (0.65, 0.4, 0.15))
    bx(g, D, (0, 1.75, 2.72 + lean), (0.35, 0.08, 0.05))
    g.spike(B3, (0, 0.3, -L), (0, 0.2, -L - 0.9), 1.2, 0.5)
    bx(g, G, (0.86, 0.35, -0.1), (0.04, 0.08, L * 0.8), sym=True)


def _snail_stalks(m, base=(0.3, 2.5, 2.0), tip=(0.75, 3.6, 2.3), r=0.42, parent=None):
    s = m.pair('Stalk', base, Rot('Z', 10, 1.3, rphase=0.5), parent=parent)
    s.chain(B3, [base, tip], 0.17, 0.14, step=0.22)
    s.vsphere(B2, tip, (r, r, r), n=2)
    bx(s, D, (tip[0], tip[1], tip[2] + r * 0.85), (r * 0.8, r * 0.8, r * 0.16))
    bx(s, E, (tip[0], tip[1] - 0.03, tip[2] + r * 1.02), (r * 0.58, r * 0.58, r * 0.08))
    bx(s, W, (tip[0] - r * 0.2, tip[1] + r * 0.22, tip[2] + r * 1.12), (r * 0.17, r * 0.17, r * 0.04))
    return s


def _spiral(g, x, y, z, r, kinds=(B2, B, D, G)):
    for i, k in enumerate(kinds):
        rr = r * (1 - 0.24 * i)
        bx(g, k, (x + 0.05 * (i + 1), y + 0.12 * i * r, z + 0.1 * i * r), (0.05, rr, rr), sym=True)


@model('snail_1', 'enemy', 'Pebble Snail', 'snail', 1, names=['Pebble Snail'], bob=(0.05, 1.0))
def snail_1(m):
    g = m.part('Body'); _snail_body(g)
    sh = m.part('Shell', (0, 0.7, -0.5), Rot('X', 4, 1.0))
    sh.vsphere(B, (0, 2.0, -0.6), (0.95, 1.55, 1.6), n=4)
    _spiral(sh, 0.95, 2.0, -0.6, 1.05)
    bx(sh, D, (0, 0.62, -0.6), (0.9, 0.12, 1.4))
    _snail_stalks(m)


@model('snail_2', 'enemy', 'Shell Guard', 'snail', 2, names=['Shell Guard'], bob=(0.05, 1.0))
def snail_2(m):
    g = m.part('Body'); _snail_body(g)
    bx(g, B2, (0, 2.7, 2.0), (0.9, 0.14, 0.75))
    bx(g, D, (0, 2.5, 2.7), (0.75, 0.12, 0.1))
    for z in (0.9, -0.2, -1.3):
        bx(g, B2, (0.88, 0.45, z), (0.06, 0.22, 0.4), sym=True)
    sh = m.part('Shell', (0, 0.7, -0.5), Rot('X', 4, 1.0))
    sh.vsphere(B, (0, 2.0, -0.6), (1.0, 1.55, 1.6), n=4)
    _spiral(sh, 1.0, 2.0, -0.6, 1.05, (D, B, D, G))
    bx(sh, B2, (0, 3.9, -1.25), (0.25, 0.55, 0.22))
    bx(sh, B2, (0, 3.9, 0.05), (0.25, 0.55, 0.22))
    bx(sh, B2, (0, 4.45, -0.6), (0.25, 0.2, 0.87))
    for i in range(7):
        a = math.radians(-20 + 36.7 * i)
        c = (0, 2.0 + 1.5 * math.sin(a), -0.6 + 1.55 * math.cos(a))
        if i == 3: continue
        sh.spike(D, c, (0, 2.0 + 2.2 * math.sin(a), -0.6 + 2.25 * math.cos(a)), 0.4)
    _snail_stalks(m, tip=(0.7, 3.4, 2.4), r=0.4)


@model('snail_3', 'enemy', 'Slime Jailer', 'snail', 3, names=['Slime Jailer', 'Armor Snail'], bob=(0.05, 3.0))
def snail_3(m):
    g = m.part('Body'); _snail_body(g, 2.2, lean=0.3)
    for z in (1.2, 0.2, -0.8, -1.8):
        bx(g, B2, (0.87, 0.35, z), (0.04, 0.06, 0.3), sym=True)
    bx(g, G, (0, 0.03, -2.9), (0.6, 0.03, 0.9))
    sh = m.part('Shell', (0, 0.7, -0.6), Rot('X', 3, 6.0))
    bx(sh, B, (0, 1.85, -0.7), (0.95, 1.0, 1.15))
    bx(sh, D, (0, 1.85, -0.7), (1.0, 0.85, 1.0))
    bx(sh, B, (0, 1.85, -0.7), (1.05, 0.7, 0.85))
    bx(sh, D, (1.1, 1.95, -0.7), (0.05, 0.42, 0.3), sym=True)
    bx(sh, G, (1.15, 2.1, -0.7), (0.04, 0.18, 0.18), sym=True)
    bx(sh, G, (1.15, 1.75, -0.7), (0.04, 0.22, 0.08), sym=True)
    bx(sh, B2, (0, 3.3, -1.3), (0.3, 0.5, 0.25))
    bx(sh, B2, (0, 3.3, -0.1), (0.3, 0.5, 0.25))
    bx(sh, B2, (0, 3.85, -0.7), (0.3, 0.2, 0.85))
    for x in (-0.45, 0.45):
        bx(sh, D, (x, 1.5, -2.0), (0.28, 0.28, 0.3))
        sh.spike(G, (x, 1.5, -2.25), (x, 1.5, -3.2), 0.5)
    _snail_stalks(m, base=(0.3, 2.5, 2.3), tip=(0.85, 3.25, 1.9), r=0.4)


@model('snail_4', 'enemy', 'Fortress Snail', 'snail', 4, names=['Fortress Snail'], bob=(0.04, 0.8))
def snail_4(m):
    g = m.part('Body'); _snail_body(g, 2.1)
    crown(g, 0, 2.75, 2.0, 0.6, 0.55)
    sh = m.part('Shell', (0, 0.7, -0.6), Rot('X', 3, 0.8))
    bx(sh, B, (0, 1.55, -0.7), (1.05, 0.9, 1.35))
    bx(sh, B2, (0, 2.48, -0.7), (1.1, 0.08, 1.4))
    bx(sh, B, (0, 3.05, -0.7), (0.85, 0.55, 1.05))
    for x in (-0.6, 0.6):
        for z in (-1.5, -0.7, 0.1):
            bx(sh, B2, (x, 3.75, z), (0.22, 0.18, 0.2))
    for x in (-1.0, 1.0):
        for z in (-1.75, 0.35):
            bx(sh, B2, (x, 2.65, z), (0.12, 0.12, 0.12))
    bx(sh, D, (1.07, 1.35, -0.7), (0.04, 0.6, 0.38), sym=True)
    bx(sh, G, (1.1, 1.3, -0.7), (0.03, 0.42, 0.24), sym=True)
    bx(sh, G, (0.87, 3.05, -1.2), (0.03, 0.2, 0.1), sym=True)
    bx(sh, G, (0.87, 3.05, -0.2), (0.03, 0.2, 0.1), sym=True)
    sh.chain(D, [(0.5, 3.8, -0.2), (0.5, 5.0, -0.2)], 0.06, 0.06, step=0.2)
    sh.plate(K, 'ZY', [(-0.2, 4.95), (-0.95, 4.75), (-0.2, 4.45)], 0.47, 0.53)
    _snail_stalks(m, tip=(0.8, 3.7, 2.3), r=0.44)


# ============================================================================ CATERPILLARS (worm)
def _seg(g, c, r, spots=True, legs=True, spikes=None):
    g.vsphere(B, c, (r, r * 0.95, r * 0.85), n=3)
    bx(g, B3, c, (r * 1.03, r * 0.97, 0.12))
    if spots:
        bx(g, B2, (c[0] + r * 0.5, c[1] + r * 0.72, c[2]), (0.18, 0.12, 0.2), sym=True)
    if legs:
        bx(g, D, (c[0] + r * 0.55, c[1] - r * 0.88, c[2]), (0.16, 0.15, 0.16), sym=True)
    if spikes:
        g.spike(spikes, (c[0] + r * 0.35, c[1] + r * 0.8, c[2]), (c[0] + r * 0.6, c[1] + r * 1.6, c[2] - 0.2), 0.3, sym=True)


def _cat_head(h, c, r=1.0, es=0.34):
    h.vsphere(B, c, (r * 1.05, r, r * 0.85), n=3)
    zf = c[2] + r * 0.85
    bx(h, B, (c[0], c[1] - 0.05, zf - 0.1), (r * 0.85, r * 0.7, 0.12))
    eye(h, c[0] + r * 0.47, c[1] + 0.12, zf, es)
    bx(h, D, (c[0], c[1] - r * 0.5, zf + 0.04), (r * 0.35, 0.09, 0.05))
    bx(h, B2, (c[0] + r * 0.55, c[1] + r * 0.9, c[2] - 0.1), (0.2, 0.15, 0.2), sym=True)
    return zf


@model('cater_1', 'enemy', 'Fuzzy Grub', 'cater', 1, names=['Fuzzy Grub'], bob=(0.04, 1.0))
def cater_1(m):
    h = m.part('Head', (0, 1.1, 1.0), Rot('Y', 6, 1.5))
    _cat_head(h, (0, 1.25, 1.55))
    h.chain(D, [(0.35, 2.1, 1.5), (0.6, 2.7, 1.7)], 0.08, 0.07, step=0.15, sym=True)
    bx(h, G, (0.62, 2.8, 1.72), (0.14, 0.14, 0.14), sym=True)
    for i, (z, r, nm) in enumerate(((0.25, 0.85, 'Seg1'), (-0.95, 0.78, 'Seg2'), (-2.0, 0.62, 'Tail'))):
        s = m.part(nm, (0, r * 0.95, z + 0.5), Rot('Y', 7 + 3 * i, 1.5, phase=0.15 * (i + 1)))
        _seg(s, (0, r * 0.95, z), r)
        for x in (-0.25, 0.25):
            bx(s, B2, (x, r * 0.95 + r * 0.95, z), (0.08, 0.15, 0.08))
        if nm == 'Tail':
            s.spike(G, (0, 0.9, -2.3), (0, 1.6, -2.9), 0.3)


@model('cater_2', 'enemy', 'Leaf Muncher', 'cater', 2, names=['Leaf Muncher'], cols={B2: '#7BD13A'}, bob=(0.04, 1.0))
def cater_2(m):
    h = m.part('Head', (0, 1.1, 1.0), Rot('Y', 5, 1.2))
    _cat_head(h, (0, 1.3, 1.55), 1.05, 0.36)
    h.spike(D, (0.5, 2.1, 1.5), (0.8, 2.9, 1.3), 0.3, sym=True)
    j = m.part('Jaw', (0, 0.75, 2.3), Rot('X', 12, 3.0), parent='Head')
    bx(j, D, (0, 0.7, 2.45), (0.45, 0.12, 0.25))
    j.plate(B2, 'XZ', [(0, 2.4), (0.85, 2.8), (1.0, 3.4), (0.35, 4.0), (-0.3, 3.8), (-0.75, 3.1)], 0.6, 0.68)
    j.st(D, (0, 0.7, 2.5), (0.15, 0.7, 3.8), 0.08, 0.04, up=(0, 1, 0))
    for i, (z, r, nm) in enumerate(((0.25, 0.88, 'Seg1'), (-0.95, 0.82, 'Seg2'), (-2.05, 0.66, 'Tail'))):
        s = m.part(nm, (0, r * 0.95, z + 0.5), Rot('Y', 7 + 3 * i, 1.2, phase=0.15 * (i + 1)))
        _seg(s, (0, r * 0.95, z), r, spikes=G)
        s.spike(D, (r * 0.9, r * 0.95, z), (r * 1.6, r * 1.2, z - 0.2), 0.25, sym=True)


@model('cater_3', 'enemy', 'Silk Viper', 'cater', 3, names=['Cabbage Biter', 'Silk Viper'], bob=(0.03, 1.4))
def cater_3(m):
    b = m.part('Base')
    for (x, y, z, r) in ((0.55, 0.6, -1.9, 0.58), (-0.35, 0.62, -1.25, 0.64), (0, 0.68, -0.4, 0.7)):
        _seg(b, (x, y, z), r, spots=True, legs=False)
    n = m.part('Neck', (0, 1.1, -0.1), Rot('Z', 6, 1.2))
    for (y, z, r) in ((1.55, 0.05, 0.64), (2.45, 0.1, 0.6), (3.25, 0.3, 0.56)):
        _seg(n, (0, y, z), r, legs=False)
        bx(n, B3, (0, y, z + r * 0.8), (r * 0.5, 0.3, 0.1))
    h = m.part('Head', (0, 3.6, 0.45), Rot('X', 8, 1.6, phase=0.2), parent='Neck')
    h.plate(B, 'XY', [(-1.5, 3.4), (-1.3, 4.6), (0, 5.1), (1.3, 4.6), (1.5, 3.4), (0, 3.0)], 0.1, 0.35)
    h.plate(B3, 'XY', [(-1.15, 3.55), (-1.0, 4.45), (0, 4.85), (1.0, 4.45), (1.15, 3.55), (0, 3.25)], 0.36, 0.42)
    bx(h, B2, (0.85, 4.25, 0.45), (0.22, 0.22, 0.05), sym=True)
    bx(h, B, (0, 4.1, 0.95), (0.75, 0.6, 0.5))
    eye(h, 0.37, 4.25, 1.45, 0.3)
    bx(h, D, (0, 3.7, 1.47), (0.4, 0.08, 0.04))
    h.spike(W, (0.2, 3.65, 1.4), (0.2, 3.25, 1.5), 0.14, sym=True)
    h.chain(W, [(0.6, 3.8, 0.7), (1.2, 3.2, 1.0), (1.6, 2.6, 0.9)], 0.04, 0.04, step=0.15, sym=True)


@model('cater_4', 'enemy', 'Hydra Larva', 'cater', 4, names=['Hydra Larva'], bob=(0.04, 0.9))
def cater_4(m):
    b = m.part('Body')
    _seg(b, (0, 0.9, -0.4), 0.95, spikes=D)
    _seg(b, (0, 0.76, -1.6), 0.8)
    _seg(b, (0, 0.58, -2.6), 0.6)
    b.spike(G, (0, 0.8, -2.9), (0, 1.4, -3.5), 0.3)
    hc = m.part('HeadC', (0, 1.5, 0.3), Rot('X', 6, 1.3))
    hc.chain(B, [(0, 1.5, 0.3), (0, 2.4, 0.7), (0, 3.0, 1.0)], 0.45, 0.4, step=0.35)
    _cat_head(hc, (0, 3.45, 1.15), 0.85, 0.3)
    crown(hc, 0, 4.3, 1.1, 0.5, 0.45)
    hs = m.pair('Head', (0.6, 1.4, 0.2), Rot('Z', 10, 1.3, rphase=0.5))
    hs.chain(B, [(0.6, 1.4, 0.2), (1.3, 2.0, 0.6), (1.6, 2.4, 0.9)], 0.4, 0.34, step=0.3)
    hs.vsphere(B, (1.75, 2.7, 1.1), (0.7, 0.65, 0.6), n=3)
    bx(hs, B, (1.75, 2.65, 1.55), (0.58, 0.45, 0.12))
    eyes2(hs, 1.75, 2.75, 1.65, 0.24, 0.3)
    bx(hs, B2, (1.75, 3.35, 1.0), (0.18, 0.12, 0.18))


# ============================================================================ SPARK WASPS (bolt)
def _wasp_core(g, y=2.4, s=1.0, es=0.33):
    g.vsphere(B, (0, y, 0.1), (0.75 * s, 0.7 * s, 0.7 * s), n=3)
    bx(g, B3, (0, y, 0.1), (0.78 * s, 0.12, 0.5 * s))
    bx(g, B, (0, y + 0.35 * s, 1.0 * s), (0.85 * s, 0.75 * s, 0.5 * s))
    eye(g, 0.42 * s, y + 0.45 * s, 1.5 * s, es)
    g.spike(D, (0.3 * s, y - 0.15 * s, 1.45 * s), (0.1 * s, y - 0.45 * s, 1.75 * s), 0.18, sym=True)
    for z in (0.3, -0.1):
        g.chain(D, [(0.4 * s, y - 0.5 * s, z), (0.6 * s, y - 1.2 * s, z + 0.2), (0.5 * s, y - 1.8 * s, z + 0.3)], 0.08, 0.07, step=0.18, sym=True)


def _wasp_abd(g, y=2.1, s=1.0, k2=B3, stinger=G, spikes=False):
    for i, (z, dy, r) in enumerate(((-0.8, 0, 0.75), (-1.45, -0.25, 0.68), (-2.0, -0.5, 0.5))):
        bx(g, B if i % 2 == 0 else k2, (0, y + dy * s, z * s), (r * s, r * 0.9 * s, 0.3 * s))
        if spikes:
            g.spike(D, (0, y + dy * s + r * 0.8 * s, z * s), (0, y + dy * s + r * 1.5 * s, z * s - 0.3), 0.3)
    g.spike(stinger, (0, y - 0.65 * s, -2.3 * s), (0, y - 1.0 * s, -3.1 * s), 0.35 * s)


def _wasp_wing(w, x0, y0, s=1.0, z=0.0, edge=G):
    p = [(x0, y0), (x0 + 1.3 * s, y0 + 1.4 * s), (x0 + 2.3 * s, y0 + 1.6 * s), (x0 + 2.6 * s, y0 + 1.0 * s), (x0 + 0.5 * s, y0 - 0.2 * s)]
    w.plate(B2, 'XY', p, z - 0.08, z + 0.04)
    w.st(D, (x0 + 0.1, y0 + 0.05, z + 0.06), (x0 + 2.3 * s, y0 + 1.4 * s, z + 0.06), 0.1, 0.04)
    w.st(edge, (x0 + 1.5 * s, y0 + 1.55 * s, z + 0.06), (x0 + 2.55 * s, y0 + 1.05 * s, z + 0.06), 0.12, 0.04)


@model('wasp_1', 'enemy', 'Spark Gnat', 'wasp', 1, names=['Spark Gnat'], bob=(0.3, 2.0))
def wasp_1(m):
    g = m.part('Body')
    _wasp_core(g); _wasp_abd(g)
    g.chain(D, [(0.3, 3.3, 1.2), (0.6, 4.0, 1.6)], 0.07, 0.06, step=0.15, sym=True)
    bx(g, G, (0.62, 4.08, 1.65), (0.13, 0.13, 0.13), sym=True)
    _wasp_wing(m.pair('Wing', (0.5, 3.0, 0.0), Rot('Z', 35, 12.0)), 0.5, 3.0)


@model('wasp_2', 'enemy', 'Static Sting', 'wasp', 2, names=['Static Sting'], bob=(0.25, 1.8))
def wasp_2(m):
    g = m.part('Body')
    _wasp_core(g)
    bx(g, B3, (0, 3.2, 1.0), (0.9, 0.14, 0.55))
    g.spike(D, (0.5, 3.3, 0.9), (0.9, 4.0, 0.6), 0.3, sym=True)
    g.spike(D, (0, 3.3, 0.9), (0, 4.1, 0.7), 0.3)
    g.ob(B3, (0.75, 2.4, 0.1), (0.1, 0.45, 0.45), rot=(0, 0, 0.2), sym=True)
    a = m.part('Abdomen', (0, 2.1, -0.5), Rot('X', 10, 3.0))
    segs = [((0, 2.0, -0.9), 0.8), ((0, 1.3, -1.5), 0.75), ((0, 0.7, -1.2), 0.62), ((0, 0.55, -0.4), 0.48)]
    for i, (c, r) in enumerate(segs):
        bx(a, B if i % 2 == 0 else B3, c, (r, r * 0.85, r * 0.85))
        a.spike(D, (r * 0.8, c[1], c[2]), (r * 1.5, c[1] + 0.2, c[2] - 0.2), 0.25, sym=True)
    a.spike(D, (0, 2.6, -1.0), (0, 3.4, -1.5), 0.35)
    a.spike(G, (0, 0.6, 0.0), (0, 0.95, 1.2), 0.45)
    bx(a, W, (0, 0.97, 1.25), (0.08, 0.08, 0.08))
    _wasp_wing(m.pair('Wing', (0.55, 3.0, 0.0), Rot('Z', 32, 12.0)), 0.55, 3.0, 0.8)


@model('wasp_3', 'enemy', 'Volt Hornet', 'wasp', 3, names=['Volt Hornet', 'Arc Wasp'], bob=(0.35, 2.4))
def wasp_3(m):
    g = m.part('Body')
    _wasp_core(g, 2.5, 0.95, 0.32)
    for i, (z, y, r) in enumerate(((-0.8, 2.45, 0.6), (-1.5, 2.35, 0.55), (-2.2, 2.25, 0.45), (-2.8, 2.15, 0.32))):
        bx(g, B if i % 2 == 0 else B3, (0, y, z), (r, r * 0.8, 0.32))
    g.spike(G, (0, 2.1, -3.0), (0, 2.0, -4.0), 0.3)
    g.plate(D, 'ZY', [(-0.6, 3.0), (-1.8, 3.4), (-1.6, 2.9)], -0.05, 0.05)
    pts = [(0.3, 3.3, 1.2), (0.7, 3.9, 1.1), (0.5, 4.2, 1.4), (1.0, 4.9, 1.3)]
    for a_, b_ in zip(pts[:-1], pts[1:]):
        g.st(G, a_, b_, 0.14, 0.14, sym=True)
    w = m.pair('Wing', (0.5, 3.0, 0.0), Rot('Z', 22, 14.0))
    for (z0, ln, k) in ((0.3, 3.6, B2), (-0.5, 3.0, B2)):
        w.plate(k, 'XZ', [(0.5, z0 + 0.2), (ln * 0.7, z0 - 0.1), (ln, z0 - 0.5), (ln * 0.9, z0 - 0.85), (0.5, z0 - 0.3)], 3.0, 3.08)
        w.st(D, (0.6, 3.1, z0 - 0.05), (ln * 0.95, 3.1, z0 - 0.6), 0.08, 0.04, up=(0, 1, 0))
        w.st(G, (ln * 0.75, 3.11, z0 - 0.2), (ln, 3.11, z0 - 0.55), 0.12, 0.04, up=(0, 1, 0))


@model('wasp_4', 'enemy', 'Storm Stinger', 'wasp', 4, names=['Storm Stinger'], bob=(0.25, 1.4))
def wasp_4(m):
    g = m.part('Body')
    _wasp_core(g, 2.4, 1.15, 0.38)
    crown(g, 0, 3.55, 1.15, 0.85, 0.75, 5)
    for x in (-0.6, 0.6):
        pts = [(x, 3.9, 1.5), (x * 1.6, 4.4, 1.7), (x * 1.3, 4.5, 1.8), (x * 1.9, 5.1, 1.9)]
        for a_, b_ in zip(pts[:-1], pts[1:]):
            g.st(G, a_, b_, 0.14, 0.14)
    a = m.part('Abdomen', (0, 2.3, -0.6), Rot('X', 8, 2.0))
    segs = [((0, 2.5, -1.0), 0.85), ((0, 3.3, -1.75), 0.8), ((0, 4.3, -2.0), 0.66), ((0, 5.2, -1.6), 0.52)]
    for i, (c, r) in enumerate(segs):
        bx(a, B if i % 2 == 0 else D, c, (r, r * 0.85, r * 0.85))
        bx(a, G, c, (r * 1.04, 0.08, r * 0.9))
    a.spike(K, (0, 5.5, -1.2), (0, 5.8, 0.0), 0.5)
    bx(a, G, (0, 5.82, 0.05), (0.15, 0.15, 0.15))
    w = m.pair('Wing', (0.6, 3.1, 0.0), Rot('Z', 25, 9.0))
    _wasp_wing(w, 0.6, 3.1, 1.15, 0.0)
    w.st(G, (1.2, 3.4, 0.08), (1.9, 3.9, 0.08), 0.1, 0.04)
    w.st(G, (1.9, 3.9, 0.08), (2.0, 3.4, 0.08), 0.1, 0.04)
    w.st(G, (2.0, 3.4, 0.08), (2.8, 4.0, 0.08), 0.1, 0.04)


# ============================================================================ MAGMA SLUGS (flame)
def _slug_body(g, L=2.0):
    bx(g, B2, (0, 0.25, -0.4), (0.95, 0.25, L))
    bx(g, B, (0, 0.85, -0.5), (0.88, 0.55, L - 0.3))
    g.spike(B, (0, 0.7, -L - 0.6), (0, 0.45, -L - 1.6), 1.6, 1.0)
    g.vsphere(B, (0, 1.5, 1.35), (0.95, 0.85, 0.75), n=3)
    bx(g, B, (0, 1.45, 1.95), (0.8, 0.6, 0.15))
    bx(g, D, (0, 1.15, 2.12), (0.45, 0.12, 0.04))
    bx(g, G, (0, 1.15, 2.15), (0.3, 0.05, 0.03))
    pts = [(0.89, 0.8, 1.2), (0.89, 1.1, 0.4), (0.89, 0.7, -0.4), (0.89, 1.0, -1.2), (0.89, 0.7, -1.8)]
    for a_, b_ in zip(pts[:-1], pts[1:]):
        g.st(G, a_, b_, 0.14, 0.06, up=(1, 0, 0), sym=True)


def _slug_stalks(m, tip=(0.7, 3.0, 1.6), r=0.36, back=0.0):
    return _snail_stalks(m, base=(0.35, 2.1, 1.3), tip=(tip[0], tip[1], tip[2] - back), r=r)


@model('slug_1', 'enemy', 'Hot Slug', 'slug', 1, names=['Hot Slug'], bob=(0.04, 1.2))
def slug_1(m):
    g = m.part('Body'); _slug_body(g)
    for z in (0.3, -0.6, -1.4):
        bx(g, G, (0.3, 1.42, z), (0.15, 0.05, 0.15), sym=True)
    _slug_stalks(m)


@model('slug_2', 'enemy', 'Steam Slug', 'slug', 2, names=['Steam Slug'], bob=(0.04, 1.0))
def slug_2(m):
    g = m.part('Body'); _slug_body(g, 2.1)
    for i, z in enumerate((0.4, -0.6, -1.6)):
        g.ob(B3, (0, 1.5, z), (0.95, 0.22, 0.45), rot=(-0.3, 0, 0))
        g.ob(B3, (0.85, 1.05, z - 0.1), (0.2, 0.4, 0.4), rot=(0, 0, 0.3), sym=True)
    v = m.part('Vent', (0, 1.7, -0.9), Rot('X', 5, 4.0))
    for x in (-0.45, 0.45):
        bx(v, D, (x, 2.2, -0.9), (0.22, 0.55, 0.22))
        bx(v, B2, (x, 2.78, -0.9), (0.3, 0.08, 0.3))
        bx(v, G, (x, 2.85, -0.9), (0.16, 0.06, 0.16))
    _slug_stalks(m, r=0.34)


@model('slug_3', 'enemy', 'Ember Brute', 'slug', 3, names=['Boiler Brute', 'Ember Brute'], bob=(0.06, 2.4))
def slug_3(m):
    g = m.part('Body'); _slug_body(g, 2.2)
    g.spike(G, (0, 0.75, -3.0), (0, 1.4, -4.0), 0.9, 0.6)
    g.spike(B2, (0, 0.7, -2.8), (0, 0.9, -3.6), 1.2, 0.8)
    for z in (0.5, -0.7):
        g.spike(B2, (0, 1.35, z), (0, 2.1, z - 0.6), 0.5, 0.3)
    f = m.pair('Fin', (0.55, 1.4, -0.4), Rot('Z', 18, 5.0))
    f.plate(B2, 'XY', [(0.55, 1.3), (1.6, 2.2), (2.4, 3.3), (2.0, 1.9), (2.6, 2.3), (1.6, 1.2)], -0.5, -0.38)
    f.plate(G, 'XY', [(0.8, 1.45), (1.6, 2.0), (2.0, 2.6), (1.5, 1.45)], -0.36, -0.3)
    _slug_stalks(m, tip=(0.85, 2.85, 0.9), r=0.34)


@model('slug_4', 'enemy', 'Lava Leech', 'slug', 4, names=['Lava Leech'], bob=(0.05, 1.0))
def slug_4(m):
    b = m.part('Body')
    bx(b, B2, (0, 0.3, -0.2), (1.1, 0.3, 1.3))
    b.vsphere(B, (0, 1.3, 0.1), (1.0, 1.1, 0.95), n=3)
    for y in (0.9, 1.6):
        bx(b, B3, (0, y, 0.1), (1.03, 0.1, 0.98))
    h = m.part('Head', (0, 2.2, 0.2), Rot('X', 6, 1.2))
    h.vsphere(B, (0, 3.2, 0.5), (0.95, 1.0, 0.9), n=3)
    bx(h, B, (0, 3.1, 1.25), (0.85, 0.75, 0.15))
    h.ring_xy(D, 0, 2.95, 0.3, 0.62, 1.38, 1.5, n=8)
    bx(h, G, (0, 2.95, 1.42), (0.32, 0.32, 0.04))
    for i in range(8):
        a = 2 * math.pi * (i + 0.5) / 8
        h.spike(W, (0.55 * math.cos(a), 2.95 + 0.55 * math.sin(a), 1.5), (0.3 * math.cos(a), 2.95 + 0.3 * math.sin(a), 1.55), 0.12)
    eye(h, 0.42, 3.85, 1.38, 0.26)
    bx(h, K, (0, 4.25, 0.5), (0.7, 0.15, 0.6))
    for i in range(5):
        a = math.radians(-60 + 30 * i)
        h.spike(B3, (0.55 * math.sin(a), 4.3, 0.5), (0.9 * math.sin(a), 5.0 + 0.2 * (i == 2), 0.5), 0.35)
    bx(h, G, (0, 4.3, 1.12), (0.15, 0.12, 0.05))
    t = m.part('Tail', (0, 0.6, -1.2), Rot('Y', 10, 1.2))
    for i, (z, r) in enumerate(((-1.6, 0.6), (-2.4, 0.48), (-3.0, 0.36))):
        bx(t, B if i % 2 == 0 else B3, (0, r, z), (r, r, 0.4))
        bx(t, G, (r + 0.01, r, z), (0.04, r * 0.4, 0.2), sym=True)


# ============================================================================ WEED CREEPERS (roots)
def _bulb(g, c=(0, 1.35, 0), r=(1.1, 1.0, 1.0), es=0.32):
    g.vsphere(B, c, r, n=3)
    zf = c[2] + r[2]
    bx(g, B, (c[0], c[1] - 0.05, zf - 0.15), (r[0] * 0.78, r[1] * 0.62, 0.17))
    eye(g, c[0] + r[0] * 0.38, c[1] + 0.15, zf, es)
    bx(g, D, (c[0], c[1] - r[1] * 0.42, zf + 0.03), (0.4, 0.1, 0.04))
    for x in (-0.2, 0.2):
        bx(g, W, (c[0] + x, c[1] - r[1] * 0.5, zf + 0.05), (0.07, 0.07, 0.03))


def _roots(g, n=3, r=0.7, y=0.6, ln=1.2, k=B3, rot0=90):
    for i in range(n):
        a = math.radians(rot0 + 360 / n * i)
        cs, sn = math.cos(a), math.sin(a)
        g.chain(k, [(r * cs, y, r * sn), (r * 1.6 * cs, y * 0.4, r * 1.6 * sn), (r * 1.6 * cs + ln * 0.3 * cs, 0.08, r * 1.6 * sn + ln * 0.3 * sn)], 0.22, 0.12, step=0.25)


@model('weed_1', 'enemy', 'Sneaky Sprout', 'weed', 1, names=['Sneaky Sprout'], bob=(0.08, 1.2))
def weed_1(m):
    g = m.part('Body')
    _bulb(g)
    bx(g, B2, (0, 2.35, 0), (0.35, 0.12, 0.35))
    _roots(g)
    bd = m.part('Bud', (0, 2.4, 0), Rot('Z', 8, 2.0))
    bd.chain(B2, [(0, 2.4, 0), (0.05, 3.1, 0.1)], 0.1, 0.09, step=0.18)
    bd.vsphere(G, (0.05, 3.35, 0.1), (0.3, 0.3, 0.3), n=2)
    l = m.pair('Leaf', (0.25, 2.3, 0), Rot('Z', 12, 1.4, rphase=0.5))
    l.taper(B2, (0.25, 2.3, 0), (1.9, 3.2, 0.2), 0.9, 0.15, 0.2, 0.1, up=(0, 0, 1))
    l.st(D, (0.35, 2.36, 0.1), (1.6, 3.05, 0.25), 0.08, 0.05)


@model('weed_2', 'enemy', 'Hidden Bindweed', 'weed', 2, names=['Hidden Bindweed'], bob=(0.06, 1.0))
def weed_2(m):
    g = m.part('Body')
    _bulb(g, (0, 1.4, 0), (1.15, 1.05, 1.0))
    pts = []
    for i in range(9):
        a = math.radians(20 + 75 * i)
        pts.append((1.18 * math.cos(a), 0.6 + 0.2 * i, 1.03 * math.sin(a) * (1 if math.sin(a) < 0.3 else 1.0)))
    pts = [p for p in pts if p[2] < 0.35]
    for a_, b_ in zip(pts[:-1], pts[1:]):
        g.st(B2, a_, b_, 0.22, 0.18)
    for p in pts[::2]:
        g.spike(D, p, (p[0] * 1.6, p[1] + 0.2, p[2] * 1.6), 0.25)
    _roots(g, 4, 0.75, rot0=45)
    t = m.part('Top', (0, 2.4, 0), Rot('Z', 7, 1.6))
    t.chain(B2, [(0, 2.35, 0), (0.1, 3.0, -0.1)], 0.13, 0.11, step=0.2)
    t.vcone(B2, (0.1, 0, -0.1), 0.38, 0.12, 3.0, 3.9, n=3)
    t.spike(G, (0.1, 3.85, -0.1), (0.1, 4.3, -0.1), 0.2)
    a = m.pair('Arm', (0.95, 1.5, 0.2), Rot('Z', 15, 1.8, rphase=0.5))
    vp = [(0.95, 1.5, 0.2), (1.8, 1.9, 0.5), (2.3, 2.7, 0.6), (2.0, 3.3, 0.7)]
    a.chain(B2, vp, 0.18, 0.11, step=0.22)
    for p in vp[1:3]:
        a.spike(D, p, (p[0] + 0.4, p[1] - 0.2, p[2] + 0.1), 0.18)
    a.spike(G, vp[-1], (1.6, 3.6, 0.8), 0.2)


@model('weed_3', 'enemy', 'Fence Creeper', 'weed', 3, names=['Fence Creeper', 'Deep Thistle'], bob=(0.25, 1.6))
def weed_3(m):
    g = m.part('Body')
    g.vsphere(B, (0, 1.55, 0.1), (0.95, 0.95, 0.9), n=3)
    g.spike(B, (0, 1.4, -0.6), (0, 1.1, -1.8), 1.3, 1.1)
    bx(g, B, (0, 1.5, 0.85), (0.75, 0.6, 0.15))
    eye(g, 0.36, 1.68, 1.0, 0.3)
    bx(g, D, (0, 1.1, 1.03), (0.35, 0.08, 0.04))
    bx(g, B2, (0, 2.45, 0.1), (0.3, 0.12, 0.3))
    for z in (-0.9, -1.4):
        bx(g, G, (0.6, 1.4, z), (0.04, 0.06, 0.15), sym=True)
    r = m.part('Rotor', (0, 2.5, 0.1), Spin('Y', 420))
    r.chain(D, [(0, 2.5, 0.1), (0, 2.95, 0.1)], 0.1, 0.1, step=0.15)
    for sg in (1, -1):
        poly = [(sg * 0.15, -0.15), (sg * 1.7, -0.45), (sg * 2.4, -0.05), (sg * 1.8, 0.45), (sg * 0.15, 0.3)]
        r.plate(B2, 'XZ', [(u, v + 0.1) for (u, v) in poly], 3.0, 3.1)
        r.st(G, (sg * 0.3, 3.12, 0.1), (sg * 2.2, 3.12, 0.05), 0.12, 0.04, up=(0, 1, 0))
    bx(r, G, (0, 3.08, 0.1), (0.2, 0.1, 0.2))
    l = m.pair('Leg', (0.45, 0.9, 0.0), Rot('X', 25, 4.0, rphase=0.5))
    l.chain(B3, [(0.45, 0.9, 0.0), (0.7, 0.45, 0.2), (0.75, 0.1, 0.45)], 0.2, 0.14, step=0.2)
    l.chain(B3, [(0.75, 0.1, 0.45), (1.0, 0.05, 0.7)], 0.1, 0.08, step=0.15)


@model('weed_4', 'enemy', 'Bramble Nest', 'weed', 4, names=['Bramble Nest'], bob=(0.04, 0.9))
def weed_4(m):
    g = m.part('Body')
    bx(g, B, (0, 0.95, 0.2), (1.2, 0.55, 1.1))
    bx(g, D, (0, 1.35, 0.25), (0.95, 0.2, 0.85))
    bx(g, G, (0, 1.48, 0.45), (0.4, 0.06, 0.5))
    for i in range(6):
        x = -0.9 + 0.36 * i
        g.spike(W, (x, 1.45, 1.22), (x, 1.85, 1.25), 0.18)
    for z in (0.7, 0.2, -0.3):
        g.spike(W, (1.22, 1.45, z), (1.25, 1.85, z), 0.18, sym=True)
    _roots(g, 4, 0.8, 0.55, rot0=45)
    j = m.part('Jaw', (0, 1.5, -0.7), Rot('X', -14, 2.0))
    j.vsphere(B, (0, 2.05, 0.2), (1.22, 0.55, 1.12), n=2)
    bx(j, B, (0, 2.1, 1.18), (0.95, 0.4, 0.15))
    eye(j, 0.42, 2.2, 1.33, 0.28)
    for i in range(6):
        x = -0.9 + 0.36 * i
        j.spike(W, (x, 1.6, 1.25), (x, 1.25, 1.28), 0.18)
    bx(j, K, (0, 2.65, 0.1), (0.7, 0.12, 0.6))
    for i in range(5):
        a = math.radians(-60 + 30 * i)
        j.spike(K, (0.6 * math.sin(a), 2.7, 0.1 - 0.1 * math.cos(a)), (0.9 * math.sin(a), 3.3 + 0.25 * (i == 2), 0.0), 0.28)
    bx(j, G, (0, 2.72, 0.72), (0.14, 0.12, 0.04))
    l = m.pair('Leaf', (0.6, 1.2, -0.8), Rot('Z', 10, 1.2, rphase=0.5))
    l.taper(B2, (0.6, 1.2, -0.8), (2.2, 2.4, -1.3), 1.0, 0.15, 0.25, 0.1, up=(0, 0, 1))
    l.st(D, (0.7, 1.28, -0.75), (1.9, 2.2, -1.2), 0.08, 0.05)


# ============================================================================ HIDDEN "?"
@model('hidden', 'hidden', 'Hidden Pest', cols={B: '#2A2F3A', B2: '#2E7A3A', B3: '#1F4A25', E: '#FFE14A', G: '#B8FF7A'}, bob=(0.05, 0.8))
def hidden(m):
    g = m.part('Bug')
    g.vsphere(B, (0, 0.85, 0), (1.15, 0.75, 1.0), n=3)
    bx(g, B, (0, 0.85, 0.85), (0.9, 0.45, 0.15))
    eye(g, 0.42, 0.95, 1.0, 0.3, brow=False)
    for z in (0.4, -0.4):
        bx(g, D, (1.0, 0.15, z), (0.18, 0.15, 0.18), sym=True)
    lf = m.part('Leaf', (0, 1.4, -1.6), Rot('Z', 4, 0.8))
    lf.ob(B2, (0, 1.95, 0), (1.9, 0.12, 1.7), rot=(0.12, 0, 0))
    lf.ob(B2, (1.75, 1.45, 0), (0.6, 0.1, 1.5), rot=(0, 0, -0.9), sym=True)
    lf.ob(B2, (0, 1.65, 1.7), (1.3, 0.1, 0.45), rot=(0.65, 0, 0))
    lf.st(B3, (0, 2.1, -1.6), (0, 2.08, 1.55), 0.16, 0.05, up=(0, 1, 0))
    for z in (-0.8, 0.2):
        lf.st(B3, (0, 2.08, z), (1.4, 1.9, z + 0.6), 0.1, 0.05, up=(0, 1, 0), sym=True)
    lf.chain(B3, [(0, 2.0, -1.7), (0, 2.4, -2.2), (0.25, 2.9, -2.3)], 0.12, 0.1, step=0.18)
    cy = 3.55
    for i in range(9):
        a = math.radians(160 - 32 * i)
        bx(lf, G, (0.55 * math.cos(a), cy + 0.5 * math.sin(a), 0.2), (0.15, 0.15, 0.12))
    bx(lf, G, (0.05, 2.85, 0.2), (0.15, 0.2, 0.12))
    bx(lf, G, (0, 2.38, 0.2), (0.16, 0.13, 0.12))


# ============================================================================ TOWER BOSSES (one per tower)
@model('boss_cyber', 'boss', 'Dandelion Weed King', tower='cyber', bob=(0.1, 0.7),
       cols={B: '#FFD23F', B2: '#3E9B3A', B3: '#FF9A1F', E: '#FF3B2F', G: '#FFF27A'})
def boss_cyber(m):
    g = m.part('Body')
    g.taper(B2, (0, 0.6, 0), (0, 6.8, 0.3), 2.4, 2.2, 1.5, 1.4, up=(0, 0, 1))
    bx(g, G, (0, 3.4, 1.12), (0.14, 1.9, 0.05))
    for i in range(7):
        a = math.radians(15 + 360 / 7 * i)
        cs, sn = math.cos(a), math.sin(a)
        tip = (3.8 * cs, 0.35, 3.8 * sn)
        g.taper(B2, (0.7 * cs, 1.8, 0.7 * sn), tip, 1.5, 0.25, 0.35, 0.18, up=(0, 1, 0))
        mid = lerp((0.7 * cs, 1.8, 0.7 * sn), tip, 0.5)
        g.spike(B2, mid, (mid[0] - 0.7 * sn, mid[1] + 0.1, mid[2] + 0.7 * cs), 0.5, 0.18)
    bx(g, D, (0, 0.35, 0), (1.5, 0.35, 1.5))
    for i in range(4):
        a = math.radians(45 + 90 * i)
        cs, sn = math.cos(a), math.sin(a)
        g.chain(D, [(1.2 * cs, 0.5, 1.2 * sn), (2.3 * cs, 0.3, 2.3 * sn), (3.0 * cs, 0.1, 3.0 * sn)], 0.4, 0.2, step=0.4)
    cy, cz = 9.0, 0.6
    h = m.part('Head', (0, 6.8, 0.3), Rot('Z', 4, 0.8))
    bx(h, B2, (0, cy, cz - 0.55), (1.8, 1.8, 0.3))
    for i in range(14):
        a = 2 * math.pi * i / 14
        d0, d1 = math.cos(a), math.sin(a)
        h.taper(B, (1.2 * d0, cy + 1.2 * d1, cz - 0.1), (4.0 * d0, cy + 4.0 * d1, cz - 0.5), 1.05, 0.35, 0.75, 0.25, up=(0, 0, 1))
        a2 = a + math.pi / 14
        e0, e1 = math.cos(a2), math.sin(a2)
        h.taper(B3, (1.0 * e0, cy + 1.0 * e1, cz + 0.2), (2.9 * e0, cy + 2.9 * e1, cz), 0.8, 0.3, 0.55, 0.2, up=(0, 0, 1))
    h.vsphere(B3, (0, cy, cz + 0.4), (1.75, 1.75, 0.7), n=4)
    bx(h, B3, (0, cy, cz + 1.0), (1.45, 1.25, 0.15))
    zf = cz + 1.15
    eye(h, 0.68, cy + 0.38, zf, 0.46)
    bx(h, D, (0, cy - 0.78, zf + 0.04), (0.8, 0.24, 0.06))
    for x in (-0.5, -0.17, 0.17, 0.5):
        bx(h, W, (x, cy - 0.62, zf + 0.1), (0.1, 0.09, 0.04))
    cr = m.part('Crown', (0, cy + 1.7, cz - 0.3), Rot('Z', 6, 1.6), parent='Head')
    base = (0, cy + 1.9, cz - 0.4)
    crown(cr, 0, cy + 1.75, cz - 0.1, 0.9, 0.7, 5)
    dirs = [(0, 1, 0)] + [(math.sin(t) * math.cos(p), math.cos(t), math.sin(t) * math.sin(p))
                          for t in (math.radians(40), math.radians(70)) for p in [math.radians(x) for x in range(0, 360, 72)]]
    for i, d in enumerate(dirs):
        tip = (base[0] + d[0] * 2.4, base[1] + 0.6 + d[1] * 2.4, base[2] + d[2] * 2.0 - 0.4)
        cr.chain(D, [base, tip], 0.07, 0.06, step=0.3)
        bx(cr, W, tip, (0.28, 0.28, 0.28))
        bx(cr, W, (tip[0] + d[0] * 0.3, tip[1] + 0.3, tip[2] + d[2] * 0.3), (0.13, 0.13, 0.13))
    a = m.pair('Arm', (1.0, 5.2, 0.3), Rot('Z', 9, 1.0, rphase=0.5))
    a0, a1 = (1.0, 5.2, 0.3), (4.4, 6.9, 1.4)
    a.taper(B2, a0, a1, 1.3, 0.3, 0.35, 0.2, up=(0, 0, 1))
    for t in (0.25, 0.45, 0.65, 0.85):
        p = lerp(a0, a1, t)
        a.spike(B2, p, (p[0] + 0.15, p[1] - 0.9 * (1 - t) - 0.3, p[2]), 0.5, 0.2)
    a.st(D, (1.2, 5.35, 0.5), (4.1, 6.8, 1.5), 0.12, 0.08)
    bx(a, G, (4.5, 7.0, 1.45), (0.32, 0.32, 0.32))


@model('boss_gaming', 'boss', 'Thistle Tyrant', tower='gaming', bob=(0.08, 0.8),
       cols={B: '#8E3FD1', B2: '#3F7D3A', B3: '#C9A2FF', E: '#FFC53D', G: '#FF7A45'})
def boss_gaming(m):
    g = m.part('Body')
    g.vsphere(B2, (0, 3.0, -1.0), (2.6, 2.0, 3.2), n=4)
    bx(g, D, (0, 1.2, -1.0), (2.3, 0.3, 2.9))
    bx(g, D, (0, 5.0, -1.0), (0.15, 0.15, 2.8))
    for z in (-3.0, -1.8, -0.6):
        for x, y in ((0.9, 4.75), (1.9, 4.1)):
            g.spike(D, (x, y, z), (x * 1.35, y + 1.1, z - 0.4), 0.5, sym=True)
    bx(g, G, (0, 5.08, -1.9), (0.6, 0.05, 0.6))
    bx(g, D, (0, 5.12, -1.9), (0.12, 0.04, 0.45))
    for i in range(5):
        a = math.radians(-50 + 25 * i)
        g.spike(B, (0, 4.6, -3.6), (2.4 * math.sin(a), 4.6 + 1.8 * math.cos(a), -4.6), 0.5)
    g.vsphere(B2, (0, 4.4, -3.6), (0.8, 0.6, 0.7), n=2)
    for i, z in enumerate((0.8, -0.8, -2.4)):
        lp = [(2.2, 2.0, z), (3.3, 2.0, z + 0.3), (3.7, 0.15, z + 0.6)]
        g.chain(B2, lp, 0.35, 0.22, step=0.35, sym=True)
        g.spike(D, lp[1], (lp[1][0] + 0.3, lp[1][1] + 0.8, lp[1][2]), 0.3, sym=True)
        bx(g, D, (3.7, 0.12, z + 0.75), (0.3, 0.12, 0.4), sym=True)
    h = m.part('Head', (0, 3.0, 1.8), Rot('X', 4, 0.9))
    bx(h, B2, (0, 3.2, 2.9), (1.75, 1.4, 1.1))
    bx(h, B2, (0, 3.2, 3.95), (1.45, 1.1, 0.12))
    eye(h, 0.75, 3.4, 4.07, 0.5)
    for x in (-0.9, -0.3, 0.3, 0.9):
        h.spike(D, (x, 2.35, 4.0), (x, 1.75, 4.15), 0.3)
    h.vsphere(B2, (0, 4.9, 2.6), (1.0, 0.6, 0.9), n=2)
    crown(h, 0, 4.75, 2.6, 1.0, 0.5, 5, gem=False)
    for i in range(7):
        a = math.radians(-60 + 20 * i)
        h.spike(B, (0, 5.2, 2.5), (2.4 * math.sin(a), 5.2 + 2.6 * math.cos(a), 2.3), 0.55)
        h.spike(B3, (0, 5.2, 2.7), (1.6 * math.sin(a), 5.2 + 1.8 * math.cos(a), 2.6), 0.3)
    p = m.pair('Pincer', (0.9, 2.6, 3.6), Rot('Y', 10, 1.5), parent='Head')
    pp = [(0.9, 2.6, 3.6), (2.2, 2.7, 4.8), (2.3, 2.8, 6.0), (1.2, 2.9, 6.9)]
    p.chain(B2, pp, 0.45, 0.22, step=0.38)
    p.spike(D, (2.1, 2.7, 5.2), (1.2, 2.7, 5.4), 0.32)
    p.spike(D, (2.0, 2.8, 6.2), (1.2, 2.8, 6.0), 0.26)
    p.spike(D, (2.3, 2.8, 5.6), (3.0, 3.3, 5.5), 0.3)
    bx(p, G, (1.15, 2.9, 6.95), (0.2, 0.2, 0.2))


@model('boss_hacking', 'boss', 'Bog Toad-Snail', tower='hacking', bob=(0.06, 0.6),
       cols={B: '#4E7A3A', B2: '#7C5CFF', B3: '#C9D98A', E: '#FFE14A', G: '#D07BFF'})
def boss_hacking(m):
    g = m.part('Body')
    g.vsphere(B, (0, 2.6, 0), (3.0, 2.4, 2.8), n=4)
    bx(g, B3, (0, 1.9, 1.9), (2.0, 1.2, 0.9))
    bx(g, B, (0, 3.6, 1.7), (2.4, 1.0, 1.2))
    bx(g, D, (0, 2.95, 2.88), (2.2, 0.12, 0.06))
    for (x, y) in ((1.4, 4.5), (2.4, 3.2), (1.0, 3.9), (2.2, 1.9)):
        bx(g, G, (x * 1.05, y, -1.0 - 0.3 * x), (0.22, 0.22, 0.22), sym=True)
    g.vsphere(B, (1.3, 4.9, 2.3), (0.95, 0.9, 0.9), n=3, sym=True)
    eye(g, 1.3, 4.95, 3.15, 0.52)
    g.vsphere(B, (2.4, 1.3, -1.2), (0.95, 1.1, 1.6), n=3, sym=True)
    bx(g, B3, (2.9, 0.15, 0.4), (0.7, 0.15, 0.6), sym=True)
    g.chain(B, [(2.3, 2.0, 1.4), (2.8, 1.0, 2.0), (2.8, 0.2, 2.3)], 0.45, 0.35, step=0.4, sym=True)
    for dx in (-0.35, 0, 0.35):
        bx(g, B3, (2.8 + dx, 0.08, 2.8), (0.12, 0.08, 0.3), sym=True)
    j = m.part('Jaw', (0, 2.9, 1.0), Rot('X', 6, 0.7))
    bx(j, B3, (0, 2.45, 2.25), (2.1, 0.45, 0.75))
    bx(j, B, (0, 2.75, 2.55), (2.15, 0.15, 0.4))
    j.chain(G, [(0, 2.4, 2.9), (0.2, 1.8, 3.2), (0.1, 1.3, 3.1)], 0.18, 0.14, step=0.25)
    sh = m.part('Shell', (0, 4.2, -1.6), Rot('X', 3, 0.8))
    sh.vsphere(B2, (0, 5.6, -1.9), (1.3, 2.4, 2.4), n=5)
    for i, k in enumerate((D, B2, D, B2, G)):
        r = 1.7 * (1 - 0.2 * i)
        bx(sh, k, (1.33 + 0.04 * i, 5.6 + 0.12 * i, -1.9 + 0.12 * i), (0.05, r, r), sym=True)
    for (x, y, z) in ((0.6, 8.0, -1.5), (-0.5, 7.9, -2.4), (0.2, 7.7, -0.4), (-0.4, 7.4, -3.4)):
        bx(sh, B, (x, y, z), (0.35, 0.25, 0.35))
    for z in (-3.6, -0.4):
        sh.st(G, (0, 4.2, z), (0, 3.4, z - 0.2), 0.25, 0.25)
    hat = m.part('Hat', (0, 5.6, 1.4), Rot('Z', 5, 1.0))
    pad = [(1.7 * math.cos(math.radians(a)), 1.2 + 1.7 * math.sin(math.radians(a))) for a in range(-60, 241, 30)]
    hat.plate(B, 'XZ', pad, 5.75, 5.95)
    hat.st(D, (0, 6.0, 1.2), (0, 6.0, 2.8), 0.1, 0.04, up=(0, 1, 0))
    for i in range(5):
        a = math.radians(90 + 72 * i)
        hat.spike(B3, (0, 6.0, 1.0), (0.7 * math.cos(a), 6.9, 1.0 + 0.7 * math.sin(a)), 0.45, 0.2)
    hat.vsphere(G, (0, 6.25, 1.0), (0.3, 0.25, 0.3), n=2)


@model('boss_crypto', 'boss', 'Mole-Root Beetle', tower='crypto', bob=(0.06, 0.7),
       cols={B: '#6B4A3A', B2: '#F2B233', B3: '#E89BA0', E: '#FF8A3D', G: '#FFD666'})
def boss_crypto(m):
    g = m.part('Body')
    g.vsphere(B, (0, 2.8, -0.6), (2.8, 2.4, 3.0), n=4)
    g.vsphere(D, (0, 3.9, -1.4), (2.6, 1.5, 2.6), n=3)
    bx(g, B2, (0, 5.42, -1.4), (0.12, 0.08, 2.3))
    for (x, z, hh) in ((0.9, -0.9, 1.8), (-1.2, -2.0, 1.4), (0.2, -2.7, 2.2), (1.6, -2.4, 1.2), (-0.6, -0.4, 1.0)):
        g.spike(G, (x, 4.9, z), (x * 1.25, 4.9 + hh, z - 0.3), 0.7)
    bx(g, B, (0, 2.6, 2.2), (1.9, 1.6, 1.0))
    bx(g, B, (0, 2.8, 3.1), (1.6, 1.1, 0.15))
    eye(g, 0.8, 3.35, 3.25, 0.44)
    bx(g, B2, (0, 4.2, 2.1), (1.95, 0.35, 1.3))
    bx(g, B2, (0, 3.9, 3.15), (2.0, 0.12, 0.4))
    bx(g, D, (0, 4.5, 3.3), (0.45, 0.45, 0.25))
    bx(g, G, (0, 4.5, 3.58), (0.34, 0.34, 0.05))
    for y in (2.2, 2.55):
        g.st(D, (1.2, y, 3.3), (2.6, y + 0.2 * (y - 2.3), 3.5), 0.08, 0.05, sym=True)
    for i in range(4):
        x = -1.5 + i
        g.chain(B3, [(x, 1.0, -2.5), (x * 1.1, 0.4, -3.2), (x * 1.2, 0.1, -3.6)], 0.3, 0.18, step=0.3)
    bx(g, B3, (1.6, 0.25, -2.0), (0.7, 0.25, 0.9), sym=True)
    dr = m.part('Drill', (0, 1.9, 3.2), Spin('Z', 240))
    for i in range(5):
        r = 1.0 - 0.17 * i
        bx(dr, K if i % 2 == 0 else D, (0, 1.9, 3.45 + 0.55 * i), (r, r, 0.28))
    dr.spike(K, (0, 1.9, 5.9), (0, 1.9, 7.2), 0.5)
    for i in range(3):
        dr.st(B2, (0.7 - 0.2 * i, 1.9 + 0.5 - 0.15 * i, 3.5 + 0.7 * i), (-0.6 + 0.15 * i, 1.9 - 0.5 + 0.15 * i, 3.9 + 0.7 * i), 0.15, 0.1)
    c = m.pair('Claw', (1.9, 2.1, 1.6), Rot('X', 16, 1.8, rphase=0.5))
    c.taper(B, (1.9, 2.1, 1.6), (2.9, 1.2, 3.0), 1.1, 1.0, 0.9, 0.8, up=(0, 1, 0))
    bx(c, B3, (3.0, 1.0, 3.25), (0.85, 0.28, 0.6))
    for dx in (-0.5, 0, 0.5):
        c.spike(D, (3.0 + dx, 0.95, 3.75), (3.0 + dx * 1.3, 0.6, 4.7), 0.32)


@model('boss_thermique', 'boss', 'Magma Slug Lord', tower='thermique', bob=(0.05, 0.6),
       cols={B: '#FF3B30', B2: '#FFB300', B3: '#3E3330', E: '#FFF07A', G: '#FF8A2E'})
def boss_thermique(m):
    g = m.part('Body')
    bx(g, B2, (0, 0.4, -0.6), (2.2, 0.4, 4.2))
    bx(g, B, (0, 1.9, -0.8), (2.1, 1.3, 3.6))
    g.taper(B, (0, 1.5, 1.5), (0, 3.6, 3.2), 4.0, 2.6, 3.2, 2.4, up=(0, 0, 1))
    g.vsphere(B, (0, 4.3, 3.4), (2.0, 1.6, 1.4), n=4)
    bx(g, B, (0, 4.0, 4.6), (1.6, 1.0, 0.2))
    bx(g, D, (0, 3.5, 4.85), (1.0, 0.3, 0.06))
    bx(g, G, (0, 3.5, 4.9), (0.7, 0.12, 0.04))
    for x in (-0.6, 0.6):
        g.spike(W, (x, 3.7, 4.88), (x, 3.25, 4.95), 0.2)
    g.spike(B, (0, 1.2, -4.4), (0, 0.8, -6.4), 2.6, 1.6)
    for sgn in (1,):
        pts = [(2.12, 2.6, 2.0), (2.12, 1.4, 0.6), (2.12, 2.4, -0.8), (2.12, 1.2, -2.2), (2.12, 2.2, -3.6)]
        for a_, b_ in zip(pts[:-1], pts[1:]):
            g.st(G, a_, b_, 0.35, 0.12, up=(1, 0, 0), sym=True)
    for (y, z, s) in ((3.0, 1.0, 0.8), (2.8, -1.8, 1.0), (2.6, -3.4, 0.7)):
        g.ob(B3, (1.9, y, z), (0.5, s, s * 1.2), rot=(0.4, 0, 0.3), sym=True)
    crown(g, 0, 5.75, 3.3, 1.2, 0.8, 5)
    v = m.part('Volcano', (0, 3.2, -1.4), Rot('X', 3, 1.6))
    v.vcone(B3, (0, 0, -1.4), 2.0, 0.9, 3.1, 6.0, n=4)
    bx(v, D, (0, 6.05, -1.4), (0.85, 0.1, 0.85))
    bx(v, G, (0, 6.1, -1.4), (0.65, 0.1, 0.65))
    for (a_, b_) in (((0.5, 6.0, -0.6), (1.2, 4.6, -0.1)), ((-0.6, 6.0, -1.9), (-1.4, 4.4, -2.3)), ((0.7, 6.0, -2.0), (1.6, 4.2, -2.7))):
        v.st(G, a_, b_, 0.35, 0.18)
    for (x, y, z, r) in ((0.3, 6.9, -1.3, 0.3), (-0.4, 7.5, -1.6, 0.22), (0.1, 8.0, -1.2, 0.15)):
        bx(v, G, (x, y, z), (r, r, r))
    s = m.pair('Stalk', (0.8, 5.0, 3.4), Rot('Z', 9, 1.1, rphase=0.5))
    s.chain(B, [(0.8, 5.0, 3.4), (1.6, 6.6, 3.8), (1.9, 7.4, 4.0)], 0.4, 0.32, step=0.4)
    tip, r = (1.95, 7.85, 4.1), 0.75
    s.vsphere(B2, tip, (r, r, r * 0.9), n=3)
    bx(s, D, (tip[0], tip[1], tip[2] + r * 0.8), (r * 0.8, r * 0.8, r * 0.15))
    bx(s, E, (tip[0], tip[1] - 0.05, tip[2] + r * 0.98), (r * 0.56, r * 0.56, r * 0.06))
    bx(s, W, (tip[0] - r * 0.2, tip[1] + r * 0.22, tip[2] + r * 1.06), (r * 0.16, r * 0.16, r * 0.03))
    s.ob(D, (tip[0], tip[1] + r * 1.05, tip[2] + r * 0.8), (r * 0.9, r * 0.2, r * 0.2), rot=(0, 0, 0.35))


@model('boss_nightmare', 'boss', 'Rot Treant', tower='nightmare', bob=(0.05, 0.5),
       cols={B: '#5A4636', B2: '#8C3CFF', B3: '#3A2E28', E: '#FF3C5A', G: '#C86BFF'})
def boss_nightmare(m):
    g = m.part('Body')
    g.vcone(B, (0, 0, 0), 2.6, 1.9, 0.6, 7.2, n=5)
    for i in range(5):
        a = math.radians(18 + 72 * i)
        cs, sn = math.cos(a), math.sin(a)
        g.chain(B3, [(1.8 * cs, 1.4, 1.8 * sn), (3.0 * cs, 0.6, 3.0 * sn), (3.8 * cs, 0.15, 3.8 * sn)], 0.6, 0.3, step=0.5)
    for (x, z) in ((2.3, 0.8), (2.3, -0.8), (1.0, -2.3), (-1.0, -2.3)):
        bx(g, B3, (x, 3.6, z), (0.18 if abs(x) > 2 else 0.35, 2.4, 0.35 if abs(x) > 2 else 0.18), sym=(abs(x) > 2))
    bx(g, D, (0, 5.2, 2.1), (1.5, 1.15, 0.1))
    eye(g, 0.72, 5.55, 2.2, 0.48)
    bx(g, G, (0, 4.35, 2.18), (1.0, 0.26, 0.05))
    for x in (-0.7, -0.2, 0.3, 0.8):
        g.spike(D, (x, 4.65, 2.22), (x - 0.05, 4.25, 2.26), 0.22)
    for (x, y, z, r) in ((2.35, 3.0, 0.8, 0.9), (2.1, 1.8, -0.9, 0.6), (-2.3, 2.4, 0.3, 0.75)):
        g.chain(B3, [(x * 0.9, y - 0.5, z), (x, y, z)], 0.2, 0.2, step=0.2)
        g.vsphere(B2, (x * 1.05, y + 0.15, z), (r, r * 0.35, r * 0.9), n=2)
        bx(g, G, (x * 1.05 + 0.2, y + r * 0.35 + 0.15, z + 0.15), (0.12, 0.06, 0.12))
        bx(g, G, (x * 1.05 - 0.25, y + r * 0.35 + 0.15, z - 0.2), (0.1, 0.06, 0.1))
    a = m.pair('Arm', (1.9, 5.8, 0.0), Rot('Z', 8, 0.9, rphase=0.5))
    ap = [(1.9, 5.8, 0.0), (3.5, 6.6, 0.5), (4.6, 5.6, 1.2), (5.0, 4.2, 1.6)]
    a.chain(B, ap, 0.6, 0.3, step=0.45)
    for d in ((0.5, -0.9, 0.4), (0.0, -1.1, 0.6), (-0.4, -0.9, 0.3)):
        a.spike(B3, ap[-1], (ap[-1][0] + d[0], ap[-1][1] + d[1], ap[-1][2] + d[2]), 0.25)
    a.spike(B3, ap[1], (3.9, 7.6, 0.2), 0.3)
    a.vsphere(B2, (4.1, 6.4, 0.6), (0.45, 0.18, 0.4), n=2)
    c = m.part('Crown', (0, 7.2, 0), Rot('Z', 4, 0.7))
    for i in range(6):
        p = math.radians(30 + 60 * i)
        cs, sn = math.cos(p), math.sin(p)
        bp = [(0, 7.0, 0), (1.2 * cs, 8.6, 1.0 * sn), (2.0 * cs, 9.6 + 0.4 * (i % 2), 1.6 * sn)]
        c.chain(B3, bp, 0.45, 0.2, step=0.45)
        c.spike(B3, bp[1], (1.9 * cs, 9.0, 1.5 * sn - 0.3), 0.2)
    for (x, y, z) in ((1.5, 10.4, 0.6), (-1.7, 10.0, -0.8), (0.4, 10.8, -1.2)):
        bx(c, G, (x, y, z), (0.22, 0.22, 0.22))
    c.chain(D, [(-1.6, 9.4, 1.0), (-1.7, 8.6, 1.4)], 0.05, 0.05, step=0.2)
    bx(c, D, (-1.7, 8.2, 1.4), (0.3, 0.38, 0.3))
    bx(c, G, (-1.7, 8.2, 1.4), (0.22, 0.28, 0.32))


@model('boss_infinite', 'boss', 'Hedge Hydra', tower='infinite', bob=(0.04, 0.6),
       cols={B: '#2F8F3A', B2: '#1F6B2A', B3: '#FF5CA8', E: '#FFD666', G: '#FF8AC4'})
def boss_infinite(m):
    g = m.part('Body')
    bx(g, D, (0, 0.6, 0), (3.0, 0.6, 2.4))
    bx(g, K, (0, 1.25, 0), (3.1, 0.12, 2.5))
    bx(g, B, (0, 3.0, 0), (2.7, 1.7, 2.2))
    rnd = [0.13, 0.71, 0.42, 0.88, 0.27, 0.56, 0.94, 0.05, 0.63, 0.35, 0.79, 0.19, 0.5, 0.85, 0.31, 0.68]
    for i in range(16):
        u, v = rnd[i], rnd[(i * 5 + 3) % 16]
        bx(g, B2, (-2.4 + 4.8 * u, 1.6 + 2.8 * v, 2.2), (0.35, 0.35, 0.12))
        bx(g, B2, (2.7, 1.6 + 2.8 * u, -1.9 + 3.8 * v), (0.12, 0.35, 0.35), sym=True)
        bx(g, B2, (-2.3 + 4.6 * v, 4.7, -1.8 + 3.6 * u), (0.35, 0.12, 0.35))
    for (x, y) in ((-1.6, 3.6), (1.7, 2.4), (-0.2, 1.9)):
        bx(g, B3, (x, y, 2.35), (0.35, 0.35, 0.12))
        bx(g, G, (x, y, 2.48), (0.14, 0.14, 0.04))
    for (a_, b_) in (((-2.0, 2.2), (-2.0, 4.2)), ((-2.0, 4.2), (0.4, 4.2)), ((0.9, 1.6), (0.9, 3.4)), ((0.9, 3.4), (2.1, 3.4))):
        g.st(D, (a_[0], a_[1], 2.25), (b_[0], b_[1], 2.25), 0.18, 0.06)
    hc = m.part('HeadC', (0, 4.6, 0.6), Rot('X', 6, 1.0))
    hc.chain(B, [(0, 4.6, 0.6), (0, 6.4, 1.2), (0, 7.3, 1.6)], 0.75, 0.6, step=0.5)
    bx(hc, B, (0, 8.0, 2.0), (1.0, 0.85, 1.1))
    bx(hc, B, (0, 7.65, 3.2), (0.8, 0.5, 0.45))
    bx(hc, B, (0, 8.1, 3.05), (0.85, 0.45, 0.1))
    eye(hc, 0.45, 8.2, 3.15, 0.34)
    bx(hc, D, (0, 7.45, 3.66), (0.65, 0.1, 0.05))
    for x in (-0.4, 0.0, 0.4):
        hc.spike(W, (x, 7.5, 3.6), (x, 7.15, 3.66), 0.14)
    crown(hc, 0, 8.95, 1.9, 0.75, 0.55, 3)
    for (x, z) in ((0.75, 1.6), (-0.75, 2.4)):
        bx(hc, B3, (x, 8.7, z), (0.22, 0.22, 0.22))
    hs = m.pair('Head', (1.4, 4.4, 0.4), Rot('Z', 9, 1.1, rphase=0.33))
    hs.chain(B, [(1.4, 4.4, 0.4), (2.6, 5.8, 1.0), (3.2, 6.4, 1.5)], 0.65, 0.5, step=0.45)
    bx(hs, B, (3.4, 6.9, 1.9), (0.8, 0.7, 0.9))
    bx(hs, B, (3.4, 6.65, 2.9), (0.65, 0.4, 0.35))
    bx(hs, B, (3.4, 7.05, 2.8), (0.7, 0.4, 0.1))
    eyes2(hs, 3.4, 7.15, 2.9, 0.27, 0.36)
    bx(hs, D, (3.4, 6.48, 3.26), (0.5, 0.08, 0.04))
    bx(hs, B3, (3.4, 7.7, 1.9), (0.28, 0.25, 0.28))
    bx(hs, G, (3.4, 7.96, 1.9), (0.12, 0.05, 0.12))


@model('boss_zeroday', 'boss', 'Blight Locust Queen', tower='zeroday', bob=(0.15, 0.9),
       cols={B: '#3B2A4A', B2: '#6BD18A', B3: '#FF4D6D', E: '#B6FF3A', G: '#39FF88'})
def boss_zeroday(m):
    g = m.part('Body')
    g.vsphere(B, (0, 4.0, 0.3), (2.0, 1.8, 1.8), n=4)
    bx(g, B3, (0, 4.0, 0.3), (2.05, 0.2, 1.4))
    bx(g, D, (0, 5.75, 0.3), (1.2, 0.12, 1.0))
    for i, z in enumerate((1.2, 0.2, -0.8)):
        lp = [(1.6, 3.2, z), (2.8, 2.6, z + 0.5), (3.2, 0.15, z + 0.9)]
        g.chain(B, lp, 0.3, 0.2, step=0.3, sym=True)
        bx(g, B3, lp[1], (0.32, 0.32, 0.32), sym=True)
        g.spike(D, lp[1], (lp[1][0] + 0.3, lp[1][1] + 0.7, lp[1][2]), 0.25, sym=True)
    g.taper(B, (1.7, 3.8, -0.8), (2.9, 6.2, -2.8), 1.1, 0.9, 0.8, 0.7, up=(1, 0, 0), sym=True)
    g.taper(B3, (2.9, 6.2, -2.8), (3.2, 0.3, -3.8), 0.45, 0.45, 0.35, 0.35, up=(1, 0, 0), sym=True)
    t = m.part('Tail', (0, 3.6, -1.2), Rot('X', 5, 1.0))
    for i, (c, r) in enumerate(zip(seg_line((0, 3.4, -1.8), (0, 2.2, -7.0), 5), (1.9, 2.0, 1.8, 1.4, 0.9))):
        t.vsphere(B if i % 2 == 0 else D, c, (r, r * 0.85, 0.75), n=2)
        bx(t, B3, (0, c[1], c[2]), (r * 1.02, r * 0.2, 0.4))
        if i < 4:
            t.vsphere(G, (0.6 * (1 if i % 2 else -1), c[1] + r * 0.85, c[2]), (0.4, 0.3, 0.4), n=2)
    t.spike(D, (0, 2.0, -7.6), (0, 1.6, -9.0), 0.6)
    h = m.part('Head', (0, 4.8, 1.6), Rot('X', 5, 0.9))
    bx(h, B, (0, 5.6, 2.6), (1.6, 1.4, 1.2))
    bx(h, B, (0, 5.5, 3.75), (1.35, 1.1, 0.12))
    eye(h, 0.72, 5.85, 3.87, 0.5)
    bx(h, D, (0, 4.75, 3.88), (0.8, 0.15, 0.05))
    h.spike(B3, (0.6, 4.4, 3.6), (0.2, 3.9, 4.4), 0.4, sym=True)
    crown(h, 0, 7.15, 2.5, 1.25, 0.95, 5)
    for x in (-0.9, 0.9):
        h.chain(D, [(x * 0.5, 7.0, 3.0), (x * 1.6, 8.3, 2.8), (x * 2.6, 8.9, 1.6), (x * 3.2, 8.6, 0.4)], 0.12, 0.08, step=0.25)
        bx(h, G, (x * 3.2, 8.6, 0.3), (0.2, 0.2, 0.2))
    w = m.pair('Wing', (1.2, 5.4, 0.0), Rot('Z', 14, 3.0))
    w.plate(B2, 'XY', [(1.2, 5.4), (5.5, 9.2), (7.6, 9.4), (7.8, 8.2), (2.0, 4.8)], -0.45, -0.3)
    w.st(D, (1.4, 5.45, -0.27), (7.2, 9.1, -0.27), 0.18, 0.08)
    w.st(D, (3.4, 6.7, -0.27), (7.3, 8.3, -0.27), 0.14, 0.08)
    w.st(G, (5.6, 9.3, -0.27), (7.7, 9.35, -0.27), 0.2, 0.08)
    w.st(G, (7.75, 9.3, -0.27), (7.75, 8.3, -0.27), 0.2, 0.08)
    w.plate(B, 'XY', [(1.2, 4.6), (5.0, 6.0), (6.2, 5.2), (5.2, 4.0), (1.6, 4.0)], -1.1, -0.98)
    for (x, y) in ((3.2, 5.0), (4.6, 5.1)):
        bx(w, G, (x, y, -0.95), (0.28, 0.28, 0.04))
