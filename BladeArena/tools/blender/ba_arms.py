# First-person arms: cage -> subdiv -> rig. Right arm built in "arm space":
# wrist at origin, fingers +Y, back of hand +Z, thumb on -X. Left = mirror.
import bpy, bmesh, math
from mathutils import Vector, Matrix
exec(open(r"C:\Projects\Roblox\BladeArena\tools\blender\ba_lib.py").read())

XS_K = [-0.0405, -0.0205, -0.0005, 0.0185, 0.0365]   # knuckle row x
XS_M = [-0.0410, -0.0210, -0.0010, 0.0180, 0.0350]
XS_W = [-0.0315, -0.0158, 0.0, 0.0152, 0.0295]
YS_K = [0.086, 0.092, 0.091, 0.087, 0.079]
TOP = {0: [0.0135, 0.0170, 0.0180, 0.0170, 0.0125], 1: [0.009, 0.0135, 0.0145, 0.0125, 0.008], 2: [0.0085, 0.0125, 0.013, 0.0115, 0.008]}
BOT = {0: [-0.0155, -0.0185, -0.019, -0.018, -0.0145], 1: [-0.018, -0.0165, -0.0155, -0.0145, -0.0125], 2: [-0.0115, -0.012, -0.012, -0.0115, -0.0105]}

FINGERS = {  # name: (column, spread deg, (L1,L2,L3), half width, rest curl deg (mcp,pip,dip))
    "Index": (0, -5.0, (0.044, 0.026, 0.021), 0.0094, (6, 10, 6)),
    "Middle": (1, -0.5, (0.048, 0.029, 0.023), 0.0097, (7, 11, 7)),
    "Ring": (2, 4.5, (0.045, 0.027, 0.022), 0.0091, (8, 12, 7)),
    "Pinky": (3, 10.0, (0.035, 0.021, 0.019), 0.0080, (10, 13, 8)),
}
THUMB = dict(dir=(-0.78, 0.50, -0.38), twist=-55.0, L=(0.036, 0.031, 0.027), w=(0.0145, 0.0112, 0.0098), curl=(8, 12))

def frame_rot(S, U, D, axis, ang):
    R = Matrix.Rotation(math.radians(ang), 3, axis)
    return (R @ S).normalized(), (R @ U).normalized(), (R @ D).normalized()

def build_hand_cage():
    bm = bmesh.new()
    V = {}
    for j in range(3):
        for i in range(5):
            x = (XS_W, XS_M, XS_K)[j][i]
            y = (0.0, 0.046, YS_K[i])[j]
            V[i, j, 'T'] = bm.verts.new((x, y, TOP[j][i]))
            V[i, j, 'B'] = bm.verts.new((x, y, BOT[j][i]))
    F = lambda vs: bm.faces.new(vs)
    for i in range(4):
        for j in range(2):
            F((V[i, j, 'T'], V[i + 1, j, 'T'], V[i + 1, j + 1, 'T'], V[i, j + 1, 'T']))
            F((V[i, j, 'B'], V[i, j + 1, 'B'], V[i + 1, j + 1, 'B'], V[i + 1, j, 'B']))
    F((V[0, 1, 'T'], V[0, 2, 'T'], V[0, 2, 'B'], V[0, 1, 'B']))
    for j in range(2):
        F((V[4, j, 'T'], V[4, j, 'B'], V[4, j + 1, 'B'], V[4, j + 1, 'T']))
    bones = {}
    def bridge(r0, r1):
        n = len(r0)
        for k in range(n):
            F((r0[k], r0[(k + 1) % n], r1[(k + 1) % n], r1[k]))
    def mk_ring(C, S, U, w, h):
        return [bm.verts.new(C - S * w + U * h), bm.verts.new(C + S * w + U * h),
                bm.verts.new(C + S * w - U * h), bm.verts.new(C - S * w - U * h)]
    nails = []
    # fingers
    for name, (c, spread, Ls, w0, curl) in FINGERS.items():
        r0 = [V[c, 2, 'T'], V[c + 1, 2, 'T'], V[c + 1, 2, 'B'], V[c, 2, 'B']]
        C0 = sum((v.co for v in r0), Vector()) / 4
        C0.z = (C0.z * 0.5 + (-0.001) * 0.5)
        Rz = Matrix.Rotation(math.radians(-spread), 3, 'Z')
        S, U, D = Rz @ Vector((1, 0, 0)), Vector((0, 0, 1)), Rz @ Vector((0, 1, 0))
        joints = []; frames = []
        P = C0.copy()
        for k in range(3):
            S, U, D = frame_rot(S, U, D, S, -curl[k])
            joints.append(P.copy()); frames.append((S.copy(), U.copy(), D.copy()))
            P = P + D * Ls[k]
        joints.append(P.copy())
        bones[name] = (joints, frames)
        k_s = 1.18  # subdiv shrink compensation
        stations = [(0, 0.16, 1.10, 0.96), (0, 0.55, 0.97, 0.90), (1, 0.0, 1.0, 0.92), (1, 0.5, 0.91, 0.84),
                    (2, 0.0, 0.88, 0.82), (2, 0.48, 0.84, 0.74), (2, 0.86, 0.78, 0.66), (2, 1.0, 0.50, 0.42)]
        prev = r0; rings = []
        for seg, fr, ws, hs in stations:
            Pj = joints[seg] + frames[seg][2] * (Ls[seg] * fr)
            Sx, Ux, Dx = frames[seg]
            if fr == 0.0 and seg > 0:
                Sp, Up, Dp = frames[seg - 1]; Ux = (Ux + Up).normalized(); Sx = (Sx + Sp).normalized()
            w = w0 * ws * k_s; h = w0 * hs * k_s
            if seg == 2 and fr == 1.0: Pj = Pj - frames[2][2] * 0.0012
            r = mk_ring(Pj, Sx, Ux, w, h)
            bridge(prev, r); rings.append(r); prev = r
        F(tuple(reversed(prev)))
        nails.append((rings[5][0], rings[5][1], rings[6][1], rings[6][0]))
    # thumb
    r0 = [V[0, 0, 'T'], V[0, 1, 'T'], V[0, 1, 'B'], V[0, 0, 'B']]
    C0 = sum((v.co for v in r0), Vector()) / 4
    D0 = Vector(THUMB['dir']).normalized()
    q = Vector((-1, 0, 0)).rotation_difference(D0).to_matrix()
    S, U, D = (q @ Vector((0, 1, 0))).normalized(), (q @ Vector((0, 0, 1))).normalized(), D0
    S, U, D = frame_rot(S, U, D, D, THUMB['twist'])
    root = C0 + Vector((0.012, -0.004, 0.0))
    joints = [root.copy()]; frames = [(S.copy(), U.copy(), D.copy())]
    P = root + D * THUMB['L'][0]; joints.append(P.copy())
    for k, cang in enumerate(THUMB['curl']):
        S, U, D = frame_rot(S, U, D, S, -cang); frames.append((S.copy(), U.copy(), D.copy()))
        P = P + D * THUMB['L'][k + 1]; joints.append(P.copy())
    bones['Thumb'] = (joints, frames)
    st = [(0, 0.55, 0.0150, 0.0128), (1, 0.0, 0.0124, 0.0108), (1, 0.5, 0.0112, 0.0098), (2, 0.0, 0.0108, 0.0092),
          (2, 0.48, 0.0102, 0.0085), (2, 0.86, 0.0094, 0.0076), (2, 1.0, 0.0056, 0.0046)]
    prev = r0; rings = []
    for seg, fr, w, h in st:
        Sx, Ux, Dx = frames[seg]
        Pj = joints[seg] + Dx * (THUMB['L'][seg] * fr)
        if seg == 2 and fr == 1.0: Pj = Pj - Dx * 0.0012
        r = mk_ring(Pj, Sx, Ux, w * 1.1, h * 1.1); bridge(prev, r); rings.append(r); prev = r
    F(tuple(reversed(prev)))
    nails.append((rings[4][0], rings[4][1], rings[5][1], rings[5][0]))
    # forearm
    loop = [V[i, 0, 'T'] for i in range(5)] + [V[i, 0, 'B'] for i in (4, 3, 2, 1, 0)]
    prev = loop
    for y, sx, sz in ((-0.022, 1.06, 1.06), (-0.058, 1.16, 1.22), (-0.100, 1.30, 1.42), (-0.150, 1.42, 1.58)):
        r = []
        for v in loop:
            x, z = v.co.x * sx, v.co.z * sz
            a = math.atan2(z, x); rx = 0.5 * (XS_W[4] - XS_W[0]) * sx; rz = 0.5 * (TOP[0][2] - BOT[0][2]) * sz
            ex, ez = rx * math.cos(a), rz * math.sin(a) + 0.0
            r.append(bm.verts.new((0.5 * x + 0.5 * ex, y, 0.5 * z + 0.5 * ez)))
        bridge(prev, r); prev = r
    # nails: inset
    for nv in nails:
        f = bm.faces.get(nv) or bm.faces.get(tuple(reversed(nv)))
        if f:
            res = bmesh.ops.inset_individual(bm, faces=[f], thickness=0.0016, depth=-0.0003)
    bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
    me = bpy.data.meshes.new("HandCage"); bm.to_mesh(me); bm.free()
    return me, bones

def build_sleeve(name, c=None):
    """Sleeve tube around forearm (arm space) ending with cuff at y=-0.03."""
    n = 16
    def fore(y):  # forearm half sizes at y (approx, after subdiv)
        t = min(1.0, max(0.0, -y / 0.15))
        return 0.0305 * (1 + 0.40 * t), 0.0175 * (1 + 0.55 * t)
    stations = [-0.30, -0.24, -0.18, -0.13, -0.09, -0.060, -0.052, -0.040, -0.030, -0.024]
    bm = bmesh.new(); rings = []
    import random; rnd = random.Random(7)
    for k, y in enumerate(stations):
        rx, rz = fore(max(y, -0.15))
        off = 0.0075
        if y >= -0.060: off = 0.0095 + (0.0012 if y in (-0.052, -0.040) else 0.0)  # cuff band
        if y == -0.024: off = 0.0055   # cuff lip turns in
        ring_v = []
        for i in range(n):
            a = 2 * math.pi * i / n
            fold = 0.0 if y >= -0.06 else 0.0022 * math.sin(3 * a + k * 1.7) * (0.6 + 0.4 * rnd.random())
            rib = 0.0007 * math.cos(n / 2 * a) if -0.058 < y < -0.026 else 0.0
            ring_v.append(bm.verts.new(((rx + off + fold + rib) * math.cos(a), y + 0.010, (rz + off + fold * 0.7 + rib) * math.sin(a) - 0.001)))
        rings.append(ring_v)
    # inner lip
    rx, rz = fore(-0.03); inner = []
    for i in range(n):
        a = 2 * math.pi * i / n
        inner.append(bm.verts.new(((rx + 0.0035) * math.cos(a), -0.024, (rz + 0.0035) * math.sin(a) - 0.001)))
    rings.append(inner)
    for r0, r1 in zip(rings[:-1], rings[1:]):
        for i in range(n):
            j = (i + 1) % n; bm.faces.new((r0[i], r0[j], r1[j], r1[i]))
    bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
    me = bpy.data.meshes.new(name); bm.to_mesh(me); bm.free()
    ob = new_obj(name, me, c)
    for p in ob.data.polygons: p.use_smooth = True
    return ob

# ---------------- assembly + rig ----------------
ARM_PLACE = {  # wrist position, forearm direction, back-of-hand hint (camera space, right-arm convention)
    'R': ((0.108, 0.262, -0.120), (-0.10, 1.0, 0.20), (0.85, 0.0, 0.55)),
    'L': ((0.130, 0.242, -0.131), (-0.18, 1.0, 0.16), (0.85, 0.0, 0.45)),
}

def arm_matrix(side):
    """arm space -> camera space (camera at origin looking +Y, up +Z). Left arm is mirrored."""
    T, F, Zb = (Vector(v) for v in ARM_PLACE[side])
    F = F.normalized()
    Zb = (Zb - F * Zb.dot(F)).normalized()
    X = F.cross(Zb).normalized()
    R = Matrix((X, F, Zb)).transposed()
    M = Matrix.Translation(T) @ R.to_4x4()
    if side == 'L':
        M = Matrix.Scale(-1, 4, (1, 0, 0)) @ M
    return M

SOCKET_LOCAL = dict(pos=(-0.003, 0.070, -0.024))

def build_arm(side, arm, c, skin_mat, sleeve_mat):
    P = side + "_"
    M = arm_matrix(side)
    mirror = side == 'L'
    me, bones = build_hand_cage()
    h = new_obj(f"{P}Arm_Skin", me, c)
    for p in h.data.polygons: p.use_smooth = True
    m = h.modifiers.new("S", 'SUBSURF'); m.levels = 1; m.render_levels = 1
    apply_mods(h)
    bm = bmesh.new(); bm.from_mesh(h.data)
    bmesh.ops.delete(bm, geom=[v for v in bm.verts if v.co.y < -0.105], context='VERTS')
    bm.to_mesh(h.data); bm.free()
    s = build_sleeve(f"{P}Arm_Sleeve", c)
    for o in (h, s):
        o.data.transform(M)
        if mirror: o.data.flip_normals()
        o.data.materials.clear(); o.data.materials.append(skin_mat if o is h else sleeve_mat)
    # bones
    eb = arm.data.edit_bones
    def B(name, head, tail, up, parent, deform=True):
        b = eb.new(P + name); b.head = M @ Vector(head); b.tail = M @ Vector(tail)
        upw = (M.to_3x3() @ Vector(up)).normalized()
        b.align_roll(upw); b.parent = parent; b.use_deform = deform
        return b
    root = eb.get("Root")
    fa = B("Forearm", (0, -0.23, 0), (0, 0, 0), (0, 0, 1), root)
    hand = B("Hand", (0, 0, 0), (0, 0.062, 0.001), (0, 0, 1), fa)
    hand.use_connect = False
    for name, (joints, frames) in bones.items():
        par = hand
        for k in range(3):
            b = B(f"{name}{k+1}", joints[k], joints[k + 1], frames[k][1], par)
            if k > 0: b.use_connect = True
            par = b
    sp = Vector(SOCKET_LOCAL['pos'])
    sk = B("KnifeSocket", sp, sp + Vector((-0.03, 0, 0)), (0, 1, 0), hand, deform=False)
    return h, s

def build_arms():
    c = coll("FP_Arms")
    for o in list(c.objects): bpy.data.objects.remove(o, do_unlink=True)
    skin = paint_mat("Paint_Arm_Skin", dark=(0.62, 0.60, 0.60), light=(1.0, 0.99, 0.98), edge=(1.0, 1.0, 1.0),
                     cav=(0.42, 0.40, 0.40), metal=0.0, rough=0.62, edge_gain=0.0, ygrad=None, ao_d=0.012)
    slv = paint_mat("Paint_Arm_Sleeve", dark=(0.60, 0.60, 0.62), light=(1.0, 1.0, 1.0), edge=(1.0, 1.0, 1.0),
                    cav=(0.38, 0.38, 0.40), metal=0.0, rough=0.8, edge_gain=0.0, ygrad=None, ao_d=0.015)
    ad = bpy.data.armatures.new("FP_Arms_Rig"); arm = new_obj("FP_Arms_Rig", ad, c)
    ad.display_type = 'STICK'
    bpy.context.view_layer.objects.active = arm
    for o in bpy.context.view_layer.objects: o.select_set(False)
    arm.select_set(True)
    bpy.ops.object.mode_set(mode='EDIT')
    r = ad.edit_bones.new("Root"); r.head = (0, 0, 0); r.tail = (0, 0.05, 0); r.use_deform = False
    meshes = []
    for side in ('R', 'L'):
        meshes += list(build_arm(side, arm, c, skin, slv))
    bpy.ops.object.mode_set(mode='OBJECT')
    # skin: automatic weights per mesh
    for o in meshes:
        for x in bpy.context.view_layer.objects: x.select_set(False)
        o.select_set(True); arm.select_set(True); bpy.context.view_layer.objects.active = arm
        bpy.ops.object.parent_set(type='ARMATURE_AUTO')
    return arm, meshes
