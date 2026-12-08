--!nocheck
-- PreviewDriver витрины Workspace.VFX_Showcase.SugarRush_Mesh (плагин BA VFX Preview и SRMRun в Play).
-- Каждый старт: свежий Clone модуля SugarRushMesh (без кэша require), строит A/B/C на ножах слотов (атрибут SRMVariant,
-- Lite = LOD), на слоте "v7" навешивает текущий v7 (KnifeFxV5 «SugarRush»). Всё созданное — Archivable=false, stop() убирает.
local RunService = game:GetService("RunService")
local D = {}
local conns, built, v7 = {}, {}, {}
local K
function D.start(show, api)
	D.stop()
	local M = require(show.SugarRushMesh:Clone())
	local tpl = show.SugarRushMesh:FindFirstChild("CloudTemplate")
	for _, slot in show:GetChildren() do
		local var = slot:GetAttribute("SRMVariant")
		local knife = var and slot:FindFirstChild("Knife")
		local body = knife and knife:FindFirstChild("Body")
		if body then
			if var == "v7" then
				K = K or require(game:GetService("ReplicatedStorage").shared.vfx.KnifeFxV5:Clone())
				local ok, err = pcall(K.apply, knife, "SugarRush", { lite = slot:GetAttribute("Lite") == true })
				if ok then
					local fx = body:FindFirstChild("FxV5"); if fx then for _, d in K.allItems(fx) do d.Archivable = false end end
					local c = K.run(knife); if c then table.insert(conns, c) end
					table.insert(v7, knife)
				else warn("[SRM] v7: " .. tostring(err)) end
			else
				local ok, st = pcall(M.build, body, var, { lite = slot:GetAttribute("Lite") == true, cloudTemplate = tpl, tpls = show.SugarRushMesh })
				if ok then table.insert(built, { st = st, M = M }) else warn("[SRM] build " .. var .. ": " .. tostring(st)) end
			end
		end
	end
	local t = 0
	table.insert(conns, RunService.Heartbeat:Connect(function(dt)
		if api and api.alive and not api.alive() then return end
		dt = math.min(dt, 0.1) * (show:GetAttribute("TimeScale") or 1)
		t += dt
		for _, b in built do b.M.step(b.st, t, dt) end
		if not RunService:IsRunning() and K then for _, k in v7 do K.editEmit(k, dt) end end
	end))
end
function D.play(slot, api) end
function D.stop(api)
	for _, c in conns do c:Disconnect() end
	table.clear(conns)
	for _, b in built do pcall(b.M.destroy, b.st) end
	table.clear(built)
	if K then for _, k in v7 do pcall(K.clear, k) end end
	table.clear(v7)
end
return D
