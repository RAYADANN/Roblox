# Steal a Door - agent 3d-A: lootboxes (Subway-Surfers-style mystery box), doors (5 rarities), Forest pedestal.
# Blender 5.x, 1 unit = 1 stud. Z up, model FRONT faces +Y. Origin = bottom centre of the footprint.
# Usage (Blender MCP / console):
#   ROOT = r"C:\Projects\Roblox\StealADoor"; exec(open(ROOT + r"\tools\blender\sad_build.py").read())
#   build_everything(); setup_render(); render_previews()      # previews -> docs/references/3d_previews
#   export_all()                                              # bake 1 texture per model + FBX -> assets/models/<cat>/
# Materials: procedural (gradient by model height "gz" attribute, stud overlay, stone noise, wood grain, stars, AO).
# For Roblox every model is baked into ONE 1024 texture (Cycles EMIT bake) shared by its non-neon parts.
# Neon parts are separate meshes "<Part>_Neon<N>" -> in Roblox Material=Neon, colour from the report.
# FBX: axis_forward='Z', axis_up='Y' -> Blender +Y (front) = Roblox LookVector (-Z) (Snowboard 3d_import lesson).
import bpy, bmesh, math, os, random
import numpy as np
from mathutils import Vector, Matrix, Euler

ROOT = globals().get("ROOT", r"C:\Projects\Roblox\StealADoor")
OUTM = os.path.join(ROOT, "assets", "models")
PREV = os.path.join(ROOT, "docs", "references", "3d_previews")
FONT = r"C:\Windows\Fonts\ariblk.ttf"
PI = math.pi


def _h(h):
    h = h.lstrip("#"); return [int(h[i:i + 2], 16) / 255 for i in (0, 2, 4)]


def lin(h):
    return [x / 12.92 if x <= 0.04045 else ((x + 0.055) / 1.055) ** 2.4 for x in _h(h)] + [1.0]


# ------------------------------------------------------------------ palette (bottom colour, top colour, options)
MS = {}


def MDEF(key, c0, c1=None, rough=0.55, metal=0.0, stud=0.0, noise=0.0, nscale=1.6, grain=0.0, stars=0.0, ao=0.5, spec=0.5):
    MS[key] = dict(c0=c0, c1=c1 or c0, rough=rough, metal=metal, stud=stud, noise=noise, nscale=nscale,
                   grain=grain, stars=stars, ao=ao, spec=spec)


MDEF("gold", "#B8701A", "#FFD84A", rough=0.28, metal=0.35, noise=0.08, nscale=3)
MDEF("gold_dk", "#7A4810", "#C58A24", rough=0.35, metal=0.3)
MDEF("bronze", "#6E4224", "#C08550", rough=0.4, metal=0.25, noise=0.1)
MDEF("silver", "#6F7C94", "#E4ECF7", rough=0.25, metal=0.3)
MDEF("white", "#DCE3EE", "#FFFFFF", rough=0.35, ao=0.15)
MDEF("badge_dark", "#1A1233", "#3A2366", rough=0.3, ao=0.2)
MDEF("cream", "#E8D9B8", "#FFF6E0", rough=0.4)
MDEF("p_green", "#1C7531", "#4FC955", stud=0.55, rough=0.45)
MDEF("q_green", "#0F4A1F", "#1F7A34", rough=0.4)
MDEF("p_blue", "#1B48B5", "#3D8DFF", stud=0.55, rough=0.45)
MDEF("q_blue", "#0F2E7A", "#1E56C8", rough=0.4)
MDEF("p_red", "#A51A28", "#FF4A55", stud=0.55, rough=0.45)
MDEF("q_red", "#6A0E18", "#B51E2C", rough=0.4)
MDEF("mythic", "#5A0F57", "#E040C8", rough=0.25, metal=0.3)
MDEF("gem_blue", "#1E6BFF", "#9CD8FF", rough=0.08, ao=0.2)
MDEF("gem_purple", "#7A2BD9", "#E2A6FF", rough=0.08, ao=0.2)
MDEF("gem_orange", "#E0620E", "#FFD27A", rough=0.08, ao=0.2)
MDEF("gem_pink", "#E0208F", "#FFB3E6", rough=0.08, ao=0.2)
MDEF("gem_green", "#13A34A", "#9BFFB8", rough=0.08, ao=0.2)
MDEF("wood", "#5A361C", "#8F5B34", grain=0.7, rough=0.7)
MDEF("wood_lt", "#7A4E2C", "#BA8650", grain=0.6, rough=0.7)
MDEF("wood_dk", "#3A2112", "#62401F", grain=0.6, rough=0.75)
MDEF("shingle", "#5E2A1E", "#A24A33", grain=0.3, rough=0.7)
MDEF("iron", "#262932", "#565C6B", rough=0.4, metal=0.35)
MDEF("stone", "#596070", "#99A1B0", noise=0.55, rough=0.8)
MDEF("stone_lt", "#78808F", "#BCC3CF", noise=0.5, rough=0.8)
MDEF("stone_rune", "#4E5A6E", "#8C9BB4", noise=0.5, rough=0.8)
MDEF("moss", "#2C6420", "#73BE3C", noise=0.7, nscale=5, rough=0.9, ao=0.35)
MDEF("moss_dk", "#1C4517", "#3E8A28", noise=0.6, nscale=5, rough=0.9)
MDEF("leaf", "#2F7A2A", "#7ACB45", noise=0.3, nscale=4, rough=0.7)
MDEF("dirt", "#45301F", "#6B4C33", noise=0.6, rough=0.95)
MDEF("mush_stem", "#CDBE9E", "#F4ECD8", rough=0.6)
MDEF("velvet", "#33115C", "#7A34C8", noise=0.15, nscale=9, rough=0.85)
MDEF("space", "#090C24", "#1F2766", stars=1.0, rough=0.3)
MDEF("space_metal", "#151935", "#3D4688", rough=0.3, metal=0.25)
MDEF("crystal", "#B8500C", "#FFC54D", rough=0.08, ao=0.25)
MDEF("crystal_dk", "#6E2A06", "#C25A10", rough=0.1)
MDEF("rock_dk", "#211B30", "#4B3F66", noise=0.5, rough=0.8)
MDEF("sign", "#2A170C", "#4D2F1A", grain=0.35, rough=0.75)
MDEF("portal", "#160A2E", "#2A1554", rough=0.9, ao=0.0)
MDEF("lamp", "#2A2D36", "#4A4F5C", rough=0.4, metal=0.3)

# ------------------------------------------------------------------ materials
_STUD_IMG = "sad_stud_tile"


def stud_image():
    img = bpy.data.images.get(_STUD_IMG)
    if img: return img
    n = 64
    y, x = np.mgrid[0:n, 0:n].astype(np.float32)
    u = (x + 0.5) / n - 0.5; v = (y + 0.5) / n - 0.5
    r = np.sqrt(u * u + v * v)
    val = np.full((n, n), 0.5, np.float32)
    R = 0.30
    inside = r < R
    # dome shading: light from top-left (+v up in image space)
    nd = np.clip((u * -0.7 + v * 0.7) / R, -1, 1)
    val = np.where(inside, 0.55 + 0.16 * nd, val)
    ring = (r >= R) & (r < R + 0.035)
    val = np.where(ring, 0.5 - 0.20 * np.clip(-(u * -0.7 + v * 0.7) / R + 0.4, 0, 1), val)
    hi = inside & (r > R - 0.05) & ((u * -0.7 + v * 0.7) > 0.05)
    val = np.where(hi, 0.80, val)
    px = np.stack([val, val, val, np.ones_like(val)], -1).reshape(-1)
    img = bpy.data.images.new(_STUD_IMG, n, n, alpha=False, float_buffer=False)
    img.colorspace_settings.name = "Non-Color"
    img.pixels = px.tolist(); img.pack()
    return img


def _mix(N, L, a, b, fac, blend="MIX"):
    mx = N.new("ShaderNodeMix"); mx.data_type = "RGBA"; mx.blend_type = blend
    if isinstance(fac, (int, float)): mx.inputs[0].default_value = fac
    else: L.new(fac, mx.inputs[0])
    if isinstance(a, (list, tuple)): mx.inputs[6].default_value = a
    else: L.new(a, mx.inputs[6])
    if isinstance(b, (list, tuple)): mx.inputs[7].default_value = b
    else: L.new(b, mx.inputs[7])
    return mx.outputs[2]


def mat(key):
    name = "SAD_" + key.replace(":", "_").replace("#", "")
    m = bpy.data.materials.get(name)
    if m: return m
    m = bpy.data.materials.new(name); m.use_nodes = True
    nt = m.node_tree; N = nt.nodes; L = nt.links; N.clear()
    out = N.new("ShaderNodeOutputMaterial"); out.name = "OUT"
    if key.startswith("neon:"):
        hx = key[5:]
        em = N.new("ShaderNodeEmission"); em.inputs[0].default_value = lin(hx); em.inputs[1].default_value = 4.5
        L.new(em.outputs[0], out.inputs[0]); m.diffuse_color = lin(hx); m["sad_neon"] = hx
        return m
    s = MS[key]
    m.diffuse_color = lin(s["c1"])
    at = N.new("ShaderNodeAttribute"); at.attribute_type = "GEOMETRY"; at.attribute_name = "gz"
    mr = N.new("ShaderNodeMapRange"); mr.interpolation_type = "SMOOTHSTEP"
    L.new(at.outputs["Fac"], mr.inputs[0])
    col = _mix(N, L, lin(s["c0"]), lin(s["c1"]), mr.outputs[0])
    tc = N.new("ShaderNodeTexCoord")
    if s["noise"] > 0:
        nz = N.new("ShaderNodeTexNoise"); nz.inputs["Scale"].default_value = s["nscale"]; nz.inputs["Detail"].default_value = 3.0
        L.new(tc.outputs["Object"], nz.inputs["Vector"])
        col = _mix(N, L, col, nz.outputs["Fac"], s["noise"] * 0.55, "OVERLAY")
    if s["grain"] > 0:
        mp = N.new("ShaderNodeMapping"); mp.inputs["Scale"].default_value = (7.0, 7.0, 0.45)
        L.new(tc.outputs["Object"], mp.inputs["Vector"])
        nz = N.new("ShaderNodeTexNoise"); nz.inputs["Scale"].default_value = 2.2; nz.inputs["Detail"].default_value = 4.0
        nz.inputs["Distortion"].default_value = 0.6
        L.new(mp.outputs[0], nz.inputs["Vector"])
        col = _mix(N, L, col, nz.outputs["Fac"], s["grain"] * 0.6, "OVERLAY")
    if s["stud"] > 0:
        it = N.new("ShaderNodeTexImage"); it.image = stud_image(); it.projection = "BOX"; it.projection_blend = 0.15
        it.interpolation = "Linear"
        L.new(tc.outputs["Object"], it.inputs["Vector"])
        col = _mix(N, L, col, it.outputs["Color"], s["stud"], "OVERLAY")
    if s["stars"] > 0:
        vo = N.new("ShaderNodeTexVoronoi"); vo.inputs["Scale"].default_value = 3.2
        L.new(tc.outputs["Object"], vo.inputs["Vector"])
        r2 = N.new("ShaderNodeMapRange"); r2.inputs[1].default_value = 0.09; r2.inputs[2].default_value = 0.02
        L.new(vo.outputs["Distance"], r2.inputs[0])
        col = _mix(N, L, col, lin("#E8F0FF"), r2.outputs[0], "MIX")
        nz = N.new("ShaderNodeTexNoise"); nz.inputs["Scale"].default_value = 0.7
        L.new(tc.outputs["Object"], nz.inputs["Vector"])
        neb = _mix(N, L, lin("#3A1A7A"), lin("#1A5AA8"), nz.outputs["Fac"])
        col = _mix(N, L, col, neb, 0.35, "SCREEN")
    if s["ao"] > 0:
        ao = N.new("ShaderNodeAmbientOcclusion"); ao.inputs["Distance"].default_value = 0.6; ao.only_local = True
        r3 = N.new("ShaderNodeMapRange"); r3.inputs[3].default_value = 1.0 - s["ao"]; r3.inputs[4].default_value = 1.0
        L.new(ao.outputs["AO"], r3.inputs[0])
        col = _mix(N, L, col, r3.outputs[0], 1.0, "MULTIPLY")
    bs = N.new("ShaderNodeBsdfPrincipled"); bs.name = "BSDF"
    L.new(col, bs.inputs["Base Color"])
    bs.inputs["Roughness"].default_value = s["rough"]; bs.inputs["Metallic"].default_value = s["metal"]
    em = N.new("ShaderNodeEmission"); em.name = "BAKE_EMIT"; L.new(col, em.inputs[0])
    L.new(bs.outputs[0], out.inputs[0])
    return m


# ------------------------------------------------------------------ geometry
class Acc:
    def __init__(s): s.v = []; s.f = []; s.k = []

    def add(s, bm, key, M=None):
        M = M or Matrix()
        bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
        base = len(s.v); bm.verts.index_update()
        for v in bm.verts: s.v.append(M @ v.co)
        for f in bm.faces:
            s.f.append([base + v.index for v in f.verts]); s.k.append(key)
        bm.free()


class Model:
    def __init__(s, mid, cat):
        s.id = mid; s.cat = cat; s.parts = {}; s.pts = {}; s.notes = {}

    def acc(s, part, key):
        if key.startswith("neon:"):
            nk = [p for p in s.parts if p.startswith(part + "_Neon")]
            for p in nk:
                if s.parts[p].k and s.parts[p].k[0] == key: return s.parts[p]
            part = part + "_Neon" + str(len(nk) + 1)
        if part not in s.parts: s.parts[part] = Acc()
        return s.parts[part]


def XF(c=(0, 0, 0), r=(0, 0, 0), sc=None):
    M = Matrix.Translation(Vector(c)) @ Euler(r).to_matrix().to_4x4()
    if sc: M = M @ Matrix.Diagonal(Vector((sc[0], sc[1], sc[2], 1.0)))
    return M


def FACE(c, yaw):
    """local XY plane (normal +Z) -> vertical plane facing yaw (pi=+Y, 0=-Y, pi/2=+X, -pi/2=-X)"""
    return Matrix.Translation(Vector(c)) @ Matrix.Rotation(yaw, 4, "Z") @ Matrix.Rotation(PI / 2, 4, "X")


def _bev(bm, off, seg=1):
    if off <= 0: return
    try:
        bmesh.ops.bevel(bm, geom=list(bm.edges), offset=off, offset_type="OFFSET", profile_type="SUPERELLIPSE",
                        segments=seg, profile=0.5, affect="EDGES", clamp_overlap=True)
    except Exception as e:
        print("bevel", e)


def box(m, part, key, c, size, bev=0.0, seg=1, r=(0, 0, 0), M=None):
    bm = bmesh.new(); bmesh.ops.create_cube(bm, size=1.0)
    bmesh.ops.scale(bm, vec=Vector(size), verts=bm.verts)
    _bev(bm, min(bev, min(size) * 0.45), seg)
    m.acc(part, key).add(bm, key, (M or Matrix()) @ XF(c, r))


def cyl(m, part, key, c, r, h, n=12, r2=None, rot=(0, 0, 0), bev=0.0, seg=1, M=None):
    bm = bmesh.new()
    bmesh.ops.create_cone(bm, cap_ends=True, cap_tris=False, segments=n, radius1=r, radius2=r if r2 is None else r2, depth=h)
    if bev: _bev(bm, min(bev, h * 0.45, r * 0.45), seg)
    m.acc(part, key).add(bm, key, (M or Matrix()) @ XF(c, rot))


def sphere(m, part, key, c, r, sc=(1, 1, 1), u=12, v=8, rot=(0, 0, 0), M=None):
    bm = bmesh.new(); bmesh.ops.create_uvsphere(bm, u_segments=u, v_segments=v, radius=r)
    bmesh.ops.scale(bm, vec=Vector(sc), verts=bm.verts)
    m.acc(part, key).add(bm, key, (M or Matrix()) @ XF(c, rot))


def gem(m, part, key, c, r, h=None, n=4, rot=(0, 0, 0), M=None):
    h = h or r * 1.3
    bm = bmesh.new()
    top = bm.verts.new((0, 0, h)); bot = bm.verts.new((0, 0, -h))
    ring = [bm.verts.new((r * math.cos(2 * PI * i / n), r * math.sin(2 * PI * i / n), 0)) for i in range(n)]
    for i in range(n):
        a, b = ring[i], ring[(i + 1) % n]
        bm.faces.new((a, b, top)); bm.faces.new((b, a, bot))
    m.acc(part, key).add(bm, key, (M or Matrix()) @ XF(c, rot))


def prism(m, part, key, pts, z0, z1, M=None, bev=0.0, seg=1):
    """2D polygon pts (local x,y) extruded along local z; M places it"""
    bm = bmesh.new()
    b = [bm.verts.new((x, y, z0)) for x, y in pts]; t = [bm.verts.new((x, y, z1)) for x, y in pts]
    bm.faces.new(list(reversed(b))); bm.faces.new(t)
    n = len(pts)
    for i in range(n):
        j = (i + 1) % n; bm.faces.new((b[i], b[j], t[j], t[i]))
    if bev: _bev(bm, bev, seg)
    m.acc(part, key).add(bm, key, M or Matrix())


def torus(m, part, key, R, r, M=None, nu=24, nv=8, a0=0.0, a1=2 * PI):
    bm = bmesh.new(); full = abs(a1 - a0 - 2 * PI) < 1e-6
    nu2 = nu if full else nu + 1
    rings = []
    for i in range(nu2):
        a = a0 + (a1 - a0) * i / nu
        ca, sa = math.cos(a), math.sin(a)
        ring = []
        for j in range(nv):
            b = 2 * PI * j / nv
            rr = R + r * math.cos(b)
            ring.append(bm.verts.new((rr * ca, rr * sa, r * math.sin(b))))
        rings.append(ring)
    for i in range(nu if full else nu):
        r0 = rings[i]; r1 = rings[(i + 1) % nu2]
        for j in range(nv):
            k = (j + 1) % nv
            bm.faces.new((r0[j], r1[j], r1[k], r0[k]))
    if not full:
        bm.faces.new(list(reversed(rings[0]))); bm.faces.new(rings[-1])
    m.acc(part, key).add(bm, key, M or Matrix())


def rock(m, part, key, c, size, seed, jit=0.16, rot=(0, 0, 0), cuts=1, M=None):
    bm = bmesh.new(); bmesh.ops.create_cube(bm, size=1.0)
    if cuts: bmesh.ops.subdivide_edges(bm, edges=list(bm.edges), cuts=cuts, use_grid_fill=True)
    rnd = random.Random(seed)
    for v in bm.verts:
        v.co = Vector((v.co.x * (1 - 0.25 * abs(v.co.y * v.co.z) * 2), v.co.y, v.co.z))
        v.co += Vector((rnd.uniform(-jit, jit), rnd.uniform(-jit, jit), rnd.uniform(-jit, jit)))
    bmesh.ops.scale(bm, vec=Vector(size), verts=bm.verts)
    m.acc(part, key).add(bm, key, (M or Matrix()) @ XF(c, rot))


def blob(m, part, key, c, r, sc=(1, 1, 0.45), seed=0, jit=0.12, M=None):
    """moss / bush lump: icosphere with jitter, flattened"""
    bm = bmesh.new(); bmesh.ops.create_icosphere(bm, subdivisions=1, radius=r)
    rnd = random.Random(seed)
    for v in bm.verts:
        v.co *= 1 + rnd.uniform(-jit, jit)
        if v.co.z < 0: v.co.z *= 0.3
    bmesh.ops.scale(bm, vec=Vector(sc), verts=bm.verts)
    m.acc(part, key).add(bm, key, (M or Matrix()) @ XF(c))


def superellipse(a, b, n=20, p=3.2):
    pts = []
    for i in range(n):
        t = 2 * PI * i / n; ct, st = math.cos(t), math.sin(t)
        pts.append((a * math.copysign(abs(ct) ** (2 / p), ct), b * math.copysign(abs(st) ** (2 / p), st)))
    return pts


_FONT = None


def font():
    global _FONT
    if _FONT and _FONT.name in bpy.data.fonts: return _FONT
    try: _FONT = bpy.data.fonts.load(FONT, check_existing=True)
    except Exception: _FONT = bpy.data.fonts.get("Bfont") or bpy.data.fonts.load("<builtin>")
    return _FONT


def glyph(m, part, key, ch, M, size, depth, sx=1.0, offset=0.0):
    cu = bpy.data.curves.new("tmpG", "FONT"); cu.body = ch; cu.font = font(); cu.size = size; cu.offset = offset
    cu.extrude = depth / 2; cu.resolution_u = 2; cu.align_x = "CENTER"; cu.align_y = "CENTER"
    ob = bpy.data.objects.new("tmpG", cu); bpy.context.scene.collection.objects.link(ob)
    dg = bpy.context.evaluated_depsgraph_get()
    me = bpy.data.meshes.new_from_object(ob.evaluated_get(dg))
    bpy.data.objects.remove(ob); bpy.data.curves.remove(cu)
    bm = bmesh.new(); bm.from_mesh(me); bpy.data.meshes.remove(me)
    bmesh.ops.remove_doubles(bm, verts=bm.verts, dist=1e-4)
    xs = [v.co.x for v in bm.verts]; ys = [v.co.y for v in bm.verts]
    cx, cy = (min(xs) + max(xs)) / 2, (min(ys) + max(ys)) / 2
    for v in bm.verts: v.co = Vector(((v.co.x - cx) * sx, v.co.y - cy, v.co.z + depth / 2))
    m.acc(part, key).add(bm, key, M)


def arch_pts(w, hs, R, n=12, inner=None):
    """closed arch outline (x,y) : rectangle hs high + half-ellipse R high on top"""
    pts = [(-w / 2, 0), (w / 2, 0), (w / 2, hs)]
    for i in range(1, n):
        a = PI * i / n
        pts.append((w / 2 * math.cos(a), hs + R * math.sin(a)))
    pts.append((-w / 2, hs))
    return pts


def arch_blocks(m, part, key, cx, zc, rin, rout, depth, n, a0=0.0, a1=PI, gap=0.05, bev=0.08, sub=2, jit=0.0, seed=1, ykey=None):
    """voussoir ring in XZ plane (front +Y); returns list of (angle, mid point)"""
    out = []
    rnd = random.Random(seed)
    for i in range(n):
        aa = a0 + (a1 - a0) * i / n + (gap / rin if i > 0 else 0) * 0.5
        bb = a0 + (a1 - a0) * (i + 1) / n - (gap / rin if i < n - 1 else 0) * 0.5
        ro = rout + rnd.uniform(-jit, jit)
        pts = [(rin * math.cos(aa + (bb - aa) * k / sub), rin * math.sin(aa + (bb - aa) * k / sub)) for k in range(sub + 1)]
        pts += [(ro * math.cos(bb - (bb - aa) * k / sub), ro * math.sin(bb - (bb - aa) * k / sub)) for k in range(sub + 1)]
        M = Matrix.Translation((cx, 0, zc)) @ Matrix.Rotation(PI / 2, 4, "X")
        d = depth + rnd.uniform(-jit, jit) * 0.6
        prism(m, part, (ykey(i) if ykey else key), pts, -d / 2, d / 2, M, bev=bev)
        am = (aa + bb) / 2
        out.append((am, Vector((cx + (rin + ro) / 2 * math.cos(am), 0, zc + (rin + ro) / 2 * math.sin(am)))))
    return out


# ------------------------------------------------------------------ LOOTBOX
# world -> panel colour / glyph colour ; tier -> frame finish, gems, glow
WORLD_PANEL = {"Forest": ("p_green", "q_green")}
TIERS = {
    "Base":      dict(frame="gold", cap="gold", gem=None, glow=None, qneon=None, edge=None, halo=None),
    "Common":    dict(frame="bronze", cap="bronze", gem=None, glow=None, qneon=None, edge=None, halo=None),
    "Rare":      dict(frame="silver", cap="silver", gem="gem_blue", glow=None, qneon=None, edge=None, halo=None),
    "Epic":      dict(frame="gold", cap="gold", gem="gem_purple", glow="#B45CFF", qneon=None, edge=None, halo=None),
    "Legendary": dict(frame="gold", cap="gold", gem="gem_orange", glow="#FFB238", qneon="#FFC23D", edge=None, halo=None),
    "Mythic":    dict(frame="mythic", cap="gold", gem="gem_pink", glow="#FF4FD8", qneon="#FF7AE6", edge="#FF4FD8", halo="#FF4FD8"),
}


def lootbox(mid, design="A", world="Forest", tier="Base"):
    m = Model(mid, "lootboxes")
    T = TIERS[tier]; pk, qk = WORLD_PANEL[world]
    S = 3.0
    t = {"A": 0.42, "B": 0.5, "C": 0.40}[design]
    bev = {"A": 0.07, "B": 0.15, "C": 0.07}[design]
    seg = {"A": 1, "B": 2, "C": 1}[design]
    fr = T["frame"]; h = S / 2
    zl = S - t  # lid seam
    # -- body frame: bottom ring + 4 vertical posts
    for sy in (-1, 1):
        box(m, "Body", fr, (0, sy * (h - t / 2), t / 2), (S, t, t), bev, seg)
        box(m, "Body", fr, (sy * (h - t / 2), 0, t / 2), (t, S, t), bev, seg)
    for sx in (-1, 1):
        for sy in (-1, 1):
            box(m, "Body", fr, (sx * (h - t / 2), sy * (h - t / 2), zl / 2), (t, t, zl), bev, seg)
    # -- body panels (recessed core)
    ins = 0.1 if design != "B" else 0.13
    box(m, "Body", pk, (0, 0, zl / 2 + 0.02), (S - 2 * ins, S - 2 * ins, zl - 0.04), 0.03)
    # -- lid: top ring + top panel
    for sy in (-1, 1):
        box(m, "Lid", fr, (0, sy * (h - t / 2), S - t / 2), (S, t, t), bev, seg)
        box(m, "Lid", fr, (sy * (h - t / 2), 0, S - t / 2), (t, S, t), bev, seg)
    box(m, "Lid", pk, (0, 0, S - t / 2 - 0.03), (S - 2 * ins, S - 2 * ins, t - 0.06), 0.03)
    # -- corners
    cz = (t / 2, S - t / 2)
    for sx in (-1, 1):
        for sy in (-1, 1):
            for zi, z in enumerate(cz):
                part = "Body" if zi == 0 else "Lid"
                c = (sx * (h - t / 2), sy * (h - t / 2), z)
                if design == "B":
                    sphere(m, part, T["cap"], c, t * 0.68, u=12, v=8)
                else:
                    box(m, part, T["cap"], c, (t + 0.1, t + 0.1, t + 0.1), 0.09, 2)
                if T["gem"]:
                    d = Vector((sx, sy, 1 if zi else -1)).normalized()
                    gc = Vector(c) + d * (t * 0.72)
                    rot = d.to_track_quat("Z", "Y").to_euler()
                    gem(m, part, T["gem"], gc, 0.2, 0.24, 4, tuple(rot))
    # -- faces: badge + "?" (front/back/sides on body, top on lid)
    pz = (zl + t) / 2 if design != "B" else zl / 2 + 0.05
    faces = [(PI, (0, h - ins, pz)), (0, (0, -(h - ins), pz)), (PI / 2, (h - ins, 0, pz)), (-PI / 2, (-(h - ins), 0, pz))]
    for yaw, c in faces:
        M = FACE(c, yaw)
        _box_face(m, "Body", design, T, qk, M, S, t)
    Mt = Matrix.Translation((0, 0, S - 0.06)) @ Matrix.Rotation(PI, 4, "Z")
    if design == "C":
        _gift_top(m, T, S, t)
    else:
        _box_face(m, "Lid", design, T, qk, Mt, S, t)
    # -- tier extras
    if T["glow"]:  # neon seam under lid
        g = "neon:" + T["glow"]
        for sy in (-1, 1):
            box(m, "Body", g, (0, sy * (h - ins + 0.005), zl - 0.06), (S - 2 * t, 0.04, 0.07))
            box(m, "Body", g, (sy * (h - ins + 0.005), 0, zl - 0.06), (0.04, S - 2 * t, 0.07))
    if T["edge"]:  # neon strip on the outer face of each vertical post
        g = "neon:" + T["edge"]
        for sx in (-1, 1):
            for sy in (-1, 1):
                d = Vector((sx, sy, 0)).normalized()
                c = Vector((sx * (h - t / 2), sy * (h - t / 2), zl / 2)) + d * (t * 0.5 * 1.41 - 0.01)
                box(m, "Body", g, tuple(c), (0.07, 0.07, zl - t * 1.6), r=(0, 0, PI / 4))
    if T["halo"]:
        torus(m, "Halo", "neon:" + T["halo"], 1.25, 0.07, XF((0, 0, S + 1.0), (0.18, 0.1, 0)), nu=32, nv=6)
        for i in range(3):  # crown spikes on lid corners
            pass
        for sx in (-1, 1):
            for sy in (-1, 1):
                gem(m, "Lid", T["gem"], (sx * (h - t / 2), sy * (h - t / 2), S + 0.25), 0.16, 0.32, 4, (0, 0, PI / 4))
    m.pts = {"LidHinge": (0, -(h - t / 2), S - t / 2), "Top": (0, 0, S), "Center": (0, 0, S / 2)}
    return m


def _box_face(m, part, design, T, qk, M, S, t):
    if design in ("A", "C"):
        bw, bh = 1.78, 1.42
        prism(m, part, "badge_dark" if T["qneon"] else "white", superellipse(bw / 2, bh / 2), 0.0, 0.1, M, bev=0.04)
        qkey = ("neon:" + T["qneon"]) if T["qneon"] else qk
        glyph(m, part, qkey, "?", M @ Matrix.Translation((0, 0, 0.1)), 1.62, 0.09, sx=1.12)
    else:  # B: big chunky white "?" with dark outline, tilted
        Mr = M @ Matrix.Rotation(-0.14, 4, "Z")
        qkey = ("neon:" + T["qneon"]) if T["qneon"] else "white"
        glyph(m, part, qk, "?", Mr, 1.9, 0.07, sx=1.08, offset=0.075)
        glyph(m, part, qkey, "?", Mr @ Matrix.Translation((0, 0.0, 0.07)), 1.9, 0.1, sx=1.08)
        # bolts along the posts handled by frame studs
    return


def _gift_top(m, T, S, t):
    """design C: ribbon cross on the lid + bow, tails over the front edge"""
    rk, rk2 = "p_red", "q_red"
    h = S / 2; w = 0.55; zt = S + 0.0
    box(m, "Lid", rk, (0, 0, zt - 0.02), (S + 0.06, w, 0.1), 0.03)
    box(m, "Lid", rk, (0, 0, zt - 0.02), (w, S + 0.06, 0.1), 0.03)
    for sy in (-1, 1):  # ribbon down the lid ring
        box(m, "Lid", rk, (0, sy * (h + 0.02), S - t / 2), (w, 0.06, t + 0.06), 0.02)
        box(m, "Lid", rk, (sy * (h + 0.02), 0, S - t / 2), (0.06, w, t + 0.06), 0.02)
    # bow: two flattened loops tilted outward + knot + two tails
    for sx in (-1, 1):
        Ml = XF((sx * 0.55, 0, zt + 0.5), (0, sx * 0.62, 0)) @ Matrix.Rotation(PI / 2, 4, "X") @ Matrix.Diagonal((1.0, 0.72, 1.0, 1))
        torus(m, "Lid", rk, 0.48, 0.16, Ml, nu=18, nv=8)
        prism(m, "Lid", rk, [(0, 0.1), (0.25, 0.02), (0.95, -0.12), (1.05, 0.12), (0.9, 0.0), (0.2, 0.2)], -0.2, 0.2,
              XF((0, sx * 0.05, zt + 0.06), (0, 0, sx * 2.2)))
    sphere(m, "Lid", rk2, (0, 0, zt + 0.32), 0.27, (1.15, 0.95, 1.0), 12, 8)


# ------------------------------------------------------------------ DOORS
W, HO = 6.0, 9.0  # opening (studs)


def _leaf_planks(m, pts_top, key="wood_lt", strap="iron", n=5, thick=0.35, hs=None, R=None, studs=False):
    """vertical planks filling the opening; arch top if R given"""
    pw = W / n
    for i in range(n):
        x0 = -W / 2 + i * pw + 0.035; x1 = x0 + pw - 0.07
        if R:
            def top(x): return hs + R * math.sqrt(max(0.0, 1 - (x / (W / 2)) ** 2))
            pts = [(x0, 0.06), (x1, 0.06)]
            for k in range(4, -1, -1):
                x = x1 - (x1 - x0) * (4 - k) / 4
                pts.append((x, top(x) - 0.05))
            pts = pts[:2] + [p for p in pts[2:]]
        else:
            ht = HO - 0.05
            pts = [(x0, 0.06), (x1, 0.06), (x1, ht), (x0, ht)]
        pts2 = [(p[0], p[1]) for p in pts]
        # dedupe
        cl = []
        for p in pts2:
            if not cl or (abs(cl[-1][0] - p[0]) > 1e-4 or abs(cl[-1][1] - p[1]) > 1e-4): cl.append(p)
        prism(m, "Leaf", key, cl, -thick / 2, thick / 2, Matrix.Rotation(PI / 2, 4, "X"), bev=0.04)
    for zs in (1.9, (hs or HO) - 1.4):
        box(m, "Leaf", strap, (0, thick / 2 + 0.05, zs), (W - 0.5, 0.12, 0.42), 0.04)
        for i in range(n):
            x = -W / 2 + (i + 0.5) * pw
            cyl(m, "Leaf", strap, (x, thick / 2 + 0.12, zs), 0.09, 0.06, 8, rot=(PI / 2, 0, 0))
    # hinges (left side) and ring handle (right side)
    for zs in (1.9, (hs or HO) - 1.4):
        box(m, "Leaf", strap, (-W / 2 + 0.9, thick / 2 + 0.06, zs), (1.6, 0.14, 0.52), 0.05)
    hz = 4.3
    cyl(m, "Leaf", strap, (W / 2 - 1.0, thick / 2 + 0.06, hz), 0.32, 0.1, 12, rot=(PI / 2, 0, 0), bev=0.03)
    torus(m, "Leaf", strap, 0.32, 0.06, XF((W / 2 - 1.0, thick / 2 + 0.18, hz - 0.3), (0, 0, 0)) @ Matrix.Rotation(PI / 2, 4, "Y") @ Matrix.Rotation(PI / 2, 4, "X") if False else XF((W / 2 - 1.0, thick / 2 + 0.18, hz - 0.32), (0.25, 0, 0)), nu=14, nv=6)
    if studs:
        for zs in (3.2, 5.0, 6.6):
            for i in range(n):
                x = -W / 2 + (i + 0.5) * pw
                sphere(m, "Leaf", strap, (x, thick / 2 + 0.02, zs), 0.08, (1, 0.6, 1), 8, 5)


def _portal(m, hs=None, R=None):
    pts = arch_pts(W - 0.1, hs, R - 0.05) if R else [(-W / 2 + 0.05, 0), (W / 2 - 0.05, 0), (W / 2 - 0.05, HO - 0.05), (-W / 2 + 0.05, HO - 0.05)]
    prism(m, "Portal", "portal", pts, -0.03, 0.03, Matrix.Translation((0, -0.32, 0)) @ Matrix.Rotation(PI / 2, 4, "X"))


def _sign(m, key, zc, w=6.6, hgt=2.0, frame="wood_lt", depth=0.4, y=0.0):
    box(m, "Sign", key, (0, y, zc), (w, depth, hgt), 0.06)
    fb = 0.22
    for sz in (-1, 1):
        box(m, "Sign", frame, (0, y + depth / 2 - 0.02, zc + sz * (hgt / 2 - fb / 2)), (w + 0.1, 0.16, fb), 0.04)
    for sx in (-1, 1):
        box(m, "Sign", frame, (sx * (w / 2 - fb / 2), y + depth / 2 - 0.02, zc), (fb, 0.16, hgt + 0.1), 0.04)
    m.pts["SignPoint"] = (0, y + depth / 2 + 0.02, zc)
    m.notes["sign"] = "SignBoard %.1f x %.1f studs (front face y=%.2f)" % (w - 2 * fb, hgt - 2 * fb, y + depth / 2)


def _lantern(m, part, c, glow="#FFB547"):
    x, y, z = c
    cyl(m, part, "lamp", (x, y, z + 0.55), 0.32, 0.12, 8, bev=0.03)
    cyl(m, part, "lamp", (x, y, z + 0.72), 0.06, 0.3, 6)
    for sx in (-1, 1):
        for sy in (-1, 1):
            box(m, part, "lamp", (x + sx * 0.2, y + sy * 0.2, z), (0.06, 0.06, 1.0))
    box(m, part, "neon:" + glow, (x, y, z), (0.34, 0.34, 0.8))
    cyl(m, part, "lamp", (x, y, z - 0.55), 0.3, 0.12, 8, bev=0.03)


def door_common_A():
    m = Model("Door_Common_A", "doors")
    px = W / 2 + 0.65
    for sx in (-1, 1):
        rock(m, "Frame", "stone", (sx * px, 0, 0.4), (2.0, 2.1, 0.85), 10 + sx, 0.07)
        box(m, "Frame", "wood", (sx * px, 0, 0.8 + HO / 2 + 0.1), (1.3, 1.3, HO + 0.4), 0.13, 2)
        # brace
        box(m, "Frame", "wood_dk", (sx * (W / 2 - 0.45), 0.0, HO - 0.55), (0.42, 0.8, 1.9), 0.08, 1, r=(0, sx * PI / 4, 0))
        # moss tufts on the footing
        blob(m, "Frame", "moss", (sx * px + sx * 0.3, 0.55, 0.88), 0.55, (1.2, 0.8, 0.35), 3 + sx)
    box(m, "Frame", "wood_dk", (0, 0, HO + 0.3), (W + 0.3, 1.0, 0.6), 0.1, 2)
    box(m, "Frame", "wood", (0, 0, HO + 1.3), (W + 4.8, 1.6, 1.25), 0.16, 2)
    for sx in (-1, 1):  # beam end caps (darker end grain)
        box(m, "Frame", "wood_dk", (sx * (W / 2 + 2.42), 0, HO + 1.3), (0.06, 1.3, 0.95), 0.02)
        blob(m, "Frame", "moss", (sx * (W / 2 + 1.6), 0.1, HO + 1.95), 0.6, (1.4, 1.1, 0.35), 7 + sx)
        _lantern(m, "Frame", (sx * (W / 2 + 1.75), 0.0, HO - 0.2))
        cyl(m, "Frame", "iron", (sx * (W / 2 + 1.75), 0.0, HO + 0.4), 0.04, 0.9, 6)
    box(m, "Frame", "stone_lt", (0, 0.2, 0.18), (W + 1.2, 2.6, 0.36), 0.08, 2)
    _leaf_planks(m, None, "wood_lt", "iron")
    _portal(m)
    _sign(m, "sign", HO + 3.0, frame="wood_lt")
    for sx in (-1, 1):  # sign posts
        box(m, "Sign", "wood_dk", (sx * 2.6, -0.15, HO + 2.1), (0.3, 0.3, 0.6))
    m.pts.update({"Hinge": (-W / 2, 0, 0), "PortalCenter": (0, -0.32, HO / 2), "Opening": (W, HO)})
    return m


def door_common_B():
    m = Model("Door_Common_B", "doors")
    hs, R = 6.0, 3.0
    for sx in (-1, 1):
        rock(m, "Frame", "stone", (sx * (W / 2 + 0.7), 0, 0.45), (1.9, 2.0, 0.9), 20 + sx, 0.08)
        box(m, "Frame", "wood", (sx * (W / 2 + 0.6), 0, 0.85 + (hs - 0.85) / 2), (1.2, 1.4, hs - 0.85), 0.12, 2)
    arch_blocks(m, "Frame", "wood", 0, hs, R, R + 1.25, 1.4, 5, gap=0.07, bev=0.1)
    # keystone
    prism(m, "Frame", "wood_dk", [(-0.55, 0), (0.55, 0), (0.75, 1.5), (-0.75, 1.5)], -0.8, 0.8,
          Matrix.Translation((0, 0, hs + R - 0.25)) @ Matrix.Rotation(PI / 2, 4, "X"), bev=0.08)
    box(m, "Frame", "stone_lt", (0, 0.2, 0.18), (W + 1.2, 2.6, 0.36), 0.08, 2)
    _leaf_planks(m, None, "wood_lt", "iron", hs=hs, R=R, studs=True)
    _portal(m, hs, R)
    # little shingle roof over the sign
    zs = hs + R + 1.25 + 1.3
    _sign(m, "sign", zs, w=6.2, hgt=1.9)
    zr = zs + 1.0
    ang = 0.5; L = 4.0
    for sx in (-1, 1):
        dv = Vector((sx * math.cos(ang), 0, -math.sin(ang)))
        for k in range(4):  # 4 overlapping shingle rows, each a bit lower/outward
            c = Vector((0, 0, zr + 1.25)) + dv * (0.5 + k * 0.95) + Vector((0, 0, 0.1 - k * 0.02))
            box(m, "Sign", "shingle", tuple(c), (1.15, 2.1, 0.2), 0.05, 1, r=(0, sx * ang, 0))
        box(m, "Sign", "wood_dk", (sx * 3.3, -0.1, zs - 0.2), (0.32, 0.32, 3.0), 0.05)
    box(m, "Sign", "wood_dk", (0, 0, zr + 1.38), (0.45, 2.3, 0.4), 0.08, 1)
    # ivy along the arch
    for i, a in enumerate(np.linspace(0.25, PI - 0.25, 7)):
        r = R + 0.62
        blob(m, "Frame", "leaf", (r * math.cos(a), 0.72, hs + r * math.sin(a)), 0.38, (1.1, 0.55, 0.9), 40 + i)
    for sx in (-1, 1):
        blob(m, "Frame", "moss", (sx * (W / 2 + 1.2), 0.5, 0.95), 0.55, (1.2, 0.9, 0.4), 30 + sx)
    m.pts.update({"Hinge": (-W / 2, 0, 0), "PortalCenter": (0, -0.32, (hs + R) / 2), "Opening": (W, hs + R)})
    return m


def _rune(m, part, key, M, s=0.5, kind=0):
    """simple rune made of thin bars in local XY plane"""
    segs = [
        [((0, -1), (0, 1)), ((0, 0.4), (0.6, 1)), ((0, -0.2), (0.6, 0.4))],
        [((-0.5, -1), (-0.5, 1)), ((0.5, -1), (0.5, 1)), ((-0.5, 0.6), (0.5, -0.2))],
        [((0, -1), (0, 1)), ((-0.6, 0.6), (0, 1)), ((0.6, 0.6), (0, 1)), ((-0.5, -0.6), (0.5, -0.6))],
        [((-0.6, -1), (0.6, 1)), ((0.6, -1), (-0.6, 1)), ((-0.6, 0), (0.6, 0))],
    ][kind % 4]
    for (a, b) in segs:
        a = Vector((a[0] * s, a[1] * s, 0)); b = Vector((b[0] * s, b[1] * s, 0))
        d = b - a; c = (a + b) / 2; ang = math.atan2(d.y, d.x)
        box(m, part, key, tuple(c), (d.length + 0.1, 0.11, 0.05), M=M @ Matrix.Rotation(ang, 4, "Z") if False else M @ Matrix.Translation(c) @ Matrix.Rotation(ang, 4, "Z") @ Matrix.Translation(-c))


def door_rare():
    m = Model("Door_Rare", "doors")
    hs, R = 6.0, 3.0
    rn = "neon:#4FD1FF"
    rnd = random.Random(5)
    for sx in (-1, 1):
        z = 0.0
        for i, hh in enumerate((1.4, 1.5, 1.6, 1.5)):
            w = 1.7 + rnd.uniform(-0.12, 0.12)
            box(m, "Frame", "stone_rune", (sx * (W / 2 + 0.85), 0, z + hh / 2), (w, 1.7, hh - 0.08), 0.12, 2, r=(0, 0, rnd.uniform(-0.04, 0.04)))
            if i in (1, 2):
                _rune(m, "Frame", rn, FACE((sx * (W / 2 + 0.85), 0.86, z + hh / 2), PI), 0.42, i + (sx > 0) * 2)
            z += hh
    arch_blocks(m, "Frame", "stone_rune", 0, hs, R, R + 1.7, 1.7, 7, gap=0.08, bev=0.1, jit=0.1, seed=3)
    prism(m, "Frame", "stone_lt", [(-0.7, 0), (0.7, 0), (0.95, 2.0), (-0.95, 2.0)], -1.0, 1.0,
          Matrix.Translation((0, 0, hs + R - 0.25)) @ Matrix.Rotation(PI / 2, 4, "X"), bev=0.1)
    torus(m, "Frame", rn, 0.42, 0.06, FACE((0, 1.02, hs + R + 0.95), PI), nu=20, nv=5)
    _rune(m, "Frame", rn, FACE((0, 1.05, hs + R + 0.95), PI), 0.25, 3)
    box(m, "Frame", "stone_lt", (0, 0.2, 0.2), (W + 2.2, 2.8, 0.4), 0.1, 2)
    for sx in (-1, 1):
        blob(m, "Frame", "moss", (sx * (W / 2 + 0.6), 0.6, 1.4), 0.45, (1.0, 0.6, 0.35), 50 + sx)
        blob(m, "Frame", "moss", (sx * 2.6, 0.85, hs + 2.8), 0.5, (1.0, 0.6, 0.45), 60 + sx)
    # stone slab leaf with rune circle
    prism(m, "Leaf", "stone_lt", arch_pts(W - 0.12, hs, R - 0.06, 14), -0.25, 0.25, Matrix.Rotation(PI / 2, 4, "X"), bev=0.06)
    torus(m, "Leaf", rn, 1.3, 0.07, FACE((0, 0.27, 4.4), PI), nu=28, nv=5)
    for i in range(4):
        a = PI / 2 * i + PI / 4
        _rune(m, "Leaf", rn, FACE((0.75 * math.cos(a), 0.28, 4.4 + 0.75 * math.sin(a)), PI), 0.22, i)
    for sz in (1.6, 7.0):
        box(m, "Leaf", "stone", (0, 0.24, sz if sz < 7 else 6.6), (W - 0.6, 0.12, 0.3), 0.04)
    _portal(m, hs, R)
    _sign(m, "stone", hs + R + 2.9, w=6.4, hgt=1.9, frame="stone_lt", depth=0.6)
    m.pts.update({"Hinge": (-W / 2, 0, 0), "PortalCenter": (0, -0.32, (hs + R) / 2), "Opening": (W, hs + R)})
    return m


def door_epic():
    m = Model("Door_Epic", "doors")
    hs, R = 6.0, 3.0
    for sx in (-1, 1):
        x = sx * (W / 2 + 0.85)
        box(m, "Frame", "gold_dk", (x, 0, 0.45), (2.1, 2.1, 0.9), 0.12, 2)
        cyl(m, "Frame", "gold", (x, 0, 1.05), 0.95, 0.35, 16, bev=0.08, seg=2)
        cyl(m, "Frame", "gold", (x, 0, 1.2 + (hs - 1.6) / 2), 0.68, hs - 1.6, 12, bev=0.05)
        for k in range(12):  # flutes
            a = 2 * PI * k / 12
            box(m, "Frame", "gold_dk", (x + 0.66 * math.cos(a), 0.66 * math.sin(a), 1.2 + (hs - 1.6) / 2), (0.1, 0.1, hs - 2.0), r=(0, 0, a))
        cyl(m, "Frame", "gold", (x, 0, hs - 0.25), 0.9, 0.45, 16, r2=1.05, bev=0.06)
        box(m, "Frame", "gold_dk", (x, 0, hs + 0.15), (2.2, 2.2, 0.4), 0.1, 2)
        gem(m, "Frame", "gem_purple", (x, 1.15, hs + 0.15), 0.3, 0.38, 6, (PI / 2, 0, 0))
    arch_blocks(m, "Frame", "gold", 0, hs, R, R + 1.1, 1.6, 14, gap=0.0, bev=0.04, sub=1)
    torus(m, "Frame", "gold_dk", R + 1.15, 0.16, Matrix.Translation((0, 0, hs)) @ Matrix.Rotation(PI / 2, 4, "X"), nu=24, nv=6, a0=0, a1=PI)
    torus(m, "Frame", "gold_dk", R + 0.02, 0.12, Matrix.Translation((0, 0, hs)) @ Matrix.Rotation(PI / 2, 4, "X"), nu=24, nv=6, a0=0, a1=PI)
    for i, a in enumerate(np.linspace(PI / 6, 5 * PI / 6, 3)):
        gem(m, "Frame", "gem_purple", (math.cos(a) * (R + 0.55), 0.82, hs + math.sin(a) * (R + 0.55)), 0.26 if i != 1 else 0.42, 0.34 if i != 1 else 0.55, 6, (PI / 2, 0, 0))
    gem(m, "Frame", "neon:#C77DFF", (0, 0.9, hs + R + 0.55), 0.2, 0.26, 6, (PI / 2, 0, 0))
    box(m, "Frame", "gold_dk", (0, 0.2, 0.18), (W + 2.4, 2.6, 0.36), 0.08, 2)
    # velvet leaf, gold trim, studs, emblem
    prism(m, "Leaf", "velvet", arch_pts(W - 0.12, hs, R - 0.06, 14), -0.22, 0.22, Matrix.Rotation(PI / 2, 4, "X"), bev=0.05)
    torus(m, "Leaf", "gold", 1.0, 0.1, FACE((0, 0.24, 4.6), PI), nu=24, nv=6)
    gem(m, "Leaf", "gem_purple", (0, 0.32, 4.6), 0.45, 0.25, 6, (PI / 2, 0, 0))
    for zz in (1.4, 2.4, 6.6):
        for i in range(5):
            sphere(m, "Leaf", "gold", (-2.0 + i, 0.24, zz), 0.1, (1, 0.6, 1), 8, 5)
    for sz in (0.55,):
        box(m, "Leaf", "gold", (0, 0.24, sz), (W - 0.4, 0.1, 0.22), 0.03)
    cyl(m, "Leaf", "gold", (W / 2 - 0.9, 0.3, 4.0), 0.2, 0.14, 10, rot=(PI / 2, 0, 0))
    torus(m, "Leaf", "gold", 0.3, 0.06, XF((W / 2 - 0.9, 0.4, 3.7), (0.25, 0, 0)), nu=14, nv=6)
    _portal(m, hs, R)
    _sign(m, "velvet", hs + R + 2.6, w=6.6, hgt=1.9, frame="gold", depth=0.4)
    cyl(m, "Sign", "gold", (0, 0.0, hs + R + 3.8), 0.35, 0.4, 10, rot=(PI / 2, 0, 0))
    gem(m, "Sign", "gem_purple", (0, 0.0, hs + R + 4.25), 0.28, 0.4, 6)
    m.pts.update({"Hinge": (-W / 2, 0, 0), "PortalCenter": (0, -0.32, (hs + R) / 2), "Opening": (W, hs + R)})
    return m


def door_legendary():
    m = Model("Door_Legendary", "doors")
    hs, R = 6.0, 3.0
    rnd = random.Random(9)
    box(m, "Frame", "rock_dk", (0, 0, 0.3), (W + 3.8, 2.6, 0.6), 0.1, 2)
    for sx in (-1, 1):
        rock(m, "Frame", "rock_dk", (sx * (W / 2 + 1.0), 0, 1.0), (2.2, 2.2, 1.6), 70 + sx, 0.12)
    # crystal frame: clusters along the outline, pointing outward
    path = [(sx * (W / 2 + 0.75), 0, z) for sx in (-1, 1) for z in (1.9, 3.1, 4.3, 5.4)]
    for i in range(9):
        a = PI * i / 8
        path.append(((R + 0.75) * math.cos(a), 0, hs + (R + 0.75) * math.sin(a)))
    for i, p in enumerate(path):
        out = Vector((p[0], 0, p[2] - hs)) if p[2] > hs else Vector((1 if p[0] > 0 else -1, 0, 0.15))
        out.normalize()
        for k in range(2):
            ln = rnd.uniform(1.1, 1.9) * (1.25 if k == 0 else 0.8)
            tilt = Vector((rnd.uniform(-0.3, 0.3), rnd.uniform(-0.35, 0.35), rnd.uniform(-0.3, 0.3)))
            d = (out + tilt).normalized()
            rot = d.to_track_quat("Z", "Y").to_euler()
            key = "crystal" if (i + k) % 3 else "crystal_dk"
            base = Vector(p) + Vector((0, rnd.uniform(-0.3, 0.3), 0))
            cyl(m, "Frame", key, tuple(base + d * ln * 0.35), 0.38 if k == 0 else 0.26, ln * 0.7, 6, rot=tuple(rot))
            cyl(m, "Frame", key, tuple(base + d * (ln * 0.7 + ln * 0.15)), 0.38 if k == 0 else 0.26, ln * 0.3, 6, r2=0.0, rot=tuple(rot))
    # inner gold rim around the opening
    for sx in (-1, 1):
        box(m, "Frame", "gold", (sx * (W / 2 + 0.18), 0, (hs + 1.2) / 2 + 0.3), (0.36, 1.2, hs - 0.6), 0.06, 2)
    torus(m, "Frame", "gold", R + 0.18, 0.2, Matrix.Translation((0, 0, hs)) @ Matrix.Rotation(PI / 2, 4, "X"), nu=24, nv=6, a0=0, a1=PI)
    for i in range(5):  # glowing crystal cores
        a = PI * (i + 0.5) / 5
        gem(m, "Frame", "neon:#FFB238", ((R + 0.5) * math.cos(a), 0.65, hs + (R + 0.5) * math.sin(a)), 0.2, 0.35, 6, (PI / 2, 0, a))
    # leaf: faceted amber crystal panel in gold frame
    prism(m, "Leaf", "gold", arch_pts(W - 0.12, hs, R - 0.06, 14), -0.2, 0.2, Matrix.Rotation(PI / 2, 4, "X"), bev=0.05)
    # crystal mosaic: honeycomb of flattened hex gems on a dark amber panel
    prism(m, "Leaf", "crystal_dk", arch_pts(W - 0.7, hs - 0.3, R - 0.4, 12), -0.08, 0.0,
          Matrix.Translation((0, 0.2, 0.3)) @ Matrix.Rotation(PI / 2, 4, "X"))
    rr = 0.42
    for row in range(14):
        z = 0.75 + row * rr * 1.5
        for col in range(-4, 5):
            x = col * rr * 1.75 + (rr * 0.87 if row % 2 else 0)
            lim = (W / 2 - 0.65) if z < hs else math.sqrt(max(0.0, (R - 0.55) ** 2 - (z - hs) ** 2)) - 0.1
            if abs(x) > lim - rr * 0.6 or z > hs + R - 0.7: continue
            if abs(x) < 0.9 and abs(z - 4.6) < 0.9: continue
            key = "crystal" if (row * 3 + col) % 4 else "gem_orange"
            gem(m, "Leaf", key, (0, 0, 0), rr * 0.97, 0.12, 6, M=Matrix.Translation((x, 0.3, z)) @ Matrix.Rotation(PI / 2, 4, "X") @ Matrix.Rotation(PI / 6, 4, "Z"))
    torus(m, "Leaf", "gold", 0.8, 0.09, FACE((0, 0.3, 4.6), PI), nu=6, nv=4)
    gem(m, "Leaf", "neon:#FFD27A", (0, 0.85, 4.6), 0.35, 0.35, 6, (PI / 2, 0, 0))
    _portal(m, hs, R)
    _sign(m, "rock_dk", hs + R + 3.3, w=6.4, hgt=1.9, frame="gold", depth=0.45, y=-0.2)
    m.pts.update({"Hinge": (-W / 2, 0, 0), "PortalCenter": (0, -0.32, (hs + R) / 2), "Opening": (W, hs + R)})
    return m


def door_mythic_A():
    """cosmos / neon: angular dark-metal gate, neon edges, orbiting planets"""
    m = Model("Door_Mythic_A", "doors")
    hs, R = 6.0, 3.0
    cy, mg = "neon:#4FF0FF", "neon:#FF4FD8"
    # chamfered polygonal arch (outer & inner outlines)
    def outline(w, hs_, r, n=6):
        return [(w / 2 * math.cos(PI * i / n), hs_ + r * math.sin(PI * i / n)) for i in range(n + 1)]
    oi = outline(W, hs, R, 6); oo = outline(W + 3.0, hs, R + 1.5, 6)
    for i in range(6):
        a, b = oi[i], oi[i + 1]; c, d = oo[i + 1], oo[i]
        prism(m, "Frame", "space_metal", [a, b, c, d], -0.85, 0.85, Matrix.Rotation(PI / 2, 4, "X"), bev=0.08)
    for sx in (-1, 1):
        prism(m, "Frame", "space_metal", [(sx * W / 2, 0.5), (sx * (W / 2 + 1.5), 0.5), (sx * (W / 2 + 1.5), hs), (sx * W / 2, hs)][::sx],
              -0.85, 0.85, Matrix.Rotation(PI / 2, 4, "X"), bev=0.08)
        box(m, "Frame", "space", (sx * (W / 2 + 0.75), 0.88, 3.2), (0.9, 0.06, 4.6), 0.02)
    # neon strips: inner (cyan) and outer (magenta)
    pts_in = [(-W / 2, 0.5), (-W / 2, hs)] + oi[::-1][1:-1] + [(W / 2, hs), (W / 2, 0.5)]
    pts_in = [(-W / 2, 0.5)] + [(p[0], p[1]) for p in ([(-W / 2, hs)] + list(reversed(oi))[1:-1] + [(W / 2, hs)])] + [(W / 2, 0.5)]
    pts_out = [(-(W / 2 + 1.5), 0.5), (-(W / 2 + 1.5), hs)] + list(reversed(oo))[1:-1] + [((W / 2 + 1.5), hs), ((W / 2 + 1.5), 0.5)]
    for pl, key, off in ((pts_in, cy, 0.0), (pts_out, mg, 0.0)):
        for i in range(len(pl) - 1):
            a = Vector((pl[i][0], 0.9, pl[i][1])); b = Vector((pl[i + 1][0], 0.9, pl[i + 1][1]))
            d = b - a; c = (a + b) / 2
            box(m, "Frame", key, tuple(c), (d.length + 0.12, 0.1, 0.14), r=(0, -math.atan2(d.z, d.x), 0))
    # base platform
    cyl(m, "Frame", "space_metal", (0, 0, 0.25), 1.0, 0.5, 8, bev=0.0, rot=(0, 0, PI / 8), M=Matrix.Diagonal((W / 2 + 2.0, 1.7, 1, 1)))
    torus(m, "Frame", cy, 1.0, 0.07 / 1.7, Matrix.Diagonal((W / 2 + 2.0, 1.7, 1, 1)) @ Matrix.Translation((0, 0, 0.52)) @ Matrix.Rotation(PI / 8, 4, "Z"), nu=8, nv=4)
    # planets
    for sx, r, key, rk in ((-1, 0.75, "p_blue", mg), (1, 0.55, "mythic", cy)):
        c = (sx * (W / 2 + 1.6), 0.4, hs + R + 0.9 - (0.6 if sx > 0 else 0))
        sphere(m, "Frame", key, c, r, (1, 1, 1), 16, 10)
        torus(m, "Frame", rk, r * 1.55, 0.05, XF(c, (0.5 * sx, 0.35, 0)), nu=24, nv=4)
    for i, (x, z) in enumerate(((-4.6, 3.0), (4.7, 4.4), (-3.4, 12.6), (3.9, 11.6))):
        gem(m, "Frame", "neon:#FFFFFF" if i % 2 else cy, (x, 0.9, z), 0.14, 0.28, 4)
    # leaf: star-field panel with neon circuit lines
    prism(m, "Leaf", "space", [(p[0] * 0.98, p[1]) for p in ([(-W / 2, 0.5), (W / 2, 0.5)] + [(W / 2, hs)] + oi[1:-1] + [(-W / 2, hs)])],
          -0.2, 0.2, Matrix.Rotation(PI / 2, 4, "X"), bev=0.04)
    for (x0, z0, x1, z1) in ((-1.9, 1.2, -1.9, 6.4), (1.9, 1.2, 1.9, 6.4), (-1.9, 1.2, 1.9, 1.2), (0, 1.2, 0, 3.75), (0, 5.05, 0, 7.9)):
        a = Vector((x0, 0.24, z0)); b = Vector((x1, 0.24, z1)); d = b - a; c = (a + b) / 2
        box(m, "Leaf", cy, tuple(c), (d.length + 0.1, 0.06, 0.09), r=(0, -math.atan2(d.z, d.x), 0))
    torus(m, "Leaf", mg, 0.55, 0.07, FACE((0, 0.24, 4.4), PI), nu=20, nv=4)
    sphere(m, "Leaf", "space_metal", (0, 0.26, 4.4), 0.42, (1, 0.4, 1), 12, 6)
    _portal(m, hs, R)
    # floating sign panel
    _sign(m, "space_metal", hs + R + 3.3, w=6.8, hgt=2.0, frame="space_metal", depth=0.35)
    for sz in (-1, 1):
        box(m, "Sign", cy, (0, 0.2, hs + R + 3.3 + sz * 1.0), (6.9, 0.06, 0.08))
    m.pts.update({"Hinge": (-W / 2, 0, 0), "PortalCenter": (0, -0.32, (hs + R) / 2), "Opening": (W, hs + R)})
    m.notes["float"] = "sign floats 0.9 stud above the frame (bob animation possible)"
    return m


def door_mythic_B():
    """rift: floating dark-crystal fragments around a double neon ring, no posts"""
    m = Model("Door_Mythic_B", "doors")
    hs, R = 6.0, 3.0
    cy, mg = "neon:#4FF0FF", "neon:#FF4FD8"
    cz = 5.0
    cyl(m, "Frame", "rock_dk", (0, 0, 0.3), 1.0, 0.6, 10, r2=0.88, M=Matrix.Diagonal((W / 2 + 1.6, 1.8, 1, 1)))
    for i in range(10):
        a = 2 * PI * i / 10
        rock(m, "Frame", "rock_dk", ((W / 2 + 1.6) * math.cos(a), 1.8 * math.sin(a), 0.3), (0.8, 0.8, 0.6), 80 + i, 0.1)
    torus(m, "Frame", mg, 1.0, 0.04, Matrix.Diagonal((W / 2 + 1.35, 1.55, 1, 1)) @ Matrix.Translation((0, 0, 0.62)), nu=20, nv=4)
    # elliptical rings around the opening
    E = Matrix.Translation((0, 0, cz)) @ Matrix.Diagonal((1.0, 1.0, 1.0, 1)) @ Matrix.Rotation(PI / 2, 4, "X")
    torus(m, "Frame", cy, 4.2, 0.12, E @ Matrix.Diagonal((0.86, 1.18, 1, 1)), nu=40, nv=6)
    torus(m, "Frame", mg, 4.9, 0.07, E @ Matrix.Diagonal((0.86, 1.18, 1, 1)), nu=40, nv=4)
    rnd = random.Random(4)
    for i in range(11):
        a = -0.35 + (PI + 0.7) * i / 10
        r = 5.0 + rnd.uniform(-0.2, 0.4)
        c = Vector((r * 0.86 * math.cos(a), rnd.uniform(-0.3, 0.3), cz + r * 1.18 * math.sin(a)))
        sz = rnd.uniform(1.0, 1.5)
        rock(m, "Frame", "rock_dk", tuple(c), (sz, sz * 0.9, sz * 1.1), 90 + i, 0.16, rot=(rnd.uniform(-0.5, 0.5), rnd.uniform(-0.5, 0.5), a))
        d = Vector((math.cos(a), 0.3, math.sin(a))).normalized()
        rot = d.to_track_quat("Z", "Y").to_euler()
        key = mg if i % 2 else cy
        cyl(m, "Frame", key, tuple(c + d * sz * 0.55), 0.18, 0.7, 5, r2=0.0, rot=tuple(rot))
    # leaf: round-top star panel with neon spiral
    prism(m, "Leaf", "space", arch_pts(W - 0.12, hs, R - 0.06, 14), -0.2, 0.2, Matrix.Rotation(PI / 2, 4, "X"), bev=0.05)
    prism(m, "Leaf", "space_metal", [(x, y) for x, y in arch_pts(W + 0.3, hs, R + 0.15, 14)], -0.12, 0.12,
          Matrix.Translation((0, -0.1, 0)) @ Matrix.Rotation(PI / 2, 4, "X"))
    for k, rr in enumerate((0.5, 1.0, 1.5)):
        torus(m, "Leaf", cy if k % 2 == 0 else mg, rr, 0.05, FACE((0, 0.22, 4.6), PI), nu=24, nv=4, a0=k * 1.2, a1=k * 1.2 + PI * 1.4)
    sphere(m, "Leaf", "neon:#FFFFFF", (0, 0.25, 4.6), 0.22, (1, 0.5, 1), 10, 6)
    _portal(m, hs, R)
    _sign(m, "rock_dk", 12.3, w=6.6, hgt=2.0, frame="space_metal", depth=0.5)
    for sx in (-1, 1):
        cyl(m, "Sign", mg, (sx * 3.4, 0.0, 12.3), 0.22, 0.6, 5, r2=0.0, rot=(0, sx * PI / 2, 0))
    m.pts.update({"Hinge": (-W / 2, 0, 0), "PortalCenter": (0, -0.32, (hs + R) / 2), "Opening": (W, hs + R)})
    return m


# ------------------------------------------------------------------ PEDESTAL (Forest)
def pedestal_forest():
    m = Model("Pedestal_Forest", "pedestals")
    rn = "neon:#7CFF6B"
    rnd = random.Random(12)
    cyl(m, "Body", "stone", (0, 0, 0.45), 4.0, 0.9, 8, r2=3.7, bev=0.12, seg=2, rot=(0, 0, PI / 8))
    # broken flagstones around
    for i, (a, rr, s_) in enumerate(((0.3, 4.5, 1.2), (1.4, 4.9, 0.8), (2.6, 4.4, 1.0), (3.9, 4.7, 0.7), (5.0, 4.5, 1.1))):
        rock(m, "Body", "stone_lt", (rr * math.cos(a), rr * math.sin(a), 0.1), (1.4 * s_, 1.0 * s_, 0.28), 100 + i, 0.07, rot=(0, 0, a + 0.7 * i))
    cyl(m, "Body", "stone_rune", (0, 0, 1.7), 2.5, 1.6, 8, r2=2.2, bev=0.1, seg=2, rot=(0, 0, PI / 8))
    # rune band: one rune on each of the 8 sides
    for i in range(8):
        a = 2 * PI * i / 8 + PI / 8 + PI / 8
        rr = 2.33
        Mf = Matrix.Translation((rr * math.cos(a), rr * math.sin(a), 1.7)) @ Matrix.Rotation(a + PI / 2, 4, "Z") @ Matrix.Rotation(PI / 2, 4, "X") @ Matrix.Rotation(0.0, 4, "Y")
        Mf = Matrix.Translation((rr * math.cos(a), rr * math.sin(a), 1.7)) @ Matrix.Rotation(a - PI / 2, 4, "Z") @ Matrix.Rotation(PI / 2, 4, "X")
        _rune(m, "Body", rn, Mf @ Matrix.Rotation(PI, 4, "Y") if False else Mf, 0.38, i)
    cyl(m, "Body", "stone_lt", (0, 0, 2.75), 3.1, 0.5, 8, r2=3.25, bev=0.1, seg=2, rot=(0, 0, PI / 8))
    # glowing ring where the lootbox sits + stud plate
    torus(m, "Body", rn, 2.0, 0.08, Matrix.Translation((0, 0, 3.02)), nu=32, nv=4)
    cyl(m, "Body", "stone_rune", (0, 0, 3.02), 1.85, 0.06, 16)
    # moss on the top rim and base, roots
    for i in range(6):
        a = rnd.uniform(0, 2 * PI)
        blob(m, "Body", "moss", (3.0 * math.cos(a), 3.0 * math.sin(a), 2.95), rnd.uniform(0.45, 0.7), (1.3, 1.0, 0.6), 110 + i)
    for i in range(7):
        a = rnd.uniform(0, 2 * PI)
        blob(m, "Body", "moss_dk" if i % 2 else "moss", (3.75 * math.cos(a), 3.75 * math.sin(a), 0.8), rnd.uniform(0.6, 0.9), (1.3, 1.0, 0.7), 120 + i)
    # glowing mushrooms cluster (big / mid / small)
    for (x, y, s) in ((2.6, 3.5, 1.5), (3.4, 3.0, 1.0), (1.9, 4.1, 0.7), (-3.9, -2.4, 1.2), (-4.4, -1.5, 0.75)):
        cyl(m, "Body", "mush_stem", (x, y, 0.55 * s + 0.1), 0.16 * s, 1.1 * s, 6, r2=0.12 * s)
        sphere(m, "Body", "neon:#5CF2C8", (x, y, 1.1 * s + 0.15), 0.45 * s, (1, 1, 0.5), 10, 6)
    m.pts = {"BoxPoint": (0, 0, 3.05), "Top": (0, 0, 3.05)}
    m.notes["top"] = "lootbox stands on BoxPoint (0, 3.05, 0) in Roblox Y-up"
    return m


# ------------------------------------------------------------------ finish: models -> blender objects
REG = {}


def finish_model(m):
    coll = bpy.data.collections.get("M_" + m.id)
    if coll:
        for o in list(coll.objects): bpy.data.objects.remove(o, do_unlink=True)
    else:
        coll = bpy.data.collections.new("M_" + m.id); bpy.context.scene.collection.children.link(coll)
    root = bpy.data.objects.new(m.id, None); root.empty_display_type = "PLAIN_AXES"; coll.objects.link(root)
    root["sad_root"] = m.cat
    zs = [v.z for p, a in m.parts.items() if "_Neon" not in p and p not in ("Halo",) for v in a.v]
    z0, z1 = min(zs), max(zs)
    stats = {}
    for pname, a in m.parts.items():
        name = m.id + "_" + pname
        me = bpy.data.meshes.new(name)
        me.from_pydata([tuple(v) for v in a.v], [], a.f)
        keys = []
        for k in a.k:
            if k not in keys: keys.append(k)
        for k in keys: me.materials.append(mat(k))
        ki = {k: i for i, k in enumerate(keys)}
        for p in me.polygons: p.material_index = ki[a.k[p.index]]
        me.validate(); me.update()
        bm = bmesh.new(); bm.from_mesh(me)
        bmesh.ops.remove_doubles(bm, verts=bm.verts, dist=1e-5)
        bmesh.ops.dissolve_degenerate(bm, dist=1e-5, edges=bm.edges)
        for f in bm.faces: f.smooth = True
        for e in bm.edges:
            if len(e.link_faces) != 2 or e.calc_face_angle(0) > math.radians(38): e.smooth = False
        bm.to_mesh(me); bm.free()
        at = me.attributes.new("gz", "FLOAT", "POINT")
        at.data.foreach_set("value", [max(0.0, min(1.0, (v.co.z - z0) / max(1e-6, z1 - z0))) for v in me.vertices])
        ob = bpy.data.objects.new(name, me); coll.objects.link(ob); ob.parent = root
        ob["sad_part"] = pname
        if "_Neon" in pname or pname == "Halo": ob["sad_neon"] = 1
        if pname == "Portal": ob.hide_render = True
        stats[pname] = sum(len(p.vertices) - 2 for p in me.polygons)
    xs = [v for a in m.parts.values() for v in a.v]
    mn = Vector((min(v.x for v in xs), min(v.y for v in xs), min(v.z for v in xs)))
    mx = Vector((max(v.x for v in xs), max(v.y for v in xs), max(v.z for v in xs)))
    REG[m.id] = dict(cat=m.cat, tris=stats, total=sum(stats.values()),
                     size_xyz=[round(mx.x - mn.x, 2), round(mx.z - mn.z, 2), round(mx.y - mn.y, 2)],
                     pts={k: [round(c, 2) for c in v] for k, v in m.pts.items() if isinstance(v, tuple) and len(v) == 3},
                     notes=dict(m.notes))
    return root


BUILDERS = {}


def register_all():
    BUILDERS.clear()
    for d in ("A", "B", "C"):
        BUILDERS["Lootbox_Forest_%s" % d] = (lambda d=d: lootbox("Lootbox_Forest_%s" % d, d, "Forest", "Base"))
    for t in ("Common", "Rare", "Epic", "Legendary", "Mythic"):
        BUILDERS["Lootbox_Forest_A_%s" % t] = (lambda t=t: lootbox("Lootbox_Forest_A_%s" % t, "A", "Forest", t))
    BUILDERS["Door_Common_A"] = door_common_A
    BUILDERS["Door_Common_B"] = door_common_B
    BUILDERS["Door_Rare"] = door_rare
    BUILDERS["Door_Epic"] = door_epic
    BUILDERS["Door_Legendary"] = door_legendary
    BUILDERS["Door_Mythic_A"] = door_mythic_A
    BUILDERS["Door_Mythic_B"] = door_mythic_B
    BUILDERS["Pedestal_Forest"] = pedestal_forest


def build(ids=None):
    register_all()
    for mid in (ids or list(BUILDERS)):
        finish_model(BUILDERS[mid]())
    return {k: (v["total"], v["size_xyz"]) for k, v in REG.items()}


def build_everything():
    bpy.ops.wm.read_homefile(use_empty=True)
    sc = bpy.context.scene; sc.unit_settings.system = "METRIC"; sc.unit_settings.scale_length = 1.0
    REG.clear()
    return build()


# ------------------------------------------------------------------ render
def scale_dummy():
    m = Model("ScaleDummy", "rig")
    for sx in (-0.5, 0.5): box(m, "Body", "stone_lt", (sx, 0, 1.0), (0.95, 0.95, 2.0), 0.08)
    box(m, "Body", "stone_lt", (0, 0, 2.95), (2.0, 1.0, 1.9), 0.1)
    for sx in (-1.5, 1.5): box(m, "Body", "stone_lt", (sx, 0, 2.95), (0.95, 0.95, 1.9), 0.08)
    box(m, "Body", "white", (0, 0, 4.45), (1.15, 1.15, 1.1), 0.22, 2)
    r = finish_model(m); REG.pop("ScaleDummy", None)
    return r


def setup_render(bg_top="#CFE3F7", bg_bot="#EEF4FA", ground="#AFC2D6"):
    sc = bpy.context.scene
    sc.render.engine = "BLENDER_EEVEE"
    sc.render.resolution_x = 1200; sc.render.resolution_y = 1200
    try: sc.eevee.taa_render_samples = 64
    except Exception: pass
    for prop, val in (("use_raytracing", True), ("use_shadows", True)):
        try: setattr(sc.eevee, prop, val)
        except Exception: pass
    try: sc.view_settings.view_transform = "Standard"; sc.view_settings.look = "None"
    except Exception: pass
    w = sc.world or bpy.data.worlds.new("World"); sc.world = w; w.use_nodes = True
    N = w.node_tree.nodes; L = w.node_tree.links; N.clear()
    out = N.new("ShaderNodeOutputWorld")
    lp = N.new("ShaderNodeLightPath")
    tc = N.new("ShaderNodeTexCoord"); sep = N.new("ShaderNodeSeparateXYZ"); L.new(tc.outputs["Generated"], sep.inputs[0])
    mr = N.new("ShaderNodeMapRange"); mr.inputs[1].default_value = -0.2; mr.inputs[2].default_value = 0.5
    L.new(sep.outputs[2], mr.inputs[0])
    cam_bg = _mix(N, L, lin(bg_bot), lin(bg_top), mr.outputs[0])
    env = _mix(N, L, lin("#8A9580"), lin("#BFD8F2"), mr.outputs[0])
    bgc = N.new("ShaderNodeBackground"); bgc.inputs[1].default_value = 1.0; L.new(cam_bg, bgc.inputs[0])
    bge = N.new("ShaderNodeBackground"); bge.inputs[1].default_value = 0.85; L.new(env, bge.inputs[0])
    ms = N.new("ShaderNodeMixShader"); L.new(lp.outputs["Is Camera Ray"], ms.inputs[0])
    L.new(bge.outputs[0], ms.inputs[1]); L.new(bgc.outputs[0], ms.inputs[2]); L.new(ms.outputs[0], out.inputs[0])
    rig = bpy.data.collections.get("RenderRig") or bpy.data.collections.new("RenderRig")
    if rig.name not in [c.name for c in sc.collection.children]: sc.collection.children.link(rig)

    def light(name, energy, rot, ang, col):
        ob = bpy.data.objects.get(name)
        if not ob:
            d = bpy.data.lights.new(name, "SUN"); ob = bpy.data.objects.new(name, d); rig.objects.link(ob)
        ob.data.energy = energy; ob.rotation_euler = [math.radians(a) for a in rot]
        ob.data.angle = math.radians(ang); ob.data.color = col
        return ob
    light("Key", 3.6, (50, 0, 145), 4, (1.0, 0.93, 0.82))
    light("Fill", 0.8, (62, 0, -55), 25, (0.75, 0.85, 1.0))
    light("Rim", 2.4, (58, 0, 15), 8, (0.85, 0.92, 1.0))
    g = bpy.data.objects.get("Ground")
    if not g:
        me = bpy.data.meshes.new("Ground")
        bm = bmesh.new(); bmesh.ops.create_circle(bm, cap_ends=True, segments=64, radius=300); bm.to_mesh(me); bm.free()
        g = bpy.data.objects.new("Ground", me); rig.objects.link(g)
        gm = bpy.data.materials.new("M_Ground"); gm.use_nodes = True
        gm.node_tree.nodes["Principled BSDF"].inputs["Roughness"].default_value = 0.95
        me.materials.append(gm)
    g.data.materials[0].node_tree.nodes["Principled BSDF"].inputs["Base Color"].default_value = lin(ground)
    if not bpy.data.objects.get("ScaleDummy"):
        d = scale_dummy(); bpy.data.collections["M_ScaleDummy"].children  # noqa
    cam = bpy.data.objects.get("Cam")
    if not cam:
        cam = bpy.data.objects.new("Cam", bpy.data.cameras.new("Cam")); rig.objects.link(cam)
    cam.data.lens = 50; sc.camera = cam
    try:
        ng = bpy.data.node_groups.get("SAD_Comp")
        if not ng:
            ng = bpy.data.node_groups.new("SAD_Comp", "CompositorNodeTree")
            rl = ng.nodes.new("CompositorNodeRLayers"); gl = ng.nodes.new("CompositorNodeGlare")
            ng.interface.new_socket("Image", in_out="OUTPUT", socket_type="NodeSocketColor")
            go = ng.nodes.new("NodeGroupOutput")
            ng.links.new(rl.outputs["Image"], gl.inputs["Image"]); ng.links.new(gl.outputs["Image"], go.inputs[0])
            gl.inputs["Type"].default_value = "Bloom"; gl.inputs["Threshold"].default_value = 1.6
            gl.inputs["Strength"].default_value = 0.7; gl.inputs["Size"].default_value = 0.5
        sc.compositing_node_group = ng
    except Exception as e: print("glare", e)


def _show(ids):
    for c in bpy.context.view_layer.layer_collection.children:
        if c.name.startswith("M_"):
            c.exclude = not (c.name[2:] in ids)


def frame_cam(objs, d=(0.62, 1.0, 0.5), pad=1.0, lens=50, aspect=1.0):
    cam = bpy.data.objects["Cam"]; cam.data.lens = lens
    bpy.context.view_layer.update()
    pts = [ob.matrix_world @ v.co for ob in objs if ob.type == "MESH" for v in ob.data.vertices]
    mn = Vector((min(p.x for p in pts), min(p.y for p in pts), min(p.z for p in pts)))
    mx = Vector((max(p.x for p in pts), max(p.y for p in pts), max(p.z for p in pts)))
    c = (mn + mx) / 2; rad = (mx - mn).length / 2
    dv = Vector(d).normalized()
    fov = 2 * math.atan(18 / lens)
    if aspect < 1: fov *= aspect
    dist = rad / math.sin(fov / 2) * pad
    cam.location = c + dv * dist
    cam.rotation_euler = (-dv).to_track_quat("-Z", "Y").to_euler()


def render_set(name, layout, res=(1200, 1200), d=(0.62, 1.0, 0.5), pad=0.82, dummy=True, lens=50):
    """layout: list of (model_id, (x,y,z) offset, z-rot)"""
    sc = bpy.context.scene; sc.render.resolution_x, sc.render.resolution_y = res
    ids = [l[0] for l in layout] + (["ScaleDummy"] if dummy else [])
    _show(ids)
    keep = {}
    objs = []
    for mid, off, rz in layout:
        r = bpy.data.objects[mid]; keep[mid] = (r.location.copy(), r.rotation_euler.copy())
        r.location = off; r.rotation_euler = (0, 0, rz)
        objs += [o for o in r.children if not o.get("sad_part") == "Portal"]
    if dummy:
        bpy.context.view_layer.update()
        pts = [o.matrix_world @ v.co for o in objs if o.type == "MESH" for v in o.data.vertices]
        mnx = min(p.x for p in pts)
        dm = bpy.data.objects["ScaleDummy"]; dm.location = (mnx - 2.0, 0.6, 0); dm.rotation_euler = (0, 0, 0.35)
        objs += list(dm.children)
    frame_cam(objs, d, pad, lens, res[0] / res[1] if res[0] < res[1] else 1.0)
    os.makedirs(PREV, exist_ok=True)
    sc.render.filepath = os.path.join(PREV, name + ".png")
    bpy.ops.render.render(write_still=True)
    for mid, (loc, rot) in keep.items():
        r = bpy.data.objects[mid]; r.location = loc; r.rotation_euler = rot
    return sc.render.filepath


def door_open(mid, angle):
    leaf = bpy.data.objects.get(mid + "_Leaf")
    if not leaf: return
    for o in bpy.data.objects[mid].children:
        if o.get("sad_part", "").startswith("Leaf"):
            hx = -W / 2
            o.matrix_parent_inverse = Matrix.Translation((hx, 0, 0)) @ Matrix.Rotation(angle, 4, "Z") @ Matrix.Translation((-hx, 0, 0))


# ------------------------------------------------------------------ bake + export
def export_model(mid, res=1024):
    info = REG[mid]
    cat_dir = os.path.join(OUTM, info["cat"]); os.makedirs(cat_dir, exist_ok=True)
    root = bpy.data.objects[mid]
    _show([mid])
    sc = bpy.context.scene
    keep_loc = root.location.copy(); keep_rot = root.rotation_euler.copy()
    root.location = (0, 0, 0); root.rotation_euler = (0, 0, 0)
    parts = [o for o in root.children if o.type == "MESH"]
    for o in parts: o.matrix_parent_inverse = Matrix()
    solid = [o for o in parts if not o.get("sad_neon") and o.get("sad_part") != "Portal"]
    # duplicates for baking/export
    dup = {}
    for o in parts:
        d = o.copy(); d.data = o.data.copy(); d.parent = None; d.matrix_world = o.matrix_world.copy()
        bpy.context.scene.collection.objects.link(d); d["sad_export"] = o.get("sad_part"); dup[o] = d
    bake_objs = [dup[o] for o in solid]
    bpy.ops.object.select_all(action="DESELECT")
    for d in bake_objs:
        d.select_set(True)
        if "BakeUV" not in d.data.uv_layers: d.data.uv_layers.new(name="BakeUV")
        d.data.uv_layers.active = d.data.uv_layers["BakeUV"]
    bpy.context.view_layer.objects.active = bake_objs[0]
    bpy.ops.object.mode_set(mode="EDIT")
    bpy.ops.mesh.select_all(action="SELECT")
    bpy.ops.uv.smart_project(angle_limit=math.radians(60), island_margin=0.006, scale_to_bounds=False)
    bpy.ops.object.mode_set(mode="OBJECT")
    img_name = mid + "_tex"
    img = bpy.data.images.get(img_name)
    if img: bpy.data.images.remove(img)
    img = bpy.data.images.new(img_name, res, res, alpha=False)
    mats = set()
    for d in bake_objs:
        for s in d.material_slots:
            if s.material: mats.add(s.material)
    added = []
    for mt in mats:
        nt = mt.node_tree
        n = nt.nodes.new("ShaderNodeTexImage"); n.image = img; nt.nodes.active = n; added.append((mt, n))
        em = nt.nodes.get("BAKE_EMIT")
        if em: nt.links.new(em.outputs[0], nt.nodes["OUT"].inputs[0])
    eng = sc.render.engine
    sc.render.engine = "CYCLES"; sc.cycles.samples = 24
    try: sc.cycles.device = "GPU"
    except Exception: pass
    sc.render.bake.margin = 6; sc.render.bake.use_clear = True
    bpy.ops.object.bake(type="EMIT")
    sc.render.engine = eng
    for mt, n in added:
        nt = mt.node_tree; nt.nodes.remove(n)
        bs = nt.nodes.get("BSDF")
        if bs: nt.links.new(bs.outputs[0], nt.nodes["OUT"].inputs[0])
    png = os.path.join(cat_dir, mid + ".png")
    img.filepath_raw = png; img.file_format = "PNG"; img.save()
    # baked material
    bm_ = bpy.data.materials.get("SADB_" + mid) or bpy.data.materials.new("SADB_" + mid)
    bm_.use_nodes = True; nt = bm_.node_tree; nt.nodes.clear()
    o_ = nt.nodes.new("ShaderNodeOutputMaterial"); b_ = nt.nodes.new("ShaderNodeBsdfPrincipled"); t_ = nt.nodes.new("ShaderNodeTexImage")
    t_.image = img; nt.links.new(t_.outputs[0], b_.inputs["Base Color"]); nt.links.new(b_.outputs[0], o_.inputs[0])
    for d in bake_objs:
        uvs = d.data.uv_layers
        for u in [u for u in uvs if u.name != "BakeUV"]: uvs.remove(u)
        d.data.materials.clear(); d.data.materials.append(bm_)
    for o in parts:
        if o.get("sad_neon") or o.get("sad_part") == "Portal":
            d = dup[o]
            while len(d.data.uv_layers): d.data.uv_layers.remove(d.data.uv_layers[0])
    # export
    eroot = bpy.data.objects.new(mid, None) if not bpy.data.objects.get(mid + "_EXP") else bpy.data.objects[mid + "_EXP"]
    root.name = mid + "_SRC"; eroot.name = mid
    bpy.context.scene.collection.objects.link(eroot)
    bpy.ops.object.select_all(action="DESELECT")
    for o, d in dup.items():
        d.parent = eroot; d.name = mid + "_" + o["sad_part"]; d.select_set(True)
    for o in parts: o.name = o.name + "_src"
    for o, d in dup.items(): d.name = mid + "_" + o["sad_part"]
    eroot.select_set(True)
    bpy.ops.export_scene.fbx(filepath=os.path.join(cat_dir, mid + ".fbx"), use_selection=True,
                             object_types={"MESH", "EMPTY"}, apply_scale_options="FBX_SCALE_UNITS",
                             axis_forward="Z", axis_up="Y", mesh_smooth_type="OFF", use_mesh_modifiers=True,
                             path_mode="COPY", embed_textures=True, bake_space_transform=False, use_triangles=True)
    # cleanup
    for d in dup.values(): bpy.data.objects.remove(d, do_unlink=True)
    bpy.data.objects.remove(eroot, do_unlink=True)
    root.name = mid
    for o in parts: o.name = o.name[:-4]
    root.location = keep_loc; root.rotation_euler = keep_rot
    return os.path.join(cat_dir, mid + ".fbx")


def export_all(ids=None):
    out = []
    for mid in (ids or [k for k in REG]):
        out.append(export_model(mid))
    _show(list(REG))
    return out
