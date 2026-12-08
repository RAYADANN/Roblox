--!nocheck
-- terrain-c: шаг "parts" (выполнять после Terrain). Части: PART = "markers" | "kit" | "move" | "decor"
local PART = "markers"
local TD = game.ServerStorage:WaitForChild("_TerrainData")
local P = require(TD.C_parts)
local Lay = P.LAY()
local M, Z = P.zone()
local function V3(t) return Vector3.new(t[1], t[2], t[3]) end
local function fold(par, n) local f = par:FindFirstChild(n); if f then f:Destroy() end; f = Instance.new("Folder"); f.Name = n; f.Parent = par; return f end
if PART == "markers" then
	-- TrackNode по главной линии
	local nf = fold(Z, "TrackNodes")
	for i, p in Lay.nodes do
		local nx = Lay.nodes[math.min(i + 1, #Lay.nodes)]
		local a, b = V3(p), V3(nx)
		local cf = (i < #Lay.nodes) and CFrame.lookAt(a, Vector3.new(b.X, a.Y, b.Z)) or CFrame.new(a)
		local n = P.marker(Vector3.new(4, 4, 4), cf, nf, "Node" .. i, { "TrackNode" })
		n:SetAttribute("Zone", 1); n:SetAttribute("Index", i)
	end
	-- DropIn веером + StartGate
	local df = fold(Z, "DropIns")
	for j, d in Lay.dropins do
		local p = V3(d.pos)
		local dir = Vector3.new(d.dir[1], 0, d.dir[2])
		local g = P.ground(p.X, p.Z)
		local cf = CFrame.lookAt(g + Vector3.yAxis * 8, g + Vector3.yAxis * 8 + dir)
		local m = P.marker(Vector3.new(80, 16, 24), cf, df, "DropIn" .. j, { "DropIn" })
		m.CanTouch = true
		m:SetAttribute("Zone", 1); m:SetAttribute("Line", d.line); m:SetAttribute("Difficulty", d.diff)
		for side = -1, 1, 2 do
			P.prop(d.diff == "red" and "Flag_Red" or "Flag_Blue", CFrame.lookAt(g + cf.RightVector * side * 38, g + cf.RightVector * side * 38 + dir) * CFrame.new(0, -0.6, 0), 1.6, df, nil, false)
		end
		if d.line == "Center" then
			local old = Z:FindFirstChild("StartGate"); if old then old:Destroy() end
			local sg = P.marker(Vector3.new(12, 6, 4), cf * CFrame.new(0, -4.5, 0), Z, "StartGate", { "StartGate" })
			sg:SetAttribute("Zone", 1)
			P.prop("StartArch", CFrame.lookAt(g, g + dir) * CFrame.new(0, -0.4, 0), 3.2, df, nil, false)
		end
	end
	-- Finish
	local old = Z:FindFirstChild("Finish"); if old then old:Destroy() end
	local f = Lay.finish
	local fp = V3(f.pos)
	local g = P.ground(fp.X, fp.Z) or fp
	local fin = P.marker(Vector3.new(f.width, 60, 10), CFrame.lookAt(g + Vector3.yAxis * 28, g + Vector3.yAxis * 28 + Vector3.new(f.dir[1], 0, f.dir[2])), Z, "Finish", { "Finish" })
	fin.CanTouch = true; fin:SetAttribute("Zone", 1)
	return string.format("nodes %d, dropins %d, finish ok", #Lay.nodes, #Lay.dropins)
elseif PART == "kit" then
	local E = fold(Z, "Elements")
	local R, RL, PK = fold(E, "Ramps"), fold(E, "Rails"), fold(E, "Pickups")
	for i, k in Lay.kickers do P.kicker(k, R); if i % 4 == 0 then task.wait() end end
	for _, r in Lay.rails do P.rail(r, RL) end
	for _, q in Lay.pickups do P.pickup(PK, V3(q)) end
	return string.format("kickers %d rails %d pickups %d", #Lay.kickers, #Lay.rails, #Lay.pickups)
elseif PART == "move" then
	-- лобби: центр по X=0, фронт на y≈−50 (Z0+50), пол на плато; финиш-зона из снимка
	local snap = game.ServerStorage._Snapshots["level-v3_before"]
	local lob = workspace.Lobby
	local top, minZ = -1e9, 1e9
	local minX, maxX = 1e9, -1e9
	for _, d in lob.Ground:GetDescendants() do
		if d:IsA("BasePart") then top = math.max(top, d.Position.Y + d.Size.Y / 2); minZ = math.min(minZ, d.Position.Z - d.Size.Z / 2); minX = math.min(minX, d.Position.X); maxX = math.max(maxX, d.Position.X) end
	end
	local lp = V3(Lay.lobby.pos)
	local gy = P.ground(0, Lay.meta.Z0 + 160).Y
	local dx = -(minX + maxX) / 2
	local dz = (Lay.meta.Z0 + 50) - minZ
	local dy = gy + 0.4 - top
	lob:PivotTo(lob:GetPivot() + Vector3.new(dx, dy, dz))
	local fa = workspace:FindFirstChild("FinishArea") or snap.Mountain:FindFirstChild("FinishArea"):Clone()
	-- вернуть теги клону
	for _, d in fa:GetDescendants() do
		local t = d:GetAttribute("_Tags")
		if t then for tag in string.gmatch(t, "[^,]+") do game:GetService("CollectionService"):AddTag(d, tag) end; d:SetAttribute("_Tags", nil) end
	end
	local plaza = fa:FindFirstChild("FinishPlaza")
	local f = V3(Lay.finish.pos)
	local oldFinishZ, oldPlazaTop = 430, plaza.Position.Y + plaza.Size.Y / 2
	local g = P.ground(f.X, f.Z - 300)
	fa:PivotTo(fa:GetPivot() + Vector3.new(f.X - 0, g.Y + 0.3 - oldPlazaTop, (f.Z - oldFinishZ)))
	fa.Parent = M
	return string.format("lobby moved %.0f %.0f %.0f; finish area moved", dx, dy, dz)
elseif PART == "decor" then
	local D = fold(Z, "Decor")
	local TR, RK, FE, LI = fold(D, "Trees"), fold(D, "Rocks"), fold(D, "Fences"), fold(D, "CaveLights")
	local names = { "Pine_S", "Pine_M", "Pine_L" }
	for i, t in Lay.trees do
		local id = names[t[5]] .. ((t[6] == 1) and "_Snow" or "")
		local base = Vector3.new(t[1], t[2] - 1.2, t[3])
		P.prop(id, CFrame.new(base) * CFrame.Angles(0, t[7], 0), t[4] * 2.4, TR, { "Obstacle" })
		if i % 300 == 0 then task.wait() end
	end
	local rn = { "Rock_A", "Rock_B", "Rock_C" }
	for i, r in Lay.rocks do
		P.prop(rn[r[5] + 1], CFrame.new(r[1], r[2] - 0.8 * r[4], r[3]) * CFrame.Angles(0.15, r[6], 0.1), r[4] * 3, RK, { "Obstacle" })
		if i % 300 == 0 then task.wait() end
	end
	for _, f in Lay.fences do
		local p = V3(f.pos)
		local dir = Vector3.new(f.dir[1], 0, f.dir[2])
		local r = dir:Cross(Vector3.yAxis)
		P.prop("Fence", CFrame.lookAt(p, p + r) * CFrame.new(0, -0.3, 0), 1.7, FE, { "SoftWall" })
	end
	for _, l in Lay.lights do
		local p = V3(l)
		local a = P.marker(Vector3.new(1, 1, 1), CFrame.new(p), LI, "CaveLight")
		local pl = Instance.new("PointLight"); pl.Color = Color3.fromRGB(110, 210, 255); pl.Range = 60; pl.Brightness = 2.2; pl.Shadows = false; pl.Parent = a
		for side = -1, 1, 2 do
			local c = P.part("WedgePart", Vector3.new(3, 9, 4), CFrame.new(p + Vector3.new(side * 30, -26, 0)) * CFrame.Angles(0, side * 0.6, 0), Color3.fromRGB(140, 230, 255), LI, "IceShard")
			P.deco(c); c.Material = Enum.Material.Neon; c.Transparency = 0.25
		end
	end
	return string.format("trees %d rocks %d fences %d lights %d", #TR:GetChildren(), #RK:GetChildren(), #FE:GetChildren(), #LI:GetChildren())
end
