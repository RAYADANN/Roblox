--!strict
-- Loading.GhostRider (loading-screen, 11.11): the flyover's rider — a translucent ice-blue copy of the own character
-- in a snowboard crouch (arms out, knees bent, side stance) on a rare board from Assets.Boards with its aura
-- (BoardAura "Showcase" tag, served by the game's Vfx/BoardAura client). The copy is a static puppet: pose is solved
-- once from the Motor6Ds, then every joint is removed and all parts move together with ONE BulkMoveTo per frame.
-- Lives only on this client, Archivable = false, destroyed when the loading screen closes.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local CollectionService = game:GetService("CollectionService")

local Config = require(script.Parent.Config)

local GhostRider = {}

export type Ghost = {
	Model: Model,
	Parts: { BasePart },
	Offsets: { CFrame }, -- relative to the deck frame (origin between the feet on the deck, −X = nose, +Y = up)
	CFrames: { CFrame },
}

local STRIP = { "Script", "LocalScript", "ModuleScript", "Animator", "Sound", "BillboardGui", "ForceField", "Humanoid" }
local BOARD_SCALE = 1.3 -- = RideConfig.BoardModelScale (not required here: Shared may still be replicating)

-- R15 pose in each joint's own frame (radians). Hip/knee bend in the body's sagittal plane, arms out to the sides.
local POSE: { [string]: CFrame } = {
	LeftShoulder = CFrame.Angles(0, 0, math.rad(-78)),
	RightShoulder = CFrame.Angles(0, 0, math.rad(78)),
	LeftElbow = CFrame.Angles(math.rad(18), 0, 0),
	RightElbow = CFrame.Angles(math.rad(18), 0, 0),
	LeftHip = CFrame.Angles(math.rad(38), 0, math.rad(-8)),
	RightHip = CFrame.Angles(math.rad(38), 0, math.rad(8)),
	LeftKnee = CFrame.Angles(math.rad(-64), 0, 0),
	RightKnee = CFrame.Angles(math.rad(-64), 0, 0),
	LeftAnkle = CFrame.Angles(math.rad(26), 0, 0),
	RightAnkle = CFrame.Angles(math.rad(26), 0, 0),
	Waist = CFrame.Angles(math.rad(-14), 0, 0),
	Neck = CFrame.Angles(math.rad(8), math.rad(-55), 0), -- looks down the slope (towards the nose)
}

local function findAtt(model: Model, name: string): Attachment?
	local a = model:FindFirstChild(name, true)
	return if a and a:IsA("Attachment") then a else nil
end

-- same convention as Ride/Board.deckFrame: origin between the feet, X nose → tail, Y up
local function deckFrame(model: Model): CFrame
	local ff, fb = findAtt(model, "FootFront"), findAtt(model, "FootBack")
	if ff and fb then
		local a, b = ff.WorldPosition, fb.WorldPosition
		local x = (b - a).Unit
		local up = ff.WorldCFrame.UpVector
		up = (up - x * up:Dot(x)).Unit
		return CFrame.fromMatrix((a + b) / 2, x, up)
	end
	local cf, size = model:GetBoundingBox()
	return cf * CFrame.new(0, size.Y / 2, 0)
end

-- world CFrames of every part with the pose applied, walking the joints from the root (no physics step needed)
local function solvePose(m: Model, root: BasePart): { [BasePart]: CFrame }
	local cf: { [BasePart]: CFrame } = { [root] = root.CFrame }
	local joints = {}
	for _, d in m:GetDescendants() do
		if d:IsA("JointInstance") or d:IsA("WeldConstraint") or d:IsA("RigidConstraint") then
			table.insert(joints, d)
		end
	end
	local original: { [BasePart]: CFrame } = {}
	for _, d in m:GetDescendants() do
		if d:IsA("BasePart") then
			original[d] = d.CFrame
		end
	end
	for _ = 1, 12 do -- breadth passes until every reachable part is placed
		local progressed = false
		for _, j in joints do
			local p0: BasePart?, p1: BasePart?, solve: ((CFrame) -> CFrame)?
			if j:IsA("JointInstance") then
				local jj = j :: JointInstance
				p0, p1 = jj.Part0, jj.Part1
				local t = if j:IsA("Motor6D") then (POSE[j.Name] or CFrame.identity) else CFrame.identity
				solve = function(c0: CFrame)
					return c0 * jj.C0 * t * jj.C1:Inverse()
				end
			elseif j:IsA("RigidConstraint") then
				local a0, a1 = (j :: RigidConstraint).Attachment0, (j :: RigidConstraint).Attachment1
				if a0 and a1 and a0.Parent:IsA("BasePart") and a1.Parent:IsA("BasePart") then
					p0, p1 = a0.Parent :: BasePart, a1.Parent :: BasePart
					solve = function(c0: CFrame)
						return c0 * a0.CFrame * a1.CFrame:Inverse()
					end
				end
			elseif j:IsA("WeldConstraint") then
				local w = j :: WeldConstraint
				p0, p1 = w.Part0, w.Part1
				solve = function(c0: CFrame)
					local o0, o1 = original[p0 :: BasePart], original[p1 :: BasePart]
					return c0 * o0:Inverse() * o1
				end
			end
			if p0 and p1 and solve then
				if cf[p0] and not cf[p1] then
					cf[p1] = solve(cf[p0])
					progressed = true
				elseif cf[p1] and not cf[p0] and not j:IsA("Motor6D") then
					-- accessory welds point either way; invert by solving from the other side
					local probe = solve(CFrame.identity)
					cf[p0] = cf[p1] * probe:Inverse()
					progressed = true
				end
			end
		end
		if not progressed then
			break
		end
	end
	return cf
end

local function ghostLook(m: Model)
	for _, d in m:GetDescendants() do
		if d:IsA("BasePart") then
			d.Anchored = true
			d.CanCollide, d.CanQuery, d.CanTouch = false, false, false
			d.CastShadow = false
			if d.Transparency < 1 then
				d.Transparency = math.max(d.Transparency, Config.GhostTransparency)
			end
			if d:IsA("MeshPart") then
				d.TextureID = ""
			end
			d.Color = Config.GhostColor
			d.Material = Enum.Material.SmoothPlastic
		elseif d:IsA("Decal") then
			d.Transparency = math.max(d.Transparency, 0.5)
		elseif d:IsA("SurfaceAppearance") or d:IsA("Shirt") or d:IsA("Pants") or d:IsA("ShirtGraphic") then
			d:Destroy()
		end
	end
	local h = Instance.new("Highlight")
	h.FillColor = Config.GhostColor
	h.FillTransparency = 0.55
	h.OutlineColor = Color3.new(1, 1, 1)
	h.OutlineTransparency = 0.15
	h.DepthMode = Enum.HighlightDepthMode.Occluded
	h.Parent = m
end

local function buildRider(char: Model?): (Model?, BasePart?, number)
	if not char then
		return nil, nil, 0
	end
	local root = char:FindFirstChild("HumanoidRootPart") :: BasePart?
	if not root then
		return nil, nil, 0
	end
	local was = char.Archivable
	char.Archivable = true
	local okClone, m = pcall(function()
		return char:Clone()
	end)
	char.Archivable = was
	if not okClone or not m then
		return nil, nil, 0
	end
	local copy = m :: Model
	local croot = copy:FindFirstChild("HumanoidRootPart") :: BasePart
	local pose = solvePose(copy, croot)
	for part, c in pose do
		part.CFrame = c
	end
	for _, d in copy:GetDescendants() do
		local kill = d:IsA("JointInstance") or d:IsA("Constraint") or d:IsA("WeldConstraint") or d:IsA("Attachment") and d:GetAttribute("FxRig") ~= nil
		for _, cls in STRIP do
			if d:IsA(cls) then
				kill = true
			end
		end
		if kill then
			d:Destroy()
		end
	end
	-- feet height under the root
	local lowest = math.huge
	for _, n in { "LeftFoot", "RightFoot" } do
		local f = copy:FindFirstChild(n) :: BasePart?
		if f then
			local rel = croot.CFrame:PointToObjectSpace(f.CFrame * Vector3.new(0, -f.Size.Y / 2, 0))
			lowest = math.min(lowest, rel.Y)
		end
	end
	if lowest == math.huge then
		lowest = -3
	end
	croot.Transparency = 1
	copy.Name = "LoadingGhost"
	return copy, croot, -lowest
end

local function buildBoard(): Model?
	local assets = ReplicatedStorage:FindFirstChild("Assets")
	local boards = assets and assets:FindFirstChild("Boards")
	if not boards then
		return nil
	end
	local src = boards:FindFirstChild(Config.GhostBoard) or boards:FindFirstChildWhichIsA("Model")
	if not (src and src:IsA("Model")) then
		return nil
	end
	local b = src:Clone()
	pcall(function()
		b:ScaleTo(BOARD_SCALE)
	end)
	for _, d in b:GetDescendants() do
		if d:IsA("BasePart") then
			d.Anchored = true
			d.CanCollide, d.CanQuery, d.CanTouch = false, false, false
		end
	end
	b.Name = "LoadingGhostBoard"
	b:SetAttribute("BoardId", src.Name)
	b:SetAttribute("AuraMode", "Showcase")
	CollectionService:AddTag(b, "BoardAura")
	return b
end

function GhostRider.new(char: Model?, parent: Instance): Ghost?
	local board = buildBoard()
	local rider, root, rootHeight = buildRider(char)
	if not board and not rider then
		return nil
	end
	local holder = Instance.new("Model")
	holder.Name = "LoadingGhost"
	holder.Archivable = false
	local parts, offsets = {}, {}
	if board then
		local deck = deckFrame(board)
		for _, d in board:GetDescendants() do
			if d:IsA("BasePart") then
				table.insert(parts, d)
				table.insert(offsets, deck:ToObjectSpace(d.CFrame))
			end
		end
		board.Parent = holder
	end
	if rider and root then
		ghostLook(rider)
		-- side stance: the rider's right side points to the nose (−X of the deck), feet on the deck top
		local riderFrame = CFrame.fromMatrix(Vector3.new(0, rootHeight + 0.15, 0), Vector3.new(-1, 0, 0), Vector3.yAxis)
		local inv = root.CFrame:Inverse()
		for _, d in rider:GetDescendants() do
			if d:IsA("BasePart") then
				table.insert(parts, d)
				table.insert(offsets, riderFrame * (inv * d.CFrame))
			end
		end
		rider.Parent = holder
	end
	local cfs = table.create(#parts, CFrame.identity)
	holder.Parent = parent
	return { Model = holder, Parts = parts, Offsets = offsets, CFrames = cfs }
end

-- deck: world CFrame of the deck frame (−X = travel direction)
function GhostRider.Place(g: Ghost, deck: CFrame)
	for i, off in g.Offsets do
		g.CFrames[i] = deck * off
	end
	workspace:BulkMoveTo(g.Parts, g.CFrames, Enum.BulkMoveMode.FireCFrameChanged)
end

function GhostRider.Destroy(g: Ghost?)
	if g then
		g.Model:Destroy()
	end
end

return GhostRider
