# Sugar Rush mesh-VFX (BladeArena, vfx-sugarmesh): meshes + textures. Axis = Blender +Z (-> Roblox +Y), length 0..1.
import bpy, math, os
import numpy as np
from PIL import Image
OUT = os.path.join(os.path.dirname(os.path.abspath(__file__)), "out"); os.makedirs(OUT, exist_ok=True)
def reset(): bpy.ops.wm.read_factory_settings(use_empty=True)
def mk(name, verts, faces, uvs):
    me = bpy.data.meshes.new(name); me.from_pydata(verts, [], faces); me.update()
    uvl = me.uv_layers.new(name="UVMap")
    for poly in me.polygons:
        for li, vi in zip(poly.loop_indices, poly.vertices): uvl.data[li].uv = uvs[vi]
    for p in me.polygons: p.use_smooth = True
    ob = bpy.data.objects.new(name, me); bpy.context.scene.collection.objects.link(ob); return ob
def grid(nu, nv, two=False, off=0, wrapv=False):
    f = []
    for i in range(nu - 1):
        for j in range(nv - 1):
            a = off + i * nv + j; b = a + nv; f.append((a, b, b + 1, a + 1))
    if two: f += [tuple(reversed(q)) for q in f]
    return f
def export(ob, fn):
    for o in bpy.context.scene.objects: o.select_set(o == ob)
    bpy.context.view_layer.objects.active = ob
    bpy.ops.export_scene.fbx(filepath=os.path.join(OUT, fn), use_selection=True, axis_forward='-Z', axis_up='Y',
        apply_unit_scale=True, global_scale=1.0, mesh_smooth_type='FACE', add_leaf_bones=False, bake_anim=False, path_mode='STRIP')

def prof(t):  # knife-hugging radius profile along length (0 pommel -> 1 tip): handle thin, bulge at lollipop (t~0.31), taper to tip
    # knife: pommel t=0, lollipop guard t~0.49, tip t=1 (Dragon Sugar Rush, body Z -1.9..1.9)
    h = 0.17 + 0.36 * math.exp(-((t - 0.49) / 0.09) ** 2)
    return h if t < 0.52 else 0.17 + 0.36 * math.exp(-((t - 0.49) / 0.09) ** 2) - 0.09 * (t - 0.52) / 0.48 + 0.0

# A: candy ribbon helix, 2 strands, full knife length, 2.6 turns. U along strand, V across (strand0 V 0..0.5, strand1 0.5..1)
def ribbon():
    NU, NV, turns = 140, 3, 2.6
    V, UV, F = [], [], []
    for k in range(2):
        off = len(V)
        for i in range(NU):
            t = i / (NU - 1); a = k * math.pi + t * turns * 2 * math.pi
            R = prof(t) + 0.05
            w = 0.058 * min(1, t / 0.06, (1 - t) / 0.12) ** 0.7 + 0.004
            for j in range(NV):
                v = j / (NV - 1)
                rr = R + (v - 0.5) * w * 0.35  # slight outward tilt -> reads as a band
                V.append((rr * math.cos(a), rr * 0.8 * math.sin(a), t + (v - 0.5) * w))
                UV.append((t, 0.5 * k + 0.5 * v))
        F += grid(NU, NV, True, off)
    return mk("SR_Ribbon", V, F, UV)

# B: vortex sweep: 250 deg arc on a cone, radius contracts head-ward, rises; head thick, tail hair-thin. U tail->head, V across
def vortex():
    NU, NV = 56, 4; arc = math.radians(250); V, UV = [], []
    for i in range(NU):
        s = i / (NU - 1); a = s * arc
        w = 0.42 * (math.sin(math.pi * (0.1 + 0.85 * s)) ** 0.9) * (0.3 + 0.7 * s) + 0.012
        R0 = 1.0 - 0.18 * s
        for j in range(NV):
            v = j / (NV - 1); d = (v - 0.5) * w
            r = R0 + d * 0.55; z = 0.30 * s + d * 0.84   # band tilted ~57deg: cone surface
            V.append((r * math.cos(a), r * math.sin(a), z)); UV.append((s, v))
    return mk("SR_Vortex", V, grid(NU, NV, True), UV)

# C1: cotton-candy cloud hull: lumpy spindle around knife silhouette. U around, V along. Closed-ish, single-sided outward.
def cloud(seed, lump):
    rng = np.random.default_rng(seed)
    NV, NU = 44, 36; V, UV = [], []
    ph = rng.random((6,)) * 6.28
    for i in range(NU):
        u = i / (NU - 1); a = u * 2 * math.pi
        for j in range(NV):
            t = j / (NV - 1)
            base = prof(t) * 1.25 + 0.04
            n = (math.sin(a * 3 + t * 17 + ph[0]) * 0.5 + math.sin(a * 5 - t * 29 + ph[1]) * 0.3 + math.sin(a * 2 + t * 41 + ph[2]) * 0.2)
            r = base * (1 + lump * max(n, -0.3)) * (math.sin(math.pi * t) ** 0.25)
            if j in (0, NV - 1): r = 0
            V.append((r * math.cos(a), r * 0.62 * math.sin(a), t)); UV.append((u, t))
    F = []
    for i in range(NU - 1):
        for j in range(NV - 1):
            a0 = i * NV + j; b0 = a0 + NV; F.append((a0, a0 + 1, b0 + 1, b0))
    return mk("SR_Cloud", V, F, UV)

# C2: rainbow twist: 1.3-turn helix band, height 1, radius 1, tapered ends. U along, V across
def twist():
    NU, NV = 80, 3; V, UV = [], []
    turns = 1.3
    for i in range(NU):
        t = i / (NU - 1); a = t * turns * 2 * math.pi
        w = 0.34 * min(1, t / 0.25, (1 - t) / 0.35) ** 0.8 + 0.01
        for j in range(NV):
            v = j / (NV - 1)
            V.append((math.cos(a), math.sin(a), t * 1.0 + (v - 0.5) * w)); UV.append((t, v))
    return mk("SR_Twist", V, grid(NU, NV, True), UV)

for fn, f in (("sr_ribbon.fbx", ribbon), ("sr_vortex.fbx", vortex), ("sr_twist.fbx", twist)):
    reset(); export(f(), fn)
reset(); export(cloud(3, 0.22), "sr_cloud.fbx")

# ---------------- textures
INK = np.array([0x12, 0x0E, 0x26]) / 255
def save(n, rgba): Image.fromarray((np.clip(rgba, 0, 1) * 255).astype(np.uint8), "RGBA").save(os.path.join(OUT, n))
def hexc(h): return np.array([int(h[i:i + 2], 16) for i in (0, 2, 4)]) / 255
rng = np.random.default_rng(11)
def fbm(h, w, oct=4, sx=4, sy=4):
    out = np.zeros((h, w)); amp = 1; tot = 0
    for o in range(oct):
        gy, gx = sy * 2 ** o, sx * 2 ** o; g = rng.random((gy + 1, gx + 1)); g[:, -1] = g[:, 0]
        ys = np.linspace(0, gy, h, endpoint=False); xs = np.linspace(0, gx, w, endpoint=False)
        y0 = ys.astype(int); x0 = xs.astype(int); fy = (ys - y0)[:, None]; fx = (xs - x0)[None, :]
        fy = fy * fy * (3 - 2 * fy); fx = fx * fx * (3 - 2 * fx)
        a = g[y0][:, x0]; b = g[y0][:, x0 + 1]; c = g[y0 + 1][:, x0]; d = g[y0 + 1][:, x0 + 1]
        out += amp * ((a * (1 - fx) + b * fx) * (1 - fy) + (c * (1 - fx) + d * fx) * fy); tot += amp; amp *= 0.5
    return out / tot

# T1 candy ribbon: 2 strands (rows): top = pink/white stripes, bottom = cyan/white; ink rim, white gloss line
def tex_ribbon():
    H, W = 256, 1024
    y = np.linspace(0, 1, H)[:, None] * np.ones((1, W)); x = np.linspace(0, 1, W)[None, :] * np.ones((H, 1))
    # image row 0 = V 1 -> top half V 0.5..1 = strand1
    rgb = np.zeros((H, W, 3)); a = np.ones((H, W))
    for half, (c1, c2) in ((0, ("FF4FB4", "FFF4FA")), (1, ("38E1F0", "F4FFFF"))):
        rows = slice(half * 128, half * 128 + 128)
        v = (np.linspace(1, 0, 128)[:, None] * np.ones((1, W)))  # 1 at top of band
        d = np.abs(v - 0.5) * 2
        stripe = ((x[rows] * 24 + v * 0.9) % 1.0) < 0.5
        col = np.where(stripe[..., None], hexc(c1), hexc(c2))
        shade = (1 - 0.18 * d)[..., None]
        col = col * shade
        gl = (np.abs(v - 0.68) < 0.06)[..., None]
        col = np.where(gl, col * 0.4 + 0.6, col)
        rim = (d > 0.84)[..., None]
        col = np.where(rim, INK * 0.6 + hexc(c1) * 0.4, col)
        rgb[rows] = col; a[rows] = np.where(d > 0.97, 0, 1)
    save("sr_ribbon.png", np.concatenate([rgb, a[..., None]], -1))

# T2 caramel stroke: head solid, tail breaks into strands; cream core / caramel / magenta rim / ink edge
def tex_caramel():
    H, W = 128, 512
    u = np.linspace(0, 1, W)[None, :] * np.ones((H, 1)); v = np.linspace(0, 1, H)[:, None] * np.ones((1, W))
    d = np.abs(v - 0.5) * 2
    n2 = fbm(H, W, 3, 3, 14); n2 = (n2 - n2.min()) / (n2.max() - n2.min())
    half = 0.96 * np.clip(u / 0.85, 0, 1) ** 0.9 * np.sqrt(np.clip((1 - u) / 0.1, 0, 1))
    edge = np.clip((half - d) / 0.05, 0, 1)
    tail = np.clip((n2 - (0.8 - 1.2 * u)) / 0.05, 0, 1)
    a = edge * tail
    rel = d / np.maximum(half, 1e-3)
    col = np.where((rel < 0.3)[..., None], hexc("FFF6DC"),
          np.where((rel < 0.62)[..., None], hexc("FFB648"),
          np.where((rel < 0.88)[..., None], hexc("FF5FB0"), INK * 0.5 + hexc("FF5FB0") * 0.5)))
    # sugar sparkles dotted along the core
    sp = (rng.random((H, W)) > 0.996) & (rel < 0.6)
    col = np.where(sp[..., None], 1.0, col)
    save("sr_caramel.png", np.concatenate([col, a[..., None]], -1))

# T3 candy rainbow band: pastel rainbow across V, white core line, ends break into strokes
def tex_rainbow():
    H, W = 128, 512
    u = np.linspace(0, 1, W)[None, :] * np.ones((H, 1)); v = np.linspace(0, 1, H)[:, None] * np.ones((1, W))
    d = np.abs(v - 0.5) * 2
    stops = ["FF5FA8", "FFA35C", "FFE45C", "7CF08E", "5CD8FF", "A87CFF"]
    k = np.clip((v * 6).astype(int), 0, 5)
    col = np.array([hexc(s) for s in stops])[k]
    col = np.where((np.abs(v - 0.5) < 0.05)[..., None], 1.0, col)
    n2 = fbm(H, W, 3, 3, 12); n2 = (n2 - n2.min()) / (n2.max() - n2.min())
    ends = np.minimum(u / 0.3, (1 - u) / 0.3)
    a = np.clip((n2 - (0.75 - ends)) / 0.05, 0, 1) * (d < 0.96)
    rim = (d > 0.88)[..., None]
    col = np.where(rim, INK * 0.5 + col * 0.5, col)
    save("sr_rainbow.png", np.concatenate([col, a[..., None]], -1))

# T4 cotton-candy ForceField mask: R = reveal order; puffy cells drifting tip-ward
def tex_cotton():
    H = W = 256
    v = np.linspace(1, 0, H)[:, None] * np.ones((1, W))
    n = fbm(H, W, 4, 5, 5)
    r = np.clip(0.15 + 0.55 * v + 0.6 * (n - 0.5), 0.02, 0.98)
    save("sr_cotton_ff.png", np.stack([r, r * 0.2, r * 0.2, np.ones_like(r)], -1))


# T5 spun-sugar (cotton candy) shell: pink/blue clumps with holes (alpha), fibres along U (around the knife)
def tex_floss():
    H = W = 512
    n1 = fbm(H, W, 4, 6, 6); n1 = (n1 - n1.min()) / (n1.max() - n1.min())
    fib = fbm(H, W, 3, 2, 40); fib = (fib - fib.min()) / (fib.max() - fib.min())
    hue = fbm(H, W, 3, 3, 3); hue = (hue - hue.min()) / (hue.max() - hue.min())
    pink, blue, white = hexc("FFA6DC"), hexc("A8DEFF"), np.array([1.0, 0.97, 1.0])
    k = np.clip((hue - 0.6) / 0.15, 0, 1)[..., None]
    col = pink * (1 - k) + blue * k
    col = col * (0.82 + 0.18 * fib[..., None])
    hl = np.clip((n1 - 0.78) / 0.1, 0, 1)[..., None]
    col = col * (1 - hl * 0.6) + white * hl * 0.6
    a = np.clip((n1 * 0.75 + fib * 0.25 - 0.42) / 0.14, 0, 1) * 0.92
    save("sr_floss.png", np.concatenate([col, a[..., None]], -1))
tex_ribbon(); tex_caramel(); tex_rainbow(); tex_cotton(); tex_floss()
print(sorted(os.listdir(OUT)))
