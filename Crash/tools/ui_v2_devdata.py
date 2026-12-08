#!/usr/bin/env python3
"""DEV ONLY: UI Style V2 preview pipeline (no Roblox upload needed).

Run from the repo root:  python3 tools/ui_v2_devdata.py [name ...]

1. Writes src/client/ui/v2/devdata/<name>.luau (gitignored): downsized pixels for
   DevImageLoader -> EditableImage. Format "rle": quantized palette + run-length, base64.
2. Writes src/client/ui/v2/IconMetrics.luau (committed): the painted-content box and
   coverage of every icon PNG, used by components/Icon for optical sizing. These numbers
   come from the full-size source PNG, so they stay valid after the real asset upload.
3. Window frame as native-resolution 9-slice pieces (ui-fixes, 01.11). Roblox downsizes
   any uploaded image above 1024 px, so the 1672x941 panel_window.png would lose 40 % of its
   pixels and look soft next to the crisp close X. It is cut into 6 border pieces (corners +
   edges, each <= 1024 px, 1 px overlap so no seam) at NATIVE resolution; the flat middle of
   the well is not an image at all (a Frame with the measured well colour), so it stays sharp
   at any size. Writes assets/ui/panel/*.png (to upload) + src/client/ui/v2/PanelPieces.luau
   (committed: piece rectangles in art pixels + measured well colours).
   The window close X (assets/ui/panel/win_close.png) is resampled from icon_close.png to the
   frame's pixel density (Tokens.Window.closeSize / artScale), so the X and the frame are drawn
   with the same source-pixels-per-screen-pixel at every resolution: equally crisp.
"""
import base64
import os
import struct
import sys

from PIL import Image

ROOT = os.getcwd()
ICONS = os.path.join(ROOT, "assets", "icons")
UI = os.path.join(ROOT, "assets", "ui")
OUT = os.path.join(ROOT, "src", "client", "ui", "v2", "devdata")
METRICS = os.path.join(ROOT, "src", "client", "ui", "v2", "IconMetrics.luau")

ICON_NAMES = [
    "icon_shop", "icon_cases", "icon_garage", "icon_rebirth", "icon_daily", "icon_rewards",
    "icon_weekly", "icon_settings", "icon_index", "icon_close", "icon_cash", "icon_bone",
    "icon_depth", "icon_x2cash", "icon_robux",
]
# name -> (source path, dev width, dev height)
JOBS = {n: (os.path.join(ICONS, n + ".png"), 160, 160) for n in ICON_NAMES}
JOBS["icon_robux"] = (os.path.join(ICONS, "icon_robux.png"), 128, 128)  # only ever shown <= 40 units
for r in ["common", "uncommon", "rare", "epic", "legendary", "mythic", "exclusive"]:
    JOBS["card_" + r] = (os.path.join(UI, "card_%s.png" % r), 192, 192)
PANEL_DIR = os.path.join(UI, "panel")
PIECES_LUAU = os.path.join(ROOT, "src", "client", "ui", "v2", "PanelPieces.luau")
PANEL_SRC = os.path.join(UI, "panel_window.png")
# 9-slice cut of panel_window.png (art px). Corners/edges keep all bolts, studs, the header and
# the inner shadow of the well; CENTER is the flat well (std dev 1.5/255) drawn as a Frame.
CUT_X = 836  # top/bottom split (each half <= 1024 px wide)
TOP_B, BOT_T = 270, 800  # top border bottom, bottom border top (inner shadow included)
LEFT_R, RIGHT_L = 160, 1505  # left border right edge, right border left edge
OV = 1  # overlap between neighbouring pieces (hides sub-pixel seams)
PIECES = [  # name, x0, y0, x1, y1 (end exclusive)
    ("panel_tl", 0, 0, CUT_X + OV, TOP_B + OV),
    ("panel_tr", CUT_X - OV, 0, 1672, TOP_B + OV),
    ("panel_l", 0, TOP_B - OV, LEFT_R + OV, BOT_T + OV),
    ("panel_r", RIGHT_L - OV, TOP_B - OV, 1672, BOT_T + OV),
    ("panel_bl", 0, BOT_T - OV, CUT_X + OV, 941),
    ("panel_br", CUT_X - OV, BOT_T - OV, 1672, 941),
]
for _n, _x0, _y0, _x1, _y1 in PIECES:
    JOBS[_n] = (os.path.join(PANEL_DIR, _n + ".png"), None, None)
# window close X at the frame's density: closeSize 80 units / artScale 0.655 = 122 art px for
# the painted content (content box 0.8166 of the canvas) -> 150 px canvas
CLOSE_UNITS, ART_SCALE = 80, 0.655
JOBS["icon_close"] = (os.path.join(PANEL_DIR, "win_close.png"), None, None)
for b in ["btn_green", "btn_red", "btn_yellow"]:
    JOBS[b] = (os.path.join(UI, b + ".png"), 434, 145)
for f in ["fx_glow", "fx_rays", "fx_sparkle"]:
    JOBS[f] = (os.path.join(UI, f + ".png"), None, None)


def resize(im, w, h):
    im = im.convert("RGBA")
    if w is None:
        return im
    # premultiplied resize: no dark fringes on transparent edges
    return im.convert("RGBa").resize((w, h), Image.LANCZOS).convert("RGBA")


def quantize(p):
    # 32 levels per colour channel, 17 alpha levels: invisible at UI sizes, ~5x smaller
    r, g, b, a = p
    a = min(255, (a + 8) // 16 * 16)
    if a == 0:
        return (0, 0, 0, 0)
    return (r // 8 * 8, g // 8 * 8, b // 8 * 8, a)


def rle(im):
    """Palette (quantized RGBA) + (index, run) pairs."""
    px = list(im.getdata())
    pal, idx = {}, []
    for p in px:
        p = quantize(p)
        if p not in pal:
            pal[p] = len(pal)
        idx.append(pal[p])
    wide = len(pal) > 255
    out = bytearray()
    i = 0
    while i < len(idx):
        j = i
        while j < len(idx) and idx[j] == idx[i] and j - i < 255:
            j += 1
        out += struct.pack(">HB" if wide else ">BB", idx[i], j - i)
        i = j
    palb = bytearray()
    for p in sorted(pal, key=pal.get):
        palb += bytes(p)
    return len(pal), wide, base64.b64encode(bytes(palb)).decode(), base64.b64encode(bytes(out)).decode()


def panel_pieces():
    """Cut panel_window.png into native-res 9-slice pieces + resample the window close X."""
    os.makedirs(PANEL_DIR, exist_ok=True)
    im = Image.open(PANEL_SRC).convert("RGBA")
    for n, x0, y0, x1, y1 in PIECES:
        piece = im.crop((x0, y0, x1, y1))
        assert piece.size[0] <= 1024 and piece.size[1] <= 1024, n
        piece.save(os.path.join(PANEL_DIR, n + ".png"))
    # flat well colour (top / bottom rows of the centre, for a 2-stop gradient)
    px = im.load()
    def avg(y0, y1):
        acc, n = [0, 0, 0], 0
        for y in range(y0, y1):
            for x in range(LEFT_R + 20, RIGHT_L - 20, 7):
                r, g, b, _a = px[x, y]
                acc[0] += r; acc[1] += g; acc[2] += b; n += 1
        return tuple(round(c / n) for c in acc)
    top, bot = avg(TOP_B, TOP_B + 40), avg(BOT_T - 40, BOT_T)
    # window close X at the frame's pixel density
    ci = Image.open(os.path.join(ICONS, "icon_close.png")).convert("RGBA")
    a = ci.getchannel("A").point(lambda v: 255 if v > 40 else 0)
    bx0, by0, bx1, by1 = a.getbbox()
    content = max(bx1 - bx0, by1 - by0) / float(ci.size[0])
    cpx = int(round(CLOSE_UNITS / ART_SCALE / content))
    resize(ci, cpx, cpx).save(os.path.join(PANEL_DIR, "win_close.png"))
    lines = [
        "--!strict",
        "-- GENERATED by tools/ui_v2_devdata.py from assets/ui/panel_window.png. Do not edit.",
        "-- Native-resolution 9-slice of the window frame: border pieces (art px rectangles, end",
        "-- exclusive, 1 px overlap) + the measured flat well colour drawn as a Frame in the middle.",
        "return {",
        "    w = %d," % im.size[0],
        "    h = %d," % im.size[1],
        "    pieces = {",
    ]
    for n, x0, y0, x1, y1 in PIECES:
        lines.append("        { name = \"%s\", x0 = %d, y0 = %d, x1 = %d, y1 = %d }," % (n, x0, y0, x1, y1))
    lines += [
        "    },",
        "    center = { x0 = %d, y0 = %d, x1 = %d, y1 = %d }," % (LEFT_R - 2, TOP_B - 2, RIGHT_L + 2, BOT_T + 2),
        "    wellTop = Color3.fromRGB(%d, %d, %d)," % top,
        "    wellBottom = Color3.fromRGB(%d, %d, %d)," % bot,
        "    closePx = %d, -- win_close.png canvas" % cpx,
        "}",
    ]
    with open(PIECES_LUAU, "w") as f:
        f.write("\n".join(lines) + "\n")
    print("wrote panel pieces + win_close %dpx, well %s -> %s" % (cpx, top, bot))


def emit(name, src, w, h):
    im = resize(Image.open(src), w, h)
    n, wide, pal, data = rle(im)
    W, H = im.size
    with open(os.path.join(OUT, name + ".luau"), "w") as f:
        f.write("-- GENERATED by tools/ui_v2_devdata.py (gitignored, dev only). %s. Do not edit.\n"
                % os.path.relpath(src, ROOT).replace("\\", "/"))
        f.write("return { w = %d, h = %d, format = \"rle\", wide = %s, colors = %d,\n"
                "  palette = [==[%s]==],\n  data = [==[%s]==] }\n"
                % (W, H, "true" if wide else "false", n, pal, data))
    print("%-16s %4dx%-4d colors=%5d bytes=%d" % (name, W, H, n, len(pal) + len(data)))


def metrics():
    lines = [
        "--!strict",
        "-- GENERATED by tools/ui_v2_devdata.py from assets/icons/*.png. Do not edit by hand.",
        "-- Painted-content box of each icon (fractions of the PNG canvas) and its alpha",
        "-- coverage. components/Icon uses it so every icon has the same visual mass and is",
        "-- centred on its painted content, not on the canvas.",
        "export type Metric = { cx: number, cy: number, w: number, h: number, cov: number }",
        "return {",
    ]
    for n in ICON_NAMES:
        im = Image.open(os.path.join(ICONS, n + ".png")).convert("RGBA")
        a = im.getchannel("A").point(lambda v: 255 if v > 40 else 0)
        W, H = im.size
        x0, y0, x1, y1 = a.getbbox()
        cov = a.histogram()[255] / float(W * H)
        lines.append("    %s = { cx = %.4f, cy = %.4f, w = %.4f, h = %.4f, cov = %.4f },"
                     % (n, (x0 + x1) / 2 / W, (y0 + y1) / 2 / H, (x1 - x0) / W, (y1 - y0) / H, cov))
    lines.append("} :: { [string]: Metric }")
    with open(METRICS, "w") as f:
        f.write("\n".join(lines) + "\n")
    print("wrote", os.path.relpath(METRICS, ROOT))


if __name__ == "__main__":
    os.makedirs(OUT, exist_ok=True)
    panel_pieces()
    names = sys.argv[1:] or list(JOBS)
    for n in names:
        src, w, h = JOBS[n]
        if os.path.exists(src):
            emit(n, src, w, h)
        else:
            print("missing", src)
    metrics()
