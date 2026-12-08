--!strict
-- Запуск боевых эффектов (vfx combat v1). Отдельный LocalScript, чтобы не править общий init.client.luau.
-- Только подписки на CombatClient / Viewmodel / атрибуты; эффекты — шаблоны ReplicatedStorage.Assets.Vfx.Combat.

local RunService = game:GetService("RunService")
local clientRoot = script.Parent

local function try(path: { string }): any
	local node: Instance? = clientRoot
	for _, n in path do
		node = node and node:FindFirstChild(n)
	end
	if node and node:IsA("ModuleScript") then
		local ok, m = pcall(require, node)
		if ok then
			return m
		end
		warn("[CombatFx] require failed", node:GetFullName(), m)
	end
	return nil
end

local CombatFx = try({ "vfx", "CombatFx" })
if CombatFx then
	CombatFx.start({
		combat = try({ "combat", "CombatClient" }),
		viewmodel = try({ "viewmodel", "Viewmodel" }),
		log = RunService:IsStudio(),
	})
end

-- Вспышка краёв экрана при своём убийстве (ui-sfx 01.12, ui/ra/hud/KillFlash)
local KillFlash = try({ "ui", "ra", "hud", "KillFlash" })
if KillFlash then
	KillFlash.start(try({ "combat", "CombatClient" }))
end
