--!nocheck
-- PreviewDriver витрины Workspace.VFX_Showcase.Mythic_Idle_v1 (vfx-idle). Запуск: _G.MIDriver = require(show.PreviewDriver:Clone()); _G.MIDriver.start(show)
-- Остановка: _G.MIDriver.stop() (цвета Neon возвращаются). Атрибут TimeScale на стенде замедляет. Атрибут Lite на слоте = LOD.
local RunService = game:GetService("RunService")
local D = {}
local conns, built = {}, {}
D.built = built
function D.start(show)
	D.stop()
	local M = require(show.MythicIdleFx:Clone())
	D.M = M
	for _, slot in show:GetChildren() do
		local var = slot:GetAttribute("MIVariant")
		local knife = var and slot:FindFirstChild("Knife")
		local body = knife and knife:FindFirstChild("Body")
		if body then
			local lite = slot:GetAttribute("Lite") == true
			local ok, st = pcall(M.build, body, var, { lite = lite })
			if ok then table.insert(built, { st = st, M = M, var = var, lite = lite }) else warn("[MI] build " .. var .. ": " .. tostring(st)) end
		end
	end
	local t = 0
	table.insert(conns, RunService.Heartbeat:Connect(function(dt)
		dt = math.min(dt, 0.1) * (show:GetAttribute("TimeScale") or 1)
		t += dt
		for _, b in built do
			if not b.dead then
				local ok, err = pcall(b.M.step, b.st, t, dt)
				if not ok then warn("[MI] step " .. b.var .. ": " .. tostring(err)); b.dead = true end
			end
		end
	end))
end
-- замер живых частиц за T секунд по каждому варианту
function D.measure(T)
	for _, b in built do b.M.resetCount(b.st) end
	task.wait(T)
	local r = {}
	for _, b in built do table.insert(r, string.format("%s%s=%.0f", b.var, b.lite and "L" or "", b.M.live(b.st, T))) end
	return table.concat(r, " ")
end
function D.stop()
	for _, c in conns do c:Disconnect() end
	table.clear(conns)
	for _, b in built do pcall(b.M.destroy, b.st) end
	table.clear(built)
end
return D
