--!nocheck
-- PreviewDriver витрины Workspace.VFX_Showcase.MythicC_v1. Запуск: _G.MCDriver = require(show.PreviewDriver:Clone()); _G.MCDriver.start(show); после снимков — _G.MCDriver.stop() (Studio падал под нагрузкой).
-- Строит варианты MythicCFx на ножах слотов (атрибут MCVariant, Lite = LOD). Всё созданное Archivable=false.
local RunService = game:GetService("RunService")
local D = {}
local conns, built = {}, {}
D.built = built
function D.start(show, api)
	D.stop()
	local M = require(show.MythicCFx:Clone())
	for _, slot in show:GetChildren() do
		local var = slot:GetAttribute("MCVariant")
		local knife = var and slot:FindFirstChild("Knife")
		local body = knife and knife:FindFirstChild("Body")
		if body then
			local ok, st = pcall(M.build, body, var, { lite = slot:GetAttribute("Lite") == true })
			if ok then table.insert(built, { st = st, M = M, var = var, lite = slot:GetAttribute("Lite") == true }) else warn("[MC] build " .. var .. ": " .. tostring(st)) end
		end
	end
	local t = 0
	table.insert(conns, RunService.Heartbeat:Connect(function(dt)
		if api and api.alive and not api.alive() then return end
		dt = math.min(dt, 0.1) * (show:GetAttribute("TimeScale") or 1)
		t += dt
		for _, b in built do local ok, err = pcall(b.M.step, b.st, t, dt); if not ok then warn("[MC] step " .. b.var .. ": " .. tostring(err)); b.st.upd = nil end end
	end))
end
function D.play(slot, api) end
function D.stop(api)
	for _, c in conns do c:Disconnect() end
	table.clear(conns)
	for _, b in built do pcall(b.M.destroy, b.st) end
	table.clear(built)
end
return D
