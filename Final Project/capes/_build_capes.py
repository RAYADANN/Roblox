from pathlib import Path

import numpy as np
from PIL import Image, ImageDraw, ImageFilter, ImageFont

SRC = Path(
    r"C:\Users\59045\.cursor\projects\c-Projects-Roblox-Final-Project\assets"
    r"\c__Users_59045_AppData_Roaming_Cursor_User_workspaceStorage_57293646d149172d89a9c63563659922_images_image-decdd309-40e5-4341-906e-bdaa4f649648.jpg"
)
OUT = Path(r"C:\Projects\Roblox\Final Project\capes")
OUT.mkdir(parents=True, exist_ok=True)

COLORS = {
    "Orange": (255, 122, 32),
    "Blue": (46, 118, 255),
    "Purple": (154, 64, 232),
    "Green": (28, 176, 62),
    "Cyan": (18, 206, 224),
    "Lime": (148, 226, 36),
    "Pink": (255, 72, 164),
    "Red": (228, 36, 48),
    "Yellow": (255, 204, 32),
}


def extract(path: Path) -> Image.Image:
    im = Image.open(path).convert("RGBA")
    arr = np.array(im)
    r = arr[:, :, 0].astype(np.int16)
    g = arr[:, :, 1].astype(np.int16)
    b = arr[:, :, 2].astype(np.int16)
    bg = (r < 6) & (g < 6) & (b < 8)
    h, w = bg.shape
    seen = np.zeros((h, w), dtype=bool)
    stack = []
    ys, xs = np.where(bg)
    edge = (xs == 0) | (ys == 0) | (xs == w - 1) | (ys == h - 1)
    for x, y in zip(xs[edge].tolist(), ys[edge].tolist()):
        if seen[y, x]:
            continue
        seen[y, x] = True
        stack.append((x, y))
    while stack:
        x, y = stack.pop()
        for nx, ny in ((x - 1, y), (x + 1, y), (x, y - 1), (x, y + 1)):
            if nx < 0 or ny < 0 or nx >= w or ny >= h or seen[ny, nx] or not bg[ny, nx]:
                continue
            seen[ny, nx] = True
            stack.append((nx, ny))
    arr[seen, 3] = 0
    out = Image.fromarray(arr, "RGBA")
    return out.crop(out.getbbox())


def body_mask(arr: np.ndarray) -> tuple[np.ndarray, np.ndarray]:
    rgb = arr[:, :, :3].astype(np.float32)
    alpha = arr[:, :, 3] > 20
    luma = rgb[:, :, 0] * 0.299 + rgb[:, :, 1] * 0.587 + rgb[:, :, 2] * 0.114
    outline = alpha & (luma < 55)
    body = alpha & ~outline
    return body, luma


def shade(luma: np.ndarray, body: np.ndarray, target: tuple[int, int, int]) -> np.ndarray:
    vals = luma[body]
    lo = float(np.percentile(vals, 4))
    hi = float(np.percentile(vals, 99))
    t = np.clip((luma - lo) / max(hi - lo, 1.0), 0.0, 1.0)
    shadow = np.array(target, dtype=np.float32) * 0.38
    mid = np.array(target, dtype=np.float32)
    high = mid * 0.28 + np.array([255, 255, 255], dtype=np.float32) * 0.72
    color = np.where(t[..., None] < 0.55, 
                     shadow + (mid - shadow) * (t[..., None] / 0.55),
                     mid + (high - mid) * ((t[..., None] - 0.55) / 0.45))
    return np.clip(color, 0, 255)


def paint(base: Image.Image, rgb: np.ndarray, body: np.ndarray) -> Image.Image:
    arr = np.array(base)
    arr[body, :3] = rgb[body].astype(np.uint8)
    return Image.fromarray(arr, "RGBA")


def recolor(base: Image.Image, target: tuple[int, int, int]) -> Image.Image:
    arr = np.array(base)
    body, luma = body_mask(arr)
    return paint(base, shade(luma, body, target), body)


def make_black(base: Image.Image) -> Image.Image:
    arr = np.array(base)
    body, luma = body_mask(arr)
    vals = luma[body]
    lo = float(np.percentile(vals, 4))
    hi = float(np.percentile(vals, 99))
    t = np.clip((luma - lo) / max(hi - lo, 1.0), 0.0, 1.0)
    val = 8 + t * 46
    rgb = np.stack([val * 0.92, val * 0.94, val], axis=2)
    return paint(base, rgb, body)


def make_rainbow(base: Image.Image) -> Image.Image:
    arr = np.array(base)
    body, luma = body_mask(arr)
    h, w = luma.shape
    xs = np.arange(w)[None, :].repeat(h, axis=0)
    cols = np.where(body.any(axis=0))[0]
    left, right = int(cols[0]), int(cols[-1])
    u = np.clip((xs - left) / max(right - left, 1), 0.0, 1.0)
    vals = luma[body]
    lo = float(np.percentile(vals, 4))
    hi = float(np.percentile(vals, 99))
    t = np.clip((luma - lo) / max(hi - lo, 1.0), 0.0, 1.0)

    hue = u * 0.86
    sat = np.full_like(luma, 0.86)
    val = 0.48 + 0.50 * t
    h6 = hue * 6.0
    sector = np.floor(h6).astype(np.int32) % 6
    f = h6 - np.floor(h6)
    p = val * (1 - sat)
    q = val * (1 - f * sat)
    tv = val * (1 - (1 - f) * sat)
    rgb = np.zeros((*luma.shape, 3), dtype=np.float32)
    for index, (c0, c1, c2) in enumerate(
        ((val, tv, p), (q, val, p), (p, val, tv), (p, q, val), (tv, p, val), (val, p, q))
    ):
        mask = sector == index
        rgb[:, :, 0] = np.where(mask, c0, rgb[:, :, 0])
        rgb[:, :, 1] = np.where(mask, c1, rgb[:, :, 1])
        rgb[:, :, 2] = np.where(mask, c2, rgb[:, :, 2])
    return paint(base, rgb * 255.0, body)


def make_67(base: Image.Image) -> Image.Image:
    cape = recolor(base, (70, 168, 255))
    arr = np.array(cape)
    body, luma = body_mask(arr)
    overlay = Image.new("RGBA", cape.size, (0, 0, 0, 0))
    draw = ImageDraw.Draw(overlay)
    w, h = cape.size
    cols = np.where(body.any(axis=1))[0]
    top, bot = int(cols[0]), int(cols[-1])
    # Stars sit on the upper cloth, the number sits in the middle.
    rng = np.random.default_rng(67)
    for _ in range(14):
        y = int(rng.integers(top + 30, top + int((bot - top) * 0.42)))
        row = np.where(body[y])[0]
        if len(row) < 40:
            continue
        x = int(rng.integers(int(row[8]), int(row[-8])))
        s = int(rng.integers(10, 18))
        star(draw, x, y, s, (255, 255, 255, 230))
    font = ImageFont.truetype(r"C:\Windows\Fonts\ariblk.ttf", int(h * 0.34))
    text = "67"
    box = draw.textbbox((0, 0), text, font=font)
    tw, th = box[2] - box[0], box[3] - box[1]
    cx, cy = w // 2 - tw // 2, int(top + (bot - top) * 0.46) - th // 2
    for dx in range(-6, 7):
        for dy in range(-6, 7):
            if dx * dx + dy * dy <= 36:
                draw.text((cx + dx, cy + dy), text, font=font, fill=(18, 48, 110, 255))
    draw.text((cx, cy), text, font=font, fill=(244, 252, 255, 255))
    # Keep decoration on the cloth only.
    cloth = Image.fromarray(np.dstack([
        np.full(arr.shape[:2], 255, np.uint8),
        np.full(arr.shape[:2], 255, np.uint8),
        np.full(arr.shape[:2], 255, np.uint8),
        np.where(body, 255, 0).astype(np.uint8),
    ]))
    overlay = Image.composite(overlay, Image.new("RGBA", cape.size, (0, 0, 0, 0)), cloth.getchannel("A"))
    cape.alpha_composite(overlay)
    return cape


def star(draw: ImageDraw.ImageDraw, x: int, y: int, r: int, fill) -> None:
    pts = []
    for i in range(8):
        ang = np.deg2rad(-90 + i * 45)
        rad = r if i % 2 == 0 else r * 0.38
        pts.append((x + rad * np.cos(ang), y + rad * np.sin(ang)))
    draw.polygon(pts, fill=fill)


def fit(im: Image.Image, size: int = 1024, padding: int = 36) -> Image.Image:
    canvas = Image.new("RGBA", (size, size), (0, 0, 0, 0))
    box = size - padding * 2
    scale = min(box / im.width, box / im.height)
    nw, nh = max(1, int(im.width * scale)), max(1, int(im.height * scale))
    resized = im.resize((nw, nh), Image.Resampling.LANCZOS)
    canvas.alpha_composite(resized, ((size - nw) // 2, (size - nh) // 2))
    return canvas


def main() -> None:
    base = extract(SRC)
    icons = {"White": base.copy()}
    for name, color in COLORS.items():
        icons[name] = recolor(base, color)
    icons["Black"] = make_black(base)
    icons["Rainbow"] = make_rainbow(base)
    icons["67"] = make_67(base)

    names = ["White", "Orange", "Blue", "Purple", "Green", "Cyan", "Lime", "Pink", "Red", "Yellow", "Black", "Rainbow", "67"]
    for name in names:
        icons[name] = fit(icons[name])
        icons[name].save(OUT / f"cape_{name}.png")

    sheet = Image.new("RGBA", (1024 * 5, 1024 * 3), (214, 214, 214, 255))
    for i, name in enumerate(names):
        thumb = icons[name].resize((340, 340), Image.Resampling.LANCZOS)
        sheet.alpha_composite(thumb, ((i % 5) * 360 + 10, (i // 5) * 360 + 10))
    sheet.convert("RGB").save(OUT / "_sheet.png")
    print("base", base.size)
    print("saved", len(names))


if __name__ == "__main__":
    main()
