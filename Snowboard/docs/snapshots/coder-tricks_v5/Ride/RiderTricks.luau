--!strict
-- RiderTricks (v4/v5): the trick part of the procedural R15 pose, used by Rider.Apply.
--   * Grabs (TrickConfig.Grabs): the board is tweaked in the rider's space (lifted → the knees come up, pulled
--     behind, rolled heel-up, pitched…), the legs stay in the bindings (IK follows the board), the grabbing hand(s)
--     reach the spot on the board by a two-bone arm IK, the chest bends to it.
--   * Uber (TrickConfig.Ubers): the board leaves the feet (offset / spinning in the air), the feet go to their own
--     targets (split, stretched back…), the hands hold the board or fly free.
-- Rider space = HRP space: −Z = toe side (the rig faces its toe edge), X toward the physical nose = NoseX (−1
-- regular, +1 goofy: the model is turned), Y up. The board weld (HRP.BoardWeld) C0 is moved by the same offset and
-- restored by Rider.Reset. Ghost / other riders pass no grab/uber → untouched.

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Trick = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("TrickConfig"))

local RiderTricks = {}

export type Out = { Off: CFrame, Legs: { Vector3 }?, LegW: number, Chest: number, Hands: { [string]: Vector3 }, HandW: number }

local rad = math.rad
local EDGE_Z = { Toe = -0.62, Heel = 0.62, Mid = 0 }

local function boardPivot(r: any): Vector3
	return Vector3.new(0, r.Legs[1].Target.Y - 0.3, 0)
end

-- Board tweak (grab or uber) as an offset in rider space about the board centre.
local function offsetOf(r: any, b: any, noseX: number, t: number): CFrame
	local p0 = boardPivot(r)
	local pos = Vector3.new((b.Along or 0) * noseX, b.Lift or 0, b.Back or b.Fwd or 0)
	local spin = rad(b.SpinDeg or 0) * t
	local rot = CFrame.Angles(0, rad(b.Yaw or 0), 0) * CFrame.Angles(0, 0, rad(b.Pitch or 0) * noseX)
		* CFrame.Angles(-rad(b.Roll or 0), 0, 0)
	if spin ~= 0 then
		rot *= if b.Along then CFrame.Angles(0, 0, spin) else CFrame.Angles(0, spin, 0)
	end
	return CFrame.new(p0 + pos) * rot * CFrame.new(-p0)
end

-- Which arm is the front one (on the nose side).
local function sideOf(hand: string, noseX: number): string
	local front = if noseX < 0 then "Left" else "Right"
	local rear = if noseX < 0 then "Right" else "Left"
	return if hand == "Front" then front else rear
end

local function boardSpot(r: any, x: number, edge: string, noseX: number): Vector3
	local p0 = boardPivot(r)
	return Vector3.new(x * noseX, p0.Y + 0.15, EDGE_Z[edge] or 0)
end

function RiderTricks.Prepare(r: any, pose: any): Out
	local out: Out = { Off = CFrame.identity, Legs = nil, LegW = 0, Chest = 0, Hands = {}, HandW = 0 }
	local noseX = pose.NoseX or -1
	local gw = math.clamp(pose.Grab or 0, 0, 1)
	local g = pose.GrabName and Trick.Grabs[pose.GrabName]
	if g and gw > 0.001 then
		local off = offsetOf(r, g.Board, noseX, 0)
		out.Off = CFrame.identity:Lerp(off, gw)
		out.Chest = g.Chest * gw
		for hand, spot in g.Hands do
			out.Hands[sideOf(hand, noseX)] = out.Off * boardSpot(r, spot.X, spot.Edge, noseX)
		end
		out.HandW = gw
	end
	local uw = math.clamp(pose.Uber or 0, 0, 1)
	local u = pose.UberName and Trick.Ubers[pose.UberName]
	if u and uw > 0.001 then
		local off = offsetOf(r, u.Board, noseX, pose.UberT or 0)
		out.Off = out.Off:Lerp(off, uw)
		out.Chest += (u.Chest - out.Chest) * uw
		local y = r.Legs[1].Target.Y
		out.Legs = {
			Vector3.new(-u.Legs.Spread - 0.5, y + u.Legs.Up, u.Legs.Back),
			Vector3.new(u.Legs.Spread + 0.5, y + u.Legs.Up, u.Legs.Back),
		}
		out.LegW = uw
		local hands: { [string]: Vector3 } = {}
		if u.Hands == "Both" then
			-- board standing up: both hands near the nose; flat: on the edge nearest the body, shoulder-wide
			local up = (u.Board.Pitch or 0) > 45
			local edge = if up then "Mid" else "Heel"
			hands.Left = off * boardSpot(r, if up then 2.0 else -0.8 * noseX, edge, noseX)
			hands.Right = off * boardSpot(r, if up then 1.7 else 0.8 * noseX, edge, noseX)
		elseif u.Hands == "Front" then
			hands[sideOf("Front", noseX)] = off * boardSpot(r, 0, "Mid", noseX)
		end
		for side, p in hands do
			out.Hands[side] = p
		end
		out.HandW = math.max(out.HandW, uw)
	end
	return out
end

-- Leg target for leg i (1 = left) after the board offset / uber feet.
function RiderTricks.LegTarget(out: Out, i: number, rest: Vector3): Vector3
	local onBoard = out.Off * rest
	if out.Legs then
		return onBoard:Lerp(out.Legs[i], out.LegW)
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
		t[side] = if m and m:IsA("Motor6D") then m else false
	end
	return t[side] or nil
end

-- After the default arms: hands to their targets. ut = UpperTorso in rider space.
function RiderTricks.Arms(r: any, ut: CFrame, out: Out)
	if out.HandW <= 0.001 then
		return
	end
	for side, target in out.Hands do
		local sh = if side == "Left" then r.LShoulder else r.RShoulder
		local el = if side == "Left" then r.LElbow else r.RElbow
		local wr = wristOf(r, side)
		if sh and el and wr then
			solveArm(sh, el, wr, ut, target, out.HandW)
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
