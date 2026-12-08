-- F (после превью): вывески по местам, подарок правее/ближе, ритм стен (чередование тона вставок + красная неон-линия)
local hub = game.ServerStorage.Lobby_v2.BladeHub
local O = CFrame.new(6000, 1500, 0)
local deco = hub.Decor
local function setSign(name, angDeg, y)
	local p = deco:FindFirstChild(name)
	local a = math.rad(angDeg)
	local d = Vector3.new(math.sin(a), 0, math.cos(a))
	p.CFrame = O * CFrame.lookAt(d * 56.2 + Vector3.new(0, y, 0), Vector3.new(0, y, 0))
end
setSign("LogoBack", 0, 23.8)      -- за спавном (вид назад)
setSign("BattlePass", -118, 23.8) -- спереди слева
setSign("FreeCases", 118, 23.8)   -- спереди справа
-- подарок: правее и ближе к камере, не перекрывает витрину VAMPIRE
local gift = hub.Gift
local cur = gift.Pad.Position
local target = (O * CFrame.new(19, 0.4, -2)).Position
local delta = target - cur
for _, d in gift:GetDescendants() do
	if d:IsA("BasePart") then d.CFrame = d.CFrame + delta end
end
-- ритм стен
for i = 0, 23 do
	local seg = hub.Hall:FindFirstChild("Wall_" .. i)
	if seg then
		if i % 2 == 1 then seg.Inset.Color = Color3.fromHex("#B9CCEB") end
		local tb = seg:FindFirstChild("TrimBeam")
		if tb and not seg:FindFirstChild("TrimNeon") then
			local n = Instance.new("Part")
			n.Name = "TrimNeon"; n.Anchored = true; n.CanCollide = false; n.CanQuery = false; n.CanTouch = false; n.CastShadow = false
			n.Material = Enum.Material.Neon; n.Color = Color3.fromHex("#E0283A")
			n.Size = Vector3.new(15.4, 0.22, 0.2)
			n.CFrame = tb.CFrame * CFrame.new(0, -0.8, -1.25)
			n.Parent = seg
		end
	end
end
return "fix ok"
