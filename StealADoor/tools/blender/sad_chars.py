# Steal a Door - agent 3d-B: Forest guardian (druid bear) + 6 Forest pets + 3 exclusives.
# Blocky voxel Roblox style (Vox greedy mesh, Stud texture on all faces). Every animatable limb = separate part.
# Coordinates: studs, Blender x = character's RIGHT, y = FRONT, z = UP. Joints in J (part -> (parent, point)).
# Usage: ROOT=r"C:\Projects\Roblox\StealADoor"; exec(open(ROOT+r"\tools\blender\sad_chars.py",encoding="utf-8").read())
#        ch_build_all(); setup_render(); ch_render_all(); ch_export_all()
import os, json, math
ROOT = globals().get("ROOT", r"C:\Projects\Roblox\StealADoor")
exec(open(os.path.join(ROOT, "tools", "blender", "sad_vox.py"), encoding="utf-8").read(), globals())
PREV = os.path.join(ROOT, "docs", "references", "3d_previews_bear")

for k, c0, c1, kw in (
    ("c_fur", "#4E2E1A", "#87552F", {}), ("c_fur_dk", "#36200F", "#5C3A20", {}),
    ("c_tan", "#A87A4A", "#DDB27C", {}), ("c_nose", "#1E140E", "#3A281C", dict(rough=0.3)),
    ("c_leaf", "#2E8A2A", "#6CCB3E", dict(rough=0.8)), ("c_leaf2", "#24702A", "#4FAE34", dict(rough=0.8)),
    ("c_pink", "#D9548C", "#FF9CC4", {}), ("c_yellow", "#E8B420", "#FFE070", {}),
    ("c_eye", "#120E16", "#2A2234", dict(rough=0.2)), ("c_hi", "#F4F6FF", "#FFFFFF", dict(rough=0.2)),
    ("c_hedge", "#4A2E1C", "#7A5236", {}), ("c_hface", "#C8A070", "#EED0A0", {}),
    ("c_fox", "#D0601A", "#FF9438", {}), ("c_white", "#D8DCE4", "#FFFFFF", {}), ("c_paw", "#2E1E16", "#4A3224", {}),
    ("c_owl", "#6A4428", "#A07048", {}), ("c_owl2", "#4E3020", "#7A5236", {}), ("c_cream", "#D8C6A0", "#FFF2D8", {}),
    ("c_beak", "#E07A10", "#FFB040", {}), ("c_bun", "#D4D0CA", "#FFFFFF", {}), ("c_bunpink", "#E890A8", "#FFC0D0", {}),
    ("c_deer", "#A8642C", "#E09A58", {}), ("c_hoof", "#2A1C14", "#46302A", {}),
    ("c_bark", "#5A3820", "#8E5E36", {}), ("c_bark_lt", "#B08850", "#E0BC80", {}),
    ("c_pearl", "#C4CCE0", "#FFFFFF", dict(rough=0.25)), ("c_crys", "#3E9CF0", "#BFEAFF", dict(rough=0.08)),
    ("c_gold", "#C07A10", "#FFD84A", dict(rough=0.25, metal=0.3)), ("c_navy", "#151A36", "#2C3870", dict(rough=0.3)),
    ("c_royal", "#4A2088", "#8650D8", {}), ("c_royal2", "#36186A", "#6438AE", {}),
    ("c_moss", "#2A5E22", "#5A9E36", dict(rough=0.9)), ("c_moss2", "#1F4A1C", "#43802C", dict(rough=0.9)),
):
    MDEF(k, c0, c1, stud=0.62, ao=0.45, **kw)

TEAL = "#5CF2C8"
REG_RIG = {}


class Ch:
    def __init__(s, mid, cat, g):
        STUD[:] = [0.5, (0, 0, 0)]
        s.m = Model(mid, cat); s.v = Vox(g); s.g = g; s.J = {}; s.root = "Body"

    def b(s, part, key, x0, x1, y0, y1, z0, z1):
        if key and key.startswith("neon:"): part = NP(s.m, part, key[5:])
        g = s.g; r = lambda a: int(round(a / g))
        s.v.box(r(x0), r(x1), r(y0), r(y1), r(z0), r(z1), part, key)

    def mb(s, part, key, x0, x1, y0, y1, z0, z1):
        """mirrored pair: part with {S} -> L (x<0, given coords) and R (mirror)"""
        s.b(part.format(S="L"), key, x0, x1, y0, y1, z0, z1)
        s.b(part.format(S="R"), key, -x1, -x0, y0, y1, z0, z1)

    def j(s, part, parent, pt, mirror=False):
        if mirror:
            s.J[part.format(S="L")] = (parent.format(S="L"), pt)
            s.J[part.format(S="R")] = (parent.format(S="R"), (-pt[0], pt[1], pt[2]))
        else: s.J[part] = (parent, pt)

    def eyes(s, part, x0, x1, y0, y1, z0, z1, hi=True):
        """pair of dark eyes (L given, R mirrored) with a white highlight cell top-inner"""
        g = s.g
        s.mb(part, "c_eye", x0, x1, y0, y1, z0, z1)
        if hi:
            s.b(part, "c_hi", x1 - g, x1, y1 - g, y1, z1 - g, z1)
            s.b(part, "c_hi", -x1, -x1 + g, y1 - g, y1, z1 - g, z1)

    def done(s):
        s.v.emit(s.m)
        cen = {}
        for p, a in s.m.parts.items():
            xs = [v.x for v in a.v]; ys = [v.y for v in a.v]; zs = [v.z for v in a.v]
            cen[p] = [round((min(xs) + max(xs)) / 2, 4), round((min(ys) + max(ys)) / 2, 4), round((min(zs) + max(zs)) / 2, 4),
                      round(max(xs) - min(xs), 3), round(max(ys) - min(ys), 3), round(max(zs) - min(zs), 3)]
        allv = [v for a in s.m.parts.values() for v in a.v]
        bb = [min(v.x for v in allv), max(v.x for v in allv), min(v.y for v in allv), max(v.y for v in allv),
              min(v.z for v in allv), max(v.z for v in allv)]
        REG_RIG[s.m.id] = dict(root=s.root, joints={k: [p, list(pt)] for k, (p, pt) in s.J.items()}, parts=cen,
                               bbox=[round(x, 3) for x in bb])
        return s.m


# =============================================================== GUARDIAN: druid bear (~15 studs, antler-leaves 17)
def bear():
    c = Ch("Guardian_Forest", "guardians", 0.5); b, mb = c.b, c.mb; c.root = "Torso"
    F, FD, T = "c_fur", "c_fur_dk", "c_tan"
    # torso: barrel + wider belly + hump behind the head
    b("Torso", F, -4.5, 4.5, -3.5, 3, 4.5, 11)
    b("Torso", F, -5, 5, -3, 2.5, 5.5, 10)
    b("Torso", F, -4, 4, -3.5, 1, 11, 12.5)
    b("Torso", T, -3, 3, 3, 3.5, 5, 9.5)              # belly plate
    b("Torso", T, -2, 2, 3.5, 4, 6, 8.5)
    # moss mantle on back + hump (big calm slabs, short drips)
    b("Torso", "c_moss", -4, 4, -4, -3.5, 7, 12.5)
    b("Torso", "c_moss", -4, 4, -3.5, 1, 12.5, 13)
    b("Torso", "c_moss2", -4.5, 4.5, -3.5, 1.5, 12, 12.5)
    for x0, z0 in ((-4, 6), (-1, 5.5), (2.5, 6.5)):
        b("Torso", "c_moss2", x0, x0 + 1.5, -4, -3.5, z0, 7)
    # flowers on the hump (pink plus-shape around yellow centre) + leaf tufts
    for (fx, fy) in ((-2.5, -2), (1.5, -0.5), (2.5, -3)):
        b("Torso", "c_pink", fx - 0.5, fx + 1.0, fy, fy + 0.5, 13, 13.5)
        b("Torso", "c_pink", fx, fx + 0.5, fy - 0.5, fy + 1.0, 13, 13.5)
        b("Torso", "c_yellow", fx, fx + 0.5, fy, fy + 0.5, 13, 13.5)
    for (lx, ly, h) in ((-0.5, -3, 1.0), (-3.5, 0, 0.5), (3.5, -1.5, 0.5)):
        b("Torso", "c_leaf", lx, lx + 1, ly, ly + 1, 13, 13 + h)
    # glowing mushroom cluster on the right of the hump (accent)
    b("Torso", "v_mush", 3, 3.5, -2.5, -2, 13, 14); b("Torso", "v_mushcap", 2.5, 4, -3, -1.5, 14, 14.5)
    b("Torso", "neon:" + TEAL, 3, 3.5, -2.5, -2, 14.5, 15)
    b("Torso", "v_mush", -4, -3.5, -3.5, -3, 12.5, 13.5); b("Torso", "v_mushcap", -4.5, -3, -4, -2.5, 13.5, 14)
    # tail
    b("Tail", F, -1, 1, -5, -3.5, 5, 6.5); c.j("Tail", "Torso", (0, -3.5, 5.75))
    # legs + feet
    mb("Leg{S}", F, -4.5, -1, -1.5, 2, 1.5, 5)
    mb("Foot{S}", FD, -5, -0.5, -2, 3, 0, 1.5)
    for x0 in (-4.5, -3, -1.5): mb("Foot{S}", "v_cream", x0, x0 + 0.5, 3, 3.5, 0, 0.5)
    c.j("Leg{S}", "Torso", (-2.75, 0.25, 5), True); c.j("Foot{S}", "Leg{S}", (-2.75, 0.25, 1.5), True)
    # arms: upper / forearm with wooden rune bracer / paw with claws
    mb("Arm{S}", F, -7.5, -5, -1.5, 1.5, 7.5, 11.5)
    mb("Arm{S}", "c_moss", -8, -4.5, -2, 2, 11.5, 12)          # moss pauldron
    mb("Arm{S}", "c_moss2", -8, -7.5, -2, 2, 10.5, 11.5)
    mb("Forearm{S}", F, -8, -4.5, -1.5, 2, 4.5, 7.5)
    mb("Forearm{S}", "v_wood_dk", -8.5, -4.5, -2, 2.5, 5, 6)
    mb("Forearm{S}", "neon:" + TEAL, -9, -8.5, -0.5, 1, 5, 6)
    mb("Forearm{S}", "neon:" + TEAL, -7, -5.5, 2.5, 3, 5, 6)
    mb("Hand{S}", FD, -8, -4.5, -1.5, 2.5, 2.5, 4.5)
    for x0 in (-7.5, -6.5, -5.5): mb("Hand{S}", "v_cream", x0, x0 + 0.5, 2.5, 3.5, 2.5, 3)
    c.j("Arm{S}", "Torso", (-6.25, 0, 11), True); c.j("Forearm{S}", "Arm{S}", (-6.25, 0.25, 7.5), True)
    c.j("Hand{S}", "Forearm{S}", (-6.25, 0.5, 4.5), True)
    # head
    H = "Head"
    b(H, F, -3, 3, 1, 6, 10.5, 15)
    b(H, F, -3.5, 3.5, 1.5, 5, 10.5, 12.5)                  # jowls
    b(H, FD, -3, 3, 6, 6.5, 13.5, 14)                       # brow ridge
    b(H, T, -1.5, 1.5, 6, 8, 11.5, 13)                      # muzzle
    b(H, "c_nose", -1, 1, 7.5, 8.5, 12.5, 13.5)
    mb(H, "neon:" + TEAL, -2.5, -1.5, 5.5, 6, 12.5, 13.5)   # glowing eyes
    b(H, "neon:" + TEAL, -0.5, 0.5, 5.5, 6, 14, 15)         # forehead rune
    b(H, "neon:" + TEAL, -1, 1, 5.5, 6, 14.5, 15)
    mb(H, FD, -3.5, -2.5, 3, 4, 14.5, 16)                   # ears
    mb(H, T, -3.5, -3, 3.5, 4, 14.5, 15.5)
    # short wooden antlers with leaf tips (druid silhouette)
    mb(H, "v_wood_dk", -2, -1, 1.5, 2.5, 15, 16)
    mb(H, "v_wood_dk", -3.5, -2, 1.5, 2.5, 15.5, 16)
    mb(H, "c_leaf", -4, -2.5, 1, 2.5, 16, 17)
    mb(H, "c_leaf2", -2, -1, 1.5, 2.5, 16, 16.5)
    b(H, "c_leaf", -1, 1, 1.5, 3, 15, 15.5)                 # little leaf crown
    b(H, "c_pink", -0.5, 0, 2, 2.5, 15.5, 16); b(H, "c_yellow", 0, 0.5, 2, 2.5, 15.5, 16)
    c.j("Head", "Torso", (0, 2, 11.5))
    b("Jaw", T, -1.5, 1.5, 6, 7.5, 10.5, 11.5)
    b("Jaw", "v_cream", -1, -0.5, 7.5, 8, 11, 11.5); b("Jaw", "v_cream", 0.5, 1, 7.5, 8, 11, 11.5)
    c.j("Jaw", "Head", (0, 6, 11.5))
    c.j("Torso", "HumanoidRootPart", (0, -0.25, 5.0))
    return c.done()


# =============================================================== PETS (g = 0.25)
def quad_legs(c, key, xo, yf, yb, h, w=0.5, hoof=None):
    c.mb("LegF{S}", key, -xo - w / 2, -xo + w / 2, yf, yf + w, 0, h)
    c.mb("LegB{S}", key, -xo - w / 2, -xo + w / 2, yb, yb + w, 0, h)
    if hoof:
        c.mb("LegF{S}", hoof, -xo - w / 2, -xo + w / 2, yf, yf + w, 0, 0.25)
        c.mb("LegB{S}", hoof, -xo - w / 2, -xo + w / 2, yb, yb + w, 0, 0.25)
    c.j("LegF{S}", "Body", (-xo, yf + w / 2, h), True); c.j("LegB{S}", "Body", (-xo, yb + w / 2, h), True)


def hedgehog():
    c = Ch("Pet_Hedgehog", "pets", 0.25); b, mb = c.b, c.mb
    b("Body", "c_hface", -1, 1, -1.25, 1, 0.5, 1.75)
    b("Body", "c_hedge", -1.25, 1.25, -1.5, 0.75, 1, 2.5)       # quill shell
    b("Body", "c_hedge", -1, 1, -1.25, 0.5, 2.5, 2.75)
    b("Body", "c_hedge", -1.5, 1.5, -1.25, 0.25, 1.25, 2.25)
    for (x0, z0) in ((-1, 2.75), (0.25, 2.75), (-0.5, 2.5)):     # 3 big spikes on top, pointing back
        b("Body", "c_paw", x0, x0 + 0.5, -1.0, -0.25, z0, z0 + 0.25)
    for (x0, z0) in ((-1, 1.5), (0.5, 1.5), (-0.25, 2.0)):
        b("Body", "c_paw", x0, x0 + 0.5, -1.75, -1.5, z0, z0 + 0.5)
    H = "Head"
    b(H, "c_hface", -0.75, 0.75, 0.75, 2, 0.75, 2)
    b(H, "c_hface", -0.25, 0.25, 2, 2.5, 1, 1.5)
    b(H, "c_nose", -0.25, 0.25, 2.5, 2.75, 1.25, 1.5)
    c.eyes(H, -0.75, -0.25, 1.75, 2, 1.25, 1.75)
    mb(H, "c_hedge", -0.75, -0.5, 1, 1.25, 2, 2.25)
    b(H, "c_bunpink", -0.75, -0.5, 1.75, 2, 1, 1.25); b(H, "c_bunpink", 0.5, 0.75, 1.75, 2, 1, 1.25)
    c.j("Head", "Body", (0, 0.75, 1.25))
    quad_legs(c, "c_paw", 0.5, 0.25, -1, 0.5)
    c.j("Body", "HumanoidRootPart", (0, 0, 1))
    return c.done()


def foxcub():
    c = Ch("Pet_FoxCub", "pets", 0.25); b, mb = c.b, c.mb
    O, W = "c_fox", "c_white"
    b("Body", O, -0.75, 0.75, -1, 0.75, 0.75, 1.75)
    b("Body", W, -0.5, 0.5, 0.75, 1, 0.75, 1.5)
    H = "Head"
    b(H, O, -1, 1, 0.25, 1.75, 1.5, 3)
    mb(H, W, -1, -0.5, 1.5, 1.75, 1.5, 2)
    b(H, W, -0.5, 0.5, 1.75, 2.25, 1.5, 2)
    b(H, "c_nose", -0.25, 0.25, 2.25, 2.5, 1.75, 2)
    c.eyes(H, -0.75, -0.25, 1.5, 1.75, 2, 2.5)
    mb(H, O, -1, -0.25, 0.75, 1.25, 3, 3.25)
    mb(H, O, -1, -0.5, 0.75, 1.25, 3.25, 3.5)
    mb(H, "c_paw", -1, -0.75, 0.75, 1.25, 3.5, 3.75)
    mb(H, W, -0.75, -0.5, 1.0, 1.25, 3, 3.25)
    c.j("Head", "Body", (0, 0.5, 1.75))
    quad_legs(c, "c_paw", 0.5, 0.25, -1, 0.75)
    T = "Tail"
    b(T, O, -0.5, 0.5, -2, -1, 1, 2)
    b(T, O, -0.5, 0.5, -2.25, -1.5, 2, 2.5)
    b(T, W, -0.5, 0.5, -2.5, -2, 1.25, 2.5)
    c.j("Tail", "Body", (0, -1, 1.5))
    c.j("Body", "HumanoidRootPart", (0, 0, 1.25))
    return c.done()


def owlet():
    c = Ch("Pet_Owlet", "pets", 0.25); b, mb = c.b, c.mb
    b("Body", "c_owl", -1, 1, -0.75, 0.75, 0.5, 2)
    b("Body", "c_cream", -0.75, 0.75, 0.75, 1, 0.5, 1.75)
    b("Body", "c_owl2", -0.5, 0.5, -1, -0.75, 0.5, 1)
    H = "Head"
    b(H, "c_owl", -1.25, 1.25, -1, 1, 2, 3.5)
    b(H, "c_cream", -1, 1, 1, 1.25, 2.25, 3.25)
    c.eyes(H, -0.75, -0.25, 1.25, 1.5, 2.5, 3)
    b(H, "c_beak", -0.25, 0.25, 1.25, 1.5, 2.25, 2.5)
    mb(H, "c_owl2", -1.25, -0.75, -0.25, 0.25, 3.5, 3.75)
    mb(H, "c_owl2", -1.25, -1, -0.25, 0.25, 3.75, 4)
    c.j("Head", "Body", (0, 0, 2))
    mb("Wing{S}", "c_owl2", -1.25, -1, -0.5, 0.5, 0.75, 2)
    mb("Wing{S}", "c_owl2", -1.5, -1.25, -0.5, 0.25, 0.75, 1.5)
    c.j("Wing{S}", "Body", (-1, 0, 2), True)
    mb("Leg{S}", "c_beak", -0.75, -0.25, 0, 0.75, 0, 0.5)
    c.j("Leg{S}", "Body", (-0.5, 0.25, 0.5), True)
    c.j("Body", "HumanoidRootPart", (0, 0, 1))
    return c.done()


def bunny():
    c = Ch("Pet_Bunny", "pets", 0.25); b, mb = c.b, c.mb
    W, P = "c_bun", "c_bunpink"
    b("Body", W, -0.75, 0.75, -1, 0.5, 0.5, 1.75)
    b("Body", W, -0.25, 0.25, -1.25, -1, 0.75, 1.25)
    H = "Head"
    b(H, W, -1, 1, 0, 1.5, 1.5, 2.75)
    c.eyes(H, -0.75, -0.25, 1.25, 1.5, 1.75, 2.25)
    b(H, P, -0.25, 0.25, 1.5, 1.75, 1.75, 2)
    mb(H, P, -1, -0.75, 1.25, 1.5, 1.5, 1.75)
    c.j("Head", "Body", (0, 0.5, 1.5))
    mb("Ear{S}", W, -1, -0.25, 0.25, 0.75, 2.75, 4.25)
    mb("Ear{S}", P, -0.75, -0.5, 0.5, 0.75, 3, 4)
    c.j("Ear{S}", "Head", (-0.625, 0.5, 2.75), True)
    mb("LegF{S}", W, -0.75, -0.25, 0.25, 0.75, 0, 0.5)
    mb("LegB{S}", W, -1, -0.25, -1, 0.25, 0, 0.5)
    c.j("LegF{S}", "Body", (-0.5, 0.5, 0.5), True); c.j("LegB{S}", "Body", (-0.625, -0.375, 0.5), True)
    c.j("Body", "HumanoidRootPart", (0, 0, 1))
    return c.done()


def flowerdeer():
    c = Ch("Pet_FlowerDeer", "pets", 0.25); b, mb = c.b, c.mb
    D = "c_deer"
    b("Body", D, -0.75, 0.75, -1.25, 1, 1.25, 2.25)
    b("Body", "c_cream", -0.5, 0.5, 1, 1.25, 1.25, 2)
    for (x0, y0) in ((-0.5, -0.75), (0, 0.25), (0.25, -0.75)):
        b("Body", "c_cream", x0, x0 + 0.5, y0, y0 + 0.5, 2, 2.25)
    H = "Head"
    b(H, D, -0.5, 0.5, 0.5, 1.25, 2, 2.5)
    b(H, D, -0.75, 0.75, 0.5, 1.75, 2.25, 3.25)
    b(H, "c_cream", -0.5, 0.5, 1.75, 2.25, 2.25, 2.75)
    b(H, "c_nose", -0.25, 0.25, 2.25, 2.5, 2.5, 2.75)
    c.eyes(H, -0.75, -0.25, 1.5, 1.75, 2.75, 3.25)
    mb(H, D, -1.25, -0.75, 1, 1.25, 3, 3.25)
    mb(H, "v_wood", -0.5, -0.25, 0.75, 1, 3.25, 3.75)
    mb(H, "v_wood", -1, -0.5, 0.75, 1, 3.75, 4)
    mb(H, "v_wood", -1, -0.75, 0.75, 1, 4, 4.25)
    mb(H, "c_leaf", -0.5, -0.25, 0.75, 1.25, 3.75, 4)
    mb(H, "c_pink", -1.25, -0.5, 0.5, 1.25, 4.25, 4.5)
    b(H, "neon:#FFE070", -1, -0.75, 0.75, 1, 4.5, 4.75); b(H, "neon:#FFE070", 0.75, 1, 0.75, 1, 4.5, 4.75)
    b(H, "c_pink", -1, -0.75, 0.5, 1.25, 4.5, 4.75); b(H, "c_pink", 0.75, 1, 0.5, 1.25, 4.5, 4.75)
    b(H, "c_pink", -1.25, -0.5, 0.75, 1, 4.5, 4.75); b(H, "c_pink", 0.5, 1.25, 0.75, 1, 4.5, 4.75)
    b(H, "neon:#FFE070", -1, -0.75, 0.75, 1, 4.5, 4.75); b(H, "neon:#FFE070", 0.75, 1, 0.75, 1, 4.5, 4.75)
    c.j("Head", "Body", (0, 0.75, 2.25))
    quad_legs(c, D, 0.5, 0.5, -1.25, 1.25, hoof="c_hoof")
    b("Tail", "c_white", -0.25, 0.25, -1.5, -1.25, 1.75, 2.25); c.j("Tail", "Body", (0, -1.25, 2))
    c.j("Body", "HumanoidRootPart", (0, 0, 1.75))
    return c.done()


def dragon(mid, K, crown=False):
    """K: body, body2(wings/leg dark), belly, horn, crest, eye(neon hex), tip"""
    c = Ch(mid, "pets", 0.25); b, mb = c.b, c.mb
    b("Body", K["body"], -0.75, 0.75, -1, 0.75, 0.75, 2)
    b("Body", K["belly"], -0.5, 0.5, 0.75, 1, 0.75, 1.75)
    b("Body", K["crest"], -0.25, 0.25, -0.75, 0.25, 2, 2.25)
    H = "Head"
    b(H, K["body"], -0.75, 0.75, 0.25, 1.75, 2, 3)
    b(H, K["body"], -0.5, 0.5, 1.75, 2.5, 2, 2.5)
    mb(H, "c_nose", -0.5, -0.25, 2.25, 2.5, 2.25, 2.5)
    b(H, K["belly"], -0.5, 0.5, 1.75, 2.5, 1.75, 2)
    mb(H, "neon:" + K["eye"], -0.75, -0.25, 1.5, 1.75, 2.5, 2.75)
    mb(H, "c_eye", -0.5, -0.25, 1.5, 1.75, 2.5, 2.75)
    mb(H, K["horn"], -0.75, -0.5, 0.25, 0.5, 3, 3.5)
    mb(H, K["horn"], -0.75, -0.5, 0, 0.25, 3.25, 3.75)
    if crown:
        b(H, "c_gold", -0.5, 0.5, 0.5, 1.5, 3, 3.25)
        for x0, y0 in ((-0.5, 0.5), (0.25, 0.5), (-0.5, 1.25), (0.25, 1.25)):
            b(H, "c_gold", x0, x0 + 0.25, y0, y0 + 0.25, 3.25, 3.75)
        b(H, "neon:" + K["gem"], -0.25, 0.25, 1.25, 1.5, 3.25, 3.5)
    else:
        b(H, K["crest"], -0.25, 0.25, 0.25, 1, 3, 3.25)
    c.j("Head", "Body", (0, 0.5, 2))
    for S, sg in (("L", -1), ("R", 1)):
        P = "Wing" + S
        for (a0, a1, z0, z1, y0, y1) in ((0.75, 1.25, 2, 2.5, -0.5, 0.25), (1.25, 1.75, 2.25, 2.75, -0.75, 0.25),
                                         (1.75, 2.25, 2.5, 3.0, -0.75, 0.0)):
            xa, xb = sorted((sg * a0, sg * a1)); b(P, K["wing"], xa, xb, y0, y1, z0, z1)
        xa, xb = sorted((sg * 2.25, sg * 2.5)); b(P, K["tip"], xa, xb, -0.75, 0.0, 2.75, 3.25)
        c.j(P, "Body", (sg * 0.75, -0.125, 2.25))
    quad_legs(c, K["body2"], 0.5, 0.25, -1, 0.75)
    T = "Tail"
    b(T, K["body"], -0.25, 0.25, -2, -1, 1, 1.5)
    b(T, K["body"], -0.25, 0.25, -2.25, -2, 1.25, 1.75)
    b(T, K["tip"], -0.5, 0.5, -2.75, -2.25, 1.5, 2)
    c.j("Tail", "Body", (0, -1, 1.25))
    c.j("Body", "HumanoidRootPart", (0, 0, 1.25))
    return c.done()


def unicorn(mid, K):
    c = Ch(mid, "pets", 0.25); b, mb = c.b, c.mb
    B = K["body"]
    b("Body", B, -1, 1, -1.25, 1, 1.25, 2.5)
    H = "Head"
    b(H, B, -0.5, 0.5, 0.5, 1.25, 2.25, 2.75)
    b(H, B, -0.75, 0.75, 0.75, 2, 2.5, 3.5)
    b(H, B, -0.5, 0.5, 2, 2.75, 2.5, 3)
    mb(H, K["nose"], -0.5, -0.25, 2.5, 2.75, 2.75, 3)
    c.eyes(H, -0.75, -0.25, 1.75, 2, 3, 3.5)
    mb(H, B, -0.75, -0.5, 1, 1.25, 3.5, 3.75)
    b(H, K["horn"], -0.25, 0.25, 1.25, 1.75, 3.5, 4.25)
    b(H, "neon:" + K["tip"], -0.25, 0.25, 1.5, 1.75, 4.25, 4.75)
    # mane: chunky steps down the neck
    b(H, K["mane"], -0.25, 0.25, 0.5, 1.0, 3.5, 4.0)
    b(H, K["mane"], -0.25, 0.25, 0.25, 0.75, 3.0, 3.5)
    b(H, K["mane2"], -0.25, 0.25, 0.0, 0.5, 2.5, 3.0)
    b(H, K["mane2"], -0.25, 0.25, 0.75, 1.0, 4.0, 4.25)
    c.j("Head", "Body", (0, 0.75, 2.5))
    quad_legs(c, B, 0.5, 0.5, -1.25, 1.25, hoof=K["hoof"])
    T = "Tail"
    b(T, K["mane"], -0.25, 0.25, -1.75, -1.25, 1.75, 2.75)
    b(T, K["mane2"], -0.25, 0.25, -2, -1.75, 1.0, 2.25)
    c.j("Tail", "Body", (0, -1.25, 2.25))
    c.j("Body", "HumanoidRootPart", (0, 0, 1.75))
    return c.done()


CH = {
    "Guardian_Forest": bear,
    "Pet_Hedgehog": hedgehog, "Pet_FoxCub": foxcub, "Pet_Owlet": owlet, "Pet_Bunny": bunny,
    "Pet_FlowerDeer": flowerdeer,
    "Pet_WoodDragon": lambda: dragon("Pet_WoodDragon", dict(body="c_bark", body2="v_wood_dk", belly="c_bark_lt",
                                     horn="c_bark_lt", crest="c_leaf", wing="c_leaf", tip="c_leaf2", eye="#9CFF5A")),
    "Pet_CrystalUnicorn": lambda: unicorn("Pet_CrystalUnicorn", dict(body="c_pearl", nose="c_bunpink", horn="v_gem_blue",
                                          tip="#7FE8FF", mane="v_gem_blue", mane2="v_gem_purple", hoof="c_gold")),
    "Pet_NeonUnicorn": lambda: unicorn("Pet_NeonUnicorn", dict(body="c_navy", nose="c_eye", horn="neon:#FF4FD8",
                                       tip="#FFFFFF", mane="neon:#FF4FD8", mane2="neon:#4FE3FF", hoof="neon:#4FE3FF")),
    "Pet_CrownDragon": lambda: dragon("Pet_CrownDragon", dict(body="c_royal", body2="c_royal2", belly="c_gold",
                                      horn="c_gold", crest="c_gold", wing="c_royal2", tip="c_gold", eye="#FFD84A",
                                      gem="#FF4FD8"), crown=True),
}


def ch_build(ids=None):
    for mid in (ids or list(CH)):
        finish_model(CH[mid]())
    with open(os.path.join(ROOT, "assets", "models", "chars_rig.json"), "w", encoding="utf-8") as f:
        json.dump(REG_RIG, f, indent=1)
    return {k: (REG[k]["total"], REG[k]["size_xyz"]) for k in REG}


def ch_build_all():
    bpy.ops.wm.read_homefile(use_empty=True)
    REG.clear(); REG_RIG.clear()
    return ch_build()


def ch_export_all(ids=None):
    for o in [o for o in bpy.context.scene.collection.objects if o.get("sad_export") is not None]:
        bpy.data.objects.remove(o, do_unlink=True)
    w = bpy.context.window_manager.windows[0]
    ar = [a for a in w.screen.areas if a.type == "VIEW_3D"][0]
    rg = [r for r in ar.regions if r.type == "WINDOW"][0]
    out = []
    for mid in (ids or list(CH)):
        with bpy.context.temp_override(window=w, area=ar, region=rg):
            out.append(export_model(mid))
    _show(list(REG))
    with open(os.path.join(ROOT, "tools", "blender", "sad_chars_stats.json"), "w", encoding="utf-8") as f:
        json.dump(REG, f, indent=1, ensure_ascii=False)
    return out


PETS = ["Pet_Hedgehog", "Pet_FoxCub", "Pet_Owlet", "Pet_Bunny", "Pet_FlowerDeer", "Pet_WoodDragon"]
EXCL = ["Pet_CrystalUnicorn", "Pet_NeonUnicorn", "Pet_CrownDragon"]


def ch_render_all():
    out = {}
    B = "Guardian_Forest"
    out["bear_front"] = render_set("bear_front", [(B, (0, 0, 0), 0)], res=(900, 1100), d=(0.45, 1.0, 0.32), pad=0.9)
    out["bear_side"] = render_set("bear_side", [(B, (0, 0, 0), 0)], res=(900, 1100), d=(1.0, 0.15, 0.25), pad=0.9, dummy=False)
    out["bear_back"] = render_set("bear_back", [(B, (0, 0, 0), 0)], res=(900, 1100), d=(-0.6, -1.0, 0.45), pad=0.9, dummy=False)
    out["pets_forest"] = render_set("pets_forest", [(p, (-i * 4.2, 0, 0), 0) for i, p in enumerate(PETS)],
                                    res=(2200, 700), d=(0.25, 1.0, 0.38), pad=0.95, lens=70)
    out["pets_exclusive"] = render_set("pets_exclusive", [(p, (-i * 4.6, 0, 0), 0) for i, p in enumerate(EXCL)],
                                       res=(1400, 700), d=(0.3, 1.0, 0.38), pad=0.95, lens=70)
    return out


def ch_overview():
    from PIL import Image  # noqa (Blender python may lack PIL) -> composed outside
