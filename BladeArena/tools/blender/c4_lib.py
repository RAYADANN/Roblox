# BladeArena concepts v4 — blockout lib: hc_lib + glow ("*#hex" colour = emissive) + per-vertex gradients + 2-pass Workbench render + PIL bloom.
import bpy, bmesh, math, json, os, sys
from mathutils import Vector
HERE = os.path.dirname(os.path.abspath(__file__))
exec(open(os.path.join(HERE, "hc_lib.py"), encoding="utf-8").read())

_M_hc = M
def M(h):
    return _M_hc(h.lstrip("*"))

def _tag(o, col):
    if col.startswith("*"): o["glow"] = 1
    o["hex"] = col.lstrip("*")
    return o

_obm = obj_from_bm
def obj_from_bm(bm, name, col):
    return _tag(_obm(bm, name, col), col)

_tube = tube
def tube(pts, rad, col, zs=1.0):
    return _tag(_tube(pts, rad, col, zs), col)

def grad(o, stops, axis="u", glow=None):
    """per-vertex gradient over the object's extent. stops: [(t, '#hex'), ...]; axis u (along knife) / v (across) / r (radial from bbox centre)"""
    o["grad"] = json.dumps([stops, axis]);
    if glow is not None: o["glow"] = 1 if glow else 0
    return o

def bl(u0, u1, wt, wb, col, d=0.009, curve=0.0, pt=0.6, pb=1.0, z=0.0, tipv=0.0, n=50):
    """generic blade: centre line bends by curve*t^2 (+tipv*t), top/bottom half-widths taper to 0"""
    def f(u):
        t = min(1.0, max(0.0, (u - u0) / (u1 - u0))); c = curve * t * t + tipv * t
        return c + wt * (1 - t) ** pt, c - wb * (1 - t) ** pb
    return poly(outline_from(f, u0, u1, n), col, d, z)

def bevel_blade(u0, u1, wt, wb, col, edge, d=0.009, **kw):
    """blade with a contrasting (often glowing) edge band: outer = edge colour, inner = body (inset)"""
    a = bl(u0, u1, wt, wb, edge, d, **kw)
    kw2 = dict(kw); b = bl(u0 + (u1 - u0) * 0.02, u1 - (u1 - u0) * 0.08, wt * 0.72, wb * 0.72, col, d * 1.25, **kw2)
    return a, b

def _hex(h):
    return lin(h)

def _lerp_stops(stops, t):
    t = min(1.0, max(0.0, t))
    for (t0, c0), (t1, c1) in zip(stops, stops[1:]):
        if t <= t1:
            k = 0 if t1 == t0 else (t - t0) / (t1 - t0); a, b = _hex(c0), _hex(c1)
            return tuple(a[i] + (b[i] - a[i]) * k for i in range(3))
    return _hex(stops[-1][1])

def finalize(col):
    """curves -> meshes; colour attributes Col (shade) + Glo (glow mask)."""
    dg = bpy.context.evaluated_depsgraph_get()
    for o in list(col.objects):
        if o.type == "CURVE":
            me = bpy.data.meshes.new_from_object(o.evaluated_get(dg))
            n = bpy.data.objects.new(o.name + "_m", me); n.matrix_world = o.matrix_world.copy()
            for k in o.keys(): n[k] = o[k]
            col.objects.link(n); bpy.data.objects.remove(o, do_unlink=True)
    for o in col.objects:
        if o.type != "MESH": continue
        me = o.data; base = _hex(o.get("hex", "#888888")); g = json.loads(o["grad"]) if "grad" in o else None
        glow = bool(o.get("glow", 0))
        ca = me.color_attributes.new("Col", "FLOAT_COLOR", "POINT"); cg = me.color_attributes.new("Glo", "FLOAT_COLOR", "POINT")
        ws = [o.matrix_world @ v.co for v in me.vertices]
        if g:
            stops, axis = g
            if axis == "u": vals = [w.y for w in ws]
            elif axis == "v": vals = [-w.x for w in ws]
            else:
                cx = sum(w.x for w in ws) / len(ws); cy = sum(w.y for w in ws) / len(ws); vals = [math.hypot(w.x - cx, w.y - cy) for w in ws]
            lo, hi = min(vals), max(vals); rng = (hi - lo) or 1.0
            cols = [_lerp_stops(stops, (x - lo) / rng) for x in vals]
        else:
            cols = [base] * len(ws)
        for i, c in enumerate(cols):
            ca.data[i].color = (*c, 1.0); cg.data[i].color = (*c, 1.0) if glow else (0, 0, 0, 1)
        me.color_attributes.active_color_name = "Col"; me.attributes.default_color_name = "Col"

def setup_render(cam_u=0.05, ortho=0.46, res=(1300, 620)):
    sc = bpy.context.scene; sc.render.engine = "BLENDER_WORKBENCH"; sh = sc.display.shading
    sh.light = "STUDIO"; sh.color_type = "VERTEX"; sh.show_object_outline = True; sh.object_outline_color = (0.02, 0.02, 0.05)
    sh.show_cavity = True; sh.cavity_type = "WORLD"; sh.show_specular_highlight = True
    sc.display.render_aa = "16"; sc.render.film_transparent = True
    sc.render.resolution_x, sc.render.resolution_y = res; sc.render.resolution_percentage = 100
    sc.render.image_settings.file_format = "PNG"; sc.render.image_settings.color_mode = "RGBA"; sc.view_settings.view_transform = "Standard"
    cam = bpy.data.objects.get("HC_Cam")
    if not cam:
        cd = bpy.data.cameras.new("HC_Cam"); cam = bpy.data.objects.new("HC_Cam", cd); sc.collection.objects.link(cam)
    cam.data.type = "ORTHO"; cam.data.ortho_scale = ortho; cam.location = (0.0, cam_u, 1.0); cam.rotation_euler = (0, 0, math.radians(90)); sc.camera = cam

def _vis(colname):
    for o in bpy.context.scene.objects:
        if o.type in ("CAMERA", "LIGHT"): continue
        inside = any(c.name == colname for c in o.users_collection)
        if inside and (o.name.endswith("_Outline") or o.type == "EMPTY"): inside = False
        o.hide_render = not inside

def render2(colname, path):
    """pass A: shaded vertex colour; pass B: flat glow mask (same occlusion)"""
    sc = bpy.context.scene; sh = sc.display.shading; _vis(colname)
    sc.render.filepath = path; bpy.ops.render.render(write_still=True)
    objs = [o for o in bpy.data.collections[colname].objects if o.type == "MESH"]
    for o in objs: o.data.color_attributes.active_color_name = "Glo"; o.data.attributes.default_color_name = "Glo"
    sh.light = "FLAT"; sh.show_object_outline = False; sh.show_cavity = False; sh.show_specular_highlight = False
    sc.render.filepath = path.replace(".png", "_glow.png"); bpy.ops.render.render(write_still=True)
    for o in objs: o.data.color_attributes.active_color_name = "Col"; o.data.attributes.default_color_name = "Col"
    sh.light = "STUDIO"; sh.show_object_outline = True; sh.show_cavity = True; sh.show_specular_highlight = True

def import_base(fbx, colname):
    c = bpy.data.collections.get(colname)
    if c: return c
    c = bpy.data.collections.new(colname); bpy.context.scene.collection.children.link(c)
    before = set(bpy.data.objects); bpy.ops.import_scene.fbx(filepath=fbx)
    for o in set(bpy.data.objects) - before:
        for uc in list(o.users_collection): uc.objects.unlink(o)
        c.objects.link(o)
        if o.name.endswith("_Outline") or o.type != "MESH": o.hide_render = True
    return c

def render_base(colname, path):
    sc = bpy.context.scene; sh = sc.display.shading; sh.color_type = "TEXTURE"; _vis(colname)
    sc.render.filepath = path; bpy.ops.render.render(write_still=True); sh.color_type = "VERTEX"
