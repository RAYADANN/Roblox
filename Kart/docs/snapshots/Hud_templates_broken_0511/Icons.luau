--!nonstrict
-- Icons (client, ui): card icons = ViewportFrame render of ReplicatedStorage.Assets.Cards.<cardId> (vfx owns the
-- models), avatars = Players:GetUserThumbnailAsync. Nothing is uploaded to Roblox.
-- TODO(vfx): while Assets.Cards.<id> is missing, a placeholder shape in the card's rarity colour is rendered.
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Theme = require(script.Parent.Theme)
local Ui = require(script.Parent.Ui)

local Icons = {}
local spinning = {} -- [ViewportFrame] = speed deg/s

local PLACEHOLDER_SHAPE = {
	MachineGun = "Cylinder", FrostCannon = "Wedge", TrampolineMine = "Cylinder", BowlingBall = "Ball",
	SkyHammer = "Block", Turret = "Block", HomingRockets = "Cylinder", BlackHole = "Ball", MeteorRain = "Ball",
	SpiritWave = "Ball", RubberFist = "Ball", SwordRain = "Wedge",
	LaserRifle = "Cylinder", SawBoomerang = "Cylinder", ChainLightning = "Wedge", ShadowClones = "Block",
	Shotgun = "Cylinder", Rocket = "Cylinder", SeekerMissile = "Cylinder", TeslaCoil = "Cylinder", -- v10
	BarrelBomb = "Cylinder", SpikeTrap = "Block", Firework = "Cylinder", LightningStorm = "Wedge", -- v12
}
-- v8: cards without an Assets.Cards model use a vfx template as their icon (path under ReplicatedStorage.Assets)
local ICON_ALIAS = {
	SpiritWave = { "Cards", "EnergyWave" },
	RubberFist = { "Vfx", "V5", "RubberFist", "Fist" },
	SwordRain = { "Vfx", "V5", "SwordRain", "Sword" },
	SawBoomerang = { "Vfx", "V5", "SawBoomerang", "Saw" }, -- v9
	Shotgun = { "Vfx", "V5", "Shotgun", "Shell" }, -- v10 (vfx batch 6 templates)
	Rocket = { "Vfx", "V5", "Rocket", "Body" },
	SeekerMissile = { "Vfx", "V5", "Seeker", "Missile" },
	TeslaCoil = { "Vfx", "V5", "TeslaCoil", "Coil" },
	BarrelBomb = { "Vfx", "V5", "BarrelBomb", "Barrel" }, -- v12 (vfx batch 7 templates)
	SpikeTrap = { "Vfx", "V5", "SpikeTrap", "Trap" },
	Firework = { "Vfx", "V5", "Firework", "Rocket" },
	-- LightningStorm: no solid model in V5.Storm (bolts are beams) → placeholder wedge in the Epic colour
}

local function template(cardId: string): Instance?
	local assets = ReplicatedStorage:FindFirstChild("Assets")
	local cards = assets and assets:FindFirstChild("Cards")
	local own = cards and cards:FindFirstChild(cardId)
	if own or not ICON_ALIAS[cardId] then
		return own
	end
	local node = assets
	for _, n in ICON_ALIAS[cardId] do
		node = node and node:FindFirstChild(n)
	end
	return node
end

local function strip(m: Instance)
	for _, d in m:GetDescendants() do
		if d:IsA("LuaSourceContainer") or d:IsA("Sound") or d:IsA("ParticleEmitter") or d:IsA("Trail") or d:IsA("Beam") then
			d:Destroy()
		end
	end
end

local function placeholder(cardId: string): Model
	local info = Theme.Card(cardId)
	local m = Instance.new("Model")
	local p = Instance.new("Part")
	p.Shape = Enum.PartType[PLACEHOLDER_SHAPE[cardId] or "Ball"]
	p.Size = Vector3.new(3, 3, 3)
	p.Color = info and info.Color or Theme.Muted
	p.Material = Enum.Material.SmoothPlastic
	p.CFrame = CFrame.Angles(0, 0, p.Shape == Enum.PartType.Cylinder and math.rad(90) or 0)
	p.Parent = m
	local core = Instance.new("Part")
	core.Shape = Enum.PartType.Ball
	core.Size = Vector3.new(1.4, 1.4, 1.4)
	core.Color = Theme.White
	core.Material = Enum.Material.Neon
	core.CFrame = CFrame.new(0.9, 0.9, 1.2)
	core.Parent = m
	m.PrimaryPart = p
	return m
end

-- fit a camera on whatever is inside the viewport's WorldModel
local function frame(vf: ViewportFrame, model: Instance)
	local cf, size
	if model:IsA("Model") then
		cf, size = model:GetBoundingBox()
	elseif model:IsA("BasePart") then
		cf, size = model.CFrame, model.Size
	else
		cf, size = CFrame.new(), Vector3.new(4, 4, 4)
	end
	local cam = vf.CurrentCamera or Instance.new("Camera")
	cam.FieldOfView = 32
	local r = size.Magnitude * 0.5
	local dist = r / math.tan(math.rad(cam.FieldOfView * 0.5)) * 1.05
	local center = cf.Position
	cam.CFrame = CFrame.lookAt(center + Vector3.new(dist * 0.55, dist * 0.42, dist * 0.72).Unit * dist, center)
	cam.Parent = vf
	vf.CurrentCamera = cam
	vf:SetAttribute("Center", center)
end

function Icons.SetCard(vf: ViewportFrame, cardId: string?)
	if vf:GetAttribute("CardId") == (cardId or "") then
		return
	end
	vf:SetAttribute("CardId", cardId or "")
	for _, c in vf:GetChildren() do
		if c:IsA("Model") or c:IsA("BasePart") or c:IsA("WorldModel") then
			c:Destroy()
		end
	end
	if not cardId or cardId == "" then
		return
	end
	local src = template(cardId)
	local model = src and src:Clone() or placeholder(cardId)
	strip(model)
	for _, d in model:GetDescendants() do
		if d:IsA("BasePart") then
			d.Anchored = true
		end
	end
	if model:IsA("BasePart") then
		model.Anchored = true
	end
	model.Name = "Icon"
	model.Parent = vf
	frame(vf, model)
end

function Icons.Card(parent: Instance, name: string, size: UDim2, pos: UDim2, cardId: string?, spin: number?): ViewportFrame
	local vf = Instance.new("ViewportFrame")
	vf.Name = name
	vf.Size = size
	vf.Position = pos
	vf.BackgroundTransparency = 1
	vf.Ambient = Color3.fromRGB(170, 170, 190)
	vf.LightColor = Color3.new(1, 1, 1)
	vf.LightDirection = Vector3.new(-1, -1.4, -0.6)
	vf.Parent = parent
	Icons.SetCard(vf, cardId)
	if spin then
		spinning[vf] = spin
		vf.Destroying:Connect(function()
			spinning[vf] = nil
		end)
	end
	return vf
end

-- turntable for a template ViewportFrame (the card slot icon of KartHUD)
function Icons.Spin(vf: ViewportFrame, speed: number)
	spinning[vf] = speed
	vf.Destroying:Connect(function()
		spinning[vf] = nil
	end)
end

-- slow turntable for the main card slot only (one idle element per screen)
RunService.Heartbeat:Connect(function(dt)
	for vf, speed in spinning do
		local m = vf:FindFirstChild("Icon")
		local cam = vf.CurrentCamera
		local c = vf:GetAttribute("Center")
		if m and cam and c and vf.Visible then
			local off = cam.CFrame.Position - c
			cam.CFrame = CFrame.lookAt(c + CFrame.Angles(0, math.rad(speed * dt), 0) * off, c)
		end
	end
end)

-- avatar: circle with the kart colour; players get their head-shot, bots their initial
local function userIdOf(kartName: string): number?
	local id = tonumber(kartName)
	if id and id > 0 and Players:GetPlayerByUserId(id) then
		return id
	end
	return nil
end

function Icons.SetAvatar(holder: Frame, kart: Instance)
	local name = kart.Name
	if holder:GetAttribute("Kart") == name then
		return
	end
	holder:SetAttribute("Kart", name)
	local col = kart:GetAttribute("Color")
	holder.BackgroundColor3 = typeof(col) == "Color3" and col or Theme.PanelHi
	local img = holder:FindFirstChild("Img") :: ImageLabel
	local letter = holder:FindFirstChild("Letter") :: TextLabel
	local uid = userIdOf(name)
	if uid then
		letter.Visible = false
		img.Visible = true
		-- real head-shot through rbxthumb (no yield, cached by the engine)
		img.Image = ("rbxthumb://type=AvatarHeadShot&id=%d&w=150&h=150"):format(uid)
	else
		img.Visible = false
		letter.Visible = true
		-- bots: initial of the last word ("Bot Spark" → S)
		local dn = tostring(kart:GetAttribute("DisplayName") or name)
		local last = dn:match("([^%s_]+)%s*$") or dn
		local ok, cp = pcall(utf8.codepoint, last, 1, 1)
		letter.Text = ok and cp and string.upper(utf8.char(cp)) or "?"
	end
end

-- AnimeTycoon style: rounded tile (radius 10) on bg4, head-shot or bot initial in FredokaOne
function Icons.Avatar(parent: Instance, name: string, d: number, pos: UDim2): Frame
	local AT = Theme.AT
	local f = Ui.Frame(parent, name, UDim2.fromOffset(d, d), pos, AT.Colors.bg4, 0)
	f.ClipsDescendants = true
	local c = Instance.new("UICorner")
	c.CornerRadius = UDim.new(0, math.floor(d * 0.2))
	c.Parent = f
	local g = Instance.new("UIGradient")
	g.Rotation = 90
	g.Color = ColorSequence.new(Color3.new(1, 1, 1), Color3.fromRGB(170, 170, 170))
	g.Parent = f
	local img = Instance.new("ImageLabel")
	img.Name = "Img"
	img.BackgroundTransparency = 1
	img.Size = UDim2.fromScale(1, 1)
	img.Parent = f
	local letter = Ui.Label(f, "Letter", "", UDim2.fromScale(0.9, 0.8), UDim2.fromScale(0.05, 0.1), AT.Hud.titleWhite, math.floor(d * 0.5), true)
	letter.Visible = false
	return f
end

return Icons
