# Steal a Door - agent 3d-ice: Ice world (yeti guardian, 6 Ice pets, Ice lootboxes x5, Ice pedestal) + base Treadmill.
# Same pipeline/style as Forest (sad_chars.py: bear + pets; sad_vox3.py: lootbox A; sad_vox.py: pedestal).
# Yeti uses EXACTLY the bear's part names and joint points -> Forest guardian animations retarget 1:1.
# Usage (Blender MCP, every call):
#   ROOT = r"C:\Projects\Roblox\StealADoor"; exec(open(ROOT + r"\tools\blender\sad_ice.py", encoding="utf-8").read())
#   ice_build_all(); ice_render_all(); ice_export(["Guardian_Ice", ...])   # export in batches of <=3
import os, json, math
ROOT = globals().get("ROOT", r"C:\Projects\Roblox\StealADoor")
exec(open(os.path.join(ROOT, "tools", "blender", "sad_chars.py"), encoding="utf-8").read(), globals())
_MS_KEEP = dict(MS)
exec(open(os.path.join(ROOT, "tools", "blender", "sad_vox3.py"), encoding="utf-8").read(), globals())
MS.update(_MS_KEEP)
PREV = os.path.join(ROOT, "docs", "references", "3d_previews", "ice")

ICEN = "#7FE8FF"   # Ice accent neon (eyes, crystal tips, runes)
for k, c0, c1, kw in (
    ("i_fur", "#AFC0D8", "#FFFFFF", {}), ("i_fur2", "#7F96BA", "#C9D7EA", {}),
    ("i_skin", "#2F4E80", "#6E98CE", {}), ("i_skin2", "#4A6EA4", "#9CC0EA", {}),
    ("i_horn", "#7A6E62", "#E8DCC4", {}), ("i_tooth", "#C8CCD4", "#FFFFFF", dict(rough=0.3)),
    ("i_black", "#141822", "#343C52", {}), ("i_scarf", "#B01E26", "#FF5248", {}),
    ("i_afox", "#B8C6DC", "#FFFFFF", {}), ("i_afox2", "#8A9CBA", "#CAD6E8", {}),
    ("i_seal", "#A8B2C2", "#EEF2F8", {}), ("i_seal2", "#7E8AA0", "#B8C2D2", {}),
    ("i_speck", "#2A2E3A", "#4A5266", {}), ("i_wolf", "#4C6488", "#93AACC", {}), ("i_wolf2", "#384C6C", "#6A82A8", {}),
    ("i_fdrag", "#3E86D0", "#9AD4FF", {}), ("i_fdrag2", "#2A5EA8", "#5E9EE8", {}),
    ("i_snow", "#C8D8EE", "#FFFFFF", dict(rough=0.7)),
    ("i_stone", "#46607E", "#8AA6C6", dict(rough=0.8)), ("i_stone2", "#3C5472", "#7894B6", dict(rough=0.8)),
    ("i_ice", "#6FA8DC", "#DDF3FF", dict(rough=0.15)),
    ("t_body", "#B9C2D0", "#F6F8FB", dict(rough=0.4)), ("t_body2", "#4E5868", "#848E9E", dict(rough=0.5)),
    ("t_orange", "#E04E0C", "#FF8E2E", dict(rough=0.4)), ("t_bolt", "#F29A00", "#FFE14A", dict(rough=0.35)),
    ("t_belt", "#1A1D24", "#30343C", dict(rough=0.9)), ("t_screen", "#0C111C", "#18233A", dict(rough=0.2)),
):
    MDEF(k, c0, c1, stud=0.62, ao=0.45, **kw)
ICE = "w3_icecrys"


# =============================================================== GUARDIAN: snow yeti (bear rig, same joints)
def yeti():
    c = Ch("Guardian_Ice", "guardians", 0.5); b, mb = c.b, c.mb; c.root = "Torso"
    W, W2, SK, SK2, HN = "i_fur", "i_fur2", "i_skin", "i_skin2", "i_horn"
    NE = "neon:" + ICEN

    def crystal(part, x0, y0, z0, h, tip=True):
        b(part, ICE, x0, x0 + 1, y0, y0 + 1, z0, z0 + h / 2)
        b(part, ICE, x0, x0 + 1, y0 - 0.5, y0 + 0.5, z0 + h / 2, z0 + h)     # leans back
        if tip: b(part, NE, x0, x0 + 0.5, y0 - 0.5, y0, z0 + h, z0 + h + 0.5)
        else: b(part, ICE, x0, x0 + 0.5, y0 - 0.5, y0, z0 + h, z0 + h + 0.5)
    # torso: barrel + hump, shaggy chest plate with jagged fringe
    b("Torso", W, -4.5, 4.5, -3.5, 3, 4.5, 11)
    b("Torso", W, -5, 5, -3, 2.5, 5.5, 10)
    b("Torso", W, -4, 4, -3.5, 1, 11, 12.5)
    b("Torso", W2, -3, 3, 3, 3.5, 6, 10.5)
    b("Torso", W2, -2, 2, 3.5, 4, 7, 10)
    for x0 in (-3, -2, -1, 0, 1, 2): b("Torso", W2, x0, x0 + 0.5, 3, 3.5, 5.5, 6)
    for x0 in (-4.5, -3.5, -2.5, -1.5, -0.5, 0.5, 1.5, 2.5, 3.5):
        b("Torso", W2, x0, x0 + 0.5, 2.5, 3, 4, 4.5); b("Torso", W2, x0 + 0.5, x0 + 1, -3.5, -3, 4, 4.5)
    for z0 in (6, 7.5, 9): b("Torso", W2, -5.5, -5, -2, 1.5, z0, z0 + 0.5); b("Torso", W2, 5, 5.5, -2, 1.5, z0, z0 + 0.5)
    # ice crystals growing out of the hump (calm cluster: big / mid / small)
    crystal("Torso", -2.5, -2.5, 12.5, 3); crystal("Torso", 0.5, -1.5, 12.5, 2, tip=False); crystal("Torso", 2.5, -3, 11.5, 1.5, tip=False)
    b("Torso", "i_snow", -3.5, 3.5, -3, 0.5, 12.5, 13)     # snow cap on the hump
    b("Torso", "i_snow", -2, 0, -1, 1, 12.5, 13)
    # tail tuft
    b("Tail", W, -1, 1, -5, -3.5, 5, 6.5); b("Tail", W2, -0.5, 0.5, -5.5, -5, 5, 6)
    c.j("Tail", "Torso", (0, -3.5, 5.75))
    # legs + feet (skin), shaggy fringe over the ankles
    mb("Leg{S}", W, -4.5, -1, -1.5, 2, 1.5, 5)
    for x0 in (-4.5, -3.5, -2.5, -1.5): mb("Leg{S}", W2, x0, x0 + 0.5, 2, 2.5, 1.5, 2.5)
    mb("Foot{S}", SK, -5, -0.5, -2, 3, 0, 1.5)
    for x0 in (-4.5, -3, -1.5): mb("Foot{S}", HN, x0, x0 + 0.5, 3, 3.5, 0, 0.5)
    c.j("Leg{S}", "Torso", (-2.75, 0.25, 5), True); c.j("Foot{S}", "Leg{S}", (-2.75, 0.25, 1.5), True)
    # arms: shaggy shoulder with ice crystal / forearm with fur cuff + ice shard / big skin fist
    mb("Arm{S}", W, -7.5, -5, -1.5, 1.5, 7.5, 11.5)
    mb("Arm{S}", W2, -8, -4.5, -2, 2, 10.5, 12)
    for y0 in (-2, -1, 0, 1): mb("Arm{S}", W2, -8.5, -8, y0, y0 + 0.5, 10, 11.5)
    mb("Arm{S}", ICE, -7.5, -6.5, -1, 0, 12, 13); mb("Arm{S}", ICE, -7.5, -7, -1, -0.5, 13, 13.5)
    mb("Forearm{S}", W, -8, -4.5, -1.5, 2, 4.5, 7.5)
    mb("Forearm{S}", W2, -8.5, -4, -2, 2.5, 4.5, 5.5)
    for x0 in (-8.5, -7, -5.5): mb("Forearm{S}", W2, x0, x0 + 0.5, -2, 2.5, 5.5, 6)
    mb("Forearm{S}", ICE, -9, -8.5, -1, 0.5, 5.5, 7); mb("Forearm{S}", NE, -9.5, -9, -0.5, 0, 6, 6.5)
    mb("Hand{S}", SK, -8, -4.5, -1.5, 2.5, 2.5, 4.5)
    mb("Hand{S}", SK2, -8, -4.5, 2, 2.5, 3.5, 4.5)
    for x0 in (-7.5, -6.5, -5.5): mb("Hand{S}", HN, x0, x0 + 0.5, 2.5, 3, 2.5, 3)
    c.j("Arm{S}", "Torso", (-6.25, 0, 11), True); c.j("Forearm{S}", "Arm{S}", (-6.25, 0.25, 7.5), True)
    c.j("Hand{S}", "Forearm{S}", (-6.25, 0.5, 4.5), True)
    # head: fur, blue face plate, shaggy brow, glowing ice eyes, horns curling up
    H = "Head"
    b(H, W, -3, 3, 1, 6, 10.5, 15)
    b(H, W, -3.5, 3.5, 1.5, 5, 10.5, 13)
    b(H, W, -2, 2, 2, 4.5, 15, 15.5)
    for x0 in (-1.5, -0.5, 0.5): b(H, W2, x0, x0 + 0.5, 2.5 + (x0 == -0.5) * 0.5, 4, 15.5, 16)
    b(H, SK, -2.5, 2.5, 6, 6.5, 11.5, 13.5)
    b(H, W, -3, 3, 6, 7, 13.5, 14.5)
    for x0 in (-3, -1, 1): b(H, W2, x0 + 0.5, x0 + 1.5, 6.5, 7, 14.5, 15)
    mb(H, NE, -2, -1, 6.5, 7, 12.5, 13.5)
    mb(H, "c_eye", -1.5, -1, 6.5, 7, 12.5, 13)
    b(H, SK2, -1, 1, 6.5, 7.5, 11.5, 12.5)
    b(H, "c_nose", -0.5, 0.5, 7.5, 8, 12, 12.5)
    mb(H, HN, -4, -3, 2.5, 4, 13, 14)
    mb(H, HN, -5, -4, 2.5, 3.5, 13.5, 14.5)
    mb(H, HN, -5.5, -4.5, 2.5, 3.5, 14.5, 15.5)
    mb(H, HN, -5.5, -5, 3, 3.5, 15.5, 16.5)
    mb(H, ICE, -5.5, -5, 3, 3.5, 16.5, 17)
    c.j("Head", "Torso", (0, 2, 11.5))
    b("Jaw", SK, -2, 2, 6, 7.5, 10.5, 11.5)
    b("Jaw", "c_nose", -1.5, 1.5, 6.5, 7, 11, 11.5)
    b("Jaw", "i_tooth", -2, -1.5, 7, 7.5, 11.5, 12); b("Jaw", "i_tooth", 1.5, 2, 7, 7.5, 11.5, 12)
    c.j("Jaw", "Head", (0, 6, 11.5))
    c.j("Torso", "HumanoidRootPart", (0, -0.25, 5.0))
    return c.done()


# =============================================================== ICE PETS (g = 0.25)
def penguin():
    c = Ch("Pet_Penguin", "pets", 0.25); b, mb = c.b, c.mb
    K, Wt = "i_black", "c_white"
    b("Body", K, -1, 1, -0.75, 0.75, 0.5, 2.25)
    b("Body", Wt, -0.75, 0.75, 0.75, 1, 0.5, 2)
    b("Body", "i_scarf", -1.25, 1.25, -1, 1, 2, 2.25)            # red scarf (lobby accent colour)
    b("Body", "i_scarf", 0.5, 1, -1.25, -1, 1.25, 2.25)
    H = "Head"
    b(H, K, -1, 1, -0.75, 1, 2.25, 3.75)
    b(H, Wt, -0.75, 0.75, 1, 1.25, 2.5, 3.25)
    c.eyes(H, -0.75, -0.25, 1.25, 1.5, 2.75, 3.25)
    b(H, "c_beak", -0.25, 0.25, 1.25, 1.75, 2.5, 2.75)
    b(H, "c_bunpink", -1, -0.75, 1, 1.25, 2.5, 2.75); b(H, "c_bunpink", 0.75, 1, 1, 1.25, 2.5, 2.75)
    c.j("Head", "Body", (0, 0, 2.25))
    mb("Wing{S}", K, -1.25, -1, -0.5, 0.5, 0.75, 2)
    mb("Wing{S}", K, -1.5, -1.25, -0.25, 0.25, 0.75, 1.25)
    c.j("Wing{S}", "Body", (-1, 0, 2), True)
    mb("Leg{S}", "c_beak", -0.75, -0.25, 0, 1, 0, 0.5)
    c.j("Leg{S}", "Body", (-0.5, 0.25, 0.5), True)
    c.j("Body", "HumanoidRootPart", (0, 0, 1))
    return c.done()


def arcticfox():
    c = Ch("Pet_ArcticFox", "pets", 0.25); b, mb = c.b, c.mb
    O, O2 = "i_afox", "i_afox2"
    b("Body", O, -0.75, 0.75, -1, 0.75, 0.75, 1.75)
    b("Body", "c_white", -0.75, 0.75, 0.75, 1, 0.75, 1.75)          # chest ruff
    b("Body", O2, -0.5, 0.5, -1, 0.25, 1.75, 2)
    H = "Head"
    b(H, O, -1, 1, 0.25, 1.75, 1.5, 3)
    b(H, "c_white", -0.5, 0.5, 1.75, 2.25, 1.5, 2)
    b(H, "c_nose", -0.25, 0.25, 2.25, 2.5, 1.75, 2)
    c.eyes(H, -0.75, -0.25, 1.5, 1.75, 2, 2.5)
    mb(H, O2, -1.25, -1, 0.5, 1.5, 1.5, 2.25)                        # fluffy cheeks
    mb(H, O, -1, -0.25, 0.75, 1.25, 3, 3.25)
    mb(H, O, -1, -0.5, 0.75, 1.25, 3.25, 3.5)
    mb(H, O2, -1, -0.75, 0.75, 1.25, 3.5, 3.75)
    mb(H, "c_bunpink", -0.75, -0.5, 1.0, 1.25, 3, 3.25)
    c.j("Head", "Body", (0, 0.5, 1.75))
    quad_legs(c, O2, 0.5, 0.25, -1, 0.75)
    T = "Tail"
    b(T, O, -0.5, 0.5, -2, -1, 1, 2)
    b(T, O, -0.75, 0.75, -2.5, -1.75, 1.75, 2.75)
    b(T, "c_white", -0.5, 0.5, -2.75, -2.25, 2.25, 3)
    c.j("Tail", "Body", (0, -1, 1.5))
    c.j("Body", "HumanoidRootPart", (0, 0, 1.25))
    return c.done()


def sealpup():
    c = Ch("Pet_SealPup", "pets", 0.25); b, mb = c.b, c.mb
    S, S2 = "i_seal", "i_seal2"
    b("Body", S, -0.75, 0.75, -1.5, 0.75, 0, 1.25)
    b("Body", S, -1, 1, -1.25, 0.5, 0.25, 1)
    b("Body", S, -0.5, 0.5, -2, -1.5, 0, 0.75)
    for (x0, y0) in ((-0.5, -1), (0.25, -0.25), (0, -1.25)): b("Body", S2, x0, x0 + 0.25, y0, y0 + 0.25, 1.25, 1.5)
    H = "Head"
    b(H, S, -1, 1, 0.25, 1.75, 0.75, 2.25)
    b(H, "c_white", -0.5, 0.5, 1.75, 2, 1, 1.5)
    b(H, "c_nose", -0.25, 0.25, 2, 2.25, 1.25, 1.5)
    c.eyes(H, -0.75, -0.25, 1.5, 1.75, 1.5, 2)
    b(H, "c_bunpink", -1, -0.75, 1.5, 1.75, 1.25, 1.5); b(H, "c_bunpink", 0.75, 1, 1.5, 1.75, 1.25, 1.5)
    b(H, "i_speck", -0.5, -0.25, 1.75, 2, 1, 1.25); b(H, "i_speck", 0.25, 0.5, 1.75, 2, 1, 1.25)
    c.j("Head", "Body", (0, 0.5, 1))
    mb("LegF{S}", S2, -1.5, -0.75, 0, 0.75, 0, 0.25)
    mb("LegF{S}", S2, -1.25, -0.75, 0.25, 0.75, 0.25, 0.5)
    c.j("LegF{S}", "Body", (-0.875, 0.375, 0.5), True)
    b("Tail", S2, -0.75, 0.75, -2.5, -2, 0, 0.25)
    b("Tail", S2, -0.25, 0.25, -2.25, -2, 0.25, 0.5)
    c.j("Tail", "Body", (0, -2, 0.375))
    c.j("Body", "HumanoidRootPart", (0, 0, 0.75))
    return c.done()


def snowowl():
    c = Ch("Pet_SnowOwl", "pets", 0.25); b, mb = c.b, c.mb
    O, O2, D = "i_afox", "i_afox2", "i_speck"
    b("Body", O, -1, 1, -0.75, 0.75, 0.5, 2)
    b("Body", "c_white", -0.75, 0.75, 0.75, 1, 0.5, 1.75)
    for (x0, z0) in ((-0.5, 1.25), (0.25, 0.75), (0, 1.5)): b("Body", D, x0, x0 + 0.25, 0.75, 1, z0, z0 + 0.25)
    H = "Head"
    b(H, O, -1.25, 1.25, -1, 1, 2, 3.5)
    b(H, "c_white", -1, 1, 1, 1.25, 2.25, 3.25)
    b(H, "c_yellow", -1, -0.25, 1.25, 1.5, 2.5, 3.25); b(H, "c_yellow", 0.25, 1, 1.25, 1.5, 2.5, 3.25)
    c.eyes(H, -0.75, -0.25, 1.25, 1.5, 2.5, 3)
    b(H, "i_speck", -0.25, 0.25, 1.25, 1.5, 2.25, 2.5)
    for (x0, y0) in ((-0.75, 0), (0.5, -0.5), (0, 0.25)): b(H, D, x0, x0 + 0.25, y0, y0 + 0.25, 3.5, 3.75)
    mb(H, O2, -1.25, -0.75, -0.25, 0.25, 3.5, 3.75)
    c.j("Head", "Body", (0, 0, 2))
    mb("Wing{S}", O2, -1.25, -1, -0.5, 0.5, 0.75, 2)
    mb("Wing{S}", O2, -1.5, -1.25, -0.5, 0.25, 0.75, 1.5)
    mb("Wing{S}", D, -1.5, -1.25, -0.25, 0, 1, 1.25)
    c.j("Wing{S}", "Body", (-1, 0, 2), True)
    mb("Leg{S}", "c_white", -0.75, -0.25, 0, 0.75, 0, 0.5)
    mb("Leg{S}", D, -0.75, -0.25, 0.75, 1, 0, 0.25)
    c.j("Leg{S}", "Body", (-0.5, 0.25, 0.5), True)
    c.j("Body", "HumanoidRootPart", (0, 0, 1))
    return c.done()


def icewolf():
    c = Ch("Pet_IceWolf", "pets", 0.25); b, mb = c.b, c.mb
    Wf, Wf2 = "i_wolf", "i_wolf2"
    NE = "neon:" + ICEN
    b("Body", Wf, -0.75, 0.75, -1.5, 1, 1.25, 2.5)
    b("Body", "c_white", -1, 1, 0.75, 1.25, 1.25, 2.5)
    b("Body", "c_white", -0.5, 0.5, -1.25, 0.75, 1, 1.25)
    for (y0, h) in ((-1.25, 0.5), (-0.5, 0.75), (0.25, 0.5)):
        b("Body", ICE, -0.25, 0.25, y0, y0 + 0.5, 2.5, 2.5 + h)
    H = "Head"
    b(H, Wf, -0.75, 0.75, 0.75, 2, 2.25, 3.5)
    b(H, "c_white", -0.5, 0.5, 2, 2.75, 2.25, 2.75)
    b(H, Wf, -0.5, 0.5, 2, 2.5, 2.75, 3)
    b(H, "c_nose", -0.25, 0.25, 2.75, 3, 2.5, 2.75)
    mb(H, NE, -0.75, -0.25, 1.75, 2, 2.75, 3)
    mb(H, "c_eye", -0.5, -0.25, 1.75, 2, 2.75, 3)
    mb(H, Wf, -0.75, -0.25, 1, 1.25, 3.5, 3.75)
    mb(H, Wf, -0.75, -0.5, 1, 1.25, 3.75, 4)
    mb(H, Wf2, -0.5, -0.25, 1.25, 1.5, 3.5, 3.75)
    b(H, ICE, -0.25, 0.25, 1.25, 1.5, 3.5, 4.0)
    c.j("Head", "Body", (0, 1, 2.5))
    quad_legs(c, Wf, 0.5, 0.5, -1.25, 1.25, hoof="c_white")
    T = "Tail"
    b(T, Wf, -0.5, 0.5, -2.25, -1.5, 1.75, 2.5)
    b(T, Wf, -0.5, 0.5, -2.5, -2, 2.25, 3)
    b(T, ICE, -0.25, 0.25, -2.75, -2.25, 2.75, 3.25)
    c.j("Tail", "Body", (0, -1.5, 2.25))
    c.j("Body", "HumanoidRootPart", (0, 0, 1.75))
    return c.done()


def frostdragon():
    m = dragon("Pet_FrostDragon", dict(body="i_fdrag", body2="i_fdrag2", belly="i_afox", horn=ICE, crest=ICE,
                                       wing="i_fdrag2", tip=ICE, eye=ICEN))
    return m


ICE_CH = {"Guardian_Ice": yeti, "Pet_Penguin": penguin, "Pet_ArcticFox": arcticfox, "Pet_SealPup": sealpup,
          "Pet_SnowOwl": snowowl, "Pet_IceWolf": icewolf, "Pet_FrostDragon": frostdragon}
ICE_PETS = ["Pet_Penguin", "Pet_ArcticFox", "Pet_SealPup", "Pet_SnowOwl", "Pet_IceWolf", "Pet_FrostDragon"]


# =============================================================== LOOTBOX Ice = lootbox A (rarity colour) + snow cap + icicles
def _ice_deco(v, tier):
    gems = {(ci + di, cj + dj) for ci in (-8, 7) for cj in (-8, 7) for di in (-1, 0, 1) for dj in (-1, 0, 1)}
    band = {-8, -7, 6, 7}
    for i in range(-8, 8):
        for j in range(-8, 8):
            if (i in band or j in band) and (i, j) not in gems:
                if H("sn", i, j) < 0.8: v.set(i, j, 18, "Lid", "i_snow")
                if (i in (-8, 7) or j in (-8, 7)) and H("sn2", i, j) < 0.3 and (i, j) not in gems: v.set(i, j, 19, "Lid", "i_snow")
    # snow drips over the lid edge + icicles under the lid lip (4 sides)
    for face in SIDES:
        for u in range(-6, 6):
            if H("dr", face, u) < 0.55: v.set(*fcell(face, u, 17, 9), "Lid", "i_snow")
            if H("dr", face, u) < 0.25: v.set(*fcell(face, u, 16, 9), "Lid", "i_snow")
        for u, n in ((-6, 3), (-5, 1), (4, 2), (5, 3)):    # icicles only beside the "?" glyph
            for w in range(15 - n, 15): v.set(*fcell(face, u, w, 9), "Lid", ICE)


def lootbox_ice(mid, tier):
    orig = Vox.emit

    def emit2(s, m):
        if s.g == 0.2 and not getattr(s, "_ice", False):
            s._ice = True; _ice_deco(s, tier)
        orig(s, m)
    Vox.emit = emit2
    try: m = lootbox3(mid, "A", tier)
    finally: Vox.emit = orig
    m.cat = "lootboxes/ice"
    return m


# =============================================================== PEDESTAL Ice (Top = highest part of the model)
def pedestal_ice():
    STUD[:] = [0.5, (0, 0, 0)]
    m = Model("Pedestal_Ice", "pedestals/ice"); v = Vox(0.5)
    rn = NP(m, "Body", ICEN); tn = NP(m, "Top", ICEN)
    ST = ["i_stone", "i_stone2"]
    for i, j in disk(10.0): v.set(i, j, 0, "Body", brick_key(ST, i, j, 21, 3))
    for i, j in disk(8.6): v.set(i, j, 1, "Body", brick_key(ST, i, j, 22, 2))
    for i, j in disk(6.6):
        for k in (2, 3, 4): v.set(i, j, k, "Body", "i_ice" if (k != 3 or (i + j) % 3) else "i_stone")
    for i, j in disk(7.6):
        v.set(i, j, 5, "Top", brick_key(ST, i, j, 24, 2))
        v.set(i, j, 6, "Top", "i_snow")
    for i, j in disk(5.2, 0, 0, 4.2): v.set(i, j, 6, tn, "neon:" + ICEN)
    for n in range(8):                                     # glowing rune slits on the ice drum
        a = n * PI / 4 + PI / 8
        i, j = int(math.floor(6.3 * math.cos(a))), int(math.floor(6.3 * math.sin(a)))
        if v.get(i, j, 3):
            v.set(i, j, 3, rn, "neon:" + ICEN)
            if n % 2 == 0: v.set(i, j, 2, rn, "neon:" + ICEN)
    for i, j in disk(8.6, 0, 0, 6.6):                      # snow drifts on the lower tier (3 patches)
        a = math.atan2(j + 0.5, i + 0.5)
        if any(abs(math.remainder(a - c, 2 * PI)) < 0.5 for c in (0.4, 2.5, 4.3)) and H("ps", i, j) < 0.85:
            v.set(i, j, 2, "Body", "i_snow")
    for n, (i, j) in enumerate(((11, 3), (-12, -2), (4, -11), (-6, 10), (10, -6))):
        w = 2 + n % 2
        v.box(i, i + w, j, j + 2, 0, 1, "Body", "i_snow" if n % 2 else "i_stone2")
    # ice crystal clusters (big/mid/small), all BELOW the Top surface (z <= 3.5)
    for (i, j, h) in ((7, 8, 6), (9, 5, 3), (4, 10, 2), (-10, -6, 5), (-7, -9, 2), (-11, 2, 2)):
        for k in range(1, 1 + h):
            for di, dj in ((0, 0), (1, 0), (0, 1), (1, 1)) if k <= h - 2 else ((0, 0),):
                v.set(i + di, j + dj, k, "Body", ICE)
        if h >= 5: v.set(i, j, h + 1 if h + 1 <= 6 else 6, rn, "neon:" + ICEN)
    v.emit(m)
    m.pts = {"BoxPoint": (0, 0, 3.5), "Top": (0, 0, 3.5)}
    m.notes["top"] = "PrimaryPart = Top (z 2.5..3.5), highest part; lootbox bottom on BoxPoint"
    return m


# =============================================================== TREADMILL (front = console = +Y Blender = LookVector in Roblox)
BOLT = ["...###",
        "..###.",
        ".###..",
        "######",
        "..###.",
        ".###..",
        "###..."]


def treadmill():
    STUD[:] = [0.5, (0, 0, 0)]
    m = Model("Treadmill", "props"); v = Vox(0.5)
    r = lambda a: int(round(a / 0.5))

    def B(part, key, x0, x1, y0, y1, z0, z1):
        if key and key.startswith("neon:"): part = NP(m, part, key[5:])
        v.box(r(x0), r(x1), r(y0), r(y1), r(z0), r(z1), part, key)
    F = "Frame"; OR = "neon:#FF7A1A"
    B(F, "t_body2", -4, 4, -8, 6, 0, 0.5)                   # plinth
    B(F, "t_body", -4, 4, -8, 6, 0.5, 1.0)                  # deck
    B(F, "t_body", -4, -3, -8, 6, 1.0, 2.0); B(F, "t_body", 3, 4, -8, 6, 1.0, 2.0)   # side rails
    B(F, "t_orange", -4, -3, -8, -7, 1.0, 2.0); B(F, "t_orange", 3, 4, -8, -7, 1.0, 2.0)
    B(F, OR, -4.5, -4, -7, 5, 0.5, 1.0); B(F, OR, 4, 4.5, -7, 5, 0.5, 1.0)          # neon side strips
    B(F, "t_body2", -3, 3, -8, -7.5, 1.0, 1.5)              # rear roller cap
    B("Belt", "t_belt", -3, 3, -7.5, 5.5, 1.0, 1.5)         # moving belt (own part)
    B(F, "t_body", -4, 4, 5.5, 8, 1.0, 2.5)                 # motor hood
    B(F, "t_orange", -4, 4, 7.5, 8, 0.5, 2.5)
    B(F, "t_orange", -1, 1, 5.5, 7.5, 2.5, 3.0)
    for sx in (-1, 1):                                      # stepped uprights leaning back to the runner
        x0, x1 = sorted((sx * 4, sx * 3))
        B(F, "t_body2", x0, x1, 6, 7, 2.5, 4.5)
        B(F, "t_body2", x0, x1, 5.5, 6.5, 4.5, 6.0)
        B(F, "t_body2", x0, x1, 5, 6, 6.0, 7.0)
        hx0, hx1 = sorted((sx * 4, sx * 3.5))
        B(F, "v_iron", hx0, hx1, 1.5, 5, 5.5, 6.0)           # handrails
        B(F, "t_orange", hx0, hx1, 2, 3.5, 5.5, 6.0)
    B(F, "t_body", -3.5, 3.5, 4.5, 6.5, 6.0, 8.5)           # console head
    v.box(r(-2.5), r(2.5), r(4.5), r(5.0), r(6.5), r(8.0), F, None)
    B(F, "t_screen", -2.5, 2.5, 5.0, 5.5, 6.5, 8.0)         # screen recess (SurfaceGui goes on Part "Screen")
    B(F, "t_orange", -3.5, 3.5, 4.5, 6.5, 8.5, 9.0)
    for row, s in enumerate(BOLT):                          # lightning bolt crest (landmark)
        for col, ch in enumerate(s):
            if ch == "#":
                z = 9.0 + (len(BOLT) - 1 - row) * 0.5
                B(F, "t_bolt", -1.5 + col * 0.5, -1.0 + col * 0.5, 5.0, 6.0, z, z + 0.5)
    v.emit(m)
    m.pts = {"BeltTop": (0, -1, 1.5), "ScreenCenter": (0, 4.95, 7.25), "Top": (0, 5.5, 12.5)}
    m.notes["belt"] = "Belt x -3..3, y -7.5..5.5, z 1..1.5 (top = standing surface)"
    return m


TIERS5 = ("Common", "Rare", "Epic", "Legendary", "Mythic")
ICE_PROPS = {"Pedestal_Ice": pedestal_ice, "Treadmill": treadmill}
for _t in TIERS5:
    ICE_PROPS["Lootbox_Ice_" + _t] = (lambda t=_t: lootbox_ice("Lootbox_Ice_" + t, t))


def _finish(m):
    r = finish_model(m)
    for o in r.children:
        if o.type == "MESH" and o.data.materials and all(mt and mt.name.startswith("SADV_neon") for mt in o.data.materials):
            o["sad_neon"] = 1
    return r


def ice_build(ids=None):
    allb = dict(ICE_CH); allb.update(ICE_PROPS)
    for mid in (ids or list(allb)):
        GRP.clear()
        _finish(allb[mid]())
    rp = os.path.join(ROOT, "assets", "models", "ice_rig.json")
    rig = json.load(open(rp, encoding="utf-8")) if os.path.exists(rp) else {}
    rig.update(REG_RIG)
    with open(rp, "w", encoding="utf-8") as f:
        json.dump(rig, f, indent=1)
    return {k: (REG[k]["total"], REG[k]["size_xyz"]) for k in REG if k in allb}


def ice_build_all():
    bpy.ops.wm.read_homefile(use_empty=True)
    REG.clear(); REG_RIG.clear()
    return ice_build()


def ice_export(ids):
    w = bpy.context.window_manager.windows[0]
    ar = [a for a in w.screen.areas if a.type == "VIEW_3D"][0]
    rg = [r for r in ar.regions if r.type == "WINDOW"][0]
    out = []
    for mid in ids:
        with bpy.context.temp_override(window=w, area=ar, region=rg):
            out.append(export_model(mid))
    _show(list(REG))
    st = os.path.join(ROOT, "tools", "blender", "sad_ice_stats.json")
    old = json.load(open(st, encoding="utf-8")) if os.path.exists(st) else {}
    old.update({k: REG[k] for k in ids})
    json.dump(old, open(st, "w", encoding="utf-8"), indent=1, ensure_ascii=False)
    return out


def ice_render(names=None):
    S = {
        "yeti": dict(layout=[("Guardian_Ice", (0, 0, 0), 0)], res=(1000, 1100), d=(0.45, 1.0, 0.32), pad=0.9),
        "pets_ice": dict(layout=[(p, ((i % 3) * -5.4 - (i // 3) * 2.0, -(i // 3) * 9.0, 0), 0) for i, p in enumerate(ICE_PETS)],
                         res=(1600, 1100), d=(0.2, 1.0, 0.62), pad=0.92, lens=60),
        "lootboxes_ice": dict(layout=[("Lootbox_Ice_" + t, (-i * 5.6, 0, 0), 0) for i, t in enumerate(TIERS5)],
                              res=(2000, 680), dummy=False, d=(0.0, 1.0, 0.45), pad=1.08, lens=70),
        "pedestal_ice": dict(layout=[("Pedestal_Ice", (0, 0, 0), 0), ("Lootbox_Ice_Epic", (0, 0, 3.5), 0)],
                             res=(1000, 1000), pad=0.85),
        "treadmill": dict(layout=[("Treadmill", (0, 0, 0), 0)], res=(1100, 1000), d=(0.75, -1.0, 0.65), pad=0.9),
    }
    setup_render()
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
