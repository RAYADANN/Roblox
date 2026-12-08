# Snowboard rider gear + board parts: build low-poly meshes on an R15 mannequin, export FBX, render previews.
# Blender 5.x:  ROOT=r"C:\Projects\Roblox\Snowboard"; exec(open(ROOT+r"\tools\blender\gear_build.py").read()); build_all(); export_all(); save_blend()
# Textures first (VM): python3 tools/blender/gear_textures.py
# Space: 1 unit = 1 stud. Mannequin = default blocky R15, HumanoidRootPart at origin, faces -Y.
# Roblox <- Blender:  R(x,y,z) = (-x, z, y)  (FBX axis_forward=-Z, axis_up=Y; checked on boards/props import)
import bpy, bmesh, math, os, sys, importlib, json
from mathutils import Vector

ROOT = globals().get("ROOT", r"C:\Projects\Roblox\Snowboard")
TOOLS = os.path.join(ROOT, "tools", "blender")
OUT = os.path.join(ROOT, "assets", "models", "gear"); OUTB = os.path.join(OUT, "boardparts")
SHOTS = os.path.join(ROOT, "docs", "reports", "shots", "gear")
if TOOLS not in sys.path: sys.path.insert(0, TOOLS)
import gear_spec as G; importlib.reload(G)
import boards_spec as S; importlib.reload(S)

# ---- R15 attachment points (Blender coords, from Studio default R15 rig 10.11)
HEAD_C = Vector((0, 0, 1.586))
ATT = {"HatAttachment": Vector((0, 0, 2.176)), "FaceFrontAttachment": Vector((0, -0.581, 1.586)),
       "NeckAttachment": Vector((0, 0, 1.049)), "BodyBackAttachment": Vector((0, 0.502, -0.012)),
       "LeftGripAttachment": Vector((1.5, 0, -1.008)), "RightGripAttachment": Vector((-1.5, 0, -1.008))}
ATT_ROT = {"LeftGripAttachment": "Rx-90", "RightGripAttachment": "Rx-90"}


def to_rbx(v): return [round(-v[0], 4), round(v[2], 4), round(v[1], 4)]


def lin(h):
    h = h.lstrip("#"); c = [int(h[i:i + 2], 16) / 255 for i in (0, 2, 4)]
    return [x / 12.92 if x <= 0.04045 else ((x + 0.055) / 1.055) ** 2.4 for x in c] + [1.0]


# ------------------------------------------------------------------ materials
def mat_pal(name, path):
    m = bpy.data.materials.get("M_" + name) or bpy.data.materials.new("M_" + name)
    m.use_nodes = True; nt = m.node_tree; nt.nodes.clear()
    out = nt.nodes.new("ShaderNodeOutputMaterial"); bs = nt.nodes.new("ShaderNodeBsdfPrincipled"); tx = nt.nodes.new("ShaderNodeTexImage")
    img = bpy.data.images.get(os.path.basename(path))
    if img: img.filepath = path; img.reload()
    else: img = bpy.data.images.load(path)
    tx.image = img; tx.interpolation = "Closest"
    nt.links.new(tx.outputs["Color"], bs.inputs["Base Color"]); bs.inputs["Roughness"].default_value = 0.45
    try: bs.inputs["Coat Weight"].default_value = 0.25; bs.inputs["Coat Roughness"].default_value = 0.2
    except Exception: pass
    nt.links.new(bs.outputs[0], out.inputs[0]); return m


def mat_neon(hexc):
    m = bpy.data.materials.get("M_Neon_" + hexc) or bpy.data.materials.new("M_Neon_" + hexc)
    m.use_nodes = True; nt = m.node_tree; nt.nodes.clear()
    out = nt.nodes.new("ShaderNodeOutputMaterial"); em = nt.nodes.new("ShaderNodeEmission")
    em.inputs["Color"].default_value = lin(hexc); em.inputs["Strength"].default_value = 5.0
    nt.links.new(em.outputs[0], out.inputs[0]); return m


def mat_flat(name, hexc, rough=0.6):
    m = bpy.data.materials.get(name) or bpy.data.materials.new(name)
    m.use_nodes = True; bs = m.node_tree.nodes.get("Principled BSDF")
    bs.inputs["Base Color"].default_value = lin(hexc); bs.inputs["Roughness"].default_value = rough; return m


# ------------------------------------------------------------------ mesh builder (per-face swatch, gradient by swatch z-extent)
class GM:
    def __init__(self, names=None):
        self.v = []; self.f = []; self.sw = []; self.names = list(names or [])

    def vert(self, p): self.v.append(tuple(p)); return len(self.v) - 1

    def face(self, idx, sw="main"): self.f.append(list(idx)); self.sw.append(sw)

    def quad(self, a, b, c, d, sw="main"): self.face([a, b, c, d], sw)

    def obj(self, name, mat, coll, uv=True):
        me = bpy.data.meshes.new(name); me.from_pydata(self.v, [], self.f)
        if uv and self.names:
            ext = {}
            for fi, sw in zip(self.f, self.sw):
                zs = [self.v[i][2] for i in fi]; lo, hi = ext.get(sw, (1e9, -1e9)); ext[sw] = (min(lo, *zs), max(hi, *zs))
            uvl = me.uv_layers.new(name="UVMap")
            for poly, fi, sw in zip(me.polygons, self.f, self.sw):
                k = self.names.index(sw) if sw in self.names else 0
                r, c = divmod(k, G.CELLS); lo, hi = ext[sw]; span = max(hi - lo, 1e-6)
                for li, vi in zip(poly.loop_indices, fi):
                    tz = (self.v[vi][2] - lo) / span
                    uvl.data[li].uv = ((c + 0.5) / G.CELLS, 1 - (r + 0.92 - 0.84 * tz) / G.CELLS)
        me.materials.append(mat)
        bm = bmesh.new(); bm.from_mesh(me)
        bmesh.ops.remove_doubles(bm, verts=bm.verts, dist=1e-5)
        bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
        bm.to_mesh(me); bm.free()
        for p in me.polygons: p.use_smooth = False
        ob = bpy.data.objects.new(name, me); coll.objects.link(ob); ob["sb_gear"] = 1
        return ob


def grid_quads(gm, rows, closed_u, swf):
    """rows: list of vertex-index rows (same length). swf(i,j)->swatch"""
    for j in range(len(rows) - 1):
        a, b = rows[j], rows[j + 1]; n = len(a)
        for i in range(n if closed_u else n - 1):
            k = (i + 1) % n
            gm.quad(a[i], a[k], b[k], b[i], swf(i, j))


def cap(gm, ring, center, sw):
    c = gm.vert(center); n = len(ring)
    for i in range(n): gm.face([ring[i], ring[(i + 1) % n], c], sw)


def loft(gm, rings, sw_fn, cap_lo=None, cap_hi=None):
    """rings: list of point lists (same length, closed); sw_fn(i,j,p)->swatch"""
    idx = [[gm.vert(p) for p in r] for r in rings]
    def swf(i, j):
        p = Vector(rings[j][i]) + Vector(rings[j + 1][(i + 1) % len(rings[j])]); return sw_fn(i, j, p / 2)
    grid_quads(gm, idx, True, swf)
    if cap_lo: cap(gm, idx[0], sum((Vector(p) for p in rings[0]), Vector()) / len(rings[0]), cap_lo)
    if cap_hi: cap(gm, idx[-1], sum((Vector(p) for p in rings[-1]), Vector()) / len(rings[-1]), cap_hi)
    return idx


def rrect(hw, hd, n=16, e=4.0, cx=0, cy=0):
    """superellipse ring in XY (counter-clockwise from +X)"""
    pts = []
    for i in range(n):
        a = 2 * math.pi * i / n; c, s = math.cos(a), math.sin(a)
        pts.append((cx + hw * math.copysign(abs(c) ** (2 / e), c), cy + hd * math.copysign(abs(s) ** (2 / e), s)))
    return pts


def slab(gm, outline, z0, z1, sw, xf=None, sw_side=None):
    """extrude a convex/concave 2D outline (list of (a,b)) between depths; xf(a,b,d)->xyz"""
    xf = xf or (lambda a, b, d: (a, b, d))
    lo = [gm.vert(xf(a, b, z0)) for a, b in outline]; hi = [gm.vert(xf(a, b, z1)) for a, b in outline]
    n = len(outline)
    for i in range(n):
        k = (i + 1) % n; gm.quad(lo[i], lo[k], hi[k], hi[i], sw_side or sw)
    # ear-clip caps
    tris = earclip(outline)
    for a, b, c in tris: gm.face([hi[a], hi[b], hi[c]], sw); gm.face([lo[c], lo[b], lo[a]], sw)


def earclip(pts):
    n = len(pts); idx = list(range(n))
    ar = sum(pts[i][0] * pts[(i + 1) % n][1] - pts[(i + 1) % n][0] * pts[i][1] for i in range(n))
    if ar < 0: idx.reverse()
    def area(a, b, c): return (b[0] - a[0]) * (c[1] - a[1]) - (b[1] - a[1]) * (c[0] - a[0])
    tris = []; guard = 0
    while len(idx) > 3 and guard < 5000:
        guard += 1; m = len(idx); ok = False
        for k in range(m):
            i0, i1, i2 = idx[k - 1], idx[k], idx[(k + 1) % m]; a, b, c = pts[i0], pts[i1], pts[i2]
            if area(a, b, c) <= 1e-10: continue
            if any(area(a, b, pts[q]) >= 0 and area(b, c, pts[q]) >= 0 and area(c, a, pts[q]) >= 0 for q in idx if q not in (i0, i1, i2)): continue
            tris.append((i0, i1, i2)); idx.pop(k); ok = True; break
        if not ok: break
    if len(idx) == 3: tris.append(tuple(idx))
    return tris


def tube(gm, pts, w, t, sw, up=Vector((0, 0, 1))):
    """flat band (width w along 'side', thickness t along normal) following a polyline; normal = cross(dir, side)"""
    rows = []
    for i, p in enumerate(pts):
        p = Vector(p); a = Vector(pts[max(0, i - 1)]); b = Vector(pts[min(len(pts) - 1, i + 1)])
        d = (b - a).normalized(); side = d.cross(up).normalized() if abs(d.dot(up)) < 0.95 else Vector((1, 0, 0))
        nrm = side.cross(d).normalized()
        rows.append([gm.vert(p - side * w / 2), gm.vert(p + side * w / 2), gm.vert(p + side * w / 2 + nrm * t), gm.vert(p - side * w / 2 + nrm * t)])
    for i in range(len(rows) - 1):
        a, b = rows[i], rows[i + 1]
        for k in range(4): gm.quad(a[k], a[(k + 1) % 4], b[(k + 1) % 4], b[k], sw)
    gm.face(list(reversed(rows[0])), sw); gm.face(rows[-1], sw)


def box(gm, c, s, sw, bev=0.0):
    cx, cy, cz = c; hx, hy, hz = s[0] / 2, s[1] / 2, s[2] / 2
    fp = rrect(hx, hy, 8, 6.0) if bev else [(hx, hy), (-hx, hy), (-hx, -hy), (hx, -hy)]
    slab(gm, [(cx + a, cy + b) for a, b in fp], cz - hz, cz + hz, sw)


# ------------------------------------------------------------------ mannequin
def build_mannequin():
    coll = _coll("Mannequin")
    if coll.objects: return coll
    parts = {  # name: (roblox pos, roblox size)
        "UpperTorso": ((0, 0.2, 0), (1.943, 1.698, 1.004)), "LowerTorso": ((0, -0.8, 0), (1.991, 0.401, 1.004)),
        "LeftUpperArm": ((-1.5, 0.369, 0), (1.0, 1.242, 1.0)), "RightUpperArm": ((1.5, 0.369, 0), (1.0, 1.242, 1.0)),
        "LeftLowerArm": ((-1.5, -0.224, 0), (1.0, 1.118, 1.0)), "RightLowerArm": ((1.5, -0.224, 0), (1.0, 1.118, 1.0)),
        "LeftHand": ((-1.5, -0.85, 0), (0.984, 0.316, 1.028)), "RightHand": ((1.5, -0.85, 0), (0.984, 0.316, 1.028)),
        "LeftUpperLeg": ((-0.5, -1.421, 0), (0.993, 1.363, 0.973)), "RightUpperLeg": ((0.5, -1.421, 0), (0.993, 1.363, 0.973)),
        "LeftLowerLeg": ((-0.5, -2.201, 0), (0.993, 1.301, 0.973)), "RightLowerLeg": ((0.5, -2.201, 0), (0.993, 1.301, 0.973)),
        "LeftFoot": ((-0.5, -2.85, 0), (1.009, 0.312, 1.001)), "RightFoot": ((0.5, -2.85, 0), (1.009, 0.312, 1.001))}
    m = mat_flat("M_Mannequin", "#C9CED6", 0.7); mh = mat_flat("M_MannequinHead", "#D6DAE0", 0.6)
    for nm, (p, s) in parts.items():
        gm = GM(); box(gm, (-p[0], p[2], p[1]), (s[0] - 0.01, s[2] - 0.01, s[1] - 0.01), "main", bev=0.04)
        o = gm.obj("MQ_" + nm, m, coll, uv=False); o["sb_gear"] = 0; o["sb_mq"] = 1
    # head: rounded cylinder 1.159 x 1.161, height 1.182 (classic head)
    gm = GM(); rings = []
    for z, r in ((-0.591, 0.46), (-0.55, 0.555), (-0.45, 0.58), (0.45, 0.58), (0.55, 0.555), (0.591, 0.46)):
        rings.append([(r * math.cos(a), r * math.sin(a), HEAD_C.z + z) for a in [2 * math.pi * i / 20 for i in range(20)]])
    loft(gm, rings, lambda i, j, p: "main", "main", "main")
    o = gm.obj("MQ_Head", mh, coll, uv=False); o["sb_mq"] = 1
    me = mat_flat("M_MQEye", "#2A3346", 0.4)
    for sx in (-1, 1):
        gm = GM(); box(gm, (sx * 0.18, -0.575, 1.66), (0.09, 0.02, 0.17), "main"); gm.obj("MQ_Eye%d" % sx, me, coll, uv=False)["sb_mq"] = 1
    return coll


def _coll(name):
    c = bpy.data.collections.get(name) or bpy.data.collections.new(name)
    if c.name not in bpy.context.scene.collection.children: bpy.context.scene.collection.children.link(c)
    return c


# ------------------------------------------------------------------ helmets
HC = Vector((0, 0.03, 1.64)); HA, HB, HCZ = 0.70, 0.75, 0.70


def helmet_pt(th, ph, r_add=0.0, it=None):
    rf = math.sin(ph) ** 0.7 if ph < math.pi / 2 else 1.0   # superellipsoid dome: fits the cylinder head
    x = (HA + r_add) * rf * math.sin(th); y = -(HB + r_add) * rf * math.cos(th)
    z = HC.z + (HCZ + r_add) * math.cos(ph) ** 0.7 if ph < math.pi / 2 else HC.z - (ph - math.pi / 2) * 0.75 - r_add * 0
    return Vector((x, y + HC.y, z))


def dome_z(y):
    sn = min(1.0, abs((y - HC.y) / HB)) ** (1 / 0.7); return HC.z + HCZ * max(0.0, 1 - sn * sn) ** 0.35


def phi_bottom(th):
    c = math.cos(th)
    return math.radians(116 - 50 * max(0, c) ** 1.6 - 6 * max(0, -c) ** 2)


def helmet(it):
    shape = it["shape"]; pat = it.get("pattern")
    nu, nv = {"faceted": (10, 4), "round": (18, 6), "visor": (18, 6), "ridge": (20, 6), "crest": (18, 6), "fins": (18, 6)}[shape]
    gm = GM(it["pal"].keys()); ng = GM()
    def bump(th, ph):
        if shape != "ridge": return 0.0
        s = math.sin(th) * math.sin(min(ph, math.pi / 2))
        return 0.085 * math.exp(-(s / 0.13) ** 2) * max(0.0, math.cos(ph * 0.9))
    def surf(r_add):
        rows = []
        ts = [k / (nv - 1) * 0.92 for k in range(1, nv)] + [1.0]
        for j in range(1, nv + 1):
            row = []
            for i in range(nu):
                th = 2 * math.pi * i / nu; ph = phi_bottom(th) * ts[j - 1]
                row.append(helmet_pt(th, ph, r_add + bump(th, ph)))
            rows.append(row)
        return rows
    outer = surf(0.0); inner = surf(-0.07)
    oi = [[gm.vert(p) for p in r] for r in outer]; ii = [[gm.vert(p) for p in r] for r in inner]
    top_o = gm.vert(helmet_pt(0, 0, 0.0)); top_i = gm.vert(helmet_pt(0, 0, -0.07))
    def sw_o(i, j):
        th = 2 * math.pi * (i + 0.5) / nu; ph = phi_bottom(th) * (j + 1.5) / nv
        p = helmet_pt(th, ph); s = math.sin(th); x = p.x
        if ph > math.radians(92) and abs(s) > 0.75: return "pad"
        if j == nv - 2 and "trim" in it["pal"] and shape != "faceted": return "trim"
        if pat == "stripe" and abs(x) < 0.15 and ph < math.radians(95): return "stripe"
        if pat == "band" and ph > math.radians(70): return "band"
        if pat == "facets": return "main2" if (i + j) % 2 else "main"
        if pat == "zigzag":
            zc = HC.z + 0.22 + 0.10 * (1 if (i // 1) % 2 else -1) * (1 if abs(s) > 0.3 else 0)
            if abs(s) > 0.35 and abs(p.z - zc) < 0.09: return "accent"
        if pat == "flame":
            if ph > math.radians(58) + math.radians(14) * (1 if i % 2 else 0) and j >= nv - 3: return "tip"
        if pat == "comet" and (i * 7 + j * 3) % 11 == 0 and j > 0: return "star"
        if j in (1, 2) and shape in ("round", "visor", "ridge") and i % 3 == 0 and abs(math.cos(th)) < 0.85: return "vent"
        return "main"
    grid_quads(gm, oi, True, sw_o)
    for i in range(nu): gm.face([oi[0][i], oi[0][(i + 1) % nu], top_o], sw_o(i, -1) if pat == "stripe" else ("main2" if pat == "facets" and i % 2 else "main"))
    grid_quads(gm, list(reversed(ii)), True, lambda i, j: "inner")
    for i in range(nu): gm.face([ii[0][(i + 1) % nu], ii[0][i], top_i], "inner")
    lo, li = oi[-1], ii[-1]
    for i in range(nu): k = (i + 1) % nu; gm.quad(li[i], li[k], lo[k], lo[i], "trim")
    # extras
    if shape == "visor":   # short peak over the front brim
        arc = [-0.75, -0.4, 0.0, 0.4, 0.75]
        rows = []
        for t in (0.0, 0.22):
            row = []
            for a in arc:
                p = helmet_pt(a, phi_bottom(a) * 0.95, 0.0); out = Vector((p.x, p.y - HC.y, 0)).normalized()
                row.append(p + out * t + Vector((0, 0, -0.06 * t / 0.22)))
            rows.append(row)
        outline = [(p.x, p.y) for p in rows[0]] + [(p.x, p.y) for p in reversed(rows[1])]
        zs = [p.z for p in rows[0]] + [p.z for p in reversed(rows[1])]
        lo_ = [gm.vert((a, b, z - 0.02)) for (a, b), z in zip(outline, zs)]; hi_ = [gm.vert((a, b, z + 0.025)) for (a, b), z in zip(outline, zs)]
        n = len(outline)
        for i in range(n): k = (i + 1) % n; gm.quad(lo_[i], lo_[k], hi_[k], hi_[i], "trim")
        for a, b, c in earclip(outline): gm.face([hi_[a], hi_[b], hi_[c]], "trim"); gm.face([lo_[c], lo_[b], lo_[a]], "trim")
    if shape == "crest":   # flame fin along the top, front -> back
        prof = []
        ys = [-0.55 + 1.35 * k / 12 for k in range(13)]
        top = []
        for k, y in enumerate(ys):
            zt = dome_z(y)
            h = 0.06 + 0.30 * (k / 12) ** 1.3 + (0.10 if k % 3 == 2 else 0.0)
            top.append((y + (0.06 if k % 3 == 2 else 0), zt + h))
        base = [(y, dome_z(y) - 0.06) for y in ys]
        outline = top + list(reversed(base))
        slab(gm, outline, -0.045, 0.045, "crest", xf=lambda a, b, d: (d, a, b))
        for side in (-1, 1):   # neon chevrons on the sides
            for k in range(3):
                th0 = side * math.radians(62 + k * 26)
                pts = [helmet_pt(th0 - side * math.radians(10), math.radians(52), 0.012), helmet_pt(th0, math.radians(72), 0.012),
                       helmet_pt(th0 - side * math.radians(10), math.radians(92), 0.012)]
                tube(ng, pts, 0.05, 0.02, "n", up=(pts[1] - HC).normalized())
    if shape == "fins":
        for side in (-1, 1):
            b1 = helmet_pt(side * math.radians(105), math.radians(55), -0.02); b2 = helmet_pt(side * math.radians(150), math.radians(80), -0.02)
            tip = (b1 + b2) / 2 + Vector((side * 0.22, 0.30, 0.16))
            nrm = (b2 - b1).cross(tip - b1).normalized()
            for o2, sw in ((0.0, "fin"),):
                pts = [b1 - nrm * 0.035, b2 - nrm * 0.035, tip - nrm * 0.035, b1 + nrm * 0.035, b2 + nrm * 0.035, tip + nrm * 0.035]
                v = [gm.vert(p) for p in pts]
                gm.face([v[0], v[1], v[2]], sw); gm.face([v[5], v[4], v[3]], sw)
                gm.quad(v[0], v[3], v[4], v[1], sw); gm.quad(v[1], v[4], v[5], v[2], sw); gm.quad(v[2], v[5], v[3], v[0], sw)
            tube(ng, [b1 + (tip - b1) * 0.15, tip], 0.05, 0.02, "n", up=nrm)
        # neon rim ring just above the brim
        ring = [helmet_pt(2 * math.pi * i / nu, phi_bottom(2 * math.pi * i / nu) * (nv - 0.55) / nv, 0.012) for i in range(nu)]
        ring_ribbon(ng, ring, 0.05, 0.018)
        tube(ng, [helmet_pt(0, math.radians(a), 0.012) for a in range(-55, 80, 15)] if False else
             [helmet_pt(math.pi if a < 0 else 0, abs(math.radians(a)), 0.012) for a in range(-80, 66, 12)], 0.05, 0.018, "n", up=Vector((0, 0, 1)))
    if shape == "ridge":   # neon bolts on both sides
        for side in (-1, 1):
            pts = [(-0.55, 0.30), (-0.20, 0.14), (-0.05, 0.26), (0.30, 0.04), (0.18, 0.18), (0.55, 0.0)]
            q = [helmet_pt(side * (math.pi / 2 + a * 0.9), math.radians(62 + d * 60), 0.012) for a, d in pts]
            tube(ng, q, 0.055, 0.02, "n", up=Vector((side, 0, 0)))
    return gm, ng


def ring_ribbon(gm, ring, h, t):
    n = len(ring); c = sum(ring, Vector()) / n
    rows = []
    for p in ring:
        out = Vector((p.x - c.x, p.y - c.y, 0)).normalized()
        rows.append([gm.vert(p - Vector((0, 0, h / 2))), gm.vert(p + out * t - Vector((0, 0, h / 2))), gm.vert(p + out * t + Vector((0, 0, h / 2))), gm.vert(p + Vector((0, 0, h / 2)))])
    for i in range(n):
        a, b = rows[i], rows[(i + 1) % n]
        for k in range(4): gm.quad(a[k], b[k], b[(k + 1) % 4], a[(k + 1) % 4], "n")


# ------------------------------------------------------------------ goggles
GZ = 1.655; GR_ = 0.70


def gxf(u, w, d):
    a = u / GR_; r = GR_ + d
    return (r * math.sin(a), -r * math.cos(a), GZ + w)


def goutline(hw, hh, n=28, e=3.2, nose=0.0):
    pts = []
    for i in range(n):
        a = 2 * math.pi * i / n; c, s = math.cos(a), math.sin(a)
        u = hw * math.copysign(abs(c) ** (2 / e), c); w = hh * math.copysign(abs(s) ** (2 / e), s)
        if w < 0 and nose: w += nose * math.exp(-(u / 0.13) ** 2)
        pts.append((u, w))
    return pts


def goggles(it):
    sh = it["shape"]; gm = GM(it["pal"].keys()); ng = GM()
    big = sh in ("rimless", "rimless_big")
    hw, hh = {"classic": (0.50, 0.20), "cyl": (0.53, 0.19), "sphere": (0.52, 0.22), "rimless": (0.55, 0.22), "rimless_big": (0.58, 0.25)}[sh]
    fw = 0.035 if big else 0.075
    outer = goutline(hw, hh, nose=0.07); inner = goutline(hw - fw, hh - fw, nose=0.07)
    d0, d1 = -0.02, 0.09
    def ring(ol, d): return [gm.vert(gxf(u, w, d)) for u, w in ol]
    o0, o1, i0, i1 = ring(outer, d0), ring(outer, d1), ring(inner, d0 + 0.03), ring(inner, d1)
    n = len(outer)
    for i in range(n):
        k = (i + 1) % n
        gm.quad(o0[i], o0[k], o1[k], o1[i], "frame"); gm.quad(o1[i], o1[k], i1[k], i1[i], "frame")
        gm.quad(i1[i], i1[k], i0[k], i0[i], "frame"); gm.quad(i0[i], i0[k], o0[k], o0[i], "foam")
    # lens: back plate + bulged front, built from concentric rings
    bulge = {"classic": 0.02, "cyl": 0.0, "sphere": 0.07, "rimless": 0.05, "rimless_big": 0.08}[sh]
    lo = goutline(hw - fw + 0.012, hh - fw + 0.012, nose=0.07) if not big else goutline(hw + 0.005, hh + 0.005, nose=0.07)
    lz = (d1 - 0.012) if not big else (d1 + 0.01)
    rings = []
    for s in (1.0, 0.7, 0.4):
        rings.append([gm.vert(gxf(u * s, w * s, lz + bulge * (1 - s * s) + 0.012)) for u, w in lo])
    cf = gm.vert(gxf(0, 0, lz + bulge + 0.012))
    for j in range(2):
        for i in range(n): k = (i + 1) % n; gm.quad(rings[j][i], rings[j][k], rings[j + 1][k], rings[j + 1][i], "lens")
    for i in range(n): gm.face([rings[2][i], rings[2][(i + 1) % n], cf], "lens")
    back = [gm.vert(gxf(u, w, lz - 0.025)) for u, w in lo]; cb = gm.vert(gxf(0, 0, lz - 0.025))
    for i in range(n):
        k = (i + 1) % n; gm.quad(back[k], back[i], rings[0][i], rings[0][k], "frame" if big else "lens"); gm.face([back[k], back[i], cb], "foam")
    # strap around the head (behind the frame ends)
    a0 = (hw - 0.04) / GR_; R = 0.625; pts = []
    m = 18
    for k in range(m + 1):
        a = a0 + (2 * math.pi - 2 * a0) * k / m
        pts.append((R * math.sin(a), -R * math.cos(a)))
    for k in range(m):
        a, b = pts[k], pts[k + 1]
        sw = "strap2" if k % 3 == 1 else "strap"
        q = [gm.vert((a[0], a[1], GZ - 0.085)), gm.vert((b[0], b[1], GZ - 0.085)), gm.vert((b[0], b[1], GZ + 0.085)), gm.vert((a[0], a[1], GZ + 0.085))]
        qo = [gm.vert((a[0] * 1.05, a[1] * 1.05, GZ - 0.085)), gm.vert((b[0] * 1.05, b[1] * 1.05, GZ - 0.085)), gm.vert((b[0] * 1.05, b[1] * 1.05, GZ + 0.085)), gm.vert((a[0] * 1.05, a[1] * 1.05, GZ + 0.085))]
        gm.quad(qo[0], qo[1], qo[2], qo[3], sw); gm.quad(q[3], q[2], q[1], q[0], "strap")
        gm.quad(q[3], qo[3], qo[2], q[2], "strap"); gm.quad(q[0], q[1], qo[1], qo[0], "strap")
    for k in (0, m):
        a = pts[k]
        q = [gm.vert((a[0], a[1], GZ - 0.085)), gm.vert((a[0] * 1.05, a[1] * 1.05, GZ - 0.085)), gm.vert((a[0] * 1.05, a[1] * 1.05, GZ + 0.085)), gm.vert((a[0], a[1], GZ + 0.085))]
        gm.face(q, "strap")
    # side clips
    for sgn in (-1, 1):
        box_g(gm, sgn * (hw - 0.01), 0, d1 - 0.03, 0.10, 0.17, 0.08, "strap2")
    if it.get("neon"):
        if sh == "sphere":
            pts = [gxf(u, hh - 0.01, d1 + 0.012) for u in [-0.36 + 0.72 * k / 8 for k in range(9)]]
            tube(ng, pts, 0.035, 0.02, "n", up=Vector((0, 0, 1)))
        elif sh == "rimless":
            for sgn in (-1, 1):
                ol = [(sgn * (hw + 0.005), -0.05), (sgn * (hw + 0.005), 0.12), (sgn * (hw - 0.10), 0.18)]
                tube(ng, [gxf(u, w, d1 + 0.03) for u, w in ol], 0.035, 0.02, "n", up=Vector(gxf(sgn * hw, 0, 1)) - Vector(gxf(sgn * hw, 0, 0)))
        else:
            pts = [gxf(u, w, lz + 0.02) for u, w in goutline(hw + 0.02, hh + 0.02, n=28, nose=0.07)]
            pts.append(pts[0])
            for k in range(len(pts) - 1):
                p, q = Vector(pts[k]), Vector(pts[k + 1]); mid = (p + q) / 2
                fw_ = (Vector(gxf(0, mid.z - GZ, 1)) - Vector(gxf(0, mid.z - GZ, 0)))
                fw_ = Vector((mid.x, mid.y, 0)).normalized()
                tube(ng, [p, q], 0.03, 0.025, "n", up=fw_)
    return gm, ng


def box_g(gm, u, w, d, su, sw_, sd, sw):
    c = [(u - su / 2, w - sw_ / 2), (u + su / 2, w - sw_ / 2), (u + su / 2, w + sw_ / 2), (u - su / 2, w + sw_ / 2)]
    slab(gm, c, d - sd / 2, d + sd / 2, sw, xf=lambda a, b, dd: gxf(a, b, dd))


# ------------------------------------------------------------------ backpacks
def backpack(it):
    gm = GM(it["pal"].keys()); ng = GM(); y0 = 0.50
    levels = [(-0.86, 0.52, 0.16), (-0.80, 0.66, 0.24), (-0.30, 0.68, 0.26), (0.46, 0.68, 0.26), (0.74, 0.60, 0.22), (0.88, 0.42, 0.13)]
    rings = [[(x, y0 + 0.235 + y, z) for x, y in rrect(hw, hd, 16, 3.5)] for z, hw, hd in levels]
    loft(gm, rings, lambda i, j, p: "top" if j == len(levels) - 2 else "main", "main", "top")
    # front pocket (outer side, +Y)
    yb = y0 + 0.235 + 0.26
    pk = [(x, yb - 0.04 + y, z) for x, y in rrect(0.42, 0.11, 12, 3.0)] if False else None
    pr = [[(x, yb - 0.06 + y + 0.07, z) for x, y in rrect(0.43, 0.075, 14, 3.2)] for z in (-0.62, -0.58, 0.12, 0.18)]
    loft(gm, pr, lambda i, j, p: "pocket", "pocket", "pocket")
    # board-carry straps + shoulder straps + sternum strap
    for z in (0.30, -0.42):
        tube(gm, [(-0.69, y0 + 0.30, z), (-0.66, yb + 0.07, z), (0.66, yb + 0.07, z), (0.69, y0 + 0.30, z)], 0.09, 0.03, "strap", up=Vector((0, 0, 1)))
        box(gm, (0.0, yb + 0.10, z), (0.16, 0.05, 0.13), "buckle")
    for sx in (-1, 1):
        pts = [(sx * 0.40, y0 + 0.05, 0.62), (sx * 0.42, 0.30, 1.06), (sx * 0.42, 0.0, 1.12), (sx * 0.42, -0.34, 1.07), (sx * 0.42, -0.535, 0.80), (sx * 0.42, -0.545, 0.25), (sx * 0.44, -0.54, -0.05)]
        tube(gm, pts, 0.16, 0.035, "strap", up=Vector((sx, 0, 0)))
    tube(gm, [(-0.42, -0.565, 0.56), (0.42, -0.565, 0.56)], 0.07, 0.025, "strap", up=Vector((0, -1, 0)) if False else Vector((0, 0, 1)))
    box(gm, (0, -0.59, 0.56), (0.14, 0.03, 0.10), "buckle")
    if it["Id"] == "Backpack_Thunder":   # neon bolt on the pocket
        bolt = [(-0.10, 0.08), (0.14, 0.08), (0.02, -0.12), (0.16, -0.12), (-0.12, -0.50), (-0.02, -0.22), (-0.16, -0.22)]
        slab(ng, [(x, z) for x, z in bolt], yb + 0.155, yb + 0.175, "n", xf=lambda a, b, d: (a, d, b))
    if it["shape"] == "wings":
        for sx in (-1, 1):
            out = [(0.50, 0.55), (0.95, 0.95), (1.45, 1.20), (1.30, 0.85), (1.55, 0.75), (1.25, 0.45), (1.40, 0.25), (1.05, 0.10), (1.10, -0.15), (0.50, 0.0)]
            slab(gm, [(sx * x, z) for x, z in out], y0 + 0.30, y0 + 0.36, "wing", xf=lambda a, b, d: (a, d + 0.25 * max(0, abs(a) - 0.5), b))
            edge = [(0.52, 0.56), (0.95, 0.96), (1.45, 1.21)]
            tube(ng, [(sx * x, y0 + 0.33 + 0.25 * max(0, x - 0.5), z + 0.01) for x, z in edge], 0.05, 0.08, "n", up=Vector((0, 1, 0)))
    return gm, ng


# ------------------------------------------------------------------ mittens
def mitt(it, side):
    """side +1 = left hand (Blender +X), -1 = right hand"""
    gm = GM(it["pal"].keys()); ng = GM(); cx = 1.5 * side
    lv = [(-1.30, 0.42, 0.46), (-1.24, 0.60, 0.64), (-1.08, 0.64, 0.68), (-0.80, 0.62, 0.66), (-0.74, 0.60, 0.64), (-0.70, 0.66, 0.70), (-0.44, 0.69, 0.73), (-0.42, 0.64, 0.68)]
    rings = [[(cx + x, y, z) for x, y in rrect(hw, hd, 16, 3.4)] for z, hw, hd in lv]
    def swf(i, j, p):
        if j >= 4: return "cuff"
        if j < 3 and (p.x - cx) * side < -0.25: return "palm"
        return "main"
    loft(gm, rings, swf, "main", "cuff")
    # thumb on the inner (body) side, slightly forward
    tx = cx - side * 0.60
    tr = [[(tx - side * 0.14 + x, -0.24 + y, z) for x, y in rrect(hw, hd, 10, 3.0)] for z, hw, hd in ((-1.20, 0.12, 0.14), (-1.13, 0.24, 0.24), (-0.86, 0.25, 0.25), (-0.72, 0.14, 0.16))]
    tr = [[(cx - side * 0.50 + (x - (cx - side * 0.50)) * 1.0 - side * 0.06 * (k in (1, 2)), y, z) for (x, y, z) in r] for k, r in enumerate(tr)]
    loft(gm, tr, lambda i, j, p: "thumb", "thumb", "thumb")
    if it.get("neon"):
        ring = [Vector((cx + x, y, -0.57)) for x, y in rrect(0.70, 0.74, 16, 3.4)]
        ring_ribbon(ng, ring, 0.06, 0.02)
    return gm, ng


# ------------------------------------------------------------------ buffs / scarf
def buff(it):
    gm = GM(it["pal"].keys()); ng = GM(); pat = it.get("pattern"); N = 18
    def zt(a): return 1.50 + 0.10 * (1 - math.cos(a)) / 2   # front (a=0 at -Y) lower, back higher
    lv = [(0.0, 0.70, 0.045), (0.25, 0.665, 0.04), (0.55, 0.64, 0.025), (0.85, 0.625, 0.01), (1.0, 0.615, 0.0)]
    def ring(t, r, fold, inset=0.0):
        pts = []
        for i in range(N):
            a = 2 * math.pi * i / N; rr = (r - inset) * (1 + fold * math.cos(6 * a + 1.3))
            z = 1.02 + (zt(a) - 1.02) * t
            pts.append((rr * math.sin(a), -rr * math.cos(a), z))
        return pts
    outer = [[gm.vert(p) for p in ring(t, r, f)] for t, r, f in lv]
    inner = [[gm.vert(p) for p in ring(t, r, f, 0.05)] for t, r, f in lv]
    def swf(i, j):
        if pat == "trees": return "band" if (j == 1 and i % 2 == 0) or (j == 2 and i % 2 == 1) else "main"
        if pat == "stripes": return "band" if j in (0, 2) else "main"
        if pat == "aurora": return "band" if j == 1 else "main"
        return "main"
    grid_quads(gm, outer, True, swf)
    grid_quads(gm, list(reversed(inner)), True, lambda i, j: "inner")
    for i in range(N):
        k = (i + 1) % N
        gm.quad(outer[-1][i], outer[-1][k], inner[-1][k], inner[-1][i], "main")
        gm.quad(inner[0][i], inner[0][k], outer[0][k], outer[0][i], "inner")
    if it["shape"] == "scarf":   # knot + tail hanging down the back, slightly blown sideways
        box(gm, (0.18, 0.66, 1.20), (0.26, 0.14, 0.22), "main", bev=0.05)
        pts = [(0.20, 0.72, 1.16), (0.30, 0.84, 0.85), (0.36, 0.92, 0.50), (0.48, 1.02, 0.18), (0.62, 1.12, -0.10)]
        tube(gm, pts, 0.30, 0.05, "tail", up=Vector((0, 1, 0.2)))
        ring_n = [Vector(p) for p in ring(0.25, 0.70, 0.0)]
        ring_ribbon(ng, ring_n, 0.05, 0.02)
    return gm, ng


# ------------------------------------------------------------------ board parts
def binding_pair(bd):
    """two bindings at FOOT_Y with stance angles, on top of Rookie deck (z from kick profile)"""
    import boards_build as BB; importlib.reload(BB)
    gm = GM(bd["pal"].keys()); ng = GM(); names = list(bd["pal"].keys())
    # reuse the board binding geometry, swapping the swatch mapping to our palette cells
    oldSW, olduv = S.SW, S.swatch_uv
    S.SW = {n: i for i, n in enumerate(names)}
    S.swatch_uv = lambda k: ((k % G.CELLS + 0.5) / G.CELLS, 1 - (k // G.CELLS + 0.5) / G.CELLS)
    try:
        mb = BB.MB(); b = S.BY_ID["Rookie"]; f = S.kick_profile(b); zb = lambda y: f(y) + BB.TOPZ - 0.004
        for y, ang in ((S.FOOT_Y, S.STANCE[0]), (-S.FOOT_Y, S.STANCE[1])):
            BB.binding(mb, y, zb(y), ang, bd["hb"] > 0.40)
            if bd["hb"] > 0.43:   # taller highback cap
                a = math.radians(ang)
                xf = lambda p, a=a, y=y: BB._xf(p, a, 0.0, y, zb(y))
                BB.arc_shell(mb, -0.28, 0.215, 0.26, math.radians(130), math.radians(230), 5, 0.10 + 0.36, lambda t: 0.08 * math.sin(math.pi * t), "bhigh", xf)
            if bd.get("neon"):
                a = math.radians(ang); xf = lambda p, a=a, y=y: Vector(BB._xf(p, a, 0.0, y, zb(y)))
                pts = [xf((-0.30 - 0.26 * math.cos(t) - 0.07, 0.26 * math.sin(t), 0.30)) for t in [math.radians(v) for v in (-55, -25, 0, 25, 55)]]
                tube(ng, pts, 0.05, 0.03, "n", up=Vector((0, 0, 1)))
    finally:
        S.SW, S.swatch_uv = oldSW, olduv
    return mb


# ------------------------------------------------------------------ assemble + bookkeeping
META = {}


def _finish(it_id, gm, ng, mat, coll, neon, att):
    body = gm.obj(it_id, mat, coll); objs = [body]
    if neon and ng.f:
        no = ng.obj(it_id + "_Neon", mat_neon(neon), coll, uv=False); objs.append(no)
    rec = {}
    for o in objs:
        vs = [Vector(v.co) for v in o.data.vertices]
        lo = Vector((min(v.x for v in vs), min(v.y for v in vs), min(v.z for v in vs))); hi = Vector((max(v.x for v in vs), max(v.y for v in vs), max(v.z for v in vs)))
        c = (lo + hi) / 2
        rec[o.name] = dict(tris=sum(len(p.vertices) - 2 for p in o.data.polygons), center_rbx=to_rbx(c - att), size_rbx=[round(hi.x - lo.x, 4), round(hi.z - lo.z, 4), round(hi.y - lo.y, 4)])
    return objs, rec


def build_item(it):
    coll = _coll("Gear_" + it["Id"]); mat = mat_pal(it["Id"], os.path.join(OUT, it["Id"] + "_pal.png"))
    cat = it["Cat"]; neon = it.get("neon")
    if cat == "Helmets": gm, ng = helmet(it)
    elif cat == "Goggles": gm, ng = goggles(it)
    elif cat == "Backpacks": gm, ng = backpack(it)
    elif cat == "Neck": gm, ng = buff(it)
    if cat == "Gloves":
        objs, rec = [], {}
        for side, nm, att in ((1, "_L", "LeftGripAttachment"), (-1, "_R", "RightGripAttachment")):
            gm, ng = mitt(it, side)
            o, r = _finish(it["Id"] + nm, gm, ng, mat, coll, neon, ATT[att]); objs += o
            for k, v in r.items(): v["att"] = att
            rec.update(r)
    else:
        objs, rec = _finish(it["Id"], gm, ng, mat, coll, neon, ATT[it["Att"]])
        for v in rec.values(): v["att"] = it["Att"]
    META[it["Id"]] = dict(meta={k: it[k] for k in ("Id", "Name", "Cat", "Rarity", "Set")}, neon=neon, parts=rec)
    return {k: v["tris"] for k, v in rec.items()}


def build_boardparts():
    import boards_build as BB; importlib.reload(BB)
    coll = _coll("BoardParts"); res = {}
    for bid in G.STARTER_BOARDS:
        b = S.BY_ID[bid]
        for g in G.GRAPHICS:
            nm = "Deck_%s_%s" % (bid, g)
            mb = BB.MB(); BB.build_deck(mb, b)
            m = bpy.data.materials.get("M_" + nm) or bpy.data.materials.new("M_" + nm)
            m.use_nodes = True; nt = m.node_tree; nt.nodes.clear()
            out = nt.nodes.new("ShaderNodeOutputMaterial"); bs = nt.nodes.new("ShaderNodeBsdfPrincipled"); tx = nt.nodes.new("ShaderNodeTexImage")
            p = os.path.join(OUTB, nm + ".png"); img = bpy.data.images.get(nm + ".png")
            if img: img.filepath = p; img.reload()
            else: img = bpy.data.images.load(p)
            tx.image = img; nt.links.new(tx.outputs["Color"], bs.inputs["Base Color"]); bs.inputs["Roughness"].default_value = 0.42
            nt.links.new(bs.outputs[0], out.inputs[0])
            o = mb.to_object(nm, m, coll); o["sb_gear"] = 1
            _clean(o); res[nm] = _rec(o)
    for bd in G.BINDINGS:
        mat = mat_pal(bd["Id"], os.path.join(OUTB, bd["Id"] + "_pal.png"))
        ngm = GM(); mb = binding_pair_with_neon(bd, ngm)
        o = mb.to_object(bd["Id"], mat, coll); o["sb_gear"] = 1; _clean(o); res[bd["Id"]] = _rec(o)
        if bd.get("neon") and ngm.f:
            no = ngm.obj(bd["Id"] + "_Neon", mat_neon(bd["neon"]), coll, uv=False); res[no.name] = _rec(no)
    META["BoardParts"] = res
    return {k: v["tris"] for k, v in res.items()}


def binding_pair_with_neon(bd, ngm):
    import boards_build as BB
    names = list(bd["pal"].keys()); oldSW, olduv = S.SW, S.swatch_uv
    S.SW = {n: i for i, n in enumerate(names)}
    S.swatch_uv = lambda k: ((k % G.CELLS + 0.5) / G.CELLS, 1 - (k // G.CELLS + 0.5) / G.CELLS)
    try:
        mb = BB.MB(); b = S.BY_ID["Rookie"]; f = S.kick_profile(b); zb = lambda y: f(y) + BB.TOPZ - 0.004
        for y, ang in ((S.FOOT_Y, S.STANCE[0]), (-S.FOOT_Y, S.STANCE[1])):
            a = math.radians(ang); xf = (lambda p, a=a, y=y: BB._xf(p, a, 0.0, y, zb(y)))
            BB.binding(mb, y, zb(y), ang, bd["hb"] > 0.40)
            if bd["hb"] > 0.43:
                BB.arc_shell(mb, -0.30, 0.215, 0.255, math.radians(125), math.radians(235), 5, 0.10 + 0.40, lambda t: 0.07 * math.sin(math.pi * t) + 0.02, "bhigh", xf)
            if bd.get("carbon"):
                for k in range(3): BB.box(mb, 0.02 + 0.28 * (k - 1), 0, 0.05, 0.16, 0.36, 0.006, "weave", xf)
            if bd.get("neon"):
                xv = lambda p, a=a, y=y: Vector(BB._xf(p, a, 0.0, y, zb(y)))
                pts = [xv((-0.28 + 0.262 * math.cos(t), 0.262 * math.sin(t), 0.32)) for t in [math.radians(v) for v in (125, 150, 180, 210, 235)]]
                tube(ngm, pts, 0.06, 0.03, "n", up=Vector((0, 0, 1)))
                for (sx, hw) in ((-0.06, 0.17), (0.36, 0.11)):
                    tube(ngm, [xv((sx, -0.20, 0.07)), xv((sx, 0.0, 0.07 + (0.25 if sx < 0 else 0.14) + 0.045)), xv((sx, 0.20, 0.07))], hw * 0.5, 0.012, "n", up=Vector((0, 0, 1)))
    finally:
        S.SW, S.swatch_uv = oldSW, olduv
    return mb


def _clean(o):
    me = o.data; bm = bmesh.new(); bm.from_mesh(me)
    bmesh.ops.remove_doubles(bm, verts=bm.verts, dist=1e-5); bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
    bm.to_mesh(me); bm.free()
    for p in me.polygons: p.use_smooth = False


def _rec(o):
    vs = [Vector(v.co) for v in o.data.vertices]
    lo = Vector((min(v.x for v in vs), min(v.y for v in vs), min(v.z for v in vs))); hi = Vector((max(v.x for v in vs), max(v.y for v in vs), max(v.z for v in vs)))
    return dict(tris=sum(len(p.vertices) - 2 for p in o.data.polygons), center_rbx=to_rbx((lo + hi) / 2), size_rbx=[round(hi.x - lo.x, 4), round(hi.z - lo.z, 4), round(hi.y - lo.y, 4)])


def clear_gear():
    for o in list(bpy.data.objects):
        if o.get("sb_gear") is not None or o.get("sb_mq"): bpy.data.objects.remove(o, do_unlink=True)
    for c in list(bpy.data.collections):
        if c.name.startswith("Gear_") or c.name in ("BoardParts", "Mannequin"): bpy.data.collections.remove(c)
    for m in list(bpy.data.meshes):
        if m.users == 0: bpy.data.meshes.remove(m)


def build_all(only=None):
    clear_gear(); build_mannequin(); out = {}
    for it in G.ITEMS:
        if only and it["Id"] not in only: continue
        out[it["Id"]] = build_item(it)
    if not only: out["BoardParts"] = build_boardparts()
    with open(os.path.join(OUT, "gear_meta.json"), "w") as f: json.dump(META, f, indent=1)
    return out


# ------------------------------------------------------------------ export (one FBX per category; meshes keep world placement)
CAT_FBX = {"Helmets": "Gear_Helmets", "Goggles": "Gear_Goggles", "Backpacks": "Gear_Backpacks", "Gloves": "Gear_Gloves", "Neck": "Gear_Neck"}


def _export(objs, path):
    bpy.ops.object.select_all(action="DESELECT")
    for o in objs: o.hide_set(False); o.select_set(True)
    bpy.context.view_layer.objects.active = objs[0]
    bpy.ops.export_scene.fbx(filepath=path, use_selection=True, object_types={"MESH"}, apply_scale_options="FBX_SCALE_UNITS",
                             axis_forward="-Z", axis_up="Y", mesh_smooth_type="FACE", path_mode="COPY", embed_textures=True,
                             bake_space_transform=False, use_triangles=True)


def export_all():
    res = {}
    for cat, fn in CAT_FBX.items():
        objs = [o for o in bpy.data.objects if o.get("sb_gear") and o.users_collection and o.users_collection[0].name.startswith("Gear_")
                and G.BY_ID.get(o.users_collection[0].name[5:], {}).get("Cat") == cat]
        p = os.path.join(OUT, fn + ".fbx"); _export(objs, p); res[fn] = (len(objs), os.path.getsize(p))
    for bid in G.STARTER_BOARDS:
        objs = [o for o in bpy.data.collections["BoardParts"].objects if o.name.startswith("Deck_" + bid)]
        if bid == "Rookie": objs += [o for o in bpy.data.collections["BoardParts"].objects if o.name.startswith("Binding_")]
        p = os.path.join(OUTB, "BoardParts_%s.fbx" % bid); _export(objs, p); res["BoardParts_" + bid] = (len(objs), os.path.getsize(p))
    return res


def save_blend():
    bpy.ops.wm.save_as_mainfile(filepath=os.path.join(OUT, "gear.blend"))
