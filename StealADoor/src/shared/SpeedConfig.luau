--!strict
-- SpeedConfig (coder-systems): скорость по системе Steal An Egg (GDD §15 [Утверждено]).
--   Стат Speed: 0 → миллиарды (f64; ui показывает K/M/B). Источники: беговая дорожка (прирост/с, пока стоишь; уровень
--   дорожки покупается за Cash), Trails (множитель прироста, за Cash), Speed Shop за Robux (MonetizationConfig),
--   награда за группу. x2 Speed pass = двойной прирост на дорожке.
--   В лобби у всех одинаковая WalkSpeed (LobbySpeed). В мирах WalkSpeed = WalkSpeedFromStat(стат) — ЕДИНСТВЕННАЯ
--   формула перевода (ей же coder-core считает скорость хранителя от рекомендуемой скорости двери).
-- Числа — [Решение coder, тюнит Daniil]. Цели: Rare (5K) ~10–15 мин, Epic (100K) ~1 ч, Legendary (2.5M) — часы,
-- Mythic (100M) — долгая цель / Robux.
export type Trail = { Id: string, Name: string, Mult: number, Price: number }

local SpeedConfig = {}

SpeedConfig.LobbySpeed = 16 -- [Утверждено] одинаковая у всех в лобби
SpeedConfig.StartStat = 0
SpeedConfig.MaxStat = 1e15

-- Перевод стата в WalkSpeed (миры): 20 + 9·log10(1 + stat). 0 → 20, 5K → 53, 100K → 65, 2.5M → 78, 100M → 92, 1B → 101.
SpeedConfig.WalkBase = 20
SpeedConfig.WalkPerDecade = 9

function SpeedConfig.WalkSpeedFromStat(stat: number): number
	return SpeedConfig.WalkBase + SpeedConfig.WalkPerDecade * math.log10(1 + math.max(0, stat))
end

-- Беговые дорожки: Parts с тегом Treadmill. Дорожка внутри модели базы работает только для владельца базы,
-- вне баз — для всех. Атрибут MinRebirths (необяз.) — доступ с N перерождений.
SpeedConfig.TreadmillTag = "Treadmill"
SpeedConfig.Tick = 0.25 -- с
SpeedConfig.StandHeight = 7 -- studs над полотном
SpeedConfig.SyncEvery = 1 -- с, SpeedTrain → клиент
SpeedConfig.SpeedX2Mult = 2 -- [Утверждено] x2 Speed pass

-- Уровни дорожки: прирост/с = TreadRate × TreadGrowth^(L-1); цена уровня L (L ≥ 2) = TreadPrice × TreadPriceGrowth^(L-2).
SpeedConfig.TreadMaxLevel = 25
SpeedConfig.TreadRate = 5
SpeedConfig.TreadGrowth = 1.6
SpeedConfig.TreadPrice = 150
SpeedConfig.TreadPriceGrowth = 2.5

function SpeedConfig.TreadmillRate(level: number): number
	return SpeedConfig.TreadRate * SpeedConfig.TreadGrowth ^ (math.clamp(level, 1, SpeedConfig.TreadMaxLevel) - 1)
end

-- Цена перехода на уровень level; nil = выше максимума.
function SpeedConfig.TreadmillPrice(level: number): number?
	if level < 2 or level > SpeedConfig.TreadMaxLevel then
		return nil
	end
	return math.floor(SpeedConfig.TreadPrice * SpeedConfig.TreadPriceGrowth ^ (level - 2))
end

-- Trails (как в Steal An Egg): множитель прироста на дорожке, покупка за Cash, экипирован один. "" = без трейла (×1).
-- Модель/эффект — vfx по атрибуту игрока Trail (Id).
SpeedConfig.Trails = {
	{ Id = "Spark", Name = "Spark", Mult = 1.5, Price = 500 },
	{ Id = "Breeze", Name = "Breeze", Mult = 2, Price = 3_000 },
	{ Id = "Comet", Name = "Comet", Mult = 2.5, Price = 15_000 },
	{ Id = "Flame", Name = "Flame", Mult = 3, Price = 60_000 },
	{ Id = "Frost", Name = "Frost", Mult = 4, Price = 250_000 },
	{ Id = "Storm", Name = "Storm", Mult = 5, Price = 1_000_000 },
	{ Id = "Galaxy", Name = "Galaxy", Mult = 6.5, Price = 10_000_000 },
	{ Id = "Rainbow", Name = "Rainbow", Mult = 8, Price = 100_000_000 },
	{ Id = "Celestial", Name = "Celestial", Mult = 10, Price = 10_000_000_000 },
	{ Id = "Divine", Name = "Divine", Mult = 14, Price = 300_000_000_000_000 }, -- как Divine x14 за 300T в Steal An Egg
} :: { Trail }

SpeedConfig.TrailById = {} :: { [string]: Trail }
for _, t in SpeedConfig.Trails do
	SpeedConfig.TrailById[t.Id] = t
end

function SpeedConfig.TrailMult(id: string?): number
	local t = if id then SpeedConfig.TrailById[id] else nil
	return if t then t.Mult else 1
end

-- Награда за вступление в группу (J-inx Games). Проверка при входе и по кнопке ui (ClaimGroupReward).
SpeedConfig.GroupId = 435795083
SpeedConfig.GroupReward = 10_000

return SpeedConfig
