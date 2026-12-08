--!nonstrict
-- PlayerState (client, coder 05.11, stack stage 2): last PlayerDataSync snapshot from the server (Zap, net.zap).
-- Source of truth is the server PlayerData; this is a read-only copy for the UI (stage 3: React reads it from here).
--   PlayerState.Get() -> { coins, vip, equippedKart, ownedKarts, ownedKillFx, ownedCards, deck: { string },
--     equippedKillFx, kills, matches }?  (net.zap PlayerDataSync; read-only, clone before editing)
--   PlayerState.Changed:Connect(function(state) ... end)
local Net = require(script.Parent:WaitForChild("net"):WaitForChild("NetClient"))

local PlayerState = {}
local changed = Instance.new("BindableEvent")
PlayerState.Changed = changed.Event

local current = nil

function PlayerState.Get()
	return current
end

Net.PlayerDataSync.On(function(v)
	current = v
	changed:Fire(v)
end)

return PlayerState
