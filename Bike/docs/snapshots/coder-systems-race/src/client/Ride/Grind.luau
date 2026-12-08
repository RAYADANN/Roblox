--!strict
-- Grind (v4, GDD §3-bis «Перила и боксы»): sliding on parts tagged Rail / Box (contracts v4: axis = LookVector,
-- length = Size.Z, top face = the slide surface). Lock-on when the motion runs along the rail within ±GrindSnapDeg
-- (from the air, or riding onto a box from the snow). Bike yaw vs the rail picks the trick: < BoardslideFromDeg =
-- 50-50, else Boardslide (bike across). On the rail: slope pull + friction along the axis, and an honest balance
-- mini-game — Bal −1..1 (+ = falling to the right of travel) is an inverted pendulum with smooth noise that grows
-- with time on the rail; the stick left/right moves the body. |Bal| = 1 → slip off (soft) or, when it went fast
-- (an over-correction), crash. v5: Lipslide (entered tail-first over the rail), Nose/Tail Press (GRAB on a 50-50,
-- stick W/centre or S), each segment of a slide pays as its own trick. Jump (release) pops off the rail with the ollie charge; the end of the rail = fly off.
-- Events: "GrindStart" {name, box}, "GrindEnd" {name, time, box, how = "end"/"jump"/"slip"}.
-- `c` = the Controller. Air is started through c:BeginAir (no require cycle with AirStep).

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Shared = ReplicatedStorage:WaitForChild("Shared")
local Config = require(Shared:WaitForChild("RideConfig"))
local Trick = require(Shared:WaitForChild("TrickConfig"))
local Track = require(script.Parent.Track)
local Util = require(script.Parent.Util)

local flatten, safeUnit, sgn, yaw, angleAbout = Util.flatten, Util.safeUnit, Util.sgn, Util.yaw, Util.angleAbout

local Grind = {}

export type State = {
	Part: BasePart,
	Box: boolean,
	Sign: number, -- travel along +LookVector (+1) or against it (−1)
	Z: number, -- position along the axis (part space)
	Speed: number,
	Rel: number, -- bike nose vs travel, rad (0 / π = 50-50, ±π/2 = boardslide)
	Name: string,
	Bal: number,
	BalVel: number,
	Time: number,
	Seed: number,
	Base: string, -- v5: entry name (50-50 / Boardslide / Lipslide); Name = live (+ presses)
	Parts: { { Name: string, T: number } }, -- v5: segments of this slide (a press in the middle = 2 tricks)
}

export type Check = { Sign: number, Z: number, Rel: number, Name: string, Speed: number, Bal: number }

function Grind.IsRail(part: BasePart): (boolean, boolean)
	local tags = Track.TagsOf(part)
	return tags.Rail == true or tags.Box == true, tags.Box == true
end

-- Part space: LookVector = −Z, RightVector = +X (right of travel = RightVector × Sign).
-- Geometry only: can the rider lock onto this rail now? Returns (ok, Check | reason). reason "angle" = was on it but
-- crossing (the caller bounces the rider off instead of locking).
function Grind.Check(c: any, part: BasePart, fromAir: boolean): (boolean, any)
	if c.Grind or c.Crashed or c.Finished then
		return false, "busy"
	end
	local until_ = c.GrindIgnore[part]
	if until_ and c.Time < until_ then
		return false, "ignored"
	end
	local cf, size = part.CFrame, part.Size
	local lp = cf:PointToObjectSpace(c.Pos)
	if math.abs(lp.Z) > size.Z / 2 - 0.2 or math.abs(lp.X) > size.X / 2 + Trick.GrindSnapSide then
		return false, "off"
	end
	local dy = lp.Y - size.Y / 2
	if dy < -Trick.GrindSnapBelow or dy > Trick.GrindSnapAbove then
		return false, "off"
	end
	local up = cf.UpVector
	if fromAir and c.Vel:Dot(up) > 6 then
		return false, "rising"
	end
	local v = flatten(c.Vel, up)
	if v.Magnitude < 4 then
		return false, "slow"
	end
	local axis = cf.LookVector
	local along = v.Unit:Dot(axis)
	if math.deg(math.acos(math.clamp(math.abs(along), 0, 1))) > Trick.GrindSnapDeg then
		return false, "angle"
	end
	local sign = sgn(along)
	local travel = axis * sign
	local rel = angleAbout(travel, safeUnit(flatten(c.Nose, up), travel), up)
	local fold = math.min(math.abs(rel), math.pi - math.abs(rel))
	local name: string
	if math.deg(fold) >= Trick.BoardslideFromDeg then
		name, rel = "Boardslide", sgn(rel) * math.pi / 2
	else
		name, rel = "50-50", if math.abs(rel) > math.pi / 2 then math.pi else 0
	end
	-- a sloppy entry (off-centre, drifting sideways) starts the balance off-centre: honest, no dice
	local side = v:Dot(travel:Cross(up))
	if name == "Boardslide" and math.abs(side) > 3 then
		-- v5 Lipslide: the trailing end crossed the rail first (the leading end points away from the drift)
		local lead = (c.Nose * c.Dir):Dot(travel:Cross(up))
		if sgn(lead) ~= sgn(side) then
			name = "Lipslide"
		end
	end
	if Config.BikeMode then -- bike v2: pegs — the bike always runs along the rail, nose first (Double Peg)
		name, rel = Trick.BikeGrindBase, 0
	end
	local bal = math.clamp(side / 30 + lp.X * sign / (size.X / 2 + Trick.GrindSnapSide) * 0.3, -0.45, 0.45)
	return true, { Sign = sign, Z = lp.Z, Rel = rel, Name = name, Speed = math.max(v:Dot(travel), Trick.GrindMinSpeed), Bal = bal } :: Check
end

function Grind.Enter(c: any, part: BasePart, k: Check)
	local _, box = Grind.IsRail(part)
	c.Grind = {
		Part = part, Box = box, Sign = k.Sign, Z = k.Z, Speed = k.Speed, Rel = k.Rel, Name = k.Name,
		Bal = k.Bal, BalVel = 0, Time = 0, Seed = (c.Time * 7.31) % 50, Base = k.Name, Parts = { { Name = k.Name, T = 0 } },
	} :: State
	c.Airborne, c.Air, c.OnRamp, c.Spin = false, nil, false, 0
	c.Braking, c.Brake = false, 0
	c.Edge.Catch, c.Edge.Wash, c.Edge.Pre = 0, 0, 0
	if k.Rel == math.pi then
		c.Dir = -1 -- landed tail first on a 50-50: riding switch along the rail
	elseif k.Rel == 0 then
		c.Dir = 1
	end
	c.OnEvent("GrindStart", { name = k.Name, box = box })
end

-- Leaves the rail into the air. how: "end" / "jump" / "slip". pop = studs/s up along the rail normal.
function Grind.Exit(c: any, how: string, pop: number, side: number?)
	local g: State? = c.Grind
	if not g then
		return
	end
	c.Grind = nil
	c.GrindIgnore[g.Part] = c.Time + Trick.GrindIgnoreTime
	local up = if g.Part.Parent then g.Part.CFrame.UpVector else Util.UP
	local travel = safeUnit(flatten(c.Vel, up), c.Heading)
	c.Vel = travel * g.Speed + up * pop + travel:Cross(up) * (side or 0)
	c.OnEvent("GrindEnd", { name = g.Name, time = g.Time, box = g.Box, how = how, parts = g.Parts })
	-- a boardslide turns the bike back into the line on the way off (the landing would be sideways otherwise)
	local unwind = if g.Name == "Boardslide" then -g.Rel else nil
	c:BeginAir({ popped = how == "jump", unwind = unwind, rail = true }) -- v10: off a rail is never a micro-air
end

local function crashOff(c: any, g: State)
	local up = g.Part.CFrame.UpVector
	local travel = g.Part.CFrame.LookVector * g.Sign
	-- thrown toward the side it fell to; the bike stops on the rail
	c.Edge.CatchSide = sgn(travel:Cross(up):Dot(c:BikeRight()) * g.Bal)
	c.Grind = nil
	c:Crash("rail")
end

-- v5 presses (bike v2: Feeble / Smith on the pegs): GRAB on a 50-50 → Nose Press (stick centre / W) or Tail Press (S). Name changes start a new part.
local function press(g: State, inp: any)
	local name = g.Base
	if Config.BikeMode then -- bike v2: TRICK on the pegs: ↑ / centre = Feeble, ↓ = Smith
		if inp.grab then
			name = if (inp.weight or 0) < -0.4 then Trick.BikeGrindDown else Trick.BikeGrindUp
		end
	elseif g.Base == "50-50" and inp.grab then
		name = if (inp.weight or 0) < -0.4 then "Tail Press" else "Nose Press"
	end
	if name ~= g.Name then
		g.Name = name
		table.insert(g.Parts, { Name = name, T = 0 })
	end
end

function Grind.Step(c: any, dt: number, inp: any)
	local g: State? = c.Grind
	if not g then
		return
	end
	local part = g.Part
	if not part.Parent then
		Grind.Exit(c, "end", Trick.GrindExitPop)
		return
	end
	local cf, size = part.CFrame, part.Size
	local up, axis = cf.UpVector, cf.LookVector * g.Sign
	-- along the rail: slope pull − friction, never stalls
	local friction = Trick.GrindFriction * (if g.Box then Trick.BoxFrictionMul else 1)
	g.Speed = math.clamp(g.Speed + (Trick.GrindSlopeAccel * -axis.Y - friction) * dt, Trick.GrindMinSpeed, Config.AbsoluteMaxSpeed)
	g.Z -= g.Sign * g.Speed * dt -- part space: LookVector = −Z
	g.Time += dt
	press(g, inp)
	local part_ = g.Parts[#g.Parts]
	part_.T += dt
	-- balance: inverted pendulum + smooth noise that grows on long grinds; the stick moves the body
	local boxMul = if g.Box then Trick.GrindBoxMul else 1
	local wob = Trick.GrindWobble * (1 + Trick.GrindWobbleGrow * g.Time) * boxMul * math.clamp(g.Speed / 60, 0.6, 1.6)
	local noise = math.noise(g.Time * Trick.GrindWobbleFreq, g.Seed) * 2
	local acc = Trick.GrindTopple * boxMul * g.Bal + noise * wob + math.clamp(inp.edge, -1, 1) * Trick.GrindInputAccel
	g.BalVel = (g.BalVel + acc * dt) * math.exp(-Trick.GrindDamping * dt)
	g.Bal += g.BalVel * dt
	-- pose / render state
	c.Pos = cf:PointToWorldSpace(Vector3.new(0, size.Y / 2, g.Z))
	c.Up = up
	c.Nose = yaw(axis, up, g.Rel)
	c.Heading = c.Nose * c.Dir
	c.Vel = axis * g.Speed
	local right = axis:Cross(up)
	local s = sgn(right:Dot(c:BikeRight()))
	c.Edge.Theta = Trick.GrindRollDeg * g.Bal * s
	c.Edge.Phi = Trick.GrindLeanDeg * g.Bal * s
	c.Edge.PhiVel = 0
	c.YawRate = 0
	if math.abs(g.Bal) >= 1 then
		if math.abs(g.BalVel) > Trick.GrindCrashRate then
			crashOff(c, g)
		else
			Grind.Exit(c, "slip", Trick.GrindExitPop, sgn(g.Bal) * Trick.GrindSlipSide)
		end
		return
	end
	if math.abs(g.Z) > size.Z / 2 then
		Grind.Exit(c, "end", Trick.GrindExitPop)
	end
end

-- v5 pose: −1 tail press … +1 nose press, 0 otherwise.
function Grind.Press(c: any): number
	local g: State? = c.Grind
	if not g then
		return 0
	end
	return if g.Name == "Nose Press" then 1 elseif g.Name == "Tail Press" then -1 else 0
end

-- 0..1 live balance for the HUD (+ = falling right of travel), nil off the rail.
function Grind.Balance(c: any): number?
	local g: State? = c.Grind
	return if g then math.clamp(g.Bal, -1, 1) else nil
end

return Grind
