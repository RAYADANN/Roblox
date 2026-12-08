import numpy as np, os
from PIL import Image, ImageFilter
T = "/mnt/user-data/outputs/vfx_v4/EnergyWave/textures"
SP = "."
CYAN = np.array([70, 205, 255]) / 255; DEEP = np.array([25, 80, 210]) / 255
VIOL = np.array([175, 95, 255]) / 255; WHITE = np.ones(3); CORE = np.array([230, 252, 255]) / 255
_tc = {}
def tex(name, cell=None):
    k = (name, cell)
    if k not in _tc:
        im = np.array(Image.open(os.path.join(T, name)).convert("RGBA")).astype(np.float32) / 255
        if cell is not None:
            gy, gx = divmod(cell, 4); h = im.shape[0] // 4; w = im.shape[1] // 4
            im = im[gy * h:(gy + 1) * h, gx * w:(gx + 1) * w]
        _tc[k] = im
    return _tc[k]

class Cam:
    def __init__(s, pos, target, W, H, fovy=70):
        s.p = np.array(pos, float); f = np.array(target, float) - s.p; f /= np.linalg.norm(f)
        r = np.cross(f, [0, 1, 0]); r /= np.linalg.norm(r); u = np.cross(r, f)
        s.f, s.r, s.u, s.W, s.H = f, r, u, W, H
        s.fl = (H / 2) / np.tan(np.radians(fovy / 2))
    def proj(s, P):
        d = P - s.p
        z = d @ s.f; x = d @ s.r; y = d @ s.u
        return np.stack([s.W / 2 + s.fl * x / z, s.H / 2 - s.fl * y / z, z], -1)

class Canvas:
    def __init__(s, cam):
        s.cam = cam; s.hdr = np.zeros((cam.H, cam.W, 3), np.float32)
    def tri(s, P, UV, texim, tint, k=1.0, opaque=None, wrap=True):
        q = s.cam.proj(P)
        if (q[:, 2] < 0.2).any(): return
        x0, y0 = np.floor(q[:, :2].min(0)).astype(int); x1, y1 = np.ceil(q[:, :2].max(0)).astype(int)
        x0 = max(x0, 0); y0 = max(y0, 0); x1 = min(x1, s.cam.W - 1); y1 = min(y1, s.cam.H - 1)
        if x1 < x0 or y1 < y0: return
        ys, xs = np.mgrid[y0:y1 + 1, x0:x1 + 1] + 0.5
        (ax, ay), (bx, by), (cx, cy) = q[0, :2], q[1, :2], q[2, :2]
        den = (by - cy) * (ax - cx) + (cx - bx) * (ay - cy)
        if abs(den) < 1e-6: return
        w0 = ((by - cy) * (xs - cx) + (cx - bx) * (ys - cy)) / den
        w1 = ((cy - ay) * (xs - cx) + (ax - cx) * (ys - cy)) / den
        w2 = 1 - w0 - w1
        m = (w0 >= 0) & (w1 >= 0) & (w2 >= 0)
        if not m.any(): return
        iz = 1 / q[:, 2]
        pw = w0 * iz[0] + w1 * iz[1] + w2 * iz[2]
        reg = s.hdr[y0:y1 + 1, x0:x1 + 1]
        if opaque is not None:
            reg[m] = opaque; return
        uv = (w0[..., None] * UV[0] * iz[0] + w1[..., None] * UV[1] * iz[1] + w2[..., None] * UV[2] * iz[2]) / pw[..., None]
        h, w = texim.shape[:2]
        u = uv[..., 0]; v = uv[..., 1]
        if wrap: u = u % 1; v = np.clip(v, 0, 0.9999)
        else: u = np.clip(u, 0, 0.9999); v = np.clip(v, 0, 0.9999)
        px = texim[(v * h).astype(int), (u * w).astype(int)]
        reg[m] += (px[..., :3] * px[..., 3:] * tint * k)[m]
    def quad(s, c, a, b, texim, tint, k=1.0, uvs=((0, 0), (1, 0), (1, 1), (0, 1)), wrap=False):
        P = np.array([c - a - b, c + a - b, c + a + b, c - a + b]); U = np.array(uvs, float)
        # image v goes down: map v=0 at +b side
        U = U.copy(); U[:, 1] = 1 - U[:, 1]
        s.tri(P[[0, 1, 2]], U[[0, 1, 2]], texim, tint, k, wrap=wrap)
        s.tri(P[[0, 2, 3]], U[[0, 2, 3]], texim, tint, k, wrap=wrap)
    def sprite(s, c, size, texim, tint, k=1.0, rot=0.0):
        r = s.cam.r * np.cos(rot) + s.cam.u * np.sin(rot); u = -s.cam.r * np.sin(rot) + s.cam.u * np.cos(rot)
        s.quad(np.array(c, float), r * size / 2, u * size / 2, texim, tint, k)
    def streak(s, p, d, length, width, texim, tint, k=1.0):
        p = np.array(p, float); d = np.array(d, float); d /= np.linalg.norm(d)
        side = np.cross(d, s.cam.p - p); side /= np.linalg.norm(side)
        # head at texture top (v=1 after flip) -> head at p
        s.quad(p - d * length / 2, side * width / 2, d * length / 2, texim, tint, k)
    def mesh(s, V, F, UV, M, tint, k=1.0, texim=None):
        V2 = V @ M[:3, :3].T + M[:3, 3]
        UV2 = UV.copy(); UV2[:, 1] = 1 - UV2[:, 1]
        for f in F: s.tri(V2[list(f)], UV2[list(f)], texim, tint, k, wrap=True)
    def box(s, lo, hi, col, light):
        lo = np.array(lo, float); hi = np.array(hi, float)
        c = [np.array([x, y, z]) for x in (lo[0], hi[0]) for y in (lo[1], hi[1]) for z in (lo[2], hi[2])]
        faces = {"top": ([2, 3, 7, 6], 1.0), "back": ([1, 3, 7, 5], 0.55), "left": ([0, 1, 3, 2], 0.4), "right": ([4, 5, 7, 6], 0.4)}
        for nm, (ids, sh) in faces.items():
            P = np.array([c[i] for i in ids]); colr = col * sh + light * (1.0 if nm == "top" else 0.25)
            s.tri(P[[0, 1, 2]], None, None, None, opaque=colr); s.tri(P[[0, 2, 3]], None, None, None, opaque=colr)

def rotz(a):
    c, s_ = np.cos(a), np.sin(a); M = np.eye(4); M[:2, :2] = [[c, -s_], [s_, c]]; return M
def trans(t):
    M = np.eye(4); M[:3, 3] = t; return M

def background(cv, glow_len, glow_k, lane_k=0.0):
    cam = cv.cam; H, W = cam.H, cam.W
    ys, xs = np.mgrid[0:H, 0:W] + 0.5
    dirs = (cam.f[None, None] * cam.fl + cam.r[None, None] * (xs - W / 2)[..., None] - cam.u[None, None] * (ys - H / 2)[..., None])
    dirs /= np.linalg.norm(dirs, axis=-1, keepdims=True)
    sky = (np.array([0.02, 0.03, 0.08]) + np.clip(1 - dirs[..., 1] * 3, 0, 1)[..., None] * np.array([0.03, 0.06, 0.14]))
    rng = np.random.default_rng(3)
    stars = (rng.random((H, W)) > 0.9993) * rng.uniform(0.3, 1, (H, W))
    sky += stars[..., None] * 0.7
    t = -cam.p[1] / np.minimum(dirs[..., 1], -1e-4)
    gx = cam.p[0] + dirs[..., 0] * t; gz = cam.p[2] + dirs[..., 2] * t
    ground = dirs[..., 1] < 0
    asphalt = np.array([0.045, 0.05, 0.065]) * (0.8 + 0.4 * rng.random((H, W)))[..., None]
    lane = (np.abs(np.abs(gx) - 7.5) < 0.18).astype(float) * 0.25
    dash = ((np.abs(gx) < 0.12) & ((gz % 6) < 3)).astype(float) * 0.18
    fade = np.exp(-np.maximum(t - 10, 0) / 90)[..., None]
    gcol = (asphalt + (lane + dash)[..., None] * np.array([0.6, 0.65, 0.75])) * fade
    zz = np.clip(-(gz + 3.6), 0, None)
    beamglow = np.exp(-(gx / 4.0) ** 2) * (zz > 0) * np.exp(-zz / glow_len) * np.clip(zz / 1.5, 0, 1)
    gcol += glow_k * beamglow[..., None] * CYAN
    edge = (np.abs(np.abs(gx) - 3.0) < 0.12) * (zz > 0) * np.exp(-zz / 80) + 0.25 * (np.abs(gx) < 3.0) * (zz > 0) * np.exp(-zz / 80)
    gcol += lane_k * edge[..., None] * CYAN
    cv.hdr[:] = np.where(ground[..., None], gcol, sky)

def kart(cv, rim):
    dark = np.array([0.10, 0.11, 0.15]); red = np.array([0.55, 0.12, 0.14])
    for xs in (-2.2, 1.5):
        cv.box((xs, 0, -3.0), (xs + 0.7, 1.1, -1.8), np.array([0.03, 0.03, 0.04]), rim * 0.2)
        cv.box((xs, 0, 1.6), (xs + 0.7, 1.2, 2.9), np.array([0.03, 0.03, 0.04]), rim * 0.15)
    cv.box((-1.6, 0.35, -3.25), (1.6, 1.0, 3.25), red, rim * 0.35)
    cv.box((-0.9, 1.0, 0.2), (0.9, 1.9, 1.8), dark, rim * 0.3)
    cv.box((-1.8, 1.0, 2.6), (1.8, 1.25, 3.3), dark, rim * 0.25)

def tonemap(hdr, bloom=0.55):
    b = np.clip(hdr - 0.6, 0, None)
    img8 = Image.fromarray(np.clip(b / 4 * 255, 0, 255).astype(np.uint8))
    bl = sum(np.array(img8.filter(ImageFilter.GaussianBlur(rad))).astype(np.float32) / 255 * 4 for rad in (6, 18, 45)) / 3
    x = hdr + bloom * bl
    out = 1 - np.exp(-1.25 * x)
    return Image.fromarray((np.clip(out, 0, 1) ** (1 / 1.1) * 255).astype(np.uint8))

meshes = np.load(os.path.join(SP, "meshes.npy"), allow_pickle=True)
(SV, SF, SUV), (CV_, CF, CUV) = meshes
MUZ = np.array([0, 1.4, -3.7])
W, H = 1280, 720
cam = Cam((0, 4.0, 9.5), (0, 1.2, -14), W, H, 70)
rng = np.random.default_rng(5)

def frame_beam(cam=cam):
    cv = Canvas(cam); background(cv, 55, 1.3)
    end = 70
    # beam: 3 ribbons at 0/60/120 deg around axis (FaceCamera off) + 1 thin white core
    for i, a in enumerate((0, np.pi / 3, 2 * np.pi / 3)):
        side = np.array([np.cos(a), np.sin(a), 0]) * 3.0
        c = MUZ + np.array([0, 0, -end / 2])
        cv.quad(c, side, np.array([0, 0, -end / 2]), tex("T_Beam_Body.png"), np.ones(3), 0.55,
                uvs=((0, 0), (0, 1), (end / 12, 1), (end / 12, 0)), wrap=True)
        cv.quad(c, side * 0.8, np.array([0, 0, -end / 2]), tex("T_Beam_Streaks.png"), CORE, 0.5,
                uvs=((0.3, 0), (0.3, 1), (0.3 + end / 7, 1), (0.3 + end / 7, 0)), wrap=True)
    # spiral ribbons (two strands, cyan + violet)
    for k, (rot, col) in enumerate(((0.4, CYAN * 0.8 + WHITE * 0.2), (0.4 + np.pi, VIOL * 0.7 + WHITE * 0.3))):
        M = trans(MUZ) @ rotz(rot); M[:3, 2] *= 1.6
        cv.mesh(SV, SF, SUV, M, col, 0.9, tex("T_Ribbon_Swirl.png"))
    # muzzle cone flash
    cv.mesh(CV_, CF, CUV, trans(MUZ + np.array([0, 0, 0.2])) @ rotz(0.3), CYAN * 0.6 + WHITE * 0.4, 1.0, tex("T_MuzzleCone.png"))
    # magic circle still open, expanding & fading
    cv.quad(MUZ + np.array([0, 0.2, -0.8]), np.array([4.6, 0, 0]), np.array([0, 4.6, 0]), tex("T_MagicCircle_Compass.png"), np.ones(3), 0.75)
    cv.quad(MUZ + np.array([0, 0.2, -0.9]), np.array([0, 6.2, 0]), np.array([-6.2, 0, 0]), tex("T_Ring_ArcSweep.png"), VIOL * 0.6 + WHITE * 0.4, 0.8)
    # pulse rings racing along the beam
    for z, s_ in ((-14, 4.2), (-27, 4.6), (-44, 5.0)):
        cv.quad(MUZ + np.array([0, 0, z]), np.array([s_, 0, 0]), np.array([0, s_, 0]), tex("T_Ring_Thin.png"), CYAN * 0.7 + WHITE * 0.3, 0.9)
    # sparks streaming forward along the beam rim + star sparkles
    for i in range(34):
        a = rng.uniform(0, 2 * np.pi); rr = rng.uniform(2.6, 4.2); z = -rng.uniform(1, 40)
        p = MUZ + np.array([rr * np.cos(a), rr * np.sin(a) * 0.8, z])
        cv.streak(p, (0.15 * np.cos(a), 0.15 * np.sin(a), -1), rng.uniform(1.2, 3.0), 0.35, tex("T_Spark_Streak.png"), CORE, 1.0)
    for i in range(7):
        a = rng.uniform(0, 2 * np.pi); z = -rng.uniform(2, 30)
        p = MUZ + np.array([3.4 * np.cos(a), 3.4 * np.sin(a), z])
        cv.sprite(p, rng.uniform(1.5, 3.2), tex("T_StarFlare.png"), WHITE, 1.2, rot=rng.uniform(-0.2, 0.2))
    cv.sprite(MUZ + np.array([0, 0, -0.5]), 7.5, tex("T_StarFlare.png"), CORE, 1.6, rot=0.1)
    kart(cv, CYAN * 0.55)
    return tonemap(cv.hdr)

def frame_charge():
    cv = Canvas(cam); background(cv, 5, 0.35, lane_k=0.6)
    cv.quad(MUZ + np.array([0, 0.2, -0.7]), np.array([3.9, 0, 0]) @ rotz(0.25)[:3, :3].T, np.array([0, 3.9, 0]) @ rotz(0.25)[:3, :3].T,
            tex("T_MagicCircle_Compass.png"), np.ones(3), 0.95)
    cv.quad(MUZ + np.array([0, 0.2, -0.75]), np.array([5.6, 0, 0]), np.array([0, 5.6, 0]), tex("T_Ring_ArcSweep.png"), CYAN * 0.5 + WHITE * 0.5, 0.9)
    cv.quad(MUZ + np.array([0, 0.2, -0.6]), np.array([2.2, 0, 0]), np.array([0, 2.2, 0]), tex("T_Ring_Thin.png"), VIOL * 0.5 + WHITE * 0.5, 0.9)
    c = MUZ + np.array([0, 0.2, -0.65])
    cv.sprite(c, 3.4, tex("T_EnergyBurst_4x4.png", 3), CYAN * 0.6 + WHITE * 0.4, 1.3)
    cv.sprite(c, 3.0, tex("T_Crackle_4x4.png", 5), CYAN * 0.5 + WHITE * 0.5, 1.4)
    cv.sprite(c, 3.0, tex("T_StarFlare.png"), CORE, 1.4, rot=0.2)
    # sparks pulled into the centre
    for i in range(30):
        a = rng.uniform(0, 2 * np.pi); rr = rng.uniform(2.5, 6.0)
        p = c + np.array([rr * np.cos(a), rr * np.sin(a), rng.uniform(-0.5, 0.5)])
        d = c - p
        cv.streak(p, d, rng.uniform(0.8, 1.8), 0.3, tex("T_Spark_Streak.png"), CORE if i % 3 else VIOL * 0.6 + WHITE * 0.4, 1.0)
    kart(cv, CYAN * 0.3)
    return tonemap(cv.hdr)

def mesh_preview(which):
    c2 = Cam((14, 6, -14) if which == "spiral" else (5.5, 3.0, 3.0), (0, 0, -24) if which == "spiral" else (0, 0, -2.8), 640, 400, 55)
    cv = Canvas(c2); cv.hdr[:] = np.array([0.03, 0.035, 0.06])
    if which == "spiral":
        cv.mesh(SV, SF, SUV, rotz(0), CYAN * 0.7 + WHITE * 0.3, 1.0, tex("T_Ribbon_Swirl.png"))
        cv.mesh(SV, SF, SUV, rotz(np.pi), VIOL * 0.7 + WHITE * 0.3, 1.0, tex("T_Ribbon_Swirl.png"))
    else:
        cv.mesh(CV_, CF, CUV, np.eye(4), CYAN * 0.6 + WHITE * 0.4, 1.2, tex("T_MuzzleCone.png"))
    return tonemap(cv.hdr, 0.4)

out = os.path.join(SP, "r"); os.makedirs(out, exist_ok=True)
frame_beam().save(os.path.join(out, "mock_beam.png"))
rng = np.random.default_rng(5)
frame_beam(Cam((-16, 7, 2), (2, 1, -18), W, H, 60)).save(os.path.join(out, "mock_beam_side.png"))
frame_charge().save(os.path.join(out, "mock_charge.png"))
mesh_preview("spiral").save(os.path.join(out, "mesh_spiral.png"))
mesh_preview("cone").save(os.path.join(out, "mesh_cone.png"))
print("done")
