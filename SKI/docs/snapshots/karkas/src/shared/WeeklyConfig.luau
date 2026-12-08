--!strict
-- WeeklyConfig (coder-systems, Монетизация v5): витрина недели — 3 эксклюзивных предмета (Source = "Weekly"),
-- меняются каждый понедельник 00:00 UTC. Детерминированно по номеру недели: сервер и клиент считают одинаково
-- (клиент — от workspace:GetServerTimeNow()), сеть не нужна.
--   Слоты: по одному предмету категории Slots[i]; ротация категории = её пул в порядке Pool, сдвиг по номеру недели
--   (повтор не раньше, чем пройдёт весь пул категории). Неодобренные (Approved = false) и пустые категории → берётся
--   следующий предмет из общего пула (без повторов на витрине).
--   Цена: PriceR (Robux, developer product RobuxId, 0 = заполнит Daniil) ИЛИ Cash (Zap BuyWeekly). Оплаченный Robux-товар
--   выдаётся, даже если неделя уже сменилась (оплата не сгорает); за Cash — только пока предмет на витрине.
export type Entry = {
	Kind: "Board" | "Item",
	Id: string,
	Cat: string, -- "Board" | "Trail" | "CrashFinisher"
	PriceR: number?,
	RobuxId: number?,
	Cash: number?,
}

local CosmeticConfig = require(script.Parent:WaitForChild("CosmeticConfig"))

local WeeklyConfig = {}

WeeklyConfig.Epoch = 345600 -- 1970-01-05 00:00 UTC (понедельник)
WeeklyConfig.WeekSeconds = 604800
WeeklyConfig.Slots = { "Board", "Trail", "CrashFinisher" }

-- stylua: ignore
WeeklyConfig.Pool = {
	{ Kind = "Board", Cat = "Board", Id = "WeeklyAurora", PriceR = 239, RobuxId = 3731393270 }, -- заполнит Daniil
	{ Kind = "Board", Cat = "Board", Id = "WeeklyCandy", Cash = 450000 },
	{ Kind = "Board", Cat = "Board", Id = "WeeklyTiger", PriceR = 399, RobuxId = 3731393285 }, -- заполнит Daniil
	{ Kind = "Item", Cat = "Trail", Id = "TrailSakura", Cash = 120000 },
	{ Kind = "Item", Cat = "Trail", Id = "TrailNeon", PriceR = 119, RobuxId = 3731393295 }, -- заполнит Daniil
	{ Kind = "Item", Cat = "Trail", Id = "TrailVoid", PriceR = 199, RobuxId = 3731393308 }, -- заполнит Daniil
	{ Kind = "Item", Cat = "CrashFinisher", Id = "FinStarburst", Cash = 180000 },
	{ Kind = "Item", Cat = "CrashFinisher", Id = "FinSnowman", PriceR = 159, RobuxId = 3731393320 }, -- заполнит Daniil
} :: { Entry }

WeeklyConfig.ById = {} :: { [string]: Entry }
for _, e in WeeklyConfig.Pool do
	assert(WeeklyConfig.ById[e.Id] == nil, "WeeklyConfig: duplicate id " .. e.Id)
	WeeklyConfig.ById[e.Id] = e
end

-- По умолчанию показываем: доски всегда, предметы — если одобрены (CosmeticConfig.IsApproved).
local function defaultApproved(e: Entry): boolean
	return e.Kind == "Board" or CosmeticConfig.IsApproved(CosmeticConfig.Get(e.Id))
end

export type Rotation = { week: number, items: { Entry }, endsAt: number }

function WeeklyConfig.Week(t: number): number
	return math.floor((t - WeeklyConfig.Epoch) / WeeklyConfig.WeekSeconds)
end

-- Витрина на момент t (unix, UTC). endsAt — unix-время смены (таймер ui = endsAt − GetServerTimeNow()).
function WeeklyConfig.Current(t: number, approved: ((Entry) -> boolean)?): Rotation
	local week = WeeklyConfig.Week(t)
	local ok = approved or defaultApproved
	local picked: { Entry } = {}
	local used: { [string]: boolean } = {}
	local function cat(c: string): { Entry }
		local out = {}
		for _, e in WeeklyConfig.Pool do
			if e.Cat == c and ok(e) then
				table.insert(out, e)
			end
		end
		return out
	end
	for _, c in WeeklyConfig.Slots do
		local list = cat(c)
		if #list > 0 then
			local e = list[(week % #list) + 1]
			table.insert(picked, e)
			used[e.Id] = true
		end
	end
	local all = {}
	for _, e in WeeklyConfig.Pool do
		if ok(e) then
			table.insert(all, e)
		end
	end
	local i = 0
	while #picked < #WeeklyConfig.Slots and i < #all do -- пустая категория → добор из общего пула
		local e = all[((week + i) % #all) + 1]
		i += 1
		if not used[e.Id] then
			table.insert(picked, e)
			used[e.Id] = true
		end
	end
	return { week = week, items = picked, endsAt = WeeklyConfig.Epoch + (week + 1) * WeeklyConfig.WeekSeconds }
end

function WeeklyConfig.IsCurrent(id: string, t: number, approved: ((Entry) -> boolean)?): boolean
	for _, e in WeeklyConfig.Current(t, approved).items do
		if e.Id == id then
			return true
		end
	end
	return false
end

return table.freeze(WeeklyConfig)
