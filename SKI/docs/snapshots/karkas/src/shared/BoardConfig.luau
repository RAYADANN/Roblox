--!strict
-- BoardConfig (coder-systems): 8 досок, Id зафиксированы lead (contracts.md) — одинаковые в Blender, UI и коде.
-- Статы (читает coder-ride, рисует ui):
--   MaxSpeed  — потолок скорости доски, studs/s (ускорители могут поднять выше до RunConfig.AbsoluteMaxSpeed).
--   Stability — множитель (1 = стартовая): × ширина зелёной зоны баланса и × самовозврат (RideConfig.GreenHalf, coder-ride).
--   Grip      — множитель (1 = стартовая): × боковое сцепление в поворотах и на льду (Ice).
--   UI рисует полоски: (стат − 1) / (макс − 1) по списку, либо BoardConfig.StatBar(id, stat) → 0..1.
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

local BoardConfig = {}

BoardConfig.Default = "Rookie" -- стартовая, всегда во владении, не хранится в OwnedBoards

BoardConfig.List = {
	{ Id = "Rookie", Name = "Rookie", Rarity = "Common", MaxSpeed = 90, Stability = 1.0, Grip = 1.0, Price = 0, RobuxOnly = false, Order = 1 },
	{ Id = "Pine", Name = "Pine", Rarity = "Common", MaxSpeed = 94, Stability = 1.04, Grip = 1.06, Price = 3000, RobuxOnly = false, Order = 2 }, -- ~1 заезд (первая покупка)
	{ Id = "Glacier", Name = "Glacier", Rarity = "Uncommon", MaxSpeed = 98, Stability = 1.08, Grip = 1.3, Price = 8000, RobuxOnly = false, Order = 3 }, -- лёд: высокий Grip
	{ Id = "Sunset", Name = "Sunset", Rarity = "Uncommon", MaxSpeed = 104, Stability = 1.06, Grip = 1.12, Price = 16000, RobuxOnly = false, Order = 5 },
	{ Id = "Thunder", Name = "Thunder", Rarity = "Rare", MaxSpeed = 112, Stability = 1.12, Grip = 1.18, Price = 30000, RobuxOnly = false, Order = 7 },
	{ Id = "Aurora", Name = "Aurora", Rarity = "Legendary", MaxSpeed = 130, Stability = 1.38, Grip = 1.40, Price = 0, RobuxOnly = true, Source = "VIP", Order = 11 }, -- VIP-доска; offers_onboarding (Daniil 11.11): Rare → Legendary, статы уровня Comet/Hover (≤ Dragon 138/1.40/1.50)
	{ Id = "Phoenix", Name = "Phoenix", Rarity = "Epic", MaxSpeed = 120, Stability = 1.2, Grip = 1.3, Price = 150000, RobuxOnly = false, Order = 12 },
	{ Id = "Comet", Name = "Comet", Rarity = "Legendary", MaxSpeed = 130, Stability = 1.35, Grip = 1.45, Price = 0, RobuxOnly = true, Source = "Robux", RobuxId = 3731392662, PriceR = 359, Order = 15 }, -- v5: developer product 449 R$ (заполнит Daniil); старый пропуск ExclusiveBoard — только у прежних владельцев
	-- v4 (3d v3, фантазийные формы): статы — предложение 3d, цены по прогрессии v1, Level — минимум для покупки
	{ Id = "Cloud", Name = "Cloud Nine", Rarity = "Uncommon", MaxSpeed = 100, Stability = 1.10, Grip = 1.10, Price = 12000, RobuxOnly = false, Order = 4, Level = 5 },
	{ Id = "Guitar", Name = "Rockstar", Rarity = "Uncommon", MaxSpeed = 102, Stability = 1.06, Grip = 1.14, Price = 22000, RobuxOnly = false, Order = 6, Level = 8 },
	{ Id = "Shark", Name = "Shark Bite", Rarity = "Rare", MaxSpeed = 108, Stability = 1.12, Grip = 1.22, Price = 40000, RobuxOnly = false, Order = 8, Level = 12 },
	{ Id = "Rocket", Name = "Rocket", Rarity = "Rare", MaxSpeed = 116, Stability = 1.05, Grip = 1.10, Price = 50000, RobuxOnly = false, Order = 9, Level = 15 },
	{ Id = "Crystal", Name = "Amethyst", Rarity = "Rare", MaxSpeed = 110, Stability = 1.18, Grip = 1.24, Price = 65000, RobuxOnly = false, Order = 10, Level = 18 },
	{ Id = "IceBlade", Name = "Ice Blade", Rarity = "Epic", MaxSpeed = 118, Stability = 1.15, Grip = 1.45, Price = 200000, RobuxOnly = false, Order = 13, Level = 25 },
	{ Id = "Katana", Name = "Katana", Rarity = "Epic", MaxSpeed = 122, Stability = 1.18, Grip = 1.28, Price = 260000, RobuxOnly = false, Order = 14, Level = 30 },
	{ Id = "Hover", Name = "Hoverboard", Rarity = "Legendary", MaxSpeed = 128, Stability = 1.40, Grip = 1.30, Price = 700000, RobuxOnly = false, Order = 16, Level = 40 },
	{ Id = "LavaWing", Name = "Lava Wing", Rarity = "Legendary", MaxSpeed = 132, Stability = 1.25, Grip = 1.35, Price = 900000, RobuxOnly = false, Order = 17, Level = 45 },
	{ Id = "Dragon", Name = "Dragon", Rarity = "Mythic", MaxSpeed = 138, Stability = 1.40, Grip = 1.50, Price = 2000000, RobuxOnly = false, Order = 18, Level = 60 },
	-- v5 (монетизация, Daniil 11.11): доски напрямую за Robux — developer product, разовая выдача навсегда.
	-- Статы НЕ выше лучших Cash-досок (Dragon 138/1.40/1.50) — не pay-to-win. RobuxId = 0 — заполнит Daniil.
	{ Id = "NeonViper", Name = "Neon Viper", Rarity = "Epic", MaxSpeed = 121, Stability = 1.18, Grip = 1.32, Price = 0, RobuxOnly = true, Source = "Robux", RobuxId = 3731392672, PriceR = 159, Order = 19 },
	{ Id = "Phantom", Name = "Phantom", Rarity = "Mythic", MaxSpeed = 136, Stability = 1.38, Grip = 1.45, Price = 0, RobuxOnly = true, Source = "Robux", RobuxId = 3731392679, PriceR = 649, Order = 20 },
	{ Id = "Celestial", Name = "Celestial", Rarity = "Mythic", MaxSpeed = 138, Stability = 1.40, Grip = 1.50, Price = 0, RobuxOnly = true, Source = "Robux", RobuxId = 3731392692, PriceR = 1199, Order = 21 },
	-- v5 Secret Case (CaseConfig «Secret»): 2 Legendary, 2 Mythic, 1 Secret. Id/модели — каталог 3d v4 (docs/reports/3d_boards_v4.md).
	-- Статы по предложению 3d, но каждый стат ограничен Dragon (138/1.40/1.50) — не pay-to-win.
	{ Id = "Kraken", Name = "Abyss Kraken", Rarity = "Legendary", MaxSpeed = 132, Stability = 1.38, Grip = 1.40, Price = 0, RobuxOnly = true, Source = "Case", Order = 22 },
	{ Id = "Mecha", Name = "Mecha Core", Rarity = "Legendary", MaxSpeed = 134, Stability = 1.40, Grip = 1.30, Price = 0, RobuxOnly = true, Source = "Case", Order = 23 },
	{ Id = "GalaxyWhale", Name = "Galaxy Whale", Rarity = "Mythic", MaxSpeed = 138, Stability = 1.40, Grip = 1.45, Price = 0, RobuxOnly = true, Source = "Case", Order = 24 },
	{ Id = "VoidReaper", Name = "Void Reaper", Rarity = "Mythic", MaxSpeed = 138, Stability = 1.30, Grip = 1.50, Price = 0, RobuxOnly = true, Source = "Case", Order = 25 },
	{ Id = "Seraph", Name = "Prism Seraph", Rarity = "Secret", MaxSpeed = 138, Stability = 1.40, Grip = 1.50, Price = 0, RobuxOnly = true, Source = "Case", Order = 26 },
	-- v5 Витрина недели (WeeklyConfig, Source = "Weekly"): только там. Модели — 3d weekly (docs/reports/3d_boards_weekly.md).
	{ Id = "WeeklyAurora", Name = "Polar Light", Rarity = "Epic", MaxSpeed = 120, Stability = 1.22, Grip = 1.30, Price = 0, RobuxOnly = true, Source = "Weekly", Order = 27 },
	{ Id = "WeeklyCandy", Name = "Candy Rush", Rarity = "Epic", MaxSpeed = 119, Stability = 1.20, Grip = 1.34, Price = 0, RobuxOnly = true, Source = "Weekly", Order = 28 },
	{ Id = "WeeklyTiger", Name = "Tiger Claw", Rarity = "Legendary", MaxSpeed = 129, Stability = 1.30, Grip = 1.40, Price = 0, RobuxOnly = true, Source = "Weekly", Order = 29 },
	-- Награда сообщества (Source = "Group"): вступить в группу + лайк игре. Модель — 3d community (docs/reports/3d_board_community.md).
	{ Id = "Community", Name = "Snow Crew", Rarity = "Rare", MaxSpeed = 110, Stability = 1.12, Grip = 1.20, Price = 0, RobuxOnly = true, Source = "Group", Order = 30 },
	-- Награда 7-го дня ежедневных наград (Source = "Daily"). Модель — 3d dailylegend (docs/reports/3d_board_dailylegend.md). Статы уровня Hover (≤ Dragon).
	{ Id = "DailyLegend", Name = "Golden Week", Rarity = "Legendary", MaxSpeed = 128, Stability = 1.40, Grip = 1.30, Price = 0, RobuxOnly = true, Source = "Daily", Order = 31 },
} :: { Board }

table.sort(BoardConfig.List, function(a, b)
	return a.Order < b.Order
end) -- магазин читает List по порядку

BoardConfig.ById = {} :: { [string]: Board }
for _, b in BoardConfig.List do
	BoardConfig.ById[b.Id] = b
end

-- 0..1 для полоски стата в магазине (от минимума к максимуму по всем доскам)
function BoardConfig.StatBar(id: string, stat: "MaxSpeed" | "Stability" | "Grip"): number
	local lo, hi = math.huge, -math.huge
	for _, b in BoardConfig.List do
		local v = (b :: any)[stat] :: number
		lo, hi = math.min(lo, v), math.max(hi, v)
	end
	local v = (BoardConfig.Get(id) :: any)[stat] :: number
	return 0.15 + 0.85 * (v - lo) / math.max(hi - lo, 1e-6)
end

BoardConfig.Boards = BoardConfig.ById -- формат, который читает Ride (coder-ride: cfg.Boards[id])

function BoardConfig.Get(id: string?): Board
	return (id and BoardConfig.ById[id]) or BoardConfig.ById[BoardConfig.Default]
end

return table.freeze(BoardConfig)
