--!nocheck
-- RarityVfx — thematic rarity effects for robot parts (Make a Robot). VFX artist, 26.11.2026.
-- Doc: docs/vfx_rarity_ladder.md. Templates: RobotRarityVFX/<RarityName> (Folder; attrs Key, Rank, Cost).
--   <Rarity>/Mesh    ParticleEmitters  -> cloned onto a per-side invisible "RVfxVolume" part sized to the side's mesh bbox
--   <Rarity>/Detail  ParticleEmitters  -> cloned into the side's detail meshes (*_Glow, *_Eyes, *_Ring1/2, *_Accent)
--   <Rarity>/Aura    ParticleEmitters  -> on the volume part, only for the robot's top-priority rarities
--   <Rarity>/Orbit   Folder(attrs Spin deg/s, Tilt deg, Radius x half-diag) of Attachments(+emitters), position in radius units
--   <Rarity>/Light   PointLight        -> max 1 per robot (highest rarity that has one)
-- Optional layers (added 26.11 for the Blackout variants; old templates do not use them):
--   <Rarity>/Shell*  Folder of ParticleEmitters on an extra invisible part = volume size x VolScale (0 = a point at the centre).
--                    attrs: VolScale (number), Once ("robot" = one per robot, "part" = one per part, nil = every side),
--                    Gate ("aura"/"orbit": obeys auraTop/orbitTop), Linear (bool: size scales linearly with the part)
--   <Rarity>/Float   Folder of BasePart prototypes (shards). attrs Count (per side), Dist (studs at REF). Driven by the cycle.
--   Folder attrs: Cycle (s), Neon ("cut"/"pulse"/"rift"), NeonColor (Color3), Wave (cycles per stud of height, phase by Y)
--   Emitter attrs: Burst (count) + BurstAt (0..1 of the cycle) -> emitted by the driver; Powered (true: on only while
--                  the neon is on, false: only while it is off)
--   Light attr Mode = "cut" -> follows the neon power state.
-- All template numbers are authored for a reference side of diagonal REF studs; apply() rescales by real size,
-- so the robot x1.6 / Big / Huge scale is handled automatically (apply AFTER Model:ScaleTo, or re-apply after scaling).
-- API:
--   M.applyPart(partModel, rarity, opts) -> handle   rarity = key ("hacke") or label ("Hacked") or rank number
--      opts: { rateMul=1, aura=true, orbit=true, light=false, first=true }
--   M.applyRobot(robotModel, rarities, opts) -> handles   rarities: { [partModel]=rarity } (or nil: reads attr "Rarity")
--      opts: { budget = 140 (live particles; use ~50 for other players' robots), auraTop=2, orbitTop=3 }
--   M.clear(model)            removes everything apply created under model (restores neon colours)
--   M.startDriver()/stopDriver()  spins Orbit rigs + cycles (neon, bursts, floats, light). Client-side only in game.
local CollectionService = game:GetService("CollectionService")
local RunService = game:GetService("RunService")

local M = {}
M.REF = 4.0
M.ARCHIVABLE = false -- set true only for saved Studio previews
M.TAG = "RarityVfx"
M.ORBIT_TAG = "RarityVfxOrbit"
M.CYCLE_TAG = "RarityVfxCycle" -- part models with a timed cycle (neon / bursts / floats)
M.Root = script.Parent -- folder with the rarity templates (move both together, e.g. to ReplicatedStorage)

local LABEL_TO_FOLDER = {}
local function folderFor(r)
	if typeof(r) == "Instance" then return r end
	local cached = LABEL_TO_FOLDER[r]
	if cached and cached.Parent == M.Root then return cached end
	-- exact name first (so "Blackout_VarA" works), then key / rank — variant folders (attr VariantOf) only by exact name
	for _, f in M.Root:GetChildren() do
		if f:IsA("Folder") and f.Name == r then LABEL_TO_FOLDER[r] = f; return f end
	end
	for _, f in M.Root:GetChildren() do
		if f:IsA("Folder") and not f:GetAttribute("VariantOf") and (f:GetAttribute("Key") == r or f:GetAttribute("Rank") == r) then
			LABEL_TO_FOLDER[r] = f
			return f
		end
	end
	return nil
end
M.folderFor = folderFor

local function rankOf(r)
	local f = folderFor(r)
	return f and f:GetAttribute("Rank") or -1
end
M.rankOf = rankOf

local function scaleNS(seq, s)
	local kp = {}
	for _, p in seq.Keypoints do
		table.insert(kp, NumberSequenceKeypoint.new(p.Time, p.Value * s, p.Envelope * s))
	end
	return NumberSequence.new(kp)
end

local function cloneEmitter(e, s, rateMul)
	local c = e:Clone()
	c.Size = scaleNS(e.Size, s)
	c.Speed = NumberRange.new(e.Speed.Min * s, e.Speed.Max * s)
	c.Acceleration = e.Acceleration * s
	c.ZOffset = e.ZOffset * s
	c.Rate = e.Rate * rateMul
	if e:GetAttribute("Burst") then c:SetAttribute("Burst", e:GetAttribute("Burst") * math.clamp(rateMul, 0.5, 1.5)) end
	c.Archivable = M.ARCHIVABLE
	return c
end

local function liveCost(e, cycle)
	local life = (e.Lifetime.Min + e.Lifetime.Max) * 0.5
	local b = e:GetAttribute("Burst")
	if b then return b * life / math.max(life, cycle or 2) end
	return e.Rate * life
end

local DETAIL_SUFFIX = { "_Glow", "_Eyes", "_Ring1", "_Ring2", "_Accent" }
local function isDetail(n)
	for i, suf in DETAIL_SUFFIX do
		if n:sub(-#suf) == suf then return i end
	end
	return nil
end

-- split a part model's meshes into sides: "ArmL"/"ArmR"/... or "C" for single parts
local function sidesOf(partModel)
	local sides = {}
	for _, d in partModel:GetDescendants() do
		if d:IsA("MeshPart") and d.Transparency < 1 then
			local side = d.Name:match("_(%a+[LR])_") or d.Name:match("_(%a+[LR])$") or "C"
			sides[side] = sides[side] or { meshes = {}, details = {} }
			table.insert(sides[side].meshes, d)
			local di = isDetail(d.Name)
			if di then table.insert(sides[side].details, { part = d, pri = di }) end
		end
	end
	return sides
end

local function bboxOf(parts)
	local minV, maxV = Vector3.new(math.huge, math.huge, math.huge), Vector3.new(-math.huge, -math.huge, -math.huge)
	for _, p in parts do
		local cf, sz = p.CFrame, p.Size * 0.5
		for _, sx in { -1, 1 } do for _, sy in { -1, 1 } do for _, sz2 in { -1, 1 } do
			local w = cf:PointToWorldSpace(Vector3.new(sx * sz.X, sy * sz.Y, sz2 * sz.Z))
			minV = minV:Min(w); maxV = maxV:Max(w)
		end end end
	end
	return CFrame.new((minV + maxV) * 0.5), maxV - minV
end

local function anyAnchored(parts)
	for _, p in parts do if p.Anchored then return true end end
	return false
end

local function fxPart(name, size, cf, anchored, weldTo)
	local v = Instance.new("Part")
	v.Name = name
	v.Transparency = 1
	v.CanCollide = false; v.CanQuery = false; v.CanTouch = false; v.CastShadow = false
	v.Massless = true
	v.Archivable = M.ARCHIVABLE
	v.Anchored = anchored
	v.Size = size
	v.CFrame = cf
	if not anchored and weldTo then
		local w = Instance.new("WeldConstraint"); w.Part0 = v; w.Part1 = weldTo; w.Parent = v
	end
	CollectionService:AddTag(v, M.TAG)
	return v
end

-- one invisible volume part per side (shared by all layers on that side)
local function getVolume(partModel, sideName, side)
	local name = "RVfxVolume_" .. sideName
	local v = partModel:FindFirstChild(name)
	local cf, size = bboxOf(side.meshes)
	if not v then
		v = fxPart(name, size * 0.92, cf, anyAnchored(side.meshes), side.meshes[1])
		v.Parent = partModel
	end
	return v, size
end

local NEON_TAG = "RarityVfxNeon"
function M.clear(model)
	for _, d in model:GetDescendants() do
		if d:IsA("BasePart") and d:GetAttribute("RVfxC0") then
			d.Color = d:GetAttribute("RVfxC0")
			d:SetAttribute("RVfxC0", nil)
			CollectionService:RemoveTag(d, NEON_TAG)
		end
	end
	for _, d in model:GetDescendants() do
		if d.Parent and CollectionService:HasTag(d, M.TAG) then d:Destroy() end
	end
	for _, d in { model, table.unpack(model:GetDescendants()) } do
		if d:IsA("Model") and CollectionService:HasTag(d, M.CYCLE_TAG) then
			CollectionService:RemoveTag(d, M.CYCLE_TAG)
			d:SetAttribute("RVfxCycle", nil); d:SetAttribute("RVfxPhase", nil); d:SetAttribute("RVfxNeon", nil); d:SetAttribute("RVfxNeonColor", nil)
		end
	end
end

-- apply one rarity effect to one part model. Returns { cost = live particles, rank = n }
function M.applyPart(partModel, rarity, opts)
	opts = opts or {}
	local f = folderFor(rarity)
	if not f then return { cost = 0, rank = -1 } end
	local rateMul = opts.rateMul or 1
	local cost = 0
	local sides = sidesOf(partModel)
	local nSides = 0
	for _ in sides do nSides += 1 end
	local lightLeft = opts.light
	local cycle = f:GetAttribute("Cycle")
	local onceDone = {}
	-- deterministic side order (largest first) so "Once" layers land on the biggest side
	local order = {}
	for sideName, side in sides do
		local _, sz = bboxOf(side.meshes)
		table.insert(order, { name = sideName, side = side, d = sz.Magnitude })
	end
	table.sort(order, function(a, b) return a.d > b.d end)
	for _, it in order do
		local sideName, side = it.name, it.side
		local vol, size = getVolume(partModel, sideName, side)
		local diag = size.Magnitude
		local s = math.clamp((diag / M.REF) ^ 0.75, 0.45, 3.2)
		local rm = rateMul * math.clamp(diag / M.REF, 0.6, 1.8) / math.max(1, nSides * 0.75)
		local function put(src, parent, sMul, rMul)
			for _, e in src:GetChildren() do
				if e:IsA("ParticleEmitter") then
					local c = cloneEmitter(e, s * (sMul or 1), rMul or rm)
					CollectionService:AddTag(c, M.TAG)
					c.Parent = parent
					cost += liveCost(c, cycle)
				end
			end
		end
		if f:FindFirstChild("Mesh") then put(f.Mesh, vol) end
		if opts.aura ~= false and f:FindFirstChild("Aura") then put(f.Aura, vol) end
		-- shells (extra emission volumes)
		for _, sh in f:GetChildren() do
			if sh:IsA("Folder") and sh.Name:sub(1, 5) == "Shell" then
				local gate = sh:GetAttribute("Gate")
				local once = sh:GetAttribute("Once")
				local ok = not (gate == "aura" and opts.aura == false) and not (gate == "orbit" and opts.orbit == false)
				if once == "robot" and opts.first == false then ok = false end
				if once and onceDone[sh] then ok = false end
				if ok then
					onceDone[sh] = true
					local k = sh:GetAttribute("VolScale") or 1
					local useSize, useCF, useDiag = size, vol.CFrame, diag
					if once then -- whole part, not one side
						local all = {}
						for _, sd in sides do for _, m in sd.meshes do table.insert(all, m) end end
						useCF, useSize = bboxOf(all)
						useDiag = useSize.Magnitude
					end
					local shellSize = k <= 0 and Vector3.new(0.05, 0.05, 0.05) or useSize * k
					local p = fxPart("RVfx" .. sh.Name .. "_" .. sideName, shellSize, useCF, vol.Anchored, side.meshes[1])
					p.Parent = partModel
					local ss = sh:GetAttribute("Linear") and (useDiag / M.REF) / s or ((math.clamp((useDiag / M.REF) ^ 0.75, 0.45, 3.2)) / s)
					put(sh, p, ss, once and rateMul or rm)
					if once then -- signature layer: exempt from the robot budget, show it at once
						for _, c in p:GetChildren() do
							if c:IsA("ParticleEmitter") then
								c:SetAttribute("NoBudget", true)
								if c.Rate > 0 and c.Rate < 2 then c:Emit(1) end
							end
						end
					end
				end
			end
		end
		-- details: top-priority detail meshes (max 2 per side), else the volume
		local det = f:FindFirstChild("Detail")
		if det and #det:GetChildren() > 0 then
			table.sort(side.details, function(a, b)
				if a.pri ~= b.pri then return a.pri < b.pri end
				return a.part.Size.Magnitude > b.part.Size.Magnitude
			end)
			local targets = {}
			for i = 1, math.min(2, #side.details) do table.insert(targets, side.details[i].part) end
			if #targets == 0 then targets = { vol } end
			for _, t in targets do
				for _, e in det:GetChildren() do
					if e:IsA("ParticleEmitter") then
						local c = cloneEmitter(e, s, rm / #targets)
						CollectionService:AddTag(c, M.TAG)
						c.Parent = t
						cost += liveCost(c, cycle)
					end
				end
			end
		end
		-- floating shards: prototypes placed on random points of the volume surface
		local fl = f:FindFirstChild("Float")
		if fl then
			local protos = {}
			for _, p in fl:GetChildren() do if p:IsA("BasePart") then table.insert(protos, p) end end
			local count = math.max(1, math.floor((fl:GetAttribute("Count") or 4) * math.clamp(diag / M.REF, 0.7, 1.6) / math.max(1, nSides * 0.75) + 0.5))
			local rng = Random.new(#partModel.Name * 31 + #sideName)
			local half = vol.Size * 0.5
			for i = 1, count do
				local proto = protos[(i - 1) % #protos + 1]
				local axis = rng:NextInteger(1, 3)
				local sign = rng:NextNumber() < 0.5 and -1 or 1
				if axis == 2 and sign < 0 then sign = 1 end -- not from the underside
				local local0 = Vector3.new(rng:NextNumber(-1, 1) * half.X, rng:NextNumber(-1, 1) * half.Y, rng:NextNumber(-1, 1) * half.Z)
				local n = Vector3.new(axis == 1 and sign or 0, axis == 2 and sign or 0, axis == 3 and sign or 0)
				local0 = Vector3.new(axis == 1 and sign * half.X or local0.X, axis == 2 and sign * half.Y or local0.Y, axis == 3 and sign * half.Z or local0.Z)
				local sh = proto:Clone()
				sh.Name = "RVfxShard"
				sh.Size = proto.Size * s * rng:NextNumber(0.75, 1.25)
				sh.Anchored = vol.Anchored; sh.CanCollide = false; sh.CanQuery = false; sh.CanTouch = false; sh.CastShadow = false; sh.Massless = true
				sh.Archivable = M.ARCHIVABLE
				local rot = CFrame.Angles(rng:NextNumber(0, 6.28), rng:NextNumber(0, 6.28), rng:NextNumber(0, 6.28))
				sh:SetAttribute("P0", local0); sh:SetAttribute("N", n)
				sh:SetAttribute("Dist", (fl:GetAttribute("Dist") or 0.6) * s * rng:NextNumber(0.7, 1.3))
				sh:SetAttribute("Lag", rng:NextNumber(0, 0.08))
				sh:SetAttribute("Spin", rng:NextNumber(-1, 1))
				local base = CFrame.new(local0) * rot
				sh:SetAttribute("Rot", rot)
				sh.CFrame = vol.CFrame * base
				for _, e in sh:GetDescendants() do
					if e:IsA("ParticleEmitter") then
						local c = cloneEmitter(e, s, 1); c.Parent = e.Parent; e:Destroy()
						cost += liveCost(c, cycle)
					end
				end
				local ov = Instance.new("ObjectValue"); ov.Name = "Center"; ov.Value = vol; ov.Parent = sh
				if not vol.Anchored then
					local w = Instance.new("Weld"); w.Name = "ShardWeld"; w.Part0 = vol; w.Part1 = sh; w.C0 = base; w.Parent = sh
				end
				CollectionService:AddTag(sh, M.TAG)
				sh.Parent = partModel
			end
		end
		-- orbit rigs
		local orb = f:FindFirstChild("Orbit")
		if orb and opts.orbit ~= false then
			local r = diag * 0.5 * (orb:GetAttribute("Radius") or 0.8)
			local op = Instance.new("Part")
			op.Name = "RVfxOrbit"
			op.Size = Vector3.new(0.1, 0.1, 0.1)
			op.Transparency = 1
			op.CanCollide = false; op.CanQuery = false; op.CanTouch = false; op.CastShadow = false; op.Massless = true
			op.Archivable = M.ARCHIVABLE
			op.Anchored = vol.Anchored
			op.CFrame = vol.CFrame * CFrame.Angles(math.rad(orb:GetAttribute("Tilt") or 0), 0, 0)
			op:SetAttribute("Spin", orb:GetAttribute("Spin") or 90)
			op:SetAttribute("Tilt", orb:GetAttribute("Tilt") or 0)
			op:SetAttribute("Phase", math.random() * 360)
			if not op.Anchored then
				local w = Instance.new("Weld"); w.Name = "OrbitWeld"; w.Part0 = vol; w.Part1 = op
				w.C0 = CFrame.Angles(math.rad(op:GetAttribute("Tilt")), 0, 0); w.Parent = op
			end
			local objVal = Instance.new("ObjectValue"); objVal.Name = "Center"; objVal.Value = vol; objVal.Parent = op
			for _, a in orb:GetChildren() do
				if a:IsA("Attachment") then
					local ca = Instance.new("Attachment")
					ca.Name = a.Name
					ca.Position = a.Position * r
					for _, e in a:GetChildren() do
						if e:IsA("ParticleEmitter") then
							local c = cloneEmitter(e, s, rateMul) -- orbit emitters are not split by size
							c.Parent = ca
							cost += liveCost(c, cycle)
						end
					end
					ca.Parent = op
				end
			end
			CollectionService:AddTag(op, M.TAG)
			CollectionService:AddTag(op, M.ORBIT_TAG)
			op.Parent = partModel
		end
		if lightLeft then
			local L = f:FindFirstChild("Light")
			if L then
				local c = L:Clone()
				c.Name = "RVfxLight"
				c.Range = math.min(L.Range * s, 16)
				c:SetAttribute("B0", c.Brightness)
				c.Archivable = M.ARCHIVABLE
				CollectionService:AddTag(c, M.TAG)
				c.Parent = vol
				lightLeft = false
			end
		end
	end
	-- timed cycle (neon power state, bursts, floating shards)
	if cycle then
		local neon = f:GetAttribute("Neon")
		if neon then
			for _, d in partModel:GetDescendants() do
				if d:IsA("BasePart") and d.Material == Enum.Material.Neon and not CollectionService:HasTag(d, M.TAG) then
					if not d:GetAttribute("RVfxC0") then d:SetAttribute("RVfxC0", d.Color) end
					CollectionService:AddTag(d, NEON_TAG)
				end
			end
		end
		local _, sz = partModel:GetBoundingBox()
		local cf = partModel:GetPivot()
		local wave = f:GetAttribute("Wave")
		local phase = wave and (-(cf.Position.Y) * wave) % 1 or math.random()
		partModel:SetAttribute("RVfxCycle", cycle)
		partModel:SetAttribute("RVfxPhase", phase)
		partModel:SetAttribute("RVfxNeon", neon)
		partModel:SetAttribute("RVfxNeonColor", f:GetAttribute("NeonColor"))
		CollectionService:AddTag(partModel, M.CYCLE_TAG)
	end
	return { cost = cost, rank = f:GetAttribute("Rank") or 0 }
end

-- whole robot: priority + budget.
-- rarities: { [partModel] = rarity }. Parts are processed rarest first (bigger parts first within a rarity).
-- Top `auraTop` DISTINCT rarities keep Aura layers, top `orbitTop` keep orbits, a single PointLight for the rarest.
-- If total live particles exceed opts.budget, every emitter's Rate is scaled down uniformly (floor 0.35).
function M.applyRobot(robot, rarities, opts)
	opts = opts or {}
	local budget = opts.budget or 140
	M.clear(robot)
	if not rarities then
		rarities = {}
		for _, m in robot:GetChildren() do
			if m:IsA("Model") and m:GetAttribute("Rarity") then rarities[m] = m:GetAttribute("Rarity") end
		end
	end
	local list = {}
	for m, r in rarities do
		local _, sz = m:GetBoundingBox()
		table.insert(list, { m = m, r = r, rank = rankOf(r), size = sz.Magnitude })
	end
	table.sort(list, function(a, b)
		if a.rank ~= b.rank then return a.rank > b.rank end
		return a.size > b.size
	end)
	local distinct, total, lightGiven, seen = {}, 0, false, {}
	for _, it in list do
		if it.rank >= 0 and not table.find(distinct, it.rank) then table.insert(distinct, it.rank) end
		local pos = table.find(distinct, it.rank) or 99
		local f = folderFor(it.r)
		local wantLight = (not lightGiven) and f ~= nil and f:FindFirstChild("Light") ~= nil
		local h = M.applyPart(it.m, it.r, {
			aura = pos <= (opts.auraTop or 2),
			orbit = pos <= (opts.orbitTop or 3),
			light = wantLight,
			first = f ~= nil and not seen[f],
		})
		if f then seen[f] = true end
		if wantLight then lightGiven = true end
		total += h.cost
	end
	if total > budget then
		local k = math.max(0.35, budget / total)
		for _, d in robot:GetDescendants() do
			if d:IsA("ParticleEmitter") and not d:GetAttribute("NoBudget") and (CollectionService:HasTag(d, M.TAG) or d:FindFirstAncestor("RVfxOrbit") or d:FindFirstAncestor("RVfxShard")) then
				d.Rate *= k
				if d:GetAttribute("Burst") then d:SetAttribute("Burst", d:GetAttribute("Burst") * k) end
			end
		end
		total *= k
	end
	return total
end

-- power curve for Neon = "cut": 1 on, 0 off, >1 reboot surge. u = 0..1 of the cycle
local STUTTER = { 1, 0, 1, 1, 0, 1, 0, 0, 1, 0 }
function M.power(u)
	if u < 0.50 then return 1 end
	if u < 0.62 then return STUTTER[math.floor((u - 0.5) / 0.12 * #STUTTER) + 1] or 0 end
	if u < 0.86 then return 0 end
	if u < 0.90 then return 1.8 end
	return 1 + 0.8 * (1 - (u - 0.9) / 0.1)
end
-- float offset 0..1: shards lift off fast, hover, snap back at 0.62, rest
local function floatK(u)
	if u < 0.18 then local t = u / 0.18; return 1 - (1 - t) ^ 3 end
	if u < 0.55 then return 1 + 0.12 * math.sin((u - 0.18) / 0.37 * math.pi) end
	if u < 0.62 then local t = (u - 0.55) / 0.07; return 1 - t * t end
	return 0
end
M.floatK = floatK

local DARK = Color3.fromRGB(14, 14, 22)
local WHITE = Color3.new(1, 1, 1)

-- Orbit + cycle driver (client / Studio edit preview)
local conn
local lastU = setmetatable({}, { __mode = "k" })
function M.startDriver()
	if conn then return end
	local t0 = os.clock()
	conn = RunService.Heartbeat:Connect(function()
		local t = os.clock() - t0
		for _, op in CollectionService:GetTagged(M.ORBIT_TAG) do
			if op.Parent then
				local spin = math.rad(op:GetAttribute("Spin") or 90)
				local rot = CFrame.Angles(math.rad(op:GetAttribute("Tilt") or 0), 0, 0)
					* CFrame.Angles(0, t * spin + math.rad(op:GetAttribute("Phase") or 0), 0)
				local w = op:FindFirstChild("OrbitWeld")
				if w then
					w.C0 = rot
				else
					local c = op:FindFirstChild("Center")
					if c and c.Value then op.CFrame = c.Value.CFrame * rot end
				end
			end
		end
		for _, pm in CollectionService:GetTagged(M.CYCLE_TAG) do
			if pm.Parent then
				local cyc = pm:GetAttribute("RVfxCycle") or 2
				local u = ((t / cyc) + (pm:GetAttribute("RVfxPhase") or 0)) % 1
				local prev = lastU[pm] or u
				lastU[pm] = u
				local mode = pm:GetAttribute("RVfxNeon")
				local pw = mode == "cut" and M.power(u) or 1
				for _, d in pm:GetDescendants() do
					if d:IsA("ParticleEmitter") then
						local b = d:GetAttribute("Burst")
						if b then
							local at = d:GetAttribute("BurstAt") or 0
							local crossed = (prev <= u and prev < at and u >= at) or (prev > u and (prev < at or u >= at))
							if crossed then d:Emit(math.max(1, math.floor(b + 0.5))) end
						end
						local pwd = d:GetAttribute("Powered")
						if pwd ~= nil then d.Enabled = (pw > 0.5) == pwd end
					elseif d:IsA("BasePart") then
						if CollectionService:HasTag(d, NEON_TAG) then
							local c0 = d:GetAttribute("RVfxC0")
							local tc = pm:GetAttribute("RVfxNeonColor") or WHITE
							if mode == "cut" then
								if pw <= 0 then d.Color = DARK
								elseif pw > 1 then d.Color = c0:Lerp(WHITE, math.clamp(pw - 1, 0, 1))
								else d.Color = c0 end
							elseif mode == "pulse" then
								d.Color = c0:Lerp(tc, 0.5 + 0.5 * math.sin(t * 2.2 + (pm:GetAttribute("RVfxPhase") or 0) * 6.28))
							elseif mode == "rift" then
								local k = floatK(u)
								d.Color = c0:Lerp(tc, math.clamp(k, 0, 1) * 0.85)
							end
						elseif d.Name == "RVfxShard" then
							local c = d:FindFirstChild("Center")
							local lag = d:GetAttribute("Lag") or 0
							local k = floatK((u - lag) % 1)
							local p0, n = d:GetAttribute("P0"), d:GetAttribute("N")
							local rot = d:GetAttribute("Rot") * CFrame.Angles(0, k * (d:GetAttribute("Spin") or 0) * 1.6, k * 0.6)
							local local_ = CFrame.new(p0 + n * (d:GetAttribute("Dist") or 0.6) * k) * rot
							local w = d:FindFirstChild("ShardWeld")
							if w then w.C0 = local_ elseif c and c.Value then d.CFrame = c.Value.CFrame * local_ end
						end
					elseif d:IsA("PointLight") and d.Name == "RVfxLight" then
						local b0 = d:GetAttribute("B0") or d.Brightness
						if mode == "cut" then d.Brightness = b0 * math.max(pw, 0.05)
						else d.Brightness = b0 * (0.8 + 0.2 * math.sin(t * 2.2)) end
					end
				end
			end
		end
	end)
end
function M.stopDriver()
	if conn then conn:Disconnect(); conn = nil end
end

return M
