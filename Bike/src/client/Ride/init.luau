--!strict
-- Ride (contracts.md «Клиентский модуль езды», v4 «трюки», v5 «SSX»): the snowboard descent on the client-owned R15
-- character. API:
--   Ride.Start(startCFrame, zone, bikeId, trackPoints?, initialVelocity?) / Ride.Stop() — v4: initialVelocity =
--     drop-in with the walking velocity (no push, the camera blends from where it was).
--   Signals: Crashed(info) [+ comboLost v4] / Finished(info) / DistanceChanged(distance) / Event(kind, value);
--     v4: Trick({name, points, kind = "Air"|"Grind"|"Bonus"}), ComboChanged({points, multiplier, timeLeft, chain}),
--     ComboBanked({points, multiplier, cash, chain}), ComboLost({points, multiplier}), Landed({quality});
--     v5: HypeChanged({value, max, uberReady}), Boost(active).
--   Ride.GetState() (+ combo {points, multiplier, timeLeft}, airborne, grinding, hype, boosting v4/v5);
--   Ride.GetCombos() = this run's banks {points, multiplier, cash}[] (RunEnd.combos); Ride.ForceCrash(reason);
--   ghost API; Ride.SetTouchInput(edge, weight, tuck, brake?, switchPressed?, jump?, grab?, boost?).
--   tutorial v2 (12.11): Ride.SetDirector(fn?) — fn(ctrl, input, dt) → (input?, frozen?) runs every ride frame before
--     the step: it may replace the input (autopilot) or freeze the ride (the step is skipped, velocities kept, the body
--     held, the camera stays live); Ride.SetAssist({gravityMul, forgive, minSpeed, maxSpeed}?) (nil = off);
--     Ride.FillHype(); Ride.TryUber(); Ride.IsFrozen().
--   race (coder-ride race, 14.11): Ride.Start(..., opts: StartOpts?) — {noFinish (the map Finish is ignored: the race
--     finish = the last RaceGate), locked (held on the grid until Ride.SetLocked(false) = GO), hype (meter at start)};
--     Ride.SetLocked(on); Ride.ForceFinish() (= crossing a Finish: combo banked, glide brake, Ride.Finished).
-- Character attributes: see Feedback.SetAttrs. Pieces: Controller (+ GroundStep / AirStep / Landing / Grind /
-- Contacts / Steering), Balance, Edge, Track, Ground, Tricks (+ Combo, Hype), Feedback, Rider, Bike, Camera, Input.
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
local Bike = require(script.Bike)
local BikeRider = require(script.BikeRider)
local BikeGround = require(script.BikeGround)
local BikeRig = require(Shared:WaitForChild("BikeRig"))
local Util = require(script.Util)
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
export type StartOpts = { noFinish: boolean?, locked: boolean?, hype: number? } -- race
export type State = {
	active: boolean,
	speed: number,
	lean: number,
	zone: string,
	distance: number,
	time: number,
	maxSpeed: number,
	greenHalf: number?, -- v2: half-width of the green zone now (bike Stability × Difficulty)
	edge: number?, -- v2: body inclination onto the edge, ° (+ = right)
	danger: number?, -- v2: 0..1 how close to a fall (either axis)
	edgeName: string?, -- v3: "Toe" / "Heel" / "Flat"
	edgeAngle: number?, -- v3: bike edge angle, ° (≥ 0)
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
	Rider: any, -- Rider (snowboard) or BikeRider (bike v1): Apply / Compress / Reset
	Rig: BikeRig.Rig?, -- bike v1: wheels / fork / crank joints
	Audio: RideAudio.RideAudio,
	Recorder: Ghost.Recorder,
	Bike: Model?,
	BikeCreated: boolean,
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
	-- v9 (Daniil 19:57 «камера трясётся»): the ride steps in RenderStep, right before the camera, with the render dt —
	-- one clock for the rider and the camera. Measured v8: the controller stepped in Heartbeat (its own dt) while the
	-- camera used the render dt; they differ by ~3 ms rms per frame, so at 180 studs/s the drawn rider jumped 0.37 studs
	-- rms (2.9 max) along the travel against the camera (correlation with the dt mismatch −0.95). LastRender = os.clock()
	-- of the last RenderStep step: without rendering (headless test) Heartbeat steps instead.
	LastRender: number,
	Frozen: boolean, -- tutorial v2: the director holds the ride (step skipped, the body held at FrozenCF)
	FrozenCF: CFrame?,
	Locked: boolean, -- race: on the grid before GO (input read and dropped, the body held at LockCF, no Freeze event)
	LockCF: CFrame?,
}

-- tutorial v2: while frozen the pose/anim clock runs at this share of real time (a breath of slow motion, not a still)
local FREEZE_POSE_RATE = 0.06
-- tutorial v2: speed assist (minSpeed / maxSpeed) pulls toward the band at this rate, studs/s²
local ASSIST_ACCEL = 70

export type Assist = { gravityMul: number?, forgive: boolean?, minSpeed: number?, maxSpeed: number? }
type Director = (ctrl: any, inp: Input.State, dt: number) -> (Input.State?, boolean?)
local director: Director? = nil
local assist: Assist? = nil

local session: Session? = nil
local lastBanks: { any } = {} -- v4: banks of the last finished/stopped run
local lastRecording: Ghost.Recording? = nil
local ghost: Ghost.Player? = nil
local ghostHidden = false

local optional = Feedback.Optional

local function bikeStats(bikeId: string): Controller.Stats
	local d = Config.BikeDefaults
	local stats = { MaxSpeed = d.MaxSpeed, Stability = d.Stability, Grip = d.Grip }
	local cfg = optional(Shared, "BikeConfig")
	local entry: any = nil
	if type(cfg) == "table" then
		entry = (type(cfg.Bikes) == "table" and cfg.Bikes[bikeId]) or cfg[bikeId]
		if not entry then -- array form { {Id = ..}, .. }
			for _, e in (type(cfg.Bikes) == "table" and cfg.Bikes or cfg) :: any do
				if type(e) == "table" and e.Id == bikeId then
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

-- tutorial v2: hold the body where it is (PlatformStand: without this, physics would let it fall between frames)
local function hold(s: Session)
	if not s.Frozen then
		s.Frozen = true
		s.FrozenCF = s.Root.CFrame
		Ride.Event:Fire("Freeze", true)
	end
	s.Root.CFrame = s.FrozenCF :: CFrame
	s.Root.AssemblyLinearVelocity = Vector3.zero
	s.Root.AssemblyAngularVelocity = Vector3.zero
end

local function applyAssist(ctrl: any, dt: number)
	local a = assist
	ctrl.AirGravityMul = if a and a.gravityMul then a.gravityMul else 1
	ctrl.Forgive = a ~= nil and a.forgive == true
	if not a or ctrl.Airborne or ctrl.Grind or ctrl.Wall then
		return
	end
	local sp = ctrl.Vel.Magnitude
	if sp < 1 then
		return
	end
	local want = sp
	if a.minSpeed and sp < a.minSpeed then
		want = math.min(a.minSpeed, sp + ASSIST_ACCEL * dt)
	elseif a.maxSpeed and sp > a.maxSpeed then
		want = math.max(a.maxSpeed, sp - ASSIST_ACCEL * dt)
	end
	if want ~= sp then
		ctrl.Vel *= want / sp
	end
end

local function heartbeat(s: Session, dt: number)
	local ctrl = s.Ctrl
	if s.HandedOff then
		return
	end
	local inp = Input.Get() -- read every frame (taps are consumed here), frozen or not
	if s.Locked then -- race grid: no input reaches the bike until GO; the pose and the camera stay live
		local cf = s.LockCF or s.Root.CFrame
		s.LockCF = cf
		s.Root.CFrame = cf
		s.Root.AssemblyLinearVelocity = Vector3.zero
		s.Root.AssemblyAngularVelocity = Vector3.zero
		return
	end
	local frozen = false
	local dir = director
	if dir and not ctrl.Crashed and not ctrl.Finished then
		local ok, i2, fr = pcall(dir, ctrl, inp, dt)
		if ok then
			inp = i2 or inp
			frozen = fr == true
		else
			warn("[Ride] director error — removed:", i2)
			director = nil
		end
	end
	if frozen then
		hold(s)
		return
	elseif s.Frozen then
		s.Frozen, s.FrozenCF = false, nil
		Ride.Event:Fire("Freeze", false)
	end
	applyAssist(ctrl, dt)
	local wasFinished = ctrl.Finished
	if not ctrl.Crashed then
		ctrl:Step(dt, inp)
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
		speed = ctrl.Speed, grounded = (not ctrl.Airborne or (ctrl.Air ~= nil and ctrl.Air.Micro == true)) and ctrl.Grind == nil, ice = ctrl.Ice, yellow = yellow, danger = ctrl.Edge:Danger(),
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

-- bike v1 (GDD §4.5): wheels roll with the speed, bars follow the steer, the crank turns while pedalling (freewheel
-- otherwise); the rider sits on the seat or stands over the frame (speed / downhill / air), feet on the pedals,
-- hands on the grips. v2: the trick poses of Ride/Anim (BikeLib) move the bike, hands, feet and body.
local function bikePoseStep(s: Session, dt: number)
	local ctrl = s.Ctrl
	local anim = s.Anim:Step(ctrl, dt) -- v2: trick poses + whole turns (whip / barspin / bike flip / manual)
	local rig = s.Rig
	local speed = ctrl.Speed
	if rig then
		local roll = speed / rig.WheelR
		local crank = 0
		if ctrl.Pedal > 0.05 then
			crank = math.min(roll / Config.BikeGear, Config.BikeCrankMaxRate) * ctrl.Pedal
			crank = math.max(crank, Config.BikeCrankMinRate * ctrl.Pedal)
		end
		BikeRig.Drive(rig, BikeGround.BarAngle(ctrl) + BikeRider.SteerExtra(anim), -roll * dt, -crank * dt)
	end
	local a = ctrl.Air
	local flying = ctrl.Airborne and not (a ~= nil and a.Micro == true)
	local slope = math.sin(math.rad(Config.BikeStandSlopeDeg))
	local downhill = Util.ramp(-ctrl.Heading.Y, slope, slope + 0.15)
	local stand = math.max(Util.ramp(speed, Config.BikeStandFrom, Config.BikeStandFull), downhill,
		if flying or ctrl.Grind or ctrl.Wall then 1 else 0, ctrl.Pedal * Config.BikePedalStand)
	local leanK = math.clamp(ctrl.BikeLean / math.max(Config.BikeLeanMaxDeg, 1), -1, 1)
	s.Rider:Apply({
		Stand = stand,
		Crouch = ctrl.Charge * Config.BikeChargeCrouch + ctrl.Brake * Config.BikeBrakeCrouch,
		Lean = leanK * Config.BikeBodyLeanDeg,
		Steer = ctrl.EdgeIn,
		Anim = anim,
	}, dt)
end

local function poseStep(s: Session, rawDt: number)
	local ctrl = s.Ctrl
	if ctrl.Crashed then
		return
	end
	local dt = if s.Frozen then rawDt * FREEZE_POSE_RATE else rawDt
	if Config.BikeMode then
		bikePoseStep(s, dt)
		return
	end
	local a = ctrl.Air
	if a and a.Micro then
		a = nil -- v10: a micro-air keeps the snow pose (carve steer, crouch, tuck)
	end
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
	local flying = ctrl.Airborne and not (air ~= nil and air.Micro == true) -- v10: a micro-air = the snow camera
	return {
		Focus = ctrl.Pos,
		Heading = s.CamHeading :: Vector3,
		Up = if ctrl.Wall then Vector3.yAxis else ctrl.Up, -- v6: on a wall the camera stays level
		AirHeight = if flying and air then air.Height else 0,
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
		Airborne = flying,
		AirTime = if flying then ctrl.AirTime else 0,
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
		local weld = s.Root:FindFirstChild("BikeWeld")
		if weld then
			weld:Destroy()
		end
		if s.BikeCreated and s.Bike then
			s.Bike:Destroy()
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
function Ride.Start(startCFrame: CFrame, zone: number, bikeId: string, trackPoints: { Vector3 }?, initialVelocity: Vector3?,
	opts: StartOpts?)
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
	local ctrl = Controller.new(root, rootHeight, startCFrame, bikeStats(bikeId), track, stance, initialVelocity)
	if opts and opts.noFinish then
		(ctrl :: any).NoFinish = true -- Contacts skips the map Finish
	end
	root.CFrame = ctrl:BikeCFrame() * CFrame.new(0, rootHeight, 0)
	root.AssemblyLinearVelocity = ctrl.Vel
	local bike, created, rig = Bike.Attach(char, root, rootHeight, bikeId)
	if rig then
		ctrl.HalfBase = rig.WheelBase / 2
	end

	local s: Session = {
		Trove = trove,
		Char = char,
		Hum = hum,
		Root = root,
		Ctrl = ctrl,
		Rider = if Config.BikeMode then BikeRider.new(char, rig, rootHeight) else Rider.new(char),
		Rig = rig,
		Audio = RideAudio.new(root),
		Recorder = Ghost.NewRecorder(zone, bikeId),
		Bike = bike,
		BikeCreated = created,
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
		LastRender = -1,
		Frozen = false,
		FrozenCF = nil,
		Locked = opts ~= nil and opts.locked == true,
		LockCF = if opts and opts.locked then root.CFrame else nil,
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
	if opts and opts.hype and opts.hype > 0 then
		s.Hype:Add(opts.hype) -- race: the meter kept through a crash respawn
	end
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
	-- v9: the ride steps right before the camera (Camera − 1) with the render dt: the drawn rider and the camera share
	-- one clock (no rider-vs-camera jitter). Heartbeat only stands in while nothing renders (headless tests).
	RunService:BindToRenderStep("SnowboardRide", Enum.RenderPriority.Camera.Value - 1, function(dt: number)
		s.LastRender = os.clock()
		heartbeat(s, dt)
	end)
	trove:Add(function()
		RunService:UnbindFromRenderStep("SnowboardRide")
	end)
	trove:Connect(RunService.Heartbeat, function(dt: number)
		if os.clock() - s.LastRender > Config.RenderFallbackAfter then
			heartbeat(s, dt)
		end
	end)
	-- Motor6D.Transform is written before physics/render, after the Animator would have run
	trove:Connect(RunService.PreSimulation, function(dt: number)
		poseStep(s, dt)
		if ghost and not s.Frozen then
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

-- race: hold on the grid (true) / GO (false). The body stays where Ride.Start put it; Ride.Start(..., {locked}) starts held.
function Ride.SetLocked(on: boolean)
	local s = session
	if not s then
		return
	end
	if on and not s.Locked then
		s.LockCF = s.Root.CFrame
	end
	s.Locked = on
end

-- race: the finish line is ours (last RaceGate) — same path as riding into a Finish volume (combo banked, glide
-- brake, Ride.Finished on the next frame). No-op unless riding.
function Ride.ForceFinish()
	local s = session
	if not s or s.HandedOff then
		return
	end
	local c = s.Ctrl
	if c.Crashed or c.Finished then
		return
	end
	c.Finished = true
	c.OnEvent("Finish", nil)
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

-- ── tutorial v2 (12.11, Daniil 15:51): scripted first run ─────────────────────────────────────────────
-- The director runs every ride frame before the step (all runs until cleared): it may replace the input
-- (autopilot) and/or return frozen = true — the step is skipped (time, speed, air all kept), the body is held,
-- the camera keeps following, the pose breathes at FREEZE_POSE_RATE. Event("Freeze", on) on each change.
function Ride.SetDirector(fn: Director?)
	director = fn
end

function Ride.IsFrozen(): boolean
	local s = session
	return s ~= nil and s.Frozen
end

-- gravityMul: × air gravity (a longer flight); forgive: every landing is CLEAN, never a landing crash;
-- minSpeed / maxSpeed: on the snow the speed is pulled into this band. nil = all off.
function Ride.SetAssist(a: Assist?)
	assist = a
end

-- Fills the Hype meter (Uber ready at once).
function Ride.FillHype()
	local s = session
	if s then
		s.Hype.Value = TrickCfg.HypeMax
		s.Ctrl.UberReady = true
	end
end

-- Starts an Uber now if the air allows it (the stick picks it, neutral = None). true = started.
function Ride.TryUber(): boolean
	local s = session
	if not s or not s.Ctrl.Airborne then
		return false
	end
	local inp = s.Ctrl.LastInput or { edge = 0, weight = 0 }
	return AirStep.StartUber(s.Ctrl, inp)
end

Input.Start()
Ride.Track = Track
return Ride
