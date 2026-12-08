--!strict
-- RateLimit (coder-systems): анти-спам запросов C→S. Allow(player, key, interval) → true, если прошло ≥ interval.
local Players = game:GetService("Players")

local RateLimit = {}

local last: { [Player]: { [string]: number } } = {}

function RateLimit.Allow(player: Player, key: string, interval: number): boolean
	local t = last[player]
	if not t then
		t = {}
		last[player] = t
	end
	local now = os.clock()
	local prev = t[key]
	if prev and now - prev < interval then
		return false
	end
	t[key] = now
	return true
end

Players.PlayerRemoving:Connect(function(p)
	last[p] = nil
end)

return RateLimit
