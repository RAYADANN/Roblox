# Snowboard gear catalog (rider accessories + board parts). Pure python: used by gear_textures.py (Pillow) and gear_build.py (Blender).
# Palette: each item has a 256px atlas of 4x4 cells; cell = vertical gradient (stops top->bottom). Neon = separate mesh, Roblox Material Neon.
CELLS = 4
ATLAS = 256

def P(**kw): return kw

ITEMS = [
 # ---------------- Helmets (HatAttachment)
 dict(Id="Helmet_Rookie", Name="Rookie Helmet", Cat="Helmets", Rarity="Common", Set="Rookie", Att="HatAttachment", shape="round", pattern="stripe",
      pal=P(main=["#FFFFFF", "#D9E2EE"], stripe=["#2E8CFF", "#1C5FD0"], trim=["#1E2A44", "#141B2E"], pad=["#2A3550", "#1B2338"], vent=["#2E8CFF", "#1C5FD0"], inner=["#1B2338", "#10151F"])),
 dict(Id="Helmet_Pine", Name="Pine Helmet", Cat="Helmets", Rarity="Common", Set="Pine", Att="HatAttachment", shape="visor", pattern="band",
      pal=P(main=["#3C9A62", "#1F5E3B"], band=["#F3E8CC", "#E2D2AC"], trim=["#FF8A2B", "#E06A12"], pad=["#3A2A20", "#2A1E17"], vent=["#1A4A2F", "#123822"], inner=["#2A1E17", "#1A120D"])),
 dict(Id="Helmet_Glacier", Name="Glacier Helmet", Cat="Helmets", Rarity="Uncommon", Set="Glacier", Att="HatAttachment", shape="faceted", pattern="facets",
      pal=P(main=["#8FE3FF", "#2E9BEA"], main2=["#C9F3FF", "#5CC2F5"], trim=["#24406E", "#16294A"], pad=["#24406E", "#16294A"], vent=["#24406E", "#16294A"], inner=["#16294A", "#0E1B33"])),
 dict(Id="Helmet_Thunder", Name="Thunder Helmet", Cat="Helmets", Rarity="Rare", Set="Thunder", Att="HatAttachment", shape="ridge", pattern="zigzag", neon="#FFE14A",
      pal=P(main=["#3A3F78", "#1C1F45"], accent=["#FFE14A", "#F5B91E"], trim=["#111430", "#0A0C20"], pad=["#111430", "#0A0C20"], vent=["#111430", "#0A0C20"], inner=["#0A0C20", "#05060F"])),
 dict(Id="Helmet_Phoenix", Name="Phoenix Helmet", Cat="Helmets", Rarity="Epic", Set="Phoenix", Att="HatAttachment", shape="crest", pattern="flame", neon="#FF9A1F",
      pal=P(main=["#FF4A2E", "#B3161E"], tip=["#FFE08A", "#FFB238"], crest=["#FFD15C", "#FF7A1F"], trim=["#3A0D12", "#24070A"], pad=["#3A0D12", "#24070A"], vent=["#5C1218", "#3A0D12"], inner=["#24070A", "#140305"])),
 dict(Id="Helmet_Comet", Name="Comet Helmet", Cat="Helmets", Rarity="Legendary", Set="Comet", Att="HatAttachment", shape="fins", pattern="comet", neon="#5CF2FF",
      pal=P(main=["#6A4CFF", "#1E1660"], star=["#FFFFFF", "#BFEFFF"], fin=["#3A2CA8", "#140F45"], trim=["#0E0B30", "#07061A"], pad=["#0E0B30", "#07061A"], vent=["#0E0B30", "#07061A"], inner=["#07061A", "#03020C"])),
 # ---------------- Goggles (FaceFrontAttachment)
 dict(Id="Goggles_Rookie", Name="Rookie Goggles", Cat="Goggles", Rarity="Common", Set="Rookie", Att="FaceFrontAttachment", shape="classic",
      pal=P(frame=["#FFFFFF", "#D9E2EE"], lens=["#BFE6FF", "#6FB4FF", "#2E6FD6"], strap=["#2E8CFF", "#1C5FD0"], strap2=["#FFFFFF", "#E6ECF4"], foam=["#1E2A44", "#141B2E"])),
 dict(Id="Goggles_Pine", Name="Pine Goggles", Cat="Goggles", Rarity="Common", Set="Pine", Att="FaceFrontAttachment", shape="classic",
      pal=P(frame=["#2C7A4B", "#1F5E3B"], lens=["#FFE29A", "#FFB547", "#E0701A"], strap=["#F3E8CC", "#E2D2AC"], strap2=["#2C7A4B", "#1F5E3B"], foam=["#2A1E17", "#1A120D"])),
 dict(Id="Goggles_Sunset", Name="Sunset Goggles", Cat="Goggles", Rarity="Uncommon", Set="Sunset", Att="FaceFrontAttachment", shape="cyl",
      pal=P(frame=["#7A3FB8", "#4E2384"], lens=["#FFD45C", "#FF7A3D", "#E8457A", "#6A2BB8"], strap=["#FF7A3D", "#E8457A"], strap2=["#4E2384", "#3A1866"], foam=["#2A123F", "#1A0B29"])),
 dict(Id="Goggles_Aurora", Name="Aurora Goggles", Cat="Goggles", Rarity="Rare", Set="Aurora", Att="FaceFrontAttachment", shape="sphere", neon="#5CFFC8",
      pal=P(frame=["#1D4F5C", "#0F2E38"], lens=["#C8FFF0", "#3FE0C0", "#2A8CE0", "#7A4CFF"], strap=["#0F2E38", "#081D24"], strap2=["#5CFFC8", "#2FD9A8"], foam=["#081D24", "#041014"])),
 dict(Id="Goggles_Phoenix", Name="Phoenix Goggles", Cat="Goggles", Rarity="Epic", Set="Phoenix", Att="FaceFrontAttachment", shape="rimless", neon="#FF9A1F",
      pal=P(frame=["#B3161E", "#7A0E14"], lens=["#FFF1B8", "#FFC23D", "#FF6A1F", "#C2121E"], strap=["#B3161E", "#7A0E14"], strap2=["#FFD15C", "#FF9A1F"], foam=["#24070A", "#140305"])),
 dict(Id="Goggles_Comet", Name="Comet Goggles", Cat="Goggles", Rarity="Legendary", Set="Comet", Att="FaceFrontAttachment", shape="rimless_big", neon="#5CF2FF",
      pal=P(frame=["#1E1660", "#0E0B30"], lens=["#E8FDFF", "#5CF2FF", "#6A4CFF", "#2A1478"], strap=["#1E1660", "#0E0B30"], strap2=["#5CF2FF", "#3AB8E0"], foam=["#07061A", "#03020C"])),
 # ---------------- Backpacks (BodyBackAttachment)
 dict(Id="Backpack_Rookie", Name="Rookie Pack", Cat="Backpacks", Rarity="Common", Set="Rookie", Att="BodyBackAttachment", shape="pack",
      pal=P(main=["#3D97FF", "#1C5FD0"], pocket=["#FFFFFF", "#D9E2EE"], strap=["#1E2A44", "#141B2E"], buckle=["#C9D1DC", "#9AA4B2"], top=["#2E8CFF", "#1C5FD0"])),
 dict(Id="Backpack_Glacier", Name="Glacier Pack", Cat="Backpacks", Rarity="Uncommon", Set="Glacier", Att="BodyBackAttachment", shape="pack",
      pal=P(main=["#8FE3FF", "#2E9BEA"], pocket=["#24406E", "#16294A"], strap=["#16294A", "#0E1B33"], buckle=["#C9F3FF", "#8FE3FF"], top=["#C9F3FF", "#5CC2F5"])),
 dict(Id="Backpack_Thunder", Name="Thunder Pack", Cat="Backpacks", Rarity="Rare", Set="Thunder", Att="BodyBackAttachment", shape="pack", neon="#FFE14A",
      pal=P(main=["#3A3F78", "#1C1F45"], pocket=["#262A5C", "#15183A"], strap=["#FFE14A", "#F5B91E"], buckle=["#111430", "#0A0C20"], top=["#FFE14A", "#F5B91E"])),
 dict(Id="Backpack_Phoenix", Name="Phoenix Wings", Cat="Backpacks", Rarity="Epic", Set="Phoenix", Att="BodyBackAttachment", shape="wings", neon="#FF9A1F",
      pal=P(main=["#FF4A2E", "#B3161E"], pocket=["#3A0D12", "#24070A"], strap=["#3A0D12", "#24070A"], buckle=["#FFD15C", "#FF9A1F"], top=["#FFD15C", "#FF7A1F"], wing=["#FFE08A", "#FF7A1F", "#C2121E"])),
 # ---------------- Mittens (LeftGripAttachment + RightGripAttachment)
 dict(Id="Mitts_Rookie", Name="Rookie Mitts", Cat="Gloves", Rarity="Common", Set="Rookie", Att="GripAttachment", shape="mitt",
      pal=P(main=["#3D97FF", "#1C5FD0"], cuff=["#FFFFFF", "#D9E2EE"], palm=["#1E2A44", "#141B2E"], thumb=["#3D97FF", "#1C5FD0"])),
 dict(Id="Mitts_Sunset", Name="Sunset Mitts", Cat="Gloves", Rarity="Uncommon", Set="Sunset", Att="GripAttachment", shape="mitt",
      pal=P(main=["#FFB547", "#FF7A3D"], cuff=["#7A3FB8", "#4E2384"], palm=["#4E2384", "#3A1866"], thumb=["#FF7A3D", "#E8457A"])),
 dict(Id="Mitts_Comet", Name="Comet Mitts", Cat="Gloves", Rarity="Legendary", Set="Comet", Att="GripAttachment", shape="mitt", neon="#5CF2FF",
      pal=P(main=["#6A4CFF", "#1E1660"], cuff=["#1E1660", "#0E0B30"], palm=["#0E0B30", "#07061A"], thumb=["#6A4CFF", "#2A1478"])),
 # ---------------- Neck: buffs / scarf (NeckAttachment)
 dict(Id="Buff_Pine", Name="Pine Buff", Cat="Neck", Rarity="Common", Set="Pine", Att="NeckAttachment", shape="buff", pattern="trees",
      pal=P(main=["#3C9A62", "#1F5E3B"], band=["#F3E8CC", "#E2D2AC"], inner=["#1A4A2F", "#123822"])),
 dict(Id="Buff_Glacier", Name="Glacier Buff", Cat="Neck", Rarity="Uncommon", Set="Glacier", Att="NeckAttachment", shape="buff", pattern="stripes",
      pal=P(main=["#8FE3FF", "#2E9BEA"], band=["#FFFFFF", "#DDF6FF"], inner=["#16294A", "#0E1B33"])),
 dict(Id="Scarf_Aurora", Name="Aurora Scarf", Cat="Neck", Rarity="Rare", Set="Aurora", Att="NeckAttachment", shape="scarf", pattern="aurora", neon="#5CFFC8",
      pal=P(main=["#1D4F5C", "#0F2E38"], band=["#5CFFC8", "#2A8CE0"], tail=["#3FE0C0", "#2A8CE0", "#7A4CFF"], inner=["#081D24", "#041014"])),
]

# Board parts: bindings (pair, positioned like the built-in ones; pivot = deck origin = centre of deck bottom)
BINDINGS = [
 dict(Id="Binding_Classic", Name="Classic", Rarity="Common", hb=0.38,
      pal=P(bbase=["#F4F7FB", "#D9E2EE"], bhigh=["#F4F7FB", "#D9E2EE"], strap=["#2E8CFF", "#1C5FD0"], pad=["#1E2A44", "#141B2E"], buckle=["#C9D1DC", "#9AA4B2"])),
 dict(Id="Binding_Pro", Name="Pro", Rarity="Uncommon", hb=0.42,
      pal=P(bbase=["#2A3346", "#1B2230"], bhigh=["#2A3346", "#1B2230"], strap=["#FF8A2B", "#E06A12"], pad=["#3A2A20", "#2A1E17"], buckle=["#FFD15C", "#FFB238"])),
 dict(Id="Binding_Carbon", Name="Carbon", Rarity="Rare", hb=0.46, carbon=True,
      pal=P(bbase=["#1A1D26", "#0E1016"], bhigh=["#2B3140", "#151922"], strap=["#5CF2FF", "#2AB8D9"], pad=["#0E1016", "#07080C"], buckle=["#C9D1DC", "#9AA4B2"], weave=["#3A4256", "#1A1D26"])),
 dict(Id="Binding_Neon", Name="Hyper", Rarity="Legendary", hb=0.46, neon="#5CF2FF",
      pal=P(bbase=["#3A2CA8", "#1E1660"], bhigh=["#6A4CFF", "#2A1478"], strap=["#1E1660", "#0E0B30"], pad=["#0E0B30", "#07061A"], buckle=["#5CF2FF", "#2AB8D9"])),
]

# Board graphics: 6 per starter board (texture = same 1024 atlas layout as boards: top | base | swatches)
GRAPHICS = ["Stripes", "Camo", "Flames", "Checker", "Galaxy", "Retro"]
GRAPHIC_RARITY = {"Stripes": "Common", "Camo": "Common", "Checker": "Uncommon", "Retro": "Uncommon", "Flames": "Rare", "Galaxy": "Epic"}
STARTER_BOARDS = ["Rookie", "Pine"]

BY_ID = {i["Id"]: i for i in ITEMS}
