--!nonstrict
-- FxCards.SawBoomerang "Saw Boomerang" — VFX batch 5 (owner: vfx, 04.11).
--   SawThrow(kart, saw: BasePart)   throw flash at the hood; a spinning steel saw disc with yellow teeth (model from parts)
--                                   follows the server carrier `saw` every frame (the carrier is hidden locally): flat,
--                                   tilted toward the camera behind, spin arcs on the tooth tips, a wide yellow path
--                                   trail (the flight arc), grinding sparks flying off the rim. When the carrier is
--                                   removed (caught / expired) the saw shrinks away with a small glint burst.
--   SawBounce(pos, normal?)         wall ricochet: flash, star, a cone of sparks along the normal (normal optional:
--                                   without it the cone points back along the saw's travel), ring, dust
--   SawHit(pos)                     impact on a kart: flash, slash burst, 30 sparks, metal scrap, ring, smoke
-- Visual only (coder-combat owns flight, bounces, return and hits).
-- Templates (edit by hand in Studio): ReplicatedStorage.Assets.Vfx.V5.SawBoomerang.{Saw, Fly, Throw, Bounce, Hit}
--   Saw — Model of parts, PrimaryPart Root = disc centre; attrs Spin (deg/s), Tilt (deg, toward the camera), Scale
--         (× kart Scale; disc Ø 6.3 studs at 1), Height (studs above the carrier), FadeIn (s). Spin arcs = Trails on Disc.
--   Fly — attachment Core (shower sparks, glints) + TA/TB + Trail Path, put on a local non-spinning follower
-- Budget: saw 36 parts (local, BulkMoveTo) + 3 trails + ≈ 25 particles; bounce ≈ 40, hit ≈ 50. Lights 1 per bounce/hit.
local RunService = game:GetService("RunService")
local Debris = game:GetService("Debris")
local TweenService = game:GetService("TweenService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local T = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("FxTemplate"))
local STEP = RunService:IsRunning() and RunService.RenderStepped or RunService.Heartbeat
local MAX_LIFE = 12

return function(kit)
	local saws = {} -- [rec] = true
	local conn = nil
	local function A(tpl, n, d) local v = tpl:GetAttribute(n); return type(v) == "number" and v or d end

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
		saws[rec] = nil
		for _, t in rec.trails do t.Enabled = false end
		for _, e in rec.emitters do e.Enabled = false end
		local p = rec.pos
		T.play(T.get("SawBoomerang", "Throw"), CFrame.lookAt(p, p + rec.heading), { scale = 0.55 })
		for i, d in rec.parts do
			TweenService:Create(d, TweenInfo.new(0.14, Enum.EasingStyle.Back, Enum.EasingDirection.In), { Size = d.Size * 0.05 }):Play()
		end
		task.delay(0.2, function() rec.model:Destroy() end)
		task.delay(0.6, function() rec.follower:Destroy() end)
	end

	local function step(dt)
		if workspace:GetAttribute("FxPause") then return end
		local parts, cfs = {}, {}
		local now = os.clock()
		for rec in saws do
			local car = rec.carrier
			if not car.Parent or now - rec.t0 > MAX_LIFE then
				finish(rec)
			else
				local p = car.Position + Vector3.new(0, rec.height, 0)
				local mv = Vector3.new(p.X - rec.pos.X, 0, p.Z - rec.pos.Z)
				if mv.Magnitude > 0.02 then
					rec.vel = mv / math.max(dt, 1 / 240)
					rec.heading = rec.heading:Lerp(mv.Unit, math.clamp(dt * 20, 0, 1))
				end
				rec.pos = p
				local h = rec.heading.Magnitude > 1e-3 and rec.heading.Unit or Vector3.zAxis
				local base = CFrame.lookAt(p, p + h)
				rec.follower.CFrame = base
				rec.ang += math.rad(rec.spin) * dt
				local u = math.clamp((now - rec.t0) / rec.fadeIn, 0, 1)
				local sc = rec.scale * (0.35 + 0.65 * u)
				local body = base * CFrame.Angles(math.rad(rec.tilt), 0, 0) * CFrame.Angles(0, rec.ang, 0)
				for i, d in rec.parts do
					local off = rec.offs[i]
					if sc ~= rec.lastScale then d.Size = rec.sizes[i] * sc end
					table.insert(parts, d)
					table.insert(cfs, body * (off.Rotation + off.Position * sc))
				end
				rec.lastScale = sc
				if not rec.trailsOn and u >= 1 then
					rec.trailsOn = true
					for _, t in rec.trails do t.Enabled = true end
				end
			end
		end
		if #parts > 0 then workspace:BulkMoveTo(parts, cfs, Enum.BulkMoveMode.FireCFrameChanged) end
		if next(saws) == nil and conn then conn:Disconnect(); conn = nil end
	end

	local function SawThrow(kart: Model?, saw: Instance?)
		local car = kit.partOf(saw)
		local tpl = T.get("SawBoomerang", "Saw")
		if not (car and tpl and tpl:IsA("Model") and tpl.PrimaryPart) then return end
		local c = kit.chassisOf(kart)
		local look = c and Vector3.new(c.CFrame.LookVector.X, 0, c.CFrame.LookVector.Z) or Vector3.zAxis
		look = look.Magnitude > 1e-3 and look.Unit or Vector3.zAxis
		hide(saw)
		local m = tpl:Clone()
		local root = m.PrimaryPart
		local rec = { carrier = car, t0 = os.clock(), pos = car.Position, heading = look, vel = Vector3.zero, ang = 0,
			parts = {}, offs = {}, sizes = {}, trails = {}, emitters = {}, model = m,
			spin = A(tpl, "Spin", 1500), tilt = A(tpl, "Tilt", 14), height = A(tpl, "Height", 0),
			scale = A(tpl, "Scale", 1) * kit.kartScale(kart), fadeIn = math.max(A(tpl, "FadeIn", 0.08), 0.01) }
		for _, d in m:GetDescendants() do
			if d:IsA("BasePart") then
				d.Anchored, d.CanCollide, d.CanQuery, d.CanTouch, d.CastShadow = true, false, false, false, false
				if d ~= root then
					table.insert(rec.parts, d)
					table.insert(rec.offs, root.CFrame:ToObjectSpace(d.CFrame))
					table.insert(rec.sizes, d.Size)
				end
			elseif d:IsA("Trail") then
				d.Enabled = false
				table.insert(rec.trails, d)
			end
		end
		root:Destroy()
		m.Parent = kit.runtimeFolder()
		-- non-spinning follower: path trail + sparks
		local fol = Instance.new("Part")
		fol.Name = "FxSawFollower"
		fol.Size = Vector3.one * 0.2
		fol.Transparency = 1
		fol.Anchored, fol.CanCollide, fol.CanQuery, fol.CanTouch = true, false, false, false
		fol.CFrame = CFrame.lookAt(car.Position, car.Position + look)
		fol.Parent = kit.runtimeFolder()
		rec.follower = fol
		local fly = T.get("SawBoomerang", "Fly")
		if fly then
			local map = {}
			for _, x in fly:GetChildren() do
				if x:IsA("Attachment") then
					local a = x:Clone()
					a.Parent = fol
					map[x] = a
					for _, e in a:GetChildren() do
						if e:IsA("ParticleEmitter") then e.Enabled = true; table.insert(rec.emitters, e) end
					end
				end
			end
			for _, x in fly:GetChildren() do
				if x:IsA("Trail") then
					local t = x:Clone()
					t.Attachment0, t.Attachment1 = map[x.Attachment0], map[x.Attachment1]
					t.Parent = fol
					t.Enabled = false
					table.insert(rec.trails, t)
				end
			end
		end
		saws[rec] = true
		if not conn then conn = STEP:Connect(step) end
		local from = c and (c.Position + look * (c.Size.Z * 0.5 + 1) + Vector3.new(0, 0.8, 0)) or car.Position
		T.play(T.get("SawBoomerang", "Throw"), CFrame.lookAt(from, from + look))
		kit.sfx("Whoosh", from, { vol = 0.8, pitch = 1.3 })
		kit.sfx("MGShot", from, { vol = 0.35, pitch = 0.6 })
		if kit.isLocal(kart) then kit.shake(0.1) end
	end

	local function nearest(pos: Vector3)
		local best, bd = nil, 20
		for rec in saws do
			local d = (rec.pos - pos).Magnitude
			if d < bd then best, bd = rec, d end
		end
		return best
	end

	local function SawBounce(pos: Vector3?, normal: Vector3?)
		if typeof(pos) ~= "Vector3" then return end
		local n = typeof(normal) == "Vector3" and normal.Magnitude > 1e-3 and normal.Unit or nil
		if not n then
			local rec = nearest(pos)
			n = rec and -rec.heading or Vector3.zAxis
		end
		T.play(T.get("SawBoomerang", "Bounce"), CFrame.lookAt(pos, pos + n))
		kit.sfx("WallHit", pos, { vol = 0.7, pitch = 1.6 })
		kit.sfx("HookHit", pos, { vol = 0.5, pitch = 1.9 })
		kit.shake(0.12, pos)
	end

	local function SawHit(pos: Vector3?)
		if typeof(pos) ~= "Vector3" then return end
		local rec = nearest(pos)
		local dir = rec and rec.heading or Vector3.zAxis
		T.play(T.get("SawBoomerang", "Hit"), CFrame.lookAt(pos, pos - dir), { floor = kit.floorAt(pos) })
		kit.sfx("HookHit", pos, { vol = 0.7, pitch = 1.3 })
		kit.sfx("KartBump", pos, { vol = 0.6, pitch = 1.4 })
		kit.shake(0.28, pos)
	end

	return { SawThrow = SawThrow, SawBounce = SawBounce, SawHit = SawHit }
end
