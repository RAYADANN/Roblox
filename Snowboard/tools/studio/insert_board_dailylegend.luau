-- 3d dailylegend (12.11): ReplicatedStorage.Assets.Boards.DailyLegend из Open Cloud модели 127801252291597 (Edit, без Play).
-- Устройство как у Community/Weekly (v4): Board = PrimaryPart (текстура в меше), Neon/Neon2/Anim1, pivot (0,0,0) = центр низа.
if game:GetService("RunService"):IsRunning() then return "PLAY - abort" end
local ID, NAME = 127801252291597, "DailyLegend"
local boards = game:GetService("ReplicatedStorage").Assets.Boards
local src = game:GetService("InsertService"):LoadAsset(ID)
local m = Instance.new("Model"); m.Name = NAME
local parts = {}
for _, d in src:GetDescendants() do
	if d:IsA("MeshPart") then parts[d.Name] = d end
end
local need = { NAME .. "_Board", NAME .. "_Neon", NAME .. "_Neon2", NAME .. "_Anim1" }
for _, n in need do if not parts[n] then src:Destroy(); return "missing " .. n end end
local NEON = { [NAME .. "_Neon"] = Color3.fromHex("FFC23A"), [NAME .. "_Neon2"] = Color3.fromHex("FFF2B8"), [NAME .. "_Anim1"] = Color3.fromHex("FFB52A") }
for n, p in parts do
	p.Parent = m
	p.Anchored = true; p.CanCollide = false; p.CanQuery = false; p.CanTouch = false; p.Massless = true
	if NEON[n] then p.Material = Enum.Material.Neon; p.Color = NEON[n]; p.CastShadow = false; p.TextureID = ""
	else p.Material = Enum.Material.SmoothPlastic; p.CastShadow = true end
end
src:Destroy()
local board = parts[NAME .. "_Board"]
m.PrimaryPart = board
-- поставить низ доски в 0 (как у остальных): min Y низа всех частей = 0 (LoadAsset ставит модель не в origin)
local minY = math.huge
for _, p in parts do minY = math.min(minY, p.Position.Y - p.Size.Y / 2) end
for _, p in parts do p.Position -= Vector3.new(0, minY, 0) end
m.WorldPivot = CFrame.new()
board.PivotOffset = CFrame.new(-board.Position)
for _, p in parts do if p ~= board then p.PivotOffset = CFrame.new() end end
for nm, wp in { FootFront = Vector3.new(0, 0.168, 0.95), FootBack = Vector3.new(0, 0.168, -0.95), TrailPoint = Vector3.new(0, 0.289, -2.96) } do
	local a = Instance.new("Attachment"); a.Name = nm; a.Parent = board; a.WorldPosition = wp
end
local an = parts[NAME .. "_Anim1"]
an:SetAttribute("Spin", true); an:SetAttribute("SpinSpeed", 60); an:SetAttribute("SpinAxis", Vector3.new(0, 0, 1))
an:SetAttribute("BobAmp", 0.04); an:SetAttribute("BobPeriod", 2.6)
m:SetAttribute("AssetId", ID); m:SetAttribute("Rarity", "Legendary"); m:SetAttribute("DisplayName", "Golden Week"); m:SetAttribute("BoardVersion", 4)
local old = boards:FindFirstChild(NAME); if old then old:Destroy() end
m.Parent = boards
return "ok minY=" .. string.format("%.4f", minY)
