# shared helpers for legendary car variants (exec'd before a variant file)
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
    if min(size) < 0.15: segs = 1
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
        bmesh.ops.bevel(bm, geom=list(bm.edges), offset=bev, segments=1, profile=0.5, affect='EDGES', clamp_overlap=True)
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
ROOTNAME = "Car"
def add(k, o, mirror=False):
    parts[k].append(o)
    if mirror: parts[k].append(mirror_x(o, o.name + "_L"))
    return o


# ---------- wheels ----------
def make_wheel(tag, x, y, R, W, side, rim=0.62, spokes=5, tread=0.035, rim_mat='gold', hub_mat='violet'):
    hw = W/2; Ri = R*rim
    tire_prof = [(Ri, -hw*0.80), (R*0.82, -hw), (R-0.03, -hw*0.92), (R, -hw*0.55), (R-0.04, -hw*0.12), (R-0.04, hw*0.12), (R, hw*0.55), (R-0.03, hw*0.92), (R*0.82, hw), (Ri, hw*0.80)]
    tire = lathe(f"Tire_{tag}", tire_prof, M["tire"], segs=24, smooth=50, closed=True)
    # tread blocks: push every other segment on the outer band outward a bit
    for v in tire.data.vertices:
        r = math.hypot(v.co.y, v.co.z)
        if r > R - 0.05:
            a = math.atan2(v.co.z, v.co.y); k = int(round(a/(2*math.pi/24))) % 2
            if k == 0:
                s = (r + tread)/r; v.co.y *= s; v.co.z *= s
    rim_prof = [(0.0, hw*0.55), (Ri*0.25, hw*0.62), (Ri*0.55, hw*0.48), (Ri*0.92, hw*0.66), (Ri+0.02, hw*0.82), (Ri+0.02, -hw*0.70), (0.0, -hw*0.60)]
    rim = lathe(f"RimDish_{tag}", rim_prof, M[rim_mat], segs=24, smooth=40, closed=True)
    bm = bmesh.new(); bm.from_mesh(rim.data)
    for k in range(spokes):   # star spokes
        a = 2*math.pi*k/spokes
        sp = bmesh.ops.create_cube(bm, size=1.0)['verts']
        for v in sp:
            v.co = Vector((v.co.x*0.10, v.co.y*(Ri*0.95), v.co.z*0.14))
            v.co.y += Ri*0.48
            v.co.x += hw*0.66
            v.co = Matrix.Rotation(a, 3, 'X') @ v.co
    bm.to_mesh(rim.data); bm.free(); finish(rim, M[rim_mat], 40)
    glow = lathe(f"HubGlow_{tag}", [(Ri*0.78, hw*0.70), (Ri*0.88, hw*0.75), (Ri*0.98, hw*0.70)], M["glow"], segs=24, smooth=60, closed=True)
    hub = lathe(f"HubCap_{tag}", [(0.0, hw*0.88), (Ri*0.20, hw*0.84), (Ri*0.26, hw*0.62), (0.0, hw*0.62)], M[hub_mat], segs=12, smooth=50, closed=True)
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


# ---------- extra helpers (variants 2-5) ----------
def tube(name, p0, p1, r, m, segs=10):
    p0, p1 = Vector(p0), Vector(p1); d = p1 - p0
    bm = bmesh.new(); bmesh.ops.create_cone(bm, cap_ends=True, segments=segs, radius1=r, radius2=r, depth=d.length)
    o = obj_from_bm(name, bm); o.location = (p0 + p1)/2
    o.rotation_euler = d.to_track_quat('Z', 'Y').to_euler()
    return finish(o, m, 40)

def ring(name, R, r, loc, m, axis='Y', segs=32, n=8):
    prof = [(R + r*math.cos(2*math.pi*i/n), r*math.sin(2*math.pi*i/n)) for i in range(n)]
    o = lathe(name, prof, m, segs=segs, smooth=60, closed=True)   # axis X
    if axis == 'Y': o.data.transform(Matrix.Rotation(math.pi/2, 4, 'Z'))
    if axis == 'Z': o.data.transform(Matrix.Rotation(math.pi/2, 4, 'Y'))
    o.location = loc
    return o

def blob(name, loc, scale, m, u=20, v=10, flatten_below=None):
    bm = bmesh.new(); bmesh.ops.create_uvsphere(bm, u_segments=u, v_segments=v, radius=1.0)
    for vv in bm.verts:
        vv.co = Vector((vv.co.x*scale[0], vv.co.y*scale[1], vv.co.z*scale[2]))
        if flatten_below is not None and vv.co.z < flatten_below: vv.co.z = flatten_below
    o = obj_from_bm(name, bm); o.location = loc
    return finish(o, m, 0)

def wheel_group(tag, loc, objs):
    emp = bpy.data.objects.new(f"Wheel_{tag}", None); col.objects.link(emp)
    emp.empty_display_type = 'CIRCLE'; emp.location = loc
    for o in objs:
        o.location = (0, 0, 0); o.parent = emp
    return emp

CROWN = [(-0.42, 0.0), (0.42, 0.0), (0.46, 0.40), (0.24, 0.22), (0.0, 0.52), (-0.24, 0.22), (-0.46, 0.40)]
def scaled(pts, s, dx=0, dy=0):
    return [(x*s + dx, y*s + dy) for x, y in pts]
