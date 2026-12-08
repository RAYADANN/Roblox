--!nonstrict
-- FxCards.BarrelBomb "Barrel Bomb" — VFX batch 7 (owner: vfx, 04.11). Common card, dropped behind the kart.
--   BarrelSpawn(model)        model = the server barrel object (Model or BasePart, hidden locally; pivot = anywhere on the
--                             barrel, the floor is found by a ray down). A red explosive barrel built from parts (ribs, a
--                             yellow-black hazard band, 4 "!" hazard diamonds, lid + bung, a red beacon) DROPS onto the floor
--                             (Barrel.DropTime, small hop) with a dust puff; then the beacon blinks (Barrel.BlinkHz) with a
--                             red glow + light.
--   BarrelBoom(pos, radius)   radius studs (default 10). Big D classic blast scaled to the radius: white core, sun flash,
--                             fireball (dark body LE 0 + glow), tongues, star, shards, red barrel chunks, smoke column,
--                             double shockwave + fire ring + scorch on the floor. The nearest barrel (within radius + 4)
--                             swells for a frame and bursts into flying staves / rims / lid / hazard plates (Debris model)
--                             that tumble, bounce on the floor, smoulder and fade.
--                             Removing the server barrel without BarrelBoom = a small fizzle (sinks + puff).
-- Visual only (no stun / slow). coder-combat owns placing, triggering and damage.
-- Templates (edit by hand): ReplicatedStorage.Assets.Vfx.V5.BarrelBomb.{Barrel, Idle, Spawn, Boom, Debris}
--   Barrel attrs: Scale, BlinkHz, DropTime, DropHeight, Swell        Boom attrs: BaseRadius (10)
--   Debris attrs: Count, Speed, Up, Gravity, Life, Spin, Bounce
-- Budget: barrel 44 local parts (static) + 1 light; boom ≈ 150 particles + 2 meshes + 12 debris parts (1.6 s).
local RunService = game:GetService("RunService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local T = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("FxTemplate"))
local STEP = RunService:IsRunning() and RunService.RenderStepped or RunService.Heartbeat

return function(kit)
	local function A(tpl, n, d) local v = tpl and tpl:GetAttribute(n); return type(v) == "number" and v or d end
	local recs = {} -- [server instance] = rec
	local chunks = {} -- flying debris
	local conn = nil

	local function hide(inst: Instance)
		local list = inst:IsA("BasePart") and { inst } or {}
		for _, d in inst:GetDescendants() do
			if d:IsA("BasePart") then table.insert(list, d)
			elseif d:IsA("ParticleEmitter") or d:IsA("Trail") or d:IsA("Beam") then d.Enabled = false end
		end
		for _, p in list do p.LocalTransparencyModifier = 1 end
	end
	local function groundCF(inst: Instance): CFrame?
		local cf
		if inst:IsA("Model") then cf = inst:GetPivot() elseif inst:IsA("BasePart") then cf = inst.CFrame end
		if not cf then return nil end
		local f = kit.floorAt(cf.Position)
		local look = Vector3.new(cf.LookVector.X, 0, cf.LookVector.Z)
		look = look.Magnitude > 1e-3 and look.Unit or Vector3.zAxis
		return CFrame.lookAt(f, f + look)
	end
	local function place(rec, cf: CFrame)
		local parts, cfs = {}, {}
		for i, d in rec.parts do
			local off = rec.offs[i]
			table.insert(parts, d)
			table.insert(cfs, cf * (off.Rotation + off.Position * rec.scale))
		end
		workspace:BulkMoveTo(parts, cfs, Enum.BulkMoveMode.FireCFrameChanged)
	end

	local function finishRec(inst, rec)
		recs[inst] = nil
		if rec.model then rec.model:Destroy() end
		if rec.follower then rec.follower:Destroy() end
	end

	-- flying barrel pieces (anchored, ballistic, bounce on the floor, fade)
	local function burstDebris(cf: CFrame, floorY: number, k: number)
		local tpl = T.get("BarrelBomb", "Debris")
		if not tpl then return end
		local kids = {}
		for _, x in tpl:GetChildren() do if x:IsA("BasePart") then table.insert(kids, x) end end
		if #kids == 0 then return end
		local n = math.floor(A(tpl, "Count", 12) + 0.5)
		local sp, up, g = A(tpl, "Speed", 40), A(tpl, "Up", 34), A(tpl, "Gravity", 110)
		local life, spin, bounce = A(tpl, "Life", 1.5), A(tpl, "Spin", 720), A(tpl, "Bounce", 0.32)
		for i = 1, n do
			local src = kids[(i - 1) % #kids + 1]
			local p = src:Clone()
			p.Anchored, p.CanCollide, p.CanQuery, p.CanTouch = true, false, false, false
			p.Size *= k
			local a = (i / n) * math.pi * 2 + math.random() * 0.5
			local dir = Vector3.new(math.cos(a), 0, math.sin(a))
			local p0 = cf.Position + dir * 1.2 * k + Vector3.new(0, (0.6 + math.random() * 2.6) * k, 0)
			p.CFrame = CFrame.new(p0) * CFrame.Angles(math.random() * 6.28, math.random() * 6.28, math.random() * 6.28)
			p.Parent = kit.runtimeFolder()
			local s = (0.6 + math.random() * 0.6) * math.sqrt(k)
			table.insert(chunks, {
				p = p, v = dir * sp * s + Vector3.new(0, up * (0.6 + math.random() * 0.7) * math.sqrt(k), 0),
				w = Vector3.new(math.random() - 0.5, math.random() - 0.5, math.random() - 0.5).Unit * math.rad(spin) * (0.5 + math.random()),
				t0 = os.clock(), life = life * (0.8 + math.random() * 0.4), g = g, floor = floorY, b = bounce, tr = p.Transparency,
			})
		end
	end

	local function step(dt)
		if workspace:GetAttribute("FxPause") then return end
		local now = os.clock()
		for inst, rec in recs do
			if not rec.booming and not inst.Parent then
				-- fizzle: sink + puff
				if not rec.fizzle then
					rec.fizzle = now
					T.play(T.get("BarrelBomb", "Spawn"), rec.cf, { floor = rec.cf.Position, scale = rec.scale * 0.7 })
				end
				local u = math.clamp((now - rec.fizzle) / 0.3, 0, 1)
				place(rec, rec.cf * CFrame.new(0, -u * u * 4.4 * rec.scale, 0))
				if u >= 1 then finishRec(inst, rec) end
			elseif rec.booming then
				local u = (now - rec.booming) / rec.swell
				if u >= 1 then finishRec(inst, rec)
				else
					-- swell: lift + inflate look (offsets pushed out)
					local parts, cfs = {}, {}
					local s = rec.scale * (1 + 0.22 * u)
					for i, d in rec.parts do
						local off = rec.offs[i]
						table.insert(parts, d)
						table.insert(cfs, rec.cf * (off.Rotation + off.Position * s))
					end
					workspace:BulkMoveTo(parts, cfs, Enum.BulkMoveMode.FireCFrameChanged)
				end
			else
				local t = now - rec.t0
				if not rec.landed then
					local u = math.clamp(t / rec.drop, 0, 1)
					local y = (1 - u * u) * rec.dropH
					if u >= 1 then
						local h = t - rec.drop
						if not rec.thud then
							rec.thud = true
							T.play(T.get("BarrelBomb", "Spawn"), rec.cf, { floor = rec.cf.Position, scale = rec.scale })
							kit.sfx("Land", rec.cf.Position, { vol = 0.6, pitch = 0.8 })
							kit.sfx("WallHit", rec.cf.Position, { vol = 0.35, pitch = 0.7 })
						end
						local hu = math.clamp(h / 0.2, 0, 1)
						y = math.sin(hu * math.pi) * 0.45 * rec.scale
						if hu >= 1 then
							rec.landed = true
							y = 0
							for _, e in rec.emitters do e.Enabled = e:GetAttribute("Blink") ~= true end
						end
					end
					place(rec, rec.cf * CFrame.new(0, y, 0) * CFrame.Angles(0, (1 - math.min(u, 1)) * 1.2, 0))
				else
					-- beacon blink
					local ph = (t * rec.hz) % 1
					local on = ph < 0.38
					if on ~= rec.on then
						rec.on = on
						if rec.lamp then
							rec.lamp.Color = on and rec.lampOn or rec.lampOff
							rec.lamp.Material = on and Enum.Material.Neon or Enum.Material.SmoothPlastic
						end
						for _, l in rec.lights do l.Enabled = on end
						if on then
							for _, e in rec.emitters do if e:GetAttribute("Blink") == true then e:Emit(1) end end
							if rec.ticks % 2 == 0 then kit.sfx("RocketBeep", rec.cf.Position, { vol = 0.18, pitch = 1.4 }) end
							rec.ticks += 1
						end
					end
				end
			end
		end
		for i = #chunks, 1, -1 do
			local c = chunks[i]
			local age = now - c.t0
			if age >= c.life or not c.p.Parent then
				if c.p.Parent then c.p:Destroy() end
				table.remove(chunks, i)
			else
				c.v -= Vector3.new(0, c.g * dt, 0)
				local pos = c.p.Position + c.v * dt
				local half = math.min(c.p.Size.X, c.p.Size.Y, c.p.Size.Z) * 0.5 + 0.1
				if pos.Y < c.floor + half and c.v.Y < 0 then
					pos = Vector3.new(pos.X, c.floor + half, pos.Z)
					c.v = Vector3.new(c.v.X * 0.55, -c.v.Y * c.b, c.v.Z * 0.55)
					c.w *= 0.5
					if not c.smOff then
						c.smOff = true
						for _, e in c.p:GetDescendants() do if e:IsA("ParticleEmitter") then e.Enabled = false end end
					end
				end
				local rot = c.p.CFrame.Rotation * CFrame.fromAxisAngle(c.w.Magnitude > 1e-4 and c.w.Unit or Vector3.yAxis, c.w.Magnitude * dt)
				c.p.CFrame = CFrame.new(pos) * rot
				local f = math.clamp((age - (c.life - 0.3)) / 0.3, 0, 1)
				if f > 0 then c.p.Transparency = c.tr + (1 - c.tr) * f end
			end
		end
		if next(recs) == nil and #chunks == 0 and conn then conn:Disconnect(); conn = nil end
	end
	local function run() if not conn then conn = STEP:Connect(step) end end

	local function BarrelSpawn(model: Instance?)
		if typeof(model) ~= "Instance" or recs[model] then return end
		local tpl = T.get("BarrelBomb", "Barrel")
		local cf = groundCF(model)
		if not (tpl and tpl:IsA("Model") and tpl.PrimaryPart and cf) then return end
		hide(model)
		local m = tpl:Clone()
		local root = m.PrimaryPart
		local sc = A(tpl, "Scale", 1)
		cf = cf * CFrame.Angles(0, math.random() * math.pi * 2, 0)
		local rec = { cf = cf, t0 = os.clock(), model = m, parts = {}, offs = {}, emitters = {}, lights = {}, scale = sc,
			drop = math.max(A(tpl, "DropTime", 0.32), 0.05), dropH = A(tpl, "DropHeight", 4) * sc, hz = A(tpl, "BlinkHz", 2.2),
			swell = math.max(A(tpl, "Swell", 0.06), 0.01), ticks = 0 }
		for _, d in m:GetDescendants() do
			if d:IsA("BasePart") then
				d.Anchored, d.CanCollide, d.CanQuery, d.CanTouch, d.CastShadow = true, false, false, false, false
				if d ~= root then
					d.Size *= sc
					table.insert(rec.parts, d)
					table.insert(rec.offs, root.CFrame:ToObjectSpace(d.CFrame))
				end
			end
		end
		root:Destroy()
		rec.lamp = m:FindFirstChild("Lamp")
		if rec.lamp then rec.lampOn = rec.lamp.Color; rec.lampOff = Color3.fromRGB(90, 20, 18) end
		place(rec, cf * CFrame.new(0, rec.dropH, 0))
		m.Parent = kit.runtimeFolder()
		local fol = Instance.new("Part")
		fol.Name = "FxBarrelFollower"
		fol.Size = Vector3.one * 0.2
		fol.Transparency = 1
		fol.Anchored, fol.CanCollide, fol.CanQuery, fol.CanTouch = true, false, false, false
		fol.CFrame = cf
		fol.Parent = kit.runtimeFolder()
		rec.follower = fol
		local idle = T.get("BarrelBomb", "Idle")
		if idle then
			for _, x in idle:GetChildren() do
				if x:IsA("Attachment") then
					local a = x:Clone()
					local off = a:GetAttribute("Offset")
					a.Position = (typeof(off) == "Vector3" and off or Vector3.zero) * sc
					a.Parent = fol
					for _, e in a:GetChildren() do
						if e:IsA("ParticleEmitter") then e.Enabled = false; table.insert(rec.emitters, e)
						elseif e:IsA("PointLight") then e.Enabled = false; table.insert(rec.lights, e) end
					end
				end
			end
		end
		recs[model] = rec
		run()
		kit.sfx("Whoosh", cf.Position, { vol = 0.35, pitch = 1.5, maxLen = 0.3 })
	end

	local function BarrelBoom(pos: Vector3?, radius: number?)
		if typeof(pos) ~= "Vector3" then return end
		local r = tonumber(radius) or 10
		local tpl = T.get("BarrelBomb", "Boom")
		local base = A(tpl, "BaseRadius", 10)
		local k = r / base
		local best, bd = nil, r + 4
		for inst, rec in recs do
			local d = (rec.cf.Position - pos).Magnitude
			if not rec.booming and d < bd then best, bd = inst, d end
		end
		local f = kit.floorAt(pos)
		local at = pos
		if best then
			local rec = recs[best]
			rec.booming = os.clock()
			for _, e in rec.emitters do e.Enabled = false end
			for _, l in rec.lights do l.Enabled = false end
			if rec.lamp then rec.lamp.Color = Color3.new(1, 1, 1); rec.lamp.Material = Enum.Material.Neon end
			at = rec.cf.Position + Vector3.new(0, 2 * rec.scale, 0)
			f = rec.cf.Position
		end
		T.play(tpl, CFrame.new(at), { floor = f, scale = k })
		task.delay(best and 0.05 or 0, function() burstDebris(CFrame.new(f), f.Y, math.clamp(k, 0.6, 1.6)) end)
		run()
		kit.sfx("Explosion", at, { vol = 1, pitch = 0.82 })
		kit.sfx("Debris", at, { vol = 0.55, pitch = 0.9 })
		kit.sfx("KartBreak", at, { vol = 0.35, pitch = 1.3 })
		kit.shake(0.55, at)
		local me = kit.localKart and kit.localKart()
		local mc = me and kit.chassisOf(me)
		if mc and (mc.Position - at).Magnitude < r * 2.5 then kit.screenFlash(Color3.fromRGB(255, 226, 170), 0.3, 0.16) end
	end

	return { BarrelSpawn = BarrelSpawn, BarrelBoom = BarrelBoom }
end
