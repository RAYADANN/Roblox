--!strict
-- EconomyConfig (coder-systems): все числа экономики Snowboard. Таблица «сколько заездов до покупки» — в отчёте
-- docs/reports/coder-systems_v1.md. Формула (GDD §5.1):
--   Cash = Дистанция(м) × DistanceRate + Σ кости + пикапы × PickupCash + бонус финиша, затем × множитель (x2 pass, VIP).
-- Цель: хорошая езда до краха > ранний крах. Ранний крах (150 м, 40 studs/s, ~5 костей) ≈ 75 + ~60 = ~135;
-- крах на 800 м на 90 studs/s (~8 костей) ≈ 400 + ~270 = ~670; финиш Bunny Slope (4611 studs ≈ 1290 м)
-- ≈ 645 + 300 + пикапы (41 × 5) ≈ 1150. Максимум краха (все 20 костей ×3) ≈ 645 + 912 + 205 ≈ 1760 < потолка 2500.
local EconomyConfig = {}

EconomyConfig.Currency = "Cash"
EconomyConfig.DistanceRate = 0.5 -- Cash за метр (GDD)
EconomyConfig.PickupCash = 5 -- за снежинку/монетку (тег Pickup)
EconomyConfig.FinishBonus = { 300, 500, 800 } -- по участкам 1..3
EconomyConfig.AbortPaysDistance = true -- рестарт R посреди заезда: платим только дистанцию (без костей/финиша)

-- Множитель денег за кость от скорости удара: (speed / BoneSpeedRef), в пределах [Min, Max].
-- 40 studs/s (медленно) = ×1, 80 = ×2, 120+ = ×3 — падение на скорости заметно дороже.
EconomyConfig.BoneSpeedRef = 40
EconomyConfig.BoneSpeedMin = 0.5
EconomyConfig.BoneSpeedMax = 3

function EconomyConfig.BoneSpeedMultiplier(speed: number): number
	return math.clamp(speed / EconomyConfig.BoneSpeedRef, EconomyConfig.BoneSpeedMin, EconomyConfig.BoneSpeedMax)
end

-- Деньги за кость (сервер считает так же; клиент — для всплывашки). mult = x2/VIP.
function EconomyConfig.BoneCash(base: number, boneMult: number, speed: number, mult: number?): number
	return math.floor(base * boneMult * EconomyConfig.BoneSpeedMultiplier(speed) * (mult or 1) + 0.5)
end

-- Трюки падения (coder-crash v2, GDD §4-bis «Падение v2»): TUMBLE (м пути тела), AIRTIME (с в воздухе), FLIPS
-- (полные обороты). Цель: зрелищный крах на скорости даёт +100…200 к костям, слабый «шлепок» — +10…30,
-- т. е. меньше дистанции, и падать сразу у старта всё равно невыгодно.
-- Пример: крах на 120 studs/s → ~45 м кувырков (45) + 1.5 с полёта (30) + 6 оборотов (60) ≈ 135.
-- Server caps (RunValidate): AIRTIME ≤ время падения по серверу; TUMBLE ≤ (maxSpeed + BoneFallAllowance) ×
-- время падения; FLIPS ≤ MaxFlipsPerSecond × время падения; время падения ≤ MaxSeconds + TimeLatency.
EconomyConfig.Stunt = {
	TumbleRate = 1, -- Cash за метр кувырков
	AirRate = 20, -- Cash за секунду в воздухе
	FlipCash = 10, -- Cash за полный оборот
	MaxSeconds = 8, -- = CrashConfig.MaxSeconds (длина падения)
	MaxFlipsPerSecond = 2.5, -- ~900°/с — быстрее тело не крутится
	MaxTumble = 600, -- м, абсолютный потолок
	MaxFlips = 20,
}

-- kind: "Tumble" (amount = м) | "Air" (с) | "Flip" (обороты); mult = x2/VIP (для всплывашек клиента).
function EconomyConfig.StuntCash(kind: string, amount: number, mult: number?): number
	local s = EconomyConfig.Stunt
	local rate = if kind == "Tumble" then s.TumbleRate elseif kind == "Air" then s.AirRate elseif kind == "Flip" then s.FlipCash else 0
	return math.floor(math.max(amount, 0) * rate * (mult or 1) + 0.5)
end

-- Потолок Cash за один заезд ДО множителя (античит; честный рекорд не достигает): по участкам.
EconomyConfig.MaxCashPerRun = { 2500, 4000, 6000 }

-- Участки: покупка подъёмника (GDD §3.3). Открываются строго по порядку.
EconomyConfig.Zones = {
	{ Id = 1, Name = "Bunny Slope", Price = 0 },
	{ Id = 2, Name = "Pine Ridge", Price = 6000 }, -- ~6–8 заездов на участке 1
	{ Id = 3, Name = "Ice Canyon", Price = 25000 }, -- ~15–20 заездов на участке 2
}

-- Ежедневная награда: серия 7 дней. Забрать можно раз в CooldownHours; пропуск > BreakHours — серия сначала.
EconomyConfig.Daily = {
	Rewards = { 150, 200, 300, 400, 500, 700, 1200 },
	CooldownHours = 20,
	BreakHours = 48,
}

-- Множители
EconomyConfig.CashX2Multiplier = 2 -- game pass x2 Cash
EconomyConfig.VipMultiplier = 1.2 -- VIP +20% (складывается умножением с x2)

-- Robux. ID = 0 → товар не зарегистрирован (заполнит Daniil после создания в Creator Hub).
-- В Studio при ID = 0 работает бесплатная выдача через DevAction (Robux.X2 / Robux.VIP / Robux.Pack1..3 / Robux.Comet).
EconomyConfig.Robux = {
	Passes = {
		CashX2 = { Id = 0, PriceR = 149 }, -- заполнит Daniil
		VIP = { Id = 0, PriceR = 249, Board = "Aurora" }, -- заполнит Daniil; VIP: доска Aurora + тег + ×1.2 Cash (+след — vfx)
		ExclusiveBoard = { Id = 0, PriceR = 399, Board = "Comet" }, -- заполнит Daniil; Legendary Comet
	},
	CashPacks = { -- developer products; заполнит Daniil
		{ Id = 0, Cash = 2500, PriceR = 49 },
		{ Id = 0, Cash = 12000, PriceR = 199 },
		{ Id = 0, Cash = 40000, PriceR = 499 },
	},
}

EconomyConfig.PurchaseCacheSize = 100 -- последние PurchaseId для идемпотентности ProcessReceipt

return table.freeze(EconomyConfig)
