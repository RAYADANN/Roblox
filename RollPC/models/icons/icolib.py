# Shared helpers for store-icon renders (Make a Robot). Blender 4.2+/5.x, Eevee, transparent film.
import bpy, os, json, math
from mathutils import Vector
UP = os.environ.get('ROLLPC_MODELS', '/mnt/user-data/uploads/RollPC/models')
GLOW_ONLY = False          # second pass: only emission (for the bloom composite)
_cache = {}; _img = {}

def reset(res=512):
    bpy.ops.wm.read_factory_settings(use_empty=True)
    sc = bpy.context.scene
    sc.render.engine = 'BLENDER_EEVEE'
    try: sc.eevee.taa_render_samples = 48
    except Exception: pass
    for a in ('use_shadows', 'use_raytracing'):
        try: setattr(sc.eevee, a, True)
        except Exception: pass
    sc.render.resolution_x = sc.render.resolution_y = res
    sc.render.film_transparent = True
    sc.render.image_settings.file_format = 'PNG'; sc.render.image_settings.color_mode = 'RGBA'
    sc.view_settings.view_transform = 'Standard'; sc.view_settings.look = 'None'
    sc.view_settings.exposure = 0.0
    w = bpy.data.worlds.new('w'); sc.world = w; w.use_nodes = True
    bg = w.node_tree.nodes['Background']; bg.inputs[0].default_value = (0.42, 0.48, 0.62, 1); bg.inputs[1].default_value = 0.9
    return sc

def _tex(name):
    if name not in _img:
        im = bpy.data.images.load(os.path.join(UP, 'themes', 'data', name))
        if 'normal' in name: im.colorspace_settings.name = 'Non-Color'
        _img[name] = im
    return _img[name]

def lin(col): return (*[max(0.0, c) ** 2.2 for c in col[:3]], 1)

def mat(col, kind, emit=None, rough=0.5, metal=0.0, studs=True):
    """kind Glow/Eyes/Neon or emit=strength -> emissive. Others get the stud texture."""
    key = (tuple(round(c, 3) for c in col), kind, emit, rough, metal, studs, GLOW_ONLY)
    if key in _cache: return _cache[key]
    m = bpy.data.materials.new(f'{kind}'); m.use_nodes = True; nt = m.node_tree; b = nt.nodes['Principled BSDF']
    L = lin(col)
    glow = emit is not None or kind in ('Glow', 'Eyes', 'Neon')
    if GLOW_ONLY:
        b.inputs['Base Color'].default_value = (0, 0, 0, 1); b.inputs['Roughness'].default_value = 1
        b.inputs['Specular IOR Level'].default_value = 0
        if glow:
            b.inputs['Emission Color'].default_value = L; b.inputs['Emission Strength'].default_value = emit or 3.0
        _cache[key] = m; return m
    b.inputs['Roughness'].default_value = rough; b.inputs['Metallic'].default_value = metal
    if glow:
        b.inputs['Base Color'].default_value = L
        b.inputs['Emission Color'].default_value = L; b.inputs['Emission Strength'].default_value = emit or 3.0
    elif studs:
        t = nt.nodes.new('ShaderNodeTexImage'); t.image = _tex('stud_color.png')
        mix = nt.nodes.new('ShaderNodeMix'); mix.data_type = 'RGBA'; mix.inputs[6].default_value = L
        nt.links.new(t.outputs['Alpha'], mix.inputs[0]); nt.links.new(t.outputs['Color'], mix.inputs[7])
        nt.links.new(mix.outputs[2], b.inputs['Base Color'])
        tn = nt.nodes.new('ShaderNodeTexImage'); tn.image = _tex('stud_normal.png')
        nm = nt.nodes.new('ShaderNodeNormalMap'); nt.links.new(tn.outputs['Color'], nm.inputs['Color'])
        nt.links.new(nm.outputs['Normal'], b.inputs['Normal'])
    else:
        b.inputs['Base Color'].default_value = L
    _cache[key] = m; return m

def load_blend(path, parts_json, prefix=None, glow_kinds=('Glow', 'Eyes'), emit=3.0):
    """Append objects of a theme/core .blend, recolour from parts.json like preview.py. Returns list of objects."""
    meta = json.load(open(parts_json))
    cols = {p['name']: (p['color'], p['kind']) for p in meta['parts']}
    with bpy.data.libraries.load(path) as (src, dst):
        dst.objects = [n for n in src.objects if (prefix is None or n.startswith(prefix))]
    sc = bpy.context.scene; out = []
    for o in dst.objects:
        if o is None or o.name not in cols: continue
        sc.collection.objects.link(o)
        col, kind = cols[o.name]
        e = emit if kind in glow_kinds else (emit * 0.8 if kind.startswith('Ring') and False else None)
        o.data.materials.clear(); o.data.materials.append(mat(col, kind, e))
        out.append(o)
    return out

def bbox(objs):
    pts = [o.matrix_world @ Vector(c) for o in objs for c in o.bound_box]
    lo = Vector([min(p[i] for p in pts) for i in range(3)]); hi = Vector([max(p[i] for p in pts) for i in range(3)])
    return lo, hi

def group(objs, name='grp'):
    """Parent objects to an empty at their bbox-bottom centre; returns the empty."""
    lo, hi = bbox(objs)
    e = bpy.data.objects.new(name, None); bpy.context.scene.collection.objects.link(e)
    e.location = ((lo.x + hi.x) / 2, (lo.y + hi.y) / 2, lo.z)
    bpy.context.view_layer.update()
    for o in objs:
        mw = o.matrix_world.copy(); o.parent = e; o.matrix_parent_inverse = e.matrix_world.inverted(); o.matrix_world = mw
    return e

def box(name, x0, x1, y0, y1, z0, z1, m, bevel=0.0):
    import bmesh
    me = bpy.data.meshes.new(name); bm = bmesh.new()
    bmesh.ops.create_cube(bm, size=1.0)
    for v in bm.verts:
        v.co.x = x0 if v.co.x < 0 else x1; v.co.y = y0 if v.co.y < 0 else y1; v.co.z = z0 if v.co.z < 0 else z1
    # box-projected UV so the stud texture tiles 1 stud per 0.25 units on every face
    uv = bm.loops.layers.uv.new()
    S = 4.0
    for f in bm.faces:
        n = f.normal; ax = max(range(3), key=lambda i: abs(n[i]))
        for l in f.loops:
            c = l.vert.co
            u, v = [(c.y, c.z), (c.x, c.z), (c.x, c.y)][ax]
            l[uv].uv = (u * S, v * S)
    bm.to_mesh(me); bm.free()
    o = bpy.data.objects.new(name, me); bpy.context.scene.collection.objects.link(o); o.data.materials.append(m)
    if bevel:
        md = o.modifiers.new('bv', 'BEVEL'); md.width = bevel; md.segments = 1; md.limit_method = 'ANGLE'
    return o

def cyl(name, r, h, m, verts=16, loc=(0, 0, 0), rot=(0, 0, 0)):
    bpy.ops.mesh.primitive_cylinder_add(vertices=verts, radius=r, depth=h, location=loc, rotation=rot)
    o = bpy.context.active_object; o.name = name; o.data.materials.append(m)
    return o

def camera(target, yaw_deg, pitch_deg, dist, lens=50, ortho=None):
    sc = bpy.context.scene
    cam = bpy.data.cameras.new('cam'); cam.lens = lens
    if ortho: cam.type = 'ORTHO'; cam.ortho_scale = ortho
    co = bpy.data.objects.new('cam', cam); sc.collection.objects.link(co); sc.camera = co
    a = math.radians(yaw_deg); p = math.radians(pitch_deg); t = Vector(target)
    co.location = t + Vector((dist * math.sin(a) * math.cos(p), -dist * math.cos(a) * math.cos(p), dist * math.sin(p)))
    co.rotation_euler = (t - co.location).to_track_quat('-Z', 'Y').to_euler()
    return co

def light(kind, loc, energy, color=(1, 1, 1), size=1.0, target=(0, 0, 2)):
    L = bpy.data.lights.new(kind, kind); L.energy = energy; L.color = color
    if kind == 'AREA': L.size = size
    o = bpy.data.objects.new(kind, L); bpy.context.scene.collection.objects.link(o); o.location = loc
    o.rotation_euler = (Vector(target) - Vector(loc)).to_track_quat('-Z', 'Y').to_euler()
    return o

def rig_lights(target, key_col=(1, 0.96, 0.9), rim_col=(0.55, 0.8, 1.0), rim2_col=(1.0, 0.55, 0.9), s=1.0):
    t = Vector(target)
    light('AREA', t + Vector((-5, -6, 6)) * s, 900 * s * s, key_col, 5 * s, target)       # key, front-left high
    light('AREA', t + Vector((6, -3, 1.5)) * s, 250 * s * s, (0.9, 0.95, 1), 4 * s, target)  # fill
    light('AREA', t + Vector((5, 6, 4)) * s, 1400 * s * s, rim_col, 3 * s, target)        # rim back-right
    light('AREA', t + Vector((-6, 5, 3)) * s, 1100 * s * s, rim2_col, 3 * s, target)      # rim back-left

def render(path):
    sc = bpy.context.scene; sc.render.filepath = path
    bpy.ops.render.render(write_still=True)

def run(build, name, outdir):
    """Render colour pass, then emission-only pass (for bloom). build() must rebuild the whole scene."""
    global GLOW_ONLY
    for gp in (False, True):
        GLOW_ONLY = gp; _cache.clear(); _img.clear()
        sc = reset()
        if gp:
            try: sc.eevee.taa_render_samples = 12
            except Exception: pass
        build()
        if gp:
            sc.world.node_tree.nodes['Background'].inputs[1].default_value = 0
            for o in sc.objects:
                if o.type == 'LIGHT': o.data.energy = 0
        render(os.path.join(outdir, f'{name}_{"glow" if gp else "color"}.png'))

def brick_coin(name, loc, rot, r=0.5, m_gold=None, m_dark=None, m_hi=None):
    """Chunky 12-sided gold brick coin: rim, face, raised centre stud-square."""
    o = cyl(name, r, 0.2, m_gold, verts=12, loc=(0, 0, 0))
    i = cyl(name + '_in', r * 0.74, 0.24, m_dark, verts=12)
    c = box(name + '_c', -r * 0.32, r * 0.32, -r * 0.32, r * 0.32, -0.16, 0.16, m_hi)
    c.rotation_euler = (0, 0, math.radians(45))
    for k in (i, c): k.parent = o
    o.location = loc; o.rotation_euler = rot
    return o

def fit(margin=1.08, center_shift=(0, 0), exclude=()):
    """Move the scene camera along its view axis so every mesh fits the square frame (with margin)."""
    sc = bpy.context.scene; co = sc.camera; dg = bpy.context.evaluated_depsgraph_get()
    pts = []
    for o in sc.objects:
        if o.type == 'MESH' and not any(o.name.startswith(x) for x in exclude):
            pts += [o.matrix_world @ Vector(c) for c in o.bound_box]
    flat = [v for p in pts for v in p]
    loc, _ = co.camera_fit_coords(dg, flat)
    co.location = loc
    co.data.lens = co.data.lens / margin
    co.data.shift_x, co.data.shift_y = center_shift
