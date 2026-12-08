--!strict
-- Feedback (moved out of init in v4): logic events → camera / sound / body / Fx, and the character attributes of the
-- contract. Fx functions belong to the vfx role (src/shared/Fx); missing ones are skipped silently (optional), so
-- new hooks can be called before they exist: Fx.Pop, Fx.LandClean, Fx.LandSloppy, Fx.GrindStart, Fx.GrindStop,
-- Fx.Grab, Fx.Uber, Fx.BoostTrail(rider, on), Fx.ComboBank(rider, cash); v5: Fx.SpinRing(rider, axis: Vector3) once
-- per half turn, Fx.TrickTrail(rider, comboMult) on take-off (0 = stop: landing / crash).

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Shared = ReplicatedStorage:WaitForChild("Shared")
local Config = require(Shared:WaitForChild("RideConfig"))
local Trick = require(Shared:WaitForChild("TrickConfig"))
local Camera = require(script.Parent.Camera)
local Grind = require(script.Parent.Grind)
local AirStep = require(script.Parent.AirStep)

local Feedback = {}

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
Feedback.Optional = optional

local fxModule: any = nil
function Feedback.Fx(name: string, ...: any)
	fxModule = fxModule or optional(Shared, "Fx")
	local f = fxModule and fxModule[name]
	if type(f) == "function" then
		local ok, err = pcall(f, ...)
		if not ok then
			warn("[Ride] Fx." .. name, err)
		end
	end
end
local fx = Feedback.Fx

-- s = the Ride session (Ctrl, Rider, Audio, Char).
function Feedback.Route(s: any, kind: string, value: any)
	local ctrl = s.Ctrl
	local disturb = math.clamp(ctrl:Disturb(), 0.4, 2)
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
	elseif kind == "Wall" or kind == "RailBounce" then
		Camera.AddTrauma(Config.CamWallTrauma)
		s.Audio:OneShot("Wall")
	elseif kind == "WallEnter" then -- v6: the bike bites onto a wall (a soft thud, knees absorb, no jolt)
		local k = math.clamp((tonumber(value) or 0) / 150, 0.3, 1)
		Camera.AddTrauma(Config.CamWallTrauma * 0.5 * k)
		s.Rider:Compress(0.5 * k)
		s.Audio:OneShot("Land", 0.4 + 0.4 * k)
		fx("LandClean", s.Char)
	elseif kind == "WallLaunch" then -- v6: off the wall — legs snap, «tock», the trail starts (Takeoff follows)
		s.Rider:Compress(-Config.PopExtend)
		s.Audio:OneShot("Pop", 0.9)
		Camera.AddTrauma(Config.CamPopTrauma)
		fx("Pop", s.Char)
	elseif kind == "SpinStart" then -- switch 180: a hop of the knees + a soft scrape
		s.Rider:Compress(0.35)
		s.Audio:OneShot("Bump", 0.6)
	elseif kind == "Switch" then
		Camera.AddTrauma(Config.CamSwitchTrauma)
	elseif kind == "BrakeStart" then
		s.Rider:Compress(0.3)
		Camera.AddTrauma(Config.CamBrakeTrauma * math.clamp(ctrl.Speed / 100, 0, 1.5))
	elseif kind == "Stopped" then
		s.Rider:Compress(0.45)
	elseif kind == "Land" then
		local impact = tonumber(value) or 0
		-- v8 (Daniil 18:24 «камера трясётся на буграх»): a hop over a Terrain lump is not a landing for the camera
		local micro = (ctrl.AirTime or 0) < Config.CamMicroAir or (ctrl.Air ~= nil and ctrl.Air.Micro == true) -- v10
		local k = if micro then Config.CamMicroAirMul else 1
		Camera.AddTrauma(impact * Config.CamLandTraumaPerSpeed * k)
		s.Rider:Compress(math.clamp(impact / Config.LandCompressRef, 0.15, 1.2) * (if micro then 0.6 else 1))
		Camera.Dip(Config.CamDipStuds * math.clamp(impact / Config.LandCompressRef, if micro then 0 else 0.2, 1.5) * k)
		s.Audio:OneShot("Land", impact / Config.LandCompressRef + 0.3)
	elseif kind == "Pop" then -- legs snap straight, a light «tock»
		s.Rider:Compress(-Config.PopExtend)
		s.Audio:OneShot("Pop", 0.6 + 0.5 * (tonumber(value) or 0))
		Camera.AddTrauma(Config.CamPopTrauma)
		fx("Pop", s.Char)
	elseif kind == "Landed" and type(value) == "table" then
		fx("TrickTrail", s.Char, 0)
		if value.quality == "Clean" then
			Camera.Kick(Config.CamCleanFovKick)
			fx("LandClean", s.Char)
		else
			Camera.AddTrauma(Config.CamSloppyTrauma)
			fx("LandSloppy", s.Char)
		end
	elseif kind == "GrindStart" then
		s.Rider:Compress(0.4)
		s.Audio:OneShot("GrindStart")
		fx("GrindStart", s.Char)
	elseif kind == "GrindEnd" then
		fx("GrindStop", s.Char)
	elseif kind == "ManualStart" then -- bike v2: the front wheel comes up (knees push, a soft creak; vfx hook Fx.Manual)
		s.Rider:Compress(-0.2)
		s.Audio:OneShot("Bump", 0.4)
		fx("Manual", s.Char, true)
	elseif kind == "ManualEnd" then -- the front wheel slaps down
		s.Rider:Compress(0.35)
		s.Audio:OneShot("Land", 0.35)
		Camera.AddTrauma(Config.CamPopTrauma)
		fx("Manual", s.Char, false)
	elseif kind == "Grab" then
		fx("Grab", s.Char, value)
		s.Rider:Compress(0.12) -- the knees snap up to the hand
	elseif kind == "SpinRing" then -- v5: one ring per half turn, on the rotation axis (world)
		local axis = if value == "X" then AirStep.FlipAxis(ctrl)
			elseif value == "XY" then (AirStep.FlipAxis(ctrl) + ctrl.Up).Unit else ctrl.Up
		fx("SpinRing", s.Char, axis)
	elseif kind == "Takeoff" or kind == "Pop" then -- v5: the trick trail (colour by the combo multiplier)
		fx("TrickTrail", s.Char, s.Combo:State().multiplier)
	elseif kind == "Crash" then
		fx("TrickTrail", s.Char, 0)
	elseif kind == "UberStart" then
		Camera.AddTrauma(Config.CamUberTrauma)
		Camera.Kick(Config.CamUberFovKick)
		s.Audio:OneShot("Uber")
		fx("Uber", s.Char, value)
	elseif kind == "UberEnd" then -- v8: the bike is back under the feet, the air goes on (knees catch it)
		s.Rider:Compress(0.15)
		s.Audio:OneShot("Pop", 0.45)
		Camera.AddTrauma(Config.CamPopTrauma)
	elseif kind == "BoostToggle" then
		if value then
			s.Audio:OneShot("Boost")
		end
		fx("BoostTrail", s.Char, value == true)
	end
end

-- v5: which way the rider is turning now (attribute SpinAxis for ui / vfx).
function Feedback.SpinAxis(ctrl: any): string
	local a = ctrl.Air
	if not a then
		return ""
	end
	local sp, fl = math.abs(a.SpinVel) > math.rad(90), math.abs(a.FlipVel) > math.rad(90)
	return if sp and fl then "XY" elseif fl then "X" elseif sp then "Y" else ""
end

local function r2(x: number): number
	return math.floor(x * 100 + 0.5) / 100
end

-- Character attributes (contracts: v1–v3 + v4 Trick / Grinding / ComboMult + v5 Hype / Boosting / Uber;
-- extras for ui: JumpCharge 0..1, GrindBalance −1..1, Grab = grab name or "").
function Feedback.SetAttrs(s: any, live: string, comboMult: number, hype: number)
	local c, ctrl = s.Char, s.Ctrl
	c:SetAttribute("Speed", math.floor(ctrl.Speed * 10 + 0.5) / 10)
	c:SetAttribute("Lean", r2(ctrl.Balance.Lean))
	c:SetAttribute("BalanceZone", ctrl.Zone)
	c:SetAttribute("EdgeLean", math.floor(ctrl:LeanRight() + 0.5))
	c:SetAttribute("Edge", ctrl.EdgeName)
	c:SetAttribute("EdgeAngle", math.floor(math.abs(ctrl.Edge.Theta) + 0.5))
	c:SetAttribute("Stance", if ctrl.Stance > 0 then "Regular" else "Goofy")
	c:SetAttribute("Switch", ctrl.Dir < 0)
	c:SetAttribute("Skid", r2(ctrl.Skid))
	c:SetAttribute("Brake", ctrl.Braking)
	c:SetAttribute("Danger", r2(ctrl.Danger))
	c:SetAttribute("Airborne", ctrl.Airborne and not (ctrl.Air ~= nil and ctrl.Air.Micro == true)) -- v10: micro = snow
	c:SetAttribute("Tuck", ctrl.Tuck > 0.5)
	c:SetAttribute("Trick", live)
	c:SetAttribute("Grinding", ctrl.Grind ~= nil)
	c:SetAttribute("WallRide", ctrl.Wall ~= nil) -- v6
	c:SetAttribute("ComboMult", comboMult)
	c:SetAttribute("Hype", math.floor(hype + 0.5))
	c:SetAttribute("Boosting", ctrl.Boosting)
	local a = ctrl.Air
	c:SetAttribute("Uber", if a and a.Uber then a.Uber.Name else "")
	c:SetAttribute("Grab", if a and a.GrabHeld and a.Grab then a.Grab else "")
	c:SetAttribute("Tweak", if a and a.GrabHeld then r2(a.Tweak) else 0) -- v5: 0..1
	c:SetAttribute("SpinAxis", Feedback.SpinAxis(ctrl)) -- v5: "Y" spin / "X" flip / "XY" off-axis / ""
	c:SetAttribute("JumpCharge", r2(ctrl.Charge))
	-- bike v1 (GDD §9.1): pedals 0..1, steer −1..1, manual (wheelie, v2)
	c:SetAttribute("Pedal", r2(ctrl.Pedal or 0))
	c:SetAttribute("Steer", r2(ctrl.EdgeIn))
	c:SetAttribute("Manual", ctrl.Manual ~= nil) -- bike v2
	c:SetAttribute("GrindBalance", r2(Grind.Balance(ctrl) or 0))
	-- v7: the moment to press E — Uber ready AND in an air long enough to start one (ui: big «UBER — press E»)
	c:SetAttribute("UberWindow", ctrl.UberReady == true and a ~= nil and ctrl.Airborne and a.Uber == nil and not a.Micro
		and ctrl.AirTime > Trick.OllieCoyote and a.LandIn >= Trick.UberMinLandIn)
end

function Feedback.ClearAttrs(c: Model)
	for _, a in {
		"Speed", "Lean", "BalanceZone", "Airborne", "Tuck", "RideActive", "EdgeLean", "Danger",
		"Edge", "EdgeAngle", "Stance", "Switch", "Skid", "Brake",
		"Trick", "Grinding", "ComboMult", "Hype", "Boosting", "Uber", "Grab", "JumpCharge", "GrindBalance",
		"Tweak", "SpinAxis", "WallRide", "UberWindow", "Pedal", "Steer", "Manual",
	} do
		c:SetAttribute(a, nil)
	end
end

return Feedback
