--!strict
-- Body (coder-crash v2): физика тела во время падения, каждый Heartbeat.
--   * Prepare: скользкие упругие коллайдеры (CrashConfig.Body*), ничего не Anchored, Massless только у коллайдеров.
--   * Gravity: часть гравитации снимаем импульсом (GravityScale) — полёт длиннее, как в езде.
--   * Tumble: торс у снега на скорости → подскок + перекат по ходу (ω = n×d · v/R) раз в TumbleInterval —
--     тело кувыркается вниз, а не едет плашмя; затухает к TumbleTime.
--   * Guard: потолок скорости + защита от пролёта сквозь склон на 200 studs/s (луч прошлое→текущее положение
--     торса; пересёк снег — возвращаем тело над точкой и отражаем нормальную скорость).
--   * Hits: скачок скорости торса/головы ≥ HitSpeed → список ударов (позиция, сила) для камеры и Fx.
local CrashConfig = require(script.Parent:WaitForChild("CrashConfig"))

local Body = {}
Body.__index = Body

export type Hit = { Pos: Vector3, Power: number }

export type Body = typeof(setmetatable(
	{} :: {
		Char: Model,
		Parts: { BasePart },
		Torso: BasePart,
		Pelvis: BasePart?,
		Head: BasePart?,
		Watch: { BasePart },
		Prev: { [BasePart]: Vector3 },
		LastPos: Vector3,
		Params: RaycastParams,
		T: number,
		Touched: boolean,
		LastHit: number,
		LastPop: number,
	},
	Body
))

function Body.Prepare(char: Model, colliders: { BasePart })
	local props = PhysicalProperties.new(
		0.7,
		CrashConfig.BodyFriction,
		CrashConfig.BodyElasticity,
		CrashConfig.BodyFrictionWeight,
		CrashConfig.BodyElasticityWeight
	)
	-- ГЛАВНАЯ причина «камня» (замер в Play 10.11): Humanoid R15 сам держит CanCollide = true у частей тела
	-- (и в Physics), даже если Crash их выключил. Они касались склона с трением пластика/снега 0.3 (вес 1) →
	-- торможение ≈ 0.3·196 ≈ 60 studs/s² — 45 studs/s гасло за ~0.8 с. Поэтому скользкими делаем И коллайдеры
	-- рига, И сами части тела.
	local list: { BasePart } = table.clone(colliders)
	for _, p in char:GetChildren() do
		if p:IsA("BasePart") then
			if #colliders == 0 and p.Name ~= "HumanoidRootPart" then
				p.CanCollide = true -- без рига столкновения ведут сами части тела
			end
			table.insert(list, p)
		end
	end
	for _, c in list do
		c.CustomPhysicalProperties = PhysicalProperties.new(
			if c.Massless then 0.7 else (c.CurrentPhysicalProperties.Density),
			props.Friction,
			props.Elasticity,
			props.FrictionWeight,
			props.ElasticityWeight
		)
	end
	for _, p in char:GetDescendants() do
		if p:IsA("BasePart") and p.Anchored then
			warn("[Crash] anchored part in ragdoll, unanchoring:", p:GetFullName())
			p.Anchored = false
		end
	end
end

function Body.new(char: Model, parts: { BasePart }): Body?
	local torso = char:FindFirstChild("UpperTorso") or char:FindFirstChild("HumanoidRootPart")
	if not (torso and torso:IsA("BasePart")) then
		return nil
	end
	local params = RaycastParams.new()
	params.FilterType = Enum.RaycastFilterType.Exclude
	params.FilterDescendantsInstances = { char }
	params.RespectCanCollide = true
	params.CollisionGroup = "Rider" -- Rider↔Rider не сталкиваются: лучи не видят доску и других райдеров
	local pelvis = char:FindFirstChild("LowerTorso")
	local head = char:FindFirstChild("Head")
	local watch: { BasePart } = { torso }
	if pelvis and pelvis:IsA("BasePart") then
		table.insert(watch, pelvis)
	end
	if head and head:IsA("BasePart") then
		table.insert(watch, head)
	end
	local self = setmetatable({
		Char = char,
		Parts = parts,
		Torso = torso,
		Pelvis = if pelvis and pelvis:IsA("BasePart") then pelvis else nil,
		Head = if head and head:IsA("BasePart") then head else nil,
		Watch = watch,
		Prev = {},
		LastPos = torso.Position,
		Params = params,
		T = 0,
		Touched = false,
		LastHit = -math.huge,
		LastPop = 0, -- первый подскок не раньше TumbleInterval (сначала — вылет по типу)
	}, Body)
	for _, p in watch do
		self.Prev[p] = p.AssemblyLinearVelocity
	end
	return self
end

-- Расстояние от торса до снега вниз (nil — дальше probe).
function Body.Ground(self: Body, probe: number): (number?, Vector3?)
	local r = workspace:Raycast(self.Torso.Position, Vector3.new(0, -probe, 0), self.Params)
	if r then
		return (self.Torso.Position - r.Position).Magnitude, r.Normal
	end
	return nil, nil
end

local function assemblyRoots(parts: { BasePart }): { BasePart }
	local seen: { [BasePart]: boolean } = {}
	local out = {}
	for _, p in parts do
		local r = p.AssemblyRootPart
		if r and not seen[r] then
			seen[r] = true
			table.insert(out, r)
		end
	end
	return out
end

function Body.Step(self: Body, dt: number): { Hit }
	self.T += dt
	local roots = assemblyRoots(self.Parts)
	-- лёгкая гравитация + потолок скорости
	local lift = workspace.Gravity * (1 - CrashConfig.GravityScale) * dt
	for _, r in roots do
		if lift > 0 then
			r:ApplyImpulse(Vector3.new(0, r.AssemblyMass * lift, 0))
		end
		local v = r.AssemblyLinearVelocity
		if v.Magnitude > CrashConfig.MaxSpeed then
			r.AssemblyLinearVelocity = v.Unit * CrashConfig.MaxSpeed
		end
	end
	self:Guard(roots)
	local dist, normal = self:Ground(CrashConfig.GroundProbe)
	if dist then
		self.Touched = true
	end
	if dist then
		self:Tumble(normal :: Vector3)
	end
	return self:Hits()
end

function Body.Tumble(self: Body, normal: Vector3)
	local fade = 1 - math.clamp(self.T / CrashConfig.TumbleTime, 0, 1)
	if fade <= 0 or self.T - self.LastPop < CrashConfig.TumbleInterval then
		return
	end
	local v = self.Torso.AssemblyLinearVelocity
	local along = v - normal * v:Dot(normal) -- скорость вдоль склона
	local speed = along.Magnitude
	if speed < CrashConfig.TumbleMinSpeed then
		return
	end
	self.LastPop = self.T
	local pop = math.clamp(speed * CrashConfig.TumblePopPerSpeed, CrashConfig.TumblePopMin, CrashConfig.TumblePopMax) * fade
	local spin = math.min(speed / CrashConfig.TumbleRadius, CrashConfig.TumbleMaxSpin) * (0.6 + 0.4 * fade)
	local w = normal:Cross(along.Unit) * spin
	local c = self.Torso.Position
	for _, p in self.Parts do
		if p.AssemblyRootPart == p then
			p.AssemblyLinearVelocity += normal * pop + w:Cross(p.Position - c)
			p.AssemblyAngularVelocity = w
		end
	end
	self.Prev[self.Torso] = self.Torso.AssemblyLinearVelocity -- свой толчок — не «удар»
	for _, p in self.Watch do
		self.Prev[p] = p.AssemblyLinearVelocity
	end
end

-- Пролёт сквозь склон: торс прошёл через твёрдое за кадр → вернуть тело на поверхность, отразить скорость.
function Body.Guard(self: Body, roots: { BasePart })
	local now = self.Torso.Position
	local delta = now - self.LastPos
	if delta.Magnitude > 0.5 then
		local r = workspace:Raycast(self.LastPos, delta, self.Params)
		if r and r.Normal:Dot(delta) < 0 then
			local fix = r.Position + r.Normal * 1.5 - now
			for _, p in self.Parts do
				if p.AssemblyRootPart == p then
					p.CFrame += fix
				end
			end
			for _, root in roots do
				local v = root.AssemblyLinearVelocity
				local into = v:Dot(r.Normal)
				if into < 0 then
					root.AssemblyLinearVelocity = v - r.Normal * into * (1 + CrashConfig.BodyElasticity)
				end
			end
			now = self.Torso.Position
		end
	end
	self.LastPos = now
end

function Body.Hits(self: Body): { Hit }
	local hits: { Hit } = {}
	local best: Hit? = nil
	for _, p in self.Watch do
		local v = p.AssemblyLinearVelocity
		local dv = (v - (self.Prev[p] or v)).Magnitude
		self.Prev[p] = v
		if dv >= CrashConfig.HitSpeed and (not best or dv > best.Power) then
			best = { Pos = p.Position, Power = dv }
		end
	end
	if best and self.T - self.LastHit >= CrashConfig.HitCooldown then
		self.LastHit = self.T
		table.insert(hits, best)
	end
	return hits
end

return Body
