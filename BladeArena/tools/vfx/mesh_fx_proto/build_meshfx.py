# MeshFx proto (BladeArena, vfx-mesh): blade shell, wind crescent, helix ribbon + textures.
# Run: python3 build_meshfx.py  (bpy 5.1 as module). Axis of effect = Blender +Z (exported Y-up -> Roblox +Y).
import bpy, math, os, random
import numpy as np

OUT = os.path.join(os.path.dirname(os.path.abspath(__file__)), "out")
os.makedirs(OUT, exist_ok=True)

def reset():
    bpy.ops.wm.read_factory_settings(use_empty=True)

def mk_mesh(name, verts, faces, uvs):
    me = bpy.data.meshes.new(name)
    me.from_pydata(verts, [], faces)
    me.update()
    uvl = me.uv_layers.new(name="UVMap")
    for poly in me.polygons:
        for li, vi in zip(poly.loop_indices, poly.vertices):
            uvl.data[li].uv = uvs[vi]
    for p in me.polygons:
        p.use_smooth = True
    ob = bpy.data.objects.new(name, me)
    bpy.context.scene.collection.objects.link(ob)
    return ob

def grid_faces(nu, nv, two_sided=False, offset=0):
    f = []
    for i in range(nu - 1):
        for j in range(nv - 1):
            a = offset + i * nv + j; b = a + nv
            f.append((a, b, b + 1, a + 1))
    if two_sided:
        f += [tuple(reversed(q)) for q in f]
    return f

def export(ob, fname):
    for o in bpy.context.scene.objects:
        o.select_set(o == ob)
    bpy.context.view_layer.objects.active = ob
    bpy.ops.export_scene.fbx(filepath=os.path.join(OUT, fname), use_selection=True, axis_forward='-Z', axis_up='Y',
                             apply_unit_scale=True, global_scale=1.0, mesh_smooth_type='FACE', add_leaf_bones=False,
                             bake_anim=False, path_mode='STRIP')

# ---------- 1. Shell: flattened leaf/spindle around the blade, U around, V along (0 guard -> 1 tip)
def shell():
    NV, NU = 36, 33
    verts, uvs = [], []
    for i in range(NU):
        u = i / (NU - 1); a = u * 2 * math.pi
        for j in range(NV):
            t = j / (NV - 1)
            r = 0.5 * (math.sin(math.pi * min(1, t * 1.0)) ** 0.55) * (1 - 0.55 * t)
            if j in (0, NV - 1): r = 0.0
            verts.append((r * math.cos(a), r * 0.42 * math.sin(a), t * 2.0))
            uvs.append((u, t))
    return mk_mesh("MeshFx_Shell", verts, grid_faces(NU, NV), uvs)

# ---------- 2. Crescent: flat radial band arc (220 deg) with slight rise; U along arc (0 tail -> 1 head), V radial
def crescent():
    NU, NV = 48, 4
    verts, uvs = [], []
    arc = math.radians(220)
    for i in range(NU):
        s = i / (NU - 1); a = s * arc
        w = 0.22 * (math.sin(math.pi * (0.15 + 0.85 * s)) ** 0.8) + 0.01  # thick near head, thin tail
        for j in range(NV):
            v = j / (NV - 1)
            r = 1.0 - w * 0.5 + w * v
            verts.append((r * math.cos(a), r * math.sin(a), 0.18 * s + 0.04 * math.sin(math.pi * v)))
            uvs.append((s, v))
    return mk_mesh("MeshFx_Crescent", verts, grid_faces(NU, NV, two_sided=True), uvs)

# ---------- 3. Helix: 2 strands, ribbon band along axis, U along strand (0 base -> 1 tip), V across
def helix():
    NU, NV, turns = 64, 3, 1.35
    verts, uvs, faces = [], [], []
    for k in range(2):
        off = len(verts)
        for i in range(NU):
            t = i / (NU - 1); a = k * math.pi + t * turns * 2 * math.pi
            R = 0.5 * (1 - 0.7 * t)
            w = 0.22 * (math.sin(math.pi * t) ** 0.6) + 0.005
            for j in range(NV):
                v = j / (NV - 1)
                z = t * 2.0 + (v - 0.5) * w
                verts.append((R * math.cos(a), R * 0.55 * math.sin(a), z))
                uvs.append((t, v))
        faces += grid_faces(NU, NV, two_sided=True, offset=off)
    return mk_mesh("MeshFx_Helix", verts, faces, uvs)

# ---------- textures
rng = np.random.default_rng(7)
def fbm(h, w, octaves=5, sx=4, sy=4):
    out = np.zeros((h, w)); amp = 1; tot = 0
    for o in range(octaves):
        gy, gx = sy * 2 ** o, sx * 2 ** o
        g = rng.random((gy + 1, gx + 1)); g[:, -1] = g[:, 0]  # wrap in x
        ys = np.linspace(0, gy, h, endpoint=False); xs = np.linspace(0, gx, w, endpoint=False)
        y0 = ys.astype(int); x0 = xs.astype(int); fy = (ys - y0)[:, None]; fx = (xs - x0)[None, :]
        fy = fy * fy * (3 - 2 * fy); fx = fx * fx * (3 - 2 * fx)
        a = g[y0][:, x0]; b = g[y0][:, x0 + 1]; c = g[y0 + 1][:, x0]; d = g[y0 + 1][:, x0 + 1]
        out += amp * ((a * (1 - fx) + b * fx) * (1 - fy) + (c * (1 - fx) + d * fx) * fy)
        tot += amp; amp *= 0.5
    return out / tot

def save_png(name, rgba):
    from PIL import Image
    Image.fromarray((np.clip(rgba, 0, 1) * 255).astype(np.uint8), "RGBA").save(os.path.join(OUT, name))

def lerp(a, b, t): return a + (b - a) * t
def palette(t, stops):
    t = np.clip(t, 0, 1); out = np.zeros(t.shape + (3,))
    for (t0, c0), (t1, c1) in zip(stops[:-1], stops[1:]):
        m = (t >= t0) & (t <= t1); k = ((t - t0) / max(1e-6, t1 - t0))[..., None]
        out[m] = (np.array(c0) * (1 - k) + np.array(c1) * k)[m]
    return out

def tex_shell_ff():
    # ForceField: visibility driven by RED channel vs internal sweep slider -> red gradient along V (blade length)
    H = W = 256
    v = np.linspace(1, 0, H)[:, None] * np.ones((1, W))  # image row 0 = V 1 (tip)
    n = fbm(H, W, 5, 6, 3)
    flames = fbm(H, W, 4, 10, 2)
    r = np.clip(0.08 + 0.78 * v + 0.28 * (n - 0.5) + 0.18 * (flames - 0.5), 0.02, 0.98)
    rgba = np.stack([r, r * 0.15, r * 0.1, np.ones_like(r)], -1)
    save_png("meshfx_shell_ff.png", rgba)

GRAVE = [(0.0, (1, 1, 1)), (0.25, (0.80, 1.0, 0.62)), (0.55, (0.43, 0.94, 0.31)), (0.85, (0.55, 0.33, 0.85)), (1.0, (0.3, 0.15, 0.55))]

def tex_wisp(name, head_soft=0.04, tail=0.9, streak=True):
    # anime-crisp stroke. U (x): 0 tail -> 1 head; V (y) across. Hard edge, 3 tones: white core / lime / violet rim
    H, W = 128, 512
    u = np.linspace(0, 1, W)[None, :] * np.ones((H, 1)); v = np.linspace(0, 1, H)[:, None] * np.ones((1, W))
    d = np.abs(v - 0.5) * 2
    n = fbm(H, W, 4, 12, 2)
    half = 0.95 * np.clip(u / tail, 0, 1) ** 1.2 * np.sqrt(np.clip((1 - u) / 0.14, 0, 1))  # pointed tail, round head
    edge = np.clip((half - d) / 0.06, 0, 1)                      # hard edge (~3 px)
    n2 = fbm(H, W, 3, 3, 14); n2 = (n2 - n2.min()) / (n2.max() - n2.min())
    tailcut = np.clip((n2 - (0.75 - 1.1 * u)) / 0.05, 0, 1)  # tail breaks into streaks, head solid
    headcut = np.clip((1 - u) / head_soft, 0, 1)
    a = edge * tailcut * headcut
    rel = d / np.maximum(half, 1e-3)
    col = np.where((rel < 0.35)[..., None], np.array([1.0, 1.0, 0.92]),
          np.where((rel < 0.8)[..., None], np.array([0.50, 1.0, 0.34]), np.array([0.62, 0.38, 1.0])))
    col = col * (0.85 + 0.15 * u[..., None])
    rgba = np.concatenate([col, a[..., None]], -1)
    save_png(name, rgba)

reset(); export(shell(), "meshfx_shell.fbx")
reset(); export(crescent(), "meshfx_crescent.fbx")
reset(); export(helix(), "meshfx_helix.fbx")
tex_shell_ff(); tex_wisp("meshfx_wisp_grave.png")
print("ok", os.listdir(OUT))
