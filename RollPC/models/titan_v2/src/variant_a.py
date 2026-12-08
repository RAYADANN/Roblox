# VARIANT A - "Chained Throne Colossus": the titan sits on its fortress throne like the hub's overlord, head lowered
# toward spawn, forearms shackled to the throne armrests with chains to ground anchors, a reactor halo between two
# throne spires behind it, back cables plugged into the cracked glowing ground. Portal = throne base, between its feet.
import math, random
from mathutils import Vector
import common as C
from common import (B, B2, B3, D, GL, EY, AC, RK, RD, RM, RG, SH, make, place, rot, aim, octp, pipe, chain, spike,
                    fx, light, obpts)

T = 15.0                       # seat (plinth) top
CZ = -9.0                      # plinth centre z (pushed back so the feet stay clear of spawn)
WAIST = Vector((0, T + 7.0, -15.0))
LEAN = 0.10
CORE_L = (0, 17.0, 11.0)
FIGURE = (6.0, 0.0, 32.0)
SHOTS = {'hero': ((95, 32, 118), (0, 42, -6), 28), 'spawn': ((14, 3.0, 64), (0, 42, -6), None)}


def build():
    C.FX.clear(); C.LIGHTS.clear()
    rng = random.Random(11)
    ti, g = make('Titan')
    zf = C.plinth(g, top=T, r=19.5, portal_w=10.0, portal_h=11.0, cz=CZ)
    M = rot(LEAN, 0, 0)
    W = lambda p: tuple(M @ Vector(p) + WAIST)
    # ---- throne armrests
    for sx in (-1, 1):
        x0, x1 = sorted((sx * 26.0, sx * 37.0))
        g.hull(B, obpts(0.0, 22.0, (x0, x1, -24.0, 11.0), (x0 + 0.6, x1 - 0.6, -23.0, 10.0), c=1.6))
        g.hull(B2, obpts(22.0, 24.6, (x0 - 0.6, x1 + 0.6, -24.6, 12.0), (x0, x1, -24.0, 11.0), c=1.2))
        g.b(GL, x0 + 1.5, x1 - 1.5, 20.4, 21.0, 10.0, 10.5)
        g.vent('F', 10.0, x0 + 2.0, x1 - 2.0, 6.0, 17.0, 5, fk=D, sk=B3, back=GL, d=0.7, fw=0.7)
        g.b(D, x0 - 0.8, x1 + 0.8, 0.0, 2.2, -25.0, 12.6)
        spike(g, D, (sx * 31.5, 24.0, 9.0), (sx * 31.5, 28.0, 16.0), 3.0)
    # ---- throne spires + reactor halo behind the titan
    for sx in (-1, 1):
        c = sx * 17.0; zc = -31.0
        octp(g, D, 0.0, 3.0, 7.0, 6.6, c, zc)
        octp(g, B, 3.0, 40.0, 5.6, 4.6, c, zc)
        octp(g, B2, 40.0, 44.0, 5.2, 5.0, c, zc)
        octp(g, B, 44.0, 74.0, 4.2, 3.0, c, zc)
        octp(g, B2, 74.0, 77.0, 3.8, 3.6, c, zc)
        octp(g, D, 77.0, 92.0, 2.6, 0.4, c, zc, n=4, rot_=math.pi / 4)
        for y0 in (10.0, 22.0, 52.0, 62.0):
            g.b(GL, c - 0.4, c + 0.4, y0, y0 + 6.0, zc + 4.4, zc + 5.0)
        spike(g, B2, (c + sx * 3.0, 70.0, zc), (c + sx * 9.0, 84.0, zc - 3.0), 2.4)
    hx, hy, hz = 0.0, 71.0, -30.0
    g.ring_xy(GL, hx, hy, 15.0, 16.2, hz - 0.6, hz + 0.6, n=16, rot=0)
    g.ring_xy(D, hx, hy, 16.2, 18.6, hz - 1.4, hz + 1.4, n=16, rot=0)
    g.ring_xy(AC, hx, hy, 18.6, 19.6, hz - 1.0, hz + 1.0, n=16, rot=0)
    for k in range(8):
        a = 2 * math.pi * k / 8
        g.ob(B2, (hx + 20.6 * math.cos(a), hy + 20.6 * math.sin(a), hz), (1.6, 2.6, 1.6), rot=(0, 0, a))
    for sx in (-1, 1):
        g.b(D, sx * 12.0 - 1.5 if sx > 0 else sx * 17.0, sx * 17.0 if sx > 0 else sx * 12.0 + 1.5, hy - 2.0, hy + 2.0, hz - 1.6, hz + 1.6)
    fx('halo_arcs', (hx, hy, hz), 'slow-rotating halo: lightning arcs around ring, purple light beams from spire tips')
    light((hx, hy, hz + 4.0), (0.7, 0.25, 1.0), 40, 3)
    # ---- seated body: pelvis, thighs forward, shins down
    g.hull(B, obpts(T - 1.0, T + 9.0, (-13, 13, -24, -5), (-12, 12, -23, -6), c=2))
    g.hull(B2, [(x, y, z) for x in (-5, 5) for (y, z) in ((T + 9.0, -5.0), (T + 1.0, -4.0), (T + 1.0, 0.0), (T + 7.0, -3.0))])
    for sx in (-1, 1):
        Hp, K, A = (sx * 11.0, T + 5.0, -11.0), (sx * 15.0, T + 9.0, 13.0), (sx * 16.0, 4.6, 16.0)
        C.leg(g, sx, Hp, K, A)
        place(ti, C.foot(sx), rot(0, sx * 0.18, 0), A)
    # ---- torso, head (lowered), core
    place(ti, C.torso(CORE_L), M, WAIST)
    C.stacks_fx(M, WAIST)
    MH = M @ rot(0.22, 0, 0)
    place(ti, C.head(1.15), MH, W((0, 29.5, 1.5)), s=1.35)
    for sx in (-1, 1):
        S = W((sx * 25.0, 24.0, -1.0))
        C.pauldron(g, sx, S, 1.05)
        E = (sx * 32.0, 31.0, -12.0); Wr = (sx * 31.5, 29.5, 8.0)
        C.arm(g, sx, S, E, Wr)
        place(ti, C.fist(sx), aim((0, -1, 0.55), (0, 0, 1)), Wr)
        # shackle bands bolting the forearm to the armrest
        for z in (-6.0, 1.0):
            g.b(AC, sx * 31.5 - 6.2, sx * 31.5 + 6.2, 23.0, 25.6, z - 1.0, z + 1.0)
            g.b(GL, sx * 31.5 - 6.4, sx * 31.5 + 6.4, 24.0, 24.6, z - 0.3, z + 0.3)
    core = C.build_core(W(CORE_L), M)
    light(W((0, 17.0, 19.0)), (0.75, 0.3, 1.0), 45, 5)
    fx('core_pulse', W((0, 17, 14)), 'pulsing purple glow sphere + orbiting sparks; Core_Ring1/2 spin')
    light(W((0, 34.0, 13.0)), (1.0, 0.2, 0.8), 20, 2)
    fx('eye_glint', W((0, 37.0, 10.0)), 'magenta eye glow trails')

    # ================================================================ AMBIANCE
    am, a = make('Amb')
    C.ground(a, rng, 24.0, 44.0, 30)
    for ang in (0.9, 1.3, 1.85, 2.25, 2.9, 3.6, 4.4, 5.1, 5.7, 0.35):
        C.fissure(a, rng, ang, 20.0, rng.uniform(36, 48))
    fx('ground_embers', (0, 0.5, 30), 'embers rising slowly from fissures (spread over ring r 22-46)')
    # wrist chains -> ground anchors in front of the armrests
    for sx in (-1, 1):
        chain(a, (sx * 36.0, 24.0, 9.0), (sx * 42.0, 3.0, 26.0), link=3.4, w=1.8, kind=RM, sag=1.5)
        C.anchor(a, sx * 42.0, 26.0, 3.2)
        light((sx * 42.0, 5.0, 26.0), (0.6, 0.2, 1.0), 14, 1.2)
        # chains from spire tops down to the ground behind
        chain(a, (sx * 20.0, 74.0, -33.0), (sx * 40.0, 3.0, -38.0), link=4.0, w=2.0, kind=RM, sag=6.0)
        C.anchor(a, sx * 40.0, -38.0, 3.2)
    fx('chain_energy', (42.0, 12.0, 18.0), 'purple energy crawling along each chain (Beam per chain)')
    # reactor cables: titan back -> ground sockets
    for sx in (-1, 1):
        for j, (bx_, bz) in enumerate(((7.0, -44.0), (28.0, -24.0))):
            s0 = W((sx * (5.0 + j * 4.0), 15.0 + j * 5.0, -16.5))
            s1 = W((sx * (6.0 + j * 6.0), 13.0 + j * 5.0, -21.0))
            mid = (sx * (bx_ * 0.7 + 4.0), 14.0, (bz - 22.0) * 0.5 - 6.0)
            end = (sx * bx_, 2.4, bz)
            pipe(a, [s0, s1, mid, end], 1.6, kind=RD, collar=RM, glow=RG)
            C.socket(a, end[0], end[2], 2.0)
    fx('cable_pulse', (0, 14, -32), 'glow pulses travelling down the back cables into the sockets')
    for (x, z, h) in ((-33.0, -6.0 - 30.0, 5.0), (33.0, -30.0, 4.0), (-44.0, 6.0, 4.0), (45.0, 4.0, 5.0)):
        C.vent(a, x, z, h)
    sh, s = make('Shards')
    for k in range(9):
        ang = 2 * math.pi * k / 9
        r = rng.uniform(24, 30)
        c = (r * math.cos(ang), 71.0 + r * math.sin(ang) * 0.9, -30.0 + rng.uniform(-6, 6))
        C.shard(s, c, rng.uniform(1.3, 2.4), rng)
        fx('shard_glow', c, 'orbit the halo slowly, bob, sparkle trail')
    light((0, 5.0, 26.0), (0.7, 0.25, 1.0), 30, 1.5)
    light((-28, 6.0, 16.0), (0.7, 0.25, 1.0), 24, 1.5)
    light((28, 6.0, 16.0), (0.7, 0.25, 1.0), 24, 1.5)
    return [ti, core, am, sh]
