# Sugar Rush mesh-VFX round 2 (BladeArena): new hull shapes in BODY-SPACE STUDS (Blender X,Y,Z = Body X,Y,Z; Z pommel->tip).
# Body: X width 0.838, Y thick 0.289, Z -1.905..1.905; lollipop guard disc centre z=-0.065, R 0.45 (X-Z plane).
import bpy, math, os, json
import numpy as np
OUT = os.path.join(os.path.dirname(os.path.abspath(__file__)), "out"); os.makedirs(OUT, exist_ok=True)
INFO = {}
def reset(): bpy.ops.wm.read_factory_settings(use_empty=True)
def mk(name, V, F, UV):
    me = bpy.data.meshes.new(name); me.from_pydata(V, [], F); me.update()
    uvl = me.uv_layers.new(name="UVMap")
    for poly in me.polygons:
        for li, vi in zip(poly.loop_indices, poly.vertices): uvl.data[li].uv = UV[vi]
    for p in me.polygons: p.use_smooth = True
    ob = bpy.data.objects.new(name, me); bpy.context.scene.collection.objects.link(ob)
    a = np.array(V); lo, hi = a.min(0), a.max(0)
    INFO[name] = {"cen": ((lo + hi) / 2).round(4).tolist(), "box": (hi - lo).round(4).tolist(), "tris": len(F) * 2}
    return ob
def export(ob, fn):
    for o in bpy.context.scene.objects: o.select_set(o == ob)
    bpy.context.view_layer.objects.active = ob
    bpy.ops.export_scene.fbx(filepath=os.path.join(OUT, fn), use_selection=True, axis_forward='-Z', axis_up='Y',
        apply_unit_scale=True, global_scale=1.0, mesh_smooth_type='FACE', add_leaf_bones=False, bake_anim=False, path_mode='STRIP')
def lathe(name, rx, ry, z0, z1, NU=40, NV=70, cx=lambda z: 0.0):
    V, UV, F = [], [], []
    for i in range(NU):
        u = i / (NU - 1); a = u * 2 * math.pi
        for j in range(NV):
            t = j / (NV - 1); z = z0 + (z1 - z0) * t
            V.append((cx(z) + rx(z, a) * math.cos(a), ry(z, a) * math.sin(a), z)); UV.append((u, t))
    for i in range(NU - 1):
        for j in range(NV - 1):
            a0 = i * NV + j; b0 = a0 + NV; F.append((a0, a0 + 1, b0 + 1, b0))
    return mk(name, V, F, UV)
def cap(t, p=0.35): return max(0.0, math.sin(math.pi * min(max(t, 0), 1))) ** p

# 1) COCOON: smooth glass hull hugging the knife silhouette (handle thin, round over the lollipop, tapering blade)
def hw(z):  # silhouette half-width (X) of the knife, studs
    lol = 0.5 * math.exp(-((z + 0.065) / 0.33) ** 2)
    if z > 0.3: base = 0.19 * max(0.0, (1.93 - z) / 1.63) ** 0.85 + 0.03
    else: base = 0.16
    return max(lol, base)
def cocoon():
    z0, z1 = -2.0, 2.02
    rx = lambda z, a: (hw(z) + 0.085) * cap((z - z0) / (z1 - z0), 0.3)
    ry = lambda z, a: (0.55 * hw(z) + 0.1) * cap((z - z0) / (z1 - z0), 0.3)
    return lathe("SR2_Cocoon", rx, ry, z0, z1, 40, 90)

# 2) JELLY DROP: wobbly bubble around the lollipop guard with a drip tail pointing to the tip
def jelly():
    z0, z1 = -0.68, 0.95
    def r(z, a, k):
        t = (z - z0) / (z1 - z0)
        # sphere part (centre -0.065, R .6) + teardrop tail to z1
        if z <= 0.05: base = math.sqrt(max(0.0, 0.62 ** 2 - (z + 0.065) ** 2))
        else: base = 0.6 * (1 - ((z - 0.05) / (z1 - 0.05)) ** 1.3) ** 0.9 * math.sqrt(max(0.0, 1 - ((0.05 + 0.065) / 0.62) ** 2)) + 0.0
        wob = 1 + 0.06 * math.sin(a * 3 + z * 7) + 0.04 * math.sin(a * 5 - z * 11)
        return max(base, 0) * wob * k
    return lathe("SR2_Jelly", lambda z, a: r(z, a, 1.0), lambda z, a: r(z, a, 0.62), z0, z1, 44, 60)

# 3) CANDY TUBE: two hollow tubes coiling around the blade (barber-pole), guard -> tip
def tube():
    V, UV, F = [], [], []
    NU, NV, turns = 160, 10, 1.6
    for k in range(2):
        off = len(V)
        for i in range(NU):
            s = i / (NU - 1); z = 0.28 + s * (1.86 - 0.28)
            a = k * math.pi + s * turns * 2 * math.pi
            Rx = hw(z) + 0.1; Ry = 0.2
            c = np.array([Rx * math.cos(a), Ry * math.sin(a), z])
            c2 = np.array([(hw(z + 0.01) + 0.1) * math.cos(a + 0.06), Ry * math.sin(a + 0.06), z + 0.01])
            T = c2 - c; T /= np.linalg.norm(T)
            N = np.array([math.cos(a), math.sin(a), 0.0]); N -= T * N.dot(T); N /= np.linalg.norm(N)
            B = np.cross(T, N)
            rt = 0.055 * min(1, s / 0.08, (1 - s) / 0.2) ** 0.6 + 0.008
            for j in range(NV):
                th = j / (NV - 1) * 2 * math.pi
                p = c + rt * (math.cos(th) * N + math.sin(th) * B)
                V.append(tuple(p)); UV.append((s, 0.5 * k + 0.5 * j / (NV - 1)))
        for i in range(NU - 1):
            for j in range(NV - 1):
                a0 = off + i * NV + j; b0 = a0 + NV; F.append((a0, b0, b0 + 1, a0 + 1)); F.append((a0, a0 + 1, b0 + 1, b0))
    return mk("SR2_Tube", V, F, UV)

# 4) SUGAR CUBES: rafinade crystals growing from the blade edges + guard; same centres -> inner cores (scale .5)
rng = np.random.default_rng(7)
CUBES = []
for i, (z, side, s) in enumerate([(0.45, 1, 0.24), (0.7, -1, 0.2), (0.92, 1, 0.19), (1.15, -1, 0.16), (1.36, 1, 0.14), (1.56, -1, 0.12), (1.74, 1, 0.1),
                                   (-0.08, 1, 0.26), (-0.2, -1, 0.22)]):
    x = side * (hw(z) * (0.75 if z > 0.3 else 0.85))
    CUBES.append({"c": [x, rng.uniform(-0.03, 0.03), z], "s": s, "rot": rng.uniform(-0.7, 0.7, 3).tolist()})
def rotm(r):
    cx, sx, cy, sy, cz, sz = math.cos(r[0]), math.sin(r[0]), math.cos(r[1]), math.sin(r[1]), math.cos(r[2]), math.sin(r[2])
    Rx = np.array([[1, 0, 0], [0, cx, -sx], [0, sx, cx]]); Ry = np.array([[cy, 0, sy], [0, 1, 0], [-sy, 0, cy]]); Rz = np.array([[cz, -sz, 0], [sz, cz, 0], [0, 0, 1]])
    return Rz @ Ry @ Rx
def cubes(name, k):
    V, UV, F = [], [], []
    corners = [(-1, -1, -1), (1, -1, -1), (1, 1, -1), (-1, 1, -1), (-1, -1, 1), (1, -1, 1), (1, 1, 1), (-1, 1, 1)]
    faces = [(0, 3, 2, 1), (4, 5, 6, 7), (0, 1, 5, 4), (2, 3, 7, 6), (1, 2, 6, 5), (0, 4, 7, 3)]
    for cb in CUBES:
        R = rotm(cb["rot"]); h = cb["s"] * 0.5 * k
        for f in faces:  # flat-shaded: own verts per face
            o = len(V)
            for vi, uv in zip(f, [(0, 0), (1, 0), (1, 1), (0, 1)]):
                p = np.array(cb["c"]) + R @ (np.array(corners[vi]) * h * np.array([1, 0.92, 1.05]))
                V.append(tuple(p)); UV.append(uv)
            F.append((o, o + 1, o + 2, o + 3))
    ob = mk(name, V, F, UV)
    for p in ob.data.polygons: p.use_smooth = False
    return ob

# 5) RAINBOW WAVE: crescent glass sail from the guard sweeping along the blade spine (+X side), slight out-of-plane curl
def wave():
    V, UV, F = [], [], []
    NU, NV = 90, 8
    for i in range(NU):
        s = i / (NU - 1)
        z = -0.25 + s * 2.2
        inner = hw(min(z, 1.9)) * 0.9 + 0.02                 # hugs the knife edge
        bulge = 0.62 * math.sin(math.pi * s) ** 0.8          # crescent
        w = bulge * (1 - 0.25 * s)
        for j in range(NV):
            v = j / (NV - 1)
            x = inner + v * w
            y = -0.12 * math.sin(math.pi * v) * math.sin(math.pi * s) - 0.05 * v
            zz = z - 0.18 * v * math.sin(math.pi * s)          # trailing edge sweeps back (wave shape)
            V.append((x, y, zz)); UV.append((s, v))
    for i in range(NU - 1):
        for j in range(NV - 1):
            a0 = i * NV + j; b0 = a0 + NV; F.append((a0, a0 + 1, b0 + 1, b0)); F.append((a0, b0, b0 + 1, a0 + 1))
    return mk("SR2_Wave", V, F, UV)

for fn, f in (("sr2_cocoon.fbx", cocoon), ("sr2_jelly.fbx", jelly), ("sr2_tube.fbx", tube), ("sr2_cubes.fbx", lambda: cubes("SR2_Cubes", 1.0)),
              ("sr2_cubecore.fbx", lambda: cubes("SR2_CubeCore", 0.5)), ("sr2_wave.fbx", wave)):
    reset(); export(f(), fn)
json.dump({"mesh": INFO, "cubes": CUBES}, open(os.path.join(OUT, "sr2_info.json"), "w"), indent=1)
print(json.dumps(INFO))
