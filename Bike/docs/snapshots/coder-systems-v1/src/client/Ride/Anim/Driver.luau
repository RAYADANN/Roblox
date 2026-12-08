--!strict
-- Anim.Driver (coder-tricks v5; v7 coder-ride: many more poses, Daniil 16:35): turns the ride state into Anim.Player
-- layers every frame — the pose «director». Logic stays in the controller; this only reads it.
--   snow: riding loop (the stance breathes, arms alive), bump catch (legs + arms), wind-up (against the coming spin),
--         rails — own pose per slide (50-50 / Boardslide / Lipslide), presses, balance arms by the rail wobble
--   take-off: Pop (legs snap, arms fly, ollie tuck) → air idle
--   air: a style per air when nothing else happens (9: Wide, Airplane, Victory, Check, Point, Bone, Ball, LookBack,
--        Stride; never the same twice in a row; a long air changes it once), Spin in one of 3 styles (Tight / Open /
--        Lead) per air, grouping by flip kind (back = tuck, front = pike, off-axis = laid-out corkscrew), Open before
--        the landing, Grab (clip per grab + tweak blend; a re-grab cross-fades; spin / style step aside), Uber (clip
--        on the Uber progress, remapped so the bike is back under the feet at UberSafeAt)
--   landing: Land (absorb ∝ impact, arms follow through) or LandSloppy (arms windmill)
-- Output: the channel pose for Rider.Apply(pose.Anim).

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Trick = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("TrickConfig"))
local Config = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("RideConfig"))
local Player = require(script.Parent.Player)
local BikeTurns = require(script.Parent.BikeTurns)
local AirStep = require(script.Parent.Parent.AirStep)
local Grind = require(script.Parent.Parent.Grind)
local Manual = require(script.Parent.Parent.Manual)
-- bike v2 (coder-ride v2): the bicycle poses (Anim/BikeLib, same keys) when RideConfig.BikeMode, else the snowboard ones
local BIKE = Config.BikeMode == true
local Library: any = if BIKE then require(script.Parent.BikeLib) :: any else require(script.Parent.Library) :: any

local STYLE_FROM = 0.22 -- s of air before a style pose (after the pop)
local STYLE_SWAP = 1.4 -- s a style is held in a long, empty air before the next one
local CLIP_SAFE = 0.8 -- Uber clips have the bike back under the feet at this clip time
local UBER_IN, UBER_OUT = 30, 7 -- v8: 1/s the Uber weight comes in (snap) / hands the body back (~0.3 s blend)

local Driver = {}
Driver.__index = Driver

export type Driver = typeof(setmetatable({} :: {
	P: Player.Player,
	WasAir: boolean,
	Rng: Random,
	Style: string,
	StyleT: number,
	Recent: { string },
	SpinStyle: string,
	UberW: number, -- v8: smoothed Uber weight (the pose blends out of the Uber into the next trick)
	Turns: BikeTurns.Turns, -- bike v2: whole turns (whip / barspin / bike flip) + manual pitch
	Pose: Player.Pose, -- bike v2: the output (sprung channels + the procedural turns), reused every frame
}, Driver))

local function sgn(x: number): number
	return if x < 0 then -1 else 1
end

function Driver.new(): Driver
	return setmetatable({
		P = Player.new(), WasAir = false, Rng = Random.new(), Style = Library.AirStyleNames[1], StyleT = 0, Recent = {},
		SpinStyle = "Tight", UberW = 0, Turns = BikeTurns.new(), Pose = {},
	}, Driver)
end

-- next air style: random, never one of the last two
local function pickStyle(self: Driver): string
	local names = Library.AirStyleNames
	local pick = names[1]
	for _ = 1, 8 do
		pick = names[self.Rng:NextInteger(1, #names)]
		if not table.find(self.Recent, pick) then
			break
		end
	end
	table.insert(self.Recent, pick)
	if #self.Recent > 2 then
		table.remove(self.Recent, 1)
	end
	self.Style, self.StyleT = pick, 0
	return pick
end

function Driver.OnEvent(self: Driver, kind: string, value: any)
	local P = self.P
	if kind == "Land" then
		local impact = tonumber(value) or 0
		P:Play("land", Library.Land, { Restart = true, Fade = 0.03, Scale = math.clamp(impact / 60, 0.35, 1.3) })
	elseif kind == "Landed" and type(value) == "table" and value.quality == "Sloppy" then
		P:Play("land2", Library.LandSloppy, { Restart = true, Fade = 0.05 })
	elseif kind == "Pop" or kind == "Takeoff" then
		P:Play("air", Library.Pop, { Restart = true, Fade = 0.04 })
	elseif kind == "Bump" or kind == "Soft" then
		local sp = tonumber(value) or 60
		P:Play("catch", Library.Catch, { Restart = true, Fade = 0.03, Scale = math.clamp(sp / 120, 0.4, 1.2) })
	end
end

local function foldClip(a: any): (Player.Clip, number)
	if a.OffAxis then
		return Library.FoldOff, sgn(a.SpinVel)
	end
	return if a.FlipVel >= 0 then Library.FoldBack else Library.FoldFront, 1
end

local function uberClipTime(up: number): number
	local safe = math.clamp(Trick.UberSafeAt, 0.3, 0.98)
	return if up <= safe then up * CLIP_SAFE / safe else CLIP_SAFE + (up - safe) * (1 - CLIP_SAFE) / (1 - safe)
end

local function air(self: Driver, c: any, a: any, noseX: number, dt: number)
	local P = self.P
	if not self.WasAir then
		pickStyle(self)
		self.SpinStyle = Library.SpinNames[self.Rng:NextInteger(1, #Library.SpinNames)]
		if not P:Playing("air") then
			P:Play("air", Library.Pop, { Fade = 0.15 }) -- off a crest: no pop event, still the air pose
		end
	end
	local up = AirStep.UberProgress(c)
	-- v8: after an Uber the air goes on — its weight eases out, so spin / grab / style blend in smoothly
	local uwT = if up then 1 else 0
	self.UberW += (uwT - self.UberW) * (1 - math.exp(-(if uwT > self.UberW then UBER_IN else UBER_OUT) * dt))
	local uw = self.UberW
	local free = (1 - uw) * (1 - a.Open)
	local grabW = math.clamp(a.GrabW or 0, 0, 1)
	-- spin: chest leads the rotation in this air's style, faster = tighter
	local spinW = math.clamp(math.abs(a.SpinVel) / math.rad(250), 0, 1)
	local spinSign = sgn(a.SpinVel) * -noseX
	P:Play("spin", Library.Spins[self.SpinStyle], { Fade = 0.1, Sign = spinSign })
	P:SetSign("spin", spinSign)
	P:SetWeight("spin", spinW * free * (1 - 0.6 * a.Fold) * (1 - 0.75 * grabW), 12)
	local fold, fsign = foldClip(a)
	P:Play("fold", fold, { Fade = 0.12, Sign = fsign * -noseX })
	P:SetWeight("fold", a.Fold * (1 - uw) * (1 - 0.8 * a.Open), 14)
	P:Play("open", Library.Open, { Fade = 0.08 })
	P:SetWeight("open", a.Open * (1 - uw), 16)
	-- style: only when the air is «empty» (no spin / flip / grab / Uber); a long empty air changes it once
	local styleW = if c.AirTime >= STYLE_FROM then free * (1 - spinW) * (1 - a.Fold) * (1 - grabW) else 0
	if styleW > 0.5 then
		self.StyleT += dt
		if self.StyleT >= STYLE_SWAP and self.StyleT - dt < STYLE_SWAP then
			pickStyle(self)
			self.StyleT = -99 -- once per air
		end
	end
	P:Play("style", Library.AirStyles[self.Style], { Fade = 0.15 })
	P:SetWeight("style", styleW, 8)
	if a.GrabHeld and a.Grab and Library.Grabs[a.Grab] then
		local g = Library.Grabs[a.Grab]
		P:Play("grab", g.Clip, { Fade = 0.07 })
		local tw = a.Tweak
		P:SetBlend("grab", g.Tweak, tw * tw * (3 - 2 * tw))
		P:SetWeight("grab", (1 - 0.7 * a.Open) * (1 - uw), 20)
	else
		P:Stop("grab", 0.12)
	end
	if a.Uber and Library.Ubers[a.Uber.Name] then
		local clip = Library.Ubers[a.Uber.Name]
		P:Play("uber", clip, { Manual = true, Fade = 0.05 })
		P:SetTime("uber", uberClipTime(up or 0) * clip.Len)
		P:SetWeight("air", 0, 10)
	else
		P:Stop("uber", 0.3) -- v8: a soft hand-back to the next trick
		P:SetWeight("air", 1, 6)
	end
	P:SetWeight("wind", 0, 8)
	P:SetWeight("manual", 0, 10)
	P:SetWeight("ride", 0, 10)
	P:SetWeight("rail", 0, 10)
	P:SetWeight("railbal", 0, 10)
end

local function rail(self: Driver, c: any)
	local P = self.P
	local g = c.Grind
	local press = Grind.Press(c)
	if press ~= 0 then
		P:Play("press", Library.Press, { Fade = 0.1, Sign = press })
		P:SetSign("press", press)
	end
	P:SetWeight("press", if press ~= 0 then 1 else 0, 10)
	-- bike v2: Feeble / Smith are their own poses (by the live name), else by the entry
	local clip = g and (Library.Rails[g.Name] or Library.Rails[g.Base]) or Library.Rails["50-50"] or Library.Rails["Double Peg"]
	if g then
		P:Play("rail", clip, { Fade = 0.15 })
	end
	P:SetWeight("rail", if g and press == 0 then 1 else 0, 10)
	local bal = Grind.Balance(c) or 0
	P:Play("railbal", Library.RailBalance, { Fade = 0.1, Sign = sgn(bal) })
	P:SetSign("railbal", sgn(bal))
	P:SetWeight("railbal", math.min(math.abs(bal) * 1.3, 1), 14)
end

local function snow(self: Driver, c: any, noseX: number)
	local P = self.P
	if self.WasAir then
		for _, l in { "spin", "fold", "open", "grab", "uber", "style" } do
			P:Stop(l, 0.12)
		end
		P:Stop("air", 0.25)
	end
	P:Play("wind", Library.Wind, { Fade = 0.1, Sign = sgn(c.WindSign or 1) * -noseX })
	P:SetSign("wind", sgn(c.WindSign or 1) * -noseX)
	P:SetWeight("wind", c.Wind or 0, 14)
	-- the riding loop: alive at speed, quiet in a tuck / on a rail
	P:Play("ride", Library.RideLoop, { Fade = 0.3 })
	local moving = math.clamp((c.Speed or 0) / 40, 0, 1)
	P:SetWeight("ride", if c.Grind then 0 else moving * (1 - 0.7 * math.clamp(c.Tuck or 0, 0, 1)), 4)
	if Library.Manual then -- bike v2: weight back on the wheelie
		local lift = Manual.Pose(c)
		P:Play("manual", Library.Manual, { Fade = 0.1 })
		P:SetWeight("manual", lift, 14)
	end
	rail(self, c)
end

-- Channel pose for this frame.
function Driver.Step(self: Driver, c: any, dt: number): Player.Pose
	local noseX = if BIKE then -1 else -c.Stance -- bike: no stance, Signed channels follow the spin only
	local a = c.Air
	if a and c.Airborne and not a.Micro then -- v10: a micro-air keeps the snow pose
		air(self, c, a, noseX, dt)
	else
		snow(self, c, noseX)
	end
	self.WasAir = a ~= nil and c.Airborne and not a.Micro
	if not self.WasAir then
		self.UberW = 0
	end
	local out = self.P:Step(dt)
	if not BIKE then
		return out
	end
	-- bike v2: copy (Player.Out keeps only sprung channels) + the whole turns on top
	local pose = self.Pose
	table.clear(pose)
	for k, v in out do
		pose[k] = v
	end
	local air = if self.WasAir then a else nil
	local up = AirStep.UberProgress(c)
	BikeTurns.Step(self.Turns, c, air, if up then uberClipTime(up) else nil, dt, pose)
	return pose
end

-- Edit previews (shots): the pose of one named clip held at time t, no springs.
function Driver.Preview(name: string, t: number?): Player.Pose
	local kind, n = string.match(name, "^(%a+):(.+)$")
	local clip: Player.Clip? = nil
	if kind == "Grab" then
		local g = Library.Grabs[n :: string]
		return if g and t and t >= 1 then g.Tweak else if g then Player.Sample(g.Clip, 1) else {}
	elseif kind == "Uber" then
		clip = Library.Ubers[n :: string]
	elseif kind == "Air" then
		clip = Library.AirStyles[n :: string]
	elseif kind == "Spin" then
		clip = Library.Spins[n :: string]
	elseif kind == "Rail" then
		clip = Library.Rails[n :: string]
	elseif kind == "Fold" then
		clip = (Library :: any)["Fold" .. (n :: string)]
	end
	return if clip then Player.Sample(clip, (t or 1) * math.max(clip.Len, 0)) else {}
end

return Driver
