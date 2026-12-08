--!strict
-- Landing (v4, GDD §3-bis «Приземление»): judges the touch-down from the real bike orientation.
--   yaw  = bike axis (either end) vs the motion on the snow, °     → CLEAN ≤ CleanYawDeg (25), SLOPPY ≤ 50
--   tilt = bike up (after the flip) vs the surface normal, °      → CLEAN ≤ CleanTiltDeg, SLOPPY ≤ SloppyTiltDeg
--   still spinning fast, still grabbing, or a hard impact          → no better than SLOPPY
--   impact = speed INTO the surface: a landing slope swallows the drop (soft), the flat from high up is hard —
--   tolerances shrink with hardness, above ImpactCrash = crash "Impact".
-- Worse → crash with the type that matches what hit the snow first: OverNose / OnBack (unfinished flip or the body
-- tipped along the travel), EdgeCatchToe / EdgeCatchHeel (landed sideways or rolled onto an edge), Impact.
-- Events: "Land"(impact) always; judged landings also "LandClean"/"LandBad"(impact) and "Landed"{quality, air}.
-- c.LastAir = summary for Tricks. `c` = the Controller.

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Shared = ReplicatedStorage:WaitForChild("Shared")
local Config = require(Shared:WaitForChild("RideConfig"))
local Trick = require(Shared:WaitForChild("TrickConfig"))
local Ground = require(script.Parent.Ground)
local Grind = require(script.Parent.Grind)
local Util = require(script.Parent.Util)
local MicroAir = require(script.Parent.MicroAir)

local flatten, safeUnit, sgn, ramp = Util.flatten, Util.safeUnit, Util.sgn, Util.ramp

local Landing = {}

export type Summary = {
	spin: number, -- rad, signed (+ = right)
	flip: number, -- rad, signed (+ = back)
	grabs: { [string]: number },
	airTime: number,
	switch: boolean, -- took off switch
	dir: number, -- Dir at take-off (frontside / backside); Air.Switch = took off tail first
	popped: boolean,
	ramp: boolean,
	quality: string, -- "Clean" / "Sloppy"
	rail: boolean, -- landed on a rail / box
	uber: string?, -- v5: Uber done in this air (v8: the first one)
	ubers: { string }?, -- v8: every Uber of this air in order (an air goes on after an Uber)
	list: { any }?, -- v5: grabs in order {Name, T, Tweak, TweakT}
}

-- Bike up after the air flip (world).
function Landing.BikeUp(c: any): Vector3
	local a = c.Air
	if not a or math.abs(a.Flip) < 1e-4 then
		return c.Up
	end
	local axis = safeUnit((c.Nose * c.Dir):Cross(c.Up), c:BikeRight())
	return CFrame.fromAxisAngle(axis, a.Flip):VectorToWorldSpace(c.Up)
end

-- v8: finished Ubers + the one still running (an air may hold several).
local function ubersOf(a: any): { string }?
	if not a then
		return nil
	end
	local out = table.clone(a.UberDone or {})
	if a.Uber then
		table.insert(out, a.Uber.Name)
	end
	return if #out > 0 then out else nil
end

local function summary(c: any, quality: string, rail: boolean): Summary
	local a = c.Air
	return {
		spin = if a then a.Spin else 0, flip = if a then a.Flip else 0, grabs = if a then a.Grabs else {},
		airTime = c.AirTime, switch = if a then a.Switch else false, dir = if a and a.Switch then -1 else 1, -- take-off Dir
		popped = if a then a.Popped else false, ramp = if a then a.Ramp else false, quality = quality, rail = rail,
		uber = (ubersOf(a) or {})[1], list = if a then a.List else nil,
		ubers = ubersOf(a),
	}
end

-- What hit the snow first → crash type (+ CatchSide for edge catches).
local function crashKind(c: any, up: Vector3, n: Vector3, vdir: Vector3, yawRatio: number, tiltRatio: number): string
	local a = c.Air
	if Config.BikeMode then
		-- bike v1 (GDD §5): sideways = the wheels slide out; nose down = over the bars; rear too steep = onto the back
		if yawRatio >= tiltRatio then
			c.Edge.CatchSide = sgn(vdir:Dot(c:BikeRight()))
			return "Washout"
		end
		if up:Dot(n) < 0.25 then
			return if a and a.FlipVel < 0 then "OverNose" else "OnBack"
		end
		local d = up - n * up:Dot(n)
		local fwd, side = d:Dot(vdir), d:Dot(c:BikeRight())
		if math.abs(fwd) >= math.abs(side) then
			return if fwd > 0 then "OverNose" else "OnBack"
		end
		c.Edge.CatchSide = sgn(side)
		return "Washout"
	end
	if yawRatio >= tiltRatio then
		-- landed sideways: the downhill edge bites at once
		c.Edge.CatchSide = sgn(vdir:Dot(c:BikeRight()))
		return if c.Edge.CatchSide * c.Stance > 0 then "EdgeCatchToe" else "EdgeCatchHeel"
	end
	if up:Dot(n) < 0.25 then -- upside down / on the head: the way it was turning
		return if a and a.FlipVel < 0 then "OverNose" else "OnBack"
	end
	local d = up - n * up:Dot(n)
	local fwd, side = d:Dot(vdir), d:Dot(c:BikeRight())
	if math.abs(fwd) >= math.abs(side) then
		return if fwd > 0 then "OverNose" else "OnBack"
	end
	c.Edge.CatchSide = sgn(side)
	return if c.Edge.CatchSide * c.Stance > 0 then "EdgeCatchToe" else "EdgeCatchHeel"
end

-- v5: the bike is still away from the feet (Uber not finished) → no landing possible.
local function uberUnsafe(c: any): boolean
	if c.Forgive then
		return false -- tutorial v2: the scripted first air always lands
	end
	local a = c.Air
	return a ~= nil and a.Uber ~= nil and a.Uber.T / Trick.UberTime < Trick.UberSafeAt
end

local function judged(c: any): boolean
	local a = c.Air
	if a and a.Micro then
		return false -- v10: a micro-air is the snow for the rules: never judged, never a crash, no trick
	end
	if c.AirTime >= Config.LandMinAir then
		return true
	end
	return a ~= nil and (math.abs(a.Spin) > math.rad(90) or math.abs(a.Flip) > math.rad(90))
end

function Landing.Land(c: any, hit: Ground.Hit)
	local n = hit.Normal
	local impact = math.max(0, -c.Vel:Dot(n))
	if c.Forgive then
		impact = math.min(impact, Trick.ImpactSoft) -- tutorial v2: no hard landing
	end
	local vt = flatten(c.Vel, n)
	local up = Landing.BikeUp(c)
	local a = c.Air
	-- v8: a hop over a Terrain lump (not a judged air) — the bike eases onto the ripple's normal instead of snapping
	-- to it (GroundStep follows the rest): the pose and the camera don't twitch on uneven snow
	-- v10: a micro-air (any surface) lands the same way — it already met the snow in flight (Ride/MicroAir)
	local micro = not judged(c) and (hit.Terrain == true or (a ~= nil and a.Micro == true))
	c.Airborne, c.Pos, c.Up = false, hit.Pos, if micro then safeUnit(c.Up:Lerp(n, 0.5), n) else n
	c.Nose = safeUnit(flatten(c.Nose, n), safeUnit(vt, c.Heading))
	c.Ice, c.OnRamp = hit.Ice, hit.Ramp
	c.Rock = hit.Rock == true
	local vdir = safeUnit(vt, c.Nose * c.Dir)
	local along = c.Nose:Dot(vdir)
	local newDir = if Config.BikeMode then 1 else sgn(along) -- bike v1: never switch (backwards = crash below)
	if newDir ~= c.Dir then
		c.Dir = newDir -- landed the other way round (180, 540…)
		c.OnEvent("Switch", c.Dir < 0)
	end
	c.Heading = c.Nose * c.Dir
	c.Balance:Kick(-Config.LandImpactKick * impact)
	c.OnEvent("Land", impact)
	c.Vel = vt
	if not judged(c) then
		if a and a.Micro then
			MicroAir.Log("land MICRO t=%.2f impact=%.1f", c.AirTime, impact)
		else
			MicroAir.Log("land short t=%.2f impact=%.1f (not judged)", c.AirTime, impact)
		end
		c.Air = nil
		return
	end
	local yawDeg = math.deg(math.acos(math.clamp(math.abs(along), 0, 1)))
	local tilt = math.deg(math.acos(math.clamp(up:Dot(n), -1, 1)))
	-- bike v1 (GDD §4.4): front first. Backwards is a full miss; rear wheel first (nose up) is forgiven by
	-- BikeRearFirstDeg; front wheel first at speed is at best SLOPPY.
	local frontFirst = false
	if Config.BikeMode and not c.Forgive then
		yawDeg = math.deg(math.acos(math.clamp(along, -1, 1)))
		local pitch = math.deg(math.asin(math.clamp(-up:Dot(vdir), -1, 1))) -- + = nose up (rear wheel first)
		if pitch > 0 then
			tilt = math.max(0, tilt - math.min(pitch, Config.BikeRearFirstDeg))
		elseif -pitch > Config.BikeFrontFirstDeg and impact > Config.BikeFrontFirstImpact then
			frontFirst = true
		end
	end
	if c.Forgive then
		-- tutorial v2 (Ride.SetAssist forgive): the scripted first air lands CLEAN whatever the rotation — the bike
		-- is set straight on the travel (the trick still counts as done)
		yawDeg, tilt = 0, 0
		c.Nose = vdir * c.Dir
		c.Heading = vdir
		if a then
			a.SpinVel, a.GrabHeld = 0, false
		end
	end
	local hard = ramp(impact, Trick.ImpactSoft, Trick.ImpactSloppy)
	local tol = 1 - Trick.ImpactTolShrink * hard
	if a and not a.Popped and not a.Ramp and c.AirTime < 0.6 then
		tol *= Trick.CrestTolMul -- a crest threw you up while carving: forgive the slip angle
	end
	local yawRatio = yawDeg / (Trick.SloppyYawDeg * tol)
	local tiltRatio = tilt / (Trick.SloppyTiltDeg * tol)
	MicroAir.Log("land AIR t=%.2f impact=%.1f yaw=%.0f tilt=%.0f %s", c.AirTime, impact, yawDeg, tilt,
		if yawRatio > 1 or tiltRatio > 1 or impact > Trick.ImpactCrash then "CRASH" else "ok")
	if uberUnsafe(c) then
		c:Crash("landing", "OverNose")
		return
	elseif impact > Trick.ImpactCrash or (hit.Rock and impact > Config.RockLandCrash) then
		c:Crash("landing", "Impact")
		return
	elseif yawRatio > 1 or tiltRatio > 1 then
		c:Crash("landing", crashKind(c, up, n, vdir, yawRatio, tiltRatio))
		return
	end
	local spinning = a ~= nil and math.abs(a.SpinVel) > math.rad(Trick.CleanSpinRateDeg)
	local grabbing = a ~= nil and a.GrabHeld and Trick.GrabLandSloppy
	local clean = yawDeg <= Trick.CleanYawDeg * tol and tilt <= Trick.CleanTiltDeg * tol and not spinning
		and not grabbing and impact <= Trick.ImpactSloppy and not frontFirst
	local quality = if clean then "Clean" else "Sloppy"
	c.LastAir = summary(c, quality, false)
	c.Air = nil
	-- the body lands on whatever edge the bike touched with (no extra fall here: the judgement above is the fall)
	c.Edge.Theta, c.Edge.Phi, c.Edge.PhiVel = 0, 0, 0
	if clean then
		local sp = vt.Magnitude
		local boostOk = not Config.BikeMode or Config.BikeCleanLandBoost -- v3: no free speed on the bike
		if boostOk and c.AirTime >= Trick.CleanBoostMinAir and sp < Trick.CleanBoostCap then
			sp = math.min(sp * Trick.CleanSpeedMul + Trick.CleanSpeedAdd, Trick.CleanBoostCap)
		end
		c.Vel = vdir * sp
		c.OnEvent("LandClean", impact)
	else
		c.Vel = vt * Trick.SloppySpeedMul
		c.Balance:Kick(-0.6)
		c.OnEvent("LandBad", impact)
	end
	c.OnEvent("Landed", { quality = quality, air = c.LastAir })
end

-- Touch-down on a rail / box from the air. true = now grinding (or crashed); false = not on it (fly on).
-- v6 (Wall.Enter): flew into a wall that becomes a ramp. Never a crash (Daniil: walls are ramps) — only an
-- unfinished Uber. The air is paid when the rotation is about done (spin / flip error within WallLand*Deg): CLEAN,
-- else SLOPPY. Returns false when it crashed.
function Landing.WallTouch(c: any): boolean
	local a = c.Air
	if uberUnsafe(c) then
		c:Crash("landing", "OverNose")
		return false
	end
	if a and judged(c) then
		local function err(x: number, period: number): number
			local r = x % period
			return math.deg(math.min(r, period - r))
		end
		local clean = err(a.Spin, math.pi) <= Config.WallLandYawDeg and err(a.Flip, 2 * math.pi) <= Config.WallLandFlipDeg
			and math.abs(a.SpinVel) <= math.rad(Trick.CleanSpinRateDeg * 2)
		local quality = if clean then "Clean" else "Sloppy"
		c.LastAir = summary(c, quality, false)
		c.Air = nil
		c.OnEvent("Landed", { quality = quality, air = c.LastAir })
	end
	c.Air = nil
	return true
end

function Landing.TouchRail(c: any, part: BasePart): boolean
	local ok, k = Grind.Check(c, part, true)
	if not ok then
		if k == "angle" then
			c.GrindIgnore[part] = c.Time + Trick.GrindIgnoreTime -- crossing it: no lock, no wall
			c.OnEvent("RailBounce", part)
		end
		return false
	end
	local up = Landing.BikeUp(c)
	local n = part.CFrame.UpVector
	local tilt = math.deg(math.acos(math.clamp(up:Dot(n), -1, 1)))
	local judge = judged(c)
	if uberUnsafe(c) or (judge and tilt > Trick.SloppyTiltDeg and not c.Forgive) then
		local vdir = safeUnit(flatten(c.Vel, n), c.Heading)
		c:Crash("landing", crashKind(c, up, n, vdir, 0, 1))
		return true
	end
	local a = c.Air
	local spinning = a ~= nil and math.abs(a.SpinVel) > math.rad(Trick.CleanSpinRateDeg)
	local quality = if tilt <= Trick.CleanTiltDeg and not spinning then "Clean" else "Sloppy"
	local impact = math.max(0, -c.Vel:Dot(n))
	if judge then
		c.LastAir = summary(c, quality, true)
	end
	c.OnEvent("Land", impact * 0.5)
	Grind.Enter(c, part, k)
	if judge then
		c.OnEvent("Landed", { quality = quality, air = c.LastAir })
	end
	return true
end

return Landing
