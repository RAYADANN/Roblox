ROOTNAME = "HaloDrift"   # hover bolide
body = [(3.32, 0.45, 0.76, 0.88), (3.15, 1.05, 0.64, 0.98), (2.6, 1.65, 0.56, 1.08), (1.6, 2.05, 0.52, 1.18),
        (0.5, 2.25, 0.52, 1.26), (-0.6, 2.25, 0.55, 1.28), (-1.7, 2.05, 0.60, 1.24), (-2.6, 1.7, 0.68, 1.14),
        (-3.1, 1.2, 0.75, 1.00), (-3.26, 0.7, 0.82, 0.92)]
add("gold", loft("Body", body, M["gold"], n=36, et=2.6, eb=4))
def top_at(y):
    for (y0, w0, b0, t0), (y1, w1, b1, t1) in zip(body, body[1:]):
        if y1 <= y <= y0: return t0 + (t1 - t0)*(y - y0)/(y1 - y0)
    return body[-1][3]
ys = [3.05, 2.8, 2.4, 2.0, 1.6, 1.3]
add("violet", loft("HoodStripe", [(y, 0.55, top_at(y) - 0.06, top_at(y) + 0.03) for y in ys], M["violet"], n=20, et=6, eb=6))
add("glow", loft("HoodLine", [(y, 0.1, top_at(y) - 0.02, top_at(y) + 0.055) for y in ys[1:]], M["glow"], n=12, et=4, eb=4))
c = blob("Canopy", (0, 0.25, 1.12), (0.68, 1.35, 0.46), M["glass"], u=20, v=10)
for v in c.data.vertices:
    if v.co.y > 0: v.co.z *= 1 - 0.3*v.co.y/1.35
add("glass", c)
add("head", extrude_poly("Headlight", [(0.0, 0.0), (0.55, 0.06), (0.50, 0.15), (0.03, 0.12)], 0.12, M["head"], plane='XZ', loc=(0.16, 3.0, 0.80), bev=0.02), mirror=True)
# arms to pods
add("violet", rbox("ArmF", (1.25, 0.55, 0.14), (1.3, 2.05, 0.80), M["violet"], bev=0.05, rot=(0, math.radians(-8), 0)), mirror=True)
add("violet", rbox("ArmR", (1.35, 0.70, 0.16), (1.35, -1.95, 0.88), M["violet"], bev=0.05, rot=(0, math.radians(-8), 0)), mirror=True)
add("glow", rbox("ArmGlow", (1.0, 0.04, 0.05), (1.35, -1.59, 0.90), M["glow"], bev=0.015, rot=(0, math.radians(-8), 0)), mirror=True)
add("glow", rbox("SideLine", (0.05, 3.4, 0.07), (1.12, 0.0, 0.86), M["glow"], bev=0.02), mirror=True)
# halo + fin + crown
add("gold", ring("Halo", 0.95, 0.11, (0, -2.55, 1.98), M["gold"], axis='Y', segs=36, n=8))
add("glow", ring("HaloGlow", 0.80, 0.045, (0, -2.55, 1.98), M["glow"], axis='Y', segs=36, n=6))
add("gold", extrude_poly("Fin", [(-0.7, 1.22), (-2.3, 1.12), (-2.35, 1.55), (-1.7, 1.50)], 0.10, M["gold"], plane='YZ', loc=(0, 0, 0), bev=0.025))
for x, h in ((-0.42, 0.30), (0.0, 0.42), (0.42, 0.30)):
    add("gold", extrude_poly(f"Spike{x}", [(-0.13, 0.0), (0.13, 0.0), (0.0, h)], 0.12, M["gold"], plane='XZ', loc=(x, -2.55, 1.98 + math.sqrt(1.0 - x*x)*0.98 - 0.04), bev=0.02))
g = blob("HaloGem", (0, -2.62, 1.98 + 1.04), (0.09, 0.06, 0.12), M["glow"], u=8, v=6); add("glow", g)
# rear thrusters + tail
for s in (-1, 1):
    add("gold", cyl(f"Thruster{s}", 0.27, 0.5, (s*0.55, -3.05, 0.88), M["gold"], axis='Y', segs=20, bev=0.04))
    add("glow", cyl(f"ThrusterGlow{s}", 0.19, 0.04, (s*0.55, -3.31, 0.88), M["glow"], axis='Y', segs=16, bev=0))
add("violet", rbox("TailPanel", (1.4, 0.08, 0.16), (0, -3.18, 1.08), M["violet"], bev=0.04))
add("glow", rbox("TailBar", (1.2, 0.05, 0.06), (0, -3.22, 1.08), M["glow"], bev=0.02))
add("dark", rbox("Belly", (1.5, 5.0, 0.12), (0, -0.1, 0.52), M["dark"], bev=0.05))
add("glow", rbox("UnderGlow", (1.2, 4.2, 0.03), (0, -0.1, 0.455), M["glow"], bev=0.01))
# hover pods (separate objects, can spin/tilt like wheels)
def pod(tag, loc, s):
    prof = [(0.0, 0.20*s), (0.42*s, 0.18*s), (0.60*s, 0.07*s), (0.58*s, -0.08*s), (0.40*s, -0.15*s), (0.0, -0.15*s)]
    h = lathe(f"PodShell_{tag}", prof, M["gold"], segs=24, smooth=50, closed=True)
    gl = lathe(f"PodGlow_{tag}", [(0.20*s, -0.15*s), (0.46*s, -0.17*s), (0.36*s, -0.22*s), (0.18*s, -0.19*s)], M["glow"], segs=24, smooth=60, closed=True)
    cap = lathe(f"PodCap_{tag}", [(0.0, 0.27*s), (0.22*s, 0.24*s), (0.30*s, 0.18*s), (0.0, 0.18*s)], M["violet"], segs=16, smooth=50, closed=True)
    objs = [h, gl, cap]
    for o in objs: o.data.transform(Matrix.Rotation(-math.pi/2, 4, 'Y'))   # lathe axis X -> Z
    wheel_group(tag, loc, objs)
for tag, loc, s in (("FR", (1.98, 2.05, 0.62), 1.0), ("FL", (-1.98, 2.05, 0.62), 1.0), ("RR", (2.05, -1.95, 0.68), 1.18), ("RL", (-2.05, -1.95, 0.68), 1.18)):
    pod(tag, loc, s)
