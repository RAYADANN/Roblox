# Gear v3: fantasy cosmetics + extra board graphics. Pure python (palettes as in gear_spec: 4x4 gradient cells).
def P(**kw): return kw

ITEMS3 = [
 # ---------------- Head (Assets.Gear.Helmets, HatAttachment)
 dict(Id="Helmet_Horns", Name="Demon Horns", Cat="Helmets", Rarity="Epic", Att="HatAttachment", shape="horns", neon="#FF3B5C",
      pal=P(main=["#3A1A2E", "#1A0A14"], horn=["#FFF4E0", "#E8C9A0", "#8A5A3A"], trim=["#B3161E", "#7A0E14"], inner=["#140308", "#0A0104"], pad=["#140308", "#0A0104"], vent=["#B3161E", "#7A0E14"])),
 dict(Id="Crown_Frost", Name="Frost Crown", Cat="Helmets", Rarity="Legendary", Att="HatAttachment", shape="crown", neon="#5CF2FF",
      pal=P(main=["#F4FBFF", "#BFE6FF"], spike=["#FFFFFF", "#9FDCFF", "#4FA8F0"], gem=["#5CF2FF", "#2A8CE0"], trim=["#2E6FD6", "#1A4FA8"])),
 dict(Id="Beanie_Cat", Name="Kitty Beanie", Cat="Helmets", Rarity="Uncommon", Att="HatAttachment", shape="beanie", ears="cat",
      pal=P(main=["#FF9AC8", "#E8679E"], band=["#FFFFFF", "#F2E4EC"], ear=["#FF9AC8", "#E8679E"], earin=["#FFFFFF", "#FFD6E8"], inner=["#7A2A4E", "#4A1830"])),
 dict(Id="Beanie_Bunny", Name="Bunny Beanie", Cat="Helmets", Rarity="Common", Att="HatAttachment", shape="beanie", ears="bunny",
      pal=P(main=["#FFFFFF", "#E4E0F2"], band=["#B9A6F0", "#8C74D8"], ear=["#FFFFFF", "#E4E0F2"], earin=["#FFB8D4", "#F08CB4"], inner=["#4A3A78", "#2E2450"])),
 dict(Id="Helmet_Shark", Name="Shark Helmet", Cat="Helmets", Rarity="Rare", Att="HatAttachment", shape="shark",
      pal=P(main=["#6AA4CC", "#3E6E8E"], belly=["#FFFFFF", "#DCE6EE"], fin=["#4F86AA", "#2A4E68"], tooth=["#FFFFFF", "#E8EEF4"], eye=["#1A2733", "#0A1218"], trim=["#22384C", "#14222E"], inner=["#7A1A24", "#4A0E14"], pad=["#22384C", "#14222E"], vent=["#22384C", "#14222E"])),
 dict(Id="Halo_Gold", Name="Golden Halo", Cat="Helmets", Rarity="Legendary", Att="HatAttachment", shape="halo", neon="#FFE14A",
      pal=P(main=["#FFF1B8", "#FFC23D", "#B8861E"])),
 # ---------------- Face (Assets.Gear.Goggles, FaceFrontAttachment)
 dict(Id="Visor_Cyber", Name="Cyber Visor", Cat="Goggles", Rarity="Epic", Att="FaceFrontAttachment", shape="visor", neon="#5CF2FF",
      pal=P(frame=["#3A3F58", "#1E2233"], lens=["#2A2E44", "#0E1020", "#1E1660"], ear=["#5C6475", "#2A3346"], strap=["#1E2233", "#10131F"])),
 dict(Id="Mask_Fox", Name="Kitsune Mask", Cat="Goggles", Rarity="Rare", Att="FaceFrontAttachment", shape="fox",
      pal=P(main=["#FFFFFF", "#ECE6DE"], red=["#E8402E", "#B3161E"], dark=["#1E1A22", "#0E0C10"], gold=["#FFD15C", "#D89A1E"], strap=["#B3161E", "#7A0E14"])),
 # ---------------- Back (Assets.Gear.Backpacks, BodyBackAttachment)
 dict(Id="Wings_Ice", Name="Ice Wings", Cat="Backpacks", Rarity="Epic", Att="BodyBackAttachment", shape="icewings", neon="#5CF2FF",
      pal=P(main=["#E6FBFF", "#9FDCFF"], wing=["#FFFFFF", "#BFF4FF", "#5CC8F5", "#2E8FD8"], wing2=["#DDF8FF", "#7FE6FF", "#2E8FD8"], strap=["#173A66", "#0E2444"], buckle=["#E6FBFF", "#9FDCFF"], pocket=["#2E8FD8", "#173A66"], top=["#BFF4FF", "#5CC8F5"])),
 dict(Id="Jetpack", Name="Jetpack", Cat="Backpacks", Rarity="Legendary", Att="BodyBackAttachment", shape="jetpack", neon="#FF8A1F",
      pal=P(main=["#E8ECF2", "#9AA4B2"], tank=["#FF5A4E", "#B3161E"], dark=["#3A3F4E", "#1E2230"], strap=["#1E2230", "#10131C"], buckle=["#FFC23D", "#D89A1E"], nozzle=["#5C6475", "#2A3040"])),
 dict(Id="Backpack_Rocket", Name="Mini Rocket", Cat="Backpacks", Rarity="Rare", Att="BodyBackAttachment", shape="rocket", neon="#FFB23D",
      pal=P(main=["#FFFFFF", "#D9E0EA"], red=["#FF5A4E", "#C2121E"], window=["#BFF4FF", "#4FA8F0"], dark=["#3A3F4E", "#1E2230"], strap=["#1E2230", "#10131C"], buckle=["#C9D1DC", "#9AA4B2"])),
 # ---------------- Neck (Assets.Gear.Neck, NeckAttachment)
 dict(Id="Scarf_Hero", Name="Hero Scarf", Cat="Neck", Rarity="Uncommon", Att="NeckAttachment", shape="longscarf", pattern="plain",
      pal=P(main=["#FF4A3D", "#C2121E"], band=["#FFD15C", "#E8A62E"], inner=["#7A0E14", "#4A080C"], tail=["#FF4A3D", "#C2121E", "#8A0A14"])),
 dict(Id="Scarf_Candy", Name="Candy Scarf", Cat="Neck", Rarity="Common", Att="NeckAttachment", shape="longscarf", pattern="stripes",
      pal=P(main=["#FFFFFF", "#F2E8EE"], band=["#FF4F7B", "#E0305E"], inner=["#7A2A4E", "#4A1830"], tail=["#FFFFFF", "#F2E8EE"], tail2=["#FF4F7B", "#E0305E"])),
 dict(Id="Cape_Royal", Name="Royal Cape", Cat="Neck", Rarity="Epic", Att="NeckAttachment", shape="cape", neon="#FFC23D",
      pal=P(main=["#7A3FD0", "#4A1E8C", "#2A0E5A"], lining=["#E8402E", "#B3161E"], trim=["#FFD15C", "#D89A1E"], clasp=["#FFE08A", "#D89A1E"], inner=["#2A0E5A", "#180836"])),
]
BY_ID3 = {i["Id"]: i for i in ITEMS3}

# extra graphics for the remaining v1 boards (2 each): Deck_<Board>_<Graphic>
GRAPHICS3 = {"Glacier": ["Tiger", "Pixel"], "Sunset": ["Synthwave", "Splash"], "Thunder": ["Tiger", "Synthwave"],
             "Aurora": ["Splash", "Pixel"], "Phoenix": ["Tiger", "Splash"], "Comet": ["Synthwave", "Pixel"]}
GRAPHIC_NAME = {"Tiger": "Tiger", "Pixel": "Pixel", "Synthwave": "Synthwave", "Splash": "Splash"}
GRAPHIC_RARITY3 = {"Tiger": "Rare", "Pixel": "Uncommon", "Synthwave": "Epic", "Splash": "Uncommon"}
SCHEME3 = {
    "Glacier": dict(p="#33C3F0", p2="#1A78D8", d="#16294A", l="#EAF7FF", l2="#BDEBFF", a="#FFFFFF", name="GLACIER"),
    "Sunset":  dict(p="#FF7A3D", p2="#FF5E8A", d="#3B1F5E", l="#FFE08A", l2="#FFC15A", a="#5A2D8C", name="SUNSET"),
    "Thunder": dict(p="#FFD21E", p2="#F5B91E", d="#1B2550", l="#FFF6C2", l2="#3E4AA8", a="#FFFFFF", name="THUNDER"),
    "Aurora":  dict(p="#2EE6B0", p2="#3FA3FF", d="#0E1E3A", l="#E8FFF8", l2="#B07CFF", a="#B07CFF", name="AURORA"),
    "Phoenix": dict(p="#FF6A14", p2="#C2182B", d="#3A0814", l="#FFE8B0", l2="#FFB02E", a="#FFD15C", name="PHOENIX"),
    "Comet":   dict(p="#5CF2FF", p2="#7A5CFF", d="#120C30", l="#E8FDFF", l2="#FF4FD8", a="#FF4FD8", name="COMET"),
}
