--!nocheck
-- PreviewDriver витрины Workspace.VFX_Showcase.Mythic_R_v2 (vfx-mythicR2). Запуск в Edit:
--   _G.MR2Driver = require(workspace.VFX_Showcase.Mythic_R_v2.PreviewDriver:Clone()); _G.MR2Driver.start(workspace.VFX_Showcase.Mythic_R_v2)
-- Слоты MR2Variant — MythicR2Fx; слоты-эталоны (RefMod/RefVar) — одобренные MythicCFx X2 / MythicBFx V2.
-- Атрибуты стенда: TimeScale (замедление), Sway (false = ножи не покачиваются). stop() возвращает цвета, бинты и положение ножей.
local RunService = game:GetService("RunService")
local D = {}
local conns, built, sway = {}, {}, {}
function D.start(show)
	D.stop()
	local mods = {}
	local function mod(name) if not mods[name] then mods[name] = require(show[name]:Clone()) end return mods[name] end
	for _, slot in show:GetChildren() do
		local var, M = slot:GetAttribute("MR2Variant"), nil
		if var then M = mod("MythicR2Fx") elseif slot:GetAttribute("RefMod") and show:FindFirstChild(slot:GetAttribute("RefMod")) then
			M = mod(slot:GetAttribute("RefMod")); var = slot:GetAttribute("RefVar") end
		local knife = M and slot:FindFirstChild("Knife")
		local body = knife and knife:FindFirstChild("Body")
		if body then
			table.insert(sway, { m = knife, cf = knife:GetPivot(), ph = #sway * 0.7 })
			local ok, st = pcall(M.build, body, var, { lite = slot:GetAttribute("Lite") == true, demo = true })
			if ok then table.insert(built, { st = st, M = M, var = var, slot = slot.Name }) else warn("[MR2] build " .. var .. ": " .. tostring(st)) end
		end
	end
	local t = 0
	table.insert(conns, RunService.Heartbeat:Connect(function(dt)
		dt = math.min(dt, 0.1) * (show:GetAttribute("TimeScale") or 1)
		t += dt
		if show:GetAttribute("Sway") ~= false then
			for _, s in sway do
				local a = math.rad(7) * math.sin(t * 2.2 + s.ph)
				local c = s.cf
				s.m:PivotTo(CFrame.new(c.Position) * CFrame.fromAxisAngle(Vector3.new(0, 0, 1), a) * c.Rotation)
			end
		end
		for _, b in built do
			local ok, err = pcall(b.M.step, b.st, t, dt)
			if not ok and not b.err then b.err = true; warn("[MR2] step " .. b.var .. ": " .. tostring(err)) end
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
	for _, s in sway do pcall(function() s.m:PivotTo(s.cf) end) end
	table.clear(sway)
end
return D
