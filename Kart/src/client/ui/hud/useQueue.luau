--!nonstrict
-- useQueue (coder flow 07.11): the PLAY button's queue state for the lobby HUD. Server truth = Player attribute
-- Queued (RoundService/Lobby); the button sends Zap JoinMatch / LeaveQueue (pressing again leaves the queue).
-- Returns { queued, label, toggle }: label "PLAY!" | "IN QUEUE" (lobby phase, the match starts soon) |
-- "JOINING…" (a match is running and has a bot seat: RoundService/MidJoin swaps you in) | "WAITING…" (no bot
-- seat / podium: you go into the next one). Story (no game): only prints.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local React = require(ReplicatedStorage:WaitForChild("Packages").React)
local FxClock = require(script.Parent.Parent.util.FxClock)
local World = require(script.Parent.Parent.Parent:WaitForChild("Hud"):WaitForChild("World"))

local Net = nil
local function net()
	if Net == nil then
		local ok, m = pcall(function()
			return require(script.Parent.Parent.Parent:WaitForChild("net"):WaitForChild("NetClient"))
		end)
		Net = ok and m or false
	end
	return Net
end

local function read()
	local queued = World.PlayerAttr("Queued") == true
	local phase = World.Attr("MatchPhase")
	local label = "PLAY!"
	if queued then
		if phase == "Lobby" then
			label = "IN QUEUE"
		elseif (World.Attr("MatchBots") or 0) > 0 and phase ~= "Podium" then
			label = "JOINING…" -- coder 07.11: a bot seat is free → the server swaps us in now (Play) / on GO
		else
			label = "WAITING…" -- 8 live players (or the podium): the next match
		end
	end
	return queued, label
end

local function useQueue()
	local q0, l0 = read()
	local st, setSt = React.useState({ queued = q0, label = l0 })
	React.useEffect(function()
		local acc = 0
		return FxClock.add(function(_, dt)
			acc += dt
			if acc < 0.15 then
				return
			end
			acc = 0
			local q, l = read()
			setSt(function(old)
				if old.queued == q and old.label == l then
					return old
				end
				return { queued = q, label = l }
			end)
		end)
	end, {})
	local toggle = React.useCallback(function()
		local n = not World.IsMock() and Players.LocalPlayer and net()
		if not n then
			print("[Lobby] PLAY pressed (story)")
			return
		end
		if World.PlayerAttr("Queued") == true then
			n.LeaveQueue.Fire()
		else
			n.JoinMatch.Fire()
		end
	end, {})
	return { queued = st.queued, label = st.label, toggle = toggle }
end

return useQueue
