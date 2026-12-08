--!strict
-- CosmeticConfig (coder-systems v3, GDD «Объём недели и монетизация»): каталог кастомизации — экипировка райдера,
-- эффекты, детали доски, кейсы. Добавить предмет = одна строка в List (код не трогать).
--   Slot: райдер Head/Face/Back/Hands/Neck · эффекты Trail/Landing/UberFx/CrashFinisher ·
--         доска (на каждую доску отдельно, BikeCustom) Graphic/EdgeColor/Bindings/Sticker.
--   Source — откуда берётся:  "Shop" (за Cash, Level = минимальный уровень для покупки) · "Level" (награда за уровень
--         Level, LevelConfig) · "Case" (только из кейса Case) · "VIP" (выдаёт VIP-пропуск) · "Robux" (свой developer
--         product RobuxId, 0 = не создан — заполнит Daniil).
--   Case = id кейса, в пуле которого предмет (может быть и у Shop-предмета).
--   Asset (по умолчанию = Id): модель в ReplicatedStorage.Assets —
--         Gear/<Категория>/<Asset>  Accessory (Gloves — Folder из 2 Accessory) — слоты райдера (Util/Gear);
--         BikeParts/<Asset>        Model: графика Deck_* заменяет деку целиком, Binding_* ставится парой в pivot доски (Util/BikeCustom);
--         EdgeColor / Sticker — слоты оставлены в коде, предметов пока нет (у Deck_* нет деталей Edge/Sticker).
--         Эффекты — без ассета на сервере: атрибут игрока Fx_<Slot> = Id, эффект рисует vfx по Id.
--   Id экипировки, креплений и график — РЕАЛЬНЫЕ, из docs/reports/3d_gear.md (sync gear 10.11). Set = сет 3d (пометка, на логику не влияет).
--   Bike = только для этой доски (графика Deck_<Bike>_<Graphic>). Старые черновые Id → LegacyIds (миграция в DataService).
--   Ассеты (3d-gear): Assets.Gear.<Helmets|Goggles|Backpacks|Gloves|Neck>.<Id> (Gloves = Folder из Left/Right Accessory);
--         Assets.BikeParts.<Id> — Model: Deck_<Bike>_<Graphic> (дека без креплений, атрибут TextureId) и Binding_<Id> (пара креплений).
export type Rarity = "Common" | "Uncommon" | "Rare" | "Epic" | "Legendary" | "Mythic" | "Secret" -- v4: Mythic выше Legendary; v5: Secret выше Mythic (Daniil 11.11)
export type Item = {
	Id: string,
	Slot: string,
	Name: string,
	Rarity: Rarity,
	Source: string,
	Cash: number?,
	Level: number?,
	Case: string?,
	RobuxId: number?,
	PriceR: number?,
	Color: Color3?,
	Asset: string?,
	Set: string?, -- сет 3d-gear (пометка)
	Bike: string?, -- только для этой доски (графика)
	Approved: boolean?, -- false = ждёт «да» Daniil (vfx-cosmetics 10.11): нет в магазине, кейсах, наградах и LOCKER
	Icon: string?, -- fx-icons 12.11: плоская иконка от Daniil ("rbxassetid://…"); есть → ui показывает её вместо 3D-превью
}
export type Case = {
	Id: string,
	Name: string,
	Cash: { x1: number, x3: number, x10: number },
	Robux: { x1: { Id: number, PriceR: number }, x3: { Id: number, PriceR: number }, x10: { Id: number, PriceR: number } },
	Odds: { [string]: number }, -- вес редкости (сумма любая)
	PityEvery: number, -- столько открытий подряд без Epic+ → следующее гарантированно Epic+ (защита от невезения)
	RefundShare: number, -- дубль за Cash: столько × цена x1 возвращается Cash
	RobuxRefund: number, -- дубль из Robux-кейса: Cash за предмет
	Icon: string?, -- fx-icons 12.11: иконка кейса ("rbxassetid://…") вместо подарка в карточке
}

local CosmeticConfig = {}

CosmeticConfig.RiderSlots = { "Head", "Face", "Back", "Hands", "Neck" }
CosmeticConfig.FxSlots = { "Trail", "Landing", "UberFx", "CrashFinisher" }
CosmeticConfig.BikeSlots = { "Graphic", "EdgeColor", "Bindings", "Sticker" }
CosmeticConfig.Rarities = { "Common", "Uncommon", "Rare", "Epic", "Legendary", "Mythic", "Secret" } -- v5: Secret

-- Слот райдера → папка Assets.Gear.<папка>
CosmeticConfig.GearFolder = { Head = "Helmets", Face = "Goggles", Back = "Backpacks", Hands = "Gloves", Neck = "Neck" } :: { [string]: string }
-- Графика по умолчанию, когда выбраны только крепления: у Deck_* крепления отдельно, а у Assets.Bikes они вшиты в меш.
CosmeticConfig.DefaultGraphic = "Stripes"

-- Аксессуары аватара, которые прячутся ТОЛЬКО при опции «Hide Hats» (по умолчанию выкл.; иначе шлем садится поверх — Shared/HeadFit).
CosmeticConfig.SlotHides = {
	Head = { Enum.AccessoryType.Hat, Enum.AccessoryType.Hair },
	Face = { Enum.AccessoryType.Face },
	Back = { Enum.AccessoryType.Back },
	Neck = { Enum.AccessoryType.Neck },
	Hands = {},
} :: { [string]: { Enum.AccessoryType } }

-- Цены/уровни по редкости (Экономика v2 11.11: заезд ≈ 3000 Cash, доски 3000–2 000 000): Common — Level 3–12 или Shop 3000–6000;
-- Uncommon — Shop 9000–15000 (Level 6–10) или Level 18; Rare — Shop 25000 (Level 15) / Level 20–30 / Case; Epic — Level 40–60 / Case; Legendary — только Case.
-- stylua: ignore
CosmeticConfig.List = {
	-- ── Head (Helmets) ──
	{ Id = "Helmet_Rookie", Slot = "Head", Name = "Rookie Helmet", Rarity = "Common", Source = "Level", Level = 3, Set = "Rookie" },
	{ Id = "Helmet_Pine", Slot = "Head", Name = "Pine Helmet", Rarity = "Common", Source = "Shop", Cash = 4000, Level = 2, Set = "Pine" },
	{ Id = "Helmet_Glacier", Slot = "Head", Name = "Glacier Helmet", Rarity = "Uncommon", Source = "Shop", Cash = 10000, Level = 8, Case = "Gear", Set = "Glacier" },
	{ Id = "Helmet_Thunder", Slot = "Head", Name = "Thunder Helmet", Rarity = "Rare", Source = "Level", Level = 20, Set = "Thunder" },
	{ Id = "Helmet_Phoenix", Slot = "Head", Name = "Phoenix Helmet", Rarity = "Epic", Source = "Case", Case = "Gear", Set = "Phoenix" },
	{ Id = "Helmet_Comet", Slot = "Head", Name = "Comet Helmet", Rarity = "Legendary", Source = "Case", Case = "Gear", Set = "Comet" },
	-- 3d v3 (фантазийные, Set "Fantasy")
	{ Id = "Beanie_Bunny", Slot = "Head", Name = "Bunny Beanie", Rarity = "Common", Source = "Shop", Cash = 3000, Set = "Fantasy" },
	{ Id = "Beanie_Cat", Slot = "Head", Name = "Kitty Beanie", Rarity = "Uncommon", Source = "Shop", Cash = 9000, Level = 6, Case = "Gear", Set = "Fantasy" },
	{ Id = "Helmet_Shark", Slot = "Head", Name = "Shark Helmet", Rarity = "Rare", Source = "Level", Level = 22, Set = "Fantasy" },
	{ Id = "Helmet_Horns", Slot = "Head", Name = "Demon Horns", Rarity = "Epic", Source = "Case", Case = "Gear", Set = "Fantasy" },
	{ Id = "Crown_Frost", Slot = "Head", Name = "Frost Crown", Rarity = "Legendary", Source = "Case", Case = "Gear", Set = "Fantasy" },
	{ Id = "Halo_Gold", Slot = "Head", Name = "Golden Halo", Rarity = "Legendary", Source = "Case", Case = "Gear", Set = "Fantasy" },
	-- ── Face (Goggles) ──
	{ Id = "Goggles_Rookie", Slot = "Face", Name = "Rookie Goggles", Rarity = "Common", Source = "Level", Level = 5, Set = "Rookie" },
	{ Id = "Goggles_Pine", Slot = "Face", Name = "Pine Goggles", Rarity = "Common", Source = "Shop", Cash = 4000, Level = 2, Set = "Pine" },
	{ Id = "Goggles_Sunset", Slot = "Face", Name = "Sunset Goggles", Rarity = "Uncommon", Source = "Shop", Cash = 9000, Level = 6, Case = "Gear", Set = "Sunset" },
	{ Id = "Goggles_Aurora", Slot = "Face", Name = "Aurora Goggles", Rarity = "Rare", Source = "Case", Case = "Gear", Set = "Aurora" },
	{ Id = "Goggles_Phoenix", Slot = "Face", Name = "Phoenix Goggles", Rarity = "Epic", Source = "Case", Case = "Gear", Set = "Phoenix" },
	{ Id = "Goggles_Comet", Slot = "Face", Name = "Comet Goggles", Rarity = "Legendary", Source = "Case", Case = "Gear", Set = "Comet" },
	{ Id = "Mask_Fox", Slot = "Face", Name = "Kitsune Mask", Rarity = "Rare", Source = "Shop", Cash = 25000, Level = 15, Case = "Gear", Set = "Fantasy" },
	{ Id = "Visor_Cyber", Slot = "Face", Name = "Cyber Visor", Rarity = "Epic", Source = "Level", Level = 45, Set = "Fantasy" },
	-- ── Back (Backpacks) ──
	{ Id = "Backpack_Rookie", Slot = "Back", Name = "Rookie Pack", Rarity = "Common", Source = "Shop", Cash = 5000, Set = "Rookie" },
	{ Id = "Backpack_Glacier", Slot = "Back", Name = "Glacier Pack", Rarity = "Uncommon", Source = "Shop", Cash = 12000, Level = 10, Case = "Gear", Set = "Glacier" },
	{ Id = "Backpack_Thunder", Slot = "Back", Name = "Thunder Pack", Rarity = "Rare", Source = "Level", Level = 30, Set = "Thunder" },
	{ Id = "Backpack_Phoenix", Slot = "Back", Name = "Phoenix Wings", Rarity = "Epic", Source = "Level", Level = 50, Set = "Phoenix" },
	{ Id = "Backpack_Rocket", Slot = "Back", Name = "Mini Rocket", Rarity = "Rare", Source = "Level", Level = 28, Set = "Fantasy" },
	{ Id = "Wings_Ice", Slot = "Back", Name = "Ice Wings", Rarity = "Epic", Source = "Case", Case = "Gear", Set = "Fantasy" },
	{ Id = "Jetpack", Slot = "Back", Name = "Jetpack", Rarity = "Legendary", Source = "Case", Case = "Gear", Set = "Fantasy" },
	-- ── Hands (Gloves; Folder из Left/Right) ──
	{ Id = "Mitts_Rookie", Slot = "Hands", Name = "Rookie Mitts", Rarity = "Common", Source = "Level", Level = 12, Set = "Rookie" },
	{ Id = "Mitts_Sunset", Slot = "Hands", Name = "Sunset Mitts", Rarity = "Uncommon", Source = "Case", Case = "Gear", Set = "Sunset" },
	{ Id = "Mitts_Comet", Slot = "Hands", Name = "Comet Mitts", Rarity = "Legendary", Source = "Case", Case = "Gear", Set = "Comet" },
	-- ── Neck ──
	{ Id = "Buff_Pine", Slot = "Neck", Name = "Pine Buff", Rarity = "Common", Source = "Level", Level = 10, Set = "Pine" },
	{ Id = "Buff_Glacier", Slot = "Neck", Name = "Glacier Buff", Rarity = "Uncommon", Source = "Case", Case = "Gear", Set = "Glacier" },
	{ Id = "Scarf_Aurora", Slot = "Neck", Name = "Aurora Scarf", Rarity = "Rare", Source = "VIP", Set = "Aurora" }, -- VIP-вещь (VIP-велосипед Golden Aurora)
	{ Id = "Scarf_Candy", Slot = "Neck", Name = "Candy Scarf", Rarity = "Common", Source = "Shop", Cash = 3000, Set = "Fantasy" },
	{ Id = "Scarf_Hero", Slot = "Neck", Name = "Hero Scarf", Rarity = "Uncommon", Source = "Level", Level = 16, Set = "Fantasy" },
	{ Id = "Cape_Royal", Slot = "Neck", Name = "Royal Cape", Rarity = "Epic", Source = "Case", Case = "Gear", Set = "Fantasy" },
	-- ── Trail ── (Bike v1: шаблоны vfx v2 ReplicatedStorage.Assets.Vfx.Trail.<Id>, docs/reports/vfx_v2.md; слоты/источники как в Snowboard)
	{ Id = "TrailSmoke", Slot = "Trail", Name = "Smoke Trail", Rarity = "Rare", Source = "Shop", Cash = 25000, Level = 8, Case = "Style" }, -- было TrailIce (Shop)
	{ Id = "TrailFire", Slot = "Trail", Name = "Fire Trail", Rarity = "Rare", Source = "Level", Level = 20 },
	{ Id = "TrailRainbow", Slot = "Trail", Name = "Rainbow Trail", Rarity = "Epic", Source = "Case", Case = "Style" },
	{ Id = "TrailLightning", Slot = "Trail", Name = "Lightning Trail", Rarity = "Legendary", Source = "Case", Case = "Style" },
	{ Id = "TrailStars", Slot = "Trail", Name = "VIP Star Trail", Rarity = "Epic", Source = "VIP" }, -- было TrailGold (VIP-след)
	-- ── Landing ──
	{ Id = "LandPuff", Icon = "rbxassetid://82877988892595", Slot = "Landing", Name = "Snow Bomb", Rarity = "Common", Source = "Level", Level = 7 },
	{ Id = "LandShock", Icon = "rbxassetid://106760244379961", Slot = "Landing", Name = "Thunder Slam", Rarity = "Rare", Source = "Case", Case = "Style" },
	{ Id = "LandStars", Icon = "rbxassetid://101866082641423", Slot = "Landing", Name = "Star Slam", Rarity = "Uncommon", Source = "Shop", Cash = 15000, Level = 10, Case = "Style" },
	{ Id = "LandMeteor", Icon = "rbxassetid://133184652232631", Slot = "Landing", Name = "Meteor Crater", Rarity = "Epic", Source = "Case", Case = "Style" }, -- vfx-cosmetics 10.11
	-- ── UberFx ──
	{ Id = "UberFrost", Icon = "rbxassetid://136784729033965", Slot = "UberFx", Name = "Frost Nova", Rarity = "Uncommon", Source = "Shop", Cash = 13000, Level = 12, Case = "Style" }, -- vfx-cosmetics 10.11
	{ Id = "UberSparks", Icon = "rbxassetid://127120276992239", Slot = "UberFx", Name = "Supernova", Rarity = "Rare", Source = "Level", Level = 25 },
	{ Id = "UberFlames", Icon = "rbxassetid://72297578046936", Slot = "UberFx", Name = "Phoenix Spiral", Rarity = "Epic", Source = "Case", Case = "Style" },
	{ Id = "UberGalaxy", Icon = "rbxassetid://136115040349146", Slot = "UberFx", Name = "Black Hole", Rarity = "Legendary", Source = "Case", Case = "Style" },
	-- ── CrashFinisher ── (Bike v1: шаблоны vfx v2 Assets.Vfx.CrashFinisher.<Id> v3; иконки — Snowboard, у новых нет → 3D-превью)
	{ Id = "FinConfetti", Icon = "rbxassetid://101105417449839", Slot = "CrashFinisher", Name = "Confetti Pop", Rarity = "Uncommon", Source = "Level", Level = 15 },
	{ Id = "FinDirt", Slot = "CrashFinisher", Name = "Ground Burst", Rarity = "Rare", Source = "Case", Case = "Style" }, -- было FinSkull
	{ Id = "FinExplosion", Icon = "rbxassetid://136284222640458", Slot = "CrashFinisher", Name = "Big Boom", Rarity = "Epic", Source = "Robux", RobuxId = 0, PriceR = 99 }, -- заполнит Daniil
	{ Id = "FinLightning", Icon = "rbxassetid://135109354950126", Slot = "CrashFinisher", Name = "Thunderstrike", Rarity = "Legendary", Source = "Case", Case = "Style" },
	-- ── v5 Витрина недели (Source = "Weekly", только через WeeklyConfig) ──
	{ Id = "TrailNeon", Slot = "Trail", Name = "Neon Trail", Rarity = "Epic", Source = "Weekly" },
	{ Id = "FinGhost", Slot = "CrashFinisher", Name = "Soul Leave", Rarity = "Epic", Source = "Weekly" }, -- было FinStarburst
	{ Id = "FinShockwave", Slot = "CrashFinisher", Name = "Shockwave", Rarity = "Epic", Source = "Weekly" }, -- было FinSnowman
	-- ── Доска (наследие Snowboard): Bindings / Graphic. Bike v1: Approved = false — у велосипеда нет деки и креплений,
	--    скрыты из магазина/кейсов/наград/LOCKER до кастомизации велосипеда (GDD §6, этап 4). ──
	-- ── Bike: Bindings (Assets.BikeParts.Binding_*) ──
	{ Id = "Binding_Classic", Slot = "Bindings", Approved = false, Name = "Classic Bindings", Rarity = "Common", Source = "Shop", Cash = 3000 },
	{ Id = "Binding_Pro", Slot = "Bindings", Approved = false, Name = "Pro Bindings", Rarity = "Uncommon", Source = "Level", Level = 18 },
	{ Id = "Binding_Carbon", Slot = "Bindings", Approved = false, Name = "Carbon Bindings", Rarity = "Rare", Source = "Case", Case = "Style" },
	{ Id = "Binding_Neon", Slot = "Bindings", Approved = false, Name = "Hyper Bindings", Rarity = "Legendary", Source = "Case", Case = "Style" },
	-- ── Bike: Graphic (Assets.BikeParts.Deck_<Bike>_<Graphic>; сейчас доски Rookie и Pine) ──
	{ Id = "Deck_Rookie_Stripes", Slot = "Graphic", Approved = false, Name = "Stripes", Rarity = "Common", Source = "Level", Level = 10, Bike = "Rookie" },
	{ Id = "Deck_Rookie_Camo", Slot = "Graphic", Approved = false, Name = "Camo", Rarity = "Common", Source = "Shop", Cash = 6000, Bike = "Rookie" },
	{ Id = "Deck_Rookie_Checker", Slot = "Graphic", Approved = false, Name = "Checker", Rarity = "Uncommon", Source = "Shop", Cash = 10000, Level = 8, Bike = "Rookie", Case = "Style" },
	{ Id = "Deck_Rookie_Retro", Slot = "Graphic", Approved = false, Name = "Retro", Rarity = "Uncommon", Source = "Case", Case = "Style", Bike = "Rookie" },
	{ Id = "Deck_Rookie_Flames", Slot = "Graphic", Approved = false, Name = "Flames", Rarity = "Rare", Source = "Case", Case = "Style", Bike = "Rookie" },
	{ Id = "Deck_Rookie_Galaxy", Slot = "Graphic", Approved = false, Name = "Galaxy", Rarity = "Epic", Source = "Level", Level = 40, Bike = "Rookie" },
	{ Id = "Deck_Pine_Stripes", Slot = "Graphic", Approved = false, Name = "Stripes", Rarity = "Common", Source = "Level", Level = 14, Bike = "Pine" },
	{ Id = "Deck_Pine_Camo", Slot = "Graphic", Approved = false, Name = "Camo", Rarity = "Common", Source = "Shop", Cash = 6000, Bike = "Pine" },
	{ Id = "Deck_Pine_Checker", Slot = "Graphic", Approved = false, Name = "Checker", Rarity = "Uncommon", Source = "Shop", Cash = 10000, Level = 8, Bike = "Pine", Case = "Style" },
	{ Id = "Deck_Pine_Retro", Slot = "Graphic", Approved = false, Name = "Retro", Rarity = "Uncommon", Source = "Case", Case = "Style", Bike = "Pine" },
	{ Id = "Deck_Pine_Flames", Slot = "Graphic", Approved = false, Name = "Flames", Rarity = "Rare", Source = "Case", Case = "Style", Bike = "Pine" },
	{ Id = "Deck_Pine_Galaxy", Slot = "Graphic", Approved = false, Name = "Galaxy", Rarity = "Epic", Source = "Level", Level = 60, Bike = "Pine" },
	-- 3d v3: по 2 графики на доски v1 (у новых фантазийных досок графика вшита в модель)
	{ Id = "Deck_Glacier_Pixel", Slot = "Graphic", Approved = false, Name = "Pixel", Rarity = "Uncommon", Source = "Shop", Cash = 10000, Level = 8, Bike = "Glacier", Case = "Style" },
	{ Id = "Deck_Glacier_Tiger", Slot = "Graphic", Approved = false, Name = "Tiger", Rarity = "Rare", Source = "Case", Case = "Style", Bike = "Glacier" },
	{ Id = "Deck_Sunset_Splash", Slot = "Graphic", Approved = false, Name = "Splash", Rarity = "Uncommon", Source = "Shop", Cash = 10000, Level = 8, Bike = "Sunset" },
	{ Id = "Deck_Sunset_Synthwave", Slot = "Graphic", Approved = false, Name = "Synthwave", Rarity = "Epic", Source = "Case", Case = "Style", Bike = "Sunset" },
	{ Id = "Deck_Thunder_Tiger", Slot = "Graphic", Approved = false, Name = "Tiger", Rarity = "Rare", Source = "Case", Case = "Style", Bike = "Thunder" },
	{ Id = "Deck_Thunder_Synthwave", Slot = "Graphic", Approved = false, Name = "Synthwave", Rarity = "Epic", Source = "Level", Level = 35, Bike = "Thunder" },
	{ Id = "Deck_Aurora_Splash", Slot = "Graphic", Approved = false, Name = "Splash", Rarity = "Uncommon", Source = "Shop", Cash = 10000, Level = 8, Bike = "Aurora" },
	{ Id = "Deck_Aurora_Pixel", Slot = "Graphic", Approved = false, Name = "Pixel", Rarity = "Uncommon", Source = "Case", Case = "Style", Bike = "Aurora" },
	{ Id = "Deck_Phoenix_Tiger", Slot = "Graphic", Approved = false, Name = "Tiger", Rarity = "Rare", Source = "Case", Case = "Style", Bike = "Phoenix" },
	{ Id = "Deck_Phoenix_Splash", Slot = "Graphic", Approved = false, Name = "Splash", Rarity = "Uncommon", Source = "Shop", Cash = 12000, Level = 10, Bike = "Phoenix" },
	{ Id = "Deck_Comet_Synthwave", Slot = "Graphic", Approved = false, Name = "Synthwave", Rarity = "Epic", Source = "Case", Case = "Style", Bike = "Comet" },
	{ Id = "Deck_Comet_Pixel", Slot = "Graphic", Approved = false, Name = "Pixel", Rarity = "Uncommon", Source = "Shop", Cash = 12000, Level = 10, Bike = "Comet" },
} :: { Item }

-- Кейсы (как в Kart: x1/x3/x10 за Cash или Robux). Шансы — веса редкостей; пул = предметы с Case = Id.
CosmeticConfig.Cases = {
	{
		Id = "Gear",
		Icon = "rbxassetid://115692411822596",
		Name = "Gear Case",
		Cash = { x1 = 5000, x3 = 14000, x10 = 45000 },
		Robux = { x1 = { Id = 0, PriceR = 49 }, x3 = { Id = 0, PriceR = 129 }, x10 = { Id = 0, PriceR = 399 } }, -- заполнит Daniil
		Odds = { Common = 50, Uncommon = 30, Rare = 14, Epic = 5, Legendary = 1 },
		PityEvery = 10,
		RefundShare = 0.3,
		RobuxRefund = 8000,
	},
	{
		Id = "Style",
		Icon = "rbxassetid://111759920771556",
		Name = "Style Case",
		Cash = { x1 = 6000, x3 = 17000, x10 = 54000 },
		Robux = { x1 = { Id = 0, PriceR = 49 }, x3 = { Id = 0, PriceR = 129 }, x10 = { Id = 0, PriceR = 399 } }, -- заполнит Daniil
		Odds = { Common = 50, Uncommon = 30, Rare = 14, Epic = 5, Legendary = 1 },
		PityEvery = 10,
		RefundShare = 0.3,
		RobuxRefund = 10000,
	},
} :: { Case }

-- Старые черновые Id → реальные (миграция профилей, DataService.migrate). nil/нет в таблице и нет в каталоге = удалить.
-- Graphic: Gfx<X> → Deck_<доска>_<X> (подставляется на месте по доске / выдаётся для Rookie и Pine).
CosmeticConfig.LegacyIds = {
	BeaniePom = "Helmet_Rookie", HelmetClassic = "Helmet_Pine", HelmetPro = "Helmet_Thunder", HelmetFlame = "Helmet_Phoenix",
	CrownIce = "Helmet_Comet", HelmetGold = "Helmet_Phoenix", HelmetStriped = "Helmet_Glacier",
	GogglesBasic = "Goggles_Rookie", GogglesMirror = "Goggles_Sunset", GogglesNeon = "Goggles_Aurora", MaskSkull = "Goggles_Phoenix",
	BackpackBasic = "Backpack_Rookie", BackpackPro = "Backpack_Thunder", BackpackRocket = "Backpack_Phoenix", WingsIce = "Backpack_Phoenix",
	GlovesBasic = "Mitts_Rookie", MittensRed = "Mitts_Sunset", GlovesNeon = "Mitts_Comet",
	ScarfRed = "Buff_Pine", GaiterBlack = "Buff_Glacier", ChainGold = "Scarf_Aurora",
	BindClassic = "Binding_Classic", BindPro = "Binding_Pro", BindNeon = "Binding_Neon",
} :: { [string]: string }
CosmeticConfig.LegacyGraphics = { GfxStripes = "Stripes", GfxCamo = "Camo", GfxFlames = "Flames", GfxGalaxy = "Galaxy" } :: { [string]: string }
CosmeticConfig.LegacyRemoved = { "EdgeRed", "EdgeWhite", "EdgeCyan", "EdgeGold", "StickerStar", "StickerSkull", "StickerFlame" }

CosmeticConfig.ById = {} :: { [string]: Item }
for _, it in CosmeticConfig.List do
	assert(CosmeticConfig.ById[it.Id] == nil, "CosmeticConfig: duplicate id " .. it.Id)
	CosmeticConfig.ById[it.Id] = it
end
CosmeticConfig.CaseById = {} :: { [string]: Case }
for _, c in CosmeticConfig.Cases do
	CosmeticConfig.CaseById[c.Id] = c
end

local SLOT_KIND: { [string]: string } = {}
for _, s in CosmeticConfig.RiderSlots do
	SLOT_KIND[s] = "Rider"
end
for _, s in CosmeticConfig.FxSlots do
	SLOT_KIND[s] = "Fx"
end
for _, s in CosmeticConfig.BikeSlots do
	SLOT_KIND[s] = "Bike"
end
-- "Rider" | "Fx" | "Bike" | nil
function CosmeticConfig.SlotKind(slot: string): string?
	return SLOT_KIND[slot]
end

function CosmeticConfig.Get(id: string?): Item?
	return if id then CosmeticConfig.ById[id] else nil
end

-- false только у предметов, которые ещё ждут «да» Daniil (Approved = false)
function CosmeticConfig.IsApproved(it: Item?): boolean
	return it ~= nil and it.Approved ~= false
end

function CosmeticConfig.Pool(caseId: string): { Item }
	local out = {}
	for _, it in CosmeticConfig.List do
		if it.Case == caseId and it.Approved ~= false then
			table.insert(out, it)
		end
	end
	return out
end

-- Предметы-награды уровня (Source = "Level")
function CosmeticConfig.LevelItems(level: number): { string }
	local out = {}
	for _, it in CosmeticConfig.List do
		if it.Source == "Level" and it.Level == level and it.Approved ~= false then
			table.insert(out, it.Id)
		end
	end
	return out
end

function CosmeticConfig.VipItems(): { string }
	local out = {}
	for _, it in CosmeticConfig.List do
		if it.Source == "VIP" and it.Approved ~= false then
			table.insert(out, it.Id)
		end
	end
	return out
end

return table.freeze(CosmeticConfig)
