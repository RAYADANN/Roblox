ROOTNAME = "GildedFlame"   # retro hot rod
FY, FR, FX, FW = 2.35, 0.50, 1.30, 0.40
RY, RR, RX, RW = -1.95, 0.90, 1.52, 0.96
body = [(3.20, 0.85, 0.55, 0.95), (3.05, 1.12, 0.48, 1.05), (2.4, 1.24, 0.46, 1.08), (1.3, 1.34, 0.45, 1.12),
        (0.6, 1.72, 0.42, 1.15), (0.0, 1.92, 0.40, 1.18), (-1.0, 1.98, 0.40, 1.20), (-2.0, 1.98, 0.42, 1.18),
        (-2.7, 1.82, 0.48, 1.10), (-3.05, 1.40, 0.55, 0.98), (-3.16, 0.90, 0.62, 0.88)]
add("gold", loft("Body", body, M["gold"], n=32, et=3, eb=5))
# exposed engine + blower
add("violet", rbox("Engine", (0.9, 1.25, 0.36), (0, 1.85, 1.24), M["violet"], bev=0.08))
add("gold", rbox("Blower", (0.66, 0.85, 0.32), (0, 1.88, 1.56), M["gold"], bev=0.09))
for k in range(4):
    add("dark", rbox(f"BlowerRib{k}", (0.70, 0.05, 0.30), (0, 1.58 + k*0.2, 1.56), M["dark"], bev=0.01))
add("violet", rbox("Scoop", (0.55, 0.42, 0.22), (0, 2.02, 1.82), M["violet"], bev=0.06))
add("glow", rbox("ScoopGlow", (0.42, 0.03, 0.12), (0, 2.235, 1.82), M["glow"], bev=0.015))
for y in (1.55, 1.85, 2.15):
    add("gold", tube(f"Header{y}", (0.42, y, 1.18), (1.02, y - 0.12, 0.52), 0.065, M["gold"], segs=8), mirror=True)
add("gold", cyl("SidePipe", 0.12, 2.55, (1.05, 0.33, 0.47), M["gold"], axis='Y', segs=12, bev=0.03), mirror=True)
add("glow", cyl("PipeGlow", 0.085, 0.04, (1.05, -0.95, 0.47), M["glow"], axis='Y', segs=10, bev=0), mirror=True)
# chopped cab
add("glass", loft("Cab", [(0.35, 1.5, 1.10, 1.16), (0.15, 1.66, 1.10, 1.58), (-1.15, 1.74, 1.10, 1.62), (-1.35, 1.66, 1.10, 1.55)], M["glass"], n=24, et=6, eb=6))
add("gold", rbox("Roof", (1.78, 1.25, 0.12), (0, -0.55, 1.66), M["gold"], bev=0.05))
add("violet", rbox("RoofStripe", (0.40, 1.27, 0.03), (0, -0.55, 1.725), M["violet"], bev=0.01))
# crown grille + headlamps on stalks
add("gold", extrude_poly("Grille", scaled(CROWN, 1.05, 0, -0.36), 0.10, M["gold"], plane='XZ', loc=(0, 3.22, 0.95), bev=0.02))
add("glow", extrude_poly("GrilleGlow", scaled(CROWN, 0.70, 0, -0.22), 0.06, M["glow"], plane='XZ', loc=(0, 3.27, 0.95), bev=0.01))
add("gold", cyl("LampBucket", 0.20, 0.26, (0.62, 3.0, 1.10), M["gold"], axis='Y', segs=16, bev=0.04), mirror=True)
add("head", cyl("Lamp", 0.15, 0.04, (0.62, 3.14, 1.10), M["head"], axis='Y', segs=14, bev=0), mirror=True)
add("dark", tube("LampStalk", (0.62, 3.0, 0.95), (0.45, 3.0, 0.70), 0.04, M["dark"], segs=6), mirror=True)
# flames (glowing decal shapes on the hood sides)
fl = [(2.75, 0.80), (2.3, 0.97), (2.1, 0.86), (1.8, 1.02), (1.55, 0.88), (1.1, 1.04), (1.15, 0.82), (1.5, 0.70), (1.9, 0.64), (2.4, 0.64), (2.75, 0.72)]
add("glow", extrude_poly("Flame", fl[::-1], 0.03, M["glow"], plane='YZ', loc=(0.665, 0, 0), bev=0.0), mirror=True)
# front axle + cycle fenders
add("dark", cyl("FrontAxle", 0.07, 2*FX - 0.2, (0, FY, FR), M["dark"], axis='X', segs=8, bev=0))
add("violet", rbox("LeafSpring", (1.6, 0.16, 0.08), (0, FY, FR + 0.14), M["violet"], bev=0.03))
add("violet", arc_sweep("CycleFender", FY, FR, FX, FR + 0.10, 40, 150, FW + 0.12, 0.08, M["violet"], steps=8), mirror=True)
add("gold", arc_sweep("RearFender", RY, RR, RX - 0.05, RR + 0.12, 25, 160, RW + 0.18, 0.13, M["gold"]), mirror=True)
add("glow", arc_sweep("RearFenderGlow", RY, RR, RX + RW/2 + 0.07, RR + 0.12, 40, 150, 0.035, 0.05, M["glow"], n=6, steps=8), mirror=True)
add("violet", rbox("FenderArm", (0.4, 0.4, 0.12), (1.1, RY, 1.36), M["violet"], bev=0.04, rot=(0, math.radians(-28), 0)), mirror=True)
# tail: fins + round lights
add("gold", extrude_poly("TailFin", [(-1.6, 1.12), (-3.0, 1.0), (-3.18, 1.55), (-2.85, 1.38)], 0.09, M["gold"], plane='YZ', loc=(0.72, 0, 0), bev=0.025), mirror=True)
add("glow", extrude_poly("TailFinGlow", [(-2.86, 1.39), (-3.19, 1.56), (-3.12, 1.40), (-2.95, 1.27)], 0.10, M["glow"], plane='YZ', loc=(0.72, 0, 0), bev=0.0), mirror=True)
add("glow", cyl("TailLamp", 0.12, 0.05, (0.48, -3.14, 0.86), M["glow"], axis='Y', segs=14, bev=0), mirror=True)
add("violet", rbox("Bumper", (1.7, 0.12, 0.14), (0, -3.18, 0.62), M["violet"], bev=0.05))
add("dark", rbox("Floor", (1.4, 5.8, 0.16), (0, -0.1, 0.40), M["dark"], bev=0.05))
for tag, x, y, R, W, side, sp in (("FR", FX, FY, FR, FW, 1, 8), ("FL", FX, FY, FR, FW, -1, 8), ("RR", RX, RY, RR, RW, 1, 6), ("RL", RX, RY, RR, RW, -1, 6)):
    make_wheel(tag, x, y, R, W, side, rim=0.60, spokes=sp, tread=0.045 if R > 0.6 else 0.0)
