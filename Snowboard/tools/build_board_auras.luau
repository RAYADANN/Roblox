--!nonstrict
-- build_board_auras (vfx-auras, 11.11): ряд «Board Auras» на выставке workspace.VfxShowcase (Edit, execute_luau).
-- 12 досок Legendary / Mythic / Secret на постаментах, подписи с именем и редкостью. Доски — клоны Assets.Boards
-- с тегом BoardAura + AuraMode = "Showcase" (BoardAura.MarkShowcase). Повторный запуск пересобирает ряд.
-- После сборки: require(game.StarterPlayer.StarterPlayerScripts.Client.Dev.ShowcaseDriver:Clone()).Run()
local RS = game:GetService("ReplicatedStorage")
local CS = game:GetService("CollectionService")
local root = workspace:FindFirstChild("VfxShowcase")
assert(root, "no workspace.VfxShowcase")

local ORDER = { "Comet", "Hover", "LavaWing", "Kraken", "Mecha", "WeeklyTiger", "Dragon", "Phantom", "Celestial", "GalaxyWhale", "VoidReaper", "Seraph" }
local X0, Z, STEP, SCALE = -362, -60, 14, 1.6
local RCOL = { Legendary = Color3.fromRGB(255, 190, 50), Mythic = Color3.fromRGB(255, 59, 92), Secret = Color3.fromRGB(150, 110, 255) }

local cfgMod = RS.Shared.BoardConfig:Clone()
local f = Instance.new("Folder")
cfgMod.Parent = f
local BoardConfig = require(cfgMod)

local old = root:FindFirstChild("BoardAuras")
if old then
	old:Destroy()
end
local row = Instance.new("Folder")
row.Name = "BoardAuras"

local slab = Instance.new("Part")
slab.Name = "AuraSlab"
slab.Anchored, slab.Size = true, Vector3.new((#ORDER - 1) * STEP + 20, 1, 26)
slab.Position = Vector3.new(X0 - 10 + slab.Size.X / 2, 0.5, Z + 1)
slab.Color, slab.Material = Color3.fromRGB(235, 242, 250), Enum.Material.Snow
slab.Parent = row

local title = Instance.new("Part")
title.Name = "BoardAurasTitle"
title.Anchored, title.Transparency, title.CanCollide, title.CanQuery = true, 1, false, false
title.Size, title.Position = Vector3.new(1, 1, 1), Vector3.new(X0 + (#ORDER - 1) * STEP / 2, 15, Z + 4)
local tg = Instance.new("BillboardGui")
tg.Size, tg.AlwaysOnTop, tg.MaxDistance, tg.LightInfluence = UDim2.new(46, 0, 5, 0), false, 400, 0
local tl = Instance.new("TextLabel")
tl.Size, tl.BackgroundTransparency = UDim2.fromScale(1, 1), 1
tl.Text = "BOARD AURAS — одобрено Daniil"
tl.TextScaled, tl.Font, tl.TextColor3 = true, Enum.Font.GothamBlack, Color3.fromRGB(255, 205, 60)
local ts = Instance.new("UIStroke")
ts.Thickness, ts.Color = 3, Color3.fromRGB(20, 26, 38)
ts.Parent = tl
tl.Parent = tg
tg.Parent = title
title.Parent = row

local made = 0
for i, id in ORDER do
	local src = RS.Assets.Boards:FindFirstChild(id)
	local b = BoardConfig.ById[id]
	if not (src and b) then
		warn("[BoardAuras] missing", id)
		continue
	end
	local x = X0 + (i - 1) * STEP
	local unit = Instance.new("Model")
	unit.Name = "Aura_" .. id
	unit:SetAttribute("DevOnly", true)
	local ped = Instance.new("Part")
	ped.Name = "Pedestal"
	ped.Anchored, ped.Size, ped.Position = true, Vector3.new(8, 1.5, 8), Vector3.new(x, 1.75, Z)
	ped.Color, ped.Material = Color3.fromRGB(70, 85, 110), Enum.Material.Plastic
	ped.Parent = unit
	local disc = Instance.new("Part")
	disc.Name = "RarityDisc"
	disc.Shape = Enum.PartType.Cylinder
	disc.Anchored, disc.CanCollide, disc.CanQuery = true, false, false
	disc.Size = Vector3.new(0.1, 6.4, 6.4)
	disc.CFrame = CFrame.new(x, 2.55, Z) * CFrame.Angles(0, 0, math.rad(90))
	disc.Material, disc.Color, disc.Transparency = Enum.Material.Neon, RCOL[b.Rarity] or Color3.new(1, 1, 1), 0.55
	disc.Parent = unit

	local m = src:Clone()
	m.Name = id
	for _, d in m:GetDescendants() do
		if d:IsA("BasePart") then
			d.Anchored, d.CanCollide, d.CanQuery, d.CanTouch = true, false, false, false
		end
	end
	m:ScaleTo(SCALE)
	local p = m.PrimaryPart or m:FindFirstChildWhichIsA("BasePart", true)
	m.PrimaryPart = p
	-- длинная ось вдоль X, дека наклонена на 30° к зрителю (−Z: смотреть с плиты COSMETICS на север — фон чистый)
	local want = CFrame.new(x, 5.2, Z) * CFrame.Angles(math.rad(-30), 0, 0) * CFrame.Angles(0, math.rad(90), 0)
	m:PivotTo(want * p.CFrame:ToObjectSpace(m:GetPivot()))
	m:SetAttribute("BoardId", id)
	m:SetAttribute("AuraMode", "Showcase")
	CS:AddTag(m, "BoardAura")
	m.Parent = unit

	local bb = Instance.new("BillboardGui")
	bb.Name, bb.Adornee, bb.AlwaysOnTop, bb.LightInfluence = "Label", ped, false, 0
	bb.Size, bb.StudsOffsetWorldSpace, bb.MaxDistance = UDim2.new(11, 0, 2.6, 0), Vector3.new(0, -2.4, -5.4), 320
	local fr = Instance.new("Frame")
	fr.Size, fr.BackgroundColor3, fr.BackgroundTransparency, fr.BorderSizePixel = UDim2.fromScale(1, 1), Color3.fromRGB(20, 26, 38), 0.15, 0
	Instance.new("UICorner", fr).CornerRadius = UDim.new(0, 8)
	local st = Instance.new("UIStroke")
	st.Color, st.Thickness = if b.Rarity == "Secret" then Color3.new(1, 1, 1) else RCOL[b.Rarity], 2.5
	if b.Rarity == "Secret" then
		local g = Instance.new("UIGradient")
		g.Color = ColorSequence.new({
			ColorSequenceKeypoint.new(0, Color3.fromRGB(255, 80, 80)), ColorSequenceKeypoint.new(0.25, Color3.fromRGB(255, 220, 60)),
			ColorSequenceKeypoint.new(0.5, Color3.fromRGB(80, 255, 140)), ColorSequenceKeypoint.new(0.75, Color3.fromRGB(80, 160, 255)),
			ColorSequenceKeypoint.new(1, Color3.fromRGB(200, 90, 255)),
		})
		g.Parent = st
	end
	st.Parent = fr
	local l = Instance.new("TextLabel")
	l.BackgroundTransparency, l.Position, l.Size = 1, UDim2.fromScale(0.04, 0.08), UDim2.fromScale(0.92, 0.84)
	l.Text = b.Name .. "\n" .. string.upper(b.Rarity)
	l.TextScaled, l.Font, l.TextColor3, l.TextWrapped = true, Enum.Font.GothamBold, Color3.new(1, 1, 1), true
	l.Parent = fr
	fr.Parent = bb
	bb.Parent = ped
	unit.Parent = row
	made += 1
end
row.Parent = root
return "board aura units: " .. made
