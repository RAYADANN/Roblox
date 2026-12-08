# Paint 1024 atlases for SKI batch 2 = Order 9..19 (3d-skis2, 15.11.2026). Same atlas layout as batch 1 (skis1_spec).
#   python3 tools/blender/skis2_textures.py assets/models/skis2 [Id..]
# Band space: s along ski (0 = nose), y across (±S.WMAX = ±0.376 after widening); pole band s = 0 at the tip.
import sys, os, math, random, colorsys
import numpy as np
from PIL import Image, ImageDraw, ImageFilter
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import skis1_spec as S
import skis1_textures as T
from skis1_textures import hexc, tip_caps, star_burst, FONT, FONTI, PPS

E = S.WMAX + 0.02  # beyond the edge


def ygrad(b, stops):  # gradient across the ski (y), e.g. chrome bands
    arr = np.zeros((b.h, b.w, 4), np.uint8); ys = b.W - np.arange(b.h) / PPS
    st = sorted(stops); yy = [a for a, _ in st]; cs = [hexc(c) for _, c in st]
    for ch in range(4): arr[:, :, ch] = np.interp(ys, yy, [c[ch] for c in cs]).astype(np.uint8)[:, None]
    b.im = Image.fromarray(arr, "RGBA"); b.d = ImageDraw.Draw(b.im)


def noise(b, amp=14, seed=1, scale=0.02):
    rnd = np.random.default_rng(seed); h, w = b.h, b.w
    n = rnd.normal(0, 1, (max(2, int(h * scale)), max(2, int(w * scale))))
    n = np.asarray(Image.fromarray(((n - n.min()) / (n.max() - n.min()) * 255).astype(np.uint8)).resize((w, h), Image.BICUBIC)).astype(np.float32) / 255 - 0.5
    a = np.asarray(b.im).astype(np.float32); a[:, :, :3] += n[:, :, None] * amp * 2
    b.im = Image.fromarray(np.clip(a, 0, 255).astype(np.uint8), "RGBA"); b.d = ImageDraw.Draw(b.im)


def flame(b, s0, L, k, c, n=6, seed=3, dirn=1):
    rnd = random.Random(seed); pts = [(s0, E)]
    ys = np.linspace(E, -E, 2 * n + 1)
    for i, y in enumerate(ys[1:-1]):
        if i % 2 == 0: pts.append((s0 + dirn * L * k * rnd.uniform(0.75, 1.0), y))
        else: pts.append((s0 + dirn * L * k * rnd.uniform(0.25, 0.4), y))
    pts.append((s0, -E)); b.poly(pts, c)


def glow(b, draw, blur, strength=1):
    l = b.layer(); draw(l); 
    for _ in range(strength): b.comp(l, blur)
    b.comp(l)


# ------------------------------------------------------------------ Ski09 Chrome Flame
def d_chrome_flame():
    C = dict(chrome="#C9D3DE", red="#FF3B1F", yel="#FFC21A", dark="#2A0E0A", org="#FF7A1A")
    def top(b, side, P):
        ygrad(b, [(-E, "#6E7A88"), (-0.2, "#F4F8FC"), (-0.05, "#9AA6B4"), (0.06, "#E2E9F1"), (0.2, "#7D8896"), (E, "#DDE5EE")])
        sd = 4 if side == "L" else 9
        for k, col in ((1.0, C["dark"]), (0.93, C["red"]), (0.72, C["org"]), (0.5, C["yel"])):
            flame(b, 0, 2.3, k, hexc(col), 6, sd); flame(b, b.S, 1.2, k, hexc(col), 4, sd + 1, dirn=-1)
        b.line([(2.6, 0.30), (b.S - 1.5, 0.30)], hexc(C["dark"]), 0.02); b.line([(2.6, -0.30), (b.S - 1.5, -0.30)], hexc(C["dark"]), 0.02)
        b.text(3.35, 0, "CHROME", 0.15, hexc(C["dark"]), font=FONTI)
        tip_caps(b, hexc(C["dark"]), 0.05)
    def base(b, P):
        b.fill(hexc("#17191D")); flame(b, 0, 1.6, 1, hexc(C["red"]), 5, 2); flame(b, 0, 1.6, 0.6, hexc(C["yel"]), 5, 2)
        b.text(b.S / 2 + 0.3, 0, "CHROME FLAME", 0.2, hexc(C["chrome"]), font=FONTI)
    def pole(b):
        ygrad(b, [(-0.05, "#7D8896"), (0, "#F4F8FC"), (0.05, "#8A96A4")])
        for i, col in enumerate((C["red"], C["org"], C["yel"])): b.rect(2.4 + i * 0.12, -1, 2.48 + i * 0.12, 1, hexc(col))
        b.rect(0, -1, 0.3, 1, hexc(C["dark"]))
    sw = dict(side=C["dark"], bind_main="#C9D3DE", bind_acc=C["red"], grip="#1B1B1F", grip2=C["red"], strap=C["org"], basket=C["red"], basket2=C["dark"], cap=C["yel"], logo=C["red"])
    return top, base, pole, sw


# ------------------------------------------------------------------ Ski10 Toxic Ooze
def biohazard(b, s, y, r, c, bg):
    for a in (90, 210, 330):
        aa = math.radians(a); b.circle(s + r * 0.55 * math.cos(aa), y + r * 0.55 * math.sin(aa), r * 0.55, c)
    for a in (90, 210, 330):
        aa = math.radians(a); b.circle(s + r * 0.75 * math.cos(aa), y + r * 0.75 * math.sin(aa), r * 0.38, bg)
    b.circle(s, y, r * 0.3, c); b.circle(s, y, r * 0.16, bg)
    for a in (30, 150, 270):
        aa = math.radians(a); b.line([(s, y), (s + r * 0.5 * math.cos(aa), y + r * 0.5 * math.sin(aa))], bg, r * 0.12)


def d_toxic():
    C = dict(bg="#2B1A3F", lime="#8CFF2E", yel="#FFE14A", deep="#170C24")
    def top(b, side, P):
        b.sgrad([(0, "#3B2458"), (2.8, C["bg"]), (b.S, "#3B2458")]); noise(b, 10, 5)
        rnd = random.Random(11 if side == "L" else 12)
        def slime(l):
            for edge in (1, -1):
                s0 = 0.0
                while s0 < b.S:
                    w = rnd.uniform(0.25, 0.6); d = rnd.uniform(0.06, 0.2)
                    l.ellipse(s0 + w / 2, edge * (S.WMAX - 0.02), w / 2, d, hexc(C["lime"]))
                    if rnd.random() < 0.45:
                        dl = rnd.uniform(0.1, 0.24); sx = s0 + w / 2
                        l.rect(sx - 0.02, edge * (S.WMAX - dl) if edge > 0 else -S.WMAX, sx + 0.02, S.WMAX if edge > 0 else -(S.WMAX - dl), hexc(C["lime"]))
                        l.circle(sx, edge * (S.WMAX - dl), 0.035, hexc(C["lime"]))
                    s0 += w * 0.8
        glow(b, slime, 0.03)
        biohazard(b, 1.35 if side == "L" else b.S - 1.35, 0, 0.26, hexc(C["yel"]), hexc(C["bg"]))
        for _ in range(9): b.circle(rnd.uniform(2.2, b.S - 2.2), rnd.uniform(-0.15, 0.15), rnd.uniform(0.02, 0.05), hexc(C["lime"], 220))
        tip_caps(b, hexc(C["lime"]), 0.12)
    def base(b, P):
        b.fill(hexc(C["lime"])); b.text(b.S / 2, 0, "TOXIC OOZE", 0.2, hexc(C["deep"]), font=FONTI); biohazard(b, 1.0, 0, 0.22, hexc(C["deep"]), hexc(C["lime"]))
    def pole(b):
        b.fill(hexc(C["bg"])); b.rect(2.3, -1, 2.95, 1, hexc(C["lime"]))
        for z in (2.1, 1.85, 1.65): b.rect(z, -0.02, z + 0.15, 0.02, hexc(C["lime"]))
    sw = dict(side=C["lime"], bind_main=C["deep"], bind_acc=C["lime"], grip=C["lime"], grip2=C["yel"], strap=C["lime"], basket=C["lime"], basket2=C["deep"], cap=C["lime"], logo=C["yel"])
    return top, base, pole, sw


# ------------------------------------------------------------------ Ski11 Royal Velvet
def scroll(b, s, y, r, turns, c, w, k=1):
    pts = []
    for i in range(40):
        t = i / 39; a = t * turns * 2 * math.pi; rr = r * (1 - 0.8 * t)
        pts.append((s + k * rr * math.cos(a), y + rr * math.sin(a)))
    b.line(pts, c, w)


def d_royal():
    C = dict(bg="#120E16", gold="#E8B84A", gold2="#FFE08A", ruby="#C21E3A", vel="#2A1530")
    def top(b, side, P):
        b.fill(hexc(C["bg"])); l = b.layer()
        for s0 in np.arange(0, b.S, 0.18):
            for y in np.arange(-0.36, 0.37, 0.18):
                l.poly([(s0, y + 0.07), (s0 + 0.05, y), (s0, y - 0.07), (s0 - 0.05, y)], hexc(C["vel"]))
        b.comp(l); noise(b, 8, 21)
        g = hexc(C["gold"])
        for y in (0.30, -0.30): b.line([(0.3, y), (b.S - 0.3, y)], g, 0.018)
        for y in (0.26, -0.26): b.line([(0.5, y), (b.S - 0.5, y)], g, 0.008)
        for s0, k in ((1.6, 1), (b.S - 1.6, -1)):
            for yy in (0.12, -0.12):
                scroll(b, s0, yy, 0.12, 1.3, g, 0.016, k); scroll(b, s0 + k * 0.3, yy * 0.6, 0.08, 1.2, g, 0.012, -k)
            b.poly([(s0 - k * 0.32, 0), (s0 - k * 0.16, 0.08), (s0, 0), (s0 - k * 0.16, -0.08)], hexc(C["ruby"]))
        b.line([(2.4, 0), (b.S - 2.4, 0)], g, 0.012)
        # crown emblem near the nose
        cs = 0.75; b.poly([(cs + 0.12, -0.17), (cs - 0.1, -0.2), (cs - 0.02, -0.09), (cs - 0.12, 0), (cs - 0.02, 0.09), (cs - 0.1, 0.2), (cs + 0.12, 0.17)], hexc(C["gold"]))
        for y in (-0.2, 0, 0.2): b.circle(cs - (0.13 if y == 0 else 0.11), y, 0.03, hexc(C["ruby"]))
        tip_caps(b, hexc(C["gold"]), 0.12)
    def base(b, P):
        b.fill(hexc(C["ruby"])); b.text(b.S / 2, 0, "ROYAL VELVET", 0.19, hexc(C["gold2"])); tip_caps(b, hexc(C["gold"]), 0.15)
    def pole(b):
        b.fill(hexc(C["bg"])); b.rect(2.2, -1, 2.95, 1, hexc(C["gold"]))
        for z in np.arange(0.4, 2.1, 0.3): b.rect(z, -1, z + 0.03, 1, hexc(C["gold"]))
    sw = dict(side=C["gold"], bind_main="#1A1520", bind_acc=C["gold"], grip=C["bg"], grip2=C["gold"], strap=C["ruby"], basket=C["gold"], basket2=C["bg"], cap=C["gold"], logo=C["ruby"], spare=C["gold"])
    return top, base, pole, sw


# ------------------------------------------------------------------ Ski12 Hologram
def holo(b, phase=0.0, sat=0.55, val=0.98, freq=1.4):
    h, w = b.h, b.w; ss = np.arange(w)[None, :] / PPS; yy = (b.W - np.arange(h)[:, None] / PPS)
    hue = (np.sin(ss * freq + yy * 5 + phase) * 0.5 + 0.5 + ss * 0.08) % 1.0
    sv = sat * (0.75 + 0.25 * np.sin(ss * 3.1 - yy * 7))
    i = (hue * 6).astype(int) % 6; f = hue * 6 - np.floor(hue * 6); v = val
    p = v * (1 - sv); q = v * (1 - f * sv); t = v * (1 - (1 - f) * sv)
    r = np.choose(i, [v + 0 * p, q, p, p, t, v + 0 * p]); g = np.choose(i, [t, v + 0 * p, v + 0 * p, q, p, p]); bl = np.choose(i, [p, p, t, v + 0 * p, v + 0 * p, q])
    arr = np.dstack([r, g, bl, np.ones_like(r)]) * 255
    b.im = Image.fromarray(arr.astype(np.uint8), "RGBA"); b.d = ImageDraw.Draw(b.im)


def d_hologram():
    C = dict(pearl="#DDE6F2", vio="#7A5CFF", ink="#2A2350")
    def top(b, side, P):
        holo(b, 0 if side == "L" else 2.0); rnd = random.Random(31 if side == "L" else 32); l = b.layer()
        for _ in range(26):
            s0 = rnd.uniform(0, b.S); y0 = rnd.uniform(-0.3, 0.3); r = rnd.uniform(0.08, 0.22); a = rnd.uniform(0, 6.28)
            l.poly([(s0 + r * math.cos(a + k * 2.094), y0 + r * math.sin(a + k * 2.094)) for k in range(3)], (255, 255, 255, rnd.choice((60, 90, 130))))
        b.comp(l)
        for s0 in (1.25, b.S - 1.25):
            b.poly([(s0 - 0.28, -0.25), (s0 + 0.28, 0), (s0 - 0.28, 0.25)], hexc(C["vio"])); b.poly([(s0 - 0.17, -0.14), (s0 + 0.12, 0), (s0 - 0.17, 0.14)], hexc(C["pearl"]))
        b.text(b.S / 2 + (0.0 if side == "L" else 0), 0, "HOLO", 0.16, hexc(C["ink"], 210), font=FONTI)
        tip_caps(b, hexc(C["vio"]), 0.1)
    def base(b, P):
        holo(b, 1.0, 0.7, 0.9); b.text(b.S / 2, 0, "HOLOGRAM", 0.2, hexc(C["ink"]), font=FONTI)
    def pole(b):
        holo(b, 0.5, 0.35, 1.0, 3.0); b.rect(2.5, -1, 2.95, 1, hexc(C["vio"]))
    sw = dict(side=C["vio"], bind_main=C["pearl"], bind_acc=C["vio"], grip=C["pearl"], grip2=C["vio"], strap=C["vio"], basket=C["vio"], basket2=C["pearl"], cap=C["pearl"], logo=C["vio"])
    return top, base, pole, sw


# ------------------------------------------------------------------ Ski13 Kintsugi
def cracks(b, rnd, n, c, w, s_rng):
    for _ in range(n):
        s0 = rnd.uniform(*s_rng); y0 = rnd.choice((-E, E)) * rnd.uniform(0.3, 1.0); pts = [(s0, y0)]; a = rnd.uniform(-1, 1) + (math.pi / 2 if y0 < 0 else -math.pi / 2)
        for _ in range(rnd.randint(6, 11)):
            a += rnd.uniform(-0.7, 0.7); st = rnd.uniform(0.07, 0.18); s0 += st * math.cos(a); y0 += st * math.sin(a)
            pts.append((s0, max(-E, min(E, y0))))
            if rnd.random() < 0.25:
                bs, by = s0, y0; ba = a + rnd.choice((-1, 1)) * rnd.uniform(0.6, 1.2); bp = [(bs, by)]
                for _ in range(3): bs += 0.09 * math.cos(ba); by += 0.09 * math.sin(ba); ba += rnd.uniform(-0.5, 0.5); bp.append((bs, by))
                b.line(bp, c, w * 0.6)
        b.line(pts, c, w)


def d_kintsugi():
    C = dict(bg="#15141A", gold="#F2C14E", org="#FF7A3D", gloss="#2B2A33")
    def top(b, side, P):
        ygrad(b, [(-E, "#0E0D12"), (-0.05, C["bg"]), (0.12, C["gloss"]), (0.22, C["bg"]), (E, "#0E0D12")]); noise(b, 6, 41)
        rnd = random.Random(51 if side == "L" else 52)
        l = b.layer(); cracks(l, random.Random(51 if side == "L" else 52), 14, hexc(C["org"]), 0.05, (0, b.S)); b.comp(l, 0.03)
        cracks(b, rnd, 14, hexc(C["gold"]), 0.024, (0, b.S))
        b.circle(1.2, 0, 0.17, hexc(C["gold"])); b.circle(1.2, 0, 0.13, hexc(C["bg"])); b.text(1.2, 0, "金", 0.15, hexc(C["gold"]), font="/usr/share/fonts/truetype/dejavu/DejaVuSans-Bold.ttf") if False else b.circle(1.2, 0, 0.05, hexc(C["gold"]))
        tip_caps(b, hexc(C["gold"]), 0.08)
    def base(b, P):
        b.fill(hexc(C["gold"])); b.text(b.S / 2, 0, "KINTSUGI", 0.2, hexc(C["bg"]))
    def pole(b):
        b.fill(hexc(C["bg"])); rnd = random.Random(3)
        for _ in range(10):
            z = rnd.uniform(0.3, 2.8); b.line([(z, -0.05), (z + 0.1, 0.0), (z + 0.05, 0.05)], hexc(C["gold"]), 0.01)
        b.rect(2.6, -1, 2.95, 1, hexc(C["gold"]))
    sw = dict(side=C["gold"], bind_main=C["gloss"], bind_acc=C["gold"], grip=C["bg"], grip2=C["gold"], strap=C["gold"], basket=C["bg"], basket2=C["gold"], cap=C["gold"], logo=C["org"])
    return top, base, pole, sw


# ------------------------------------------------------------------ Ski14 Circuit Pulse
def d_circuit():
    C = dict(bg="#0E2A22", trace="#1F6B52", glow="#3DFFB5", amber="#FFB020", chip="#0A1512", pin="#C9D1DA")
    def top(b, side, P):
        b.fill(hexc(C["bg"])); rnd = random.Random(61 if side == "L" else 62)
        lines = []
        for _ in range(30):
            s0 = rnd.uniform(0, b.S); y0 = rnd.choice(np.arange(-0.32, 0.33, 0.08)); pts = [(s0, y0)]
            for _ in range(rnd.randint(2, 4)):
                if rnd.random() < 0.6: s0 += rnd.uniform(0.2, 0.7) * rnd.choice((-1, 1))
                else: d = rnd.choice((-0.08, 0.08)); s0 += abs(d) * rnd.choice((-1, 1)); y0 = max(-0.32, min(0.32, y0 + d))
                pts.append((s0, y0))
            lines.append(pts); b.line(pts, hexc(C["trace"]), 0.02); b.circle(*pts[-1], 0.03, hexc(C["trace"])); b.circle(*pts[-1], 0.012, hexc(C["bg"]))
        def pulse(l):
            for pts in lines[::3]: l.line(pts, hexc(C["glow"]), 0.018)
        glow(b, pulse, 0.025, 2)
        for s0, y0, lw in ((1.1, 0.0, 0.42), (b.S - 1.3, 0.06, 0.32), (2.4, -0.18, 0.2)):
            for k in np.arange(-lw / 2 + 0.03, lw / 2 - 0.02, 0.05):
                b.rect(s0 + k, y0 - 0.15, s0 + k + 0.02, y0 + 0.15, hexc(C["pin"]))
            b.rect(s0 - lw / 2, y0 - 0.12, s0 + lw / 2, y0 + 0.12, hexc(C["chip"]))
        b.text(1.1, 0.0, "CP-14", 0.09, hexc(C["amber"]))
        tip_caps(b, hexc(C["glow"]), 0.08)
    def base(b, P):
        b.fill(hexc(C["chip"])); b.text(b.S / 2, 0, "CIRCUIT PULSE", 0.18, hexc(C["glow"]))
    def pole(b):
        b.fill(hexc(C["bg"])); b.rect(0.3, -0.006, 2.9, 0.006, hexc(C["glow"])); b.rect(2.5, -1, 2.95, 1, hexc(C["chip"]))
    sw = dict(side=C["glow"], bind_main=C["chip"], bind_acc=C["glow"], grip=C["chip"], grip2=C["glow"], strap=C["amber"], basket=C["glow"], basket2=C["chip"], cap=C["glow"], logo=C["amber"])
    return top, base, pole, sw


# ------------------------------------------------------------------ Ski15 Afterburner
def d_afterburner():
    C = dict(bg="#E9EEF4", blue="#2E6BFF", cyan="#6FE3FF", navy="#14213D", grey="#9AA6B4")
    def top(b, side, P):
        b.sgrad([(0, "#FFFFFF"), (3, C["bg"]), (b.S, "#C9D3DE")])
        for y, w in ((0.0, 0.08), (0.14, 0.03), (-0.14, 0.03)): b.rect(0.3, y - w / 2, b.S - 0.2, y + w / 2, hexc(C["blue"] if w > 0.05 else C["navy"]))
        for k in range(3): s0 = 0.55 + k * 0.22; b.poly([(s0, 0), (s0 + 0.16, 0.3), (s0 + 0.26, 0.3), (s0 + 0.1, 0), (s0 + 0.26, -0.3), (s0 + 0.16, -0.3)], hexc(C["blue"]))
        def ex(l): l.rect(b.S - 1.6, -0.2, b.S, 0.2, hexc(C["cyan"], 170))
        glow(b, ex, 0.12)
        b.text(2.05, 0.24 if side == "L" else -0.24, "AB-15", 0.1, hexc(C["navy"]), font=FONTI)
        for s0 in (0.12, b.S - 0.12): b.rect(s0 - 0.04, -1, s0 + 0.04, 1, hexc(C["navy"]))
    def base(b, P):
        b.fill(hexc(C["navy"])); b.text(b.S / 2, 0, "AFTERBURNER", 0.2, hexc(C["cyan"]), font=FONTI)
        def ex(l): l.rect(b.S - 1.2, -0.25, b.S, 0.25, hexc(C["cyan"], 200))
        glow(b, ex, 0.1)
    def pole(b):
        b.fill(hexc(C["bg"])); b.rect(1.0, -1, 1.05, 1, hexc(C["blue"])); b.rect(2.4, -1, 2.95, 1, hexc(C["navy"])); b.rect(0, -1, 0.4, 1, hexc(C["cyan"]))
    sw = dict(side=C["navy"], bind_main=C["navy"], bind_acc=C["blue"], grip=C["navy"], grip2=C["cyan"], strap=C["blue"], basket=C["navy"], basket2=C["blue"], cap=C["navy"], logo=C["blue"], spare=C["cyan"], tipmetal="#AEB8C4")
    return top, base, pole, sw


# ------------------------------------------------------------------ Ski16 Twin Sabers
def d_sabers():
    C = dict(steel="#B8C2CC", dark="#1E2430", glow="#57E1FF", hi="#EEF3F8")
    def top(b, side, P):
        ygrad(b, [(-E, C["glow"]), (-0.32, C["hi"]), (-0.2, C["steel"]), (-0.03, "#7C8894"), (0.0, C["dark"]), (0.03, "#7C8894"), (0.2, C["steel"]), (0.32, C["hi"]), (E, C["glow"])])
        noise(b, 8, 71, 0.04)
        def edge(l):
            for y in (S.WMAX - 0.02, -(S.WMAX - 0.02)): l.line([(0, y), (b.S, y)], hexc(C["glow"]), 0.05)
        glow(b, edge, 0.03)
        for k, s0 in enumerate(np.arange(2.2, b.S - 2.1, 0.17)):  # runes along the fuller
            r = random.Random(k + (0 if side == "L" else 50))
            b.line([(s0, -0.08), (s0 + 0.06 * r.choice((-1, 1)), 0.0), (s0, 0.08)], hexc(C["glow"]), 0.014)
        b.rect(0, -1, 0.35, 1, hexc(C["dark"])); b.line([(0.35, 0), (1.3, 0)], hexc(C["glow"]), 0.03)
        b.text(b.S - 1.25, 0, "SABER", 0.12, hexc(C["dark"]), font=FONTI)
    def base(b, P):
        b.fill(hexc(C["dark"])); b.text(b.S / 2, 0, "TWIN SABERS", 0.2, hexc(C["glow"]), font=FONTI)
    def pole(b):
        ygrad(b, [(-0.05, "#7C8894"), (0, C["hi"]), (0.05, "#7C8894")]); b.rect(0.2, -0.006, 2.85, 0.006, hexc(C["glow"])); b.rect(2.85, -1, 2.95, 1, hexc(C["dark"]))
    sw = dict(side=C["dark"], steel=C["glow"], bind_main=C["dark"], bind_acc=C["glow"], grip=C["dark"], grip2=C["glow"], strap=C["glow"], basket=C["steel"], basket2=C["dark"], cap=C["glow"], logo=C["glow"], spare="#2A3240", tipmetal=C["hi"])
    return top, base, pole, sw


# ------------------------------------------------------------------ Ski17 Quartz Spire
def facets(b, rnd, cols, n=90):
    for _ in range(n):
        s0 = rnd.uniform(-0.2, b.S + 0.2); y0 = rnd.uniform(-E, E); r = rnd.uniform(0.12, 0.35); a = rnd.uniform(0, 6.28)
        b.poly([(s0 + r * math.cos(a + k * 2.2 + rnd.uniform(-0.3, 0.3)), y0 + r * 0.8 * math.sin(a + k * 2.2)) for k in range(3)], hexc(rnd.choice(cols), rnd.choice((70, 110, 150))))


def d_quartz():
    C = dict(lil="#C9A8FF", cyan="#7DE8FF", white="#FFFFFF", deep="#5B3FA8")
    def top(b, side, P):
        b.sgrad([(0, C["cyan"]), (1.6, C["lil"]), (b.S - 1.6, C["lil"]), (b.S, C["cyan"])])
        rnd = random.Random(81 if side == "L" else 82); facets(b, rnd, (C["white"], C["deep"], C["cyan"], C["lil"]))
        for _ in range(10):
            s0, y0 = rnd.uniform(0.3, b.S - 0.3), rnd.uniform(-0.28, 0.28); star_burst(b, s0, y0, 0.07, 0.015, 4, hexc(C["white"]))
        for s0 in (1.6, b.S - 1.6):
            b.poly([(s0 - 0.3, 0), (s0 - 0.08, 0.15), (s0 + 0.3, 0), (s0 - 0.08, -0.15)], hexc(C["deep"])); b.poly([(s0 - 0.2, 0), (s0 - 0.06, 0.08), (s0 + 0.18, 0), (s0 - 0.06, -0.08)], hexc(C["white"]))
    def base(b, P):
        b.fill(hexc(C["deep"])); b.text(b.S / 2, 0, "QUARTZ SPIRE", 0.19, hexc(C["cyan"]))
    def pole(b):
        b.sgrad([(0, C["cyan"]), (3.4, C["lil"])]); b.rect(2.6, -1, 2.95, 1, hexc(C["deep"]))
    sw = dict(side=C["deep"], bind_main=C["deep"], bind_acc=C["cyan"], grip=C["deep"], grip2=C["cyan"], strap=C["lil"], basket=C["lil"], basket2=C["cyan"], cap=C["white"], logo=C["cyan"], spare=C["lil"])
    return top, base, pole, sw


# ------------------------------------------------------------------ Ski18 Wyrmbone
def d_wyrm():
    C = dict(bone="#EDE3CF", brown="#3A2A22", ember="#FF5A1F", shade="#B9A98C")
    def top(b, side, P):
        ygrad(b, [(-E, C["shade"]), (-0.15, C["bone"]), (0.15, C["bone"]), (E, C["shade"])]); noise(b, 16, 91, 0.03)
        for s0 in np.arange(0.6, b.S - 0.5, 0.32):  # ribs
            for k in (1, -1):
                b.line([(s0, 0.05 * k), (s0 + 0.08, 0.2 * k), (s0 + 0.2, 0.33 * k)], hexc(C["brown"]), 0.05)
        for s0 in np.arange(0.5, b.S - 0.4, 0.32): b.ellipse(s0, 0, 0.11, 0.07, hexc(C["brown"])); b.ellipse(s0, 0, 0.07, 0.04, hexc(C["shade"]))
        def emb(l):
            for s0 in (1.3, b.S - 1.3):
                for k in range(3): l.line([(s0 - 0.25 + k * 0.17, -0.12), (s0 - 0.17 + k * 0.17, 0), (s0 - 0.25 + k * 0.17, 0.12)], hexc(C["ember"]), 0.03)
        glow(b, emb, 0.03)
        tip_caps(b, hexc(C["brown"]), 0.1)
    def base(b, P):
        b.fill(hexc(C["brown"])); b.text(b.S / 2, 0, "WYRMBONE", 0.2, hexc(C["ember"]), font=FONTI)
    def pole(b):
        b.fill(hexc(C["bone"])); noise(b, 14, 5, 0.2)
        for z in np.arange(0.3, 2.9, 0.35): b.rect(z, -1, z + 0.06, 1, hexc(C["shade"]))
        b.rect(2.6, -1, 2.95, 1, hexc(C["brown"]))
    sw = dict(side=C["brown"], bind_main=C["brown"], bind_acc=C["ember"], grip=C["brown"], grip2=C["ember"], strap=C["shade"], basket=C["bone"], basket2=C["brown"], cap=C["brown"], logo=C["ember"], spare=C["bone"], tipmetal=C["bone"])
    return top, base, pole, sw


# ------------------------------------------------------------------ Ski19 Turbo Livery
def d_livery():
    C = dict(white="#FFFFFF", red="#E1251B", navy="#0A2A6B", grey="#C9D1DA", yel="#FFC21A")
    def top(b, side, P):
        b.fill(hexc(C["white"]))
        for y0, y1, col in ((0.07, 0.17, C["red"]), (-0.17, -0.07, C["red"]), (0.19, 0.22, C["navy"]), (-0.22, -0.19, C["navy"])): b.rect(0, y0, b.S, y1, hexc(col))
        cell = 0.075  # chequer at tail
        for i, s0 in enumerate(np.arange(b.S - 0.9, b.S, cell)):
            for j, y in enumerate(np.arange(-E, E, cell)): b.rect(s0, y, s0 + cell, y + cell, hexc(C["navy"] if (i + j) % 2 else C["white"]))
        b.circle(1.25, 0, 0.27, hexc(C["navy"])); b.circle(1.25, 0, 0.22, hexc(C["white"])); b.text(1.25, 0, "19", 0.26, hexc(C["red"]), font=FONTI)
        for s0, txt, col in ((2.1, "TURBO", C["navy"]), (b.S - 1.6, "APEX", C["red"])):
            b.rect(s0 - 0.3, 0.24, s0 + 0.3, 0.34, hexc(C["yel"])); b.text(s0, 0.29, txt, 0.07, hexc(col), font=FONTI)
            b.rect(s0 - 0.3, -0.34, s0 + 0.3, -0.24, hexc(C["navy"])); b.text(s0, -0.29, "NITRO X", 0.06, hexc(C["white"]), font=FONTI)
        tip_caps(b, hexc(C["red"]), 0.14)
    def base(b, P):
        b.fill(hexc(C["red"])); b.text(b.S / 2, 0, "TURBO LIVERY", 0.2, hexc(C["white"]), font=FONTI)
    def pole(b):
        b.fill(hexc(C["white"])); b.rect(1.2, -1, 1.5, 1, hexc(C["red"]))
        cell = 0.05
        for i, z in enumerate(np.arange(2.45, 2.95, cell)):
            for j, y in enumerate(np.arange(-0.05, 0.05, cell / 2)): b.rect(z, y, z + cell, y + cell / 2, hexc(C["navy"] if (i + j) % 2 else C["white"]))
    sw = dict(side=C["navy"], bind_main=C["navy"], bind_acc=C["red"], grip="#151A26", grip2=C["red"], strap=C["red"], basket=C["red"], basket2=C["navy"], cap=C["yel"], logo=C["red"])
    return top, base, pole, sw


T.DESIGNS.update({"Ski09": d_chrome_flame, "Ski10": d_toxic, "Ski11": d_royal, "Ski12": d_hologram, "Ski13": d_kintsugi, "Ski14": d_circuit,
                  "Ski15": d_afterburner, "Ski16": d_sabers, "Ski17": d_quartz, "Ski18": d_wyrm, "Ski19": d_livery})

if __name__ == "__main__":
    out = sys.argv[1]; os.makedirs(out, exist_ok=True)
    for i in (sys.argv[2:] or [p["Id"] for p in S.PAIRS2]): print(T.paint(i, out))
