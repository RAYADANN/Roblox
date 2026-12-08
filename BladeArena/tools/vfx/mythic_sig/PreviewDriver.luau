--!nocheck
-- PreviewDriver витрины Workspace.VFX_Showcase.Mythic_Sig_v1 (vfx-sig). Запуск в Edit:
--   _G.MSDriver = require(workspace.VFX_Showcase.Mythic_Sig_v1.PreviewDriver:Clone()); _G.MSDriver.start(workspace.VFX_Showcase.Mythic_Sig_v1)
-- Слоты с атрибутом MSVariant — MythicSigFx; слоты-эталоны (RefMod/RefVar) — одобренные модули MythicBFx (V2) / MythicCFx (X2).
local RunService = game:GetService("RunService")
local D = {}
local conns, built = {}, {}
function D.start(show)
	D.stop()
	local mods = {}
	local function mod(name) if not mods[name] then mods[name] = require(show[name]:Clone()) end return mods[name] end
	for _, slot in show:GetChildren() do
		local var, M = slot:GetAttribute("MSVariant"), nil
		if var then M = mod("MythicSigFx") elseif slot:GetAttribute("RefMod") and show:FindFirstChild(slot:GetAttribute("RefMod")) then
			M = mod(slot:GetAttribute("RefMod")); var = slot:GetAttribute("RefVar") end
		local knife = M and slot:FindFirstChild("Knife")
		local body = knife and knife:FindFirstChild("Body")
		if body then
			local ok, st = pcall(M.build, body, var, { lite = slot:GetAttribute("Lite") == true, demo = true })
			if ok then table.insert(built, { st = st, M = M, var = var }) else warn("[MS] build " .. var .. ": " .. tostring(st)) end
		end
	end
	local t = 0
	table.insert(conns, RunService.Heartbeat:Connect(function(dt)
		dt = math.min(dt, 0.1) * (show:GetAttribute("TimeScale") or 1)
		t += dt
		for _, b in built do
			local ok, err = pcall(b.M.step, b.st, t, dt)
			if not ok and not b.err then b.err = true; warn("[MS] step " .. b.var .. ": " .. tostring(err)) end
		end
	end))
	return #built
end
function D.built() return built end
function D.stop()
	for _, c in conns do c:Disconnect() end
	table.clear(conns)
	for _, b in built do pcall(b.M.destroy, b.st) end
	table.clear(built)
end
return D
