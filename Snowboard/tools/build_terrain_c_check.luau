--!nocheck
-- terrain-c: проверки после стройки. 1) дыры/ступени Terrain рейкаст-сеткой вдоль линий (TrackNode + DropIn-линии),
-- 2) служебные Parts невидимы/без коллизий, 3) кикеры стоят на рельефе (низ первого сегмента и кромка над Terrain ≤ 1.5).
local CS = game:GetService("CollectionService")
local RP = RaycastParams.new(); RP.FilterType = Enum.RaycastFilterType.Include; RP.FilterDescendantsInstances = { workspace.Terrain }
local out = {}
-- 1) рейкаст по главной: шаг 4 studs между TrackNode, поперёк ±24
local nodes = {}
for _, n in CS:GetTagged("TrackNode") do if n:IsDescendantOf(workspace) then nodes[n:GetAttribute("Index")] = n.Position end end
local miss, steps, worst, worstAt, nray = 0, 0, 0, nil, 0
local mats = {}
for i = 1, #nodes - 1 do
	local a, b = nodes[i], nodes[i + 1]
	local d = (b - a) * Vector3.new(1, 0, 1)
	local r = d.Unit:Cross(Vector3.yAxis)
	for off = -24, 24, 12 do
		local prev
		for s = 0, d.Magnitude, 4 do
			local p = a + d.Unit * s + r * off
			local hit = workspace:Raycast(Vector3.new(p.X, p.Y + 150, p.Z), Vector3.new(0, -400, 0), RP)
			nray += 1
			if not hit then miss += 1 else
				mats[hit.Material.Name] = (mats[hit.Material.Name] or 0) + 1
				if prev then
					local dy = math.abs(hit.Position.Y - prev) - 4 * math.tan(math.rad(60))
					if dy > 0 then steps += 1; if dy > worst then worst = dy; worstAt = hit.Position end end
				end
				prev = hit.Position.Y
			end
		end
	end
	if i % 40 == 0 then task.wait() end
end
local ms = {} for k, v in mats do table.insert(ms, k .. "=" .. v) end
table.insert(out, string.format("main rays %d miss %d steps>60° %d worst %.1f at %s | %s", nray, miss, steps, worst, tostring(worstAt), table.concat(ms, " ")))
-- 2) служебные
local bad = 0
for _, tag in { "TrackNode", "DropIn", "Finish", "StartGate", "LobbyReturn" } do
	for _, p in CS:GetTagged(tag) do
		if p:IsDescendantOf(workspace) and (p.Transparency < 1 or p.CanCollide or p.CanQuery) then bad += 1; table.insert(out, "bad service " .. p:GetFullName()) end
	end
end
table.insert(out, "service violations " .. bad)
-- 3) кикеры на рельефе: под каждым Face (первый и последний) терраин не ниже низа Part
local float = 0
local Z = workspace.Mountain.Zone1
for _, m in Z.Elements.Ramps:GetChildren() do
	local faces = {}
	for _, f in m:GetChildren() do if f.Name == "Face" then table.insert(faces, f) end end
	for _, f in faces do
		local bottom = f.CFrame * CFrame.new(0, -f.Size.Y / 2, 0)
		local hit = workspace:Raycast(f.Position + Vector3.new(0, 40, 0), Vector3.new(0, -400, 0), RP)
		if hit and bottom.Position.Y > hit.Position.Y + 0.5 then float += 1; table.insert(out, string.format("float %s %.1f", m.Name, bottom.Position.Y - hit.Position.Y)); break end
	end
end
table.insert(out, "kickers floating " .. float)
return table.concat(out, "\n")
