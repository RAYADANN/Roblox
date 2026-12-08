--!strict
-- RA (Revolver Arena) outfits, v2 (27.11, bots-ra). Источник: tools/bots/ra_outfits.luau.
-- Подключено (coder-ra 27.11): единый набор нарядов матча — боты И игроки (server/match/OutfitService, слот = наряд).
-- Все вещи — от Roblox (creator Roblox), классика R15. Все бесплатные (price 0), кроме Red Action Ponytail (65 R$).
-- Тело стандартное: BodyParts = 0, масштабы 1/0 — хитбокс по CombatConfig.StandardHitbox не меняется.
-- exact = совпадение по кадрам RA; false = «похоже» (см. docs/reports/bots_look_v2.md).
--
-- Использование (coder):
--   local Outfits = require(path.ra_outfits)
--   local desc = Outfits.build(Outfits.list[i])  -- HumanoidDescription
--   Players:CreateHumanoidModelFromDescription(desc, Enum.HumanoidRigType.R15)  или humanoid:ApplyDescription(desc)

export type Outfit = {
	name: string, -- ник бота в RA
	ref: string, -- кадры RA
	Shirt: number,
	Pants: number,
	Hair: number,
	Head: number, -- 0 = классическая голова
	Face: number, -- 0 = классическое лицо по умолчанию (Smile)
	Mood: number,
	Brows: number,
	Skin: Color3,
	exact: { [string]: boolean },
}

local ID = {
	GreenJersey = 382538059,
	DenimJacketWhiteHoodie = 398633584,
	GuitarTeeBlackJacket = 382538295,
	RobloxJacket = 607785314,
	BlackJeans = 382537569, -- тёмные джинсы, оранжевые кроссовки
	BlackJeansWhiteShoes = 398633812,
	BlackJeansSneakers = 382538503, -- тёмные джинсы, бирюзово-белые кроссовки
	JeanShortsWhiteShoes = 382537950,
	BrownHair = 62234425,
	PalHair = 63690008,
	BrownCharmerHair = 376548738,
	RedActionPonytail = 1513252656, -- Roblox, 65 R$ в каталоге; через HumanoidDescription надевается без покупки
	-- TopKnotRed = 9244064248 пробовали: новая «Hair-Male-006» — на классической голове крошечный пучок, не подходит
	LavenderUpdo = 451220849,
	-- Dynamic heads (бесплатные бандлы Roblox)
	WomanFaceHead = 10725626210, WomanFaceMood = 10725638029, WomanFaceBrows = 10725634831,
	ManFaceHead = 10725826963, ManFaceMood = 10725833199, ManFaceBrows = 10725837187,
}

local M = {}
M.ID = ID

-- Реплицируемая папка (сервер, OutfitService): Model "Outfit<i>" — готовый R15 в наряде i (для снимков голов в UI
-- и подиума), атрибуты папки: attrFor(ParticipantKey) = индекс наряда участника.
M.FolderName = "BA_Outfits"

function M.attrFor(key: string): string
	return (string.gsub(key, "%-", "m")) -- "p-1" (тестовый игрок Studio) → "pm1": имя атрибута без дефиса
end

M.list = {
	{ name = "Zay246978", ref = "k19,k20", Shirt = ID.GreenJersey, Pants = ID.BlackJeans, Hair = ID.BrownCharmerHair, -- 01.12: у BrownHair Roblox удалил текстуру (81504106)
	  Head = 0, Face = 0, Mood = 0, Brows = 0, Skin = Color3.fromRGB(210, 148, 118),
	  exact = { Shirt = true, Pants = true, Hair = false } },
	{ name = "Avery", ref = "k14,k22", Shirt = ID.GreenJersey, Pants = ID.JeanShortsWhiteShoes, Hair = ID.PalHair,
	  Head = 0, Face = 0, Mood = 0, Brows = 0, Skin = Color3.fromRGB(236, 206, 158),
	  exact = { Shirt = true, Pants = false, Hair = true } },
	{ name = "Joaquin", ref = "k05,k23", Shirt = ID.GreenJersey, Pants = ID.BlackJeansWhiteShoes, Hair = ID.BrownCharmerHair,
	  Head = ID.ManFaceHead, Face = 0, Mood = ID.ManFaceMood, Brows = ID.ManFaceBrows, Skin = Color3.fromRGB(234, 196, 155),
	  exact = { Shirt = true, Pants = false, Hair = true, Head = true } },
	{ name = "theEnzoTTV", ref = "k11,k17", Shirt = ID.DenimJacketWhiteHoodie, Pants = ID.BlackJeans, Hair = ID.RedActionPonytail,
	  Head = ID.WomanFaceHead, Face = 0, Mood = ID.WomanFaceMood, Brows = ID.WomanFaceBrows, Skin = Color3.fromRGB(245, 195, 163),
	  exact = { Shirt = true, Pants = true, Hair = false, Head = true } },
	{ name = "CyberCrazy48406", ref = "k08,k15,k20", Shirt = ID.DenimJacketWhiteHoodie, Pants = ID.BlackJeans, Hair = ID.RedActionPonytail,
	  Head = 0, Face = 0, Mood = 0, Brows = 0, Skin = Color3.fromRGB(124, 95, 82),
	  exact = { Shirt = true, Pants = false, Hair = false } },
	{ name = "MasonDavi25", ref = "k08,k09,k10,k16", Shirt = ID.GuitarTeeBlackJacket, Pants = ID.BlackJeansSneakers, Hair = ID.PalHair,
	  Head = 0, Face = 0, Mood = 0, Brows = 0, Skin = Color3.fromRGB(134, 103, 85),
	  exact = { Shirt = true, Pants = true, Hair = true } },
	{ name = "SharkOutlaw", ref = "k10, scoreboard", Shirt = ID.RobloxJacket, Pants = ID.BlackJeansWhiteShoes, Hair = ID.LavenderUpdo,
	  Head = 0, Face = 0, Mood = 0, Brows = 0, Skin = Color3.fromRGB(245, 225, 195),
	  exact = { Shirt = false, Pants = false, Hair = false } },
	{ name = "LegendGal4xy9", ref = "top bar (тело не видно)", Shirt = ID.GreenJersey, Pants = ID.JeanShortsWhiteShoes, Hair = ID.PalHair,
	  Head = 0, Face = 0, Mood = 0, Brows = 0, Skin = Color3.fromRGB(236, 206, 158),
	  exact = { Shirt = false, Pants = false, Hair = true } },
} :: { Outfit }

function M.build(o: Outfit): HumanoidDescription
	local d = Instance.new("HumanoidDescription")
	d.Shirt = o.Shirt
	d.Pants = o.Pants
	d.Head = o.Head
	d.Face = o.Face
	d.MoodAnimation = o.Mood
	local acc: { any } = { { AssetId = o.Hair, AccessoryType = Enum.AccessoryType.Hair, Order = 1 } }
	if o.Brows ~= 0 then -- брови dynamic head (у HumanoidDescription нет поля EyebrowAccessory)
		table.insert(acc, { AssetId = o.Brows, AccessoryType = Enum.AccessoryType.Eyebrow, Order = 2 })
	end
	d:SetAccessories(acc, true)
	for _, p in { "HeadColor", "TorsoColor", "LeftArmColor", "RightArmColor", "LeftLegColor", "RightLegColor" } do
		(d :: any)[p] = o.Skin
	end
	d.Torso, d.LeftArm, d.RightArm, d.LeftLeg, d.RightLeg = 0, 0, 0, 0, 0
	d.HeightScale, d.WidthScale, d.DepthScale, d.HeadScale = 1, 1, 1, 1
	d.BodyTypeScale, d.ProportionScale = 0, 0
	return d
end

return M
