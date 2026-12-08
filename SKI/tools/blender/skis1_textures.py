# Paint 1024 atlases for SKI batch 1 (3d-skis1, 15.11.2026).
#   python3 tools/blender/skis1_textures.py assets/models/skis1 [Id..]
# Atlas: L topsheet band, R topsheet band, base band, pole-shaft strip, flat swatches (layout in skis1_spec).
import sys, os, math, random
import numpy as np
from PIL import Image, ImageDraw, ImageFilter, ImageFont
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import skis1_spec as S

FONT = "/usr/share/fonts/truetype/google-fonts/Poppins-Bold.ttf"
FONTI = "/usr/share/fonts/truetype/google-fonts/Poppins-BoldItalic.ttf"
PPS = 680  # supersample px per stud on the band canvas
YK = {"v": 1.0}  # across-ski stretch of drawn graphics (batch 1 after widening x1.6: 1.25 so ±0.3 art reaches the new edge)


def hexc(h, a=255):
    h = h.lstrip("#"); return (int(h[0:2], 16), int(h[2:4], 16), int(h[4:6], 16), a)


class Band:
    """canvas in stud space: s along (0 = nose), y across (+y = top rows)"""
    def __init__(self, S_len, W=S.WMAX, blank=False):
        self.S, self.W = S_len, W
        self.w, self.h = int(S_len * PPS), int(2 * W * PPS)
        self.im = Image.new("RGBA", (self.w, self.h), (0, 0, 0, 0 if blank else 255)); self.d = ImageDraw.Draw(self.im)
    def P(self, s, y): return (s * PPS, (self.W - y * (YK["v"] if self.W > 0.1 else 1.0)) * PPS)
    def layer(self): return Band(self.S, self.W, blank=True)
    def comp(self, l, blur=0):
        im = l.im.filter(ImageFilter.GaussianBlur(blur * PPS)) if blur else l.im; self.im.alpha_composite(im)
    def fill(self, c): self.d.rectangle([0, 0, self.w, self.h], fill=c)
    def sgrad(self, stops):  # gradient along s
        arr = np.zeros((self.h, self.w, 4), np.uint8); xs = np.arange(self.w) / PPS
        ss = [a for a, _ in stops]; cs = [hexc(c) if isinstance(c, str) else c for _, c in stops]
        for ch in range(4): arr[:, :, ch] = np.interp(xs, ss, [c[ch] for c in cs]).astype(np.uint8)[None, :]
        self.im = Image.fromarray(arr, "RGBA"); self.d = ImageDraw.Draw(self.im)
    def poly(self, pts, c): self.d.polygon([self.P(*p) for p in pts], fill=c)
    def circle(self, s, y, r, c):
        x0, y0 = self.P(s - r, y + r); x1, y1 = self.P(s + r, y - r); self.d.ellipse([x0, y0, x1, y1], fill=c)
    def ellipse(self, s, y, rs, ry, c): x0, y0 = self.P(s - rs, y + ry); x1, y1 = self.P(s + rs, y - ry); self.d.ellipse([x0, y0, x1, y1], fill=c)
    def rect(self, s0, y0, s1, y1, c): a = self.P(s0, y1); b = self.P(s1, y0); self.d.rectangle([a, b], fill=c)
    def line(self, pts, c, w): self.d.line([self.P(*p) for p in pts], fill=c, width=max(1, int(w * PPS)), joint="curve")
    def text(self, s, y, txt, size, c, rot=0, font=FONT, stroke=0, sc=None):
        f = ImageFont.truetype(font, int(size * PPS)); pad = int(size * PPS * 0.6)
        tw = int(f.getlength(txt)) + 2 * pad + int(stroke * PPS) * 2; th = int(size * PPS * 1.6) + 2 * pad
        t = Image.new("RGBA", (tw, th), (0, 0, 0, 0)); td = ImageDraw.Draw(t)
        td.text((tw / 2, th / 2), txt, font=f, fill=c, anchor="mm", stroke_width=int(stroke * PPS), stroke_fill=sc)
        if rot: t = t.rotate(rot, expand=True, resample=Image.BICUBIC)
        k = YK["v"] if self.W > 0.1 else 1.0
        if k != 1.0: t = t.resize((t.width, int(t.height * k)), Image.BICUBIC)
        x, yy = self.P(s, y); self.im.alpha_composite(t, (int(x - t.width / 2), int(yy - t.height / 2)))
    def out(self, size): return self.im.resize(size, Image.LANCZOS)


def tip_caps(b, c, l=0.32):
    b.rect(0, -1, l, 1, c); b.rect(b.S - l, -1, b.S, 1, c)


def star_burst(b, s, y, r1, r2, n, c, rot=0):
    pts = []
    for i in range(2 * n):
        a = rot + math.pi * i / n; r = r1 if i % 2 == 0 else r2
        pts.append((s + r * math.cos(a), y + r * math.sin(a) * 0.95))
    b.poly(pts, c)


# ============================================================ designs -> top(b, side, P), base(b, P), pole(b), swatches
def d_first_tracks():
    C = dict(bg="#F3F6FA", teal="#13B2C6", coral="#FF5B4F", navy="#1E2B4A")
    def top(b, side, P):
        b.sgrad([(0, "#DCE8F3"), (1.5, C["bg"]), (b.S - 1.5, C["bg"]), (b.S, "#DCE8F3")])
        k = 1 if side == "L" else -1
        for s0, w, col in ((0.50, 0.20, C["teal"]), (0.80, 0.06, C["navy"]), (0.96, 0.20, C["teal"])):
            b.poly([(s0, -0.3), (s0 + w, -0.3), (s0 + w + 0.42 * k, 0.3), (s0 + 0.42 * k, 0.3)], hexc(col))
        for s0, w, col in ((b.S - 1.40, 0.20, C["teal"]), (b.S - 1.10, 0.06, C["navy"]), (b.S - 0.94, 0.20, C["teal"])):
            b.poly([(s0, -0.3), (s0 + w, -0.3), (s0 + w - 0.42 * k, 0.3), (s0 - 0.42 * k, 0.3)], hexc(col))
        tip_caps(b, hexc(C["coral"]), 0.30)
        b.line([(1.7, 0), (b.S - 1.7, 0)], hexc(C["navy"]), 0.02)
        for m in (1.95, b.S - 1.95):  # mountain logo
            b.poly([(m - 0.17, -0.11), (m, 0.12), (m + 0.17, -0.11)], hexc(C["navy"])); b.poly([(m - 0.055, 0.045), (m, 0.12), (m + 0.055, 0.045)], hexc("#FFFFFF"))
    def base(b, P):
        b.fill(hexc(C["teal"])); tip_caps(b, hexc(C["coral"]), 0.3)
        b.text(b.S / 2, 0, "FIRST TRACKS", 0.17, hexc(C["bg"]))
    def pole(b):
        b.fill(hexc(C["bg"])); b.rect(2.3, -1, 2.75, 1, hexc(C["teal"])); b.rect(2.78, -1, 2.84, 1, hexc(C["navy"])); b.rect(0, -1, 0.35, 1, hexc(C["coral"]))
    sw = dict(side=C["navy"], bind_main="#2B3442", bind_acc=C["teal"], grip=C["navy"], grip2=C["teal"], strap=C["teal"], basket=C["coral"], basket2=C["navy"], cap=C["coral"], logo=C["teal"])
    return top, base, pole, sw


def d_mango_pop():
    C = dict(bg="#FFB21A", lite="#FFD660", purple="#3B1D5C", mag="#FF4F8B")
    def top(b, side, P):
        b.fill(hexc(C["bg"])); rnd = random.Random(2 if side == "L" else 3); l = b.layer()
        for _ in range(26): l.ellipse(rnd.uniform(0, b.S), rnd.uniform(-0.25, 0.25), rnd.uniform(0.15, 0.45), rnd.uniform(0.05, 0.12), hexc(C["lite"], 150))
        b.comp(l, 0.04)
        word = "MANGO" if side == "L" else "POP!"
        b.text(1.05, 0, word, 0.30, hexc(C["purple"]), font=FONTI)
        b.text(b.S - 1.05, 0, word, 0.30, hexc(C["purple"]), rot=180, font=FONTI)
        tip_caps(b, hexc(C["mag"]), 0.22)
        for s0 in (1.85, b.S - 1.95): b.rect(s0, -1, s0 + 0.10, 1, hexc(C["purple"]))
    def base(b, P):
        b.fill(hexc(C["purple"])); b.text(b.S / 2, 0, "MANGO POP", 0.2, hexc(C["bg"]), font=FONTI); tip_caps(b, hexc(C["mag"]), 0.22)
    def pole(b):
        b.fill(hexc(C["purple"])); b.rect(2.0, -1, 2.9, 1, hexc(C["bg"])); b.rect(2.2, -1, 2.3, 1, hexc(C["mag"]))
    sw = dict(side=C["purple"], bind_main=C["purple"], bind_acc=C["mag"], grip=C["bg"], grip2=C["purple"], strap=C["mag"], basket=C["mag"], basket2=C["purple"], cap=C["mag"], logo=C["purple"])
    return top, base, pole, sw


def d_rime_runner():
    C = dict(bg="#172842", cyan="#4AD3FF", frost="#EAF7FF", deep="#0D1A2E")
    def top(b, side, P):
        b.sgrad([(0, "#24406A"), (1.4, C["bg"]), (b.S - 1.4, C["bg"]), (b.S, "#24406A")])
        l = b.layer(); step = 0.16
        for i in range(-10, int(b.S / step) + 10):
            s0 = i * step; l.line([(s0, -0.3), (s0 + 0.6, 0.3)], hexc(C["cyan"], 150), 0.012); l.line([(s0, 0.3), (s0 + 0.6, -0.3)], hexc(C["cyan"], 150), 0.012)
        b.comp(l)
        arr = np.zeros((b.h, b.w, 4), np.uint8); xs = np.arange(b.w) / PPS
        a = np.clip(np.maximum(1 - xs / 1.25, 1 - (b.S - xs) / 1.25), 0, 1) ** 1.6 * 235
        fc = hexc(C["frost"]); arr[:, :, 0], arr[:, :, 1], arr[:, :, 2] = fc[0], fc[1], fc[2]; arr[:, :, 3] = a.astype(np.uint8)[None, :]
        b.im.alpha_composite(Image.fromarray(arr, "RGBA"))
        rnd = random.Random(7 if side == "L" else 8); cr = b.layer()
        for s0 in (0.35, b.S - 0.35):
            dirn = 1 if s0 < 1 else -1
            for _ in range(7):
                pts = [(s0, rnd.uniform(-0.15, 0.15))]
                for k in range(5): pts.append((pts[-1][0] + dirn * (0.12 + rnd.uniform(-0.06, 0.12)), pts[-1][1] + rnd.uniform(-0.09, 0.09)))
                cr.line(pts, hexc("#5CC8F5", 230), 0.014)
        b.comp(cr)
        for s0 in (1.7, b.S - 1.7):
            b.poly([(s0 + 0.17 * math.cos(math.pi / 3 * i), 0.17 * math.sin(math.pi / 3 * i)) for i in range(6)], hexc(C["cyan"]))
            b.poly([(s0 + 0.125 * math.cos(math.pi / 3 * i), 0.125 * math.sin(math.pi / 3 * i)) for i in range(6)], hexc(C["deep"]))
            for i in range(3): a2 = math.pi / 3 * i; b.line([(s0 - 0.1 * math.cos(a2), -0.1 * math.sin(a2)), (s0 + 0.1 * math.cos(a2), 0.1 * math.sin(a2))], hexc(C["frost"]), 0.022)
        b.line([(1.95, 0), (b.S - 1.95, 0)], hexc(C["cyan"]), 0.02)
    def base(b, P):
        b.fill(hexc(C["deep"])); b.text(b.S / 2, 0, "RIME RUNNER", 0.17, hexc(C["cyan"])); tip_caps(b, hexc(C["frost"]), 0.25)
    def pole(b):
        b.fill(hexc("#B9C7D6"))
        for z in np.arange(0.4, 2.9, 0.22): b.rect(z, -1, z + 0.03, 1, hexc(C["cyan"]))
        b.rect(2.6, -1, 2.95, 1, hexc(C["bg"]))
    sw = dict(side=C["cyan"], bind_main="#E4EEF7", bind_acc=C["cyan"], grip=C["bg"], grip2=C["cyan"], strap=C["cyan"], basket=C["cyan"], basket2=C["bg"], cap=C["frost"], logo=C["cyan"])
    return top, base, pole, sw


def d_comic_blast():
    C = dict(bg="#FFE14A", red="#FF3355", blue="#2E6BFF", ink="#141018", white="#FFFFFF")
    def top(b, side, P):
        b.fill(hexc(C["bg"])); l = b.layer()
        for s0 in np.arange(0, b.S, 0.07):
            for y in np.arange(-0.245, 0.25, 0.07):
                r = 0.026 * (0.35 + 0.65 * abs(math.sin(s0 * 1.3 + (0 if side == "L" else 1))))
                l.circle(s0 + (0.035 if int(round(y / 0.07)) % 2 else 0), y, r, hexc(C["red"], 120))
        b.comp(l)
        for s0, k in ((1.45, 1), (2.15, -1), (b.S - 2.1, 1), (b.S - 1.4, -1)):
            b.poly([(s0, -0.3), (s0 + 0.06, -0.3), (s0 + 0.06 + 0.2 * k, 0.3), (s0 + 0.2 * k, 0.3)], hexc(C["ink"]))
        bc, word = (C["red"], "POW!") if side == "L" else (C["blue"], "ZAP!")
        star_burst(b, 0.80, 0, 0.42, 0.24, 9, hexc(C["ink"]), 0.2); star_burst(b, 0.80, 0, 0.36, 0.20, 9, hexc(bc), 0.2)
        b.text(0.80, 0, word, 0.17, hexc(C["white"]), font=FONTI, stroke=0.02, sc=hexc(C["ink"]))
        for i in range(6):
            y = -0.2 + i * 0.08; b.line([(b.S - 1.25 + (i % 2) * 0.12, y), (b.S - 0.35, y)], hexc(C["blue"] if side == "L" else C["red"]), 0.03)
        star_burst(b, b.S - 0.2, 0, 0.24, 0.14, 7, hexc(C["ink"]), 0.0)
    def base(b, P):
        b.fill(hexc(C["red"])); b.text(b.S / 2, 0, "COMIC BLAST", 0.18, hexc(C["bg"]), font=FONTI, stroke=0.015, sc=hexc(C["ink"]))
    def pole(b):
        b.fill(hexc(C["red"])); b.rect(1.5, -1, 2.95, 1, hexc(C["bg"]))
        for z in np.arange(1.55, 2.9, 0.08): b.circle(z, 0, 0.022, hexc(C["red"]))
    sw = dict(side=C["ink"], bind_main=C["ink"], bind_acc=C["blue"], grip=C["ink"], grip2=C["red"], strap=C["blue"], basket=C["blue"], basket2=C["ink"], cap=C["red"], logo=C["red"])
    return top, base, pole, sw


INV = ["..X.....X..", "...X...X...", "..XXXXXXX..", ".XX.XXX.XX.", "XXXXXXXXXXX", "X.XXXXXXX.X", "X.X.....X.X", "...XX.XX..."]
HEART = [".XX.XX.", "XXXXXXX", "XXXXXXX", ".XXXXX.", "..XXX..", "...X..."]


def pix(b, s0, y0, grid, px, col, rot=False):
    for r, row in enumerate(grid):
        for c, ch in enumerate(row):
            if ch == "X":
                if rot: b.rect(s0 + r * px, y0 - c * px - px, s0 + r * px + px, y0 - c * px, col)
                else: b.rect(s0 + c * px, y0 - r * px - px, s0 + c * px + px, y0 - r * px, col)


def d_arcade():
    C = dict(bg="#1A0F33", grid="#2C1C55", green="#39FF88", pink="#FF4FD8", yel="#FFD23F", cyan="#3DE1FF")
    def top(b, side, P):
        b.fill(hexc(C["bg"]))
        for s0 in np.arange(0, b.S, 0.1): b.line([(s0, -0.3), (s0, 0.3)], hexc(C["grid"]), 0.008)
        for y in np.arange(-0.3, 0.3, 0.1): b.line([(0, y), (b.S, y)], hexc(C["grid"]), 0.008)
        px = 0.032
        rnd = random.Random(11 if side == "L" else 12)
        for s0 in np.arange(0, 0.75, px * 2):
            for y in np.arange(-0.26, 0.26, px * 2):
                if rnd.random() < 1 - s0 / 0.75: b.rect(s0, y, s0 + px * 2, y + px * 2, hexc(C["cyan"] if side == "L" else C["pink"]))
                if rnd.random() < 1 - s0 / 0.75: b.rect(b.S - s0 - px * 2, y, b.S - s0, y + px * 2, hexc(C["pink"] if side == "L" else C["cyan"]))
        inv_col = C["green"] if side == "L" else C["pink"]
        for k, s0 in enumerate((0.95, 1.55, b.S - 1.9, b.S - 1.25)):
            pix(b, s0, 0.176, INV, px, hexc(inv_col if k % 2 == 0 else C["yel"]), rot=True)
        for _ in range(14):
            s0, y = rnd.uniform(0.8, b.S - 0.8), rnd.uniform(-0.2, 0.2); b.rect(s0, y, s0 + px, y + px, hexc(C["yel"]))
    def base(b, P):
        b.fill(hexc(C["bg"])); b.text(b.S / 2, 0, "PLAYER 1  PLAYER 2", 0.14, hexc(C["green"]))
        tip_caps(b, hexc(C["pink"]), 0.25)
    def pole(b):
        b.fill(hexc(C["bg"]))
        for i, z in enumerate(np.arange(0.4, 2.9, 0.12)): b.rect(z, -1 if i % 2 else 0, z + 0.06, 1 if i % 2 else 0.6, hexc([C["green"], C["pink"], C["cyan"], C["yel"]][i % 4]))
    sw = dict(side=C["pink"], bind_main="#24163F", bind_acc=C["green"], grip=C["green"], grip2=C["bg"], strap=C["pink"], basket=C["pink"], basket2=C["cyan"], cap=C["cyan"], logo=C["green"])
    return top, base, pole, sw


def drip_blob(b, s0, y0, r, col, rnd, drip_dir=-1):
    b.circle(s0, y0, r, col)
    for _ in range(6): b.circle(s0 + rnd.uniform(-r, r) * 0.8, y0 + rnd.uniform(-r, r) * 0.5, r * rnd.uniform(0.4, 0.7), col)
    for _ in range(4):
        x = s0 + rnd.uniform(-r, r) * 0.8; ln = r + rnd.uniform(0.02, 0.08); w = rnd.uniform(0.02, 0.035)
        b.rect(x - w / 2, y0 - ln, x + w / 2, y0, col); b.circle(x, y0 - ln, w * 0.75, col)


def d_drip_tag():
    C = dict(bg="#151417", pink="#FF2E88", cyan="#2EF0FF", lime="#C6FF2E", white="#FFFFFF")
    def top(b, side, P):
        b.sgrad([(0, "#24222A"), (1.0, C["bg"]), (b.S - 1.0, C["bg"]), (b.S, "#24222A")])
        rnd = random.Random(21 if side == "L" else 22)
        sp = b.layer()
        for _ in range(240):
            sp.circle(rnd.uniform(0, b.S), rnd.uniform(-0.24, 0.24), rnd.uniform(0.004, 0.018), hexc(rnd.choice([C["lime"], C["cyan"], C["white"]]), 220))
        b.comp(sp)
        main, sec = (C["pink"], C["cyan"]) if side == "L" else (C["cyan"], C["pink"])
        for r0, col in ((0.21, sec), (0.175, main)):
            drip_blob(b, 0.95, 0.06, r0, hexc(col), random.Random(5)); drip_blob(b, b.S - 0.95, 0.06, r0 * 0.95, hexc(col), random.Random(6))
        word = "DRIP" if side == "L" else "TAG"
        b.text(0.95, 0.03, word, 0.2, hexc(C["white"]), font=FONTI, stroke=0.02, sc=hexc(C["bg"]))
        b.text(b.S - 0.95, 0.03, word, 0.2, hexc(C["white"]), rot=180, font=FONTI, stroke=0.02, sc=hexc(C["bg"]))
        b.line([(1.5, -0.12), (1.9, -0.05), (2.1, -0.15)], hexc(C["lime"]), 0.03)
        b.line([(b.S - 1.5, 0.12), (b.S - 1.9, 0.05), (b.S - 2.1, 0.15)], hexc(C["lime"]), 0.03)
        tip_caps(b, hexc(C["lime"]), 0.14)
    def base(b, P):
        b.fill(hexc(C["pink"])); b.text(b.S / 2, 0, "DRIP TAG", 0.2, hexc(C["bg"]), font=FONTI); tip_caps(b, hexc(C["lime"]), 0.2)
    def pole(b):
        b.fill(hexc(C["bg"])); rnd = random.Random(9)
        for _ in range(60): b.circle(rnd.uniform(0.3, 2.9), rnd.uniform(-0.03, 0.03), rnd.uniform(0.01, 0.03), hexc(rnd.choice([C["pink"], C["cyan"], C["lime"]])))
    sw = dict(side=C["lime"], bind_main="#1E1D22", bind_acc=C["pink"], grip=C["pink"], grip2=C["bg"], strap=C["cyan"], basket=C["lime"], basket2=C["bg"], cap=C["lime"], logo=C["pink"])
    return top, base, pole, sw


def koi(b, s0, y0, d, L, body, patch, fin, rnd):
    """koi; d=+1 -> head toward nose (s smaller)"""
    hs = s0 - d * L * 0.5
    ts = s0 + d * L * 0.28
    b.poly([(ts, y0), (ts + d * L * 0.36, y0 + L * 0.2), (ts + d * L * 0.24, y0), (ts + d * L * 0.36, y0 - L * 0.2)], hexc(fin))
    for sd in (-1, 1): b.poly([(hs + d * L * 0.2, y0 + sd * L * 0.08), (hs + d * L * 0.40, y0 + sd * L * 0.25), (hs + d * L * 0.36, y0 + sd * L * 0.06)], hexc(fin))
    for k in range(10):
        t = k / 9; r = L * 0.15 * math.sin(math.pi * (0.12 + 0.8 * (1 - t) ** 0.8)) + 0.012
        b.circle(hs + d * t * L * 0.78, y0, r, hexc(body))
    for _ in range(4): b.circle(s0 + d * rnd.uniform(-0.3, 0.15) * L, y0 + rnd.uniform(-0.04, 0.04), L * rnd.uniform(0.05, 0.085), hexc(patch))
    for sd in (-1, 1): b.circle(hs + d * L * 0.07, y0 + sd * L * 0.075, L * 0.022, hexc("#141414"))


def d_koi():
    C = dict(bg="#13235A", wave="#22397E", crest="#F2F0E6", koi="#FF6A2A", patch="#FFF4E6", gold="#F5C04A")
    def top(b, side, P):
        b.fill(hexc(C["bg"]))
        r = 0.09
        for j, y in enumerate(np.arange(-0.3, 0.32, r * 0.55)):
            for s0 in np.arange(-0.2, b.S + 0.2, r * 2):
                ss = s0 + (r if j % 2 else 0); near_tip = min(ss, b.S - ss) < 0.7
                for k, rr in enumerate((r, r * 0.72, r * 0.45)):
                    col = (C["crest"] if k == 1 else C["wave"]) if near_tip else (C["wave"] if k != 1 else "#1A2D6A")
                    b.circle(ss, y, rr, hexc(col))
        rnd = random.Random(31 if side == "L" else 32)
        d = 1 if side == "L" else -1
        koi(b, 1.35 if d == 1 else b.S - 1.35, 0.0, d, 1.25, C["koi"], C["patch"], C["gold"], rnd)
        koi(b, b.S - 1.45 if d == 1 else 1.45, 0.0, -d, 0.95, C["patch"], C["koi"], C["gold"], rnd)
        tip_caps(b, hexc(C["gold"]), 0.12)
    def base(b, P):
        b.fill(hexc(C["koi"])); b.text(b.S / 2, 0, "KOI CURRENT", 0.18, hexc(C["patch"])); tip_caps(b, hexc(C["gold"]), 0.2)
    def pole(b):
        b.fill(hexc(C["bg"])); b.rect(2.1, -1, 2.9, 1, hexc(C["koi"]))
        for z in np.arange(0.4, 2.0, 0.18): b.circle(z, 0, 0.04, hexc(C["wave"]))
        b.rect(2.0, -1, 2.06, 1, hexc(C["gold"]))
    sw = dict(side=C["gold"], bind_main=C["patch"], bind_acc=C["koi"], grip=C["koi"], grip2=C["bg"], strap=C["gold"], basket=C["gold"], basket2=C["bg"], cap=C["gold"], logo=C["koi"])
    return top, base, pole, sw


def carbon(b, base1="#1B1D22", base2="#30343D", cell=0.045):
    for i, s0 in enumerate(np.arange(0, b.S, cell)):
        for j, y in enumerate(np.arange(-0.3, 0.3, cell)):
            b.rect(s0, y, s0 + cell, y + cell, hexc(base2 if (i + j) % 2 == 0 else base1))
            if (i + j) % 2 == 0: b.rect(s0, y + cell * 0.55, s0 + cell, y + cell, hexc("#3B404B"))


def d_carbon_volt():
    C = dict(yel="#F4FF3A", red="#FF2E3A", silver="#C9D1DA", dark="#16181C")
    def top(b, side, P):
        carbon(b)
        g = b.layer()
        for s0 in (1.0, 3.6): g.poly([(s0, -0.3), (s0 + 0.25, -0.3), (s0 + 0.55, 0.3), (s0 + 0.3, 0.3)], (255, 255, 255, 34))
        b.comp(g, 0.01)
        for k in range(4):
            for s0 in (0.75 + k * 0.2, b.S - 1.55 + k * 0.2):
                b.poly([(s0, 0), (s0 + 0.12, 0.19), (s0 + 0.2, 0.19), (s0 + 0.08, 0), (s0 + 0.2, -0.19), (s0 + 0.12, -0.19)], hexc(C["yel"] if k < 3 else C["red"]))
        for y in (-0.165, 0.165): b.line([(0.4, y), (b.S - 0.4, y)], hexc(C["red"]), 0.016)
        bs = 1.95 if side == "L" else b.S - 1.95
        bolt = [(-0.17, 0.05), (0.02, 0.12), (0.0, 0.03), (0.17, -0.05), (-0.02, -0.12), (0.0, -0.03)]
        b.poly([(bs + x * 1.3, y * 1.3) for x, y in bolt], hexc(C["dark"])); b.poly([(bs + x, y) for x, y in bolt], hexc(C["yel"]))
        tip_caps(b, hexc(C["silver"]), 0.18); tip_caps(b, hexc("#8E99A6"), 0.06)
    def base(b, P):
        b.fill(hexc(C["yel"])); b.text(b.S / 2, 0, "CARBON VOLT", 0.18, hexc(C["dark"]), font=FONTI); tip_caps(b, hexc(C["silver"]), 0.2)
    def pole(b):
        carbon(b, cell=0.03); b.rect(2.55, -1, 2.62, 1, hexc(C["yel"])); b.rect(2.66, -1, 2.69, 1, hexc(C["red"])); b.rect(0, -1, 0.3, 1, hexc(C["silver"]))
    sw = dict(side=C["red"], bind_main="#2A2D33", bind_acc=C["yel"], grip=C["dark"], grip2=C["yel"], strap=C["yel"], basket=C["red"], basket2=C["dark"], cap=C["silver"], logo=C["yel"])
    return top, base, pole, sw


DESIGNS = {"Ski01": d_first_tracks, "Ski02": d_mango_pop, "Ski03": d_rime_runner, "Ski04": d_comic_blast,
           "Ski05": d_arcade, "Ski06": d_drip_tag, "Ski07": d_koi, "Ski08": d_carbon_volt}
SW_DEFAULT = dict(steel="#8C96A1", bind_dark="#1C1F24", tipmetal="#C8CED6", white="#F4F6F8", black="#141418", spare="#808080")


def paint(pid, out_dir):
    YK["v"] = 1.25 if S.BATCH[pid] == 1 else 1.0
    P = S.BY_ID[pid]; Sl = S.total_s(P)
    top, base, pole, sw = DESIGNS[pid]()
    atlas = Image.new("RGBA", (S.ATLAS, S.ATLAS), (40, 40, 40, 255))
    for side, row in (("L", S.BAND_L), ("R", S.BAND_R)):
        b = Band(Sl); top(b, side, P); atlas.paste(b.out((S.ATLAS, S.BAND_H)), (0, row))
    b = Band(Sl); base(b, P); atlas.paste(b.out((S.ATLAS, S.BAND_H)).transpose(Image.FLIP_TOP_BOTTOM), (0, S.BAND_BASE))
    pb = Band(S.POLE_L, W=0.05); pole(pb); atlas.paste(pb.out((S.ATLAS, S.POLE_H)), (0, S.POLE_ROW))
    d = ImageDraw.Draw(atlas); allsw = dict(SW_DEFAULT); allsw.update(sw)
    for i, name in enumerate(S.SWATCHES):
        c, r = i % S.SW_COLS, i // S.SW_COLS
        x0, y0 = c * S.SW_W, S.SW_ROW + r * S.SW_HPX
        d.rectangle([x0, y0, x0 + S.SW_W - 1, y0 + S.SW_HPX - 1], fill=hexc(allsw.get(name, "#808080")))
    p = os.path.join(out_dir, pid + "_color.png"); atlas.convert("RGB").save(p); return p


if __name__ == "__main__":
    out = sys.argv[1]; os.makedirs(out, exist_ok=True)
    for i in (sys.argv[2:] or [p["Id"] for p in S.PAIRS]): print(paint(i, out))
