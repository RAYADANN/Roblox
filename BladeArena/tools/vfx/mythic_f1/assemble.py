# склейка MythicF1Fx.luau (движок MythicCFx = FrostBooFx + блоки техник) и build_showcase.luau. Запуск из этой папки.
import re
C = open("../mythic_c/MythicCFx.luau", encoding="utf-8").read().split("\n")
FB = open("../frost_boo/FrostBooFx.luau", encoding="utf-8").read()
L = lambda a, b: "\n".join(C[a - 1:b])
fd = FB[FB.index("\tFrostDemon = {"):FB.index("\tBoo = {")]
head = '''--!nocheck
-- MythicF1Fx v1 (vfx-f1, 26.11.2026): Mythic-эффекты Kunai Oni / Kunai Void / Tactical Mummy / Hunter Honeyhunter / RoyalStiletto Gargoyle
-- В СИСТЕМЕ одобренных Frost Demon F1 / Boo B2 (рецепт Sugar Rush 4n): весь нож окутан — пыль-кластеры, дымные завитки,
-- звёзды/шары-блики на деталях, мерцание на месте (LockedToPart), фоновая дымка; ручной Emit по зонам, снятым с меша
-- (measure_zones.luau: EditableMesh → k-means). Индивидуальность ножа = комбинация одобренных блоков: B2 объекты-частицы,
-- X2 Neon-капли с Trail, T1 пульс Neon, S2 вихрь со следом, V2 стая воронкой, A2 светлячки со следами. Движок = MythicCFx.
-- Слот F1 — эталон (код FrostBooFx.F1 без изменений). В игре НЕ включён.
-- API: st = build(body, "F1"|"OA"|"OB"|"VA"|"VB"|"MA"|"MB"|"HA"|"HB"|"GA"|"GB", { lite = bool }); step(st, t, dt); destroy(st); budget(st).
local M = {}
local function id(n) return "rbxassetid://" .. n end
M.TX = {
	Wisp = id(79070312260217), Dust = id(74232493728813), Star4 = id(123734606274734), -- sr2_* (Sugar Rush r2)
	Glow = id(1075864321), SmokeSoft = id(14006773822), FireAnime = id(16676544947), Snowflake = id(1190797289), Crystal = id(80860087099484),
	OniSeal = id(101942282819419), VoidShard = id(129243682873694), StarG = id(105247013799788), MummyGlyph = id(77336865164182),
	HoneyA = id(131396164476269), Hex = id(70994472356227), GargoyleA = id(133121827224192), StoneBat = id(73835037132130), -- уже загруженные (vfx_mythic_b_v1 / mythic_c)
}
M.LITE = 0.35
M.DENS = 1.4
local V3, rgb = Vector3.new, Color3.fromRGB
'''
eng = L(27, 37)  # NS..rng
zones = "-- ЗОНЫ (body-space, studs при Body.Size.Z = REFZ): {x,y,z, sx,sy,sz}. +Z = к острию.\nlocal Z = {\n" + fd + "}\n" + open("zones_new.luau", encoding="utf-8").read() + \
    'M.ZONES = Z\nlocal KN = { F = "FrostDemon", O = "Oni", V = "Void", M = "Mummy", H = "Honey", G = "Gargoyle" }\n'
core = L(72, 178) + "\n" + L(185, 227)
core = core.replace('Enum.ParticleFlipbookLayout.Grid4x4; e.FlipbookMode = Enum.ParticleFlipbookMode.OneShot',
    'Enum.ParticleFlipbookLayout.Grid4x4; e.FlipbookMode = o.fb4 == "loop" and Enum.ParticleFlipbookMode.Loop or Enum.ParticleFlipbookMode.OneShot\n\t\t\tif o.fb4 == "loop" then e.FlipbookFramerate = NumberRange.new(0); e.FlipbookStartRandom = true end')
assert "o.fb4 == \"loop\"" in core
core = core.replace('"MC_', '"MF_').replace("(o.nodens and 1 or M.DENS)", "(o.nodens and 1 or M.DENS * (st.dm or 1))")
assert "st.dm or 1" in core
tail = L(560, 632).replace('"MythicCFx"', '"MythicF1Fx"')
tail = tail.replace("seed = math.random() * 100 }", 'seed = math.random() * 100, dm = variant == "F1" and 1 or M.NEWDENS }')
tail = tail.replace("M.VARIANTS = VARS", "M.VARIANTS = VARS\nM.NEWDENS = 1.25 -- новые ножи темнее/меньше эталона: +25% частоты, чтобы плотность на глаз совпала с F1")
tail = tail.replace("VARS[variant](st)", "st.ups = {}\n\tst.upd = function(st, t, dt) for _, fn in st.ups do fn(t, dt) end end\n\tVARS[variant](st)")
assert "st.ups = {}" in tail
mod = head + eng + "\n\n" + zones + core + "\n\nlocal VARS = {}\n" + open("vars_new.luau", encoding="utf-8").read() + "\n" + tail + "\n"
open("MythicF1Fx.luau", "w", encoding="utf-8").write(mod)
drv = open("PreviewDriver.luau", encoding="utf-8").read(); sk = open("skeleton.luau", encoding="utf-8").read()
hd = ("-- vfx-f1: ПЕРЕСБОРКА витрины Workspace.VFX_Showcase.Mythic_F1_v1 одним вызовом (Studio → execute_luau или Command Bar). Place не сохранять.\n"
      "-- Запуск эффектов: _G.MFDriver = require(workspace.VFX_Showcase.Mythic_F1_v1.PreviewDriver:Clone()); _G.MFDriver.start(workspace.VFX_Showcase.Mythic_F1_v1)\n")
open("build_showcase.luau", "w", encoding="utf-8").write(hd + "local MODULE_SRC = [=====[" + mod + "]=====]\nlocal DRIVER_SRC = [=====[" + drv + "]=====]\n" + sk)
print(len(mod.split("\n")))
