--!strict
-- Чистая логика Battle Pass (UI v4 этап 7): тиры, Pass XP, отметки Claim, сезон. Без Roblox API — гоняется под Lune
-- (tests/PassLogic.test.luau). Конфиг приходит параметром (PassConfig в игре, свой в тестах).
--
-- Модель (как в RA 10): тир 1 открыт сразу; тир N открыт при xp >= (N−1)·XpPerTier; полоса — xp внутри тира.
-- Отметки Claim — строки-маски "0101…" длиной Tiers (DataStore-безопасно, без разреженных числовых ключей).
-- Премиум выдаёт уже открытые тиры задним числом: их награды PASS сразу становятся claimable.

export type Cfg = { Tiers: number, XpPerTier: number, Track: { { free: any?, prem: any? } } }
export type State = { season: number, xp: number, premium: boolean, free: string, prem: string }

local PassLogic = {}

local function blank(n: number): string
	return string.rep("0", n)
end

-- Починка/сброс состояния из профиля. Другой сезон — всё с нуля (премиум тоже: пасс сезонный).
function PassLogic.sanitize(raw: any, cfg: Cfg, season: number): State
	local n = cfg.Tiers
	if type(raw) ~= "table" or raw.season ~= season then
		return { season = season, xp = 0, premium = false, free = blank(n), prem = blank(n) }
	end
	local function mask(m: any): string
		if type(m) ~= "string" then
			return blank(n)
		end
		m = string.gsub(m, "[^01]", "0")
		if #m < n then
			m ..= blank(n - #m)
		elseif #m > n then
			m = string.sub(m, 1, n)
		end
		return m
	end
	local xp = if type(raw.xp) == "number" and raw.xp == raw.xp then math.floor(raw.xp) else 0
	return {
		season = season,
		xp = math.clamp(xp, 0, PassLogic.maxXp(cfg)),
		premium = raw.premium == true,
		free = mask(raw.free),
		prem = mask(raw.prem),
	}
end

function PassLogic.maxXp(cfg: Cfg): number
	return (cfg.Tiers - 1) * cfg.XpPerTier
end

-- Открытый тир (1…Tiers).
function PassLogic.tier(xp: number, cfg: Cfg): number
	return math.clamp(1 + xp // cfg.XpPerTier, 1, cfg.Tiers)
end

-- XP внутри текущего тира и доля 0…1 (на последнем тире — полная полоса).
function PassLogic.progress(xp: number, cfg: Cfg): (number, number)
	if PassLogic.tier(xp, cfg) >= cfg.Tiers then
		return cfg.XpPerTier, 1
	end
	local into = xp % cfg.XpPerTier
	return into, into / cfg.XpPerTier
end

-- Начислить XP (≥ 0). Возвращает (сколько реально добавлено, новых открытых тиров).
function PassLogic.addXp(s: State, amount: number, cfg: Cfg): (number, number)
	if type(amount) ~= "number" or amount ~= amount or amount <= 0 then
		return 0, 0
	end
	local before = PassLogic.tier(s.xp, cfg)
	local nx = math.min(PassLogic.maxXp(cfg), s.xp + math.floor(amount))
	local added = nx - s.xp
	s.xp = nx
	return added, PassLogic.tier(nx, cfg) - before
end

-- Купить тиры: +n целых тиров (остаток XP внутри тира сохраняется; на последнем тире — до потолка).
function PassLogic.addTiers(s: State, n: number, cfg: Cfg): number
	return (PassLogic.addXp(s, n * cfg.XpPerTier, cfg))
end

function PassLogic.isClaimed(mask: string, t: number): boolean
	return string.sub(mask, t, t) == "1"
end

local function mark(mask: string, t: number): string
	return string.sub(mask, 1, t - 1) .. "1" .. string.sub(mask, t + 1)
end

-- Состояние ячейки: "claimed" | "claimable" | "locked" (тир не открыт) | "pass" (PASS без премиума) | "none".
function PassLogic.cell(s: State, t: number, track: string, cfg: Cfg): string
	local row = cfg.Track[t]
	local reward = row and (if track == "prem" then row.prem else row.free)
	if not reward then
		return "none"
	end
	local claimed = PassLogic.isClaimed(if track == "prem" then s.prem else s.free, t)
	if claimed then
		return "claimed"
	end
	if t > PassLogic.tier(s.xp, cfg) then
		return "locked"
	end
	if track == "prem" and not s.premium then
		return "pass"
	end
	return "claimable"
end

-- Забрать награду: проверка + отметка. Возвращает награду из конфига или nil и причину.
function PassLogic.claim(s: State, t: number, track: string, cfg: Cfg): (any?, string?)
	if type(t) ~= "number" or t ~= math.floor(t) or t < 1 or t > cfg.Tiers then
		return nil, "bad"
	end
	if track ~= "free" and track ~= "prem" then
		return nil, "bad"
	end
	local st = PassLogic.cell(s, t, track, cfg)
	if st ~= "claimable" then
		return nil, st
	end
	if track == "prem" then
		s.prem = mark(s.prem, t)
	else
		s.free = mark(s.free, t)
	end
	local row = cfg.Track[t]
	return if track == "prem" then row.prem else row.free, nil
end

-- Сколько наград можно забрать сейчас (бейдж дока). premiumAsIf — посчитать так, будто пасс куплен
-- (текст «claim the N you already earned»).
function PassLogic.countClaimable(s: State, cfg: Cfg, premiumAsIf: boolean?): number
	local n = 0
	local tier = PassLogic.tier(s.xp, cfg)
	for t = 1, tier do
		local row = cfg.Track[t]
		if row and row.free and not PassLogic.isClaimed(s.free, t) then
			n += 1
		end
		if row and row.prem and (s.premium or premiumAsIf) and not PassLogic.isClaimed(s.prem, t) then
			n += 1
		end
	end
	return n
end

-- Только PASS-награды открытых тиров, ещё не забранные (для текста витрины до покупки).
function PassLogic.earnedPrem(s: State, cfg: Cfg): number
	local n = 0
	for t = 1, PassLogic.tier(s.xp, cfg) do
		local row = cfg.Track[t]
		if row and row.prem and not PassLogic.isClaimed(s.prem, t) then
			n += 1
		end
	end
	return n
end

-- Процент «скидки» пака тиров против поштучной покупки (RA: «SAVE 31%»).
function PassLogic.savePct(packPrice: number, packTiers: number, singlePrice: number): number
	if singlePrice <= 0 or packTiers <= 0 then
		return 0
	end
	return math.floor((1 - packPrice / (packTiers * singlePrice)) * 100)
end

return PassLogic
