--!nocheck
-- PreviewDriver витрины Workspace.VFX_Showcase.MythicA_v1 (плагин BA VFX Preview / вручную в Edit, MARun в Play).
-- Строит варианты MythicAFx на ножах слотов (атрибут MAVariant, Lite = LOD). Всё созданное Archivable=false.
local RunService = game:GetService("RunService")
local D = {}
local conns, built = {}, {}
function D.start(show, api)
	D.stop()
	local M = require(show.MythicAFx:Clone())
	for _, slot in show:GetChildren() do
		local var = slot:GetAttribute("MAVariant")
		local knife = var and slot:FindFirstChild("Knife")
		local body = knife and knife:FindFirstChild("Body")
		if body then
			local ok, st = pcall(M.build, body, var, { lite = slot:GetAttribute("Lite") == true })
			if ok then table.insert(built, { st = st, M = M, var = var, lite = slot:GetAttribute("Lite") == true }) else warn("[MA] build " .. var .. ": " .. tostring(st)) end
		end
	end
	local t = 0
	table.insert(conns, RunService.Heartbeat:Connect(function(dt)
		if api and api.alive and not api.alive() then return end
		dt = math.min(dt, 0.1) * (show:GetAttribute("TimeScale") or 1)
		t += dt
		for _, b in built do b.M.step(b.st, t, dt) end
	end))
end
function D.budgets() local o = {} for _, b in built do table.insert(o, b.var .. (b.lite and "L" or "") .. "=" .. string.format("%.0f", b.M.budget(b.st))) end return table.concat(o, " ") end
function D.play(slot, api) end
function D.stop(api)
	for _, c in conns do c:Disconnect() end
	table.clear(conns)
	for _, b in built do pcall(b.M.destroy, b.st) end
	table.clear(built)
end
return D
