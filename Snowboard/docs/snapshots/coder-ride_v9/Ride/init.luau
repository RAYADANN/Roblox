--!strict
-- Ride (contracts.md «Клиентский модуль езды», v4 «трюки», v5 «SSX»): the snowboard descent on the client-owned R15
-- character. API:
--   Ride.Start(startCFrame, zone, boardId, trackPoints?, initialVelocity?) / Ride.Stop() — v4: initialVelocity =
--     drop-in with the walking velocity (no push, the camera blends from where it was).
--   Signals: Crashed(info) [+ comboLost v4] / Finished(info) / DistanceChanged(distance) / Event(kind, value);
--     v4: Trick({name, points, kind = "Air"|"Grind"|"Bonus"}), ComboChanged({points, multiplier, timeLeft, chain}),
--     ComboBanked({points, multiplier, cash, chain}), ComboLost({points, multiplier}), Landed({quality});
--     v5: HypeChanged({value, max, uberReady}), Boost(active).
--   Ride.GetState() (+ combo {points, multiplier, timeLeft}, airborne, grinding, hype, boosting v4/v5);
--   Ride.GetCombos() = this run's banks {points, multiplier, cash}[] (RunEnd.combos); Ride.ForceCrash(reason);
--   ghost API; Ride.SetTouchInput(edge, weight, tuck, brake?, switchPressed?, jump?, grab?, boost?).
-- Character attributes: see Feedback.SetAttrs. Pieces: Controller (+ GroundStep / AirStep / Landing / Grind /
-- Contacts / Steering), Balance, Edge, Track, Ground, Tricks (+ Combo, Hype), Feedback, Rider, Board, Camera, Input.
-- After a crash the controller stops, the body keeps its momentum (+ hop/tumble, + the air spin) and stays
-- PlatformStand for coder-crash's ragdoll; the camera watches it until Ride.Stop().

local Players = game:GetService("Players")
local CollectionService = game:GetService("CollectionService")
local RunService = game:GetService("RunService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Packages = ReplicatedStorage:WaitForChild("Packages")
local Config = require(Shared:WaitForChild("RideConfig"))
local TrickCfg = require(Shared:WaitForChild("TrickConfig"))
local Signal = require(Packages:WaitForChild("Signal"))
local Trove = require(Packages:WaitForChild("Trove"))

local Controller = require(script.Controller)
local Tricks = require(script.Tricks)
local Combo = require(script.Combo)
local Hype = require(script.Hype)
local Feedback = require(script.Feedback)
local AirStep = require(script.AirStep)
local Track = require(script.Track)
local Ground = require(script.Ground)
local Rider = require(script.Rider)
local AnimDriver = require(script.Anim.Driver)
local Board = require(script.Board)
local Camera = require(script.Camera)
local Input = require(script.Input)
local Ghost = require(script.Ghost)
local RideAudio = require(script.Parent.RideAudio)

export type CrashInfo = {
	speed: number,
	velocity: Vector3,
	reason: string,
	distance: number,
	time: number,
	maxSpeed: number,
	angularVelocity: Vector3?, -- v2: rad/s spin for the ragdoll (over the nose, onto the back, onto the side…)
	crashType: string?, -- OverNose | OnBack | EdgeCatchHeel | EdgeCatchToe | Washout | Impact | Fall | Generic
	comboLost: number?, -- v4: points × multiplier of the combo that burned (0 = none)
}
export type FinishInfo = { time: number, distance: number, maxSpeed: number }
export type State = {
	active: boolean,
	speed: number,
	lean: number,
	zone: string,
	distance: number,
	time: number,
	maxSpeed: number,
	greenHalf: number?, -- v2: half-width of the green zone now (board Stability × Difficulty)
	edge: number?, -- v2: body inclination onto the edge, ° (+ = right)
	danger: number?, -- v2: 0..1 how close to a fall (either axis)
	edgeName: string?, -- v3: "Toe" / "Heel" / "Flat"
	edgeAngle: number?, -- v3: board edge angle, ° (≥ 0)
	stance: string?, -- v3: "Regular" / "Goofy"
	switch: boolean?, -- v3: riding tail first
	skid: number?, -- v3: 0..1 sideways slide
	combo: { points: number, multiplier: number, timeLeft: number }?, -- v4
	airborne: boolean?, -- v4
	grinding: boolean?, -- v4
	hype: number?, -- v5: 0..TrickConfig.HypeMax
	boosting: boolean?, -- v5
}

local Ride = {}
Ride.Crashed = Signal.new()
Ride.Finished = Signal.new()
Ride.DistanceChanged = Signal.new()
Ride.Event = Signal.new() -- (kind, value): every controller event, for vfx/ui/sound that want more than attributes
Ride.Trick = Signal.new() -- v4
Ride.ComboChanged = Signal.new()
Ride.ComboBanked = Signal.new()
Ride.ComboLost = Signal.new()
Ride.Landed = Signal.new()
Ride.HypeChanged = Signal.new() -- v5
Ride.Boost = Signal.new() -- v5 (active: boolean)
Ride.Camera = Camera
Ride.Input = Input
Ride.Config = Config

local player = Players.LocalPlayer

type Session = {
	Trove: any,
	Char: Model,
	Hum: Humanoid,
	Root: BasePart,
	Ctrl: Controller.Controller,
	Rider: Rider.Rider,
	Audio: RideAudio.RideAudio,
	Recorder: Ghost.Recorder,
	Board: Model?,
	BoardCreated: boolean,
	Zone: number,
	LastDistance: number,
	Wobble: number,
	SprayAcc: number,
	HandedOff: boolean,
	Animate: LocalScript?,
	Tricks: Tricks.Tricks,
	Combo: Combo.Combo,
	Hype: Hype.Hype,
	Live: string,
	LiveT: number,
	Anim: AnimDriver.Driver, -- v5: key-pose player of the tricks
	CamHeading: Vector3?, -- v6: last horizontal travel the camera followed (kept while going straight up a wall)
	-- camera-jitter: render-time extrapolation. The controller steps in Heartbeat with the Heartbeat dt, the camera in
	-- RenderStep with the render dt; the two differ frame to frame by up to ±30 % (measured), so the rider jumped
	-- 0.2–0.6 studs against the camera every frame at speed. SimT / RenderT = the two clocks summed, Lead = how far the
	-- rendered rider is extrapolated along Vel to render time (Root + camera focus), RootCF = the controller's pose.
	SimT: number,
	RenderT: number,
	Lead: number,
	RootCF: CFrame?,
}

local session: Session? = nil
local lastBanks: { any } = {} -- v4: banks of the last finished/stopped run
local lastRecording: Ghost.Recording? = nil
local ghost: Ghost.Player? = nil
local ghostHidden = false

local optional = Feedback.Optional

local function boardStats(boardId: string): Controller.Stats
	local d = Config.BoardDefaults
	local stats = { MaxSpeed = d.MaxSpeed, Stability = d.Stability, Grip = d.Grip }
	local cfg = optional(Shared, "BoardConfig")
	local entry: any = nil
	if type(cfg) == "table" then
		entry = (type(cfg.Boards) == "table" and cfg.Boards[boardId]) or cfg[boardId]
		if not entry then -- array form { {Id = ..}, .. }
			for _, e in (type(cfg.Boards) == "table" and cfg.Boards or cfg) :: any do
				if type(e) == "table" and e.Id == boardId then
					entry = e
					break
				end
			end
		end
	end
	if type(entry) == "table" then
		stats.MaxSpeed = tonumber(entry.MaxSpeed) or stats.MaxSpeed
		stats.Stability = tonumber(entry.Stability) or stats.Stability
		stats.Grip = tonumber(entry.Grip) or stats.Grip
	end
	return stats
end

local fx = Feedback.Fx

local function onEvent(s: Session, kind: string, value: any)
	Feedback.Route(s, kind, value)
	s.Anim:OnEvent(kind, value)
	s.Tricks:OnEvent(kind, value)
	if kind == "Landed" and type(value) == "table" then
		Ride.Landed:Fire({ quality = value.quality })
	elseif kind == "BoostToggle" then
		Ride.Boost:Fire(value == true)
	end
	Ride.Event:Fire(kind, value)
end

local function setAttrs(s: Session)
	Feedback.SetAttrs(s, s.Live, s.Combo:State().multiplier, s.Hype.Value)
end

-- ── per-frame ─────────────────────────────────────────────────────────────────────────────────────────
local function crashHandoff(s: Session)
	local ctrl = s.Ctrl
	-- momentum for the ragdoll: the tumble matches the cause (over the nose, onto the back, onto the side…)
	local vel, spin = ctrl:CrashMotion()
	local info: CrashInfo = {
		speed = ctrl.Speed,
		velocity = vel,
		reason = ctrl.CrashReason,
		distance = ctrl.Distance,
		time = ctrl.Time,
		maxSpeed = ctrl.MaxSpeed,
		angularVelocity = spin,
		crashType = ctrl.CrashType,
		comboLost = s.Combo:Lose(),
	}
	-- input stays captured (no walking/jumping out of the ragdoll) until Ride.Stop
	s.Rider:Reset()
	s.Audio:Destroy()
	s.Root.AssemblyLinearVelocity = vel
	s.Root.AssemblyAngularVelocity = spin
	s.Char:SetAttribute("RideActive", false)
	s.Char:SetAttribute("BalanceZone", "Red")
	s.Char:SetAttribute("Speed", 0)
	local torso = s.Char:FindFirstChild("UpperTorso") or s.Root
	Camera.WatchCrash(torso :: BasePart)
	lastRecording = s.Recorder.Rec
	print(string.format("[Ride] crash %s / %s at %.0f studs/s", info.reason, tostring(info.crashType), info.speed))
	Ride.Crashed:Fire(info)
end

local function heartbeat(s: Session, dt: number)
	local ctrl = s.Ctrl
	if s.HandedOff then
		return
	end
	local wasFinished = ctrl.Finished
	if not ctrl.Crashed then
		ctrl:Step(dt, Input.Get())
		s.SimT += dt
		s.RootCF = s.Root.CFrame -- the controller's pose; RenderStep draws it extrapolated to render time
	end
	if not ctrl.Crashed then
		s.Tricks:Step(dt)
	end
	if ctrl.Crashed then -- by the controller or by Humanoid.Died
		s.HandedOff = true
		crashHandoff(s)
		return
	end
	if ctrl.Finished and not wasFinished then
		lastRecording = s.Recorder.Rec
		Ride.Finished:Fire({ time = ctrl.Time, distance = ctrl.Distance, maxSpeed = ctrl.MaxSpeed } :: FinishInfo)
	end
	if not ctrl.Finished then
		Ghost.Record(s.Recorder, dt, s.Root.CFrame, ctrl.Balance.Lean, ctrl.Tuck)
	end
	if ctrl.Distance - s.LastDistance >= 1 then
		s.LastDistance = math.floor(ctrl.Distance)
		Ride.DistanceChanged:Fire(ctrl.Distance)
	end
	local yellow = ctrl:Warn()
	s.Audio:Update(dt, {
		speed = ctrl.Speed, grounded = not ctrl.Airborne and ctrl.Grind == nil, ice = ctrl.Ice, yellow = yellow, danger = ctrl.Edge:Danger(),
		edge = math.clamp(math.abs(ctrl.Edge.Theta) / Config.EdgeRefDeg, 0, 1), skid = ctrl.Skid, brake = ctrl.Braking,
		grind = ctrl.Grind ~= nil,
	})
	s.LiveT += dt
	if s.LiveT >= 0.1 then -- the live trick name: 10 Hz is plenty for a HUD label
		s.LiveT = 0
		s.Live = s.Tricks:Live()
	end
	setAttrs(s)
	s.SprayAcc += dt
	if s.SprayAcc >= 1 / Config.FxSprayRate then
		s.SprayAcc = 0
		fx("SnowSpray", s.Char, if ctrl.Airborne or ctrl.Grind then 0 else ctrl.Speed)
	end
	local wobbleLevel = math.floor(yellow * 4 + 0.5) / 4
	if wobbleLevel ~= s.Wobble then
		s.Wobble = wobbleLevel
		fx("Wobble", s.Char, wobbleLevel)
	end
end

-- camera-jitter: RenderT advances by the render dt, SimT by the Heartbeat dt; their difference (normally a few ms
-- either way) is how far the drawn rider is extrapolated along Vel. A hitch or a drift past RenderLeadMax re-syncs.
local function renderLead(s: Session, dt: number)
	local ctrl = s.Ctrl
	local cf = s.RootCF
	if ctrl.Crashed or s.HandedOff or not cf or not Config.RenderLead then
		s.Lead = 0
		return
	end
	s.RenderT += dt
	local lead = s.RenderT - s.SimT
	if math.abs(lead) > Config.RenderLeadMax then
		s.RenderT = s.SimT + math.clamp(lead, -Config.RenderLeadMax, Config.RenderLeadMax) * 0.5
		lead = s.RenderT - s.SimT
	end
	s.Lead = lead
	s.Root.CFrame = cf + ctrl.Vel * lead
end

local function poseStep(s: Session, dt: number)
	local ctrl = s.Ctrl
	if ctrl.Crashed then
		return
	end
	local a = ctrl.Air
	local crouch = Config.RideCrouch + (Config.TuckCrouch - Config.RideCrouch) * ctrl.Tuck + Config.BrakeCrouch * ctrl.Brake
		+ TrickCfg.OllieCrouch * ctrl.Charge
	if a then
		crouch = Config.AirCrouch + (TrickCfg.FoldCrouch - Config.AirCrouch) * a.Fold
		crouch += (Config.AirOpenCrouch - crouch) * a.Open -- legs reach for the snow
	elseif ctrl.Grind then
		crouch = Config.GrindCrouch
	end
	-- the rig always faces its toe edge with its left foot at the model nose; looking/leaning toward the leading end
	-- flips when that end is behind the rig's "front" (goofy, or switch)
	local look = ctrl.Stance * ctrl.Dir
	local toePhi = ctrl.Edge.Phi * ctrl.Stance
	s.Rider:Apply({
		Lean = ctrl.Balance.Lean * look,
		Steer = ctrl.EdgeIn * look * (if a then 0 else 1),
		Crouch = crouch,
		Tuck = ctrl.Tuck + (if a then a.Fold * 0.8 else 0),
		Yellow = ctrl:Warn(),
		Edge = toePhi,
		Ang = toePhi - ctrl.Edge.Theta * ctrl.Stance,
		Switch = if look < 0 then 1 else 0,
		Brake = ctrl.Brake,
		Fail = math.clamp((ctrl.Danger - Config.FailPoseFrom) / (1 - Config.FailPoseFrom), 0, 1),
		NoseX = -ctrl.Stance,
		Anim = s.Anim:Step(ctrl, dt), -- v5: grabs, tweaks, Ubers, grouping, wind-up, landing (Ride/Anim)
	}, dt)
end

local function cameraTarget(s: Session): Camera.Target?
	local ctrl = s.Ctrl
	if ctrl.Crashed then
		return nil
	end
	-- v6: the camera keeps the last real horizontal travel: straight up a wall / in a vertical launch the
	-- horizontal velocity is ~0 and its direction is noise — following it would swing the camera around
	local h = Vector3.new(ctrl.Vel.X, 0, ctrl.Vel.Z)
	local prev = s.CamHeading
	if h.Magnitude >= 12 or (prev == nil and h.Magnitude > 1e-3) then
		s.CamHeading = h.Unit
	elseif prev == nil then
		local hh = Vector3.new(ctrl.Heading.X, 0, ctrl.Heading.Z)
		s.CamHeading = if hh.Magnitude > 1e-3 then hh.Unit else Vector3.new(0, 0, -1)
	end
	local air = ctrl.Air
	return {
		Focus = ctrl.Pos + ctrl.Vel * s.Lead, -- camera-jitter: same render-time pose as the drawn rider
		Heading = s.CamHeading :: Vector3,
		Up = if ctrl.Wall then Vector3.yAxis else ctrl.Up, -- v6: on a wall the camera stays level
		AirHeight = if ctrl.Airborne and air then air.Height else 0,
		OnWall = ctrl.Wall ~= nil,
		Speed = ctrl.Speed,
		Accel = ctrl.Accel,
		Roll = -math.rad(ctrl:LeanRight()),
		Tuck = ctrl.Tuck,
		Yellow = ctrl:Warn(),
		Edge = ctrl.EdgeIn,
		Weight = ctrl.Balance.Lean,
		Brake = ctrl.Brake,
		Turn = ctrl.YawRate,
		Airborne = ctrl.Airborne,
		AirTime = if ctrl.Airborne then ctrl.AirTime else 0,
		Boost = ctrl.Boost,
		Uber = if AirStep.UberProgress(ctrl) then 1 else 0,
		VelY = ctrl.Vel.Y, -- v7
	}
end

-- ── public API ────────────────────────────────────────────────────────────────────────────────────────
function Ride.Stop()
	local s = session
	if not s then
		return
	end
	session = nil
	lastBanks = s.Combo.Banks
	s.Trove:Destroy()
	Input.SetActive(false)
	Camera.Release()
	if ghost then
		Ghost.Destroy(ghost)
		ghost = nil
	end
	if s.Char.Parent then
		s.Rider:Reset()
		Feedback.ClearAttrs(s.Char)
		local weld = s.Root:FindFirstChild("BoardWeld")
		if weld then
			weld:Destroy()
		end
		if s.BoardCreated and s.Board then
			s.Board:Destroy()
		end
		if s.Animate then
			s.Animate.Enabled = true
		end
		if s.Hum.Parent and s.Hum.Health > 0 then
			s.Hum.PlatformStand = false
			s.Hum.AutoRotate = true
			s.Root.AssemblyLinearVelocity = Vector3.zero
			s.Root.AssemblyAngularVelocity = Vector3.zero
		end
	end
	if not s.Ctrl.Crashed and not s.Ctrl.Finished then
		lastRecording = s.Recorder.Rec -- aborted runs still give a recording (maximum distance record)
	end
end

-- trackPoints: the zone's TrackNode polyline from the server (RunStart.track); optional.
-- initialVelocity (v4): drop-in — the ride starts with this velocity (walking off the lobby edge), no camera snap.
function Ride.Start(startCFrame: CFrame, zone: number, boardId: string, trackPoints: { Vector3 }?, initialVelocity: Vector3?)
	Ride.Stop()
	local char = player.Character
	local hum = char and char:FindFirstChildOfClass("Humanoid")
	local root = char and char:FindFirstChild("HumanoidRootPart") :: BasePart?
	if not (char and hum and root) or hum.Health <= 0 then
		warn("[Ride] Start: no live character")
		return
	end
	if hum.RigType ~= Enum.HumanoidRigType.R15 then
		warn("[Ride] character is R6 — riding works, body animation and ragdoll need R15 (Game Settings → Avatar)")
	end
	local trove = Trove.new()
	-- default Animate off while riding: the procedural pose owns every joint (back on in Ride.Stop)
	local animate = char:FindFirstChild("Animate") :: LocalScript?
	if animate and animate:IsA("LocalScript") then
		animate.Enabled = false
	else
		animate = nil
	end
	local animator: any = hum:FindFirstChildOfClass("Animator") or hum
	for _, playing in animator:GetPlayingAnimationTracks() do
		playing:Stop(0)
	end
	hum.PlatformStand = true
	hum.AutoRotate = false
	local ignore: { Instance } = { char }
	for _, gate in CollectionService:GetTagged("StartGate") do
		table.insert(ignore, gate) -- the gate arch is never ground (the start probe drops through it)
	end
	Ground.SetIgnore(ignore)
	local rootHeight = Rider.RootHeight(char)
	local track = Track.new(zone, startCFrame.Position, startCFrame.LookVector, ignore, trackPoints)
	local stance = if player:GetAttribute("Setting_Stance") == "Goofy" then -1 else 1
	local ctrl = Controller.new(root, rootHeight, startCFrame, boardStats(boardId), track, stance, initialVelocity)
	root.CFrame = ctrl:BoardCFrame() * CFrame.new(0, rootHeight, 0)
	root.AssemblyLinearVelocity = ctrl.Vel
	local board, created = Board.Attach(char, root, rootHeight, boardId)

	local s: Session = {
		Trove = trove,
		Char = char,
		Hum = hum,
		Root = root,
		Ctrl = ctrl,
		Rider = Rider.new(char),
		Audio = RideAudio.new(root),
		Recorder = Ghost.NewRecorder(zone, boardId),
		Board = board,
		BoardCreated = created,
		Zone = zone,
		LastDistance = 0,
		Wobble = 0,
		SprayAcc = 0,
		HandedOff = false,
		Animate = animate,
		Tricks = nil :: any,
		Combo = nil :: any,
		Hype = nil :: any,
		Live = "",
		LiveT = 0,
		Anim = AnimDriver.new(),
		SimT = 0,
		RenderT = 0,
		Lead = 0,
		RootCF = nil,
	}
	s.Combo = Combo.new({
		Trick = function(info)
			Ride.Trick:Fire(info)
		end,
		Changed = function(info)
			Ride.ComboChanged:Fire(info)
		end,
		Banked = function(info)
			fx("ComboBank", s.Char, info.cash)
			Ride.ComboBanked:Fire(info)
		end,
		Lost = function(info)
			Ride.ComboLost:Fire(info)
		end,
	})
	s.Hype = Hype.new(function(info)
		Ride.HypeChanged:Fire(info)
	end)
	s.Tricks = Tricks.new(ctrl, s.Combo, s.Hype)
	session = s
	lastRecording = nil
	ctrl.OnEvent = function(kind: string, value: any)
		onEvent(s, kind, value)
	end
	char:SetAttribute("RideActive", true)
	setAttrs(s)
	Input.SetActive(true)
	Camera.Follow(function()
		return cameraTarget(s)
	end, ignore, initialVelocity ~= nil) -- drop-in: blend from the walking camera, no snap
	trove:Connect(RunService.Heartbeat, function(dt: number)
		heartbeat(s, dt)
	end)
	-- camera-jitter: before the camera (Camera + 1): draw the rider where it is at render time — the camera and the
	-- body then advance by the same render dt every frame (no rider-vs-camera jitter). Visual only: the next Heartbeat
	-- puts Root back on the controller's pose.
	RunService:BindToRenderStep("SnowboardRenderLead", Enum.RenderPriority.Camera.Value - 1, function(dt: number)
		renderLead(s, dt)
	end)
	trove:Add(function()
		RunService:UnbindFromRenderStep("SnowboardRenderLead")
	end)
	-- Motor6D.Transform is written before physics/render, after the Animator would have run
	trove:Connect(RunService.PreSimulation, function(dt: number)
		poseStep(s, dt)
		if ghost then
			Ghost.Step(ghost, dt)
		end
	end)
	trove:Connect(hum.Died, function()
		if session == s and not ctrl.Crashed then
			ctrl:Crash("died")
		end
	end)
	trove:Add(function()
		s.Audio:Destroy()
	end)
	trove:Connect(char.AncestryChanged, function()
		if not char.Parent and session == s then
			Ride.Stop()
		end
	end)
	-- the best-run ghost (if shown) starts together with us
	if ghost then
		ghost.T = 0
	end
end

function Ride.GetState(): State
	local s = session
	if not s then
		return {
			active = false, speed = 0, lean = 0, zone = "Green", distance = 0, time = 0, maxSpeed = 0,
			greenHalf = Config.GreenHalf * Config.Diff("Green"), edge = 0, danger = 0,
			combo = { points = 0, multiplier = 1, timeLeft = 0 }, airborne = false, grinding = false, hype = 0,
			boosting = false,
		}
	end
	local c = s.Ctrl
	return {
		active = not c.Crashed and not c.Finished,
		speed = c.Speed,
		lean = c.Balance.Lean,
		zone = c.Zone,
		distance = c.Distance,
		time = c.Time,
		maxSpeed = c.MaxSpeed,
		greenHalf = c.Balance:GreenHalf(),
		edge = c:LeanRight(),
		danger = c.Danger,
		edgeName = c.EdgeName,
		edgeAngle = math.abs(c.Edge.Theta),
		stance = if c.Stance > 0 then "Regular" else "Goofy",
		switch = c.Dir < 0,
		skid = c.Skid,
		combo = s.Combo:State(),
		airborne = c.Airborne,
		grinding = c.Grind ~= nil,
		hype = s.Hype.Value,
		boosting = c.Boosting,
	}
end

-- v4: the combos banked in the current/last run ({points, multiplier, cash}[]) — for RunEnd.combos.
function Ride.GetCombos(): { any }
	local s = session
	return table.clone(if s then s.Combo.Banks else lastBanks)
end

-- External crash (e.g. a server-side hazard): same path as a controller crash -- the next Heartbeat hands off and
-- fires Ride.Crashed with the current speed/velocity and this reason. No-op unless a run is active.
function Ride.ForceCrash(reason: string)
	local s = session
	if not s or s.HandedOff then
		return
	end
	local c = s.Ctrl
	if c.Crashed or c.Finished then
		return
	end
	c:Crash(reason)
end

-- The last run's recording (after Crashed/Finished; nil while riding). Ghost.ToBuffer gives the compact form.
function Ride.GetGhostRecording(): Ghost.Recording?
	return lastRecording
end
Ride.Ghost = Ghost -- ToBuffer / FromBuffer for coder-systems

-- Shows a best-run ghost (call before or right after Ride.Start; it restarts with every Start).
function Ride.PlayGhost(rec: Ghost.Recording)
	Ride.StopGhost()
	local char = player.Character
	if not char then
		return
	end
	ghost = Ghost.Play(rec, char)
	if ghost then
		Ghost.SetVisible(ghost, not ghostHidden)
	end
end

function Ride.StopGhost()
	if ghost then
		Ghost.Destroy(ghost)
		ghost = nil
	end
end

function Ride.SetGhostHidden(hidden: boolean) -- settings toggle «hide ghost»
	ghostHidden = hidden
	if ghost then
		Ghost.SetVisible(ghost, not hidden)
	end
end

-- ui role: its HUD controls drive the ride. Values hold until changed. edge −1..1 (+ = right of travel = screen
-- right; in the air = spin), weight −1..1 (+ = toward the leading end; in the air = flip), tuck / brake held,
-- switchPressed = true once per tap of SWITCH; v4 jump (held: true on press, false on release = ollie), grab (held;
-- the GRAB/TUCK button may send tuck and grab both — on the snow it tucks, in the air it grabs); v5 boost (held).
-- Older calls with fewer arguments still work.
function Ride.SetTouchInput(edge: number, weight: number, tuck: boolean, brake: boolean?, switchPressed: boolean?,
	jump: boolean?, grab: boolean?, boost: boolean?)
	Input.SetTouchInput(edge, weight, tuck, brake, switchPressed, jump, grab, boost)
end

function Ride.IsActive(): boolean
	return session ~= nil
end

Input.Start()
Ride.Track = Track
return Ride
