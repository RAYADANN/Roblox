--!strict
-- LevelConfig (coder-systems v3): уровни игрока. Опыт за заезд → уровень → награда (Cash + предметы кастомизации).
-- Всё тюнится здесь. Таблица «сколько заездов/минут до уровня N» — docs/reports/coder-systems_v3.md.
--   XP заезда = Base + Style / StylePerXp + метры / MetersPerXp + Finish (если финиш), не больше MaxPerRun.
--   Прерванный заезд (R) — без Base и Finish. Множители x2/VIP на опыт НЕ действуют (только на Cash).
--   До следующего уровня: XpToNext(L) = round10(Start + Grow × L^Power).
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
LevelConfig.Curve = { Start = 80, Grow = 40, Power = 1.35 }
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
	local c = LevelConfig.Curve
	return math.floor((c.Start + c.Grow * math.max(level, 1) ^ c.Power) / 10 + 0.5) * 10
end

export type Reward = { Cash: number, Items: { string } }
function LevelConfig.RewardFor(level: number): Reward
	local r = LevelConfig.Reward
	local cash = r.CashBase + r.CashPerLevel * level + (if level % 5 == 0 then r.CashMilestone else 0)
	return { Cash = cash, Items = CosmeticConfig.LevelItems(level) }
end

return table.freeze(LevelConfig)
