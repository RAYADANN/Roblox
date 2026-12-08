--!nonstrict
-- BaseSigns (ui v1): world UI of the 8 bases (workspace.Lobby.Bases.Base<N>, data — Systems.Bases / BaseSync):
--   OwnerSign  — over the base: «YOUR BASE» (green) / «Name's Base» / «Free base», + «LOCKED 0:45» while protected
--                (ref StealABrainrot_lobby_night: the player finds his base in 1 s);
--   LockSign   — over MY LockButton plate: «LOCK BASE / step here» (green) or «LOCKED 0:45» (blue);
--   Upgrade    — on Base<N>.UpgradeBoard (SurfaceGui or Part; builder): Lucky Block upgrade sign — «Slots 10 → 11»,
--                «2nd floor!» at the 11th, green price button → Systems.UpgradeBase(); MAX; on other bases — owner and
--                slot count. Our SurfaceGui lives in PlayerGui (input works), the builder's SurfaceGui is hidden locally.
-- Billboards hang on local invisible anchor parts (workspace.UiAnchors) at the top of each base's bounding box.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local CollectionService = game:GetService("CollectionService")
local ui = script.Parent.Parent
local Bridge = require(ui.Bridge)
local Theme = require(ui.Theme)
local Format = require(ui.util.Format)
local Gui = require(script.Parent.Gui)

local _ = ReplicatedStorage
local BaseSigns = {}

type Signs = {
	model: Model,
	owner: TextLabel?,
	ownerSub: TextLabel?,
	lock: BillboardGui?,
	lockMain: TextLabel?,
	lockSub: TextLabel?,
	board: SurfaceGui?,
	boardRefresh: (() -> ())?,
}
local signs: { [number]: Signs } = {}
local anchors: Folder? = nil

local function anchorAt(name: string, pos: Vector3): BasePart
	if not anchors then
		local f = Instance.new("Folder")
		f.Name = "UiAnchors"
		f.Parent = workspace
		anchors = f
	end
	local p = Instance.new("Part")
	p.Name = name
	p.Anchored = true
	p.CanCollide = false
	p.CanQuery = false
	p.CanTouch = false
	p.Transparency = 1
	p.Size = Vector3.one
	p.Position = pos
	p.Parent = anchors
	return p
end

local function lockText(base: number, now: number): (boolean, string)
	local b = Bridge.Base(base)
	if not b then
		return false, ""
	end
	if b.ownerInWorld then
		return true, "LOCKED"
	end
	local left = (b.protectedUntil or 0) - now
	if left > 0 then
		return true, "LOCKED " .. Format.Clock(left)
	end
	return false, ""
end

-- ── upgrade board content (also for stories): fills `root` Frame; st = { mine, owner, slots, price?, cash } ─────
function BaseSigns.FillUpgrade(root: Frame, st, onBuy: () -> ())
	for _, c in root:GetChildren() do
		c:Destroy()
	end
	root.BackgroundColor3 = Color3.new(1, 1, 1)
	local corner = Instance.new("UICorner")
	corner.CornerRadius = UDim.new(0.08, 0)
	corner.Parent = root
	local stroke = Instance.new("UIStroke")
	stroke.Color = Theme.Color.Ink
	stroke.Thickness = 8
	stroke.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
	stroke.Parent = root
	local g = Instance.new("UIGradient")
	g.Color = ColorSequence.new(Theme.Color.HeaderTop, Theme.Color.HeaderBot)
	g.Rotation = 90
	g.Parent = root
	local MAX = Bridge.Cfg.Base.MaxSlots
	local function label(name: string, text: string, y: number, h: number, color: Color3?, stroke2: Color3?)
		local l = Gui.Label(root, name, { text = text, color = color, stroke = stroke2, thickness = 6 })
		l.Size = UDim2.fromScale(0.92, h)
		l.Position = UDim2.fromScale(0.04, y)
		return l
	end
	if not st.mine then
		label("Owner", if st.owner ~= "" then st.owner .. "'s Base" else "Free base", 0.12, 0.34)
		label("Slots", ("%d / %d slots"):format(st.slots, MAX), 0.55, 0.28, Theme.Color.White)
		return
	end
	if not st.price then
		label("Title", "Base Upgrade", 0.08, 0.26)
		label("Max", "MAX - " .. MAX .. " slots", 0.42, 0.34, Theme.Color.Cash, Theme.Color.CashStroke)
		return
	end
	local nextSlot = st.slots + 1
	label("Title", ("Slots %d > %d"):format(st.slots, nextSlot), 0.05, 0.27)
	label("Note", if nextSlot == Bridge.Cfg.Base.StartSlots + 1 then "Unlocks the 2nd floor!" else "+1 pet slot", 0.32, 0.17, Theme.Color.White)
	local can = st.cash >= st.price
	local btn = Instance.new("TextButton")
	btn.Name = "Buy"
	btn.Text = ""
	btn.AutoButtonColor = true
	btn.Size = UDim2.fromScale(0.7, 0.36)
	btn.Position = UDim2.fromScale(0.15, 0.56)
	btn.BackgroundColor3 = Color3.new(1, 1, 1)
	local bc = Instance.new("UICorner")
	bc.CornerRadius = UDim.new(0.2, 0)
	bc.Parent = btn
	local bs = Instance.new("UIStroke")
	bs.Color = Theme.Button.Green.Edge
	bs.Thickness = 7
	bs.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
	bs.Parent = btn
	local style = if can then Theme.Button.Green else Theme.Button.Gray
	local bg = Instance.new("UIGradient")
	bg.Color = ColorSequence.new(style.Top, style.Bot)
	bg.Rotation = 90
	bg.Parent = btn
	local bl = Gui.Label(btn, "Price", { text = Format.Money(st.price), thickness = 6 })
	bl.Size = UDim2.fromScale(0.9, 0.8)
	bl.Position = UDim2.fromScale(0.05, 0.1)
	btn.Activated:Connect(onBuy)
	btn.Parent = root
end

local function boardPart(model: Model): (BasePart?, Enum.NormalId, SurfaceGui?)
	local b = model:FindFirstChild("UpgradeBoard", true)
	if not b then
		return nil, Enum.NormalId.Front, nil
	end
	if b:IsA("SurfaceGui") then
		local part = b.Adornee or b.Parent
		if part and part:IsA("BasePart") then
			return part, b.Face, b
		end
		return nil, Enum.NormalId.Front, nil
	elseif b:IsA("BasePart") then
		return b, Enum.NormalId.Front, nil
	end
	return nil, Enum.NormalId.Front, nil
end

local function setupBoard(base: number, s: Signs, pg: Instance)
	local part, face, orig = boardPart(s.model)
	if not part then
		return
	end
	if orig then
		orig.Enabled = false -- local only: our board replaces the builder placeholder
	end
	local sg = Instance.new("SurfaceGui")
	sg.Name = "UiUpgrade" .. base
	sg.Adornee = part
	sg.Face = face
	sg.SizingMode = Enum.SurfaceGuiSizingMode.PixelsPerStud
	sg.PixelsPerStud = 50
	sg.LightInfluence = 0
	sg.ResetOnSpawn = false
	sg.MaxDistance = 80
	local frame = Instance.new("Frame")
	frame.Name = "Board"
	frame.Size = UDim2.fromScale(1, 1)
	frame.Parent = sg
	sg.Parent = pg
	s.board = sg
	local last = ""
	local function boardRefresh()
		local b = Bridge.Base(base)
		local d = Bridge.Data()
		local mine = base == Bridge.MyBase()
		local slots = b and b.slots or Bridge.Cfg.Base.StartSlots
		local price = if mine then Bridge.Cfg.Base.SlotPrice(slots + 1) else nil
		local cash = d and d.cash or 0
		local st = { mine = mine, owner = b and b.ownerName or "", slots = slots, price = price, cash = cash }
		local sig = table.concat({ tostring(mine), st.owner, slots, tostring(price), tostring(price and cash >= price) }, "|")
		if sig ~= last then
			last = sig
			BaseSigns.FillUpgrade(frame, st, function()
				Bridge.Systems.UpgradeBase()
			end)
		end
	end
	s.boardRefresh = boardRefresh
	boardRefresh()
end

-- owner-sign plate: white-grey stone face, dark wood frame, red accent strip on top (also for stories)
local STONE_TOP, STONE_BOT = Color3.fromRGB(238, 235, 228), Color3.fromRGB(196, 192, 184)
local WOOD = Color3.fromRGB(96, 62, 34)
local RED = Color3.fromRGB(196, 40, 36)
function BaseSigns.Plate(parent: Instance): Frame
	local f = Instance.new("Frame")
	f.Name = "Plate"
	f.Size = UDim2.fromScale(1, 1)
	f.BackgroundColor3 = Color3.new(1, 1, 1)
	f.BorderSizePixel = 0
	local c = Instance.new("UICorner")
	c.CornerRadius = UDim.new(0.14, 0)
	c.Parent = f
	local st = Instance.new("UIStroke")
	st.Color = WOOD
	st.Thickness = 5
	st.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
	st.Parent = f
	local g = Instance.new("UIGradient")
	g.Color = ColorSequence.new(STONE_TOP, STONE_BOT)
	g.Rotation = 90
	g.Parent = f
	local accent = Instance.new("Frame")
	accent.Name = "Accent"
	accent.AnchorPoint = Vector2.new(0.5, 0)
	accent.Position = UDim2.fromScale(0.5, 0)
	accent.Size = UDim2.fromScale(0.5, 0.08)
	accent.BackgroundColor3 = RED
	accent.BorderSizePixel = 0
	accent.Parent = f
	-- content area (rows go here; the accent strip stays out of the list layout)
	local content = Instance.new("Frame")
	content.Name = "Content"
	content.BackgroundTransparency = 1
	content.Position = UDim2.fromScale(0.04, 0.12)
	content.Size = UDim2.fromScale(0.92, 0.84)
	content.Parent = f
	f.Parent = parent
	return content
end

local function setup(base: number, model: Model, pg: Instance?)
	local cf, size = model:GetBoundingBox()
	local s: Signs = { model = model }
	-- owner sign
	local a = anchorAt("Base" .. base, cf.Position + Vector3.new(0, size.Y / 2 + 4, 0))
	local og = Gui.Billboard("OwnerSign", a, Vector2.new(16, 4.2), Vector3.zero, 260)
	-- v1.2: framed plate in the lobby palette (builder v2: grey / white stone, wood, red accent)
	local plate = BaseSigns.Plate(og)
	Gui.List(plate, 0)
	s.owner = Gui.Label(plate, "Owner", { text = "", height = 0.6, order = 1, thickness = 4 })
	s.ownerSub = Gui.Label(plate, "Lock", { text = "", color = Theme.Color.SpeedBlue, height = 0.34, order = 2, thickness = 3.5 })
	og.Parent = a
	-- lock plate sign (my base only, refreshed by the loop)
	local btn = nil
	for _, d in model:GetDescendants() do
		if d:IsA("BasePart") and (d.Name == "LockButton" or CollectionService:HasTag(d, "LockButton")) then
			btn = d
			break
		end
	end
	if btn then
		local lg = Gui.Billboard("LockSign", btn, Vector2.new(7, 2.6), Vector3.new(0, btn.Size.Y / 2 + 2.2, 0), 60)
		Gui.List(lg, 0)
		s.lockMain = Gui.Label(lg, "Main", { text = "LOCK BASE", height = 0.62, order = 1, thickness = 4 })
		s.lockSub = Gui.Label(lg, "Sub", { text = "step here", color = Theme.Color.Muted, height = 0.38, order = 2 })
		lg.Parent = btn
		s.lock = lg
	end
	if pg then
		setupBoard(base, s, pg)
	end
	signs[base] = s
end

local function refresh(base: number, now: number)
	local s = signs[base]
	if not s then
		return
	end
	local b = Bridge.Base(base)
	local mine = base == Bridge.MyBase()
	local locked, lt = lockText(base, now)
	if s.owner then
		if mine then
			s.owner.Text = "YOUR BASE"
			s.owner.TextColor3 = Theme.Color.Safe
		elseif b and b.ownerId ~= 0 then
			s.owner.Text = b.ownerName .. "'s Base"
			s.owner.TextColor3 = Theme.Color.White
		else
			s.owner.Text = "Free base"
			s.owner.TextColor3 = Color3.fromRGB(176, 170, 162) -- muted on the light stone plate
		end
	end
	if s.ownerSub then
		s.ownerSub.Text = lt
		s.ownerSub.Visible = locked
	end
	if s.lock then
		s.lock.Enabled = mine
		if s.lockMain and s.lockSub then
			if locked then
				s.lockMain.Text = lt
				s.lockMain.TextColor3 = Theme.Color.SpeedBlue
				s.lockSub.Text = "your items are safe"
			else
				s.lockMain.Text = "LOCK BASE"
				s.lockMain.TextColor3 = Theme.Color.Safe
				s.lockSub.Text = "step here"
			end
		end
	end
	if s.boardRefresh then
		s.boardRefresh()
	end
end

function BaseSigns.Start()
	local pg = Bridge.Player and Bridge.Player:WaitForChild("PlayerGui")
	task.spawn(function()
		local lobby = workspace:WaitForChild("Lobby")
		local bases = lobby:WaitForChild("Bases")
		local function try(m: Instance)
			local n = tonumber(m.Name:match("^Base(%d+)$"))
			if n and m:IsA("Model") and not signs[n] then
				setup(n, m, pg)
				refresh(n, Bridge.Now())
			end
		end
		bases.ChildAdded:Connect(try)
		for _, m in bases:GetChildren() do
			try(m)
		end
	end)
	task.spawn(function()
		while true do
			task.wait(0.25)
			local now = Bridge.Now()
			for base in signs do
				refresh(base, now)
			end
		end
	end)
end

return BaseSigns
