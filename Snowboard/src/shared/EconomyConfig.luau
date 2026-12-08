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
	MaxFlipsPerSecond = 4, -- errors 19.11: 2.5 → 4 (кувырок с обрыва крутит торс быстрее 900°/с; FLIP = 10 Cash, риск мал)
	MaxTumble = 600, -- м, абсолютный потолок
	MaxFlips = 20,
}

-- kind: "Tumble" (amount = м) | "Air" (с) | "Flip" (обороты); mult = x2/VIP (для всплывашек клиента).
function EconomyConfig.StuntCash(kind: string, amount: number, mult: number?): number
	local s = EconomyConfig.Stunt
	local rate = if kind == "Tumble" then s.TumbleRate elseif kind == "Air" then s.AirRate elseif kind == "Flip" then s.FlipCash else 0
	return math.floor(math.max(amount, 0) * rate * (mult or 1) + 0.5)
end

-- Комбо трюков (v4, GDD §3-bis): каждый банк = очки × множитель → Cash. Главная петля денег: хороший заезд с
-- трюками должен давать больше, чем просто доехать. Ориентир (TrickConfig coder-ride, «Backflip 540 Indy» ≈ 600 очков):
--   комбо из 4 трюков ≈ 1800 очков × 4 = 7200 → 360 Cash; заезд 90 с с ~8 банками ≈ 1500–2500 Cash
--   (финиш Bunny Slope без трюков ≈ 1150). SLOPPY-банк = ×0.5 (Ride передаёт уже уменьшенный cash).
-- Сервер (RunValidate.Combos) клиенту не верит: множитель ≤ MaxMultiplier, очки одного комбо ≤ MaxPointsPerCombo,
-- сумма очков ≤ MaxPointsPerSecond × время + PointsSlack (больше — пропорционально срезается), банков ≤ время /
-- MinBankInterval + 1, cash банка = min(клиентский, ComboCash(очки, множитель)), сумма ≤ MaxCashPerRun участка.
EconomyConfig.Combo = {
	CashPerPoint = 0.05, -- Cash за очко × множитель (Daniil тюнит здесь, coder-ride берёт через ComboCash)
	MaxMultiplier = 10, -- GDD: множитель до ×10
	MaxPointsPerSecond = 900, -- очков до множителя в секунду заезда. errors 19.11: 600 → 900 (Uber 2500–3400 + off-axis в одном воздухе)
	PointsSlack = 8000, -- первые секунды заезда: один максимальный воздух (Uber 3400 + 1080 off-axis ≈ 3250 + грэб/BigAir) сразу после старта. errors 19.11: 1000 → 8000
	MaxPointsPerCombo = 25000, -- один комбо (длинная цепочка в парке ≈ 5000–8000)
	MinBankInterval = 2, -- с: банк = окно 2.5 с после приземления истекло → чаще, чем раз в ~2.5 с, не бывает
	MaxCashPerRun = { 6000, 9000, 14000 }, -- по участкам, ДО множителя x2/VIP; отдельно от MaxCashPerRun (дистанция и т. п.)
}

-- Cash за банк комбо. factor: 1 = CLEAN/обычный банк, 0.5 = SLOPPY. mult = x2/VIP (для всплывашек клиента).
function EconomyConfig.ComboCash(points: number, multiplier: number, factor: number?, mult: number?): number
	local m = math.clamp(math.floor(multiplier), 1, EconomyConfig.Combo.MaxMultiplier)
	return math.floor(math.max(points, 0) * m * EconomyConfig.Combo.CashPerPoint * (factor or 1) * (mult or 1) + 0.5)
end

-- Потолок Cash за один заезд ДО множителя (античит; честный рекорд не достигает): по участкам. Без комбо (у них свой).
-- errors 19.11: это НИЖНЯЯ граница — RunValidate.CashCeiling поднимает потолок до суммы максимумов частей по длине трассы.
EconomyConfig.MaxCashPerRun = { 2500, 4000, 6000 }

-- Участки: покупка подъёмника (GDD §3.3). Открываются строго по порядку.
-- play_unlocks (11.11, Daniil 18:19 «карты и зоны открываются за деньги»): участок 1..2 открывается покупкой ПЕРВОГО
-- старта карты (StartUnlocks ниже); Price здесь = цена этого старта (для окна ZONES / подсказок). Участок 3 (Ice Canyon)
-- — карта «COMING SOON», цена из экономики v2 (не продаётся, пока карта не готова).
EconomyConfig.Zones = {
	{ Id = 1, Name = "PEAK", Price = 0 }, -- карта C «Пик»: первый старт бесплатный
	{ Id = 2, Name = "SUNSET PINES", Price = 120000 }, -- = StartUnlocks[2][1].Price (карта + Main Line), уровень 10
	{ Id = 3, Name = "Ice Canyon", Price = 150000 }, -- Экономика v2: COMING SOON, не продаётся
}

-- Участки, открытые всем без покупки. play_unlocks: только PEAK (SUNSET PINES больше не бесплатна).
EconomyConfig.FreeZones = { [1] = true }

function EconomyConfig.ZoneOpen(zone: number, unlockedZones: number?): boolean
	return EconomyConfig.FreeZones[zone] == true or zone <= (unlockedZones or 1)
end

-- Открытия стартов (play_unlocks 11.11, таблица и расчёт — docs/economy.md «Открытия карт/зон»).
-- По карте: список линий (Line = атрибут `Line` DropIn / Id в PlayConfig) В ПОРЯДКЕ ОТКРЫТИЯ: открыть можно только
-- следующий. Первый элемент — старт, который даёт сама карта (PEAK — бесплатно; SUNSET PINES — покупка карты).
-- Level = требование уровня (нет = без требования). Цены ориентир: доход ≈ 3 000 Cash/заезд, ≈ 2 100 Cash/мин с бонусами.
export type StartUnlock = { Line: string, Price: number, Level: number? }
EconomyConfig.StartUnlocks = {
	[1] = { -- PEAK
		{ Line = "Center", Price = 0 }, -- Main Line — бесплатно всем
		{ Line = "Left", Price = 6000 }, -- Left Ridge — 2 заезда
		{ Line = "Right", Price = 15000 }, -- Right Ridge — 5 заездов
		{ Line = "Cornice", Price = 250000, Level = 20 }, -- Cornice Drop — ≈ 2 ч
		{ Line = "Pillows", Price = 450000, Level = 30 }, -- Pillow Field — ≈ 3.5 ч
	},
	[2] = { -- SUNSET PINES
		{ Line = "Center", Price = 120000, Level = 10 }, -- карта + Main Line — ≈ 1 ч
		{ Line = "Left", Price = 50000 }, -- Left Pines — ≈ 25 мин
		{ Line = "Right", Price = 90000 }, -- Right Pines — ≈ 45 мин
		{ Line = "LeftBank", Price = 350000, Level = 25 }, -- Left Bank — ≈ 2.8 ч
		{ Line = "RightBank", Price = 600000, Level = 35 }, -- Right Bank — ≈ 4.8 ч
	},
} :: { [number]: { StartUnlock } }

-- Номер старта в порядке открытия (1 = старт карты) или nil (линии нет в списке → такой старт не продаётся).
function EconomyConfig.StartIndex(zone: number, line: string): number?
	local list = EconomyConfig.StartUnlocks[zone]
	if list then
		for i, s in list do
			if s.Line == line then
				return i
			end
		end
	end
	return nil
end

-- Открыт ли старт при opened открытых стартах карты (первые opened по порядку). Карты без списка — по участку.
function EconomyConfig.StartOpen(zone: number, line: string, opened: number): boolean
	local i = EconomyConfig.StartIndex(zone, line)
	if EconomyConfig.StartUnlocks[zone] == nil then
		return opened > 0
	end
	return i ~= nil and i <= opened
end

-- Сколько стартов открыто по умолчанию (без покупок): PEAK — 1, остальные карты — 0.
function EconomyConfig.DefaultStarts(zone: number): number
	return if EconomyConfig.FreeZones[zone] then 1 else 0
end

-- Ежедневная награда: серия 7 дней. Забрать можно раз в CooldownHours; пропуск > BreakHours — серия сначала.
EconomyConfig.Daily = {
	-- Cash по дням. v12 (Daniil 12.11): день 7 = доска (Boards[7]); Rewards[7] — Cash-компенсация, если доска уже есть.
	Rewards = { 500, 750, 1000, 1500, 2000, 3000, 50000 }, -- Экономика v2 (11.11); день 7 был 6000
	Boards = { [7] = "DailyLegend" } :: { [number]: string }, -- v12: «Golden Week» (Legendary, BoardConfig Source = "Daily")
	-- ui v13 (Daniil 17.11): бесплатные кейсы x1 (CaseConfig Id) — выдача как кейсы Playtime (CaseService.GrantRobuxCase,
	-- двигает счётчик гарантии). Rewards[day] этих дней — Cash-запас, если кейса нет в CaseConfig / выдача не прошла.
	Cases = { [2] = "Gear", [4] = "Style", [6] = "Secret" } :: { [number]: string },
	CooldownHours = 20,
	BreakHours = 48,
}

-- Множители
EconomyConfig.CashX2Multiplier = 2 -- game pass x2 Cash
EconomyConfig.VipMultiplier = 1.25 -- v3 (Daniil 10.11): VIP +25% (складывается умножением с x2)
EconomyConfig.XpX2Multiplier = 2 -- v5: game pass x2 XP — опыт за заезд (RunManager); задания и награды за время — без множителя

-- Robux. ID = 0 → товар не зарегистрирован (заполнит Daniil после создания в Creator Hub).
-- В Studio при ID = 0 покупка выдаётся бесплатно (DevAction "Buy.<ключ>", ключи — ProductConfig).
-- v5 (Монетизация v5, Daniil 11.11): пропуски VIP / x2 Cash / x2 XP; доски за Robux — BoardConfig (Source = "Robux");
-- наборы — BundleConfig; витрина недели — WeeklyConfig; кейсы с шансами — CaseConfig.
EconomyConfig.Robux = {
	Passes = {
		CashX2 = { Id = 2089533404, PriceR = 2 }, -- заполнит Daniil; v5: 2 R$ (Daniil 11.11)
		XpX2 = { Id = 2089353429, PriceR = 2 }, -- заполнит Daniil; v5: x2 XP за заезды, навсегда
		VIP = { Id = 2089413409, PriceR = 199, Board = "Aurora" }, -- заполнит Daniil; VIP: доска Aurora + тег [VIP] + ×1.25 Cash + предметы Source="VIP" (Scarf_Aurora, VIP-след TrailGold)
		-- УСТАРЕЛ (v5): Comet теперь developer product 449 R$ (BoardConfig). Пропуск больше не продаётся (не создавать);
		-- если Id задан — прежние владельцы пропуска получают Comet при входе.
		ExclusiveBoard = { Id = 0, PriceR = 399, Board = "Comet", Legacy = true },
	},
	-- Экономика v2 (11.11, docs/economy.md): наборы Cash (developer products), бонус 0…+50 % к базе CashPerRobux.
	-- Cash = итог с бонусом. Самый дешёвый ≈ 27 мин заездов среднего игрока (1500 Cash/мин).
	CashPacks = { -- заполнит Daniil
		{ Id = 3731393034, PriceR = 39, Cash = 40000, Bonus = 0 }, -- 49 × 800 = 39 200 → 40 000 (≈ 27 мин игры)
		{ Id = 3731393240, PriceR = 159, Cash = 185000, Bonus = 15 }, -- 159 200 → +15 % (≈ 2 ч)
		{ Id = 3731393250, PriceR = 399, Cash = 520000, Bonus = 30 }, -- 399 200 → +30 % (≈ 5.8 ч)
		{ Id = 3731393260, PriceR = 799, Cash = 1200000, Bonus = 50 }, -- 799 200 → +50 % (≈ 13 ч)
	},
	CashPerRobux = 800, -- база: сколько Cash «стоит» 1 R$ (бонус паков, выгода наборов, компенсация дублей)
	-- v5 Starter Pack: разово на аккаунт (Data.StarterPack). Доска — случайная из BoardPool, которой ещё нет
	-- (все есть → Cash = PriceR × CashPerRobux вместо доски). Повторная оплата (не должна быть: ui прячет) → только Cash.
	StarterPack = {
		Id = 3731393015, -- заполнит Daniil
		PriceR = 79, -- запуск −20 % (Daniil 14.11), было 99
		BoardPool = { "IceBlade", "Katana", "Phoenix" }, -- Epic-доски (Cash 150 000–260 000)
		Cash = 80000,
		Items = { "TrailFire" }, -- след
		ValueR = 319, -- запуск −20 % (было 399); «стоимость по отдельности» для ui (выгода −75 %): доска ~200 000 (250 R$) + 80 000 (100 R$) + след ≈ 400 R$
	},
	-- offers_onboarding (Daniil 11.11 19:39): Limited Offer — эпичная доска дёшево, но только сутки от ПЕРВОГО входа игрока
	-- (Data.OfferStart, сервер считает остаток: DataService.OfferEndsAt). Товар ProductConfig "Offer.<Board>".
	-- Доска уже есть → оффера нет. Оплачено после конца таймера (поздний receipt) → всё равно выдаётся.
	LimitedOffer = {
		Id = 3731393025, -- developer product, заполнит Daniil
		Board = "NeonViper", -- Epic, обычная цена BoardConfig.PriceR = 159 (запуск −20 %)
		PriceR = 79, -- −50 % от 159 (было 99 от 199)
		Duration = 24 * 3600, -- с от первого входа
		OfferResetAt = 1795466571, -- Daniil 23.11: unix; таймер стартовал раньше → при входе перезапуск на Duration (обновить таймеры = поставить текущее время)
		PopupAfterRuns = 4, -- Daniil 18.11: попап оффера в лобби только после 4-го заезда (не сразу после 1-го)
	},
	SaveTries = 6, -- ProcessReceipt: попыток сохранить профиль с PurchaseId до PurchaseGranted
	SaveWait = 10, -- с ожидания сохранения на попытку
	PassCheckTries = 3, -- UserOwnsGamePassAsync при входе: попыток при сбое API (пауза 2, 4, 8 с)
	DupeItemCash = 10000, -- дубль предмета (уровень/VIP/витрина) внутри набора/Starter → Cash (= RobuxRefund Style Case)
	DupeRefundShare = 1, -- оплаченный разовый товар уже есть (повторная оплата) → Cash = PriceR × CashPerRobux × это
}

-- v3 Возрождение (GDD «Объём недели»: кнопка 9 Robux — продолжить заезд с места краха).
-- v5 (Daniil 11.11): ВСЕГДА 9 R$, без роста цены, сколько угодно раз за заезд (один товар; MaxPerRun = 255 = без лимита).
-- Куплено, а заезд уже кончился (закрыл окно, вышел) → не сгорает: ReviveTokens в профиле, следующее возрождение бесплатно.
EconomyConfig.Revive = {
	Products = { -- заполнит Daniil
		{ Id = 3731392410, PriceR = 9 },
	},
	MaxPerRun = 255, -- v5: без лимита (u8 в сети)
	OfferAfterMax = 4, -- crash-fix: кнопка появляется, когда тело остановилось, но не позже чем через столько с после краха (полёт не обрываем)
	OfferSeconds = 6, -- окно кнопки на экране краха (отсчёт от появления кнопки)
	BuyTimeout = 45, -- с: окно покупки Roblox открыто — ждём столько (итоги заезда не отправляются)
	SafeSpeed = 45, -- studs/s вдоль трассы после возрождения
	NodesBack = 1, -- на столько TrackNode назад от места краха
	Height = 4, -- studs над точкой TrackNode
	RestoreLostCombo = true, -- комбо, сгоревшее при крахе, банкуется при возрождении (сохраняется счёт)
}

-- v3 Очки крутости (Style Score) — счёт заезда, НЕ валюта (Daniil 10.11): влияет только на Cash (через комбо и трюки
-- падения, формулы выше) и на рекорд / пьедесталы / опыт. Ничего за очки не покупается.
--   Style = Σ(очки комбо × множитель) + падение: метры кувырков × TumblePerMeter + с полёта × AirPerSecond +
--           обороты × FlipPoints + кости × BonePoints. Сервер считает из уже проверенных (обрезанных) значений.
EconomyConfig.Style = {
	TumblePerMeter = 10,
	AirPerSecond = 200,
	FlipPoints = 100,
	BonePoints = 50,
}

function EconomyConfig.CrashStyle(tumble: number, airtime: number, flips: number, bones: number): number
	local s = EconomyConfig.Style
	return math.floor(tumble * s.TumblePerMeter + airtime * s.AirPerSecond + flips * s.FlipPoints + bones * s.BonePoints + 0.5)
end

EconomyConfig.PurchaseCacheSize = 100 -- последние PurchaseId для идемпотентности ProcessReceipt

return table.freeze(EconomyConfig)
