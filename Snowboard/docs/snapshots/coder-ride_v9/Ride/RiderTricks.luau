--!strict
-- RiderTricks (v4; v5 = driven by Anim channels): the trick part of the procedural R15 pose, used by Rider.Apply.
-- v5: everything comes from the Anim channel pose (Ride/Anim/Library header): board offset, free feet, grips (IK),
-- body rotation, chest/head/arm additions. Below: the v4 notes on the IK still hold.
--   * Grabs (TrickConfig.Grabs): the board is tweaked in the rider's space (lifted → the knees come up, pulled
--     behind, rolled heel-up, pitched…), the legs stay in the bindings (IK follows the board), the grabbing hand(s)
--     reach the spot on the board by a two-bone arm IK, the chest bends to it.
--   * Uber (TrickConfig.Ubers): the board leaves the feet (offset / spinning in the air), the feet go to their own
--     targets (split, stretched back…), the hands hold the board or fly free.
-- Rider space = HRP space: −Z = toe side (the rig faces its toe edge), X toward the physical nose = NoseX (−1
-- regular, +1 goofy: the model is turned), Y up. The board weld (HRP.BoardWeld) C0 is moved by the same offset and
-- restored by Rider.Reset. Ghost / other riders pass no grab/uber → untouched.

local RiderTricks = {}

export type Hand = { Pos: Vector3, W: number }
export type Out = {
	Off: CFrame, -- board offset (rider space, about the board centre)
	Free: { Vector3? }, -- per leg (1 = left): free foot target in rider space (nil = in the binding)
	FreeW: number,
	Hands: { [string]: Hand }, -- "Left"/"Right" grips
	Body: CFrame, -- whole-body rotation (about the root joint) and pelvis offset
	Knees: number,
	ChestPitch: number, ChestYaw: number, ChestRoll: number, -- rad, raw joint axes
	HeadPitch: number, HeadYaw: number,
	Arm: { Left: Vector3, Right: Vector3 }, -- added shoulder forward / out, elbow (rad)
}

local rad = math.rad
local EMPTY: Out = {
	Off = CFrame.identity, Free = {}, FreeW = 0, Hands = {}, Body = CFrame.identity, Knees = 0,
	ChestPitch = 0, ChestYaw = 0, ChestRoll = 0, HeadPitch = 0, HeadYaw = 0,
	Arm = { Left = Vector3.zero, Right = Vector3.zero },
}
RiderTricks.Empty = EMPTY

local function boardPivot(r: any): Vector3
	return Vector3.new(0, r.Legs[1].Target.Y - 0.3, 0)
end

local function ch(p: { [string]: number }, k: string): number
	return p[k] or 0
end

-- Board offset from the channels (see Anim/Library): about the board centre, in rider space.
local function offsetOf(r: any, p: { [string]: number }, noseX: number): CFrame
	local p0 = boardPivot(r)
	local pos = Vector3.new(ch(p, "BX") * noseX, ch(p, "BY"), ch(p, "BZ"))
	local rot = CFrame.Angles(0, rad(ch(p, "BYaw")) * -noseX, 0) * CFrame.Angles(0, 0, rad(ch(p, "BPitch")) * noseX)
		* CFrame.Angles(-rad(ch(p, "BRoll")), 0, 0)
	local sy, sx = ch(p, "BSpinY"), ch(p, "BSpinX")
	if sy ~= 0 then
		rot *= CFrame.Angles(0, rad(sy) * -noseX, 0)
	end
	if sx ~= 0 then
		rot *= CFrame.Angles(rad(sx), 0, 0)
	end
	return CFrame.new(p0 + pos) * rot * CFrame.new(-p0)
end

-- Body rotation + pelvis offset (applied before the riding root transform).
function RiderTricks.Body(p: { [string]: number }?, noseX: number): CFrame
	if not p then
		return CFrame.identity
	end
	local s = -noseX
	return CFrame.new(ch(p, "PX") * noseX, ch(p, "PY"), ch(p, "PZ"))
		* CFrame.Angles(0, rad(ch(p, "BodyYaw")) * s, 0) * CFrame.Angles(0, 0, rad(ch(p, "BodyRoll")) * s)
		* CFrame.Angles(-rad(ch(p, "BodyPitch")), 0, 0)
end

-- Which side is the front one (on the nose side).
local function sideOf(front: boolean, noseX: number): string
	return if (noseX < 0) == front then "Left" else "Right"
end

-- Everything Rider needs from the channel pose. lt = LowerTorso frame in rider space (after Body).
function RiderTricks.Prepare(r: any, p: { [string]: number }?, noseX: number, lt: CFrame): Out
	if not p or next(p) == nil then
		return EMPTY
	end
	local s = -noseX
	local off = offsetOf(r, p, noseX)
	local p0 = boardPivot(r)
	local out: Out = {
		Off = off, Free = {}, FreeW = math.clamp(ch(p, "FeetFree"), 0, 1), Hands = {}, Body = CFrame.identity,
		Knees = ch(p, "Knees"), ChestPitch = rad(ch(p, "CPitch")), ChestYaw = rad(ch(p, "CYaw")) * s,
		ChestRoll = rad(ch(p, "CRoll")) * s, HeadPitch = rad(ch(p, "HPitch")), HeadYaw = rad(ch(p, "HYaw")) * s,
		Arm = { Left = Vector3.zero, Right = Vector3.zero },
	}
	if out.FreeW > 0.001 then
		for i, leg in r.Legs do
			local front = (i == 1) == (noseX < 0)
			local pre = if front then "F" else "R"
			local len = (leg.Upper + leg.Lower) * 0.97
			local hip = leg.Hip.C0.Position
			out.Free[i] = lt * (hip + Vector3.new(ch(p, pre .. "Fx") * noseX, -len + ch(p, pre .. "Fy"), ch(p, pre .. "Fz")))
		end
	end
	for _, pre in { "F", "R" } do
		local side = sideOf(pre == "F", noseX)
		local w = math.clamp(ch(p, pre .. "Grip"), 0, 1)
		if w > 0.001 then
			local spot = Vector3.new(ch(p, pre .. "Gx") * noseX, p0.Y + 0.15 + ch(p, pre .. "Gy"), ch(p, pre .. "Gz"))
			out.Hands[side] = { Pos = off * spot, W = w }
		end
		out.Arm[side] = Vector3.new(rad(ch(p, pre .. "Sh")), rad(ch(p, pre .. "Ab")), rad(ch(p, pre .. "El")))
	end
	return out
end

-- Leg target for leg i (1 = left) after the board offset / free feet.
function RiderTricks.LegTarget(out: Out, i: number, rest: Vector3): Vector3
	local onBoard = out.Off * rest
	local free = out.Free[i]
	if free and out.FreeW > 0 then
		return onBoard:Lerp(free, out.FreeW)
	end
	return onBoard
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

local function wristOf(r: any, side: string): any
	local key = r.Character
	local t = wristCache[key]
	if not t then
		t = {}
		wristCache[key] = t
	end
	if t[side] == nil then
		local hand = r.Character:FindFirstChild(side .. "Hand")
		local m = hand and hand:FindFirstChild(side .. "Wrist")
		-- v5 fix: AnimationConstraint rigs (Avatar Joint Upgrade) were skipped here, so the grab IK never ran and
		-- the hands never reached the board. Only C0/C1 positions are read: a constraint gives them by attachments.
		if m and m:IsA("Motor6D") then
			t[side] = m
		elseif m and m:IsA("AnimationConstraint") and m.Attachment0 and m.Attachment1 then
			local a0, a1 = m.Attachment0, m.Attachment1
			t[side] = setmetatable({}, { __index = function(_, k)
				return if k == "C0" then a0.CFrame elseif k == "C1" then a1.CFrame else nil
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
		local wr = wristOf(r, side)
		if sh and el and wr then
			solveArm(sh, el, wr, ut, h.Pos, h.W)
		end
	end
end

-- Moves the board weld with the tweak (own rider only; restored on Reset).
function RiderTricks.Board(r: any, off: CFrame)
	local root = r.Character:FindFirstChild("HumanoidRootPart")
	local weld = root and root:FindFirstChild("BoardWeld")
	if not (weld and weld:IsA("Weld")) then
		return
	end
	if r.WeldRest == nil or r.WeldRef ~= weld then
		r.WeldRest, r.WeldRef = weld.C0, weld
	end
	weld.C0 = off * r.WeldRest
end

function RiderTricks.Restore(r: any)
	local weld = r.WeldRef
	if weld and weld.Parent and r.WeldRest then
		weld.C0 = r.WeldRest
	end
end

return RiderTricks
