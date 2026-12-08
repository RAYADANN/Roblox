ROOTNAME = "CrownComet"
# ---------- dimensions ----------
FY, FR, FX, FW = 2.15, 0.62, 1.50, 0.56   # front wheel: y, radius, x, width
RY, RR, RX, RW = -2.00, 0.84, 1.62, 0.82  # rear wheel

# ---------- main gold shell ----------
body_secs = [
 ( 3.28, 1.10, 0.46, 0.60),
 ( 3.20, 1.80, 0.40, 0.74),
 ( 2.95, 2.08, 0.37, 0.84),
 ( 2.45, 2.20, 0.36, 0.94),
 ( 1.85, 2.24, 0.36, 1.04),
 ( 1.20, 2.24, 0.36, 1.12),
 ( 0.50, 2.20, 0.36, 1.16),
 (-0.20, 2.20, 0.36, 1.18),
 (-0.90, 2.24, 0.36, 1.22),
 (-1.60, 2.28, 0.36, 1.24),
 (-2.30, 2.26, 0.37, 1.22),
 (-2.85, 2.16, 0.40, 1.16),
 (-3.08, 1.96, 0.44, 1.08),
 (-3.18, 1.50, 0.50, 0.98),
]
add("gold", loft("Body", body_secs, M["gold"], n=32))

# violet hood stripe + cyan centre line (sits on top centreline)
def top_at(y):
    for (y0, w0, b0, t0), (y1, w1, b1, t1) in zip(body_secs, body_secs[1:]):
        if y1 <= y <= y0:
            k = (y - y0)/(y1 - y0); return t0 + (t1-t0)*k
    return body_secs[-1][3]
ys = [3.12, 2.9, 2.5, 2.1, 1.7, 1.35, 1.1]
add("violet", loft("HoodStripe", [(y, 0.70 if y < 3.0 else 0.5, top_at(y)-0.06, top_at(y)+0.028) for y in ys], M["violet"], n=24, et=6, eb=6))
add("glow", loft("HoodLine", [(y, 0.12, top_at(y)-0.02, top_at(y)+0.05) for y in ys[1:]], M["glow"], n=12, et=4, eb=4))

# ---------- cockpit canopy ----------
bm = bmesh.new()
bmesh.ops.create_uvsphere(bm, u_segments=20, v_segments=10, radius=1.0)
for v in list(bm.verts):
    if v.co.z < -0.15: pass
for v in bm.verts:
    v.co = Vector((v.co.x*0.78, v.co.y*1.30, v.co.z*0.55))
    if v.co.y > 0: v.co.z *= 1.0 - 0.25*(v.co.y/1.30)  # sloped windshield
can = obj_from_bm("Canopy", bm); can.location = (0, 0.05, 1.12)
add("glass", finish(can, M["glass"], 0))
# gold canopy rim
add("gold", lathe("CanopyRimTmp", [(0.80, -0.06), (0.86, 0.0), (0.80, 0.06)], M["gold"], segs=28, closed=True))
rim = parts["gold"][-1]
rim.rotation_euler = (0, math.radians(90), 0); rim.scale = (1, 1.0, 1.0)
bpy.context.view_layer.update()
me = rim.data
for v in me.vertices:   # lathe is around X; rotate into a horizontal ellipse ring
    x, y, z = v.co
    v.co = Vector((z*0.98, y*1.6, x))
rim.rotation_euler = (0, 0, 0); rim.location = (0, 0.05, 1.13); rim.name = "CanopyRim"

# ---------- chassis / underside ----------
add("dark", rbox("Floor", (2.0, 6.0, 0.22), (0, -0.05, 0.36), M["dark"], bev=0.08))
add("violet", rbox("Splitter", (2.5, 0.62, 0.09), (0, 3.02, 0.33), M["violet"], bev=0.04))
add("violet", rbox("SplitterFin", (0.09, 0.5, 0.26), (1.22, 2.98, 0.44), M["violet"], bev=0.035), mirror=True)
add("violet", rbox("Diffuser", (1.9, 0.55, 0.28), (0, -2.95, 0.48), M["violet"], bev=0.05))
for i, x in enumerate((-0.6, -0.2, 0.2, 0.6)):
    add("dark", rbox(f"DiffFin{i}", (0.06, 0.5, 0.26), (x, -3.12, 0.44), M["dark"], bev=0.02))

# ---------- headlights (slanted "eyes") ----------
add("head", extrude_poly("Headlight", [(0.0, 0.0), (0.62, 0.05), (0.56, 0.16), (0.04, 0.13)], 0.12, M["head"], plane='XZ', loc=(0.22, 3.12, 0.66), bev=0.025), mirror=True)
add("violet", extrude_poly("HeadlightBrow", [(-0.02, 0.12), (0.66, 0.15), (0.60, 0.24), (0.02, 0.21)], 0.16, M["violet"], plane='XZ', loc=(0.20, 3.08, 0.66), bev=0.025), mirror=True)
for o in parts["head"] + parts["violet"][-2:]:
    pass

# ---------- side pods (violet) with glowing intake strip ----------
pod = [(1.45, 0.30, 0.42, 0.72), (1.30, 0.50, 0.40, 0.88), (0.6, 0.56, 0.38, 0.95), (-0.4, 0.58, 0.38, 0.98), (-1.05, 0.52, 0.40, 0.95), (-1.16, 0.34, 0.44, 0.85)]
add("violet", loft("SidePod", [(y, w, zb, zt, 1.18) for (y, w, zb, zt) in pod], M["violet"], n=24, et=3.0, eb=5), mirror=True)
add("glow", rbox("PodStrip", (0.06, 2.1, 0.09), (1.475, 0.15, 0.70), M["glow"], bev=0.025, rot=(math.radians(-3), 0, 0)), mirror=True)
add("dark", rbox("PodIntake", (0.30, 0.10, 0.30), (1.20, 1.36, 0.67), M["dark"], bev=0.04), mirror=True)

# ---------- fenders (gold arches over wheels) ----------
add("gold", arc_sweep("FenderF", FY, FR, FX - 0.02, FR + 0.13, 8, 172, FW + 0.20, 0.13, M["gold"], steps=8), mirror=True)
add("gold", arc_sweep("FenderR", RY, RR, RX - 0.03, RR + 0.14, 14, 166, RW + 0.22, 0.15, M["gold"], steps=8), mirror=True)
add("glow", arc_sweep("FenderRGlow", RY, RR, RX + RW/2 + 0.085, RR + 0.14, 30, 150, 0.035, 0.05, M["glow"], n=6, steps=8), mirror=True)
add("glow", arc_sweep("FenderFGlow", FY, FR, FX + FW/2 + 0.085, FR + 0.13, 30, 150, 0.035, 0.05, M["glow"], n=6, steps=8), mirror=True)
# fender arms to body
add("violet", rbox("FenderArmF", (0.36, 0.30, 0.12), (1.20, FY, 1.12), M["violet"], bev=0.04, rot=(0, math.radians(-20), 0)), mirror=True)
add("violet", rbox("FenderArmR", (0.36, 0.34, 0.12), (1.22, RY + 0.1, 1.35), M["violet"], bev=0.04, rot=(0, math.radians(-25), 0)), mirror=True)

# ---------- engine (exposed, glowing) ----------
add("violet", rbox("EngineBlock", (1.25, 1.45, 0.34), (0, -1.85, 1.30), M["violet"], bev=0.08))
add("glow", rbox("EngineCore", (0.30, 1.30, 0.10), (0, -1.85, 1.46), M["glow"], bev=0.04))
for side in (-1, 1):
    for k, y in enumerate((-1.45, -2.25)):
        x = side*0.40
        t = cyl(f"Trumpet{side}{k}", 0.13, 0.36, (x, y, 1.60), M["gold"], axis='Z', segs=10, bev=0.03)
        t.rotation_euler = (0, math.radians(18*side), 0); add("gold", t)
        g = cyl(f"TrumpetGlow{side}{k}", 0.085, 0.04, (x + side*0.058, y, 1.78), M["glow"], axis='Z', segs=10, bev=0)
        g.rotation_euler = (0, math.radians(18*side), 0); add("glow", g)

# ---------- exhausts ----------
for side in (-1, 1):
    add("gold", cyl(f"Exhaust{side}", 0.21, 0.42, (side*0.52, -3.12, 0.90), M["gold"], axis='Y', segs=20, bev=0.04))
    add("glow", cyl(f"ExhaustGlow{side}", 0.15, 0.04, (side*0.52, -3.34, 0.90), M["glow"], axis='Y', segs=16, bev=0))
# rear light bar
add("glow", rbox("TailBar", (1.55, 0.06, 0.09), (0, -3.17, 1.12), M["glow"], bev=0.03))
add("violet", rbox("TailPanel", (1.75, 0.08, 0.26), (0, -3.14, 1.12), M["violet"], bev=0.04))

# ---------- crown wing ----------
wing_secs = [(x, 0.80 - 0.10*abs(x)/1.6, 0.0, 0.0) for x in (-1.62, -1.5, -0.8, 0.0, 0.8, 1.5, 1.62)]
wing = loft("Wing", [(x, w if abs(x) < 1.6 else w*0.7, 2.08, 2.22 if abs(x) < 1.6 else 2.19) for (x, w, _, __) in wing_secs], M["violet"], n=20, et=2.6, eb=4, axis='X')
# loft with axis X maps ring "x" to Y: centre the chord at y=-2.95
for v in wing.data.vertices: v.co.y += -2.95
add("violet", wing)
add("glow", rbox("WingEdge", (3.0, 0.05, 0.05), (0, -3.36, 2.14), M["glow"], bev=0.02))
# swan-neck struts
add("violet", rbox("Strut", (0.10, 0.22, 0.82), (0.55, -2.80, 1.72), M["violet"], bev=0.04, rot=(math.radians(-12), 0, 0)), mirror=True)
# crown endplates (gold), 3 spikes, seen as crown from behind
end = [(-0.50, -0.20), (0.42, -0.20), (0.48, 0.22), (0.32, 0.46), (0.20, 0.24), (0.02, 0.58), (-0.14, 0.24), (-0.32, 0.48), (-0.46, 0.20)]
add("gold", extrude_poly("Endplate", end, 0.09, M["gold"], plane='YZ', loc=(1.67, -2.95, 2.04), bev=0.025), mirror=True)
# centre crown emblem on the wing (XZ plane, faces backwards)
crown = [(-0.42, 0.0), (0.42, 0.0), (0.46, 0.40), (0.24, 0.22), (0.0, 0.52), (-0.24, 0.22), (-0.46, 0.40)]
add("gold", extrude_poly("CrownEmblem", crown, 0.10, M["gold"], plane='XZ', loc=(0, -3.05, 2.22), bev=0.025))
bm = bmesh.new(); bmesh.ops.create_icosphere(bm, subdivisions=1, radius=0.09)
gem = obj_from_bm("CrownGem", bm); gem.location = (0, -3.11, 2.38); gem.scale = (1, 0.6, 1.2)
add("glow", finish(gem, M["glow"], 0))
for x in (-0.46, 0.0, 0.46):
    bm = bmesh.new(); bmesh.ops.create_icosphere(bm, subdivisions=1, radius=0.055)
    b = obj_from_bm("CrownBall", bm); b.location = (x, -3.05, 2.22 + (0.52 if x == 0 else 0.40) + 0.03)
    add("gold", finish(b, M["gold"], 0))

# ---------- wheels ----------
for tag, x, y, R, W, side in (("FR", FX, FY, FR, FW, 1), ("FL", FX, FY, FR, FW, -1), ("RR", RX, RY, RR, RW, 1), ("RL", RX, RY, RR, RW, -1)):
    make_wheel(tag, x, y, R, W, side)

