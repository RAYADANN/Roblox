--!strict
-- SkiPose (SKI v1, coder-ride 15.11; GDD §3.3, §6): the per-ski and per-pole part of the procedural pose, used by
-- Rider.Apply. Writes the welds made by Ride/Skis (HRP.SkiWeldL/R, HRP.PoleWeldL/R); a rider without them (other
-- players, a ghost without skis) still gets the leg targets.
-- Rider space = HRP space: −Z = ski noses, +X = right, +Y = up; the HRP is rolled with the skis' edge θ.
-- Channels (Anim pose, all optional; see the Anim/Library header):
--   LSkiX LSkiY LSkiZ        left ski offset, studs (right / up / back)       — RSki* the right ski
--   LSkiYaw LSkiPitch LSkiRoll left ski rotation, ° about its boot: nose to the left / nose up / left edge down
--   Split                    studs both skis further apart (+) / together (−); SplitZ: + = left ski forward, right back
--   LPoleTilt LPoleOut       °: added to the pole-in-hand direction (tip further back / further out)  — RPole* right
--   LPoleFree                0..1 the pole leaves the hand → LPoleFX/FY/FZ (grip position, studs) and LPoleFPitch/
--                            FYaw/FRoll (° — 0 = the pole points straight up from the grip)
--   LSkiFree                 v2: 0..1 the ski leaves the boot (Uber: juggle, kip flip, superman) → LSkiFX/FY/FZ (ski
--                            centre at the boot point, studs, rider space) and LSkiFPitch/FYaw/FRoll (°, as LSkiPitch…);
--                            a grabbing hand follows the ski wherever it is. RSkiFree… = the right ski.
-- Free skis / free poles are posed in rider space and turned with the whole-rider tilt (Tilt* channels).
-- On the snow both skis stay on it: the HRP rolls about the centre between the boots, so the inside ski is raised and
-- the outside one lowered by x·sin θ along the snow normal — the outside leg reaches, the inside leg folds
-- (angulation by itself). Physics lifts the centre by BoardHalfWidth·|sin θ| + BoardThickness (Controller).

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Config = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("RideConfig"))
local RiderTricks = require(script.Parent.RiderTricks)
local Skis = require(script.Parent.Skis)

local SkiPose = {}

export type Foot = { Target: Vector3, Boot: CFrame, Ski: CFrame } -- Ski = where the ski is (≠ Boot when free)
export type Mix = {
	theta: number, -- rad, ski edge (+ = right edge down), on the snow only (0 in the air)
	tuck: number, -- 0..1
	air: number, -- 0..1
	brake: number, -- 0..1
}

local rad = math.rad
local GRIP_EDGE = 0.22 -- studs from the ski centre line to the edge a grabbing hand holds

local function ch(p: { [string]: number }?, k: string): number
	return if p then p[k] or 0 else 0
end

-- Boot frames (rider space) of both skis → leg targets; writes the ski welds and the grab hands.
function SkiPose.Feet(r: any, anim: { [string]: number }?, trick: RiderTricks.Out, mix: Mix): { Foot }
	local pieces = Skis.Pieces(r.Character)
	local st, ct = math.sin(mix.theta), math.cos(mix.theta)
	local up = Vector3.new(-st, ct, 0) -- the snow normal in rider space (the HRP is rolled by θ)
	local split, splitZ = ch(anim, "Split"), ch(anim, "SplitZ")
	local feet: { Foot } = {}
	for i, leg in r.Legs do
		local side = if i == 1 then -1 else 1
		local pre = if i == 1 then "LSki" else "RSki"
		local x = leg.Target.X
		local pos = Vector3.new(x + side * split + ch(anim, pre .. "X"), r.SoleY + ch(anim, pre .. "Y"),
			leg.Target.Z + side * splitZ + ch(anim, pre .. "Z")) + up * (x * st)
		local rot = CFrame.Angles(0, rad(ch(anim, pre .. "Yaw")), 0)
			* CFrame.Angles(rad(ch(anim, pre .. "Pitch")), 0, rad(ch(anim, pre .. "Roll")))
		local boot = trick.Off * CFrame.new(pos) * rot
		local ankle = boot * Vector3.new(0, r.AnkleUp, 0)
		local target = RiderTricks.LegTarget(trick, i, ankle)
		if target ~= ankle then
			boot = boot + (target - ankle) -- a free foot takes its ski along (the ski never leaves the boot here)
		end
		-- v2: a free ski flies on its own (the foot stays where the leg channels put it)
		local skiCf = boot
		local sf = math.clamp(ch(anim, pre .. "Free"), 0, 1)
		if sf > 0.001 then
			local freeCf = trick.Whole * CFrame.new(ch(anim, pre .. "FX"), ch(anim, pre .. "FY"), ch(anim, pre .. "FZ"))
				* CFrame.Angles(0, rad(ch(anim, pre .. "FYaw")), 0)
				* CFrame.Angles(rad(ch(anim, pre .. "FPitch")), 0, rad(ch(anim, pre .. "FRoll")))
			skiCf = boot:Lerp(freeCf, sf)
		end
		feet[i] = { Target = target, Boot = boot, Ski = skiCf }
		local piece = pieces[if i == 1 then "SkiL" else "SkiR"]
		if piece then
			local bl = piece.Part:GetAttribute("BootLocal") :: Vector3? or Vector3.zero
			piece.Weld.C0 = skiCf * Skis.SkiRot * CFrame.new(-bl)
		end
	end
	-- grabs: toe edge → the hand's own ski (outer edge), heel edge → across the body to the other ski (inner edge)
	for side, g in trick.Grips do
		local own = if side == "Left" then 1 else 2
		local ski = if g.Gz > 0.3 then 3 - own else own
		local f = feet[ski]
		if f then
			local s = if ski == 1 then -1 else 1
			local lateral = if g.Gz < -0.3 then s * GRIP_EDGE elseif g.Gz > 0.3 then -s * GRIP_EDGE else 0
			trick.Hands[side] = { Pos = f.Ski * Vector3.new(lateral, Config.SkiThickness + 0.15 + g.Gy, -g.Gx), W = g.W }
		end
	end
	return feet
end

local function lerp(a: number, b: number, t: number): number
	return a + (b - a) * t
end

-- Pole direction (rider space, from the grip toward the tip) before the snow check.
local function poleDir(mix: Mix, side: number, anim: { [string]: number }?, pre: string, lt: CFrame): Vector3
	local tilt = lerp(Config.PoleTiltDeg, Config.PoleAirTiltDeg, mix.air)
	tilt = lerp(tilt, Config.PoleBrakeTiltDeg, mix.brake)
	tilt = lerp(tilt, Config.PoleTuckTiltDeg, mix.tuck)
	local out = lerp(Config.PoleOutDeg, Config.PoleTuckOutDeg, mix.tuck)
	tilt, out = rad(tilt + ch(anim, pre .. "Tilt")), rad(out + ch(anim, pre .. "Out"))
	local d = Vector3.new(side * math.sin(out), -math.cos(tilt) * math.cos(out), math.sin(tilt) * math.cos(out))
	return lt.Rotation * d -- follows the pelvis (a TUCK pitches it forward with the body)
end

-- Poles into the hands (after all arm writes). lt / ut = LowerTorso / UpperTorso frames in rider space.
function SkiPose.Poles(r: any, anim: { [string]: number }?, lt: CFrame, ut: CFrame, mix: Mix)
	local pieces = Skis.Pieces(r.Character)
	if not (pieces.PoleL or pieces.PoleR) then
		return
	end
	local up = Vector3.new(-math.sin(mix.theta), math.cos(mix.theta), 0)
	local centre = Vector3.new(0, r.SoleY, 0)
	local h0 = Config.BoardThickness + Config.BoardHalfWidth * math.abs(math.sin(mix.theta)) -- centre above the snow
	for _, side in { "Left", "Right" } do
		local piece = pieces[if side == "Left" then "PoleL" else "PoleR"]
		local sh = if side == "Left" then r.LShoulder else r.RShoulder
		local el = if side == "Left" then r.LElbow else r.RElbow
		local wr = RiderTricks.Wrist(r, side)
		if not (piece and sh and el and wr) then
			continue
		end
		local ua = ut * sh.C0 * sh.Transform * sh.C1:Inverse()
		local la = ua * el.C0 * el.Transform * el.C1:Inverse()
		local hand = la * wr.C0 * wr.Transform * wr.C1:Inverse()
		local gp = hand * (r.GripPos[side] :: Vector3)
		local s = if side == "Left" then -1 else 1
		local pre = if side == "Left" then "LPole" else "RPole"
		local dir = poleDir(mix, s, anim, pre, lt)
		local len = piece.Part:GetAttribute("PoleLen") :: number? or Config.PoleLength
		if mix.air < 0.5 then
			-- the tip stays above the snow: tilt the pole up just enough (never into the slope)
			local need = (Config.PoleTipClear - h0 - (gp - centre):Dot(up)) / len
			local along = dir:Dot(up)
			if along < need then
				need = math.clamp(need, -1, 0.6)
				local perp = dir - up * along
				perp = if perp.Magnitude > 1e-3 then perp.Unit else Vector3.zAxis
				dir = perp * math.sqrt(1 - need * need) + up * need
			end
		end
		local axis = piece.Part:GetAttribute("PoleAxis") :: Vector3? or Vector3.xAxis
		local gl = piece.Part:GetAttribute("GripLocal") :: Vector3? or Vector3.zero
		local cf = CFrame.new(gp) * CFrame.fromRotationBetweenVectors(axis, dir) * CFrame.new(-gl)
		local free = math.clamp(ch(anim, pre .. "Free"), 0, 1)
		if free > 0.001 then
			local freeCf = RiderTricks.Whole(anim) * CFrame.new(ch(anim, pre .. "FX"), ch(anim, pre .. "FY"), ch(anim, pre .. "FZ"))
				* CFrame.Angles(rad(ch(anim, pre .. "FPitch")), rad(ch(anim, pre .. "FYaw")), rad(ch(anim, pre .. "FRoll")))
				* CFrame.fromRotationBetweenVectors(axis, Vector3.yAxis) * CFrame.new(-gl)
			cf = cf:Lerp(freeCf, free)
		end
		piece.Weld.C0 = cf
	end
end

return SkiPose
