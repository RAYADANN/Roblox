--!strict
-- Tutorial (coder/ui, 11.11 — lead decision, Daniil «обучение — коротко»): the first-run tutorial = 4 context hints right on
-- the track, one at a time, no separate level, no time slow-down, controls never blocked.
--   1 TURN   — shown from the start of a run; done when the rider has leaned onto both edges (|edge| ≥ EdgeDeg each side).
--   2 JUMP   — shown when a kicker (tag `Ramp`) is ahead within reach (or FallbackJump s after step 1); done on the first
--              jump (Ride event Pop = ollie, or Takeoff off a ramp).
--   3 TRICK  — shown in the air of a real jump (after Pop / ramp Takeoff, until landing); done on the first spin ring,
--              grab, or a landed Air trick that is not a plain Ollie / Air.
--   4 BOOST  — shown when the Hype meter is full for the first time (Ride.HypeChanged uberReady); done on Boost / Uber.
-- An action done before its hint shows still counts (no hint for what the player already does). One hint at a time:
-- priority 3 (air moment is short) > 4 > 1 > 2. All four done → SettingsStore TutorialDone = true → RunClient/Settings
-- saves it to the profile (Data.TutorialDone via Net.SaveSettings). Settings «Show tutorial again» sets it false →
-- everything starts over on the next run. Steps done are per session (rejoin before finishing = start from step 1).
-- API (UI reads it through ui/Bridge.Tutorial): Tutorial.Step() → 1..4 | nil, Tutorial.Changed(step?) ,
--   Tutorial.Completed(step) (just done — the hint plays its «nice» pop), Tutorial.Active(), Tutorial.Reset(), Start().
-- Studio dev: workspace attribute `TutorialDevStep` = 1..4 forces that hint (ignores the flag and the conditions), nil = off.
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local CollectionService = game:GetService("CollectionService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Signal = require(ReplicatedStorage:WaitForChild("Packages"):WaitForChild("Signal"))
local TrickCfg = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("TrickConfig"))

local Tutorial = {}
Tutorial.Changed = Signal.new() -- (step: number?)
Tutorial.Completed = Signal.new() -- (step: number)

Tutorial.CONFIG = {
	Tick = 0.1, -- s between checks (no per-frame work)
	EdgeDeg = 10, -- ° of lean onto an edge that counts as «turned» (EdgeMaxDeg = 55 at full input)
	RampScan = 0.25, -- s between kicker scans (~900 tagged parts)
	RampAheadMin = 18, -- studs: closer than this is too late to read the hint
	RampAheadTime = 3.2, -- s of travel ahead (at the current speed) where a kicker shows the JUMP hint …
	RampAheadMax = 260, -- … capped, studs
	RampAheadFloor = 80, -- … at low speed still this far
	RampSide = 34, -- studs: max sideways offset of the kicker from the travel line
	RampHeight = 70, -- studs: max height difference
	FallbackJump = 10, -- s after TURN is done with no kicker seen → show JUMP anyway (an ollie works anywhere)
	MinRunTime = 0.6, -- s into the run before the first hint (the drop-in camera settles)
	Sfx = "ExclaimNice", -- Audio/Sfx key on a step done (quiet)
	SfxVolume = 0.6,
}

local player = Players.LocalPlayer
local client = script.Parent

local Ride: any = nil
local RunClient: any = nil
local store: any = nil
local Sfx: any = nil

local done = { false, false, false, false }
local current: number? = nil
local seenLeft, seenRight = false, false
local airJump = false -- this air started with a jump (Pop / ramp Takeoff)
local hypeFull = false
local rampAhead = false
local rampScanAt = 0
local turnDoneAt = -1
local lastPos: Vector3? = nil
local travel = Vector3.new(0, 0, -1)
local started = false

local function flagDone(): boolean
	-- before the profile arrives SettingsStore says true (default) → nothing shows to a veteran by mistake
	local v = if store then store.get("TutorialDone") else player:GetAttribute("Setting_TutorialDone")
	return v ~= false
end

local function devStep(): number?
	if not RunService:IsStudio() then
		return nil
	end
	local n = tonumber(workspace:GetAttribute("TutorialDevStep"))
	return if n and n >= 1 and n <= 4 then math.floor(n) else nil
end

local function setCurrent(step: number?)
	if step ~= current then
		current = step
		Tutorial.Changed:Fire(step)
	end
end

local function complete(step: number)
	if done[step] then
		return
	end
	done[step] = true
	if flagDone() then
		return
	end
	if current == step then
		Tutorial.Completed:Fire(step)
		if Sfx then
			pcall(Sfx.Play, Tutorial.CONFIG.Sfx, { volume = Tutorial.CONFIG.SfxVolume })
		end
	end
	if step == 1 then
		turnDoneAt = os.clock()
	end
	if done[1] and done[2] and done[3] and done[4] then
		print("[Tutorial] all 4 steps done — TutorialDone = true")
		if store then
			store.set("TutorialDone", true)
		else
			player:SetAttribute("Setting_TutorialDone", true)
		end
	end
end

local function resetRun()
	seenLeft, seenRight, airJump, hypeFull, rampAhead = false, false, false, false, false
	lastPos = nil
	if done[1] then
		turnDoneAt = os.clock() -- a new run: the JUMP fallback counts from the start again
	end
end

-- a kicker ahead on the travel line, within reach (scan ~4 Hz)
local function scanRamps(root: BasePart, speed: number)
	local C = Tutorial.CONFIG
	local now = os.clock()
	if now < rampScanAt then
		return
	end
	rampScanAt = now + C.RampScan
	local reach = math.clamp(speed * C.RampAheadTime, C.RampAheadFloor, C.RampAheadMax)
	local pos = root.Position
	local found = false
	for _, p in CollectionService:GetTagged("Ramp") do
		if p:IsA("BasePart") then
			local rel = p.Position - pos
			if math.abs(rel.Y) <= C.RampHeight then
				local flat = Vector3.new(rel.X, 0, rel.Z)
				local ahead = flat:Dot(travel)
				if ahead >= C.RampAheadMin and ahead <= reach and (flat - travel * ahead).Magnitude <= C.RampSide then
					found = true
					break
				end
			end
		end
	end
	rampAhead = found
end

local function pick(): number?
	local dev = devStep()
	if dev then
		return dev
	end
	if flagDone() or not (Ride and RunClient) then
		return nil
	end
	if RunClient.Phase() ~= "Riding" or not Ride.IsActive() then
		return nil
	end
	local s = Ride.GetState()
	if s.time < Tutorial.CONFIG.MinRunTime then
		return nil
	end
	local char = player.Character
	local root = char and char:FindFirstChild("HumanoidRootPart") :: BasePart?
	if root then
		local p = root.Position
		if lastPos then
			local d = Vector3.new(p.X - lastPos.X, 0, p.Z - lastPos.Z)
			if d.Magnitude > 0.5 then
				travel = d.Unit
			end
		end
		lastPos = p
	end
	-- step 1 progress (lean onto each edge)
	local edge = tonumber(s.edge) or 0
	if not s.airborne then
		if edge >= Tutorial.CONFIG.EdgeDeg then
			seenRight = true
		elseif edge <= -Tutorial.CONFIG.EdgeDeg then
			seenLeft = true
		end
		if seenLeft and seenRight then
			complete(1)
		end
		airJump = false
	end
	if (tonumber(s.hype) or 0) >= TrickCfg.HypeMax - 1e-3 then
		hypeFull = true
	end
	if not done[3] and s.airborne and airJump then
		return 3
	end
	if not done[4] and hypeFull and not s.airborne then
		return 4
	end
	if not done[1] then
		return 1
	end
	if not done[2] and not s.airborne then
		if current == 2 then
			return 2 -- once shown, it stays until the jump (no flicker when the kicker passes the scan window)
		end
		if root then
			scanRamps(root, s.speed)
		end
		if rampAhead or (turnDoneAt > 0 and os.clock() - turnDoneAt >= Tutorial.CONFIG.FallbackJump) then
			return 2
		end
	end
	return nil
end

local function onRideEvent(kind: string, value: any)
	if kind == "Pop" or (kind == "Takeoff" and value == true) then
		airJump = true
		complete(2)
	elseif kind == "SpinRing" or kind == "Grab" then
		complete(3)
	elseif kind == "UberStart" then
		complete(4)
	elseif kind == "Landed" or kind == "Land" then
		airJump = false
	end
end

function Tutorial.Step(): number?
	return current
end

function Tutorial.Active(): boolean
	return devStep() ~= nil or not flagDone()
end

-- Settings «Show tutorial again»: clear the flag (saved) and the steps of this session.
function Tutorial.Reset()
	done = { false, false, false, false }
	resetRun()
	turnDoneAt = -1
	if store then
		store.set("TutorialDone", false)
	else
		player:SetAttribute("Setting_TutorialDone", false)
	end
end

function Tutorial.Start()
	if started then
		return
	end
	started = true
	local okR, ride = pcall(function()
		return require(client:WaitForChild("Ride", 10) :: ModuleScript) :: any
	end)
	Ride = if okR then ride else nil
	local okC, rc = pcall(function()
		return require(client:WaitForChild("RunClient", 10) :: ModuleScript) :: any
	end)
	RunClient = if okC then rc else nil
	local okS, st = pcall(function()
		local ui = client:WaitForChild("ui", 10) :: Instance
		return require(ui:WaitForChild("SettingsStore", 10) :: ModuleScript) :: any
	end)
	store = if okS then st else nil
	local okA, sfx = pcall(function()
		local audio = client:WaitForChild("Audio", 10) :: Instance
		return require(audio:WaitForChild("Sfx", 10) :: ModuleScript) :: any
	end)
	Sfx = if okA then sfx else nil
	if not (Ride and RunClient) then
		warn("[Tutorial] Ride / RunClient missing — tutorial off")
		return
	end
	Ride.Event:Connect(onRideEvent)
	Ride.Trick:Connect(function(info: any)
		if type(info) == "table" and info.kind == "Air" and info.name ~= "Ollie" and info.name ~= "Air" then
			complete(3)
		end
	end)
	Ride.Boost:Connect(function(on: boolean)
		if on then
			complete(4)
		end
	end)
	Ride.HypeChanged:Connect(function(info: any)
		if type(info) == "table" and info.uberReady == true then
			hypeFull = true
		end
	end)
	RunClient.RunStarted:Connect(resetRun)
	if store and store.changed then
		store.changed:Connect(function(key: string, value: any)
			if key == "TutorialDone" and value == false then
				done = { false, false, false, false }
				turnDoneAt = -1
				resetRun()
			end
		end)
	end
	task.spawn(function()
		while true do
			local ok, step = pcall(pick)
			if not ok then
				warn("[Tutorial]", step)
				step = nil
			end
			setCurrent(step)
			task.wait(Tutorial.CONFIG.Tick)
		end
	end)
end

return Tutorial
