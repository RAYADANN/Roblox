--!nocheck
-- tools/seam_check_park.luau — ступени основной поверхности Zone1 v2 (только Zone1.Surface; насыпи-элементы не проверяются).
-- Ступень = скачок высоты между соседними лучами (2 вдоль / 4 поперёк) сверх ожидаемого по кривой, > 0.3. Обрыв CLIFF_S±3 пропущен.
local L = require(game.ServerStorage._LevelTools.Zone1Build).L
local prm = RaycastParams.new(); prm.FilterType = Enum.RaycastFilterType.Include
prm.FilterDescendantsInstances = { workspace.Mountain.Zone1.Surface }
local function h(s, x)
	local p = L.at(s, x)
	local r = workspace:Raycast(p + Vector3.new(0, 20, 0), Vector3.new(0, -40, 0), prm)
	return r and r.Position.Y, p.Y
end
local steps, miss, worst, where = 0, 0, 0, {}
local s = -298
for _ = 1, 8000 do
	if s > L.N - 4 then break end
	if not (s > L.CLIFF_S - 3 and s < L.CLIFF_S + 3) then
		local lw, rw = L.lw(s) - 1, L.rw(s) - 1
		local x = -lw
		for _ = 1, 100 do
			if x > rw then break end
			local a, ea = h(s, x); local b, eb = h(s + 2, x); local c, ec = h(s, x + 4)
			if not a then miss += 1; if #where < 8 then table.insert(where, ("miss s=%d x=%d"):format(s, x)) end
			else
				for _, pr in { { b, eb }, { c, ec } } do
					if pr[1] then
						local d = math.abs((a - pr[1]) - (ea - pr[2]))
						if d > worst then worst = d end
						if d > 0.3 then steps += 1; if #where < 8 then table.insert(where, ("step %.2f s=%d x=%d"):format(d, s, x)) end end
					end
				end
			end
			x += 4
		end
	end
	s += 2
	if s % 300 == 0 then task.wait() end
end
return ("steps %d miss %d worst %.3f | %s"):format(steps, miss, worst, table.concat(where, "; "))
