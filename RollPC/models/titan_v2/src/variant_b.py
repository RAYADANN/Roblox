# VARIANT B - "Pylon Warlord": the titan stands tall on its fortress, right fist clamped around a giant reactor pylon
# planted in the ground, left claw raised to the sky pulling purple energy arcs from the pylon crown over its head.
import math, random
from mathutils import Vector
import common as C
from common import (B, B2, B3, D, GL, EY, AC, RK, RD, RM, RG, SH, make, place, rot, aim, octp, pipe, chain, spike,
                    fx, light, obpts, rod)

T = 12.0
CZ = -4.0
WAIST = Vector((0, 45.0, -5.0))
LEAN = 0.04
CORE_L = (0, 17.0, 11.0)
PX, PZ = -41.0, 3.0            # pylon
FIGURE = (6.0, 0.0, 32.0)
SHOTS = {'hero': ((-85, 36, 165), (-8, 62, -4), 24), 'spawn': ((14, 3.0, 64), (-4, 44, -4), None)}


def arc(g, rng, a, b, n=12, amp=3.0, bulge=(0, 0, 0), w=0.7):
    a, b, bu = Vector(a), Vector(b), Vector(bulge)
    pts = []
    for i in range(n + 1):
        t = i / n
        p = a.lerp(b, t) + bu * (4 * t * (1 - t))
        if 0 < i < n:
            p += Vector((rng.uniform(-1, 1), rng.uniform(-1, 1), rng.uniform(-1, 1))) * amp
        pts.append(p)
    for p0, p1 in zip(pts[:-1], pts[1:]):
        g.st(GL, tuple(p0), tuple(p1), w, w, up=(0, 0, 1))
    return pts


def build():
    C.FX.clear(); C.LIGHTS.clear()
    rng = random.Random(23)
    ti, g = make('Titan')
    C.plinth(g, top=T, r=21.0, portal_w=10.0, portal_h=11.0, cz=CZ)
    M = rot(LEAN, 0, 0)
    W = lambda p: tuple(M @ Vector(p) + WAIST)
    # ---- legs (wide power stance)
    g.hull(B, obpts(37.0, 47.0, (-13, 13, -12, 4), (-14, 14, -12.5, 5), c=2))
    g.hull(B2, [(x, y, z) for x in (-6, 6) for (y, z) in ((46.0, 5.5), (37.0, 6.5), (32.0, 4.0), (46.0, 3.0))])
    g.b(GL, -0.5, 0.5, 34.0, 44.0, 6.6, 7.0)
    for sx in (-1, 1):
        Hp, K, A = (sx * 11.5, 40.0, -4.0), (sx * 15.5, 27.5, 3.0), (sx * 17.0, T + 4.6, -2.0)
        C.leg(g, sx, Hp, K, A, k=1.3)
        place(ti, C.foot(sx), rot(0, sx * 0.25, 0), A)
        g.b(D, sx * 11.0 - 3, sx * 11.0 + 3, 36.0, 42.0, -6.0, 3.0)
    # ---- torso, head, core
    place(ti, C.torso(CORE_L), M, WAIST)
    C.stacks_fx(M, WAIST)
    MH = M @ rot(0.10, -0.12, 0)
    place(ti, C.head(1.2), MH, W((0, 29.5, 1.5)), s=1.35)
    for sx in (-1, 1):
        C.pauldron(g, sx, W((sx * 25.0, 24.0, -1.0)), 1.05)
    # right arm: raised, fist clamped on the pylon
    Sr = W((-25.0, 24.0, -1.0)); Er = (-41.0, 74.0, -7.0); Wr = (-37.0, 90.0, 3.0)
    C.arm(g, -1, Sr, Er, Wr)
    place(ti, C.fist(-1), aim((-0.55, -0.15, 0.8), (0, 1, 0)), Wr)
    # left arm: raised high, open claw to the sky
    Sl = W((25.0, 24.0, -1.0)); El = (37.0, 82.0, -6.0); Wl = (40.0, 98.0, 0.0)
    C.arm(g, 1, Sl, El, Wl)
    place(ti, C.fist(1, open_=True), aim((0.25, 1.0, 0.15), (0, 0, 1)), Wl)
    core = C.build_core(W(CORE_L), M)
    light(W((0, 17.0, 19.0)), (0.75, 0.3, 1.0), 45, 5)
    fx('core_pulse', W((0, 17, 14)), 'pulsing purple glow sphere + orbiting sparks; Core_Ring1/2 spin')
    light(W((0, 34.0, 13.0)), (1.0, 0.2, 0.8), 20, 2)
    fx('eye_glint', W((0, 37.0, 10.0)), 'magenta eye glow')
    # ---- reactor pylon
    octp(g, D, 0.0, 2.0, 9.0, 8.6, PX, PZ)
    octp(g, B2, 2.0, 9.0, 7.4, 6.4, PX, PZ)
    octp(g, B, 9.0, 58.0, 4.8, 4.0, PX, PZ)
    for y in (20.0, 34.0, 48.0):
        octp(g, AC, y, y + 1.6, 5.4, 5.2, PX, PZ)
    octp(g, B2, 58.0, 62.0, 7.0, 6.4, PX, PZ)
    octp(g, 'Heart', 62.0, 82.0, 4.4, 4.4, PX, PZ)            # crystal reactor capsule (Neon)
    for k in range(4):
        a = math.pi / 4 + k * math.pi / 2
        cx, cz = PX + 5.8 * math.cos(a), PZ + 5.8 * math.sin(a)
        g.b(D, cx - 1.1, cx + 1.1, 61.0, 83.0, cz - 0.9, cz + 0.9)
    octp(g, B2, 82.0, 86.0, 6.4, 6.8, PX, PZ)
    octp(g, D, 86.0, 104.0, 3.8, 3.8, PX, PZ)
    octp(g, B2, 104.0, 107.0, 7.0, 5.8, PX, PZ)
    for k in range(4):
        a = math.pi / 4 + k * math.pi / 2
        spike(g, D, (PX + 3.6 * math.cos(a), 106.0, PZ + 3.6 * math.sin(a)), (PX + 7.0 * math.cos(a), 119.0, PZ + 7.0 * math.sin(a)), 2.2)
    for y in (9.5, 30.0, 44.0):
        for k in range(4):
            a = k * math.pi / 2
            g.b(GL, PX + 4.3 * math.cos(a) - 0.45, PX + 4.3 * math.cos(a) + 0.45, y, y + 7.0, PZ + 4.3 * math.sin(a) - 0.45, PZ + 4.3 * math.sin(a) + 0.45)
    light((PX, 72.0, PZ + 6.0), (0.75, 0.3, 1.0), 40, 4)
    fx('pylon_capsule', (PX, 72.0, PZ), 'swirling plasma particles inside capsule, rising sparks')
    sh, s = make('Shards')
    top = (PX, 124.0, PZ)
    C.shard(s, top, 3.6, rng)
    light(top, (0.85, 0.3, 1.0), 40, 4)
    # energy arcs: pylon crown -> raised claw, crown -> ground (lightning)
    tip = Vector(Wl) + Vector((0.25, 1.0, 0.15)).normalized() * 15.0
    arc(g, rng, (PX + 2.0, 121.0, PZ), tuple(tip), 14, 2.6, (0, 16, 2), 0.8)
    arc(g, rng, (PX + 1.0, 119.0, PZ + 1.0), tuple(tip + Vector((-1, -1, 1))), 12, 3.2, (0, 10, -4), 0.5)
    fx('arc_lightning', ((PX + tip.x) / 2, 128.0, 2.0), 'animated lightning Beams crown->claw (flicker, re-roll every 0.1s); keep mesh arcs as base')
    light(tuple(tip), (0.9, 0.3, 1.0), 30, 3)

    # ================================================================ AMBIANCE
    am, a = make('Amb')
    C.ground(a, rng, 24.0, 44.0, 28)
    for ang in (0.9, 1.35, 1.9, 2.5, 3.6, 4.4, 5.1, 5.7, 0.3):
        C.fissure(a, rng, ang, 21.0, rng.uniform(36, 46))
    for ang in (1.6, 2.4, 3.3, 4.0):  # cracks radiating from the pylon base
        p0 = Vector((PX, 0, PZ)); d = Vector((math.cos(ang), 0, math.sin(ang)))
        pts = [p0 + d * 8.0, p0 + d * 13.0 + Vector((rng.uniform(-1.5, 1.5), 0, rng.uniform(-1.5, 1.5))), p0 + d * 20.0]
        for q0, q1 in zip(pts[:-1], pts[1:]):
            a.st(RG, tuple(q0 + Vector((0, 0.07, 0))), tuple(q1 + Vector((0, 0.07, 0))), 0.9, 0.12, up=(0, 1, 0))
    fx('ground_embers', (0, 0.5, 30), 'embers rising from fissures (ring r 22-46)')
    # cables: pylon base housing -> ground sockets, titan back -> ground
    for k, ang in enumerate((2.3, 3.4, 4.2)):
        d = Vector((math.cos(ang), 0, math.sin(ang)))
        s0 = Vector((PX, 6.0, PZ)) + d * 6.6; mid = Vector((PX, 5.0, PZ)) + d * 11.0; end = Vector((PX, 2.0, PZ)) + d * 16.0
        pipe(a, [tuple(s0), tuple(mid), tuple(end)], 1.4, kind=RD, collar=RM, glow=RG)
        C.socket(a, end.x, end.z, 1.8)
    for sx in (-1, 1):
        s0 = W((sx * 6.0, 15.0, -16.5)); s1 = W((sx * 8.0, 12.0, -22.0))
        mid = (sx * 12.0, 22.0, -34.0); end = (sx * 16.0, 2.4, -42.0)
        pipe(a, [s0, s1, mid, end], 1.7, kind=RD, collar=RM, glow=RG)
        C.socket(a, end[0], end[2], 2.0)
    fx('cable_pulse', (PX, 4, PZ - 12), 'glow pulses in cables flowing toward the pylon')
    # secondary lightning rods (back) with chains to the plinth
    for sx in (-1, 1):
        x, z = sx * 34.0, -26.0
        octp(a, RM, 0.0, 3.0, 4.0, 3.6, x, z)
        octp(a, RD, 3.0, 26.0, 1.6, 1.0, x, z)
        octp(a, RG, 26.0, 27.0, 1.8, 1.8, x, z)
        spike(a, RM, (x, 27.0, z), (x, 34.0, z), 1.6)
        chain(a, (x, 22.0, z), (sx * 15.0, 9.0, -18.0), link=3.2, w=1.5, kind=RM, sag=2.0)
        light((x, 28.0, z), (0.7, 0.25, 1.0), 20, 2)
        fx('rod_sparks', (x, 30.0, z), 'small crackling arcs at the rod tip')
    for (x, z, h) in ((32.0, 4.0, 4.0), (-14.0, -40.0, 5.0), (40.0, -12.0, 5.0)):
        C.vent(a, x, z, h)
    for k in range(6):
        ang = 2 * math.pi * k / 6
        c = (PX + 13.0 * math.cos(ang), 96.0 + rng.uniform(-8, 8), PZ + 13.0 * math.sin(ang))
        C.shard(s, c, rng.uniform(1.2, 2.2), rng)
        fx('shard_orbit', c, 'orbit the pylon crown, bob, sparkle trail')
    light((0, 5.0, 26.0), (0.7, 0.25, 1.0), 30, 1.5)
    light((26, 6.0, 16.0), (0.7, 0.25, 1.0), 24, 1.5)
    return [ti, core, am, sh]
