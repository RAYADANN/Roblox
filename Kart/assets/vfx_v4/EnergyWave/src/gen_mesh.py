import numpy as np, os
OUT = "/mnt/user-data/outputs/vfx_v4/EnergyWave/meshes"
os.makedirs(OUT, exist_ok=True)

def write_obj(name, V, UV, N, F, tex):
    with open(os.path.join(OUT, name + ".mtl"), "w") as f:
        f.write(f"newmtl M_{name}\nKd 1 1 1\nKe 1 1 1\nd 1\nmap_Kd ../textures/{tex}\n")
    with open(os.path.join(OUT, name + ".obj"), "w") as f:
        f.write(f"# {name} - EnergyWave vfx v4. Units = studs. Forward = -Z (Roblox LookVector).\nmtllib {name}.mtl\no {name}\n")
        for v in V: f.write("v %.4f %.4f %.4f\n" % tuple(v))
        for t in UV: f.write("vt %.5f %.5f\n" % tuple(t))
        for n in N: f.write("vn %.4f %.4f %.4f\n" % tuple(n))
        f.write(f"usemtl M_{name}\ns 1\n")
        for tri in F: f.write("f " + " ".join(f"{i+1}/{i+1}/{i+1}" for i in tri) + "\n")
    return len(F)

def grid_faces(nu, nv):
    F = []
    for i in range(nu - 1):
        for j in range(nv - 1):
            a = i * nv + j; b = a + nv
            F += [(a, b, a + 1), (a + 1, b, b + 1)]
    return F

# ---- SM_SpiralRibbon: one helical band along -Z, length 40 studs (beam 0.8 s; scale Z in Roblox to beam length)
L, turns, seg, R0, R1, bw = 40.0, 4.0, 160, 1.4, 3.6, 1.3
V, UV, N = [], [], []
for i in range(seg):
    t = i / (seg - 1)
    ramp = 1 - (1 - min(t / 0.18, 1)) ** 2          # flares out from muzzle radius to full radius
    R = R0 + (R1 - R0) * ramp
    a = 2 * np.pi * turns * t
    w = bw * (0.35 + 0.65 * ramp) * (1 - 0.6 * max(0, (t - 0.85) / 0.15))  # thin at start/end
    c = np.array([R * np.cos(a), R * np.sin(a), -L * t])
    n = np.array([np.cos(a), np.sin(a), 0.0])
    for j, s in enumerate((-0.5, 0.5)):
        V.append(c + np.array([0, 0, s * w]) + n * (s * 0.35))   # slight tilt -> blade-like wind band
        UV.append((t * turns, j))
        N.append(n)
F = grid_faces(seg, 2)
n1 = write_obj("SM_SpiralRibbon", np.array(V), UV, N, F, "T_Ribbon_Swirl.png")
spiral = (np.array(V), F, np.array(UV))

# ---- SM_MuzzleCone: open flared cone, muzzle at origin, opens toward -Z (6 studs long, rim radius 3.2)
ns, nr = 32, 6
V, UV, N = [], [], []
for i in range(ns + 1):           # +1 = UV seam
    a = 2 * np.pi * i / ns
    for j in range(nr):
        v = j / (nr - 1)
        R = 0.45 + 2.75 * v ** 0.65       # trumpet/bell profile
        z = -6.0 * v
        V.append((R * np.cos(a), R * np.sin(a), z))
        UV.append((i / ns, 1 - v))  # OBJ v=1 = image top row = muzzle (bright)
        N.append((np.cos(a), np.sin(a), 0.4))
F = grid_faces(ns + 1, nr)
n2 = write_obj("SM_MuzzleCone", np.array(V), UV, N, F, "T_MuzzleCone.png")
cone = (np.array(V), F, np.array(UV))
np.save("./meshes.npy", np.array([spiral, cone], dtype=object), allow_pickle=True)
print("tris", n1, n2)
