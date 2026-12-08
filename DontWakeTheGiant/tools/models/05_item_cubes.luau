-- Stage 1 placeholders: ReplicatedStorage.Assets.Items.<ItemId> as rarity-colored cubes (GDD 5.1, 5.3).
-- Model with PrimaryPart "Root" (invisible 1x1x1 at the base center), parts welded to Root,
-- unanchored, CanCollide false, Massless. Size by weight. Replaced by real models in stage 3.
local RARITY = {
	Common = "B4B4B4", Uncommon = "4CD964", Rare = "3B9CFF", Epic = "A259FF",
	Legendary = "FFC93C", Mythic = "FF3D7F", Secret = "FFFFFF",
}
local SIZE_BY_WEIGHT = { 2.5, 3.5, 4.5, 5.5, 7 }
local ITEMS = {
	{ "GiantButton", "Giant Button", "Common", 1 }, { "BreadCrust", "Bread Crust", "Common", 1 },
	{ "Thimble", "Thimble", "Common", 1 }, { "StripedSock", "Striped Sock", "Common", 1 },
	{ "GlassMarble", "Glass Marble", "Common", 1 }, { "RustyKey", "Rusty Key", "Common", 2 },
	{ "PocketWatch", "Pocket Watch", "Uncommon", 2 }, { "CandleStub", "Candle Stub", "Uncommon", 2 },
	{ "ToySoldier", "Toy Soldier", "Uncommon", 2 }, { "HoneyPot", "Honey Pot", "Uncommon", 2 },
	{ "GoldenSpoon", "Golden Spoon", "Uncommon", 2 }, { "SnowGlobe", "Snow Globe", "Rare", 3 },
	{ "MusicBox", "Music Box", "Rare", 3 }, { "FireflyJar", "Firefly Jar", "Rare", 3 },
	{ "BabyTooth", "Giant's Baby Tooth", "Rare", 3 }, { "TreasureMap", "Treasure Map", "Rare", 2 },
	{ "ThunderEgg", "Thunder Egg", "Epic", 4 }, { "RoyalGoblet", "Royal Goblet", "Epic", 3 },
	{ "ClockworkBird", "Clockwork Bird", "Epic", 3 }, { "DragonLantern", "Dragon Lantern", "Epic", 4 },
	{ "SelfPlayingHarp", "Self-Playing Harp", "Legendary", 4 }, { "GoldenGoose", "Golden Goose", "Legendary", 5 },
	{ "LostCrown", "Lost Crown", "Legendary", 3 }, { "HeartOfMountain", "Heart of the Mountain", "Mythic", 5 },
	{ "JarOfDreams", "Jar of Dreams", "Mythic", 4 }, { "Teddy", "Grumble's Teddy", "Secret", 5 },
}

local RS = game:GetService("ReplicatedStorage")
local assets = RS:FindFirstChild("Assets") or Instance.new("Folder")
assets.Name = "Assets"
assets.Parent = RS
local items = assets:FindFirstChild("Items") or Instance.new("Folder")
items.Name = "Items"
items.Parent = assets

local function newPart(parent, name, size, cf, color)
	local p = Instance.new("Part")
	p.Name = name
	p.Size = size
	p.CFrame = cf
	p.Color = Color3.fromHex(color)
	p.Material = Enum.Material.SmoothPlastic
	p.TopSurface = Enum.SurfaceType.Smooth
	p.BottomSurface = Enum.SurfaceType.Smooth
	p.Anchored = false
	p.CanCollide = false
	p.Massless = true
	p.Parent = parent
	return p
end

local made = 0
for _, it in ITEMS do
	local id, name, rarity, weight = it[1], it[2], it[3], it[4]
	local old = items:FindFirstChild(id)
	-- only replace our own placeholders, never a finished model
	if old and old:GetAttribute("Placeholder") ~= true then continue end
	if old then old:Destroy() end
	local m = Instance.new("Model")
	m.Name = id
	m:SetAttribute("Placeholder", true)
	m:SetAttribute("DisplayName", name)
	m:SetAttribute("Rarity", rarity)
	m:SetAttribute("Weight", weight)
	local s = SIZE_BY_WEIGHT[weight]
	local root = newPart(m, "Root", Vector3.one, CFrame.new(0, 0.5, 0), "FFFFFF")
	root.Transparency = 1
	local cube = newPart(m, "Cube", Vector3.new(s, s, s), CFrame.new(0, s / 2, 0), RARITY[rarity])
	if rarity == "Legendary" or rarity == "Mythic" or rarity == "Secret" then
		cube.Material = Enum.Material.Neon
	end
	local w = Instance.new("WeldConstraint")
	w.Part0, w.Part1 = root, cube
	w.Parent = cube
	for _, face in { Enum.NormalId.Front, Enum.NormalId.Back, Enum.NormalId.Left, Enum.NormalId.Right } do
		local g = Instance.new("SurfaceGui")
		g.Face = face
		g.CanvasSize = Vector2.new(200, 200)
		local l = Instance.new("TextLabel")
		l.Size = UDim2.fromScale(1, 1)
		l.BackgroundTransparency = 1
		l.Text = name
		l.TextScaled = true
		l.Font = Enum.Font.FredokaOne
		l.TextColor3 = Color3.new(1, 1, 1)
		l.TextStrokeTransparency = 0
		l.Parent = g
		g.Parent = cube
	end
	m.PrimaryPart = root
	m.WorldPivot = CFrame.new(0, 0, 0)
	m.Parent = items
	made += 1
end
return "Item placeholders: " .. made .. " / " .. #items:GetChildren()
