--!nocheck
-- PreviewDriver витрины Workspace.VFX_Showcase.Mythic_R_v1 (vfx-mythicR). Запуск в Edit:
--   _G.MRDriver = require(workspace.VFX_Showcase.Mythic_R_v1.PreviewDriver:Clone()); _G.MRDriver.start(workspace.VFX_Showcase.Mythic_R_v1)
-- Атрибуты стенда: TimeScale (замедление), Sway (true = ножи слегка покачиваются, видно шлейфы при движении). stop() возвращает всё.
local RunService = game:GetService("RunService")
local D = {}
local conns, built, sway = {}, {}, {}
function D.start(show)
	D.stop()
	local M = require(show.MythicRFx:Clone())
	for i, slot in show:GetChildren() do
		local var = slot:GetAttribute("MRVariant")
		local knife = var and slot:FindFirstChild("Knife")
		local body = knife and knife:FindFirstChild("Body")
		if body then
			table.insert(sway, { m = knife, cf = knife:GetPivot(), ph = #sway * 0.7 })
			local ok, st = pcall(M.build, body, var, { lite = slot:GetAttribute("Lite") == true })
			if ok then table.insert(built, { st = st, M = M, var = var }) else warn("[MR] build " .. var .. ": " .. tostring(st)) end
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
			if not ok and not b.err then b.err = true; warn("[MR] step " .. b.var .. ": " .. tostring(err)) end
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
