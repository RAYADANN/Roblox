--!nonstrict
-- LeaderboardData (shared, client reader, flow 07.11): the data source for the lobby leaderboard boards
-- (builder makes the boards, ui the SurfaceGuis). Server side: ServerScriptService.Server.Leaderboards.
--   LeaderboardData.Boards                → { "Kills", "Wins", "Played", "BucksSpent" }
--   LeaderboardData.Get(board)            → { { rank, userId, name, value } } best first (max 10), {} before the 1st refresh
--   LeaderboardData.OnChanged(fn) → disconnect()   fn() after every server refresh (~60 s)
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local LeaderboardData = {}
LeaderboardData.Boards = { "Kills", "Wins", "Played", "BucksSpent" }

local function root(): Instance?
	return ReplicatedStorage:FindFirstChild("Leaderboards")
end

function LeaderboardData.Get(board: string)
	local out = {}
	local r = root()
	local f = r and r:FindFirstChild(board)
	if not f then
		return out
	end
	for _, v in f:GetChildren() do
		local rank = tonumber(v.Name)
		if rank and v:IsA("IntValue") then
			table.insert(out, { rank = rank, userId = v:GetAttribute("UserId") or 0, name = v:GetAttribute("Name") or "?", value = v.Value })
		end
	end
	table.sort(out, function(a, b)
		return a.rank < b.rank
	end)
	return out
end

function LeaderboardData.OnChanged(fn: () -> ()): () -> ()
	local conn
	local function hook(r: Instance)
		conn = r:GetAttributeChangedSignal("UpdatedAt"):Connect(fn)
	end
	local r = root()
	if r then
		hook(r)
	else
		task.spawn(function()
			local rr = ReplicatedStorage:WaitForChild("Leaderboards", 60)
			if rr and conn == nil then
				hook(rr)
				fn()
			end
		end)
	end
	return function()
		if conn then
			conn:Disconnect()
		end
		conn = false
	end
end

return LeaderboardData
