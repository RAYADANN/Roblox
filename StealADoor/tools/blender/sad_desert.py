# Steal a Door - agent 3d-desert: Desert world (stone sphinx guardian, 6 Desert pets, Desert lootboxes x5, Desert pedestal).
# Same pipeline/style as Ice (sad_ice.py) / Forest (sad_chars.py + sad_vox3.py lootbox A + sad_vox.py pedestal).
# Sphinx uses EXACTLY the bear's part names and joint points -> Forest guardian clips retarget 1:1,
# but its own silhouette: V-torso (narrow waist, broad chest), tall folded falcon wings, nemes headdress, long lion tail.
# Usage (Blender MCP, every call):
#   ROOT = r"C:\Projects\Roblox\StealADoor"; exec(open(ROOT + r"\tools\blender\sad_desert.py", encoding="utf-8").read())
#   de_build_all(); de_render(); de_export(["Guardian_Desert"])   # export <= 2 models per MCP call
import os, json, math
ROOT = globals().get("ROOT", r"C:\Projects\Roblox\StealADoor")
exec(open(os.path.join(ROOT, "tools", "blender", "sad_ice.py"), encoding="utf-8").read(), globals())
PREV = os.path.join(ROOT, "docs", "references", "3d_previews", "desert")

DESN = "#FFC83D"     # Desert accent neon (sphinx eyes, hieroglyph slits, pedestal ring)
RUBY = "#FF3D5A"     # Golden Cobra eyes
TURQ = "#38F0E0"     # Sphinx Cat eyes
for k, c0, c1, kw in (
    ("d_stone", "#7E7262", "#CBB89A", dict(rough=0.8)), ("d_stone2", "#5E5446", "#9A8A72", dict(rough=0.8)),
    ("d_lapis", "#14307A", "#3A68D8", dict(rough=0.35)), ("d_lapis2", "#0E2460", "#2A50B0", dict(rough=0.35)),
    ("d_turq", "#0E8070", "#3AD8BE", dict(rough=0.3)), ("d_claw", "#2A2018", "#4A3A2C", dict(rough=0.4)),
    ("d_tuft", "#4A2E18", "#7A4E2A", {}), ("d_sand", "#C89A58", "#F6DCA0", dict(rough=0.9)),
    ("d_sand2", "#B08046", "#E2C084", dict(rough=0.9)),
    ("d_ss", "#B48A54", "#EACB92", dict(rough=0.8)), ("d_ss2", "#9C7444", "#D4B07A", dict(rough=0.8)),
    ("d_fen", "#C2702C", "#F2A858", {}), ("d_fen2", "#8A4A1C", "#BC7438", {}),
    ("d_scar", "#0B5664", "#28B4BE", dict(rough=0.2, metal=0.3)), ("d_scar2", "#06303A", "#136672", dict(rough=0.3)),
    ("d_camel", "#B07C48", "#E4B278", {}), ("d_camel2", "#8A5A30", "#BA8650", {}),
    ("d_red", "#9C2018", "#E44436", {}),
    ("d_liz", "#BC4A16", "#F28A34", {}), ("d_liz2", "#6A2610", "#A24020", {}),
    ("d_gold", "#C8860C", "#FFE45A", dict(rough=0.22, metal=0.35)), ("d_cobra2", "#3E220C", "#6E421C", {}),
    ("d_cat", "#16121E", "#3A3046", dict(rough=0.35)),
):
    MDEF(k, c0, c1, stud=0.62, ao=0.45, **kw)


def _stripes(c, part, keys, x0, x1, y0, y1, z0, z1, mirror=False):
    """horizontal bands (one grid row each) alternating keys, bottom -> top"""
    g = c.g; n = int(round((z1 - z0) / g))
    for i in range(n):
        z = z0 + i * g
        (c.mb if mirror else c.b)(part, keys[i % len(keys)], x0, x1, y0, y1, z, z + g)


# =============================================================== GUARDIAN: stone sphinx (bear rig, same joints)
def sphinx():
    c = Ch("Guardian_Desert", "guardians", 0.5); b, mb = c.b, c.mb; c.root = "Torso"
    S, S2, L, Gd, TQ = "d_stone", "d_stone2", "d_lapis", "c_gold", "d_turq"
    NE = "neon:" + DESN
    T = "Torso"
    # V-torso: narrow waist, broad chest + shoulders (not the bear/yeti barrel)
    b(T, S, -3.5, 3.5, -2.5, 2, 4.5, 6.5)
    b(T, S, -3, 3, -2.5, 2, 6.5, 8)
    b(T, Gd, -4, 4, -3, 2.5, 6, 6.5)                       # gold belt
    b(T, L, -1, 1, 2.5, 3, 5.5, 6.5)                       # lapis buckle
    b(T, S, -4.5, 4.5, -3, 2.5, 8, 11.5)
    b(T, S, -5, 5, -2.5, 2, 9.5, 11.5)
    b(T, S, -3.5, 3.5, -3, 1, 11.5, 12.5)
    for (x0, z0) in ((-2, 5), (1.5, 7), (-3.5, 9)): b(T, S2, x0, x0 + 0.5, 2, 2.5, z0, z0 + 1)     # weathering cracks
    b(T, S2, -1.5, 1.5, 2, 2.5, 7, 7.5)                    # abs line
    # usekh broad collar on the chest: gold / lapis / turquoise bands + neon scarab gem in the centre
    b(T, Gd, -4, 4, 2.5, 3, 10.5, 11.5)
    b(T, L, -3.5, 3.5, 2.5, 3, 9.5, 10.5)
    b(T, TQ, -3, 3, 2.5, 3, 9, 9.5)
    b(T, Gd, -2.5, 2.5, 2.5, 3, 8.5, 9)
    for x0 in (-2.5, -1.5, 1, 2): b(T, Gd, x0, x0 + 0.5, 2.5, 3, 8, 8.5)
    b(T, NE, -0.5, 0.5, 3, 3.5, 9, 10)
    # folded falcon wings rising from the back, tips above the head (main silhouette)
    mb(T, S, -4.5, -1, -4.5, -3, 8.5, 12.5)
    mb(T, L, -6, -1.5, -5, -3.5, 12, 13.5)                 # coverts: lapis / gold / turquoise rows
    mb(T, Gd, -6.5, -1.5, -5, -3.5, 13.5, 14)
    mb(T, TQ, -6.5, -2, -5, -3.5, 14, 14.5)
    # primaries flare outward + upward, alternating lapis / stone, gold tips
    for n, (x0, z0, z1) in enumerate(((-9, 10, 19), (-8, 10.5, 18.5), (-7, 12, 17.5), (-6, 14.5, 16.5), (-5, 14.5, 16), (-4, 14.5, 15.5))):
        mb(T, L if n % 2 == 0 else S, x0, x0 + 1, -5, -3.5, z0, z1 - 0.5)
        mb(T, Gd, x0, x0 + 1, -5, -3.5, z1 - 0.5, z1)
    mb(T, S2, -9.5, -9, -4.5, -4, 11, 18)                   # outer edge
    # lion tail: long, curling up, dark tuft
    b("Tail", S, -0.5, 0.5, -5, -3.5, 5, 6)
    b("Tail", S, -0.5, 0.5, -7, -5, 4.5, 5.5)
    b("Tail", S, -0.5, 0.5, -8, -7, 5, 7.5)
    b("Tail", "d_tuft", -1, 1, -8.5, -6.5, 7.5, 9)
    c.j("Tail", "Torso", (0, -3.5, 5.75))
    # legs: lion haunch + paw with claws
    mb("Leg{S}", S, -4.5, -1, -1.5, 2, 1.5, 5)
    mb("Leg{S}", S, -4.5, -1, -2, 1.5, 3.5, 5)
    mb("Leg{S}", S2, -3.5, -2, 2, 2.5, 2, 3)
    mb("Foot{S}", S, -4.5, -1, -2, 3, 0, 1.5)
    for x0 in (-3.5, -2.5): mb("Foot{S}", S2, x0, x0 + 0.5, 2.5, 3, 0.5, 1.5)
    for x0 in (-4.5, -3, -1.5): mb("Foot{S}", "d_claw", x0, x0 + 0.5, 3, 3.5, 0, 0.5)
    mb("Foot{S}", "d_sand", -4.5, -2.5, -2, 0, 1.5, 2)      # sand on the paw
    c.j("Leg{S}", "Torso", (-2.75, 0.25, 5), True); c.j("Foot{S}", "Leg{S}", (-2.75, 0.25, 1.5), True)
    # arms: shoulder cap + gold armband / forearm with lapis-gold bracer + neon glyph / big lion paw
    mb("Arm{S}", S, -7, -5, -1.5, 1.5, 7.5, 11.5)
    mb("Arm{S}", S, -7.5, -4.5, -2, 2, 10.5, 12)
    mb("Arm{S}", Gd, -7.5, -4.5, -2, 2, 8.5, 9)
    mb("Forearm{S}", S, -7.5, -5, -1.5, 1.5, 4.5, 7.5)
    mb("Forearm{S}", Gd, -8, -4.5, -2, 2, 5, 5.5)
    mb("Forearm{S}", L, -8, -4.5, -2, 2, 5.5, 6.5)
    mb("Forearm{S}", Gd, -8, -4.5, -2, 2, 6.5, 7)
    mb("Forearm{S}", NE, -8.5, -8, -0.5, 0.5, 5.5, 6.5)
    mb("Hand{S}", S, -8, -4.5, -1.5, 2.5, 2.5, 4.5)
    for x0 in (-7, -6): mb("Hand{S}", S2, x0, x0 + 0.5, 2, 2.5, 3, 4.5)
    for x0 in (-7.5, -6.5, -5.5): mb("Hand{S}", "d_claw", x0, x0 + 0.5, 2.5, 3, 2.5, 3)
    c.j("Arm{S}", "Torso", (-6.25, 0, 11), True); c.j("Forearm{S}", "Arm{S}", (-6.25, 0.25, 7.5), True)
    c.j("Hand{S}", "Forearm{S}", (-6.25, 0.5, 4.5), True)
    # head: stone face + striped nemes headdress (trapezoid silhouette), neon eyes with kohl, uraeus
    H = "Head"
    b(H, S, -2.5, 2.5, 1, 4, 10.5, 13.5)
    b(H, S, -2.5, 2.5, 2, 6, 11, 14.5)
    _stripes(c, H, (L, Gd), -3, 3, 0.5, 5.5, 13.5, 16)
    b(H, Gd, -2.5, 2.5, 1, 5, 16, 16.5)
    b(H, Gd, -3, 3, 5.5, 6, 14, 14.5)                      # brow band
    _stripes(c, H, (Gd, L), -4, -2.5, 1.5, 5, 10.5, 14, mirror=True)        # side lappets (flare out)
    _stripes(c, H, (L, Gd), -4.5, -4, 1.5, 4.5, 10.5, 12.5, mirror=True)
    _stripes(c, H, (Gd, L), -3.5, -2.5, 5, 6, 9.5, 12, mirror=True)         # front lappets over the shoulders
    _stripes(c, H, (L, Gd), -1, 1, 0, 1, 11, 13.5)                          # back queue
    mb(H, NE, -2.5, -1, 5.5, 6, 12.5, 13)                   # glowing eyes
    mb(H, "c_eye", -1.5, -1, 5.5, 6, 12.5, 13)              # pupils
    mb(H, "c_eye", -2.5, -1, 5.5, 6, 13, 13.5)              # kohl liner
    b(H, S2, -0.5, 0.5, 6, 7, 11.5, 13)                     # nose
    b(H, S2, -1.5, 1.5, 5.5, 6, 11, 11.5)                   # lips line
    b(H, L, -1, 1, 6, 6.5, 14.5, 15.5)                      # uraeus: lapis hood + gold cobra
    b(H, Gd, -0.5, 0.5, 6.5, 7, 14.5, 16)
    c.j("Head", "Torso", (0, 2, 11.5))
    b("Jaw", S, -2, 2, 3, 6, 10, 11)
    _stripes(c, "Jaw", (L, Gd), -0.5, 0.5, 5, 6, 8, 10)     # braided false beard
    c.j("Jaw", "Head", (0, 6, 11.5))
    c.j("Torso", "HumanoidRootPart", (0, -0.25, 5.0))
    return c.done()


# =============================================================== DESERT PETS (g = 0.25)
def fennec():
    c = Ch("Pet_Fennec", "pets", 0.25); b, mb = c.b, c.mb
    O, O2 = "d_fen", "d_fen2"
    b("Body", O, -0.75, 0.75, -1, 0.75, 0.75, 1.75)
    b("Body", "c_cream", -0.5, 0.5, 0.75, 1, 0.75, 1.5)
    b("Body", O2, -0.5, 0.5, -1, 0.25, 1.75, 2)
    b("Body", "d_lapis", -0.75, 0.75, 0.25, 0.75, 1.75, 2)           # lapis collar + gold amulet (accent vs sand)
    b("Body", "d_lapis", -0.75, 0.75, 0.75, 1, 1.5, 1.75)
    b("Body", "c_gold", -0.25, 0.25, 1, 1.25, 1.25, 1.75)
    H = "Head"
    b(H, O, -1, 1, 0.25, 1.75, 1.5, 2.75)
    b(H, "c_cream", -0.5, 0.5, 1.75, 2.25, 1.5, 2)
    b(H, "c_nose", -0.25, 0.25, 2.25, 2.5, 1.75, 2)
    c.eyes(H, -0.75, -0.25, 1.5, 1.75, 2, 2.5)
    mb(H, "c_cream", -1.25, -1, 0.5, 1.5, 1.5, 2)
    mb(H, O, -1.25, -0.25, 0.75, 1.25, 2.75, 3.5)                    # huge ears
    mb(H, O, -1.5, -0.5, 0.75, 1.25, 3.5, 4.25)
    mb(H, O, -1.5, -0.75, 0.75, 1.25, 4.25, 4.75)
    mb(H, "c_bunpink", -1.25, -0.75, 1.25, 1.5, 3, 4.25)
    mb(H, O2, -1.5, -1, 0.75, 1.25, 4.75, 5)
    c.j("Head", "Body", (0, 0.5, 1.75))
    quad_legs(c, O2, 0.5, 0.25, -1, 0.75)
    T = "Tail"
    b(T, O, -0.5, 0.5, -2, -1, 1, 1.75)
    b(T, O, -0.5, 0.5, -2.5, -1.75, 1.5, 2.25)
    b(T, "c_paw", -0.5, 0.5, -2.75, -2.25, 2, 2.5)
    c.j("Tail", "Body", (0, -1, 1.5))
    c.j("Body", "HumanoidRootPart", (0, 0, 1.25))
    return c.done()


def scarab():
    c = Ch("Pet_Scarab", "pets", 0.25); b, mb = c.b, c.mb
    K, K2 = "d_scar", "d_scar2"
    b("Body", K2, -0.75, 0.75, -1, 1, 0.5, 1.25)
    mb("Body", K2, -1.25, -0.75, -0.5, -0.25, 0, 0.75)                # middle legs (static)
    mb("Wing{S}", K, -1.25, 0, -1.5, 0.5, 1, 2)                       # elytra halves (open for flight)
    mb("Wing{S}", K, -1, 0, -1.25, 0.25, 2, 2.25)
    mb("Wing{S}", "c_gold", -0.25, 0, -1.5, 0.5, 2, 2.25)             # gold seam
    mb("Wing{S}", "c_gold", -1.25, -1, -1.5, 0.5, 1, 1.25)            # gold rim
    mb("Wing{S}", K2, -0.75, -0.5, -1, -0.75, 2.25, 2.5)              # spots
    c.j("Wing{S}", "Body", (-0.5, 0.5, 1.75), True)
    H = "Head"
    b(H, K2, -0.75, 0.75, 0.75, 2, 0.5, 1.75)
    b(H, "c_gold", -0.75, 0.75, 2, 2.25, 0.5, 0.75)                   # gold clypeus rake
    for x0 in (-0.75, 0.5): b(H, "c_gold", x0, x0 + 0.25, 2.25, 2.5, 0.5, 0.75)
    b(H, "c_gold", -0.25, 0.25, 1.5, 2, 1.75, 2.25)                   # horn
    b(H, "c_gold", -0.25, 0.25, 1.75, 2.25, 2.25, 2.5)
    c.eyes(H, -0.75, -0.25, 1.75, 2, 1, 1.5)
    c.j("Head", "Body", (0, 1, 1))
    quad_legs(c, K2, 1.0, 0.25, -1, 0.75)
    c.j("Body", "HumanoidRootPart", (0, 0, 0.75))
    return c.done()


def camelcalf():
    c = Ch("Pet_CamelCalf", "pets", 0.25); b, mb = c.b, c.mb
    C, C2 = "d_camel", "d_camel2"
    b("Body", C, -0.75, 0.75, -1.25, 1, 1.5, 2.5)
    b("Body", "d_red", -1, 1, -0.75, 0.5, 1.75, 2.75)                 # saddle blanket (red/lapis, gold tassels)
    b("Body", "d_lapis", -1, 1, -0.75, 0.5, 2, 2.25)
    b("Body", "d_red", -0.75, 0.75, -0.5, 0.25, 2, 2.75)
    b("Body", C, -0.5, 0.5, -0.5, 0.25, 2.75, 3.25)                   # hump
    for y0 in (-0.75, 0.25): mb("Body", "c_gold", -1, -0.75, y0, y0 + 0.25, 1.5, 1.75)
    H = "Head"
    b(H, C, -0.5, 0.5, 0.75, 1.5, 2, 3.25)
    b(H, C, -0.75, 0.75, 1, 2.25, 3.25, 4.25)
    b(H, "c_cream", -0.5, 0.5, 2.25, 2.75, 3.25, 3.75)
    mb(H, "c_nose", -0.5, -0.25, 2.5, 2.75, 3.5, 3.75)
    c.eyes(H, -0.75, -0.25, 2, 2.25, 3.75, 4.25)
    mb(H, C2, -1, -0.75, 1.25, 1.5, 4, 4.5)
    b(H, C2, -0.25, 0.25, 1.25, 1.75, 4.25, 4.5)
    b(H, "c_gold", -0.75, 0.75, 1, 1.25, 2.75, 3)                     # gold neck ring
    c.j("Head", "Body", (0, 1, 2.5))
    quad_legs(c, C, 0.5, 0.5, -1, 1.5, hoof="c_hoof")
    T = "Tail"
    b(T, C2, -0.25, 0.25, -1.5, -1.25, 1.25, 2.25)
    b(T, "c_paw", -0.25, 0.25, -1.5, -1.25, 1, 1.25)
    c.j("Tail", "Body", (0, -1.25, 2.25))
    c.j("Body", "HumanoidRootPart", (0, 0, 2))
    return c.done()


def sandlizard():
    c = Ch("Pet_SandLizard", "pets", 0.25); b, mb = c.b, c.mb
    L, L2, TQ = "d_liz", "d_liz2", "d_turq"
    b("Body", L, -0.75, 0.75, -1, 1, 0.5, 1.25)
    b("Body", TQ, -0.5, 0.5, -0.75, 0.75, 0.25, 0.5)                  # turquoise belly
    for y0 in (-0.75, 0.25): b("Body", L2, -0.75, 0.75, y0, y0 + 0.25, 0.75, 1.25)
    for y0 in (-0.5, 0, 0.5): b("Body", L2, -0.25, 0.25, y0, y0 + 0.25, 1.25, 1.5)   # back spikes
    H = "Head"
    b(H, L, -0.75, 0.75, 0.75, 2, 0.75, 1.75)
    b(H, L, -0.5, 0.5, 2, 2.5, 0.75, 1.25)
    c.eyes(H, -0.75, -0.25, 1.75, 2, 1.25, 1.75)
    b(H, TQ, -0.5, 0.5, 1.25, 2, 0.5, 0.75)                           # dewlap
    mb(H, TQ, -1.25, -0.75, 0.75, 1.25, 0.75, 1.75)                   # neck frill (accent)
    mb(H, L2, -1.5, -1.25, 0.75, 1.25, 1, 1.5)
    mb(H, "c_nose", -0.5, -0.25, 2.25, 2.5, 1, 1.25)
    c.j("Head", "Body", (0, 0.75, 1))
    quad_legs(c, L2, 1.0, 0.25, -1, 0.5)
    T = "Tail"
    b(T, L, -0.5, 0.5, -2, -1, 0.5, 1)
    b(T, L2, -0.5, 0.5, -1.75, -1.5, 0.75, 1)
    b(T, L, -0.25, 0.25, -3, -2, 0.5, 0.75)
    b(T, L2, -0.25, 0.25, -2.5, -2.25, 0.5, 0.75)
    b(T, L, -0.25, 0.25, -3.25, -3, 0.5, 1)
    c.j("Tail", "Body", (0, -1, 0.75))
    c.j("Body", "HumanoidRootPart", (0, 0, 0.75))
    return c.done()


def goldencobra():
    c = Ch("Pet_GoldenCobra", "pets", 0.25); b, mb = c.b, c.mb
    G, D = "d_gold", "d_cobra2"
    NR = "neon:" + RUBY
    b("Body", G, -1.25, 1.25, -1.25, 1, 0, 0.5)                       # coils
    b("Body", G, -1, 1, -1, 0.75, 0.5, 1)
    b("Body", D, -1.25, 1.25, -0.25, 0, 0, 0.5)
    b("Body", D, -1, 1, 0.25, 0.5, 0.5, 1)
    b("Body", D, -1, 1, -0.75, -0.5, 0.5, 1)
    H = "Head"
    b(H, G, -0.5, 0.5, 0, 0.75, 1, 2.5)                               # rising neck
    b(H, "c_cream", -0.25, 0.25, 0.75, 1, 1, 2.25)
    b(H, D, -0.5, 0.5, 0, 0.75, 1.5, 1.75)
    b(H, G, -1.25, 1.25, -0.25, 0.5, 2, 4.25)                         # hood
    b(H, "d_lapis", -1, 1, 0.5, 0.75, 2.25, 3.5)
    b(H, G, -0.25, 0.25, 0.5, 0.75, 2.5, 3.25)
    mb(H, D, -1.25, -1, -0.25, 0.5, 3, 3.25)
    b(H, G, -0.75, 0.75, -0.25, 1.5, 3.5, 4.5)                        # head
    b(H, G, -0.5, 0.5, 1.5, 1.75, 3.5, 4)
    mb(H, NR, -0.75, -0.25, 1.25, 1.5, 3.75, 4.25)                    # ruby eyes
    mb(H, "c_eye", -0.5, -0.25, 1.25, 1.5, 3.75, 4)
    b(H, D, -0.25, 0.25, 0, 1.25, 4.5, 4.75)                          # head stripe
    b(H, "d_red", -0.25, 0.25, 1.75, 2, 3.5, 3.75)                    # tongue
    c.j("Head", "Body", (0, 0.25, 1))
    T = "Tail"
    b(T, G, -0.25, 0.25, -1.75, -1.25, 0, 0.5)
    b(T, G, -0.25, 0.25, -2, -1.75, 0.25, 0.75)
    b(T, D, -0.25, 0.25, -2, -1.75, 0.75, 1)
    c.j("Tail", "Body", (0, -1.25, 0.25))
    c.j("Body", "HumanoidRootPart", (0, 0, 0.5))
    return c.done()


def sphinxcat():
    c = Ch("Pet_SphinxCat", "pets", 0.25); b, mb = c.b, c.mb
    K, Gd, L = "d_cat", "c_gold", "d_lapis"
    NT = "neon:" + TURQ
    b("Body", K, -0.75, 0.75, -1, 0.75, 0.75, 1.75)
    b("Body", Gd, -0.75, 0.75, 0.5, 1, 1.5, 1.75)                     # usekh collar
    b("Body", L, -0.75, 0.75, 0.75, 1, 1.25, 1.5)
    b("Body", Gd, -0.25, 0.25, 1, 1.25, 1, 1.5)
    H = "Head"
    b(H, K, -1, 1, 0.25, 1.75, 1.75, 3.25)
    b(H, K, -0.5, 0.5, 1.75, 2, 1.75, 2.25)
    b(H, "c_bunpink", -0.25, 0.25, 2, 2.25, 2, 2.25)
    mb(H, NT, -0.75, -0.25, 1.5, 1.75, 2.25, 2.75)                    # turquoise eyes, slit pupils
    mb(H, "c_eye", -0.5, -0.25, 1.5, 1.75, 2.25, 2.75)
    b(H, Gd, -1.25, 1.25, 0, 1.5, 3.25, 3.5)                          # nemes cap
    _stripes(c, H, (Gd, L), -1.25, -1, 0.25, 1.25, 1.5, 3.25, mirror=True)   # nemes lappets
    _stripes(c, H, (L, Gd), -0.5, 0.5, 0, 0.25, 1.75, 3.25)                  # back queue
    b(H, Gd, -0.25, 0.25, 1.75, 2, 3, 3.5)                            # uraeus
    mb(H, K, -1, -0.5, 0.5, 1, 3.5, 4)                                # tall ears
    mb(H, K, -1, -0.75, 0.5, 1, 4, 4.5)
    mb(H, Gd, -1.25, -1, 0.5, 0.75, 3.75, 4)                          # gold earrings
    c.j("Head", "Body", (0, 0.5, 1.75))
    quad_legs(c, K, 0.5, 0.25, -1, 0.75)
    T = "Tail"
    b(T, K, -0.25, 0.25, -1.75, -1, 1.25, 1.5)
    b(T, K, -0.25, 0.25, -2, -1.75, 1.25, 2.5)
    b(T, Gd, -0.25, 0.25, -2, -1.75, 2, 2.25)
    c.j("Tail", "Body", (0, -1, 1.5))
    c.j("Body", "HumanoidRootPart", (0, 0, 1.25))
    return c.done()


DE_CH = {"Guardian_Desert": sphinx, "Pet_Fennec": fennec, "Pet_Scarab": scarab, "Pet_CamelCalf": camelcalf,
         "Pet_SandLizard": sandlizard, "Pet_GoldenCobra": goldencobra, "Pet_SphinxCat": sphinxcat}
DE_PETS = ["Pet_Fennec", "Pet_Scarab", "Pet_CamelCalf", "Pet_SandLizard", "Pet_GoldenCobra", "Pet_SphinxCat"]


# =============================================================== LOOTBOX Desert = lootbox A (rarity colour) + sand cap + dunes at the base
def _desert_deco(v, tier):
    gems = {(ci + di, cj + dj) for ci in (-8, 7) for cj in (-8, 7) for di in (-1, 0, 1) for dj in (-1, 0, 1)}
    band = {-8, -7, 6, 7}
    for i in range(-8, 8):
        for j in range(-8, 8):
            if (i in band or j in band) and (i, j) not in gems:
                if H("ds", i, j) < 0.75: v.set(i, j, 18, "Lid", "d_sand" if H("ds3", i, j) < 0.6 else "d_sand2")
                if (i in (-8, 7) or j in (-8, 7)) and H("ds2", i, j) < 0.25: v.set(i, j, 19, "Lid", "d_sand")
    for face in SIDES:
        for u in range(-6, 6):
            if H("dd", face, u) < 0.45: v.set(*fcell(face, u, 17, 9), "Lid", "d_sand")
        for us in ((-9, -8, -7, -6), (8, 7, 6, 5)):          # dunes leaning on the corners (beside the "?")
            for n, u in enumerate(us):
                for w in range(0, 3 - n):
                    v.set(*fcell(face, u, w, 9), "Body", "d_sand" if (w + n) % 2 == 0 else "d_sand2")
                if n < 2: v.set(*fcell(face, u, 0, 10), "Body", "d_sand2")


def lootbox_desert(mid, tier):
    orig = Vox.emit

    def emit2(s, m):
        if s.g == 0.2 and not getattr(s, "_de", False):
            s._de = True; _desert_deco(s, tier)
        orig(s, m)
    Vox.emit = emit2
    try: m = lootbox3(mid, "A", tier)
    finally: Vox.emit = orig
    m.cat = "lootboxes/desert"
    return m


# =============================================================== PEDESTAL Desert: square stepped ziggurat (Top = highest part)
def pedestal_desert():
    STUD[:] = [0.5, (0, 0, 0)]
    m = Model("Pedestal_Desert", "pedestals/desert"); v = Vox(0.5)
    rn = NP(m, "Body", DESN); tn = NP(m, "Top", DESN)
    SS = ["d_ss", "d_ss2"]
    sq = lambda a, b_: [(i, j) for i in range(a, b_) for j in range(a, b_)]
    for i, j in sq(-11, 11): v.set(i, j, 0, "Body", brick_key(SS, i, j, 31, 3))
    for i, j in sq(-9, 9): v.set(i, j, 1, "Body", brick_key(SS, i, j, 32, 2))
    for i, j in sq(-7, 7):
        v.set(i, j, 2, "Body", brick_key(SS, i, j, 33, 2))
        v.set(i, j, 3, "Body", "d_lapis")
        v.set(i, j, 4, "Body", brick_key(SS, i, j, 34, 2))
    for t in range(-6, 6, 3):                                 # neon hieroglyph slits on the lapis band (4 sides)
        for (i, j) in ((t, -7), (t + 1, 6), (-7, t + 1), (6, t)):
            v.set(i, j, 3, rn, "neon:" + DESN)
    for i, j in sq(-8, 8):
        edge = i in (-8, 7) or j in (-8, 7)
        v.set(i, j, 5, "Top", "d_ss2")
        v.set(i, j, 6, "Top", "c_gold" if edge else "d_ss")
    for i, j in sq(-5, 5):
        if i in (-5, 4) or j in (-5, 4): v.set(i, j, 6, tn, "neon:" + DESN)
    for ci in (-11, 9):                                       # 4 corner obelisks (gold pyramidion), below Top
        for cj in (-11, 9):
            v.box(ci, ci + 2, cj, cj + 2, 1, 5, "Body", "d_ss2")
            v.set(ci + (ci < 0), cj + (cj < 0), 3, rn, "neon:" + DESN)
            v.box(ci, ci + 2, cj, cj + 2, 5, 6, "Body", "c_gold")
            v.set(ci + (ci > 0) * 1, cj + (cj > 0) * 1, 6, "Body", "c_gold")
    for (i0, i1, j0, j1) in ((-11, -9, -3, 1), (9, 11, 0, 4), (-2, 2, -11, -9), (1, 5, 9, 11)):   # neat sand drifts on the lower step
        for ii in range(i0, i1):
            for jj in range(j0, j1):
                if v.get(ii, jj, 1) is None and v.get(ii, jj, 0): v.set(ii, jj, 1, "Body", "d_sand")
    for n, (i, j) in enumerate(((12, 3), (-13, -2), (4, -13), (-6, 12))):   # fallen blocks
        v.box(i, i + 2 + n % 2, j, j + 2, 0, 1, "Body", "d_ss2" if n % 2 else "d_sand2")
    v.emit(m)
    m.pts = {"BoxPoint": (0, 0, 3.5), "Top": (0, 0, 3.5)}
    m.notes["top"] = "PrimaryPart = Top (z 2.5..3.5), highest part; lootbox bottom on BoxPoint"
    return m


DE_PROPS = {"Pedestal_Desert": pedestal_desert}
for _t in TIERS5:
    DE_PROPS["Lootbox_Desert_" + _t] = (lambda t=_t: lootbox_desert("Lootbox_Desert_" + t, t))


def de_build(ids=None):
    allb = dict(DE_CH); allb.update(DE_PROPS)
    for mid in (ids or list(allb)):
        GRP.clear()
        _finish(allb[mid]())
    rp = os.path.join(ROOT, "assets", "models", "desert_rig.json")
    rig = json.load(open(rp, encoding="utf-8")) if os.path.exists(rp) else {}
    rig.update({k: v for k, v in REG_RIG.items() if k in DE_CH})
    with open(rp, "w", encoding="utf-8") as f:
        json.dump(rig, f, indent=1)
    return {k: (REG[k]["total"], REG[k]["size_xyz"]) for k in REG if k in allb}


def de_build_all():
    bpy.ops.wm.read_homefile(use_empty=True)
    REG.clear(); REG_RIG.clear()
    return de_build()


def de_export(ids):
    w = bpy.context.window_manager.windows[0]
    ar = [a for a in w.screen.areas if a.type == "VIEW_3D"][0]
    rg = [r for r in ar.regions if r.type == "WINDOW"][0]
    out = []
    for mid in ids:
        with bpy.context.temp_override(window=w, area=ar, region=rg):
            out.append(export_model(mid))
    _show(list(REG))
    st = os.path.join(ROOT, "tools", "blender", "sad_desert_stats.json")
    old = json.load(open(st, encoding="utf-8")) if os.path.exists(st) else {}
    old.update({k: REG[k] for k in ids})
    json.dump(old, open(st, "w", encoding="utf-8"), indent=1, ensure_ascii=False)
    return out


def de_render(names=None):
    S = {
        "sphinx": dict(layout=[("Guardian_Desert", (0, 0, 0), 0)], res=(1000, 1100), d=(0.45, 1.0, 0.32), pad=0.9),
        "pets_desert": dict(layout=[(p, ((i % 3) * -5.4 - (i // 3) * 2.0, -(i // 3) * 9.0, 0), 0) for i, p in enumerate(DE_PETS)],
                            res=(1600, 1100), d=(0.2, 1.0, 0.62), pad=0.92, lens=60),
        "lootboxes_desert": dict(layout=[("Lootbox_Desert_" + t, (-i * 5.6, 0, 0), 0) for i, t in enumerate(TIERS5)],
                                 res=(2000, 680), dummy=False, d=(0.0, 1.0, 0.45), pad=1.08, lens=70),
        "pedestal_desert": dict(layout=[("Pedestal_Desert", (0, 0, 0), 0), ("Lootbox_Desert_Epic", (0, 0, 3.5), 0)],
                                res=(1000, 1000), pad=0.85),
    }
    setup_render(bg_top="#F2C88A", bg_bot="#FBE6C4", ground="#E2C08A")   # sand-coloured ground: check contrast
    for mt in bpy.data.materials:
        if mt.name.startswith("SADV_neon") and mt.node_tree:
            for n in mt.node_tree.nodes:
                if n.type == "EMISSION": n.inputs[1].default_value = 2.0
    out = {}
    for n, kw in S.items():
        if names and n not in names: continue
        kw = dict(kw); lay = kw.pop("layout")
        out[n] = render_set(n, lay, **kw)
    return out
