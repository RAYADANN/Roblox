--!nonstrict
-- Nav: BotWaypoint graph (attributes Index, Links "1,2,3", JumpLink) + A*. Line of sight via the item raycast params.
local CollectionService = game:GetService("CollectionService")

local Nav = {}
local JUMP_COST = 8
local nodes: { [number]: { Pos: Vector3, Links: { number }, Jump: boolean } } = {}
local list = {}
local params = RaycastParams.new()
params.FilterType = Enum.RaycastFilterType.Exclude
params.RespectCanCollide = true

-- flow 07.11: only the live arena in workspace (maps waiting in ServerStorage.Maps carry the same tags)
local function arenaTagged(tag: string): { Instance }
	local out = {}
	for _, p in CollectionService:GetTagged(tag) do
		if p:IsDescendantOf(workspace) then
			table.insert(out, p)
		end
	end
	return out
end

function Nav.Init(rayParams: RaycastParams)
	params = rayParams
	table.clear(nodes) -- flow 07.11: called again when a new arena is loaded
	table.clear(list)
	for _, p in arenaTagged("BotWaypoint") do
		local idx = p:GetAttribute("Index")
		if p:IsA("BasePart") and idx then
			local links = {}
			for n in string.gmatch(tostring(p:GetAttribute("Links") or ""), "%d+") do
				table.insert(links, tonumber(n))
			end
			nodes[idx] = { Pos = p.Position, Links = links, Jump = p:GetAttribute("JumpLink") == true, Index = idx }
			table.insert(list, nodes[idx])
		end
	end
	-- links are two-way by contract; make sure
	for i, n in nodes do
		for _, j in n.Links do
			local m = nodes[j]
			if m and not table.find(m.Links, i) then
				table.insert(m.Links, i)
			end
		end
	end
	print("[Bot] waypoints", #list)
end

function Nav.Visible(a: Vector3, b: Vector3): boolean
	local up = Vector3.new(0, 1.5, 0)
	local r = workspace:Raycast(a + up, (b + up) - (a + up), params)
	return r == nil
end

local function nearest(pos: Vector3, needLos: boolean): number?
	local cand = {}
	for _, n in list do
		table.insert(cand, { n, (n.Pos - pos).Magnitude })
	end
	table.sort(cand, function(x, y)
		return x[2] < y[2]
	end)
	for i = 1, math.min(#cand, 5) do
		if not needLos or Nav.Visible(pos, cand[i][1].Pos) then
			return cand[i][1].Index
		end
	end
	return cand[1] and cand[1][1].Index
end

-- list of positions from `from` toward `to` (excluding `from`, ending at `to`)
function Nav.Path(from: Vector3, to: Vector3): { Vector3 }
	if #list == 0 then
		return { to }
	end
	local s, g = nearest(from, true), nearest(to, false)
	if not s or not g then
		return { to }
	end
	local open, came, gScore, fScore = { s }, {}, { [s] = 0 }, { [s] = (nodes[s].Pos - nodes[g].Pos).Magnitude }
	local inOpen = { [s] = true }
	while #open > 0 do
		local bi = 1
		for i = 2, #open do
			if fScore[open[i]] < fScore[open[bi]] then
				bi = i
			end
		end
		local cur = table.remove(open, bi)
		inOpen[cur] = nil
		if cur == g then
			local path = { to }
			local c = cur
			while c do
				table.insert(path, 1, nodes[c].Pos)
				c = came[c]
			end
			return path
		end
		for _, nb in nodes[cur].Links do
			local n = nodes[nb]
			if n then
				-- jump links over the lava cost more: bots take them only when they are much shorter
				local cost = (n.Pos - nodes[cur].Pos).Magnitude * ((n.Jump or nodes[cur].Jump) and JUMP_COST or 1)
				local tg = gScore[cur] + cost
				if tg < (gScore[nb] or math.huge) then
					came[nb], gScore[nb] = cur, tg
					fScore[nb] = tg + (n.Pos - nodes[g].Pos).Magnitude
					if not inOpen[nb] then
						inOpen[nb] = true
						table.insert(open, nb)
					end
				end
			end
		end
	end
	return { to }
end

-- all waypoints ({ Pos, Links, Jump, Index }); read-only
function Nav.Nodes()
	return list
end

return Nav
