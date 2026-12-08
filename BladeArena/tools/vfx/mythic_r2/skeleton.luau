-- vfx-mythicR2: скелет витрины Workspace.VFX_Showcase.Mythic_R_v2 (ножи — клоны ReplicatedStorage.Assets.KnifeSkins.* ×3), центр (0, 470, 100).
-- Первые два слота — одобренные эталоны для сравнения: Toxic X2 (MythicCFx) и Vampire V2 (MythicBFx); модули копируются со стенда
-- Mythic_Sig_v1 (или MythicC_v1 / MythicB_v1). Чужие витрины (в т. ч. Mythic_R_v1) не трогает.
local SC = workspace.VFX_Showcase
local old = SC:FindFirstChild("Mythic_R_v2"); if old then old:Destroy() end
local show = Instance.new("Model"); show.Name = "Mythic_R_v2"
show:SetAttribute("TimeScale", 1)
local C0 = Vector3.new(0, 470, 100)
local function part(name, size, cf, col, parent)
	local p = Instance.new("Part"); p.Name = name; p.Size = size; p.CFrame = cf; p.Color = col; p.Material = Enum.Material.SmoothPlastic
	p.Anchored = true; p.CanCollide = false; p.CanQuery = false; p.CastShadow = false; p.Parent = parent; return p
end
local function label(p, text)
	local g = Instance.new("SurfaceGui"); g.Face = Enum.NormalId.Front; g.CanvasSize = Vector2.new(p.Size.X * 50, p.Size.Y * 50); g.LightInfluence = 0; g.Parent = p
	local l = Instance.new("TextLabel"); l.Size = UDim2.fromScale(1, 1); l.BackgroundTransparency = 1; l.TextColor3 = Color3.fromRGB(236, 240, 255)
	l.Font = Enum.Font.GothamBold; l.TextScaled = true; l.Text = text; l.TextStrokeTransparency = 0.4; l.Parent = g
end
local stage = Instance.new("Model"); stage.Name = "Stage"; stage.Parent = show
local DARK = Color3.fromRGB(18, 16, 34)
part("Backdrop", Vector3.new(92, 26, 1), CFrame.new(C0 + Vector3.new(0, -5, -4)), DARK, stage)
label(part("Title", Vector3.new(80, 1.4, 0.2), CFrame.new(C0 + Vector3.new(0, 5.6, -3.4)) * CFrame.Angles(0, math.pi, 0), DARK, stage),
	"Mythic R v2 — механика R v1 + слои деталей  ·  слева эталоны Toxic X2 и Vampire V2")
local KS = game:GetService("ReplicatedStorage").Assets.KnifeSkins
local SRC = { O = KS.Kunai.Oni, V = KS.Kunai.Void, M = KS.Tactical.Mummy, H = KS.Hunter.Honeyhunter, G = KS.RoyalStiletto.Gargoyle,
	RV = KS.Hunter.Vampire, RX = KS.Dragon.Toxic }
local TITLES = {
	RX = "ЭТАЛОН · Toxic X2", RV = "ЭТАЛОН · Vampire V2",
	O1 = "Oni 1 · Взгляд Они v2", O2 = "Oni 2 · Ярость Они v2",
	V1 = "Void 1 · Кеплеров диск v2", V2 = "Void 2 · Горизонт событий v2",
	M1 = "Mummy 1 · Проклятые бинты v2", M2 = "Mummy 2 · Ветер пустыни v2",
	H1 = "Honey 1 · Стража улья v2", H2 = "Honey 2 · Живой улей v2",
	G1 = "Gargoyle 1 · Сердце статуи v2", G2 = "Gargoyle 2 · Пробуждение v2",
}
local ORDER = { "RX", "RV", "O1", "O2", "V1", "V2", "M1", "M2", "H1", "H2", "G1", "G2" }
local REF = { RV = { "MythicBFx", "V2", { "Mythic_Sig_v1", "MythicB_v1" } }, RX = { "MythicCFx", "X2", { "Mythic_Sig_v1", "MythicC_v1" } } }
for _, r in REF do
	for _, standName in r[3] do
		local src = SC:FindFirstChild(standName) and SC[standName]:FindFirstChild(r[1])
		if src and not show:FindFirstChild(r[1]) then src:Clone().Parent = show end
	end
end
local d = Vector3.new(math.cos(math.rad(42)), math.sin(math.rad(42)), 0)
for i, id in ORDER do
	local x = -38.5 + (i - 1) * 7
	local m = Instance.new("Model"); m.Name = "Slot" .. id
	if REF[id] then m:SetAttribute("RefMod", REF[id][1]); m:SetAttribute("RefVar", REF[id][2]) else m:SetAttribute("MR2Variant", id) end
	local knife = SRC[REF[id] and id or id:sub(1, 1)]:Clone(); knife.Name = "Knife"
	knife:ScaleTo(knife:GetScale() * 3)
	for _, p in knife:GetDescendants() do if p:IsA("BasePart") then p.Anchored = true; p.CanCollide = false; p.CanQuery = false end; if p:IsA("Attachment") then p:Destroy() end end
	local body = knife.Body
	local Y = Vector3.new(0, 0, 1); local X = Y:Cross(d)
	knife:PivotTo(CFrame.fromMatrix(C0 + Vector3.new(x, 0.6, 0), X, Y, d) * body.CFrame:ToObjectSpace(knife:GetPivot()))
	knife.Parent = m
	label(part("Label", Vector3.new(6.6, 1.0, 0.2), CFrame.new(C0 + Vector3.new(x, -2.7, -3.4)) * CFrame.Angles(0, math.pi, 0), DARK, m), TITLES[id] or id)
	m.Parent = show
end
if MODULE_SRC then
	local mod = Instance.new("ModuleScript"); mod.Name = "MythicR2Fx"; mod.Source = MODULE_SRC; mod.Parent = show
	local drv = Instance.new("ModuleScript"); drv.Name = "PreviewDriver"; drv.Source = DRIVER_SRC; drv.Parent = show
end
show.Parent = SC
return "ok"
