-- vfx-mythicB2: пересборка витрины Workspace.VFX_Showcase.MythicB_v2 (place не сохраняется — запускать после перезапуска Studio).
-- Ножи: ReplicatedStorage.Assets.KnifeSkins.Hunter.Honeyhunter и .RoyalStiletto.Gargoyle — клоны ×3. Чужие витрины не трогает.
-- Центр (170, 470, −80): справа от MythicC_v1 (x 46…121), место проверено пустым. Ряд y 470.6, шаг 7.
local SC = workspace.VFX_Showcase
if _G.MB2Driver then pcall(_G.MB2Driver.stop) end
local old = SC:FindFirstChild("MythicB_v2"); if old then old:Destroy() end
local show = Instance.new("Model"); show.Name = "MythicB_v2"
show:SetAttribute("TimeScale", 1)
local C0 = Vector3.new(170, 470, -80)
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
part("Backdrop", Vector3.new(34, 18, 1), CFrame.new(C0 + Vector3.new(0, -2, -4)), DARK, stage)
label(part("Title", Vector3.new(30, 1.2, 0.2), CFrame.new(C0 + Vector3.new(0, 5.2, -3.4)) * CFrame.Angles(0, math.pi, 0), DARK, stage),
	"Mythic B v2 — Honeyhunter: медовый налив · Gargoyle: оживание")
local KS = game:GetService("ReplicatedStorage").Assets.KnifeSkins
local SRC = { H = KS.Hunter.Honeyhunter, G = KS.RoyalStiletto.Gargoyle }
local NAMES = { H = "Honeyhunter", G = "Gargoyle" }
local TITLES = { H3 = "Медовый налив", H4 = "Соты-хранилище", G3 = "Пробуждение", G4 = "Живая горгулья" }
local ORDER = { "H3", "H4", "G3", "G4" }
local d = Vector3.new(math.cos(math.rad(42)), math.sin(math.rad(42)), 0)
for i, v in ORDER do
	local x = -10.5 + (i - 1) * 7
	local key = v:sub(1, 1)
	local nm = "B2-" .. NAMES[key] .. "-" .. (v:sub(2, 2) == "3" and "1" or "2")
	local m = Instance.new("Model"); m.Name = nm; m:SetAttribute("MB2Variant", v)
	local knife = SRC[key]:Clone(); knife.Name = "Knife"
	knife:ScaleTo(3)
	for _, a in knife:GetDescendants() do
		if a:IsA("Attachment") then a:Destroy() elseif a:IsA("BasePart") then a.Anchored = true; a.CanCollide = false; a.CanQuery = false end
	end
	local body = knife.Body
	local Y = Vector3.new(0, 0, 1); local X = Y:Cross(d)
	knife:PivotTo(CFrame.fromMatrix(C0 + Vector3.new(x, 0.6, 0), X, Y, d) * body.CFrame:ToObjectSpace(knife:GetPivot()))
	knife.Parent = m
	label(part("Label", Vector3.new(6.2, 1.1, 0.2), CFrame.new(C0 + Vector3.new(x, -3.0, -1.0)) * CFrame.Angles(0, math.pi, 0), DARK, m), nm .. "\n" .. TITLES[v])
	m.Parent = show
end
local mod = Instance.new("ModuleScript"); mod.Name = "MythicB2Fx"; mod.Source = MODULE_SRC; mod.Parent = show
local drv = Instance.new("ModuleScript"); drv.Name = "PreviewDriver"; drv.Source = DRIVER_SRC; drv.Parent = show
show.Parent = SC
_G.MB2Driver = require(drv:Clone()); _G.MB2Driver.start(show) -- Daniil смотрит в Edit: эффекты сразу включены
return "ok"
