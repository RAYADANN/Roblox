--!strict
-- Anim.Driver (coder-tricks v5): turns the ride state into Anim.Player layers every frame — the pose «director».
--   snow: wind-up (Controller.Wind, against the coming spin), rail presses (Grind.Press)
--   take-off: Pop (legs snap, arms fly up) → air idle
--   air: Spin (chest leads, head spots, arms wrap; weight by spin rate), Fold (flip / off-axis grouping), Open (before
--        the landing), Grab (clip per grab + tweak blend by Air.Tweak; a re-grab cross-fades), Uber (clip on the Uber
--        progress; everything else steps aside)
--   landing: Land (absorb ∝ impact)
-- Output: the channel pose for Rider.Apply(pose.Anim). Logic stays in the controller; this only reads it.

local Player = require(script.Parent.Player)
local Library = require(script.Parent.Library)
local AirStep = require(script.Parent.Parent.AirStep)
local Grind = require(script.Parent.Parent.Grind)

local Driver = {}
Driver.__index = Driver

export type Driver = typeof(setmetatable({} :: { P: Player.Player, WasAir: boolean }, Driver))

local function sgn(x: number): number
	return if x < 0 then -1 else 1
end

function Driver.new(): Driver
	return setmetatable({ P = Player.new(), WasAir = false }, Driver)
end

function Driver.OnEvent(self: Driver, kind: string, value: any)
	local P = self.P
	if kind == "Land" then
		local impact = tonumber(value) or 0
		P:Play("land", Library.Land, { Restart = true, Fade = 0.03, Scale = math.clamp(impact / 60, 0.35, 1.3) })
	elseif kind == "Pop" or kind == "Takeoff" then
		P:Play("air", Library.Pop, { Restart = true, Fade = 0.04 })
	end
end

local function air(self: Driver, c: any, a: any, noseX: number)
	local P = self.P
	if not self.WasAir and not P:Playing("air") then
		P:Play("air", Library.Pop, { Fade = 0.15 }) -- off a crest: no pop event, still the air pose
	end
	local up = AirStep.UberProgress(c)
	local uw = if up then 1 else 0
	local free = (1 - uw) * (1 - a.Open)
	-- spin: chest leads the rotation, faster = tighter
	local spinW = math.clamp(math.abs(a.SpinVel) / math.rad(250), 0, 1)
	P:Play("spin", Library.Spin, { Fade = 0.08, Sign = sgn(a.SpinVel) * -noseX })
	P:SetSign("spin", sgn(a.SpinVel) * -noseX)
	P:SetWeight("spin", spinW * free * (1 - 0.4 * a.Fold), 12)
	P:Play("fold", Library.Fold, { Fade = 0.08 })
	P:SetWeight("fold", a.Fold * (1 - uw) * (1 - 0.8 * a.Open), 14)
	P:Play("open", Library.Open, { Fade = 0.08 })
	P:SetWeight("open", a.Open * (1 - uw), 16)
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
		P:SetTime("uber", (up or 0) * clip.Len)
		P:SetWeight("air", 0, 10)
	else
		P:Stop("uber", 0.15)
		P:SetWeight("air", 1, 6)
	end
	P:SetWeight("wind", 0, 8)
end

local function snow(self: Driver, c: any, noseX: number)
	local P = self.P
	if self.WasAir then
		for _, l in { "spin", "fold", "open", "grab", "uber" } do
			P:Stop(l, 0.12)
		end
		P:Stop("air", 0.25)
	end
	P:Play("wind", Library.Wind, { Fade = 0.1, Sign = sgn(c.WindSign or 1) * -noseX })
	P:SetSign("wind", sgn(c.WindSign or 1) * -noseX)
	P:SetWeight("wind", c.Wind or 0, 14)
	local press = Grind.Press(c)
	if press ~= 0 then
		P:Play("press", Library.Press, { Fade = 0.1, Sign = press })
		P:SetSign("press", press)
	end
	P:SetWeight("press", if press ~= 0 then 1 else 0, 10)
end

-- Channel pose for this frame.
function Driver.Step(self: Driver, c: any, dt: number): Player.Pose
	local noseX = -c.Stance
	local a = c.Air
	if a and c.Airborne then
		air(self, c, a, noseX)
	else
		snow(self, c, noseX)
	end
	self.WasAir = a ~= nil and c.Airborne
	return self.P:Step(dt)
end

return Driver
