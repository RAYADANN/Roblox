--!nocheck
-- level-v4: шероховатость Terrain лучами вдоль главной линии зоны ZONE (TrackNode), шаг 2 st, смещения поперёк.
-- Выход: по участкам — средняя |2-я разность на 8 st| (кривизна, «трясёт камеру») и std остатка от тренда 40 st.
local ZONE = 1
local CS = game:GetService("CollectionService")
local RP = RaycastParams.new(); RP.FilterType = Enum.RaycastFilterType.Include; RP.FilterDescendantsInstances = { workspace.Terrain }
local nodes = {}
for _, n in CS:GetTagged("TrackNode") do
	if n:IsDescendantOf(workspace) and n:GetAttribute("Zone") == ZONE then nodes[n:GetAttribute("Index")] = n.Position end
end
local res = {}
local SEG = 40 -- узлов на участок (~2000 st)
local tot = { c = 0, n = 0 }
for off = -30, 30, 15 do
	for i = 1, #nodes - 1 do
		local a, b = nodes[i], nodes[i + 1]
		local d = (b - a) * Vector3.new(1, 0, 1)
		if d.Magnitude < 1 then continue end
		local r = d.Unit:Cross(Vector3.yAxis)
		local hs = {}
		for s = 0, d.Magnitude, 2 do
			local p = a + d.Unit * s + r * off
			local hit = workspace:Raycast(Vector3.new(p.X, p.Y + 60, p.Z), Vector3.new(0, -140, 0), RP)
			table.insert(hs, hit and hit.Position.Y or false)
		end
		local k = (i - 1) // SEG
		res[k] = res[k] or { c = 0, n = 0, big = 0 }
		for j = 5, #hs - 4 do
			if hs[j] and hs[j - 4] and hs[j + 4] then
				local c = math.abs(hs[j + 4] - 2 * hs[j] + hs[j - 4])
				if c < 15 then -- >15 = обрыв/кромка (не рябь)
					res[k].c += c; res[k].n += 1; tot.c += c; tot.n += 1
					if c > 1 then res[k].big += 1 end
				end
			end
		end
		if i % 25 == 0 then task.wait() end
	end
end
local out = {}
for k = 0, #nodes // SEG do
	local v = res[k]
	if v and v.n > 0 then table.insert(out, string.format("узлы %d–%d: кривизна %.3f, доля >1 st %.1f%%", k * SEG + 1, (k + 1) * SEG, v.c / v.n, 100 * v.big / v.n)) end
end
table.insert(out, string.format("ИТОГО: кривизна %.3f (n=%d)", tot.c / math.max(tot.n, 1), tot.n))
return table.concat(out, "\n")
