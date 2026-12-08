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
	-- Экипировка велосипедиста (docs/gear_catalog.md 13–14.11, 1:1; Assets.Gear.<GearFolder[Slot]>.<Id>)
	-- ── Head (Helmets) ──
	{ Id = "Helmet_TrailRookie", Slot = "Head", Name = "Trail Rookie", Rarity = "Common", Source = "Level", Level = 3, Set = "A" }, -- было Helmet_Rookie
	{ Id = "Helmet_BMXClassic", Slot = "Head", Name = "BMX Classic", Rarity = "Common", Source = "Shop", Cash = 4000, Level = 2, Set = "A" }, -- было Helmet_Pine
	{ Id = "Helmet_Enduro", Slot = "Head", Name = "Ridge Enduro", Rarity = "Uncommon", Source = "Shop", Cash = 10000, Level = 8, Case = "Gear", Set = "A" }, -- было Helmet_Glacier
	{ Id = "Helmet_DHRedline", Slot = "Head", Name = "Redline DH", Rarity = "Rare", Source = "Level", Level = 20, Set = "A" }, -- было Helmet_Thunder
	{ Id = "Helmet_DHInferno", Slot = "Head", Name = "Inferno DH", Rarity = "Epic", Source = "Case", Case = "Gear", Set = "A" }, -- было Helmet_Phoenix
	{ Id = "Helmet_DHGalaxy", Slot = "Head", Name = "Galaxy DH", Rarity = "Legendary", Source = "Case", Case = "Gear", Set = "A" }, -- было Helmet_Comet
	{ Id = "Helmet_Mohawk", Slot = "Head", Name = "Punk Mohawk", Rarity = "Common", Source = "Shop", Cash = 3000, Set = "Fantasy" }, -- было Beanie_Bunny
	{ Id = "Helmet_NeonPulse", Slot = "Head", Name = "Neon Pulse", Rarity = "Uncommon", Source = "Shop", Cash = 9000, Level = 6, Case = "Gear", Set = "Fantasy" }, -- было Beanie_Cat
	{ Id = "Helmet_Viking", Slot = "Head", Name = "Viking Horns", Rarity = "Rare", Source = "Level", Level = 22, Set = "Fantasy" }, -- было Helmet_Shark
	{ Id = "Helmet_Dragon", Slot = "Head", Name = "Dragon Skull", Rarity = "Epic", Source = "Case", Case = "Gear", Set = "Fantasy" }, -- было Helmet_Horns
	{ Id = "Helmet_Astro", Slot = "Head", Name = "Astro Dome", Rarity = "Legendary", Source = "Case", Case = "Gear", Set = "Fantasy" }, -- было Crown_Frost
	{ Id = "Helmet_Crown", Slot = "Head", Name = "Royal Crown", Rarity = "Legendary", Source = "Case", Case = "Gear", Set = "Fantasy" }, -- было Halo_Gold
	{ Id = "Helmet_DHVolthorn", Slot = "Head", Name = "Volthorn DH", Rarity = "Epic", Source = "Shop", Cash = 45000, Level = 25, Case = "Gear", Set = "A" }, -- новая 14.11 (VOLTHORN)
	-- ── Face (Goggles) ──
	{ Id = "Goggles_MXClear", Slot = "Face", Name = "Clear MX Goggles", Rarity = "Common", Source = "Level", Level = 5, Set = "A" }, -- было Goggles_Rookie
	{ Id = "Goggles_MXAmber", Slot = "Face", Name = "Amber MX Goggles", Rarity = "Common", Source = "Shop", Cash = 4000, Level = 2, Set = "A" }, -- было Goggles_Pine
	{ Id = "Buff_Camo", Slot = "Face", Name = "Camo Buff", Rarity = "Uncommon", Source = "Shop", Cash = 9000, Level = 6, Case = "Gear", Set = "A" }, -- было Goggles_Sunset
	{ Id = "Goggles_Iridium", Slot = "Face", Name = "Iridium Goggles", Rarity = "Rare", Source = "Case", Case = "Gear", Set = "A" }, -- было Goggles_Aurora
	{ Id = "Mask_Skull", Slot = "Face", Name = "Skull Mask", Rarity = "Epic", Source = "Case", Case = "Gear", Set = "Fantasy" }, -- было Goggles_Phoenix
	{ Id = "Goggles_Plasma", Slot = "Face", Name = "Plasma Goggles", Rarity = "Legendary", Source = "Case", Case = "Gear", Set = "Fantasy" }, -- было Goggles_Comet
	{ Id = "Mask_Oni", Slot = "Face", Name = "Oni Mask", Rarity = "Rare", Source = "Shop", Cash = 25000, Level = 15, Case = "Gear", Set = "Fantasy" }, -- было Mask_Fox
	{ Id = "Visor_Holo", Slot = "Face", Name = "Holo Visor", Rarity = "Epic", Source = "Level", Level = 45, Set = "Fantasy" }, -- было Visor_Cyber
	-- ── Back (Backpacks) ──
	{ Id = "Hydro_Basic", Slot = "Back", Name = "Hydro Pack", Rarity = "Common", Source = "Shop", Cash = 5000, Set = "A" }, -- было Backpack_Rookie
	{ Id = "Hydro_Pro", Slot = "Back", Name = "Trail Hydro Pro", Rarity = "Uncommon", Source = "Shop", Cash = 12000, Level = 10, Case = "Gear", Set = "A" }, -- было Backpack_Glacier
	{ Id = "Pack_Turbo", Slot = "Back", Name = "Turbo Fan", Rarity = "Rare", Source = "Level", Level = 30, Set = "Fantasy" }, -- было Backpack_Thunder
	{ Id = "Wings_Angel", Slot = "Back", Name = "Angel Wings", Rarity = "Epic", Source = "Level", Level = 50, Set = "Fantasy" }, -- было Backpack_Phoenix
	{ Id = "Pack_Rocket", Slot = "Back", Name = "Rocket Pack", Rarity = "Rare", Source = "Level", Level = 28, Set = "Fantasy" }, -- было Backpack_Rocket
	{ Id = "Wings_Dragon", Slot = "Back", Name = "Dragon Wings", Rarity = "Epic", Source = "Case", Case = "Gear", Set = "Fantasy" }, -- было Wings_Ice
	{ Id = "Jetpack_Twin", Slot = "Back", Name = "Twin Turbine", Rarity = "Legendary", Source = "Case", Case = "Gear", Set = "Fantasy" }, -- было Jetpack
	-- ── Hands (Gloves: Folder Left/Right) ──
	{ Id = "Gloves_Trail", Slot = "Hands", Name = "Trail Gloves", Rarity = "Common", Source = "Level", Level = 12, Set = "A" }, -- было Mitts_Rookie
	{ Id = "Gloves_Neon", Slot = "Hands", Name = "Neon Gloves", Rarity = "Uncommon", Source = "Case", Case = "Gear", Set = "Fantasy" }, -- было Mitts_Sunset
	{ Id = "Gloves_Claw", Slot = "Hands", Name = "Dragon Claws", Rarity = "Legendary", Source = "Case", Case = "Gear", Set = "Fantasy" }, -- было Mitts_Comet
	{ Id = "Gloves_Volthorn", Slot = "Hands", Name = "Volthorn Gloves", Rarity = "Rare", Source = "Shop", Cash = 25000, Level = 15, Case = "Gear", Set = "A" }, -- новая 14.11 (VOLTHORN)
	-- ── Neck ──
	{ Id = "Bandana_Red", Slot = "Neck", Name = "Red Bandana", Rarity = "Common", Source = "Level", Level = 10, Set = "A" }, -- было Buff_Pine
	{ Id = "Brace_Pro", Slot = "Neck", Name = "Pro Neck Brace", Rarity = "Uncommon", Source = "Case", Case = "Gear", Set = "A" }, -- было Buff_Glacier
	{ Id = "Brace_Gold", Slot = "Neck", Name = "VIP Gold Brace", Rarity = "Rare", Source = "VIP", Set = "A" }, -- было Scarf_Aurora; VIP-вещь (VIP-велосипед Golden Aurora)
	{ Id = "Bandana_Checker", Slot = "Neck", Name = "Checker Bandana", Rarity = "Common", Source = "Shop", Cash = 3000, Set = "A" }, -- было Scarf_Candy
	{ Id = "Bandana_Flame", Slot = "Neck", Name = "Flame Bandana", Rarity = "Uncommon", Source = "Level", Level = 16, Set = "Fantasy" }, -- было Scarf_Hero
	{ Id = "Brace_Mecha", Slot = "Neck", Name = "Mecha Collar", Rarity = "Epic", Source = "Case", Case = "Gear", Set = "Fantasy" }, -- было Cape_Royal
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
	BeaniePom = "Helmet_TrailRookie", HelmetClassic = "Helmet_BMXClassic", HelmetPro = "Helmet_DHRedline", HelmetFlame = "Helmet_DHInferno",
	CrownIce = "Helmet_DHGalaxy", HelmetGold = "Helmet_DHInferno", HelmetStriped = "Helmet_Enduro",
	GogglesBasic = "Goggles_MXClear", GogglesMirror = "Buff_Camo", GogglesNeon = "Goggles_Iridium", MaskSkull = "Mask_Skull",
	BackpackBasic = "Hydro_Basic", BackpackPro = "Pack_Turbo", BackpackRocket = "Wings_Angel", WingsIce = "Wings_Angel",
	GlovesBasic = "Gloves_Trail", MittensRed = "Gloves_Neon", GlovesNeon = "Gloves_Claw",
	ScarfRed = "Bandana_Red", GaiterBlack = "Brace_Pro", ChainGold = "Brace_Gold",
	BindClassic = "Binding_Classic", BindPro = "Binding_Pro", BindNeon = "Binding_Neon",
	-- coder-gear 14.11: зимняя экипировка Snowboard → вело-экипировка той же позиции каталога (редкость/цена те же)
	Helmet_Rookie = "Helmet_TrailRookie", Helmet_Pine = "Helmet_BMXClassic", Helmet_Glacier = "Helmet_Enduro", Helmet_Thunder = "Helmet_DHRedline",
	Helmet_Phoenix = "Helmet_DHInferno", Helmet_Comet = "Helmet_DHGalaxy", Beanie_Bunny = "Helmet_Mohawk", Beanie_Cat = "Helmet_NeonPulse",
	Helmet_Shark = "Helmet_Viking", Helmet_Horns = "Helmet_Dragon", Crown_Frost = "Helmet_Astro", Halo_Gold = "Helmet_Crown",
	Goggles_Rookie = "Goggles_MXClear", Goggles_Pine = "Goggles_MXAmber", Goggles_Sunset = "Buff_Camo", Goggles_Aurora = "Goggles_Iridium",
	Goggles_Phoenix = "Mask_Skull", Goggles_Comet = "Goggles_Plasma", Mask_Fox = "Mask_Oni", Visor_Cyber = "Visor_Holo",
	Buff_Pine = "Bandana_Red", Buff_Glacier = "Brace_Pro", Scarf_Aurora = "Brace_Gold", Scarf_Candy = "Bandana_Checker",
	Scarf_Hero = "Bandana_Flame", Cape_Royal = "Brace_Mecha", Backpack_Rookie = "Hydro_Basic", Backpack_Glacier = "Hydro_Pro",
	Backpack_Thunder = "Pack_Turbo", Backpack_Phoenix = "Wings_Angel", Backpack_Rocket = "Pack_Rocket", Wings_Ice = "Wings_Dragon",
	Jetpack = "Jetpack_Twin", Mitts_Rookie = "Gloves_Trail", Mitts_Sunset = "Gloves_Neon", Mitts_Comet = "Gloves_Claw",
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
