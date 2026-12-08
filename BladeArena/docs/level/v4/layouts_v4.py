# BladeArena maps v4 — CLOSED arenas in RA/DA format (docs/references/maps/format_ra_da.md)
# Coordinates in studs. X east, Z south, Y up. Floor top = 0.  Single source of truth for plan/metrics/Luau.
def B(n, f, x0, x1, z0, z1, y0, y1, k, tags=(), wedge=None):
    return dict(n=n, f=f, x0=min(x0, x1), x1=max(x0, x1), z0=min(z0, z1), z1=max(z0, z1),
                y0=y0, y1=y1, k=k, tags=list(tags), wedge=wedge)

def rot90(b, times):
    for _ in range(times % 4):
        x0, x1, z0, z1 = b['x0'], b['x1'], b['z0'], b['z1']
        b = dict(b); b['x0'], b['x1'] = -z1, -z0; b['z0'], b['z1'] = x0, x1
        if b['wedge']:
            b['wedge'] = {'+x': '+z', '+z': '-x', '-x': '-z', '-z': '+x'}[b['wedge']]
    return b

def rotpt(p, times):
    x, z, fx, fz, y = p
    for _ in range(times % 4):
        x, z = -z, x; fx, fz = -fz, fx
    return (x, z, fx, fz, y)

def sym(boxes, order):
    sfx = {1: [''], 2: ['', '_r'], 4: ['', '_E', '_S', '_W']}[order]
    out = []
    for b in boxes:
        for i in range(order):
            r = rot90(b, i * (4 // order)); r['n'] = b['n'] + sfx[i]; out.append(r)
    return out

def symp(pts, order):
    return [rotpt(p, i * (4 // order)) for p in pts for i in range(order)]

def symb(pts, order):
    return [(r[0], r[1], r[4]) for r in symp([(x, z, 0, 0, y) for x, z, y in pts], order)]

def perimeter(hx, hz, h=24):
    T = ['WallRunnable', 'NoClimb']
    return [B('WallN', 'Walls', -hx - 4, hx + 4, -hz - 4, -hz, 0, h, 'perim', T),
            B('WallS', 'Walls', -hx - 4, hx + 4, hz, hz + 4, 0, h, 'perim', T),
            B('WallW', 'Walls', -hx - 4, -hx, -hz, hz, 0, h, 'perim', T),
            B('WallE', 'Walls', hx, hx + 4, -hz, hz, 0, h, 'perim', T)]

# tags by role (MovementConfig: vault 1.5–4.2, climb 3–9.5 (tag ≤12), wallrun needs a jump + wall)
LOW = ['Vaultable', 'NoWallRun']          # 3.5  — jersey/sandbags/pipes: vault, never blocks view
MID = ['Climbable']                        # 6    — crate: full cover crouch-free, climb on top
CONT = ['Climbable', 'WallRunnable']       # 8.5  — container: cover + perch, wallrun along sides
WALL = ['WallRunnable', 'NoClimb']         # 16   — partition: blocks view, wallrun, no climb over
DECK = ['Climbable']                       # top 9 — gallery/slab edge, climb from floor
HIGH = ['NoClimb', 'NoWallRun']            # landmark legs/pillars

# ------------------------------------------------------------------ A. DEPOT (port warehouse + container yard)
def depot():
    hx = hz = 72
    b = []
    # north warehouse hall (roofed, 16 high, 3 doors + open west end)
    b.append(B('HallRoof', 'Hall', -32, 72, -72, -46, 16, 17, 'roof', ['NoClimb']))
    for n, x0, x1 in [('HallWall_a', -32, -22), ('HallWall_b', -12, 14), ('HallWall_c', 24, 48), ('HallWall_d', 58, 72)]:
        b.append(B(n, 'Hall', x0, x1, -46, -44, 0, 16, 'wall', WALL))
    b.append(B('HallWestJamb', 'Hall', -34, -32, -72, -62, 0, 16, 'wall', WALL))
    b += [B('HallCrateA', 'Hall', -2, 4, -66, -60, 0, 6, 'mid', MID),
          B('HallCrateB', 'Hall', 30, 36, -56, -50, 0, 6, 'mid', MID),
          B('HallPallets', 'Hall', 52, 60, -68, -64, 0, 3.5, 'low', LOW),
          B('HallShelf', 'Hall', 12, 26, -72, -68, 0, 8.5, 'cont', ['NoClimb'])]
    # NW yard
    b.append(B('ContNW', 'Containers', -62, -54, -68, -48, 0, 8.5, 'cont', CONT))
    # west corridor: double-stacked containers form the inner wall
    b += [B('StackW', 'Containers', -52, -44, -34, 6, 0, 17, 'cont2', WALL),
          B('ContW', 'Containers', -52, -44, 16, 36, 0, 8.5, 'cont', CONT),
          B('JerseyW', 'Cover', -66, -58, -14, -11, 0, 3.5, 'low', LOW)]
    # centre: gantry crane (landmark) over a container
    for i, (x0, z0) in enumerate([(-14, -14), (11, -14), (-14, 11), (11, 11)]):
        b.append(B(f'CraneLeg{i+1}', 'Crane', x0, x0 + 3, z0, z0 + 3, 0, 30, 'high', HIGH))
    b += [B('CraneBeamN', 'Crane', -14, 14, -14, -11, 27, 30, 'high', HIGH),
          B('CraneBeamS', 'Crane', -14, 14, 11, 14, 27, 30, 'high', HIGH),
          B('ContC', 'Containers', -10, 10, -4, 4, 0, 8.5, 'cont', CONT),
          B('JerseyC1', 'Cover', -30, -22, -24, -21, 0, 3.5, 'low', LOW),
          B('JerseyC2', 'Cover', 22, 30, 21, 24, 0, 3.5, 'low', LOW),
          B('CrateC', 'Cover', -26, -20, 14, 20, 0, 6, 'mid', MID)]
    # east yard
    b += [B('ContE1', 'Containers', 30, 38, -32, -12, 0, 8.5, 'cont', CONT),
          B('ContE2', 'Containers', 22, 42, 30, 38, 0, 8.5, 'cont', CONT),
          B('StackE', 'Containers', 44, 52, -12, 28, 0, 17, 'cont2', WALL),
          B('StackC', 'Containers', -26, -10, 22, 30, 0, 17, 'cont2', WALL)]
    # east gallery (catwalk 9 along the wall) + ramp
    b += [B('Gallery', 'Gallery', 62, 72, -40, 44, 8, 9, 'deck', DECK),
          B('GalleryRamp', 'Gallery', 62, 72, 44, 64, 0, 9, 'ramp', [], '-z'),
          B('GalleryRail1', 'Gallery', 62, 63, -24, -8, 9, 12.5, 'low', LOW),
          B('GalleryRail2', 'Gallery', 62, 63, 16, 32, 9, 12.5, 'low', LOW)]
    # south: container row splits yard / truck lane
    b += [B('ContS1', 'Containers', -40, -20, 40, 48, 0, 8.5, 'cont', CONT),
          B('ContS2', 'Containers', -4, 16, 40, 48, 0, 8.5, 'cont', CONT),
          B('Truck', 'Cover', -26, 0, 56, 64, 0, 10, 'truck', ['Climbable', 'WallRunnable']),
          B('JerseyS1', 'Cover', 20, 28, 58, 61, 0, 3.5, 'low', LOW),
          B('JerseyS3', 'Cover', 36, 44, 50, 53, 0, 3.5, 'low', LOW)]
    # SW office (roofed room, 2 doors)
    b += [B('OfficeRoof', 'Office', -72, -44, 46, 72, 16, 17, 'roof', ['NoClimb']),
          B('OfficeN_a', 'Office', -72, -62, 44, 46, 0, 16, 'wall', WALL),
          B('OfficeN_b', 'Office', -54, -44, 44, 46, 0, 16, 'wall', WALL),
          B('OfficeE', 'Office', -46, -44, 46, 58, 0, 16, 'wall', WALL),
          B('OfficeDesk', 'Office', -62, -54, 56, 60, 0, 3.5, 'low', LOW)]
    b += perimeter(hx, hz)
    spawns = [(-46, -62, 1, 0, 0), (-62, -24, 0, 1, 0), (-66, 66, 1, -1, 0), (8, 66, 0, -1, 0), (50, 66, -1, -1, 0),
              (67, -32, 0, 1, 9), (64, -60, -1, 0, 0), (-24, -60, 1, 0, 0), (-34, 28, 1, 0, 0), (56, 6, -1, 0, 0)]
    bots = [(0, -58, 0), (40, -60, 0), (-60, -40, 0), (-62, 0, 0), (-60, 40, 0), (-30, -10, 0), (20, -20, 0),
            (0, 20, 0), (-30, 30, 0), (30, 0, 0), (50, -30, 0), (50, 40, 0), (10, 54, 0), (-58, 52, 0), (-34, 64, 0), (67, 0, 9), (67, 30, 9)]
    return dict(id='Depot', title='A · DEPOT — портовый склад + контейнерный двор', display='Depot (blockout v4)',
                hx=hx, hz=hz, boxes=b, spawns=spawns, bots=bots, levels=[0, 9])

# ------------------------------------------------------------------ B. LAB (tile test facility, 4-fold symmetric)
def lab():
    hx = hz = 64
    q = []
    # NE room (x 22..64, z -64..-22): door in each inner wall + vault window
    q += [B('RoomW_a', 'Rooms', 21, 23, -64, -50, 0, 16, 'wall', WALL),
          B('RoomW_b', 'Rooms', 21, 23, -40, -22, 0, 16, 'wall', WALL),
          B('RoomS_a', 'Rooms', 22, 26, -23, -21, 0, 16, 'wall', WALL),
          B('RoomS_win', 'Rooms', 26, 34, -23, -21, 0, 3.5, 'low', LOW),
          B('RoomS_b', 'Rooms', 34, 40, -23, -21, 0, 16, 'wall', WALL),
          B('RoomS_c', 'Rooms', 50, 64, -23, -21, 0, 16, 'wall', WALL),
          B('RoomCrate', 'Rooms', 36, 42, -52, -46, 0, 6, 'mid', MID),
          B('RoomTank', 'Rooms', 48, 56, -40, -32, 0, 8.5, 'cont', CONT),
          B('RoomLow', 'Rooms', 30, 38, -34, -31, 0, 3.5, 'low', LOW)]
    # centre atrium walls (16-wide opening on each side)
    q += [B('AtriumN_a', 'Atrium', -22, -8, -23, -21, 0, 16, 'wall', WALL),
          B('AtriumN_b', 'Atrium', 8, 21, -23, -21, 0, 16, 'wall', WALL),
          B('Planter', 'Atrium', -15, -9, -15, -9, 0, 3.5, 'low', LOW)]
    # north edge hall: raised platform 9 against the perimeter + ramp, crate, low
    q += [B('Platform', 'Halls', -14, 14, -64, -54, 0, 9, 'ledge', ['Climbable', 'WallRunnable']),
          B('PlatformRamp', 'Halls', -21, -14, -64, -54, 0, 9, 'ramp', [], '+x'),
          B('HallCrate', 'Halls', -4, 4, -40, -34, 0, 6, 'mid', MID),
          B('HallLow', 'Halls', 8, 16, -30, -27, 0, 3.5, 'low', LOW),
          B('PlatformRail', 'Halls', -6, 6, -54, -53, 9, 12.5, 'low', LOW)]
    b = sym(q, 4)
    b.append(B('Pillar', 'Atrium', -3, 3, -3, 3, 0, 28, 'high', HIGH))
    b += perimeter(hx, hz)
    spawns = symp([(56, -56, -1, 1, 0), (0, -59, 0, 1, 9)], 4)
    bots = symb([(0, 0 - 14, 0), (0, -44, 0), (40, -40, 0), (54, -28, 0), (0, -58, 9), (-34, -40, 0)], 4)
    return dict(id='Lab', title='B · LAB — плиточный полигон: 4 комнаты, 4 зала, атриум', display='Lab (blockout v4)',
                hx=hx, hz=hz, boxes=b, spawns=spawns, bots=bots, levels=[0, 9])

# ------------------------------------------------------------------ C. SITE (construction site, frame building 2 levels)
def site():
    hx, hz = 80, 64
    q = []
    # frame building 80×52: ground-floor shell 8 + slab 8..9 (edge = climb 9 everywhere), hole 12×12 over the centre hall
    q += [B('ShellN_a', 'Frame', -40, -30, -26, -24, 0, 8, 'wall', ['Climbable', 'WallRunnable']),
          B('ShellN_b', 'Frame', -22, 20, -26, -24, 0, 8, 'wall', ['Climbable', 'WallRunnable']),
          B('ShellN_c', 'Frame', 28, 40, -26, -24, 0, 8, 'wall', ['Climbable', 'WallRunnable']),
          B('ShellW_a', 'Frame', -40, -38, -24, -6, 0, 8, 'wall', ['Climbable', 'WallRunnable']),
          B('ShellW_b', 'Frame', -40, -38, 12, 26, 0, 8, 'wall', ['Climbable', 'WallRunnable']),
          B('InnerW_a', 'Frame', -13, -11, -24, -8, 0, 8, 'wall', WALL),
          B('SlabN', 'Frame', -40, 40, -26, -6, 8, 9, 'deck', DECK),
          B('SlabW', 'Frame', -40, -6, -6, 6, 8, 9, 'deck', DECK),
          B('RampN', 'Frame', 0, 20, -34, -26, 0, 9, 'ramp', [], '+x'),
          B('RoofWall', 'Frame', -12, -10, -22, -4, 9, 17, 'wall', WALL),
          B('RoofRail', 'Frame', -36, -20, -26, -25, 9, 12.5, 'low', LOW),
          B('RoofCrate', 'Frame', 22, 28, -20, -14, 9, 15, 'mid', MID),
          B('HallCrate', 'Frame', -30, -24, -16, -10, 0, 6, 'mid', MID)]
    # north scaffold gallery + ramp
    q += [B('Scaffold', 'Scaffold', -56, 40, -64, -58, 8, 9, 'deck', DECK),
          B('ScaffoldRamp', 'Scaffold', 40, 56, -64, -58, 0, 9, 'ramp', [], '-x')]
    # yard: hoardings split the ring into pockets, containers, mixer, pipes
    q += [B('HoardNW', 'Yard', -60, -58, -64, -42, 0, 16, 'wall', WALL),
          B('HoardW', 'Yard', -80, -62, 0, 2, 0, 16, 'wall', WALL),
          B('ContN', 'Yard', 46, 54, -54, -34, 0, 8.5, 'cont', CONT),
          B('Mixer', 'Yard', -32, -26, -46, -40, 0, 6, 'mid', MID),
          B('Pipes', 'Yard', -12, 2, -48, -44, 0, 3.5, 'low', LOW),
          B('StackW', 'Yard', -72, -64, 20, 40, 0, 17, 'cont2', WALL),
          B('SandBagsW', 'Yard', -56, -52, -20, -10, 0, 3.5, 'low', LOW),
          B('CrateW', 'Yard', -66, -60, -26, -20, 0, 6, 'mid', MID)]
    b = sym(q, 2)
    b += [B('CraneMast', 'Landmark', 62, 66, -56, -52, 0, 44, 'high', HIGH),
          B('CraneMast_r', 'Landmark', -66, -62, 52, 56, 0, 44, 'high', HIGH)]
    b += perimeter(hx, hz)
    spawns = symp([(-72, -56, 1, 1, 0), (-72, 54, 1, -1, 0), (-30, -61, 1, 0, 9), (-70, -8, 1, 0, 0)], 2)
    bots = symb([(-50, -30, 0), (-70, -50, 0), (-20, -38, 0), (-25, -15, 9), (0, -12, 0), (-20, -18, 0), (-56, 12, 0),
                 (-60, 50, 0), (10, -52, 0), (-10, -61, 9), (0, -14, 9)], 2)
    return dict(id='Site', title='C · SITE — стройка: каркас 2 яруса + дворы-карманы', display='Site (blockout v4)',
                hx=hx, hz=hz, boxes=b, spawns=spawns, bots=bots, levels=[0, 9])

ALL = [depot, lab, site]
