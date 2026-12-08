import bpy, bmesh, math
import numpy as np
from mathutils import Vector
import lib2
from lib2 import *

# ---------- pieces with a paint colour (sRGB tuple) ----------
def K(pts, col=None, bw=0.035, seg=2, ang=20, ops=None):
    d = H(pts, bw=bw, ops=ops, ang=ang, seg=seg)
    d['col'] = col
    return d

def KC(c, axis, r, h, seg=10, r2=None, col=None, bw=0.02, rot=0.0):
    d = H(cyl(c, axis, r, h, seg, r2, rot), bw=bw, ang=40, seg=2)
    d['col'] = col
    return d

def srgb2lin(c):
    c = np.asarray(c, dtype=float)
    return np.where(c <= 0.04045, c / 12.92, ((c + 0.055) / 1.055) ** 2.4)

STUD = 1.6  # template units -> game studs (1 UV unit = 1 stud)
def add_uv(me):
    import numpy as np
    co = np.array([v.co[:] for v in me.vertices]) * STUD
    mn = co.min(0)
    uv = me.uv_layers.new(name='UVMap')
    for p in me.polygons:
        n = p.normal; a = int(np.argmax(np.abs(n)))
        for li in p.loop_indices:
            c = co[me.loops[li].vertex_index] - mn
            if a == 0: u, v = (c[1] if n[0] < 0 else -c[1]), c[2]
            elif a == 1: u, v = (c[0] if n[1] > 0 else -c[0]), c[2]
            else: u, v = c[0], (c[1] if n[2] > 0 else -c[1])
            uv.data[li].uv = (u, v)

def build_object(name, pcs, smooth=True, default_col=(0.5, 0.5, 0.5)):
    bm = bmesh.new()
    for pc in pcs:
        me = lib2.piece_mesh(pc)
        add_uv(me)
        col = pc.get('col') or default_col
        lc = list(srgb2lin(col)) + [1.0]
        at = me.color_attributes.new('base', 'FLOAT_COLOR', 'CORNER')
        for d in at.data: d.color = lc
        bm.from_mesh(me); bpy.data.meshes.remove(me)
    me = bpy.data.meshes.new(name); bm.to_mesh(me); bm.free()
    ob = bpy.data.objects.new(name, me)
    bpy.context.scene.collection.objects.link(ob)
    for p in me.polygons: p.use_smooth = smooth
    if smooth:
        w = ob.modifiers.new('wn', 'WEIGHTED_NORMAL'); w.keep_sharp = True; w.weight = 100; w.mode = 'FACE_AREA'
    t = ob.modifiers.new('tri', 'TRIANGULATE'); t.keep_custom_normals = True
    dg = bpy.context.evaluated_depsgraph_get()
    me2 = bpy.data.meshes.new_from_object(ob.evaluated_get(dg), preserve_all_data_layers=True, depsgraph=dg)
    ob.modifiers.clear(); old = ob.data; ob.data = me2; bpy.data.meshes.remove(old); me2.name = name
    return ob

def realize(part, defaults):
    groups = {}
    for side, kind, pc in part.pieces:
        if part.paired and side is None:
            for sd in ('L', 'R'):
                q = pc if sd == 'L' else lib2.mirror(pc)
                if sd == 'R' and 'col' in pc: q['col'] = pc['col']
                groups.setdefault((sd, kind), []).append(q)
        else:
            groups.setdefault((side, kind), []).append(pc)
    out = []
    for (side, kind), pl in sorted(groups.items(), key=lambda kv: (str(kv[0][0]), kv[0][1])):
        seg = part.name + '_' + (part.sidename + side + '_' if side else '') + kind
        ob = build_object(seg, pl, smooth=True, default_col=defaults.get(kind, (0.5, 0.5, 0.5)))
        ob['kind'] = kind; ob['side'] = side or ''; ob['part'] = part.name
        out.append(ob)
    return out
