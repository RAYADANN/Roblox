# Steal a Door - agent 3d-A v2: VOXEL / blocky Roblox-style lootboxes, doors (5 rarities), Forest pedestal.
# Builds on tools/blender/sad_build.py (materials, finish_model, render rig, bake+FBX export).
# Every model is a voxel grid (cells g studs), faces between filled cells removed, coplanar same-material faces
# merged (greedy meshing). Stud texture (Roblox Plastic style) on ALL faces, aligned to the voxel grid.
# Usage (Blender MCP):
#   ROOT = r"C:\Projects\Roblox\StealADoor"; exec(open(ROOT + r"\tools\blender\sad_vox.py", encoding="utf-8").read())
#   vbuild_everything(); setup_render(); vrender_previews(); vexport_all()
import os, re, math, random
ROOT = globals().get("ROOT", r"C:\Projects\Roblox\StealADoor")
exec(open(os.path.join(ROOT, "tools", "blender", "sad_build.py"), encoding="utf-8").read(), globals())
PREV = os.path.join(ROOT, "docs", "references", "3d_previews_v2")

# ------------------------------------------------------------------ palette (bottom colour, top colour)
for k, c0, c1, kw in (
    ("v_green", "#1F9A36", "#4BE05A", {}), ("v_green2", "#198632", "#39C84C", {}),
    ("v_qgreen", "#0B5420", "#137A2E", {}),
    ("v_gold", "#E08A00", "#FFD02E", dict(rough=0.3, metal=0.2)), ("v_gold2", "#C45800", "#FF9A1F", dict(rough=0.3, metal=0.2)),
    ("v_white", "#D8E1EE", "#FFFFFF", {}), ("v_badge_dk", "#1C1336", "#3A2468", {}),
    ("v_bronze", "#8A4E22", "#D88E50", dict(rough=0.4, metal=0.2)), ("v_bronze2", "#6A3818", "#A8683A", dict(rough=0.4)),
    ("v_silver", "#8E9AB0", "#F2F6FC", dict(rough=0.3, metal=0.2)), ("v_silver2", "#6E7A92", "#B8C4D8", dict(rough=0.3)),
    ("v_mythic", "#A01E8C", "#FF5CD6", dict(rough=0.3)), ("v_mythic2", "#6E1470", "#C23AB8", dict(rough=0.3)),
    ("v_gem_blue", "#1E6BFF", "#9CD8FF", dict(rough=0.1)), ("v_gem_purple", "#7A2BD9", "#E2A6FF", dict(rough=0.1)),
    ("v_gem_orange", "#E0620E", "#FFD27A", dict(rough=0.1)), ("v_gem_pink", "#E0208F", "#FFB3E6", dict(rough=0.1)),
    ("v_wood", "#7A4320", "#B06A35", {}), ("v_wood2", "#683818", "#985A2A", {}),
    ("v_wood_lt", "#9A5A2A", "#D89050", {}), ("v_wood_lt2", "#87501F", "#C47E42", {}),
    ("v_wood_dk", "#4A2812", "#6E3E1C", {}),
    ("v_stone", "#5E6676", "#9AA3B4", dict(rough=0.8)), ("v_stone2", "#525A69", "#89929F", dict(rough=0.8)),
    ("v_stone3", "#6A7384", "#B0B8C6", dict(rough=0.8)),
    ("v_srune", "#3E4E6C", "#8296BC", dict(rough=0.8)), ("v_srune2", "#36445F", "#7084A6", dict(rough=0.8)),
    ("v_moss", "#2C7A22", "#66CC3A", dict(rough=0.9)), ("v_moss2", "#215E1A", "#4CA82E", dict(rough=0.9)),
    ("v_iron", "#262A34", "#5A6070", dict(rough=0.4, metal=0.3)),
    ("v_shingle", "#9A2A1E", "#E8553C", {}), ("v_shingle2", "#7E2018", "#C8432F", {}),
    ("v_cream", "#CDBB94", "#FFF2D6", {}), ("v_cream2", "#B8A57E", "#EDDDB8", {}),
    ("v_velvet", "#44167E", "#8A3AE0", dict(rough=0.8)), ("v_velvet2", "#381268", "#7330C8", dict(rough=0.8)),
    ("v_amber", "#B44E0A", "#FF9A2E", {}), ("v_amber2", "#983F08", "#EE8020", {}),
    ("v_crys", "#E8700E", "#FFC23D", dict(rough=0.1)), ("v_crys_lt", "#FFB238", "#FFF0A8", dict(rough=0.1)),
    ("v_rock", "#1C1828", "#3E3658", dict(rough=0.8)), ("v_rock2", "#272236", "#4C4268", dict(rough=0.8)),
    ("v_spacem", "#121634", "#323C7C", dict(rough=0.3, metal=0.2)), ("v_spacem2", "#0D1028", "#262E62", dict(rough=0.3)),
    ("v_mush", "#C8BC9E", "#F6F0E0", {}), ("v_dirt", "#4A321E", "#7A5432", dict(rough=0.95)),
    ("v_planet_p", "#7A1E8A", "#E46AE0", {}), ("v_mushcap", "#138C78", "#3FE8C4", {}), ("v_planet_b", "#1A3E9A", "#5AA8FF", {}),
):
    MDEF(k, c0, c1, stud=0.62, ao=0.45, **kw)
MDEF("v_sign", "#2C190D", "#4A2C18", stud=0.22, ao=0.2)
MDEF("v_board_dk", "#141A3C", "#26336C", stud=0.22, ao=0.2)
MDEF("v_board_pu", "#3A1270", "#6A2AB8", stud=0.22, ao=0.2)
MDEF("v_space", "#080B26", "#1C2462", stars=1.0, stud=0.3, ao=0.2)
MDEF("v_portal", "#160A2E", "#2A1554", ao=0.0)

STUD = [0.5, (0.0, 0.0, 0.0)]  # stud tile size (studs) and offset; set per model before building


def stud_image():
    img = bpy.data.images.get("sad_stud_v2")
    if img: return img
    n = 96
    y, x = np.mgrid[0:n, 0:n].astype(np.float32)
    u = (x + 0.5) / n - 0.5; v = (y + 0.5) / n - 0.5
    r = np.sqrt(u * u + v * v); R = 0.29
    L = (u * -0.7 + v * 0.7) / R          # light from top-left
    val = np.full((n, n), 0.5, np.float32)
    inside = r < R
    val = np.where(inside, 0.56 + 0.13 * np.clip(L, -1, 1), val)
    ring = (r >= R) & (r < R + 0.05)       # contact shadow ring (darker bottom-right)
    val = np.where(ring, 0.47 - 0.17 * np.clip(-L + 0.3, 0, 1.3), val)
    hi = inside & (r > R - 0.06) & (L > 0.15)
    val = np.where(hi, 0.82, val)
    px = np.stack([val, val, val, np.ones_like(val)], -1).reshape(-1)
    img = bpy.data.images.new("sad_stud_v2", n, n, alpha=False, float_buffer=False)
    img.colorspace_settings.name = "Non-Color"; img.pixels = px.tolist(); img.pack()
    return img


def mat(key):
    sz, off = STUD
    name = "SADV_%s_%g" % (key.replace(":", "_").replace("#", ""), sz)
    m = bpy.data.materials.get(name)
    if m: return m
    m = bpy.data.materials.new(name); m.use_nodes = True
    nt = m.node_tree; N = nt.nodes; L = nt.links; N.clear()
    out = N.new("ShaderNodeOutputMaterial"); out.name = "OUT"
    if key.startswith("neon:"):
        hx = key[5:]
        em = N.new("ShaderNodeEmission"); em.inputs[0].default_value = lin(hx); em.inputs[1].default_value = 2.4
        L.new(em.outputs[0], out.inputs[0]); m.diffuse_color = lin(hx); m["sad_neon"] = hx
        return m
    s = MS[key]
    m.diffuse_color = lin(s["c1"])
    at = N.new("ShaderNodeAttribute"); at.attribute_type = "GEOMETRY"; at.attribute_name = "gz"
    mr = N.new("ShaderNodeMapRange"); mr.interpolation_type = "SMOOTHSTEP"
    L.new(at.outputs["Fac"], mr.inputs[0])
    col = _mix(N, L, lin(s["c0"]), lin(s["c1"]), mr.outputs[0])
    tc = N.new("ShaderNodeTexCoord")
    if s["stars"] > 0:
        vo = N.new("ShaderNodeTexVoronoi"); vo.inputs["Scale"].default_value = 3.2
        L.new(tc.outputs["Object"], vo.inputs["Vector"])
        r2 = N.new("ShaderNodeMapRange"); r2.inputs[1].default_value = 0.09; r2.inputs[2].default_value = 0.02
        L.new(vo.outputs["Distance"], r2.inputs[0])
        col = _mix(N, L, col, lin("#E8F0FF"), r2.outputs[0], "MIX")
        nz = N.new("ShaderNodeTexNoise"); nz.inputs["Scale"].default_value = 0.7
        L.new(tc.outputs["Object"], nz.inputs["Vector"])
        neb = _mix(N, L, lin("#3A1A7A"), lin("#1A5AA8"), nz.outputs["Fac"])
        col = _mix(N, L, col, neb, 0.35, "SCREEN")
    if s["stud"] > 0:
        mp = N.new("ShaderNodeMapping")
        mp.inputs["Scale"].default_value = (1 / sz, 1 / sz, 1 / sz)
        mp.inputs["Location"].default_value = (-off[0] / sz, -off[1] / sz, -off[2] / sz)
        L.new(tc.outputs["Object"], mp.inputs["Vector"])
        it = N.new("ShaderNodeTexImage"); it.image = stud_image(); it.projection = "BOX"; it.projection_blend = 0.0
        it.interpolation = "Linear"; L.new(mp.outputs[0], it.inputs["Vector"])
        col = _mix(N, L, col, it.outputs["Color"], s["stud"], "OVERLAY")
    if s["ao"] > 0:
        ao = N.new("ShaderNodeAmbientOcclusion"); ao.inputs["Distance"].default_value = 0.5; ao.only_local = True
        r3 = N.new("ShaderNodeMapRange"); r3.inputs[3].default_value = 1.0 - s["ao"]; r3.inputs[4].default_value = 1.0
        L.new(ao.outputs["AO"], r3.inputs[0])
        col = _mix(N, L, col, r3.outputs[0], 1.0, "MULTIPLY")
    bs = N.new("ShaderNodeBsdfPrincipled"); bs.name = "BSDF"
    L.new(col, bs.inputs["Base Color"])
    bs.inputs["Roughness"].default_value = s["rough"]; bs.inputs["Metallic"].default_value = s["metal"]
    em = N.new("ShaderNodeEmission"); em.name = "BAKE_EMIT"; L.new(col, em.inputs[0])
    L.new(bs.outputs[0], out.inputs[0])
    return m


# ------------------------------------------------------------------ voxel grid
def grp(part): return re.sub(r"_Neon\d+$", "", part)


class Vox:
    def __init__(s, g=0.5): s.g = g; s.c = {}

    def set(s, i, j, k, part, key):
        if key is None: s.c.pop((i, j, k), None)
        else: s.c[(i, j, k)] = (part, key)

    def box(s, x0, x1, y0, y1, z0, z1, part, key):
        for i in range(x0, x1):
            for j in range(y0, y1):
                for k in range(z0, z1): s.set(i, j, k, part, key)

    def get(s, i, j, k): return s.c.get((i, j, k))

    def emit(s, m):
        g = s.g; slices = {}
        for p, (part, key) in s.c.items():
            for a in range(3):
                for sg in (1, -1):
                    q = list(p); q[a] += sg
                    n = s.c.get(tuple(q))
                    if n and grp(n[0]) == grp(part): continue
                    u = (a + 1) % 3; v = (a + 2) % 3
                    slices.setdefault((part, a, sg, p[a] + (1 if sg > 0 else 0)), {})[(p[u], p[v])] = key
        for (part, a, sg, layer), mask in slices.items():
            acc = m.parts.setdefault(part, Acc())
            u = (a + 1) % 3; v = (a + 2) % 3
            done = set()
            for (u0, v0) in sorted(mask):
                if (u0, v0) in done: continue
                key = mask[(u0, v0)]
                ok = lambda c: c in mask and mask[c] == key and c not in done
                u1 = u0 + 1
                while ok((u1, v0)): u1 += 1
                v1 = v0 + 1
                while all(ok((uu, v1)) for uu in range(u0, u1)): v1 += 1
                for uu in range(u0, u1):
                    for vv in range(v0, v1): done.add((uu, vv))
                cs = [(u0, v0), (u1, v0), (u1, v1), (u0, v1)]
                if sg < 0: cs = cs[::-1]
                base = len(acc.v)
                for cu, cv in cs:
                    w = [0, 0, 0]; w[a] = layer; w[u] = cu; w[v] = cv
                    acc.v.append(Vector((w[0] * g, w[1] * g, w[2] * g)))
                acc.f.append([base, base + 1, base + 2, base + 3]); acc.k.append(key)


def NP(m, base, hx):
    d = m.__dict__.setdefault("neon", {})
    if (base, hx) not in d:
        d[(base, hx)] = "%s_Neon%d" % (base, sum(1 for b, _ in d if b == base) + 1)
    return d[(base, hx)]


def H(*a):  # deterministic hash -> [0,1)
    return random.Random(hash(a) & 0xffffffff).random()


def pick(keys, *a): return keys[int(H(*a) * len(keys)) % len(keys)]


def disk(r, cx=0.0, cy=0.0, r0=-1.0):
    """cells (i,j) whose centres lie in ring r0 < d < r around (cx, cy) (cell units)"""
    out = []
    R = int(math.ceil(r)) + 2
    for i in range(int(cx) - R, int(cx) + R):
        for j in range(int(cy) - R, int(cy) + R):
            d = math.hypot(i + 0.5 - cx, j + 0.5 - cy)
            if r0 < d < r: out.append((i, j))
    return out


# pixel "?" (top row first)
QM = [".####.",
      "##..##",
      "....##",
      "...##.",
      "..##..",
      "..##..",
      "......",
      "..##.."]
Q_CELLS = [(c, 7 - r) for r, row in enumerate(QM) for c, ch in enumerate(row) if ch == "#"]
Q_OUT = sorted({(c + dc, r + dr) for c, r in Q_CELLS for dc in (-1, 0, 1) for dr in (-1, 0, 1)} - set(Q_CELLS))

# faces: normal axis/sign, right axis/sign, up axis/sign (as seen by a viewer looking at that face)
FACES = {"front": (1, 1, 0, -1, 2, 1), "back": (1, -1, 0, 1, 2, 1), "right": (0, 1, 1, 1, 2, 1),
         "left": (0, -1, 1, -1, 2, 1), "top": (2, 1, 0, -1, 1, -1)}


def fcell(face, u, w, layer):
    na, ns, ra, rs, ua, us = FACES[face]
    c = [0, 0, 0]
    c[na] = layer if ns > 0 else -1 - layer
    c[ra] = u if rs > 0 else -1 - u
    c[ua] = w if us > 0 else -1 - w
    return tuple(c)


# ------------------------------------------------------------------ LOOTBOX (grid 0.2, 16 cells = 3.2 studs)
LB_WORLD = {"Forest": ("v_green", "v_green2", "v_qgreen")}
TIERS2 = {
    "Base":      dict(frame="v_gold", cap="v_gold2", gem=None, seam=None, qneon=None, edge=None, halo=None),
    "Common":    dict(frame="v_bronze", cap="v_bronze2", gem=None, seam=None, qneon=None, edge=None, halo=None),
    "Rare":      dict(frame="v_silver", cap="v_silver2", gem="v_gem_blue", seam=None, qneon=None, edge=None, halo=None),
    "Epic":      dict(frame="v_gold", cap="v_gold2", gem="v_gem_purple", seam="#B45CFF", qneon=None, edge=None, halo=None),
    "Legendary": dict(frame="v_gold", cap="v_gold2", gem="v_gem_orange", seam="#FFB238", qneon="#FFC23D", edge=None, halo=None),
    "Mythic":    dict(frame="v_mythic", cap="v_gold", gem="v_gem_pink", seam="#FF4FD8", qneon="#FF7AE6", edge="#FF4FD8", halo="#FF4FD8"),
}
SIDES = ("front", "back", "right", "left")


def _crystal(v, part, key, ci, cj, k0, tall=3):
    """stepped voxel crystal: plus-shaped foot + column"""
    for di, dj in ((0, 0), (1, 0), (-1, 0), (0, 1), (0, -1)): v.set(ci + di, cj + dj, k0, part, key)
    for k in range(k0 + 1, k0 + tall): v.set(ci, cj, k, part, key)


def lootbox_v(mid, design="A", world="Forest", tier="Base"):
    STUD[:] = [0.4, (0.2, 0.2, 0.0)]
    m = Model(mid, "lootboxes/v2"); v = Vox(0.2)
    T = TIERS2[tier]; pk, pk2, qk = LB_WORLD[world]
    fr, cap = T["frame"], T["cap"]
    LIDK = 14
    part = lambda k: "Lid" if k >= LIDK else "Body"
    BX = (-7, -6, 5, 6); BZ = (0, 1, 14, 15)
    # core (recessed coloured panels)
    for i in range(-6, 6):
        for j in range(-6, 6):
            for k in range(0, 15):
                key = pk
                if design == "B" and ((i // 2 + j // 2 + k // 2) % 2): key = pk2
                v.set(i, j, k, part(k), key)
    # frame bars along all 12 edges (2 cells thick, 1 cell proud of the panels)
    for i in range(-7, 7):
        for j in range(-7, 7):
            for k in range(0, 16):
                if (i in BX) + (j in BX) + (k in BZ) >= 2:
                    key = fr
                    if design == "B":  # striped bars (2-cell blocks)
                        along = k if (i in BX and j in BX) else (i if j in BX else j)
                        if (along // 2) % 2: key = cap
                    v.set(i, j, k, part(k), key)
    if design == "A":
        for si in ((5, 8), (-8, -5)):
            for sj in ((5, 8), (-8, -5)):
                v.box(si[0], si[1], sj[0], sj[1], 0, 3, "Body", cap)
                v.box(si[0], si[1], sj[0], sj[1], 14, 17, "Lid", cap)
        crys = [(6, 6, 17), (6, -7, 17), (-7, 6, 17), (-7, -7, 17)]
    else:
        for k in (14, 15):  # lid lip overhangs 1 cell
            for i in range(-8, 8):
                for j in range(-8, 8):
                    if i < -6 or i > 5 or j < -6 or j > 5:
                        ring = (i in (-8, 7)) or (j in (-8, 7))
                        v.set(i, j, k, "Lid", cap if (ring and ((i + j) // 2) % 2) else fr)
        for si in ((5, 8), (-8, -5)):  # chunky feet
            for sj in ((5, 8), (-8, -5)):
                v.box(si[0], si[1], sj[0], sj[1], 0, 2, "Body", cap)
        crys = [(6, 6, 16), (6, -7, 16), (-7, 6, 16), (-7, -7, 16)]
    # faces: badge + pixel "?"
    badge = "v_badge_dk" if T["qneon"] else "v_white"
    for face in SIDES + ("top",):
        top = face == "top"
        prt = "Lid" if top else "Body"
        L0 = 15 if top else 6
        wb = -5 if top else 3          # badge bottom row
        qb = wb + 1
        qkey_part = NP(m, prt, T["qneon"]) if T["qneon"] else prt
        if design == "A":
            for u in range(-4, 4):
                for w in range(wb, wb + 10):
                    if (u in (-4, 3)) and (w in (wb, wb + 9)): continue
                    v.set(*fcell(face, u, w, L0), prt, badge)
            for c, r in Q_CELLS:
                v.set(*fcell(face, -3 + c, qb + r, L0 + 1), qkey_part, "neon:" + T["qneon"] if T["qneon"] else qk)
        else:
            okey = "v_badge_dk" if T["qneon"] else qk
            for c, r in Q_OUT:
                v.set(*fcell(face, -3 + c, qb + r, L0), prt, okey)
            for c, r in Q_CELLS:
                for lay in (L0, L0 + 1):
                    v.set(*fcell(face, -3 + c, qb + r, lay), qkey_part, "neon:" + T["qneon"] if T["qneon"] else "v_white")
    # tier extras
    if T["seam"]:
        sp = NP(m, "Body", T["seam"])
        for face in SIDES:
            for u in range(-5, 5): v.set(*fcell(face, u, 13, 5), sp, "neon:" + T["seam"])
    if T["edge"]:
        ep = NP(m, "Body", T["edge"])
        for i in (-7, 6):
            for j in (-7, 6):
                for k in range(3, 13): v.set(i, j, k, ep, "neon:" + T["edge"])
    if T["gem"]:
        for ci, cj, k0 in crys:
            _crystal(v, "Lid", T["gem"], ci, cj, k0, 5 if tier == "Mythic" else 3)
    v.emit(m)
    if T["halo"]:  # floating ring on a coarser 0.4 grid (fewer triangles)
        hv = Vox(0.4)
        for i, j in disk(4.4, 0, 0, 3.6): hv.set(i, j, 11, "Halo_Neon1", "neon:" + T["halo"])
        hv.emit(m)
    m.pts = {"LidHinge": (0, -1.4, 2.8), "Top": (0, 0, 3.2), "Center": (0, 0, 1.6)}
    return m


# ------------------------------------------------------------------ DOORS (grid 0.5)
# opening 6 x 9 studs: x cells -6..5, z cells 1..18 (floor slab = z cell 0)
ARCH_HW = {13: 6, 14: 6, 15: 5, 16: 5, 17: 4, 18: 2}


def is_open(i, k, kind):
    if k < 1 or k > 18: return False
    hw = 6 if (kind == "rect" or k <= 12) else ARCH_HW[k]
    return -hw <= i < hw


def in_outer(i, k, t, kind):
    """inside the outer outline of a frame of thickness t cells around the opening"""
    if kind == "rect":
        return -6 - t <= i < 6 + t and 1 <= k <= 18 + t
    xc = (i + 0.5) * 0.5; zc = (k + 0.5) * 0.5
    Ro = 3.0 + t * 0.5
    if zc <= 6.5: return abs(xc) < Ro and k >= 1
    return math.hypot(xc, zc - 6.5) < Ro + 0.05


def frame_cells(t, kind, kmax=40):
    return [(i, k) for i in range(-14, 14) for k in range(1, kmax) if in_outer(i, k, t, kind) and not is_open(i, k, kind)]


def inner_edge(cells, kind):
    s = set(cells)
    return [(i, k) for i, k in cells if any(is_open(i + di, k + dk, kind) for di, dk in ((1, 0), (-1, 0), (0, 1), (0, -1)))]


def outer_edge(cells):
    s = set(cells)
    return [(i, k) for i, k in cells if any((i + di, k + dk) not in s and not (k + dk) < 1 for di, dk in ((1, 0), (-1, 0), (0, 1), (0, -1)))
            and not any(False for _ in ())]


def brick_key(keys, i, k, seed=0, bw=2):
    return pick(keys, seed, k, (i + (k % 2)) // bw)


def leaf_cells(kind):
    return [(i, k) for i in range(-6, 6) for k in range(1, 19) if is_open(i, k, kind)]


def portal(m, kind):
    hs = 9.0 if kind == "rect" else 6.0
    if kind == "rect":
        box(m, "Portal", "v_portal", (0, -0.3, 0.5 + 4.5), (5.9, 0.06, 8.95))
    else:
        pts = arch_pts(5.9, 6.0, 2.95)
        prism(m, "Portal", "v_portal", [(x, z + 0.5) for x, z in pts], 0.27, 0.33, Matrix.Rotation(PI / 2, 4, "X"))


def sign_v(v, m, k0, board, frame, back=None, w=7):
    """board (2w x 3 cells) recessed in a frame ring; front face of the board at y=0.5"""
    for i in range(-w - 1, w + 1):
        for k in range(k0, k0 + 5):
            ring = i in (-w - 1, w) or k in (k0, k0 + 4)
            if ring:
                v.set(i, 0, k, "Sign", frame); v.set(i, 1, k, "Sign", frame)
            else:
                v.set(i, 0, k, "Sign", board)
            v.set(i, -1, k, "Sign", back or frame)
    m.pts["SignPoint"] = (0, 0.5, (k0 + 2.5) * 0.5)
    m.notes["sign"] = "Sign board %.1f x 1.5 studs, front face y=0.5 (Blender), centre z=%.2f" % (w, (k0 + 2.5) * 0.5)


def door_common_A_v():
    STUD[:] = [0.5, (0, 0, 0)]
    m = Model("Door_Common_A", "doors/v2"); v = Vox(0.5)
    ST = ["v_stone", "v_stone2", "v_stone3"]
    for i in range(-10, 10):  # floor slab
        for j in range(-3, 3): v.set(i, j, 0, "Frame", brick_key(ST, i, j, 1, 3))
    for sx, (a, b) in ((-1, (-10, -6)), (1, (6, 10))):
        # stone footing
        for i in range(a - 1, b + 1):
            for j in range(-3, 3):
                for k in (1, 2): v.set(i, j, k, "Frame", brick_key(ST, i + j, k, 2))
        # post: vertical planks
        for i in range(a, b):
            for j in range(-2, 2):
                for k in range(3, 19): v.set(i, j, k, "Frame", "v_wood" if (i % 2) else "v_wood2")
        # stepped corbel under the beam overhang
        if sx < 0:
            v.box(-12, -10, -2, 2, 18, 19, "Frame", "v_wood_dk"); v.box(-11, -10, -2, 2, 17, 18, "Frame", "v_wood_dk")
        else:
            v.box(10, 12, -2, 2, 18, 19, "Frame", "v_wood_dk"); v.box(10, 11, -2, 2, 17, 18, "Frame", "v_wood_dk")
    # lintel beam (2 layers) + darker end grain
    v.box(-13, 13, -2, 2, 19, 21, "Frame", "v_wood")
    v.box(-12, 12, -2, 2, 21, 22, "Frame", "v_wood2")
    for i in (-13, 12): v.box(i, i + 1, -2, 2, 19, 21, "Frame", "v_wood_dk")
    # iron bands on the beam
    for i in (-9, 8): v.box(i, i + 1, -2, 2, 19, 21, "Frame", "v_iron"); v.box(i, i + 1, 2, 3, 19, 21, "Frame", "v_iron")
    # moss on the beam top and footings
    for i in range(-12, 12):
        if H("mb", i) < 0.45: v.set(i, int(H("mb2", i) * 4) - 2, 22, "Frame", "v_moss" if H("mc", i) < 0.6 else "v_moss2")
    for i in list(range(-11, -5)) + list(range(6, 11)):
        for j in range(-3, 3):
            if H("mf", i, j) < 0.35: v.set(i, j, 3, "Frame", "v_moss")
    for i in (-11, -10, 9, 10):  # moss creeping down the front of the footing
        v.set(i, 3, 2, "Frame", "v_moss2")
    # lanterns hanging under the beam ends
    for li in (-13, 12):
        v.set(li, 0, 18, "Frame", "v_iron"); v.set(li, 0, 17, "Frame", "v_iron")
        v.box(li, li + 1, 0, 1, 15, 17, NP(m, "Frame", "#FFB547"), "neon:#FFB547")
        v.set(li, 0, 14, "Frame", "v_iron")
    # sign on two posts above the beam
    for i in (-5, 4): v.box(i, i + 1, 0, 1, 22, 23, "Sign", "v_wood_dk")
    sign_v(v, m, 23, "v_sign", "v_wood_lt")
    # door leaf: planks + iron straps + hinges + ring handle
    for i, k in leaf_cells("rect"):
        v.set(i, 0, k, "Leaf", "v_wood_lt" if (i // 2) % 2 else "v_wood_lt2")
    for k in (3, 15):
        for i in range(-6, 6): v.set(i, 1, k, "Leaf", "v_iron")
        v.box(-6, -3, 1, 2, k - 1, k + 2, "Leaf", "v_iron")
    v.box(3, 4, 1, 2, 8, 10, "Leaf", "v_iron"); v.set(3, 2, 8, "Leaf", "v_iron")
    v.emit(m); portal(m, "rect")
    m.pts.update({"Hinge": (-3.0, 0, 0.5), "PortalCenter": (0, -0.3, 5.0), "Opening": (6.0, 9.0)})
    return m


def door_common_B_v():
    STUD[:] = [0.5, (0, 0, 0)]
    m = Model("Door_Common_B", "doors/v2"); v = Vox(0.5)
    ST = ["v_stone", "v_stone2", "v_stone3"]
    for i in range(-10, 10):
        for j in range(-3, 3): v.set(i, j, 0, "Frame", brick_key(ST, i, j, 4, 3))
    cells = frame_cells(3, "arch")
    for i, k in cells:
        for j in range(-2, 2): v.set(i, j, k, "Frame", brick_key(ST, i, k, 5))
    # bigger plinth blocks at the base of each jamb
    for a, b in ((-10, -6), (6, 10)): v.box(a - 1, b + 1, -3, 3, 1, 3, "Frame", "v_stone2")
    # keystone (proud) + arch voussoir accent ring on the front
    v.box(-1, 1, -3, 3, 19, 22, "Frame", "v_stone3")
    # ivy hanging over the arch
    for i, k in outer_edge(cells):
        if k > 14 and H("iv", i, k) < 0.55:
            v.set(i, 2, k, "Frame", "v_moss" if H("iv2", i) < 0.5 else "v_moss2")
            if H("iv3", i, k) < 0.4 and k > 16: v.set(i, 2, k - 1, "Frame", "v_moss2")
    # torches on the jambs
    for ti in (-9, 8):
        v.set(ti, 2, 10, "Frame", "v_iron"); v.set(ti, 2, 11, "Frame", "v_wood_dk")
        v.set(ti, 2, 12, NP(m, "Frame", "#FFB547"), "neon:#FFB547"); v.set(ti, 2, 13, NP(m, "Frame", "#FFB547"), "neon:#FFB547")
    # sign with a little stepped shingle roof
    sign_v(v, m, 22, "v_sign", "v_wood_lt")
    for i in (-7, 6): v.box(i, i + 1, -1, 1, 17, 22, "Sign", "v_wood_dk")
    v.box(-10, 10, -2, 3, 27, 28, "Sign", "v_shingle")
    v.box(-7, 7, -1, 2, 28, 29, "Sign", "v_shingle2")
    # arched leaf with iron bands and rivets
    for i, k in leaf_cells("arch"):
        v.set(i, 0, k, "Leaf", "v_wood_lt" if (i // 2) % 2 else "v_wood_lt2")
    for k in (3, 11):
        for i in range(-6, 6): v.set(i, 1, k, "Leaf", "v_iron")
    for i in (-4, -2, 0, 2, 4):
        v.set(i, 1, 7, "Leaf", "v_iron"); v.set(i, 1, 14, "Leaf", "v_iron")
    v.box(3, 4, 1, 2, 7, 9, "Leaf", "v_iron")
    v.emit(m); portal(m, "arch")
    m.pts.update({"Hinge": (-3.0, 0, 0.5), "PortalCenter": (0, -0.3, 5.0), "Opening": (6.0, 9.0)})
    return m


def _runes(v, part, key, i0, k0, n):
    """small pixel runes (3x4) stacked on a jamb front"""
    R = [["#.#", "###", "..#", "..#"], ["##.", "#.#", "##.", "#.#"], ["#..", "###", "#.#", "###"], ["###", ".#.", ".#.", "###"]]
    for t in range(n):
        g = R[t % 4]
        for r, row in enumerate(g):
            for c, ch in enumerate(row):
                if ch == "#": v.set(i0 + c, 2, k0 + t * 6 + (3 - r), part, key)


def door_rare_v():
    STUD[:] = [0.5, (0, 0, 0)]
    m = Model("Door_Rare", "doors/v2"); v = Vox(0.5)
    ST = ["v_srune", "v_srune2"]
    rn = NP(m, "Frame", "#4FD1FF")
    for i in range(-11, 11):
        for j in range(-3, 4): v.set(i, j, 0, "Frame", "v_stone3" if (i + j) % 2 else "v_stone")
    cells = frame_cells(4, "arch")
    for i, k in cells:
        for j in range(-2, 2): v.set(i, j, k, "Frame", brick_key(ST, i, k, 7))
    for a, b in ((-11, -6), (6, 11)): v.box(a - 1, b + 1, -3, 3, 1, 3, "Frame", "v_stone")
    # rune columns (neon, inlaid on the jamb front)
    for i0 in (-10, 7):
        for k in range(3, 13):
            for i in range(i0, i0 + 3): v.set(i, 2, k, "Frame", "v_srune2")
        _runes(v, rn, "neon:#4FD1FF", i0, 3, 2)
    # keystone with blue crystal on top + shoulder crystals
    v.box(-1, 1, -3, 3, 21, 24, "Frame", "v_stone3")
    v.set(-1, 3, 22, rn, "neon:#4FD1FF"); v.set(0, 3, 22, rn, "neon:#4FD1FF")
    for ci, ck in ((-8, 20), (7, 20)):
        _crystal(v, "Frame", "v_gem_blue", ci, 0, ck, 4)
        for d in (-1, 1): v.set(ci + d, 0, ck + 1, "Frame", "v_gem_blue")
    # moss tufts
    for i, k in outer_edge(cells):
        if H("rm", i, k) < 0.18: v.set(i, 0, k + 1, "Frame", "v_moss") if not v.get(i, 0, k + 1) else None
    sign_v(v, m, 24, "v_board_dk", "v_silver")
    # leaf: stone slab with neon rune circle
    for i, k in leaf_cells("arch"):
        v.set(i, 0, k, "Leaf", "v_stone3" if ((i // 2) + (k // 3)) % 2 else "v_stone")
    for i, k in disk(4.2, 0, 9.5, 3.1):
        v.set(i, 1, k, NP(m, "Leaf", "#4FD1FF"), "neon:#4FD1FF")
    for i, k in ((-1, 9), (0, 9), (-1, 10), (0, 10)): v.set(i, 1, k, NP(m, "Leaf", "#4FD1FF"), "neon:#4FD1FF")
    v.emit(m); portal(m, "arch")
    m.pts.update({"Hinge": (-3.0, 0, 0.5), "PortalCenter": (0, -0.3, 5.0), "Opening": (6.0, 9.0)})
    return m


def door_epic_v():
    STUD[:] = [0.5, (0, 0, 0)]
    m = Model("Door_Epic", "doors/v2"); v = Vox(0.5)
    for i in range(-12, 12):
        for j in range(-3, 4): v.set(i, j, 0, "Frame", "v_cream" if (i + j) % 2 else "v_cream2")
    # columns: base, fluted shaft (stripes), capital
    for a in (-10, 6):
        v.box(a - 1, a + 5, -3, 3, 1, 3, "Frame", "v_gold2")
        for i in range(a, a + 4):
            for j in range(-2, 2):
                for k in range(3, 17): v.set(i, j, k, "Frame", "v_gold" if (i + j) % 2 else "v_gold2")
        v.box(a - 1, a + 5, -3, 3, 17, 18, "Frame", "v_gold2")
        v.box(a - 1, a + 5, -3, 3, 18, 19, "Frame", "v_gold")
        v.box(a + 1, a + 3, 3, 4, 17, 19, "Frame", "v_gem_purple")  # gem on the capital front
    # entablature
    v.box(-12, 12, -3, 3, 19, 21, "Frame", "v_gold")
    v.box(-12, 12, 3, 4, 19, 20, "Frame", "v_gold2")
    # arch ring (gold) and velvet spandrels between columns
    for i, k in frame_cells(2, "arch"):
        if -7 <= i < 7 and k <= 18:
            for j in range(-2, 2): v.set(i, j, k, "Frame", "v_gold" if (i + k) % 2 else "v_gold2")
    for i in range(-7, 7):
        for k in range(13, 19):
            if not is_open(i, k, "arch") and not v.get(i, 0, k):
                for j in range(-2, 1): v.set(i, j, k, "Frame", "v_velvet")
    v.box(-1, 1, 1, 3, 17, 19, "Frame", "v_gem_purple")  # keystone gem
    # sign + crown
    sign_v(v, m, 21, "v_board_pu", "v_gold")
    v.box(-4, 4, -1, 1, 26, 27, "Sign", "v_gold2")
    for i in (-4, 3): v.set(i, 0, 27, "Sign", "v_gold")
    v.box(-1, 1, -1, 1, 27, 28, "Sign", "v_gem_purple")
    # leaf: velvet with gold border, gold stud diamond and gem medallion
    for i, k in leaf_cells("arch"):
        border = not all(is_open(i + di, k + dk, "arch") for di, dk in ((1, 0), (-1, 0), (0, 1), (0, -1)))
        v.set(i, 0, k, "Leaf", "v_gold" if border else ("v_velvet" if (i + k) % 2 else "v_velvet2"))
    for i, k in leaf_cells("arch"):
        if abs(i + 0.5) + abs(k - 8.5) in (4.0, 7.0) and is_open(i, k, "arch"): v.set(i, 1, k, "Leaf", "v_gold")
    v.box(-1, 1, 1, 2, 8, 10, "Leaf", "v_gem_purple")
    v.box(3, 4, 1, 2, 7, 9, "Leaf", "v_gold2")
    v.emit(m); portal(m, "arch")
    m.pts.update({"Hinge": (-3.0, 0, 0.5), "PortalCenter": (0, -0.3, 5.0), "Opening": (6.0, 9.0)})
    return m


def door_legendary_v():
    STUD[:] = [0.5, (0, 0, 0)]
    m = Model("Door_Legendary", "doors/v2"); v = Vox(0.5)
    gn = NP(m, "Frame", "#FFC23D")
    for i in range(-12, 12):
        for j in range(-3, 4): v.set(i, j, 0, "Frame", "v_rock" if (i + j) % 2 else "v_rock2")
    v.box(-11, 11, -3, 3, 1, 2, "Frame", "v_rock2")
    cells = frame_cells(3, "arch")
    for i, k in cells:
        for j in range(-2, 2): v.set(i, j, k, "Frame", brick_key(["v_amber", "v_amber2"], i, k, 9))
    for i, k in inner_edge(cells, "arch"): v.set(i, 2, k, "Frame", "v_gold")
    # voxel crystals radiating from the arch (stair-stepped 2-cell rays)
    rays = [(-168, 7), (-148, 8), (-130, 5), (-50, 5), (-32, 8), (-12, 7)]
    for n, (ang, ln) in enumerate(rays):
        a = math.radians(-ang)
        dx, dz = math.cos(a), math.sin(a)
        for s in range(ln):
            r = 4.4 + s * 0.5
            x = r * dx; z = 6.5 + r * dz
            i = int(math.floor(x / 0.5)); k = int(math.floor(z / 0.5))
            key = "v_crys_lt" if s >= ln - 2 else "v_crys"
            wdt = 2 if s < ln - 2 else 1
            for di in range(wdt):
                for dk in range(wdt):
                    for j in (-1, 0): v.set(i + di, j, k + dk, "Frame", key)
            if s == 1: v.set(i, 1, k, gn, "neon:#FFC23D")
    sign_v(v, m, 24, "v_board_dk", "v_gold")
    v.box(-1, 1, -1, 1, 21, 24, "Sign", "v_gold2")
    # leaf: honey checker diamonds + glowing core
    for i, k in leaf_cells("arch"):
        d = abs(i + 0.5) + abs(k - 9.5)
        v.set(i, 0, k, "Leaf", "v_crys" if (int(d) // 2) % 2 else "v_amber")
    for i, k in leaf_cells("arch"):
        if abs(i + 0.5) + abs(k - 9.5) <= 1.5: v.set(i, 1, k, NP(m, "Leaf", "#FFC23D"), "neon:#FFC23D")
    v.emit(m); portal(m, "arch")
    m.pts.update({"Hinge": (-3.0, 0, 0.5), "PortalCenter": (0, -0.3, 5.0), "Opening": (6.0, 9.0)})
    return m


def _vsphere(v, part, key, ci, cj, ck, r, key2=None):
    R = int(math.ceil(r))
    for i in range(-R, R):
        for j in range(-R, R):
            for k in range(-R, R):
                if math.hypot(i + 0.5, j + 0.5, k + 0.5) < r:
                    v.set(ci + i, cj + j, ck + k, part, key2 if (key2 and k >= 0 and (i + k) % 3 == 0) else key)


def door_mythic_A_v():
    STUD[:] = [0.5, (0, 0, 0)]
    m = Model("Door_Mythic_A", "doors/v2"); v = Vox(0.5)
    cy, pk = NP(m, "Frame", "#4FF0FF"), NP(m, "Frame", "#FF4FD8")
    for i in range(-11, 11):
        for j in range(-3, 4): v.set(i, j, 0, "Frame", "v_spacem2")
    for i in range(-11, 11): v.set(i, 4, 0, pk, "neon:#FF4FD8")
    cells = frame_cells(4, "arch")
    for i, k in cells:
        for j in range(-2, 2): v.set(i, j, k, "Frame", "v_spacem" if ((i // 2 + k // 2) % 2) else "v_spacem2")
    for i, k in inner_edge(cells, "arch"): v.set(i, 2, k, cy, "neon:#4FF0FF")
    for i, k in outer_edge(cells):
        if k >= 13 and (i + k) % 4 != 0: v.set(i, 2, k, pk, "neon:#FF4FD8")
    # side fins (stepped)
    for sx in (-1, 1):
        for t in range(4):
            i = (-11 - t) if sx < 0 else (10 + t)
            v.box(i, i + 1, -1, 1, 1, 12 - t * 3, "Frame", "v_spacem")
            v.set(i, 1, 12 - t * 3 - 1, pk, "neon:#FF4FD8")
    # voxel planets + stars
    _vsphere(v, "Frame", "v_planet_p", -11, 0, 23, 2.2)
    for i, j in disk(4.0, 0, 0, 3.0): v.set(-11 + i, j, 23, pk, "neon:#FF4FD8")
    _vsphere(v, "Frame", "v_planet_b", 11, 0, 21, 1.7)
    for (i, k) in ((-8, 27), (8, 26), (13, 15), (-13, 17)): v.set(i, 0, k, NP(m, "Frame", "#FFFFFF"), "neon:#FFFFFF")
    sign_v(v, m, 24, "v_board_dk", "v_spacem")
    for i in range(-8, 8): v.set(i, 2, 28, NP(m, "Sign", "#4FF0FF"), "neon:#4FF0FF")
    # leaf: starfield + neon lines and ring
    lc = NP(m, "Leaf", "#4FF0FF")
    for i, k in leaf_cells("arch"): v.set(i, 0, k, "Leaf", "v_space")
    for k in range(2, 17):
        for i in (-4, 3):
            if is_open(i, k, "arch"): v.set(i, 1, k, lc, "neon:#4FF0FF")
    for i, k in disk(2.2, 0, 9.0, 1.2): v.set(i, 1, k, lc, "neon:#4FF0FF")
    v.emit(m); portal(m, "arch")
    m.pts.update({"Hinge": (-3.0, 0, 0.5), "PortalCenter": (0, -0.3, 5.0), "Opening": (6.0, 9.0)})
    return m


def door_mythic_B_v():
    STUD[:] = [0.5, (0, 0, 0)]
    m = Model("Door_Mythic_B", "doors/v2"); v = Vox(0.5)
    cy, pk = NP(m, "Frame", "#4FF0FF"), NP(m, "Frame", "#FF4FD8")
    for i, j in disk(10.2, 0, 0): v.set(i, j, 0, "Frame", "v_rock" if (i + j) % 2 else "v_rock2")
    for i, j in disk(10.2, 0, 0, 9.2): v.set(i, j, 0, pk, "neon:#FF4FD8")
    # neon rift rings hugging the opening (cyan inner, pink outer, dashed)
    near = frame_cells(1, "arch")
    for i, k in near:
        for j in (-1, 0): v.set(i, j, k, cy, "neon:#4FF0FF")
    ring2 = [c for c in frame_cells(3, "arch") if c not in set(frame_cells(2, "arch"))]
    for i, k in ring2:
        if (i * 3 + k) % 7 < 5:
            for j in (-1, 0): v.set(i, j, k, pk, "neon:#FF4FD8")
    # floating shards: dark rock clusters on an outer ring
    for n in range(17):
        a = PI * (n / 16.0)
        r = 5.6 + 0.9 * H("sr", n)
        x = r * math.cos(a); z = 6.5 + r * math.sin(a)
        if z < 6.5 or (abs(x) < 4.6 and z > 10.8): continue
        ci, ck = int(math.floor(x / 0.5)), int(math.floor(z / 0.5))
        sx, sz = 2 + int(H("sx", n) * 2), 2 + int(H("sz", n) * 2)
        v.box(ci - sx // 2, ci - sx // 2 + sx, -2 + int(H("sy", n) * 2), 1 + int(H("sy", n) * 2), ck, ck + sz, "Frame", "v_rock2" if n % 2 else "v_rock")
        if n % 3 == 0: v.set(ci, 2, ck + sz - 1, cy if n % 2 else pk, "neon:#4FF0FF" if n % 2 else "neon:#FF4FD8")
    for side in (-1, 1):  # side shard stacks (straight part)
        for t, k in enumerate((2, 6, 10)):
            i = (-11 - (t % 2)) if side < 0 else (9 + (t % 2))
            v.box(i, i + 2 + (t % 2), -2, 1, k, k + 3 - (t % 2), "Frame", "v_rock" if t % 2 else "v_rock2")
            v.set(i + (1 if side < 0 else 0), 1, k + 1, pk if t % 2 else cy, "neon:#FF4FD8" if t % 2 else "neon:#4FF0FF")
    sign_v(v, m, 23, "v_board_dk", "v_rock")
    for i in range(-8, 8): v.set(i, 2, 23, NP(m, "Sign", "#FF4FD8"), "neon:#FF4FD8")
    # leaf: starfield with a neon pixel spiral
    lc = NP(m, "Leaf", "#FF4FD8")
    for i, k in leaf_cells("arch"): v.set(i, 0, k, "Leaf", "v_space")
    for t in range(0, 260):
        a = t * 0.06; r = 0.25 + a * 0.36
        i = int(math.floor(r * math.cos(a) - 0.0)); k = int(math.floor(9.0 + r * math.sin(a)))
        if is_open(i, k, "arch") and r < 5.0: v.set(i, 1, k, lc, "neon:#FF4FD8")
    v.emit(m); portal(m, "arch")
    m.pts.update({"Hinge": (-3.0, 0, 0.5), "PortalCenter": (0, -0.3, 5.0), "Opening": (6.0, 9.0)})
    return m


# ------------------------------------------------------------------ PEDESTAL Forest (grid 0.5)
def pedestal_forest_v():
    STUD[:] = [0.5, (0, 0, 0)]
    m = Model("Pedestal_Forest", "pedestals/v2"); v = Vox(0.5)
    rn = NP(m, "Body", "#7CFF6B"); mu = NP(m, "Body", "#5CF2C8")
    ST = ["v_stone", "v_stone2", "v_stone3"]
    for i, j in disk(10.0): v.set(i, j, 0, "Body", brick_key(ST, i, j, 11, 3))
    for i, j in disk(8.6):
        v.set(i, j, 1, "Body", brick_key(ST, i, j, 12, 2))
    for i, j in disk(6.6):
        for k in (2, 3, 4): v.set(i, j, k, "Body", brick_key(["v_srune", "v_srune2"], i + j, k, 13))
    for i, j in disk(7.6): v.set(i, j, 5, "Top", brick_key(["v_stone3", "v_stone"], i, j, 14, 2))
    for i, j in disk(5.2, 0, 0, 4.2): v.set(i, j, 5, NP(m, "Top", "#7CFF6B"), "neon:#7CFF6B")
    # glowing rune slits on the drum (8 directions)
    for n in range(8):
        a = n * PI / 4 + PI / 8
        i, j = int(math.floor(6.3 * math.cos(a))), int(math.floor(6.3 * math.sin(a)))
        if v.get(i, j, 3):
            v.set(i, j, 3, rn, "neon:#7CFF6B")
            if (n % 2) == 0: v.set(i, j, 2, rn, "neon:#7CFF6B")
    # moss on the tiers, roots, broken slabs
    for i, j in disk(8.6, 0, 0, 6.6):  # moss in 3 patches on the lower tier
        a = math.atan2(j + 0.5, i + 0.5)
        if any(abs(math.remainder(a - c, 2 * PI)) < 0.45 for c in (0.6, 2.7, 4.4)) and H("pm", i, j) < 0.8:
            v.set(i, j, 2, "Body", "v_moss" if H("pm2", i, j) < 0.6 else "v_moss2")
    for n, (i, j) in enumerate(((11, 3), (-12, -2), (4, -11), (-6, 10), (10, -6))):
        w = 2 + n % 2
        v.box(i, i + w, j, j + 2, 0, 1, "Body", "v_stone2" if n % 2 else "v_stone3")
    # glowing mushrooms: big / mid / small cluster + pair
    for (i, j, s) in ((7, 8, 2), (10, 4, 1), (3, 10, 1), (-10, -6, 2), (-6, -10, 1)):
        h = 1 + 2 * s
        for k in range(1, h + 1): v.set(i, j, k, "Body", "v_mush")
        for ci, cj in disk(s + 0.5, i + 0.5, j + 0.5): v.set(ci, cj, h + 1, "Body", "v_mushcap")
        if s >= 2:
            for ci, cj in disk(s - 0.5, i + 0.5, j + 0.5): v.set(ci, cj, h + 2, "Body", "v_mushcap")
            for di, dj in ((-1, 0), (1, 1)): v.set(i + di, j + dj, h + 3, mu, "neon:#5CF2C8")
        else:
            v.set(i, j, h + 2, mu, "neon:#5CF2C8")
    v.emit(m)
    m.pts = {"BoxPoint": (0, 0, 3.0), "Top": (0, 0, 3.0)}
    m.notes["top"] = "PrimaryPart = Pedestal_Forest_Top; lootbox bottom on BoxPoint (0, 3.0, 0) Roblox Y-up"
    return m


# ------------------------------------------------------------------ registry / build
def vregister():
    BUILDERS.clear()
    for d in ("A", "B"):
        BUILDERS["Lootbox_Forest_%s" % d] = (lambda d=d: lootbox_v("Lootbox_Forest_%s" % d, d, "Forest", "Base"))
        for t in ("Common", "Rare", "Epic", "Legendary", "Mythic"):
            BUILDERS["Lootbox_Forest_%s_%s" % (d, t)] = (lambda d=d, t=t: lootbox_v("Lootbox_Forest_%s_%s" % (d, t), d, "Forest", t))
    BUILDERS["Door_Common_A"] = door_common_A_v
    BUILDERS["Door_Common_B"] = door_common_B_v
    BUILDERS["Door_Rare"] = door_rare_v
    BUILDERS["Door_Epic"] = door_epic_v
    BUILDERS["Door_Legendary"] = door_legendary_v
    BUILDERS["Door_Mythic_A"] = door_mythic_A_v
    BUILDERS["Door_Mythic_B"] = door_mythic_B_v
    BUILDERS["Pedestal_Forest"] = pedestal_forest_v


def vbuild(ids=None):
    vregister()
    for mid in (ids or list(BUILDERS)):
        finish_model(BUILDERS[mid]())
    return {k: (v["total"], v["size_xyz"]) for k, v in REG.items()}


def vbuild_everything():
    bpy.ops.wm.read_homefile(use_empty=True)
    REG.clear()
    return vbuild()


def vexport_all(ids=None):
    import json
    for o in [o for o in bpy.context.scene.collection.objects if o.get("sad_export") is not None]:
        bpy.data.objects.remove(o, do_unlink=True)
    w = bpy.context.window_manager.windows[0]
    ar = [a for a in w.screen.areas if a.type == "VIEW_3D"][0]
    rg = [r for r in ar.regions if r.type == "WINDOW"][0]
    out = []
    for mid in (ids or list(REG)):
        with bpy.context.temp_override(window=w, area=ar, region=rg):
            out.append(export_model(mid))
    _show(list(REG))
    with open(os.path.join(ROOT, "tools", "blender", "sad_vox_stats.json"), "w", encoding="utf-8") as f:
        json.dump(REG, f, indent=1, ensure_ascii=False)
    return out


# ------------------------------------------------------------------ previews
def vrender(names=None):
    S = {
        "lootbox_A_voxel_forest": dict(layout=[("Lootbox_Forest_A", (0, 0, 0), 0)], res=(900, 900), dummy=False, pad=0.95),
        "lootbox_B_voxel_forest": dict(layout=[("Lootbox_Forest_B", (0, 0, 0), 0)], res=(900, 900), dummy=False, pad=0.95),
        "lootbox_A_rarity_lineup": dict(layout=[("Lootbox_Forest_A_%s" % t, (-i * 5.0, 0, 0), 0) for i, t in
                                                enumerate(("Common", "Rare", "Epic", "Legendary", "Mythic"))],
                                        res=(1800, 600), dummy=False, d=(0.0, 1.0, 0.42), pad=1.12, lens=70),
        "lootbox_B_rarity_lineup": dict(layout=[("Lootbox_Forest_B_%s" % t, (-i * 5.0, 0, 0), 0) for i, t in
                                                enumerate(("Common", "Rare", "Epic", "Legendary", "Mythic"))],
                                        res=(1800, 600), dummy=False, d=(0.0, 1.0, 0.42), pad=1.12, lens=70),
        "pedestal_forest_with_lootbox": dict(layout=[("Pedestal_Forest", (0, 0, 0), 0), ("Lootbox_Forest_A", (0, 0, 3.0), 0)],
                                             res=(900, 900), pad=0.85),
        "door_common_a": dict(layout=[("Door_Common_A", (0, 0, 0), 0)], res=(900, 900), pad=0.85),
        "door_common_b": dict(layout=[("Door_Common_B", (0, 0, 0), 0)], res=(900, 900), pad=0.85),
        "door_mythic_a": dict(layout=[("Door_Mythic_A", (0, 0, 0), 0)], res=(900, 900), pad=0.85),
        "door_mythic_b": dict(layout=[("Door_Mythic_B", (0, 0, 0), 0)], res=(900, 900), pad=0.85),
        "door_rarity_lineup": dict(layout=[(d, (-i * 16.0, 0, 0), 0) for i, d in
                                           enumerate(("Door_Common_A", "Door_Rare", "Door_Epic", "Door_Legendary", "Door_Mythic_A"))],
                                   res=(2200, 760), d=(0.0, 1.0, 0.3), pad=1.0, lens=70, dummy=False),
    }
    out = {}
    for n, kw in S.items():
        if names and n not in names: continue
        lay = kw.pop("layout")
        out[n] = render_set(n, lay, **kw)
    return out


def vrender_open():
    mid = "Door_Common_A"
    root = bpy.data.objects[mid]
    leafs = [o for o in root.children if o.get("sad_part", "").startswith("Leaf")]
    for o in leafs:
        o.matrix_parent_inverse = Matrix.Translation((-3, 0, 0)) @ Matrix.Rotation(1.15, 4, "Z") @ Matrix.Translation((3, 0, 0))
    por = bpy.data.objects[mid + "_Portal"]; por.hide_render = False
    keep = por.data.materials[0]
    pm = bpy.data.materials.get("SADV_portal_show") or mat("neon:#B45CFF").copy()
    pm.name = "SADV_portal_show"; por.data.materials[0] = pm
    p = render_set("door_common_A_open_portal", [(mid, (0, 0, 0), 0)], res=(900, 900), pad=0.85)
    por.data.materials[0] = keep; por.hide_render = True
    for o in leafs: o.matrix_parent_inverse = Matrix()
    return p
