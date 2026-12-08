-- vfx-mythicA: пересборка витрины Workspace.VFX_Showcase.MythicA_v1 (place не сохраняется — запускать после перезапуска Studio).
-- Ножи: клоны ReplicatedStorage.Assets.KnifeSkins.<Knife>.<Skin>, ScaleTo(3). Чужое не трогает. Эффекты (MythicAFx) создаются Archivable=false.
local SC = workspace.VFX_Showcase
local old = SC:FindFirstChild("MythicA_v1"); if old then old:Destroy() end
local show = Instance.new("Model"); show.Name = "MythicA_v1"
show:SetAttribute("TimeScale", 1)
local C0 = Vector3.new(-80, 470, -140)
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
label(part("Title", Vector3.new(50, 1.4, 0.2), CFrame.new(C0 + Vector3.new(0, 5.6, -3.4)) * CFrame.Angles(0, math.pi, 0), DARK, stage),
	"Mythic A — Oni · Void · Mummy · Christmas Tree  |  1–2 только частицы, 3 меш-оболочка (клон ножа, ForceField)  |  снизу LOD")
local KS = game:GetService("ReplicatedStorage").Assets.KnifeSkins
local SRC = { O = { "Kunai", "Oni" }, V = { "Kunai", "Void" }, M = { "Tactical", "Mummy" }, T = { "Tanto", "ChristmasTree" } }
local NAMES = { O = "Oni", V = "Void", M = "Mummy", T = "ChristmasTree" }
local slots = {}
local TITLES = { O1 = "Пламя Они", O2 = "Кровавая сакура", O3 = "меш: Аура Они", V1 = "Разлом пустоты", V2 = "Космос пустоты", V3 = "меш: Сосуд пустоты",
	M1 = "Проклятие фараона", M2 = "Бинты и песок", M3 = "меш: Саван", T1 = "Рождественская ночь", T2 = "Подарки", T3 = "меш: Снежный шар" }
local x = -38.5
for _, k in { "O", "V", "M", "T" } do
	for i = 1, 3 do
		local v = k .. i
		table.insert(slots, { v, x, "A-" .. NAMES[k] .. "-" .. i .. (TITLES[v] and (" · " .. TITLES[v]) or "") })
		x += 7
	end
end
local d = Vector3.new(math.cos(math.rad(42)), math.sin(math.rad(42)), 0)
for _, lite in { false, true } do
	for _, s in slots do
		local m = Instance.new("Model"); m.Name = "Slot" .. s[1] .. (lite and "_LOD" or ""); m:SetAttribute("MAVariant", s[1]); if lite then m:SetAttribute("Lite", true) end
		local y = lite and -10 or 0.6
		local src = SRC[s[1]:sub(1, 1)]
		local knife = KS[src[1]][src[2]]:Clone(); knife.Name = "Knife"
		knife:ScaleTo(3)
		for _, p in knife:GetDescendants() do if p:IsA("BasePart") then p.Anchored = true; p.CanCollide = false end end
		local body = knife.Body
		local Y = Vector3.new(0, 0, 1); local X = Y:Cross(d)
		knife:PivotTo(CFrame.fromMatrix(C0 + Vector3.new(s[2], y, 0), X, Y, d) * body.CFrame:ToObjectSpace(knife:GetPivot()))
		knife.Parent = m
		label(part("Label", Vector3.new(6.6, 0.9, 0.2), CFrame.new(C0 + Vector3.new(s[2], y - 3.3, -3.4)) * CFrame.Angles(0, math.pi, 0), DARK, m),
			lite and (s[3]:match("^A%-[%w]+%-%d") .. " · LOD") or s[3])
		m.Parent = show
	end
end
