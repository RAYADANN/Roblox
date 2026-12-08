# gearlib: builder for the tower GEAR wearables of Make a Robot (brick + studs style, v6 toolkit).
# Coordinates: GABARIT studs of the planche avatar (R6: torso x+-1 y2..4 z+-0.5, head centre y4.625 size 1.25,
# arms x+-1..2 y2..4, legs x+-0..1 y0..2). +X = character's LEFT, +Y up, +Z = FRONT (gabarit faces +Z).
# One gear = several "parties" (names fixed by EquipementPieces.PARTIES). Each partie -> ONE MeshPart with
# vertex colours (Body/Dark/Accent/...) + stud UVs, plus '<partie>_Neon' for its Glow pieces.
import math, json, os, sys
import bpy, bmesh
import numpy as np
from mathutils import Vector
HERE = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, HERE)
import lib6
lib6.SC = 1.0                      # author directly in studs
import lib2
from lib2 import Part, mirror
from tlib import TB

STUDS_PER_STUD = 2.0               # stud tile = 0.5 stud (gear is avatar scale)

RARITY = {  # Equipment.RARETES
    'common': '#B8B8B8', 'uncommon': '#4BE37A', 'rare': '#3AA8FF', 'epic': '#B05CFF',
    'legendary': '#FFB21C', 'mythic': '#FF3C5A', 'secret': '#FF5CF0'}
BASE = {'Dark': '#2A2C34', 'Accent': '#AEB5C2', 'Lt': '#E6EAF0', 'Hz': '#FFC21A', 'Blk': '#17181D',
        'Cool': '#5FE6FF', 'Red': '#D8303C', 'Cu': '#C9773A'}


def hexrgb(h):
    h = h.lstrip('#'); return tuple(int(h[i:i + 2], 16) / 255 for i in (0, 2, 4))


def shade(h, f):
    r, g, b = hexrgb(h); return (r * f, g * f, b * f)


class Gear:
    def __init__(self, objet, label, rarity, glow=None, body=None):
        self.objet, self.label, self.rarity = objet, label, rarity
        self.cols = {k: hexrgb(v) for k, v in BASE.items()}
        self.cols['Body'] = hexrgb(body or RARITY[rarity])
        self.cols['Body2'] = shade(body or RARITY[rarity], 0.62)          # darker body tone
        self.glow = hexrgb(glow or RARITY[rarity])
        self.parts = []            # (name, Part, neon_whole)

    def part(self, name, neon_whole=False):
        p = Part(name)
        self.parts.append((name, p, neon_whole))
        return TB(p)

    def mirror_of(self, src_builder, name):
        """right-side copy (x -> -x) of a left partie"""
        p = Part(name)
        neon = next(nw for (n, q, nw) in self.parts if q is src_builder.p)
        for side, kind, pc in src_builder.p.pieces:
            p.pieces.append((side, kind, mirror(pc)))
        self.parts.append((name, p, neon))
        return TB(p)


def _uv_col(me, flat, col):
    co = np.array([v.co[:] for v in me.vertices]) * STUDS_PER_STUD
    mn = co.min(0)
    uv = me.uv_layers.new(name='UVMap')
    ca = me.color_attributes.new('Col', 'BYTE_COLOR', 'CORNER')
    for p in me.polygons:
        n = p.normal; a = int(np.argmax(np.abs(n)))
        for li in p.loop_indices:
            ca.data[li].color_srgb = (*col, 1.0)
            if flat:
                uv.data[li].uv = (0.015, 0.015); continue
            c = co[me.loops[li].vertex_index] - mn
            if a == 0: u, v = (c[1] if n[0] < 0 else -c[1]), c[2]
            elif a == 1: u, v = (c[0] if n[1] > 0 else -c[0]), c[2]
            else: u, v = c[0], (c[1] if n[2] > 0 else -c[1])
            uv.data[li].uv = (u, v)


def _object(name, pcs_cols):
    bm = bmesh.new()
    for pc, col in pcs_cols:
        me = lib2.piece_mesh(pc)
        if len(me.vertices) < 4 or len(me.polygons) < 4:
            print('DEGENERATE', name); bpy.data.meshes.remove(me); continue
        _uv_col(me, pc.get('flat', False), col)
        bm.from_mesh(me); bpy.data.meshes.remove(me)
    bmesh.ops.triangulate(bm, faces=bm.faces[:])
    me = bpy.data.meshes.new(name); bm.to_mesh(me); bm.free()
    for p in me.polygons: p.use_smooth = False
    # origin at bbox centre
    vs = np.array([v.co[:] for v in me.vertices])
    mn, mx = vs.min(0), vs.max(0); c = (mn + mx) / 2
    for v in me.vertices: v.co = Vector(v.co) - Vector(c)
    ob = bpy.data.objects.new(name, me); ob.location = Vector(c)
    bpy.context.scene.collection.objects.link(ob)
    # blender (x, y=-z, z=y) -> gabarit
    centre = [float(c[0]), float(c[2]), float(-c[1])]
    size = [float(mx[0] - mn[0]), float(mx[2] - mn[2]), float(mx[1] - mn[1])]
    return ob, centre, size, len(me.polygons)


def realize(g):
    """-> list of mesh records; creates Blender objects named '<objet>__<mesh>'"""
    recs = []
    for name, p, neon_whole in g.parts:
        groups = {'hab': [], 'neon': []}
        for side, kind, pc in p.pieces:
            if neon_whole or kind in ('Glow', 'Eyes'):
                groups['neon'].append((pc, (1, 1, 1)))
            else:
                groups['hab'].append((pc, g.cols.get(kind, g.cols['Body'])))
        for key, pcs in groups.items():
            if not pcs: continue
            mesh = name if (key == 'hab' or neon_whole) else name + '_Neon'
            ob, c, s, t = _object(f'{g.objet}__{mesh}', pcs)
            neon = key == 'neon'
            ob['neon'] = neon
            recs.append({'objet': g.objet, 'nom': mesh, 'partie': name, 'neon': neon, 'centre': c, 'taille': s,
                         'tris': t, 'couleur': '#%02X%02X%02X' % tuple(int(round(x * 255)) for x in g.glow) if neon else None,
                         'obj': ob.name})
    return recs
