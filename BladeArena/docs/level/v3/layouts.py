# BladeArena maps v3 — three blockout layouts (single source of truth)
# Coordinates in studs. X east, Z south, Y up. Floor top = 0.
# box: dict(n, f(older), x0,x1,z0,z1,y0,y1, k(ind), tags, wedge=(dir) high-end direction '+x','-x','+z','-z')

def B(n, f, x0, x1, z0, z1, y0, y1, k, tags=(), wedge=None):
    return dict(n=n, f=f, x0=min(x0, x1), x1=max(x0, x1), z0=min(z0, z1), z1=max(z0, z1),
                y0=y0, y1=y1, k=k, tags=list(tags), wedge=wedge)

def rot90(b, times):
    """rotate box by 90deg*times around Y (x,z)->(-z,x)"""
    for _ in range(times % 4):
        x0, x1, z0, z1 = b['x0'], b['x1'], b['z0'], b['z1']
        b = dict(b)
        b['x0'], b['x1'] = -z1, -z0
        b['z0'], b['z1'] = x0, x1
        if b['wedge']:
            b['wedge'] = {'+x': '+z', '+z': '-x', '-x': '-z', '-z': '+x'}[b['wedge']]
    return b

def rotpt(p, times):
    x, z, fx, fz = p
    for _ in range(times % 4):
        x, z = -z, x
        fx, fz = -fz, fx
    return (x, z, fx, fz)

def sym(boxes, order, suffixes):
    out = []
    for b in boxes:
        for i in range(order):
            r = rot90(b, i * (4 // order))
            r['n'] = b['n'] + (suffixes[i] if order > 1 else '')
            out.append(r)
    return out

def symp(pts, order):
    out = []
    for p in pts:
        for i in range(order):
            out.append(rotpt(p, i * (4 // order)))
    return out

def perimeter(hx, hz, h=24):
    return [B('WallN', 'Walls', -hx - 4, hx + 4, -hz - 4, -hz, 0, h, 'perim', ['WallRunnable']),
            B('WallS', 'Walls', -hx - 4, hx + 4, hz, hz + 4, 0, h, 'perim', ['WallRunnable']),
            B('WallW', 'Walls', -hx - 4, -hx, -hz, hz, 0, h, 'perim', ['WallRunnable']),
            B('WallE', 'Walls', hx, hx + 4, -hz, hz, 0, h, 'perim', ['WallRunnable'])]

LOW = ['Vaultable', 'NoWallRun']
MID = ['Climbable']
WR = ['WallRunnable', 'NoClimb']
LEDGE = ['Climbable', 'WallRunnable']

# ---------------------------------------------------------------- V1 ROOFTOPS
def v1():
    hx = hz = 88
    bx = []
    # 3x3 buildings, roofs at 8; streets 12 wide at |x| or |z| in [24,36]
    spans = [(-88, -36), (-24, 24), (36, 88)]
    names = ['W', 'C', 'E']; znames = ['N', 'C', 'S']
    for i, (x0, x1) in enumerate(spans):
        for j, (z0, z1) in enumerate(spans):
            bx.append(B('Bld_' + znames[j] + names[i], 'Buildings', x0, x1, z0, z1, 0, 8, 'roof', LEDGE))
    q = ['', '_E', '_S', '_W']
    base = [
        # corner roof (NW): stair hut shields the corner spawn
        B('Hut', 'RoofCover', -80, -68, -80, -70, 8, 15, 'mid', MID),
        B('AC', 'RoofCover', -60, -54, -76, -72, 8, 11.5, 'low', LOW),
        B('AC2', 'RoofCover', -50, -46, -54, -48, 8, 11.5, 'low', LOW),
        # edge roof (N): crate cluster + spawn shield
        B('CrateN', 'RoofCover', -14, -6, -64, -58, 8, 15, 'mid', MID),
        B('CrateN_low', 'RoofCover', -5, 1, -58, -54, 8, 11.5, 'low', LOW),
        B('ShieldN', 'RoofCover', -4, 4, -80, -76, 8, 15, 'mid', MID),
        B('VentN', 'RoofCover', 10, 16, -48, -42, 8, 15, 'mid', MID),
        B('Billboard', 'RoofCover', -66, -54, -59, -57, 8, 20, 'high', ['NoClimb']),
        # bridge center<->north edge roof across the E-W street (z -36..-24)
        B('Plank', 'Bridges', 8, 12, -36, -24, 6.5, 8, 'plank', ['NoWallRun']),
        # street: mid crate in centre segment against facade, spawn shield at street end, jersey
        B('StreetCrate', 'StreetCover', -36, -30, -4, 4, 0, 7, 'mid', MID),
        B('StreetShield', 'StreetCover', 26, 34, -76, -72, 0, 7, 'mid', MID),
        B('Jersey', 'StreetCover', -33, -27, -64, -56, 0, 3.5, 'low', LOW),
    ]
    bx += sym(base, 4, q)
    # center landmark: water tower on the centre roof + two AC units
    bx.append(B('WaterTower', 'Landmark', -5, 5, -5, 5, 8, 24, 'high', ['NoClimb', 'NoWallRun']))
    bx.append(B('AC_C1', 'RoofCover', 12, 18, -18, -14, 8, 11.5, 'low', LOW))
    bx.append(B('AC_C2', 'RoofCover', -18, -12, 14, 18, 8, 11.5, 'low', LOW))
    bx += perimeter(hx, hz)
    spawns = symp([(-84, -84, 1, 1), (0, -84, 0, 1), (30, -84, 0, 1)], 4)
    spawns = [(x, z, fx, fz, 8 if not (24 <= abs(x) <= 36 or 24 <= abs(z) <= 36) else 0) for x, z, fx, fz in spawns]
    bots = [(x, z, 8) for x in (-60, 0, 60) for z in (-60, 0, 60) if not (x == 0 and z == 0)] + [(0, 14, 8)] + \
           [(x, z, 0) for x in (-30, 30) for z in (-30, 30)] + [(30, -60, 0), (60, 30, 0), (-30, 60, 0), (-60, -30, 0)]
    return dict(id='Rooftops', title='V1 «Крыши» (Rooftops)', hx=hx, hz=hz, boxes=bx, spawns=spawns, bots=bots)

# ---------------------------------------------------------------- V2 LANES
def v2():
    hx, hz = 96, 64
    bx = []
    half = [
        # north spine: wall-run segments 36 long, 16 high + low centre wall
        B('SpineN_W', 'Spines', -80, -44, -24, -20, 0, 16, 'wallrun', WR),
        B('SpineN_E', 'Spines', 44, 80, -24, -20, 0, 16, 'wallrun', WR),
        B('SpineN_Low', 'Spines', -14, 14, -23, -21, 0, 3.5, 'low', LOW),
        # north balcony (T1 = 8) along the north wall + ramp
        B('BalconyN', 'Balconies', -36, 36, -64, -56, 0, 8, 'ledge', LEDGE),
        B('RampN', 'Ramps', 36, 68, -64, -56, 0, 8, 'ramp', [], wedge='-x'),
        # mid lane
        B('MidCrate', 'Cover', -36, -28, -12, -4, 0, 7, 'mid', MID),
        B('MidLow', 'Cover', -60, -52, 4, 7, 0, 3.5, 'low', LOW),
        B('EndTank', 'Cover', -78, -68, -5, 5, 0, 12, 'high', ['NoClimb']),
        # north lane
        B('LaneCrateA', 'Cover', -67, -61, -46, -40, 0, 7, 'mid', MID),
        B('LaneLow', 'Cover', -4, 4, -42, -39, 0, 3.5, 'low', LOW),
        B('LaneCrateB', 'Cover', 49, 55, -42, -36, 0, 7, 'mid', MID),
        # end-yard shields for spawns
        B('YardCrate', 'Cover', -90, -84, -36, -30, 0, 7, 'mid', MID),
    ]
    bx += sym(half, 2, ['', '_r'])
    bx.append(B('HubBlock', 'Landmark', -4, 4, -4, 4, 0, 12, 'high', ['NoClimb']))
    bx += perimeter(hx, hz)
    spawns = symp([(-92, -46, 1, 0), (-92, 2, 1, 0), (-92, 46, 1, 0), (-62, -15, 1, 0), (-62, 15, 1, 0), (-30, -60, 0, 1)], 2)
    spawns = [(x, z, fx, fz, 8 if (abs(z) >= 56 and abs(x) <= 36) else 0) for x, z, fx, fz in spawns]
    bots = [(0, 0, 0), (-40, 0, 0), (40, 0, 0), (-84, 0, 0), (84, 0, 0), (-30, -40, 0), (30, -40, 0), (-80, -44, 0), (80, -44, 0),
            (-30, 40, 0), (30, 40, 0), (-80, 44, 0), (80, 44, 0), (0, -60, 8), (0, 60, 8), (-30, -22, 0), (30, 22, 0)]
    return dict(id='Lanes', title='V2 «Три линии» (Lanes)', hx=hx, hz=hz, boxes=bx, spawns=spawns, bots=bots)

# ---------------------------------------------------------------- V3 OVERPASS
def v3():
    hx, hz = 96, 80
    bx = []
    half = [
        # H-shaped overpass: deck top 10, underside 8 (players walk under it)
        B('DeckW', 'Overpass', -44, -36, -44, 44, 8, 10, 'deck', ['Climbable', 'NoWallRun']),
        B('RampWN', 'Overpass', -44, -36, -76, -44, 0, 10, 'ramp', [], wedge='+z'),
        B('PillarW1', 'Overpass', -42, -38, -38, -34, 0, 8, 'pillar', ['NoParkour']),
        B('PillarW2', 'Overpass', -42, -38, -14, -10, 0, 8, 'pillar', ['NoParkour']),
        B('PillarX1', 'Overpass', -18, -14, -2, 2, 0, 8, 'pillar', ['NoParkour']),
        B('DeckLow', 'Overpass', -42, -38, -26, -20, 10, 13.5, 'low', LOW),
        # wall-run chimney near the west wall
        B('RunWallW', 'Field', -88, -86, -20, 20, 0, 16, 'wallrun', WR),
        # corner tower (spawn shield)
        B('TowerNW', 'Field', -84, -72, -70, -58, 0, 14, 'high', ['NoClimb']),
        B('TowerSW', 'Field', -84, -72, 58, 70, 0, 14, 'high', ['NoClimb']),
        # field islands
        B('CrateA', 'Field', -21, -15, -33, -27, 0, 7, 'mid', MID),
        B('CrateB', 'Field', 11, 17, -57, -51, 0, 7, 'mid', MID),
        B('ShieldN', 'Field', -32, -24, -68, -64, 0, 7, 'mid', MID),
        B('LowN', 'Field', -3, 3, -72, -69, 0, 3.5, 'low', LOW),
        B('CrateC', 'Field', -67, -61, -31, -25, 0, 7, 'mid', MID),
        B('CrateD', 'Field', -73, -67, 21, 27, 0, 7, 'mid', MID),
        B('LowW', 'Field', -64, -56, 48, 51, 0, 3.5, 'low', LOW),
        B('ShieldSW', 'Field', -63, -57, 56, 62, 0, 7, 'mid', MID),
    ]
    bx += sym(half, 2, ['', '_r'])
    # cross deck + south ramps of the west deck / north ramps of the east deck are covered by symmetry;
    # add the second ramp on each long deck (W-S and E-N)
    bx.append(B('RampWS', 'Overpass', -44, -36, 44, 76, 0, 10, 'ramp', [], wedge='-z'))
    bx.append(B('RampEN', 'Overpass', 36, 44, -76, -44, 0, 10, 'ramp', [], wedge='+z'))
    bx.append(B('DeckX', 'Overpass', -36, 36, -4, 4, 8, 10, 'deck', ['Climbable', 'NoWallRun']))
    bx.append(B('DeckSign', 'Landmark', -3, 3, -3, 3, 10, 17, 'mid', ['NoClimb']))
    bx += perimeter(hx, hz)
    spawns = symp([(-88, -74, 1, 1), (-88, 74, 1, -1), (-92, 0, 0, 1), (-28, -74, 0, 1), (-60, 68, 1, -1), (-80, -40, 1, 0)], 2)
    spawns = [(x, z, fx, fz, 0) for x, z, fx, fz in spawns]
    bots = [(0, 0, 10), (-40, 0, 10), (40, 0, 10), (-40, -30, 10), (40, 30, 10), (0, -40, 0), (0, 40, 0), (-60, 0, 0), (60, 0, 0),
            (-60, -50, 0), (60, 50, 0), (-60, 40, 0), (60, -40, 0), (-20, -60, 0), (20, 60, 0), (-80, 0, 0), (80, 0, 0)]
    return dict(id='Overpass', title='V3 «Эстакада» (Overpass)', hx=hx, hz=hz, boxes=bx, spawns=spawns, bots=bots)

ALL = [v1, v2, v3]
