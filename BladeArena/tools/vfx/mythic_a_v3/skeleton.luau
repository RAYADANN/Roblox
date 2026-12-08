local WITH_LOD = false -- true: ряд LOD (лёгкая версия) под основным
local TITLES = {
	O1 = "Ярость Они (языки пламени)", O2 = "Круг печатей",
	V1 = "Чёрная дыра", V2 = "Коллапс (вдох-выдох)",
	M1 = "Бинты на ветру", M2 = "Пеленание",
	T1 = "Бегущая гирлянда", T2 = "Зажжение ёлки",
}
-- vfx-mythicA3: скелет витрины Workspace.VFX_Showcase.MythicA_v3 (ножи — клоны ReplicatedStorage.Assets.KnifeSkins.*, ×3). Чужие витрины не трогает.
local SC = workspace.VFX_Showcase
local old = SC:FindFirstChild("MythicA_v3"); if old then old:Destroy() end
local show = Instance.new("Model"); show.Name = "MythicA_v3"
show:SetAttribute("TimeScale", 1)
local C0 = Vector3.new(0, 470, -140)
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
part("Backdrop", Vector3.new(66, 26, 1), CFrame.new(C0 + Vector3.new(0, -5, -4)), DARK, stage)
label(part("Title", Vector3.new(58, 1.4, 0.2), CFrame.new(C0 + Vector3.new(0, 5.6, -3.4)) * CFrame.Angles(0, math.pi, 0), DARK, stage),
	"Mythic A v3 — Oni: маска оживает · Void: всё затягивается в ядро · Mummy: бинты · Christmas Tree: огни ёлки")
local KS = game:GetService("ReplicatedStorage").Assets.KnifeSkins
local SRC = { O = KS.Kunai.Oni, V = KS.Kunai.Void, M = KS.Tactical.Mummy, T = KS.Tanto.ChristmasTree }
local NAMES = { O = "Oni", V = "Void", M = "Mummy", T = "ChristmasTree" }
local slots = {}
local i = 0
for _, k in { "O", "V", "M", "T" } do
	for v = 1, 2 do table.insert(slots, { k .. v, -24.5 + i * 7, "A3-" .. NAMES[k] .. "-" .. v .. "  " .. TITLES[k .. v] }); i += 1 end
end
local d = Vector3.new(math.cos(math.rad(42)), math.sin(math.rad(42)), 0)
for _, lite in (WITH_LOD and { false, true } or { false }) do
	for _, s in slots do
		local m = Instance.new("Model"); m.Name = "Slot" .. s[1] .. (lite and "_LOD" or ""); m:SetAttribute("MA3Variant", s[1]); if lite then m:SetAttribute("Lite", true) end
		local y = lite and -10 or 0.6
		local knife = SRC[s[1]:sub(1, 1)]:Clone(); knife.Name = "Knife"
		knife:ScaleTo(knife:GetScale() * 3)
		for _, p in knife:GetDescendants() do if p:IsA("BasePart") then p.Anchored = true; p.CanCollide = false; p.CanQuery = false end; if p:IsA("Attachment") then p.Visible = false end end
		local body = knife.Body
		local Y = Vector3.new(0, 0, 1); local X = Y:Cross(d)
		knife:PivotTo(CFrame.fromMatrix(C0 + Vector3.new(s[2], y, 0), X, Y, d) * body.CFrame:ToObjectSpace(knife:GetPivot()))
		knife.Parent = m
		label(part("Label", Vector3.new(6.6, 1.0, 0.2), CFrame.new(C0 + Vector3.new(s[2], y - 3.3, -3.4)) * CFrame.Angles(0, math.pi, 0), DARK, m),
			lite and ("A3-" .. NAMES[s[1]:sub(1, 1)] .. "-" .. s[1]:sub(2) .. " · LOD") or s[3])
		m.Parent = show
	end
end
local mod = Instance.new("ModuleScript"); mod.Name = "MythicA3Fx"; mod.Source = MODULE_SRC; mod.Parent = show
local drv = Instance.new("ModuleScript"); drv.Name = "PreviewDriver"; drv.Source = DRIVER_SRC; drv.Parent = show
show.Parent = SC
return "ok"
