"""Общие помощники для оружия AnimeDuels (Blender 5.1).
Оси: вперёд = -Y Blender (в Roblox -Z), вверх = +Z Blender (в Roblox +Y). 1 unit = 1 stud.
Запуск в Blender: exec(open(ROOT + '/tools/blender/weapons_common.py').read())
"""
import bpy, bmesh, math, os
from mathutils import Vector, Matrix

ROOT = "C:/Projects/Roblox/AnimeDuels"
WDIR = ROOT + "/assets/models/weapons"
SRC = WDIR + "/src"
TEX = WDIR + "/textures"

ACCENT = (0.18, 0.86, 1.0)          # циан серии «Kageboshi»
ACCENT_HEX = "#2EDCFF"

def srgb(h):
    h = h.lstrip('#'); c = [int(h[i:i+2], 16) / 255 for i in (0, 2, 4)]
    return tuple(((x + 0.055) / 1.055) ** 2.4 if x > 0.04045 else x / 12.92 for x in c) + (1.0,)

def coll(name):
    c = bpy.data.collections.get(name)
    if c is None:
        c = bpy.data.collections.new(name); bpy.context.scene.collection.children.link(c)
    return c

def clear_coll(name):
    c = bpy.data.collections.get(name)
    if c:
        for o in list(c.objects):
            bpy.data.objects.remove(o, do_unlink=True)

def new_obj(name, bm, collection, mat=None, smooth_angle=35):
    me = bpy.data.meshes.new(name)
    bm.to_mesh(me); bm.free()
    o = bpy.data.objects.new(name, me)
    coll(collection).objects.link(o)
    if mat:
        me.materials.append(mat)
    for p in me.polygons:
        p.use_smooth = True
    if smooth_angle is not None:
        me.set_sharp_from_angle(angle=math.radians(smooth_angle))
    return o

def loft(name, rings, collection, mat=None, closed=True, cap0=True, cap1=True, params=None, smooth_angle=35):
    """rings: список колец (списки Vector). Кольцо из 1 точки = вершина (веер).
    params: такая же структура (u,v) для UV-слоя 'Param'."""
    bm = bmesh.new()
    vr = [[bm.verts.new(p) for p in r] for r in rings]
    bm.verts.ensure_lookup_table()
    uvl = bm.loops.layers.uv.new("Param")
    faces = []
    for i in range(len(vr) - 1):
        a, b = vr[i], vr[i + 1]
        n = len(a) if len(a) > 1 else len(b)
        m = n if closed else n - 1
        for j in range(m):
            j2 = (j + 1) % n
            if len(a) == 1:
                bm.faces.new((a[0], b[j], b[j2])[::-1])
            elif len(b) == 1:
                bm.faces.new((a[j], b[0], a[j2])[::-1])
            else:
                bm.faces.new((a[j], a[j2], b[j2], b[j])[::-1])
    if closed and cap0 and len(vr[0]) > 2:
        f = bm.faces.new(vr[0])
    if closed and cap1 and len(vr[-1]) > 2:
        f = bm.faces.new(vr[-1][::-1])
    bm.normal_update()
    bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
    bm.verts.index_update()
    if params is not None:
        # перезаписать UV по вершинам (надёжно для любых порядков)
        lut = {}
        for i, r in enumerate(vr):
            for j, v in enumerate(r):
                lut[v.index] = params[i][j if len(r) > 1 else 0]
        for f in bm.faces:
            for l in f.loops:
                l[uvl].uv = lut[l.vert.index]
    return new_obj(name, bm, collection, mat, smooth_angle)

def prism(name, pts, axis, h0, h1, collection, mat=None, smooth_angle=35):
    """Профиль pts (2D) выдавить вдоль оси axis ('X','Y','Z') от h0 до h1.
    Для 'X': pts = (y,z); 'Y': (x,z); 'Z': (x,y)."""
    def P(p, h):
        a, b = p
        return Vector((h, a, b)) if axis == 'X' else (Vector((a, h, b)) if axis == 'Y' else Vector((a, b, h)))
    bm = bmesh.new()
    A = [bm.verts.new(P(p, h0)) for p in pts]
    B = [bm.verts.new(P(p, h1)) for p in pts]
    n = len(pts)
    bm.faces.new(A); bm.faces.new(B[::-1])
    for j in range(n):
        j2 = (j + 1) % n
        bm.faces.new((A[j], B[j], B[j2], A[j2]))
    bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
    bm.loops.layers.uv.new("Param")
    return new_obj(name, bm, collection, mat, smooth_angle)

def bevel(o, width, segs=2, angle=30, clamp=True):
    m = o.modifiers.new("Bevel", 'BEVEL')
    m.width = width; m.segments = segs; m.limit_method = 'ANGLE'; m.angle_limit = math.radians(angle)
    m.use_clamp_overlap = clamp; m.harden_normals = False
    apply_mods(o)
    o.data.set_sharp_from_angle(angle=math.radians(35))
    return o

def apply_mods(o):
    bpy.context.view_layer.objects.active = o
    for o2 in bpy.context.selected_objects: o2.select_set(False)
    o.select_set(True)
    for m in list(o.modifiers):
        bpy.ops.object.modifier_apply(modifier=m.name)

def cyl(name, r, y0, y1, collection, mat=None, seg=24, center=(0, 0), r1=None, axis='Y'):
    r1 = r if r1 is None else r1
    rings = []
    for y, rr in ((y0, r), (y1, r1)):
        ring = []
        for k in range(seg):
            a = 2 * math.pi * k / seg
            dx, dz = math.sin(a) * rr, math.cos(a) * rr
            if axis == 'Y':
                ring.append(Vector((center[0] + dx, y, center[1] + dz)))
            else:  # ось X: center=(y,z)
                ring.append(Vector((y, center[0] + dx, center[1] + dz)))
        rings.append(ring)
    return loft(name, rings, collection, mat)

def sweep(name, path, radius, collection, mat=None, seg=10, scale=None):
    """Труба по ломаной path (Vector) с круглым сечением; scale(i)->(sx,sz) опционально."""
    rings = []
    n = len(path)
    for i, p in enumerate(path):
        t = (path[min(i + 1, n - 1)] - path[max(i - 1, 0)]).normalized()
        up = Vector((1, 0, 0)) if abs(t.x) < 0.9 else Vector((0, 0, 1))
        a = t.cross(up).normalized(); b = t.cross(a).normalized()
        sx, sz = scale(i) if scale else (1, 1)
        rings.append([p + (a * math.cos(2 * math.pi * k / seg) * sx + b * math.sin(2 * math.pi * k / seg) * sz) * radius for k in range(seg)])
    return loft(name, rings, collection, mat)

def crescent(R=1.0, off=0.38, r2=0.86, n=24, rot=0.0):
    """Полумесяц — мотив серии. Возвращает 2D-точки против часовой."""
    # внешний круг радиус R в (0,0), вырез — круг r2 в (off,0)
    pts = []
    # углы пересечения
    x = (R * R - r2 * r2 + off * off) / (2 * off)
    yv = math.sqrt(max(R * R - x * x, 1e-6))
    a0 = math.atan2(yv, x); a1 = 2 * math.pi - a0
    for k in range(n + 1):
        a = a0 + (a1 - a0) * k / n
        pts.append((R * math.cos(a), R * math.sin(a)))
    beta = math.atan2(yv, x - off)
    b0, b1 = 2 * math.pi - beta, beta
    # внутренняя дуга выреза — через сторону к центру (угол pi)
    for k in range(1, n):
        b = b0 + (b1 - b0) * k / n
        pts.append((off + r2 * math.cos(b), r2 * math.sin(b)))
    c, s = math.cos(rot), math.sin(rot)
    return [(px * c - py * s, px * s + py * c) for px, py in pts]

# ---------------- материалы ----------------
def _img(path, nonColor=False):
    name = os.path.basename(path)
    im = bpy.data.images.get(name)
    if im: im.reload()
    else: im = bpy.data.images.load(path, check_existing=True)
    if nonColor: im.colorspace_settings.name = 'Non-Color'
    return im

def mat_base(name):
    m = bpy.data.materials.get(name) or bpy.data.materials.new(name)
    m.use_nodes = True
    nt = m.node_tree; nt.nodes.clear()
    out = nt.nodes.new('ShaderNodeOutputMaterial'); out.location = (800, 0)
    bs = nt.nodes.new('ShaderNodeBsdfPrincipled'); bs.location = (500, 0)
    nt.links.new(bs.outputs[0], out.inputs[0])
    return m, nt, bs

def _proj(nt, proj, scale):
    tc = nt.nodes.new('ShaderNodeTexCoord')
    sep = nt.nodes.new('ShaderNodeSeparateXYZ'); nt.links.new(tc.outputs['Object'], sep.inputs[0])
    comb = nt.nodes.new('ShaderNodeCombineXYZ')
    a, b = {'YZ': (1, 2), 'XZ': (0, 2), 'XY': (0, 1)}[proj]
    ma = nt.nodes.new('ShaderNodeMath'); ma.operation = 'MULTIPLY'; ma.inputs[1].default_value = scale
    mb = nt.nodes.new('ShaderNodeMath'); mb.operation = 'MULTIPLY'; mb.inputs[1].default_value = scale
    nt.links.new(sep.outputs[a], ma.inputs[0]); nt.links.new(sep.outputs[b], mb.inputs[0])
    nt.links.new(ma.outputs[0], comb.inputs[0]); nt.links.new(mb.outputs[0], comb.inputs[1])
    return comb.outputs[0], tc

def _noise(nt, vec, scale, detail=4):
    n = nt.nodes.new('ShaderNodeTexNoise'); n.inputs['Scale'].default_value = scale; n.inputs['Detail'].default_value = detail
    if vec is not None: nt.links.new(vec, n.inputs['Vector'])
    return n.outputs['Fac']

def _maprange(nt, src, a, b, c, d):
    mr = nt.nodes.new('ShaderNodeMapRange')
    mr.inputs[1].default_value = a; mr.inputs[2].default_value = b; mr.inputs[3].default_value = c; mr.inputs[4].default_value = d
    nt.links.new(src, mr.inputs[0]); return mr.outputs[0]

def _mixcol(nt, fac, c1, c2):
    mx = nt.nodes.new('ShaderNodeMix'); mx.data_type = 'RGBA'
    if isinstance(fac, float): mx.inputs[0].default_value = fac
    else: nt.links.new(fac, mx.inputs[0])
    for i, c in ((6, c1), (7, c2)):
        if isinstance(c, tuple): mx.inputs[i].default_value = c
        else: nt.links.new(c, mx.inputs[i])
    return mx.outputs[2]

def _bevel_bump(nt, bs, height=None, strength=0.6, dist=0.004, bevel_r=0.006):
    bv = nt.nodes.new('ShaderNodeBevel'); bv.inputs['Radius'].default_value = bevel_r; bv.samples = 8
    if height is None:
        nt.links.new(bv.outputs[0], bs.inputs['Normal']); return
    bp = nt.nodes.new('ShaderNodeBump'); bp.inputs['Strength'].default_value = strength; bp.inputs['Distance'].default_value = dist
    nt.links.new(height, bp.inputs['Height']); nt.links.new(bv.outputs[0], bp.inputs['Normal'])
    nt.links.new(bp.outputs[0], bs.inputs['Normal'])

def mat_metal(name, col, rough=0.32, engrave=None, proj='YZ', escale=6.0, inlay=None, metal=1.0, scratch=True, bevel_r=0.006, runes=None, rune_col='#c99a45'):
    """Металл. engrave: путь к маске (белое = канавка) — проекция по объектным координатам.
    inlay: цвет золота в канавке (иначе просто тёмная канавка)."""
    m, nt, bs = mat_base(name)
    tc = nt.nodes.new('ShaderNodeTexCoord')
    n1 = _noise(nt, tc.outputs['Object'], 18.0)
    n2 = nt.nodes.new('ShaderNodeTexWave'); n2.wave_type = 'BANDS'; n2.inputs['Scale'].default_value = 60; n2.inputs['Distortion'].default_value = 6
    nt.links.new(tc.outputs['Object'], n2.inputs['Vector'])
    base = _mixcol(nt, _maprange(nt, n1, 0.35, 0.75, 0.0, 1.0), srgb(col), tuple(min(1, c * 1.18) for c in srgb(col)[:3]) + (1,))
    rough_s = _maprange(nt, n1, 0.3, 0.7, rough - 0.06, rough + 0.08)
    if scratch:
        sc = _maprange(nt, n2.outputs['Fac'], 0.92, 1.0, 0.0, 0.10)
        add = nt.nodes.new('ShaderNodeMath'); add.operation = 'SUBTRACT'; nt.links.new(rough_s, add.inputs[0]); nt.links.new(sc, add.inputs[1]); rough_s = add.outputs[0]
    height = None
    if engrave:
        vec, _ = _proj(nt, proj, escale)
        it = nt.nodes.new('ShaderNodeTexImage'); it.image = _img(engrave, True); nt.links.new(vec, it.inputs[0])
        mask = it.outputs['Color']
        if inlay:
            base = _mixcol(nt, mask, base, srgb(inlay))
            r2 = nt.nodes.new('ShaderNodeMix'); r2.data_type = 'FLOAT'; nt.links.new(mask, r2.inputs[0]); nt.links.new(rough_s, r2.inputs[2]); r2.inputs[3].default_value = 0.28; rough_s = r2.outputs[0]
        else:
            base = _mixcol(nt, _maprange(nt, mask, 0, 1, 0, 0.75), base, (0.01, 0.01, 0.012, 1))
        inv = nt.nodes.new('ShaderNodeMath'); inv.operation = 'SUBTRACT'; inv.inputs[0].default_value = 1.0; nt.links.new(mask, inv.inputs[1]); height = inv.outputs[0]
    if runes:
        y0, y1, z0, z1 = runes
        tc2 = nt.nodes.new('ShaderNodeTexCoord'); sp = nt.nodes.new('ShaderNodeSeparateXYZ'); nt.links.new(tc2.outputs['Object'], sp.inputs[0])
        cb = nt.nodes.new('ShaderNodeCombineXYZ')
        mu = _maprange(nt, sp.outputs[1], y0, y1, 0.0, 1.0); mv = _maprange(nt, sp.outputs[2], z0, z1, 0.0, 1.0)
        for nd in nt.nodes:
            if nd.type == 'MAP_RANGE': nd.clamp = False
        nt.links.new(mu, cb.inputs[0]); nt.links.new(mv, cb.inputs[1])
        ri = nt.nodes.new('ShaderNodeTexImage'); ri.image = _img(SRC + "/runes.png", True); ri.extension = 'CLIP'; nt.links.new(cb.outputs[0], ri.inputs[0])
        base = _mixcol(nt, ri.outputs['Color'], base, srgb(rune_col))
        hm = nt.nodes.new('ShaderNodeMath'); hm.operation = 'SUBTRACT'
        if height is None: hm.inputs[0].default_value = 1.0
        else: nt.links.new(height, hm.inputs[0])
        nt.links.new(ri.outputs['Color'], hm.inputs[1]); height = hm.outputs[0]
    nt.links.new(base, bs.inputs['Base Color'])
    nt.links.new(rough_s, bs.inputs['Roughness'])
    bs.inputs['Metallic'].default_value = metal
    _bevel_bump(nt, bs, height, strength=0.8, bevel_r=bevel_r)
    return m

def mat_plain(name, col, rough=0.5, metal=0.0, bevel_r=0.004):
    m, nt, bs = mat_base(name)
    bs.inputs['Base Color'].default_value = srgb(col); bs.inputs['Roughness'].default_value = rough; bs.inputs['Metallic'].default_value = metal
    _bevel_bump(nt, bs, None, bevel_r=bevel_r)
    return m

def mat_glow(name="Glow"):
    m, nt, bs = mat_base(name)
    bs.inputs['Base Color'].default_value = ACCENT + (1,)
    bs.inputs['Emission Color'].default_value = ACCENT + (1,)
    bs.inputs['Emission Strength'].default_value = 8.0
    return m

# ---------------- запекание ----------------
def join(objs, name):
    for o in objs:
        if "Param" not in o.data.uv_layers:
            o.data.uv_layers.new(name="Param")
    bpy.ops.object.select_all(action='DESELECT')
    for o in objs: o.select_set(True)
    bpy.context.view_layer.objects.active = objs[0]
    bpy.ops.object.join()
    o = bpy.context.view_layer.objects.active
    o.name = name; o.data.name = name
    return o

def atlas_uv(o, margin=0.004, angle=60):
    me = o.data
    uv = me.uv_layers.get("UVMap") or me.uv_layers.new(name="UVMap")
    me.uv_layers.active = uv; uv.active_render = True
    bpy.ops.object.select_all(action='DESELECT'); o.select_set(True); bpy.context.view_layer.objects.active = o
    bpy.ops.object.mode_set(mode='EDIT'); bpy.ops.mesh.select_all(action='SELECT')
    bpy.ops.uv.smart_project(angle_limit=math.radians(angle), island_margin=margin, area_weight=0.0, scale_to_bounds=False)
    bpy.ops.uv.pack_islands(margin=margin, rotate=True)
    bpy.ops.object.mode_set(mode='OBJECT')

def bake_all(o, prefix, size=1024, samples=24):
    sc = bpy.context.scene
    sc.render.engine = 'CYCLES'; sc.cycles.samples = samples; sc.cycles.device = 'CPU'
    try: sc.cycles.use_denoising = False
    except Exception: pass
    sc.render.bake.margin = 6
    bpy.ops.object.select_all(action='DESELECT'); o.select_set(True); bpy.context.view_layer.objects.active = o
    imgs = {}
    def target(key, noncolor):
        nm = f"{prefix}_{key}"
        im = bpy.data.images.get(nm)
        if im: bpy.data.images.remove(im)
        im = bpy.data.images.new(nm, size, size, alpha=False, float_buffer=False)
        if noncolor: im.colorspace_settings.name = 'Non-Color'
        for slot in o.material_slots:
            nt = slot.material.node_tree
            n = nt.nodes.get("__bake") or nt.nodes.new('ShaderNodeTexImage'); n.name = "__bake"; n.image = im
            nt.nodes.active = n
        imgs[key] = im
        return im
    target("Roughness", True); bpy.ops.object.bake(type='ROUGHNESS', use_clear=True)
    target("Normal", True); bpy.ops.object.bake(type='NORMAL', normal_space='TANGENT', use_clear=True)
    target("AO", True); bpy.ops.object.bake(type='AO', use_clear=True)
    # цвет и металличность — через Emission (DIFFUSE у металла = чёрный)
    for key, inp in (("Color", "Base Color"), ("Metalness", "Metallic")):
        saved = []
        for slot in o.material_slots:
            nt = slot.material.node_tree
            bs = next(n for n in nt.nodes if n.type == 'BSDF_PRINCIPLED')
            out = next(n for n in nt.nodes if n.type == 'OUTPUT_MATERIAL')
            em = nt.nodes.new('ShaderNodeEmission'); em.name = "__em"
            sock = bs.inputs[inp]
            if sock.is_linked:
                nt.links.new(sock.links[0].from_socket, em.inputs['Color'])
            else:
                v = sock.default_value
                em.inputs['Color'].default_value = tuple(v) if hasattr(v, '__len__') else (v, v, v, 1)
            nt.links.new(em.outputs[0], out.inputs[0])
            saved.append((nt, bs, out, em))
        target(key, key != "Color"); bpy.ops.object.bake(type='EMIT', use_clear=True)
        for nt, bs, out, em in saved:
            nt.links.new(bs.outputs[0], out.inputs[0]); nt.nodes.remove(em)
    for k, im in imgs.items():
        im.filepath_raw = f"{TEX}/{prefix}_{k}.png"; im.file_format = 'PNG'; im.save()
    return imgs

def finalize_mesh(o):
    """Убрать Param, триангулировать (для экспорта)."""
    me = o.data
    p = me.uv_layers.get("Param")
    if p: me.uv_layers.remove(p)
    m = o.modifiers.new("Tri", 'TRIANGULATE'); m.quad_method = 'BEAUTY'; m.ngon_method = 'BEAUTY'; m.keep_custom_normals = True
    apply_mods(o)

def baked_material(prefix):
    m, nt, bs = mat_base(prefix + "_Final")
    def tex(k, nc):
        n = nt.nodes.new('ShaderNodeTexImage'); n.image = _img(f"{TEX}/{prefix}_{k}.png", nc); n.image.reload(); return n
    c = tex("Color", False); r = tex("Roughness", True); mt = tex("Metalness", True); nm = tex("Normal", True)
    nt.links.new(c.outputs[0], bs.inputs['Base Color']); nt.links.new(r.outputs[0], bs.inputs['Roughness']); nt.links.new(mt.outputs[0], bs.inputs['Metallic'])
    nn = nt.nodes.new('ShaderNodeNormalMap'); nt.links.new(nm.outputs[0], nn.inputs['Color']); nt.links.new(nn.outputs[0], bs.inputs['Normal'])
    return m

def tri_count(o):
    return sum(len(p.vertices) - 2 for p in o.data.polygons)

def export_fbx(objs, path):
    bpy.ops.object.select_all(action='DESELECT')
    for o in objs: o.select_set(True)
    bpy.context.view_layer.objects.active = objs[0]
    bpy.ops.export_scene.fbx(filepath=path, use_selection=True, object_types={'MESH'}, apply_unit_scale=True,
                             global_scale=1.0, mesh_smooth_type='OFF', use_tspace=True, path_mode='COPY', embed_textures=False,
                             bake_space_transform=False, axis_forward='-Z', axis_up='Y')
