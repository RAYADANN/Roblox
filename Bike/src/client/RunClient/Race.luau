--!strict
-- Race (coder-ride race, GDD «Режимы игры v1 · RACE»; contracts «Race» → «RunClient.Race (для ui)»): the race on this
-- client. RunClient starts it with its dependencies and hands it the RunStart of a race; ui uses RunClient.Race.
--   RaceStart (S→C: raceId, goTime, slot, racers, gates) → Freeride closed, wait for the RunStart that follows it
--   (runId, startCFrame = my grid slot, goTime in the future, track) → on the slot, body held, input dropped →
--   Countdown 3-2-1 → GO (Ride.SetLocked(false)) → normal riding (Hype → BOOST, tricks, Ubers; combos bank into
--   RunClient's run → RunEnd at the finish = trick bonus) → gates in order (RunClient/RaceGates): passed →
--   RaceCheckpoint (C→S, the server re-checks); went round one → MissedChanged(true, gatePos) = MISSED CHECKPOINT +
--   arrow. Crash → short CLIENT-ONLY ragdoll (Crash.Begin, no RunCrashed, no Revive) ≤ RaceConfig.CrashTime →
--   respawn on the last passed gate, speed 0, Hype × HypeKeepOnCrash. R / Respawn() = the same at once.
--   Last gate (Finish) → Ride.ForceFinish → glide RaceConfig.FinishGlide → stand; RunClient sends RunEnd (finished);
--   Finished(myEntry) → RaceFinish → Results(v) (ui table) → Leave().
-- Freeride is untouched: nothing here runs until a RaceStart (or a RunStart with goTime in the future) arrives.
-- Player attributes set here (ui / vfx without require): RaceNextGate (index, 0 = none), RaceGateCount, RaceMissed,
-- RaceArrow (Vector3 of the gate to ride to), RacePhase ("Grid"|"Riding"|"Crashed"|"Finished"|nil).
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local CollectionService = game:GetService("CollectionService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Signal = require(ReplicatedStorage:WaitForChild("Packages"):WaitForChild("Signal"))
local RideConfig = require(Shared:WaitForChild("RideConfig")) :: any
local RunConfig = require(Shared:WaitForChild("RunConfig")) :: any
local PlayConfig = require(Shared:WaitForChild("PlayConfig")) :: any
local Net = require(script.Parent.Parent:WaitForChild("net"):WaitForChild("NetClient")) :: any
local RaceGates = require(script.Parent:WaitForChild("RaceGates"))
local RaceBody = require(script.Parent:WaitForChild("RaceBody"))
local RaceBots = require(script.Parent:WaitForChild("RaceBots"))

local player = Players.LocalPlayer
local C = RideConfig.Race

export type Phase = "None" | "Grid" | "Riding" | "Crashed" | "Finished"
export type Deps = {
	Ride: any,
	Crash: any,
	SetPhase: (string) -> (), -- RunClient phase (Starting / Countdown / Riding / Crashed / Results / Lobby)
	Prepare: () -> (), -- RunClient: close Freeride (revive offer, crash, ride, run) — phase Starting
	Leave: () -> (), -- RunClient.Leave (fade, LeaveResults, lobby; calls Race.Reset)
	BikeId: () -> string,
	ResultsUi: () -> boolean, -- ui took the results screen (RunClient.SetResultsUi)
	Fade: (to: number, t: number) -> (), -- Return.Fade (black frame; 0 = black, 1 = clear; yields t)
	CanTravel: () -> boolean, -- RunClient phase Lobby and no return running (GoToPads)
}

local Race = {}
-- contract «RunClient.Race (для ui)»
Race.QueueChanged = Signal.new() -- (RaceQueueState)
Race.Started = Signal.new() -- (info = Race.Info())
Race.Countdown = Signal.new() -- (n) 3, 2, 1, then 0 = GO
Race.StateChanged = Signal.new() -- (RaceState, 4 Hz)
Race.GatePassed = Signal.new() -- (index, total)
Race.MissedChanged = Signal.new() -- (missed: boolean, gatePos: Vector3?) — MISSED CHECKPOINT + arrow to gatePos
Race.Finished = Signal.new() -- (myEntry) — crossed the finish line (entry of the last RaceState, or {slot, time})
Race.Results = Signal.new() -- (RaceFinish)
Race.Ended = Signal.new() -- () — the race is over for this client (lobby)
-- coder-ride extras
Race.Crashed = Signal.new() -- (seconds) — respawn in
Race.Respawned = Signal.new() -- (gateIndex) — 0 = the grid
Race.PhaseChanged = Signal.new() -- (Phase)

export type Info = {
	raceId: number,
	pad: string?,
	slot: number,
	goTime: number,
	racers: { any },
	gates: number,
}

type State = {
	Id: number,
	Slot: number,
	RunId: number?,
	Zone: number,
	Track: { Vector3 }?,
	BikeId: string,
	Grid: CFrame,
	GoTime: number, -- workspace:GetServerTimeNow() of GO
	GoClock: number, -- os.clock() at GO (0 = not yet)
	Gates: { RaceGates.Gate },
	Next: number, -- position in Gates of the next gate
	LastPos: Vector3?,
	Missed: boolean,
	MissedAt: number,
	Busy: boolean, -- respawn running
	FinishedAt: number,
	Hype: number, -- meter carried into the next respawn
	DistBase: number, -- distance of the ride pieces before the respawns
	MaxSpeed: number,
}

local deps: Deps? = nil
local phase: Phase = "None"
local st: State? = nil
local info: Info? = nil
local raceStart: any = nil -- the RaceStart payload, until its RunStart came (or the wait ran out)
local raceStartAt = 0
local lastState: any = nil
local queues: { [string]: any } = {}
local epoch = 0 -- bumps on every new race / reset: stale callbacks check it
local RUNSTART_WAIT = 4 -- s a RaceStart waits for its RunStart before starting on its own data

local function setPhase(p: Phase)
	if phase ~= p then
		phase = p
		player:SetAttribute("RacePhase", if p == "None" then nil else p)
		Race.PhaseChanged:Fire(p)
	end
end

local function event(name: string): any
	local e = Net[name]
	if e == nil then
		warn("[Race] net event " .. name .. " missing in net.zap (coder-systems) — race client waits for it")
	end
	return e
end

local function num(v: any): number?
	return if type(v) == "number" then v else nil
end

local function trackModule(): any
	local m = Shared:FindFirstChild("RaceTrack")
	if not m then
		return nil
	end
	local ok, t = pcall(require, m :: any)
	return if ok and type(t) == "table" then t else nil
end

-- ── queries for ui ────────────────────────────────────────────────────────────────────────────────────
function Race.Active(): boolean
	return phase ~= "None"
end

function Race.Phase(): Phase
	return phase
end

function Race.Info(): Info?
	return info
end

function Race.State(): any
	return lastState
end

-- (next gate Index or nil, its position or nil, total gates)
function Race.NextGate(): (number?, Vector3?, number)
	local s = st
	if not s then
		return nil, nil, 0
	end
	local g = s.Gates[s.Next]
	return if g then g.Index else nil, if g then g.CF.Position else nil, #s.Gates
end

function Race.IsMissed(): boolean
	return st ~= nil and (st :: State).Missed
end

-- RaceQueueState of a pad (last seen) / the pad I stand in
function Race.Queue(pad: string): any
	return queues[pad]
end

function Race.MyPad(): string?
	local p = player:GetAttribute("RacePad")
	return if type(p) == "string" then p else nil
end

-- s since GO (local clock; the official time is the server's, RaceState / RaceFinish)
function Race.Time(): number
	local s = st
	if not s or s.GoClock == 0 then
		return 0
	end
	return (if s.FinishedAt > 0 then s.FinishedAt else os.clock()) - s.GoClock
end

-- studs ridden in this race (all pieces between respawns) and top speed — RunEnd of the race
function Race.Totals(): (number, number)
	local s = st
	local d = deps
	if not s or not d then
		return 0, 0
	end
	local now = d.Ride.GetState()
	return s.DistBase + (now.distance or 0), math.max(s.MaxSpeed, now.maxSpeed or 0)
end

local function publishGate(s: State)
	local g = s.Gates[s.Next]
	player:SetAttribute("RaceNextGate", if g then g.Index else 0)
	player:SetAttribute("RaceGateCount", #s.Gates)
	player:SetAttribute("RaceArrow", if g then g.CF.Position else nil)
end

local function setMissed(s: State, on: boolean)
	if s.Missed == on then
		return
	end
	s.Missed = on
	s.MissedAt = os.clock()
	player:SetAttribute("RaceMissed", on)
	local g = s.Gates[s.Next]
	Race.MissedChanged:Fire(on, if on and g then g.CF.Position else nil)
end

local function myEntry(s: State): any
	local stv = lastState
	if type(stv) == "table" and type(stv.entries) == "table" then
		for _, e in stv.entries do
			if e.slot == s.Slot then
				return e
			end
		end
	end
	return { slot = s.Slot, time = Race.Time(), finished = true }
end

-- ── grid → GO ─────────────────────────────────────────────────────────────────────────────────────────
local function waitCharacter(): (Model?, BasePart?)
	local t0 = os.clock()
	while os.clock() - t0 < RunConfig.RespawnWait do
		local char, root = RaceBody.Character()
		if char and root and char:FindFirstChild("Bike") and char:GetAttribute("Ragdolled") ~= true then
			return char, root
		end
		task.wait(0.05)
	end
	return RaceBody.Character()
end

-- Terrain under a far point may still be streaming: hold the body until there is ground (≤ PlayConfig.GroundWait).
local function placeAt(char: Model, root: BasePart, cf: CFrame)
	char:PivotTo(cf)
	local params = RaycastParams.new()
	params.FilterType = Enum.RaycastFilterType.Exclude
	params.FilterDescendantsInstances = { char }
	if not workspace:Raycast(cf.Position, Vector3.yAxis * -40, params) then
		root.Anchored = true
		local t0 = os.clock()
		while not workspace:Raycast(cf.Position, Vector3.yAxis * -40, params) and os.clock() - t0 < PlayConfig.GroundWait do
			task.wait(0.05)
		end
		root.Anchored = false
	end
	root.AssemblyLinearVelocity = Vector3.zero
	root.AssemblyAngularVelocity = Vector3.zero
end

-- my grid frame: RunStart.startCFrame → RaceTrack.Grid[slot] (+ GridLook) → where I stand
local function gridFrame(rs: any, run: any, root: BasePart): CFrame
	if run and typeof(run.startCFrame) == "CFrame" then
		return run.startCFrame
	end
	local t = trackModule()
	local slot = num(rs and rs.slot) or 1
	if t and type(t.Grid) == "table" and typeof(t.Grid[slot]) == "Vector3" then
		local look = if typeof(t.GridLook) == "Vector3" then t.GridLook else Vector3.new(0, 0, 1)
		local pos = t.Grid[slot] + Vector3.yAxis * RaceGates.Num("RespawnUp", C.RespawnUp)
		return CFrame.lookAt(pos, pos + look)
	end
	return root.CFrame
end

local function countdown(s: State, my: number)
	local d = deps :: Deps
	local last = -1
	while epoch == my do
		local left = s.GoTime - workspace:GetServerTimeNow()
		if left <= 0 then
			break
		end
		local n = math.ceil(left)
		if n ~= last and n <= 3 then
			last = n
			Race.Countdown:Fire(n)
		end
		task.wait()
	end
	if epoch ~= my then
		return
	end
	d.Ride.SetLocked(false)
	s.GoClock = os.clock()
	s.LastPos = nil
	setPhase("Riding")
	d.SetPhase("Riding")
	Race.Countdown:Fire(0)
end

-- Starts the race on the client from the RaceStart (rs) and/or its RunStart (run); either may be nil.
local function begin(rs: any, run: any, my: number)
	local d = deps :: Deps
	local char, root = waitCharacter()
	if epoch ~= my then
		return
	end
	if not (char and root) then
		warn("[Race] race start without a live character")
		d.SetPhase("Lobby")
		return
	end
	local t = trackModule()
	local grid = gridFrame(rs, run, root)
	placeAt(char, root, grid)
	if epoch ~= my then
		return
	end
	RaceBody.Snapshot(char)
	local gates = RaceGates.Collect(rs and rs.gates)
	if #gates == 0 then
		warn("[Race] no gates (RaceStart.gates / RaceTrack / RaceGate tags) — no checkpoints, no finish")
	end
	local go = num(rs and rs.goTime) or num(run and run.goTime) or (workspace:GetServerTimeNow() + RaceGates.Num("Countdown", 3))
	local track: { Vector3 }? = nil
	if run and type(run.track) == "table" and #run.track > 1 then
		local list = {}
		for i, p in run.track do
			list[i] = Vector3.new(p.X, p.Y, p.Z)
		end
		track = list
	elseif t and type(t.Points) == "table" then
		track = t.Points
	end
	local bike = if run and type(run.bikeId) == "string" and run.bikeId ~= "" then run.bikeId else d.BikeId()
	local s: State = {
		Id = num(rs and rs.raceId) or 0,
		Slot = num(rs and rs.slot) or 1,
		RunId = num(run and run.runId),
		Zone = num(run and run.zone) or (if t and type(t.Zone) == "number" then t.Zone else 1),
		Track = track,
		BikeId = bike,
		Grid = grid,
		GoTime = go,
		GoClock = 0,
		Gates = gates,
		Next = 1,
		LastPos = nil,
		Missed = false,
		MissedAt = 0,
		Busy = false,
		FinishedAt = 0,
		Hype = 0,
		DistBase = 0,
		MaxSpeed = 0,
	}
	st = s
	info = {
		raceId = s.Id,
		pad = if rs and type(rs.pad) == "string" then rs.pad else nil,
		slot = s.Slot,
		goTime = go,
		racers = if rs and type(rs.racers) == "table" then rs.racers else {},
		gates = #gates,
	}
	publishGate(s)
	player:SetAttribute("RaceMissed", false)
	d.Ride.Start(grid, s.Zone, s.BikeId, track, nil, { noFinish = true, locked = true })
	setPhase("Grid")
	d.SetPhase("Countdown")
	Race.Started:Fire(info)
	countdown(s, my)
end

local function onRaceStart(v: any)
	if not deps or type(v) ~= "table" then
		return
	end
	epoch += 1
	local my = epoch
	raceStart, raceStartAt = v, os.clock();
	(deps :: Deps).Prepare()
	task.delay(RUNSTART_WAIT, function() -- the RunStart never came: race on our own data (no RunEnd)
		if epoch == my and raceStart == v then
			raceStart = nil
			warn("[Race] RaceStart without its RunStart — racing without a run (no trick bonus)")
			begin(v, nil, my)
		end
	end)
end

-- RunClient.onRunStart asks first: true = this RunStart is the race's (RunClient keeps its run for combos / RunEnd,
-- the race places and starts the ride). A RunStart with goTime in the future is a race even without a RaceStart.
function Race.TakeRunStart(v: any): boolean
	if not deps or type(v) ~= "table" then
		return false
	end
	local rs = raceStart
	local fresh = rs ~= nil and os.clock() - raceStartAt < RUNSTART_WAIT
	local future = (num(v.goTime) or 0) > workspace:GetServerTimeNow() + 0.5
	if not fresh and not future then
		return false
	end
	if not fresh then
		epoch += 1
		rs = nil;
		(deps :: Deps).Prepare()
	end
	raceStart = nil
	local my = epoch
	task.spawn(begin, rs, v, my)
	return true
end

-- ── respawn on the last gate ──────────────────────────────────────────────────────────────────────────
local function spawnFrame(s: State, char: Model): (CFrame, number)
	local g = s.Gates[s.Next - 1]
	if not g then
		return s.Grid, 0
	end
	RaceGates.Refresh(g)
	return RaceGates.SpawnAt(g, s.Gates[s.Next], { char }), g.Index
end

local function respawn(s: State)
	local d = deps :: Deps
	if not deps or s.Busy or st ~= s or (phase ~= "Riding" and phase ~= "Crashed") then
		return
	end
	s.Busy = true
	local before = d.Ride.GetState()
	s.DistBase += before.distance or 0
	s.MaxSpeed = math.max(s.MaxSpeed, before.maxSpeed or 0)
	local my = epoch
	task.spawn(function()
		d.Fade(0, C.RespawnFade)
		if epoch ~= my then
			d.Fade(1, C.RespawnFade)
			return
		end
		d.Crash.Stop()
		local char, root = RaceBody.Character()
		if not (char and RaceBody.Restore(char)) then
			char, root = waitCharacter() -- the body is gone (server reset): wait for the new one
			if char then
				RaceBody.Snapshot(char)
			end
		end
		if epoch ~= my then
			d.Fade(1, C.RespawnFade)
			return
		end
		if not (char and root) then
			warn("[Race] respawn: no character — leaving the race")
			s.Busy = false
			d.Fade(1, C.RespawnFade)
			Race.Leave()
			return
		end
		d.Ride.Stop()
		local cf, gateIndex = spawnFrame(s, char)
		placeAt(char, root, cf)
		d.Ride.Start(cf, s.Zone, s.BikeId, s.Track, nil, { noFinish = true, hype = s.Hype })
		s.LastPos = nil
		setMissed(s, false)
		publishGate(s)
		s.Busy = false
		setPhase("Riding")
		d.SetPhase("Riding")
		Race.Respawned:Fire(gateIndex)
		d.Fade(1, C.RespawnFade)
	end)
end

-- ui / R: back to the last passed gate (riding, missed a gate, stuck, or during the race ragdoll).
function Race.Respawn()
	local s = st
	if s and phase == "Riding" then
		s.Hype = ((deps :: Deps).Ride.GetState().hype or 0)
		respawn(s)
	elseif s and phase == "Crashed" then
		respawn(s) -- no need to wait out the ragdoll (the meter was already cut at the crash)
	end
end

local function onRideCrashed(crash: any)
	local s = st
	local d = deps :: Deps
	if not s or not deps or phase ~= "Riding" then
		return
	end
	s.Hype = (d.Ride.GetState().hype or 0) * C.HypeKeepOnCrash -- the ride session is still alive (handed off)
	setPhase("Crashed")
	d.SetPhase("Crashed")
	local char = RaceBody.Character()
	if char then
		d.Crash.Begin(char, crash) -- the same ragdoll as Freeride, only short; nothing goes to the server
	end
	local secs = math.clamp(RaceGates.Num("CrashTime", C.CrashSeconds), 0.3, 2.5) -- GDD: ≤ 2.5 s
	Race.Crashed:Fire(secs)
	local my = epoch
	task.delay(secs, function()
		if epoch == my and st == s and phase == "Crashed" then
			respawn(s)
		end
	end)
end

-- ── per frame: gates, missed, fell off ────────────────────────────────────────────────────────────────
local function toResults(s: State, my: number)
	local d = deps :: Deps
	setMissed(s, false)
	setPhase("Finished")
	d.SetPhase("Results")
	task.delay(RaceGates.Num("FinishGlide", 1.2), function() -- glide a moment, then stand for the results table
		if epoch == my and phase == "Finished" then
			d.Ride.SetLocked(true)
		end
	end)
end

local function finishLocal(s: State)
	local d = deps :: Deps
	s.FinishedAt = os.clock()
	d.Ride.ForceFinish() -- → Ride.Finished → RunClient sends RunEnd (finished, combos)
	toResults(s, epoch)
	Race.Finished:Fire(myEntry(s))
end

local function step()
	local s = st
	if not s or not deps or phase ~= "Riding" or s.Busy then
		return
	end
	local _, root = RaceBody.Character()
	if not root then
		return
	end
	local p1 = root.Position
	local p0 = s.LastPos
	s.LastPos = p1
	if p0 and (p1 - p0).Magnitude < 300 then -- a teleport is not a crossing
		local hit, index = RaceGates.Check(s.Gates, s.Next, p0, p1)
		if hit == "Passed" then
			local ev = Net.RaceCheckpoint
			if ev then
				ev.Fire({ raceId = s.Id, index = index })
			end
			s.Next += 1
			setMissed(s, false)
			publishGate(s)
			Race.GatePassed:Fire(index, #s.Gates)
			if s.Next > #s.Gates then
				finishLocal(s)
				return
			end
		elseif hit == "Missed" then
			setMissed(s, true)
		end
	end
	local auto = RaceGates.Num("MissedAutoRespawn", C.MissedAutoRespawn)
	if s.Missed and auto > 0 and os.clock() - s.MissedAt >= auto then
		Race.Respawn()
		return
	end
	local last = s.Gates[s.Next - 1]
	local refY = if last then last.CF.Position.Y else s.Grid.Position.Y
	if p1.Y < refY - C.FallBelow then
		Race.Respawn()
	end
end

-- ── end / leave ───────────────────────────────────────────────────────────────────────────────────────
-- Local cleanup only (RunClient.Leave / PlayStart call it): no fade, no server message.
function Race.Reset()
	raceStart = nil
	if phase == "None" and not st then
		return
	end
	epoch += 1
	st = nil
	info = nil
	lastState = nil
	local char = RaceBody.Character()
	if deps and char and char:GetAttribute("Ragdolled") == true then
		-- a race ragdoll is client-only: give the body its joints back before it walks in the lobby
		(deps :: Deps).Crash.Stop()
		RaceBody.Restore(char)
	end
	RaceBody.Clear()
	setPhase("None")
	player:SetAttribute("RaceNextGate", nil)
	player:SetAttribute("RaceGateCount", nil)
	player:SetAttribute("RaceMissed", nil)
	player:SetAttribute("RaceArrow", nil)
	Race.Ended:Fire()
end

-- ui: LOBBY on the results / leave the race (unfinished = DNF on the server). RunClient.Leave fades, stops the ride,
-- sends LeaveResults and calls Race.Reset.
function Race.Leave()
	local d = deps
	if d then
		d.Leave()
	else
		Race.Reset()
	end
end

local function autoLeave(my: number)
	local d = deps :: Deps
	task.delay(C.AutoLeave, function()
		if epoch == my and phase == "Finished" and not d.ResultsUi() then
			Race.Leave()
		end
	end)
end

local function onRaceFinish(v: any)
	Race.Results:Fire(v)
	local s = st
	local d = deps
	if not s or not d or phase == "None" then
		return
	end
	if phase ~= "Finished" then
		-- the race closed before we crossed the line (DNF: DnfAfterFirst s after the first finish) — stop here
		if phase == "Crashed" then
			d.Crash.Stop()
			local char = RaceBody.Character()
			if char then
				RaceBody.Restore(char)
			end
		end
		s.Busy = true
		d.Ride.SetLocked(true)
		toResults(s, epoch)
	end
	autoLeave(epoch)
end

-- ui: FIND RACE — to the race pads in the lobby (pad = "Quick"/"Big", nil = the first one). Only from the lobby.
function Race.GoToPads(pad: string?): boolean
	local d = deps
	if not d or phase ~= "None" or not d.CanTravel() then
		return false
	end
	local target: Vector3? = nil
	for _, p in CollectionService:GetTagged("RacePad") do
		if p:IsA("BasePart") and (pad == nil or p:GetAttribute("Pad") == pad) then
			target = p.Position + Vector3.yAxis * (p.Size.Y / 2)
			break
		end
	end
	if not target then
		local t = trackModule()
		local spots = t and t.PadSpots
		if type(spots) == "table" then
			local spot = spots[pad or "Quick"] or spots.Quick
			target = if typeof(spot) == "Vector3" then spot else nil
		end
	end
	local char, root = RaceBody.Character()
	if not (target and char and root) then
		return false
	end
	local dest = target :: Vector3
	task.spawn(function()
		d.Fade(0, C.RespawnFade)
		local look = Vector3.new(root.CFrame.LookVector.X, 0, root.CFrame.LookVector.Z)
		look = if look.Magnitude > 1e-3 then look.Unit else Vector3.new(0, 0, 1)
		local pos = dest + Vector3.yAxis * RaceGates.Num("RespawnUp", C.RespawnUp)
		root.AssemblyLinearVelocity = Vector3.zero
		char:PivotTo(CFrame.lookAt(pos, pos + look))
		d.Fade(1, C.RespawnFade)
	end)
	return true
end

function Race.Start(dependencies: Deps)
	deps = dependencies
	dependencies.Ride.Crashed:Connect(onRideCrashed)
	local e = event("RaceStart")
	if e then
		e.On(onRaceStart)
	end
	e = event("RaceFinish")
	if e then
		e.On(onRaceFinish)
	end
	e = event("RaceState")
	if e then
		e.On(function(v)
			lastState = v
			Race.StateChanged:Fire(v)
		end)
	end
	e = event("RaceQueueState")
	if e then
		e.On(function(v)
			if type(v) == "table" and type(v.pad) == "string" then
				queues[v.pad] = v
			end
			Race.QueueChanged:Fire(v)
		end)
	end
	event("RaceCheckpoint")
	RunService.Heartbeat:Connect(function()
		local ok, err = pcall(step)
		if not ok then
			warn("[Race] step:", err)
		end
	end)
	-- the server dropped us from the race while riding (Mode left "Race"): back to the lobby properly
	player:GetAttributeChangedSignal("Mode"):Connect(function()
		local m = player:GetAttribute("Mode")
		if m ~= nil and m ~= "Race" and (phase == "Grid" or phase == "Riding" or phase == "Crashed") then
			print("[Race] Mode =", m, "— the server ended the race for us")
			Race.Leave()
		end
	end)
	-- a new character mid-race (server reset): back on the last gate
	player.CharacterAdded:Connect(function()
		local s = st
		if s and (phase == "Riding" or phase == "Crashed") and not s.Busy then
			task.defer(function()
				if st == s then
					s.LastPos = nil
					respawn(s)
				end
			end)
		end
	end)
	RaceBots.Start()
end

return Race
