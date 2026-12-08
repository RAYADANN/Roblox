-- build Workspace.VFX_Showcase.SugarRush_Mesh (vfx-sugarmesh). Витрина: v7 | A | B | C (сверху полный эффект), снизу LOD A/B/C.
local SC = workspace.VFX_Showcase
local old = SC:FindFirstChild("SugarRush_Mesh"); if old then old:Destroy() end -- только своя витрина
local show = Instance.new("Model"); show.Name = "SugarRush_Mesh"
show:SetAttribute("TimeScale", 1)
local C0 = Vector3.new(0, 420, -140)
local function part(name, size, cf, col, mat, parent)
	local p = Instance.new("Part"); p.Name = name; p.Size = size; p.CFrame = cf; p.Color = col; p.Material = mat or Enum.Material.SmoothPlastic
	p.Anchored = true; p.CanCollide = false; p.CanQuery = false; p.CastShadow = false; p.Parent = parent; return p
end
local function label(p, text, sz)
	local g = Instance.new("SurfaceGui"); g.Face = Enum.NormalId.Front; g.CanvasSize = Vector2.new(p.Size.X * 50, p.Size.Y * 50); g.LightInfluence = 0; g.Parent = p
	local l = Instance.new("TextLabel"); l.Size = UDim2.fromScale(1, 1); l.BackgroundTransparency = 1; l.TextColor3 = Color3.fromRGB(255, 236, 250)
	l.Font = Enum.Font.GothamBold; l.TextScaled = true; l.Text = text; l.TextStrokeTransparency = 0.4; l.Parent = g
end
local stage = Instance.new("Model"); stage.Name = "Stage"; stage.Parent = show
part("Backdrop", Vector3.new(34, 14, 1), CFrame.new(C0 + Vector3.new(0, 0, -4)), Color3.fromRGB(18, 16, 34), nil, stage)
part("BackdropLight", Vector3.new(34, 6, 1), CFrame.new(C0 + Vector3.new(0, -10, -4)), Color3.fromRGB(205, 215, 230), nil, stage)
local t = part("Title", Vector3.new(26, 1.4, 0.2), CFrame.new(C0 + Vector3.new(0, 5.6, -3.4)) * CFrame.Angles(0, math.pi, 0), Color3.fromRGB(18, 16, 34), nil, stage)
label(t, "Dragon «Sugar Rush» — mesh-VFX: v7 (сейчас) · A лента · B вихрь · C вата+радуга  |  снизу LOD (чужие ножи)")
local src = SC.KnifeFx_v7.Slot10_SugarRush.SugarRush_Full
local K = require(game:GetService("ReplicatedStorage").shared.vfx.KnifeFxV5:Clone())
local slots = {
	{ "Slot0_v7", "v7", -10.5, "v7 — сейчас (частицы)" },
	{ "SlotA", "A", -3.5, "A · Карамельная лента" },
	{ "SlotB", "B", 3.5, "B · Карамельный вихрь" },
	{ "SlotC", "C", 10.5, "C · Сахарная вата + радуга" },
	{ "SlotA_LOD", "A", -3.5, "A · LOD", true },
	{ "SlotB_LOD", "B", 3.5, "B · LOD", true },
	{ "SlotC_LOD", "C", 10.5, "C · LOD", true },
}
local ang = math.rad(42)
local d = Vector3.new(math.cos(ang), math.sin(ang), 0)
for _, s in slots do
	local m = Instance.new("Model"); m.Name = s[1]; m:SetAttribute("SRMVariant", s[2]); if s[5] then m:SetAttribute("Lite", true) end
	local y = s[5] and -10 or 0.6
	local knife = src:Clone(); knife.Name = "Knife"
	K.clear(knife)
	local body = knife.Body
	local pos = C0 + Vector3.new(s[3], y, 0)
	local Z = d; local Y = Vector3.new(0, 0, 1); local X = Y:Cross(Z)
	local target = CFrame.fromMatrix(pos, X, Y, Z)
	knife:PivotTo(target * body.CFrame:ToObjectSpace(knife:GetPivot()))
	knife.Parent = m
	local lp = part("Label", Vector3.new(6.4, 0.9, 0.2), CFrame.new(C0 + Vector3.new(s[3], y - 3.3, -3.4)) * CFrame.Angles(0, math.pi, 0), Color3.fromRGB(18, 16, 34), nil, m)
	if s[5] then lp.Color = Color3.fromRGB(205, 215, 230) end
	label(lp, s[4])
	m.Parent = show
end
-- модуль и драйвер
local ms = Instance.new("ModuleScript"); ms.Name = "SugarRushMesh"; ms.Source = SRC_MODULE; ms.Parent = show
local IS = game:GetService("InsertService")
local cm = IS:LoadAsset(96035509841830); local cp = cm:FindFirstChildWhichIsA("MeshPart", true)
cp.Name = "CloudTemplate"; cp.Anchored = true; cp.CanCollide = false; cp.CanQuery = false; cp.CanTouch = false; cp.Transparency = 1; cp.CFrame = CFrame.new(C0 - Vector3.new(0, 40, 0)); cp.Parent = ms
cm:Destroy()
local pd = Instance.new("ModuleScript"); pd.Name = "PreviewDriver"; pd.Source = SRC_DRIVER; pd.Parent = show
local run = Instance.new("Script"); run.Name = "SRMRun"; run.RunContext = Enum.RunContext.Client
run.Source = "-- Play (только Studio): витрина SugarRush_Mesh крутится и в Play. В игре не используется.\nif not game:GetService('RunService'):IsStudio() then return end\nlocal show = script.Parent\nshow:WaitForChild('SugarRushMesh'); task.wait(2)\nrequire(show.PreviewDriver).start(show)\n"
run.Parent = show
show.Parent = SC
return "ok " .. #show:GetDescendants()
