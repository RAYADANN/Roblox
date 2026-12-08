--!strict
-- RaceBody (coder-ride race): a short race crash WITHOUT a new character. Freeride ends a crash with a fresh
-- character from the server (LoadCharacter, ~1 s and a heavy avatar load); a race respawns in ≤ 2.5 s, so the
-- client undoes its own ragdoll instead:
--   Snapshot(char) at the race start (before any crash): CanCollide / CustomPhysicalProperties of every body part and
--   of the ragdoll colliders (Crash/Body.Prepare makes them slippery and bouncy).
--   Restore(char): Crash.Stop() first (camera, bones, flying bike copy), then joints back (Motor6D /
--   AnimationConstraint on, BallSocket / Hinge off, colliders off), the snapshot back, the hidden bike shown, the
--   CrashBike copy removed, Humanoid out of Physics. Ride.Start then re-welds the bike (Bike.Attach) and poses.
-- The race crash is client-only (no RunCrashed): the server keeps the bike welded and the character alive.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local BoneConfig = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("BoneConfig")) :: any

local RaceBody = {}

local FOLDER = "RagdollRig" -- Shared/Ragdoll

type Saved = { CanCollide: boolean, Props: PhysicalProperties? }
local saved: { [BasePart]: Saved } = {}
local savedChar: Model? = nil

local function isJoint(d: Instance): boolean
	return (d:IsA("Motor6D") or d:IsA("AnimationConstraint")) and BoneConfig.Joints[d.Name] ~= nil
end

local function bodyParts(char: Model): { BasePart }
	local out = {}
	for _, p in char:GetChildren() do
		if p:IsA("BasePart") then
			table.insert(out, p)
		end
	end
	local folder = char:FindFirstChild(FOLDER)
	if folder then
		for _, p in folder:GetChildren() do
			if p:IsA("BasePart") then
				table.insert(out, p)
			end
		end
	end
	return out
end

function RaceBody.Snapshot(char: Model)
	table.clear(saved)
	savedChar = char
	for _, p in bodyParts(char) do
		saved[p] = { CanCollide = p.CanCollide, Props = p.CustomPhysicalProperties }
	end
end

-- true = the body is riding-ready again (else the caller waits for a new character).
function RaceBody.Restore(char: Model): boolean
	local hum = char:FindFirstChildOfClass("Humanoid")
	local root = char:FindFirstChild("HumanoidRootPart") :: BasePart?
	if not (hum and root and char.Parent) or hum.Health <= 0 then
		return false
	end
	for _, d in char:GetDescendants() do
		if isJoint(d) then
			(d :: any).Enabled = true
		end
	end
	local folder = char:FindFirstChild(FOLDER)
	if folder then
		for _, c in folder:GetChildren() do
			if c:IsA("Constraint") then
				c.Enabled = false
			elseif c:IsA("BasePart") then
				c.CanCollide = false
			end
		end
	end
	if savedChar == char then
		for p, sv in saved do
			if p.Parent then
				p.CanCollide = sv.CanCollide
				p.CustomPhysicalProperties = sv.Props
			end
		end
	end
	for _, p in char:GetDescendants() do
		if p:IsA("BasePart") then
			p.AssemblyLinearVelocity = Vector3.zero
			p.AssemblyAngularVelocity = Vector3.zero
		end
	end
	local bike = char:FindFirstChild("Bike")
	if bike then
		for _, d in bike:GetDescendants() do
			if d:IsA("BasePart") then
				d.LocalTransparencyModifier = 0
			end
		end
	end
	local copy = workspace:FindFirstChild("CrashBike")
	if copy and copy:IsA("Model") then
		copy:Destroy()
	end
	char:SetAttribute("Ragdolled", nil)
	char:SetAttribute("CrashType", nil)
	hum:SetStateEnabled(Enum.HumanoidStateType.GettingUp, true)
	hum:ChangeState(Enum.HumanoidStateType.Running)
	return true
end

function RaceBody.Clear()
	table.clear(saved)
	savedChar = nil
end

-- The local character if it can ride (alive, has a root).
function RaceBody.Character(): (Model?, BasePart?)
	local char = Players.LocalPlayer.Character
	local root = char and char:FindFirstChild("HumanoidRootPart") :: BasePart?
	local hum = char and char:FindFirstChildOfClass("Humanoid")
	if char and root and hum and hum.Health > 0 then
		return char, root
	end
	return nil, nil
end

return RaceBody
