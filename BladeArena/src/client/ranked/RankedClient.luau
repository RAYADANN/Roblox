--!strict
-- Клиент Ranked (UI v4 этап 8): состояние из RankedSync / RankedBoard / RankedEvent + запросы. UI читает только отсюда.
-- Ничего не решает сам: Elo, пороги, Claim, очередь проверяет сервер (RankedServer).

local HttpService = game:GetService("HttpService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Signal = require(ReplicatedStorage.Packages.Signal)
local Zap = require(script.Parent.Parent.net.NetClient)

export type State = { loaded: boolean, [string]: any } -- поля — RankedServer.sync (season, elo, best, free, pass, q …)
export type Board = { entries: { { userId: number, name: string, elo: number } }, updatedAt: number, source: string }

local RankedClient = {}

RankedClient.Changed = Signal.new() -- (state)
RankedClient.BoardChanged = Signal.new() -- (board)
RankedClient.Event = Signal.new() -- (kind, payload): match | claimed | questClaimed | claimFail | denied | started | moved

local state: State = { loaded = false }
local board: Board? = nil

function RankedClient.getState(): State
	return state
end

function RankedClient.getBoard(): Board?
	return board
end

local function send(action: string, arg: string?)
	Zap.RankedRequest.Fire({ action = action, arg = arg or "" })
end

function RankedClient.request()
	send("sync")
end
function RankedClient.requestBoard()
	send("board")
end
function RankedClient.queue()
	send("queue")
end
function RankedClient.cancel()
	send("cancel")
end
function RankedClient.claim(track: string, i: number)
	send("claim", track .. ":" .. tostring(i))
end
function RankedClient.claimQuest(id: string)
	send("quest", id)
end

local function decode(json: string): any
	local ok, v = pcall(HttpService.JSONDecode, HttpService, json)
	return if ok then v else nil
end

-- JSON превращает ключи-строки "1" в строки (как в профиле) — так и задумано; числа остаются числами.
function RankedClient.start()
	Zap.RankedSync.On(function(msg)
		local v = decode(msg.json)
		if type(v) == "table" then
			v.loaded = true
			state = v
			RankedClient.Changed:Fire(state)
		end
	end)
	Zap.RankedBoard.On(function(msg)
		local v = decode(msg.json)
		if type(v) == "table" then
			board = v
			RankedClient.BoardChanged:Fire(v)
		end
	end)
	Zap.RankedEvent.On(function(msg)
		RankedClient.Event:Fire(msg.kind, decode(msg.json) or {})
	end)
	-- покупка Ranked Pass (вид "rp:*" экономики) — перечитать состояние
	task.spawn(function()
		local econ = script.Parent.Parent:FindFirstChild("economy")
		local mod = econ and econ:FindFirstChild("EconomyClient")
		if mod and mod:IsA("ModuleScript") then
			local ok, ec = pcall(require, mod)
			if ok and ec and ec.Result then
				ec.Result:Connect(function(r: any)
					if type(r) == "table" and type(r.offer) == "string" and string.sub(r.offer, 1, 3) == "rp:" then
						send("sync")
					end
				end)
			end
		end
	end)
	send("sync")
	send("board")
end

return RankedClient
