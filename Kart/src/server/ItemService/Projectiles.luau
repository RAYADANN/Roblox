--!nonstrict
-- Projectiles: shared helpers + registry for card projectiles (harpoon, bowling ball, mines; bullets/beam/hammer/
-- meteors are simulated without a part). Moving bodies are server-owned unanchored parts driven by LinearVelocity
-- (smooth physics replication); hit tests are server-side segment-vs-chassis. Parts: workspace.Projectiles,
-- attributes Card, Owner, Target. Visual = template ReplicatedStorage.Assets.Cards.<cardId> (vfx) or a placeholder.
local PhysicsService = game:GetService("PhysicsService")
local RunService = game:GetService("RunService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Projectiles = {}
Projectiles.Round = nil -- RoundService (set by ItemService)

-- StreamingEnabled (vfx-integrator 04.11): a Persistent Model, not a Folder, so every carrier (rockets, mines, stubs…)
-- replicates to all clients at once whatever the distance; in a Folder new parts went through the streaming job and
-- the Fx remote overtook them (carrier = nil on the client, the projectile was invisible). See Shared.FxStream.
local folder = workspace:FindFirstChild("Projectiles")
if folder and not folder:IsA("Model") then
	folder:Destroy()
	folder = nil
end
folder = folder or Instance.new("Model")
folder.Name = "Projectiles"
folder.ModelStreamingMode = Enum.ModelStreamingMode.Persistent
folder.Parent = workspace
Projectiles.Folder = folder

-- "Item" collides only with the world: never with karts, riders, visuals or other items
if not PhysicsService:IsCollisionGroupRegistered("Item") then
	PhysicsService:RegisterCollisionGroup("Item")
end
for _, g in { "Kart", "KartVisual", "KartRider", "Item" } do
	if PhysicsService:IsCollisionGroupRegistered(g) then
		PhysicsService:CollisionGroupSetCollidable("Item", g, false)
	end
end

local params = RaycastParams.new()
params.FilterType = Enum.RaycastFilterType.Exclude
params.RespectCanCollide = true
params.CollisionGroup = "Item"
Projectiles.Params = params
local function refreshFilter()
	local list = { folder }
	for _, n in { "Karts", "ItemBoxes" } do
		local f = workspace:FindFirstChild(n)
		if f then
			table.insert(list, f)
		end
	end
	params.FilterDescendantsInstances = list
end
refreshFilter()
workspace.ChildAdded:Connect(refreshFilter)

local active = {} -- list of { Kind, Part, Owner, Born, Step(self, dt) -> boolean (keep) }
Projectiles.Active = active

function Projectiles.Add(p)
	p.Born = os.clock()
	table.insert(active, p)
	return p
end

function Projectiles.Clear()
	for _, p in active do
		p.Dead = true
		if p.Part then
			p.Part:Destroy()
		end
	end
	table.clear(active)
	folder:ClearAllChildren()
end

function Projectiles.Flat(v: Vector3): Vector3
	local f = Vector3.new(v.X, 0, v.Z)
	return f.Magnitude > 1e-3 and f.Unit or Vector3.new(0, 0, -1)
end

-- ground height under pos (nil over a pit / void)
function Projectiles.Ground(pos: Vector3, up: number?, down: number?): (number?, Vector3?)
	local r = workspace:Raycast(pos + Vector3.new(0, up or 5, 0), Vector3.new(0, -((up or 5) + (down or 40)), 0), params)
	if r then
		return r.Position.Y, r.Normal
	end
	return nil
end

function Projectiles.Cast(from: Vector3, to: Vector3): RaycastResult?
	local d = to - from
	if d.Magnitude < 1e-3 then
		return nil
	end
	return workspace:Raycast(from, d, params)
end

local function segDist(a: Vector3, b: Vector3, p: Vector3): number
	local ab = b - a
	local len2 = ab:Dot(ab)
	local t = len2 > 0 and math.clamp((p - a):Dot(ab) / len2, 0, 1) or 0
	return (a + ab * t - p).Magnitude
end
Projectiles.SegDist = segDist

-- living karts with a chassis
function Projectiles.Karts(): { { Kart: Model, Chassis: BasePart } }
	local out = {}
	local f = workspace:FindFirstChild("Karts")
	for _, k in f and f:GetChildren() or {} do
		local c = k:FindFirstChild("Chassis")
		if c and k:GetAttribute("Alive") == true and k:GetAttribute("Dead") ~= true then
			table.insert(out, { Kart = k, Chassis = c })
		end
	end
	return out
end

-- v7 hitbox: distance from a point to the kart's CHASSIS BOX (its real, rescaled Size). Before v7 a kart was a
-- 1.5-stud sphere around the chassis centre, which did not grow with the ×1.5 cars (chassis 5.85×1.8×9): shots that
-- visibly went through the nose / tail did nothing (Daniil 04.11 16:34 "my weapons deal no damage").
local function boxDist(c: BasePart, p: Vector3): number
	local l = c.CFrame:PointToObjectSpace(p)
	local h = c.Size * 0.5
	local q = Vector3.new(math.max(math.abs(l.X) - h.X, 0), math.max(math.abs(l.Y) - h.Y, 0), math.max(math.abs(l.Z) - h.Z, 0))
	return q.Magnitude
end
Projectiles.BoxDist = boxDist

-- the same, on the ground plane only (shadows / meteors: anything above or below the chassis counts as inside)
function Projectiles.FlatBoxDist(c: BasePart, p: Vector3): number
	return boxDist(c, Vector3.new(p.X, c.Position.Y, p.Z))
end

-- closest distance from segment a→b to the chassis box (sampled every ≤ 0.5 studs; steps are a few studs long)
local function segBoxDist(a: Vector3, b: Vector3, c: BasePart): number
	local len = (b - a).Magnitude
	local n = math.clamp(math.ceil(len / 0.5), 1, 32)
	local best = math.huge
	for i = 0, n do
		local d = boxDist(c, a:Lerp(b, i / n))
		if d < best then
			best = d
		end
	end
	return best
end
Projectiles.SegBoxDist = segBoxDist

-- first kart whose chassis box is within `radius` (projectile size + leeway, studs from the box surface) of the
-- segment a→b (skips `skip` and anything in `except`)
function Projectiles.HitKart(a: Vector3, b: Vector3, radius: number, skip: Model?, except: { [Model]: boolean }?): Model?
	local best, bd = nil, math.huge
	for _, e in Projectiles.Karts() do
		if e.Kart ~= skip and not (except and except[e.Kart]) then
			-- cheap reject first: far from the segment even counting the box's half-diagonal
			if segDist(a, b, e.Chassis.Position) < radius + e.Chassis.Size.Magnitude * 0.5 + 0.5 then
				local d = segBoxDist(a, b, e.Chassis)
				if d <= radius and d < bd then
					best, bd = e.Kart, d
				end
			end
		end
	end
	return best
end

-- nearest rival inside a half-angle cone around `dir` (flat), within range
function Projectiles.PickTarget(pos: Vector3, dir: Vector3, owner: Model?, halfConeDeg: number, range: number): Model?
	local best, bd = nil, range
	local cosMax = math.cos(math.rad(halfConeDeg))
	for _, e in Projectiles.Karts() do
		if e.Kart ~= owner then
			local to = e.Chassis.Position - pos
			local flat = Vector3.new(to.X, 0, to.Z)
			local dist = flat.Magnitude
			if dist > 1 and dist < bd and flat.Unit:Dot(dir) >= cosMax then
				best, bd = e.Kart, dist
			end
		end
	end
	return best
end

-- Aim assist (Daniil 03.11: "shot, hit, kill"): flat direction from `from` to where `target` will be when a
-- projectile of `speed` gets there (one refinement step is enough at these speeds)
function Projectiles.LeadDir(from: Vector3, target: Model, speed: number, keepY: boolean?): Vector3?
	local tc = target:FindFirstChild("Chassis") :: BasePart?
	if not tc then
		return nil
	end
	local v = tc.AssemblyLinearVelocity
	local vf = Vector3.new(v.X, 0, v.Z)
	local p = tc.Position
	for _ = 1, 2 do
		local t = math.min((p - from).Magnitude / math.max(speed, 1), 1.2)
		p = tc.Position + vf * t
	end
	local d = p - from
	if not keepY then
		d = Vector3.new(d.X, 0, d.Z)
	end
	return d.Magnitude > 1e-3 and d.Unit or nil
end

-- turn `dir` toward the target's lead point by at most maxDeg (homing); keeps dir if the target is behind/dead
function Projectiles.Home(dir: Vector3, from: Vector3, target: Model?, speed: number, maxDeg: number, keepY: boolean?): Vector3
	if not (target and target.Parent and target:GetAttribute("Dead") ~= true) or maxDeg <= 0 then
		return dir
	end
	local want = Projectiles.LeadDir(from, target, speed, keepY)
	if not want then
		return dir
	end
	local dot = math.clamp(dir:Dot(want), -1, 1)
	if dot < math.cos(math.rad(70)) then
		return dir -- passed it or it dodged hard: fly on
	end
	local ang = math.acos(dot)
	local maxA = math.rad(maxDeg)
	if ang <= maxA then
		return want
	end
	return dir:Lerp(want, maxA / ang).Unit
end

-- is `target` alive, in range and inside the half-angle cone around flat `dir`?
function Projectiles.InCone(pos: Vector3, dir: Vector3, target: Model, halfConeDeg: number, range: number): boolean
	local tc = target.Parent and target:GetAttribute("Dead") ~= true and target:FindFirstChild("Chassis")
	if not tc then
		return false
	end
	local to = tc.Position - pos
	local flat = Vector3.new(to.X, 0, to.Z)
	return flat.Magnitude > 1 and flat.Magnitude < range and flat.Unit:Dot(dir) >= math.cos(math.rad(halfConeDeg))
end

-- body part + LinearVelocity/AlignOrientation mover (server network owner)
function Projectiles.Mover(part: BasePart)
	local att = Instance.new("Attachment")
	att.Name = "Mover"
	att.Parent = part
	local lv = Instance.new("LinearVelocity")
	lv.Attachment0 = att
	lv.RelativeTo = Enum.ActuatorRelativeTo.World
	lv.VelocityConstraintMode = Enum.VelocityConstraintMode.Vector
	lv.MaxForce = 1e6
	lv.Parent = part
	local ao = Instance.new("AlignOrientation")
	ao.Mode = Enum.OrientationAlignmentMode.OneAttachment
	ao.Attachment0 = att
	ao.MaxTorque = 1e6
	ao.Responsiveness = 200
	ao.RigidityEnabled = false
	ao.Parent = part
	return function(vel: Vector3, look: Vector3, up: Vector3?)
		lv.VectorVelocity = vel
		if look.Magnitude > 1e-3 then
			ao.CFrame = CFrame.lookAt(Vector3.zero, look, up or Vector3.yAxis)
		end
	end
end

function Projectiles.Prepare(part: BasePart)
	for _, d in part:GetDescendants() do
		if d:IsA("BasePart") then
			d.CanCollide, d.CanTouch, d.CanQuery, d.Massless = false, false, false, true
			d.CollisionGroup = "Item"
			d.CastShadow = false
			d.Anchored = false
		end
	end
	part.CanCollide, part.CanTouch, part.CanQuery = false, false, false
	part.Anchored = false -- vfx templates may ship anchored: SetNetworkOwner would throw (rockets / black hole, 04.11)
	part.CollisionGroup = "Item"
	part.Massless = false
end

function Projectiles.Weld(root: BasePart, p: BasePart)
	local w = Instance.new("WeldConstraint")
	w.Part0, w.Part1 = root, p
	w.Parent = p
	p.Parent = root
end

-- clone Assets.Cards.<cardId> (a BasePart, or a Model with a PrimaryPart) as one root part; nil if none
function Projectiles.Template(cardId: string, cf: CFrame): BasePart?
	local assets = ReplicatedStorage:FindFirstChild("Assets")
	local cards = assets and assets:FindFirstChild("Cards")
	local tpl = cards and cards:FindFirstChild(cardId)
	if not tpl then
		return nil
	end
	local root: BasePart? = nil
	if tpl:IsA("BasePart") then
		root = tpl:Clone()
		root.CFrame = cf
	elseif tpl:IsA("Model") then
		local m = tpl:Clone()
		local pp = m.PrimaryPart or m:FindFirstChildWhichIsA("BasePart", true)
		if not pp then
			m:Destroy()
			return nil
		end
		m:PivotTo(cf)
		for _, d in m:GetDescendants() do
			if d:IsA("WeldConstraint") or d:IsA("Weld") then
				d:Destroy() -- re-welded to the root below (GetJoints does not work outside the workspace)
			end
		end
		for _, d in m:GetDescendants() do
			if d:IsA("BasePart") and d ~= pp then
				local w = Instance.new("WeldConstraint")
				w.Part0, w.Part1 = pp, d
				w.Parent = d
			end
		end
		for _, d in m:GetChildren() do
			if d ~= pp then
				d.Parent = pp
			end
		end
		pp.Parent = nil
		m:Destroy()
		root = pp
	end
	return root
end

-- make the projectile body: template if vfx made one, else the placeholder from `fallback(cf)`
function Projectiles.Body(cardId: string, cf: CFrame, fallback: (CFrame) -> BasePart): BasePart
	local ok, part = pcall(Projectiles.Template, cardId, cf)
	if not ok or not part then
		part = fallback(cf)
	end
	part.Name = cardId
	return part
end

function Projectiles.Damage(victim: Model, attacker: Model?, amount: number, card: string, opts: any?): (boolean, boolean)
	if not Projectiles.Round then
		return false, false
	end
	return Projectiles.Round.Damage(victim, attacker, amount, card, opts)
end

-- area blast (v5: rockets, black hole): `amount` to every living kart except `owner` whose chassis BOX is within
-- radius of pos (v7); `direct` is always included. Returns the karts that took the hit.
function Projectiles.Blast(pos: Vector3, radius: number, owner: Model?, amount: number, card: string, direct: Model?): { Model }
	local out = {}
	local attacker = owner and owner.Parent and owner or nil
	for _, e in Projectiles.Karts() do
		local k = e.Kart
		if k ~= owner and (k == direct or boxDist(e.Chassis, pos) <= radius) then
			local applied = Projectiles.Damage(k, attacker, amount, card, { Pos = pos })
			if applied then
				table.insert(out, k)
			end
		end
	end
	Projectiles.BlastMines(pos, radius, owner) -- v12: blasts set off barrels / hit placed objects in the radius
	return out
end

-- mines: bullets / frost shots / ball destroy a mine close to their path (GDD: shoot it down). Turrets live in the
-- same list (Kind "Turret"): Pop(true) takes a hit off their HP; `shooter` never hits his own turret.
Projectiles.Mines = {} :: { any }
function Projectiles.ShootMines(a: Vector3, b: Vector3, radius: number, shooter: Model?): boolean
	local hit = false
	for _, m in Projectiles.Mines do
		if m.Kind == "Turret" and shooter ~= nil and m.Owner == shooter then
			continue
		end
		if not m.Dead and m.Part and m.Part.Parent and segDist(a, b, m.Part.Position) < radius + (m.HitRadius or 0) then
			m.ShotAt = os.clock()
			m:Pop(true)
			hit = true
		end
	end
	return hit
end

-- v12: an area blast (Projectiles.Blast, BarrelBomb, Firework, LightningStorm) hits every placed object within radius
-- of pos: mines pop, barrels go off (chain), turrets / coils lose HitDamage. The owner's own placed objects
-- (Kind "Turret") are skipped, like ShootMines. An object the same projectile just shot (ShootMines on its path a
-- moment ago) is not hit twice.
function Projectiles.BlastMines(pos: Vector3, radius: number, owner: Model?)
	local now = os.clock()
	for _, m in table.clone(Projectiles.Mines) do
		if m.Dead or not (m.Part and m.Part.Parent) then
			continue
		end
		if m.Kind == "Turret" and owner ~= nil and (m.Owner == owner or (m.Owner and m.Owner.Name == owner.Name)) then
			continue
		end
		if now - (m.ShotAt or -1) < 0.05 then
			continue
		end
		if (m.Part.Position - pos).Magnitude < radius + (m.HitRadius or 0) then
			m.ShotAt = now
			m:Pop(true)
		end
	end
end

-- v12: keep at most `max` live placed objects of this card on the map (all owners): the oldest goes quietly
function Projectiles.CapPlaced(card: string, max: number)
	local live = {}
	for _, m in Projectiles.Mines do
		if not m.Dead and m.Card == card then
			table.insert(live, m)
		end
	end
	for i = 1, #live - max + 1 do
		live[i]:Pop(false)
	end
end

RunService.Heartbeat:Connect(function(dt)
	local i = 1
	while i <= #active do
		local p = active[i]
		local keep = not p.Dead and (p.Part == nil or p.Part.Parent ~= nil)
		if keep then
			local ok, res = pcall(p.Step, p, dt)
			if not ok then
				warn("[Card] step error", p.Kind, res)
				keep = false
			else
				keep = res
			end
		end
		if keep then
			i += 1
		else
			p.Dead = true
			if p.Part and p.Part.Parent then
				p.Part:Destroy()
			end
			table.remove(active, i)
		end
	end
	for j = #Projectiles.Mines, 1, -1 do
		if Projectiles.Mines[j].Dead then
			table.remove(Projectiles.Mines, j)
		end
	end
end)

return Projectiles
