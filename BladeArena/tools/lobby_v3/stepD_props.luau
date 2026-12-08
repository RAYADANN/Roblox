-- D: экраны TOP PLAYERS / DAILY QUESTS, подарок FREE SKIN, билборд BATTLE PASS, логотип BLADE ARENA, PostFX
assert(hub, "no hub")
local scr = grp(hub, "Screens")
local function board(name, x, title, head)
	local pos = Vector3.new(x, 13.5, -43)
	local cf = CFrame.lookAt(pos, Vector3.new(0, 11, 6))
	local m = grp(scr, name)
	kit(m, "ScreenFrame", Vector3.new(17, 11, 1.0), cf, C("#EEF2F8"))
	P(m, "Post", Vector3.new(1.2, 8, 1.2), cf * CFrame.new(0, -9.5, 0.6), PAL.trim, nil, { collide = true })
	local s = P(m, "Screen", Vector3.new(15.3, 9.3, 0.3), cf * CFrame.new(0, 0, 0.15), C("#141826"), nil, { shadow = false })
	local g = gui(s, Enum.NormalId.Front, 40)
	local bg = Instance.new("Frame"); bg.Size = UDim2.fromScale(1, 1); bg.BackgroundColor3 = C("#151A28"); bg.BorderSizePixel = 0; bg.Parent = g
	local hb = Instance.new("Frame"); hb.Size = UDim2.fromScale(1, 0.2); bg.ClipsDescendants = true
	hb.BackgroundColor3 = head; hb.BorderSizePixel = 0; hb.Parent = bg
	label(hb, title, UDim2.fromScale(0.5, 0.5), UDim2.fromScale(0.92, 0.78), FONT_LG, PAL.white, C("#0B0F1A"), 5, Vector2.new(0.5, 0.5))
	local rows = Instance.new("Frame"); rows.Name = "Rows"; rows.BackgroundTransparency = 1
	rows.Position = UDim2.fromScale(0.05, 0.25); rows.Size = UDim2.fromScale(0.9, 0.72); rows.Parent = bg
	local ul = Instance.new("UIListLayout"); ul.Padding = UDim.new(0.03, 0); ul.SortOrder = Enum.SortOrder.Name; ul.Parent = rows
	return rows
end
-- TOP PLAYERS: заполняет LobbyScene (игроки сервера по уровню)
local top = board("TopPlayers", -27, "TOP PLAYERS", C("#2F7CFF"))
top:SetAttribute("LobbyBoard", "Top")
for i = 1, 5 do
	local r = Instance.new("Frame"); r.Name = "Row" .. i; r.Size = UDim2.fromScale(1, 0.17)
	r.BackgroundColor3 = if i % 2 == 1 then C("#1D2232") else C("#191D2B"); r.BorderSizePixel = 0; r.Parent = top
	Instance.new("UICorner", r).CornerRadius = UDim.new(0.2, 0)
	label(r, "", UDim2.fromScale(0.04, 0.12), UDim2.fromScale(0.66, 0.76), FONT_B, PAL.white, nil, nil, nil, Enum.TextXAlignment.Left).Name = "Name"
	label(r, "", UDim2.fromScale(0.72, 0.12), UDim2.fromScale(0.24, 0.76), FONT_B, PAL.yellow, nil, nil, nil, Enum.TextXAlignment.Right).Name = "Value"
end
-- DAILY QUESTS: как в UI квестов
local dq = board("DailyQuests", 27, "DAILY QUESTS", C("#3FBF2A"))
local qs = { { "Eliminate 35 In One Match", "+100" }, { "Top 3 In 4 Matches", "+100" }, { "Get A 3 Kill Streak", "+60" } }
for i, q in qs do
	local r = Instance.new("Frame"); r.Name = "Row" .. i; r.Size = UDim2.fromScale(1, 0.25)
	r.BackgroundColor3 = C("#1D2232"); r.BorderSizePixel = 0; r.Parent = dq
	Instance.new("UICorner", r).CornerRadius = UDim.new(0.18, 0)
	label(r, q[1], UDim2.fromScale(0.04, 0.1), UDim2.fromScale(0.7, 0.5), FONT_B, PAL.white, nil, nil, nil, Enum.TextXAlignment.Left)
	label(r, q[2], UDim2.fromScale(0.76, 0.18), UDim2.fromScale(0.2, 0.55), FONT_B, PAL.yellow, nil, nil, nil, Enum.TextXAlignment.Right)
	local bar = Instance.new("Frame"); bar.Position = UDim2.fromScale(0.04, 0.72); bar.Size = UDim2.fromScale(0.7, 0.12)
	bar.BackgroundColor3 = C("#393B42"); bar.BorderSizePixel = 0; bar.Parent = r
	local fill = Instance.new("Frame"); fill.Size = UDim2.fromScale(0.08 + i * 0.12, 1); fill.BackgroundColor3 = PAL.cyan; fill.BorderSizePixel = 0; fill.Parent = bar
end
-- подарок FREE SKIN (LobbyScene крутит всё, кроме Pad/Glow/Sign)
local gift = grp(hub, "Gift")
local GP = Vector3.new(17, 0, -9)
local pad = kit(gift, "Pad", Vector3.new(10, 0.8, 10), CFrame.new(GP + Vector3.new(0, 0.4, 0)), C("#FFC21A"), nil, { collide = true })
pad.Name = "Pad"
local gl = cyl(gift, "Glow", 9.2, 0.05, GP + Vector3.new(0, 0.84, 0), C("#FFE27A"), Enum.Material.Neon, { shadow = false })
decal(gl, IMG.padring, Enum.NormalId.Right, C("#FFF1B0"))
local gcf = CFrame.new(GP + Vector3.new(0, 4.2, 0)) * CFrame.Angles(0, math.rad(25), 0)
local box = kit(gift, "GiftBody", Vector3.new(5, 4.2, 5), gcf, C("#FF8A1F")); box.Name = "Box"
kit(gift, "GiftLid", Vector3.new(5.6, 1.3, 5.6), gcf * CFrame.new(0, 2.55, 0), C("#FF9E3D"))
kit(gift, "GiftRibbon", Vector3.new(5.75, 5.6, 5.75), gcf * CFrame.new(0, 0.7, 0), C("#FFD84A"))
kit(gift, "GiftBow", Vector3.new(4.56, 2.96, 1.99), gcf * CFrame.new(0, 4.4, 0), C("#FFD84A"))
local gli = P(gift, "Glow2", Vector3.new(0.2, 0.2, 0.2), CFrame.new(GP + Vector3.new(0, 3, 0)), PAL.white, nil, { tr = 1, shadow = false })
gli.Name = "Glow"
light(gli, "PointLight", C("#FFC870"), 1.4, 14)
local sign = P(gift, "Sign", Vector3.new(9, 3, 0.2), CFrame.lookAt(GP + Vector3.new(0, 10.2, 0), Vector3.new(0, 10.2, 18)), PAL.white, nil, { tr = 1, shadow = false })
local sg = gui(sign, Enum.NormalId.Front, 50)
label(sg, "FREE SKIN", UDim2.fromScale(0.5, 0.5), UDim2.fromScale(1, 0.9), FONT_LG, C("#FFD84A"), C("#7A3A00"), 6, Vector2.new(0.5, 0.5))
-- билборд BATTLE PASS (левая стена) и логотип BLADE ARENA (стена за спавном)
local deco = grp(hub, "Decor")
local function wallSign(name, angDeg, y, w, h, text, col, strokeCol)
	local a = math.rad(angDeg)
	local d = Vector3.new(math.sin(a), 0, math.cos(a))
	local p = P(deco, name, Vector3.new(w, h, 0.2), CFrame.lookAt(d * 56.2 + Vector3.new(0, y, 0), Vector3.new(0, y, 0)), PAL.white, nil, { tr = 1, shadow = false })
	local g = gui(p, Enum.NormalId.Front, 30)
	local t = label(g, text, UDim2.fromScale(0.5, 0.5), UDim2.fromScale(1, 1), FONT_LG, col, strokeCol, 8, Vector2.new(0.5, 0.5))
	local gr = Instance.new("UIGradient"); gr.Rotation = 90
	gr.Color = ColorSequence.new(Color3.new(1, 1, 1), Color3.new(0.82, 0.86, 0.95)); gr.Parent = t
	return p
end
wallSign("BattlePass", -62, 23.8, 24, 6, "BATTLE PASS", C("#FFD84A"), C("#6B2C00"))
wallSign("LogoBack", 180, 23.8, 30, 6.5, "BLADE ARENA", PAL.white, C("#1A3D9C"))
wallSign("FreeCases", 62, 23.8, 24, 6, "DAILY CASES", C("#7FE3FF"), C("#0D3B7A"))
-- PostFX сцены (LobbyScene клонирует в камеру, плавно включает в лобби)
local fx = hub:FindFirstChild("PostFX") or Instance.new("Folder")
fx.Name = "PostFX"; fx.Parent = hub
fx:ClearAllChildren()
local bl = Instance.new("BloomEffect"); bl.Intensity = 0.55; bl.Size = 24; bl.Threshold = 1.35; bl.Parent = fx
local cc = Instance.new("ColorCorrectionEffect"); cc.Saturation = 0.14; cc.Contrast = 0.08; cc.Brightness = 0.02; cc.Parent = fx
hub:SetAttribute("CamMode", "Follow")
return "props ok"
