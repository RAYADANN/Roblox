local O = CFrame.new(4000, 1500, 0)
local A = workspace.ArenaTarget
-- screens
local scr = F(A, "Screens")
local function screen(name, x, ang, head, headCol, rows, valCol)
	local cf = O * CFrame.new(x, 16, -37) * CFrame.Angles(0, math.rad(ang), 0)
	M(scr, "ScreenFrame", Vector3.new(16, 10, 1), cf, "#18203A", Enum.Material.Metal, name .. "Frame")
	local edge = M(scr, "ScreenFrame", Vector3.new(16.4, 10.4, 0.4), cf * CFrame.new(0, 0, -0.45), "#3AD5FF", Enum.Material.Neon, name .. "Edge")
	local panel = P(scr, name, Vector3.new(14.6, 8.6, 0.2), cf * CFrame.new(0, 0, 0.0), "#0B1024")
	local g = sgui(panel, Enum.NormalId.Back, 40); g.Brightness = 1.8
	frame(g, UDim2.fromScale(0, 0), UDim2.fromScale(1, 1), "#101838", 0)
	local h = frame(g, UDim2.fromScale(0, 0), UDim2.fromScale(1, 0.2), headCol, 0)
	label(h, head, UDim2.fromScale(0.05, 0.12), UDim2.fromScale(0.9, 0.76), "#FFFFFF", Enum.Font.FredokaOne, 3, "#0B1024", Enum.TextXAlignment.Left)
	for i, r in rows do
		local y = 0.22 + (i - 1) * 0.155
		local row = frame(g, UDim2.fromScale(0.03, y), UDim2.fromScale(0.94, 0.135), i % 2 == 0 and "#1A2550" or "#16204A", 0, 10)
		label(row, r[1], UDim2.fromScale(0.03, 0.15), UDim2.fromScale(0.62, 0.7), "#E8EEFF", Enum.Font.GothamBold, nil, nil, Enum.TextXAlignment.Left)
		label(row, r[2], UDim2.fromScale(0.62, 0.15), UDim2.fromScale(0.34, 0.7), valCol, Enum.Font.GothamBlack, nil, nil, Enum.TextXAlignment.Right)
	end
	local lp = P(scr, name .. "Light", Vector3.new(1, 1, 1), cf * CFrame.new(0, 0, 4), "#FFFFFF"); lp.Transparency = 1
	light(lp, "PointLight", headCol, 14, 0.8)
end
screen("MostKills", -25, 32, "MOST KILLS", "#2F7CFF", { { "1  BladeQueen", "1 284" }, { "2  KunaiKing", "1 102" }, { "3  ShadowStep", "987" }, { "4  NeonFang", "854" }, { "5  Rin_07", "731" } }, "#FFD23A")
screen("DailyQuests", 25, -32, "DAILY QUESTS", "#22C55E", { { "Knife 6 Enemies", "0/6" }, { "Win 1 Match", "0/1" }, { "Headshot x10", "3/10" }, { "Play 3 Matches", "1/3" }, { "Combo x3", "0/1" } }, "#7CFFB2")
-- showcases
local sh = F(A, "Showcases")
local cases = {
	{ "Dragon", -21, -26, "#FF2E4D", "DRAGON" },
	{ "Tanto", -10.5, -30, "#18F08A", "TANTO" },
	{ "RoyalStiletto", 10.5, -30, "#FF3FA4", "ROYAL" },
	{ "Hunter", 21, -26, "#FF8A1C", "HUNTER" },
}
for i, c in cases do
	local base = O * CFrame.new(c[2], 0, c[3]) * CFrame.Angles(0, math.rad(-c[2] * 0.8), 0)
	local m = F(sh, "Showcase_" .. c[1]); m:SetAttribute("Showcase", true); m:SetAttribute("SpinRPM", 12)
	M(m, "Pedestal", Vector3.new(5.9, 2.05, 5.9), base * CFrame.new(0, 1.03, 0), "#232B45", Enum.Material.Metal)
	local pad = disc(m, "Pad", 5.6, 0.1, base * CFrame.new(0, 2.1, 0), "#0C1020", Enum.Material.SmoothPlastic)
	decal(pad, Enum.NormalId.Right, IMG.padring, c[4], 0)
	local fl = disc(m, "FloorGlow", 12, 0.05, base * CFrame.new(0, 0.04, 0), "#000000"); fl.Transparency = 1
	decal(fl, Enum.NormalId.Right, IMG.glow, c[4], 0.2)
	disc(m, "Ring", 6.4, 0.25, base * CFrame.new(0, 0.32, 0), c[4], Enum.Material.Neon)
	local beam = P(m, "Beam", Vector3.new(4.6, 7, 0.05), base * CFrame.new(0, 5.6, 0) * CFrame.Angles(0, math.rad(45), 0), "#000000"); beam.Transparency = 1
	decal(beam, Enum.NormalId.Front, IMG.beam, c[4], 0.55); decal(beam, Enum.NormalId.Back, IMG.beam, c[4], 0.55)
	local beam2 = beam:Clone(); beam2.CFrame = base * CFrame.new(0, 5.6, 0) * CFrame.Angles(0, math.rad(-45), 0); beam2.Parent = m
	local k = knife(m, c[1], 4.2, base * CFrame.new(0, 6.2, 0) * CFrame.Angles(math.rad(-90), 0, 0) * CFrame.Angles(0, 0, math.rad(35)), "Skin")
	k:SetAttribute("SkinPath", "ReplicatedStorage.Assets.Knives." .. c[1])
	local lp = P(m, "Light", Vector3.new(1, 1, 1), base * CFrame.new(0, 3.5, 0), "#FFFFFF"); lp.Transparency = 1
	light(lp, "PointLight", c[4], 12, 2.5)
	local logo = P(m, "Logo", Vector3.new(8, 2.6, 0.2), base * CFrame.new(0, 11.2, 0) * CFrame.Angles(math.rad(8), math.pi, 0), "#000000"); logo.Transparency = 1
	local lg = sgui(logo, Enum.NormalId.Front, 40); lg.Brightness = 2
	label(lg, c[5], UDim2.fromScale(0, 0), UDim2.fromScale(1, 0.72), c[4], Enum.Font.LuckiestGuy, 5, "#120A24")
	label(lg, "SKIN", UDim2.fromScale(0.3, 0.66), UDim2.fromScale(0.4, 0.34), "#FFFFFF", Enum.Font.FredokaOne, 3, "#120A24")
end
-- gift (warm accent) right foreground
local gift = F(A, "Gift")
local gb = O * CFrame.new(16, 0, -8) * CFrame.Angles(0, math.rad(-25), 0)
local gp = disc(gift, "Pad", 11, 0.12, gb * CFrame.new(0, 0.06, 0), "#3A2A00", Enum.Material.SmoothPlastic)
decal(gp, Enum.NormalId.Right, IMG.padring, "#FFC21A", 0)
local gfl = disc(gift, "Glow", 18, 0.05, gb * CFrame.new(0, 0.13, 0), "#000000"); gfl.Transparency = 1
decal(gfl, Enum.NormalId.Right, IMG.glow, "#FFB01A", 0.3)
local box = gb * CFrame.new(0, 3.6, 0) * CFrame.Angles(math.rad(8), math.rad(15), math.rad(-10))
P(gift, "Box", Vector3.new(5.6, 5.0, 5.6), box * CFrame.new(0, -0.4, 0), "#FF7A1A", Enum.Material.SmoothPlastic)
P(gift, "Lid", Vector3.new(6.3, 1.3, 6.3), box * CFrame.new(0, 2.6, 0), "#FF8F2A", Enum.Material.SmoothPlastic)
P(gift, "RibbonA", Vector3.new(1.1, 6.6, 6.5), box * CFrame.new(0, 0.3, 0), "#FFD23A", Enum.Material.SmoothPlastic)
P(gift, "RibbonB", Vector3.new(6.5, 6.6, 1.1), box * CFrame.new(0, 0.3, 0), "#FFD23A", Enum.Material.SmoothPlastic)
P(gift, "Bow1", Vector3.new(2.6, 1.4, 1.0), box * CFrame.new(-1.0, 3.8, 0) * CFrame.Angles(0, 0, math.rad(30)), "#FFE066", Enum.Material.SmoothPlastic)
P(gift, "Bow2", Vector3.new(2.6, 1.4, 1.0), box * CFrame.new(1.0, 3.8, 0) * CFrame.Angles(0, 0, math.rad(-30)), "#FFE066", Enum.Material.SmoothPlastic)
local gl = P(gift, "Light", Vector3.new(1, 1, 1), gb * CFrame.new(0, 3, 3), "#FFFFFF"); gl.Transparency = 1
light(gl, "PointLight", "#FFB01A", 14, 2)
local gs = P(gift, "Sign", Vector3.new(9, 2.2, 0.2), gb * CFrame.new(0, 9.4, 0) * CFrame.Angles(0, math.pi + math.rad(25), 0), "#000000"); gs.Transparency = 1
local gsg = sgui(gs, Enum.NormalId.Front, 40); gsg.Brightness = 2
label(gsg, "FREE SKIN", UDim2.fromScale(0, 0), UDim2.fromScale(1, 1), "#FFD23A", Enum.Font.LuckiestGuy, 5, "#3A1400")
-- fill lights in the hall
local fill = F(A, "Lights")
for _, p in { { -30, 10, -10, "#2F7CFF" }, { 30, 10, -10, "#7A3CFF" }, { 0, 12, -30, "#FF2E78" }, { -20, 6, 10, "#3AD5FF" }, { 20, 6, 10, "#3AD5FF" } } do
	local lp = P(fill, "Fill", Vector3.new(1, 1, 1), O * CFrame.new(p[1], p[2], p[3]), "#FFFFFF"); lp.Transparency = 1
	light(lp, "PointLight", p[4], 40, 1.2)
end
return #A:GetDescendants()
