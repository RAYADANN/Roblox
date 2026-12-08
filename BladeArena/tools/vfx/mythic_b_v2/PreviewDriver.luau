--!nocheck
-- PreviewDriver витрины Workspace.VFX_Showcase.MythicB_v2 (плагин BA VFX Preview в Edit, MB2Run в Play).
-- Строит варианты MythicB2Fx на ножах слотов (атрибут MB2Variant, Lite = LOD). Всё созданное Archivable=false.
local RunService = game:GetService("RunService")
local D = {}
local conns, built = {}, {}
function D.start(show, api)
	D.stop()
	local M = require(show.MythicB2Fx:Clone())
	for _, slot in show:GetChildren() do
		local var = slot:GetAttribute("MB2Variant")
		local knife = var and slot:FindFirstChild("Knife")
		local body = knife and knife:FindFirstChild("Body")
		if body then
			local ok, st = pcall(M.build, body, var, { lite = slot:GetAttribute("Lite") == true, demo = true })
			if ok then table.insert(built, { st = st, M = M }) else warn("[MB2] build " .. var .. ": " .. tostring(st)) end
		end
	end
	local t = 0
	table.insert(conns, RunService.Heartbeat:Connect(function(dt)
		if api and api.alive and not api.alive() then return end
		dt = math.min(dt, 0.1) * (show:GetAttribute("TimeScale") or 1)
		t += dt
		local jt = show:GetAttribute("JumpT") -- отладка/снимки: перейти к моменту t
		if jt then show:SetAttribute("JumpT", nil); t = jt end
		for _, b in built do b.M.step(b.st, t, dt) end
	end))
end
function D.play(slot, api) end
function D.stop(api)
	for _, c in conns do c:Disconnect() end
	table.clear(conns)
	for _, b in built do pcall(b.M.destroy, b.st) end
	table.clear(built)
end
D.built = built
return D
