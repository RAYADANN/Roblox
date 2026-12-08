--!strict
-- ProgressionService (coder-systems v3): опыт и уровни игрока (LevelConfig). Опыт начисляет RunManager после заезда.
--   Grant(player, xp): Xp копится внутри уровня; хватает на следующий → уровень +1, награда сразу в профиль
--   (Cash + предметы Source="Level"), по событию LevelUp (Zap) на каждый уровень. На MaxLevel опыт не копится.
--   leaderstats Level и атрибут Player.Level — DataService.mirror.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Shared = ReplicatedStorage:WaitForChild("Shared")
local Net = require(script.Parent.Parent:WaitForChild("net"):WaitForChild("NetServer"))
local LevelConfig = require(Shared:WaitForChild("LevelConfig"))
local CosmeticConfig = require(Shared:WaitForChild("CosmeticConfig"))
local DataService = require(script.Parent:WaitForChild("DataService"))
local Analytics = require(script.Parent:WaitForChild("AnalyticsService")) -- analytics 14.11

local ProgressionService = {}

type Up = { level: number, cash: number, items: { string } }

-- Начислить опыт. Возвращает список новых уровней (может быть пустым).
function ProgressionService.Grant(player: Player, xp: number): { Up }
	xp = math.max(0, math.floor(xp))
	local ups: { Up } = {}
	if xp <= 0 then
		return ups
	end
	DataService.Mutate(player, function(d)
		if d.Level >= LevelConfig.MaxLevel then
			d.Xp = 0
			return
		end
		d.Xp += xp
		while d.Level < LevelConfig.MaxLevel and d.Xp >= LevelConfig.XpToNext(d.Level) do
			d.Xp -= LevelConfig.XpToNext(d.Level)
			d.Level += 1
			local r = LevelConfig.RewardFor(d.Level)
			d.Cash += r.Cash
			local items = {}
			for _, id in r.Items do
				if CosmeticConfig.ById[id] and #items < 8 then
					d.Cosmetics.Owned[id] = true
					table.insert(items, id)
				end
			end
			table.insert(ups, { level = d.Level, cash = r.Cash, items = items })
		end
		if d.Level >= LevelConfig.MaxLevel then
			d.Xp = 0
		end
	end)
	for _, u in ups do
		Net.LevelUp.Fire(player, { level = u.level, cash = math.clamp(u.cash, 0, 4294967295), items = u.items })
		print(("[Level] %s → %d (+%d Cash, %s)"):format(player.Name, u.level, u.cash, table.concat(u.items, ",")))
		Analytics.LevelUp(player, u.level, u.cash) -- progression PlayerLevel + economy LevelUp
	end
	return ups
end

function ProgressionService.Start() end

return ProgressionService
