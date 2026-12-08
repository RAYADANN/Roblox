# Legendary kart "Crown Comet" - procedural build. Blender 5.x. 1 m = 1 stud. Front = +Y, up = +Z.
import bpy, bmesh, math
from mathutils import Vector, Matrix

# ---------- cleanup ----------
for o in list(bpy.data.objects):
    bpy.data.objects.remove(o, do_unlink=True)
for coll in (bpy.data.meshes, bpy.data.materials, bpy.data.curves, bpy.data.cameras, bpy.data.lights):
    for d in list(coll):
        if d.users == 0:
            coll.remove(d)

col = bpy.context.scene.collection

# ---------- materials ----------
def mat(name, color, metal=0.0, rough=0.5, emit=None, estr=0.0, coat=0.0, alpha=1.0, trans=0.0):
    m = bpy.data.materials.get(name) or bpy.data.materials.new(name)
    m.use_nodes = True
    b = m.node_tree.nodes.get("Principled BSDF")
    b.inputs["Base Color"].default_value = (*color, 1)
    b.inputs["Metallic"].default_value = metal
    b.inputs["Roughness"].default_value = rough
    b.inputs["Coat Weight"].default_value = coat
    b.inputs["Coat Roughness"].default_value = 0.08
    if emit:
        b.inputs["Emission Color"].default_value = (*emit, 1)
        b.inputs["Emission Strength"].default_value = estr
    if trans > 0:
        b.inputs["Transmission Weight"].default_value = trans
    m.diffuse_color = (*color, 1)
    return m

M = {
 "gold":  mat("M_Gold",  (1.0, 0.60, 0.10), metal=0.9, rough=0.26, coat=0.5),
 "violet":mat("M_Violet",(0.13, 0.02, 0.42), metal=0.1, rough=0.32, coat=0.6),
 "glow":  mat("M_GlowCyan",(0.35, 0.95, 1.0), rough=0.3, emit=(0.10, 0.80, 1.0), estr=5.0),
 "head":  mat("M_GlowWhite",(0.9, 1.0, 1.0), rough=0.3, emit=(0.75, 0.97, 1.0), estr=14.0),
 "glass": mat("M_Glass", (0.04, 0.10, 0.22), metal=0.0, rough=0.04, coat=1.0),
 "dark":  mat("M_Dark",  (0.035, 0.03, 0.06), metal=0.2, rough=0.55),
 "tire":  mat("M_Tire",  (0.045, 0.04, 0.06), rough=0.75),
}

# ---------- helpers ----------
def finish(obj, m, smooth=35):
    obj.data.materials.clear()
    obj.data.materials.append(m)
    me = obj.data
    me.polygons.foreach_set("use_smooth", [True]*len(me.polygons))
    if smooth:
        me.set_sharp_from_angle(angle=math.radians(smooth))
    return obj

def obj_from_bm(name, bm):
    me = bpy.data.meshes.new(name)
    bm.normal_update()
    bm.to_mesh(me); bm.free()
    o = bpy.data.objects.new(name, me)
    col.objects.link(o)
    return o

def sgnpow(v, p):
    return math.copysign(abs(v)**p, v)

def loft(name, secs, m, n=32, et=3.5, eb=6.0, axis='Y', smooth=35):
    """secs: list of (t, w, zb, zt[, cx]) along axis. superellipse ring cross-sections, capped."""
    bm = bmesh.new(); rings = []
    for s in secs:
        t, w, zb, zt = s[:4]; cx = s[4] if len(s) > 4 else 0.0
        zm = (zb+zt)/2; h = (zt-zb)/2; ring = []
        for i in range(n):
            a = 2*math.pi*i/n; c, sn = math.cos(a), math.sin(a)
            e = et if sn >= 0 else eb
            x = cx + w/2*sgnpow(c, 2/e); z = zm + h*sgnpow(sn, 2/e)
            co = (x, t, z) if axis == 'Y' else (t, x, z)
            ring.append(bm.verts.new(co))
        rings.append(ring)
    for r0, r1 in zip(rings, rings[1:]):
        for i in range(n):
            j = (i+1) % n
            bm.faces.new((r0[i], r0[j], r1[j], r1[i]))
    for ring, rev in ((rings[0], True), (rings[-1], False)):
        c = sum((v.co for v in ring), Vector()) / n
        cv = bm.verts.new(c)
        for i in range(n):
            j = (i+1) % n
            f = (ring[j], ring[i], cv) if rev else (ring[i], ring[j], cv)
            bm.faces.new(f)
    bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
    return finish(obj_from_bm(name, bm), m, smooth)

def rbox(name, size, loc, m, bev=0.06, segs=2, rot=(0,0,0)):
    bm = bmesh.new()
    bmesh.ops.create_cube(bm, size=1.0)
    for v in bm.verts:
        v.co = Vector((v.co.x*size[0], v.co.y*size[1], v.co.z*size[2]))
    if bev > 0:
        bmesh.ops.bevel(bm, geom=list(bm.edges), offset=min(bev, min(size)/2.05), segments=segs, profile=0.5, affect='EDGES', clamp_overlap=True)
    o = obj_from_bm(name, bm)
    o.location = loc; o.rotation_euler = rot
    return finish(o, m, 35)

def lathe(name, prof, m, segs=32, smooth=40, closed=False):
    """prof: list of (r, x) around the X axis."""
    bm = bmesh.new(); rings = []
    for (r, x) in prof:
        ring = []
        for i in range(segs):
            a = 2*math.pi*i/segs
            if r < 1e-5:
                ring = [bm.verts.new((x, 0, 0))]*segs; break
            ring.append(bm.verts.new((x, r*math.cos(a), r*math.sin(a))))
        rings.append(ring)
    pairs = list(zip(rings, rings[1:]))
    if closed: pairs.append((rings[-1], rings[0]))
    for r0, r1 in pairs:
        for i in range(segs):
            j = (i+1) % segs
            q = [r0[i], r0[j], r1[j], r1[i]]
            uq = []
            for v in q:
                if v not in uq: uq.append(v)
            if len(uq) >= 3:
                try: bm.faces.new(uq)
                except ValueError: pass
    bmesh.ops.remove_doubles(bm, verts=bm.verts, dist=1e-5)
    bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
    return finish(obj_from_bm(name, bm), m, smooth)

def extrude_poly(name, pts2d, thick, m, plane='YZ', loc=(0,0,0), bev=0.02):
    """pts2d polygon (ccw) in plane, extruded along the remaining axis, centered."""
    bm = bmesh.new()
    def P(u, v, w):
        if plane == 'YZ': return (w, u, v)
        if plane == 'XZ': return (u, w, v)
        return (u, v, w)
    bot = [bm.verts.new(P(u, v, -thick/2)) for u, v in pts2d]
    top = [bm.verts.new(P(u, v, thick/2)) for u, v in pts2d]
    bm.faces.new(bot[::-1]); bm.faces.new(top)
    n = len(pts2d)
    for i in range(n):
        j = (i+1) % n
        bm.faces.new((bot[i], bot[j], top[j], top[i]))
    bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
    if bev > 0:
        bmesh.ops.bevel(bm, geom=list(bm.edges), offset=bev, segments=2, profile=0.5, affect='EDGES', clamp_overlap=True)
    bmesh.ops.triangulate(bm, faces=[f for f in bm.faces if len(f.verts) > 4])
    o = obj_from_bm(name, bm); o.location = loc
    return finish(o, m, 30)

def arc_sweep(name, cy, cz, cx, R, a0, a1, wid, th, m, steps=10, e=5.0, n=12):
    """fender: rounded-rect profile swept along an arc in YZ around (cy,cz); angle 0 = +Y, 90 = up."""
    bm = bmesh.new(); rings = []
    for k in range(steps+1):
        a = math.radians(a0 + (a1-a0)*k/steps)
        d = Vector((0, math.cos(a), math.sin(a)))
        ring = []
        for i in range(n):
            t = 2*math.pi*i/n; c, s = math.cos(t), math.sin(t)
            px = wid/2*sgnpow(c, 2/e); pr = th/2*sgnpow(s, 2/e)
            p = Vector((cx+px, cy, cz)) + d*(R+pr)
            ring.append(bm.verts.new(p))
        rings.append(ring)
    for r0, r1 in zip(rings, rings[1:]):
        for i in range(n):
            j = (i+1) % n
            bm.faces.new((r0[i], r0[j], r1[j], r1[i]))
    for ring in (rings[0], rings[-1]):
        c = sum((v.co for v in ring), Vector())/n; cv = bm.verts.new(c)
        for i in range(n):
            bm.faces.new((ring[i], ring[(i+1) % n], cv))
    bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
    return finish(obj_from_bm(name, bm), m, 40)

def cyl(name, r, depth, loc, m, axis='Y', segs=24, bev=0.03):
    bm = bmesh.new()
    bmesh.ops.create_cone(bm, cap_ends=True, segments=segs, radius1=r, radius2=r, depth=depth)
    if bev > 0:
        edges = [e for e in bm.edges if abs(e.verts[0].co.z - e.verts[1].co.z) < 1e-6 and abs(abs(e.verts[0].co.z) - depth/2) < 1e-6]
        bmesh.ops.bevel(bm, geom=edges, offset=bev, segments=1, profile=0.5, affect='EDGES', clamp_overlap=True)
    o = obj_from_bm(name, bm); o.location = loc
    if axis == 'Y': o.rotation_euler = (math.radians(90), 0, 0)
    if axis == 'X': o.rotation_euler = (0, math.radians(90), 0)
    return finish(o, m, 40)

def mirror_x(o, name):
    c = o.copy(); c.data = o.data.copy(); c.name = name
    col.objects.link(c)
    c.location.x = -o.location.x
    c.rotation_euler = (o.rotation_euler.x, -o.rotation_euler.y, -o.rotation_euler.z)
    me = c.data
    for v in me.vertices: v.co.x = -v.co.x
    me.flip_normals()
    return c

parts = {k: [] for k in ("gold", "violet", "glow", "head", "glass", "dark")}
def add(k, o, mirror=False):
    parts[k].append(o)
    if mirror: parts[k].append(mirror_x(o, o.name + "_L"))
    return o

# ---------- dimensions ----------
FY, FR, FX, FW = 2.15, 0.62, 1.50, 0.56   # front wheel: y, radius, x, width
RY, RR, RX, RW = -2.00, 0.84, 1.62, 0.82  # rear wheel

# ---------- main gold shell ----------
body_secs = [
 ( 3.28, 1.10, 0.46, 0.60),
 ( 3.20, 1.80, 0.40, 0.74),
 ( 2.95, 2.08, 0.37, 0.84),
 ( 2.45, 2.20, 0.36, 0.94),
 ( 1.85, 2.24, 0.36, 1.04),
 ( 1.20, 2.24, 0.36, 1.12),
 ( 0.50, 2.20, 0.36, 1.16),
 (-0.20, 2.20, 0.36, 1.18),
 (-0.90, 2.24, 0.36, 1.22),
 (-1.60, 2.28, 0.36, 1.24),
 (-2.30, 2.26, 0.37, 1.22),
 (-2.85, 2.16, 0.40, 1.16),
 (-3.08, 1.96, 0.44, 1.08),
 (-3.18, 1.50, 0.50, 0.98),
]
add("gold", loft("Body", body_secs, M["gold"], n=36))

# violet hood stripe + cyan centre line (sits on top centreline)
def top_at(y):
    for (y0, w0, b0, t0), (y1, w1, b1, t1) in zip(body_secs, body_secs[1:]):
        if y1 <= y <= y0:
            k = (y - y0)/(y1 - y0); return t0 + (t1-t0)*k
    return body_secs[-1][3]
ys = [3.12, 2.9, 2.5, 2.1, 1.7, 1.35, 1.1]
add("violet", loft("HoodStripe", [(y, 0.70 if y < 3.0 else 0.5, top_at(y)-0.06, top_at(y)+0.028) for y in ys], M["violet"], n=24, et=6, eb=6))
add("glow", loft("HoodLine", [(y, 0.12, top_at(y)-0.02, top_at(y)+0.05) for y in ys[1:]], M["glow"], n=12, et=4, eb=4))

# ---------- cockpit canopy ----------
bm = bmesh.new()
bmesh.ops.create_uvsphere(bm, u_segments=28, v_segments=14, radius=1.0)
for v in list(bm.verts):
    if v.co.z < -0.15: pass
for v in bm.verts:
    v.co = Vector((v.co.x*0.78, v.co.y*1.30, v.co.z*0.55))
    if v.co.y > 0: v.co.z *= 1.0 - 0.25*(v.co.y/1.30)  # sloped windshield
can = obj_from_bm("Canopy", bm); can.location = (0, 0.05, 1.12)
add("glass", finish(can, M["glass"], 0))
# gold canopy rim
add("gold", lathe("CanopyRimTmp", [(0.80, -0.06), (0.86, 0.0), (0.80, 0.06)], M["gold"], segs=28, closed=True))
rim = parts["gold"][-1]
rim.rotation_euler = (0, math.radians(90), 0); rim.scale = (1, 1.0, 1.0)
bpy.context.view_layer.update()
me = rim.data
for v in me.vertices:   # lathe is around X; rotate into a horizontal ellipse ring
    x, y, z = v.co
    v.co = Vector((z*0.98, y*1.6, x))
rim.rotation_euler = (0, 0, 0); rim.location = (0, 0.05, 1.13); rim.name = "CanopyRim"

# ---------- chassis / underside ----------
add("dark", rbox("Floor", (2.0, 6.0, 0.22), (0, -0.05, 0.36), M["dark"], bev=0.08))
add("violet", rbox("Splitter", (2.5, 0.62, 0.09), (0, 3.02, 0.33), M["violet"], bev=0.04))
add("violet", rbox("SplitterFin", (0.09, 0.5, 0.26), (1.22, 2.98, 0.44), M["violet"], bev=0.035), mirror=True)
add("violet", rbox("Diffuser", (1.9, 0.55, 0.28), (0, -2.95, 0.48), M["violet"], bev=0.05))
for i, x in enumerate((-0.6, -0.2, 0.2, 0.6)):
    add("dark", rbox(f"DiffFin{i}", (0.06, 0.5, 0.26), (x, -3.12, 0.44), M["dark"], bev=0.02))

# ---------- headlights (slanted "eyes") ----------
add("head", extrude_poly("Headlight", [(0.0, 0.0), (0.62, 0.05), (0.56, 0.16), (0.04, 0.13)], 0.12, M["head"], plane='XZ', loc=(0.22, 3.12, 0.66), bev=0.025), mirror=True)
add("violet", extrude_poly("HeadlightBrow", [(-0.02, 0.12), (0.66, 0.15), (0.60, 0.24), (0.02, 0.21)], 0.16, M["violet"], plane='XZ', loc=(0.20, 3.08, 0.66), bev=0.025), mirror=True)
for o in parts["head"] + parts["violet"][-2:]:
    pass

# ---------- side pods (violet) with glowing intake strip ----------
pod = [(1.45, 0.30, 0.42, 0.72), (1.30, 0.50, 0.40, 0.88), (0.6, 0.56, 0.38, 0.95), (-0.4, 0.58, 0.38, 0.98), (-1.05, 0.52, 0.40, 0.95), (-1.16, 0.34, 0.44, 0.85)]
add("violet", loft("SidePod", [(y, w, zb, zt, 1.18) for (y, w, zb, zt) in pod], M["violet"], n=24, et=3.0, eb=5), mirror=True)
add("glow", rbox("PodStrip", (0.06, 2.1, 0.09), (1.475, 0.15, 0.70), M["glow"], bev=0.025, rot=(math.radians(-3), 0, 0)), mirror=True)
add("dark", rbox("PodIntake", (0.30, 0.10, 0.30), (1.20, 1.36, 0.67), M["dark"], bev=0.04), mirror=True)

# ---------- fenders (gold arches over wheels) ----------
add("gold", arc_sweep("FenderF", FY, FR, FX - 0.02, FR + 0.13, 8, 172, FW + 0.20, 0.13, M["gold"]), mirror=True)
add("gold", arc_sweep("FenderR", RY, RR, RX - 0.03, RR + 0.14, 14, 166, RW + 0.22, 0.15, M["gold"]), mirror=True)
add("glow", arc_sweep("FenderRGlow", RY, RR, RX + RW/2 + 0.085, RR + 0.14, 30, 150, 0.035, 0.05, M["glow"], n=8), mirror=True)
add("glow", arc_sweep("FenderFGlow", FY, FR, FX + FW/2 + 0.085, FR + 0.13, 30, 150, 0.035, 0.05, M["glow"], n=8), mirror=True)
# fender arms to body
add("violet", rbox("FenderArmF", (0.36, 0.30, 0.12), (1.20, FY, 1.12), M["violet"], bev=0.04, rot=(0, math.radians(-20), 0)), mirror=True)
add("violet", rbox("FenderArmR", (0.36, 0.34, 0.12), (1.22, RY + 0.1, 1.35), M["violet"], bev=0.04, rot=(0, math.radians(-25), 0)), mirror=True)

# ---------- engine (exposed, glowing) ----------
add("violet", rbox("EngineBlock", (1.25, 1.45, 0.34), (0, -1.85, 1.30), M["violet"], bev=0.08))
add("glow", rbox("EngineCore", (0.30, 1.30, 0.10), (0, -1.85, 1.46), M["glow"], bev=0.04))
for side in (-1, 1):
    for k, y in enumerate((-1.35, -1.85, -2.35)):
        x = side*0.40
        t = cyl(f"Trumpet{side}{k}", 0.13, 0.36, (x, y, 1.60), M["gold"], axis='Z', segs=12, bev=0.03)
        t.rotation_euler = (0, math.radians(18*side), 0); add("gold", t)
        g = cyl(f"TrumpetGlow{side}{k}", 0.085, 0.04, (x + side*0.058, y, 1.78), M["glow"], axis='Z', segs=10, bev=0)
        g.rotation_euler = (0, math.radians(18*side), 0); add("glow", g)

# ---------- exhausts ----------
for side in (-1, 1):
    add("gold", cyl(f"Exhaust{side}", 0.21, 0.42, (side*0.52, -3.12, 0.90), M["gold"], axis='Y', segs=20, bev=0.04))
    add("glow", cyl(f"ExhaustGlow{side}", 0.15, 0.04, (side*0.52, -3.34, 0.90), M["glow"], axis='Y', segs=16, bev=0))
# rear light bar
add("glow", rbox("TailBar", (1.55, 0.06, 0.09), (0, -3.17, 1.12), M["glow"], bev=0.03))
add("violet", rbox("TailPanel", (1.75, 0.08, 0.26), (0, -3.14, 1.12), M["violet"], bev=0.04))

# ---------- crown wing ----------
wing_secs = [(x, 0.80 - 0.10*abs(x)/1.6, 0.0, 0.0) for x in (-1.62, -1.5, -0.8, 0.0, 0.8, 1.5, 1.62)]
wing = loft("Wing", [(x, w if abs(x) < 1.6 else w*0.7, 2.08, 2.22 if abs(x) < 1.6 else 2.19) for (x, w, _, __) in wing_secs], M["violet"], n=20, et=2.6, eb=4, axis='X')
# loft with axis X maps ring "x" to Y: centre the chord at y=-2.95
for v in wing.data.vertices: v.co.y += -2.95
add("violet", wing)
add("glow", rbox("WingEdge", (3.0, 0.05, 0.05), (0, -3.36, 2.14), M["glow"], bev=0.02))
# swan-neck struts
add("violet", rbox("Strut", (0.10, 0.22, 0.82), (0.55, -2.80, 1.72), M["violet"], bev=0.04, rot=(math.radians(-12), 0, 0)), mirror=True)
# crown endplates (gold), 3 spikes, seen as crown from behind
end = [(-0.50, -0.20), (0.42, -0.20), (0.48, 0.22), (0.32, 0.46), (0.20, 0.24), (0.02, 0.58), (-0.14, 0.24), (-0.32, 0.48), (-0.46, 0.20)]
add("gold", extrude_poly("Endplate", end, 0.09, M["gold"], plane='YZ', loc=(1.67, -2.95, 2.04), bev=0.025), mirror=True)
# centre crown emblem on the wing (XZ plane, faces backwards)
crown = [(-0.42, 0.0), (0.42, 0.0), (0.46, 0.40), (0.24, 0.22), (0.0, 0.52), (-0.24, 0.22), (-0.46, 0.40)]
add("gold", extrude_poly("CrownEmblem", crown, 0.10, M["gold"], plane='XZ', loc=(0, -3.05, 2.22), bev=0.025))
bm = bmesh.new(); bmesh.ops.create_icosphere(bm, subdivisions=1, radius=0.09)
gem = obj_from_bm("CrownGem", bm); gem.location = (0, -3.11, 2.38); gem.scale = (1, 0.6, 1.2)
add("glow", finish(gem, M["glow"], 0))
for x in (-0.46, 0.0, 0.46):
    bm = bmesh.new(); bmesh.ops.create_icosphere(bm, subdivisions=1, radius=0.055)
    b = obj_from_bm("CrownBall", bm); b.location = (x, -3.05, 2.22 + (0.52 if x == 0 else 0.40) + 0.03)
    add("gold", finish(b, M["gold"], 0))

# ---------- wheels ----------
def make_wheel(tag, x, y, R, W, side):
    hw = W/2; Ri = R*0.62
    tire_prof = [(Ri, -hw*0.80), (R*0.82, -hw), (R-0.03, -hw*0.92), (R, -hw*0.55), (R-0.04, -hw*0.12), (R-0.04, hw*0.12), (R, hw*0.55), (R-0.03, hw*0.92), (R*0.82, hw), (Ri, hw*0.80)]
    tire = lathe(f"Tire_{tag}", tire_prof, M["tire"], segs=24, smooth=50, closed=True)
    # tread blocks: push every other segment on the outer band outward a bit
    for v in tire.data.vertices:
        r = math.hypot(v.co.y, v.co.z)
        if r > R - 0.05:
            a = math.atan2(v.co.z, v.co.y); k = int(round(a/(2*math.pi/24))) % 2
            if k == 0:
                s = (r + 0.035)/r; v.co.y *= s; v.co.z *= s
    rim_prof = [(0.0, hw*0.55), (Ri*0.25, hw*0.62), (Ri*0.55, hw*0.48), (Ri*0.92, hw*0.66), (Ri+0.02, hw*0.82), (Ri+0.02, -hw*0.70), (0.0, -hw*0.60)]
    rim = lathe(f"RimDish_{tag}", rim_prof, M["gold"], segs=24, smooth=40, closed=True)
    bm = bmesh.new(); bm.from_mesh(rim.data)
    for k in range(5):   # star spokes
        a = 2*math.pi*k/5
        sp = bmesh.ops.create_cube(bm, size=1.0)['verts']
        for v in sp:
            v.co = Vector((v.co.x*0.10, v.co.y*(Ri*0.95), v.co.z*0.14))
            v.co.y += Ri*0.48
            v.co.x += hw*0.66
            v.co = Matrix.Rotation(a, 3, 'X') @ v.co
    bm.to_mesh(rim.data); bm.free(); finish(rim, M["gold"], 40)
    glow = lathe(f"HubGlow_{tag}", [(Ri*0.78, hw*0.70), (Ri*0.88, hw*0.75), (Ri*0.98, hw*0.70)], M["glow"], segs=24, smooth=60, closed=True)
    hub = lathe(f"HubCap_{tag}", [(0.0, hw*0.88), (Ri*0.20, hw*0.84), (Ri*0.26, hw*0.62), (0.0, hw*0.62)], M["violet"], segs=12, smooth=50, closed=True)
    objs = [tire, rim, glow, hub]
    if side < 0:
        for o in objs:
            for v in o.data.vertices: v.co.x = -v.co.x
            o.data.flip_normals()
    emp = bpy.data.objects.new(f"Wheel_{tag}", None); col.objects.link(emp)
    emp.empty_display_type = 'CIRCLE'; emp.empty_display_size = R; emp.location = (x*side, y, R)
    for o in objs:
        o.location = (0, 0, 0); o.parent = emp
        o.name = o.name  # origin stays at wheel centre (spin axis = local X)
    return emp

for tag, x, y, R, W, side in (("FR", FX, FY, FR, FW, 1), ("FL", FX, FY, FR, FW, -1), ("RR", RX, RY, RR, RW, 1), ("RL", RX, RY, RR, RW, -1)):
    make_wheel(tag, x, y, R, W, side)

# ---------- join by material ----------
names = {"gold": "Body_Gold", "violet": "Trim_Violet", "glow": "Glow_Neon", "head": "Headlights_Neon", "glass": "Canopy_Glass", "dark": "Chassis_Dark"}
bpy.context.view_layer.update()
for k, lst in parts.items():
    if not lst: continue
    for o in lst:   # apply transforms into mesh
        o.data.transform(o.matrix_basis); o.matrix_basis = Matrix.Identity(4)
    bm = bmesh.new()
    for o in lst:
        bm.from_mesh(o.data)
    tgt = lst[0]
    bm.to_mesh(tgt.data); bm.free()
    for o in lst[1:]:
        bpy.data.objects.remove(o, do_unlink=True)
    tgt.name = names[k]; tgt.data.name = names[k]
    finish(tgt, M[k], 0)   # keep sharp flags from pieces (smooth only re-set)

root = bpy.data.objects.new("CrownComet", None); col.objects.link(root)
for o in bpy.data.objects:
    if o is not root and o.parent is None and o.type in ('MESH', 'EMPTY'):
        o.parent = root
tris = sum(len(p.vertices) - 2 for o in bpy.data.objects if o.type == 'MESH' for p in o.data.polygons)
result = {"tris": tris, "objects": [o.name for o in bpy.data.objects]}
