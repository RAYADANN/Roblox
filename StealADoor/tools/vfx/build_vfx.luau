--!nocheck
-- tools/vfx/build_vfx.luau (vfx v1) — собирает ReplicatedStorage.Assets.Vfx из src/shared/Fx/Templates.luau.
-- Запуск: целиком в execute_luau / command bar (Edit). Старая папка уходит в ServerStorage._Snapshots/vfx_<время>.
-- После правок эмиттеров прямо в Assets.Vfx — Ctrl+S (иначе живут только в открытом place). Fx берёт Assets.Vfx,
-- если его атрибут Version >= Templates.VERSION, иначе строит то же самое из кода.
local RS = game:GetService("ReplicatedStorage")
local SS = game:GetService("ServerStorage")
local mod = RS:WaitForChild("Shared"):WaitForChild("Fx"):WaitForChild("Templates")
local Templates = require(mod:Clone()) -- свежая копия (require кэширует)
local assets = RS:FindFirstChild("Assets") or Instance.new("Folder")
assets.Name = "Assets"
assets.Parent = RS
local old = assets:FindFirstChild("Vfx")
if old then
	local snaps = SS:FindFirstChild("_Snapshots") or Instance.new("Folder")
	snaps.Name = "_Snapshots"
	snaps.Parent = SS
	local f = Instance.new("Folder")
	f.Name = "vfx_" .. os.date("!%Y%m%d_%H%M%S")
	f.Parent = snaps
	old.Parent = f
end
local root = Templates.Build()
root.Parent = assets
local n = 0
for _, d in root:GetDescendants() do
	if d:IsA("ParticleEmitter") or d:IsA("Trail") then
		n += 1
	end
end
return ("Assets.Vfx v%d: %d эмиттеров/трейлов"):format(Templates.VERSION, n)
