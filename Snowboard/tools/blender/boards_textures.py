# Paint 1024x1024 atlas per board: top graphic | base graphic | swatches.
# Run (python3 + Pillow + numpy):  python3 boards_textures.py <out_dir>
# Graphics are clean vector shapes in board space (studs), supersampled x2.
import sys, os, math
import numpy as np
from PIL import Image, ImageDraw, ImageFont, ImageFilter
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import boards_spec as S

SS = 2
A = S.ATLAS * SS
FONT = None
for f in ("/usr/share/fonts/truetype/google-fonts/Poppins-Bold.ttf", "C:/Windows/Fonts/arialbd.ttf"):
    if os.path.exists(f):
        FONT = f; break


def hexc(h, a=255):
    h = h.lstrip("#"); return (int(h[0:2], 16), int(h[2:4], 16), int(h[4:6], 16), a)


def mix(c1, c2, t):
    a, b = hexc(c1), hexc(c2)
    return tuple(int(a[i] + (b[i] - a[i]) * t) for i in range(3)) + (255,)


class Strip:
    """drawing surface for one strip, coordinates in board space"""
    def __init__(self, x0px, x1px, mirror=False):
        self.w = (x1px - x0px) * SS; self.h = A
        self.im = Image.new("RGBA", (self.w, self.h), (0, 0, 0, 0))
        self.d = ImageDraw.Draw(self.im)
        self.mirror = mirror

    def P(self, x, y):
        if self.mirror: x = -x
        return ((x + S.UX) / (2 * S.UX) * self.w, (S.UY - y) / (2 * S.UY) * self.h)

    def sx(self, d): return d / (2 * S.UX) * self.w
    def sy(self, d): return d / (2 * S.UY) * self.h

    def _blend(self, fill, draw):
        # ImageDraw replaces pixels; translucent fills must be composited
        if len(fill) < 4 or fill[3] >= 255:
            draw(self.d, fill); return
        lay = Image.new("RGBA", self.im.size, (0, 0, 0, 0)); draw(ImageDraw.Draw(lay), fill)
        self.im.alpha_composite(lay)

    def poly(self, pts, fill):
        q = [self.P(*p) for p in pts]
        self._blend(fill, lambda d, f: d.polygon(q, fill=f))

    def line(self, pts, fill, w):
        q = [self.P(*p) for p in pts]; ww = max(1, int(self.sx(w)))
        self._blend(fill, lambda d, f: d.line(q, fill=f, width=ww, joint="curve"))

    def circle(self, x, y, r, fill):
        cx, cy = self.P(x, y); rx, ry = self.sx(r), self.sy(r)
        self._blend(fill, lambda d, f: d.ellipse([cx - rx, cy - ry, cx + rx, cy + ry], fill=f))

    def vgrad(self, stops):
        """vertical gradient over board y: stops [(y, hex)] top->bottom any order"""
        stops = sorted(stops, key=lambda s: -s[0])
        arr = np.zeros((self.h, self.w, 4), np.uint8)
        for j in range(self.h):
            y = S.UY - j / self.h * 2 * S.UY
            if y >= stops[0][0]: c = hexc(stops[0][1])
            elif y <= stops[-1][0]: c = hexc(stops[-1][1])
            else:
                for (ya, ca), (yb, cb) in zip(stops, stops[1:]):
                    if ya >= y >= yb:
                        c = mix(ca, cb, (ya - y) / (ya - yb)); break
            arr[j, :] = c
        self.im.alpha_composite(Image.fromarray(arr, "RGBA"))

    def layer(self):
        return Strip.__new__(Strip)

    def text(self, s, y, size, fill, rot=90, spacing=0.0):
        """text along the board length, centred at board y"""
        f = ImageFont.truetype(FONT, int(self.sy(size)))
        bb = f.getbbox(s)
        tw = bb[2] - bb[0] + int(len(s) * self.sy(spacing)); th = bb[3] - bb[1]
        t = Image.new("RGBA", (tw + 20, th + 20), (0, 0, 0, 0)); td = ImageDraw.Draw(t)
        x = 10 - bb[0]
        for ch in s:
            td.text((x, 10 - bb[1]), ch, font=f, fill=fill)
            x += f.getlength(ch) + self.sy(spacing)
        t = t.rotate(rot, expand=True, resample=Image.BICUBIC)
        # compensate non-uniform strip scale (x px/stud != y px/stud)
        kx = self.sx(1) / self.sy(1)
        t = t.resize((max(1, int(t.width * kx)), t.height), Image.BICUBIC)
        cx, cy = self.P(0, y)
        self.im.alpha_composite(t, (int(cx - t.width / 2), int(cy - t.height / 2)))


def outline_rim(st, b, col, w=0.035, inset=0.05):
    r = S.inset_outline(S.outline(b), inset)
    st.line(r + [r[0]], col, w)


def stars(st, n, col, seed, rmax=0.025, area=(-0.6, 0.6, -2.6, 2.6)):
    rnd = np.random.default_rng(seed)
    for _ in range(n):
        x = rnd.uniform(area[0], area[1]); y = rnd.uniform(area[2], area[3]); r = rnd.uniform(0.008, rmax)
        st.circle(x, y, r, col)


def sparkle(st, x, y, r, col):
    st.poly([(x, y + r), (x + r * 0.22, y + r * 0.22), (x + r, y), (x + r * 0.22, y - r * 0.22),
             (x, y - r), (x - r * 0.22, y - r * 0.22), (x - r, y), (x - r * 0.22, y + r * 0.22)], col)


# ------------------------------------------------------------------ per board graphics
def g_rookie(t, b):
    t.vgrad([(2.7, "#FFFFFF"), (-2.7, "#E9EEF5")])
    for y0 in (1.55, -2.15):  # bold diagonal bands at nose and tail
        t.poly([(-0.9, y0), (0.9, y0 + 0.55), (0.9, y0 + 0.85), (-0.9, y0 + 0.30)], hexc("#2E8CFF"))
        t.poly([(-0.9, y0 - 0.16), (0.9, y0 + 0.39), (0.9, y0 + 0.46), (-0.9, y0 - 0.09)], hexc("#1E2A44"))
    for k in range(3):  # centre chevrons
        y = 0.28 - k * 0.28
        t.line([(-0.30, y - 0.12), (0, y + 0.06), (0.30, y - 0.12)], hexc("#2E8CFF"), 0.08)
    outline_rim(t, b, hexc("#1E2A44"), 0.022, 0.045)


def b_rookie(s, b):
    s.vgrad([(2.7, "#2E8CFF"), (-2.7, "#1C5FD0")])
    s.text("ROOKIE", 0.0, 0.62, hexc("#FFFFFF"), spacing=0.03)
    for y0 in (1.9, -2.3):
        s.poly([(-0.9, y0), (0.9, y0 + 0.3), (0.9, y0 + 0.42), (-0.9, y0 + 0.12)], hexc("#FFFFFF"))


def tree(st, x, y, h, col, trunk=None):
    w = h * 0.55
    for k in range(3):
        yy = y + k * h * 0.26; ww = w * (1 - k * 0.24)
        st.poly([(x - ww / 2, yy), (x + ww / 2, yy), (x, yy + h * 0.46)], col)
    if trunk: st.poly([(x - w * 0.07, y - h * 0.1), (x + w * 0.07, y - h * 0.1), (x + w * 0.07, y), (x - w * 0.07, y)], trunk)


def g_pine(t, b):
    t.vgrad([(2.7, "#2C7A4B"), (0.0, "#1F5E3B"), (-2.7, "#164A2E")])
    # snowy ridge + forest silhouette across the middle
    t.poly([(-0.9, -0.55), (-0.45, 0.25), (-0.1, -0.15), (0.3, 0.55), (0.9, -0.2), (0.9, -0.75), (-0.9, -0.75)], hexc("#EFE3C6"))
    t.poly([(-0.9, -0.62), (-0.45, 0.10), (-0.1, -0.26), (0.3, 0.40), (0.9, -0.30), (0.9, -0.75), (-0.9, -0.75)], hexc("#D9CBA6"))
    for i, (x, h) in enumerate([(-0.48, 0.55), (-0.2, 0.75), (0.1, 0.62), (0.38, 0.82)]):
        tree(t, x, -0.70, h, hexc("#103D25"))
    t.poly([(-0.9, -0.78), (0.9, -0.78), (0.9, -0.70), (-0.9, -0.70)], hexc("#FF8A2B"))
    tree(t, 0.0, 1.70, 0.75, hexc("#EFE3C6"))  # nose emblem
    t.poly([(-0.9, -2.0), (0.9, -2.0), (0.9, -2.08), (-0.9, -2.08)], hexc("#FF8A2B"))
    outline_rim(t, b, hexc("#EFE3C6"), 0.022, 0.045)


def b_pine(s, b):
    s.vgrad([(2.7, "#EFE3C6"), (-2.7, "#E3D3AE")])
    for (x, y, h) in ((-0.3, 1.45, 0.55), (0.25, 1.75, 0.45), (0.0, 1.1, 0.35), (0.3, -1.95, 0.5), (-0.25, -1.7, 0.42), (0.0, -2.25, 0.3)):
        tree(s, x, y, h, hexc("#1F5E3B"))
    s.text("PINE", 0.0, 0.72, hexc("#1F5E3B"), spacing=0.05)
    s.poly([(-0.9, -2.35), (0.9, -2.35), (0.9, -2.25), (-0.9, -2.25)], hexc("#FF8A2B"))


def g_glacier(t, b):
    t.vgrad([(2.7, "#7FE0FF"), (0.3, "#2FA8F0"), (-2.7, "#1A4FA8")])
    rnd = np.random.default_rng(7)
    cols = ["#FFFFFF", "#BDEBFF", "#33C3F0", "#1A78D8", "#7FE0FF"]
    # crystalline shards (faceted triangles), denser toward the nose
    pts = [(x, y) for y in np.arange(-2.7, 2.8, 0.36) for x in np.arange(-0.85, 0.9, 0.34)]
    jit = [(x + rnd.uniform(-0.09, 0.09) + (0.17 if int(round(y / 0.36)) % 2 else 0), y + rnd.uniform(-0.08, 0.08)) for x, y in pts]
    nx = len(np.arange(-0.85, 0.9, 0.34))
    for i in range(len(jit) - nx - 1):
        if (i + 1) % nx == 0: continue
        a, bb, c, d = jit[i], jit[i + 1], jit[i + nx], jit[i + nx + 1]
        y = a[1]; w = max(0, min(1, (y + 1.0) / 3.5))
        for tri, k in (([a, bb, c], 0), ([bb, d, c], 1)):
            col = cols[int(rnd.integers(0, len(cols)))]
            t.poly(tri, hexc(col, int(70 + 150 * w)))
    t.poly([(-0.9, -0.05), (0.9, 0.25), (0.9, 0.31), (-0.9, 0.01)], hexc("#FFFFFF"))
    outline_rim(t, b, hexc("#24406E"), 0.024, 0.045)


def b_glacier(s, b):
    s.vgrad([(2.7, "#24406E"), (-2.7, "#162B52")])
    for k, (y, r) in enumerate(((2.15, 0.22), (1.75, 0.16), (-1.75, 0.16), (-2.15, 0.22))):
        s.poly([(0, y + r), (r, y), (0, y - r), (-r, y)], hexc("#33C3F0" if k % 3 == 0 else "#BFEFFF"))
    s.text("GLACIER", 0.0, 0.44, hexc("#EAF7FF"), spacing=0.03)


def g_sunset(t, b):
    t.vgrad([(2.7, "#FFC15A"), (1.0, "#FF7A3D"), (-0.6, "#FF5E8A"), (-2.7, "#5A2D8C")])
    t.circle(0, 0.75, 0.62, hexc("#FFE08A"))
    for k in range(6):  # retro sun slices
        y = 0.55 - k * 0.13
        t.poly([(-0.9, y), (0.9, y), (0.9, y - 0.035 - k * 0.012), (-0.9, y - 0.035 - k * 0.012)], mix("#FF7A3D", "#FF5E8A", k / 5))
    low = Strip(S.TOP_PX[0], S.TOP_PX[1]); low.vgrad([(0.12, "#FF5E8A"), (-1.2, "#8C3A9E"), (-2.7, "#3B1F5E")])
    low.d.rectangle([0, 0, low.w, low.P(0, 0.12)[1]], fill=(0, 0, 0, 0)); t.im.alpha_composite(low.im)
    # mountains silhouette
    t.poly([(-0.9, 0.12), (-0.5, 0.42), (-0.25, 0.22), (0.12, 0.62), (0.5, 0.25), (0.9, 0.40), (0.9, -0.2), (-0.9, -0.2)], hexc("#3B1F5E"))
    for k in range(4):
        y = -0.55 - k * 0.42
        t.poly([(-0.9, y), (0.9, y + 0.22), (0.9, y + 0.30), (-0.9, y + 0.08)], hexc("#FFC15A", 200 - 35 * k))
    outline_rim(t, b, hexc("#3B1F5E"), 0.024, 0.045)


def b_sunset(s, b):
    s.vgrad([(2.7, "#5A2D8C"), (-2.7, "#3B1F5E")])
    s.circle(0, 1.65, 0.42, hexc("#FFC15A"))
    s.poly([(-0.9, 1.55), (0.9, 1.55), (0.9, 1.0), (-0.9, 1.0)], hexc("#5A2D8C"))
    s.text("SUNSET", -0.4, 0.6, hexc("#FF7A3D"), spacing=0.03)


def g_thunder(t, b):
    t.vgrad([(2.7, "#2E2A78"), (0.0, "#1B2550"), (-2.7, "#141B3D")])
    for k, y in enumerate((2.0, 1.55, -1.6, -2.05)):  # storm cloud stripes
        t.poly([(-0.9, y), (0.9, y + 0.2), (0.9, y + 0.12), (-0.9, y - 0.08)], hexc("#3E4AA8", 140))
    bolt = S.strokes("Thunder")[0][0]
    # wide yellow halo behind the neon bolt
    t.line(bolt, hexc("#FFD21E", 110), 0.24)
    t.line(bolt, hexc("#FFD21E"), 0.13)
    stars(t, 30, hexc("#BFD0FF", 140), 3, 0.018)
    outline_rim(t, b, hexc("#FFD21E"), 0.026, 0.045)


def b_thunder(s, b):
    s.vgrad([(2.7, "#FFD21E"), (-2.7, "#FFB800")])
    bolt = [(0.10, 2.3), (-0.30, 0.5), (0.20, 0.45), (-0.25, -2.3), (0.45, 0.0), (-0.05, 0.05), (0.38, 2.3)]
    s.poly(bolt, hexc("#FFFFFF"))
    s.text("THUNDER", -0.0, 0.42, hexc("#1B2550"), spacing=0.02)


def g_aurora(t, b):
    t.vgrad([(2.7, "#12505E"), (0.5, "#0E2A4A"), (-2.7, "#0E1E3A")])
    stars(t, 70, hexc("#E8FFF8", 200), 11, 0.02)
    # three aurora ribbons with soft fade
    for k, (col, ph, amp, w) in enumerate([("#2EE6B0", 0.6, 0.30, 0.34), ("#3FA3FF", 2.0, 0.24, 0.24), ("#B07CFF", 3.4, 0.20, 0.18)]):
        lay = Strip(S.TOP_PX[0], S.TOP_PX[1])
        pts = [(amp * math.sin(y * 1.9 + ph) + (k - 1) * 0.12, y) for y in np.arange(-2.7, 2.75, 0.05)]
        lay.line(pts, hexc(col, 200), w)
        lay.im = lay.im.filter(ImageFilter.GaussianBlur(lay.sx(0.06)))
        t.im.alpha_composite(lay.im)
    for (x, y) in ((0.25, 1.9), (-0.3, -1.7), (0.35, -0.4)):
        sparkle(t, x, y, 0.09, hexc("#FFFFFF"))
    outline_rim(t, b, hexc("#2EE6B0"), 0.024, 0.045)


def b_aurora(s, b):
    s.vgrad([(2.7, "#2EE6B0"), (0.0, "#3FA3FF"), (-2.7, "#7A5CFF")])
    stars(s, 40, hexc("#FFFFFF", 180), 5, 0.02)
    s.text("AURORA", 0.0, 0.56, hexc("#0E1E3A"), spacing=0.04)


def feather(st, x, y, ang, L, w, col):
    ca, sa = math.cos(ang), math.sin(ang)
    pts = []
    for i in range(9):
        t = i / 8
        r = w * math.sin(math.pi * t) ** 0.7
        pts.append((t * L, r))
    pts += [(t * L, -r * 0.6) for (t, r) in [(p[0] / L, p[1]) for p in reversed(pts)]]
    st.poly([(x + px * ca - py * sa, y + px * sa + py * ca) for px, py in pts], col)


def g_phoenix(t, b):
    t.vgrad([(2.7, "#FF6A14"), (1.6, "#C2182B"), (0.0, "#7A0F22"), (-2.7, "#3A0814")])
    # wings: fanned feathers from the centre outward-back
    for side in (-1, 1):
        for i in range(7):
            ang = math.radians(-90 - side * (15 + i * 11)) if side > 0 else math.radians(-90 + 15 + i * 11)
            ang = math.radians(-90) + side * math.radians(20 + i * 10)
            feather(t, side * 0.08, 0.25, ang, 1.1 - i * 0.06, 0.09, mix("#FFF0B0", "#FF8A1F", i / 6))
    for i in range(5):  # tail plumes
        feather(t, 0, -0.6, math.radians(-90 + (i - 2) * 9), 1.6, 0.08, mix("#FFE07A", "#FF6A14", abs(i - 2) / 2))
    t.poly([(0, 1.25), (0.16, 0.75), (0, 0.45), (-0.16, 0.75)], hexc("#FFE8B0"))  # head/body
    outline_rim(t, b, hexc("#FFB02E"), 0.024, 0.045)


def b_phoenix(s, b):
    s.vgrad([(2.7, "#C2182B"), (-2.7, "#4A0E18")])
    for i, y in enumerate((2.05, 1.75, 1.45, -1.45, -1.75)):
        i = i % 3
        s.line([(-0.45, y - 0.25), (0, y), (0.45, y - 0.25)], hexc("#FF6A14", 230 - 25 * i), 0.10)
    s.text("PHOENIX", 0.0, 0.46, hexc("#FFE8B0"), spacing=0.03)


def g_comet(t, b):
    t.vgrad([(2.7, "#3B1F8C"), (0.6, "#1F1560"), (-2.7, "#120C30")])
    stars(t, 110, hexc("#FFFFFF", 210), 21, 0.02)
    # nebula glow
    lay = Strip(S.TOP_PX[0], S.TOP_PX[1])
    lay.circle(0.2, -1.0, 0.55, hexc("#7A5CFF", 130)); lay.circle(-0.3, 0.6, 0.45, hexc("#FF4FD8", 70))
    lay.im = lay.im.filter(ImageFilter.GaussianBlur(lay.sx(0.25))); t.im.alpha_composite(lay.im)
    # comet glow halo under the neon head + streak
    lay = Strip(S.TOP_PX[0], S.TOP_PX[1])
    hx, hy, hr = S.COMET_HEAD
    lay.circle(hx, hy, hr * 1.9, hexc("#5CF2FF", 180))
    lay.poly([(-0.20, hy), (0.20, hy), (0.02, -1.6), (-0.02, -1.6)], hexc("#5CF2FF", 120))
    lay.im = lay.im.filter(ImageFilter.GaussianBlur(lay.sx(0.08))); t.im.alpha_composite(lay.im)
    for (x, y, r) in ((0.32, 0.9, 0.08), (-0.34, -0.3, 0.07), (0.28, -1.9, 0.06), (-0.25, 1.95, 0.06)):
        sparkle(t, x, y, r, hexc("#FFFFFF"))


def b_comet(s, b):
    s.vgrad([(2.7, "#5CF2FF"), (0.8, "#7A5CFF"), (-2.7, "#2A1D6E")])
    stars(s, 50, hexc("#FFFFFF", 200), 9, 0.022)
    s.text("COMET", 0.1, 0.62, hexc("#FFFFFF"), spacing=0.06)


PAINT = {"Rookie": (g_rookie, b_rookie), "Pine": (g_pine, b_pine), "Glacier": (g_glacier, b_glacier),
         "Sunset": (g_sunset, b_sunset), "Thunder": (g_thunder, b_thunder), "Aurora": (g_aurora, b_aurora),
         "Phoenix": (g_phoenix, b_phoenix), "Comet": (g_comet, b_comet)}


def soft_shade(st, strength=0.10):
    """subtle stylised shading: lighter centre line, darker toward rails"""
    xs = np.linspace(-S.UX, S.UX, st.w)
    k = 1.0 - strength * (np.abs(xs) / 0.65) ** 2
    arr = np.asarray(st.im).astype(np.float32)
    arr[..., :3] *= np.clip(k, 0.75, 1.0)[None, :, None]
    st.im = Image.fromarray(arr.clip(0, 255).astype(np.uint8), "RGBA")


def build(bid, out_dir):
    b = S.BY_ID[bid]; C = S.COL[bid]
    atlas = Image.new("RGBA", (A, A), hexc("#808080"))
    t = Strip(*S.TOP_PX); PAINT[bid][0](t, b); soft_shade(t, 0.12)
    s = Strip(*S.BASE_PX, mirror=True); PAINT[bid][1](s, b); soft_shade(s, 0.08)
    atlas.alpha_composite(t.im, (S.TOP_PX[0] * SS, 0)); atlas.alpha_composite(s.im, (S.BASE_PX[0] * SS, 0))
    d = ImageDraw.Draw(atlas)
    cw = (S.SW_PX[1] - S.SW_PX[0]) * SS // S.SWATCH_COLS; ch = A // S.SWATCH_ROWS
    for name, i in S.SW.items():
        r, c = divmod(i, S.SWATCH_COLS)
        x0 = S.SW_PX[0] * SS + c * cw; y0 = r * ch
        col = hexc(C[name])
        # vertical gradient inside the swatch: lighter top -> darker bottom (subtle)
        for j in range(ch):
            f = 1.08 - 0.16 * j / ch
            d.line([(x0, y0 + j), (x0 + cw - 1, y0 + j)], fill=tuple(min(255, int(v * f)) for v in col[:3]) + (255,))
    atlas = atlas.convert("RGB").resize((S.ATLAS, S.ATLAS), Image.LANCZOS)
    p = os.path.join(out_dir, bid + "_color.png"); atlas.save(p)
    return p


if __name__ == "__main__":
    out = sys.argv[1]; os.makedirs(out, exist_ok=True)
    ids = sys.argv[2:] or [b["Id"] for b in S.BOARDS]
    for bid in ids: print(build(bid, out))
