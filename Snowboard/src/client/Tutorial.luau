--!strict
-- Tutorial v2 (12.11, Daniil 15:51 «сценарный туториал»): the newcomer's first run is a short script with freezes.
--   1 TURN  — the run starts → FREEZE + «[A] [D] TURN». A/D (stick X, touch stick) → the ride goes on and turns.
--   2 JUMP  — autopilot (input taken over) steers to the nearest kicker ahead on the line (model with a `Lip`, faces
--             tagged `Ramp`, ≤ KickerMax studs) with enough speed; on the kicker face just before the lip → FREEZE +
--             «[SPACE] JUMP». Press → the autopilot holds the jump through the lip and lets go = the usual ollie pop.
--   3 SPIN  — in the air → FREEZE + «[A] / [D] SPIN». Press → the player spins (air control is his).
--   4 FLIP  — SpinTime later → FREEZE + «[W] / [S] FLIP» → flip.
--   5 UBER  — Hype filled to the top → FREEZE + «[E] UBER» → Uber. Air gravity × AirGravityMul (long flight) and the
--             landing is always CLEAN in this air (Ride.SetAssist forgive).
--   6 READY — touch-down → «NICE! YOU'RE READY» → normal game; TutorialDone = true (saved to the profile).
--   7 TUCK  — (18.11, Daniil) shown right after TURN, BEFORE the autopilot (no freeze: the player rides on): «HOLD SHIFT —
--             TUCK FOR SPEED». TuckHold s of Tuck held on the snow (or TuckTimeout s) → the script goes on. Number 7 is only
--             an id (hint + analytics «TutorialTuck»); in time it sits between 1 and 2. Skipped when a kicker is close.
-- No kicker within KickerMax after TURN → steps 2–5 wait for the first natural kicker (FREEZE on its face) or a big
-- air the player makes himself. Score / Cash of this run count as usual. A crash mid-script → the next run goes on
-- from the autopilot (TURN is not asked again). Freeze = Ride director flag: the step is skipped (speeds kept), the
-- camera stays live; TutorialFx dims the world and muffles the sound; the hint UI draws a vignette.
-- API (ui/Bridge.Tutorial): Step() → 1..7 | nil (hint shown), Changed(step?), Frozen() / FrozenChanged(on),
--   Completed(step), Active(), Reset() (Settings «SHOW AGAIN»), Start().
-- Studio dev: workspace attribute `TutorialDevStep` = 1..7 → that hint only (UI check); 0 → run the script even with
-- TutorialDone = true. nil = off. `TutorialDevAuto` = true → each freeze is «pressed» by itself (MCP virtual keys do
-- not reach the ride input) and stages are logged.
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local CollectionService = game:GetService("CollectionService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Signal = require(ReplicatedStorage:WaitForChild("Packages"):WaitForChild("Signal"))

local Tutorial = {}
Tutorial.Changed = Signal.new() -- (step: number?)
Tutorial.Completed = Signal.new() -- (step: number)
Tutorial.FrozenChanged = Signal.new() -- (on: boolean)

Tutorial.STEP = { TURN = 1, JUMP = 2, SPIN = 3, FLIP = 4, UBER = 5, READY = 6, TUCK = 7 }
Tutorial.STEPS = 7

Tutorial.CONFIG = {
	MinRunTime = 0.6, -- s into the run before the TURN freeze (the drop-in camera settles)
	TuckHold = 1.0, -- s of Tuck held on the snow that count (TUCK hint, after TURN)
	TuckTimeout = 3.0, -- s: the TUCK hint goes away by itself (not counted)
	TuckKickerGap = 90, -- studs: a kicker closer than speed × TuckTimeout + this → no TUCK hint (the jump steps first)
	TurnFreeTime = 0.9, -- s the player turns by himself after TURN before the autopilot takes over
	PressAxis = 0.5, -- stick / key share that counts as a press during a freeze
	KickerMin = 60, -- studs: a kicker closer than this is too late to steer onto
	KickerMax = 400, -- studs ahead on the line (Daniil): none → steps 2–5 wait for a natural jump
	KickerSide = 0.45, -- max sideways offset as a share of the distance ahead (reachable without a hard turn)
	KickerAlign = 0.5, -- min cos between the travel and the kicker axis
	AutoMinSpeed = 115, -- studs/s on the approach: enough for a long air (assist pulls the speed into the band)
	AutoMaxSpeed = 175,
	AutoTimeout = 14, -- s: the kicker was not reached → natural mode
	SteerGain = 2.6, -- edge input per rad of heading error
	SteerLookMin = 18, -- studs: pursuit point ahead on the kicker axis …
	SteerLookMax = 70,
	LipFreezeTime = 0.14, -- s before the lip (at the current speed) the JUMP freeze comes …
	LipFreezeMin = 9, -- … at least this many studs before it
	AirFreezeAt = 0.16, -- s into the air (after the coyote pop) → SPIN freeze
	SpinTime = 0.4, -- s of spinning before the FLIP freeze (Daniil: ~0.4 s)
	FlipTime = 0.55, -- s of flipping before the UBER freeze (or the flip is near a full turn)
	AirGravityMul = 0.4, -- × air gravity in the scripted air until the Uber starts (room for spin + flip + Uber)
	UberRetry = 0.15, -- s after the UBER press: not started → Ride.TryUber()
	NaturalMinLandIn = 0.9, -- s of air left that make a player-made jump worth the air script (natural mode)
	ReadyTime = 2.6, -- s «NICE! YOU'RE READY» stays
	Sfx = "ExclaimNice", -- Audio/Sfx key on each press (quiet)
	SfxVolume = 0.35,
	SfxReady = "ExclaimHuge",
	SfxReadyVolume = 0.5,
}

local player = Players.LocalPlayer
local client = script.Parent

local Ride: any = nil
local store: any = nil
local Sfx: any = nil

type Kicker = { Lip: Vector3, Dir: Vector3, Model: Instance }

-- session progress (a rejoin before the end starts over)
local turnDone = false
local tuckDone = false
local tuckT = 0 -- s of Tuck held in the TUCK stage
local scriptDone = false
-- per run
local runCtrl: any = nil
local skipCtrl: any = nil -- the run during which «SHOW AGAIN» was pressed (the script starts on the next run)
local stage = "Idle"
local stageT = 0
local target: Kicker? = nil
local autoT = 0
local current: number? = nil
local frozen = false
local started = false

local FROZEN_STAGES = { Turn = true, Lip = true, AirSpin = true, AirFlip = true, AirUber = true }
local HINT = { Turn = 1, Lip = 2, AirSpin = 3, AirFlip = 4, AirUber = 5, Ready = 6, Tuck = 7 }
local UP = Vector3.yAxis

local function flat(v: Vector3): Vector3
	return Vector3.new(v.X, 0, v.Z)
end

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
	return if n and n >= 0 and n <= Tutorial.STEPS then math.floor(n) else nil
end

local function scriptActive(): boolean
	return not scriptDone and (devStep() == 0 or not flagDone())
end

local function play(key: string, volume: number)
	if Sfx then
		pcall(Sfx.Play, key, { volume = volume })
	end
end

local function publish()
	local dev = devStep()
	local step = if dev and dev > 0 then dev else HINT[stage]
	if step ~= current then
		current = step
		Tutorial.Changed:Fire(step)
	end
	local fz = FROZEN_STAGES[stage] == true
	if fz ~= frozen then
		frozen = fz
		Tutorial.FrozenChanged:Fire(fz)
	end
end

local function go(name: string)
	if stage ~= name then
		stage, stageT = name, 0
		publish()
		if RunService:IsStudio() and workspace:GetAttribute("TutorialDevAuto") ~= nil then
			print("[Tutorial] stage", name)
		end
	end
end

local function done(step: number)
	Tutorial.Completed:Fire(step)
	play(Tutorial.CONFIG.Sfx, Tutorial.CONFIG.SfxVolume)
end

local function finishScript()
	scriptDone = true
	Ride.SetAssist(nil)
	print("[Tutorial] scenario done — TutorialDone = true")
	if store then
		store.set("TutorialDone", true)
	else
		player:SetAttribute("Setting_TutorialDone", true)
	end
end

-- ── kickers ──────────────────────────────────────────────────────────────────────────────────────────
local function kickerOf(model: Instance?): Kicker?
	local lip = model and model:FindFirstChild("Lip")
	if not (model and lip and lip:IsA("BasePart")) then
		return nil
	end
	local far: BasePart? = nil
	local best = -1
	for _, p in model:GetChildren() do
		if p:IsA("BasePart") and CollectionService:HasTag(p, "Ramp") then
			local d = (p.Position - lip.Position).Magnitude
			if d > best then
				far, best = p, d
			end
		end
	end
	if not far then
		return nil
	end
	local axis = flat(lip.Position - far.Position)
	if axis.Magnitude < 1 then
		return nil
	end
	return { Lip = lip.Position, Dir = axis.Unit, Model = model }
end

local function pickKicker(ctrl: any): Kicker?
	local C = Tutorial.CONFIG
	local pos = ctrl.Pos :: Vector3
	local hv = flat(ctrl.Vel)
	local hd = if hv.Magnitude > 1 then hv.Unit else flat(ctrl.Heading).Unit
	local seen: { [Instance]: boolean } = {}
	local bestK: Kicker? = nil
	local bestScore = math.huge
	for _, part in CollectionService:GetTagged("Ramp") do
		local m = part.Parent
		if m and not seen[m] and m:FindFirstChild("Lip") then
			seen[m] = true
			local lip = (m :: any).Lip.Position :: Vector3
			local rel = flat(lip - pos)
			local ahead = rel:Dot(hd)
			if ahead >= C.KickerMin and ahead <= C.KickerMax and lip.Y < pos.Y + 5 then
				local side = (rel - hd * ahead).Magnitude
				if side <= ahead * C.KickerSide then
					local k = kickerOf(m)
					if k and k.Dir:Dot(hd) >= C.KickerAlign then
						local score = ahead + side * 1.5
						if score < bestScore then
							bestK, bestScore = k, score
						end
					end
				end
			end
		end
	end
	return bestK
end

-- edge input toward a pursuit point on the kicker axis (converges onto the centre line of the face)
local function steerTo(ctrl: any, k: Kicker): number
	local C = Tutorial.CONFIG
	local pos = ctrl.Pos :: Vector3
	local t = flat(k.Lip - pos):Dot(k.Dir) -- studs before the lip along the axis
	local look = math.clamp(t * 0.5, C.SteerLookMin, C.SteerLookMax)
	local aim = k.Lip - k.Dir * math.max(t - look, 0)
	local hv = flat(ctrl.Vel)
	if hv.Magnitude < 1 then
		return 0
	end
	local hd = hv.Unit
	local want = flat(aim - pos)
	if want.Magnitude < 1 then
		return 0
	end
	want = want.Unit
	local right = hd:Cross(UP)
	local ang = math.atan2(want:Dot(right), want:Dot(hd))
	return math.clamp(ang * C.SteerGain, -1, 1)
end

local function autoInput(ctrl: any, inp: any, jump: boolean): any
	local edge = if target then steerTo(ctrl, target :: Kicker) else inp.edge
	local slow = ctrl.Speed < Tutorial.CONFIG.AutoMinSpeed
	return {
		edge = edge, weight = 0, tuck = slow, brake = false, switch = false, digital = false, sens = 1,
		jump = jump, grab = false, boost = false,
	}
end

local function nearLip(ctrl: any): boolean
	if ctrl.Airborne or not ctrl.OnRamp then
		return false
	end
	local k = target
	local rp = ctrl.RampPart
	if rp and (not k or rp.Parent ~= k.Model) then
		k = kickerOf(rp.Parent) -- another kicker under the board: it is the one
	end
	if not k then
		return true -- a ramp without a lip part: freeze on its face
	end
	local d = flat(k.Lip - ctrl.Pos):Dot(k.Dir)
	return d <= math.max(Tutorial.CONFIG.LipFreezeMin, ctrl.Speed * Tutorial.CONFIG.LipFreezeTime)
end

local function realAir(ctrl: any): boolean
	return ctrl.Airborne and ctrl.Air ~= nil and ctrl.Air.Micro ~= true
end

local function startAir()
	Ride.SetAssist({ gravityMul = Tutorial.CONFIG.AirGravityMul, forgive = true })
	go("AirStart")
end

-- ── the script: runs every ride frame (Ride director) ─────────────────────────────────────────────────
local function newRun(ctrl: any)
	runCtrl = ctrl
	target, autoT = nil, 0
	Ride.SetAssist(nil)
	go(if turnDone then "AutoWait" else "StartWait")
end

-- after TURN (and the TUCK hint): pick the kicker → autopilot, or the natural mode
local function beginAuto(ctrl: any)
	local C = Tutorial.CONFIG
	target = pickKicker(ctrl)
	autoT = 0
	if target then
		print(("[Tutorial] autopilot → %s, %.0f studs"):format((target :: Kicker).Model:GetFullName(),
			flat((target :: Kicker).Lip - ctrl.Pos).Magnitude))
		Ride.SetAssist({ minSpeed = C.AutoMinSpeed, maxSpeed = C.AutoMaxSpeed })
		go("Auto")
	else
		print("[Tutorial] no kicker within " .. C.KickerMax .. " studs — jump steps wait for a natural jump")
		go("Natural")
	end
end

-- Studio test only (workspace `TutorialDevAuto` = true): MCP virtual keys do not reach the ride input, so each freeze
-- is «pressed» after DEV_PRESS_AT s and the action is held through its free stage (spin A, flip S).
local DEV_PRESS_AT = 0.5
local function devPress(s: string, inp: any): any
	local o = table.clone(inp)
	local late = stageT >= DEV_PRESS_AT
	if (s == "Turn" and late) or (s == "AirSpin" and late) or s == "Spinning" then
		o.edge = 1
	elseif s == "Tuck" and late then
		o.tuck = true
	elseif (s == "AirFlip" and late) or s == "Flipping" then
		o.edge, o.weight = 1, -1
	elseif s == "Lip" and late then
		o.jump = true
	elseif s == "AirUber" and late then
		o.boost = true
	end
	return o
end

local function direct(ctrl: any, inp: any, dt: number): (any, boolean)
	if not scriptActive() then
		if stage ~= "Idle" and stage ~= "Ready" then
			Ride.SetAssist(nil)
			go("Idle")
		end
		return nil, false
	end
	if ctrl == skipCtrl then
		return nil, false -- «SHOW AGAIN» pressed during this run: the script waits for the next one
	end
	if ctrl ~= runCtrl or stage == "Idle" then
		newRun(ctrl)
	end
	local C = Tutorial.CONFIG
	stageT += dt
	local s = stage
	if RunService:IsStudio() and workspace:GetAttribute("TutorialDevAuto") == true then
		inp = devPress(s, inp)
	end
	if s == "StartWait" then
		if ctrl.Time >= C.MinRunTime and not ctrl.Airborne then
			go("Turn")
			return inp, true
		end
	elseif s == "Turn" then
		if math.abs(inp.edge) < C.PressAxis then
			return inp, true
		end
		turnDone = true
		done(1)
		go("TurnFree")
	elseif s == "TurnFree" or s == "AutoWait" then
		local wait = if s == "TurnFree" then C.TurnFreeTime else C.MinRunTime
		if stageT >= wait and not ctrl.Airborne then
			if s == "TurnFree" and not tuckDone then
				-- TUCK hint first, unless a kicker would be reached before it is over
				local k = pickKicker(ctrl)
				local reach = ctrl.Speed * C.TuckTimeout + C.TuckKickerGap
				if k and flat(k.Lip - ctrl.Pos).Magnitude < reach then
					tuckDone = true
					beginAuto(ctrl)
				else
					tuckT = 0
					go("Tuck")
				end
			else
				beginAuto(ctrl)
			end
		end
	elseif s == "Tuck" then
		-- no freeze, the player rides on; held Tuck on the snow adds up (a sustained hold, not a tap)
		if inp.tuck and not ctrl.Airborne then
			tuckT += dt
		end
		if tuckT >= C.TuckHold then
			tuckDone = true
			done(Tutorial.STEP.TUCK)
			beginAuto(ctrl)
		elseif stageT >= C.TuckTimeout or ctrl.Airborne or ctrl.OnRamp then
			tuckDone = true -- timeout / took off by himself: on, not counted
			beginAuto(ctrl)
		end
	elseif s == "Auto" then
		autoT += dt
		if realAir(ctrl) then
			if ctrl.Air.Ramp then -- took off before the freeze caught it (frame skip): the jump counts
				done(2)
				startAir()
			end
			return autoInput(ctrl, inp, false), false
		end
		if nearLip(ctrl) then
			go("Lip")
			return inp, true
		end
		local k = target :: Kicker
		if autoT > C.AutoTimeout or flat(k.Lip - ctrl.Pos):Dot(k.Dir) < -10 then
			print("[Tutorial] kicker missed — natural mode")
			Ride.SetAssist(nil)
			target = nil
			go("Natural")
			return inp, false
		end
		return autoInput(ctrl, inp, false), false
	elseif s == "Natural" then
		if nearLip(ctrl) then
			go("Lip")
			return inp, true
		end
		if realAir(ctrl) and (ctrl.Air.Ramp or ctrl.Air.Popped) and ctrl.Air.LandIn >= C.NaturalMinLandIn then
			done(2)
			startAir()
		end
	elseif s == "Lip" then
		if not inp.jump then
			return inp, true
		end
		done(2)
		go("Launch")
		return autoInput(ctrl, inp, true), false
	elseif s == "Launch" then
		if realAir(ctrl) then
			startAir()
			return autoInput(ctrl, inp, false), false -- the release in the coyote time = the ollie pop off the lip
		end
		if stageT > 1.5 then -- never left the ramp (stopped on it): give the controls back
			Ride.SetAssist(nil)
			go("Natural")
			return inp, false
		end
		return autoInput(ctrl, inp, true), false
	elseif s == "AirStart" or s == "AirSpin" or s == "Spinning" or s == "AirFlip" or s == "Flipping"
		or s == "AirUber" or s == "Ubering" then
		if not ctrl.Airborne then
			local la = ctrl.LastAir
			print(("[Tutorial] landed %s after %.2f s of air (spin %.0f°, flip %.0f°, uber %s)"):format(
				tostring(la and la.quality), la and la.airTime or 0, la and math.deg(math.abs(la.spin)) or 0,
				la and math.deg(math.abs(la.flip)) or 0, tostring(la and la.uber)))
			go("Ready") -- landed (CLEAN by the assist) — also when the air was shorter than the script
			Ride.SetAssist(nil)
			play(C.SfxReady, C.SfxReadyVolume)
			return inp, false
		end
		local a = ctrl.Air
		if s == "AirStart" then
			if ctrl.AirTime >= C.AirFreezeAt then
				go("AirSpin")
				return inp, true
			end
		elseif s == "AirSpin" then
			if math.abs(inp.edge) < C.PressAxis then
				return inp, true
			end
			done(3)
			go("Spinning")
		elseif s == "Spinning" then
			if stageT >= C.SpinTime then
				go("AirFlip")
				return inp, true
			end
		elseif s == "AirFlip" then
			if math.abs(inp.weight) < C.PressAxis then
				return inp, true
			end
			done(4)
			go("Flipping")
		elseif s == "Flipping" then
			if stageT >= C.FlipTime or (a and math.abs(a.Flip) >= math.rad(300)) then
				Ride.FillHype()
				go("AirUber")
				return inp, true
			end
		elseif s == "AirUber" then
			Ride.FillHype()
			if not (inp.boost or inp.jump) then
				return inp, true
			end
			done(5)
			go("Ubering")
		elseif s == "Ubering" then
			if a and (a.Uber or #a.UberDone > 0) then
				Ride.SetAssist({ forgive = true }) -- the Uber floats by itself: normal gravity from here
			elseif stageT >= C.UberRetry then
				Ride.FillHype()
				Ride.TryUber()
			end
		end
	elseif s == "Ready" then
		if stageT >= C.ReadyTime then
			finishScript()
			go("Idle")
		end
	end
	return inp, false
end

-- ── public ───────────────────────────────────────────────────────────────────────────────────────────
function Tutorial.Step(): number?
	return current
end

function Tutorial.Frozen(): boolean
	return frozen
end

function Tutorial.Active(): boolean
	local dev = devStep()
	return (dev ~= nil and dev > 0) or scriptActive()
end

-- Settings «Show tutorial again»: clear the flag (saved) and this session's progress.
local function restart()
	turnDone, scriptDone, tuckDone = false, false, false
	skipCtrl, runCtrl = runCtrl, nil
	if stage ~= "Idle" then
		go("Idle")
	end
end

function Tutorial.Reset()
	restart()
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
	if not (Ride and Ride.SetDirector) then
		warn("[Tutorial] Ride missing — tutorial off")
		return
	end
	local okF, fx = pcall(function()
		return require(client:WaitForChild("TutorialFx", 10) :: ModuleScript) :: any
	end)
	if okF and fx then
		fx.Start(Tutorial)
	end
	Ride.SetDirector(direct)
	if store and store.changed then
		store.changed:Connect(function(key: string, value: any)
			if key == "TutorialDone" and value == false and (turnDone or scriptDone or runCtrl ~= nil) then
				restart()
			end
		end)
	end
	-- outside the ride (lobby, results, a crash) nothing is frozen and no hint shows; dev hints follow the attribute
	task.spawn(function()
		while true do
			task.wait(0.2)
			local riding = Ride.IsActive()
			if not riding and stage ~= "Idle" and stage ~= "Ready" then
				go("Idle")
				Ride.SetAssist(nil)
			elseif stage == "Ready" and not riding and not scriptDone then
				finishScript() -- the run ended during «READY»: the script was passed
				go("Idle")
			end
			publish()
		end
	end)
end

return Tutorial
