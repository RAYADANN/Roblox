--!strict
-- Тест-хуки Ranked (только Studio): ServerScriptService.RankedDev (BindableFunction).
--   Invoke("place", place, count, kills)  — начислить Elo первому игроку как за ranked-матч (событие + синк + лидерборд)
--   Invoke("elo", value)                  — выставить Elo (и best, если выше)
--   Invoke("pass")                         — выдать Ranked Pass текущего сезона
--   Invoke("force")                        — следующий матч ranked при ≥ 1 в очереди
--   Invoke("board")                        — обновить лидерборд сейчас, вернуть JSON
--   Invoke("state")                        — JSON состояния первого игрока

local HttpService = game:GetService("HttpService")
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local ServerScriptService = game:GetService("ServerScriptService")

local RankedDev = {}

function RankedDev.start(server: any, matchMode: any, board: any)
	if not RunService:IsStudio() then
		return
	end
	local bf = Instance.new("BindableFunction")
	bf.Name = "RankedDev"
	bf.OnInvoke = function(cmd: string, a: any, b: any, c: any): any
		local player = Players:GetPlayers()[1]
		if cmd == "force" then
			matchMode.forceNextRanked()
			return "ok"
		elseif cmd == "board" then
			board.refreshNow()
			return HttpService:JSONEncode(board.get())
		end
		if not player then
			return "no player"
		end
		if cmd == "place" then
			local r = server.applyResult(player, tonumber(a) or 1, tonumber(b) or 8, tonumber(c) or 0, false)
			return if r then HttpService:JSONEncode(r) else "failed"
		elseif cmd == "elo" then
			local v = tonumber(a) or 0
			server.with(player, function(s)
				s.elo = v
				s.best = math.max(s.best, v)
			end)
			board.submit(player, v)
			server.sync(player)
			return "ok"
		elseif cmd == "pass" then
			server.with(player, function(s)
				s.passSeason = s.season
			end)
			server.sync(player)
			return "ok"
		elseif cmd == "state" then
			return HttpService:JSONEncode(server.state(player))
		end
		return "unknown"
	end
	bf.Parent = ServerScriptService
end

return RankedDev
