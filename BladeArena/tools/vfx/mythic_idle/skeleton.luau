local TITLES = {
	O3 = "Дыхание Они", O4 = "Тлеющая маска",
	V5 = "Звёздный сток", V6 = "Спираль распада",
	M3 = "Ветхие бинты", M4 = "Нити и души",
	H5 = "Медовые подтёки", H6 = "Сочащиеся соты",
	G5 = "Тлеющие трещины", G6 = "Лава в жилах",
}
-- vfx-idle: скелет витрины Workspace.VFX_Showcase.Mythic_Idle_v1 (ножи — клоны ReplicatedStorage.Assets.KnifeSkins.*, ×3). Чужие витрины не трогает.
local SC = workspace.VFX_Showcase
local old = SC:FindFirstChild("Mythic_Idle_v1"); if old then old:Destroy() end
local show = Instance.new("Model"); show.Name = "Mythic_Idle_v1"
show:SetAttribute("TimeScale", 1)
local C0 = Vector3.new(85, 470, -80)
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
part("Backdrop", Vector3.new(74, 26, 1), CFrame.new(C0 + Vector3.new(0, -5, -4)), DARK, stage)
label(part("Title", Vector3.new(66, 1.4, 0.2), CFrame.new(C0 + Vector3.new(0, 5.6, -3.4)) * CFrame.Angles(0, math.pi, 0), DARK, stage),
	"Mythic Idle v1 — «живое состояние» ножа: непрерывно, без цикла · Oni · Void · Mummy · Honeyhunter · Gargoyle")
local KS = game:GetService("ReplicatedStorage").Assets.KnifeSkins
local SRC = { O = KS.Kunai.Oni, V = KS.Kunai.Void, M = KS.Tactical.Mummy, H = KS.Hunter.Honeyhunter, G = KS.RoyalStiletto.Gargoyle }
local NAMES = { O = "Oni", V = "Void", M = "Mummy", H = "Honeyhunter", G = "Gargoyle" }
local ORDER = { { "O", 3 }, { "V", 5 }, { "M", 3 }, { "H", 5 }, { "G", 5 } }
local slots = {}
local i = 0
for _, kv in ORDER do
	for v = kv[2], kv[2] + 1 do
		local id = kv[1] .. v
		table.insert(slots, { id, -31.5 + i * 7, "I-" .. NAMES[kv[1]] .. "-" .. (v - kv[2] + 1) .. "  " .. TITLES[id] }); i += 1
	end
end
local d = Vector3.new(math.cos(math.rad(42)), math.sin(math.rad(42)), 0)
for _, s in slots do
	local m = Instance.new("Model"); m.Name = "Slot" .. s[1]; m:SetAttribute("MIVariant", s[1])
	local knife = SRC[s[1]:sub(1, 1)]:Clone(); knife.Name = "Knife"
	knife:ScaleTo(knife:GetScale() * 3)
	for _, p in knife:GetDescendants() do if p:IsA("BasePart") then p.Anchored = true; p.CanCollide = false; p.CanQuery = false end; if p:IsA("Attachment") then p:Destroy() end end -- копия стенда: без зелёных гизмо Attachment
	local body = knife.Body
	local Y = Vector3.new(0, 0, 1); local X = Y:Cross(d)
	knife:PivotTo(CFrame.fromMatrix(C0 + Vector3.new(s[2], 0.6, 0), X, Y, d) * body.CFrame:ToObjectSpace(knife:GetPivot()))
	knife.Parent = m
	label(part("Label", Vector3.new(6.6, 1.0, 0.2), CFrame.new(C0 + Vector3.new(s[2], -2.7, -3.4)) * CFrame.Angles(0, math.pi, 0), DARK, m), s[3])
	m.Parent = show
end
if MODULE_SRC then
	local mod = Instance.new("ModuleScript"); mod.Name = "MythicIdleFx"; mod.Source = MODULE_SRC; mod.Parent = show
	local drv = Instance.new("ModuleScript"); drv.Name = "PreviewDriver"; drv.Source = DRIVER_SRC; drv.Parent = show
end
show.Parent = SC
return "ok"
