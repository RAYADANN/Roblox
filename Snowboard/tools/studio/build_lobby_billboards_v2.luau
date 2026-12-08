-- builder billboards v2 (12.11): единые билборды над всеми досками лобби в стиле PREMIUM PriceSign,
-- заголовки секций PREMIUM BOARDS / BOARDS, подъём верха FreeKiosk +5 (место под билборд Snow Crew),
-- вывеска LOCKER -> INVENTORY. Edit, один вызов. Шаблон = Lobby.PremiumBoards.Item_Phantom.SignAnchor.PriceSign.
local L = workspace.Lobby
local MAXD = 80
local INK = Color3.fromRGB(20, 12, 36)
local RAR = {
	Common = Color3.fromRGB(182, 194, 214), Uncommon = Color3.fromRGB(88, 214, 96), Rare = Color3.fromRGB(56, 152, 255),
	Epic = Color3.fromRGB(176, 84, 255), Legendary = Color3.fromRGB(255, 170, 28), Mythic = Color3.fromRGB(255, 59, 92),
}
local WHITE = Color3.new(1, 1, 1)
local function seq(t) local k = {} for i, c in t do table.insert(k, ColorSequenceKeypoint.new((i - 1) / (#t - 1), c)) end return ColorSequence.new(k) end
local function titleSeq(c) return ColorSequence.new({ ColorSequenceKeypoint.new(0, c:Lerp(WHITE, 0.65)), ColorSequenceKeypoint.new(0.55, c), ColorSequenceKeypoint.new(1, Color3.new(c.R * 0.8, c.G * 0.8, c.B * 0.8)) }) end
local function fmt(n) local s = tostring(n) local r = s:reverse():gsub("(%d%d%d)", "%1,"):reverse() return (r:gsub("^,", "")) end
local CASH = { seq({ Color3.fromRGB(166, 242, 77), Color3.fromRGB(110, 204, 75), Color3.fromRGB(59, 150, 60) }), Color3.fromRGB(25, 60, 20) }
local FREE = { seq({ Color3.fromRGB(190, 255, 150), Color3.fromRGB(90, 230, 90), Color3.fromRGB(255, 205, 60) }), Color3.fromRGB(16, 64, 24) }

local TEMPLATE = L.PremiumBoards.Item_Phantom.SignAnchor.PriceSign

local function makeSign(anchor, w, h, name, rarity, priceText, priceStyle)
	local old = anchor:FindFirstChild("PriceSign") if old then old:Destroy() end
	local bb = TEMPLATE:Clone()
	bb.Size = UDim2.fromScale(0, 0) bb.Size = UDim2.new(w, 0, h, 0)
	bb.MaxDistance = MAXD
	bb.Adornee = anchor
	local f = bb.Frame
	local c = RAR[rarity]
	f.Title.Text = name:upper() f.TitleShadow.Text = name:upper()
	f.Title.Grad.Color = titleSeq(c)
	f.Rarity.Text = rarity:upper() f.RarityShadow.Text = rarity:upper()
	f.Rarity.Grad.Color = ColorSequence.new(c:Lerp(WHITE, 0.2))
	f.Price.Text = priceText f.PriceShadow.Text = priceText
	if priceStyle then f.Price.Grad.Color = priceStyle[1] f.Price.UIStroke.Color = priceStyle[2] end
	bb.Parent = anchor
	return bb
end

local function header(parent, name, pos, w, h, grad)
	local a = parent:FindFirstChild(name) or Instance.new("Part")
	a.Name = name a.Size = Vector3.new(0.2, 0.2, 0.2) a.Transparency = 1 a.Anchored = true
	a.CanCollide = false a.CanTouch = false a.CanQuery = false a.CastShadow = false
	a.Position = pos a.Parent = parent
	for _, x in a:GetChildren() do x:Destroy() end
	local bb = Instance.new("BillboardGui")
	bb.Name = "SectionSign" bb.Size = UDim2.new(w, 0, h, 0) bb.MaxDistance = 220 bb.LightInfluence = 0 bb.AlwaysOnTop = false bb.Adornee = a
	local fr = Instance.new("Frame") fr.Size = UDim2.fromScale(1, 1) fr.BackgroundTransparency = 1 fr.Parent = bb
	local function lbl(n, y, color, g)
		local t = Instance.new("TextLabel") t.Name = n t.BackgroundTransparency = 1 t.Size = UDim2.fromScale(1, 0.9) t.Position = UDim2.fromScale(0, y)
		t.FontFace = Font.new("rbxasset://fonts/families/LuckiestGuy.json") t.TextScaled = true t.Text = name:gsub("Header_", ""):gsub("_", " ")
		t.TextColor3 = color t.TextStrokeTransparency = 1
		local s = Instance.new("UIStroke") s.Thickness = 3 s.Color = INK s.Parent = t
		if g then local gg = Instance.new("UIGradient") gg.Name = "Grad" gg.Rotation = 90 gg.Color = g gg.Parent = t end
		t.Parent = fr
	end
	lbl("TitleShadow", 0.072, INK) lbl("Title", 0, WHITE, grad)
	bb.Parent = a
	return a
end

-- 1) PREMIUM: единый MaxDistance + заголовок секции
for _, it in L.PremiumBoards:GetChildren() do
	local s = it:FindFirstChild("SignAnchor") and it.SignAnchor:FindFirstChild("PriceSign")
	if s then s.MaxDistance = MAXD end
end
header(L.PremiumBoards, "Header_PREMIUM_BOARDS", Vector3.new(38, 4917, 12134), 30, 5.5,
	seq({ Color3.fromRGB(255, 240, 180), Color3.fromRGB(255, 196, 40), Color3.fromRGB(214, 140, 20) }))

-- 2) BOARDS (Cash): 4 доски + заголовок
local BC = require(game.ReplicatedStorage.Shared.BoardConfig)
local byId = {} for _, b in BC.List do byId[b.Id] = b end
for _, it in L.Showcase:GetChildren() do
	local id = it.Name:match("^Item_(.+)")
	if id and it:FindFirstChild("SignAnchor") then
		local b = byId[id]
		makeSign(it.SignAnchor, 10.5, 5.25, b.Name, b.Rarity, fmt(b.Price) .. " CASH", CASH)
	end
end
local oldH = L.Showcase.SignAnchor:FindFirstChild("PriceSign") if oldH then oldH:Destroy() end
L.Showcase.SignAnchor.Position = Vector3.new(-30, 4905.5, 12156)
local hb = header(L.Showcase, "Header_BOARDS", L.Showcase.SignAnchor.Position, 18, 4.5,
	seq({ Color3.fromRGB(232, 251, 255), Color3.fromRGB(92, 210, 255), Color3.fromRGB(42, 140, 255) }))
-- заголовок живёт на прежнем SignAnchor: переносим гуи и убираем лишнюю Part
local g = hb.SectionSign g.Adornee = L.Showcase.SignAnchor g.Parent = L.Showcase.SignAnchor hb:Destroy()

-- 3) FreeKiosk: верх (балка, FREE, табличка, гирлянда) +5, столбы длиннее, билборд Snow Crew над доской
local fk = L.FreeKiosk
if not fk:GetAttribute("BbV2Raised") then
	local UP = 5
	local posts = {} for _, p in fk.Structure:GetChildren() do if p.Name == "Post" then table.insert(posts, p) end end
	local base = posts[1].Position.Y - posts[1].Size.X / 2
	local L0 = posts[1].Size.X
	local function nearPost(p) for _, q in posts do if Vector2.new(p.Position.X - q.Position.X, p.Position.Z - q.Position.Z).Magnitude < 1.8 then return true end end return false end
	local MOVE = { Beam = 1, BeamSnow = 1, SubSign = 1, SubFrame = 1, SubSnow = 1, Chain = 1, Icicle = 1, Wire = 1, PostSnow = 1 }
	for _, p in fk:GetDescendants() do
		if p:IsA("BasePart") and p.Name ~= "Post" then
			if p:IsDescendantOf(fk.FreeSign) or MOVE[p.Name] or (p.Name == "Bulb" and not nearPost(p)) then
				p.CFrame = p.CFrame + Vector3.new(0, UP, 0)
			elseif p.Name == "Bulb" and nearPost(p) then -- спираль по столбу растягиваем
				local y = base + (p.Position.Y - base) * (L0 + UP) / L0
				p.CFrame = p.CFrame + Vector3.new(0, y - p.Position.Y, 0)
			end
		end
	end
	for _, q in posts do q.Size = q.Size + Vector3.new(UP, 0, 0) q.CFrame = q.CFrame + Vector3.new(0, UP / 2, 0) end
	fk:SetAttribute("BbV2Raised", true)
end
local cf = fk.Board_Community:GetBoundingBox()
local sa = fk:FindFirstChild("SignAnchor") or Instance.new("Part")
sa.Name = "SignAnchor" sa.Size = Vector3.new(0.2, 0.2, 0.2) sa.Transparency = 1 sa.Anchored = true
sa.CanCollide = false sa.CanTouch = false sa.CanQuery = false sa.CastShadow = false
sa.Position = Vector3.new(cf.X, 4903.6, cf.Z) sa.Parent = fk
local sc = byId.Community
makeSign(sa, 10.5, 5.25, sc.Name, sc.Rarity, "FREE", FREE)

-- 4) LOCKER -> INVENTORY
local d = L.Huts.Hut_LOCKER.Dressing
if not d:GetAttribute("InventoryRenamed") then
	local W = 4
	for _, p in d:GetChildren() do
		if p:IsA("BasePart") then
			if p.Name == "SignBoard" or p.Name == "SignSnow" or p.Name == "SignLetters" or p.Name == "SignShadow" then p.Size = p.Size + Vector3.new(W, 0, 0)
			elseif p.Name == "SignTrim" then
				if p.Size.X > 5 then p.Size = p.Size + Vector3.new(W, 0, 0)
				else local dx = p.Position.X - 26 p.CFrame = p.CFrame + Vector3.new(math.sign(dx) * W / 2, 0, 0) end
			end
		end
	end
	d.MatLabel.Size = d.MatLabel.Size + Vector3.new(1.4, 0, 0)
	d:SetAttribute("InventoryRenamed", true)
end
for _, n in { "SignLetters", "SignShadow", "MatLabel" } do d[n].SurfaceGui.TextLabel.Text = "INVENTORY" end
return "ok"
