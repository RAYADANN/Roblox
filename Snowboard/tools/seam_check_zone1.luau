--!nocheck
-- tools/seam_check_zone1.luau — проверка ступеней поверхности участка 1 (по образцу Kart/tools/seam_check.luau).
-- Сетка лучей в кадре трассы: шаг 2 studs вдоль, 4 поперёк, только детали с тегом Snow/Ice.
-- Ступень = скачок высоты между соседями сверх ожидаемого по склону, > 0.3 stud. Должно быть 0.
local CS = game:GetService("CollectionService")
local L = require(game.ServerStorage._LevelTools.Zone1Build).L
local inc = {}
for _, t in { "Snow", "Ice" } do for _, p in CS:GetTagged(t) do table.insert(inc, p) end end
local prm = RaycastParams.new(); prm.FilterType = Enum.RaycastFilterType.Include; prm.FilterDescendantsInstances = inc
local function h(s, x)
	local p = L.at(s, x)
	local r = workspace:Raycast(p + Vector3.new(0, 20, 0), Vector3.new(0, -40, 0), prm)
	return r and r.Position.Y, p.Y
end
local steps, miss, worst = 0, 0, 0
local where = {}
local s = -200
for _ = 1, 3000 do
	if s > 4600 then break end
	local lw, rw = L.lw(s) - 1, L.rw(s) - 1
	local x = -lw
	for _ = 1, 100 do
		if x > rw then break end
		local inIsland = x > L.half(s) + 1 and x < L.off(s) - L.RISKY_HALF - 1
		if not inIsland then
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
		end
		x += 4
	end
	s += 2
	if s % 200 == 0 then task.wait() end
end
return ("steps %d miss %d worst %.3f | %s"):format(steps, miss, worst, table.concat(where, "; "))
