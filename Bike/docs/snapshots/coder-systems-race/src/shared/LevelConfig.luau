--!strict
-- LevelConfig (coder-systems v3): уровни игрока. Опыт за заезд → уровень → награда (Cash + предметы кастомизации).
-- Всё тюнится здесь. Таблица «сколько заездов/минут до уровня N» — docs/reports/coder-systems_v3.md.
--   XP заезда = Base + Style / StylePerXp + метры / MetersPerXp + Finish (если финиш), не больше MaxPerRun.
--   Прерванный заезд (R) — без Base и Finish. Множители x2/VIP на опыт НЕ действуют (только на Cash).
--   До следующего уровня: XpToNext(L) = XpTable[L] (XP v2; старая формула round10(80 + 40 × L^1.35) — docs/snapshots/xp_v2/).
--   Награда уровня L: Cash = CashBase + CashPerLevel × L (+ CashMilestone на каждом 5-м) + предметы с Source="Level", Level=L
--   (CosmeticConfig — единственный источник предметов-наград).
local CosmeticConfig = require(script.Parent:WaitForChild("CosmeticConfig"))

local LevelConfig = {}

LevelConfig.MaxLevel = 100
LevelConfig.Xp = {
	Base = 10, -- за любой засчитанный заезд
	StylePerXp = 40, -- очков крутости за 1 XP (заезд 4000 очков ≈ 100 XP)
	MetersPerXp = 10, -- метров за 1 XP (Bunny Slope 1290 м ≈ 129 XP)
	Finish = 50,
	MaxPerRun = 1500,
}
LevelConfig.XpTable = { -- XP v2.1 (11.11, лид): монотонная кусочно-линейная кривая; ≈ Lvl15 1.5 ч, Lvl40 7.7 ч, Lvl60 21 ч, Lvl100 70 ч при ~34k XP/ч
	1610, 1940, 2260, 2590, 2920, 3200, 3480, 3750, 4030, 4310, 4590,
	4870, 5140, 5420, 5700, 5930, 6160, 6400, 6630, 6860, 7090, 7320,
	7560, 7790, 8020, 8250, 8480, 8720, 8950, 9180, 9410, 9640, 9880,
	10110, 10340, 10570, 10800, 11040, 11270, 11500, 12720, 13950, 15180, 16400,
	17620, 18850, 20080, 21300, 22520, 23750, 24980, 26200, 27420, 28650, 29880,
	31100, 32320, 33550, 34780, 36000, 36260, 36510, 36770, 37030, 37280, 37540,
	37790, 38050, 38310, 38560, 38820, 39080, 39330, 39590, 39850, 40100, 40360,
	40620, 40870, 41130, 41380, 41640, 41900, 42150, 42410, 42670, 42920, 43180,
	43440, 43690, 43950, 44210, 44460, 44720, 44970, 45230, 45490, 45740, 46000,
}
LevelConfig.Reward = { CashBase = 300, CashPerLevel = 60, CashMilestone = 1500 } -- Экономика v2 (11.11)

function LevelConfig.RunXp(style: number, meters: number, finished: boolean, aborted: boolean): number
	local x = LevelConfig.Xp
	local xp = math.floor(math.max(style, 0) / x.StylePerXp) + math.floor(math.max(meters, 0) / x.MetersPerXp)
	if not aborted then
		xp += x.Base + (if finished then x.Finish else 0)
	end
	return math.clamp(xp, 0, x.MaxPerRun)
end

function LevelConfig.XpToNext(level: number): number
	local t = LevelConfig.XpTable
	return t[math.clamp(math.floor(level), 1, #t)]
end

export type Reward = { Cash: number, Items: { string } }
function LevelConfig.RewardFor(level: number): Reward
	local r = LevelConfig.Reward
	local cash = r.CashBase + r.CashPerLevel * level + (if level % 5 == 0 then r.CashMilestone else 0)
	return { Cash = cash, Items = CosmeticConfig.LevelItems(level) }
end

return table.freeze(LevelConfig)
