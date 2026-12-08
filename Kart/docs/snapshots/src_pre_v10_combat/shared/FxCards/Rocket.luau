--!nonstrict
-- FxCards.Rocket "Rocket" — VFX batch 6 (owner: vfx, 04.11).
--   RocketFire(kart, rocket)   rocket = server carrier part (hidden locally). Launch blast at the carrier, then a BIG
--                              gunmetal rocket with a hazard-yellow nose and orange fins (HomingRockets body ×1.9) rides
--                              the carrier, nose along its travel, slowly rolling. Trail: D classic flame (dark body +
--                              glow), hot core, white stylised smoke + dark smoke, embers, a fire ribbon, light, engine loop.
--                              When the carrier is removed the rocket vanishes (RocketBoom covers it) and the smoke stays.
--   RocketBoom(pos, radius)    D classic explosion scaled to `radius` (default 6): white core, sunburst, fire orb, dark
--                              body + glow tongues, star, shards, debris, smoke, fire ring + shockwave on the floor, scorch.
-- Visual only (coder-combat owns flight and the blast).
-- Templates (edit by hand in Studio): ReplicatedStorage.Assets.Vfx.V5.Rocket.{Body, Launch, Trail, Boom}
--   Body  — Model of parts, PrimaryPart Root = centre, forward -Z; attrs Scale, Roll (deg/s), FadeIn (s)
--   Trail — attachments with Offset in Body-local space (+Z = back), Trail TA->TB
--   Boom  — base radius 6 (attr BaseRadius), all children ScaleWithRadius
-- Budget: ≈ 40 particles alive per rocket + 17 parts (local, BulkMoveTo) + 1 trail + 1 light; boom ≈ 90 particles + 1 mesh.
local RunService = game:GetService("RunService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local T = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("FxTemplate"))
local STEP = RunService:IsRunning() and RunService.RenderStepped or RunService.Heartbeat
local MAX_LIFE = 10

return function(kit)
	local function A(tpl, n, d) local v = tpl and tpl:GetAttribute(n); return type(v) == "number" and v or d end
	local recs = {}
	local conn = nil

	local function hide(inst: Instance)
		local list = inst:IsA("BasePart") and { inst } or {}
		for _, d in inst:GetDescendants() do
			if d:IsA("BasePart") then table.insert(list, d)
			elseif d:IsA("ParticleEmitter") or d:IsA("Trail") or d:IsA("Beam") then d.Enabled = false end
		end
		for _, p in list do p.LocalTransparencyModifier = 1 end
	end

	local function finish(rec)
		if rec.done then return end
		rec.done = true
		recs[rec] = nil
		rec.model:Destroy()
		for _, e in rec.emitters do e.Enabled = false end
		for _, t in rec.trails do t.Enabled = false end
		for _, l in rec.lights do l.Enabled = false end
		if rec.loop then rec.loop:Stop() end
		task.delay(1.2, function() rec.follower:Destroy() end) -- world-space smoke dies with its emitter
	end

	local function step(dt)
		if workspace:GetAttribute("FxPause") then return end
		local parts, cfs = {}, {}
		local now = os.clock()
		for rec in recs do
			local car = rec.carrier
			if not car.Parent or now - rec.t0 > MAX_LIFE then
				finish(rec)
			else
				local p = car.Position
				local mv = p - rec.pos
				if mv.Magnitude > 0.02 then rec.heading = rec.heading:Lerp(mv.Unit, math.clamp(dt * 25, 0, 1)).Unit end
				rec.pos = p
				rec.roll += rec.rollSpeed * dt
				local base = CFrame.lookAt(p, p + rec.heading)
				rec.follower.CFrame = base
				local u = math.clamp((now - rec.t0) / rec.fadeIn, 0, 1)
				local sc = rec.scale * (0.4 + 0.6 * u)
				local body = base * CFrame.Angles(0, 0, rec.roll)
				for i, d in rec.parts do
					local off = rec.offs[i]
					if sc ~= rec.lastScale then d.Size = rec.sizes[i] * sc end
					table.insert(parts, d)
					table.insert(cfs, body * (off.Rotation + off.Position * sc))
				end
				rec.lastScale = sc
			end
		end
		if #parts > 0 then workspace:BulkMoveTo(parts, cfs, Enum.BulkMoveMode.FireCFrameChanged) end
		if next(recs) == nil and conn then conn:Disconnect(); conn = nil end
	end

	local function RocketFire(kart: Model?, rocket: Instance?)
		local car = kit.partOf(rocket)
		local tpl = T.get("Rocket", "Body")
		if not (car and tpl and tpl:IsA("Model") and tpl.PrimaryPart) then return end
		local c = kit.chassisOf(kart)
		local look = c and c.CFrame.LookVector or car.CFrame.LookVector
		hide(rocket)
		local m = tpl:Clone()
		local root = m.PrimaryPart
		local rec = { carrier = car, t0 = os.clock(), pos = car.Position, heading = look, roll = 0, model = m,
			parts = {}, offs = {}, sizes = {}, emitters = {}, trails = {}, lights = {},
			rollSpeed = math.rad(A(tpl, "Roll", 240)), scale = A(tpl, "Scale", 1), fadeIn = math.max(A(tpl, "FadeIn", 0.06), 0.01) }
		for _, d in m:GetDescendants() do
			if d:IsA("BasePart") then
				d.Anchored, d.CanCollide, d.CanQuery, d.CanTouch, d.CastShadow = true, false, false, false, false
				if d ~= root then
					table.insert(rec.parts, d)
					table.insert(rec.offs, root.CFrame:ToObjectSpace(d.CFrame))
					table.insert(rec.sizes, d.Size)
				end
			end
		end
		root:Destroy()
		m.Parent = kit.runtimeFolder()
		local fol = Instance.new("Part")
		fol.Name = "FxRocketFollower"
		fol.Size = Vector3.one * 0.2
		fol.Transparency = 1
		fol.Anchored, fol.CanCollide, fol.CanQuery, fol.CanTouch = true, false, false, false
		fol.CFrame = CFrame.lookAt(car.Position, car.Position + look)
		fol.Parent = kit.runtimeFolder()
		rec.follower = fol
		local tr = T.get("Rocket", "Trail")
		if tr then
			local map = {}
			for _, x in tr:GetChildren() do
				if x:IsA("Attachment") then
					local a = x:Clone()
					local off = a:GetAttribute("Offset")
					a.Position = typeof(off) == "Vector3" and off or Vector3.zero
					a.Parent = fol
					map[x] = a
					for _, e in a:GetChildren() do
						if e:IsA("ParticleEmitter") then e.Enabled = true; table.insert(rec.emitters, e)
						elseif e:IsA("PointLight") then e.Enabled = true; table.insert(rec.lights, e) end
					end
				end
			end
			for _, x in tr:GetChildren() do
				if x:IsA("Trail") then
					local t = x:Clone()
					t.Attachment0, t.Attachment1 = map[x.Attachment0] or map[tr:FindFirstChild("TA")], map[x.Attachment1] or map[tr:FindFirstChild("TB")]
					t.Enabled = true
					t.Parent = fol
					table.insert(rec.trails, t)
				end
			end
		end
		recs[rec] = true
		if not conn then conn = STEP:Connect(step) end
		local p = car.Position
		T.play(T.get("Rocket", "Launch"), CFrame.lookAt(p, p + look))
		kit.sfx("Whoosh", p, { vol = 0.9, pitch = 0.85 })
		kit.sfx("Explosion", p, { vol = 0.3, pitch = 1.9, maxLen = 0.3 })
		rec.loop = kit.sfx("RocketLoop", fol, { vol = 0.45, looped = true })
		if kit.isLocal(kart) then kit.shake(0.18) end
	end

	local function RocketBoom(pos: Vector3?, radius: number?)
		if typeof(pos) ~= "Vector3" then return end
		local r = tonumber(radius) or 6
		local tpl = T.get("Rocket", "Boom")
		local base = A(tpl, "BaseRadius", 6)
		for rec in recs do -- the rocket that blew up: remove it this frame (server removal may come a tick later)
			if (rec.pos - pos).Magnitude < r + 4 then finish(rec) end
		end
		T.play(tpl, CFrame.new(pos), { floor = kit.floorAt(pos), scale = r / base })
		kit.sfx("Explosion", pos, { vol = 0.8, pitch = 1.05 })
		kit.sfx("Debris", pos, { vol = 0.35, pitch = 1.2 })
		kit.shake(0.35, pos)
	end

	return { RocketFire = RocketFire, RocketBoom = RocketBoom }
end
