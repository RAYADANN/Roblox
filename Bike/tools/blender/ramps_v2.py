# Bike RAMP KIT v2 (final): style A = standard, B / C = paid skins (same mesh + same collision, other textures).
# Blender 5.1. 1 unit = 1 stud. Z up, FRONT (launch / ride direction) = +Y. Root origin = bottom centre at GROUND level
# (NorthShore decks: origin = centre of the START edge on the deck TOP surface; deck grows +Y and down).
# Ramp sizes, lip heights/angles and points = first version (assets/models/ramps/ramps_meta.json), so riding does not change.
# Every ride surface: *_Col = separate simple closed mesh, smooth (20-seg arcs), 1 stud skirt below ground (sinks into
# Terrain, no entry step). Planks / boards are VISUAL only and sit flush with the ride surface.
# Usage (MCP):
#   ROOT = r"C:\Projects\Roblox\Bike"; exec(open(ROOT + r"\tools\blender\ramps_v2.py").read())
#   reset(); build_all(); save_src()                       # geometry + UV
#   bake_ao(ids); bake_style("A", ids) ...                 # textures 1024 (Color[AO, Metallic=0] / Metalness / Roughness / Normal / Emissive+Mask)
#   export_style("A") ...; write_meta(); render_sheet("A") ...
# Brands are fictional: VELTRA (A), RIDGEPOP (B), NOVAFORGE (C).
import bpy, bmesh, math, os, json
from mathutils import Vector, Matrix, Euler

ROOT = globals().get("ROOT", r"C:\Projects\Roblox\Bike")
OUT = os.path.join(ROOT, "assets", "models", "ramps_v2")
SHOTS = os.path.join(ROOT, "docs", "reports", "3d_ramps_v2")
VARBL = os.path.join(ROOT, "assets", "models", "variants")
FONTS = r"C:\Windows\Fonts"
TEX = 1024
V = Vector
X, Y, Z = V((1, 0, 0)), V((0, 1, 0)), V((0, 0, 1))
STATS = {}


def _h(h):
    h = h.lstrip("#"); return [int(h[i:i + 2], 16) / 255 for i in (0, 2, 4)]


def lin(h):
    return [x / 12.92 if x <= 0.04045 else ((x + 0.055) / 1.055) ** 2.4 for x in _h(h)] + [1.0]


def _hash(*a):
    s = math.sin(sum((i + 1) * 12.9898 * x for i, x in enumerate(a)) + 0.123) * 43758.5453
    return s - math.floor(s)


# ================================================================== geometry core
class Obj:
    def __init__(s): s.v = []; s.f = []; s.m = []; s.sm = []

    def add(s, verts, faces, mat, smooth=False, mats=None):
        b = len(s.v); s.v += [V(p) for p in verts]
        for i, f in enumerate(faces):
            if len(f) < 3: continue
            s.f.append([b + j for j in f]); s.m.append(mats[i] if mats else mat); s.sm.append(smooth)

    def add_bm(s, bm, mat, M=None, smooth=False):
        M = M or Matrix(); bm.verts.index_update()
        s.add([M @ v.co for v in bm.verts], [[v.index for v in f.verts] for f in bm.faces], mat, smooth); bm.free()


def basis(a):
    a = V(a).normalized(); h = X if abs(a.dot(X)) < 0.9 else Z
    u = a.cross(h).normalized(); return u, a.cross(u)


def rot_from(xa, za):
    xa = V(xa).normalized(); za = (V(za) - xa * V(za).dot(xa)).normalized(); ya = za.cross(xa)
    return Matrix((xa, ya, za)).transposed().to_4x4()


def sweep(o, mat, pts, r, n=10, caps=True, smooth=True, hint=None):
    pts = [V(p) for p in pts]; rs = list(r) if isinstance(r, (list, tuple)) else [r] * len(pts)
    m = len(pts); T = [(pts[min(m - 1, i + 1)] - pts[max(0, i - 1)]).normalized() for i in range(m)]
    h = V(hint) if hint is not None else (X if abs(T[0].dot(X)) < 0.9 else Z)
    L = (h - T[0] * h.dot(T[0])).normalized(); vs, fs = [], []
    for i in range(m):
        L = (L - T[i] * L.dot(T[i])); L = L.normalized() if L.length > 1e-6 else basis(T[i])[0]
        N = T[i].cross(L)
        for j in range(n):
            a = 2 * math.pi * j / n; vs.append(pts[i] + N * rs[i] * math.cos(a) + L * rs[i] * math.sin(a))
    for i in range(m - 1):
        for j in range(n):
            j2 = (j + 1) % n; fs.append([i * n + j, i * n + j2, (i + 1) * n + j2, (i + 1) * n + j])
    if caps: fs.append(list(range(n))[::-1]); fs.append([(m - 1) * n + j for j in range(n)])
    o.add(vs, fs, mat, smooth)


def torus(o, mat, c, axis, R, r, nu=24, nv=8, smooth=True):
    c = V(c); a = V(axis).normalized(); u, w = basis(a); vs, fs = [], []
    for i in range(nu):
        U = 2 * math.pi * i / nu; rad = u * math.cos(U) + w * math.sin(U)
        for j in range(nv):
            v = 2 * math.pi * j / nv; vs.append(c + rad * (R + r * math.cos(v)) + a * r * math.sin(v))
    for i in range(nu):
        for j in range(nv):
            i2, j2 = (i + 1) % nu, (j + 1) % nv; fs.append([i * nv + j, i2 * nv + j, i2 * nv + j2, i * nv + j2])
    o.add(vs, fs, mat, smooth)


def prism(o, mat, outline, org, ax, ay, w):
    org, ax, ay = V(org), V(ax).normalized(), V(ay).normalized(); nz = ax.cross(ay).normalized(); n = len(outline)
    vs = [org + ax * a + ay * b + nz * s * w / 2 for s in (-1, 1) for a, b in outline]
    fs = [list(range(n))[::-1], [n + k for k in range(n)]] + [[k, (k + 1) % n, n + (k + 1) % n, n + k] for k in range(n)]
    o.add(vs, fs, mat)


def box(o, mat, c, size, M=None, bev=0.0):
    bm = bmesh.new(); bmesh.ops.create_cube(bm, size=1.0); bmesh.ops.scale(bm, vec=V(size), verts=bm.verts)
    if bev > 0:
        try:
            bmesh.ops.bevel(bm, geom=list(bm.edges), offset=min(bev, min(size) * 0.45), offset_type="OFFSET",
                            profile_type="SUPERELLIPSE", segments=1, profile=0.5, affect="EDGES", clamp_overlap=True)
        except Exception as e: print("bevel", e)
    R = M if M is not None else Matrix()
    if isinstance(R, Euler): R = R.to_matrix().to_4x4()
    o.add_bm(bm, mat, Matrix.Translation(V(c)) @ R)


def beam(o, mat, a, b, w, d=None, up=Z, bev=0.03):
    """square-ish timber from a to b (w = width, d = depth)"""
    a, b = V(a), V(b); ax = (b - a); L = ax.length; ax.normalize()
    upv = V(up) if abs(ax.dot(V(up))) < 0.95 else X
    M = rot_from(ax, upv)   # local x along the beam
    box(o, mat, (a + b) / 2, (L, w, d or w), M, bev)


def loft(o, mat, rings, caps=True, smooth=False):
    m = len(rings[0]); vs = [V(p) for r in rings for p in r]; fs = []
    for i in range(len(rings) - 1):
        for j in range(m):
            j2 = (j + 1) % m; fs.append([i * m + j, i * m + j2, (i + 1) * m + j2, (i + 1) * m + j])
    if caps: fs += [list(range(m))[::-1], [(len(rings) - 1) * m + j for j in range(m)]]
    o.add(vs, fs, mat, smooth)


def rock(o, mat, c, size, seed, sink=0.35, sub=2):
    bm = bmesh.new(); bmesh.ops.create_icosphere(bm, subdivisions=sub, radius=1.0)
    for v in bm.verts:
        k = 0.78 + 0.4 * _hash(seed, v.co.x * 3.1, v.co.y * 2.7, v.co.z * 1.9)
        v.co = V((v.co.x * size[0] * k, v.co.y * size[1] * k, v.co.z * size[2] * k))
    M = Matrix.Translation(V(c) + Z * (size[2] * (1 - sink))) @ Matrix.Rotation(6.28 * _hash(seed, 9), 4, "Z")
    o.add_bm(bm, mat, M, smooth=False)


# ================================================================== materials (procedural, baked later)
class G:
    def __init__(s, name):
        m = bpy.data.materials.get(name)
        if m: bpy.data.materials.remove(m)
        m = bpy.data.materials.new(name); m.use_nodes = True; s.m = m; s.N = m.node_tree.nodes; s.L = m.node_tree.links
        s.bs = s.N["Principled BSDF"]; s.bs.name = "BSDF"
        tc = s.N.new("ShaderNodeTexCoord"); s.obj = tc.outputs["Object"]
        sp = s.N.new("ShaderNodeSeparateXYZ"); s.L.new(s.obj, sp.inputs[0]); s.x, s.y, s.z = sp.outputs[0], sp.outputs[1], sp.outputs[2]
        ge = s.N.new("ShaderNodeNewGeometry"); sn = s.N.new("ShaderNodeSeparateXYZ"); s.L.new(ge.outputs["Normal"], sn.inputs[0])
        s.nx, s.ny, s.nz = sn.outputs[0], sn.outputs[1], sn.outputs[2]

    def _in(s, sock, v):
        if isinstance(v, (int, float)): sock.default_value = v
        elif isinstance(v, str): sock.default_value = lin(v)
        elif isinstance(v, (list, tuple)): sock.default_value = v
        else: s.L.new(v, sock)

    def op(s, o, a, b=None, clamp=False):
        n = s.N.new("ShaderNodeMath"); n.operation = o; n.use_clamp = clamp; s._in(n.inputs[0], a)
        if b is not None: s._in(n.inputs[1], b)
        return n.outputs[0]

    def mr(s, v, a, b, c=0.0, d=1.0):
        n = s.N.new("ShaderNodeMapRange"); s._in(n.inputs["Value"], v)
        n.inputs["From Min"].default_value = a; n.inputs["From Max"].default_value = b
        n.inputs["To Min"].default_value = c; n.inputs["To Max"].default_value = d; return n.outputs[0]

    def mix(s, f, a, b, blend="MIX"):
        n = s.N.new("ShaderNodeMix"); n.data_type = "RGBA"; n.blend_type = blend; s._in(n.inputs[0], f)
        s._in(n.inputs[6], a); s._in(n.inputs[7], b); return n.outputs[2]

    def noise(s, scale, detail=4.0, vec=None, rough=0.55):
        n = s.N.new("ShaderNodeTexNoise"); n.inputs["Scale"].default_value = scale; n.inputs["Detail"].default_value = detail
        n.inputs["Roughness"].default_value = rough; s.L.new(vec or s.obj, n.inputs["Vector"]); return n

    def mapv(s, sc, vec=None):
        n = s.N.new("ShaderNodeMapping"); n.inputs["Scale"].default_value = sc; s.L.new(vec or s.obj, n.inputs["Vector"]); return n.outputs[0]

    def ramp(s, f, cols):
        n = s.N.new("ShaderNodeValToRGB"); s._in(n.inputs[0], f); el = n.color_ramp.elements
        for k, (pos, h) in enumerate(cols):
            e = el[k] if k < 2 else el.new(pos)
            e.position = pos; e.color = lin(h)
        return n.outputs[0]

    def done(s, col, rough, met=0.0, height=None, bump=0.3, dist=0.03, emf=None, ec="#000000", ek=6.0, coat=0.0):
        s._in(s.bs.inputs["Base Color"], col); s._in(s.bs.inputs["Roughness"], rough); s._in(s.bs.inputs["Metallic"], met)
        if coat: s.bs.inputs["Coat Weight"].default_value = coat; s.bs.inputs["Coat Roughness"].default_value = 0.08
        if height is not None:
            bp = s.N.new("ShaderNodeBump"); bp.inputs["Strength"].default_value = bump; bp.inputs["Distance"].default_value = dist
            s._in(bp.inputs["Height"], height); s.L.new(bp.outputs["Normal"], s.bs.inputs["Normal"])
        if emf is not None:
            e = s.N.new("ShaderNodeMath"); e.operation = "MULTIPLY"; e.use_clamp = True; e.name = "EMF"
            s._in(e.inputs[0], emf); e.inputs[1].default_value = 1.0
            s.bs.inputs["Emission Color"].default_value = lin(ec)
            s.L.new(s.op("MULTIPLY", e.outputs[0], ek), s.bs.inputs["Emission Strength"])
        else:
            s.bs.inputs["Emission Strength"].default_value = 0.0
        return s.m


def tracks(g, xs, w=0.14):
    """tyre grooves running along Y at object x positions (riding faces only)"""
    t = None
    for k, xt in enumerate(xs):
        d = g.op("ABSOLUTE", g.op("SUBTRACT", g.x, xt))
        wob = g.op("MULTIPLY", g.noise(0.35, 1.0).outputs["Fac"], 0.0)
        m = g.mr(g.op("ADD", d, wob), w * 0.35, w * (0.9 + 0.3 * (k % 2)), 1.0, 0.0)
        t = m if t is None else g.op("MAXIMUM", t, m)
    top = g.mr(g.nz, 0.4, 0.65)
    return g.op("MULTIPLY", t, top), top


TRACK_X = (-0.62, -0.38, 0.05, 0.31, 1.25, -1.45, 2.3)


def m_dirt(name, P):
    g = G(name); d0, d1, d2 = P["dirt"]
    big = g.noise(0.45, 6.0).outputs["Fac"]; fine = g.noise(9.0, 6.0).outputs["Fac"]; peb = g.noise(26.0, 2.0).outputs["Fac"]
    base = g.ramp(g.op("ADD", g.op("MULTIPLY", big, 0.8), g.op("MULTIPLY", fine, 0.35)), [(0.38, d0), (0.72, d1)])
    tr, top = tracks(g, TRACK_X)
    side = g.op("SUBTRACT", 1.0, top)
    streak = g.noise(1.0, 3.0, g.mapv((2.5, 2.5, 0.35))).outputs["Fac"]
    sidec = g.mix(g.mr(streak, 0.3, 0.7), d2, base)
    c = g.mix(g.op("MULTIPLY", side, 0.75), base, sidec)
    c = g.mix(g.op("MULTIPLY", tr, 0.85), c, P["dirt_tr"])                                    # compacted tyre lines
    c = g.mix(g.op("MULTIPLY", g.mr(peb, 0.66, 0.74), 0.5), c, P["pebble"])                    # pebbles
    foot = g.op("MULTIPLY", g.mr(g.z, 1.1, 0.15), g.mr(g.op("ADD", fine, g.op("MULTIPLY", g.mr(g.z, 1.1, 0.15), 0.4)), 0.55, 0.75))
    gr = g.op("MULTIPLY", foot, g.mr(side, 0.2, 0.6))
    c = g.mix(gr, c, g.mix(fine, P["grass"], P["grass2"]))
    h = g.op("SUBTRACT", g.op("ADD", g.op("MULTIPLY", fine, 0.6), g.op("MULTIPLY", g.mr(peb, 0.66, 0.74), 0.5)), g.op("MULTIPLY", tr, 0.9))
    rough = g.op("SUBTRACT", 0.93, g.op("MULTIPLY", tr, 0.18))
    emf = None
    if P.get("neon"):
        vr = g.N.new("ShaderNodeTexVoronoi"); vr.feature = "DISTANCE_TO_EDGE"; vr.inputs["Scale"].default_value = 0.85; g.L.new(g.obj, vr.inputs["Vector"])
        crack = g.mr(vr.outputs["Distance"], 0.035, 0.0)
        emf = g.op("MULTIPLY", crack, g.mr(side, 0.35, 0.7))
        c = g.mix(emf, c, P["neon2"])
    return g.done(c, rough, 0.0, h, 0.45 if not P.get("soft") else 0.25, 0.04, emf, P.get("neon2", "#000000"), 5.0)


def m_wood(name, P, c1, c2, dusty=0.0, grain_dir="X", rough=0.72, painted=False, track=False):
    g = G(name)
    sc = {"X": (0.6, 7.0, 7.0), "Y": (7.0, 0.6, 7.0), "Z": (7.0, 7.0, 0.6)}[grain_dir]
    wn = g.noise(1.0, 6.0, g.mapv(sc), 0.6).outputs["Fac"]
    rings = g.N.new("ShaderNodeTexWave"); rings.wave_type = "BANDS"; rings.bands_direction = grain_dir if grain_dir != "Z" else "Z"
    rings.inputs["Scale"].default_value = 1.4; rings.inputs["Distortion"].default_value = 5.0; rings.inputs["Detail"].default_value = 3
    g.L.new(g.mapv((1, 1, 1) if grain_dir != "X" else (0.25, 1, 1)), rings.inputs["Vector"])
    f = g.op("ADD", g.op("MULTIPLY", wn, 0.6), g.op("MULTIPLY", rings.outputs["Fac"], 0.4))
    c = g.ramp(f, [(0.3 if not painted else 0.55, c2), (0.75, c1)])
    blot = g.noise(1.6, 4.0).outputs["Fac"]
    c = g.mix(g.op("MULTIPLY", g.mr(blot, 0.45, 0.75), 0.35), c, P["wood_dark"])            # weathering
    if dusty:
        dn = g.noise(3.0, 5.0).outputs["Fac"]; top = g.mr(g.nz, 0.3, 0.7)
        c = g.mix(g.op("MULTIPLY", g.op("MULTIPLY", g.mr(dn, 0.4, 0.75), top), dusty), c, P["dirt"][1])
    if track:
        tr, _ = tracks(g, TRACK_X, 0.12); c = g.mix(g.op("MULTIPLY", tr, 0.55), c, P["dirt"][2])
    return g.done(c, rough, 0.0, f, 0.25, 0.02)


def m_metal(name, col, met, rough, wear=0.0, wear_col="#B9BEC7", emf_fn=None, ec=None, ek=6.0, stripes=None, coat=0.0):
    g = G(name); n = g.noise(6.0, 6.0).outputs["Fac"]
    c = col
    if stripes:  # stripes along Y (rail paint bands)
        wv = g.N.new("ShaderNodeTexWave"); wv.wave_type = "BANDS"; wv.bands_direction = "Y"; wv.wave_profile = "SAW"
        wv.inputs["Scale"].default_value = stripes[2]; wv.inputs["Distortion"].default_value = 0.0; g.L.new(g.obj, wv.inputs["Vector"])
        c = g.mix(g.mr(wv.outputs["Fac"], 0.49, 0.51), stripes[0], stripes[1])
    metv, rv = met, rough
    if wear:   # paint worn off on the top (grind line) -> bare steel
        w = g.op("MULTIPLY", g.mr(g.nz, 0.55, 0.9), g.mr(n, 0.35, 0.6)); w = g.op("MULTIPLY", w, wear)
        c = g.mix(w, c, wear_col); metv = g.op("ADD", g.op("MULTIPLY", w, 1.0 - met), met); rv = g.op("SUBTRACT", rough, g.op("MULTIPLY", w, rough - 0.3))
    grime = g.mr(g.z, 0.0, 0.8)
    c = g.mix(g.op("MULTIPLY", g.op("SUBTRACT", 1.0, grime), 0.35), c, "#3A2E24")
    emf = emf_fn(g) if emf_fn else None
    if emf is not None and ec: c = g.mix(emf, c, ec)
    return g.done(c, rv, metv, n, 0.08, 0.01, emf, ec or "#000000", ek, coat)


def m_flat(name, col, rough=0.6, met=0.0, noise=0.0, emit=0.0, ec=None, grad=None, fabric=False):
    g = G(name); c = col
    if grad:  # gradient along object X (banner)
        c = g.ramp(g.mr(g.x, grad[3], grad[4]), [(0.0, grad[0]), (0.55, grad[1]), (1.0, grad[2])])
    h = None
    if noise: h = g.noise(noise, 4.0).outputs["Fac"]
    if fabric:
        wv = g.N.new("ShaderNodeTexWave"); wv.inputs["Scale"].default_value = 60.0; g.L.new(g.obj, wv.inputs["Vector"]); h = wv.outputs["Fac"]
    emf = None
    if emit: emf = g.op("MULTIPLY", 1.0, emit)
    return g.done(c, rough, met, h, 0.15, 0.01, emf, ec or (col if isinstance(col, str) else "#FFFFFF"), 4.0)


def m_straw(name, c1, c2):
    g = G(name); n = g.noise(6.0, 10.0, g.mapv((2, 2, 30))).outputs["Fac"]
    c = g.ramp(n, [(0.3, c2), (0.75, c1)])
    return g.done(c, 0.9, 0.0, n, 0.6, 0.03)


def m_rubber(name, col, neon=None):
    g = G(name); n = g.noise(40.0, 3.0).outputs["Fac"]
    tread = g.N.new("ShaderNodeTexWave"); tread.wave_type = "RINGS"; tread.inputs["Scale"].default_value = 3.0; g.L.new(g.obj, tread.inputs["Vector"])
    h = g.op("ADD", g.op("MULTIPLY", n, 0.3), g.op("MULTIPLY", tread.outputs["Fac"], 0.7))
    dust = g.mr(g.z, 0.0, 0.6); c = g.mix(g.op("MULTIPLY", g.op("SUBTRACT", 1, dust), 0.4), col, "#5C4A3A")
    emf = None
    if neon:
        emf = g.mr(g.nz, 0.85, 0.95); c = g.mix(emf, c, neon)
    return g.done(c, 0.85, 0.0, h, 0.4, 0.02, emf, neon or "#000000", 4.0)


def m_rock(name, P):
    g = G(name); n = g.noise(2.0, 8.0).outputs["Fac"]; n2 = g.noise(12.0, 4.0).outputs["Fac"]
    c = g.ramp(g.op("ADD", g.op("MULTIPLY", n, 0.7), g.op("MULTIPLY", n2, 0.3)), [(0.35, P["rock"][1]), (0.7, P["rock"][0])])
    moss = g.op("MULTIPLY", g.mr(g.nz, 0.6, 0.9), g.mr(n2, 0.5, 0.7)); c = g.mix(moss, c, P["grass"])
    emf = None
    if P.get("neon"):
        vr = g.N.new("ShaderNodeTexVoronoi"); vr.feature = "DISTANCE_TO_EDGE"; vr.inputs["Scale"].default_value = 1.8; g.L.new(g.obj, vr.inputs["Vector"])
        emf = g.mr(vr.outputs["Distance"], 0.03, 0.0); c = g.mix(emf, c, P["neon"])
    return g.done(c, 0.88, 0.0, g.op("ADD", n, g.op("MULTIPLY", n2, 0.5)), 0.6, 0.05, emf, P.get("neon", "#000000"), 4.0)


STY = {
    "A": dict(title="A — реализм-премиум (стандарт)", dirt=("#7A5534", "#A4774C", "#5C3E25"), dirt_tr="#5E4029", pebble="#B79A78",
              grass="#5D7A35", grass2="#46602A", plank=("#A8774A", "#7A4F2B"), plank2=("#93653D", "#6B4426"), beam=("#7A5636", "#523822"),
              board=("#8A6440", "#5E4128"), wood_dark="#4A3220",
              steel=("#8E949C", 0.9, 0.45), edge=("#6A7079", 0.9, 0.38), coping=("#C9CDD4", 1.0, 0.28),
              railpipe=("#E4572E", 0.0, 0.42), paint="#E4572E", paint2="#0B1E3A", roof=("#56616E", 0.6, 0.5),
              rope="#2E2E2E", fabric=("#0B1E3A", "#0B1E3A", "#E4572E"), text="#FFFFFF", flags=["#E4572E", "#0B1E3A", "#EEF6F7", "#3FC1C9"],
              straw=("#D9B45A", "#A07A2E"), strap="#E4572E", rubber="#1C1C1F", rock=("#8C887F", "#5E5B55"), pole=("#2A2D34", 0.6, 0.35),
              brand="VELTRA DIRT TOUR", font="segoeuib.ttf"),
    "B": dict(title="B — сочный игровой (платный набор)", dirt=("#C8642C", "#E8894A", "#9A4A22"), dirt_tr="#A8501F", pebble="#F2B07A",
              grass="#5BC236", grass2="#3E9E2A", plank=("#F0B860", "#D08A3E"), plank2=("#E6A24C", "#C47A34"), beam=("#7B2FF7", "#5A1FC0"),
              board=("#FFD23F", "#E8B020"), wood_dark="#9A5A28", soft=True,
              steel=("#00B8F5", 0.3, 0.35), edge=("#FF2E88", 0.2, 0.35), coping=("#FF2E88", 0.3, 0.3),
              railpipe=("#FFD23F", 0.3, 0.35), rail_stripes=("#FFD23F", "#7B2FF7", 0.25), paint="#FF2E88", paint2="#7B2FF7",
              roof=("#00B8F5", 0.3, 0.4), rope="#1B1530", fabric=("#7B2FF7", "#7B2FF7", "#FF2E88"), text="#FFFFFF",
              flags=["#FF2E88", "#FFD23F", "#7BE01A", "#00B8F5", "#7B2FF7"], straw=("#F2CF5A", "#C89A38"), strap="#7B2FF7",
              rubber="#26262C", rock=("#9A948C", "#6E6862"), pole=("#F4F4F6", 0.2, 0.3), brand="RIDGEPOP JAM", font="impact.ttf"),
    "C": dict(title="C — фантазийный, светящиеся вставки (платный набор)", dirt=("#3A2A3A", "#5A4058", "#251A28"), dirt_tr="#2A1E2C", pebble="#7A6080",
              grass="#1F3A3A", grass2="#16302E", plank=("#3A2A26", "#241A18"), plank2=("#33241F", "#1E1514"), beam=("#2A1C20", "#1A1014"),
              board=("#2E2028", "#1C1218"), wood_dark="#120A0C", neon="#2EF9FF", neon2="#F72585",
              steel=("#F2C14E", 1.0, 0.25), edge="NEON", coping="NEON", railpipe=("#2A2238", 0.9, 0.2), paint="NEON2", paint2="#0B0716",
              roof=("#140C22", 0.7, 0.35), rope="#1A1424", fabric=("#0B0716", "#1A0B3A", "#2EF9FF"), text="NEON",
              flags=["#2EF9FF", "#F72585", "#F2C14E"], straw=("#B08A3A", "#6A4A1E"), strap="#F72585", rubber="#141018",
              rock=("#4A4258", "#2A2436"), pole=("#1A1424", 0.6, 0.3), brand="NOVAFORGE LEGENDS", font="bahnschrift.ttf"),
}
MAT = {}
SLOTS = ["dirt", "plank", "plank2", "beam", "board", "steel", "edge", "coping", "railpipe", "paint", "paint2", "roof", "rope",
         "fabric", "text", "f0", "f1", "f2", "f3", "f4", "straw", "strap", "rubber", "rock", "pole", "deck", "deck2"]


def make_mats(s):
    P = STY[s]; M = {}; nm = lambda k: f"{s}_{k}"
    M["dirt"] = m_dirt(nm("dirt"), P)
    M["plank"] = m_wood(nm("plank"), P, P["plank"][0], P["plank"][1], dusty=0.35, track=True)
    M["plank2"] = m_wood(nm("plank2"), P, P["plank2"][0], P["plank2"][1], dusty=0.35, track=True)
    M["deck"] = m_wood(nm("deck"), P, P["plank"][0], P["plank"][1], dusty=0.15)
    M["deck2"] = m_wood(nm("deck2"), P, P["plank2"][0], P["plank2"][1], dusty=0.15)
    M["beam"] = m_wood(nm("beam"), P, P["beam"][0], P["beam"][1], grain_dir="Z", rough=0.8, painted=(s == "B"))
    M["board"] = m_wood(nm("board"), P, P["board"][0], P["board"][1], grain_dir="Y", rough=0.78, painted=(s == "B"))
    neon = lambda g: g.op("ADD", 1.0, 0.0)
    for k in ("steel", "edge", "coping"):
        v = P[k]
        if v == "NEON": M[k] = m_metal(nm(k), "#0B0716", 0.6, 0.25, emf_fn=neon, ec=P["neon"], ek=7.0)
        else: M[k] = m_metal(nm(k), v[0], v[1], v[2], wear=(0.6 if k == "coping" and s == "A" else 0.0))
    rp = P["railpipe"]
    if s == "A": M["railpipe"] = m_metal(nm("railpipe"), rp[0], rp[1], rp[2], wear=1.0)
    elif s == "B": M["railpipe"] = m_metal(nm("railpipe"), rp[0], rp[1], rp[2], wear=0.5, wear_col="#FFF1B0", stripes=P["rail_stripes"])
    else: M["railpipe"] = m_metal(nm("railpipe"), rp[0], rp[1], rp[2], emf_fn=lambda g: g.mr(g.nz, -0.55, -0.8), ec=P["neon"], ek=7.0)
    if P["paint"] == "NEON2": M["paint"] = m_flat(nm("paint"), P["neon2"], 0.4, emit=1.0, ec=P["neon2"])
    else: M["paint"] = m_flat(nm("paint"), P["paint"], 0.45, noise=20)
    M["paint2"] = m_flat(nm("paint2"), P["paint2"], 0.5, noise=20)
    M["roof"] = m_metal(nm("roof"), P["roof"][0], P["roof"][1], P["roof"][2])
    M["rope"] = m_flat(nm("rope"), P["rope"], 0.8)
    fb = P["fabric"]; M["fabric"] = m_flat(nm("fabric"), fb[0], 0.65, grad=(fb[0], fb[1], fb[2], -4.0, 4.0), fabric=True)
    if P["text"] == "NEON": M["text"] = m_flat(nm("text"), P["neon"], 0.4, emit=1.0, ec=P["neon"])
    else: M["text"] = m_flat(nm("text"), P["text"], 0.4)
    for i in range(5):
        fc = P["flags"][i % len(P["flags"])]
        M[f"f{i}"] = m_flat(nm(f"f{i}"), fc, 0.6, fabric=True, emit=(0.35 if s == "C" else 0.0), ec=fc)
    M["straw"] = m_straw(nm("straw"), *P["straw"])
    M["strap"] = m_flat(nm("strap"), P["strap"], 0.55, emit=(0.6 if s == "C" else 0.0), ec=P["strap"])
    M["rubber"] = m_rubber(nm("rubber"), P["rubber"], neon=P.get("neon") if s == "C" else None)
    M["rock"] = m_rock(nm("rock"), P)
    M["pole"] = m_metal(nm("pole"), P["pole"][0], P["pole"][1], P["pole"][2])
    MAT[s] = M
    return M


# ================================================================== assets
def kicker_stations(H, theta, crest, back, N, y0=0.0):
    """== v1: concave circular transition tangent to the ground, steep lip, short flat crest, straight backside"""
    th = math.radians(theta); R = H / (1 - math.cos(th))
    st = [(y0 + R * math.sin(th * i / N), R * (1 - math.cos(th * i / N))) for i in range(N + 1)]
    yL = st[-1][0]
    st.append((yL + crest, H))
    st.append((yL + crest + 0.35, H - 0.12))
    st.append((yL + crest + 0.35 + (H - 0.12) / math.tan(math.radians(back)), 0.0))
    return st, N, yL


RAMPS = {"RampS": dict(H=4.0, theta=50, W=6.0, flare=0.55, crest=0.5, back=48, N=14),
         "RampM": dict(H=8.0, theta=55, W=8.0, flare=0.5, crest=0.6, back=52, N=18),
         "RampL": dict(H=14.0, theta=58, W=10.0, flare=0.45, crest=0.8, back=55, N=24)}
NCOL = 20      # collision arc segments (v1 used 6..12 -> faceted)
SKIRT = 1.0    # collision goes this far below ground


def col_kicker(c, st, W, fl, dy):
    """closed smooth collision: flat top (width W), flared sides, bottom at -SKIRT, apron in front + behind"""
    S = [(st[0][0] - 2.2, -0.2)] + st + [(st[-1][0] + 1.0, -0.2)]
    rings = []
    for y, z in S:
        f = fl * max(z, 0.0)
        rings.append([V((x, y + dy, zz)) for x, zz in ((-W / 2 - f, -SKIRT), (-W / 2, z), (W / 2, z), (W / 2 + f, -SKIRT))])
    loft(c, "col", rings)


def dirt_ring(k, y, z, W, fl, ex, planked, t, seed, apron=False):
    zf = max(z, 0.0); f = fl * zf
    J = lambda j, a: (_hash(k * 0.37 + seed, j) - 0.5) * a * min(1.0, zf / 1.5)
    top = (z - t) if planked else z
    c = 0.0 if planked else 0.32 * min(1.0, zf / 1.0)
    if planked: s2 = (-(ex + 0.02), max(0.0, top * 0.62)); s1 = (-(ex + f * 0.55) + J(1, 0.45), zf * 0.3)
    else: s2 = (-(ex + f * 0.22) + J(2, 0.25), zf * 0.8); s1 = (-(ex + f * 0.62) + J(1, 0.45), zf * 0.42)
    half = [(-(ex + f + 0.6), -0.4), (-(ex + f), 0.0), s1, s2, (-ex, top - c), (-ex + c * 0.8, top), (-W / 4, top)]
    pts = half + [(0.0, top)] + [(-x, zz) for x, zz in reversed(half)]
    if apron:   # buried lead-in: everything below ground
        pts = [(x, -0.3 if abs(x) <= W / 2 + 0.01 else -0.45) for x, _ in pts]
        pts[0] = (pts[0][0], -0.5); pts[-1] = (pts[-1][0], -0.5)
    return [V((x, y, zz)) for x, zz in pts]


def kicker_into(o, c, p, dy, seed=0.0, lipzone=0.62, rocks=True, name=""):
    H, W, fl = p["H"], p["W"], p["flare"]
    st, n_arc, yL = kicker_stations(H, p["theta"], p["crest"], p["back"], p["N"])
    t = 0.14; i0 = int(round(n_arc * lipzone)); ex = W / 2 + 0.12
    S = [(st[0][0] - 2.2, -0.3)] + st + [(st[-1][0] + 1.6, -0.3)]
    rings = []
    for k, (y, z) in enumerate(S):
        i = k - 1; ap = k == 0 or k == len(S) - 1
        rings.append(dirt_ring(k, y + dy, z, W, fl, ex, (i0 < i <= n_arc + 2) and not ap, t, seed, ap))
    loft(o, "dirt", rings, smooth=True)
    # lip planks (visual, flush with the ride surface)
    for i in range(i0, n_arc + 2):
        (y0, z0), (y1, z1) = st[i], st[i + 1]
        tv = V((0, y1 - y0, z1 - z0)); seg = tv.length; tv.normalize(); nrm = V((0, -tv.z, tv.y))
        mid = V((0, (y0 + y1) / 2 + dy, (z0 + z1) / 2))
        jit = (_hash(i, seed, 3) - 0.5) * 0.1
        box(o, "plank" if i % 2 else "plank2", mid - nrm * (t / 2) + X * jit, (2 * ex + 0.02 - abs(jit), seg * 0.95, t), rot_from(X, nrm), 0.02)
        for s in (-1, 1):   # edge strip on top of the side boards (steel angle / neon in C)
            box(o, "edge", mid - nrm * 0.05 + X * s * (ex + 0.07), (0.15, seg * 1.01, 0.1), rot_from(X, nrm))
    # side retaining boards (2 arc segments each) + posts + brackets
    for s in (-1, 1):
        for i in range(max(0, i0 - 1), n_arc + 2, 2):
            j = min(i + 2, n_arc + 2); (y0, z0), (y1, z1) = st[i], st[j]
            out = [(y0 + dy, z0 * 0.58 - 0.2), (y1 + dy, z1 * 0.58 - 0.2), (y1 + dy, z1 - 0.1), (y0 + dy, z0 - 0.1)]
            prism(o, "board" if (i // 2) % 2 else "beam", out, X * s * (ex + 0.06), Y, Z, 0.12)
        for i in (i0, n_arc + 1):
            y, z = st[i]
            box(o, "beam", V((s * (ex + 0.32), y + dy, (z * 0.45 + z + 0.12) / 2)), (0.36, 0.36, z * 0.55 + 0.12), None, 0.04)
            for zz in (z * 0.62, z * 0.86):
                box(o, "steel", V((s * (ex + 0.15), y + dy, zz)), (0.06, 0.5, 0.18))
        if rocks:
            for r in range(3):
                i = int(n_arc * (0.25 + 0.55 * _hash(r, s, seed, 5))); y, z = st[i]
                sz = 0.45 + 0.55 * _hash(r, s, seed, 6)
                rock(o, "rock", V((s * (ex + fl * z * 0.9 + 0.1), y + dy, -0.05)), (sz * 1.3, sz, sz * 0.75), r * 7 + s + seed)
    col_kicker(c, kicker_stations(H, p["theta"], p["crest"], p["back"], NCOL)[0], W, fl, dy)
    return st, n_arc, yL


def build_kicker(rid):
    p = RAMPS[rid]
    st, n_arc, yL = kicker_stations(p["H"], p["theta"], p["crest"], p["back"], p["N"])
    ymid = (st[0][0] + st[-1][0]) / 2
    o, c = Obj(), Obj()
    kicker_into(o, c, p, -ymid, seed={"RampS": 1, "RampM": 2, "RampL": 3}[rid])
    pts = {"Lip": (0, yL + p["crest"] / 2 - ymid, p["H"]), "Entry": (0, st[0][0] - ymid, 0)}
    info = dict(lip_height=p["H"], lip_angle=p["theta"], transition_radius=round(p["H"] / (1 - math.cos(math.radians(p["theta"]))), 2), ride_width=p["W"])
    return o, {rid + "_Col": c}, pts, info, {rid + "_Col": "PreciseConvexDecomposition"}


def build_step():
    Hk, Hl, gap, deck, Wk, Wl = 5.0, 9.0, 8.0, 10.0, 8.0, 10.0
    pk = dict(H=Hk, theta=42, W=Wk, flare=0.5, crest=0.5, back=45, N=12)
    st, n_arc, yL = kicker_stations(Hk, 42, 0.5, 45, 12)
    fr = Hl / math.tan(math.radians(70))
    y0 = yL + 0.5 + gap - fr
    sl = [(y0, 0.0), (y0 + fr - 0.25, Hl - 0.6), (y0 + fr, Hl - 0.12), (y0 + fr + 0.5, Hl),
          (y0 + fr + deck, Hl), (y0 + fr + deck + 0.6, Hl - 0.15)]
    sl.append((sl[-1][0] + (Hl - 0.15) / math.tan(math.radians(22)), 0.0))
    ymid = (st[0][0] + sl[-1][0]) / 2
    o, ck = Obj(), Obj()
    kicker_into(o, ck, pk, -ymid, seed=4, rocks=False)
    # landing mound: dirt recessed behind the timber wall on the front face
    rec = 0.14
    S = [(sl[0][0] - 0.5, -0.3)] + [(y + (rec if k < 2 else 0.0), z) for k, (y, z) in enumerate(sl)] + [(sl[-1][0] + 1.6, -0.3)]
    rings = []
    for k, (y, z) in enumerate(S):
        ap = k == 0 or k == len(S) - 1
        rings.append(dirt_ring(k + 40, y - ymid, z, Wl, 0.45, Wl / 2, False, 0.0, 5.0, ap))
    loft(o, "dirt", rings, smooth=True)
    # timber retaining wall on the 70 deg face
    (fy0, fz0), (fy1, fz1) = sl[0], sl[1]
    tv = V((0, fy1 - fy0, fz1 - fz0)); fl_len = tv.length; tv.normalize(); n = V((0, -tv.z, tv.y))
    nb = int(fl_len / 0.78)
    for b in range(nb):
        a = (b + 0.5) / nb; p = V((0, fy0 + (fy1 - fy0) * a - ymid, fz0 + (fz1 - fz0) * a))
        w = Wl + 2 * 0.45 * p.z * 0.85 + 0.3
        box(o, "board" if b % 2 else "beam", p + n * 0.07, (w, fl_len / nb * 0.94, 0.13), rot_from(X, n), 0.02)
    for xx in (-Wl / 2 + 0.3, -Wl / 6, Wl / 6, Wl / 2 - 0.3):
        a0 = V((xx, fy0 - ymid - 0.15, -0.3)); a1 = V((xx, fy1 - ymid, fz1 + 0.25))
        beam(o, "beam", a0 + n * 0.32, a1 + n * 0.32, 0.38, 0.3, up=n)
        box(o, "steel", a0.lerp(a1, 0.5) + n * 0.5, (0.3, 0.3, 0.06), rot_from(X, n))
    for s in (-1, 1):
        for r in range(2):
            sz = 0.6 + 0.5 * _hash(r, s, 8)
            rock(o, "rock", V((s * (Wl / 2 + 0.45 * Hl * 0.6 + 0.8), (sl[3][0] + sl[4][0]) / 2 - ymid + (r - 0.5) * 3.0, -0.05)), (sz * 1.3, sz, sz * 0.8), r * 5 + s + 40)
    cl = Obj()
    S2 = [(sl[0][0] - 0.3, -SKIRT)] + sl + [(sl[-1][0] + 1.0, -0.2)]
    rings = []
    for y, z in S2:
        f = 0.45 * max(z, 0.0)
        rings.append([V((x, y - ymid, zz)) for x, zz in ((-Wl / 2 - f, -SKIRT), (-Wl / 2, z), (Wl / 2, z), (Wl / 2 + f, -SKIRT))])
    loft(cl, "col", rings)
    pts = {"Lip": (0, yL + 0.25 - ymid, Hk), "Entry": (0, -ymid, 0), "Landing": (0, y0 + fr + 0.5 - ymid, Hl)}
    info = dict(lip_height=Hk, lip_angle=42, landing_height=Hl, gap=gap, deck=deck)
    return o, {"Step_ColKick": ck, "Step_ColLand": cl}, pts, info, {"Step_ColKick": "PreciseConvexDecomposition", "Step_ColLand": "Hull"}


def build_quarter(H=10.0, theta=80, W=16.0, deck=4.0):
    th = math.radians(theta); R = H / (1 - math.cos(th)); N = 24
    def arc(n):
        return [(R * math.sin(th * i / n), R * (1 - math.cos(th * i / n)), th * i / n) for i in range(n + 1)]
    A = arc(N); yL = A[-1][0]; ymid = (0 + yL + deck + 0.001) / 2; dy = -ymid
    o = Obj(); t = 0.12
    # ride skin: planks across the width, flush with the profile (chords)
    for i in range(N):
        (y0, z0, _), (y1, z1, _) = A[i], A[i + 1]
        tv = V((0, y1 - y0, z1 - z0)); seg = tv.length; tv.normalize(); nrm = V((0, -tv.z, tv.y))
        mid = V((0, (y0 + y1) / 2 + dy, (z0 + z1) / 2))
        box(o, "plank" if i % 2 else "plank2", mid - nrm * t / 2, (W, seg * 0.96, t), rot_from(X, nrm))
    for k in range(5):  # deck planks
        yy = yL + 0.35 + (deck - 0.35) * (k + 0.5) / 5
        box(o, "deck" if k % 2 else "deck2", V((0, yy + dy, H - t / 2)), (W, (deck - 0.35) / 5 * 0.95, t))
    ribs = (-W / 2 + 0.25, -W / 6, W / 6, W / 2 - 0.25)
    for xr in ribs:     # curved ribs under the skin
        rings = []
        for (y, z, a) in A:
            nv = V((0, -math.sin(a), math.cos(a))); p = V((0, y + dy, z))
            p0 = p - nv * t; p1 = p - nv * (t + 0.6)
            rings.append([p0 + X * (xr - 0.2), p0 + X * (xr + 0.2), p1 + X * (xr + 0.2), p1 + X * (xr - 0.2)])
        loft(o, "beam", rings)
        for i in (8, 12, 16, 20, 23):   # studs from the sill to the rib
            y, z, a = A[i]
            if z < 1.0: continue
            ztop = z - (t + 0.6) * math.cos(a)
            box(o, "beam", V((xr, y + dy, (ztop - 0.3) / 2)), (0.34, 0.34, ztop + 0.3))
        for yy in (yL + 0.2, yL + deck - 0.2):
            box(o, "beam", V((xr, yy + dy, (H - t - 0.3) / 2)), (0.4, 0.4, H - t + 0.3), None, 0.03)
        box(o, "beam", V((xr, yL + deck / 2 + dy, H - t - 0.2)), (0.36, deck, 0.4), None, 0.03)      # deck joist
        box(o, "beam", V((xr, (yL + deck) / 2 + dy, 0.0)), (0.4, yL + deck, 0.3), None, 0.03)         # sill
    yb = yL + deck - 0.2 + dy
    for a_, b_ in zip(ribs[:-1], ribs[1:]):   # X braces on the open back
        beam(o, "beam", (a_, yb + 0.25, 0.3), (b_, yb + 0.25, H - 1.0), 0.28, 0.2, up=Y)
        beam(o, "beam", (b_, yb + 0.5, 0.3), (a_, yb + 0.5, H - 1.0), 0.28, 0.2, up=Y)
    for xr in (ribs[0], ribs[-1]):            # side braces
        beam(o, "beam", (xr, A[10][0] + dy, 0.2), (xr, yL + dy, H * 0.72), 0.28, 0.22, up=X)
    # steel coping (== v1 position) + brackets
    sweep(o, "coping", [(-W / 2 - 0.1, yL + dy + 0.05, H - 0.1), (W / 2 + 0.1, yL + dy + 0.05, H - 0.1)], 0.26, 12)
    for xr in ribs: box(o, "steel", V((xr, yL + dy + 0.25, H - 0.35)), (0.5, 0.12, 0.4))
    # back rail on the deck
    yr = yL + deck - 0.15 + dy
    for xr in (-W / 2 + 0.3, -W / 6, W / 6, W / 2 - 0.3):
        box(o, "beam", V((xr, yr, H + 1.5)), (0.3, 0.3, 3.0), None, 0.03)
    box(o, "paint", V((0, yr, H + 3.0)), (W - 0.2, 0.32, 0.22), None, 0.04)
    box(o, "beam", V((0, yr, H + 1.6)), (W - 0.4, 0.2, 0.25), None, 0.03)
    c = Obj(); rings = []
    S = [(-2.0, -0.2, 0)] + arc(NCOL) + [(yL + deck, H, 0), (yL + deck + 0.001, -SKIRT, 0)]
    for y, z, _ in S:
        rings.append([V((x, y + dy, zz)) for x, zz in ((-W / 2, -SKIRT), (-W / 2, z), (W / 2, z), (W / 2, -SKIRT))])
    loft(c, "col", rings)
    pts = {"Lip": (0, yL + dy, H), "Entry": (0, dy, 0)}
    info = dict(lip_height=H, lip_angle=theta, transition_radius=round(R, 2), deck=deck, ride_width=W)
    return o, {"Quarter_Col": c}, pts, info, {"Quarter_Col": "PreciseConvexDecomposition"}


def build_rail(L=24.0, top=2.6, r=0.32):
    o = Obj(); zc = top - r
    sweep(o, "railpipe", [(0, -L / 2 + 0.05, zc), (0, -L / 6, zc), (0, L / 6, zc), (0, L / 2 - 0.05, zc)], r, 16)
    for s in (-1, 1):
        sweep(o, "steel", [(0, s * (L / 2 - 0.02), zc), (0, s * (L / 2 + 0.06), zc)], r * 1.08, 16)
    for y in (-L / 2 + 2.5, L / 2 - 2.5):
        box(o, "steel", V((0, y, (zc - 0.1) / 2)), (0.32, 0.32, zc - 0.1), None, 0.03)
        box(o, "steel", V((0, y, zc - r * 0.8)), (0.5, 0.6, 0.12), None, 0.02)
        box(o, "steel", V((0, y, 0.05)), (3.0, 0.55, 0.14), None, 0.04)
        for s in (-1, 1):
            beam(o, "steel", (s * 1.25, y, 0.1), (s * 0.12, y, zc - 0.7), 0.12, 0.12, up=Y, bev=0.0)
        torus(o, "steel", (0, y, zc), Y, r * 0.98, 0.04, 16, 4)
    c = Obj(); box(c, "col", (0, 0, top / 2), (2 * r, L, top))
    pts = {"RailStart": (0, -L / 2, top), "RailEnd": (0, L / 2, top)}
    return o, {"Rail_Col": c}, pts, dict(length=L, top=top, radius=r), {"Rail_Col": "Box"}


# ---------------- NorthShore (deck width 9 = blockout; deck TOP = origin plane; thickness 1.0)
NSW, NST = 9.0, 1.0


def ns_planks_straight(o, L, y0=0.0):
    n = max(2, int(round(L / 0.85))); d = L / n
    for k in range(n):
        jx = (_hash(k, 11) - 0.5) * 0.25
        box(o, "deck" if k % 2 else "deck2", V((jx, y0 + d * (k + 0.5), -0.15)), (NSW - abs(jx) * 0.5, d * 0.9, 0.3), None, 0.02)
    for xs in (-3.6, 0.0, 3.6):
        box(o, "beam", V((xs, y0 + L / 2, -0.3 - 0.35)), (0.45, L, 0.7), None, 0.03)
    for s in (-1, 1):  # edge fascia with bolts
        box(o, "board", V((s * (NSW / 2 + 0.06), y0 + L / 2, -0.55)), (0.12, L, 0.5), None, 0.0)


def build_ns_straight(L=16.0):
    o = Obj(); ns_planks_straight(o, L)
    c = Obj(); box(c, "col", (0, L / 2, -NST / 2), (NSW, L, NST))
    return o, {"NS_Straight_Col": c}, {"Start": (0, 0, 0), "End": (0, L, 0)}, dict(length=L, width=NSW, thickness=NST), {"NS_Straight_Col": "Box"}


def build_ns_drop(L=8.0):
    o = Obj(); ns_planks_straight(o, L)
    sweep(o, "beam", [(-NSW / 2, L + 0.02, -0.3), (NSW / 2, L + 0.02, -0.3)], 0.3, 10)          # rounded nose log (top = 0)
    for k in range(5):   # hazard stripes on the end bearer
        box(o, "paint" if k % 2 == 0 else "paint2", V((-NSW / 2 + NSW * (k + 0.5) / 5, L + 0.05, -0.8)), (NSW / 5, 0.12, 0.35))
    c = Obj(); box(c, "col", (0, (L + 0.3) / 2, -NST / 2), (NSW, L + 0.3, NST))
    return o, {"NS_Drop_Col": c}, {"Start": (0, 0, 0), "DropEdge": (0, L + 0.3, 0)}, dict(length=L + 0.3, width=NSW), {"NS_Drop_Col": "Box"}


def build_ns_turn(side=1, Rc=20.0, ang=30.0):
    """side=+1: turns right (+X), -1: left. Centre of curvature at (side*Rc, 0)."""
    o = Obj(); a1 = math.radians(ang); cx = side * Rc
    def P(r, a, z):   # r = radius from centre, a = angle travelled
        return V((cx - side * r * math.cos(a), r * math.sin(a), z))
    n = int(round(Rc * a1 / 0.85))
    for k in range(n):
        aa, bb = a1 * k / n + 0.006, a1 * (k + 1) / n - 0.006
        r0, r1 = Rc - NSW / 2, Rc + NSW / 2
        vs = [P(r0, aa, -0.3), P(r1, aa, -0.3), P(r1, bb, -0.3), P(r0, bb, -0.3), P(r0, aa, 0), P(r1, aa, 0), P(r1, bb, 0), P(r0, bb, 0)]
        o.add(vs, [[0, 3, 2, 1], [4, 5, 6, 7], [0, 1, 5, 4], [1, 2, 6, 5], [2, 3, 7, 6], [3, 0, 4, 7]], "deck" if k % 2 else "deck2")
    for off in (-3.6, 0.0, 3.6):
        rings = []
        for k in range(9):
            a = a1 * k / 8; r = Rc + off
            rings.append([P(r - 0.22, a, -0.3), P(r + 0.22, a, -0.3), P(r + 0.22, a, -1.0), P(r - 0.22, a, -1.0)])
        loft(o, "beam", rings)
    for rr in (Rc - NSW / 2 - 0.06, Rc + NSW / 2 + 0.06):
        rings = [[P(rr - 0.06, a1 * k / 8, -0.3), P(rr + 0.06, a1 * k / 8, -0.3), P(rr + 0.06, a1 * k / 8, -0.8), P(rr - 0.06, a1 * k / 8, -0.8)] for k in range(9)]
        loft(o, "board", rings)
    c = Obj(); rings = []
    for k in range(13):
        a = a1 * k / 12
        rings.append([P(Rc - NSW / 2, a, -NST), P(Rc + NSW / 2, a, -NST), P(Rc + NSW / 2, a, 0), P(Rc - NSW / 2, a, 0)])
    loft(c, "col", rings)
    nm = "NS_TurnR" if side > 0 else "NS_TurnL"
    end = P(Rc, a1, 0)
    return o, {nm + "_Col": c}, {"Start": (0, 0, 0), "End": tuple(end)}, dict(angle_deg=ang * side, radius=Rc, end_yaw_deg=-side * ang, width=NSW), {nm + "_Col": "PreciseConvexDecomposition"}


def build_ns_support(h):
    o = Obj(); top = h - NST
    for s in (-1, 1):
        box(o, "beam", V((s * 3.8, 0, (top - 1.0) / 2)), (0.5, 0.5, top + 1.0), None, 0.04)
        rock(o, "rock", V((s * 3.8, 0, -0.1)), (0.75, 0.7, 0.35), 50 + s + h, 0.4)
    box(o, "beam", V((0, 0, top - 0.3)), (NSW + 0.4, 0.6, 0.6), None, 0.04)
    if h >= 6: box(o, "beam", V((0, 0.28, top * 0.35)), (8.2, 0.25, 0.4), None, 0.03)
    if h >= 6:
        beam(o, "beam", (-3.6, -0.32, 0.4), (3.6, -0.32, top - 0.7), 0.3, 0.22, up=Y)
        beam(o, "beam", (3.6, 0.32, 0.4), (-3.6, 0.32, top - 0.7), 0.3, 0.22, up=Y)
    else:
        for s in (-1, 1): beam(o, "beam", (s * 3.6, -0.32, 0.3), (s * 1.6, -0.32, top - 0.62), 0.28, 0.2, up=Y)
    for s in (-1, 1): box(o, "steel", V((s * 3.8, -0.27, top - 0.3)), (0.4, 0.04, 0.4))
    c = Obj(); box(c, "col", (0, 0, (top - SKIRT) / 2), (8.1, 0.6, top + SKIRT))
    nm = f"NS_Support{int(h)}"
    return o, {nm + "_Col": c}, {"DeckTop": (0, 0, h), "Top": (0, 0, top)}, dict(deck_top=h, top=top), {nm + "_Col": "Box"}


# ---------------- StartTower
def build_tower(Ht=16.0, Wd=14.0, Dd=14.0, Wr=10.0, rc=3.0, alpha=34.0, Rt=16.0):
    al = math.radians(alpha)
    prof = [(rc * math.sin(al * k / 4), Ht - rc * (1 - math.cos(al * k / 4))) for k in range(5)]
    P1 = prof[-1]; z2 = Rt * (1 - math.cos(al)); dyl = (P1[1] - z2) / math.tan(al); y2 = P1[0] + dyl; yE = y2 + Rt * math.sin(al)
    ns = int(dyl / 0.95)
    prof += [(P1[0] + dyl * k / ns, P1[1] - (P1[1] - z2) * k / ns) for k in range(1, ns + 1)]
    prof += [(yE - Rt * math.sin(al * (1 - k / 10)), Rt * (1 - math.cos(al * (1 - k / 10)))) for k in range(1, 11)]
    o = Obj(); t = 0.18
    for i in range(len(prof) - 1):    # roll-in planks
        (y0, z0), (y1, z1) = prof[i], prof[i + 1]
        tv = V((0, y1 - y0, z1 - z0)); seg = tv.length; tv.normalize(); nrm = V((0, -tv.z, tv.y))
        box(o, "plank" if i % 2 else "plank2", V((0, (y0 + y1) / 2, (z0 + z1) / 2)) - nrm * t / 2, (Wr, seg * 0.95, t), rot_from(X, nrm))
    for s in (-1, 1):                  # roll-in stringers (under the edges)
        for i in range(len(prof) - 1):
            (y0, z0), (y1, z1) = prof[i], prof[i + 1]
            tv = V((0, y1 - y0, z1 - z0)); seg = tv.length; tv.normalize(); nrm = V((0, -tv.z, tv.y))
            box(o, "board", V((s * (Wr / 2 + 0.07), (y0 + y1) / 2, (z0 + z1) / 2)) - nrm * 0.45, (0.14, seg * 1.02, 0.7), rot_from(X, nrm))
    for yb in (3.0, 8.0, 13.0, 18.0):  # bents under the roll-in
        zs = None
        for i in range(len(prof) - 1):
            if prof[i][0] <= yb <= prof[i + 1][0]:
                a = (yb - prof[i][0]) / (prof[i + 1][0] - prof[i][0]); zs = prof[i][1] + (prof[i + 1][1] - prof[i][1]) * a
        if zs is None or zs < 2.0: continue
        zt = zs - 0.9
        for s in (-1, 1): box(o, "beam", V((s * (Wr / 2 - 0.4), yb, (zt - 1) / 2)), (0.45, 0.45, zt + 1), None, 0.04)
        box(o, "beam", V((0, yb, zt - 0.2)), (Wr, 0.45, 0.4), None, 0.03)
        beam(o, "beam", (-(Wr / 2 - 0.4), yb + 0.3, 0.3), ((Wr / 2 - 0.4), yb + 0.3, zt - 0.6), 0.26, 0.2, up=Y)
    # platform deck (y in [-Dd, 0]) + joists
    n = int(Dd / 0.8)
    for k in range(n):
        box(o, "deck" if k % 2 else "deck2", V((0, -Dd + Dd * (k + 0.5) / n, Ht - t / 2)), (Wd, Dd / n * 0.93, t), None, 0.02)
    for xs in (-Wd / 2 + 0.3, -Wd / 6, Wd / 6, Wd / 2 - 0.3):
        box(o, "beam", V((xs, -Dd / 2, Ht - t - 0.35)), (0.4, Dd, 0.7), None, 0.03)
    # tower posts, ring beams, X bracing
    cs = [(sx * (Wd / 2 - 0.4), yy) for sx in (-1, 1) for yy in (-Dd + 0.4, -0.4)]
    for (px, py) in cs: box(o, "beam", V((px, py, (Ht + 8.5 - 1) / 2)), (0.7, 0.7, Ht + 8.5 + 1), None, 0.05)
    for zz in (Ht * 0.5, Ht - 1.1):
        for s in (-1, 1):
            box(o, "beam", V((s * (Wd / 2 - 0.4), -Dd / 2, zz)), (0.45, Dd - 0.7, 0.5), None, 0.03)
            box(o, "beam", V((0, -Dd + 0.4 if s < 0 else -0.4, zz)), (Wd - 0.7, 0.45, 0.5), None, 0.03)
    for lo, hi in ((0.3, Ht * 0.5 - 0.3), (Ht * 0.5 + 0.3, Ht - 1.4)):
        for s in (-1, 1):
            xx = s * (Wd / 2 - 0.05)
            beam(o, "beam", (xx, -Dd + 0.8, lo), (xx, -0.8, hi), 0.3, 0.22, up=X)
            beam(o, "beam", (xx, -0.8, lo), (xx, -Dd + 0.8, hi), 0.3, 0.22, up=X)
        yy = -Dd + 0.05
        beam(o, "beam", (-Wd / 2 + 0.8, yy, lo), (Wd / 2 - 0.8, yy, hi), 0.3, 0.22, up=Y)
        beam(o, "beam", (Wd / 2 - 0.8, yy, lo), (-Wd / 2 + 0.8, yy, hi), 0.3, 0.22, up=Y)
    for (px, py) in cs: box(o, "rock", V((px, py, 0.1)), (1.3, 1.3, 0.5), None, 0.15)    # stone footings
    # railing (back + sides), opening at the front for the roll-in
    def rail(a, b):
        a, b = V(a), V(b); L = (b - a).length; k = max(1, int(L / 3.4))
        for q in range(k + 1):
            p = a.lerp(b, q / k); box(o, "beam", p + Z * (Ht + 1.6), (0.28, 0.28, 3.2), None, 0.03)
        beam(o, "paint", a + Z * (Ht + 3.25), b + Z * (Ht + 3.25), 0.3, 0.22, bev=0.04)
        beam(o, "beam", a + Z * (Ht + 1.7), b + Z * (Ht + 1.7), 0.2, 0.25)
    rail((-Wd / 2 + 0.4, -Dd + 0.4, 0), (Wd / 2 - 0.4, -Dd + 0.4, 0))
    for s in (-1, 1): rail((s * (Wd / 2 - 0.4), -Dd + 0.4, 0), (s * (Wd / 2 - 0.4), -0.4, 0))
    # gable roof (ridge along Y), fascia stripes, pennants
    zr = Ht + 8.5; ridge = 3.0
    for s in (-1, 1):
        a = V((s * (Wd / 2 + 0.8), 0, zr)); b = V((0, 0, zr + ridge)); d = (b - a); L = d.length; d.normalize()
        nrm = d.cross(Y) * (-s)
        if nrm.z < 0: nrm = -nrm
        box(o, "roof", (a + b) / 2 + V((0, -Dd / 2, 0)), (L, Dd + 1.6, 0.2), rot_from(d, nrm))
    for yy in (0.8, -Dd - 0.8):
        prism(o, "paint2", [(-(Wd / 2 + 0.8), zr - 0.05), (Wd / 2 + 0.8, zr - 0.05), (0, zr + ridge - 0.05)], V((0, yy, 0)), X, Z, 0.15)
        for k in range(6):
            box(o, "paint" if k % 2 == 0 else "paint2", V((-(Wd / 2 + 0.8) + (Wd + 1.6) * (k + 0.5) / 6, yy - 0.12 * (1 if yy > 0 else -1), zr - 0.45)), ((Wd + 1.6) / 6, 0.12, 0.8))
    for yy in (0.8, -Dd - 0.8):
        sweep(o, "pole", [(0, yy, zr + ridge - 0.1), (0, yy, zr + ridge + 3.0)], 0.07, 8)
        prism(o, "f0" if yy > 0 else "f1", [(0, 0), (1.6, -0.45), (0, -0.9)], V((0.05, yy, zr + ridge + 2.95)), X, Z, 0.04)
    # back ladder
    for s in (-1, 1): box(o, "beam", V((s * 0.8, -Dd - 0.2, (Ht + 3) / 2 - 0.5)), (0.22, 0.22, Ht + 3), None, 0.02)
    for k in range(int(Ht / 1.1)):
        box(o, "steel", V((0, -Dd - 0.2, 0.8 + k * 1.1)), (1.6, 0.12, 0.12))
    # collision: deck block + smooth roll-in + rails
    cd = Obj(); box(cd, "col", (0, -Dd / 2, (Ht - SKIRT) / 2), (Wd, Dd, Ht + SKIRT))
    cr = Obj(); rings = []
    for y, z in [(-0.001, -SKIRT)] + prof + [(yE + 1.2, -0.2)]:
        rings.append([V((x, y, zz)) for x, zz in ((-Wr / 2, -SKIRT), (-Wr / 2, z), (Wr / 2, z), (Wr / 2, -SKIRT))])
    loft(cr, "col", rings)
    crl = Obj()
    box(crl, "col", (0, -Dd + 0.4, Ht + 1.7), (Wd - 0.6, 0.4, 3.4))
    for s in (-1, 1): box(crl, "col", (s * (Wd / 2 - 0.4), -Dd / 2, Ht + 1.7), (0.4, Dd - 0.6, 3.4))
    pts = {"DropIn": (0, 0, Ht), "Deck": (0, -Dd / 2, Ht), "Exit": (0, yE, 0)}
    info = dict(deck_height=Ht, deck=[Wd, Dd], rollin_width=Wr, rollin_angle=alpha, rollin_length=round(yE, 2))
    return o, {"StartTower_ColDeck": cd, "StartTower_ColRoll": cr, "StartTower_ColRail": crl}, pts, info, \
        {"StartTower_ColDeck": "Box", "StartTower_ColRoll": "PreciseConvexDecomposition", "StartTower_ColRail": "PreciseConvexDecomposition (3 boxes) or CanCollide=false"}


# ---------------- props (no collision: decor must not catch riders)
def text_obj(o, txt, font, size, place, maxw):
    cu = bpy.data.curves.new("tx", "FONT"); cu.body = txt; cu.size = size; cu.align_x = "CENTER"; cu.align_y = "CENTER"; cu.resolution_u = 2
    fp = os.path.join(FONTS, font)
    if os.path.exists(fp): cu.font = bpy.data.fonts.load(fp, check_existing=True)
    tob = bpy.data.objects.new("tx_tmp", cu); bpy.context.scene.collection.objects.link(tob)
    dg = bpy.context.evaluated_depsgraph_get(); me0 = bpy.data.meshes.new_from_object(tob.evaluated_get(dg))
    xs = [v.co.x for v in me0.vertices]; f = 1.0
    if xs and max(xs) - min(xs) > maxw: f = maxw / (max(xs) - min(xs))
    o.add([place(v.co.x * f, v.co.y * f) for v in me0.vertices], [list(p.vertices) for p in me0.polygons], "text")
    bpy.data.objects.remove(tob); bpy.data.curves.remove(cu); bpy.data.meshes.remove(me0)


def build_banner(style):
    P = STY[style]; o = Obj(); bw, bh, hp = 8.0, 1.9, 4.4
    for s in (-1, 1):
        sweep(o, "pole", [(s * bw / 2, 0, -0.5), (s * bw / 2, 0, hp)], 0.1, 10)
        sweep(o, "pole", [(s * bw / 2, 0, hp), (s * bw / 2, 0, hp + 0.12)], 0.14, 10)
        box(o, "steel", V((s * bw / 2, 0, 0.03)), (0.6, 0.6, 0.06))
        sweep(o, "rope", [(s * bw / 2, 0, hp - 0.2), (s * (bw / 2 + 0.2), -1.6, 0.0)], 0.025, 4)
        sweep(o, "rope", [(s * bw / 2, 0, hp - 0.2), (s * (bw / 2 + 0.2), 1.6, 0.0)], 0.025, 4)
    zc = hp - 0.15 - bh / 2
    box(o, "fabric", V((0, 0, zc)), (bw - 0.16, 0.06, bh))
    box(o, "paint", V((0, 0, zc + bh / 2 + 0.06)), (bw - 0.1, 0.1, 0.14))
    box(o, "paint", V((0, 0, zc - bh / 2 - 0.06)), (bw - 0.1, 0.1, 0.14))
    for sy in (-1, 1):
        tdir = X * (-sy)
        text_obj(o, P["brand"], P["font"], bh * 0.46, lambda x, y, sy=sy, tdir=tdir: V((0, sy * 0.034, zc)) + tdir * x + Z * y, bw - 1.0)
    return o, {}, {}, dict(size=[bw, hp]), {}


def build_bunting(L=12.0, hp=5.0):
    o = Obj(); A_, B_ = V((-L / 2, 0, 0)), V((L / 2, 0, 0))
    for p in (A_, B_):
        sweep(o, "pole", [p - Z * 0.5, p + Z * hp], 0.08, 8)
        sweep(o, "rope", [p + Z * (hp - 0.15), p + Z * 0.0 + (p.normalized() * 1.4)], 0.02, 4)
    rope = [A_.lerp(B_, k / 16) + Z * (hp - 0.15 - 0.9 * math.sin(math.pi * k / 16)) for k in range(17)]
    sweep(o, "rope", rope, 0.03, 5)
    nf = 15
    for i in range(nf):
        t = (i + 0.5) / nf; a = A_.lerp(B_, t) + Z * (hp - 0.2 - 0.9 * math.sin(math.pi * t)); fw = 0.32
        prism(o, f"f{i % 4}", [(-fw, 0), (fw, 0), (0.05 * math.sin(i), -0.75)], a, X, Z, 0.03)
    return o, {}, {}, dict(length=L, height=hp), {}


def bale(o, c, r=0.0, s=1.0):
    M = Matrix.Rotation(r, 4, "Z"); sz = V((2.4, 1.25, 1.1)) * s
    box(o, "straw", V(c) + Z * sz.z / 2, sz, M, bev=0.2 * s)
    for dx in (-0.6, 0.6):
        box(o, "strap", V(c) + Z * sz.z / 2 + (M @ V((dx * s, 0, 0, 0))).to_3d(), (0.07, sz.y + 0.03, sz.z + 0.03), M)


def build_hay():
    o = Obj()
    bale(o, (-1.25, 0, 0), 0.04); bale(o, (1.25, 0.1, 0), -0.05); bale(o, (0.05, 0.0, 1.1), 0.08)
    return o, {}, {}, dict(), {}


def build_tires():
    o = Obj(); R, r = 0.82, 0.32
    for i in range(3):
        torus(o, "rubber", (0.06 * _hash(i, 3), 0.06 * _hash(i, 4), r + 2 * r * 0.95 * i), Z, R, r, 22, 7)
    torus(o, "rubber", (1.9, 0.6, R + r), V((0.2, 1, 0.05)), R, r, 22, 7)     # one leaning against the stack
    return o, {}, {}, dict(), {}


def build_rocks():
    o = Obj()
    rock(o, "rock", (0, 0, 0), (1.6, 1.3, 1.1), 71, 0.25, 3)
    rock(o, "rock", (1.9, 0.7, 0), (0.95, 0.85, 0.7), 72, 0.25, 3)
    rock(o, "rock", (-1.3, 1.2, 0), (0.6, 0.55, 0.45), 73, 0.25, 2)
    return o, {}, {}, dict(), {}


ASSETS = {  # id -> (builder, group, per_style_geometry, bake_lift)
    "RampS": (lambda s: build_kicker("RampS"), "ramp", False, 0.0),
    "RampM": (lambda s: build_kicker("RampM"), "ramp", False, 0.0),
    "RampL": (lambda s: build_kicker("RampL"), "ramp", False, 0.0),
    "Quarter": (lambda s: build_quarter(), "ramp", False, 0.0),
    "Step": (lambda s: build_step(), "ramp", False, 0.0),
    "Rail": (lambda s: build_rail(), "ramp", False, 0.0),
    "NS_Straight": (lambda s: build_ns_straight(), "northshore", False, 7.0),
    "NS_TurnL": (lambda s: build_ns_turn(-1), "northshore", False, 7.0),
    "NS_TurnR": (lambda s: build_ns_turn(1), "northshore", False, 7.0),
    "NS_Drop": (lambda s: build_ns_drop(), "northshore", False, 7.0),
    "NS_Support4": (lambda s: build_ns_support(4.0), "northshore", False, 0.0),
    "NS_Support7": (lambda s: build_ns_support(7.0), "northshore", False, 0.0),
    "NS_Support10": (lambda s: build_ns_support(10.0), "northshore", False, 0.0),
    "StartTower": (lambda s: build_tower(), "ramp", False, 0.0),
    "Banner": (build_banner, "prop", True, 0.0),
    "Bunting": (lambda s: build_bunting(), "prop", False, 0.0),
    "HayBales": (lambda s: build_hay(), "prop", False, 0.0),
    "TireStack": (lambda s: build_tires(), "prop", False, 0.0),
    "Rocks": (lambda s: build_rocks(), "prop", False, 0.0),
}
TAGS = {"RampS": "Ramp (Size=S)", "RampM": "Ramp (Size=M)", "RampL": "Ramp (Size=L)", "Quarter": "Quarter", "Step": "Step",
        "Rail": "Rail", "StartTower": "DropIn (roll-in surface)", "NS_Straight": "Step (Kind=NorthShore)", "NS_TurnL": "Step (Kind=NorthShore)",
        "NS_TurnR": "Step (Kind=NorthShore)", "NS_Drop": "Step (Kind=NorthShore)"}


# ================================================================== scene objects
def coll(name, parent=None):
    c = bpy.data.collections.get(name) or bpy.data.collections.new(name)
    par = parent or bpy.context.scene.collection
    if c.name not in [x.name for x in par.children]: par.children.link(c)
    return c


def mesh_from(o, name, col, slot_order=None, smooth_angle=40, cull=False):
    if cull:   # drop faces that are completely buried (bottoms of skirts / aprons): no UV space wasted on them
        keep = [i for i, f in enumerate(o.f) if max(o.v[j].z for j in f) > -0.2]
        o2 = Obj(); o2.v = o.v; o2.f = [o.f[i] for i in keep]; o2.m = [o.m[i] for i in keep]; o2.sm = [o.sm[i] for i in keep]; o = o2
    me = bpy.data.meshes.new(name); me.from_pydata([tuple(v) for v in o.v], [], o.f)
    keys = []
    for k in o.m:
        if k not in keys: keys.append(k)
    for k in keys:
        me.materials.append(None)
    for pl in me.polygons:
        pl.material_index = keys.index(o.m[pl.index]); pl.use_smooth = o.sm[pl.index]
    bm = bmesh.new(); bm.from_mesh(me); bmesh.ops.remove_doubles(bm, verts=bm.verts, dist=0.0005)
    bmesh.ops.delete(bm, geom=[v for v in bm.verts if not v.link_faces], context="VERTS")
    bmesh.ops.recalc_face_normals(bm, faces=bm.faces); bm.to_mesh(me); bm.free()
    try: me.set_sharp_from_angle(angle=math.radians(smooth_angle))
    except Exception: pass
    me.validate(); me.update()
    ob = bpy.data.objects.new(name, me); col.objects.link(ob); ob["slots"] = json.dumps(keys)
    return ob


def tris(ob): return sum(len(p.vertices) - 2 for p in ob.data.polygons)


def rb(v): return [round(v[0], 3), round(v[2], 3), round(-v[1], 3)]


def _ovr(ob):
    win = bpy.context.window_manager.windows[0]; scr = win.screen
    area = next((a for a in scr.areas if a.type == "VIEW_3D"), scr.areas[0])
    reg = next((r for r in area.regions if r.type == "WINDOW"), area.regions[-1])
    return dict(window=win, screen=scr, area=area, region=reg, scene=bpy.context.scene, view_layer=bpy.context.view_layer,
                active_object=ob, object=ob, selected_objects=[ob], selected_editable_objects=[ob])


def uv_unwrap(ob):
    for o2 in bpy.context.view_layer.objects: o2.select_set(False)
    bpy.context.view_layer.objects.active = ob; ob.select_set(True)
    with bpy.context.temp_override(**_ovr(ob)):
        bpy.ops.object.mode_set(mode="EDIT"); bpy.ops.mesh.select_all(action="SELECT")
        bpy.ops.uv.smart_project(angle_limit=math.radians(55), island_margin=0.006, area_weight=0.0, correct_aspect=True, scale_to_bounds=False)
        try: bpy.ops.uv.pack_islands(margin=0.006, rotate=True, shape_method="CONCAVE")
        except Exception as e: print("pack", e)
        bpy.ops.object.mode_set(mode="OBJECT")
    ob.select_set(False)


def set_style(ob, s):
    keys = json.loads(ob["slots"])
    for i, k in enumerate(keys): ob.data.materials[i] = MAT[s][k]


def reset():
    bpy.ops.wm.read_homefile(use_empty=True); STATS.clear(); MAT.clear()


def build_all(ids=None):
    src = coll("SRC")
    for s in ("A", "B", "C"): make_mats(s)
    for n, aid in enumerate(ids or ASSETS):
        fn, group, per_style, lift = ASSETS[aid]
        for s in (("A", "B", "C") if per_style else ("A",)):
            o, cols, pts, info, colfid = fn(s)
            nm = f"{aid}_Mesh" + (f"_{s}" if per_style else "")
            ob = mesh_from(o, nm, src, cull=(lift == 0.0)); ob.location = (n * 150.0 + (0 if s == "A" else (40 if s == "B" else 80)), 0, lift)
            ob["aid"] = aid; ob["style"] = s if per_style else "*"
            uv_unwrap(ob); set_style(ob, s if per_style else "A")
            for cn, co in cols.items():
                c = mesh_from(co, cn, src); c.location = ob.location; c.display_type = "WIRE"; c.hide_render = True
                c["aid"] = aid; c["col"] = 1
                for i in range(len(c.data.materials)): c.data.materials[i] = None
            if s == "A" or not per_style:
                vs = [v.co for v in ob.data.vertices]
                mn = V((min(v.x for v in vs), min(v.y for v in vs), min(v.z for v in vs)))
                mx = V((max(v.x for v in vs), max(v.y for v in vs), max(v.z for v in vs)))
                STATS[aid] = dict(group=group, tag=TAGS.get(aid, "— (decor)"),
                                  tris={nm.replace("_A", ""): tris(ob), **{cn: tris(bpy.data.objects[cn]) for cn in cols}},
                                  bbox_roblox_min=rb(mn), bbox_roblox_max=rb(mx),
                                  size_studs_XYZ_roblox=[round(mx.x - mn.x, 2), round(mx.z - mn.z, 2), round(mx.y - mn.y, 2)],
                                  points_roblox={k: rb(v) for k, v in pts.items()}, info=info,
                                  collision={k: v for k, v in colfid.items()}, per_style_mesh=per_style)
    os.makedirs(OUT, exist_ok=True)
    with open(os.path.join(OUT, "_stats_build.json"), "w", encoding="utf-8") as f: json.dump(STATS, f, indent=1, ensure_ascii=False)
    return {k: v["tris"] for k, v in STATS.items()}


def save_src():
    os.makedirs(OUT, exist_ok=True)
    bpy.ops.wm.save_as_mainfile(filepath=os.path.join(OUT, "ramps_v2_src.blend"))


# ================================================================== baking
def ensure_mats():
    for s in "ABC":
        if not bpy.data.materials.get(f"{s}_dirt"): make_mats(s)
        MAT[s] = {k: bpy.data.materials.get(f"{s}_{k}") for k in SLOTS}


def _bake_setup(samples=4):
    ensure_mats()
    for lc in bpy.context.view_layer.layer_collection.children:
        lc.exclude = lc.name != "SRC"
    sc = bpy.context.scene; sc.render.engine = "CYCLES"; sc.cycles.device = "CPU"; sc.cycles.samples = samples
    sc.render.bake.margin = 6; sc.render.bake.use_clear = True
    try: sc.render.bake.margin_type = "EXTEND"
    except Exception: pass


def _img(name, data):
    im = bpy.data.images.get(name)
    if im: bpy.data.images.remove(im)
    im = bpy.data.images.new(name, TEX, TEX, alpha=False, float_buffer=False)
    im.colorspace_settings.name = "Non-Color" if data else "sRGB"
    return im


def _target(ob, im):
    for m in ob.data.materials:
        nt = m.node_tree; n = nt.nodes.get("BAKE_IMG") or nt.nodes.new("ShaderNodeTexImage"); n.name = "BAKE_IMG"; n.image = im
        nt.nodes.active = n


def _solo_select(ob):
    for o2 in bpy.context.view_layer.objects: o2.select_set(False)
    ob.select_set(True); bpy.context.view_layer.objects.active = ob


def _emit_override(ob, mode):
    saved = []
    for m in ob.data.materials:
        nt = m.node_tree; N = nt.nodes; L = nt.links; bs = N["BSDF"]
        out = [n for n in N if n.type == "OUTPUT_MATERIAL"][0]
        em = N.new("ShaderNodeEmission"); em.name = "BAKE_EM"
        if mode == "metal":
            mi = bs.inputs["Metallic"]
            if mi.links: L.new(mi.links[0].from_socket, em.inputs["Color"])
            else: v = mi.default_value; em.inputs["Color"].default_value = (v, v, v, 1)
            em.inputs["Strength"].default_value = 1.0
        else:
            e = N.get("EMF")
            if e is None: em.inputs["Color"].default_value = (0, 0, 0, 1)
            elif mode == "mask": L.new(e.outputs[0], em.inputs["Color"]); em.inputs["Strength"].default_value = 1.0
            else: em.inputs["Color"].default_value = bs.inputs["Emission Color"].default_value; L.new(e.outputs[0], em.inputs["Strength"])
        L.new(em.outputs[0], out.inputs["Surface"])
        saved.append((m, out, bs))
    return saved


def _emit_restore(saved):
    for m, out, bs in saved:
        nt = m.node_tree; nt.links.new(bs.outputs[0], out.inputs["Surface"]); em = nt.nodes.get("BAKE_EM")
        if em: nt.nodes.remove(em)


def _bake(ob, typ, im, **kw):
    _target(ob, im); _solo_select(ob)
    with bpy.context.temp_override(**_ovr(ob)):
        bpy.ops.object.bake(type=typ, margin=6, use_clear=True, **kw)


def _save(im, path):
    im.filepath_raw = path; im.file_format = "PNG"; im.save()


def _vis_objs(aid):
    return [o for o in bpy.data.collections["SRC"].objects if o.get("aid") == aid and not o.get("col")]


def _ground():
    g = bpy.data.objects.get("BakeGround")
    if not g:
        me = bpy.data.meshes.new("BakeGround"); me.from_pydata([(-2000, -400, 0), (4000, -400, 0), (4000, 400, 0), (-2000, 400, 0)], [], [[0, 1, 2, 3]])
        g = bpy.data.objects.new("BakeGround", me); bpy.context.scene.collection.objects.link(g)
    return g


def bake_ao(ids, samples=48):
    _bake_setup(samples); _ground(); bpy.context.scene.world = bpy.context.scene.world or bpy.data.worlds.new("W")
    bpy.context.scene.world.light_settings.distance = 2.5
    d = os.path.join(OUT, "_ao"); os.makedirs(d, exist_ok=True); done = []
    for aid in ids:
        for ob in _vis_objs(aid):
            im = _img(ob.name + "_AO", True); _bake(ob, "AO", im); _save(im, os.path.join(d, ob.name + "_AO.png")); done.append(ob.name)
    return done


def _post_color(col_im, ao_path, mask_im=None, ao_k=0.65):
    import numpy as np
    n = TEX * TEX * 4
    c = np.empty(n, np.float32); col_im.pixels.foreach_get(c); c = c.reshape(-1, 4)
    ao = bpy.data.images.load(ao_path, check_existing=False); ao.colorspace_settings.name = "Non-Color"
    a = np.empty(n, np.float32); ao.pixels.foreach_get(a); a = a.reshape(-1, 4)[:, 0]
    f = 1.0 - ao_k * (1.0 - a)
    if mask_im is not None:
        mk = np.empty(n, np.float32); mask_im.pixels.foreach_get(mk); mk = mk.reshape(-1, 4)[:, 0]; f = f + (1 - f) * mk
    c[:, :3] *= f[:, None]; col_im.pixels.foreach_set(c.ravel()); col_im.update(); bpy.data.images.remove(ao)


def bake_style(s, ids):
    _bake_setup(4); res = {}
    for aid in ids:
        per_style = ASSETS[aid][2]
        for ob in _vis_objs(aid):
            if per_style and ob["style"] != s: continue
            set_style(ob, s if not per_style else ob["style"])
            d = os.path.join(OUT, s, aid); os.makedirs(d, exist_ok=True)
            emissive = s == "C" and any(m.node_tree.nodes.get("EMF") for m in ob.data.materials)
            mask = None
            if emissive:
                mask = _img(f"{aid}_{s}_EmissiveMask", True); sv = _emit_override(ob, "mask"); _bake(ob, "EMIT", mask); _emit_restore(sv)
                _save(mask, os.path.join(d, f"{aid}_EmissiveMask.png"))
                em = _img(f"{aid}_{s}_Emissive", False); sv = _emit_override(ob, "emit"); _bake(ob, "EMIT", em); _emit_restore(sv)
                _save(em, os.path.join(d, f"{aid}_Emissive.png"))
            met = _img(f"{aid}_{s}_Metalness", True); sv = _emit_override(ob, "metal"); _bake(ob, "EMIT", met); _emit_restore(sv)
            _save(met, os.path.join(d, f"{aid}_Metalness.png"))
            rgh = _img(f"{aid}_{s}_Roughness", True); _bake(ob, "ROUGHNESS", rgh); _save(rgh, os.path.join(d, f"{aid}_Roughness.png"))
            nrm = _img(f"{aid}_{s}_Normal", True); _bake(ob, "NORMAL", nrm, normal_space="TANGENT"); _save(nrm, os.path.join(d, f"{aid}_Normal.png"))
            # colour with Metallic = 0 (so metal parts keep their albedo) + baked AO
            keep = []
            for m in ob.data.materials:
                mi = m.node_tree.nodes["BSDF"].inputs["Metallic"]
                keep.append((m, mi.links[0].from_socket if mi.links else None, mi.default_value))
                for l in list(mi.links): m.node_tree.links.remove(l)
                mi.default_value = 0.0
            col = _img(f"{aid}_{s}_Color", False); _bake(ob, "DIFFUSE", col, pass_filter={"COLOR"})
            for m, src, v in keep:
                mi = m.node_tree.nodes["BSDF"].inputs["Metallic"]; mi.default_value = v
                if src: m.node_tree.links.new(src, mi)
            _post_color(col, os.path.join(OUT, "_ao", ob.name + "_AO.png"), mask)
            _save(col, os.path.join(d, f"{aid}_Color.png"))
            res[aid] = sorted(os.listdir(d))
        if not per_style:
            for ob in _vis_objs(aid): set_style(ob, "A")
    return res


# ================================================================== export (baked material, FBX per style)
def baked_mat(aid, s):
    name = f"RV2_{aid}_{s}"; m = bpy.data.materials.get(name)
    if m: return m
    m = bpy.data.materials.new(name); m.use_nodes = True; nt = m.node_tree; N = nt.nodes; L = nt.links; bs = N["Principled BSDF"]
    d = os.path.join(OUT, s, aid)
    def tex(kind, data):
        p = os.path.join(d, f"{aid}_{kind}.png")
        if not os.path.exists(p): return None
        n = N.new("ShaderNodeTexImage"); n.image = bpy.data.images.load(p, check_existing=True)
        n.image.colorspace_settings.name = "Non-Color" if data else "sRGB"; return n
    c = tex("Color", False); L.new(c.outputs[0], bs.inputs["Base Color"])
    mt = tex("Metalness", True); L.new(mt.outputs[0], bs.inputs["Metallic"])
    r = tex("Roughness", True); L.new(r.outputs[0], bs.inputs["Roughness"])
    nm = tex("Normal", True); nn = N.new("ShaderNodeNormalMap"); L.new(nm.outputs[0], nn.inputs["Color"]); L.new(nn.outputs[0], bs.inputs["Normal"])
    mk = tex("EmissiveMask", True)
    if mk:
        mul = N.new("ShaderNodeMath"); mul.operation = "MULTIPLY"; mul.inputs[1].default_value = 6.0
        L.new(mk.outputs[0], mul.inputs[0]); L.new(c.outputs[0], bs.inputs["Emission Color"]); L.new(mul.outputs[0], bs.inputs["Emission Strength"])
    return m


def export_style(s, ids=None):
    kit = coll(f"Kit_{s}"); out = {}
    for aid in ids or ASSETS:
        per_style = ASSETS[aid][2]
        src = [o for o in _vis_objs(aid) if (not per_style or o["style"] == s)][0]
        cols = [o for o in bpy.data.collections["SRC"].objects if o.get("aid") == aid and o.get("col")]
        # export copy with one baked material
        nm = f"{aid}_Mesh"; old = bpy.data.objects.get(f"{s}__{aid}")
        if old: bpy.data.objects.remove(old)
        me = src.data.copy(); me.materials.clear(); me.materials.append(baked_mat(aid, s))
        for p in me.polygons: p.material_index = 0
        ob = bpy.data.objects.new(f"{s}__{aid}", me); kit.objects.link(ob); ob["aid"] = aid
        cc = []
        for c in cols:
            o2 = bpy.data.objects.get(f"{s}__{c.name}")
            if o2: bpy.data.objects.remove(o2)
            o2 = bpy.data.objects.new(f"{s}__{c.name}", c.data); kit.objects.link(o2); o2.display_type = "WIRE"; o2.hide_render = True; o2["aid"] = aid
            o2["export_name"] = c.name; cc.append(o2)
        # temporarily give export names + origin
        tmp_names = {}
        for o2, en in [(ob, nm)] + [(c2, c2["export_name"]) for c2 in cc]:
            other = bpy.data.objects.get(en)
            if other and other != o2: tmp_names[other] = other.name; other.name = en + "__tmp"
            o2.name = en; o2.location = (0, 0, 0)
        bpy.context.view_layer.update()
        for o3 in bpy.context.view_layer.objects: o3.select_set(False)
        sel = [ob] + cc
        for o3 in sel: o3.select_set(True)
        bpy.context.view_layer.objects.active = ob
        d = os.path.join(OUT, s, aid); os.makedirs(d, exist_ok=True)
        ovr = dict(scene=bpy.context.scene, view_layer=bpy.context.view_layer, selected_objects=sel, active_object=ob)
        win = bpy.context.window_manager.windows[0] if bpy.context.window_manager.windows else None
        if win: ovr["window"] = win
        with bpy.context.temp_override(**ovr):
            bpy.ops.export_scene.fbx(filepath=os.path.join(d, aid + ".fbx"), use_selection=True, object_types={"MESH"},
                                     apply_scale_options="FBX_SCALE_UNITS", axis_forward="Z", axis_up="Y", mesh_smooth_type="FACE",
                                     path_mode="COPY", embed_textures=True, bake_space_transform=False, use_triangles=True)
        ob.name = f"{s}__{aid}"
        for c2 in cc: c2.name = f"{s}__{c2['export_name']}"
        for other, n0 in tmp_names.items(): other.name = n0
        out[aid] = sorted(os.listdir(d))
    return out


def write_meta():
    st = json.load(open(os.path.join(OUT, "_stats_build.json"), encoding="utf-8"))
    for aid, v in st.items():
        v["files"] = {s: sorted(os.listdir(os.path.join(OUT, s, aid))) if os.path.isdir(os.path.join(OUT, s, aid)) else [] for s in ("A", "B", "C")}
    st["_notes"] = dict(
        units="1 Blender unit = 1 stud", axes="FBX axis_forward=Z, axis_up=Y; roblox = (x, z, -y)_blender; front (ride/launch direction) = LookVector (-Z)",
        origin="Asset root = bottom centre at ground level (y=0 in Roblox). NorthShore decks: root = centre of the START edge on the deck TOP; deck goes along -Z (forward) and 1 stud down. NS_Support*: root on the ground, DeckTop point = where the deck top sits.",
        skirt="Ramp meshes and *_Col go up to 1 stud BELOW ground (bbox_roblox_min.y < 0): sink them into Terrain so the entry has no step.",
        points="FBX empties are not imported by Roblox: create Attachments from points_roblox (model space, relative to the asset root)",
        collision="*_Mesh: CanCollide=false, CanQuery=false, CanTouch=false. *_Col: Transparency=1, CollisionFidelity as listed per asset. Ride surface of every *_Col is smooth (20-segment arcs); planks/boards are visual only and flush with it.",
        textures="SurfaceAppearance per style: ColorMap=<Id>_Color.png (albedo, baked AO, Metallic=0), MetalnessMap=<Id>_Metalness.png, RoughnessMap=<Id>_Roughness.png, NormalMap=<Id>_Normal.png (tangent, OpenGL +Y). Style C emissive assets: EmissiveMaskContent=<Id>_EmissiveMask.png, EmissiveStrength ~2-4, EmissiveTint=white (Roblox emissive = ColorMap colour x mask). <Id>_Emissive.png = reference colour emission for other engines.",
        skins="Mesh geometry and *_Col are IDENTICAL in A/B/C for every asset except Banner (text differs). A paid skin = swap the 4-6 textures of the SurfaceAppearance on the client; collisions never change.",
        decor="Props (Banner, Bunting, HayBales, TireStack, Rocks): no collision mesh, CanCollide=false (decor must not catch riders).")
    with open(os.path.join(OUT, "ramps_meta.json"), "w", encoding="utf-8") as f: json.dump(st, f, indent=1, ensure_ascii=False)
    return list(st.keys())


# ================================================================== render sheets (baked kit, Eevee)
LAYOUT = {  # aid: (x, y, z, yaw_deg)
    "StartTower": (-60, 6, 0, 0), "RampL": (-37, 0, 0, 0), "RampM": (-17, -4, 0, 0), "RampS": (-3, -8, 0, 0),
    "Step": (13, 10, 0, 0), "Quarter": (32, 2, 0, 0), "Rail": (47, -6, 0, 0),
    "NS_Support7": (60, -4, 0, 0), "NS_Straight": (60, -12, 7, 0), "NS_TurnR": (60, 4, 7, 0), "NS_Drop": (62.68, 14, 7, -30),
    "NS_Support4": (52, 34, 0, 0), "NS_Support10": (72, 34, 0, 0), "NS_TurnL": (88, 54, 7, 0),
    "Banner": (-25, -20, 0, 25), "Bunting": (4, -22, 0, 0), "HayBales": (-31, -17, 0, -15), "TireStack": (23, -15, 0, 20),
    "Rocks": (40, -18, 0, 0),
}
EXTRA = [("Rocks", (-48, -14, 0, 70)), ("HayBales", (-8, -19, 0, 10))]
SCEN = {"A": dict(sky=("#F6D3A1", "#5E9BD6"), sun=(1.0, 0.86, 0.68), tree="#2E4A2C", tree2="#3D5E34", mount=("#5E7458", "#A9BCC8"), round=False,
                  grass=("#4F6E2E", "#6B8A3E"), look="AgX - Medium High Contrast", hdri="sunset.exr", sunE=4.0),
        "B": dict(sky=("#C9F2FF", "#3FB6F2"), sun=(1.0, 0.95, 0.85), tree="#2FA84F", tree2="#7BE01A", mount=("#4FA06A", "#9FDCF5"), round=True,
                  grass=("#4FB02E", "#72CC3C"), look="AgX - Punchy", hdri="sunrise.exr", sunE=4.2),
        "C": dict(sky=("#FF7A5C", "#1A0B3A"), sun=(1.0, 0.55, 0.6), tree="#14262E", tree2="#1E3A44", mount=("#2A1A3E", "#8A3A6A"), round=False,
                  grass=("#18302E", "#22403A"), look="AgX - Medium High Contrast", hdri="night.exr", sunE=2.6)}


def _rig(): return coll("RIG")


def _rm(name):
    o = bpy.data.objects.get(name)
    if o: bpy.data.objects.remove(o)


def r_world(c):
    sc = bpy.context.scene; w = bpy.data.worlds.get("RW") or bpy.data.worlds.new("RW"); sc.world = w; w.use_nodes = True
    nt = w.node_tree; N = nt.nodes; L = nt.links; N.clear(); out = N.new("ShaderNodeOutputWorld")
    env = N.new("ShaderNodeTexEnvironment")
    env.image = bpy.data.images.load(os.path.join(bpy.utils.system_resource('DATAFILES', path="studiolights/world"), c["hdri"]), check_existing=True)
    bg1 = N.new("ShaderNodeBackground"); bg1.inputs[1].default_value = 0.8; L.new(env.outputs[0], bg1.inputs[0])
    tc = N.new("ShaderNodeTexCoord"); sp = N.new("ShaderNodeSeparateXYZ"); L.new(tc.outputs["Generated"], sp.inputs[0])
    cr = N.new("ShaderNodeValToRGB"); L.new(sp.outputs["Z"], cr.inputs[0])
    cr.color_ramp.elements[0].position = 0.0; cr.color_ramp.elements[0].color = lin(c["sky"][0])
    cr.color_ramp.elements[1].position = 0.28; cr.color_ramp.elements[1].color = lin(c["sky"][1])
    bg2 = N.new("ShaderNodeBackground"); L.new(cr.outputs[0], bg2.inputs[0])
    lp = N.new("ShaderNodeLightPath"); mx = N.new("ShaderNodeMixShader")
    L.new(lp.outputs["Is Camera Ray"], mx.inputs[0]); L.new(bg1.outputs[0], mx.inputs[1]); L.new(bg2.outputs[0], mx.inputs[2]); L.new(mx.outputs[0], out.inputs[0])


def r_setup(look, glare=0.5):
    sc = bpy.context.scene; sc.render.engine = "BLENDER_EEVEE"; sc.eevee.taa_render_samples = 48
    try: sc.eevee.use_raytracing = True; sc.eevee.use_shadows = True; sc.eevee.use_fast_gi = True
    except Exception: pass
    sc.view_settings.view_transform = "AgX"
    try: sc.view_settings.look = look
    except Exception: pass
    try:
        ng = bpy.data.node_groups.get("Comp") or bpy.data.node_groups.new("Comp", "CompositorNodeTree"); ng.nodes.clear()
        if not ng.interface.items_tree: ng.interface.new_socket("Image", in_out="OUTPUT", socket_type="NodeSocketColor")
        rl = ng.nodes.new("CompositorNodeRLayers"); gl = ng.nodes.new("CompositorNodeGlare"); out = ng.nodes.new("NodeGroupOutput")
        gl.inputs["Type"].default_value = "Bloom"; gl.inputs["Threshold"].default_value = 1.0; gl.inputs["Strength"].default_value = glare; gl.inputs["Size"].default_value = 0.6
        ng.links.new(rl.outputs["Image"], gl.inputs["Image"]); ng.links.new(gl.outputs[0], out.inputs[0])
        sc.compositing_node_group = ng; sc.render.use_compositing = True
    except Exception as e: print("glare", e)


def r_light(name, energy, loc, col, angle):
    _rm(name); d = bpy.data.lights.new(name, "SUN"); d.energy = energy; d.color = col; d.angle = math.radians(angle)
    ob = bpy.data.objects.new(name, d); _rig().objects.link(ob); ob.location = V(loc)
    ob.rotation_euler = (V((0, 0, 0)) - V(loc)).to_track_quat("-Z", "Y").to_euler()


def r_cam(loc, tgt, lens):
    c = bpy.data.objects.get("Cam")
    if not c: c = bpy.data.objects.new("Cam", bpy.data.cameras.new("Cam")); _rig().objects.link(c)
    c.location = V(loc); c.data.lens = lens; c.data.clip_end = 3000; c.rotation_euler = (V(tgt) - V(loc)).to_track_quat("-Z", "Y").to_euler()
    bpy.context.scene.camera = c


def r_ground(s, c):
    _rm("Ground"); g = G(f"{s}_ground"); n = g.noise(0.08, 6.0).outputs["Fac"]; n2 = g.noise(1.5, 5.0).outputs["Fac"]
    col = g.ramp(g.op("ADD", g.op("MULTIPLY", n, 0.7), g.op("MULTIPLY", n2, 0.3)), [(0.35, c["grass"][0]), (0.7, c["grass"][1])])
    dirt = g.op("MULTIPLY", g.mr(g.op("ABSOLUTE", g.op("SUBTRACT", g.y, -9.0)), 9.0, 4.0), g.mr(n2, 0.3, 0.6))
    col = g.mix(dirt, col, STY[s]["dirt"][0])
    m = g.done(col, 0.95, 0.0, n2, 0.4, 0.05)
    o = Obj(); o.add([(-600, -600, 0), (600, -600, 0), (600, 600, 0), (-600, 600, 0)], [[0, 1, 2, 3]], "g")
    me = bpy.data.meshes.new("Ground"); me.from_pydata([tuple(v) for v in o.v], [], o.f); me.materials.append(m)
    ob = bpy.data.objects.new("Ground", me); _rig().objects.link(ob)


def r_scenery(s, c):
    _rm("Scenery"); o = Obj()
    for i in range(22):
        a = math.radians(-80 + 340 * i / 21 + (_hash(i, 1) - 0.5) * 8); dist = 330 + 120 * _hash(i, 2)
        cc = V((10 + math.sin(a) * dist, 20 + math.cos(a) * dist, -2)); r = 70 + 60 * _hash(i, 3); h = 50 + 70 * _hash(i, 4)
        sweep(o, "m1" if dist > 400 else "m0", [cc, cc + Z * h * 0.45, cc + Z * h * 0.85, cc + Z * h], [r, r * 0.55, r * 0.18, 0.5], 12)
    for i in range(160):
        a = 2 * math.pi * _hash(i, 7); dist = 70 + 120 * _hash(i, 8)
        cc = V((10 + math.sin(a) * dist * 1.25, 20 + math.cos(a) * dist, 0))
        if cc.y < -20: continue
        h = 10 + 9 * _hash(i, 9); m = "t" if i % 3 else "t2"
        sweep(o, "tr", [cc, cc + Z * h * 0.25], 0.4, 5, smooth=False)
        if c["round"]: sweep(o, m, [cc + Z * h * 0.2, cc + Z * h * 0.55, cc + Z * h * 0.95], [h * 0.22, h * 0.3, 0.3], 8)
        else:
            for t0, t1, rr in ((0.18, 0.55, 0.3), (0.42, 0.78, 0.23), (0.65, 1.0, 0.15)):
                sweep(o, m, [cc + Z * h * t0, cc + Z * h * t1], [h * rr, 0.05], 7, smooth=False)
    keys = []
    for k in o.m:
        if k not in keys: keys.append(k)
    mats = {"m0": m_flat(f"{s}_mount0", c["mount"][0], 0.9), "m1": m_flat(f"{s}_mount1", c["mount"][1], 0.9),
            "t": m_flat(f"{s}_tree", c["tree"], 0.8), "t2": m_flat(f"{s}_tree2", c["tree2"], 0.8), "tr": m_flat(f"{s}_trunk", "#4A3424", 0.9)}
    me = bpy.data.meshes.new("Scenery"); me.from_pydata([tuple(v) for v in o.v], [], o.f)
    for k in keys: me.materials.append(mats[k])
    for pl in me.polygons: pl.material_index = keys.index(o.m[pl.index]); pl.use_smooth = o.sm[pl.index]
    ob = bpy.data.objects.new("Scenery", me); _rig().objects.link(ob)


def r_bike(s):
    name = f"{s}_MTB"
    if bpy.data.collections.get(name): return bpy.data.objects.get(name)
    with bpy.data.libraries.load(os.path.join(VARBL, s, f"bike_variant_{s}.blend"), link=False) as (src, dst):
        dst.collections = [name]
    c = bpy.data.collections[name]; _rig().children.link(c)
    return bpy.data.objects.get(name)


def r_place(s, use_src=False):
    """instances of the baked export objects at LAYOUT positions (collection Show_<s>)"""
    sh = bpy.data.collections.get(f"Show_{s}")
    if sh:
        for o in list(sh.objects): bpy.data.objects.remove(o)
    sh = coll(f"Show_{s}")
    items = list(LAYOUT.items()) + [(a, p) for a, p in EXTRA if p]
    for aid, (x, y, z, yaw) in items:
        src = bpy.data.objects.get(f"{s}__{aid}") if not use_src else [o for o in _vis_objs(aid) if o["style"] in ("*", s)][0]
        if src is None: continue
        o = bpy.data.objects.new(f"show_{s}_{aid}", src.data); sh.objects.link(o)
        o.location = (x, y, z); o.rotation_euler = (0, 0, math.radians(yaw))
    for k in ("SRC",) + tuple(f"Kit_{q}" for q in "ABC") + tuple(f"Show_{q}" for q in "ABC"):
        lc = bpy.context.view_layer.layer_collection.children.get(k)
        if lc: lc.exclude = (k != f"Show_{s}")
    return sh


def render_sheet(s, shots=("over", "hero", "quarter", "tower"), res=(1600, 900), use_src=False):
    c = SCEN[s]; os.makedirs(SHOTS, exist_ok=True)
    r_place(s, use_src); r_world(c); r_setup(c["look"], 0.7 if s == "C" else 0.35); r_ground(s, c); r_scenery(s, c)
    bg = bpy.data.objects.get("BakeGround")
    if bg: bg.hide_render = True; bg.hide_viewport = True
    r_light("Sun", c["sunE"], (60, -45, 38), c["sun"], 2.0); r_light("Fill", 0.6, (-50, 40, 50), (0.7, 0.8, 1.0), 20.0)
    b = r_bike(s)
    for lc in bpy.context.view_layer.layer_collection.children:
        if lc.name == "RIG":
            for ch in lc.children: ch.exclude = ch.name != f"{s}_MTB" and ch.name.endswith("_MTB")
    sc = bpy.context.scene; sc.render.resolution_x, sc.render.resolution_y = res; sc.render.resolution_percentage = 100
    sc.render.image_settings.file_format = "PNG"; out = []
    rm = LAYOUT["RampM"]
    CAMS = {"over": ((6, -76, 32), (6, 18, 1), 20, None),
            "hero": ((rm[0] + 12, rm[1] - 26, 5.0), (rm[0] - 1.0, rm[1] + 3, 4.6), 26, (rm[0] + 6.5, rm[1] - 15.5, 0, 35)),
            "quarter": ((LAYOUT["Quarter"][0] + 27, -34, 9), (LAYOUT["Quarter"][0] + 7, 0, 4.0), 26, (LAYOUT["Rail"][0] + 2.5, -16, 0, 8)),
            "tower": ((LAYOUT["StartTower"][0] + 26, LAYOUT["StartTower"][1] + 52, 9), (LAYOUT["StartTower"][0] - 1, LAYOUT["StartTower"][1] + 6, 10), 24, (LAYOUT["StartTower"][0] + 4, LAYOUT["StartTower"][1] + 36, 0, 200)),
            "ns": ((92, -18, 15), (70, 4, 6), 26, None)}
    for k in shots:
        loc, tgt, lens, bp = CAMS[k]
        if b:
            if bp: b.location = bp[:3]; b.rotation_euler = (0, 0, math.radians(bp[3])); b.hide_render = False
            else: b.hide_render = True
            for ch in b.children_recursive: ch.hide_render = b.hide_render
        r_cam(loc, tgt, lens); p = os.path.join(SHOTS, f"_{s}_{k}.png"); sc.render.filepath = p
        bpy.ops.render.render(write_still=True); out.append(p)
    return out


# ================================================================== long jobs: run inside Blender's main loop (MCP calls time out at ~80 s)
def run_jobs(jobs, status=None):
    import traceback, time
    status = status or os.path.join(OUT, "_jobs_status.json"); st = dict(total=len(jobs), done=0, log=[], running=True)
    def wr():
        with open(status, "w", encoding="utf-8") as f: json.dump(st, f, indent=1, ensure_ascii=False)
    wr(); q = list(jobs)
    def tick():
        if not q:
            st["running"] = False; wr(); return None
        label, fn = q.pop(0); t = time.time()
        try: fn(); st["log"].append([label, round(time.time() - t, 1), "ok"])
        except Exception: st["log"].append([label, round(time.time() - t, 1), traceback.format_exc()[-600:]])
        st["done"] += 1; wr(); return 0.2
    bpy.app.timers.register(tick, first_interval=0.5)
    return status
