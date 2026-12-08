local IDS = {
	Bases = 85863513548693,
	Dragon = 138104241137743,
	Fang = 114112682577752,
	Hunter = 135190789909915,
	Kunai = 94511224637679,
	RoyalStiletto = 121124288883409,
	Tactical = 138046440182844,
	Tanto = 119762596319417,
	TwinFang = 106451984519360,
}
local MAP = {
	["Kunai"] = { g = "Bases", p = "Knife_A_", src = "Knife_A_v3", full = 6288, lod = 1998 },
	["Tactical"] = { g = "Bases", p = "Knife_B_", src = "Knife_B_v3", full = 4994, lod = 1996 },
	["TwinFang"] = { g = "Bases", p = "Knife_L_", src = "Knife_L_v5", full = 6608, lod = 1496 },
	["Tanto"] = { g = "Bases", p = "Knife_K_", src = "Knife_K_v5", full = 6174, lod = 1496 },
	["Fang"] = { g = "Bases", p = "Knife_J_", src = "Knife_J_v5", full = 5754, lod = 1506 },
	["Hunter"] = { g = "Bases", p = "Knife_I_", src = "Knife_I_v5", full = 6306, lod = 1508 },
	["Dragon"] = { g = "Bases", p = "Knife_M_", src = "Knife_M_v5", full = 6372, lod = 1995 },
	["RoyalStiletto"] = { g = "Bases", p = "Knife_H_", src = "Knife_H_v4", full = 5984, lod = 1497 },
	["Kunai.Grave"] = { g = "Kunai", p = "Kunai_Grave_", src = "Kunai_Grave", full = 6904, lod = 1996 },
	["Kunai.Mecha"] = { g = "Kunai", p = "Kunai_Mecha_", src = "Kunai_Mecha", full = 6960, lod = 2498 },
	["Kunai.Abyss"] = { g = "Kunai", p = "Kunai_Abyss_", src = "Kunai_Abyss", full = 7596, lod = 3497 },
	["Kunai.Oni"] = { g = "Kunai", p = "Kunai_Oni_", src = "Kunai_Oni", full = 6056, lod = 2002 },
	["Kunai.Celestial"] = { g = "Kunai", p = "Kunai_Celestial_", src = "Kunai_Celestial", full = 8272, lod = 2498 },
	["Kunai.Galaxy"] = { g = "Kunai", p = "Kunai_Galaxy_", src = "Kunai_Galaxy", full = 7636, lod = 2996 },
	["Kunai.Whirlwind"] = { g = "Kunai", p = "Whirlwind_", src = "Whirlwind", full = 8828, lod = 3986 },
	["Kunai.Gingerbread"] = { g = "Kunai", p = "Kunai_Gingerbread_", src = "Kunai_Gingerbread", full = 8964, lod = 3998 },
	["Kunai.Kitsune"] = { g = "Kunai", p = "Kunai_Kitsune_", src = "Kunai_Kitsune", full = 8840, lod = 3994 },
	["Kunai.Void"] = { g = "Kunai", p = "Kunai_Void_", src = "Kunai_Void", full = 6968, lod = 2492 },
	["Kunai.CottonCandy"] = { g = "Kunai", p = "Kunai_CottonCandy_", src = "Kunai_CottonCandy", full = 7472, lod = 3998 },
	["Kunai.HolidayLights"] = { g = "Kunai", p = "Kunai_HolidayLights_", src = "Kunai_HolidayLights", full = 8004, lod = 3492 },
	["Fang.Rift"] = { g = "Fang", p = "Fang_Rift_", src = "Fang_Rift", full = 5958, lod = 2494 },
	["Fang.Legion"] = { g = "Fang", p = "Fang_Legion_", src = "Fang_Legion", full = 6298, lod = 1996 },
	["Fang.CandyCane"] = { g = "Fang", p = "Fang_CandyCane_", src = "Fang_CandyCane", full = 8816, lod = 2496 },
	["Fang.Medusa"] = { g = "Fang", p = "Fang_Medusa_", src = "Fang_Medusa", full = 8310, lod = 2990 },
	["Fang.Sunset"] = { g = "Fang", p = "Fang_Sunset_", src = "Fang_Sunset", full = 6668, lod = 1996 },
	["Fang.SpiderQueen"] = { g = "Fang", p = "Fang_SpiderQueen_", src = "Fang_SpiderQueen", full = 8234, lod = 2490 },
	["Fang.SweetTeddy"] = { g = "Fang", p = "Fang_SweetTeddy_", src = "Fang_SweetTeddy", full = 7394, lod = 2002 },
	["Fang.PumpkinKing"] = { g = "Fang", p = "Fang_PumpkinKing_", src = "Fang_PumpkinKing", full = 6190, lod = 1950 },
	["RoyalStiletto.Chandelier"] = { g = "RoyalStiletto", p = "Chandelier_", src = "Chandelier", full = 8816, lod = 3492 },
	["RoyalStiletto.Unicorn"] = { g = "RoyalStiletto", p = "Unicorn_", src = "Unicorn", full = 8932, lod = 2998 },
	["RoyalStiletto.Phoenix"] = { g = "RoyalStiletto", p = "Stiletto_Phoenix_", src = "Stiletto_Phoenix", full = 8876, lod = 3991 },
	["RoyalStiletto.Gargoyle"] = { g = "RoyalStiletto", p = "Stiletto_Gargoyle_", src = "Stiletto_Gargoyle", full = 8316, lod = 2498 },
	["RoyalStiletto.IceQueen"] = { g = "RoyalStiletto", p = "Stiletto_IceQueen_", src = "Stiletto_IceQueen", full = 6988, lod = 3498 },
	["RoyalStiletto.Cupid"] = { g = "RoyalStiletto", p = "Stiletto_Cupid_", src = "Stiletto_Cupid", full = 8032, lod = 2994 },
	["RoyalStiletto.WishingStar"] = { g = "RoyalStiletto", p = "Stiletto_WishingStar_", src = "Stiletto_WishingStar", full = 6480, lod = 2494 },
	["RoyalStiletto.PoisonApple"] = { g = "RoyalStiletto", p = "Stiletto_PoisonApple_", src = "Stiletto_PoisonApple", full = 5456, lod = 1496 },
	["Tactical.Ripper"] = { g = "Tactical", p = "Ripper_", src = "Ripper", full = 8616, lod = 3990 },
	["Tactical.Mummy"] = { g = "Tactical", p = "Mummy_", src = "Mummy", full = 8808, lod = 3002 },
	["Tactical.RoboClaw"] = { g = "Tactical", p = "RoboClaw_", src = "RoboClaw", full = 8880, lod = 2494 },
	["Tactical.Kraken"] = { g = "Tactical", p = "Kraken_", src = "Kraken", full = 8696, lod = 3994 },
	["TwinFang.AmethystFrost"] = { g = "TwinFang", p = "TwinFang_RainbowCrystal_A_", src = "TwinFang_RainbowCrystal_A", full = 2760, lod = 1496 },
	["TwinFang.RoseOpal"] = { g = "TwinFang", p = "TwinFang_RainbowCrystal_B_", src = "TwinFang_RainbowCrystal_B", full = 3000, lod = 1500 },
	["TwinFang.Aurora"] = { g = "TwinFang", p = "TwinFang_RainbowCrystal_A_", src = "TwinFang_RainbowCrystal_A", full = 2760, lod = 1496 },
	["TwinFang.BlackOpal"] = { g = "TwinFang", p = "TwinFang_RainbowCrystal_A_", src = "TwinFang_RainbowCrystal_A", full = 2760, lod = 1496 },
	["TwinFang.FireIce"] = { g = "TwinFang", p = "TwinFang_FireIce_", src = "TwinFang_FireIce", full = 7596, lod = 2502 },
	["TwinFang.SunMoon"] = { g = "TwinFang", p = "TwinFang_SunMoon_", src = "TwinFang_SunMoon", full = 8720, lod = 3494 },
	["TwinFang.BatWings"] = { g = "TwinFang", p = "TwinFang_BatWings_", src = "TwinFang_BatWings", full = 7076, lod = 1990 },
	["TwinFang.OceanWave"] = { g = "TwinFang", p = "TwinFang_OceanWave_", src = "TwinFang_OceanWave", full = 8684, lod = 2994 },
	["TwinFang.PlasmaStaff"] = { g = "TwinFang", p = "TwinFang_PlasmaStaff_", src = "TwinFang_PlasmaStaff", full = 6072, lod = 1492 },
	["Dragon.SugarRush"] = { g = "Dragon", p = "Dragon_Candy_", src = "Dragon_Candy", full = 8844, lod = 2996 },
	["Dragon.Boo"] = { g = "Dragon", p = "Dragon_Ghost_", src = "Dragon_Ghost", full = 8812, lod = 2502 },
	["Dragon.Toxic"] = { g = "Dragon", p = "Dragon_Toxic_", src = "Dragon_Toxic", full = 8972, lod = 2486 },
	["Dragon.FrostDemon"] = { g = "Dragon", p = "Dragon_Frost_", src = "Dragon_Frost", full = 4686, lod = 1998 },
	["Dragon.Surprise"] = { g = "Dragon", p = "Dragon_Gift_", src = "Dragon_Gift", full = 7068, lod = 2488 },
	["Dragon.Sakura"] = { g = "Dragon", p = "Dragon_Sakura_", src = "Dragon_Sakura", full = 8832, lod = 2506 },
	["Dragon.Firework"] = { g = "Dragon", p = "Dragon_Firework_", src = "Dragon_Firework", full = 5888, lod = 2500 },
	["Dragon.ZombieHand"] = { g = "Dragon", p = "Dragon_ZombieHand_", src = "Dragon_ZombieHand", full = 8908, lod = 1996 },
	["Dragon.NeonJellyfish"] = { g = "Dragon", p = "Dragon_NeonJellyfish_", src = "Dragon_NeonJellyfish", full = 5988, lod = 1492 },
	["Dragon.JingleBells"] = { g = "Dragon", p = "Dragon_JingleBells_", src = "Dragon_JingleBells", full = 8260, lod = 2492 },
	["Tanto.ChristmasTree"] = { g = "Tanto", p = "Tanto_Xmas_", src = "Tanto_Xmas", full = 8698, lod = 2998 },
	["Hunter.Outlaw"] = { g = "Hunter", p = "Hunter_Outlaw_", src = "Hunter_Outlaw", full = 7834, lod = 1996 },
	["Hunter.Corsair"] = { g = "Hunter", p = "Hunter_Corsair_", src = "Hunter_Corsair", full = 7718, lod = 3994 },
	["Hunter.Mammoth"] = { g = "Hunter", p = "Hunter_Mammoth_", src = "Hunter_Mammoth", full = 7634, lod = 2996 },
	["Hunter.Antler"] = { g = "Hunter", p = "Hunter_Antler_", src = "Hunter_Antler", full = 7906, lod = 2498 },
	["Hunter.Honeyhunter"] = { g = "Hunter", p = "Hunter_Honeyhunter_", src = "Hunter_Honeyhunter", full = 7950, lod = 2498 },
	["Hunter.Vampire"] = { g = "Hunter", p = "Hunter_Vampire_", src = "Hunter_Vampire", full = 8754, lod = 2494 },
	["Hunter.SnowGlobe"] = { g = "Hunter", p = "Hunter_Globe_", src = "Hunter_Globe", full = 8896, lod = 2010 },
	["Hunter.Champion"] = { g = "Hunter", p = "Hunter_Champion_", src = "Hunter_Champion", full = 8364, lod = 2498 },
	["Hunter.EyeMonster"] = { g = "Hunter", p = "Hunter_Eye_", src = "Hunter_Eye", full = 8968, lod = 3489 },
	["Hunter.UFO"] = { g = "Hunter", p = "Hunter_UFO_", src = "Hunter_UFO", full = 8312, lod = 2494 },
}
-- perf v4: LOD-копии моделей ножей для сеток (Loadout/кейсы/Shop/Pass).
-- Клон полной модели (все атрибуты, Neon, Anim, Attachment Grip/Tip/TrailA/TrailB, PivotOffset — как у полной),
-- у каждой MeshPart меш заменён на упрощённый (ApplyMesh) из загруженного FBX (assets/models/lod_v4/BA_LOD_<g>.fbx).
-- Куда: Assets.KnifeSkinsLOD.<Нож>.<Скин>, базовые ножи — Assets.KnivesLOD.<Нож>.
local GROUP = _G.BA_LOD_GROUP
local A = game.ReplicatedStorage.Assets
local IS = game:GetService("InsertService")
local function folder(parent, name)
	local f = parent:FindFirstChild(name)
	if not f then
		f = Instance.new("Folder")
		f.Name = name
		f.Parent = parent
	end
	return f
end
local pack = IS:LoadAsset(IDS[GROUP])
local byName = {}
for _, d in pack:GetDescendants() do
	if d:IsA("MeshPart") then
		byName[d.Name] = d
	end
end
local report = {}
for key, info in MAP do
	if info.g ~= GROUP then
		continue
	end
	local knife, skin = string.match(key, "^([^%.]+)%.(.+)$")
	local src = if skin then A.KnifeSkins[knife]:FindFirstChild(skin) else A.Knives:FindFirstChild(key)
	if not src then
		table.insert(report, key .. ": NO SOURCE")
		continue
	end
	local m = src:Clone()
	local miss, done, sizeBad = {}, 0, 0
	for _, d in m:GetDescendants() do
		if d:IsA("MeshPart") then
			local lod = byName[info.p .. d.Name] or byName[info.p .. "Anim_" .. d.Name]
			if lod then
				local size, cf, po, tex = d.Size, d.CFrame, d.PivotOffset, d.TextureID
				d:ApplyMesh(lod) -- ApplyMesh сбрасывает TextureID — возвращаем
				d.TextureID = tex
				if (d.Size - size).Magnitude > 1e-4 then
					sizeBad += 1
					d.Size = size
				end
				d.CFrame = cf
				d.PivotOffset = po
				pcall(function()
					d.CollisionFidelity = Enum.CollisionFidelity.Box
				end)
				done += 1
			else
				table.insert(miss, d.Name)
			end
		end
	end
	m:SetAttribute("LodOf", key)
	m:SetAttribute("LodTris", info.lod)
	m:SetAttribute("FullTris", info.full)
	m:SetAttribute("LodSource", "perf_v4 " .. info.src .. " asset " .. IDS[GROUP])
	local parent = if skin then folder(folder(A, "KnifeSkinsLOD"), knife) else folder(A, "KnivesLOD")
	local old = parent:FindFirstChild(m.Name)
	if old then
		old.Parent = nil -- повторный прогон: старую LOD-копию не удаляем навсегда (правило — файлы не удалять), просто снимаем
	end
	m.Parent = parent
	table.insert(report, string.format("%s: %d ok, miss[%s], size %d", key, done, table.concat(miss, ","), sizeBad))
end
pack:Destroy()
return table.concat(report, "\n")
