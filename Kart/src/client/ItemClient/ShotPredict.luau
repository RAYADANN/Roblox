--!nonstrict
-- ShotPredict (client, game feel 04.11 — Daniil: "shooting and hits feel clunky"). The shot used to appear only after
-- the server echo (one full round trip). Now the press plays the local player's own shot IN THE SAME FRAME:
--   * instant cards (MachineGun, Shotgun, ChainLightning, RubberFist) — the same Fx call the server would send, with
--     the local muzzle / nose / lock target;
--   * charged cards (FrostCannon 0.25, LaserRifle 0.3, SpiritWave 0.6) — the charge starts now, the shot / beam on the
--     local clock after the designed charge;
--   * projectile cards (Rocket, SeekerMissile, SawBoomerang, BlackHole, BowlingBall, HomingRockets, ShadowClones,
--     FrostCannon ball) — the FxCards look rides a local GHOST carrier that flies the predicted path at once. When the
--     server's carrier replicates, the ghost is re-bound to it: it tracks the real carrier extrapolated by the network
--     lag (so it does not jump back), with the remaining error blended out in ~0.15 s; server carrier gone = ghost gone.
-- The late server copy of the same event for MY kart is eaten through Fx.RelayFilter (FIFO per event name, only
-- while a prediction is pending), so the shooter never sees a double. Everyone else sees the server events as before.
-- Damage, hits and explosions stay server-only (RocketBoom, CardHit, Damage… are never predicted).
-- ShotPredict.Try(kart, card, target) -> boolean: called by ItemClient right before Net.UseItem.Fire (Zap).
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local CardConfig = require(Shared:WaitForChild("CardConfig"))
local CardTarget = require(Shared:WaitForChild("CardTarget"))
local FxTemplate = require(Shared:WaitForChild("FxTemplate"))
local Fx = require(Shared:WaitForChild("Fx"))
local C = CardConfig.Cards

local ShotPredict = {}
ShotPredict.Enabled = true
ShotPredict.Debug = false -- prints predicted / eaten / bound events (or workspace attribute ShotPredictDebug = true)

local TUNE = {
	Window = 1.5, -- s after the expected server event a prediction still claims it (pings above this = a double)
	UnboundLife = 1.2, -- s a ghost flies without its server carrier, then fades (server refused the shot)
	BlendRate = 9, -- 1/s: error between ghost and lag-extrapolated server carrier decays as exp(-rate·t)
	MaxLead = 0.25, -- s: cap of the lag extrapolation along the server carrier's velocity
}

local player = Players.LocalPlayer

local function log(...)
	if ShotPredict.Debug or workspace:GetAttribute("ShotPredictDebug") == true then print("[ShotPredict]", ...) end
end

---------------------------------------------------------------------------------------------------
-- world helpers (same filters as the server: arena only, CanCollide respected)
---------------------------------------------------------------------------------------------------
local params = RaycastParams.new()
params.FilterType = Enum.RaycastFilterType.Exclude
params.RespectCanCollide = true
params.CollisionGroup = "Item"
local function refresh()
	local list = { FxTemplate.runtimeFolder() }
	for _, n in { "Karts", "Projectiles", "ItemBoxes" } do
		local f = workspace:FindFirstChild(n)
		if f then table.insert(list, f) end
	end
	params.FilterDescendantsInstances = list
end

local function cast(a: Vector3, b: Vector3): RaycastResult?
	local d = b - a
	if d.Magnitude < 1e-3 then return nil end
	return workspace:Raycast(a, d, params)
end

local function ground(pos: Vector3, up: number?, down: number?): number?
	local u = up or 5
	local r = workspace:Raycast(pos + Vector3.new(0, u, 0), Vector3.new(0, -(u + (down or 40)), 0), params)
	return r and r.Position.Y or nil
end

local function flat(v: Vector3): Vector3
	local f = Vector3.new(v.X, 0, v.Z)
	return f.Magnitude > 1e-3 and f.Unit or Vector3.new(0, 0, -1)
end

local function rotY(v: Vector3, deg: number): Vector3
	return CFrame.Angles(0, math.rad(deg), 0):VectorToWorldSpace(v)
end

-- Projectiles.LeadDir (server) copy: where the target will be when a bullet of `speed` gets there
local function leadDir(from: Vector3, target: Model, speed: number): Vector3?
	local tc = target:FindFirstChild("Chassis")
	if not (tc and tc:IsA("BasePart")) then return nil end
	local v = tc.AssemblyLinearVelocity
	local vf = Vector3.new(v.X, 0, v.Z)
	local p = tc.Position
	for _ = 1, 2 do
		local t = math.min((p - from).Magnitude / math.max(speed, 1), 1.2)
		p = tc.Position + vf * t
	end
	local d = p - from
	return d.Magnitude > 1e-3 and d.Unit or nil
end

local function inCone(pos: Vector3, dir: Vector3, target: Model, half: number, range: number): boolean
	local tc = target.Parent and target:GetAttribute("Dead") ~= true and target:FindFirstChild("Chassis")
	if not tc then return false end
	local to = tc.Position - pos
	local f = Vector3.new(to.X, 0, to.Z)
	return f.Magnitude > 1 and f.Magnitude < range and f.Unit:Dot(dir) >= math.cos(math.rad(half))
end

-- distance from segment a→b to a chassis box (sampled; enough for the visual hit list of the laser)
local function segBoxDist(a: Vector3, b: Vector3, c: BasePart): number
	local half = c.Size * 0.5
	local best = math.huge
	local len = (b - a).Magnitude
	local n = math.clamp(math.ceil(len / 0.5), 1, 2000)
	-- coarse skip: far from the centre line
	local ab = b - a
	local t = math.clamp((c.Position - a):Dot(ab) / math.max(ab:Dot(ab), 1e-6), 0, 1)
	if (a + ab * t - c.Position).Magnitude > half.Magnitude + 4 then return math.huge end
	local i0 = math.max(0, math.floor(t * n) - 24)
	local i1 = math.min(n, math.floor(t * n) + 24)
	for i = i0, i1 do
		local p = c.CFrame:PointToObjectSpace(a:Lerp(b, i / n))
		local q = Vector3.new(math.max(math.abs(p.X) - half.X, 0), math.max(math.abs(p.Y) - half.Y, 0), math.max(math.abs(p.Z) - half.Z, 0))
		best = math.min(best, q.Magnitude)
	end
	return best
end

---------------------------------------------------------------------------------------------------
-- pending predictions: the server copy of each predicted event is eaten (or binds the ghosts)
---------------------------------------------------------------------------------------------------
type Pending = { Name: string, Left: number, Due: number, OnServer: ((...any) -> ())? }
local pending: { Pending } = {}

local function expect(name: string, delay: number, count: number?, onServer: ((...any) -> ())?)
	table.insert(pending, { Name = name, Left = count or 1, Due = os.clock() + delay + TUNE.Window, OnServer = onServer })
end

local function myKart(): Model?
	local f = workspace:FindFirstChild("Karts")
	return f and f:FindFirstChild(tostring(player.UserId))
end

-- is this relayed event about MY kart? (BowlingRoll has no kart argument: the ball's Owner attribute)
local function mine(name: string, first: any): boolean
	local k = myKart()
	if not k then return false end
	if name == "BowlingRoll" then
		-- a ball that has not streamed in arrives as nil (Fx would draw nothing): claim it, seek() finds it by Owner
		return first == nil or (typeof(first) == "Instance" and first:GetAttribute("Owner") == k.Name)
	end
	return first == k
end

local function filter(name: string, ...): boolean
	if #pending == 0 then return false end
	local now = os.clock()
	for i = #pending, 1, -1 do
		if pending[i].Due < now or pending[i].Left <= 0 then table.remove(pending, i) end
	end
	for i, p in pending do
		if p.Name == name then
			if not mine(name, (...)) then return false end
			p.Left -= 1
			if p.Left <= 0 then table.remove(pending, i) end
			if p.OnServer then
				local ok, err = pcall(p.OnServer, ...)
				if not ok then warn("[ShotPredict] bind " .. name .. ": " .. tostring(err)) end
			end
			log("ate", name)
			return true
		end
	end
	return false
end

---------------------------------------------------------------------------------------------------
-- ghost carriers
---------------------------------------------------------------------------------------------------
type Ghost = { Part: BasePart, Vel: Vector3, Born: number, Server: BasePart?, Err: Vector3, Lead: number,
	SVel: Vector3, SLast: Vector3?, Hover: number? }
local ghosts: { [Ghost]: boolean } = {}
local stepConn: RBXScriptConnection? = nil

local function hideServer(inst: Instance)
	local list = inst:IsA("BasePart") and { inst } or {}
	for _, d in inst:GetDescendants() do
		if d:IsA("BasePart") then table.insert(list, d)
		elseif d:IsA("ParticleEmitter") or d:IsA("Trail") or d:IsA("Beam") then d.Enabled = false
		elseif d:IsA("Light") then d.Enabled = false end
	end
	for _, p in list do p.LocalTransparencyModifier = 1 end
end

local function kill(g: Ghost)
	ghosts[g] = nil
	if g.Part.Parent then g.Part:Destroy() end -- Parent nil = FxCards end the look exactly like a server removal
end

local function step(dt: number)
	local now = os.clock()
	for g in ghosts do
		local p = g.Part
		local pos = p.Position
		local s = g.Server
		if s then
			if not s.Parent then
				kill(g)
				continue
			end
			-- server carrier velocity: physics-replicated parts carry it; fall back to the frame delta
			local v = s.AssemblyLinearVelocity
			if v.Magnitude < 0.5 and g.SLast then v = (s.Position - g.SLast) / math.max(dt, 1 / 240) end
			g.SLast = s.Position
			g.SVel = g.SVel:Lerp(v, math.clamp(dt * 20, 0, 1))
			local target = s.Position + g.SVel * g.Lead
			local hit = cast(s.Position, target)
			if hit then target = hit.Position - (target - s.Position).Unit * 0.5 end
			g.Err *= math.exp(-TUNE.BlendRate * dt)
			local np = target + g.Err
			local look = g.SVel.Magnitude > 1 and g.SVel.Unit or s.CFrame.LookVector
			p.CFrame = CFrame.lookAt(np, np + look)
		else
			if now - g.Born > TUNE.UnboundLife then
				kill(g)
				continue
			end
			local np = pos + g.Vel * dt
			if g.Hover then -- ground-hugging carriers (rockets, saw, ball): keep the launch height over the floor
				local gy = ground(np, 4, 30)
				if gy then np = Vector3.new(np.X, np.Y + math.clamp(gy + g.Hover - np.Y, -1, 1) * math.min(dt * 10, 1), np.Z) end
			end
			local hit = g.Vel.Magnitude > 0.1 and cast(pos, np + g.Vel.Unit * 0.8)
			if hit and hit.Normal.Y < 0.55 then
				np = pos -- reached a wall: hold until the server says what happened (boom / bounce)
				g.Vel = Vector3.zero
			end
			p.CFrame = CFrame.lookAt(np, np + (g.Vel.Magnitude > 0.1 and g.Vel.Unit or p.CFrame.LookVector))
		end
	end
	if next(ghosts) == nil and stepConn then
		stepConn:Disconnect()
		stepConn = nil
	end
end

local function ghost(name: string, cf: CFrame, vel: Vector3, size: Vector3?, hover: number?): Ghost
	local part = Instance.new("Part")
	part.Name = "Ghost" .. name
	part.Size = size or Vector3.one
	part.Transparency = 1
	part.Anchored, part.CanCollide, part.CanQuery, part.CanTouch, part.CastShadow = true, false, false, false, false
	part.CFrame = cf
	part:SetAttribute("Card", name)
	part:SetAttribute("Ghost", true)
	local k = myKart()
	if k then part:SetAttribute("Owner", k.Name) end
	part.Parent = FxTemplate.runtimeFolder()
	local g: Ghost = { Part = part, Vel = vel, Born = os.clock(), Server = nil, Err = Vector3.zero, Lead = 0,
		SVel = vel, SLast = nil, Hover = hover }
	ghosts[g] = true
	if not stepConn then stepConn = RunService.RenderStepped:Connect(step) end
	return g
end

-- server carrier arrived: from now on the ghost tracks it (lag-extrapolated), the leftover error blends out
local claimed: { [Instance]: boolean } = setmetatable({}, { __mode = "k" }) :: any
local seek
local function bind(g: Ghost?, server: any)
	if not g or not ghosts[g] then return end
	if typeof(server) ~= "Instance" or not server:IsA("BasePart") or claimed[server] then
		-- StreamingEnabled: a remote argument that has not streamed in yet arrives as nil (measured in Play 04.11:
		-- every own Rocket). Find the carrier in workspace.Projectiles by Card + Owner instead.
		seek(g)
		return
	end
	claimed[server] = true
	hideServer(server)
	g.Server = server
	local v = server.AssemblyLinearVelocity
	if v.Magnitude < 1 then v = g.Vel end
	g.SVel = v
	local speed = v.Magnitude
	local ahead = g.Part.Position - server.Position
	g.Lead = speed > 1 and math.clamp(ahead:Dot(v.Unit) / speed, 0, TUNE.MaxLead) or 0
	g.Err = g.Part.Position - (server.Position + v * g.Lead)
	if g.Err.Magnitude > 25 then g.Err = Vector3.zero end -- way off (teleport, respawn): snap
	log("bound", g.Part.Name, ("lead %.3f err %.1f"):format(g.Lead, g.Err.Magnitude))
end

-- the carrier of ghost g: an unclaimed part in workspace.Projectiles with the same Card and Owner (nearest to the
-- ghost), now or as soon as it streams in (≤ SeekTime)
local SEEK_TIME = 1.0
seek = function(g: Ghost)
	local card, owner = g.Part:GetAttribute("Card"), g.Part:GetAttribute("Owner")
	local folder = workspace:FindFirstChild("Projectiles")
	if not (folder and card and owner) then return end
	local function fits(x: Instance): boolean
		return x:IsA("BasePart") and not claimed[x] and x:GetAttribute("Card") == card and x:GetAttribute("Owner") == owner
	end
	local best, bd = nil, 60
	for _, x in folder:GetChildren() do
		if fits(x) then
			local d = (x.Position - g.Part.Position).Magnitude
			if d < bd then best, bd = x, d end
		end
	end
	if best then
		bind(g, best)
		return
	end
	local conn
	conn = folder.ChildAdded:Connect(function(x)
		if fits(x) and ghosts[g] and not g.Server then
			conn:Disconnect()
			bind(g, x)
		end
	end)
	task.delay(SEEK_TIME, function()
		if conn.Connected then conn:Disconnect() end
	end)
end

---------------------------------------------------------------------------------------------------
-- per-card predictions (mirror ItemService/Cards/<id>.Fire start positions and speeds)
---------------------------------------------------------------------------------------------------
local function startAhead(c: BasePart, dir: Vector3, ahead: number, height: number): Vector3
	local s = c.Position + dir * ahead
	local gy = ground(s, 4, 20)
	return Vector3.new(s.X, (gy or (c.Position.Y - 1)) + height, s.Z)
end

local function fwdSpeed(c: BasePart, dir: Vector3): number
	return c.AssemblyLinearVelocity:Dot(dir)
end

local P = {}

function P.MachineGun(kart: Model, c: BasePart, aim: Model?)
	local cfg = C.MachineGun
	expect("MachineGunShot", cfg.Bullets * cfg.Interval, cfg.Bullets)
	task.spawn(function()
		local lock = aim
		for i = 1, cfg.Bullets do
			if not (kart.Parent and c.Parent and kart:GetAttribute("Dead") ~= true) then break end
			local from, fwd = CardConfig.Muzzle(c)
			local target = nil
			if lock and inCone(c.Position, fwd, lock, cfg.KeepConeDeg, cfg.Range) then
				target = lock
			else
				target = CardTarget.Pick("MachineGun", kart, c)
				lock = target
			end
			local speed = cfg.Speed + math.max(fwdSpeed(c, fwd), 0)
			local dir = (target and cfg.Lead and leadDir(from, target, speed)) or fwd
			Fx.MachineGunShot(kart, from, dir, speed)
			if i < cfg.Bullets then task.wait(cfg.Interval) end
		end
	end)
end

function P.Shotgun(kart: Model, c: BasePart)
	local cfg = C.Shotgun
	local _, fwd = CardConfig.Muzzle(c)
	local n, dirs = cfg.Pellets, {}
	for i = 1, n do
		local ang = (n > 1 and (-cfg.SpreadDeg + (i - 1) * (2 * cfg.SpreadDeg / (n - 1))) or 0)
			+ (math.random() * 2 - 1) * cfg.Jitter
		table.insert(dirs, rotY(fwd, ang))
	end
	expect("ShotgunFire", 0)
	Fx.ShotgunFire(kart, dirs, cfg.Range)
end

function P.Rocket(kart: Model, c: BasePart)
	local cfg = C.Rocket
	local dir = flat(c.CFrame.LookVector)
	local start = startAhead(c, dir, c.Size.Z * 0.5 + 2.5, cfg.Height)
	local speed = math.max(cfg.Speed, fwdSpeed(c, dir) + 20)
	local g = ghost("Rocket", CFrame.lookAt(start, start + dir), dir * speed, Vector3.new(1, 1, 2), cfg.Height)
	expect("RocketFire", 0, 1, function(_k, part) bind(g, part) end)
	Fx.RocketFire(kart, g.Part)
end

function P.SeekerMissile(kart: Model, c: BasePart, aim: Model?)
	local cfg = C.SeekerMissile
	local dir = flat(c.CFrame.LookVector)
	local h = cfg.Height or 2.4
	local start = startAhead(c, dir, c.Size.Z * 0.5 + 2.5, h)
	local speed = math.max(cfg.Speed, fwdSpeed(c, dir) + 20)
	local g = ghost("SeekerMissile", CFrame.lookAt(start, start + dir), dir * speed, Vector3.new(1, 1, 2), h)
	if aim then g.Part:SetAttribute("Target", aim.Name) end
	expect("SeekerLaunch", 0, 1, function(_k, part) bind(g, part) end)
	Fx.SeekerLaunch(kart, g.Part, aim)
end

function P.SawBoomerang(kart: Model, c: BasePart)
	local cfg = C.SawBoomerang
	local dir = flat(c.CFrame.LookVector)
	local start = startAhead(c, dir, c.Size.Z * 0.5 + 2.5, cfg.Height)
	local speed = math.max(cfg.Speed, fwdSpeed(c, dir) + 20)
	local g = ghost("SawBoomerang", CFrame.lookAt(start, start + dir), dir * speed, Vector3.one, cfg.Height)
	expect("SawThrow", 0, 1, function(_k, part) bind(g, part) end)
	Fx.SawThrow(kart, g.Part)
end

function P.BlackHole(kart: Model, c: BasePart)
	local cfg = C.BlackHole
	local dir = flat(c.CFrame.LookVector)
	local scale = kart:GetAttribute("ScaleMult") or 1
	local s = c.Position + dir * (5 * scale)
	local gy = ground(s)
	local start = Vector3.new(s.X, (gy or c.Position.Y) + cfg.Height, s.Z)
	local g = ghost("BlackHole", CFrame.lookAt(start, start + dir), dir * cfg.Speed, Vector3.one * 2, nil)
	expect("BlackHoleSpawn", 0, 1, function(_k, part) bind(g, part) end)
	Fx.BlackHoleSpawn(kart, g.Part)
end

function P.BowlingBall(kart: Model, c: BasePart)
	local cfg = C.BowlingBall
	local dir = flat(c.CFrame.LookVector)
	local scale = kart:GetAttribute("ScaleMult") or 1
	local r = cfg.Radius or 2.4
	local s = c.Position + dir * (5 * scale)
	local gy = ground(s)
	local start = Vector3.new(s.X, (gy or c.Position.Y) + r, s.Z)
	local speed = math.max(cfg.Speed, fwdSpeed(c, dir) + 15)
	local g = ghost("BowlingBall", CFrame.lookAt(start, start + dir), dir * speed, Vector3.one * r * 2, r)
	expect("BowlingRoll", 0, 1, function(part) bind(g, part) end)
	Fx.BowlingRoll(g.Part)
end

function P.HomingRockets(kart: Model, c: BasePart)
	local cfg = C.HomingRockets
	local fwd = flat(c.CFrame.LookVector)
	local speed = math.max(cfg.Speed, fwdSpeed(c, fwd) + 20)
	local scale = kart:GetAttribute("ScaleMult") or 1
	local right = fwd:Cross(Vector3.yAxis)
	local n = cfg.Count
	local list, parts = {}, {}
	for i = 1, n do
		local ang = n > 1 and (-cfg.SpreadDeg + (i - 1) * (2 * cfg.SpreadDeg / (n - 1))) or 0
		local dir = rotY(fwd, ang)
		local s = c.Position + fwd * (3.5 * scale) + right * (ang / cfg.SpreadDeg) * 1.2 * scale
		local gy = ground(s)
		local start = Vector3.new(s.X, (gy or c.Position.Y) + cfg.Height, s.Z)
		local g = ghost("HomingRockets", CFrame.lookAt(start, start + dir), dir * speed, Vector3.new(0.6, 0.6, 2), cfg.Height)
		list[i], parts[i] = g, g.Part
	end
	expect("RocketLaunch", 0, 1, function(_k, rockets)
		if type(rockets) ~= "table" then return end
		for i, g in list do bind(g, rockets[i]) end
	end)
	Fx.RocketLaunch(kart, parts)
end

function P.ShadowClones(kart: Model, c: BasePart)
	local cfg = C.ShadowClones
	local fwd = flat(c.CFrame.LookVector)
	local right = fwd:Cross(Vector3.yAxis)
	local n = cfg.Count
	local list, parts = {}, {}
	for i = 1, n do
		local ang = n > 1 and (-cfg.SpreadDeg + (i - 1) * (2 * cfg.SpreadDeg / (n - 1))) or 0
		local side = n > 1 and (ang / cfg.SpreadDeg) or 0
		local dir = rotY(fwd, ang)
		local start = c.Position + fwd * (c.Size.Z * 0.3) + right * side * c.Size.X * 0.9
		local g = ghost("ShadowClones", CFrame.lookAt(start, start + dir), dir * cfg.Speed, Vector3.one, nil)
		list[i], parts[i] = g, g.Part
	end
	expect("ShadowClonesSpawn", 0, 1, function(_k, clones)
		if type(clones) ~= "table" then return end
		for i, g in list do bind(g, clones[i]) end
	end)
	Fx.ShadowClonesSpawn(kart, parts)
end

function P.FrostCannon(kart: Model, c: BasePart)
	local cfg = C.FrostCannon
	local g: Ghost? = nil
	local early: any = nil -- server ball before the local one (clock jitter): bind it on creation
	expect("FrostCharge", 0)
	expect("FrostShot", cfg.ChargeTime, 1, function(_k, _from, _dir, orb)
		if g then bind(g, orb) else early = orb end
	end)
	Fx.FrostCharge(kart, cfg.ChargeTime)
	task.delay(cfg.ChargeTime, function()
		if not (c.Parent and kart:GetAttribute("Dead") ~= true) then return end
		local from, fwd = CardConfig.Muzzle(c)
		local speed = cfg.Speed + math.max(fwdSpeed(c, fwd), 0)
		g = ghost("FrostCannon", CFrame.lookAt(from, from + fwd), fwd * speed, Vector3.one * 1.6, nil)
		Fx.FrostShot(kart, from, fwd, g.Part)
		if early then bind(g, early) end
	end)
end

function P.LaserRifle(kart: Model, c: BasePart)
	local cfg = C.LaserRifle
	expect("LaserCharge", 0)
	expect("LaserFire", cfg.Charge)
	Fx.LaserCharge(kart)
	task.delay(cfg.Charge, function()
		if not (c.Parent and kart:GetAttribute("Dead") ~= true) then return end
		local a, dir = CardConfig.Muzzle(c, cfg.MuzzleExtra)
		local ray = cast(a, a + dir * cfg.Range)
		local b = ray and ray.Position or (a + dir * cfg.Range)
		local hits = {}
		for _, e in CardTarget.Karts() do
			if e.Kart ~= kart and segBoxDist(a, b, e.Chassis) <= cfg.HitRadius then table.insert(hits, e.Kart) end
		end
		Fx.LaserFire(kart, b, hits)
	end)
end

function P.SpiritWave(kart: Model, c: BasePart)
	local cfg = C.SpiritWave
	expect("SpiritWaveCharge", 0)
	expect("SpiritWaveBeam", cfg.Charge)
	Fx.SpiritWaveCharge(kart)
	task.delay(cfg.Charge, function()
		if not (c.Parent and kart:GetAttribute("Dead") ~= true) then return end
		Fx.SpiritWaveBeam(kart, cfg.Range, cfg.Width)
	end)
end

function P.RubberFist(kart: Model, _c: BasePart)
	expect("RubberFistLaunch", 0)
	Fx.RubberFistLaunch(kart, C.RubberFist.Range)
end

function P.ChainLightning(kart: Model, c: BasePart, aim: Model?)
	local cfg = C.ChainLightning
	local list = CardTarget.Karts()
	local first = aim or CardTarget.Pick("ChainLightning", kart, c, list)
	expect("ChainLightning", 0)
	if not first then
		local q = c.Position + flat(c.CFrame.LookVector) * cfg.Ahead
		local gy = ground(q, 6, 30)
		Fx.ChainLightning(kart, { Vector3.new(q.X, gy or (c.Position.Y - 1), q.Z) })
		return
	end
	-- same chain rule as Cards/ChainLightning.Chain (nearest to the previous link)
	local chain, used = { first }, { [first] = true }
	local last = first:FindFirstChild("Chassis")
	for _ = 1, cfg.Jumps do
		if not last then break end
		local best, bd, bc = nil, cfg.JumpRange, nil
		for _, e in list do
			local k = e.Kart
			if not used[k] and k ~= kart and k:GetAttribute("Invulnerable") ~= true then
				local d = e.Chassis.Position - last.Position
				local fl = Vector3.new(d.X, 0, d.Z).Magnitude
				if fl <= bd and math.abs(d.Y) < 30 then best, bd, bc = k, fl, e.Chassis end
			end
		end
		if not best then break end
		used[best] = true
		table.insert(chain, best)
		last = bc
	end
	Fx.ChainLightning(kart, chain)
end

---------------------------------------------------------------------------------------------------
-- gate: predict only what the server will accept (ItemService.Use checks), once per held card
---------------------------------------------------------------------------------------------------
local lastTry = 0
local spent: { [Model]: { Card: string, At: number } } = setmetatable({}, { __mode = "k" }) :: any
local watched: { [Model]: boolean } = setmetatable({}, { __mode = "k" }) :: any

function ShotPredict.Supports(card: string?): boolean
	return card ~= nil and P[card] ~= nil
end

function ShotPredict.Try(kart: Model, card: string, aim: Model?): boolean
	if not (ShotPredict.Enabled and P[card]) then return false end
	local c = kart:FindFirstChild("Chassis")
	if not (c and c:IsA("BasePart")) then return false end
	if workspace:GetAttribute("MatchPhase") ~= "Play" then return false end
	if kart:GetAttribute("Alive") ~= true or kart:GetAttribute("Dead") == true then return false end
	if kart:GetAttribute("Frozen") == true or kart:GetAttribute("Charging") == true then return false end
	local now = os.clock()
	if now - lastTry < CardConfig.UseCooldown + 0.02 then return false end
	local sp = spent[kart]
	if sp and sp.Card == card and now - sp.At < 1 then return false end -- fired it; the server's Card = "" is on its way
	if not watched[kart] then
		watched[kart] = true
		kart:GetAttributeChangedSignal("Card"):Connect(function() spent[kart] = nil end)
	end
	lastTry = now
	spent[kart] = { Card = card, At = now }
	-- the server re-validates the claimed lock; when it would not, it picks the same way (CardTarget.Pick)
	if aim and CardTarget.Supports(card) then
		aim = CardTarget.Validate(card, kart, c, aim) or CardTarget.Pick(card, kart, c)
	elseif CardTarget.Supports(card) then
		aim = CardTarget.Pick(card, kart, c)
	end
	refresh()
	local ok, err = pcall(P[card], kart, c, aim)
	if not ok then
		warn("[ShotPredict] " .. card .. ": " .. tostring(err))
		return false
	end
	log("predicted", card)
	return true
end

function ShotPredict.Start()
	Fx.RelayFilter = filter
end

return ShotPredict
