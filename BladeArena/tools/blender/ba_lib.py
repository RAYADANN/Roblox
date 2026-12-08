# BladeArena 3D helpers (knife + arms). Run inside Blender 5.x.
import bpy, bmesh, math
from mathutils import Vector, Matrix

ROOT = r"C:\Projects\Roblox\BladeArena"

def coll(name):
    c = bpy.data.collections.get(name)
    if not c:
        c = bpy.data.collections.new(name)
        bpy.context.scene.collection.children.link(c)
    return c

def new_obj(name, me, c=None):
    old = bpy.data.objects.get(name)
    if old: bpy.data.objects.remove(old, do_unlink=True)
    ob = bpy.data.objects.new(name, me)
    (c or bpy.context.scene.collection).objects.link(ob)
    return ob

def loft(name, ys, sec, matfn=None, cap0=True, cap1=True, c=None, mats=None):
    """ys: stations along Y; sec(y)->[(x,z),...] closed ring CCW seen from +Y.
    matfn(i, y_mid)-> material index for ring segment i."""
    bm = bmesh.new()
    rings = []
    for y in ys:
        rings.append([bm.verts.new((x, y, z)) for (x, z) in sec(y)])
    n = len(rings[0])
    for a, b, ya, yb in zip(rings[:-1], rings[1:], ys[:-1], ys[1:]):
        for i in range(n):
            j = (i + 1) % n
            try:
                f = bm.faces.new((a[i], b[i], b[j], a[j]))
                if matfn: f.material_index = matfn(i, 0.5 * (ya + yb))
            except ValueError:
                pass
    if cap0: bm.faces.new(list(reversed(rings[0])))
    if cap1: bm.faces.new(rings[-1])
    bmesh.ops.remove_doubles(bm, verts=bm.verts, dist=2e-6)
    bmesh.ops.dissolve_degenerate(bm, edges=bm.edges, dist=2e-6)
    bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
    me = bpy.data.meshes.new(name)
    for m in (mats or []): me.materials.append(m)
    bm.to_mesh(me); bm.free()
    return new_obj(name, me, c)

def ring(n, rx, rz, rot=0.0):
    return [(rx * math.cos(rot + 2 * math.pi * k / n), rz * math.sin(rot + 2 * math.pi * k / n)) for k in range(n)]

def smooth_sharp(ob, angle=35):
    me = ob.data
    bm = bmesh.new(); bm.from_mesh(me)
    lim = math.radians(angle)
    for e in bm.edges:
        e.smooth = not (len(e.link_faces) != 2 or e.calc_face_angle(0) > lim)
    for f in bm.faces: f.smooth = True
    bm.to_mesh(me); bm.free()

def apply_mods(ob):
    dg = bpy.context.evaluated_depsgraph_get()
    ev = ob.evaluated_get(dg)
    me = bpy.data.meshes.new_from_object(ev, preserve_all_data_layers=True, depsgraph=dg)
    old = ob.data
    ob.modifiers.clear()
    ob.data = me
    bpy.data.meshes.remove(old)

def bevel(ob, width=0.0008, seg=2, angle=40, harden=True):
    m = ob.modifiers.new("Bevel", 'BEVEL')
    m.width = width; m.segments = seg; m.limit_method = 'ANGLE'
    m.angle_limit = math.radians(angle); m.harden_normals = harden
    m.miter_outer = 'MITER_ARC'
    return m

def join(objs, name):
    objs = [o for o in objs if o]
    with bpy.context.temp_override(active_object=objs[0], selected_editable_objects=objs, object=objs[0]):
        bpy.ops.object.join()
    objs[0].name = name; objs[0].data.name = name
    return objs[0]

def tris(ob):
    dg = bpy.context.evaluated_depsgraph_get()
    me = ob.evaluated_get(dg).to_mesh()
    t = sum(len(p.vertices) - 2 for p in me.polygons)
    ob.evaluated_get(dg).to_mesh_clear()
    return t

def boolean_diff(ob, cutters):
    for c in cutters:
        m = ob.modifiers.new("B", 'BOOLEAN'); m.operation = 'DIFFERENCE'; m.object = c; m.solver = 'EXACT'; m.material_mode = 'INDEX'
        apply_mods(ob)
    for c in cutters: bpy.data.objects.remove(c, do_unlink=True)

# ---------- painted bake materials ----------
def paint_mat(name, dark, light, edge, cav=(0.05, 0.04, 0.05), metal=0.0, rough=0.5,
              bevel_r=0.0014, ao_d=0.006, edge_gain=14.0, Ldir=(0.62, 0.30, 0.72), pattern=None, ygrad=(-0.13, 0.11, 0.6, 1.1)):
    """Hand-painted look for baking: painted light gradient + edge highlight + cavity darkening."""
    m = bpy.data.materials.get(name) or bpy.data.materials.new(name)
    m.use_nodes = True
    nt = m.node_tree; nt.nodes.clear(); N = nt.nodes; Lk = nt.links.new
    out = N.new('ShaderNodeOutputMaterial')
    em = N.new('ShaderNodeEmission'); em.name = "EM"
    Lk(em.outputs[0], out.inputs[0])
    tc = N.new('ShaderNodeTexCoord')
    geo = N.new('ShaderNodeNewGeometry')
    bev = N.new('ShaderNodeBevel'); bev.inputs['Radius'].default_value = bevel_r; bev.samples = 8
    dot = N.new('ShaderNodeVectorMath'); dot.operation = 'DOT_PRODUCT'
    Lk(geo.outputs['Normal'], dot.inputs[0]); Lk(bev.outputs[0], dot.inputs[1])
    inv = N.new('ShaderNodeMath'); inv.operation = 'SUBTRACT'; inv.inputs[0].default_value = 1.0
    Lk(dot.outputs['Value'], inv.inputs[1])
    eg = N.new('ShaderNodeMath'); eg.operation = 'MULTIPLY'; eg.use_clamp = True; eg.inputs[1].default_value = edge_gain
    Lk(inv.outputs[0], eg.inputs[0])
    ao = N.new('ShaderNodeAmbientOcclusion'); ao.inputs['Distance'].default_value = ao_d; ao.samples = 16
    ao2 = N.new('ShaderNodeAmbientOcclusion'); ao2.inputs['Distance'].default_value = ao_d * 0.3; ao2.samples = 16
    aop = N.new('ShaderNodeMath'); aop.operation = 'POWER'; aop.inputs[1].default_value = 4.0
    Lk(ao.outputs['AO'], aop.inputs[0])
    em_e = N.new('ShaderNodeMath'); em_e.operation = 'MULTIPLY'; em_e.use_clamp = True
    Lk(eg.outputs[0], em_e.inputs[0]); Lk(aop.outputs[0], em_e.inputs[1])
    # painted light: object normal . L
    ld = N.new('ShaderNodeVectorMath'); ld.operation = 'DOT_PRODUCT'
    Lv = Vector(Ldir).normalized(); ld.inputs[1].default_value = Lv
    sn = N.new('ShaderNodeSeparateXYZ'); Lk(tc.outputs['Normal'], sn.inputs[0])
    az = N.new('ShaderNodeMath'); az.operation = 'ABSOLUTE'; Lk(sn.outputs['Z'], az.inputs[0])
    cn = N.new('ShaderNodeCombineXYZ'); Lk(sn.outputs['X'], cn.inputs['X']); Lk(sn.outputs['Y'], cn.inputs['Y']); Lk(az.outputs[0], cn.inputs['Z'])
    Lk(cn.outputs[0], ld.inputs[0])
    mr = N.new('ShaderNodeMapRange'); mr.inputs['From Min'].default_value = -0.25; mr.inputs['From Max'].default_value = 1.0
    Lk(ld.outputs['Value'], mr.inputs['Value'])
    base = N.new('ShaderNodeMix'); base.data_type = 'RGBA'
    base.inputs['A'].default_value = (*dark, 1); base.inputs['B'].default_value = (*light, 1)
    Lk(mr.outputs['Result'], base.inputs['Factor'])
    col = base.outputs['Result']
    if ygrad:
        so = N.new('ShaderNodeSeparateXYZ'); Lk(tc.outputs['Object'], so.inputs[0])
        yr = N.new('ShaderNodeMapRange'); yr.inputs['From Min'].default_value = ygrad[0]; yr.inputs['From Max'].default_value = ygrad[1]
        yr.inputs['To Min'].default_value = ygrad[2]; yr.inputs['To Max'].default_value = ygrad[3]
        Lk(so.outputs['Y'], yr.inputs['Value'])
        ym = N.new('ShaderNodeVectorMath'); ym.operation = 'SCALE'; Lk(col, ym.inputs[0]); Lk(yr.outputs['Result'], ym.inputs['Scale'])
        col = ym.outputs['Vector']
    if pattern:
        col = pattern(nt, col)
    ed = N.new('ShaderNodeMix'); ed.data_type = 'RGBA'
    Lk(em_e.outputs[0], ed.inputs['Factor']); Lk(col, ed.inputs['A']); ed.inputs['B'].default_value = (*edge, 1)
    # cavity: tight AO -> dark contour lines between parts
    cv = N.new('ShaderNodeMapRange'); cv.inputs['From Min'].default_value = 0.55; cv.inputs['From Max'].default_value = 0.95
    Lk(ao2.outputs['AO'], cv.inputs['Value'])
    cm = N.new('ShaderNodeMix'); cm.data_type = 'RGBA'
    Lk(cv.outputs['Result'], cm.inputs['Factor']); cm.inputs['A'].default_value = (*cav, 1)
    Lk(ed.outputs['Result'], cm.inputs['B'])
    soft = N.new('ShaderNodeMix'); soft.data_type = 'RGBA'  # broad soft AO
    soft.inputs['A'].default_value = (*[c * 0.55 for c in dark], 1)
    Lk(ao.outputs['AO'], soft.inputs['Factor']); Lk(cm.outputs['Result'], soft.inputs['B'])
    rr = N.new('ShaderNodeRGB'); rr.name = "PAINT_dummy"
    paint = N.new('ShaderNodeMix'); paint.data_type = 'RGBA'; paint.name = "PAINT"
    paint.inputs['Factor'].default_value = 0.0
    Lk(soft.outputs['Result'], paint.inputs['A'])
    mv = N.new('ShaderNodeValue'); mv.name = "METAL"; mv.outputs[0].default_value = metal
    rv = N.new('ShaderNodeValue'); rv.name = "ROUGH"; rv.outputs[0].default_value = rough
    Lk(paint.outputs['Result'], em.inputs['Color'])
    return m

def glow_mat(name="M_Glow", col=(0.0, 0.62, 1.0), strength=1.0):
    m = bpy.data.materials.get(name) or bpy.data.materials.new(name)
    m.use_nodes = True; nt = m.node_tree; nt.nodes.clear()
    out = nt.nodes.new('ShaderNodeOutputMaterial')
    mix = nt.nodes.new('ShaderNodeAddShader')
    em = nt.nodes.new('ShaderNodeEmission'); em.inputs['Color'].default_value = (*col, 1); em.inputs['Strength'].default_value = strength
    p = nt.nodes.new('ShaderNodeBsdfPrincipled'); p.inputs['Base Color'].default_value = (0.0, 0.5, 0.9, 1)
    nt.links.new(em.outputs[0], mix.inputs[0]); nt.links.new(p.outputs[0], mix.inputs[1])
    nt.links.new(mix.outputs[0], out.inputs[0])
    return m

def bake_set(ob, prefix, size=1024, samples=24):
    """Bake PAINT/METAL/ROUGH of ob's paint materials into images, then build final PBR material."""
    sc = bpy.context.scene
    sc.render.engine = 'CYCLES'
    try:
        prefs = bpy.context.preferences.addons['cycles'].preferences
        prefs.compute_device_type = 'OPTIX'; prefs.get_devices()
        for d in prefs.devices: d.use = True
        sc.cycles.device = 'GPU'
    except Exception:
        pass
    sc.cycles.samples = samples
    imgs = {}
    for kind in ("COLOR", "METAL", "ROUGH"):
        im = bpy.data.images.get(f"{prefix}_{kind}")
        if im: bpy.data.images.remove(im)
        im = bpy.data.images.new(f"{prefix}_{kind}", size, size, alpha=False)
        if kind != "COLOR": im.colorspace_settings.name = 'Non-Color'
        imgs[kind] = im
        for m in [x for x in ob.data.materials if x]:
            nt = m.node_tree
            em = nt.nodes["EM"]
            src = {"COLOR": nt.nodes["PAINT"].outputs["Result"], "METAL": nt.nodes["METAL"].outputs[0], "ROUGH": nt.nodes["ROUGH"].outputs[0]}[kind]
            nt.links.new(src, em.inputs['Color'])
            tn = nt.nodes.get("BAKE_T") or nt.nodes.new('ShaderNodeTexImage'); tn.name = "BAKE_T"
            tn.image = im
            nt.nodes.active = tn
        sc.render.bake.margin = 6
        sc.cycles.bake_type = 'EMIT'
        for o in bpy.context.view_layer.objects: o.select_set(False)
        ob.select_set(True); bpy.context.view_layer.objects.active = ob
        bpy.ops.object.bake(type='EMIT')
        im.filepath_raw = ROOT + rf"\assets\models\textures\{prefix}_{kind}.png"
        im.file_format = 'PNG'; im.save()
    for m in [x for x in ob.data.materials if x]:
        nt = m.node_tree; nt.links.new(nt.nodes["PAINT"].outputs["Result"], nt.nodes["EM"].inputs['Color'])
    return imgs

def pbr_mat(name, imgs, emis=None):
    m = bpy.data.materials.get(name) or bpy.data.materials.new(name)
    m.use_nodes = True; nt = m.node_tree; nt.nodes.clear()
    out = nt.nodes.new('ShaderNodeOutputMaterial')
    p = nt.nodes.new('ShaderNodeBsdfPrincipled'); nt.links.new(p.outputs[0], out.inputs[0])
    for kind, sock in (("COLOR", 'Base Color'), ("METAL", 'Metallic'), ("ROUGH", 'Roughness')):
        t = nt.nodes.new('ShaderNodeTexImage'); t.image = imgs[kind]
        nt.links.new(t.outputs['Color'], p.inputs[sock])
    return m
