# BladeArena knife v2 — hand-painted RA-style helpers. Blender 5.x. Run via exec().
import bpy, bmesh, math
from mathutils import Vector, Matrix

ROOT = r"C:\Projects\Roblox\BladeArena"
OUT_TEX = ROOT + r"\assets\models\knife_v2"

def srgb(h):
    h = h.lstrip('#'); c = [int(h[i:i + 2], 16) / 255 for i in (0, 2, 4)]
    return tuple(((x + 0.055) / 1.055) ** 2.4 if x > 0.04045 else x / 12.92 for x in c)

# slot order is fixed for every knife
SLOTS = ["INK", "BRASS", "NAVY", "STEEL", "WHITE", "WRAP", "RED", "GUN"]
INK, BRASS, NAVY, STEEL, WHITE, WRAP, RED, GUN = range(8)
PAL = {
    "INK":   ("#120E26", "#120E26", "#1C1838", "#1C1838"),
    "BRASS": ("#9A3E08", "#E8941A", "#FFD447", "#FFF6B0"),
    "NAVY":  ("#0E1840", "#22409C", "#4472DE", "#9CC0FF"),
    "STEEL": ("#5E6A8A", "#B4C0DA", "#F0F5FF", "#FFFFFF"),
    "WHITE": ("#8C96B6", "#D8DFEE", "#FFFFFF", "#FFFFFF"),
    "WRAP":  ("#5C3A22", "#AE7E4E", "#E6C48E", "#F8E2B4"),
    "RED":   ("#5E0A14", "#C41C2A", "#FF4E4A", "#FFB09A"),
    "GUN":   ("#1A1E30", "#363E5A", "#5E6A90", "#A6B4DC"),
}
INK_COL = PAL["INK"][0]
L_DIR = Vector((0.42, 0.58, 0.70)).normalized()

# ---------------- scene / objects ----------------
def coll(name):
    c = bpy.data.collections.get(name)
    if not c:
        c = bpy.data.collections.new(name); bpy.context.scene.collection.children.link(c)
    return c

def new_obj(name, me, c=None):
    old = bpy.data.objects.get(name)
    if old: bpy.data.objects.remove(old, do_unlink=True)
    ob = bpy.data.objects.new(name, me)
    (c or bpy.context.scene.collection).objects.link(ob)
    return ob

class Kit:
    """Collects parts of one knife. parts -> body, hull flag -> outline shell, glow parts -> neon mesh."""
    def __init__(self, tag):
        self.tag = tag; self.parts = []; self.hull = []; self.glow = []; self.n = 0
        self.c = coll(f"KV2_{tag}"); self.mats = paint_mats()
    def _mk(self, verts, faces, fmats, hull, glow, smooth_angle=40):
        self.n += 1
        bm = bmesh.new()
        vs = [bm.verts.new(v) for v in verts]
        for f, m in zip(faces, fmats):
            try:
                ff = bm.faces.new([vs[i] for i in f]); ff.material_index = m
            except ValueError:
                pass
        bmesh.ops.remove_doubles(bm, verts=bm.verts, dist=1e-6)
        bmesh.ops.dissolve_degenerate(bm, edges=bm.edges, dist=1e-6)
        bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
        lim = math.radians(smooth_angle)
        for e in bm.edges:
            e.smooth = not (len(e.link_faces) != 2 or e.calc_face_angle(0) > lim or
                            len({f.material_index for f in e.link_faces}) > 1)
        for f in bm.faces: f.smooth = True
        me = bpy.data.meshes.new(f"{self.tag}_p{self.n}")
        bm.to_mesh(me); bm.free()
        for m in self.mats: me.materials.append(m)
        ob = new_obj(f"{self.tag}_p{self.n}", me, self.c)
        if glow:
            self.glow.append(ob)
        else:
            self.parts.append(ob)
            if hull: self.hull.append(ob)
        return ob

    # ---- generic loft: rings = list of lists of 3D points (same count); seg_mat(i) per ring segment
    def loft(self, rings, seg_mat, cap0=None, cap1=None, closed=False, hull=True, glow=False, sa=40):
        n = len(rings[0]); verts = []; faces = []; fm = []
        for r in rings: verts += [tuple(p) for p in r]
        R = len(rings)
        pairs = [(k, k + 1) for k in range(R - 1)] + ([(R - 1, 0)] if closed else [])
        for a, b in pairs:
            for i in range(n):
                j = (i + 1) % n
                faces.append((a * n + i, b * n + i, b * n + j, a * n + j)); fm.append(seg_mat(i) if callable(seg_mat) else seg_mat)
        if cap0 is not None and not closed:
            faces.append(tuple(reversed(range(0, n)))); fm.append(cap0)
        if cap1 is not None and not closed:
            faces.append(tuple(range((R - 1) * n, R * n))); fm.append(cap1)
        return self._mk(verts, faces, fm, hull, glow, sa)

    # ---- blade along a 2D path. path(t)->(x,y); sec(t)->[(u,z,mat_of_segment_to_next)]
    def blade(self, path, ts, sec, hull=True, glow=False, cap0=None):
        rings = []; mats = None
        for t in ts:
            d = 1e-4
            p0 = Vector(path(max(0, t - d))); p1 = Vector(path(min(1, t + d)))
            T = (p1 - p0).normalized(); Nn = Vector((T.y, -T.x))
            c = Vector(path(t)); s = sec(t)
            rings.append([(c.x + u * Nn.x, c.y + u * Nn.y, z) for (u, z, m) in s])
            if mats is None: mats = [m for (u, z, m) in s]
        return self.loft(rings, lambda i: mats[i], cap0=cap0, cap1=None, hull=hull, glow=glow)

    # ---- tube along Y with optional ink chamfer ends; sec(n, rx, rz) ring; tilt: y += tilt*x
    def tube(self, y0, y1, rx, rz=None, mat=BRASS, n=12, ch=0.0007, ink=True, cx=0.0, tilt=0.0, hull=True, glow=False, bulge=0.0, rot=None):
        rz = rz or rx
        rot = math.pi / n if rot is None else rot
        def rr(y, r1, r2):
            return [(cx + r1 * math.cos(rot + 2 * math.pi * k / n), y + tilt * r1 * math.cos(rot + 2 * math.pi * k / n),
                     r2 * math.sin(rot + 2 * math.pi * k / n)) for k in range(n)]
        if ink:
            if bulge:
                st = [(y0, rx - ch, rz - ch), (y0 + ch, rx, rz), (0.5 * (y0 + y1), rx + bulge, rz + bulge), (y1 - ch, rx, rz), (y1, rx - ch, rz - ch)]
                segm = [INK, mat, mat, INK]
            else:
                st = [(y0, rx - ch, rz - ch), (y0 + ch, rx, rz), (y1 - ch, rx, rz), (y1, rx - ch, rz - ch)]
                segm = [INK, mat, INK]
        else:
            st = [(y0, rx, rz), (y1, rx, rz)]; segm = [mat]
        rings = [rr(y, a, b) for (y, a, b) in st]
        # loft with per-station-segment material
        n_ = n; verts = []; faces = []; fm = []
        for r in rings: verts += r
        for k in range(len(rings) - 1):
            for i in range(n_):
                j = (i + 1) % n_
                faces.append((k * n_ + i, (k + 1) * n_ + i, (k + 1) * n_ + j, k * n_ + j)); fm.append(segm[k])
        faces.append(tuple(reversed(range(n_)))); fm.append(INK if ink else mat)
        faces.append(tuple(range((len(rings) - 1) * n_, len(rings) * n_))); fm.append(INK if ink else mat)
        return self._mk(verts, faces, fm, hull, glow)

    # ---- slab: 2D poly (XY, CCW) extruded symmetric in Z (zc +- h) with ink chamfers top/bottom
    def slab(self, poly, h, ch=0.0008, mat=BRASS, side=None, zc=0.0, hull=True, glow=False, ink=True):
        side = mat if side is None else side
        if ink and ch > 0:
            ins = inset(poly, ch)
            rings = [[(x, y, zc - h) for x, y in ins], [(x, y, zc - h + ch) for x, y in poly],
                     [(x, y, zc + h - ch) for x, y in poly], [(x, y, zc + h) for x, y in ins]]
            segs = [INK, side, INK]
        else:
            rings = [[(x, y, zc - h) for x, y in poly], [(x, y, zc + h) for x, y in poly]]; segs = [side]
        n = len(poly); verts = []; faces = []; fm = []
        for r in rings: verts += r
        for k in range(len(rings) - 1):
            for i in range(n):
                j = (i + 1) % n
                faces.append((k * n + i, k * n + j, (k + 1) * n + j, (k + 1) * n + i)); fm.append(segs[k])
        faces.append(tuple(reversed(range(n)))); fm.append(mat)
        faces.append(tuple(range((len(rings) - 1) * n, len(rings) * n))); fm.append(mat)
        return self._mk(verts, faces, fm, hull, glow)

    # ---- plate lying on surface z=z0 (and mirrored at -z0): ink side walls + top
    def plate(self, poly, z0, h=0.0008, ch=0.0006, mat=BRASS, both=True, hull=False, glow=False, ink=True, sink=0.0004):
        out = []
        for s in ((1, -1) if both else (1,)):
            zb = s * (z0 - sink); zt = s * (z0 + h)
            top = inset(poly, ch) if (ink and ch > 0) else poly
            mid = [(x, y, s * (z0 + h * 0.35)) for x, y in poly]
            rings = [[(x, y, zb) for x, y in poly], mid, [(x, y, zt) for x, y in top]]
            n = len(poly); verts = []; faces = []; fm = []
            for r in rings: verts += r
            sm = INK if ink else mat
            for k in range(2):
                for i in range(n):
                    j = (i + 1) % n
                    faces.append((k * n + i, k * n + j, (k + 1) * n + j, (k + 1) * n + i)); fm.append(sm)
            faces.append(tuple(reversed(range(n)))); fm.append(sm)
            faces.append(tuple(range(2 * n, 3 * n))); fm.append(mat)
            out.append(self._mk(verts, faces, fm, hull, glow))
        return out

    # ---- ring slab around Z axis at (cx,cy): annulus with ink chamfers (pommel rings, washers, finger ring)
    def ring(self, cx, cy, ro, ri, h, ch=0.0007, mat=BRASS, inner=None, n=20, zc=0.0, hull=True, glow=False, ink=True, sx=1.0):
        inner = mat if inner is None else inner
        if ink:
            sec = [(ro - ch, h, INK), (ro, h - ch, mat), (ro, -h + ch, INK), (ro - ch, -h, mat), (ri + ch, -h, INK),
                   (ri, -h + ch, inner), (ri, h - ch, INK), (ri + ch, h, mat)]
        else:
            sec = [(ro, h, mat), (ro, -h, mat), (ri, -h, inner), (ri, h, mat)]
        rings = []
        for k in range(n):
            a = 2 * math.pi * k / n
            rings.append([(cx + r * math.cos(a) * sx, cy + r * math.sin(a), zc + z) for (r, z, m) in sec])
        mats = [m for (r, z, m) in sec]
        return self.loft(rings, lambda i: mats[i], closed=True, hull=hull, glow=glow)

    def disc(self, cx, cy, r, z0, h=0.001, ch=0.0005, mat=BRASS, n=10, both=True, ink=True, glow=False):
        poly = [(cx + r * math.cos(2 * math.pi * k / n), cy + r * math.sin(2 * math.pi * k / n)) for k in range(n)]
        return self.plate(poly, z0, h, ch, mat, both=both, ink=ink, glow=glow)

    def ribbon(self, pts, w, z0, h=0.0003, mat=INK, both=True, ink=False):
        L = []; R = []
        for i, p in enumerate(pts):
            a = Vector(pts[max(0, i - 1)]); b = Vector(pts[min(len(pts) - 1, i + 1)])
            d = (b - a).normalized(); nn = Vector((-d.y, d.x)) * (w / 2)
            L.append((p[0] + nn.x, p[1] + nn.y)); R.append((p[0] - nn.x, p[1] - nn.y))
        poly = R + L[::-1]
        if area(poly) < 0: poly = poly[::-1]
        return self.plate(poly, z0, h, 0.0, mat, both=both, ink=ink)

def area(poly):
    return 0.5 * sum(poly[i][0] * poly[(i + 1) % len(poly)][1] - poly[(i + 1) % len(poly)][0] * poly[i][1] for i in range(len(poly)))

def inset(poly, d):
    if area(poly) < 0: d = -d
    n = len(poly); out = []
    for i in range(n):
        p0 = Vector(poly[i - 1]); p1 = Vector(poly[i]); p2 = Vector(poly[(i + 1) % n])
        e1 = (p1 - p0).normalized(); e2 = (p2 - p1).normalized()
        n1 = Vector((-e1.y, e1.x)); n2 = Vector((-e2.y, e2.x))
        bis = n1 + n2
        if bis.length < 1e-6: bis = n1
        bis.normalize()
        c = max(0.35, bis.dot(n1))
        q = p1 + bis * (d / c)
        out.append((q.x, q.y))
    return out

def circle(cx, cy, r, n=12, sx=1.0, a0=0.0):
    return [(cx + r * sx * math.cos(a0 + 2 * math.pi * k / n), cy + r * math.sin(a0 + 2 * math.pi * k / n)) for k in range(n)]

def stadium(x0, y0, x1, y1, r, n=5):
    """capsule from (x0,y0) to (x1,y1) (along Y mostly), radius r, CCW."""
    a = Vector((x0, y0)); b = Vector((x1, y1)); d = (b - a).normalized(); nn = Vector((-d.y, d.x))
    ang = math.atan2(d.y, d.x); pts = []
    for k in range(n + 1):
        t = ang - math.pi / 2 + math.pi * k / n; pts.append((b.x + r * math.cos(t), b.y + r * math.sin(t)))
    for k in range(n + 1):
        t = ang + math.pi / 2 + math.pi * k / n; pts.append((a.x + r * math.cos(t), a.y + r * math.sin(t)))
    return pts

# ---------------- assembling ----------------
def join(objs, name, c):
    objs = [o for o in objs if o]
    with bpy.context.temp_override(active_object=objs[0], selected_editable_objects=objs, object=objs[0]):
        bpy.ops.object.join()
    ob = objs[0]; ob.name = name; ob.data.name = name
    return ob

def tris(ob):
    return sum(len(p.vertices) - 2 for p in ob.data.polygons)

def make_hull(src_objs, name, t, c, mat):
    objs = []
    for o in src_objs:
        d = o.copy(); d.data = o.data.copy(); c.objects.link(d); objs.append(d)
    h = join(objs, name, c)
    bm = bmesh.new(); bm.from_mesh(h.data)
    bm.normal_update()
    disp = {}
    for v in bm.verts:
        vn = v.normal.copy()
        k = 1.0
        if v.link_faces:
            m = min(max(0.2, vn.dot(f.normal)) for f in v.link_faces); k = min(2.2, 1.0 / m)
        disp[v] = vn * t * k
    for v, dv in disp.items(): v.co += dv
    for f in bm.faces: f.normal_flip(); f.material_index = 0; f.smooth = False
    bm.to_mesh(h.data); bm.free()
    h.data.materials.clear(); h.data.materials.append(mat)
    for p in h.data.polygons: p.use_smooth = False
    return h

def outline_mat():
    m = bpy.data.materials.get("KV2_Outline") or bpy.data.materials.new("KV2_Outline")
    m.use_nodes = True; nt = m.node_tree; nt.nodes.clear(); N = nt.nodes; L = nt.links.new
    out = N.new('ShaderNodeOutputMaterial')
    em = N.new('ShaderNodeEmission'); em.inputs['Color'].default_value = (*srgb(INK_COL), 1)
    tr = N.new('ShaderNodeBsdfTransparent'); geo = N.new('ShaderNodeNewGeometry')
    mx = N.new('ShaderNodeMixShader'); L(geo.outputs['Backfacing'], mx.inputs[0]); L(em.outputs[0], mx.inputs[1]); L(tr.outputs[0], mx.inputs[2])
    L(mx.outputs[0], out.inputs[0])
    m.use_backface_culling = True
    try: m.surface_render_method = 'DITHERED'
    except Exception: pass
    return m

def glow_mat(col="#38E6FF"):
    m = bpy.data.materials.get("KV2_Glow") or bpy.data.materials.new("KV2_Glow")
    m.use_nodes = True; nt = m.node_tree; nt.nodes.clear(); N = nt.nodes; L = nt.links.new
    out = N.new('ShaderNodeOutputMaterial'); em = N.new('ShaderNodeEmission')
    lw = N.new('ShaderNodeLayerWeight'); lw.inputs['Blend'].default_value = 0.35
    mix = N.new('ShaderNodeMix'); mix.data_type = 'RGBA'
    mix.inputs['A'].default_value = (*srgb(col), 1); mix.inputs['B'].default_value = (*srgb('#B8FBFF'), 1)
    L(lw.outputs['Facing'], mix.inputs['Factor']); L(mix.outputs['Result'], em.inputs['Color'])
    em.inputs['Strength'].default_value = 1.6
    L(em.outputs[0], out.inputs[0])
    return m

# ---------------- hand-painted bake material ----------------
def paint_mat(slot):
    name = f"KV2_Paint_{slot}"
    m = bpy.data.materials.get(name) or bpy.data.materials.new(name)
    m.use_nodes = True; nt = m.node_tree; nt.nodes.clear(); N = nt.nodes; Lk = nt.links.new
    out = N.new('ShaderNodeOutputMaterial'); em = N.new('ShaderNodeEmission'); em.name = "EM"; Lk(em.outputs[0], out.inputs[0])
    dark, mid, light, edge = [srgb(h) for h in PAL[slot]]
    final = N.new('ShaderNodeMix'); final.data_type = 'RGBA'; final.name = "PAINT"; final.inputs['Factor'].default_value = 0
    if slot == "INK":
        final.inputs['A'].default_value = (*dark, 1); Lk(final.outputs['Result'], em.inputs['Color']); return m
    tc = N.new('ShaderNodeTexCoord'); geo = N.new('ShaderNodeNewGeometry')
    bev = N.new('ShaderNodeBevel'); bev.inputs['Radius'].default_value = 0.0009; bev.samples = 8
    bev2 = N.new('ShaderNodeBevel'); bev2.inputs['Radius'].default_value = 0.010; bev2.samples = 8
    # light term from softened normal, |z| so both faces of the knife read the same
    sn = N.new('ShaderNodeSeparateXYZ'); Lk(bev2.outputs[0], sn.inputs[0])
    az = N.new('ShaderNodeMath'); az.operation = 'ABSOLUTE'; Lk(sn.outputs['Z'], az.inputs[0])
    cn = N.new('ShaderNodeCombineXYZ'); Lk(sn.outputs['X'], cn.inputs['X']); Lk(sn.outputs['Y'], cn.inputs['Y']); Lk(az.outputs[0], cn.inputs['Z'])
    ld = N.new('ShaderNodeVectorMath'); ld.operation = 'DOT_PRODUCT'; ld.inputs[1].default_value = L_DIR
    Lk(cn.outputs[0], ld.inputs[0])
    mr = N.new('ShaderNodeMapRange'); mr.inputs['From Min'].default_value = -0.15; mr.inputs['From Max'].default_value = 1.0
    Lk(ld.outputs['Value'], mr.inputs['Value'])
    # hand stroke noise (stretched along Y) shifts the ramp a little
    sc = N.new('ShaderNodeVectorMath'); sc.operation = 'MULTIPLY'; sc.inputs[1].default_value = (260, 55, 260)
    Lk(tc.outputs['Object'], sc.inputs[0])
    nz = N.new('ShaderNodeTexNoise'); nz.inputs['Scale'].default_value = 1.0; nz.inputs['Detail'].default_value = 3.0
    Lk(sc.outputs[0], nz.inputs['Vector'])
    nzr = N.new('ShaderNodeMapRange'); nzr.inputs['From Min'].default_value = 0.3; nzr.inputs['From Max'].default_value = 0.7
    nzr.inputs['To Min'].default_value = -0.07; nzr.inputs['To Max'].default_value = 0.07
    Lk(nz.outputs['Fac'], nzr.inputs['Value'])
    # broad painted sheen bands across the object (comic metal reflections)
    metal = slot in ("BRASS", "STEEL", "GUN")
    sd = N.new('ShaderNodeVectorMath'); sd.operation = 'DOT_PRODUCT'; sd.inputs[1].default_value = (95.0, 38.0, 0.0)
    Lk(tc.outputs['Object'], sd.inputs[0])
    ss = N.new('ShaderNodeMath'); ss.operation = 'SINE'; Lk(sd.outputs['Value'], ss.inputs[0])
    sa = N.new('ShaderNodeMath'); sa.operation = 'MULTIPLY'; sa.inputs[1].default_value = 0.22 if metal else 0.10
    Lk(ss.outputs[0], sa.inputs[0])
    ad0 = N.new('ShaderNodeMath'); ad0.operation = 'ADD'
    Lk(mr.outputs['Result'], ad0.inputs[0]); Lk(sa.outputs[0], ad0.inputs[1])
    ad = N.new('ShaderNodeMath'); ad.operation = 'ADD'; ad.use_clamp = True
    Lk(ad0.outputs[0], ad.inputs[0]); Lk(nzr.outputs['Result'], ad.inputs[1])
    ramp = N.new('ShaderNodeValToRGB'); cr = ramp.color_ramp; cr.interpolation = 'EASE'
    cr.elements[0].position = 0.18; cr.elements[0].color = (*dark, 1)
    e = cr.elements.new(0.55); e.color = (*mid, 1)
    cr.elements[1].position = 0.86; cr.elements[1].color = (*light, 1)
    Lk(ad.outputs[0], ramp.inputs['Fac'])
    col = ramp.outputs['Color']
    # light streak on curved/facing surfaces
    st = N.new('ShaderNodeMapRange'); st.inputs['From Min'].default_value = 0.90; st.inputs['From Max'].default_value = 0.95
    Lk(ld.outputs['Value'], st.inputs['Value'])
    if metal:   # sharp glint stripe on the sheen crest
        gl = N.new('ShaderNodeMapRange'); gl.inputs['From Min'].default_value = 0.93; gl.inputs['From Max'].default_value = 0.97
        Lk(ss.outputs[0], gl.inputs['Value'])
        gm = N.new('ShaderNodeMath'); gm.operation = 'MAXIMUM'; Lk(st.outputs['Result'], gm.inputs[0]); Lk(gl.outputs['Result'], gm.inputs[1])
        st = gm
    stm = N.new('ShaderNodeMix'); stm.data_type = 'RGBA'; Lk(st.outputs[0], stm.inputs['Factor'])
    Lk(col, stm.inputs['A']); stm.inputs['B'].default_value = (*edge, 1)
    col = stm.outputs['Result']
    # fine scratches (metals only)
    if slot in ("BRASS", "STEEL", "GUN"):
        sc2 = N.new('ShaderNodeVectorMath'); sc2.operation = 'MULTIPLY'; sc2.inputs[1].default_value = (900, 90, 900)
        Lk(tc.outputs['Object'], sc2.inputs[0])
        wv = N.new('ShaderNodeTexNoise'); wv.inputs['Scale'].default_value = 1.0; wv.inputs['Detail'].default_value = 1.0
        Lk(sc2.outputs[0], wv.inputs['Vector'])
        wr = N.new('ShaderNodeMapRange'); wr.inputs['From Min'].default_value = 0.70; wr.inputs['From Max'].default_value = 0.74
        wr.inputs['To Max'].default_value = 0.35
        Lk(wv.outputs['Fac'], wr.inputs['Value'])
        scm = N.new('ShaderNodeMix'); scm.data_type = 'RGBA'; Lk(wr.outputs['Result'], scm.inputs['Factor'])
        Lk(col, scm.inputs['A']); scm.inputs['B'].default_value = (*edge, 1); col = scm.outputs['Result']
    # painted edge highlight on convex edges (bevel normal deviation, suppressed in cavities)
    dt = N.new('ShaderNodeVectorMath'); dt.operation = 'DOT_PRODUCT'
    Lk(geo.outputs['Normal'], dt.inputs[0]); Lk(bev.outputs[0], dt.inputs[1])
    inv = N.new('ShaderNodeMath'); inv.operation = 'SUBTRACT'; inv.inputs[0].default_value = 1.0; Lk(dt.outputs['Value'], inv.inputs[1])
    eg = N.new('ShaderNodeMath'); eg.operation = 'MULTIPLY'; eg.use_clamp = True; eg.inputs[1].default_value = 40.0
    Lk(inv.outputs[0], eg.inputs[0])
    ao = N.new('ShaderNodeAmbientOcclusion'); ao.inputs['Distance'].default_value = 0.0012; ao.samples = 16; ao.only_local = True
    aop = N.new('ShaderNodeMath'); aop.operation = 'POWER'; aop.inputs[1].default_value = 6.0; Lk(ao.outputs['AO'], aop.inputs[0])
    em_e = N.new('ShaderNodeMath'); em_e.operation = 'MULTIPLY'; em_e.use_clamp = True
    Lk(eg.outputs[0], em_e.inputs[0]); Lk(aop.outputs[0], em_e.inputs[1])
    ed = N.new('ShaderNodeMix'); ed.data_type = 'RGBA'; Lk(em_e.outputs[0], ed.inputs['Factor'])
    Lk(col, ed.inputs['A']); ed.inputs['B'].default_value = (*edge, 1); col = ed.outputs['Result']
    # soft occlusion (painted shadow under parts)
    ao3 = N.new('ShaderNodeAmbientOcclusion'); ao3.inputs['Distance'].default_value = 0.005; ao3.samples = 16; ao3.only_local = True
    so = N.new('ShaderNodeMapRange'); so.inputs['From Min'].default_value = 0.35; so.inputs['From Max'].default_value = 1.0
    Lk(ao3.outputs['AO'], so.inputs['Value'])
    sm = N.new('ShaderNodeMix'); sm.data_type = 'RGBA'; Lk(so.outputs['Result'], sm.inputs['Factor'])
    sm.inputs['A'].default_value = (*[c * 0.45 for c in dark], 1); Lk(col, sm.inputs['B']); col = sm.outputs['Result']
    # ink contour in tight cavities (seams between parts)
    ao2 = N.new('ShaderNodeAmbientOcclusion'); ao2.inputs['Distance'].default_value = 0.0009; ao2.samples = 24; ao2.only_local = True
    cv = N.new('ShaderNodeMapRange'); cv.inputs['From Min'].default_value = 0.62; cv.inputs['From Max'].default_value = 0.78
    Lk(ao2.outputs['AO'], cv.inputs['Value'])
    final.inputs['A'].default_value = (*srgb(INK_COL), 1)
    Lk(cv.outputs['Result'], final.inputs['Factor']); Lk(col, final.inputs['B'])
    Lk(final.outputs['Result'], em.inputs['Color'])
    return m

def paint_mats():
    return [paint_mat(s) for s in SLOTS]

def uv_unwrap(ob, margin=0.004):
    """Smart-project, then park flat-ink faces in a small corner patch and repack the painted islands."""
    for o in bpy.context.view_layer.objects: o.select_set(False)
    bpy.context.view_layer.objects.active = ob; ob.select_set(True)
    bpy.ops.object.mode_set(mode='EDIT'); bpy.ops.mesh.select_all(action='SELECT')
    bpy.ops.uv.smart_project(angle_limit=math.radians(55), island_margin=margin, scale_to_bounds=True)
    bpy.ops.object.mode_set(mode='OBJECT')
    me = ob.data; bm = bmesh.new(); bm.from_mesh(me); uvl = bm.loops.layers.uv.active
    for f in bm.faces:
        ink = f.material_index == INK
        f.select = not ink
        for l in f.loops:
            if ink:
                u, v = l[uvl].uv; l[uvl].uv = (0.978 + 0.018 * u, 0.978 + 0.018 * v)
    bm.to_mesh(me); bm.free()
    bpy.ops.object.mode_set(mode='EDIT')
    ts = bpy.context.scene.tool_settings; ts.use_uv_select_sync = True
    bpy.ops.uv.pack_islands(rotate=True, margin=margin)
    bpy.ops.object.mode_set(mode='OBJECT')
    bm = bmesh.new(); bm.from_mesh(me); uvl = bm.loops.layers.uv.active
    for f in bm.faces:
        if f.material_index != INK:
            for l in f.loops:
                u, v = l[uvl].uv; l[uvl].uv = (u * 0.97, v * 0.97)
    bm.to_mesh(me); bm.free()

def bake_color(ob, name, size=2048, samples=32):
    sc = bpy.context.scene; sc.render.engine = 'CYCLES'
    try:
        prefs = bpy.context.preferences.addons['cycles'].preferences
        prefs.compute_device_type = 'OPTIX'; prefs.get_devices()
        for d in prefs.devices: d.use = True
        sc.cycles.device = 'GPU'
    except Exception: pass
    sc.cycles.samples = samples
    im = bpy.data.images.get(name)
    if im: bpy.data.images.remove(im)
    im = bpy.data.images.new(name, size, size, alpha=False)
    for m in [x for x in ob.data.materials if x]:
        nt = m.node_tree
        tn = nt.nodes.get("BAKE_T") or nt.nodes.new('ShaderNodeTexImage'); tn.name = "BAKE_T"; tn.image = im
        nt.nodes.active = tn
    sc.render.bake.margin = 8
    sc.cycles.bake_type = 'EMIT'
    for o in bpy.context.view_layer.objects: o.select_set(False)
    ob.select_set(True); bpy.context.view_layer.objects.active = ob
    bpy.ops.object.bake(type='EMIT')
    im.filepath_raw = OUT_TEX + rf"\{name}.png"; im.file_format = 'PNG'; im.save()
    return im

def final_mat(name, im):
    m = bpy.data.materials.get(name) or bpy.data.materials.new(name)
    m.use_nodes = True; nt = m.node_tree; nt.nodes.clear(); N = nt.nodes; L = nt.links.new
    out = N.new('ShaderNodeOutputMaterial'); p = N.new('ShaderNodeBsdfPrincipled')
    t = N.new('ShaderNodeTexImage'); t.image = im
    L(t.outputs['Color'], p.inputs['Base Color']); L(t.outputs['Color'], p.inputs['Emission Color'])
    p.inputs['Emission Strength'].default_value = 0.85
    p.inputs['Roughness'].default_value = 0.85; p.inputs['Metallic'].default_value = 0.0
    try: p.inputs['Specular IOR Level'].default_value = 0.03
    except Exception: pass
    L(p.outputs[0], out.inputs[0])
    return m

def preview_mat(name, im, lit=0.22):
    """Render-only material: baked paint shown as-is (like RA's painted weapons) + a little diffuse light."""
    m = bpy.data.materials.get(name) or bpy.data.materials.new(name)
    m.use_nodes = True; nt = m.node_tree; nt.nodes.clear(); N = nt.nodes; L = nt.links.new
    out = N.new('ShaderNodeOutputMaterial'); t = N.new('ShaderNodeTexImage'); t.image = im
    em = N.new('ShaderNodeEmission'); df = N.new('ShaderNodeBsdfDiffuse'); mx = N.new('ShaderNodeMixShader')
    L(t.outputs['Color'], em.inputs['Color']); L(t.outputs['Color'], df.inputs['Color'])
    mx.inputs[0].default_value = lit; L(em.outputs[0], mx.inputs[1]); L(df.outputs[0], mx.inputs[2])
    L(mx.outputs[0], out.inputs[0])
    return m

def use_preview(tag, on=True):
    body = bpy.data.objects[f"{tag}_Body"]; im = bpy.data.images[f"T_{tag}_v2_COLOR"]
    body.data.materials[0] = preview_mat(f"M_{tag}_v2_preview", im) if on else final_mat(f"M_{tag}_v2", im)
