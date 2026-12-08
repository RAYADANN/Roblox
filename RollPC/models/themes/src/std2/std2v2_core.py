# STD2 v2 cores (22 "case_*" items): the 5 approved concepts (cell, reactor, gyro, crystal, cube) with a new twist per
# item, body paint = rarity tint (build sets the colours), spinning rings (_Ring1/_Ring2) only from Rare up.
# Display size ~2.7 studs, origin = core centre, +Z = front; build shrinks x0.5 into the chest socket.
# Depth kept compact (|z| <= ~0.9 display) so the core reads in the chest bay.
import math
from mathutils import Matrix, Vector
import corebase
from corebase import cg
from tlib import *
from cores7 import rotA, boxA, gem
from kitb import octcol, octcone, octax
from w5nlib import cyl, ringc, ball
from std2 import (fan, heart_fan, heart_split, heart_orb, heart_grid, heart_prism, heart_shards, heart_eclipse,
                  heart_sun, heart_arrow, shield_emblem, crown_spikes, outer_rings)
from lib6 import SC

B, P, S, Y = 'Body', 'Body2', 'Body3', 'Body4'
D, A, G = 'Dark', 'Accent', 'Glow'
PI = math.pi


def sub(g, fn, scale=(1, 1, 1), off=(0, 0, 0), rotz=0.0, remap=None):
    """build fn(g2) in a temp part, then scale (per axis), rotate about Z, translate, and merge into g"""
    p2, g2 = cg('tmp')
    fn(g2)
    M = Matrix.Rotation(rotz, 3, 'Z')
    o = Vector(off) * SC
    for sd, k, pc in p2.pieces:
        q = dict(pc)
        q['pts'] = [tuple(M @ Vector((x * scale[0], y * scale[1], z * scale[2])) + o) for (x, y, z) in pc['pts']]
        g.p.pieces.append((sd, (remap or {}).get(k, k), q))


def foot(g):
    g.b(B, -0.56, 0.56, -1.42, -1.35, -0.56, 0.56)                              # PrimaryPart host (Body)


# ------------------------------------------------------------------ COMMON
def c_archivist(g, R):
    """slim upright battery with a big + terminal and an ivory wrap"""
    sub(g, lambda q: corebase.cell(q, R, body=B, skip=('handle', 'terminals')), (0.78, 1.0, 0.82))
    g.b(P, -0.64, 0.64, -0.40, 0.10, -0.48, 0.48)
    for sx in (-1, 1):
        g.b(B, sx * 0.66 - 0.06, sx * 0.66 + 0.06, -0.90, 0.60, -0.36, 0.36)
    g.b(B, -0.50, 0.50, -0.90, -0.50, 0.46, 0.50)
    g.b(D, -0.66, 0.66, -0.44, -0.40, -0.50, 0.50)
    g.b(D, -0.66, 0.66, 0.10, 0.14, -0.50, 0.50)
    octcol(g, D, 0.0, 0.0, 0.30, 0.95, 1.08)
    octcol(g, P, 0.0, 0.0, 0.18, 1.08, 1.24)
    g.b(D, -0.10, 0.10, 1.24, 1.27, -0.03, 0.03)


def c_deskline(g, R):
    """desk globe: weighted base, static arc stand, ivory globe with a body meridian (gyro twist, no rings)"""
    g.b(D, -0.90, 0.90, -1.35, -1.18, -0.62, 0.62)
    g.b(B, -0.76, 0.76, -1.18, -1.04, -0.52, 0.52)
    octcol(g, D, 0.0, 0.0, 0.14, -1.04, -0.80)
    for i in range(10):                                                          # arc stand (half ring on the -x side)
        a0 = PI / 2 - 0.2 + i * (PI + 0.4) / 10; a1 = a0 + (PI + 0.4) / 10
        g.hull(B, [(r * math.cos(a), r * math.sin(a), z) for a in (a0, a1) for r in (1.02, 1.16) for z in (-0.10, 0.10)])
    ball(g, P, (0, 0, 0), 0.90, n=10)
    ringc(g, B, (0, 0, 0), 0.88, 0.96, 0.16, axis='y', n=12)                     # equator band
    cyl(g, D, (0.0, 1.00, 0.0), 0.10, 0.16, axis='y', n=6)
    cyl(g, D, (0.0, -0.96, 0.0), 0.10, 0.16, axis='y', n=6)
    g.b(D, -0.05, 0.05, -0.30, 0.30, 0.86, 0.94)


def c_ledger(g, R):
    """crystal in a cage: pedestal + gem + four ivory bars and a lid"""
    corebase.crystal(g, R, body=B, claws=False)
    for (x, z) in ((-0.72, -0.72), (0.72, -0.72), (-0.72, 0.72), (0.72, 0.72)):
        g.b(P, x - 0.07, x + 0.07, -0.86, 0.96, z - 0.07, z + 0.07)
    g.b(B, -0.86, 0.86, 0.96, 1.10, -0.86, 0.86)
    g.b(D, -0.50, 0.50, 1.10, 1.18, -0.50, 0.50)
    for y in (-0.20, 0.40):
        g.b(D, -0.79, 0.79, y, y + 0.06, 0.72, 0.78)


def c_relay(g, R):
    """squat canister: low reactor drum with an ivory vent cap"""
    sub(g, lambda q: corebase.reactor(q, R, body=B, skip=('top',)), (1.10, 0.84, 0.90), (0, -0.20, 0))
    octcol(g, P, 0.0, 0.0, 0.50, 0.78, 0.96)
    for i in range(3):
        g.b(D, -0.40, 0.40, 0.96, 1.02, -0.30 + i * 0.30 - 0.04, -0.30 + i * 0.30 + 0.04)
    g.b(D, -0.10, 0.10, 0.96, 1.30, -0.10, 0.10)
    ball(g, P, (0.0, 1.34, 0.0), 0.08, n=6)


def c_vault(g, R):
    """safe: cube vault with a big combination dial and a lever handle"""
    def dial(q, R):
        cyl(q, D, (0, 0.02, 0.0), 0.52, 1.60, axis='z', n=10)
    corebase.cube(g, R, body=B, heart=dial, skip=('crown',))
    cyl(g, P, (0.0, 0.02, 0.86), 0.46, 0.08, axis='z', n=12)
    ringc(g, D, (0.0, 0.02, 0.90), 0.36, 0.46, 0.04, axis='z', n=12)
    for k in range(12):
        a = k * PI / 6
        g.b(D, 0.40 * math.cos(a) - 0.02, 0.40 * math.cos(a) + 0.02, 0.02 + 0.40 * math.sin(a) - 0.02,
            0.02 + 0.40 * math.sin(a) + 0.02, 0.90, 0.93)
    cyl(g, B, (0.0, 0.02, 0.94), 0.18, 0.08, axis='z', n=8)
    for k in range(3):                                                           # lever spokes
        a = PI / 2 + k * 2 * PI / 3
        g.st(D, (0.0, 0.02, 0.98), (0.30 * math.cos(a), 0.02 + 0.30 * math.sin(a), 0.98), 0.06, 0.05)
        ball(g, P, (0.30 * math.cos(a), 0.02 + 0.30 * math.sin(a), 0.99), 0.06, n=6)


# ------------------------------------------------------------------ UNCOMMON
def c_airbox(g, R):
    """box fan: square body frame, front fan with glow hub, corner blocks, little feet"""
    g.b(B, -1.10, 1.10, -1.00, 1.10, -0.40, 0.30)
    g.b(D, -0.92, 0.92, -0.82, 0.92, -0.42, 0.32)
    for (x, y) in ((-1.0, -0.90), (1.0, -0.90), (-1.0, 1.0), (1.0, 1.0)):
        g.b(P, x - 0.16, x + 0.16, y - 0.16, y + 0.16, 0.26, 0.40)
    fan(g, R, (0.0, 0.05, 0.20), 0.84, s=1, nb=7, glow_at=1, grille=True)
    for sx in (-1, 1):
        g.b(D, sx * 0.80 - 0.16, sx * 0.80 + 0.16, -1.35, -1.00, -0.30, 0.20)
    g.b(A, -0.40, 0.40, 1.10, 1.18, -0.20, 0.10)


def c_metro(g, R):
    """twin cells: two slim battery cells bridged by an ivory clamp and a carry handle"""
    for sx in (-1, 1):
        sub(g, lambda q: corebase.cell(q, R, body=B, skip=('handle',)), (0.50, 0.92, 0.80), (sx * 0.48, -0.08, 0))
    g.b(P, -0.90, 0.90, -0.30, 0.10, -0.50, 0.50)
    g.b(D, -0.20, 0.20, -0.34, 0.14, 0.50, 0.56)
    g.f(G, 'F', 0.56, -0.12, 0.12, -0.20, -0.02, 0, 0.03)
    g.b(D, -0.50, -0.38, 0.80, 1.20, -0.08, 0.08)
    g.b(D, 0.38, 0.50, 0.80, 1.20, -0.08, 0.08)
    g.b(P, -0.56, 0.56, 1.20, 1.32, -0.12, 0.12)


def c_office(g, R):
    """monitor: wide cube with a glowing grid screen and rabbit-ear antennae"""
    sub(g, lambda q: corebase.cube(q, R, body=B, heart=heart_grid, skip=('crown',)), (1.18, 0.88, 0.70))
    for sx in (-1, 1):
        g.st(D, (sx * 0.20, 0.82, 0.0), (sx * 0.70, 1.34, -0.10), 0.05, 0.05)
        ball(g, P, (sx * 0.70, 1.36, -0.10), 0.07, n=6)
    g.b(P, -0.40, 0.40, 0.80, 0.92, -0.30, 0.30)


def c_station(g, R):
    """relay station: reactor drum topped by a tilted ivory dish"""
    sub(g, lambda q: corebase.reactor(q, R, body=B, skip=('top',)), (1.0, 0.86, 0.92), (0, -0.16, 0))
    g.b(D, -0.10, 0.10, 0.80, 1.10, -0.10, 0.10)
    M = Matrix.Rotation(-0.5, 3, 'X')
    pts = []
    for i in range(10):
        a = 2 * PI * i / 10
        for (r, h) in ((0.62, 0.20), (0.20, 0.0)):
            v = M @ Vector((r * math.cos(a), h, r * math.sin(a)))
            pts.append((v.x, 1.12 + v.y, v.z))
    g.hull(P, pts)
    v = M @ Vector((0, 0.40, 0))
    g.st(D, (0, 1.14, 0), (v.x, 1.12 + v.y, v.z), 0.04, 0.04)
    ball(g, G, (v.x, 1.12 + v.y, v.z), 0.06, n=6)


def c_vector(g, R):
    """arrow crystal on the pedestal with ivory chevron fins climbing the sides"""
    corebase.crystal(g, R, body=B, heart=heart_arrow, claws=False)
    for sx in (-1, 1):
        for i, y in enumerate((-0.50, -0.06, 0.38)):
            x0 = sx * (0.56 - 0.06 * i)
            g.hull(P if i != 1 else B, [(x0, y, -0.10), (x0, y, 0.10), (x0 + sx * 0.40, y - 0.30, -0.10), (x0 + sx * 0.40, y - 0.30, 0.10),
                                        (x0 + sx * 0.40, y - 0.12, -0.10), (x0 + sx * 0.40, y - 0.12, 0.10), (x0, y + 0.18, -0.10), (x0, y + 0.18, 0.10)])


# ------------------------------------------------------------------ RARE (rings from here)
def c_grid(g, R):
    corebase.cube(g, R, body=B, heart=heart_grid)
    for (x, y) in ((-1.10, -0.70), (1.10, -0.70)):
        octcol(g, D, x, 0.0, 0.14, -1.35, 0.60)
        octcol(g, G, x, 0.0, 0.08, 0.60, 0.90)
        octcol(g, P, x, 0.0, 0.16, -0.40, -0.30)
    outer_rings(g, R, 1)


def c_razor(g, R):
    corebase.crystal(g, R, body=B, heart=heart_prism, claws=False)
    for k in range(4):
        a = PI / 4 + k * PI / 2
        g.hull(P, [rotA(q, a) for q in [(0.70, -0.80, -0.04), (0.70, -0.80, 0.04), (0.70, 0.40, -0.04), (0.70, 0.40, 0.04),
                                        (1.04, -0.40, 0.0), (0.96, 0.80, 0.0)]])
        g.hull(A, [rotA(q, a) for q in [(0.96, 0.80, -0.03), (0.96, 0.80, 0.03), (1.04, -0.40, -0.03), (1.04, -0.40, 0.03),
                                        (1.08, -0.38, 0.0), (1.00, 0.84, 0.0)]])
    outer_rings(g, R, 1, R0=1.26)


def c_rift(g, R):
    corebase.gyro(g, R, body=B, heart=heart_split)
    corebase.gyro_rings(g, R)
    for sx in (-1, 1):
        g.b(P, sx * 1.12 - 0.13, sx * 1.12 + 0.13, -0.60, -0.30, 0.34, 0.40)


def c_shield(g, R):
    corebase.cell(g, R, body=B, heart=shield_emblem)
    for sx in (-1, 1):                                                           # kite wing plates
        g.hull(P, [(sx * 0.84, 0.70, -0.40), (sx * 0.84, 0.70, 0.40), (sx * 0.84, -0.90, -0.30), (sx * 0.84, -0.90, 0.30),
                   (sx * 1.20, 0.50, -0.06), (sx * 1.20, 0.50, 0.06), (sx * 1.04, -0.40, 0.0)])
    outer_rings(g, R, 1)


def c_turbine(g, R):
    corebase.reactor(g, R, body=B, heart=heart_fan)
    corebase.reactor_ring(g, R, 'Ring1', 1.00)
    for sx in (-1, 1):
        octax(g, P, (sx * 0.96, 0.0, 0.0), (sx * 1.30, 0.0, 0.0), 0.30, 0.40)
        octax(g, D, (sx * 1.30, 0.0, 0.0), (sx * 1.36, 0.0, 0.0), 0.40, 0.40)


# ------------------------------------------------------------------ EPIC
def heart_stack(g, R):
    for y, r in ((-0.48, 0.24), (0.0, 0.32), (0.48, 0.24)):
        ball(g, G, (0, y, 0), r, n=8)
    g.b(D, -0.05, 0.05, -0.78, 0.78, -0.05, 0.05)


def c_cascade(g, R):
    corebase.reactor(g, R, body=B, heart=heart_stack)
    for y in (-0.70, 0.70):                                                      # ivory tiers
        g.hull(P, [(0.98 * math.cos(PI / 8 + k * PI / 4), y + d, 0.98 * math.sin(PI / 8 + k * PI / 4)) for k in range(8) for d in (-0.04, 0.04)])
    outer_rings(g, R, 2)


def c_fracture(g, R):
    corebase.crystal(g, R, body=B, heart=heart_shards, claws=True)
    for sx in (-1, 1):
        g.hull(P, [(sx * 0.96, -1.16, -0.30), (sx * 0.96, -1.16, 0.30), (sx * 1.30, -0.50, 0.0), (sx * 1.10, -1.16, 0.0)])
    outer_rings(g, R, 1)


def c_halo(g, R):
    corebase.gyro(g, R, body=B, heart=heart_orb(0.36))
    corebase.gyro_rings(g, R)
    ringc(g, G, (0, 1.42, 0), 0.50, 0.60, 0.05, axis='y', n=12)
    g.b(D, -0.05, 0.05, 1.28, 1.42, -0.05, 0.05)
    for sx in (-1, 1):
        g.hull(P, [(sx * 1.40, 1.18, -0.30), (sx * 1.40, 1.18, 0.30), (sx * 1.40, 0.80, -0.30), (sx * 1.40, 0.80, 0.30),
                   (sx * 1.56, 1.50, 0.0)])


def c_prism(g, R):
    """cube vault turned 45 deg on its corner (diamond silhouette) over its own pedestal"""
    g.b(D, -0.90, 0.90, -1.35, -1.20, -0.70, 0.70)
    g.b(B, -0.70, 0.70, -1.20, -1.08, -0.56, 0.56)
    g.b(P, -0.30, 0.30, -1.08, -0.90, -0.30, 0.30)
    sub(g, lambda q: corebase.cube(q, R, body=B, heart=heart_prism, skip=('crown',)), (0.78, 0.78, 0.78), (0, 0.02, 0), rotz=PI / 4)
    outer_rings(g, R, 1)


# ------------------------------------------------------------------ LEGENDARY
def c_eclipse(g, R):
    corebase.reactor(g, R, body=B, heart=heart_eclipse)
    corebase.reactor_ring(g, R, 'Ring1', 1.00)
    outer_rings(g, R, 2)
    crown_spikes(g, R)
    g.hull(P, [(0.98 * math.cos(PI / 8 + k * PI / 4), d, 0.98 * math.sin(PI / 8 + k * PI / 4)) for k in range(8) for d in (-0.04, 0.04)])


def c_sanctum(g, R):
    corebase.cube(g, R, body=B, heart=heart_orb(0.36))
    for sx in (-1, 1):
        octcol(g, D, sx * 1.18, 0.0, 0.10, -1.30, 0.90)
        octcol(g, P, sx * 1.18, 0.0, 0.14, -1.30, -1.10)
        octcol(g, G, sx * 1.18, 0.0, 0.06, 0.90, 1.10)
    outer_rings(g, R, 2)
    crown_spikes(g, R)


def c_solstice(g, R):
    corebase.crystal(g, R, body=B, heart=heart_sun, claws=True)
    for k in range(8):                                                           # sun rays (static, ivory)
        a = k * PI / 4
        if math.sin(a) < -0.5: continue
        c, sn = math.cos(a), math.sin(a)
        g.hull(P, [(1.00 * c - 0.07 * sn, 0.10 + 1.00 * sn + 0.07 * c, z) for z in (-0.20, -0.12)] +
               [(1.00 * c + 0.07 * sn, 0.10 + 1.00 * sn - 0.07 * c, z) for z in (-0.20, -0.12)] +
               [(1.24 * c, 0.10 + 1.24 * sn, -0.16)])
    outer_rings(g, R, 2)
    crown_spikes(g, R)


CORE = {
    'case_common_archivist': c_archivist, 'case_common_deskline': c_deskline, 'case_common_ledger': c_ledger,
    'case_common_relay': c_relay, 'case_common_vault': c_vault,
    'case_uncommon_airbox': c_airbox, 'case_uncommon_metro': c_metro, 'case_uncommon_office': c_office,
    'case_uncommon_station': c_station, 'case_uncommon_vector': c_vector,
    'case_rare_grid': c_grid, 'case_rare_razor': c_razor, 'case_rare_rift': c_rift, 'case_rare_shield': c_shield,
    'case_rare_turbine': c_turbine,
    'case_epic_cascade': c_cascade, 'case_epic_fracture': c_fracture, 'case_epic_halo': c_halo, 'case_epic_prism': c_prism,
    'case_legendary_eclipse': c_eclipse, 'case_legendary_sanctum': c_sanctum, 'case_legendary_solstice': c_solstice,
}


def core_item(item_id, g, R):
    foot(g)
    CORE[item_id](g, R)
