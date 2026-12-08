--!strict
-- Ride (contracts.md «Клиентский модуль езды»): the snowboard descent on the client-owned R15 character.
-- Ride.Start(startCFrame, zone, boardId) / Ride.Stop(); signals Crashed(info) / Finished(info) /
-- DistanceChanged(distance); Ride.GetState(); Ride.GetGhostRecording(); Ride.PlayGhost(rec) / StopGhost();
-- Ride.SetTouchInput(edge, weight, tuck, brake?, switchPressed?) for the ui role's HUD; Ride.Event(kind, value).
-- v3 (GDD §4-bis): a real snowboard — edge θ toe/heel, body inclination, stance Regular/Goofy (player attribute
-- Setting_Stance), Switch, hockey stop, switch 180. Extra character attributes: Edge ("Heel"/"Toe"/"Flat"),
-- EdgeAngle (°), Stance ("Regular"/"Goofy"), Switch (bool), Skid (0..1), Brake (bool).
-- crashType adds EdgeCatchHeel / EdgeCatchToe (v3; the old EdgeCatch is no longer sent).
-- Sets on the character: Speed, Lean, BalanceZone, Airborne, Tuck (+ RideActive). Pieces: Controller (physics),
-- Balance, Track (distance/contacts), Ground (rays), Rider (procedural body), Board, Camera, Input, Ghost.
-- After a crash the controller stops, the body keeps its momentum (+ hop/tumble) and stays PlatformStand for
-- coder-systems' ragdoll; the camera watches it until Ride.Stop().
-- v2: Crashed info also carries angularVelocity (the tumble that matches the cause) and crashType
-- (OverNose / OnBack / EdgeCatch / Washout / Impact / Fall / Generic); HRP already has both velocities set.
-- BalanceZone = the worse of fore/aft lean and the edge. Extra attributes: EdgeLean (°, + = right), Danger 0..1.

local Players = game:GetService("Players")
local CollectionService = game:GetService("CollectionService")
local RunService = game:GetService("RunService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Packages = ReplicatedStorage:WaitForChild("Packages")
local Config = require(Shared:WaitForChild("RideConfig"))
local Signal = require(Packages:WaitForChild("Signal"))
local Trove = require(Packages:WaitForChild("Trove"))

local Controller = require(script.Controller)
local Track = require(script.Track)
local Ground = require(script.Ground)
local Rider = require(script.Rider)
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
}

local Ride = {}
Ride.Crashed = Signal.new()
Ride.Finished = Signal.new()
Ride.DistanceChanged = Signal.new()
Ride.Event = Signal.new() -- (kind, value): every controller event, for vfx/ui/sound that want more than attributes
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
}

local session: Session? = nil
local lastRecording: Ghost.Recording? = nil
local ghost: Ghost.Player? = nil
local ghostHidden = false

-- ── optional modules of other roles (absent until they ship) ───────────────────────────────────────────
local function optional(parent: Instance, name: string): any
	local m = parent:FindFirstChild(name)
	if m and m:IsA("ModuleScript") then
		local ok, res = pcall(require, m)
		if ok then
			return res
		end
		warn("[Ride] could not load", name, res)
	end
	return nil
end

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

local fxModule: any = nil
local function fx(name: string, ...: any)
	fxModule = fxModule or optional(Shared, "Fx")
	local f = fxModule and fxModule[name]
	if type(f) == "function" then
		local ok, err = pcall(f, ...)
		if not ok then
			warn("[Ride] Fx." .. name, err)
		end
	end
end

-- ── feedback routing (logic → camera / sound / body / Fx) ─────────────────────────────────────────────
local function onEvent(s: Session, kind: string, value: any)
	local disturb = math.clamp(s.Ctrl:Disturb(), 0.4, 2)
	if kind == "Bump" then
		Camera.AddTrauma(Config.CamBumpTrauma * disturb)
		s.Rider:Compress(Config.BumpCompress)
		s.Audio:OneShot("Bump", disturb)
	elseif kind == "Boost" then
		Camera.AddTrauma(Config.CamBoostTrauma)
		s.Audio:OneShot("Boost")
		fx("Boost", s.Char)
	elseif kind == "Soft" then
		Camera.AddTrauma(Config.CamSoftTrauma)
		s.Rider:Compress(Config.SoftCompress)
		s.Audio:OneShot("Soft")
	elseif kind == "Wall" then
		Camera.AddTrauma(Config.CamWallTrauma)
		s.Audio:OneShot("Wall")
	elseif kind == "SpinStart" then -- switch 180: a hop of the knees + a soft scrape
		s.Rider:Compress(0.35)
		s.Audio:OneShot("Bump", 0.6)
	elseif kind == "Switch" then
		Camera.AddTrauma(Config.CamSwitchTrauma)
	elseif kind == "BrakeStart" then
		s.Rider:Compress(0.3)
		Camera.AddTrauma(Config.CamBrakeTrauma * math.clamp(s.Ctrl.Speed / 100, 0, 1.5))
	elseif kind == "Stopped" then
		s.Rider:Compress(0.45)
	elseif kind == "Land" then
		local impact = tonumber(value) or 0
		Camera.AddTrauma(impact * Config.CamLandTraumaPerSpeed)
		s.Rider:Compress(math.clamp(impact / Config.LandCompressRef, 0.15, 1.2))
		s.Audio:OneShot("Land", impact / Config.LandCompressRef + 0.3)
	end
	Ride.Event:Fire(kind, value)
end

-- ── character attributes (contract) ───────────────────────────────────────────────────────────────────
local function setAttrs(s: Session)
	local c, ctrl = s.Char, s.Ctrl
	c:SetAttribute("Speed", math.floor(ctrl.Speed * 10 + 0.5) / 10)
	c:SetAttribute("Lean", math.floor(ctrl.Balance.Lean * 100 + 0.5) / 100)
	c:SetAttribute("BalanceZone", ctrl.Zone)
	c:SetAttribute("EdgeLean", math.floor(ctrl:LeanRight() + 0.5))
	c:SetAttribute("Edge", ctrl.EdgeName)
	c:SetAttribute("EdgeAngle", math.floor(math.abs(ctrl.Edge.Theta) + 0.5))
	c:SetAttribute("Stance", if ctrl.Stance > 0 then "Regular" else "Goofy")
	c:SetAttribute("Switch", ctrl.Dir < 0)
	c:SetAttribute("Skid", math.floor(ctrl.Skid * 100 + 0.5) / 100)
	c:SetAttribute("Brake", ctrl.Braking)
	c:SetAttribute("Danger", math.floor(ctrl.Danger * 100 + 0.5) / 100)
	c:SetAttribute("Airborne", ctrl.Airborne)
	c:SetAttribute("Tuck", ctrl.Tuck > 0.5)
end

local function clearAttrs(c: Model)
	for _, a in {
		"Speed", "Lean", "BalanceZone", "Airborne", "Tuck", "RideActive", "EdgeLean", "Danger",
		"Edge", "EdgeAngle", "Stance", "Switch", "Skid", "Brake",
	} do
		c:SetAttribute(a, nil)
	end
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
		speed = ctrl.Speed, grounded = not ctrl.Airborne, ice = ctrl.Ice, yellow = yellow, danger = ctrl.Edge:Danger(),
		edge = math.clamp(math.abs(ctrl.Edge.Theta) / Config.EdgeRefDeg, 0, 1), skid = ctrl.Skid, brake = ctrl.Braking,
	})
	setAttrs(s)
	s.SprayAcc += dt
	if s.SprayAcc >= 1 / Config.FxSprayRate then
		s.SprayAcc = 0
		fx("SnowSpray", s.Char, if ctrl.Airborne then 0 else ctrl.Speed)
	end
	local wobbleLevel = math.floor(yellow * 4 + 0.5) / 4
	if wobbleLevel ~= s.Wobble then
		s.Wobble = wobbleLevel
		fx("Wobble", s.Char, wobbleLevel)
	end
end

local function poseStep(s: Session, dt: number)
	local ctrl = s.Ctrl
	if ctrl.Crashed then
		return
	end
	local crouch = Config.RideCrouch + (Config.TuckCrouch - Config.RideCrouch) * ctrl.Tuck + Config.BrakeCrouch * ctrl.Brake
	if ctrl.Airborne then
		crouch = Config.AirCrouch
	end
	-- the rig always faces its toe edge with its left foot at the model nose; looking/leaning toward the leading end
	-- flips when that end is behind the rig's "front" (goofy, or switch)
	local look = ctrl.Stance * ctrl.Dir
	local toePhi = ctrl.Edge.Phi * ctrl.Stance
	s.Rider:Apply({
		Lean = ctrl.Balance.Lean * look,
		Steer = ctrl.EdgeIn * look,
		Crouch = crouch,
		Tuck = ctrl.Tuck,
		Yellow = ctrl:Warn(),
		Edge = toePhi,
		Ang = toePhi - ctrl.Edge.Theta * ctrl.Stance,
		Switch = if look < 0 then 1 else 0,
		Brake = ctrl.Brake,
		Fail = math.clamp((ctrl.Danger - Config.FailPoseFrom) / (1 - Config.FailPoseFrom), 0, 1),
	}, dt)
end

local function cameraTarget(s: Session): Camera.Target?
	local ctrl = s.Ctrl
	if ctrl.Crashed then
		return nil
	end
	local h = Vector3.new(ctrl.Vel.X, 0, ctrl.Vel.Z)
	if h.Magnitude < 2 then
		h = Vector3.new(ctrl.Heading.X, 0, ctrl.Heading.Z)
	end
	return {
		Focus = ctrl.Pos,
		Heading = if h.Magnitude > 1e-3 then h.Unit else Vector3.new(0, 0, -1),
		Up = ctrl.Up,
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
	}
end

-- ── public API ────────────────────────────────────────────────────────────────────────────────────────
function Ride.Stop()
	local s = session
	if not s then
		return
	end
	session = nil
	s.Trove:Destroy()
	Input.SetActive(false)
	Camera.Release()
	if ghost then
		Ghost.Destroy(ghost)
		ghost = nil
	end
	if s.Char.Parent then
		s.Rider:Reset()
		clearAttrs(s.Char)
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
function Ride.Start(startCFrame: CFrame, zone: number, boardId: string, trackPoints: { Vector3 }?)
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
	local ctrl = Controller.new(root, rootHeight, startCFrame, boardStats(boardId), track, stance)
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
	}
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
	end, ignore)
	trove:Connect(RunService.Heartbeat, function(dt: number)
		heartbeat(s, dt)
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
	}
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

-- ui role: its HUD controls drive the ride. Values hold until changed. edge −1..1 (+ = edge toward the right of
-- travel = screen right), weight −1..1 (+ = toward the leading end), tuck / brake held, switchPressed = true once
-- per tap of SWITCH. brake / switchPressed are optional (v2 3-argument calls still work).
function Ride.SetTouchInput(edge: number, weight: number, tuck: boolean, brake: boolean?, switchPressed: boolean?)
	Input.SetTouchInput(edge, weight, tuck, brake, switchPressed)
end

function Ride.IsActive(): boolean
	return session ~= nil
end

Input.Start()
Ride.Track = Track
return Ride
