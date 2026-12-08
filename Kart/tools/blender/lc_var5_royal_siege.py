ROOTNAME = "RoyalSiege"   # tank-kart
hull = [(3.10, 1.5, 0.55, 0.82), (2.85, 2.1, 0.50, 1.10), (2.2, 2.2, 0.48, 1.25), (-2.5, 2.2, 0.48, 1.32), (-2.95, 2.05, 0.55, 1.26), (-3.08, 1.7, 0.62, 1.15)]
add("gold", loft("Hull", hull, M["gold"], n=32, et=7, eb=8))
add("violet", rbox("FrontPlate", (1.6, 0.10, 0.30), (0, 3.08, 0.70), M["violet"], bev=0.04, rot=(math.radians(-30), 0, 0)))
add("head", extrude_poly("Headlight", [(0.0, 0.0), (0.42, 0.04), (0.38, 0.13), (0.02, 0.10)], 0.10, M["head"], plane='XZ', loc=(0.30, 3.05, 0.86), bev=0.02), mirror=True)
add("glow", rbox("NoseLine", (1.3, 0.05, 0.05), (0, 3.15, 0.56), M["glow"], bev=0.015))
# turret: dome + crown band
add("violet", cyl("TurretRing", 1.0, 0.16, (0, -0.25, 1.36), M["violet"], axis='Z', segs=28, bev=0.04))
add("gold", blob("Turret", (0, -0.25, 1.40), (0.92, 1.05, 0.58), M["gold"], u=24, v=12, flatten_below=0.0))
add("gold", ring("CrownBand", 0.58, 0.07, (0, -0.25, 1.86), M["gold"], axis='Z', segs=28, n=6))
for k in range(6):
    a = 2*math.pi*k/6 + math.pi/6
    sp = extrude_poly(f"Spike{k}", [(-0.13, 0.0), (0.13, 0.0), (0.0, 0.34)], 0.09, M["gold"], plane='XZ', bev=0.02)
    sp.data.transform(Matrix.Rotation(a + math.pi/2, 4, 'Z'))
    sp.location = (0.58*math.cos(a), -0.25 + 0.58*math.sin(a), 1.88); add("gold", sp)
add("glow", blob("CrownGem", (0, -0.25, 2.02), (0.15, 0.15, 0.17), M["glow"], u=10, v=6))
add("glow", ring("TurretGlow", 1.0, 0.035, (0, -0.25, 1.45), M["glow"], axis='Z', segs=28, n=6))
# cannon
add("gold", cyl("Barrel", 0.16, 2.0, (0, 1.55, 1.58), M["gold"], axis='Y', segs=16, bev=0.03))
add("violet", cyl("BarrelSleeve", 0.22, 0.5, (0, 0.75, 1.58), M["violet"], axis='Y', segs=16, bev=0.04))
add("violet", cyl("Muzzle", 0.23, 0.32, (0, 2.62, 1.58), M["violet"], axis='Y', segs=16, bev=0.04))
add("glow", cyl("MuzzleGlow", 0.13, 0.03, (0, 2.79, 1.58), M["glow"], axis='Y', segs=12, bev=0))
# rear deck: vents, exhausts, tail bar, pennant
for k in range(3):
    add("glow", rbox(f"Vent{k}", (1.1, 0.07, 0.04), (0, -1.9 - k*0.25, 1.36), M["glow"], bev=0.015))
add("dark", rbox("VentPlate", (1.3, 0.85, 0.05), (0, -2.15, 1.33), M["dark"], bev=0.02))
add("gold", cyl("Exhaust", 0.17, 0.35, (0.62, -3.12, 1.0), M["gold"], axis='Y', segs=16, bev=0.03), mirror=True)
add("glow", cyl("ExhaustGlow", 0.12, 0.03, (0.62, -3.30, 1.0), M["glow"], axis='Y', segs=12, bev=0), mirror=True)
add("glow", rbox("TailBar", (0.7, 0.05, 0.08), (0, -3.10, 1.18), M["glow"], bev=0.02))
add("gold", cyl("Antenna", 0.03, 1.3, (-0.72, -1.25, 2.0), M["gold"], axis='Z', segs=6, bev=0))
add("violet", extrude_poly("Pennant", [(0.0, 0.0), (0.0, 0.36), (-0.62, 0.20)], 0.03, M["violet"], plane='YZ', loc=(-0.72, -1.25, 2.27), bev=0.0))
add("glow", blob("AntennaTip", (-0.72, -1.25, 2.68), (0.06, 0.06, 0.06), M["glow"], u=8, v=6))
# tracks (stadium belt), guards, road wheels
def stadium(r, L, n=8):
    pts = []
    for i in range(n + 1):
        a = -math.pi/2 + math.pi*i/n; pts.append((L/2 + r*math.cos(a), r*math.sin(a)))
    for i in range(n + 1):
        a = math.pi/2 + math.pi*i/n; pts.append((-L/2 + r*math.cos(a), r*math.sin(a)))
    return [(y, z + 0.5) for y, z in pts]
TX, TW = 1.58, 0.74
for s, tag in ((1, "R"), (-1, "L")):
    t = extrude_poly(f"Track_{tag}", stadium(0.50, 4.9), TW, M["tire"], plane='YZ', loc=(s*TX, 0, 0), bev=0.05)
    # tread cleats: scale outer ring vertices in/out alternately
    me = t.data
    for v in me.vertices:
        y, z = v.co.y, v.co.z - 0.5
        if abs(y) < 2.45 and abs(abs(z) - 0.5) < 0.02 and int((y + 3) / 0.25) % 2 == 0:
            v.co.z = 0.5 + math.copysign(0.535, z)
    t.parent = None
    add("violet", rbox(f"Guard{tag}", (TW + 0.14, 5.3, 0.10), (s*TX, -0.05, 1.08), M["violet"], bev=0.04))
    add("glow", rbox(f"GuardGlow{tag}", (0.04, 5.0, 0.05), (s*(TX + TW/2 + 0.075), -0.05, 1.08), M["glow"], bev=0.015))
    for k, y in enumerate((1.9, 0.65, -0.65, -1.9)):
        r = 0.40 if abs(y) > 1 else 0.36
        disc = lathe(f"RoadWheel_{tag}{k}", [(0.0, 0.10), (r*0.55, 0.11), (r, 0.06), (r, -0.06), (0.0, -0.06)], M["gold"], segs=16, smooth=40, closed=True)
        hub = lathe(f"RoadHub_{tag}{k}", [(0.0, 0.14), (r*0.30, 0.13), (r*0.38, 0.10), (0.0, 0.10)], M["glow"], segs=12, smooth=40, closed=True)
        if s < 0:
            for o in (disc, hub):
                for v in o.data.vertices: v.co.x = -v.co.x
                o.data.flip_normals()
        wheel_group(f"{tag}{k}", (s*(TX + TW/2 + 0.02), y, 0.5), [disc, hub])
