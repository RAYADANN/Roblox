local WITH_LOD = false -- true: второй ряд LOD (лёгкая версия по умолчанию, чтобы Studio не падал)
local TITLES = {
	T1 = "Удар сердца", T2 = "Сердце внутри (оболочка)",
	X1 = "Кипение и капли", X2 = "Кислотные капли (Trail)",
	S1 = "Лепестковый поток (Beam)", S2 = "Вихрь сакуры (Trail)",
	J1 = "Звон: кольца у бубенцов", J2 = "Волна звона по клинку",
}
-- vfx-mythicC: скелет витрины Workspace.VFX_Showcase.MythicC_v1 (ножи — клоны ReplicatedStorage.Assets.KnifeSkins.*, ×3).
-- Чужие витрины не трогает. Всё Archivable=false не ставится на стенд (стенд как у FrostBoo_v1), эффекты — Archivable=false.
local SC = workspace.VFX_Showcase
local old = SC:FindFirstChild("MythicC_v1"); if old then old:Destroy() end
local show = Instance.new("Model"); show.Name = "MythicC_v1"
show:SetAttribute("TimeScale", 1)
local C0 = Vector3.new(83.5, 470, -140)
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
part("Backdrop", Vector3.new(64, 26, 1), CFrame.new(C0 + Vector3.new(0, -5, -4)), DARK, stage)
label(part("Title", Vector3.new(56, 1.4, 0.2), CFrame.new(C0 + Vector3.new(0, 5.6, -3.4)) * CFrame.Angles(0, math.pi, 0), DARK, stage),
	"Mythic C v1 — у каждого ножа своя механика: Teddy сердцебиение · Toxic кипение и капли · Sakura ветер · Jingle Bells звон")
local KS = game:GetService("ReplicatedStorage").Assets.KnifeSkins
local SRC = { T = KS.Fang.SweetTeddy, X = KS.Dragon.Toxic, S = KS.Dragon.Sakura, J = KS.Dragon.JingleBells }
local NAMES = { T = "SweetTeddy", X = "Toxic", S = "Sakura", J = "JingleBells" }
local slots = {}
local i = 0
for _, k in { "T", "X", "S", "J" } do
	for v = 1, 2 do
		table.insert(slots, { k .. v, -24.5 + i * 7, "C-" .. NAMES[k] .. "-" .. v .. "  " .. TITLES[k .. v] }); i += 1
	end
end
local d = Vector3.new(math.cos(math.rad(42)), math.sin(math.rad(42)), 0)
for _, lite in (WITH_LOD and { false, true } or { false }) do
	for _, s in slots do
		local m = Instance.new("Model"); m.Name = "Slot" .. s[1] .. (lite and "_LOD" or ""); m:SetAttribute("MCVariant", s[1]); if lite then m:SetAttribute("Lite", true) end
		local y = lite and -10 or 0.6
		local knife = SRC[s[1]:sub(1, 1)]:Clone(); knife.Name = "Knife"
		knife:ScaleTo(knife:GetScale() * 3)
		for _, p in knife:GetDescendants() do if p:IsA("BasePart") then p.Anchored = true; p.CanCollide = false; p.CanQuery = false end end
		local body = knife.Body
		local Y = Vector3.new(0, 0, 1); local X = Y:Cross(d)
		knife:PivotTo(CFrame.fromMatrix(C0 + Vector3.new(s[2], y, 0), X, Y, d) * body.CFrame:ToObjectSpace(knife:GetPivot()))
		knife.Parent = m
		label(part("Label", Vector3.new(6.6, 1.0, 0.2), CFrame.new(C0 + Vector3.new(s[2], y - 3.3, -3.4)) * CFrame.Angles(0, math.pi, 0), DARK, m),
			lite and ("C-" .. NAMES[s[1]:sub(1, 1)] .. "-" .. s[1]:sub(2) .. " · LOD") or s[3])
		m.Parent = show
	end
end
local mod = Instance.new("ModuleScript"); mod.Name = "MythicCFx"; mod.Source = MODULE_SRC; mod.Parent = show
local drv = Instance.new("ModuleScript"); drv.Name = "PreviewDriver"; drv.Source = DRIVER_SRC; drv.Parent = show
-- MCRun для Play не ставим: Studio падал, витрина крутится только по запросу (см. шапку).
show.Parent = SC
return "ok"
