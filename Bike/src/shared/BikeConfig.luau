--!strict
-- BikeConfig (coder-systems v1 Bike, 13.11): 40 велосипедов = docs/bikes_catalog.md 1:1 (Id/Name/тип/редкость/статы/цена/уровень/слот).
-- Id одинаковые в Blender (assets/models/bikes/<Id>), Assets.Bikes.<Id>, UI и коде. Профили новые — миграции старых Id досок нет.
-- Статы (читает coder-ride, рисует ui):
--   MaxSpeed  — потолок скорости доски, studs/s (ускорители могут поднять выше до RunConfig.AbsoluteMaxSpeed).
--   Stability — множитель (1 = стартовая): × ширина зелёной зоны баланса и × самовозврат (RideConfig.GreenHalf, coder-ride).
--   Grip      — множитель (1 = стартовая): × боковое сцепление в поворотах и на льду (Ice).
--   UI рисует полоски: (стат − 1) / (макс − 1) по списку, либо BikeConfig.StatBar(id, stat) → 0..1.
--   Price     — Cash; 0 у стартовой. RobuxOnly = купить за Cash нельзя (Source: "VIP" — даёт VIP-пропуск,
--               "Pass" — свой game pass EconomyConfig.Robux.Passes.ExclusiveBike).
-- Цены — Экономика v2 (11.11, docs/economy.md): заезд ≈ 3000 Cash, ~1500 Cash/мин; Epic ≈ 1–1.5 ч, Legendary ≈ 5–7 ч, Dragon ≈ 20–25 ч.

export type Rarity = "Common" | "Uncommon" | "Rare" | "Epic" | "Legendary" | "Mythic" | "Secret" -- v4: Mythic; v5: Secret (выше Mythic, Daniil 11.11)
export type Bike = {
	Id: string,
	Name: string, -- английское имя для UI
	Type: string?, -- "BMX" | "MTB" (каталог; BMX вертлявее, MTB устойчивее — GDD §4.1)
	Rarity: Rarity,
	MaxSpeed: number,
	Stability: number,
	Grip: number,
	Price: number,
	RobuxOnly: boolean,
	Source: string?, -- RobuxOnly: "VIP" | "Robux" (developer product RobuxId) | "Case" (CaseConfig, Secret Case) | "Weekly" (WeeklyConfig) | "Group" (награда: вступить в группу + лайк) | "Daily" (награда 7-го дня DAILY)
	Order: number, -- порядок в магазине
	Level: number?, -- v4: минимальный уровень для покупки за Cash (нет = 1)
	RobuxId: number?, -- v5: developer product (Source = "Robux"), 0 = не создан — заполнит Daniil
	PriceR: number?, -- v5: цена в Robux (Source = "Robux")
	Placeholder: boolean?, -- модели от 3d ещё нет (BikeService рисует заглушку); сейчас только у Weekly-досок
}

local BikeConfig = {}

BikeConfig.Default = "Rookie" -- стартовая, всегда во владении, не хранится в OwnedBikes

BikeConfig.List = {
	-- Cash-лестница (каталог #1–25)
	{ Id = "Rookie", Name = "Rookie", Type = "BMX", Rarity = "Common", MaxSpeed = 90, Stability = 1.00, Grip = 1.00, Price = 0, RobuxOnly = false, Order = 1 },
	{ Id = "Dusty", Name = "Dusty", Type = "MTB", Rarity = "Common", MaxSpeed = 93, Stability = 1.03, Grip = 1.05, Price = 3000, RobuxOnly = false, Order = 2 },
	{ Id = "Parkline", Name = "Parkline", Type = "BMX", Rarity = "Common", MaxSpeed = 95, Stability = 1.04, Grip = 1.04, Price = 5000, RobuxOnly = false, Order = 3, Level = 2 },
	{ Id = "Mossback", Name = "Mossback", Type = "MTB", Rarity = "Common", MaxSpeed = 96, Stability = 1.06, Grip = 1.08, Price = 8000, RobuxOnly = false, Order = 4, Level = 3 },
	{ Id = "Sandstorm", Name = "Sandstorm", Type = "MTB", Rarity = "Uncommon", MaxSpeed = 98, Stability = 1.12, Grip = 1.20, Price = 12000, RobuxOnly = false, Order = 5, Level = 5 },
	{ Id = "Frostbite", Name = "Frostbite", Type = "MTB", Rarity = "Uncommon", MaxSpeed = 100, Stability = 1.08, Grip = 1.28, Price = 16000, RobuxOnly = false, Order = 6, Level = 6 },
	{ Id = "Asphalt", Name = "Asphalt", Type = "BMX", Rarity = "Uncommon", MaxSpeed = 102, Stability = 1.06, Grip = 1.12, Price = 20000, RobuxOnly = false, Order = 7, Level = 8 },
	{ Id = "Switchback", Name = "Switchback", Type = "MTB", Rarity = "Uncommon", MaxSpeed = 104, Stability = 1.10, Grip = 1.14, Price = 26000, RobuxOnly = false, Order = 8, Level = 10 },
	{ Id = "Oilslick", Name = "Oilslick", Type = "BMX", Rarity = "Uncommon", MaxSpeed = 105, Stability = 1.07, Grip = 1.16, Price = 32000, RobuxOnly = false, Order = 9, Level = 11 },
	{ Id = "Gravity", Name = "Gravity", Type = "MTB", Rarity = "Rare", MaxSpeed = 112, Stability = 1.15, Grip = 1.18, Price = 40000, RobuxOnly = false, Order = 10, Level = 12 },
	{ Id = "StealthCarbon", Name = "Stealth Carbon", Type = "MTB", Rarity = "Rare", MaxSpeed = 110, Stability = 1.12, Grip = 1.22, Price = 50000, RobuxOnly = false, Order = 11, Level = 14 },
	{ Id = "GateRush", Name = "Gate Rush", Type = "BMX", Rarity = "Rare", MaxSpeed = 114, Stability = 1.08, Grip = 1.15, Price = 60000, RobuxOnly = false, Order = 12, Level = 16 },
	{ Id = "Thunderbolt", Name = "Thunderbolt", Type = "MTB", Rarity = "Rare", MaxSpeed = 112, Stability = 1.14, Grip = 1.20, Price = 70000, RobuxOnly = false, Order = 13, Level = 18 },
	{ Id = "ChromeClassic", Name = "Chrome Classic", Type = "BMX", Rarity = "Rare", MaxSpeed = 108, Stability = 1.18, Grip = 1.24, Price = 80000, RobuxOnly = false, Order = 14, Level = 20 },
	{ Id = "RallyRed", Name = "Rally Red", Type = "MTB", Rarity = "Rare", MaxSpeed = 116, Stability = 1.12, Grip = 1.18, Price = 95000, RobuxOnly = false, Order = 15, Level = 22 },
	{ Id = "NeonRush", Name = "Neon Rush", Type = "BMX", Rarity = "Epic", MaxSpeed = 118, Stability = 1.18, Grip = 1.30, Price = 150000, RobuxOnly = false, Order = 16, Level = 25 },
	{ Id = "Mudzilla", Name = "Mudzilla", Type = "MTB", Rarity = "Epic", MaxSpeed = 117, Stability = 1.24, Grip = 1.36, Price = 200000, RobuxOnly = false, Order = 17, Level = 28 },
	{ Id = "Gummy", Name = "Gummy", Type = "BMX", Rarity = "Epic", MaxSpeed = 119, Stability = 1.20, Grip = 1.32, Price = 230000, RobuxOnly = false, Order = 18, Level = 30 },
	{ Id = "SharkBite", Name = "Shark Bite", Type = "MTB", Rarity = "Epic", MaxSpeed = 121, Stability = 1.18, Grip = 1.30, Price = 260000, RobuxOnly = false, Order = 19, Level = 32 },
	{ Id = "GraffitiKing", Name = "Graffiti King", Type = "BMX", Rarity = "Epic", MaxSpeed = 122, Stability = 1.20, Grip = 1.28, Price = 320000, RobuxOnly = false, Order = 20, Level = 35 },
	{ Id = "Hoverbike", Name = "Hoverbike", Type = "BMX", Rarity = "Legendary", MaxSpeed = 128, Stability = 1.40, Grip = 1.30, Price = 700000, RobuxOnly = false, Order = 21, Level = 40 },
	{ Id = "SkyGlider", Name = "Sky Glider", Type = "MTB", Rarity = "Legendary", MaxSpeed = 130, Stability = 1.36, Grip = 1.34, Price = 800000, RobuxOnly = false, Order = 22, Level = 42 },
	{ Id = "LavaCore", Name = "Lava Core", Type = "MTB", Rarity = "Legendary", MaxSpeed = 132, Stability = 1.25, Grip = 1.38, Price = 900000, RobuxOnly = false, Order = 23, Level = 45 },
	{ Id = "FrostCrystal", Name = "Frost Crystal", Type = "MTB", Rarity = "Mythic", MaxSpeed = 136, Stability = 1.38, Grip = 1.46, Price = 1500000, RobuxOnly = false, Order = 24, Level = 55 },
	{ Id = "Dragon", Name = "Dragon", Type = "MTB", Rarity = "Mythic", MaxSpeed = 138, Stability = 1.40, Grip = 1.50, Price = 2000000, RobuxOnly = false, Order = 25, Level = 60 },
	-- Особые слоты (каталог #26–40): VIP · Robux (developer product, RobuxId = 0 → создаёт Daniil) · Secret Case · Weekly · Group · Daily
	{ Id = "GoldenAurora", Name = "Golden Aurora", Type = "MTB", Rarity = "Legendary", MaxSpeed = 130, Stability = 1.38, Grip = 1.40, Price = 0, RobuxOnly = true, Source = "VIP", Order = 26 },
	{ Id = "NeonViper", Name = "Neon Viper", Type = "BMX", Rarity = "Epic", MaxSpeed = 121, Stability = 1.18, Grip = 1.32, Price = 0, RobuxOnly = true, Source = "Robux", RobuxId = 0, PriceR = 199, Order = 27 },
	{ Id = "RocketRider", Name = "Rocket Rider", Type = "BMX", Rarity = "Legendary", MaxSpeed = 130, Stability = 1.35, Grip = 1.45, Price = 0, RobuxOnly = true, Source = "Robux", RobuxId = 0, PriceR = 449, Order = 28 },
	{ Id = "Phantom", Name = "Phantom", Type = "MTB", Rarity = "Mythic", MaxSpeed = 136, Stability = 1.38, Grip = 1.45, Price = 0, RobuxOnly = true, Source = "Robux", RobuxId = 0, PriceR = 799, Order = 29 },
	{ Id = "Celestial", Name = "Celestial", Type = "MTB", Rarity = "Mythic", MaxSpeed = 138, Stability = 1.40, Grip = 1.50, Price = 0, RobuxOnly = true, Source = "Robux", RobuxId = 0, PriceR = 1499, Order = 30 },
	{ Id = "MechaCore", Name = "Mecha Core", Type = "MTB", Rarity = "Legendary", MaxSpeed = 134, Stability = 1.40, Grip = 1.30, Price = 0, RobuxOnly = true, Source = "Case", Order = 31 },
	{ Id = "VikingLongride", Name = "Viking Longride", Type = "BMX", Rarity = "Legendary", MaxSpeed = 132, Stability = 1.38, Grip = 1.40, Price = 0, RobuxOnly = true, Source = "Case", Order = 32 },
	{ Id = "BoneRider", Name = "Bone Rider", Type = "MTB", Rarity = "Mythic", MaxSpeed = 138, Stability = 1.30, Grip = 1.50, Price = 0, RobuxOnly = true, Source = "Case", Order = 33 },
	{ Id = "StormBringer", Name = "Storm Bringer", Type = "MTB", Rarity = "Mythic", MaxSpeed = 138, Stability = 1.40, Grip = 1.45, Price = 0, RobuxOnly = true, Source = "Case", Order = 34 },
	{ Id = "PrismSeraph", Name = "Prism Seraph", Type = "BMX", Rarity = "Secret", MaxSpeed = 138, Stability = 1.40, Grip = 1.50, Price = 0, RobuxOnly = true, Source = "Case", Order = 35 },
	{ Id = "PolarLight", Name = "Polar Light", Type = "MTB", Rarity = "Epic", MaxSpeed = 120, Stability = 1.22, Grip = 1.30, Price = 0, RobuxOnly = true, Source = "Weekly", Order = 36 },
	{ Id = "RetroWave", Name = "Retro Wave", Type = "BMX", Rarity = "Epic", MaxSpeed = 119, Stability = 1.20, Grip = 1.34, Price = 0, RobuxOnly = true, Source = "Weekly", Order = 37 },
	{ Id = "TigerClaw", Name = "Tiger Claw", Type = "MTB", Rarity = "Legendary", MaxSpeed = 129, Stability = 1.30, Grip = 1.40, Price = 0, RobuxOnly = true, Source = "Weekly", Order = 38 },
	{ Id = "CrewRider", Name = "Crew Rider", Type = "BMX", Rarity = "Rare", MaxSpeed = 110, Stability = 1.12, Grip = 1.20, Price = 0, RobuxOnly = true, Source = "Group", Order = 39 },
	{ Id = "GoldenWeek", Name = "Golden Week", Type = "BMX", Rarity = "Legendary", MaxSpeed = 128, Stability = 1.40, Grip = 1.30, Price = 0, RobuxOnly = true, Source = "Daily", Order = 40 },
} :: { Bike }

table.sort(BikeConfig.List, function(a, b)
	return a.Order < b.Order
end) -- магазин читает List по порядку

BikeConfig.ById = {} :: { [string]: Bike }
for _, b in BikeConfig.List do
	BikeConfig.ById[b.Id] = b
end

-- 0..1 для полоски стата в магазине (от минимума к максимуму по всем доскам)
function BikeConfig.StatBar(id: string, stat: "MaxSpeed" | "Stability" | "Grip"): number
	local lo, hi = math.huge, -math.huge
	for _, b in BikeConfig.List do
		local v = (b :: any)[stat] :: number
		lo, hi = math.min(lo, v), math.max(hi, v)
	end
	local v = (BikeConfig.Get(id) :: any)[stat] :: number
	return 0.15 + 0.85 * (v - lo) / math.max(hi - lo, 1e-6)
end

BikeConfig.Bikes = BikeConfig.ById -- формат, который читает Ride (coder-ride: cfg.Bikes[id])

function BikeConfig.Get(id: string?): Bike
	return (id and BikeConfig.ById[id]) or BikeConfig.ById[BikeConfig.Default]
end

return table.freeze(BikeConfig)
