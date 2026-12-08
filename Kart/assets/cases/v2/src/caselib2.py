# Kart cases v2 — procedural chunky chests (Blender 5.x). exec(open(path).read())
import bpy, bmesh, math
from mathutils import Vector, Matrix

def hexc(h, a=1.0):
    h = h.lstrip('#'); r, g, b = (int(h[i:i+2], 16) / 255 for i in (0, 2, 4))
    f = lambda c: c / 12.92 if c <= 0.04045 else ((c + 0.055) / 1.055) ** 2.4
    return (f(r), f(g), f(b), a)

def clear_scene():
    for o in list(bpy.data.objects): bpy.data.objects.remove(o, do_unlink=True)
    for c in list(bpy.data.collections): bpy.data.collections.remove(c)
    for m in list(bpy.data.meshes): bpy.data.meshes.remove(m)
    for m in list(bpy.data.materials): bpy.data.materials.remove(m)

MATS = {}
def mat(name, col, kind='plastic', col2=None, emis=0.0):
    """col = main hex; col2 = darker bottom hex for vertical gradient (top lighter)."""
    key = name
    if key in MATS: return MATS[key]
    m = bpy.data.materials.new(name); m.use_nodes = True
    nt = m.node_tree; ns = nt.nodes; ls = nt.links
    bsdf = ns.get('Principled BSDF')
    top = hexc(col); bot = hexc(col2) if col2 else tuple(c * 0.45 for c in top[:3]) + (1,)
    at = ns.new('ShaderNodeAttribute'); at.attribute_name = 'shade'; at.attribute_type = 'GEOMETRY'
    ramp = ns.new('ShaderNodeValToRGB')
    ls.new(at.outputs['Fac'], ramp.inputs['Fac'])
    ramp.color_ramp.elements[0].color = bot; ramp.color_ramp.elements[1].color = top
    ramp.color_ramp.elements[0].position = 0.0; ramp.color_ramp.elements[1].position = 0.9
    ls.new(ramp.outputs['Color'], bsdf.inputs['Base Color'])
    m['flat'] = list(top)
    if kind == 'plastic':
        bsdf.inputs['Roughness'].default_value = 0.32
        bsdf.inputs['Coat Weight'].default_value = 0.45; bsdf.inputs['Coat Roughness'].default_value = 0.08
    elif kind == 'metal':
        bsdf.inputs['Metallic'].default_value = 0.75; bsdf.inputs['Roughness'].default_value = 0.22
        bsdf.inputs['Coat Weight'].default_value = 0.4
    elif kind == 'glow':
        bsdf.inputs['Emission Color'].default_value = top
        bsdf.inputs['Emission Strength'].default_value = emis or 6.0
        m['glow'] = True
    m.diffuse_color = top
    m['hex'] = col; m['isglow'] = (kind == 'glow')
    MATS[key] = m; return m

def shade_attr(o, lo=0.0, hi=1.0):
    me = o.data
    if 'shade' in me.attributes: me.attributes.remove(me.attributes['shade'])
    a = me.attributes.new('shade', 'FLOAT', 'POINT')
    zs = [v.co.z for v in me.vertices]; z0, z1 = min(zs), max(zs); d = max(z1 - z0, 1e-4)
    for i, v in enumerate(me.vertices):
        t = (v.co.z - z0) / d
        a.data[i].value = lo + (hi - lo) * (t ** 0.8)

def _finish(o, m, bev, seg, lo=0.15, hi=1.0):
    o.data.materials.append(m)
    shade_attr(o, lo, hi)
    if bev > 0:
        b = o.modifiers.new('bev', 'BEVEL'); b.width = bev; b.segments = seg
        b.limit_method = 'ANGLE'; b.angle_limit = math.radians(35); b.harden_normals = True
        b.miter_outer = 'MITER_ARC'
    for p in o.data.polygons: p.use_smooth = True
    return o

def box(name, size, loc, m, bev=0.08, seg=2, rot=(0, 0, 0), taper=None):
    me = bpy.data.meshes.new(name); bm = bmesh.new()
    bmesh.ops.create_cube(bm, size=1.0)
    for v in bm.verts:
        v.co = Vector((v.co.x * size[0], v.co.y * size[1], v.co.z * size[2]))
        if taper and v.co.z > 0:  # top shrink
            v.co.x *= taper[0]; v.co.y *= taper[1]
    bm.to_mesh(me); bm.free()
    o = bpy.data.objects.new(name, me); bpy.context.collection.objects.link(o)
    o.location = loc; o.rotation_euler = rot
    o['prim'] = 'box'; o['size'] = list(size); o['taper'] = list(taper) if taper else [1, 1]
    return _finish(o, m, bev, seg)

def prism(name, pts, depth, loc, m, bev=0.04, seg=1, rot=(math.radians(90), 0, 0)):
    """2D polygon (x,y) extruded along local Z by depth; default rot faces -Y (front)."""
    me = bpy.data.meshes.new(name); bm = bmesh.new()
    vs = [bm.verts.new((x, y, -depth / 2)) for x, y in pts]
    f = bm.faces.new(vs); bmesh.ops.recalc_face_normals(bm, faces=[f])
    if f.normal.z > 0: f.normal_flip()
    r = bmesh.ops.extrude_face_region(bm, geom=[f])
    for v in [e for e in r['geom'] if isinstance(e, bmesh.types.BMVert)]: v.co.z += depth
    bmesh.ops.recalc_face_normals(bm, faces=bm.faces[:])
    bmesh.ops.triangulate(bm, faces=[f for f in bm.faces if len(f.verts) > 4])
    bm.to_mesh(me); bm.free()
    o = bpy.data.objects.new(name, me); bpy.context.collection.objects.link(o)
    o.location = loc; o.rotation_euler = rot
    o['prim'] = 'prism'; o['pts'] = [list(p) for p in pts]; o['depth'] = depth
    return _finish(o, m, bev, seg)

def cyl(name, r, h, loc, m, verts=16, rot=(0, 0, 0), bev=0.04, seg=2, r2=None):
    me = bpy.data.meshes.new(name); bm = bmesh.new()
    bmesh.ops.create_cone(bm, cap_ends=True, segments=verts, radius1=r, radius2=r2 if r2 is not None else r, depth=h)
    bm.to_mesh(me); bm.free()
    o = bpy.data.objects.new(name, me); bpy.context.collection.objects.link(o)
    o.location = loc; o.rotation_euler = rot
    o['prim'] = 'cyl'; o['r'] = r; o['h'] = h; o['r2'] = r if r2 is None else r2
    return _finish(o, m, bev, seg)

def horn(name, base_loc, m, side=1, scale=1.0, segs=6, verts=8):
    """curved cone horn going up/outward; side=+1 right, -1 left."""
    me = bpy.data.meshes.new(name); bm = bmesh.new()
    rings = []
    for i in range(segs + 1):
        t = i / segs
        r = 0.32 * scale * (1 - t) ** 0.9 + 0.01
        ang = t * math.radians(75)
        c = Vector((side * (math.sin(ang) * 0.9 * scale + t * 0.35 * scale), 0, (1 - math.cos(ang)) * 0.15 * scale + t * 1.15 * scale))
        # bend outward then up then slightly inward tip
        c.x = side * (0.75 * scale * math.sin(t * math.pi * 0.55))
        c.z = 1.25 * scale * t
        ring = []
        for k in range(verts):
            a = 2 * math.pi * k / verts
            ring.append(bm.verts.new(c + Vector((math.cos(a) * r, math.sin(a) * r, 0))))
        rings.append(ring)
    for i in range(segs):
        for k in range(verts):
            a, b = rings[i][k], rings[i][(k + 1) % verts]
            c, d = rings[i + 1][(k + 1) % verts], rings[i + 1][k]
            bm.faces.new((a, b, c, d))
    bm.faces.new(list(reversed(rings[0])))
    spine = [list(sum((v.co for v in rg), Vector()) / verts) for rg in rings]
    radii = [(rg[0].co - Vector(sp)).length for rg, sp in zip(rings, spine)]
    bmesh.ops.pointmerge(bm, verts=rings[-1], merge_co=sum((v.co for v in rings[-1]), Vector()) / verts)
    bmesh.ops.recalc_face_normals(bm, faces=bm.faces[:])
    bm.to_mesh(me); bm.free()
    o = bpy.data.objects.new(name, me); bpy.context.collection.objects.link(o)
    o.location = base_loc
    o['prim'] = 'horn'; o['spine'] = [c for p in spine for c in p]; o['radii'] = radii
    o.data.materials.append(m)
    shade_attr(o, 0.1, 1.0)
    for p in o.data.polygons: p.use_smooth = True
    return o

# ---------- emblem shapes (2D, ~unit size, centered) ----------
def shape(kind):
    if kind == 'bolt':
        return [(-0.10, 0.62), (0.34, 0.62), (0.08, 0.12), (0.34, 0.12), (-0.24, -0.66), (-0.04, -0.08), (-0.30, -0.08)]
    if kind == 'star4':
        p = []
        for i in range(8):
            a = math.pi / 2 + i * math.pi / 4; r = 0.66 if i % 2 == 0 else 0.2
            p.append((math.cos(a) * r, math.sin(a) * r))
        return p
    if kind == 'star5':
        p = []
        for i in range(10):
            a = math.pi / 2 + i * math.pi / 5; r = 0.62 if i % 2 == 0 else 0.27
            p.append((math.cos(a) * r, math.sin(a) * r))
        return p
    if kind == 'gear':
        p = []; n = 8
        for i in range(n * 4):
            a = i * 2 * math.pi / (n * 4); r = 0.62 if (i % 4) in (1, 2) else 0.48
            p.append((math.cos(a) * r, math.sin(a) * r))
        return p
    if kind == 'demon':  # horned skull-ish head silhouette
        return [(-0.36, -0.55), (0.36, -0.55), (0.48, -0.1), (0.46, 0.22), (0.68, 0.72), (0.30, 0.38), (0.0, 0.46), (-0.30, 0.38), (-0.68, 0.72), (-0.46, 0.22), (-0.48, -0.1)]
    if kind == 'diamond':
        return [(0, 0.6), (0.42, 0), (0, -0.6), (-0.42, 0)]
    if kind == 'shield':
        return [(-0.55, 0.55), (0.55, 0.55), (0.55, -0.05), (0.0, -0.62), (-0.55, -0.05)]
    if kind == 'octa':
        return [(math.cos(math.pi / 8 + i * math.pi / 4) * 0.62, math.sin(math.pi / 8 + i * math.pi / 4) * 0.62) for i in range(8)]
    raise ValueError(kind)

def scaled(pts, s, dx=0, dy=0):
    return [(x * s + dx, y * s + dy) for x, y in pts]

# ---------- grouping ----------
def group(objs, name):
    for o in objs: o.select_set(False)
    bpy.context.view_layer.objects.active = objs[0]
    for o in objs:
        o.select_set(True)
        bpy.context.view_layer.objects.active = o
        for md in list(o.modifiers): bpy.ops.object.modifier_apply(modifier=md.name)
        o.select_set(False)
    for o in objs: o.select_set(True)
    bpy.context.view_layer.objects.active = objs[0]
    bpy.ops.object.join()
    j = bpy.context.view_layer.objects.active; j.name = name; j.data.name = name
    j.select_set(True)
    bpy.ops.object.transform_apply(location=False, rotation=True, scale=True)
    bpy.ops.object.select_all(action='DESELECT')
    return j

def tris(o):
    return sum(len(p.vertices) - 2 for p in o.data.polygons)

# ---------- render ----------
def setup_render(res=(1000, 1000)):
    sc = bpy.context.scene
    sc.render.engine = 'BLENDER_EEVEE_NEXT' if 'BLENDER_EEVEE_NEXT' in [e.identifier for e in bpy.types.RenderSettings.bl_rna.properties['engine'].enum_items] else 'BLENDER_EEVEE'
    sc.render.resolution_x, sc.render.resolution_y = res
    sc.render.film_transparent = True
    sc.view_settings.view_transform = 'Standard'; sc.view_settings.look = 'None'
    sc.view_settings.exposure = 0.0
    try:
        sc.eevee.taa_render_samples = 64
        sc.eevee.use_shadows = True
        sc.eevee.use_raytracing = True
    except Exception: pass
    w = bpy.data.worlds.get('W') or bpy.data.worlds.new('W'); sc.world = w; w.use_nodes = True
    bg = w.node_tree.nodes.get('Background'); bg.inputs[0].default_value = hexc('#BFE6FF'); bg.inputs[1].default_value = 0.55
    for o in [o for o in bpy.data.objects if o.type in ('LIGHT', 'CAMERA')]: bpy.data.objects.remove(o)
    def light(n, t, e, loc, rot, col, size=4):
        ld = bpy.data.lights.new(n, t); ld.energy = e; ld.color = col[:3]
        if t == 'AREA': ld.size = size
        o = bpy.data.objects.new(n, ld); sc.collection.objects.link(o); o.location = loc; o.rotation_euler = rot
        return o
    light('Key', 'SUN', 2.3, (0, 0, 10), (math.radians(50), math.radians(10), math.radians(-35)), (1.0, 0.95, 0.85))
    light('Rim', 'SUN', 1.6, (0, 0, 10), (math.radians(-60), 0, math.radians(20)), (0.6, 0.85, 1.0))
    light('Fill', 'AREA', 220, (-6, -8, 4), (math.radians(70), 0, math.radians(-35)), (1, 1, 1), 8)
    # ground (shadow receiver) — light, will be keyed out; instead keep transparent, PIL adds blob shadow

def camera(target=(0, 0, 1.6), dist=11.5, yaw=-32, pitch=18, lens=50):
    sc = bpy.context.scene
    cd = bpy.data.cameras.new('Cam'); cd.lens = lens
    c = bpy.data.objects.new('Cam', cd); sc.collection.objects.link(c)
    t = Vector(target); y = math.radians(yaw); p = math.radians(pitch)
    c.location = t + Vector((math.sin(y) * math.cos(p) * dist, -math.cos(y) * math.cos(p) * dist, math.sin(p) * dist))
    d = t - c.location; c.rotation_euler = d.to_track_quat('-Z', 'Y').to_euler()
    sc.camera = c; return c

def render(path):
    bpy.context.scene.render.filepath = path
    bpy.ops.render.render(write_still=True)


# ---------- Roblox Part manifest ----------
def _rbx_vec(v):  # Blender (x,y,z) Z-up, front -Y  ->  Roblox (x, z, -y)  (front = +Z)
    return (v[0], v[2], -v[1])

def _rbx_cf(mw):
    from mathutils import Matrix
    C = Matrix(((1, 0, 0), (0, 0, 1), (0, -1, 0)))
    R = C @ mw.to_3x3().normalized() @ C.inverted()
    p = _rbx_vec(mw.translation)
    return [p[0], p[1], p[2], R[0][0], R[0][1], R[0][2], R[1][0], R[1][1], R[1][2], R[2][0], R[2][1], R[2][2]]

def manifest(parts, hinge):
    from mathutils import geometry
    bpy.context.view_layer.update()
    out = []
    for grp in ('Base', 'BaseGlow', 'Lid', 'LidGlow'):
        for o in parts[grp]:
            m = o.data.materials[0]; e = dict(g=grp, n=o.name.split('.')[0], col=m['hex'], glow=bool(m['isglow']))
            mw = o.matrix_world.copy(); t = o['prim']
            if t == 'box':
                sz = o['size']; tp = o['taper']
                e.update(t='box', cf=_rbx_cf(mw), size=[sz[0] * (1 + tp[0]) / 2, sz[2], sz[1] * (1 + tp[1]) / 2])
            elif t == 'cyl':
                e.update(t='cyl', cf=_rbx_cf(mw), h=o['h'], r=(o['r'] + o['r2']) / 2, cone=o['r2'] < 0.01)
            elif t == 'prism':
                pts = [Vector((p[0], p[1], 0)) for p in o['pts']]
                tri = geometry.tessellate_polygon([pts])
                W = [_rbx_vec(mw @ p) for p in pts]
                e.update(t='prism', pts=[list(w) for w in W], tris=[list(x) for x in tri], depth=o['depth'])
            elif t == 'horn':
                sp = o['spine']; pts = [_rbx_vec(mw @ Vector(sp[i:i + 3])) for i in range(0, len(sp), 3)]
                e.update(t='horn', pts=[list(p) for p in pts], radii=list(o['radii']))
            out.append(e)
    return dict(hinge=list(_rbx_vec(hinge)), parts=out)
