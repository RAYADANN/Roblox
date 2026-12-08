--!nocheck
-- RarityVfx — thematic rarity effects for robot parts (Make a Robot). VFX artist, 26.11.2026.
-- Doc: docs/vfx_rarity_ladder.md. Templates: RobotRarityVFX/<RarityName> (Folder; attrs Key, Rank, Cost).
--   <Rarity>/Mesh    ParticleEmitters  -> cloned onto a per-side invisible "RVfxVolume" part sized to the side's mesh bbox
--   <Rarity>/Detail  ParticleEmitters  -> cloned into the side's detail meshes (*_Glow, *_Eyes, *_Ring1/2, *_Accent)
--   <Rarity>/Aura    ParticleEmitters  -> on the volume part, only for the robot's top-priority rarities
--   <Rarity>/Orbit   Folder(attrs Spin deg/s, Tilt deg, Radius x half-diag) of Attachments(+emitters), position in radius units
--   <Rarity>/Light   PointLight        -> max 1 per robot (highest rarity that has one)
-- All template numbers are authored for a reference side of diagonal REF studs; apply() rescales by real size,
-- so the robot x1.6 / Big / Huge scale is handled automatically (apply AFTER Model:ScaleTo, or re-apply after scaling).
-- API:
--   M.applyPart(partModel, rarity, opts) -> handle   rarity = key ("hacke") or label ("Hacked") or rank number
--      opts: { rateMul=1, aura=true, orbit=true, light=false }
--   M.applyRobot(robotModel, rarities, opts) -> handles   rarities: { [partModel]=rarity } (or nil: reads attr "Rarity")
--      opts: { budget = 140 (live particles; use ~50 for other players' robots), auraTop=2, orbitTop=3 }
--   M.clear(model)            removes everything apply created under model
--   M.startDriver()/stopDriver()  spins Orbit rigs (Heartbeat). Client-side only in game.
local CollectionService = game:GetService("CollectionService")
local RunService = game:GetService("RunService")

local M = {}
M.REF = 4.0
M.ARCHIVABLE = false -- set true only for saved Studio previews
M.TAG = "RarityVfx"
M.ORBIT_TAG = "RarityVfxOrbit"
M.Root = script.Parent -- folder with the rarity templates (move both together, e.g. to ReplicatedStorage)

local LABEL_TO_FOLDER = {}
local function folderFor(r)
	if typeof(r) == "Instance" then return r end
	if LABEL_TO_FOLDER[r] then return LABEL_TO_FOLDER[r] end
	for _, f in M.Root:GetChildren() do
		if f:IsA("Folder") and (f.Name == r or f:GetAttribute("Key") == r or f:GetAttribute("Rank") == r) then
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
	c.Archivable = M.ARCHIVABLE
	return c
end

local function liveCost(e)
	return e.Rate * (e.Lifetime.Min + e.Lifetime.Max) * 0.5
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

-- one invisible volume part per side (shared by all layers on that side)
local function getVolume(partModel, sideName, side)
	local name = "RVfxVolume_" .. sideName
	local v = partModel:FindFirstChild(name)
	local cf, size = bboxOf(side.meshes)
	if not v then
		v = Instance.new("Part")
		v.Name = name
		v.Transparency = 1
		v.CanCollide = false; v.CanQuery = false; v.CanTouch = false; v.CastShadow = false
		v.Massless = true
		v.Archivable = M.ARCHIVABLE
		v.Anchored = anyAnchored(side.meshes)
		v.Size = size * 0.92
		v.CFrame = cf
		if not v.Anchored then
			local w = Instance.new("WeldConstraint"); w.Part0 = v; w.Part1 = side.meshes[1]; w.Parent = v
		end
		CollectionService:AddTag(v, M.TAG)
		v.Parent = partModel
	end
	return v, size
end

function M.clear(model)
	for _, d in model:GetDescendants() do
		if d.Parent and CollectionService:HasTag(d, M.TAG) then d:Destroy() end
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
	for sideName, side in sides do
		local vol, size = getVolume(partModel, sideName, side)
		local diag = size.Magnitude
		local s = math.clamp((diag / M.REF) ^ 0.75, 0.45, 3.2)
		local rm = rateMul * math.clamp(diag / M.REF, 0.6, 1.8) / math.max(1, nSides * 0.75)
		local function put(folderName, parent)
			local src = f:FindFirstChild(folderName)
			if not src then return end
			for _, e in src:GetChildren() do
				if e:IsA("ParticleEmitter") then
					local c = cloneEmitter(e, s, rm)
					CollectionService:AddTag(c, M.TAG)
					c.Parent = parent
					cost += liveCost(c)
				end
			end
		end
		put("Mesh", vol)
		if opts.aura ~= false then put("Aura", vol) end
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
						cost += liveCost(c)
					end
				end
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
							cost += liveCost(c)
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
				c.Archivable = M.ARCHIVABLE
				CollectionService:AddTag(c, M.TAG)
				c.Parent = vol
				lightLeft = false
			end
		end
	end
	return { cost = cost, rank = f:GetAttribute("Rank") or 0 }
end

-- whole robot: priority + budget.
-- rarities: { [partModel] = rarity }. Parts are processed rarest first.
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
	for m, r in rarities do table.insert(list, { m = m, r = r, rank = rankOf(r) }) end
	table.sort(list, function(a, b) return a.rank > b.rank end)
	local distinct, total, lightGiven = {}, 0, false
	for _, it in list do
		if it.rank >= 0 and not table.find(distinct, it.rank) then table.insert(distinct, it.rank) end
		local pos = table.find(distinct, it.rank) or 99
		local f = folderFor(it.r)
		local wantLight = (not lightGiven) and f ~= nil and f:FindFirstChild("Light") ~= nil
		local h = M.applyPart(it.m, it.r, {
			aura = pos <= (opts.auraTop or 2),
			orbit = pos <= (opts.orbitTop or 3),
			light = wantLight,
		})
		if wantLight then lightGiven = true end
		total += h.cost
	end
	if total > budget then
		local k = math.max(0.35, budget / total)
		for _, d in robot:GetDescendants() do
			if d:IsA("ParticleEmitter") and (CollectionService:HasTag(d, M.TAG) or d:FindFirstAncestor("RVfxOrbit")) then
				d.Rate *= k
			end
		end
		total *= k
	end
	return total
end

-- Orbit driver (client / Studio edit preview)
local conn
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
	end)
end
function M.stopDriver()
	if conn then conn:Disconnect(); conn = nil end
end

return M
