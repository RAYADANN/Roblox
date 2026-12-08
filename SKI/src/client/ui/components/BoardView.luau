--!nonstrict
-- BoardView (Snowboard ui 09.11): a board in a ViewportFrame. Model = ReplicatedStorage.Assets.Boards.<id> (3d role's
-- Blender boards, uploaded after Daniil's «yes»); until then a clean Part board in its rarity colours (deck + upturned
-- tips + base + stripe + 2 bindings; Rare and up get a neon stripe). spin (deg/s) — ONLY the big preview of a screen spins.
-- Props: id, size, position, anchor, zIndex, spin, fill (camera distance, 1 = fit), diag (top-down, long axis on the diagonal).
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local React = require(ReplicatedStorage:WaitForChild("Packages").React)
local ui = script.Parent.Parent
local Style = require(ui.util.Style)
local Bridge = require(ui.Bridge)
local useFx = require(ui.hooks.useFx)

local e = React.createElement
local WHITE, BLACK = Color3.new(1, 1, 1), Color3.new(0, 0, 0)

local function part(m: Model, size: Vector3, cf: CFrame, color: Color3, mat: Enum.Material?): Part
	local p = Instance.new("Part")
	p.Anchored = true
	p.Size = size
	p.CFrame = cf
	p.Color = color
	p.Material = mat or Enum.Material.SmoothPlastic
	p.TopSurface, p.BottomSurface = Enum.SurfaceType.Smooth, Enum.SurfaceType.Smooth
	p.Parent = m
	return p
end

local function placeholder(id: string): Model
	local b = Bridge.Cfg.Boards.ById[id]
	local rarity = b and b.Rarity or "Common"
	local c = Style.RarityColor(rarity)
	local m = Instance.new("Model")
	local L, W, T = 6.2, 1.5, 0.16
	local deckLen = L - W
	local deck = part(m, Vector3.new(deckLen, T, W), CFrame.new(), c)
	m.PrimaryPart = deck
	for _, s in { -1, 1 } do
		local tip = part(m, Vector3.new(T, W, W), CFrame.new(s * deckLen / 2, 0.05, 0) * CFrame.Angles(0, 0, -s * math.rad(12)) * CFrame.Angles(0, 0, math.rad(90)), c)
		tip.Shape = Enum.PartType.Cylinder
	end
	part(m, Vector3.new(deckLen + 0.1, 0.06, W + 0.04), CFrame.new(0, -T / 2 - 0.02, 0), c:Lerp(BLACK, 0.55))
	local neon = Style.RarityRank[rarity] and Style.RarityRank[rarity] >= 3
	part(m, Vector3.new(deckLen * 0.9, 0.02, W * 0.22), CFrame.new(0, T / 2 + 0.01, 0), if neon then c:Lerp(WHITE, 0.6) else WHITE,
		if neon then Enum.Material.Neon else nil)
	for _, x in { -0.95, 0.95 } do
		part(m, Vector3.new(0.6, 0.14, W * 0.9), CFrame.new(x, T / 2 + 0.07, 0), Color3.fromRGB(40, 44, 60))
		part(m, Vector3.new(0.5, 0.5, 0.12), CFrame.new(x, T / 2 + 0.33, W * 0.38), Color3.fromRGB(40, 44, 60))
	end
	return m
end

local function model(id: string): Model
	local assets = ReplicatedStorage:FindFirstChild("Assets")
	local boards = assets and assets:FindFirstChild("Skis") -- SKI: Assets.Boards → Assets.Skis
	local src = boards and boards:FindFirstChild(id)
	if src and src:IsA("Model") then
		local m = src:Clone()
		for _, d in m:GetDescendants() do
			if d:IsA("LuaSourceContainer") or d:IsA("ParticleEmitter") or d:IsA("Trail") or d:IsA("Beam") or d:IsA("Sound") then
				d:Destroy()
			elseif d:IsA("BasePart") then
				d.Anchored = true
			end
		end
		-- vfx: в ViewportFrame аура = только перелив неон-деталей Mythic/Secret (Shared.BoardAura, режим Preview)
		m:SetAttribute("BoardId", id)
		m:SetAttribute("AuraMode", "Preview")
		game:GetService("CollectionService"):AddTag(m, "BoardAura")
		return m
	end
	return placeholder(id)
end

local function Spinner(props)
	useFx.spin(props.vf, props.speed)
	return nil
end

local function BoardView(props)
	local vf = React.useRef(nil)
	React.useEffect(function()
		local v = vf.current
		if not v then
			return nil
		end
		local m = model(props.id)
		m.Name = "Icon"
		m.Parent = v
		local cf, size = m:GetBoundingBox()
		local cam = Instance.new("Camera")
		cam.FieldOfView = 30
		local r = size.Magnitude * 0.5
		local dist = r / math.tan(math.rad(15)) * (props.fill or 0.9)
		local c = cf.Position
		-- 3/4 view from above the toe edge: the deck graphic reads, board diagonal like the boards_sheet
		-- look across the long axis (placeholder: X; Blender boards: nose −Z)
		local dir = if size.Z > size.X then Vector3.new(0.9, 0.75, -0.35) else Vector3.new(0.35, 0.75, 0.9)
		if props.diag then
			-- v7 fix (small tall cells, case row): deck seen mostly from above, long axis on the screen diagonal → fills the cell
			local long = if size.Z > size.X then cf.LookVector else cf.RightVector
			local side = if size.Z > size.X then cf.RightVector else cf.LookVector
			local view = (cf.UpVector * 0.82 + side * 0.5 + long * 0.12).Unit -- camera offset from the centre
			local a = (long - view * long:Dot(view)).Unit -- long axis projected on the screen plane
			local b = view:Cross(a)
			local up = a * math.cos(math.rad(40)) + b * math.sin(math.rad(40)) -- long axis 40° from the vertical
			local half = math.max(size.X, size.Z) * 0.5
			cam.CFrame = CFrame.lookAt(c + view * (half / math.tan(math.rad(15)) * (props.fill or 0.82)), c, up)
		else
			cam.CFrame = CFrame.lookAt(c + dir.Unit * dist, c) * CFrame.Angles(0, 0, math.rad(-14))
		end
		cam.Parent = v
		v.CurrentCamera = cam
		v:SetAttribute("Center", c)
		return function()
			m:Destroy()
			cam:Destroy()
		end
	end, { props.id })
	return e("ViewportFrame", {
		ref = vf,
		Size = props.size or UDim2.fromScale(1, 1),
		Position = props.position,
		AnchorPoint = props.anchor,
		BackgroundTransparency = 1,
		Ambient = Color3.fromRGB(175, 180, 195),
		LightColor = Color3.fromRGB(255, 250, 240),
		LightDirection = Vector3.new(-0.6, -1.4, -0.8),
		ZIndex = props.zIndex,
	}, {
		Spin = props.spin and e(Spinner, { vf = vf, speed = props.spin }) or nil,
	})
end

return BoardView
