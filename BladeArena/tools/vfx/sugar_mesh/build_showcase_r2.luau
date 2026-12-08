-- vfx-sugarmesh r2: скелет витрины Workspace.VFX_Showcase.SugarRush_Mesh (если её нет). Только свои объекты.
-- После запуска: создать ModuleScript SugarRushMesh (SugarRushMesh.luau) и PreviewDriver (PreviewDriver.luau),
-- перенести детей show.Templates в show.SugarRushMesh, затем require(show.PreviewDriver:Clone()).start(show).
local SC = workspace.VFX_Showcase
assert(not SC:FindFirstChild("SugarRush_Mesh"), "exists")
local show = Instance.new("Model"); show.Name = "SugarRush_Mesh"
show:SetAttribute("TimeScale", 1)
local C0 = Vector3.new(0, 420, -140)
local function part(name, size, cf, col, parent)
	local p = Instance.new("Part"); p.Name = name; p.Size = size; p.CFrame = cf; p.Color = col; p.Material = Enum.Material.SmoothPlastic
	p.Anchored = true; p.CanCollide = false; p.CanQuery = false; p.CastShadow = false; p.Parent = parent; return p
end
local function label(p, text)
	local g = Instance.new("SurfaceGui"); g.Face = Enum.NormalId.Front; g.CanvasSize = Vector2.new(p.Size.X * 50, p.Size.Y * 50); g.LightInfluence = 0; g.Parent = p
	local l = Instance.new("TextLabel"); l.Size = UDim2.fromScale(1, 1); l.BackgroundTransparency = 1; l.TextColor3 = Color3.fromRGB(255, 236, 250)
	l.Font = Enum.Font.GothamBold; l.TextScaled = true; l.Text = text; l.TextStrokeTransparency = 0.4; l.Parent = g
end
local stage = Instance.new("Model"); stage.Name = "Stage"; stage.Parent = show
local DARK = Color3.fromRGB(18, 16, 34)
part("Backdrop", Vector3.new(34, 14, 1), CFrame.new(C0 + Vector3.new(0, 0, -4)), DARK, stage)
part("BackdropLight", Vector3.new(34, 6, 1), CFrame.new(C0 + Vector3.new(0, -10, -4)), Color3.fromRGB(205, 215, 230), stage)
part("Backdrop2", Vector3.new(22, 14, 1), CFrame.new(C0 + Vector3.new(28, 0, -4)), DARK, stage)
part("Backdrop3", Vector3.new(50, 14, 1), CFrame.new(C0 + Vector3.new(63, 0, -4)), DARK, stage)
part("BackdropLight3", Vector3.new(50, 6, 1), CFrame.new(C0 + Vector3.new(63, -10, -4)), Color3.fromRGB(205, 215, 230), stage)
label(part("Title", Vector3.new(26, 1.4, 0.2), CFrame.new(C0 + Vector3.new(0, 5.6, -3.4)) * CFrame.Angles(0, math.pi, 0), DARK, stage),
	"Dragon «Sugar Rush» — mesh-VFX: v7 (сейчас) · A лента · B вихрь · C вата+радуга  |  снизу LOD (чужие ножи)")
label(part("Title2", Vector3.new(40, 1.4, 0.2), CFrame.new(C0 + Vector3.new(61, 5.6, -3.4)) * CFrame.Angles(0, math.pi, 0), DARK, stage),
	"Раунд 2: 4h совмещение · новые формы мешей 4i–4m · 4n только частицы (реф Daniil)  |  снизу LOD")
local src = SC.KnifeFx_v7.Slot10_SugarRush.SugarRush_Full
local K = require(game:GetService("ReplicatedStorage").shared.vfx.KnifeFxV5:Clone())
local slots = {
	{ "Slot0_v7", "v7", -10.5, "v7 — сейчас (частицы)" },
	{ "SlotA", "A", -3.5, "A · Карамельная лента" }, { "SlotB", "B", 3.5, "B · Карамельный вихрь" },
	{ "SlotC", "C", 10.5, "4 · Сахарная вата + радуга ★" },
	{ "SlotA_LOD", "A", -3.5, "A · LOD", true }, { "SlotB_LOD", "B", 3.5, "B · LOD", true }, { "SlotC_LOD", "C", 10.5, "4 · LOD", true },
	{ "Slot4e", "4e", 19, "4e · Блёстки в вате" }, { "Slot4f", "4f", 26, "4f · Бегунок внутри" }, { "Slot4g", "4g", 33, "4g · Звёзды в материале" },
	{ "Slot4h", "4h", 40, "4h · Совмещение" }, { "Slot4i", "4i", 47, "4i · Карамельный кокон" }, { "Slot4j", "4j", 54, "4j · Мармеладная капля" },
	{ "Slot4k", "4k", 61, "4k · Леденцовые трубки" }, { "Slot4l", "4l", 68, "4l · Рафинад" }, { "Slot4m", "4m", 75, "4m · Радужная волна" },
	{ "Slot4n", "4n", 82, "4n · Только частицы (реф)" },
}
for _, v in { { "4h", 40 }, { "4i", 47 }, { "4j", 54 }, { "4k", 61 }, { "4l", 68 }, { "4m", 75 }, { "4n", 82 } } do
	table.insert(slots, { "Slot" .. v[1] .. "_LOD", v[1], v[2], "LOD", true })
end
local d = Vector3.new(math.cos(math.rad(42)), math.sin(math.rad(42)), 0)
for _, s in slots do
	local m = Instance.new("Model"); m.Name = s[1]; m:SetAttribute("SRMVariant", s[2]); if s[5] then m:SetAttribute("Lite", true) end
	local y = s[5] and -10 or 0.6
	local knife = src:Clone(); knife.Name = "Knife"
	K.clear(knife)
	local body = knife.Body
	local Y = Vector3.new(0, 0, 1); local X = Y:Cross(d)
	knife:PivotTo(CFrame.fromMatrix(C0 + Vector3.new(s[3], y, 0), X, Y, d) * body.CFrame:ToObjectSpace(knife:GetPivot()))
	knife.Parent = m
	local lp = part("Label", Vector3.new(6.4, 0.9, 0.2), CFrame.new(C0 + Vector3.new(s[3], y - 3.3, -3.4)) * CFrame.Angles(0, math.pi, 0), DARK, m)
	if s[5] then lp.Color = Color3.fromRGB(205, 215, 230) end
	label(lp, s[4])
	m.Parent = show
end
local tf = Instance.new("Folder"); tf.Name = "Templates"; tf.Parent = show
local IS = game:GetService("InsertService")
for key, idm in pairs({ Cloud = 96035509841830, RibbonW = 70452348955817, Vortex = 134868847396834, Cocoon = 99250719668548, Jelly = 99299104262562,
	Tube = 83384126187491, Cubes = 85301969863923, CubeCore = 125607266156697, Wave = 91434505475802 }) do
	local m = IS:LoadAsset(idm); local p = m:FindFirstChildWhichIsA("MeshPart", true)
	p.Name = key .. "Template"; p.Anchored = true; p.CanCollide = false; p.CanQuery = false; p.CanTouch = false; p.Transparency = 1
	p.CFrame = CFrame.new(0, 380, -140); p.Parent = tf; m:Destroy()
end
local run = Instance.new("Script"); run.Name = "SRMRun"; run.RunContext = Enum.RunContext.Client
run.Source = "-- Play (только Studio): витрина SugarRush_Mesh крутится и в Play. В игре не используется.\nif not game:GetService('RunService'):IsStudio() then return end\nlocal show = script.Parent\nshow:WaitForChild('SugarRushMesh'); task.wait(2)\nrequire(show.PreviewDriver).start(show)\n"
run.Parent = show
show.Parent = SC
return "ok"
