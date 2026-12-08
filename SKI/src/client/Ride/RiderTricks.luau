--!strict
-- RiderTricks (v4; v5 = driven by Anim channels; SKI v1 coder-ride 15.11 = the board channels re-mapped onto the
-- skis): the trick part of the procedural R15 pose, used by Rider.Apply. Everything comes from the Anim channel pose
-- (Ride/Anim/Library header): the pair offset of the skis, free feet, grips (IK), body rotation, chest/head/arms.
-- Rider space = HRP space: −Z = the ski noses (the rig faces down the line), +X = right, +Y = up.
-- SKI v1: the trick poses of the board game are kept working «под лыжи» until coder-anim redoes them (GDD §6):
--   * «front» hand / foot = LEFT, «rear» = RIGHT (the old regular stance).
--   * board offset → both skis together, about the point between the boots: BY up, BZ (behind the rider) and −BX
--     (toward the nose) along Z; BRoll (heel edge up) → the ski noses up; BPitch → the pair rolls; BYaw → the pair
--     yaws; BSpinY / BSpinX → the pair spins flat / about the travel axis. Scaled down (the skis are long).
--   * grips: the hand goes to a ski: toe edge (FGz < 0) → its own side's ski, heel edge → the other ski (across the
--     body); FGx along the ski toward the nose (2.1 = the tip), FGy above the ski. Resolved in Ride/SkiPose.
--   * free feet: x toward the nose → −Z, z back → +Z.
-- v2 (coder-ride 15.11, Daniil «игра, а не жизнь»): TiltPitch / TiltRoll / TiltYaw (°, wrapped) turn the WHOLE rider
-- (body + skis + free skis/poles) about the hips — a laid-back cork axis, a superman, a handstand on the poles. Body*
-- channels still turn only the body (the skis stay where the ski channels put them).

local RiderTricks = {}

export type Hand = { Pos: Vector3, W: number }
export type Grip = { Gx: number, Gy: number, Gz: number, W: number } -- resolved onto a ski by SkiPose
export type Out = {
	Off: CFrame, -- pair offset of the skis (rider space, about the point between the boots)
	Free: { Vector3? }, -- per leg (1 = left): free foot target in rider space (nil = on the ski)
	FreeW: number,
	Hands: { [string]: Hand }, -- "Left"/"Right" grips (filled by SkiPose from Grips)
	Grips: { [string]: Grip },
	Body: CFrame,
	Whole: CFrame, -- v2: whole-rider tilt (Tilt* channels) about the hips, rider space
	Knees: number,
	ChestPitch: number, ChestYaw: number, ChestRoll: number, -- rad, raw joint axes
	HeadPitch: number, HeadYaw: number,
	Arm: { Left: Vector3, Right: Vector3 }, -- added shoulder forward / out, elbow (rad)
}

local rad = math.rad
local EMPTY: Out = {
	Off = CFrame.identity, Free = {}, FreeW = 0, Hands = {}, Grips = {}, Body = CFrame.identity, Whole = CFrame.identity, Knees = 0,
	ChestPitch = 0, ChestYaw = 0, ChestRoll = 0, HeadPitch = 0, HeadYaw = 0,
	Arm = { Left = Vector3.zero, Right = Vector3.zero },
}
RiderTricks.Empty = EMPTY

-- how much of the board offset the skis take (a 5.6-stud ski swung like a 4.8 board looks broken)
local POS_MUL, ROLL_TO_PITCH, PITCH_TO_ROLL, YAW_MUL = 0.75, 0.6, 0.4, 0.5

local function ch(p: { [string]: number }, k: string): number
	return p[k] or 0
end

local function pivot(r: any): Vector3
	return Vector3.new(0, r.Legs[1].Target.Y - 0.3, 0)
end

-- Pair offset of the skis from the board channels.
local function offsetOf(r: any, p: { [string]: number }): CFrame
	local p0 = pivot(r)
	local pos = Vector3.new(0, ch(p, "BY"), (ch(p, "BZ") - ch(p, "BX")) * POS_MUL)
	local rot = CFrame.Angles(0, rad(ch(p, "BYaw")) * YAW_MUL, 0)
		* CFrame.Angles(rad(ch(p, "BRoll")) * ROLL_TO_PITCH, 0, rad(ch(p, "BPitch")) * PITCH_TO_ROLL)
	local sy, sx = ch(p, "BSpinY"), ch(p, "BSpinX")
	if sy ~= 0 then
		rot *= CFrame.Angles(0, rad(sy), 0)
	end
	if sx ~= 0 then
		rot *= CFrame.Angles(0, 0, rad(sx))
	end
	return CFrame.new(p0 + pos) * rot * CFrame.new(-p0)
end

-- v2: whole-rider tilt about the hips (HRP origin): yaw, then roll, then pitch (+ = chest down / head toward the noses)
function RiderTricks.Whole(p: { [string]: number }?): CFrame
	if not p then
		return CFrame.identity
	end
	local tp, tr, ty = ch(p, "TiltPitch"), ch(p, "TiltRoll"), ch(p, "TiltYaw")
	if tp == 0 and tr == 0 and ty == 0 then
		return CFrame.identity
	end
	return CFrame.Angles(0, rad(ty), 0) * CFrame.Angles(0, 0, rad(tr)) * CFrame.Angles(-rad(tp), 0, 0)
end

-- Body rotation + pelvis offset (applied before the riding root transform). The whole-rider tilt is added by
-- Rider (about the HRP origin, like the skis — the Root joint sits lower).
function RiderTricks.Body(p: { [string]: number }?): CFrame
	if not p then
		return CFrame.identity
	end
	return CFrame.new(0, ch(p, "PY"), ch(p, "PZ") - ch(p, "PX"))
		* CFrame.Angles(0, rad(ch(p, "BodyYaw")), 0) * CFrame.Angles(0, 0, rad(ch(p, "BodyRoll")))
		* CFrame.Angles(-rad(ch(p, "BodyPitch")), 0, 0)
end

-- Everything Rider needs from the channel pose. lt = LowerTorso frame in rider space (after Body).
function RiderTricks.Prepare(r: any, p: { [string]: number }?, lt: CFrame): Out
	if not p or next(p) == nil then
		return EMPTY
	end
	local whole = RiderTricks.Whole(p)
	local out: Out = {
		Off = whole * offsetOf(r, p), Free = {}, FreeW = math.clamp(ch(p, "FeetFree"), 0, 1), Hands = {}, Grips = {},
		Body = CFrame.identity, Whole = whole, Knees = ch(p, "Knees"), ChestPitch = rad(ch(p, "CPitch")), ChestYaw = rad(ch(p, "CYaw")),
		ChestRoll = rad(ch(p, "CRoll")), HeadPitch = rad(ch(p, "HPitch")), HeadYaw = rad(ch(p, "HYaw")),
		Arm = { Left = Vector3.zero, Right = Vector3.zero },
	}
	if out.FreeW > 0.001 then
		for i, leg in r.Legs do
			local pre = if i == 1 then "F" else "R"
			local len = (leg.Upper + leg.Lower) * 0.97
			local hip = leg.Hip.C0.Position
			out.Free[i] = lt * (hip + Vector3.new(0, -len + ch(p, pre .. "Fy"), ch(p, pre .. "Fz") - ch(p, pre .. "Fx")))
		end
	end
	for _, pre in { "F", "R" } do
		local side = if pre == "F" then "Left" else "Right"
		local w = math.clamp(ch(p, pre .. "Grip"), 0, 1)
		if w > 0.001 then
			out.Grips[side] = { Gx = ch(p, pre .. "Gx"), Gy = ch(p, pre .. "Gy"), Gz = ch(p, pre .. "Gz"), W = w }
		end
		out.Arm[side] = Vector3.new(rad(ch(p, pre .. "Sh")), rad(ch(p, pre .. "Ab")), rad(ch(p, pre .. "El")))
	end
	return out
end

-- Two-bone arm IK (shoulder → elbow → wrist) toward a target in rider space, blended over the current pose.
local function solveArm(shoulder: any, elbow: any, wrist: any, ut: CFrame, target: Vector3, w: number)
	local shFrame = ut * shoulder.C0
	local v = shFrame.Rotation:Inverse() * (target - shFrame.Position)
	local u = (elbow.C0.Position - shoulder.C1.Position).Magnitude
	local l = (wrist.C0.Position - elbow.C1.Position).Magnitude
	local dist = math.clamp(v.Magnitude, math.abs(u - l) + 0.05, (u + l) * 0.999)
	local a1 = math.acos(math.clamp((u * u + dist * dist - l * l) / (2 * u * dist), -1, 1))
	local a2 = math.acos(math.clamp((l * l + dist * dist - u * u) / (2 * l * dist), -1, 1))
	local m = math.max(v.Magnitude, 1e-3)
	local abduct = math.asin(math.clamp(v.X / m, -1, 1))
	local swing = math.atan2(-v.Z, -v.Y)
	-- the elbow bends the other way than a knee (forearm forward)
	local shRot = CFrame.Angles(swing, 0, 0) * CFrame.Angles(0, 0, abduct) * CFrame.Angles(-a1, 0, 0)
	local elRot = CFrame.Angles(a1 + a2, 0, 0)
	shoulder.Transform = shoulder.Transform:Lerp(shRot, w)
	elbow.Transform = elbow.Transform:Lerp(elRot, w)
end

local wristCache: { [any]: any } = setmetatable({}, { __mode = "k" }) :: any

-- Wrist joint (Motor6D or AnimationConstraint proxy); C0/C1/Transform readable.
function RiderTricks.Wrist(r: any, side: string): any
	local key = r.Character
	local t = wristCache[key]
	if not t then
		t = {}
		wristCache[key] = t
	end
	if t[side] == nil then
		local hand = r.Character:FindFirstChild(side .. "Hand")
		local m = hand and hand:FindFirstChild(side .. "Wrist")
		-- v5 fix: AnimationConstraint rigs (Avatar Joint Upgrade) are wrapped too (C0/C1 from the attachments)
		if m and m:IsA("Motor6D") then
			t[side] = m
		elseif m and m:IsA("AnimationConstraint") and m.Attachment0 and m.Attachment1 then
			local a0, a1 = m.Attachment0, m.Attachment1
			t[side] = setmetatable({}, { __index = function(_, k)
				return if k == "C0" then a0.CFrame elseif k == "C1" then a1.CFrame elseif k == "Transform" then m.Transform else nil
			end })
		else
			t[side] = false
		end
	end
	return t[side] or nil
end

-- After the default arms: hands to their grips (per-hand weight). ut = UpperTorso in rider space.
function RiderTricks.Arms(r: any, ut: CFrame, out: Out)
	for side, h in out.Hands do
		local sh = if side == "Left" then r.LShoulder else r.RShoulder
		local el = if side == "Left" then r.LElbow else r.RElbow
		local wr = RiderTricks.Wrist(r, side)
		if sh and el and wr then
			solveArm(sh, el, wr, ut, h.Pos, h.W)
		end
	end
end

-- Leg target for leg i (1 = left): on the ski, or toward the free foot target.
function RiderTricks.LegTarget(out: Out, i: number, onSki: Vector3): Vector3
	local free = out.Free[i]
	if free and out.FreeW > 0 then
		return onSki:Lerp(free, out.FreeW)
	end
	return onSki
end

return RiderTricks
