--!strict
-- RaceGates (coder-ride race, GDD «Режимы игры v1 · RACE»): the checkpoints of a race on this client.
-- Gates come from RaceStart.gates (server) or Shared.RaceTrack.Gates (coder-systems: Index, P = centre on the race line, D = race direction XZ,
-- R = half-width, last = Finish) — the same data the server checks RaceCheckpoint against. The opening of a data gate:
-- |side| ≤ R + RaceConfig.GateSlack, from GateBelow under P up to RaceConfig.GateHeight above it (huge airs fly over
-- a gate = not passed). Fallback (no RaceTrack): instances tagged `RaceGate` with attribute `Index` (1..N, the last one
-- = the finish line). A tagged gate may be a BasePart (an invisible plate / the arch volume) or a Model (the arch): its opening is the box of the
-- part (or the model's bounding box); the plane = the box's thinnest axis. Optional attribute `Radius` (studs —
-- a round opening instead of the box).
-- Crossing test per frame: the rider's segment (last → now) crosses the plane of the NEXT gate:
--   * inside the opening (+ RideConfig.Race.GateMargin) → passed;
--   * outside but within GateMissReach of its centre → MISSED (the rider went round it) — the arrow points back to it.
-- Crossing any LATER gate's opening while the next one is unpassed → MISSED as well. Gates are only passed in order
-- (shortcuts between gates are fine — GDD «можно срезать любым путём между воротами»).
local CollectionService = game:GetService("CollectionService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local RideConfig = require(Shared:WaitForChild("RideConfig")) :: any

-- coder-systems' shared race modules (optional: absent = tagged gates / RideConfig.Race numbers)
local loaded: { [string]: any } = {}
local function optional(name: string): any
	local got = loaded[name]
	if got then
		return got
	end
	local m = Shared:FindFirstChild(name)
	if not m then
		return nil
	end
	local ok, v = pcall(require, m :: any)
	if ok and type(v) == "table" then
		loaded[name] = v
		return v
	end
	return nil
end

local RaceGates = {}

export type Gate = {
	Index: number,
	Inst: Instance?, -- tagged gate (nil = RaceTrack data)
	CF: CFrame, -- X = across the opening, Y = up, Z = plane normal
	Half: Vector3,
	YMin: number, -- local Y range of the opening
	YMax: number,
	Normal: Vector3,
	Radius: number?,
	Dir: boolean, -- Normal = the race direction (data gates): the «rode past it» test works
}

local GATE_BELOW = 80 -- studs under a data gate's P (schema height; the real ground may sit lower / higher)

-- RaceConfig number or our fallback
function RaceGates.Num(key: string, fallback: number): number
	local rc = optional("RaceConfig")
	local v = rc and rc[key]
	return if type(v) == "number" then v else fallback
end
export type Hit = "Passed" | "Missed" | nil

local TAG = "RaceGate"

local function shape(inst: Instance): (CFrame?, Vector3?)
	if inst:IsA("BasePart") then
		return inst.CFrame, inst.Size
	elseif inst:IsA("Model") then
		local cf, size = inst:GetBoundingBox()
		return cf, size
	end
	return nil, nil
end

-- The box is re-read on each call (a Model may stream in later); the plane normal = the thinnest axis of the box.
local function gateOf(inst: Instance, index: number): Gate?
	local cf, size = shape(inst)
	if not (cf and size) then
		return nil
	end
	-- re-base the box so that its Z axis is the thinnest one (plane normal), X/Y = the opening
	local axes = { { cf.RightVector, size.X }, { cf.UpVector, size.Y }, { -cf.LookVector, size.Z } }
	table.sort(axes, function(a, b)
		return a[2] > b[2]
	end)
	local n = axes[3][1]
	local u = axes[1][1]
	local v = n:Cross(u)
	local box = CFrame.fromMatrix(cf.Position, u, v, n)
	local radius = inst:GetAttribute("Radius")
	local half = Vector3.new(axes[1][2] / 2, axes[2][2] / 2, axes[3][2] / 2)
	return {
		Index = index,
		Inst = inst,
		CF = box,
		Half = half,
		YMin = -half.Y,
		YMax = half.Y,
		Normal = n,
		Radius = if type(radius) == "number" and radius > 0 then radius else nil,
		Dir = false,
	}
end

-- data gates: RaceStart.gates [{pos, dir, radius, finish}] or RaceTrack.Gates [{Index, P, D, R, Finish}]
local function dataGates(src: { any }): { Gate }
	local list: { Gate } = {}
	local height = RaceGates.Num("GateHeight", 160)
	for i, d in src do
		local p, dir = d.P or d.pos, d.D or d.dir
		if typeof(p) ~= "Vector3" or typeof(dir) ~= "Vector3" then
			continue
		end
		local n = Vector3.new(dir.X, 0, dir.Z)
		n = if n.Magnitude > 1e-3 then n.Unit else Vector3.new(0, 0, 1)
		local right = Vector3.yAxis:Cross(n)
		local r = tonumber(d.R or d.radius) or 45
		table.insert(list, {
			Index = tonumber(d.Index or d.index) or i,
			Inst = nil,
			CF = CFrame.fromMatrix(p, right, Vector3.yAxis, n),
			Half = Vector3.new(r, (height + GATE_BELOW) / 2, 1),
			YMin = -GATE_BELOW,
			YMax = height,
			Normal = n,
			Radius = nil,
			Dir = true,
		})
	end
	table.sort(list, function(a, b)
		return a.Index < b.Index
	end)
	return list
end

-- All gates of the race, sorted by Index. Source order: `fromServer` (RaceStart.gates) → Shared.RaceTrack.Gates →
-- instances tagged RaceGate (duplicates: the first wins, with a warning).
function RaceGates.Collect(fromServer: any): { Gate }
	if type(fromServer) == "table" and #fromServer > 0 then
		local list = dataGates(fromServer)
		if #list > 0 then
			return list
		end
	end
	local track = optional("RaceTrack")
	if track and type(track.Gates) == "table" and #track.Gates > 0 then
		return dataGates(track.Gates)
	end
	local byIndex: { [number]: Instance } = {}
	for _, inst in CollectionService:GetTagged(TAG) do
		local i = inst:GetAttribute("Index")
		if type(i) ~= "number" then
			warn("[Race] RaceGate without Index:", inst:GetFullName())
			continue
		end
		if byIndex[i] then
			warn("[Race] two RaceGates with Index", i, "—", inst:GetFullName(), "ignored")
			continue
		end
		byIndex[i] = inst
	end
	local list: { Gate } = {}
	for i, inst in byIndex do
		local g = gateOf(inst, i)
		if g then
			table.insert(list, g)
		end
	end
	table.sort(list, function(a, b)
		return a.Index < b.Index
	end)
	return list
end

-- Refresh one gate's box (streamed-in model, moved part).
function RaceGates.Refresh(g: Gate)
	local inst = g.Inst
	if inst and inst.Parent then
		local fresh = gateOf(inst, g.Index)
		if fresh then
			g.CF, g.Half, g.Normal, g.Radius = fresh.CF, fresh.Half, fresh.Normal, fresh.Radius
			g.YMin, g.YMax = fresh.YMin, fresh.YMax
		end
	end
end

-- Where the segment p0 → p1 crosses the gate plane (either direction), in the gate's local frame; nil = no crossing.
local function crossing(g: Gate, p0: Vector3, p1: Vector3): Vector3?
	local c = g.CF.Position
	local d0 = (p0 - c):Dot(g.Normal)
	local d1 = (p1 - c):Dot(g.Normal)
	if (d0 > 0) == (d1 > 0) or d0 == d1 then
		return nil
	end
	local p = p0 + (p1 - p0) * (d0 / (d0 - d1))
	return g.CF:PointToObjectSpace(p)
end

local function inside(g: Gate, loc: Vector3): boolean
	local m = RaceGates.Num("GateSlack", RideConfig.Race.GateMargin)
	if g.Radius then
		return Vector3.new(loc.X, loc.Y, 0).Magnitude <= g.Radius + m
	end
	return math.abs(loc.X) <= g.Half.X + m and loc.Y >= g.YMin - m and loc.Y <= g.YMax + m
end

-- One frame of the rider (p0 → p1) against the next gate `nextIndex` (position in `gates`). Returns:
--   "Passed" — went through the next gate;  "Missed", missedIndex — went round it / through a later one first;  nil.
function RaceGates.Check(gates: { Gate }, nextPos: number, p0: Vector3, p1: Vector3): (Hit, number?)
	local g = gates[nextPos]
	if not g then
		return nil, nil
	end
	local loc = crossing(g, p0, p1)
	if loc then
		if inside(g, loc) then
			return "Passed", g.Index
		end
		if Vector3.new(loc.X, loc.Y, 0).Magnitude <= RideConfig.Race.GateMissReach then
			return "Missed", g.Index
		end
	end
	if g.Dir then -- data gate: already MissMargin past it along the race direction, beside the line = missed
		local rel = g.CF:PointToObjectSpace(p1)
		local miss = RaceGates.Num("MissMargin", 70)
		if rel.Z > miss and rel.Z < miss + 200 and math.abs(rel.X) <= RideConfig.Race.GateMissReach then
			return "Missed", g.Index
		end
	end
	for k = nextPos + 1, math.min(nextPos + 3, #gates) do -- a later gate first = this one was skipped
		local later = gates[k]
		local l2 = crossing(later, p0, p1)
		if l2 and inside(later, l2) then
			return "Missed", g.Index
		end
	end
	return nil, nil
end

-- Respawn frame at a gate: on the ground under its centre, facing the next gate (else its plane normal, the side
-- the rider came out of — chosen by the next gate / the track direction).
function RaceGates.SpawnAt(g: Gate, nextG: Gate?, ignore: { Instance }): CFrame
	local c = g.CF.Position
	local fwd: Vector3
	if nextG then
		local d = nextG.CF.Position - c
		fwd = Vector3.new(d.X, 0, d.Z)
	else
		fwd = Vector3.new(g.Normal.X, 0, g.Normal.Z)
	end
	fwd = if fwd.Magnitude > 1e-3 then fwd.Unit else Vector3.new(0, 0, -1)
	local params = RaycastParams.new()
	params.FilterType = Enum.RaycastFilterType.Exclude
	local skip = table.clone(ignore)
	if g.Inst then
		table.insert(skip, g.Inst) -- the arch's own top beam is not the ground
	end
	params.FilterDescendantsInstances = skip
	params.IgnoreWater = true
	local ahead = c + fwd * RideConfig.Race.RespawnAhead -- just past the gate
	local top = ahead + Vector3.yAxis * (math.max(g.YMax, 0) + 20)
	local hit = workspace:Raycast(top, Vector3.yAxis * -(g.YMax - g.YMin + 240), params)
	local ground = if hit then hit.Position else ahead
	local pos = ground + Vector3.yAxis * RaceGates.Num("RespawnUp", RideConfig.Race.RespawnUp)
	return CFrame.lookAt(pos, pos + fwd)
end

return RaceGates
