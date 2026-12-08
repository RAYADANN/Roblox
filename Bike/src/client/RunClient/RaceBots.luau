--!strict
-- RaceBots (coder-ride race, GDD «Боты»): the pose of server race bots on this client — the same BikeRider / BikeRig
-- as other players' riders (RunClient/Others) — plus smoothing of their CFrame between server ticks.
-- A bot = Model tagged `RaceBot`: R15 rig (Humanoid + HumanoidRootPart) with a `Bike` model welded to the root (as
-- BikeService does for players). The server moves the root (anchored, ~20 Hz) and sets attributes on the model:
--   Speed (studs/s), Steer (−1..1, + = right), Airborne (bool), Trick (string, "" = none; grab / Uber names of
--   TrickConfig / Anim.BikeLib, a full name like «Backside 360 No-Hander» works too).
-- Here, per bot and frame:
-- contracts «Race» (14.11): the server moves the root with AlignPosition / AlignOrientation (server-owned physics →
-- Roblox already interpolates) — then nothing is done to the CFrame here. Smoothing below only works for an ANCHORED
-- root that the server sets by CFrame (if that ever changes):
--   * CFrame: every new replicated root CFrame is a sample (seen as «the root is not where we put it»); the root is
--     drawn BotInterpDelay s behind the newest sample, interpolated between samples (extrapolated ≤ BotExtrapolate);
--     only for an anchored root (an unanchored, physics-replicated one is already smooth); farther than BotInterpFar —
--     left to replication;
--   * pose: wheels roll by Speed, the cranks turn by Pedal (0 = freewheel), the bars, bike and body lean by Steer,
--     Spin (° of the server's 360 in the air) turns rider + bike about the hips, in the air the rider stands
--     up and plays the trick clip of Trick (Anim/BikeLib grab, Anim/BikeUbers), else an air style; landing bounce;
--   * LOD by camera distance: < BotPoseMid every frame, < BotPoseFar at BotMidRate Hz, farther — no pose.
local CollectionService = game:GetService("CollectionService")
local RunService = game:GetService("RunService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local RideConfig = require(Shared:WaitForChild("RideConfig")) :: any
local TrickConfig = require(Shared:WaitForChild("TrickConfig")) :: any
local BikeRig = require(Shared:WaitForChild("BikeRig")) :: any

local RaceBots = {}

local TAG = "RaceBot"
local PEDAL_RATE = 0.35 -- crank turns per wheel turn (the look of pedalling, as Others)
local MAX_SAMPLES = 8

type Sample = { T: number, CF: CFrame }
type Bot = {
	Model: Model,
	Root: BasePart,
	Rider: any?,
	Rig: any?,
	Anim: any?,
	Samples: { Sample },
	Written: CFrame?, -- what we wrote last (anything else in Root.CFrame = a new server sample)
	Lean: number,
	Stand: number,
	Crouch: number,
	Trick: string,
	Air: boolean,
	PoseAcc: number,
	AirStyle: number,
}

local bots: { [Model]: Bot } = {}
local RiderMod: any = nil
local BikeRiderMod: any = nil
local AnimPlayer: any = nil
local BikeLib: any = nil
local grabNames: { string } = {} -- longest first (Superman Seat Grab before Superman)
local uberNames: { string } = {}

local function sortedKeys(t: { [string]: any }): { string }
	local out = {}
	for k in t do
		table.insert(out, k)
	end
	table.sort(out, function(a, b)
		return #a > #b
	end)
	return out
end

local function now(): number
	return os.clock()
end

local function add(model: Instance)
	if not model:IsA("Model") or bots[model] then
		return
	end
	local root = model:FindFirstChild("HumanoidRootPart") or model.PrimaryPart
	if not (root and root:IsA("BasePart")) then
		return -- not streamed in yet: the step retries via the tag list
	end
	bots[model] = {
		Model = model, Root = root, Rider = nil, Rig = nil, Anim = nil,
		Samples = { { T = now(), CF = root.CFrame } }, Written = nil,
		Lean = 0, Stand = 0, Crouch = 0, Trick = "", Air = false, PoseAcc = 0, AirStyle = 1,
	}
end

local function remove(model: Instance)
	local b = bots[model :: Model]
	if not b then
		return
	end
	bots[model :: Model] = nil
	if b.Rider and model.Parent then
		pcall(b.Rider.Reset, b.Rider)
	end
end

-- BikeRider for the bot (once its rig and bike are there)
local function ensureRider(b: Bot): boolean
	if b.Rider then
		return b.Rider.Valid == true
	end
	local bike = b.Model:FindFirstChild("Bike")
	local rig = if bike and bike:IsA("Model") then BikeRig.Read(bike) else nil
	if not rig then
		return false
	end
	local ok, r = pcall(BikeRiderMod.new, b.Model, rig, RiderMod.RootHeight(b.Model))
	if not ok or not r then
		return false
	end
	b.Rider, b.Rig, b.Anim = r, rig, AnimPlayer.new()
	return r.Valid == true
end

-- ── CFrame smoothing ──────────────────────────────────────────────────────────────────────────────────
-- CFrames read back from a part are float32: compare with a tolerance, never with ==
local function same(a: CFrame, c: CFrame): boolean
	return (a.Position - c.Position).Magnitude < 0.01 and a.LookVector:Dot(c.LookVector) > 0.99999
		and a.UpVector:Dot(c.UpVector) > 0.99999
end

local function sample(b: Bot)
	local cf = b.Root.CFrame
	local w = b.Written
	if w and same(cf, w) then
		return
	end
	local s = b.Samples
	local last = s[#s]
	if last and same(last.CF, cf) then
		return
	end
	table.insert(s, { T = now(), CF = cf })
	if #s > MAX_SAMPLES then
		table.remove(s, 1)
	end
end

local function interp(b: Bot): CFrame?
	local s = b.Samples
	local n = #s
	if n == 0 then
		return nil
	end
	local t = now() - RideConfig.Race.BotInterpDelay
	if n == 1 or t <= s[1].T then
		return s[1].CF
	end
	for i = n - 1, 1, -1 do
		local a, c = s[i], s[i + 1]
		if t >= a.T then
			if t <= c.T then
				return a.CF:Lerp(c.CF, (t - a.T) / math.max(c.T - a.T, 1e-3))
			end
			-- past the newest sample: extrapolate along the last step a little (late packet)
			local over = math.min(t - c.T, RideConfig.Race.BotExtrapolate)
			local dt = math.max(c.T - a.T, 1e-3)
			local vel = (c.CF.Position - a.CF.Position) / dt
			return c.CF + vel * over
		end
	end
	return s[n].CF
end

-- ── pose ──────────────────────────────────────────────────────────────────────────────────────────────
local function findName(list: { string }, trick: string): string?
	for _, n in list do
		if string.find(trick, n, 1, true) then
			return n
		end
	end
	return nil
end

local function trickClip(b: Bot, trick: string, air: boolean)
	local A = b.Anim
	if not A then
		return
	end
	if trick ~= b.Trick or air ~= b.Air then
		local wasAir = b.Air
		b.Trick, b.Air = trick, air
		local uber = if trick ~= "" then findName(uberNames, trick) else nil
		local grab = if trick ~= "" and not uber then findName(grabNames, trick) else nil
		if uber then
			A:Play("trick", BikeLib.Ubers[uber], { Fade = 0.08, Speed = 1 / math.max(TrickConfig.UberTime or 1.4, 0.2), Restart = true })
		elseif grab then
			local g = BikeLib.Grabs[grab]
			A:Play("trick", g.Clip, { Fade = 0.08 })
			A:SetBlend("trick", g.Tweak, 0.5)
		elseif air then
			b.AirStyle = b.AirStyle % #BikeLib.AirStyleNames + 1
			A:Play("trick", BikeLib.AirStyles[BikeLib.AirStyleNames[b.AirStyle]], { Fade = 0.15 })
		else
			A:Stop("trick", 0.15)
		end
		if wasAir and not air then
			A:Play("land", BikeLib.Land, { Fade = 0.05, Restart = true })
			if b.Rider then
				b.Rider:Compress(0.6)
			end
		end
	end
end

-- Crashed (contracts: the bot slides and lies ≤ RaceConfig.CrashTime, joints intact): bike on its side, rider thrown
-- over it, hands and feet off — read as a fall from 30 studs, no physics
local DOWN: { [string]: number } = {
	BRoll = 82, BY = -0.5, BYaw = 25, BodyRoll = 70, PY = -0.9, PX = 0.6, Knees = 0.6, CPitch = 20, HPitch = -10,
	LOff = 1, ROff = 1, LAb = 50, RAb = 70, LSh = 30, RSh = -20, LFree = 1, RFree = 1, LFx = -0.4, RFx = 0.5, LFy = 0.6,
}

local function pose(b: Bot, dt: number)
	local m = b.Model
	if m:GetAttribute("Crashed") == true then
		if b.Anim then
			b.Anim:Stop("trick", 0.05)
			b.Trick, b.Air = "", false
		end
		b.Rider:Apply({ Stand = 0, Crouch = 0, Lean = 0, Steer = 0, Anim = DOWN }, dt)
		return
	end
	local speed = tonumber(m:GetAttribute("Speed")) or 0
	local steer = math.clamp(tonumber(m:GetAttribute("Steer")) or 0, -1, 1)
	local air = m:GetAttribute("Airborne") == true
	local trick = m:GetAttribute("Trick")
	trickClip(b, if type(trick) == "string" then trick else "", air)
	local k = 1 - math.exp(-6 * dt)
	b.Stand += ((if air or speed > RideConfig.Race.BotStandSpeed then 1 else 0) - b.Stand) * k
	b.Crouch += ((if air then 0.3 else 0) - b.Crouch) * k
	-- lean into the turn (the bike and the body together), level in the air
	b.Lean += ((if air then 0 else steer * RideConfig.Race.BotLeanDeg) - b.Lean) * k
	local anim: { [string]: number } = if b.Anim then table.clone(b.Anim:Step(dt)) else {}
	anim.BRoll = (anim.BRoll or 0) + b.Lean
	-- the server's spin (° of the current 360 in the air): the whole rider and bike turn about the hips
	local spin = tonumber(m:GetAttribute("Spin")) or 0
	if spin ~= 0 then
		anim.BodyYaw = (anim.BodyYaw or 0) + spin
		anim.BYaw = (anim.BYaw or 0) + spin
	end
	local leanK = b.Lean / math.max(RideConfig.Race.BotLeanDeg, 1)
	b.Rider:Apply({ Stand = b.Stand, Crouch = b.Crouch, Lean = leanK * RideConfig.BikeBodyLeanDeg, Steer = steer, Anim = anim }, dt)
	local rig = b.Rig
	if rig and rig.WheelR > 0 then
		local roll = (if air then 0 else speed) / rig.WheelR * dt
		local pedal = tonumber(m:GetAttribute("Pedal"))
		local crank = roll * PEDAL_RATE * (if pedal then math.clamp(pedal, 0, 1) else 1) -- Pedal 0 = freewheel
		pcall(BikeRig.Drive, rig, steer * 0.25 + BikeRiderMod.SteerExtra(anim), -roll, -crank)
	end
end

local function step(dt: number)
	local cam = workspace.CurrentCamera
	local camPos = if cam then cam.CFrame.Position else Vector3.zero
	local C = RideConfig.Race
	for model, b in bots do
		if not model.Parent or not b.Root.Parent then
			remove(model)
			continue
		end
		if model:GetAttribute("Ragdolled") == true then
			-- a ragdolled bot (if the server ever does it): hand the joints back, no smoothing (physics moves it)
			if b.Rider and #b.Samples > 0 then -- once per fall
				pcall(b.Rider.Reset, b.Rider)
			end
			b.Written, b.Samples = nil, {}
			continue
		end
		local dist = (b.Root.Position - camPos).Magnitude
		-- CFrame: newest server sample in, our smoothed (and leaned) frame out
		if b.Root.Anchored and dist < C.BotInterpFar then
			sample(b)
			local cf = interp(b)
			if cf then
				b.Root.CFrame = cf
				b.Written = cf
			end
		else
			b.Written = nil
		end
		if dist > C.BotPoseFar then
			continue
		end
		b.PoseAcc += dt
		if dist > C.BotPoseMid and b.PoseAcc < 1 / C.BotMidRate then
			continue
		end
		local pdt = b.PoseAcc
		b.PoseAcc = 0
		if ensureRider(b) then
			pose(b, math.min(pdt, 0.1))
		end
	end
end

function RaceBots.Start()
	local ok, mod = pcall(function()
		local ride = script.Parent.Parent:WaitForChild("Ride")
		local anim = ride:WaitForChild("Anim")
		return {
			R = require(ride:WaitForChild("Rider") :: ModuleScript),
			B = require(ride:WaitForChild("BikeRider") :: ModuleScript),
			P = require(anim:WaitForChild("Player") :: ModuleScript),
			L = require(anim:WaitForChild("BikeLib") :: ModuleScript),
		}
	end)
	if not ok then
		warn("[Race] RaceBots: Ride modules missing — bots stay unposed:", mod)
		return
	end
	RiderMod, BikeRiderMod, AnimPlayer, BikeLib = mod.R, mod.B, mod.P, mod.L
	grabNames = sortedKeys(BikeLib.Grabs)
	uberNames = sortedKeys(BikeLib.Ubers)
	for _, m in CollectionService:GetTagged(TAG) do
		add(m)
	end
	CollectionService:GetInstanceAddedSignal(TAG):Connect(add)
	CollectionService:GetInstanceRemovedSignal(TAG):Connect(remove)
	local retry = 0
	-- PreSimulation: after the Animator (as Ride / Others), so Motor6D.Transform is not overwritten
	RunService.PreSimulation:Connect(function(dt)
		retry += dt
		if retry > 1 then -- tagged before its root streamed in
			retry = 0
			for _, m in CollectionService:GetTagged(TAG) do
				add(m)
			end
		end
		local ok2, err = pcall(step, dt)
		if not ok2 then
			warn("[Race] RaceBots:", err)
		end
	end)
end

return RaceBots
