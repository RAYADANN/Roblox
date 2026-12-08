-- vfx-own: скелет витрины Workspace.VFX_Showcase.Mythic_Own_v1 (ножи — клоны ReplicatedStorage.Assets.KnifeSkins.* ×3).
-- Первые два слота — эталоны Daniil: Vampire V2 «Кровавый вихрь» (MythicBFx) и Toxic X2 «Кислотные капли» (MythicCFx);
-- их модули копируются со стендов MythicB_v1 / MythicC_v1. Чужие витрины не трогает.
local SC = workspace.VFX_Showcase
local old = SC:FindFirstChild("Mythic_Own_v1"); if old then old:Destroy() end
local show = Instance.new("Model"); show.Name = "Mythic_Own_v1"
show:SetAttribute("TimeScale", 1)
local C0 = Vector3.new(170, 470, 40)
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
part("Backdrop", Vector3.new(100, 26, 1), CFrame.new(C0 + Vector3.new(0, -5, -4)), DARK, stage)
label(part("Title", Vector3.new(76, 1.4, 0.2), CFrame.new(C0 + Vector3.new(0, 5.6, -3.4)) * CFrame.Angles(0, math.pi, 0), DARK, stage),
	"Mythic Own v1 — эффект вырастает из детали ножа (деталь ожила)  ·  слева эталоны Vampire V2 и Toxic X2")
local KS = game:GetService("ReplicatedStorage").Assets.KnifeSkins
local SRC = { O = KS.Kunai.Oni, V = KS.Kunai.Void, M = KS.Tactical.Mummy, H = KS.Hunter.Honeyhunter, G = KS.RoyalStiletto.Gargoyle,
	RV = KS.Hunter.Vampire, RX = KS.Dragon.Toxic }
local TITLES = {
	RV = "ЭТАЛОН · Vampire V2 «Кровавый вихрь»", RX = "ЭТАЛОН · Toxic X2 «Кислотные капли»",
	O1 = "Oni 1 · Горящая жила", O2 = "Oni 2 · Глаза Они",
	V1 = "Void 1 · Осколки кристалла", V2 = "Void 2 · Искрящие жилы",
	M1 = "Mummy 1 · Проклятый туман", M2 = "Mummy 2 · Дыхание проклятия",
	H1 = "Honey 1 · Сочащиеся соты", H2 = "Honey 2 · Пчёлы из сот",
	G1 = "Gargoyle 1 · Лава в трещинах", G2 = "Gargoyle 2 · Крошащийся камень",
}
local ORDER = { "RV", "RX", "O1", "O2", "V1", "V2", "M1", "M2", "H1", "H2", "G1", "G2" }
local REF = { RV = { "MythicBFx", "V2", "MythicB_v1" }, RX = { "MythicCFx", "X2", "MythicC_v1" } }
for _, r in REF do
	local src = SC:FindFirstChild(r[3]) and SC[r[3]]:FindFirstChild(r[1])
	if src and not show:FindFirstChild(r[1]) then src:Clone().Parent = show end
end
local d = Vector3.new(math.cos(math.rad(42)), math.sin(math.rad(42)), 0)
for i, id in ORDER do
	local x = -38.5 + (i - 1) * 7
	local m = Instance.new("Model"); m.Name = "Slot" .. id
	if REF[id] then m:SetAttribute("RefMod", REF[id][1]); m:SetAttribute("RefVar", REF[id][2]) else m:SetAttribute("MOVariant", id) end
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
	local mod = Instance.new("ModuleScript"); mod.Name = "MythicOwnFx"; mod.Source = MODULE_SRC; mod.Parent = show
	local drv = Instance.new("ModuleScript"); drv.Name = "PreviewDriver"; drv.Source = DRIVER_SRC; drv.Parent = show
end
show.Parent = SC
return "ok"
