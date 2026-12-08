ROOTNAME = "GoldRumble"   # monster truck
FY, RY, R, X, W = 2.05, -2.05, 1.0, 1.74, 0.92
B = 1.45  # body bottom
body = [(3.18, 1.7, B+0.12, B+0.55), (3.08, 2.2, B+0.02, B+0.70), (2.6, 2.3, B, B+0.78), (1.0, 2.3, B, B+0.82),
        (-0.8, 2.3, B, B+0.82), (-2.6, 2.3, B, B+0.80), (-3.08, 2.2, B+0.02, B+0.72), (-3.18, 1.7, B+0.12, B+0.58)]
add("gold", loft("Body", body, M["gold"], n=32, et=5, eb=6))
T = B + 0.80
add("glass", loft("Cab", [(0.95, 1.6, T-0.05, T+0.02), (0.62, 1.95, T-0.05, T+0.60), (-0.55, 2.02, T-0.05, T+0.66), (-0.78, 1.96, T-0.05, T+0.60)], M["glass"], n=24, et=6, eb=6))
add("gold", rbox("Roof", (2.12, 1.28, 0.14), (0, -0.10, T+0.70), M["gold"], bev=0.06))
add("violet", rbox("LightBar", (1.9, 0.24, 0.16), (0, 0.34, T+0.86), M["violet"], bev=0.05))
for x in (-0.72, -0.24, 0.24, 0.72):
    add("head", cyl(f"RoofLamp{x}", 0.09, 0.06, (x, 0.47, T+0.86), M["head"], axis='Y', segs=12, bev=0))
add("violet", rbox("HoodScoop", (0.9, 1.0, 0.22), (0, 1.95, T+0.04), M["violet"], bev=0.07))
add("glow", rbox("ScoopGlow", (0.66, 0.05, 0.09), (0, 2.46, T+0.06), M["glow"], bev=0.02))
add("violet", rbox("Grille", (1.7, 0.12, 0.52), (0, 3.13, B+0.38), M["violet"], bev=0.04))
for z in (B+0.25, B+0.38, B+0.51):
    add("glow", rbox(f"Slat{z}", (1.3, 0.05, 0.05), (0, 3.20, z), M["glow"], bev=0.015))
add("head", cyl("Headlamp", 0.14, 0.06, (0.98, 3.12, B+0.45), M["head"], axis='Y', segs=14, bev=0), mirror=True)
add("gold", cyl("HeadlampCup", 0.19, 0.12, (0.98, 3.06, B+0.45), M["gold"], axis='Y', segs=14, bev=0.03), mirror=True)
# bull bar
add("gold", tube("BullBarH", (-1.05, 3.42, B-0.05), (1.05, 3.42, B-0.05), 0.075, M["gold"]))
add("gold", tube("BullBarH2", (-0.7, 3.42, B+0.42), (0.7, 3.42, B+0.42), 0.065, M["gold"]))
add("gold", tube("BullBarV", (0.55, 3.42, B-0.1), (0.55, 3.38, B+0.48), 0.07, M["gold"]), mirror=True)
add("gold", tube("BullBarArm", (0.55, 3.42, B-0.05), (0.55, 3.0, B+0.05), 0.06, M["gold"]), mirror=True)
# bed + stacks + tailgate crown
add("dark", rbox("BedFloor", (1.95, 1.75, 0.08), (0, -2.1, T+0.01), M["dark"], bev=0.03))
add("violet", rbox("BedRail", (0.12, 1.9, 0.14), (1.05, -2.1, T+0.07), M["violet"], bev=0.04), mirror=True)
add("gold", cyl("Stack", 0.12, 1.15, (0.72, -0.98, T+0.55), M["gold"], axis='Z', segs=12, bev=0.03), mirror=True)
add("glow", cyl("StackGlow", 0.09, 0.04, (0.72, -0.98, T+1.13), M["glow"], axis='Z', segs=10, bev=0), mirror=True)
add("gold", extrude_poly("TailCrown", scaled(CROWN, 1.0), 0.08, M["gold"], plane='XZ', loc=(0, -3.2, B+0.15), bev=0.02))
add("glow", extrude_poly("TailCrownGem", scaled(CROWN, 0.55, 0, 0.06), 0.06, M["glow"], plane='XZ', loc=(0, -3.24, B+0.15), bev=0.01))
add("glow", rbox("TailLight", (0.12, 0.06, 0.48), (0.96, -3.17, B+0.42), M["glow"], bev=0.02), mirror=True)
# roll bar over the bed with lamp pods (rear silhouette)
add("violet", tube("RollBarL", (0.95, -1.35, T), (0.85, -1.55, T+0.95), 0.08, M["violet"]), mirror=True)
add("violet", tube("RollBarTop", (-0.85, -1.55, T+0.95), (0.85, -1.55, T+0.95), 0.08, M["violet"]))
add("violet", tube("RollBarBrace", (0.85, -1.55, T+0.95), (0.95, -2.9, T), 0.06, M["violet"]), mirror=True)
for x in (-0.5, 0.0, 0.5):
    add("gold", cyl(f"RearPod{x}", 0.13, 0.16, (x, -1.62, T+0.95), M["gold"], axis='Y', segs=12, bev=0.03))
    add("glow", cyl(f"RearPodGlow{x}", 0.09, 0.03, (x, -1.71, T+0.95), M["glow"], axis='Y', segs=10, bev=0))
add("gold", extrude_poly("RollCrown", scaled(CROWN, 0.75), 0.08, M["gold"], plane='XZ', loc=(0, -1.55, T+1.02), bev=0.02))
# side stripe
add("glow", rbox("SideStripe", (0.05, 4.4, 0.08), (1.15, 0, B+0.48), M["glow"], bev=0.02), mirror=True)
add("violet", rbox("SideBand", (0.05, 5.0, 0.22), (1.14, 0, B+0.48), M["violet"], bev=0.02), mirror=True)
# flares
for y in (FY, RY):
    add("gold", arc_sweep(f"Flare{y}", y, R, X - 0.02, R + 0.12, 12, 168, W + 0.22, 0.14, M["gold"]), mirror=True)
    add("glow", arc_sweep(f"FlareGlow{y}", y, R, X + W/2 + 0.10, R + 0.12, 30, 150, 0.035, 0.05, M["glow"], n=6, steps=8), mirror=True)
# chassis + suspension
add("dark", rbox("Frame", (1.3, 5.6, 0.24), (0, 0, B-0.14), M["dark"], bev=0.05))
for y in (FY, RY):
    add("dark", cyl(f"Axle{y}", 0.12, 2*X - 0.3, (0, y, R), M["dark"], axis='X', segs=12, bev=0.02))
    add("dark", rbox(f"Diff{y}", (0.5, 0.45, 0.42), (0, y, R), M["dark"], bev=0.08))
    for sx in (-1, 1):
        add("violet", tube(f"Shock{y}{sx}", (sx*0.95, y + 0.25, R), (sx*0.8, y + 0.05, B + 0.05), 0.07, M["violet"]))
        add("gold", tube(f"Spring{y}{sx}", (sx*0.93, y + 0.22, R + 0.1), (sx*0.83, y + 0.08, B - 0.06), 0.13, M["gold"], segs=12))
for tag, y, side in (("FR", FY, 1), ("FL", FY, -1), ("RR", RY, 1), ("RL", RY, -1)):
    make_wheel(tag, X, y, R, W, side, rim=0.55, spokes=6, tread=0.06)
