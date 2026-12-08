-- lobby_v5 step 1: Stands (8 витрин) + перенос подарка + TopPlayers -> бэкап
local ss = game.ServerStorage
local hub = ss.Lobby_v2.BladeHub
local bak = ss.Lobby_v4_backup.BladeHub
local B = Vector3.new(6000, 1500, 0)
local IMG_PLATE = "rbxassetid://76476938754112"
local ICON = {
	Robux = "rbxassetid://113703698858059", Coins = "rbxassetid://128406738069958", Gems = "rbxassetid://93214018297608",
	Case_Rookie = "rbxassetid://94987792898757", Case_Crown = "rbxassetid://97683121687974",
	Case_Nebula = "rbxassetid://76656618133976", Case_Ronin = "rbxassetid://109544608385266",
}
local RAR = {
	Common = Color3.fromHex("#C8C8C8"), Rare = Color3.fromHex("#3395FF"), Epic = Color3.fromHex("#A748FF"),
	Legendary = Color3.fromHex("#FFB31E"), Mythic = Color3.fromHex("#FF1E3E"),
}
local PRICECOL = { Robux = Color3.fromHex("#7EE13A"), Coins = Color3.fromHex("#FFD84A"), Gems = Color3.fromHex("#FF5C6C"), Case = Color3.fromHex("#C8CCD6") }
local FONT = Font.new("rbxasset://fonts/families/BuilderSans.json", Enum.FontWeight.Heavy)
local FONTB = Font.new("rbxasset://fonts/families/BuilderSans.json", Enum.FontWeight.Bold)

-- θ от направления на портал (−Z) по часовой (к +X)
local LIST = {
	{ "Dragon@Toxic", "Toxic", "Dragon", "Mythic", "Robux", 199, nil, -23, 36 },
	{ "Kunai@Galaxy", "Galaxy", "Kunai", "Legendary", "Case", nil, "Nebula", 23, 36 },
	{ "Hunter@Vampire", "Vampire", "Hunter", "Mythic", "Gems", 120, nil, -50, 32.6 },
	{ "RoyalStiletto@Phoenix", "Phoenix Feather", "Royal Stiletto", "Epic", "Coins", 4000, nil, 50, 32.6 },
	{ "Fang@SpiderQueen", "Spider Queen", "Fang", "Mythic", "Robux", 199, nil, -100, 27 },
	{ "Kunai@Oni", "Oni", "Kunai", "Mythic", "Coins", 12000, nil, 100, 27 },
	{ "RoyalStiletto@Unicorn", "Unicorn", "Royal Stiletto", "Legendary", "Robux", 79, nil, -150, 26 },
	{ "Tactical@Ripper", "Ripper", "Tactical", "Legendary", "Case", nil, "Crown", 150, 26 },
}
local CASENAME = { Rookie = "ROOKIE CASE", Crown = "CROWN CASE", Nebula = "NEBULA CASE", Ronin = "RONIN CASE" }

local function fmt(n)
	local s = tostring(n)
	return (s:reverse():gsub("(%d%d%d)", "%1,"):reverse():gsub("^,", ""))
end
local function label(parent, name, text, font, size, pos, col, xa)
	local t = Instance.new("TextLabel")
	t.Name = name; t.BackgroundTransparency = 1; t.Text = text; t.FontFace = font; t.TextSize = size
	t.TextColor3 = col; t.Size = UDim2.fromOffset(pos[3], pos[4]); t.Position = UDim2.fromOffset(pos[1], pos[2])
	t.TextXAlignment = xa or Enum.TextXAlignment.Center; t.TextScaled = false
	local st = Instance.new("UIStroke"); st.Thickness = 3; st.Color = Color3.fromHex("#0A0D1C"); st.Parent = t
	t.Parent = parent
	return t
end

-- старые витрины -> Stands
local old = hub:FindFirstChild("Showcases") or hub:FindFirstChild("Stands")
local tpl = bak.Showcases.Showcase_Dragon
local stands = Instance.new("Model"); stands.Name = "Stands"
if old then old.Parent = nil end

for i, e in LIST do
	local key, sname, kname, rar, pk, amt, case, th, r = table.unpack(e)
	local m = tpl:Clone()
	m.Name = "Stand_" .. i
	for _, a in { "SkinKey", "PriceKind", "PriceAmount", "CaseId", "Rarity", "DisplayName" } do m:SetAttribute(a, nil) end
	m:SetAttribute("Showcase", true); m:SetAttribute("SpinRPM", 12)
	m:SetAttribute("SkinKey", key); m:SetAttribute("PriceKind", pk); m:SetAttribute("Rarity", rar); m:SetAttribute("DisplayName", sname)
	if amt then m:SetAttribute("PriceAmount", amt) end
	if case then m:SetAttribute("CaseId", case) end
	local rad = math.rad(th)
	local pos = B + Vector3.new(r * math.sin(rad), 0, -r * math.cos(rad))
	-- поворот: шаблон смотрит на центр, повернём на разницу углов
	local piv = m:GetPivot()
	local tp = piv.Position - B
	local yaw0 = math.atan2(-tp.X, -tp.Z)
	local yaw1 = math.atan2(-(pos - B).X, -(pos - B).Z)
	local rel = piv - piv.Position
	m:PivotTo(CFrame.new(pos.X, piv.Position.Y, pos.Z) * CFrame.Angles(0, yaw1 - yaw0, 0) * rel)
	local col = RAR[rar]
	m.Skin:SetAttribute("SkinPath", key)
	m.Ring.Color = col
	m.Light.PointLight.Color = col; m.Light.PointLight.Brightness = (rar == "Mythic") and 1.3 or 1.0; m.Light.PointLight.Range = 11
	m.Logo:Destroy()
	-- facing: из центра стенда к центру зала
	local c = Vector3.new(pos.X, 0, pos.Z)
	local look = CFrame.lookAt(c, Vector3.new(B.X, 0, B.Z))
	-- Табличка
	local sign = Instance.new("Part"); sign.Name = "Sign"; sign.Anchored = true; sign.CanCollide = false; sign.CanQuery = false; sign.CanTouch = false
	sign.Size = Vector3.new(7.6, 4.45, 0.3); sign.Color = Color3.fromHex("#0d1330"); sign.Material = Enum.Material.SmoothPlastic
	sign.CFrame = look * CFrame.new(0, B.Y + 14.4, 0) * CFrame.Angles(math.rad(-8), 0, 0)
	sign.CFrame = CFrame.new(pos.X, B.Y + 14.4, pos.Z) * (look - look.Position) * CFrame.Angles(math.rad(-8), 0, 0)
	sign.CastShadow = false
	sign.Parent = m
	local back = Instance.new("Part"); back.Name = "SignBack"; back.Anchored = true; back.CanCollide = false; back.CanQuery = false
	back.Size = Vector3.new(7.9, 4.75, 0.25); back.Color = Color3.fromHex("#B8862A"); back.Material = Enum.Material.Metal
	back.CFrame = sign.CFrame * CFrame.new(0, 0, 0.2); back.CastShadow = false; back.Parent = m
	local g = Instance.new("SurfaceGui"); g.Name = "Plate"; g.Face = Enum.NormalId.Front; g.SizingMode = Enum.SurfaceGuiSizingMode.PixelsPerStud
	g.PixelsPerStud = 60; g.LightInfluence = 0; g.Brightness = 1.05; g.MaxDistance = 140; g.Parent = sign
	local bg = Instance.new("ImageLabel"); bg.Name = "Bg"; bg.BackgroundTransparency = 1; bg.Image = IMG_PLATE; bg.Size = UDim2.fromScale(1, 1); bg.Parent = g
	-- 456x267
	label(g, "Rarity", string.upper(rar) .. " SKIN · " .. string.upper(kname), FONT, 26, { 0, 22, 456, 34 }, col)
	label(g, "Title", string.upper(sname), FONT, 64, { 10, 54, 436, 76 }, Color3.new(1, 1, 1))
	local row = Instance.new("Frame"); row.Name = "PriceRow"; row.BackgroundColor3 = Color3.fromHex("#0A0D1C"); row.BackgroundTransparency = 0.25
	row.Size = UDim2.fromOffset(380, 76); row.Position = UDim2.fromOffset(38, 158); row.Parent = g
	local cr = Instance.new("UICorner"); cr.CornerRadius = UDim.new(0, 14); cr.Parent = row
	local ic = Instance.new("ImageLabel"); ic.Name = "PriceIcon"; ic.BackgroundTransparency = 1; ic.Size = UDim2.fromOffset(60, 60); ic.Position = UDim2.fromOffset(14, 8)
	ic.ScaleType = Enum.ScaleType.Fit; ic.Parent = row
	local txt
	if pk == "Case" then
		ic.Image = ICON["Case_" .. case]
		txt = "FROM " .. CASENAME[case]
	else
		ic.Image = ICON[pk]
		if pk == "Robux" then ic.ImageColor3 = PRICECOL.Robux end
		txt = fmt(amt)
	end
	local pl = label(row, "Price", txt, FONT, pk == "Case" and 36 or 50, { 80, 4, 290, 68 }, PRICECOL[pk])
	-- Зона покупки: мат перед пьедесталом (к центру)
	local zc = CFrame.new(pos.X, B.Y, pos.Z) * (look - look.Position) * CFrame.new(0, 0, -5.6)
	local mat = Instance.new("Part"); mat.Name = "BuyZone"; mat.Shape = Enum.PartType.Cylinder; mat.Anchored = true
	mat.Size = Vector3.new(0.16, 5.2, 5.2); mat.CFrame = zc * CFrame.new(0, 0.09, 0) * CFrame.Angles(0, 0, math.rad(90))
	mat.Color = Color3.fromHex("#141a34"); mat.Material = Enum.Material.SmoothPlastic; mat.CanCollide = false; mat.CastShadow = false; mat.Parent = m
	local rim = mat:Clone(); rim.Name = "BuyZoneRim"; rim.Size = Vector3.new(0.12, 5.9, 5.9); rim.CFrame = zc * CFrame.new(0, 0.06, 0) * CFrame.Angles(0, 0, math.rad(90))
	rim.Color = col; rim.Parent = m
	local pp = Instance.new("Part"); pp.Name = "PromptPart"; pp.Anchored = true; pp.CanCollide = false; pp.CanTouch = false; pp.CanQuery = false
	pp.Transparency = 1; pp.Size = Vector3.new(4, 5, 4); pp.CFrame = zc * CFrame.new(0, 2.6, 0); pp.Parent = m
	m.PrimaryPart = m.Pedestal
	m.Parent = stands
end
stands.Parent = hub
if old then old.Name = "_removed_Showcases_v4"; old.Parent = ss.Lobby_v4_backup end

-- TopPlayers -> бэкап (его заменяют Leaderboards), подарок -> место TopPlayers
local tp = hub.Screens:FindFirstChild("TopPlayers")
local giftTo = Vector3.new(-27, 0, -42)
if tp then tp.Name = "_removed_TopPlayers"; tp.Parent = ss.Lobby_v4_backup end
local gift = hub.Gift
local gp = gift:GetPivot()
local np = B + giftTo
local yaw = math.atan2(-(np - B).X, -(np - B).Z)
local g0 = gp.Position - B
local yaw0 = math.atan2(-g0.X, -g0.Z)
gift:PivotTo(CFrame.new(np.X, gp.Position.Y, np.Z) * CFrame.Angles(0, yaw - yaw0, 0) * (gp - gp.Position))
return "ok stands=" .. #stands:GetChildren()
