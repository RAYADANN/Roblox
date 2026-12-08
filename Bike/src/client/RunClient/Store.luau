--!strict
-- Store (coder-systems): клиентский кэш серверных данных для UI (единственный источник для ui на клиенте).
-- Подписывается на Zap: PlayerDataSync, LeaderboardSync, ShopReply. UI читает Store.Data / Store.Leaderboards и
-- слушает сигналы; ничего не меняет сам — действия идут через RunClient (BuyBike и т.д.).
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Signal = require(ReplicatedStorage:WaitForChild("Packages"):WaitForChild("Signal"))
local Net = require(script.Parent.Parent:WaitForChild("net"):WaitForChild("NetClient"))
local EconomyConfig = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("EconomyConfig"))

export type Record = { zone: number, bestDistance: number, bestTime: number, finished: boolean, bestCash: number, bestCombo: number, bestStyle: number }
export type Equip = { slot: string, id: string }
export type BikeCustom = { bike: string, graphic: string, edgeColor: string, bindings: string, sticker: string }
export type CasePity = { caseId: string, left: number, every: number } -- v4: left = открытий до гарантированного Epic+
export type Data = {
	cash: number,
	equippedBike: string,
	ownedBikes: { string },
	unlockedZones: number,
	vip: boolean,
	cashX2: boolean,
	records: { Record },
	dailyStreak: number,
	dailyNextAt: number,
	totalRuns: number,
	-- v3
	level: number,
	xp: number, -- внутри уровня
	xpNext: number, -- 0 = максимальный уровень
	bestStyle: number,
	reviveTokens: number,
	items: { string },
	equipped: { Equip },
	bikeCustom: { BikeCustom },
	casePity: { CasePity }, -- v4
	xpX2: boolean, -- v5: пропуск x2 XP
	starterPack: boolean, -- v5: Starter Pack куплен (спрятать)
	bundles: { string }, -- v5: купленные наборы (спрятать / OWNED)
	offerEndsAt: number?, -- offers_onboarding: конец Limited Offer (unix, ServerTimeNow), 0 = нет оффера
	groupReward: boolean?, -- group-reward: доска за группу уже получена
	starts: { number }?, -- play_unlocks: открыто стартов по картам (индекс = карта), порядок EconomyConfig.StartUnlocks
	race: { races: number, wins: number, podiums: number, bestTime: number }?, -- race (14.11): статистика гонок (bestTime 0 = нет)
}
export type CaseItem = { id: string, rarity: string, isNew: boolean, refund: number }
export type CaseResult = { caseId: string, source: string, ok: boolean, error: string?, spent: number, refund: number, items: { CaseItem } }
export type PodiumEntry = { rank: number, userId: number, name: string, style: number, gear: { Equip }, bike: string, custom: BikeCustom }
-- v4: рейтинг упорядочен по bestCash (лучший заезд по деньгам), затем bestCombo (очки × множитель)
export type Entry = { userId: number, name: string, distance: number, time: number, finished: boolean, bestCash: number, bestCombo: number, bestStyle: number }
export type Reply = { action: string, ok: boolean, error: string?, id: string?, amount: number? }

local Store = {}
Store.Data = nil :: Data?
Store.Leaderboards = {} :: { [number]: { Entry } }
Store.DataChanged = Signal.new() -- (data)
Store.LeaderboardChanged = Signal.new() -- (zone, entries)
Store.ShopReply = Signal.new() -- (reply)
-- v3
Store.Podiums = {} :: { [string]: { PodiumEntry } } -- "Server" | "AllTime"
Store.LevelUp = Signal.new() -- ({level, cash, items})
Store.CaseResult = Signal.new() -- (CaseResult)
Store.PodiumChanged = Signal.new() -- (kind, entries)

function Store.OwnsItem(id: string): boolean
	local d = Store.Data
	return d ~= nil and table.find(d.items, id) ~= nil
end

-- Надетый предмет слота (Head/Face/Back/Hands/Neck/Trail/Landing/UberFx/CrashFinisher) или "".
function Store.EquippedIn(slot: string): string
	local d = Store.Data
	if d then
		for _, e in d.equipped do
			if e.slot == slot then
				return e.id
			end
		end
	end
	return ""
end

-- v4: открытий до гарантированного Epic+ в кейсе (1 = следующее) и период; nil — данных ещё нет.
function Store.CasePity(caseId: string): (number?, number?)
	local d = Store.Data
	if d and d.casePity then
		for _, p in d.casePity do
			if p.caseId == caseId then
				return p.left, p.every
			end
		end
	end
	return nil, nil
end

function Store.BikeCustom(bikeId: string): BikeCustom
	local d = Store.Data
	if d then
		for _, c in d.bikeCustom do
			if c.bike == bikeId then
				return c
			end
		end
	end
	return { bike = bikeId, graphic = "", edgeColor = "", bindings = "", sticker = "" }
end

function Store.Record(zone: number): Record?
	local d = Store.Data
	if d then
		for _, r in d.records do
			if r.zone == zone then
				return r
			end
		end
	end
	return nil
end

function Store.Owns(bikeId: string): boolean
	local d = Store.Data
	return d ~= nil and table.find(d.ownedBikes, bikeId) ~= nil
end

function Store.Unlocked(zone: number): boolean
	local d = Store.Data
	return EconomyConfig.ZoneOpen(zone, if d then d.unlockedZones else 1)
end

-- play_unlocks: сколько первых стартов карты открыто (как DataService.StartsOpen на сервере).
function Store.StartsOpen(zone: number): number
	local d = Store.Data
	local n = if d and d.starts then d.starts[zone] else nil
	return math.max(n or 0, EconomyConfig.DefaultStarts(zone))
end

function Store.StartOpen(zone: number, line: string): boolean
	return Store.Unlocked(zone) and EconomyConfig.StartOpen(zone, line, Store.StartsOpen(zone))
end

function Store.Start()
	Net.PlayerDataSync.On(function(v)
		Store.Data = v :: any
		Store.DataChanged:Fire(v)
	end)
	Net.LeaderboardSync.On(function(v)
		Store.Leaderboards[v.zone] = v.entries :: any
		Store.LeaderboardChanged:Fire(v.zone, v.entries)
	end)
	Net.LevelUp.On(function(v)
		Store.LevelUp:Fire(v)
	end)
	Net.CaseResult.On(function(v)
		Store.CaseResult:Fire(v)
	end)
	Net.PodiumSync.On(function(v)
		Store.Podiums[v.kind] = v.entries :: any
		Store.PodiumChanged:Fire(v.kind, v.entries)
	end)
	Net.ShopReply.On(function(v)
		if not v.ok then
			print(("[Shop] %s failed: %s %s"):format(v.action, tostring(v.error), tostring(v.id)))
		end
		Store.ShopReply:Fire(v)
	end)
end

return Store
