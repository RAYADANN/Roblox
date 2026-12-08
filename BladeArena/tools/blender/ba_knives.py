import bpy, math
from mathutils import Vector, Matrix
exec(open(r"C:\Projects\Roblox\BladeArena\tools\blender\ba_lib.py").read())

BRASS = dict(dark=(0.30, 0.11, 0.015), light=(1.0, 0.62, 0.11), edge=(1.0, 0.92, 0.58), cav=(0.07, 0.025, 0.008), metal=0.3, rough=0.4)
BLUE = dict(dark=(0.004, 0.009, 0.035), light=(0.035, 0.085, 0.27), edge=(0.25, 0.50, 0.95), cav=(0.003, 0.004, 0.015), metal=0.1, rough=0.55)

def wrap_pattern(nt, col):
    N = nt.nodes; L = nt.links.new
    tc = N.new('ShaderNodeTexCoord'); sx = N.new('ShaderNodeSeparateXYZ'); L(tc.outputs['Object'], sx.inputs[0])
    at = N.new('ShaderNodeMath'); at.operation = 'ARCTAN2'; L(sx.outputs['Z'], at.inputs[0]); L(sx.outputs['X'], at.inputs[1])
    a2 = N.new('ShaderNodeMath'); a2.operation = 'MULTIPLY'; a2.inputs[1].default_value = 1 / (2 * math.pi); L(at.outputs[0], a2.inputs[0])
    yy = N.new('ShaderNodeMath'); yy.operation = 'MULTIPLY'; yy.inputs[1].default_value = 1 / 0.0105; L(sx.outputs['Y'], yy.inputs[0])
    ad = N.new('ShaderNodeMath'); ad.operation = 'ADD'; L(yy.outputs[0], ad.inputs[0]); L(a2.outputs[0], ad.inputs[1])
    fr = N.new('ShaderNodeMath'); fr.operation = 'FRACT'; L(ad.outputs[0], fr.inputs[0])
    sm = N.new('ShaderNodeMath'); sm.operation = 'MULTIPLY'; sm.inputs[1].default_value = math.pi; L(fr.outputs[0], sm.inputs[0])
    sn = N.new('ShaderNodeMath'); sn.operation = 'SINE'; L(sm.outputs[0], sn.inputs[0])
    pw = N.new('ShaderNodeMath'); pw.operation = 'POWER'; pw.inputs[1].default_value = 0.45; L(sn.outputs[0], pw.inputs[0])
    mx = N.new('ShaderNodeMix'); mx.data_type = 'RGBA'; L(pw.outputs[0], mx.inputs['Factor'])
    dk = N.new('ShaderNodeMix'); dk.data_type = 'RGBA'; dk.blend_type = 'MULTIPLY'; dk.inputs['Factor'].default_value = 1
    L(col, dk.inputs['A']); dk.inputs['B'].default_value = (0.25, 0.25, 0.32, 1)
    br = N.new('ShaderNodeMix'); br.data_type = 'RGBA'; br.blend_type = 'MULTIPLY'; br.inputs['Factor'].default_value = 1
    L(col, br.inputs['A']); br.inputs['B'].default_value = (1.35, 1.4, 1.5, 1)
    L(dk.outputs['Result'], mx.inputs['A']); L(br.outputs['Result'], mx.inputs['B'])
    return mx.outputs['Result']

def mats(tag, wrap=False):
    b = paint_mat(f"Paint_{tag}_Brass", **BRASS)
    u = paint_mat(f"Paint_{tag}_Blue", pattern=wrap_pattern if wrap else None, **BLUE)
    return [b, u]

def setmats(ob, ms, idx=None):
    ob.data.materials.clear()
    for m in ms: ob.data.materials.append(m)
    if idx is not None:
        for p in ob.data.polygons: p.material_index = idx

def lin(a, b, t): return a + (b - a) * t
def sstep(a, b, x):
    t = max(0.0, min(1.0, (x - a) / (b - a))); return t * t * (3 - 2 * t)

def finish(parts, glows, name, ms, grip_mid, tip_y, pommel_y, bev=0.0011, seg=2):
    body = join(parts, f"{name}_Body")
    smooth_sharp(body, 35)
    bevel(body, width=bev, seg=seg, angle=35)
    apply_mods(body)
    glow = join(glows, f"{name}_Glow") if len(glows) > 1 else glows[0]
    glow.name = f"{name}_Glow"
    setmats(glow, [glow_mat()], 0); smooth_sharp(glow, 40)
    T = Matrix.Translation((0, -grip_mid, 0))
    for o in (body, glow): o.data.transform(T)
    c = coll(name)
    for o in (body, glow):
        for cc in o.users_collection: cc.objects.unlink(o)
        c.objects.link(o)
    glow.parent = body
    def emp(n, loc, size=0.01):
        e = bpy.data.objects.get(n) or bpy.data.objects.new(n, None)
        if not e.users_collection: c.objects.link(e)
        e.empty_display_type = 'ARROWS'; e.empty_display_size = size; e.location = loc; e.parent = body
        return e
    emp(f"{name}_Grip", (0, 0, 0)); emp(f"{name}_Tip", (0, tip_y - grip_mid, 0))
    py = pommel_y - grip_mid
    emp(f"{name}_TrailA", (0.007, py, 0)); emp(f"{name}_TrailB", (-0.007, py, 0))
    return body, glow

# ---------------- A: kunai ----------------
def build_A():
    ms = mats("A", wrap=True)
    y0, y1 = 0.020, 0.130; L = y1 - y0
    def w(t):
        if t < 0.33: return 0.0100 + 0.0112 * math.sin(math.pi / 2 * t / 0.33)
        u = min(1.0, (t - 0.33) / 0.67); return 0.0212 * (1 - u) ** 1.12
    def th(t): return 0.0044 * (1 - t) ** 0.55
    def wr(t): return 0.0032 * (1 - t) ** 0.8
    def sec(y):
        t = min(1.0, max(0.0, (y - y0) / L)); W, T, R = w(t), th(t), wr(t)
        e = min(0.0016, W * 0.3)
        return [(W, 0), (W - e, T * 0.24), (R, T), (-R, T), (-(W - e), T * 0.24), (-W, 0),
                (-(W - e), -T * 0.24), (-R, -T), (R, -T), (W - e, -T * 0.24)]
    ts = [0, .04, .1, .18, .26, .33, .42, .52, .62, .72, .8, .87, .93, .97, 1.0]
    blade = loft("A_blade", [y0 + t * L for t in ts], sec, cap1=False)
    setmats(blade, ms, 0)
    # glow strips on ridge (both faces)
    gs = []
    for sgn in (1, -1):
        def gsec(y, s=sgn):
            t = min(1.0, max(0.0, (y - y0) / L)); R = wr(t) * 0.55; T = th(t)
            return [(R, s * (T + 0.00030)), (-R, s * (T + 0.00030)), (-R, s * (T - 0.0004)), (R, s * (T - 0.0004))][::s]
        g = loft(f"A_glow{sgn}", [y0 + t * L for t in (0.06, 0.15, 0.3, 0.45, 0.6, 0.72, 0.8)], gsec)
        gs.append(g)
    # handle (painted wrap)
    hy = [-0.080 + k * 0.092 / 10 for k in range(11)]
    handle = loft("A_handle", hy, lambda y: ring(12, 0.0102 + 0.0006 * math.sin(math.pi * (y + 0.080) / 0.092), 0.0102 + 0.0006 * math.sin(math.pi * (y + 0.080) / 0.092)))
    setmats(handle, ms, 1)
    def collar(name, ys, rs):
        it = iter(range(len(ys)))
        ob = loft(name, ys, lambda y: ring(14, rs[ys.index(y)], rs[ys.index(y)]))
        setmats(ob, ms, 0); return ob
    c1 = collar("A_col1", [0.0095, 0.0110, 0.0185, 0.0215, 0.0235], [0.0106, 0.0130, 0.0130, 0.0118, 0.0085])
    c2 = collar("A_col2", [-0.0915, -0.0900, -0.0815, -0.0800], [0.0080, 0.0125, 0.0125, 0.0106])
    bpy.ops.mesh.primitive_torus_add(major_radius=0.0150, minor_radius=0.0043, major_segments=18, minor_segments=8,
                                     location=(0, -0.0915 - 0.0150 + 0.0012, 0))
    tor = bpy.context.active_object; tor.name = "A_ring"
    tor.data.transform(Matrix.Translation(tor.location)); tor.location = (0, 0, 0)
    tor.data.transform(Matrix.Diagonal((1, 1, 0.85, 1)))
    setmats(tor, ms, 0)
    # cyan glow ring band at collar seam
    bpy.ops.mesh.primitive_torus_add(major_radius=0.0127, minor_radius=0.0012, major_segments=16, minor_segments=4, location=(0, 0.0148, 0), rotation=(math.pi / 2, 0, 0))
    gr = bpy.context.active_object; gr.data.transform(gr.matrix_world); gr.matrix_world = Matrix()
    gs.append(gr)
    return finish([blade, handle, c1, c2, tor], gs, "Knife_A", ms, grip_mid=(-0.080 + 0.012) / 2, tip_y=y1, pommel_y=-0.0915 - 0.03 + 0.0012)

# ---------------- B: tactical one-piece ----------------
def build_B():
    ms = mats("B")
    T = 0.0034
    yb, yt = 0.0, 0.135
    def W(y):
        if y < 0:
            if y < -0.108: return lin(0.0128, 0.0085, (-0.108 - y) / 0.007)
            return 0.0106 - 0.0009 * math.sin(math.pi * (y + 0.108) / 0.108) + 0.0022 * sstep(-0.08, -0.108, y)
        if y < 0.04: return lin(0.0106, 0.0152, sstep(0, 0.04, y))
        u = (y - 0.04) / (yt - 0.04); return 0.0152 * (1 - u ** 1.7)
    def sec(y):
        w = W(y); k = sstep(0.0, 0.014, y)  # 0 handle -> 1 blade
        th = T * (1 - 0.92 * sstep(0.05, yt, y) ** 1.4) if y > 0 else T
        e1 = lin(0.0005, min(0.0013, w * 0.3), k); z1 = lin(th * 0.85, th * 0.22, k)
        wg = lin(w - 0.0017, w * 0.42, k)
        return [(w, 0), (w - e1, z1), (wg, th), (-wg, th), (-(w - e1), z1), (-w, 0),
                (-(w - e1), -z1), (-wg, -th), (wg, -th), (w - e1, -z1)]
    ys = [-0.115, -0.112, -0.108, -0.1, -0.09, -0.075, -0.06, -0.045, -0.03, -0.015, -0.004, 0.0, 0.004, 0.008, 0.014,
          0.025, 0.04, 0.055, 0.075, 0.095, 0.11, 0.122, 0.13, yt]
    def mf(i, ym):
        if i in (2, 7): return 1  # flat centre: blue panel
        return 0
    body = loft("B_body", ys, sec, matfn=mf, cap1=False, mats=ms)
    setmats_keep = [m for m in ms]
    # holes
    def stadium(cy, ln, wd, z, n=8, name="cut"):
        pts = []
        for k in range(n + 1):
            a = math.pi * k / n; pts.append((wd * math.cos(a), cy + ln / 2 + wd * math.sin(a)))
        for k in range(n + 1):
            a = math.pi + math.pi * k / n; pts.append((wd * math.cos(a), cy - ln / 2 + wd * math.sin(a)))
        import bmesh as _b
        bm = _b.new(); top = [bm.verts.new((x, y, z)) for x, y in pts]; bot = [bm.verts.new((x, y, -z)) for x, y in pts]
        n2 = len(pts)
        for i in range(n2):
            j = (i + 1) % n2; bm.faces.new((top[i], top[j], bot[j], bot[i]))
        bm.faces.new(top); bm.faces.new(list(reversed(bot)))
        _b.ops.recalc_face_normals(bm, faces=bm.faces)
        me = bpy.data.meshes.new(name); bm.to_mesh(me); bm.free()
        return new_obj(name, me)
    holes = [(-0.030, 0.016), (-0.058, 0.016), (-0.086, 0.014)]
    cut = [stadium(cy, ln, 0.0042, 0.01, name=f"cut{k}") for k, (cy, ln) in enumerate(holes)]
    boolean_diff(body, cut)
    # glow liners inside holes
    gs = [stadium(cy, ln, 0.0042 - 0.0002, T * 0.55, name=f"B_glow{k}") for k, (cy, ln) in enumerate(holes)]
    # make liners hollow tubes: remove caps
    import bmesh as _b
    for g in gs:
        bm = _b.new(); bm.from_mesh(g.data)
        caps = [f for f in bm.faces if len(f.verts) > 4]
        _b.ops.delete(bm, geom=caps, context='FACES')
        _b.ops.reverse_faces(bm, faces=bm.faces)
        bm.to_mesh(g.data); bm.free()
    return finish([body], gs, "Knife_B", ms, grip_mid=-0.0575, tip_y=yt, pommel_y=-0.115, bev=0.0010)

# ---------------- C: premium ----------------
def build_C():
    ms = mats("C")
    y0, y1 = 0.018, 0.132; L = y1 - y0; xt = -0.0035
    def xe(t):
        if t < 0.55: return lin(0.0115, 0.0178, math.sin(math.pi / 2 * t / 0.55))
        u = min(1.0, (t - 0.55) / 0.45); return lin(0.0178, xt, u ** 1.6)
    def tooth(t):
        for a in (0.11,):
            if a <= t < a + 0.20:
                s = (t - a) / 0.20; return s ** 1.4 if s < 0.85 else 0.797 * (1 - s) / 0.15
        return 0.0
    def xs(t):
        base = -0.0085 - 0.0042 * tooth(t)
        if t > 0.58:
            u = min(1.0, (t - 0.58) / 0.42); base = lin(-0.0085, xt, 1 - (1 - u) ** 1.25)
        return base
    def xs0(t):
        if t > 0.58:
            u = min(1.0, (t - 0.58) / 0.42); return lin(-0.0085, xt, 1 - (1 - u) ** 1.25)
        return -0.0085
    def th(t): return 0.0040 * (1 - t) ** 0.5
    def fm(t): return sstep(0.04, 0.12, t) * (1 - sstep(0.52, 0.66, t))
    def sec(y):
        t = min(1.0, max(0.0, (y - y0) / L)); e, s, T = xe(t), xs(t), th(t)
        d = e - s; s0 = xs0(t); d0 = e - s0
        xg = s0 + 0.60 * d0; xc = s0 + 0.30 * d0; fw = 0.0021 * fm(t); fd = T * 0.5 * fm(t)
        e1 = min(0.0013, d * 0.12); sp = min(0.0009, d * 0.06)
        return [(e, 0), (e - e1, T * 0.25), (xg, T), (xc + fw, T), (xc, T - fd), (xc - fw, T), (s + sp, T), (s, T * 0.45),
                (s, -T * 0.45), (s + sp, -T), (xc - fw, -T), (xc, -T + fd), (xc + fw, -T), (xg, -T), (e - e1, -T * 0.25)]
    ts = sorted(set([0, .03, .06, .11, .15, .19, .23, .26, .28, .29, .31, .34, .4, .48, .55, .62, .7, .78, .85, .91, .955, .985, 1.0]))
    def mf(i, ym):
        if i in (3, 4, 10, 11): return 1  # fuller channel
        if i in (2, 5, 9, 12): return 1   # flats: blue panel
        return 0
    blade = loft("C_blade", [y0 + t * L for t in ts], sec, matfn=mf, cap1=False, mats=ms)
    gs = []
    for sgn in (1, -1):
        def gsec(y, s_=sgn):
            t = min(1.0, max(0.0, (y - y0) / L)); e, s, T = xe(t), xs0(t), th(t); d = e - s; xc = s + 0.30 * d
            fw = 0.0021 * fm(t) * 0.45; zb = T - T * 0.5 * fm(t)
            return [(xc + fw, s_ * (zb + 0.0011 * fm(t))), (xc - fw, s_ * (zb + 0.0011 * fm(t))), (xc - fw, s_ * (zb - 0.0003)), (xc + fw, s_ * (zb - 0.0003))][::s_]
        gs.append(loft(f"C_glow{sgn}", [y0 + t * L for t in (0.11, 0.2, 0.3, 0.4, 0.5, 0.56)], gsec))
    # guard (faceted)
    gsec_pts = [(0.0215, 0), (0.014, 0.0062), (-0.011, 0.0062), (-0.0175, 0), (-0.011, -0.0062), (0.014, -0.0062)]
    gy = [0.0075, 0.0095, 0.0165, 0.0195]; gsc = [0.80, 1.0, 1.0, 0.78]
    guard = loft("C_guard", gy, lambda y: [(x * gsc[gy.index(y)], z * gsc[gy.index(y)]) for x, z in gsec_pts])
    setmats(guard, ms, 0)
    # handle: blue, ergonomic, flattened octagon with grooves
    hy = [-0.086 + k * 0.0935 / 14 for k in range(15)]
    def hr(y):
        u = (y + 0.086) / 0.0935
        return 1.0 + 0.10 * math.sin(math.pi * u) - 0.06 * (math.cos(2 * math.pi * u * 4) * 0.5 + 0.5) * math.sin(math.pi * u)
    handle = loft("C_handle", hy, lambda y: ring(8, 0.0098 * hr(y), 0.0080 * hr(y), math.pi / 8))
    setmats(handle, ms, 1)
    bands = []
    for k, by in enumerate((-0.0255, -0.0565)):
        b = loft(f"C_band{k}", [by - 0.0025, by - 0.0018, by + 0.0018, by + 0.0025],
                 lambda y, by=by: ring(8, 0.0108 * (0.92 if abs(y - by) > 0.002 else 1.0) * hr(by), 0.0090 * (0.92 if abs(y - by) > 0.002 else 1.0) * hr(by), math.pi / 8))
        setmats(b, ms, 0); bands.append(b)
    py = [-0.0880, -0.0868, -0.0935, -0.1010, -0.1080, -0.1125]
    pr = [0.0100, 0.0118, 0.0128, 0.0100, 0.0050, 0.0012]
    pom = loft("C_pommel", sorted(py), lambda y: ring(8, pr[py.index(y)], pr[py.index(y)] * 0.82, math.pi / 8))
    setmats(pom, ms, 0)
    bpy.ops.mesh.primitive_torus_add(major_radius=0.0101, minor_radius=0.0010, major_segments=16, minor_segments=4, location=(0, -0.0860, 0), rotation=(math.pi / 2, 0, 0))
    gr = bpy.context.active_object; gr.data.transform(gr.matrix_world); gr.matrix_world = Matrix(); gr.data.transform(Matrix.Diagonal((1, 1, 0.82, 1)))
    gs.append(gr)
    return finish([blade, guard, handle, pom] + bands, gs, "Knife_C", ms, grip_mid=(-0.086 + 0.0075) / 2, tip_y=y1, pommel_y=-0.1125, seg=1, bev=0.0012)
