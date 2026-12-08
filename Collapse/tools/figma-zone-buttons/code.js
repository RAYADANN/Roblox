// Clone NormalButton (node 3:80) into zone-colored copies.
// Colors from Collapse ZoneConfig FloorRgb / WallRgb.

const SOURCE_ID = "3:80";

const ZONES = [
  {
    name: "Meadow",
    floor: { r: 70 / 255, g: 175 / 255, b: 95 / 255 },
    wall: { r: 52 / 255, g: 138 / 255, b: 74 / 255 },
  },
  {
    name: "Frost",
    floor: { r: 175 / 255, g: 220 / 255, b: 245 / 255 },
    wall: { r: 130 / 255, g: 185 / 255, b: 225 / 255 },
  },
  {
    name: "Canyon",
    floor: { r: 210 / 255, g: 140 / 255, b: 85 / 255 },
    wall: { r: 165 / 255, g: 100 / 255, b: 58 / 255 },
  },
  {
    name: "Inferno",
    floor: { r: 145 / 255, g: 42 / 255, b: 42 / 255 },
    wall: { r: 95 / 255, g: 28 / 255, b: 28 / 255 },
  },
  {
    name: "Void",
    floor: { r: 88 / 255, g: 42 / 255, b: 145 / 255 },
    wall: { r: 48 / 255, g: 22 / 255, b: 88 / 255 },
  },
];

function solidPaint(rgb, opacity) {
  return {
    type: "SOLID",
    color: { r: rgb.r, g: rgb.g, b: rgb.b },
    opacity: opacity == null ? 1 : opacity,
  };
}

function isSolid(paint) {
  return paint && paint.type === "SOLID" && paint.visible !== false;
}

function collectSolids(node, out) {
  if ("fills" in node && Array.isArray(node.fills)) {
    for (const p of node.fills) {
      if (isSolid(p)) out.push(p.color);
    }
  }
  if ("strokes" in node && Array.isArray(node.strokes)) {
    for (const p of node.strokes) {
      if (isSolid(p)) out.push(p.color);
    }
  }
  if ("children" in node) {
    for (const child of node.children) collectSolids(child, out);
  }
}

function avgColor(colors) {
  if (colors.length === 0) return { r: 0.5, g: 0.5, b: 0.5 };
  let r = 0;
  let g = 0;
  let b = 0;
  for (const c of colors) {
    r += c.r;
    g += c.g;
    b += c.b;
  }
  const n = colors.length;
  return { r: r / n, g: g / n, b: b / n };
}

function dist(a, b) {
  const dr = a.r - b.r;
  const dg = a.g - b.g;
  const db = a.b - b.b;
  return Math.sqrt(dr * dr + dg * dg + db * db);
}

function remapPaints(paints, primary, floor, wall) {
  if (!Array.isArray(paints)) return paints;
  return paints.map((p) => {
    if (!isSolid(p)) return p;
    const target = dist(p.color, primary) < 0.35 ? floor : wall;
    return solidPaint(target, p.opacity);
  });
}

function recolorNode(node, primary, floor, wall) {
  if ("fills" in node && Array.isArray(node.fills)) {
    node.fills = remapPaints(node.fills, primary, floor, wall);
  }
  if ("strokes" in node && Array.isArray(node.strokes)) {
    node.strokes = remapPaints(node.strokes, primary, floor, wall);
  }
  if ("children" in node) {
    for (const child of node.children) recolorNode(child, primary, floor, wall);
  }
}

async function main() {
  const source = await figma.getNodeByIdAsync(SOURCE_ID);
  if (!source || !("clone" in source)) {
    figma.notify("NormalButton (3:80) not found — open that page and re-run", {
      error: true,
    });
    figma.closePlugin();
    return;
  }

  const solids = [];
  collectSolids(source, solids);
  const primary = avgColor(solids);

  const gap = ("width" in source ? source.width : 120) + 24;
  const baseX = "x" in source ? source.x : 0;
  const baseY = "y" in source ? source.y : 0;

  const created = [];
  for (let i = 0; i < ZONES.length; i++) {
    const zone = ZONES[i];
    const copy = source.clone();
    copy.name = zone.name + "Button";
    if ("x" in copy) copy.x = baseX + gap * (i + 1);
    if ("y" in copy) copy.y = baseY;
    recolorNode(copy, primary, zone.floor, zone.wall);
    created.push(copy);
  }

  figma.currentPage.selection = created;
  figma.viewport.scrollAndZoomIntoView(created);
  figma.notify("Created: " + created.map((n) => n.name).join(", "));
  figma.closePlugin();
}

main();
