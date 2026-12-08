# BladeArena — Fang skins v2 (full redo after v1 rejection). Same pipeline as fs1 (hs1 -> ts1 -> ks1 -> kv4 -> kv3 -> kv2):
# hand-painted bake 2048, inverted-hull outline, ink seams, Neon glow + gem meshes, animated sub-parts (<tag>_Anim_<Name>, origin = pivot).
# Anchors identical to Knife_J v5 (pre-grip-shift): Grip (0,-0.038), Tip (0.0095,0.208), Trail y -0.112.
import bpy, bmesh, math, json
from mathutils import Vector, Matrix
_D = r"C:\Projects\Roblox\BladeArena\tools\blender"
exec(open(_D + r"\fs1_lib.py", encoding="utf-8").read())
OUT_TEX = ROOT + r"\assets\models\fang_skins_v2"
GOLD = ("#5A2E02", "#D8961A", "#FFDA5A", "#FFFBE0")
GLOW_COL.update({"jadeglow": ("#FFC83A", "#FFFBE0"), "jadered": ("#FF3A2E", "#FFE0DC"),
                 "venom": ("#FF2EB8", "#FFE0F4"), "venomeye": ("#FFC81E", "#FFFBE0"),
                 "legion": ("#FF2A3C", "#FFE0E2"), "legiongold": ("#FFC21E", "#FFF8D8"),
                 "rift": ("#1EFFD2", "#E0FFF8"), "riftgem": ("#B04CFF", "#F4E4FF"),
                 "ruby": ("#FF2A55", "#FFE0E8"), "diamond": ("#CFE6FF", "#FFFFFF")})
SKINS.update({
 "jade": dict(glow="jadeglow", gem="jadered", rim="#D8FFE8", pal={
    "BLUE": ("#03402A", "#0E9468", "#48DAA0", "#D8FFF0"), "BRASS": GOLD, "RED": ("#40040C", "#C0141E", "#FF4A3A", "#FFD0B8"),
    "WHITE": ("#5E8A78", "#CDEEDF", "#F6FFFA", "#FFFFFF"), "NAVY": ("#021A12", "#063E28", "#126C48", "#90E0C0"),
    "GUN": ("#0A0C0A", "#1C221E", "#38443C", "#A0B0A8"), "STEEL": ("#5A6A60", "#C4D8CC", "#F4FFF8", "#FFFFFF"),
    "WRAP": ("#2A0206", "#6A0A14", "#A82030", "#F0A0A8")}),
 "stinger": dict(glow="venom", gem="venomeye", rim="#E8D0FF", pal={
    "GUN": ("#04020A", "#120C26", "#2A1F52", "#6A58A8"), "NAVY": ("#0C0420", "#26105A", "#5230A4", "#C4AAFF"), "BRASS": GOLD,
    "RED": ("#480430", "#BE1478", "#FF52BE", "#FFD8F0"), "STEEL": ("#4E4466", "#BEB4DC", "#F2EEFF", "#FFFFFF"),
    "WHITE": ("#7A7090", "#DCD4F0", "#FFFFFF", "#FFFFFF"), "WRAP": ("#5A2E00", "#D27E0E", "#FFBE40", "#FFF0C0"),
    "BLUE": ("#0A3A5A", "#1A80C0", "#60C8FF", "#E0F6FF")}),
 "legion": dict(glow="legion", gem="legiongold", rim="#FFE0B0", pal={
    "BRASS": ("#421C04", "#A45A12", "#E0963A", "#FFDCA0"), "RED": ("#360306", "#AA0E1A", "#EE3634", "#FFC4B8"),
    "GUN": ("#0A0808", "#1E1A18", "#3E3632", "#A89C94"), "STEEL": ("#6A3E12", "#DCA058", "#FFDCA0", "#FFFFF0"),
    "WRAP": ("#241004", "#5E3216", "#9C5E34", "#E2BC98"), "WHITE": ("#8A8070", "#E0D8C8", "#FFFFF4", "#FFFFFF"),
    "NAVY": ("#100404", "#2E0C0A", "#5A201A", "#C88878"), "BLUE": ("#0A4A4A", "#1E9A90", "#60E0D0", "#E0FFF8")}),
 "rift": dict(glow="rift", gem="riftgem", rim="#C8FFF4", pal={
    "NAVY": ("#05021A", "#150842", "#36167E", "#B494FF"), "GUN": ("#040308", "#100C1C", "#2A2240", "#9088B8"),
    "STEEL": ("#566078", "#C4CEE6", "#F8FAFF", "#FFFFFF"), "WHITE": ("#7A8098", "#DCE2F2", "#FFFFFF", "#FFFFFF"),
    "BRASS": ("#1E4C56", "#5AB4C2", "#B8F2F8", "#FFFFFF"), "RED": ("#26064C", "#7020CC", "#B466FF", "#F0E0FF"),
    "WRAP": ("#100820", "#2A1A4C", "#544088", "#C0B0E8"), "BLUE": ("#03504A", "#10B8A0", "#5AF0D8", "#E0FFF8")}),
 "sovereign": dict(glow="ruby", gem="diamond", rim="#E0E8FF", pal={
    "BLUE": ("#050E44", "#1636B0", "#4876F2", "#D0E0FF"), "NAVY": ("#030624", "#0C185C", "#263C9E", "#A8B8F0"), "BRASS": GOLD,
    "WHITE": ("#9894A8", "#ECEAF2", "#FFFFFF", "#FFFFFF"), "RED": ("#38041A", "#A2103A", "#EE3A66", "#FFD0DC"),
    "STEEL": ("#5A6480", "#C4CEE4", "#F8FBFF", "#FFFFFF"), "GUN": ("#08080E", "#1A1A26", "#383848", "#9A9AB0"),
    "WRAP": ("#280630", "#661474", "#AC46BE", "#F0C8F8")}),
})
class KitFS2(KitFS):
    def __init__(self, tag, skin):
        KitFS.__init__(self, tag, skin)
        old = self.c; self.c = coll(f"FS2_{tag}")
        if old is not self.c and not old.objects:
            bpy.data.collections.remove(old)
