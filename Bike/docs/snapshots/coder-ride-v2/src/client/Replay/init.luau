--!strict
-- Replay (coder-replay, GDD «Объём недели и монетизация» → «Повтор заезда»): watch your last run, for filming.
-- API for ui:
--   Replay.Open(): boolean   — results / lobby only (never while riding); false = nothing to show
--   Replay.Close()           — back to where the player was (results screen / lobby)
--   Replay.Available(): boolean
--   Signals: Opened(), Closed(), StateChanged(state), Event(kind, args) — recorded game events re-fired during
--     playback (kind: "Trick" {name, points, kind} | "Landed" {quality} | "Bone" {bone, name, cash} |
--     "Stunt" {kind, value, cash} | "Ride" (rideKind, value) | "Fx" (fxName, …)) — for sound / ui overlays.
--   Replay.GetState() → {open, playing, time, duration, speed, camera, fov, uiHidden}
--   Controls: SetPlaying(b) / TogglePlay() / Seek(t) / SetSpeed(s) / SetCamera(mode) / SetFov(f) / SetUiHidden(b)
--   Keys: Space play/pause · ←/→ ±2 s · ↑/↓ speed · 1–5 cameras · H hide UI (double tap on touch brings it back).
-- Recording: Replay.Recorder (RunClient.RunStarted → Results/Lobby), mannequin: Replay.Dummy, cameras:
-- Replay.Cameras, bar: Replay.Panel (minimal, ui v4 may restyle). Studio: player attribute DevOpenReplay = true / any new value.
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Signal = require(ReplicatedStorage:WaitForChild("Packages"):WaitForChild("Signal"))
local Config = require(Shared:WaitForChild("ReplayConfig"))
local Fx = require(Shared:WaitForChild("Fx")) :: any
local Format = require(script.Format)
local Recorder = require(script.Recorder)
local Dummy = require(script.Dummy)
local Cameras = require(script.Cameras)
local Controls = require(script.Controls)
local Panel = require(script.Panel)
local Screen = require(script.Screen)

local player = Players.LocalPlayer

local Replay = {}
Replay.Opened = Signal.new()
Replay.Closed = Signal.new()
Replay.StateChanged = Signal.new()
Replay.Event = Signal.new()
Replay.Config = Config
Replay.Recorder = Recorder

export type State = {
	open: boolean,
	playing: boolean,
	time: number,
	duration: number,
	speed: number,
	camera: string,
	fov: number,
	uiHidden: boolean,
}
local state: State = {
	open = false,
	playing = false,
	time = 0,
	duration = 0,
	speed = Config.DefaultSpeed,
	camera = Config.DefaultCamera,
	fov = Config.FovDefault,
	uiHidden = false,
}

type Session = {
	Rec: Recorder.Recording,
	Dummy: Dummy.Dummy,
	Cam: Cameras.State,
	EvNext: number,
}
local session: Session? = nil
local built: { rec: Recorder.Recording?, dummy: Dummy.Dummy? } = { rec = nil, dummy = nil }
local panel: Panel.Panel? = nil
local setButton: ((boolean) -> ())? = nil
local RunClient: any = nil
local FX_NAMES = { "SnowSpray", "Boost", "Wobble", "Land", "Crash", "BoneBreak", "SpinRing", "TrickTrail", "Grab", "Uber",
	"ComboBank", "Pop", "LandClean", "LandSloppy", "GrindStart", "GrindStop", "BoostTrail" }

local function refreshButton()
	if setButton then
		local ph = if RunClient then RunClient.Phase() else ""
		setButton(Config.ShowOwnButton and session == nil and ph == "Results" and Replay.Available())
	end
end

local function changed()
	refreshButton()
	if panel then
		panel:SetPlaying(state.playing)
		panel:SetSpeed(state.speed)
		panel:SetCamera(state.camera)
		panel:SetFov(state.fov)
		panel:SetShown(not state.uiHidden)
	end
	Replay.StateChanged:Fire(table.clone(state))
end

function Replay.GetState(): State
	return table.clone(state)
end

local function riding(): boolean
	local ph = if RunClient then RunClient.Phase() else "Lobby"
	return ph == "Riding" or ph == "Crashed" or ph == "Starting" or ph == "Countdown"
end

function Replay.Available(): boolean
	local rec = Recorder.Last()
	return rec ~= nil and rec.Snapshot ~= nil and rec.Duration >= Config.MinDuration and not Recorder.IsRecording()
		and not riding()
end

-- ── playback ───────────────────────────────────────────────────────────────────────────────────────────────────
local function eventIndex(events: { Recorder.Event }, t: number): number -- first event with e.t > t
	local lo, hi = 1, #events + 1
	while lo < hi do
		local mid = (lo + hi) // 2
		if events[mid].t <= t then
			lo = mid + 1
		else
			hi = mid
		end
	end
	return lo
end

local function stopFx(s: Session)
	pcall(Fx.StopRider, s.Dummy.Model)
	pcall(Fx.TrickTrail, s.Dummy.Model, 0)
end

local function fire(s: Session, e: Recorder.Event)
	if e.k == "Fx" then
		local name = e.a[1]
		local f = Fx[name]
		if type(f) == "function" then
			local args = table.create(#e.a - 1)
			for i = 2, #e.a do
				args[i - 1] = Recorder.Resolve(e.a[i], s.Dummy.Model, function(k)
					return Dummy.PartOf(s.Dummy, k)
				end)
			end
			local ok, err = pcall(f, table.unpack(args, 1, #e.a - 1))
			if not ok then
				warn("[Replay] Fx." .. tostring(name), err)
			end
		end
	end
	Replay.Event:Fire(e.k, table.unpack(e.a))
end

local function posAt(rec: Recorder.Recording, t: number): Vector3
	local b, n = rec.Buf, rec.Count
	local i = Format.Find(b, n, t)
	local j = math.min(i + 1, n - 1)
	local t0, t1 = Format.Time(b, i), Format.Time(b, j)
	local p0 = Format.PartPos(b, i, Format.Focus)
	if t1 <= t0 then
		return p0
	end
	return p0:Lerp(Format.PartPos(b, j, Format.Focus), math.clamp((t - t0) / (t1 - t0), 0, 1))
end

local function frame(dt: number)
	local s = session
	local cam = workspace.CurrentCamera
	if not (s and cam) then
		return
	end
	local rec = s.Rec
	local prev = state.time
	if state.playing then
		local t = math.min(prev + dt * state.speed, state.duration)
		state.time = t
		if t - prev <= Config.FireEventsMaxJump then
			local ev = rec.Events
			while s.EvNext <= #ev and ev[s.EvNext].t <= t do
				fire(s, ev[s.EvNext])
				s.EvNext += 1
			end
		else
			s.EvNext = eventIndex(rec.Events, t)
		end
		if t >= state.duration then
			state.playing = false
			changed()
		end
	end
	Dummy.Pose(s.Dummy, rec.Buf, rec.Count, state.time)
	local w = Config.VelocityWindow
	local focus = posAt(rec, state.time)
	local t0 = math.max(state.time - w, 0)
	local vel = if state.time - t0 > 1e-3 then (focus - posAt(rec, t0)) / (state.time - t0) else Vector3.zero
	cam.CameraType = Enum.CameraType.Scriptable
	cam.CFrame = Cameras.Step(s.Cam, dt, focus, vel)
	cam.FieldOfView = state.fov
	Screen.Step()
	if panel then
		panel:SetTime(state.time, state.duration)
	end
end

-- ── API ────────────────────────────────────────────────────────────────────────────────────────────────────────
function Replay.Open(): boolean
	if session then
		return true
	end
	if not Replay.Available() then
		warn("[Replay] nothing to show (no recording / still riding)")
		return false
	end
	local rec = Recorder.Last() :: Recorder.Recording
	if built.rec ~= rec then
		if built.dummy then
			built.dummy.Model:Destroy()
		end
		built.rec, built.dummy = rec, Dummy.new(rec.Snapshot :: Model)
	end
	local dummy = built.dummy :: Dummy.Dummy
	local cam = workspace.CurrentCamera
	local focus0 = Format.PartPos(rec.Buf, 0, Format.Focus)
	local s: Session = {
		Rec = rec,
		Dummy = dummy,
		Cam = Cameras.new(cam.CFrame, focus0, posAt(rec, Config.VelocityWindow) - focus0),
		EvNext = 1,
	}
	session = s
	state.open, state.playing, state.time = true, true, 0
	state.duration = Format.Time(rec.Buf, rec.Count - 1)
	state.uiHidden = false
	dummy.Model.Parent = workspace
	Dummy.Pose(dummy, rec.Buf, rec.Count, 0)
	stopFx(s)
	Screen.Enter(player, cam)
	Cameras.SetMode(s.Cam, state.camera, focus0)
	Cameras.Snap(s.Cam, focus0)
	Controls.Start(Config.Free.StickRadius)
	RunService:BindToRenderStep("SnowboardReplay", Enum.RenderPriority.Last.Value, frame)
	changed()
	Screen.SetPanel(true, panel and panel.Gui)
	print(string.format("[Replay] ready %.1f s, %d samples, %d events", state.duration, rec.Count, #rec.Events))
	Replay.Opened:Fire()
	return true
end

function Replay.Close()
	local s = session
	if not s then
		return
	end
	session = nil
	RunService:UnbindFromRenderStep("SnowboardReplay")
	Controls.Stop()
	stopFx(s)
	s.Dummy.Model.Parent = nil
	state.open, state.playing, state.uiHidden = false, false, false
	Screen.SetPanel(false, panel and panel.Gui)
	Screen.Leave()
	changed()
	Replay.Closed:Fire()
end

function Replay.SetPlaying(on: boolean)
	if not session then
		return
	end
	if on and state.time >= state.duration - 1e-3 then
		Replay.Seek(0)
	end
	state.playing = on
	changed()
end

function Replay.TogglePlay()
	Replay.SetPlaying(not state.playing)
end

function Replay.Seek(t: number)
	local s = session
	if not s then
		return
	end
	local before = state.time
	state.time = math.clamp(t, 0, state.duration)
	s.EvNext = eventIndex(s.Rec.Events, state.time)
	stopFx(s)
	if math.abs(state.time - before) > 3 then
		Cameras.Snap(s.Cam, posAt(s.Rec, state.time))
	end
end

function Replay.SetSpeed(sp: number)
	state.speed = math.clamp(sp, 0.05, 4)
	changed()
end

function Replay.SetCamera(mode: string)
	local s = session
	if not table.find(Config.Cameras, mode) then
		return
	end
	state.camera = mode
	if s then
		Cameras.SetMode(s.Cam, mode, posAt(s.Rec, state.time))
	end
	changed()
end

function Replay.SetFov(f: number)
	state.fov = math.clamp(f, Config.FovMin, Config.FovMax)
	changed()
end

function Replay.SetUiHidden(on: boolean)
	if not session then
		return
	end
	state.uiHidden = on
	Screen.SetPanel(not on, panel and panel.Gui)
	changed()
	if on then
		Screen.Hint(if Controls.TouchSens() then "Double tap to show controls" else "Press H to show controls")
	end
end

local function stepSpeed(d: number)
	local i = table.find(Config.Speeds, state.speed) or table.find(Config.Speeds, 1) or 1
	Replay.SetSpeed(Config.Speeds[math.clamp(i + d, 1, #Config.Speeds)])
end

local function onKey(input: InputObject, gp: boolean)
	if not session or gp or input.UserInputType ~= Enum.UserInputType.Keyboard then
		return
	end
	local k = input.KeyCode
	if k == Enum.KeyCode.Space then
		Replay.TogglePlay()
	elseif k == Enum.KeyCode.Left then
		Replay.Seek(state.time - Config.SeekStep)
	elseif k == Enum.KeyCode.Right then
		Replay.Seek(state.time + Config.SeekStep)
	elseif k == Enum.KeyCode.Up then
		stepSpeed(1)
	elseif k == Enum.KeyCode.Down then
		stepSpeed(-1)
	elseif k == Enum.KeyCode.H then
		Replay.SetUiHidden(not state.uiHidden)
	else
		local n = k.Value - Enum.KeyCode.One.Value + 1
		if n >= 1 and n <= #Config.Cameras then
			Replay.SetCamera(Config.Cameras[n])
		end
	end
end

local lastTap = 0
local function onTap()
	if session and state.uiHidden then
		local now = os.clock()
		if now - lastTap <= Config.DoubleTapShow then
			Replay.SetUiHidden(false)
		end
		lastTap = now
	end
end

-- ── wiring (Boot.client) ───────────────────────────────────────────────────────────────────────────────────────
function Replay.Start(runClient: any, ride: any)
	RunClient = runClient
	Recorder.HookFx(Fx, FX_NAMES)
	panel = Panel.new(player:WaitForChild("PlayerGui"), {
		Play = Replay.TogglePlay,
		Seek = function(f: number)
			Replay.Seek(f * state.duration)
		end,
		Speed = Replay.SetSpeed,
		Camera = Replay.SetCamera,
		Fov = Replay.SetFov,
		Hide = function()
			Replay.SetUiHidden(true)
		end,
		Exit = Replay.Close,
	})
	panel.Gui.Enabled = false
	Screen.Own(panel.Gui)
	setButton = Screen.Button(player:WaitForChild("PlayerGui"), Config.DisplayOrder, function()
		Replay.Open()
	end)
	RunService.Heartbeat:Connect(Recorder.Step)
	runClient.RunStarted:Connect(function(zone: number)
		Replay.Close()
		local c = player.Character
		if c then
			Recorder.Begin(c, zone)
		end
	end)
	runClient.PhaseChanged:Connect(function(phase: string)
		if phase == "Results" or phase == "Lobby" then
			Recorder.Stop()
		end
		refreshButton()
	end)
	runClient.Returning:Connect(function(on: boolean)
		if on then
			Replay.Close()
		end
	end)
	runClient.BoneBroken:Connect(function(info)
		Recorder.Event("Bone", info)
	end)
	runClient.Stunt:Connect(function(ev)
		Recorder.Event("Stunt", ev)
	end)
	if ride then
		ride.Trick:Connect(function(info)
			Recorder.Event("Trick", info)
		end)
		ride.Landed:Connect(function(info)
			Recorder.Event("Landed", info)
		end)
		ride.Event:Connect(function(kind, value)
			Recorder.Event("Ride", kind, value)
		end)
	end
	UserInputService.InputBegan:Connect(onKey)
	UserInputService.TouchTap:Connect(onTap)
	player.CharacterRemoving:Connect(function()
		Recorder.Stop()
	end)
	if RunService:IsStudio() then
		player:GetAttributeChangedSignal("DevOpenReplay"):Connect(function()
			-- any new truthy value (true / a counter set by the server; a local reset would not replicate back)
			local v = player:GetAttribute("DevOpenReplay")
			if v ~= nil and v ~= false then
				print("[Replay] dev open →", Replay.Open())
			end
		end)
	end
end

return Replay
