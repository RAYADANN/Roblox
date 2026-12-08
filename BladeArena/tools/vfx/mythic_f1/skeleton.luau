-- vfx-f1: скелет витрины Workspace.VFX_Showcase.Mythic_F1_v1 (ножи — клоны ReplicatedStorage.Assets.KnifeSkins.* ×3, как у FrostBoo/Idle).
-- Первый слот — эталон: Dragon Frost Demon с эффектом F1 (тот же код FrostBooFx). Чужие витрины не трогает.
local SC = workspace.VFX_Showcase
local old = SC:FindFirstChild("Mythic_F1_v1"); if old then old:Destroy() end
local show = Instance.new("Model"); show.Name = "Mythic_F1_v1"
show:SetAttribute("TimeScale", 1)
local C0 = Vector3.new(85, 470, -20)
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
part("Backdrop", Vector3.new(84, 26, 1), CFrame.new(C0 + Vector3.new(0, -5, -4)), DARK, stage)
label(part("Title", Vector3.new(70, 1.4, 0.2), CFrame.new(C0 + Vector3.new(0, 5.6, -3.4)) * CFrame.Angles(0, math.pi, 0), DARK, stage),
	"Mythic F1 v1 — система Frost Demon F1 / Boo B2 (рецепт Sugar Rush 4n)  ·  слева эталон F1")
local KS = game:GetService("ReplicatedStorage").Assets.KnifeSkins
local SRC = { F = KS.Dragon.FrostDemon, O = KS.Kunai.Oni, V = KS.Kunai.Void, M = KS.Tactical.Mummy, H = KS.Hunter.Honeyhunter, G = KS.RoyalStiletto.Gargoyle }
local TITLES = {
	F1 = "ЭТАЛОН · Frost Demon F1", OA = "Oni A · Пепел Они", OB = "Oni B · Печати и лисий огонь",
	VA = "Void A · Туманность-воронка", VB = "Void B · Звёздная бездна", MA = "Mummy A · Песчаная буря", MB = "Mummy B · Проклятие гробницы",
	HA = "Honey A · Пыльца и мёд", HB = "Honey B · Медовое сияние", GA = "Gargoyle A · Тлеющий камень", GB = "Gargoyle B · Каменные стражи",
}
local ORDER = { "F1", "OA", "OB", "VA", "VB", "MA", "MB", "HA", "HB", "GA", "GB" }
local d = Vector3.new(math.cos(math.rad(42)), math.sin(math.rad(42)), 0)
for i, id in ORDER do
	local x = -35 + (i - 1) * 7
	local m = Instance.new("Model"); m.Name = "Slot" .. id; m:SetAttribute("MFVariant", id)
	local knife = SRC[id:sub(1, 1)]:Clone(); knife.Name = "Knife"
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
	local mod = Instance.new("ModuleScript"); mod.Name = "MythicF1Fx"; mod.Source = MODULE_SRC; mod.Parent = show
	local drv = Instance.new("ModuleScript"); drv.Name = "PreviewDriver"; drv.Source = DRIVER_SRC; drv.Parent = show
end
show.Parent = SC
return "ok"
