-- vfx-frostboo: пересборка витрины Workspace.VFX_Showcase.FrostBoo_v1 (место не сохраняется — запускать после перезапуска Studio).
-- Источник ножей: KnifeFx_v7.Slot09_FrostDemon.FrostDemon_Full и Slot11_Boo.Boo_Full (клоны, эффекты v7 сняты). Чужое не трогает.
local SC = workspace.VFX_Showcase
local old = SC:FindFirstChild("FrostBoo_v1"); if old then old:Destroy() end
local show = Instance.new("Model"); show.Name = "FrostBoo_v1"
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
part("Backdrop", Vector3.new(64, 26, 1), CFrame.new(C0 + Vector3.new(3.5, -5, -4)), DARK, stage)
label(part("Title", Vector3.new(40, 1.4, 0.2), CFrame.new(C0 + Vector3.new(3.5, 5.6, -3.4)) * CFrame.Angles(0, math.pi, 0), DARK, stage),
	"Frost Demon · Boo — VFX v1 по подходу Sugar Rush 4n  |  1–2 только частицы, 3–4 меш (клон меша ножа)  |  снизу LOD")
local K = require(game:GetService("ReplicatedStorage").shared.vfx.KnifeFxV5:Clone())
local slots = {
	{ "F1", -21, "F1 · Иней и холодный пар" }, { "F2", -14, "F2 · Демоническая стужа" },
	{ "F3", -7, "F3 · меш: Ледяная корка" }, { "F4", 0, "F4 · меш: Живые трещины" },
	{ "B1", 7, "B1 · Призрачная дымка" }, { "B2", 14, "B2 · Хэллоуин-ночь" },
	{ "B3", 21, "B3 · меш: Эктоплазма" }, { "B4", 28, "B4 · меш: Души в струях" },
}
local d = Vector3.new(math.cos(math.rad(42)), math.sin(math.rad(42)), 0)
for _, lite in { false, true } do
	for _, s in slots do
		local m = Instance.new("Model"); m.Name = "Slot" .. s[1] .. (lite and "_LOD" or ""); m:SetAttribute("FBVariant", s[1]); if lite then m:SetAttribute("Lite", true) end
		local y = lite and -10 or 0.6
		local src = s[1]:sub(1, 1) == "F" and SC.KnifeFx_v7.Slot09_FrostDemon.FrostDemon_Full or SC.KnifeFx_v7.Slot11_Boo.Boo_Full
		local knife = src:Clone(); knife.Name = "Knife"
		K.clear(knife)
		for _, a in knife:GetDescendants() do if a:IsA("Attachment") and a.Name:sub(1, 4) == "FxV7" then a:Destroy() end end
		local fx = knife.Body:FindFirstChild("FxV5"); if fx then fx:Destroy() end
		local body = knife.Body
		local Y = Vector3.new(0, 0, 1); local X = Y:Cross(d)
		knife:PivotTo(CFrame.fromMatrix(C0 + Vector3.new(s[2], y, 0), X, Y, d) * body.CFrame:ToObjectSpace(knife:GetPivot()))
		knife.Parent = m
		label(part("Label", Vector3.new(6.4, 0.9, 0.2), CFrame.new(C0 + Vector3.new(s[2], y - 3.3, -3.4)) * CFrame.Angles(0, math.pi, 0), DARK, m),
			lite and (s[1] .. " · LOD") or s[3])
		m.Parent = show
	end
end
local mod = Instance.new("ModuleScript"); mod.Name = "FrostBooFx"; mod.Source = MODULE_SRC; mod.Parent = show
local drv = Instance.new("ModuleScript"); drv.Name = "PreviewDriver"; drv.Source = DRIVER_SRC; drv.Parent = show
local run = Instance.new("Script"); run.Name = "FBRun"; run.RunContext = Enum.RunContext.Client
run.Source = "-- Play (только Studio): витрина FrostBoo_v1 крутится и в Play. В игре не используется.\nif not game:GetService('RunService'):IsStudio() then return end\nlocal show = script.Parent\nshow:WaitForChild('FrostBooFx'); task.wait(2)\nrequire(show.PreviewDriver).start(show)\n"
run.Parent = show
show.Parent = SC
return "ok"
