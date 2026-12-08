--!strict
-- Board: puts a board under the rider's feet. Order: existing character.Board (e.g. made by the server) →
-- ReplicatedStorage.Assets.Boards.<boardId> (3d role's Blender models) → a clean placeholder built here.
-- The board is welded to the HumanoidRootPart (Weld "BoardWeld" in HRP); the legs IK onto the bindings.
-- Orientation contract: nose = HRP −X (regular stance, rider faces the toe edge). Models are aligned by their
-- FootFront/FootBack attachments (FootFront → nose), otherwise by the pivot with the long axis on X.
-- NOTE: a board made on the client is visible to this client only (ask coder-systems to place it server-side).

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Config = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("RideConfig"))

local Board = {}

local function part(name: string, size: Vector3, cf: CFrame, color: Color3, parent: Instance): Part
	local p = Instance.new("Part")
	p.Name = name
	p.Size = size
	p.CFrame = cf
	p.Color = color
	p.Material = Enum.Material.SmoothPlastic
	p.TopSurface, p.BottomSurface = Enum.SurfaceType.Smooth, Enum.SurfaceType.Smooth
	p.Parent = parent
	return p
end

-- Placeholder: twin-tip deck (body + rounded tips + upturned ends), base edge, stripe, two bindings.
-- Built around the origin: long axis X (nose = −X), deck top at Y = 0.
function Board.BuildPlaceholder(): Model
	local m = Instance.new("Model")
	m.Name = "Board"
	local L, W, T = Config.BoardLength, Config.BoardWidth, Config.BoardThickness
	local deckLen = L - W
	-- built at scale 1; Attach then ScaleTo(BoardModelScale). StanceHalf is already scaled → divide back here
	local stance = Config.StanceHalf / (Config.BoardModelScale or 1)
	local deck = part("Deck", Vector3.new(deckLen, T, W), CFrame.new(0, -T / 2, 0), Config.BoardColor, m)
	for _, s in { -1, 1 } do
		-- rounded tip (vertical disc), tilted up a little: the kick of a real board
		local tipCf = CFrame.new(s * deckLen / 2, -T / 2 + 0.04, 0) * CFrame.Angles(0, 0, -s * math.rad(10))
		local tip = part("Tip", Vector3.new(T, W, W), tipCf * CFrame.Angles(0, 0, math.rad(90)), Config.BoardColor, m)
		tip.Shape = Enum.PartType.Cylinder
	end
	part("Base", Vector3.new(deckLen + 0.1, 0.06, W + 0.04), CFrame.new(0, -T - 0.02, 0), Config.BoardBaseColor, m)
	part("Stripe", Vector3.new(deckLen * 0.92, 0.02, W * 0.18), CFrame.new(0, 0.005, 0), Config.BoardStripeColor, m)
	for i, x in { -stance, stance } do
		local ang = math.rad(i == 1 and Config.BindingFrontDeg or Config.BindingBackDeg)
		local cf = CFrame.new(x, 0, 0) * CFrame.Angles(0, ang, 0)
		part("Binding", Vector3.new(0.7, 0.12, W * 0.92), cf * CFrame.new(0, 0.06, 0), Config.BindingColor, m)
		part("HighBack", Vector3.new(0.6, 0.55, 0.12), cf * CFrame.new(0, 0.33, W * 0.4), Config.BindingColor, m)
		part("Strap", Vector3.new(0.5, 0.1, W * 0.94), cf * CFrame.new(0, 0.32, 0), Config.BoardBaseColor, m)
	end
	local function att(name: string, pos: Vector3)
		local a = Instance.new("Attachment")
		a.Name = name
		a.Position = pos
		a.Parent = deck
	end
	att("FootFront", Vector3.new(-stance, T / 2, 0))
	att("FootBack", Vector3.new(stance, T / 2, 0))
	att("TrailPoint", Vector3.new(stance + deckLen * 0.35, -T / 2, 0))
	m.PrimaryPart = deck
	return m
end

local function findAtt(model: Model, name: string): Attachment?
	local a = model:FindFirstChild(name, true)
	return if a and a:IsA("Attachment") then a else nil
end

-- Board model space → "deck frame" (origin = between the feet on the deck top, nose = −X, up = +Y).
local function deckFrame(model: Model): CFrame
	local ff, fb = findAtt(model, "FootFront"), findAtt(model, "FootBack")
	if ff and fb then
		local a, b = ff.WorldPosition, fb.WorldPosition
		local mid = (a + b) / 2
		local x = (b - a).Unit -- nose → tail = +X
		local up = ff.WorldCFrame.UpVector
		up = (up - x * up:Dot(x)).Unit
		return CFrame.fromMatrix(mid, x, up)
	end
	return model:GetPivot()
end

local function prepare(model: Model)
	local primary = model.PrimaryPart or model:FindFirstChildWhichIsA("BasePart", true)
	for _, d in model:GetDescendants() do
		if d:IsA("BasePart") then
			d.Anchored = false
			d.CanCollide = false
			d.CanQuery = false
			d.CanTouch = false
			d.Massless = true
			if primary and d ~= primary and not d:FindFirstChild("BoardPartWeld") then
				local w = Instance.new("WeldConstraint")
				w.Name = "BoardPartWeld"
				w.Part0, w.Part1 = primary, d
				w.Parent = d
			end
		end
	end
	if primary then
		model.PrimaryPart = primary :: BasePart
	end
end

local function cloneBoard(boardId: string): Model
	local assets = ReplicatedStorage:FindFirstChild("Assets")
	local boards = assets and assets:FindFirstChild("Boards")
	local src = boards and boards:FindFirstChild(boardId)
	if src and src:IsA("Model") then
		return src:Clone()
	end
	return Board.BuildPlaceholder()
end

local function hasPart(model: Model): boolean
	return model.PrimaryPart ~= nil or model:FindFirstChildWhichIsA("BasePart", true) ~= nil
end

-- errors 19.11 («board model has no parts» ×88): the server board (character.Board) can reach this client without its
-- parts (streaming; parts lost locally after a crash). Fill it locally with the same board (already scaled), so the
-- rider never rides without one; parts the server sends later stay hidden (they are unwelded here and fall away).
-- The local parts live inside the server model → they go away when the server removes it.
local filledOnce = false
local function fillEmpty(model: Model, boardId: string)
	local fill = cloneBoard(boardId)
	local scale = Config.BoardModelScale or 1
	if math.abs(fill:GetScale() - scale) > 1e-3 then
		fill:ScaleTo(scale)
	end
	for _, d in fill:GetDescendants() do
		if d:IsA("BasePart") then
			d:SetAttribute("LocalFill", true)
		end
	end
	local pn = fill.PrimaryPart and fill.PrimaryPart.Name
	for _, ch in fill:GetChildren() do
		ch.Parent = model
	end
	fill:Destroy()
	local primary = pn and model:FindFirstChild(pn)
	model.PrimaryPart = if primary and primary:IsA("BasePart") then primary else model:FindFirstChildWhichIsA("BasePart", true)
	model:SetAttribute("LocalFilled", true)
	model.DescendantAdded:Connect(function(d)
		if d:IsA("BasePart") and d:GetAttribute("LocalFill") ~= true then
			d.LocalTransparencyModifier = 1
		end
	end)
	if not filledOnce then
		filledOnce = true
		print("[Ride.Board] server board came without parts — filled locally (" .. boardId .. ")")
	end
end

-- Returns the board and whether we created it (then Ride.Stop removes it).
function Board.Attach(char: Model, root: BasePart, rootHeight: number, boardId: string): (Model?, boolean)
	local created = false
	local model = char:FindFirstChild("Board") :: Model?
	if not (model and model:IsA("Model")) then
		model = cloneBoard(boardId)
		created = true
	elseif not hasPart(model) then
		fillEmpty(model, model:GetAttribute("BoardId") or boardId)
	end
	local m = model :: Model
	m.Name = "Board"
	if created and not m:GetAttribute("AuraMode") then -- vfx: аура и на доске, созданной клиентом (призрак/без сервера)
		m:SetAttribute("BoardId", boardId)
		m:SetAttribute("AuraMode", "Ride")
		game:GetService("CollectionService"):AddTag(m, "BoardAura")
	end
	-- v4: a board made here (ghost / no server board) gets the same ×BoardModelScale as BoardService; a board that
	-- came scaled from the server already has GetScale == scale → untouched (no double scaling)
	local scale = Config.BoardModelScale or 1
	if m:GetAttribute("LocalFilled") ~= true and math.abs(m:GetScale() - scale) > 1e-3 then
		m:ScaleTo(scale)
	end
	-- weld before parenting so the board never falls for a frame
	local deckCf = deckFrame(m)
	local primary = m.PrimaryPart or m:FindFirstChildWhichIsA("BasePart", true)
	if not primary then
		warn("[Ride.Board] board model has no parts")
		return nil, false
	end
	local old = root:FindFirstChild("BoardWeld")
	if old then
		old:Destroy()
	end
	m.Parent = char
	prepare(m)
	local wantDeck = root.CFrame * CFrame.new(0, -rootHeight, 0)
	local primaryCf = wantDeck * deckCf:Inverse() * (primary :: BasePart).CFrame
	local weld = Instance.new("Weld")
	weld.Name = "BoardWeld"
	weld.Part0 = root
	weld.Part1 = primary :: BasePart
	weld.C0 = root.CFrame:Inverse() * primaryCf
	weld.C1 = CFrame.identity
	weld.Parent = root
	return m, created
end

return Board
