--!strict
-- Store (coder-systems): клиентский кэш серверных данных для UI (единственный источник для ui на клиенте).
-- Подписывается на Zap: PlayerDataSync, LeaderboardSync, ShopReply. UI читает Store.Data / Store.Leaderboards и
-- слушает сигналы; ничего не меняет сам — действия идут через RunClient (BuyBoard и т.д.).
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Signal = require(ReplicatedStorage:WaitForChild("Packages"):WaitForChild("Signal"))
local Net = require(script.Parent.Parent:WaitForChild("net"):WaitForChild("NetClient"))

export type Record = { zone: number, bestDistance: number, bestTime: number, finished: boolean, bestCash: number, bestCombo: number }
export type Data = {
	cash: number,
	equippedBoard: string,
	ownedBoards: { string },
	unlockedZones: number,
	vip: boolean,
	cashX2: boolean,
	records: { Record },
	dailyStreak: number,
	dailyNextAt: number,
	totalRuns: number,
}
-- v4: рейтинг упорядочен по bestCash (лучший заезд по деньгам), затем bestCombo (очки × множитель)
export type Entry = { userId: number, name: string, distance: number, time: number, finished: boolean, bestCash: number, bestCombo: number }
export type Reply = { action: string, ok: boolean, error: string?, id: string?, amount: number? }

local Store = {}
Store.Data = nil :: Data?
Store.Leaderboards = {} :: { [number]: { Entry } }
Store.DataChanged = Signal.new() -- (data)
Store.LeaderboardChanged = Signal.new() -- (zone, entries)
Store.ShopReply = Signal.new() -- (reply)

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

function Store.Owns(boardId: string): boolean
	local d = Store.Data
	return d ~= nil and table.find(d.ownedBoards, boardId) ~= nil
end

function Store.Unlocked(zone: number): boolean
	local d = Store.Data
	return zone == 1 or (d ~= nil and zone <= d.unlockedZones)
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
	Net.ShopReply.On(function(v)
		if not v.ok then
			print(("[Shop] %s failed: %s %s"):format(v.action, tostring(v.error), tostring(v.id)))
		end
		Store.ShopReply:Fire(v)
	end)
end

return Store
