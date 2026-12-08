--!strict
-- Replay.Dummy: the mannequin = the run's snapshot of the character (same outfit, accessories, board), turned into
-- a static puppet: every joint / constraint / script / ragdoll collider removed, all parts Anchored and
-- non-colliding. Pose(rec, t) interpolates the two samples around t and moves everything with ONE
-- workspace:BulkMoveTo (16 body parts + accessories + board parts) — cheap enough for phones.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Format = require(script.Parent.Format)
local Config = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("RideConfig"))

local Dummy = {}

export type Follower = { Part: BasePart, Limb: number, Offset: CFrame }
export type Dummy = {
	Model: Model,
	Body: { BasePart? }, -- by Format.Parts index
	Followers: { Follower }, -- accessory handles etc. glued to a limb
	BoardParts: { BasePart },
	BoardOffsets: { CFrame }, -- relative to the board's primary part
	BoardShown: boolean,
	MoveParts: { BasePart },
	MoveCFrames: { CFrame },
	Ready: boolean,
}

local STRIP = {
	"JointInstance", "Constraint", "AnimationConstraint", "Script", "LocalScript", "ModuleScript", "Animator",
	"IKControl", "BodyMover", "Sound", "BillboardGui", "WeldConstraint", "NoCollisionConstraint",
}

local function strip(m: Model)
	for _, d in m:GetDescendants() do
		for _, cls in STRIP do
			if d:IsA(cls) then
				d:Destroy()
				break
			end
		end
	end
	for _, d in m:GetDescendants() do
		if d:GetAttribute("FxRig") then
			d:Destroy() -- vfx rig cloned from the live board: Fx builds a fresh one on the mannequin
		end
	end
end

local function limbOf(part: BasePart, body: { BasePart? }): (number?, BasePart?)
	-- accessory handle → the limb its weld points to (searched before the joints are stripped)
	for _, w in part:GetChildren() do
		local other: BasePart? = nil
		if w:IsA("JointInstance") or w:IsA("WeldConstraint") then
			other = ((w :: any).Part1 == part and (w :: any).Part0 or (w :: any).Part1) :: BasePart?
		elseif w:IsA("RigidConstraint") or w:IsA("AnimationConstraint") then
			local a0, a1 = w.Attachment0, w.Attachment1
			local p0 = a0 and a0.Parent
			local p1 = a1 and a1.Parent
			other = (if p0 == part then p1 else p0) :: any
		end
		do
			if other then
				local k = Format.Index[other.Name]
				if k and body[k] == other then
					return k, other
				end
			end
		end
	end
	return nil, nil
end

function Dummy.new(snapshot: Model): Dummy
	local m = snapshot
	m.Name = "ReplayRider"
	local rig = m:FindFirstChild("RagdollRig", true)
	if rig then
		rig:Destroy() -- invisible ragdoll colliders: not followers
	end
	local body: { BasePart? } = {}
	for k, n in Format.Parts do
		local p = m:FindFirstChild(n)
		body[k] = if p and p:IsA("BasePart") then p else nil
	end
	-- followers: every other BasePart outside the board (accessories), glued to its limb or the head/torso
	local followers: { Follower } = {}
	local board = m:FindFirstChild("Board")
	for _, d in m:GetDescendants() do
		if d:IsA("BasePart") and not Format.Index[d.Name] and not (board and d:IsDescendantOf(board)) then
			local k, limb = limbOf(d, body)
			if not k then
				k = Format.Index.Head
				limb = body[k]
			end
			if limb then
				table.insert(followers, { Part = d, Limb = k :: number, Offset = limb.CFrame:ToObjectSpace(d.CFrame) })
			end
		end
	end
	local bParts, bOff = {}, {}
	if board and board:IsA("Model") then
		-- v4: the snapshot normally carries the server's ×BoardModelScale board; fix only a stray unscaled one
		local scale = Config.BoardModelScale or 1
		if math.abs(board:GetScale() - scale) > 1e-3 then
			board:ScaleTo(scale)
		end
		local primary = board.PrimaryPart or board:FindFirstChildWhichIsA("BasePart", true)
		if primary then
			for _, d in board:GetDescendants() do
				if d:IsA("BasePart") then
					table.insert(bParts, d)
					table.insert(bOff, primary.CFrame:ToObjectSpace(d.CFrame))
				end
			end
		end
	end
	strip(m)
	local hum = m:FindFirstChildOfClass("Humanoid")
	if hum then
		hum.DisplayDistanceType = Enum.HumanoidDisplayDistanceType.None
		hum.HealthDisplayType = Enum.HumanoidHealthDisplayType.AlwaysOff
		hum.EvaluateStateMachine = false
		hum.PlatformStand = true
	end
	local move: { BasePart } = {}
	for _, d in m:GetDescendants() do
		if d:IsA("BasePart") then
			d.Anchored = true
			d.CanCollide = false
			d.CanQuery = false
			d.CanTouch = false
			d.LocalTransparencyModifier = 0
		end
	end
	for k = 1, Format.NP do
		local p = body[k]
		if p then
			table.insert(move, p)
		end
	end
	for _, f in followers do
		table.insert(move, f.Part)
	end
	for _, p in bParts do
		table.insert(move, p)
	end
	for attr in m:GetAttributes() do
		m:SetAttribute(attr, nil) -- RideActive / Ragdolled / Trick … would fool Sfx / Vfx readers
	end
	return {
		Model = m,
		Body = body,
		Followers = followers,
		BoardParts = bParts,
		BoardOffsets = bOff,
		BoardShown = true,
		MoveParts = move,
		MoveCFrames = table.create(#move, CFrame.identity),
		Ready = true,
	}
end

local function setBoardShown(d: Dummy, on: boolean)
	if d.BoardShown == on then
		return
	end
	d.BoardShown = on
	for _, p in d.BoardParts do
		p.LocalTransparencyModifier = if on then 0 else 1
	end
end

local limbCf: { CFrame } = table.create(Format.NP, CFrame.identity)

-- pose at replay time t (seconds from the start of the recording)
function Dummy.Pose(d: Dummy, b: buffer, count: number, t: number)
	local i = Format.Find(b, count, t)
	local j = math.min(i + 1, count - 1)
	local t0, t1 = Format.Time(b, i), Format.Time(b, j)
	local a = if t1 > t0 then math.clamp((t - t0) / (t1 - t0), 0, 1) else 0
	local n = 0
	local cfs = d.MoveCFrames
	for k = 1, Format.NP do
		local cf = Format.Part(b, i, k)
		if a > 0 then
			cf = cf:Lerp(Format.Part(b, j, k), a)
		end
		limbCf[k] = cf
		if d.Body[k] then
			n += 1
			cfs[n] = cf
		end
	end
	for _, f in d.Followers do
		n += 1
		cfs[n] = limbCf[f.Limb] * f.Offset
	end
	local bcf, shown = Format.Board(b, i)
	if a > 0 then
		local bcf1, shown1 = Format.Board(b, j)
		if shown and shown1 then
			bcf = bcf:Lerp(bcf1, a)
		end
	end
	setBoardShown(d, shown)
	for k, off in d.BoardOffsets do
		n += 1
		cfs[n] = bcf * off
	end
	workspace:BulkMoveTo(d.MoveParts, cfs, Enum.BulkMoveMode.FireCFrameChanged)
end

-- live position of a body part (Fx args recorded as part indices)
function Dummy.PartOf(d: Dummy, k: number): BasePart?
	return d.Body[k] or d.Body[Format.Focus]
end

return Dummy
