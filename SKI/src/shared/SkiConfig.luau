--!strict
-- SkiConfig (coder-systems, SKI каркас 15.11): 31 пара лыж (статы/цены/редкость/Source/Level/Order 1:1 с BoardConfig Snowboard).
-- Id/Name — ВРЕМЕННЫЕ плейсхолдеры Ski01..Ski31 (номер = Order); имена даст 3d + Daniil. RobuxId = 0 (товары не созданы).
-- Старое (Snowboard): 8 досок, Id зафиксированы lead (contracts.md) — одинаковые в Blender, UI и коде.
-- Статы (читает coder-ride, рисует ui):
--   MaxSpeed  — потолок скорости доски, studs/s (ускорители могут поднять выше до RunConfig.AbsoluteMaxSpeed).
--   Stability — множитель (1 = стартовая): × ширина зелёной зоны баланса и × самовозврат (RideConfig.GreenHalf, coder-ride).
--   Grip      — множитель (1 = стартовая): × боковое сцепление в поворотах и на льду (Ice).
--   UI рисует полоски: (стат − 1) / (макс − 1) по списку, либо SkiConfig.StatBar(id, stat) → 0..1.
--   Price     — Cash; 0 у стартовой. RobuxOnly = купить за Cash нельзя (Source: "VIP" — даёт VIP-пропуск,
--               "Pass" — свой game pass EconomyConfig.Robux.Passes.ExclusiveBoard).
-- Цены — Экономика v2 (11.11, docs/economy.md): заезд ≈ 3000 Cash, ~1500 Cash/мин; Epic ≈ 1–1.5 ч, Legendary ≈ 5–7 ч, Dragon ≈ 20–25 ч.

export type Rarity = "Common" | "Uncommon" | "Rare" | "Epic" | "Legendary" | "Mythic" | "Secret" -- v4: Mythic; v5: Secret (выше Mythic, Daniil 11.11)
export type Board = {
	Id: string,
	Name: string, -- английское имя для UI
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
	Placeholder: boolean?, -- модели от 3d ещё нет (BoardService рисует заглушку); сейчас только у Weekly-досок
}

local SkiConfig = {}

SkiConfig.Default = "Ski01" -- стартовая, всегда во владении, не хранится в OwnedBoards

SkiConfig.List = {
	{ Id = "Ski01", Name = "First Tracks", Rarity = "Common", MaxSpeed = 90, Stability = 1.0, Grip = 1.0, Price = 0, RobuxOnly = false, Order = 1 },
	{ Id = "Ski02", Name = "Mango Pop", Rarity = "Common", MaxSpeed = 94, Stability = 1.04, Grip = 1.06, Price = 3000, RobuxOnly = false, Order = 2 }, -- ~1 заезд (первая покупка)
	{ Id = "Ski03", Name = "Rime Runner", Rarity = "Uncommon", MaxSpeed = 98, Stability = 1.08, Grip = 1.3, Price = 8000, RobuxOnly = false, Order = 3 }, -- лёд: высокий Grip
	{ Id = "Ski05", Name = "Arcade 8-Bit", Rarity = "Uncommon", MaxSpeed = 104, Stability = 1.06, Grip = 1.12, Price = 16000, RobuxOnly = false, Order = 5 },
	{ Id = "Ski07", Name = "Koi Current", Rarity = "Rare", MaxSpeed = 112, Stability = 1.12, Grip = 1.18, Price = 30000, RobuxOnly = false, Order = 7 },
	{ Id = "Ski11", Name = "Royal Velvet", Rarity = "Legendary", MaxSpeed = 130, Stability = 1.38, Grip = 1.40, Price = 0, RobuxOnly = true, Source = "VIP", Order = 11 }, -- VIP-доска; offers_onboarding (Daniil 11.11): Rare → Legendary, статы уровня Comet/Hover (≤ Dragon 138/1.40/1.50)
	{ Id = "Ski12", Name = "Hologram", Rarity = "Epic", MaxSpeed = 120, Stability = 1.2, Grip = 1.3, Price = 150000, RobuxOnly = false, Order = 12 },
	{ Id = "Ski15", Name = "Afterburner", Rarity = "Legendary", MaxSpeed = 130, Stability = 1.35, Grip = 1.45, Price = 0, RobuxOnly = true, Source = "Robux", RobuxId = 0, PriceR = 359, Order = 15 }, -- v5: developer product 449 R$ (заполнит Daniil); старый пропуск ExclusiveBoard — только у прежних владельцев
	-- v4 (3d v3, фантазийные формы): статы — предложение 3d, цены по прогрессии v1, Level — минимум для покупки
	{ Id = "Ski04", Name = "Comic Blast", Rarity = "Uncommon", MaxSpeed = 100, Stability = 1.10, Grip = 1.10, Price = 12000, RobuxOnly = false, Order = 4, Level = 5 },
	{ Id = "Ski06", Name = "Drip Tag", Rarity = "Uncommon", MaxSpeed = 102, Stability = 1.06, Grip = 1.14, Price = 22000, RobuxOnly = false, Order = 6, Level = 8 },
	{ Id = "Ski08", Name = "Carbon Volt", Rarity = "Rare", MaxSpeed = 108, Stability = 1.12, Grip = 1.22, Price = 40000, RobuxOnly = false, Order = 8, Level = 12 },
	{ Id = "Ski09", Name = "Chrome Flame", Rarity = "Rare", MaxSpeed = 116, Stability = 1.05, Grip = 1.10, Price = 50000, RobuxOnly = false, Order = 9, Level = 15 },
	{ Id = "Ski10", Name = "Toxic Ooze", Rarity = "Rare", MaxSpeed = 110, Stability = 1.18, Grip = 1.24, Price = 65000, RobuxOnly = false, Order = 10, Level = 18 },
	{ Id = "Ski13", Name = "Kintsugi", Rarity = "Epic", MaxSpeed = 118, Stability = 1.15, Grip = 1.45, Price = 200000, RobuxOnly = false, Order = 13, Level = 25 },
	{ Id = "Ski14", Name = "Circuit Pulse", Rarity = "Epic", MaxSpeed = 122, Stability = 1.18, Grip = 1.28, Price = 260000, RobuxOnly = false, Order = 14, Level = 30 },
	{ Id = "Ski16", Name = "Twin Sabers", Rarity = "Legendary", MaxSpeed = 128, Stability = 1.40, Grip = 1.30, Price = 700000, RobuxOnly = false, Order = 16, Level = 40 },
	{ Id = "Ski17", Name = "Quartz Spire", Rarity = "Legendary", MaxSpeed = 132, Stability = 1.25, Grip = 1.35, Price = 900000, RobuxOnly = false, Order = 17, Level = 45 },
	{ Id = "Ski18", Name = "Wyrmbone", Rarity = "Mythic", MaxSpeed = 138, Stability = 1.40, Grip = 1.50, Price = 2000000, RobuxOnly = false, Order = 18, Level = 60 },
	-- v5 (монетизация, Daniil 11.11): доски напрямую за Robux — developer product, разовая выдача навсегда.
	-- Статы НЕ выше лучших Cash-досок (Dragon 138/1.40/1.50) — не pay-to-win. RobuxId = 0 — заполнит Daniil.
	{ Id = "Ski19", Name = "Turbo Livery", Rarity = "Epic", MaxSpeed = 121, Stability = 1.18, Grip = 1.32, Price = 0, RobuxOnly = true, Source = "Robux", RobuxId = 0, PriceR = 159, Order = 19 },
	{ Id = "Ski20", Name = "Ski 20", Rarity = "Mythic", MaxSpeed = 136, Stability = 1.38, Grip = 1.45, Price = 0, RobuxOnly = true, Source = "Robux", RobuxId = 0, PriceR = 649, Order = 20 },
	{ Id = "Ski21", Name = "Ski 21", Rarity = "Mythic", MaxSpeed = 138, Stability = 1.40, Grip = 1.50, Price = 0, RobuxOnly = true, Source = "Robux", RobuxId = 0, PriceR = 1199, Order = 21 },
	-- v5 Secret Case (CaseConfig «Secret»): 2 Legendary, 2 Mythic, 1 Secret. Id/модели — каталог 3d v4 (docs/reports/3d_boards_v4.md).
	-- Статы по предложению 3d, но каждый стат ограничен Dragon (138/1.40/1.50) — не pay-to-win.
	{ Id = "Ski22", Name = "Ski 22", Rarity = "Legendary", MaxSpeed = 132, Stability = 1.38, Grip = 1.40, Price = 0, RobuxOnly = true, Source = "Case", Order = 22 },
	{ Id = "Ski23", Name = "Ski 23", Rarity = "Legendary", MaxSpeed = 134, Stability = 1.40, Grip = 1.30, Price = 0, RobuxOnly = true, Source = "Case", Order = 23 },
	{ Id = "Ski24", Name = "Ski 24", Rarity = "Mythic", MaxSpeed = 138, Stability = 1.40, Grip = 1.45, Price = 0, RobuxOnly = true, Source = "Case", Order = 24 },
	{ Id = "Ski25", Name = "Ski 25", Rarity = "Mythic", MaxSpeed = 138, Stability = 1.30, Grip = 1.50, Price = 0, RobuxOnly = true, Source = "Case", Order = 25 },
	{ Id = "Ski26", Name = "Ski 26", Rarity = "Secret", MaxSpeed = 138, Stability = 1.40, Grip = 1.50, Price = 0, RobuxOnly = true, Source = "Case", Order = 26 },
	-- v5 Витрина недели (WeeklyConfig, Source = "Weekly"): только там. Модели — 3d weekly (docs/reports/3d_boards_weekly.md).
	{ Id = "Ski27", Name = "Ski 27", Rarity = "Epic", MaxSpeed = 120, Stability = 1.22, Grip = 1.30, Price = 0, RobuxOnly = true, Source = "Weekly", Order = 27 },
	{ Id = "Ski28", Name = "Ski 28", Rarity = "Epic", MaxSpeed = 119, Stability = 1.20, Grip = 1.34, Price = 0, RobuxOnly = true, Source = "Weekly", Order = 28 },
	{ Id = "Ski29", Name = "Ski 29", Rarity = "Legendary", MaxSpeed = 129, Stability = 1.30, Grip = 1.40, Price = 0, RobuxOnly = true, Source = "Weekly", Order = 29 },
	-- Награда сообщества (Source = "Group"): вступить в группу + лайк игре. Модель — 3d community (docs/reports/3d_board_community.md).
	{ Id = "Ski30", Name = "Ski 30", Rarity = "Rare", MaxSpeed = 110, Stability = 1.12, Grip = 1.20, Price = 0, RobuxOnly = true, Source = "Group", Order = 30 },
	-- Награда 7-го дня ежедневных наград (Source = "Daily"). Модель — 3d dailylegend (docs/reports/3d_board_dailylegend.md). Статы уровня Hover (≤ Dragon).
	{ Id = "Ski31", Name = "Ski 31", Rarity = "Legendary", MaxSpeed = 128, Stability = 1.40, Grip = 1.30, Price = 0, RobuxOnly = true, Source = "Daily", Order = 31 },
} :: { Board }

table.sort(SkiConfig.List, function(a, b)
	return a.Order < b.Order
end) -- магазин читает List по порядку

SkiConfig.ById = {} :: { [string]: Board }
for _, b in SkiConfig.List do
	SkiConfig.ById[b.Id] = b
end

-- 0..1 для полоски стата в магазине (от минимума к максимуму по всем доскам)
function SkiConfig.StatBar(id: string, stat: "MaxSpeed" | "Stability" | "Grip"): number
	local lo, hi = math.huge, -math.huge
	for _, b in SkiConfig.List do
		local v = (b :: any)[stat] :: number
		lo, hi = math.min(lo, v), math.max(hi, v)
	end
	local v = (SkiConfig.Get(id) :: any)[stat] :: number
	return 0.15 + 0.85 * (v - lo) / math.max(hi - lo, 1e-6)
end

SkiConfig.Boards = SkiConfig.ById -- формат, который читает Ride (coder-ride: cfg.Boards[id])

function SkiConfig.Get(id: string?): Board
	return (id and SkiConfig.ById[id]) or SkiConfig.ById[SkiConfig.Default]
end

return table.freeze(SkiConfig)
