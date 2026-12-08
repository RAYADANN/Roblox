# VARIANT C - "Assembly Titan": the colossus is still being built inside a gantry - right side exposed endoskeleton with
# glowing cabling, a bridge crane lowering its missing pauldron, a welding jib on the chest, scaffold decks, warning
# lamps and a hologram scan ring. Fits "Make a Robot": the hub's robot is under construction, players can push it further.
import math, random
from mathutils import Vector
import common as C
from common import (B, B2, B3, D, GL, EY, AC, RK, RD, RM, RG, SH, make, place, rot, aim, octp, pipe, chain, spike,
                    fx, light, obpts, rod)

T = 12.0
CZ = -4.0
WAIST = Vector((0, 45.0, -5.0))
LEAN = 0.02
CORE_L = (0, 17.0, 11.0)
FIGURE = (6.0, 0.0, 32.0)
TOW = ((-36.0, -26.0), (36.0, -26.0), (-36.0, 20.0), (36.0, 20.0))
TOP = 100.0
SHOTS = {'hero': ((62, 30, 150), (0, 52, -4), 26), 'spawn': ((14, 3.0, 64), (0, 44, -4), None)}


def tower(a, x, z, h=TOP, s=3.2, lv=7):
    for dx in (-s, s):
        for dz in (-s, s):
            a.b(RM, x + dx - 0.7, x + dx + 0.7, 0.0, h, z + dz - 0.7, z + dz + 0.7)
    step = h / lv
    for i in range(lv):
        y0, y1 = i * step, (i + 1) * step
        sgn = 1 if i % 2 == 0 else -1
        for dz in (-s, s):   # zig-zag bracing on the two X-facing... faces along x
            a.st(RD, (x - s * sgn, y0, z + dz), (x + s * sgn, y1, z + dz), 0.7, 0.7, up=(0, 0, 1))
        for dx in (-s, s):
            a.st(RD, (x + dx, y0, z - s * sgn), (x + dx, y1, z + s * sgn), 0.7, 0.7, up=(1, 0, 0))
        if i % 2 == 1:
            a.b(RM, x - s - 0.8, x + s + 0.8, y1 - 0.6, y1 + 0.6, z - s - 0.8, z + s + 0.8)
    octp(a, RM, 0.0, 2.0, s + 2.4, s + 2.0, x, z, n=4, rot_=math.pi / 4)
    a.b(RG, x - 0.8, x + 0.8, h + 0.6, h + 1.6, z - 0.8, z + 0.8)
    light((x, h + 3.0, z), (0.8, 0.25, 1.0), 18, 2)
    fx('warning_beacon', (x, h + 1.2, z), 'rotating purple beacon light (SpotLight spin)')


def build():
    C.FX.clear(); C.LIGHTS.clear()
    rng = random.Random(5)
    ti, g = make('Titan')
    C.plinth(g, top=T, r=21.0, portal_w=10.0, portal_h=11.0, cz=CZ)
    g.hazard('T', T, -14.0, 14.0, 10.0, 12.5, 9, k1=AC, k2=D)
    M = rot(LEAN, 0, 0)
    W = lambda p: tuple(M @ Vector(p) + WAIST)
    # ---- legs: left armoured, right exposed frame
    g.hull(B, obpts(37.0, 47.0, (-13, 13, -12, 4), (-14, 14, -12.5, 5), c=2))
    g.hull(B2, [(x, y, z) for x in (-6, 6) for (y, z) in ((46.0, 5.5), (37.0, 6.5), (32.0, 4.0), (46.0, 3.0))])
    g.b(GL, -0.5, 0.5, 34.0, 44.0, 6.6, 7.0)
    Hl, Kl, Al = (11.5, 40.0, -4.0), (14.5, 27.5, 2.0), (15.0, T + 4.6, -2.0)
    C.leg(g, 1, Hl, Kl, Al, k=1.3)
    place(ti, C.foot(1), rot(0, 0.2, 0), Al)
    Hr, Kr, Ar = (-11.5, 40.0, -4.0), (-14.5, 27.5, 2.0), (-15.0, T + 4.6, -2.0)
    for (p0, p1) in ((Hr, Kr), (Kr, Ar)):           # endoskeleton struts + glowing cable bundles
        for ox in (-2.2, 2.2):
            rod(g, B3, (p0[0] + ox, p0[1], p0[2] - 1.5), (p1[0] + ox, p1[1], p1[2] - 1.5), 1.1, seg=6)
        rod(g, D, (p0[0], p0[1], p0[2] + 1.2), (p1[0], p1[1], p1[2] + 1.2), 1.6, seg=6)
        rod(g, GL, (p0[0] + 1.6, p0[1], p0[2] + 2.6), (p1[0] + 1.6, p1[1], p1[2] + 2.6), 0.5, seg=4)
        rod(g, GL, (p0[0] - 1.6, p0[1], p0[2] + 2.6), (p1[0] - 1.6, p1[1], p1[2] + 2.6), 0.5, seg=4)
    g.vsphere(D, Kr, 4.0, n=2); g.vsphere(B3, Ar, 3.2, n=2)
    g.ob(B2, (Kr[0], Kr[1] - 7.0, Kr[2] + 4.2), (4.6, 4.0, 0.9), rot=(-0.1, 0, 0))   # one greave plate already fitted
    place(ti, C.foot(-1), rot(0, -0.2, 0), Ar)
    # ---- torso, head, core
    place(ti, C.torso(CORE_L), M, WAIST)
    C.stacks_fx(M, WAIST)
    place(ti, C.head(1.1), M @ rot(0.12, 0.1, 0), W((0, 29.5, 1.5)), s=1.35)
    # left side complete
    Sl = W((25.0, 24.0, -1.0))
    C.pauldron(g, 1, Sl, 1.05)
    El, Wl = (31.0, 52.0, -1.0), (31.0, 36.0, 9.0)
    C.arm(g, 1, Sl, El, Wl)
    place(ti, C.fist(1), aim(Vector(Wl) - Vector(El), (0, 0, 1)), Wl)
    # right side: bare shoulder socket + skeletal arm
    Sr = W((-25.0, 24.0, -1.0))
    g.vsphere(B3, Sr, 4.4, n=3)
    g.b(D, Sr[0] - 2, Sr[0] + 6, Sr[1] - 6, Sr[1] + 4, Sr[2] - 6, Sr[2] + 6)
    Er, Wr = (-31.0, 52.0, -2.0), (-30.0, 36.0, 8.0)
    for (p0, p1) in ((Sr, Er), (Er, Wr)):
        for oz in (-1.8, 1.8):
            rod(g, B3, (p0[0], p0[1], p0[2] + oz), (p1[0], p1[1], p1[2] + oz), 1.0, seg=6)
        rod(g, GL, (p0[0] - 1.4, p0[1], p0[2]), (p1[0] - 1.4, p1[1], p1[2]), 0.45, seg=4)
        rod(g, D, (p0[0] + 1.2, p0[1], p0[2]), (p1[0] + 1.2, p1[1], p1[2]), 1.3, seg=6)
    g.vsphere(D, Er, 3.4, n=2)
    g.piston((Sr[0] + 1, Sr[1] - 2, Sr[2] - 3.6), (Er[0] + 0.5, Er[1] + 1, Er[2] - 3.4), 1.8, sk=D, rk=B3, ck=AC)
    pf, gf = make('Titan')
    gf.b(B3, -3.0, 3.0, -2.0, 1.0, -3.0, 3.0)
    for i in range(4):
        x = -3.3 + i * 2.2
        rod(gf, B3, (x, -1.5, 1.0), (x, -9.5, 3.0), 0.7, seg=4)
        gf.b(D, x - 0.8, x + 0.8, -10.5, -8.5, 2.0, 4.2)
    place(ti, pf, aim(Vector(Wr) - Vector(Er), (0, 0, 1)), Wr)
    # loose cables hanging from the bare shoulder (glowing tips)
    for k, dz in enumerate((-3.0, 0.5, 4.0)):
        p0 = (Sr[0] - 4.0, Sr[1] - 2.0, Sr[2] + dz)
        p1 = (Sr[0] - 7.5 - k, Sr[1] - 14.0 - k * 3, Sr[2] + dz + 1.0)
        rod(g, D, p0, p1, 0.7, seg=4)
        g.b(GL, p1[0] - 0.7, p1[0] + 0.7, p1[1] - 1.2, p1[1] + 0.2, p1[2] - 0.7, p1[2] + 0.7)
    fx('cable_sparks', (Sr[0] - 9, Sr[1] - 16, Sr[2]), 'dripping sparks from the loose shoulder cables')
    core = C.build_core(W(CORE_L), M)
    light(W((0, 17.0, 19.0)), (0.75, 0.3, 1.0), 45, 5)
    fx('core_pulse', W((0, 17, 14)), 'pulsing purple glow sphere; Core_Ring1/2 spin')
    light(W((0, 34.0, 13.0)), (1.0, 0.2, 0.8), 20, 2)

    # ================================================================ AMBIANCE: gantry, crane, scaffolds
    am, a = make('Amb')
    for (x, z) in TOW:
        tower(a, x, z)
    for sx in (-1, 1):   # top rails along z
        a.b(RM, sx * 36.0 - 1.6, sx * 36.0 + 1.6, TOP, TOP + 3.2, -29.5, 23.5)
        a.b(RG, sx * 36.0 - 1.7, sx * 36.0 + 1.7, TOP + 1.2, TOP + 1.7, -29.0, 23.0)
    for z in (-26.0, 20.0):  # top cross beams
        a.b(RM, -38.0, 38.0, TOP + 3.2, TOP + 5.6, z - 1.4, z + 1.4)
    # bridge crane + trolley above the bare right shoulder; hook lowering the missing pauldron
    zb = -2.0
    a.b(D, -39.0, 39.0, TOP + 3.4, TOP + 7.4, zb - 2.2, zb + 2.2)
    a.hazard('F', zb + 2.2, -38.0, 38.0, TOP + 3.6, TOP + 7.2, 16, k1=AC, k2=D)
    for sx in (-1, 1):
        a.b(RM, sx * 36.0 - 2.4, sx * 36.0 + 2.4, TOP + 2.6, TOP + 8.0, zb - 3.4, zb + 3.4)
    tx = -27.0
    a.b(RM, tx - 4.0, tx + 4.0, TOP - 1.0, TOP + 3.4, zb - 3.4, zb + 3.4)
    a.b(RG, tx - 3.0, tx + 3.0, TOP - 1.4, TOP - 1.0, zb - 2.4, zb + 2.4)
    hook_y = 84.0
    for dx in (-1.5, 1.5):
        a.st(RD, (tx + dx, TOP - 1.0, zb), (tx + dx, hook_y + 6.0, zb), 0.5, 0.5, up=(0, 0, 1))
    a.b(RM, tx - 3.0, tx + 3.0, hook_y + 3.0, hook_y + 6.0, zb - 1.6, zb + 1.6)
    a.b(AC, tx - 3.2, tx + 3.2, hook_y + 4.0, hook_y + 4.6, zb - 1.8, zb + 1.8)
    for (px_, pz_) in ((-36.0, -9.0), (-20.0, -9.0), (-36.0, 7.0), (-20.0, 7.0)):
        chain(a, (tx, hook_y + 3.0, zb), (px_ * 0.5 + tx * 0.5, hook_y - 6.0, pz_ * 0.6 + zb * 0.4), link=2.4, w=1.0, kind=RM)
    pp, gp = make('Titan')
    C.pauldron(gp, -1, (0.0, 0.0, 0.0), 1.05)
    place(ti, pp, rot(0, 0, -0.18), (-26.0 + 2.0, hook_y - 14.0, zb))
    fx('crane_hook_sway', (tx, hook_y, zb), 'slow sway of the hanging pauldron (animate, not physics)')
    # welding jib from the front-left tower to the chest
    jb = Vector((36.0, 58.0, 20.0)); je = Vector((17.0, 61.0, 10.0))
    a.b(RM, 32.0, 40.0, 55.0, 61.0, 16.0, 24.0)
    rod(a, RM, tuple(jb), tuple(jb.lerp(je, 0.6)), 1.6, seg=6)
    rod(a, RD, tuple(jb.lerp(je, 0.55)), tuple(je), 1.0, seg=6)
    a.b(AC, je.x - 1.6, je.x + 1.6, je.y - 1.6, je.y + 1.6, je.z - 1.6, je.z + 1.6)
    spike(a, RM, tuple(je), tuple(je + Vector((-3.0, -1.0, 1.0))), 1.2)
    a.b(RG, je.x - 3.6, je.x - 2.6, je.y - 1.5, je.y - 0.5, je.z + 0.5, je.z + 1.5)
    fx('weld_sparks', tuple(je + Vector((-3.2, -1.0, 1.0))), 'bright weld flash (flicker light) + spark shower falling to the deck')
    light(tuple(je + Vector((-3.0, -1.0, 3.0))), (0.95, 0.45, 1.0), 24, 4)
    # scaffold decks (back + right side) with railings and lamps
    for y in (34.0, 66.0):
        a.b(RM, -36.0, 36.0, y - 0.8, y, -29.0, -23.0)
        a.b(RD, -36.0, 36.0, y + 2.6, y + 3.0, -23.4, -22.8)
        a.b(RM, -39.0, -33.0, y - 0.8, y, -26.0, 20.0)
        a.b(RD, -33.4, -32.8, y + 2.6, y + 3.0, -26.0, 20.0)
        for x in range(-30, 31, 12):
            a.b(RD, x - 0.3, x + 0.3, y, y + 3.0, -23.4, -22.8)
        for z in range(-20, 21, 12):
            a.b(RD, -33.4, -32.8, y, y + 3.0, z - 0.3, z + 0.3)
            a.b(RG, -33.6, -32.6, y - 1.6, y - 0.8, z - 0.5, z + 0.5)
        light((-33.0, y - 2.0, 0.0), (0.7, 0.25, 1.0), 18, 1.2)
    # hologram scan ring around the titan (VFX moves it up/down)
    for k in range(16):
        a0 = 2 * math.pi * k / 16; a1 = 2 * math.pi * (k + 1) / 16
        p0 = (27.0 * math.cos(a0), 58.0, -3.0 + 27.0 * math.sin(a0)); p1 = (27.0 * math.cos(a1), 58.0, -3.0 + 27.0 * math.sin(a1))
        g.st(GL, p0, p1, 0.5, 0.3, up=(0, 1, 0))
    fx('scan_ring', (0, 58.0, -3.0), 'hologram scan ring sweeping feet->head (tween Y) with faint vertical scan beams')
    # ground: cracked pad + cable bundles from towers into the plinth, vents
    C.ground(a, rng, 25.0, 44.0, 22)
    for ang in (1.0, 1.4, 2.2, 3.1, 3.9, 4.7, 5.5, 0.4):
        C.fissure(a, rng, ang, 21.0, rng.uniform(34, 44))
    for (x, z) in TOW:
        d = Vector((-x, 0, -z - 4.0)).normalized()
        p0 = Vector((x, 2.0, z)) + d * 4.6; p1 = Vector((0, 1.6, -4.0)) - d * 21.5
        pipe(a, [tuple(p0), tuple(p0.lerp(p1, 0.5) + Vector((0, 0.6, 0))), tuple(p1)], 1.3, kind=RD, collar=RM, glow=RG)
    for (x, z, h) in ((-44.0, -4.0, 4.0), (44.0, -6.0, 5.0), (0.0, -40.0, 5.0)):
        C.vent(a, x, z, h)
    fx('ground_embers', (0, 0.5, 30), 'embers/sparks drifting from fissures')
    sh, s = make('Shards')
    for k in range(5):
        c = (rng.uniform(-30, 30), rng.uniform(70, 92), rng.uniform(-24, 6))
        C.shard(s, c, rng.uniform(1.2, 2.0), rng)
        fx('shard_glow', c, 'bob + spin')
    light((0, 5.0, 26.0), (0.7, 0.25, 1.0), 30, 1.5)
    light((26, 6.0, 16.0), (0.7, 0.25, 1.0), 24, 1.5)
    light((-26, 6.0, 16.0), (0.7, 0.25, 1.0), 24, 1.5)
    return [ti, core, am, sh]
