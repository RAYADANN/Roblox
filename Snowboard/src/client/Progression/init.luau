--!strict
-- Progression (client, progression 11.11): данные заданий, наград за время и табло лобби для ui + счётчики заезда.
--   Счётчики заезда (то, чего нет в RunEnd): Ride.Event "Landed" (флипы, спин, грэбы ≥ GrabMinTime, Uber, полёт, чистые
--   приземления), "GrindEnd" (перила), "Takeoff"(ramp) рядом с Ramp Size=XL → XL-прыжок при приземлении. Сброс на
--   RunClient.RunStarted (возрождение не сбрасывает). На RunResult (тот же runId) → Zap QuestRunStats.
--   Для ui (через ui/hud/ProgressionHost):
--     Progression.Quests() → { quests, dayEndsAt, weekEndsAt }?   Progression.QuestsChanged (Signal)
--     Progression.QuestDone (Signal: Quest)                          — всплывашка QUEST COMPLETE
--     Progression.Playtime() → { seconds (сессии), at, claimed, dayEndsAt (не используется) }?  Progression.PlaytimeChanged (Signal)
--     Progression.ClaimPlaytime(id)
--     Progression.Board(kind "Spenders"|"Played") → entries          Progression.BoardChanged (Signal: kind)
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local CollectionService = game:GetService("CollectionService")
local Players = game:GetService("Players")

local Signal = require(ReplicatedStorage:WaitForChild("Packages"):WaitForChild("Signal")) :: any
local TrickConfig = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("TrickConfig"))
local client = script.Parent
local Net = require(client:WaitForChild("net"):WaitForChild("NetClient")) :: any

local Progression = {}
Progression.QuestsChanged = Signal.new()
Progression.QuestDone = Signal.new()
Progression.PlaytimeChanged = Signal.new()
Progression.BoardChanged = Signal.new()

local quests: any = nil
local playtime: any = nil
local boards: { [string]: { any } } = { Spenders = {}, Played = {} }

function Progression.Quests()
	return quests
end
function Progression.Playtime()
	return playtime
end
function Progression.Board(kind: string): { any }
	return boards[kind] or {}
end

local lastClaim = 0
function Progression.ClaimPlaytime(id: string)
	if os.clock() - lastClaim < 0.3 then
		return
	end
	lastClaim = os.clock()
	Net.ClaimPlaytime.Fire(id)
end

-- ── счётчики заезда ───────────────────────────────────────────────────────────────────────────────────────
type Stats = { ubers: number, flips: number, grabs: { [string]: number }, rails: number, xl: number, airMax: number, spinMax: number, clean: number }
local stats: Stats
local xlPending = false
local XL_REACH = 40 -- studs от края XL-трамплина до корня на отрыве

local function reset()
	stats = { ubers = 0, flips = 0, grabs = {}, rails = 0, xl = 0, airMax = 0, spinMax = 0, clean = 0 }
	xlPending = false
end
reset()

local xlParts: { BasePart } = {}
local xlAt = -math.huge
local function nearXL(): boolean
	local char = Players.LocalPlayer.Character
	local root = char and char:FindFirstChild("HumanoidRootPart") :: BasePart?
	if not root then
		return false
	end
	if os.clock() - xlAt > 30 then -- кэш XL-трамплинов (их сотни среди Ramp; стриминг догружает)
		xlAt = os.clock()
		table.clear(xlParts)
		for _, r in CollectionService:GetTagged("Ramp") do
			if r:IsA("BasePart") and r:GetAttribute("Size") == "XL" then
				table.insert(xlParts, r)
			end
		end
	end
	for _, r in xlParts do
		if r.Parent then
			local rel = r.CFrame:PointToObjectSpace(root.Position)
			local h = r.Size / 2 + Vector3.new(XL_REACH, XL_REACH, XL_REACH)
			if math.abs(rel.X) <= h.X and math.abs(rel.Y) <= h.Y and math.abs(rel.Z) <= h.Z then
				return true
			end
		end
	end
	return false
end

local function onLanded(air: any)
	if type(air) ~= "table" then
		return
	end
	local flip = math.abs(tonumber(air.flip) or 0)
	stats.flips += math.floor(flip / (2 * math.pi) + 0.25)
	local spin = math.deg(math.abs(tonumber(air.spin) or 0))
	stats.spinMax = math.max(stats.spinMax, math.floor(spin / 180 + 0.25) * 180)
	local minHold = tonumber((TrickConfig :: any).GrabMinTime) or 0.2
	for name, t in (if type(air.grabs) == "table" then air.grabs else {}) do
		if type(name) == "string" and (tonumber(t) or 0) >= minHold then
			stats.grabs[name] = (stats.grabs[name] or 0) + 1
		end
	end
	if type(air.ubers) == "table" then
		stats.ubers += #air.ubers
	end
	local t = tonumber(air.airTime) or 0
	stats.airMax = math.max(stats.airMax, t)
	if air.quality == "Clean" then
		stats.clean += 1
	end
	if xlPending and t >= 0.8 then
		stats.xl += 1
	end
	xlPending = false
end

local function onRideEvent(kind: string, value: any)
	if kind == "Landed" and type(value) == "table" then
		onLanded(value.air)
	elseif kind == "Takeoff" then
		xlPending = value == true and nearXL()
	elseif kind == "GrindEnd" and type(value) == "table" then
		if (tonumber(value.time) or 0) >= 0.3 then
			stats.rails += 1
		end
	elseif kind == "Crash" then
		xlPending = false
	end
end

local function send(runId: number)
	local grabs = {}
	for name, n in stats.grabs do
		if #grabs < 8 then
			table.insert(grabs, { name = string.sub(name, 1, 16), n = math.clamp(n, 0, 65535) })
		end
	end
	local function u16(x: number): number
		return math.clamp(math.floor(x), 0, 65535)
	end
	Net.QuestRunStats.Fire({
		runId = runId,
		ubers = u16(stats.ubers),
		flips = u16(stats.flips),
		grabs = grabs,
		rails = u16(stats.rails),
		xl = u16(stats.xl),
		airMax = stats.airMax,
		spinMax = u16(stats.spinMax),
		clean = u16(stats.clean),
	})
end

local started = false
function Progression.Start()
	if started then
		return
	end
	started = true
	Net.QuestSync.On(function(v)
		quests = v
		Progression.QuestsChanged:Fire(v)
	end)
	Net.QuestDone.On(function(q)
		Progression.QuestDone:Fire(q)
	end)
	Net.PlaytimeState.On(function(v)
		playtime = v
		Progression.PlaytimeChanged:Fire(v)
	end)
	Net.StatBoardSync.On(function(v)
		boards[v.kind] = v.entries
		Progression.BoardChanged:Fire(v.kind)
	end)
	Net.RunResult.On(function(v)
		send(v.runId)
		reset()
	end)
	task.spawn(function()
		local ok, RunClient = pcall(function()
			return require(client:WaitForChild("RunClient")) :: any
		end)
		if ok then
			RunClient.RunStarted:Connect(reset)
		end
		local okR, Ride = pcall(function()
			return require(client:WaitForChild("Ride")) :: any
		end)
		if okR and Ride.Event then
			Ride.Event:Connect(onRideEvent)
		else
			warn("[Progression] Ride not loaded — trick quests will not count")
		end
	end)
end

return Progression
