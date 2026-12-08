-- vfx-mythicB: пересборка витрины Workspace.VFX_Showcase.MythicB_v1 (place не сохраняется — запускать после перезапуска Studio).
-- Источник ножей: ReplicatedStorage.Assets.KnifeSkins.{Hunter.Vampire, Hunter.Honeyhunter, Hunter.Antler, RoyalStiletto.Gargoyle,
-- Fang.SpiderQueen} — клоны ×3. Чужие витрины не трогает. Ряд y 470.6. Эффекты НЕ запускаются сами: включать на время снимков.
local SC = workspace.VFX_Showcase
local old = SC:FindFirstChild("MythicB_v1"); if old then old:Destroy() end
local show = Instance.new("Model"); show.Name = "MythicB_v1"
show:SetAttribute("TimeScale", 1)
local C0 = Vector3.new(0, 470, -80)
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
label(part("Title", Vector3.new(60, 1.4, 0.2), CFrame.new(C0 + Vector3.new(0, 5.6, -3.4)) * CFrame.Angles(0, math.pi, 0), DARK, stage),
	"Mythic B v1 — у каждого ножа своя механика: стая · восьмёрки пчёл · прорастание · сердцебиение лавы · нити паутины")
local KS = game:GetService("ReplicatedStorage").Assets.KnifeSkins
local SRC = { V = KS.Hunter.Vampire, H = KS.Hunter.Honeyhunter, A = KS.Hunter.Antler, G = KS.RoyalStiletto.Gargoyle, S = KS.Fang.SpiderQueen }
local NAMES = { V = "Vampire", H = "Honeyhunter", A = "Antler", G = "Gargoyle", S = "SpiderQueen" }
local TITLES = {
	V1 = "Стая", V2 = "Кровавый вихрь", H1 = "Большая восьмёрка", H2 = "Рой у сот", A1 = "Прорастание", A2 = "Дух леса",
	G1 = "Лавовое сердце", G2 = "Раскол", S1 = "Паутина", S2 = "Королева на нити",
}
local ORDER = { "V1", "V2", "H1", "H2", "A1", "A2", "G1", "G2", "S1", "S2" }
local d = Vector3.new(math.cos(math.rad(42)), math.sin(math.rad(42)), 0)
for _, lite in { false } do -- LOD-ряд выключен (лёгкий стенд после падения Studio); LOD = build(..., {lite=true}), см. отчёт
	for i, v in ORDER do
		local x = -29.25 + (i - 1) * 6.5
		local key = v:sub(1, 1)
		local nm = "B-" .. NAMES[key] .. "-" .. v:sub(2, 2)
		local m = Instance.new("Model"); m.Name = nm .. (lite and "_LOD" or ""); m:SetAttribute("MBVariant", v); if lite then m:SetAttribute("Lite", true) end
		local y = lite and -10 or 0.6
		local knife = SRC[key]:Clone(); knife.Name = "Knife"
		knife:ScaleTo(3)
		for _, a in knife:GetDescendants() do if a:IsA("Attachment") then a:Destroy() end end -- гизмо Grip/Tip мешают кадру
		local body = knife.Body
		local Y = Vector3.new(0, 0, 1); local X = Y:Cross(d)
		knife:PivotTo(CFrame.fromMatrix(C0 + Vector3.new(x, y, 0), X, Y, d) * body.CFrame:ToObjectSpace(knife:GetPivot()))
		knife.Parent = m
		label(part("Label", Vector3.new(6.2, 1.1, 0.2), CFrame.new(C0 + Vector3.new(x, y - 3.0, -1.0)) * CFrame.Angles(0, math.pi, 0), DARK, m),
			lite and (nm .. " · LOD") or (nm .. "\n" .. TITLES[v]))
		m.Parent = show
	end
	task.wait()
end
local mod = Instance.new("ModuleScript"); mod.Name = "MythicBFx"; mod.Source = MODULE_SRC; mod.Parent = show
local drv = Instance.new("ModuleScript"); drv.Name = "PreviewDriver"; drv.Source = DRIVER_SRC; drv.Parent = show
local run = Instance.new("Script"); run.Name = "MBRun"; run.RunContext = Enum.RunContext.Client
run.Source = "-- Play (только Studio): витрина MythicB_v1 крутится и в Play. В игре не используется.\nif not game:GetService('RunService'):IsStudio() then return end\nlocal show = script.Parent\nshow:WaitForChild('MythicBFx'); task.wait(2)\nrequire(show.PreviewDriver).start(show)\n"
run.Disabled = true -- включать вручную (лёгкий стенд)
run.Parent = show
show.Parent = SC
return "ok"
