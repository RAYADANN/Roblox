--!strict
-- BoardConfig (coder-systems): 8 досок, Id зафиксированы lead (contracts.md) — одинаковые в Blender, UI и коде.
-- Статы (читает coder-ride, рисует ui):
--   MaxSpeed  — потолок скорости доски, studs/s (ускорители могут поднять выше до RunConfig.AbsoluteMaxSpeed).
--   Stability — множитель (1 = стартовая): × ширина зелёной зоны баланса и × самовозврат (RideConfig.GreenHalf, coder-ride).
--   Grip      — множитель (1 = стартовая): × боковое сцепление в поворотах и на льду (Ice).
--   UI рисует полоски: (стат − 1) / (макс − 1) по списку, либо BoardConfig.StatBar(id, stat) → 0..1.
--   Price     — Cash; 0 у стартовой. RobuxOnly = купить за Cash нельзя (Source: "VIP" — даёт VIP-пропуск,
--               "Pass" — свой game pass EconomyConfig.Robux.Passes.ExclusiveBoard).
-- Цены подобраны по EconomyConfig: полный заезд Bunny Slope ≈ 1000 Cash, хороший крах ≈ 500–700 (см. отчёт).

export type Rarity = "Common" | "Uncommon" | "Rare" | "Epic" | "Legendary" | "Mythic" -- v4: Mythic [Решение lead]
export type Board = {
	Id: string,
	Name: string, -- английское имя для UI
	Rarity: Rarity,
	MaxSpeed: number,
	Stability: number,
	Grip: number,
	Price: number,
	RobuxOnly: boolean,
	Source: string?, -- "VIP" | "Pass" для RobuxOnly
	Order: number, -- порядок в магазине
	Level: number?, -- v4: минимальный уровень для покупки за Cash (нет = 1)
}

local BoardConfig = {}

BoardConfig.Default = "Rookie" -- стартовая, всегда во владении, не хранится в OwnedBoards

BoardConfig.List = {
	{ Id = "Rookie", Name = "Rookie", Rarity = "Common", MaxSpeed = 90, Stability = 1.0, Grip = 1.0, Price = 0, RobuxOnly = false, Order = 1 },
	{ Id = "Pine", Name = "Pine", Rarity = "Common", MaxSpeed = 94, Stability = 1.04, Grip = 1.06, Price = 1500, RobuxOnly = false, Order = 2 }, -- ~2 заезда
	{ Id = "Glacier", Name = "Glacier", Rarity = "Uncommon", MaxSpeed = 98, Stability = 1.08, Grip = 1.3, Price = 4000, RobuxOnly = false, Order = 3 }, -- лёд: высокий Grip
	{ Id = "Sunset", Name = "Sunset", Rarity = "Uncommon", MaxSpeed = 104, Stability = 1.06, Grip = 1.12, Price = 7500, RobuxOnly = false, Order = 5 },
	{ Id = "Thunder", Name = "Thunder", Rarity = "Rare", MaxSpeed = 112, Stability = 1.12, Grip = 1.18, Price = 15000, RobuxOnly = false, Order = 7 },
	{ Id = "Aurora", Name = "Aurora", Rarity = "Rare", MaxSpeed = 110, Stability = 1.25, Grip = 1.3, Price = 0, RobuxOnly = true, Source = "VIP", Order = 11 }, -- VIP-доска
	{ Id = "Phoenix", Name = "Phoenix", Rarity = "Epic", MaxSpeed = 120, Stability = 1.2, Grip = 1.3, Price = 40000, RobuxOnly = false, Order = 12 },
	{ Id = "Comet", Name = "Comet", Rarity = "Legendary", MaxSpeed = 130, Stability = 1.35, Grip = 1.45, Price = 0, RobuxOnly = true, Source = "Pass", Order = 15 }, -- эксклюзив за Robux, особый след
	-- v4 (3d v3, фантазийные формы): статы — предложение 3d, цены по прогрессии v1, Level — минимум для покупки
	{ Id = "Cloud", Name = "Cloud Nine", Rarity = "Uncommon", MaxSpeed = 100, Stability = 1.10, Grip = 1.10, Price = 6000, RobuxOnly = false, Order = 4, Level = 5 },
	{ Id = "Guitar", Name = "Rockstar", Rarity = "Uncommon", MaxSpeed = 102, Stability = 1.06, Grip = 1.14, Price = 9000, RobuxOnly = false, Order = 6, Level = 8 },
	{ Id = "Shark", Name = "Shark Bite", Rarity = "Rare", MaxSpeed = 108, Stability = 1.12, Grip = 1.22, Price = 18000, RobuxOnly = false, Order = 8, Level = 12 },
	{ Id = "Rocket", Name = "Rocket", Rarity = "Rare", MaxSpeed = 116, Stability = 1.05, Grip = 1.10, Price = 22000, RobuxOnly = false, Order = 9, Level = 15 },
	{ Id = "Crystal", Name = "Amethyst", Rarity = "Rare", MaxSpeed = 110, Stability = 1.18, Grip = 1.24, Price = 26000, RobuxOnly = false, Order = 10, Level = 18 },
	{ Id = "IceBlade", Name = "Ice Blade", Rarity = "Epic", MaxSpeed = 118, Stability = 1.15, Grip = 1.45, Price = 50000, RobuxOnly = false, Order = 13, Level = 25 },
	{ Id = "Katana", Name = "Katana", Rarity = "Epic", MaxSpeed = 122, Stability = 1.18, Grip = 1.28, Price = 60000, RobuxOnly = false, Order = 14, Level = 30 },
	{ Id = "Hover", Name = "Hoverboard", Rarity = "Legendary", MaxSpeed = 128, Stability = 1.40, Grip = 1.30, Price = 90000, RobuxOnly = false, Order = 16, Level = 40 },
	{ Id = "LavaWing", Name = "Lava Wing", Rarity = "Legendary", MaxSpeed = 132, Stability = 1.25, Grip = 1.35, Price = 110000, RobuxOnly = false, Order = 17, Level = 45 },
	{ Id = "Dragon", Name = "Dragon", Rarity = "Mythic", MaxSpeed = 138, Stability = 1.40, Grip = 1.50, Price = 250000, RobuxOnly = false, Order = 18, Level = 60 },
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
