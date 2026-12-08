# Steal a Door - agent 3d-A v3: "WOW" voxel portal-gates (5 rarities; 2 variants for Common and Mythic)
# and Mystery lootbox v3 (2 variants x 5 rarities). Builds on tools/blender/sad_vox.py (Vox greedy meshing,
# stud texture on all faces, materials) and sad_build.py (finish_model, bake + FBX export).
# No sign boards (GDD s18). Separate animatable parts: Leaf_L/Leaf_R (hinges), Float_N (floating cubes),
# Glow_* (Neon parts), Sun / Halo (rotating rings), Lid (lootbox).
# Usage (Blender MCP):
#   ROOT = r"C:\Projects\Roblox\StealADoor"; exec(open(ROOT + r"\tools\blender\sad_vox3.py", encoding="utf-8").read())
#   v3_build_all(); v3_render_all(); v3_export_all()
import os, re, math, random
ROOT = globals().get("ROOT", r"C:\Projects\Roblox\StealADoor")
exec(open(os.path.join(ROOT, "tools", "blender", "sad_vox.py"), encoding="utf-8").read(), globals())
PREV = os.path.join(ROOT, "docs", "references", "3d_previews_v3")

for k, c0, c1, kw in (
    ("w3_bark", "#4A2A12", "#7A4A24", dict(rough=0.85)), ("w3_bark2", "#3C220E", "#66401E", dict(rough=0.85)),
    ("w3_leaf", "#1E7A2A", "#62D24A", dict(rough=0.8)), ("w3_leaf2", "#17662A", "#47B43E", dict(rough=0.8)),
    ("w3_slate", "#33507A", "#7A9AC8", dict(rough=0.75)), ("w3_slate2", "#2B4468", "#6884B0", dict(rough=0.75)),
    ("w3_ice", "#B4CCE6", "#F6FBFF", dict(rough=0.35)), ("w3_icecrys", "#3FA8F0", "#D6F4FF", dict(rough=0.08)),
    ("w3_steel", "#22344F", "#48658F", dict(rough=0.45, metal=0.2)),
    ("w3_vio", "#2E1A52", "#6440A4", dict(rough=0.7)), ("w3_vio2", "#26164A", "#553494", dict(rough=0.7)),
    ("w3_sand", "#C29A64", "#FBE8C2", dict(rough=0.7)), ("w3_sand2", "#AE8652", "#ECD3A2", dict(rough=0.7)),
    ("w3_obs", "#120E1E", "#342A4E", dict(rough=0.7)), ("w3_obs2", "#1A1428", "#40345E", dict(rough=0.7)),
    ("w3_navy", "#0C1430", "#26387A", dict(rough=0.6)), ("w3_navy2", "#0A1028", "#1E2E66", dict(rough=0.6)),
    ("w3_blue", "#1648B0", "#3E9CFF", {}), ("w3_blue2", "#123C94", "#2F80E0", {}), ("w3_blueq", "#0A2260", "#153C94", {}),
    ("w3_purp", "#40188E", "#8A48EA", {}), ("w3_purp2", "#36147A", "#7438CC", {}), ("w3_purpq", "#1E0A48", "#341470", {}),
    ("w3_amb", "#4A1606", "#7E300E", {}), ("w3_amb2", "#3E1205", "#6A280B", {}),
    ("w3_myth", "#160C24", "#3A1E52", {}), ("w3_myth2", "#120A1E", "#301846", {}),
):
    MDEF(k, c0, c1, stud=0.62, ao=0.45, **kw)

# ------------------------------------------------------------------ part groups (hidden-face culling between parts of one group)
GRP = {}
_NEON_RE = re.compile(r"_Neon\d+$")


def grp(part):
    return GRP.get(part, _NEON_RE.sub("", part))


def G(name, group):
    GRP[name] = group
    return name


def N(hx): return "neon:" + hx


# ------------------------------------------------------------------ door opening: 6 x 9 studs, threshold z = 1.0 (2 base layers)
K0, K1 = 2, 20


def open_set(kind):
    S = set()
    for i in range(-6, 6):
        for k in range(K0, K1):
            x = (i + 0.5) * 0.5; z = (k + 0.5) * 0.5
            if kind == "rect" or z < 7.0: ok = True
            elif kind == "arch": ok = math.hypot(x, z - 7.0) < 3.05
            else: ok = math.hypot(x + 0.6, z - 7.0) < 3.62 and math.hypot(x - 0.6, z - 7.0) < 3.62  # pointed
            if ok: S.add((i, k))
    return S


def dmap(S, cheb=False, imin=-13, imax=13, kmax=34):
    pts = list(S); D = {}
    for i in range(imin, imax):
        for k in range(K0, kmax):
            if (i, k) in S: continue
            if cheb: D[(i, k)] = min(max(abs(i - a), abs(k - b)) for a, b in pts)
            else: D[(i, k)] = min(math.hypot(i - a, k - b) for a, b in pts)
    return D


def carve(v, S, j0=-12, j1=12):
    for i, k in S:
        for j in range(j0, j1): v.set(i, j, k, None, None)


def leaf_side(i): return "L" if i < 0 else "R"


def leaf_set(v, i, j, k, key, glow=False):
    s = leaf_side(i)
    part = G("Glow_Leaf_" + s, "Leaf_" + s) if glow else "Leaf_" + s
    v.set(i, j, k, part, key)


def door_common_pts(m):
    m.pts.update({"Hinge_L": (-3.0, 0.5, 1.0), "Hinge_R": (3.0, 0.5, 1.0), "PortalCenter": (0, -0.3, 5.5),
                  "Opening": (6.0, 9.0), "Threshold": (0, 0, 1.0)})


def portal3(m):
    box(m, "Portal", "v_portal", (0, -0.3, 1.0 + 4.5), (5.9, 0.06, 8.95))


def emit_door(v, m):
    """clip to the 12 x 16 stud envelope (x cells -12..11, z cells 0..31), emit, add Portal + points"""
    for c in [c for c in v.c if not (-12 <= c[0] < 12 and 0 <= c[2] < 32)]: del v.c[c]
    v.emit(m); portal3(m); door_common_pts(m)


def float_block(v, n, x0, x1, y0, y1, z0, z1, key, glow=None, glow_cells=()):
    """floating chunk = own part Float_n; glow cells (neon) -> part Float_n_Glow (weld to Float_n)"""
    part = "Float_%d" % n
    for i in range(x0, x1):
        for j in range(y0, y1):
            for k in range(z0, z1):
                v.set(i, j, k, part, key(i, j, k) if callable(key) else key)
    if glow:
        gp = G("Float_%d_Glow" % n, part)
        for c in glow_cells: v.set(*c, gp, N(glow))
    return part


def base_steps(v, layers, keys, seed=1, edge=None):
    """layers: list of (k, i0, i1, j0, j1); edge: key for the front row of each step"""
    for n, (k, i0, i1, j0, j1) in enumerate(layers):
        for i in range(i0, i1):
            for j in range(j0, j1):
                key = brick_key(keys, i + 3 * j, k, seed + n, 3)
                if edge and j == j1 - 1: key = edge
                v.set(i, j, k, "Frame", key)


def vine(v, i, j, k_top, length, keys=("v_moss", "v_moss2"), part="Frame"):
    for t in range(length): v.set(i, j, k_top - t, part, keys[(t + i) % 2])


# ================================================================== COMMON A: "Stone Gate" (trilithon + double wooden gate)
def door_common_A3():
    STUD[:] = [0.5, (0, 0, 0)]
    m = Model("Door_Common_A", "doors/v3"); v = Vox(0.5)
    S = open_set("rect")
    ST = ["v_stone", "v_stone2", "v_stone3"]
    base_steps(v, [(0, -12, 12, -4, 6), (1, -11, 11, -3, 4)], ST, 1)
    for sx in (-1, 1):
        ia, ib = (-11, -7) if sx < 0 else (7, 11)
        for i in range(ia, ib):                         # pillar: 2 x 2 studs, bricks
            for j in range(-2, 2):
                for k in range(4, 19): v.set(i, j, k, "Frame", brick_key(ST, i, k, 3 + sx, 2))
        pa, pb = (-12, -6) if sx < 0 else (6, 12)
        for i in range(pa, pb):                         # plinth + capital (wider)
            for j in range(-3, 3):
                for k in (2, 3): v.set(i, j, k, "Frame", "v_stone3" if k == 3 else "v_stone2")
                for k in (19, 20): v.set(i, j, k, "Frame", "v_stone3" if k == 19 else "v_stone")
        lj = -7 if sx < 0 else 6                        # wooden jamb (recessed one cell)
        for k in range(2, 20):
            for j in (-1, 0): v.set(lj, j, k, "Frame", "v_wood_dk")
        for (ci, ck) in (((-12 if sx < 0 else 11), 18), ((-11 if sx < 0 else 10), 4)):   # chipped corners
            v.set(ci, 2 if ck > 10 else 1, ck, None, None)
    for i in range(-7, 7):
        for j in (-1, 0): v.set(i, j, 20, "Frame", "v_wood_dk")
    # lintel (3 layers) with darker end blocks, stepped capstone, keystone with amber gem
    for i in range(-12, 12):
        for j in range(-2, 2):
            for k in (21, 22, 23):
                v.set(i, j, k, "Frame", "v_stone2" if i in (-12, 11) else brick_key(ST, i, k, 7, 3))
    v.box(-9, 9, -2, 2, 24, 25, "Frame", "v_stone3")
    v.box(-5, 5, -2, 2, 25, 26, "Frame", "v_stone")
    v.box(-2, 2, -2, 3, 23, 28, "Frame", "v_stone3")
    v.box(-1, 1, -2, 3, 28, 29, "Frame", "v_stone3")
    gm = G("Glow_Gem", "Frame")
    v.box(-1, 1, 3, 4, 24, 27, gm, N("#FFB547"))
    # moss on top surfaces + vines down the pillar fronts
    for i in range(-12, 12):
        for j in range(-2, 2):
            top = max(k for k in range(20, 30) if v.get(i, j, k)) if any(v.get(i, j, k) for k in range(20, 30)) else None
            if top and H("mA", i, j) < 0.5 and v.get(i, j, top)[0] == "Frame" and abs(i) > 1:
                v.set(i, j, top + 1, "Frame", "v_moss" if H("mB", i, j) < 0.6 else "v_moss2")
    for i, ln in ((-11, 6), (-10, 3), (-8, 4), (8, 5), (10, 3)): vine(v, i, 2, 22, ln)
    for i, j in ((-11, 2), (-10, 2), (8, 2), (9, 2), (-12, 1), (10, 2)): v.set(i, j, 4, "Frame", "v_moss")
    # sconces on the pillar fronts (iron bracket + amber flame)
    gl = G("Glow_Lantern", "Frame")
    for i in (-10, 9):
        v.set(i, 2, 12, "Frame", "v_iron"); v.set(i, 3, 12, "Frame", "v_iron"); v.set(i, 3, 13, "Frame", "v_iron")
        v.set(i, 3, 14, gl, N("#FFB547")); v.set(i, 3, 15, gl, N("#FFB547")); v.set(i, 3, 16, "Frame", "v_iron")
    # two small mossy stones hovering above the capstone
    float_block(v, 1, -11, -8, -1, 1, 27, 29, lambda i, j, k: "v_moss" if k == 28 else "v_stone3")
    float_block(v, 2, 8, 10, -1, 1, 26, 28, lambda i, j, k: "v_moss2" if k == 27 else "v_stone")
    carve(v, S)
    # double gate: vertical planks, iron bands, ring handles
    for i, k in S:
        leaf_set(v, i, 0, k, "v_wood_lt" if (i // 2) % 2 else "v_wood_lt2")
    for i in range(-6, 6):
        for k in (4, 16): leaf_set(v, i, 1, k, "v_iron")
    for i in (-1, 0):
        leaf_set(v, i, 1, 10, "v_iron"); leaf_set(v, i, 1, 11, "v_iron"); leaf_set(v, i, 2, 9, "v_iron")
    emit_door(v, m)
    m.notes["idea"] = "Common A Stone Gate: mossy stone trilithon, wooden double gate, amber keystone gem + sconces, 2 hovering stones"
    return m


# ================================================================== COMMON B: "Tree Gate" (two trunks grow into a leafy crown)
def door_common_B3():
    STUD[:] = [0.5, (0, 0, 0)]
    m = Model("Door_Common_B", "doors/v3"); v = Vox(0.5)
    S = open_set("arch"); D = dmap(S)
    BK = ["w3_bark", "w3_bark2"]
    base_steps(v, [(0, -12, 12, -4, 6), (1, -10, 10, -3, 4)], ["v_stone", "v_stone2", "v_moss2"], 5)
    for (i, k), d in D.items():
        x = (i + 0.5) * 0.5; z = (k + 0.5) * 0.5
        if d < 1.5:
            for j in (-1, 0): v.set(i, -0 + j, k, "Frame", "v_wood_dk")
        elif (d < 4.6 and z < 7.5) or (d < 3.6 and z >= 7.5):
            for j in range(-2, 2): v.set(i, j, k, "Frame", "w3_bark" if (i + (k // 5)) % 3 else "w3_bark2")
    for sx in (-1, 1):                                  # roots spreading over the steps
        for t, (di, dj, ln) in enumerate(((0, 2, 3), (1, 3, 2), (-1, -3, 2), (2, -2, 2), (3, 1, 1))):
            ci = (-9 if sx < 0 else 8) + sx * di
            for s in range(ln + 1):
                v.set(ci + sx * s, dj + (1 if dj > 0 else -1) * (s // 2), 2, "Frame", "w3_bark2")
        for k in (2, 3):
            for j in range(-3, 3):
                for i in ((-11, -10) if sx < 0 else (9, 10)): v.set(i, j, k, "Frame", "w3_bark2")
    # leafy crown: overlapping voxel blobs (two greens)
    for (ci, cj, ck, r) in ((-7, 0, 23, 4.6), (6, 0, 23, 4.6), (0, 0, 26, 5.2), (-4, -1, 27, 3.6), (4, -1, 27, 3.6), (-9, 0, 19, 3.0), (8, 0, 19, 3.0)):
        R = int(math.ceil(r))
        for i in range(-R, R):
            for j in range(-R, R):
                for k in range(-R, R):
                    if math.hypot(i + 0.5, j + 0.5, k + 0.5) < r - 0.35 * H("bl", ci + i, cj + j, ck + k):
                        ii, kk = ci + i, ck + k
                        if -12 <= ii < 12 and kk < 32 and (ii, kk) not in S and D.get((ii, kk), 9) > 2.4:
                            v.set(ii, cj + j, kk, "Frame", "w3_leaf" if H("lc", ii, j, kk) < 0.62 else "w3_leaf2")
    for i, ln in ((-11, 4), (-9, 6), (-6, 3), (5, 4), (8, 6), (10, 3)): vine(v, i, 3, 20, ln, ("w3_leaf2", "v_moss"))
    # fireflies: single neon cubes, each its own part (bob/float)
    for n, (i, j, k) in enumerate(((-11, 4, 15), (10, 4, 13), (-6, 5, 29), (6, 4, 30), (-12, 2, 9), (11, 3, 24)), 1):
        v.set(i, j, k, "Float_%d" % n, N("#FFE066"))
    carve(v, S)
    for i, k in S:                                      # gate: planks + leaf-green band + bronze handles
        leaf_set(v, i, 0, k, "v_wood_lt" if (i // 2) % 2 else "v_wood_lt2")
    for i in range(-6, 6):
        for k in (5, 15):
            if (i, k) in S: leaf_set(v, i, 1, k, "v_wood_dk")
    for i in (-1, 0): leaf_set(v, i, 1, 10, "v_bronze"); leaf_set(v, i, 2, 10, "v_bronze")
    emit_door(v, m)
    m.notes["idea"] = "Common B Tree Gate: two trunks + roots, leafy crown, vines, 6 fireflies (Float_1..6)"
    return m


# ================================================================== RARE: "Frost Rune Gate" (pointed arch, cyan runes)
RUNES = [["#.#", ".#.", "#.#", ".#.", "#.#"], ["###", "#..", "##.", "#..", "###"], [".#.", "###", ".#.", ".#.", "#.#"],
         ["#.#", "###", "#.#", "#.#", "###"]]


def rune_cells(idx, i0, k0):
    pat = RUNES[idx % len(RUNES)]
    return [(i0 + c, k0 + (len(pat) - 1 - r)) for r, row in enumerate(pat) for c, ch in enumerate(row) if ch == "#"]


def door_rare3():
    STUD[:] = [0.5, (0, 0, 0)]
    m = Model("Door_Rare", "doors/v3"); v = Vox(0.5)
    S = open_set("pointed"); D = dmap(S)
    SL = ["w3_slate", "w3_slate2"]
    base_steps(v, [(0, -12, 12, -4, 7), (1, -11, 11, -3, 5)], SL, 3, edge="w3_ice")
    rim = G("Glow_Rim", "Frame"); rn = G("Glow_Runes", "Frame")
    for (i, k), d in D.items():
        z = (k + 0.5) * 0.5
        if d < 1.5:
            for j in (-2, -1, 0): v.set(i, j, k, "Frame", "w3_ice")
            v.set(i, 1, k, rim, N("#4FE3FF"))
        elif d < 2.6:
            for j in range(-2, 3): v.set(i, j, k, "Frame", "w3_ice")
        elif d < 5.6:
            for j in range(-2, 2): v.set(i, j, k, "Frame", brick_key(SL, i, k, 9, 2))
        elif d < 6.6 and k < 30:
            for j in range(-1, 1): v.set(i, j, k, "Frame", "w3_slate2")
    for sx in (-1, 1):                                 # plinths
        for i in (range(-12, -6) if sx < 0 else range(6, 12)):
            for j in range(-3, 3):
                for k in (2, 3): v.set(i, j, k, "Frame", "w3_ice" if k == 3 else "w3_slate2")
        for (ci, ck) in rune_cells(3, -10 if sx < 0 else 7, 8): v.set(ci, 2, ck, rn, N("#4FE3FF"))
    # spire: ice crystal finial with cyan core
    top = max(k for (i, k) in D if v.get(i, 0, k))
    for k, w in ((top + 1, 2), (top + 2, 2), (top + 3, 1), (top + 4, 1)):
        if k > 31: break
        v.box(-w, w, -1, 1, k, k + 1, "Frame", "w3_icecrys")
    v.set(-1, 1, top + 1, rim, N("#4FE3FF")); v.set(0, 1, top + 1, rim, N("#4FE3FF"))
    # ice crystal clusters at the base corners
    for ci, cj in ((-11, 4), (10, 4), (-12, -3), (11, -3)):
        for di, dj, h in ((0, 0, 4), (1, 0, 2), (0, 1, 3), (-1, 0, 2) if ci < 0 else (1, 1, 1)):
            for k in range(2, 2 + h): v.set(ci + di, cj + dj, k, "Frame", "w3_icecrys")
    # floating rune monoliths at the shoulders (Float_1, Float_2 + their glow)
    for n, (i0, k0) in ((1, (-12, 21)), (2, (9, 21))):
        float_block(v, n, i0, i0 + 3, -1, 1, k0, k0 + 6, lambda i, j, k: "w3_slate" if k % 3 else "w3_ice",
                    "#4FE3FF", [(i0 + 1, 1, kk) for kk in range(k0 + 1, k0 + 5)])
    carve(v, S)
    for i, k in S:                                     # steel-blue leaves with ice bands and a rune each
        leaf_set(v, i, 0, k, "w3_steel" if (i // 2) % 2 else "w3_slate2")
    for i in range(-6, 6):
        for k in (4, 15):
            if (i, k) in S: leaf_set(v, i, 1, k, "w3_ice")
    for sx in (-1, 1):
        for (ci, ck) in rune_cells(2, -5 if sx < 0 else 2, 8): leaf_set(v, ci, 1, ck, N("#4FE3FF"), glow=True)
    emit_door(v, m)
    m.notes["idea"] = "Rare Frost Rune Gate: pointed slate arch, ice trim, cyan rim + runes, ice spire, 2 floating rune monoliths"
    return m


# ================================================================== EPIC: "Arcane Gate" (violet arch, gold band, obelisks, cube arc)
def door_epic3():
    STUD[:] = [0.5, (0, 0, 0)]
    m = Model("Door_Epic", "doors/v3"); v = Vox(0.5)
    S = open_set("arch"); D = dmap(S)
    VI = ["w3_vio", "w3_vio2"]
    base_steps(v, [(0, -12, 12, -4, 7), (1, -11, 11, -3, 5)], VI, 4, edge="v_gold")
    rim = G("Glow_Rim", "Frame"); ob = G("Glow_Obelisk", "Frame")
    for (i, k), d in D.items():
        if d < 1.5:
            for j in (-2, -1, 0): v.set(i, j, k, "Frame", "v_gold")
            v.set(i, 1, k, rim, N("#A050FF"))
        elif d < 2.6:
            for j in range(-2, 3): v.set(i, j, k, "Frame", brick_key(VI, i, k, 11, 2))
        elif d < 4.1:
            for j in range(-2, 2): v.set(i, j, k, "Frame", brick_key(VI, i, k, 11, 2))
        elif d < 5.1:
            for j in range(-2, 3): v.set(i, j, k, "Frame", "v_gold")
    for sx in (-1, 1):
        for i in (range(-11, -5) if sx < 0 else range(5, 11)):
            for j in range(-3, 3):
                for k in (2, 3): v.set(i, j, k, "Frame", "v_gold" if k == 3 else "w3_vio2")
        oi = -12 if sx < 0 else 10                     # obelisk (1 x 1 stud), gold rings, violet neon stripe, crystal tip
        for k in range(2, 25):
            v.box(oi, oi + 2, -1, 1, k, k + 1, "Frame", "v_gold" if k in (2, 3, 9, 16, 23, 24) else "w3_vio")
        for k in range(4, 22):
            if k not in (9, 16): v.set(oi + (1 if sx < 0 else 0), 1, k, ob, N("#A050FF"))
        for k, w in ((25, 0), (26, 0), (27, 0)):
            v.box(oi, oi + 2, -1, 1, k, k + 1, "Frame", "v_gem_purple") if k == 25 else v.set(oi + (1 if sx < 0 else 0), 0, k, "Frame", "v_gem_purple")
        for k in (9, 16):                              # gold ties obelisk -> pillar
            for i in (range(-10, -8) if sx < 0 else range(8, 10)): v.set(i, 0, k, "Frame", "v_gold")
    # keystone crystal (stepped diamond) breaking the arch top
    kc = G("Glow_Keystone", "Frame")
    for k, w in ((24, 1), (25, 2), (26, 2), (27, 2), (28, 1), (29, 1), (30, 0)):
        for i in range(-w - 1, w + 1):
            for j in (-1, 0, 1): v.set(i, j, k, "Frame", "v_gem_purple")
    for k in (25, 26, 27, 28): v.set(-1, 2, k, kc, N("#E0A0FF")); v.set(0, 2, k, kc, N("#E0A0FF"))
    # arc of 6 floating cubes above the arch (gold / violet crystal alternating)
    n = 0
    for a in (18, 42, 64, 116, 138, 162):
        r = 6.6; x = r * math.cos(math.radians(a)); z = 7.0 + r * math.sin(math.radians(a))
        ci, ck = int(math.floor(x / 0.5)) - 1, int(math.floor(z / 0.5)) - 1
        n += 1
        float_block(v, n, ci, ci + 2, -1, 1, ck, ck + 2, "v_gold" if n % 2 else "v_gem_purple")
    carve(v, S)
    for i, k in S:                                     # velvet-violet leaves, gold frame + arcane diamond in neon
        edge = i in (-6, -1, 0, 5) or not (i, k + 1) in S or k == K0
        leaf_set(v, i, 0, k, "v_gold" if edge else ("w3_vio" if (i + k) % 2 else "w3_vio2"))
    for sx in (-1, 1):
        cx = -3.5 if sx < 0 else 2.5
        for i, k in S:
            if leaf_side(i) == ("L" if sx < 0 else "R") and abs(abs(i - cx) + abs(k - 10.5) - 3.0) < 0.6:
                leaf_set(v, i, 1, k, N("#A050FF"), glow=True)
    emit_door(v, m)
    m.notes["idea"] = "Epic Arcane Gate: violet arch w/ gold band, twin obelisks, keystone crystal, arc of 6 floating cubes"
    return m


# ================================================================== LEGENDARY: "Sun Gate" (sandstone + gold, rotating sun disk behind)
def door_legendary3():
    STUD[:] = [0.5, (0, 0, 0)]
    m = Model("Door_Legendary", "doors/v3"); v = Vox(0.5)
    S = open_set("arch"); D = dmap(S)
    SA = ["w3_sand", "w3_sand2"]
    base_steps(v, [(0, -12, 12, -5, 7), (1, -11, 11, -4, 5)], SA, 6, edge="v_gold")
    rim = G("Glow_Rim", "Frame")
    for (i, k), d in D.items():
        if d < 1.5:
            for j in (-2, -1, 0): v.set(i, j, k, "Frame", "v_gold")
            v.set(i, 1, k, rim, N("#FFB238"))
        elif d < 4.1:
            for j in range(-2, 2): v.set(i, j, k, "Frame", brick_key(SA, i, k, 13, 3))
        elif d < 5.1:
            for j in range(-2, 3): v.set(i, j, k, "Frame", "v_gold")
    for sx in (-1, 1):
        for i in (range(-11, -5) if sx < 0 else range(5, 11)):
            for j in range(-3, 3):
                for k in (2, 3, 4): v.set(i, j, k, "Frame", "v_gold" if k == 4 else "w3_sand2")
        for k in (8, 13):                               # gold rings on pillars
            for i in (range(-10, -6) if sx < 0 else range(6, 10)): v.set(i, 2, k, "Frame", "v_gold")
    # SUN: vertical disk behind the arch (part "Sun", can spin about the portal axis) + amber glow ring + rays
    sg = G("Glow_Sun", "Sun")
    for i in range(-12, 12):
        for k in range(2, 32):
            x = (i + 0.5) * 0.5; z = (k + 0.5) * 0.5; r = math.hypot(x, z - 9.6)
            if r < 5.95 and not v.get(i, -2, k):
                v.set(i, -3, k, "Sun", "v_gold" if r < 4.4 or r > 5.2 else "v_gold2")
                if 4.4 <= r <= 5.2 and z > 6.5: v.set(i, -2, k, sg, N("#FFB238"))
    for a in (12, 40, 65, 90, 115, 140, 168):
        for t in range(0, 4):
            r = 5.9 + t * 0.5
            x = r * math.cos(math.radians(a)); z = 9.6 + r * math.sin(math.radians(a))
            ci, ck = int(math.floor(x / 0.5)), int(math.floor(z / 0.5))
            if -12 <= ci < 12 and ck < 32:
                w = 1 if t < 2 else 0
                for di in range(-w, w + 1): v.set(ci + di, -3, ck, "Sun", "v_gold" if t < 4 else "v_gold2")
    # crown jewel
    v.box(-2, 2, -2, 3, 23, 26, "Frame", "v_gold")
    for k in (24, 25): v.set(-1, 3, k, G("Glow_Jewel", "Frame"), N("#FFC23D")); v.set(0, 3, k, G("Glow_Jewel", "Frame"), N("#FFC23D"))
    # 4 floating gold sun shards (stepped pyramids)
    for n, (ci, ck) in enumerate(((-11, 19), (10, 19), (-9, 27), (8, 27)), 1):
        part = "Float_%d" % n
        for t, w in enumerate((1, 1, 0)):
            for i in range(ci - w, ci + 1 + w - (1 if w else 0) + (0 if w else 0)):
                for j in (-1, 0): v.set(i, j, ck + t, part, "v_gold" if t < 2 else "v_crys_lt")
    carve(v, S, -12, 12)
    for i, k in S:                                     # ivory leaves with gold frame + amber sun emblem
        edge = i in (-6, -1, 0, 5) or (i, k + 1) not in S or k == K0
        leaf_set(v, i, 0, k, "v_gold" if edge else "w3_sand")
    for sx in (-1, 1):
        cx = -3.0 if sx < 0 else 3.0
        for i, k in S:
            if leaf_side(i) != ("L" if sx < 0 else "R"): continue
            r = math.hypot(i + 0.5 - cx, k + 0.5 - 11.0)
            if r < 1.2: leaf_set(v, i, 1, k, N("#FFC23D"), glow=True)
            elif 2.0 < r < 2.9 and (i + k) % 2 == 0: leaf_set(v, i, 1, k, "v_gold")
    emit_door(v, m)
    m.pts["SunCenter"] = (0, -1.5, 9.6)
    m.notes["idea"] = "Legendary Sun Gate: sandstone+gold arch, big gold sun disk with rays behind (part Sun, spin), amber rim, 4 floating shards"
    return m


# ================================================================== MYTHIC A: "Void Rift" (broken obsidian arch, crown pieces float in the gap)
def door_mythic_A3():
    STUD[:] = [0.5, (0, 0, 0)]
    m = Model("Door_Mythic_A", "doors/v3"); v = Vox(0.5)
    S = open_set("pointed"); D = dmap(S)
    OB = ["w3_obs", "w3_obs2"]
    PK, WH = "#FF4FD8", "#FFD6F6"
    rim = G("Glow_Rim", "Frame"); ck_ = G("Glow_Cracks", "Frame"); bs = G("Glow_Base", "Frame")
    base_steps(v, [(0, -12, 12, -5, 7), (1, -11, 11, -4, 5)], OB, 8)
    for i in range(-11, 11):                           # neon fissures in the platform
        if abs(i) > 3 and H("bf", i) < 0.3: v.set(i, 4, 1, bs, N(PK))
    for j in range(-4, 5):
        if H("bj", j) < 0.6: v.set(-12 if j % 2 else 11, j, 0, bs, N(PK))
    gapc = []
    for (i, k), d in D.items():
        z = (k + 0.5) * 0.5; x = (i + 0.5) * 0.5
        if d >= 6.6: continue
        if z > 10.4 and abs(x) < 2.3:                                   # broken crown -> becomes floating pieces
            gapc.append((i, k, d)); continue
        if z > 9.6 and abs(x) < 3.4 and H("jg", i, k) < 0.5: continue  # ragged break edge
        if d < 1.5:
            for j in (-2, -1, 0): v.set(i, j, k, "Frame", "w3_obs2")
            v.set(i, 1, k, rim, N(WH))
        elif d < 2.6:
            for j in range(-2, 3): v.set(i, j, k, "Frame", "w3_obs2")    # protruding inner moulding
        elif d < 4.8:
            for j in range(-2, 2): v.set(i, j, k, "Frame", brick_key(OB, i, k, 15, 2))
        else:
            for j in range(-1, 1): v.set(i, j, k, "Frame", "w3_obs")     # stepped-back outer band
            if 4.8 <= d < 5.8 and k % 5 != 0: v.set(i, 1, k, ck_, N(PK))   # neon vein along the outer step
    # pink crystal clusters: base corners + growing diagonally out of the shoulders
    gc = G("Glow_Crystals", "Frame")

    def crystal(ci, cj, k0, h, lean):
        for t in range(h):
            ii = ci + int(lean * t / 2)
            v.box(ii, ii + (2 if t < h - 2 else 1), cj, cj + (2 if t < h - 2 else 1), k0 + t, k0 + t + 1, "Frame", "v_gem_pink")
            if t in (1, 2): v.set(ii, cj + 2, k0 + t, gc, N(PK))
    crystal(-12, 2, 2, 6, 0); crystal(-10, 4, 2, 3, 0); crystal(10, 2, 2, 7, 0); crystal(8, 4, 2, 4, 0)
    crystal(-11, -1, 21, 5, -1); crystal(10, -1, 21, 4, 1)
    # the missing crown: the removed arch cells, split into 4 chunks, lifted and pushed apart (Float_1..4 + glow seams)
    chunks = {}
    for i, k, d in gapc:
        x = (i + 0.5) * 0.5
        c = 0 if x < -1.2 else (1 if x < 0 else (2 if x < 1.2 else 3))
        chunks.setdefault(c, []).append((i, k, d))
    for c, cells in sorted(chunks.items()):
        n = c + 1; part = "Float_%d" % n; gp = G("Float_%d_Glow" % n, part)
        lift = (2, 4, 4, 2)[c]; push = (-1, 0, 0, 1)[c]
        for i, k, d in cells:
            for j in range(-2, 2): v.set(i + push, j, k + lift, part, "w3_obs2" if d < 2.6 else brick_key(OB, i, k, 15, 2))
        lo = min(k for i, k, d in cells)
        for i, k, d in cells:
            if k == lo: v.set(i + push, 2, k + lift - 1 + 1, gp, N(PK))
    # small orbiting shards
    n = 4
    for (ci, cj, ck) in ((-12, 3, 13), (11, 3, 16), (-11, 2, 29), (10, 2, 30)):
        n += 1
        float_block(v, n, ci, ci + 1, cj, cj + 1, ck, ck + 1, N(PK) if n % 2 else "v_gem_pink")
    carve(v, S)
    for i, k in S:                                     # obsidian leaves with a neon rift diamond
        leaf_set(v, i, 0, k, "w3_obs" if (i + k) % 3 else "w3_obs2")
    for i, k in S:
        cx = -3.0 if i < 0 else 3.0
        dd = abs(i + 0.5 - cx) * 1.4 + abs(k + 0.5 - 10.5) * 0.7
        if 2.6 < dd < 3.4 or (dd < 0.9): leaf_set(v, i, 1, k, N(PK), glow=True)
    emit_door(v, m)
    m.notes["idea"] = "Mythic A Void Rift: broken obsidian pointed arch, crown pieces float in the gap, neon cracks, pink crystals, shards"
    return m


# ================================================================== MYTHIC B: "Celestial Crown" (navy gate, crescent crown, halo ring, stars)
def door_mythic_B3():
    STUD[:] = [0.5, (0, 0, 0)]
    m = Model("Door_Mythic_B", "doors/v3"); v = Vox(0.5)
    S = open_set("arch"); D = dmap(S)
    NV = ["w3_navy", "w3_navy2"]
    PK, WH = "#FF4FD8", "#FFFFFF"
    rim = G("Glow_Rim", "Frame"); ln = G("Glow_Lines", "Frame")
    base_steps(v, [(0, -12, 12, -5, 7), (1, -11, 11, -4, 5)], NV, 9, edge="v_silver")
    for (i, k), d in D.items():
        z = (k + 0.5) * 0.5
        if d < 1.5:
            for j in (-2, -1, 0): v.set(i, j, k, "Frame", "v_silver")
            v.set(i, 1, k, rim, N(PK))
        elif d < 3.6:
            for j in range(-2, 2): v.set(i, j, k, "Frame", brick_key(NV, i, k, 17, 2))
        elif d < 4.6:
            for j in range(-2, 3): v.set(i, j, k, "Frame", "v_silver")
            if z < 7.5 and k % 4 == 0: v.set(i, 3, k, ln, N(WH))
    for sx in (-1, 1):
        for i in (range(-11, -5) if sx < 0 else range(5, 11)):
            for j in range(-3, 3):
                for k in (2, 3): v.set(i, j, k, "Frame", "v_silver" if k == 3 else "w3_navy")
        for k in range(4, 15):                         # pink neon line down each pillar
            v.set(-9 if sx < 0 else 8, 2, k, ln, N(PK))
    # crescent moon crown (vertical, silver with white neon inner edge)
    cr = G("Glow_Crown", "Frame")
    for i in range(-8, 8):
        for k in range(18, 32):
            x = (i + 0.5) * 0.5; z = (k + 0.5) * 0.5
            a = math.hypot(x, z - 12.2); b = math.hypot(x, z - 13.4)
            if a < 3.6 and b > 3.0 and z > 10.6:
                v.set(i, -1, k, "Frame", "v_silver"); v.set(i, 0, k, "Frame", "v_silver")
                if b < 3.5: v.set(i, 1, k, cr, N(WH))
    v.box(-1, 1, -1, 1, 30, 32, "Frame", "v_silver")
    # halo ring behind the gate (own part, rotates around the portal axis)
    for i in range(-12, 12):
        for k in range(2, 32):
            x = (i + 0.5) * 0.5; z = (k + 0.5) * 0.5
            if 5.25 < math.hypot(x, z - 8.5) < 5.85 and not v.get(i, -3, k): v.set(i, -4, k, "Halo", N(PK))
    # floating stars (plus-shaped neon) around
    for n, (ci, cj, ck) in enumerate(((-11, 3, 20), (10, 3, 22), (-7, 2, 30), (6, 2, 29), (-12, 1, 11), (11, 1, 9)), 1):
        part = "Float_%d" % n
        for di, dk in ((0, 0), (1, 0), (-1, 0), (0, 1), (0, -1)) if n <= 4 else ((0, 0),):
            v.set(ci + di, cj, ck + dk, part, N(WH))
    carve(v, S)
    for i, k in S:                                     # starfield leaves, silver edges, neon crescent emblem
        edge = i in (-6, 5) or (i, k + 1) not in S or k == K0
        leaf_set(v, i, 0, k, "v_silver" if edge else "v_space")
    for i, k in S:
        cx = -3.0 if i < 0 else 3.0
        a = math.hypot(i + 0.5 - cx, k + 0.5 - 10.5); b = math.hypot(i + 0.5 - cx - 0.9, k + 0.5 - 11.2)
        if a < 2.4 and b > 2.0: leaf_set(v, i, 1, k, N(PK), glow=True)
    emit_door(v, m)
    m.pts["HaloCenter"] = (0, -2.25, 8.5)
    m.notes["idea"] = "Mythic B Celestial Crown: navy+silver arch, crescent crown, pink halo ring behind (part Halo, spin), 6 floating stars"
    return m


# ================================================================== LOOTBOX v3 (grid 0.2; 18 cells = 3.6 studs)
QM3 = ["..####..",
       ".##..##.",
       ".##..##.",
       ".....##.",
       "....##..",
       "...##...",
       "...##...",
       "........",
       "...##...",
       "...##..."]
Q3 = [(c, 9 - r) for r, row in enumerate(QM3) for c, ch in enumerate(row) if ch == "#"]
Q3S = set(Q3)
Q3_OUT = sorted({(c + dc, r + dr) for c, r in Q3 for dc in (-1, 0, 1) for dr in (-1, 0, 1)} - Q3S)
Q3_HI = [(c, r) for c, r in Q3 if (c - 1, r) not in Q3S and (c, r + 1) not in Q3S]   # top-left corners -> gloss

LBT = {
    "Common":    dict(fr="v_wood_lt", fr2="v_bronze", pa=("v_wood", "v_wood2"), q="v_cream", qo="v_wood_dk", hi="v_white"),
    "Rare":      dict(fr="v_silver", fr2="v_silver2", pa=("w3_blue", "w3_blue2"), q="v_white", qo="w3_blueq", hi="v_white", gem="v_gem_blue"),
    "Epic":      dict(fr="v_gold", fr2="v_gold2", pa=("w3_purp", "w3_purp2"), q="v_white", qo="w3_purpq", hi="v_white", gem="v_gem_purple", seam="#C070FF"),
    "Legendary": dict(fr="v_gold", fr2="v_gold2", pa=("w3_amb", "w3_amb2"), q=None, qn="#FFC23D", qo="w3_amb2", gem="v_gem_orange", seam="#FFB238", floats="v_gold"),
    "Mythic":    dict(fr="w3_obs", fr2="w3_obs2", pa=("w3_myth", "w3_myth2"), q=None, qn="#FF7AE6", qo="w3_myth2", gem="v_gem_pink", seam="#FF4FD8", edge="#FF4FD8", floats="neon", halo="#FF4FD8"),
}
LB_FOREST = ("v_green", "v_green2")


def lootbox3(mid, design, tier):
    STUD[:] = [0.4, (0.2, 0.2, 0.0)]
    m = Model(mid, "lootboxes/v3"); v = Vox(0.2)
    T = dict(LBT[tier])
    if design == "B":
        T["pa"] = LB_FOREST
        if T.get("q"): T["qo"] = "v_qgreen"
    E = {-9, -8, -7, 6, 7, 8}; EK = {0, 1, 2, 15, 16, 17}; O = {-9, 8}; OK = {0, 17}
    LIDK = 15
    part = lambda k: "Lid" if k >= LIDK else "Body"
    edge = G("Glow_Edge", "Body") if T.get("edge") else None
    for i in range(-9, 9):
        for j in range(-9, 9):
            for k in range(0, 18):
                nE = (i in E) + (j in E) + (k in EK)
                if nE >= 2:
                    nO = (i in O) + (j in O) + (k in OK)
                    if nO >= 2: continue                     # stepped chamfer on every edge
                    key = T["fr2"] if nE == 3 else T["fr"]
                    if edge and 3 <= k <= 13 and ((i in O and j in (-8, 7)) or (j in O and i in (-8, 7))): key = None
                    if key: v.set(i, j, k, part(k), key)
                    elif edge: v.set(i, j, k, edge, N(T["edge"]))
                elif -8 <= i < 8 and -8 <= j < 8 and k < 17:
                    ring = i in (-6, 5) or j in (-6, 5) or k in (3, 14)
                    v.set(i, j, k, part(k), T["pa"][1] if ring else T["pa"][0])
    # lid seam (row k=14 is the first lid row): dark or neon line on the 4 sides
    sk = G("Glow_Seam", "Body") if T.get("seam") else None
    for face in SIDES:
        for u in range(-6, 6):
            c = fcell(face, u, 14, 7)
            if sk: v.set(*c, sk, N(T["seam"]))
            else: v.set(*c, "Body", T["qo"])
    # "?" on the 4 sides + top: outline on the panel surface, glyph 1 cell proud, gloss pixels
    qn = T.get("qn")
    qpart = {"Body": G("Glow_Q", "Body"), "Lid": G("Glow_QTop", "Lid")}
    for face in SIDES + ("top",):
        top = face == "top"
        prt = "Lid" if top else "Body"
        L0 = 16 if top else 7
        wb = -5 if top else 4
        for c, r in Q3_OUT:
            w = wb + r
            if not top and not (3 <= w <= 13): continue
            v.set(*fcell(face, -4 + c, w, L0), prt, T["qo"])
        for c, r in Q3:
            key = N(qn) if qn else (T["hi"] if (c, r) in Q3_HI else T["q"])
            v.set(*fcell(face, -4 + c, wb + r, L0 + 1), qpart[prt] if qn else prt, key)
        if not top:                                        # gloss: 3 light voxels in the panel's upper-left corner
            for u, w in ((-6, 13), (-5, 13), (-6, 12)):
                v.set(*fcell(face, u, w, L0), prt, T.get("hi") or "v_white")
    # gems on the 4 top corners
    if T.get("gem"):
        h = 5 if tier == "Mythic" else (4 if tier == "Legendary" else 3)
        for ci in (-8, 7):
            for cj in (-8, 7): _crystal(v, "Lid", T["gem"], ci, cj, 18, h)
    # floating cubes (Legendary gold, Mythic neon) - own parts for orbit/bob
    if T.get("floats"):
        for n, (ci, cj, ck) in enumerate(((-12, 0, 16), (11, 0, 18), (0, -12, 20), (0, 11, 15)), 1):
            key = N("#FF4FD8") if T["floats"] == "neon" else T["floats"]
            for di in (0, 1):
                for dj in (0, 1):
                    for dk in (0, 1): v.set(ci + di, cj + dj, ck + dk, "Float_%d" % n, key)
    v.emit(m)
    if T.get("halo"):
        hv = Vox(0.4)
        for i, j in disk(4.8, 0, 0, 4.0): hv.set(i, j, 13, "Halo", N(T["halo"]))
        hv.emit(m)
    m.pts = {"LidHinge": (0, -1.8, 3.0), "Top": (0, 0, 3.6), "Center": (0, 0, 1.8)}
    return m


# ------------------------------------------------------------------ registry / build / export
TIERS = ("Common", "Rare", "Epic", "Legendary", "Mythic")
DOORS3 = {"Door_Common_A": door_common_A3, "Door_Common_B": door_common_B3, "Door_Rare": door_rare3, "Door_Epic": door_epic3,
          "Door_Legendary": door_legendary3, "Door_Mythic_A": door_mythic_A3, "Door_Mythic_B": door_mythic_B3}


def v3_register():
    BUILDERS.clear()
    BUILDERS.update(DOORS3)
    for d in ("A", "B"):
        for t in TIERS:
            BUILDERS["Lootbox_Forest_%s_%s" % (d, t)] = (lambda d=d, t=t: lootbox3("Lootbox_Forest_%s_%s" % (d, t), d, t))


def v3_finish(m):
    r = finish_model(m)
    for o in r.children:
        if o.type == "MESH" and o.data.materials and all(mt and mt.name.startswith("SADV_neon") for mt in o.data.materials):
            o["sad_neon"] = 1
    return r


def v3_build(ids=None):
    v3_register()
    for mid in (ids or list(BUILDERS)):
        GRP.clear()
        v3_finish(BUILDERS[mid]())
    return {k: (v["total"], v["size_xyz"]) for k, v in REG.items() if k in (ids or BUILDERS)}


def v3_build_all():
    bpy.ops.wm.read_homefile(use_empty=True)
    REG.clear()
    return v3_build()


def v3_export_all(ids=None):
    import json
    w = bpy.context.window_manager.windows[0]
    ar = [a for a in w.screen.areas if a.type == "VIEW_3D"][0]
    rg = [r for r in ar.regions if r.type == "WINDOW"][0]
    out = []
    for mid in (ids or [k for k in REG if k in BUILDERS]):
        with bpy.context.temp_override(window=w, area=ar, region=rg):
            out.append(export_model(mid))
    _show(list(REG))
    with open(os.path.join(ROOT, "tools", "blender", "sad_vox3_stats.json"), "w", encoding="utf-8") as f:
        json.dump(REG, f, indent=1, ensure_ascii=False)
    return out


# ------------------------------------------------------------------ render (day: soft sun; night: dark + neon)
PORTAL_COL = {"Door_Common_A": "#7CFFB0", "Door_Common_B": "#7CFFB0", "Door_Rare": "#4FE3FF", "Door_Epic": "#C070FF",
              "Door_Legendary": "#FFB238", "Door_Mythic_A": "#FF4FD8", "Door_Mythic_B": "#FF4FD8"}


def portal_mat(hx):
    name = "SADV_portal_show_" + hx[1:]
    m = bpy.data.materials.get(name)
    if m: return m
    m = bpy.data.materials.new(name); m.use_nodes = True
    nt = m.node_tree; Nn = nt.nodes; L = nt.links; Nn.clear()
    out = Nn.new("ShaderNodeOutputMaterial"); em = Nn.new("ShaderNodeEmission")
    tc = Nn.new("ShaderNodeTexCoord"); mp = Nn.new("ShaderNodeMapping")
    mp.inputs["Location"].default_value = (0, 0, -5.5); mp.inputs["Scale"].default_value = (1 / 3.0, 1, 1 / 4.5)
    L.new(tc.outputs["Object"], mp.inputs["Vector"])
    nz = Nn.new("ShaderNodeTexNoise"); nz.inputs["Scale"].default_value = 2.2; nz.inputs["Distortion"].default_value = 3.0
    L.new(tc.outputs["Object"], nz.inputs["Vector"])
    vl = Nn.new("ShaderNodeVectorMath"); vl.operation = "LENGTH"; L.new(mp.outputs[0], vl.inputs[0])
    mr = Nn.new("ShaderNodeMapRange"); mr.inputs[1].default_value = 0.0; mr.inputs[2].default_value = 1.0
    mr.inputs[3].default_value = 1.0; mr.inputs[4].default_value = 0.0
    L.new(vl.outputs["Value"], mr.inputs[0])
    mx = Nn.new("ShaderNodeMath"); mx.operation = "MULTIPLY_ADD"
    L.new(nz.outputs["Fac"], mx.inputs[0]); mx.inputs[1].default_value = 0.6; L.new(mr.outputs[0], mx.inputs[2])
    cr = Nn.new("ShaderNodeValToRGB")
    cr.color_ramp.elements[0].position = 0.25; cr.color_ramp.elements[0].color = (*[c * 0.35 for c in lin(hx)[:3]], 1)
    cr.color_ramp.elements[1].position = 1.15 if False else 1.0; cr.color_ramp.elements[1].color = (1, 1, 1, 1)
    e = cr.color_ramp.elements.new(0.62); e.color = (*lin(hx)[:3], 1)
    L.new(mx.outputs[0], cr.inputs[0]); L.new(cr.outputs[0], em.inputs[0]); em.inputs[1].default_value = 3.0
    L.new(em.outputs[0], out.inputs[0])
    return m


def leaves_open(mid, ang):
    root = bpy.data.objects[mid]
    for o in root.children:
        p = o.get("sad_part", "")
        side = "L" if p in ("Leaf_L", "Glow_Leaf_L") else ("R" if p in ("Leaf_R", "Glow_Leaf_R") else None)
        if not side: continue
        hx = -3.0 if side == "L" else 3.0; a = ang if side == "L" else -ang
        o.matrix_parent_inverse = Matrix.Translation((hx, 0.5, 0)) @ Matrix.Rotation(a, 4, "Z") @ Matrix.Translation((-hx, -0.5, 0))


def portal_on(mid, on=True):
    por = bpy.data.objects.get(mid + "_Portal")
    if not por: return
    if on:
        por.hide_render = False
        if "keep_mat" not in por: por["keep_mat"] = por.data.materials[0].name
        por.data.materials[0] = portal_mat(PORTAL_COL.get(mid, "#B45CFF"))
    else:
        por.hide_render = True
        if "keep_mat" in por: por.data.materials[0] = bpy.data.materials[por["keep_mat"]]
    lt = bpy.data.objects.get("PortalLight")
    if on:
        if not lt:
            d = bpy.data.lights.new("PortalLight", "AREA"); lt = bpy.data.objects.new("PortalLight", d)
            bpy.data.collections["RenderRig"].objects.link(lt)
        lt.data.shape = "RECTANGLE"; lt.data.size = 5.6; lt.data.size_y = 8.6
        lt.data.color = lin(PORTAL_COL.get(mid, "#B45CFF"))[:3]; lt.data.energy = 900
        r = bpy.data.objects[mid]
        lt.location = (r.location.x, r.location.y + 1.0, 6.5); lt.rotation_euler = (math.radians(60), 0, 0)
        lt.hide_render = False
    elif lt: lt.hide_render = True


def light_mode(night=False):
    sc = bpy.context.scene
    setup_render(bg_top="#7FB4F0" if not night else "#0A0E24", bg_bot="#DCEBFA" if not night else "#1A1438",
                 ground="#B9C9AE" if not night else "#151726")
    W = bpy.data.objects
    if not night:
        W["Key"].data.energy = 4.2; W["Key"].rotation_euler = [math.radians(a) for a in (48, 0, 140)]; W["Key"].data.angle = math.radians(6)
        W["Key"].data.color = (1.0, 0.92, 0.80)
        W["Fill"].data.energy = 0.9; W["Rim"].data.energy = 2.0
    else:
        W["Key"].data.energy = 0.55; W["Key"].data.color = (0.55, 0.65, 1.0); W["Key"].rotation_euler = [math.radians(a) for a in (55, 0, 150)]
        W["Fill"].data.energy = 0.15; W["Rim"].data.energy = 0.9; W["Rim"].data.color = (0.8, 0.5, 1.0)
        nt = sc.world.node_tree
        for n in nt.nodes:
            if n.type == "BACKGROUND": n.inputs[1].default_value = 0.35
    try:
        ng = bpy.data.node_groups["SAD_Comp"]
        gl = [n for n in ng.nodes if n.type == "GLARE"][0]
        gl.inputs["Threshold"].default_value = 1.6 if not night else 0.9
        gl.inputs["Strength"].default_value = 0.6 if not night else 1.0
        gl.inputs["Size"].default_value = 0.55 if not night else 0.7
    except Exception as e: print("glare", e)
    for mt in bpy.data.materials:
        if mt.name.startswith("SADV_neon") and mt.node_tree:
            for n in mt.node_tree.nodes:
                if n.type == "EMISSION": n.inputs[1].default_value = 1.7 if not night else 2.2


def v3_render(name, layout, open_ang=0.0, portal=False, **kw):
    for mid, _, _ in layout:
        if mid.startswith("Door"):
            leaves_open(mid, open_ang); portal_on(mid, False)
    if portal:
        # place first: render_set relocates roots, so position light after setting location
        mid = layout[0][0]; r = bpy.data.objects[mid]; r.location = layout[0][1]
        portal_on(mid, True)
    p = render_set(name, layout, **kw)
    for mid, _, _ in layout:
        if mid.startswith("Door"): leaves_open(mid, 0.0); portal_on(mid, False)
    return p


def v3_render_all(names=None):
    out = {}
    day = [
        ("door_common_A", dict(layout=[("Door_Common_A", (0, 0, 0), 0)], open_ang=1.25, portal=True, res=(1000, 1000), pad=0.86)),
        ("door_common_B", dict(layout=[("Door_Common_B", (0, 0, 0), 0)], open_ang=1.25, portal=True, res=(1000, 1000), pad=0.86)),
        ("door_mythic_A", dict(layout=[("Door_Mythic_A", (0, 0, 0), 0)], open_ang=1.25, portal=True, res=(1000, 1000), pad=0.86)),
        ("door_mythic_B", dict(layout=[("Door_Mythic_B", (0, 0, 0), 0)], open_ang=1.25, portal=True, res=(1000, 1000), pad=0.86)),
        ("door_rarity_lineup", dict(layout=[(d, (-i * 15.0, 0, 0), 0) for i, d in enumerate(
            ("Door_Common_A", "Door_Rare", "Door_Epic", "Door_Legendary", "Door_Mythic_A"))],
            res=(2400, 760), d=(0.0, 1.0, 0.28), pad=1.0, lens=70, dummy=False)),
        ("door_rarity_lineup_alt", dict(layout=[(d, (-i * 15.0, 0, 0), 0) for i, d in enumerate(
            ("Door_Common_B", "Door_Rare", "Door_Epic", "Door_Legendary", "Door_Mythic_B"))],
            res=(2400, 760), d=(0.0, 1.0, 0.28), pad=1.0, lens=70, dummy=False)),
        ("lootbox_A", dict(layout=[("Lootbox_Forest_A_Epic", (0, 0, 0), 0)], res=(900, 900), dummy=False, pad=1.0)),
        ("lootbox_B", dict(layout=[("Lootbox_Forest_B_Epic", (0, 0, 0), 0)], res=(900, 900), dummy=False, pad=1.0)),
        ("lootbox_A_rarity_lineup", dict(layout=[("Lootbox_Forest_A_%s" % t, (-i * 5.6, 0, 0), 0) for i, t in enumerate(TIERS)],
                                         res=(2000, 640), dummy=False, d=(0.0, 1.0, 0.42), pad=1.08, lens=70)),
        ("lootbox_B_rarity_lineup", dict(layout=[("Lootbox_Forest_B_%s" % t, (-i * 5.6, 0, 0), 0) for i, t in enumerate(TIERS)],
                                         res=(2000, 640), dummy=False, d=(0.0, 1.0, 0.42), pad=1.08, lens=70)),
    ]
    night = [
        ("door_mythic_A_night", dict(layout=[("Door_Mythic_A", (0, 0, 0), 0)], open_ang=1.25, portal=True, res=(1000, 1000), pad=0.86)),
        ("door_mythic_B_night", dict(layout=[("Door_Mythic_B", (0, 0, 0), 0)], open_ang=1.25, portal=True, res=(1000, 1000), pad=0.86)),
        ("lootbox_mythic_night", dict(layout=[("Lootbox_Forest_A_Mythic", (-2.6, 0, 0), 0), ("Lootbox_Forest_B_Mythic", (2.6, 0, 0), 0)],
                                      res=(1200, 800), dummy=False, pad=1.0)),
    ]
    for mode, lst in ((False, day), (True, night)):
        todo = [(n, kw) for n, kw in lst if not names or n in names]
        if not todo: continue
        light_mode(mode)
        for n, kw in todo:
            kw = dict(kw); lay = kw.pop("layout")
            out[n] = v3_render(n, lay, **kw)
    light_mode(False)
    return out
