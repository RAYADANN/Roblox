--!nonstrict
-- FxCards.SeekerMissile "Seeker Missile" — VFX batch 6 (owner: vfx, 04.11).
--   SeekerLaunch(kart, missile, target)  missile = server carrier part (hidden locally); target = kart Model, Vector3 or nil.
--                              Launch blast (fire + red ring), then a big white "smart" missile (parts: white body, black
--                              stepped nose, red Neon EYE, red bands, swept fins + red canards) rides the carrier. It BANKS
--                              into turns (roll from the yaw rate), leaves a wide white→red ribbon that twists with the bank,
--                              flame + smoke from the nozzle, and a thin flickering red laser from the eye to the target with
--                              a red dot on it. Within Missile.BlinkDist of the target the eye blinks white/red faster and
--                              faster with beeps. Carrier removed → missile gone (SeekerBoom covers it).
--   SeekerBoom(pos)            big D classic blast (×1.15 of the Fire Mine): huge white flash, star, fire, ring, 26 shards,
--                              debris, smoke, double shockwave, fire ring + scorch.
-- The lock-on frame is TargetLock (UI) — not drawn here. Visual only (coder-combat owns homing and the blast).
-- Templates (edit by hand in Studio): ReplicatedStorage.Assets.Vfx.V5.Seeker.{Missile, Fly, Launch, Boom}
--   Missile attrs: Scale, BankMax (deg), BankGain (deg of bank per deg/s of turn), BlinkDist, BlinkHz, FadeIn, EyeColor, BlinkColor
--   Fly — attachments with Offset in Missile-local space (+Z = back): Nozzle, Eye (Flare, Blink, EyeLight), RA/RB + Ribbon,
--         Laser (Beam eye→target), Dot (on the target)
-- Budget: ≈ 55 particles alive + 24 parts (local, BulkMoveTo) + 1 trail + 1 beam + 2 lights; boom ≈ 130 particles + 2 meshes.
local RunService = game:GetService("RunService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local T = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("FxTemplate"))
local STEP = RunService:IsRunning() and RunService.RenderStepped or RunService.Heartbeat
local MAX_LIFE = 12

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

	local function targetFn(t: any): (() -> Vector3?)
		if typeof(t) == "Vector3" then return function() return t end end
		if typeof(t) == "Instance" then
			local c = kit.chassisOf(t) or kit.partOf(t)
			if c then
				return function()
					if c.Parent and not (t:IsA("Model") and t:GetAttribute("Dead") == true) then return c.Position + Vector3.new(0, 0.6, 0) end
					return nil
				end
			end
		end
		return function() return nil end
	end

	local function finish(rec)
		if rec.done then return end
		rec.done = true
		recs[rec] = nil
		rec.model:Destroy()
		for _, e in rec.emitters do e.Enabled = false end
		for _, t in rec.trails do t.Enabled = false end
		for _, l in rec.lights do l.Enabled = false end
		if rec.laser then rec.laser:Destroy() end
		if rec.dotA then rec.dotA:Destroy() end
		if rec.tgtA then rec.tgtA:Destroy() end
		if rec.loop then rec.loop:Stop() end
		task.delay(1.2, function() rec.follower:Destroy() end)
	end

	local function step(dt)
		if workspace:GetAttribute("FxPause") then return end
		dt = math.max(dt, 1 / 240)
		local parts, cfs = {}, {}
		local now = os.clock()
		for rec in recs do
			local car = rec.carrier
			if not car.Parent or now - rec.t0 > MAX_LIFE then
				finish(rec)
			else
				local p = car.Position
				local mv = p - rec.pos
				if mv.Magnitude > 0.02 then
					local nh = rec.heading:Lerp(mv.Unit, math.clamp(dt * 18, 0, 1)).Unit
					-- bank: roll into the turn from the yaw rate (left turn → left wing down)
					local yawRate = math.deg(math.asin(math.clamp(rec.heading:Cross(nh).Y, -1, 1))) / dt
					local want = math.clamp(yawRate * rec.bankGain, -rec.bankMax, rec.bankMax)
					rec.bank += (want - rec.bank) * math.clamp(dt * 6, 0, 1)
					rec.heading = nh
				else
					rec.bank *= 1 - math.clamp(dt * 3, 0, 1)
				end
				rec.pos = p
				local base = CFrame.lookAt(p, p + rec.heading) * CFrame.Angles(0, 0, math.rad(rec.bank))
				rec.follower.CFrame = base
				local u = math.clamp((now - rec.t0) / rec.fadeIn, 0, 1)
				local sc = rec.scale * (0.4 + 0.6 * u)
				for i, d in rec.parts do
					local off = rec.offs[i]
					if sc ~= rec.lastScale then d.Size = rec.sizes[i] * sc end
					table.insert(parts, d)
					table.insert(cfs, base * (off.Rotation + off.Position * sc))
				end
				rec.lastScale = sc
				-- laser marker + blink
				local tp = rec.target()
				if tp and rec.laser then
					rec.tgtA.WorldPosition = tp
					rec.dotA.WorldPosition = tp
					rec.laser.Enabled = true
					local fl = 0.1 + math.random() * 0.35
					rec.laser.Transparency = NumberSequence.new(fl, math.min(fl + 0.3, 0.95))
				elseif rec.laser then
					rec.laser.Enabled = false
					rec.dotA.WorldPosition = Vector3.new(0, -1e4, 0)
				end
				if rec.eye then
					local d = tp and (tp - p).Magnitude or math.huge
					if d < rec.blinkDist then
						local k = 1 - d / rec.blinkDist -- 0 far … 1 at contact
						rec.phase += dt * rec.blinkHz * (1 + 2.5 * k)
						local on = (rec.phase % 1) < 0.5
						if on ~= rec.lit then
							rec.lit = on
							rec.eye.Color = on and rec.blinkColor or rec.eyeColor
							if on then
								if rec.blink then rec.blink:Emit(1) end
								rec.beeps += 1
								if rec.beeps % 2 == 1 then kit.sfx("RocketBeep", p, { vol = 0.45, pitch = 1.5 + k * 0.5 }) end
							end
						end
					elseif rec.lit then
						rec.lit = false
						rec.eye.Color = rec.eyeColor
					end
				end
			end
		end
		if #parts > 0 then workspace:BulkMoveTo(parts, cfs, Enum.BulkMoveMode.FireCFrameChanged) end
		if next(recs) == nil and conn then conn:Disconnect(); conn = nil end
	end

	local function SeekerLaunch(kart: Model?, missile: Instance?, target: any)
		local car = kit.partOf(missile)
		local tpl = T.get("Seeker", "Missile")
		if not (car and tpl and tpl:IsA("Model") and tpl.PrimaryPart) then return end
		local c = kit.chassisOf(kart)
		local look = c and c.CFrame.LookVector or car.CFrame.LookVector
		hide(missile)
		local m = tpl:Clone()
		local root = m.PrimaryPart
		local eyeC = tpl:GetAttribute("EyeColor")
		local blC = tpl:GetAttribute("BlinkColor")
		local rec = { carrier = car, t0 = os.clock(), pos = car.Position, heading = look, bank = 0, model = m,
			parts = {}, offs = {}, sizes = {}, emitters = {}, trails = {}, lights = {}, target = targetFn(target),
			scale = A(tpl, "Scale", 1) * kit.kartScale(kart), fadeIn = math.max(A(tpl, "FadeIn", 0.06), 0.01),
			bankMax = A(tpl, "BankMax", 55), bankGain = A(tpl, "BankGain", 0.35), blinkDist = A(tpl, "BlinkDist", 18),
			blinkHz = A(tpl, "BlinkHz", 9), phase = 0, lit = false, beeps = 0,
			eyeColor = typeof(eyeC) == "Color3" and eyeC or Color3.fromRGB(255, 30, 30),
			blinkColor = typeof(blC) == "Color3" and blC or Color3.new(1, 1, 1) }
		for _, d in m:GetDescendants() do
			if d:IsA("BasePart") then
				d.Anchored, d.CanCollide, d.CanQuery, d.CanTouch, d.CastShadow = true, false, false, false, false
				if d ~= root then
					table.insert(rec.parts, d)
					table.insert(rec.offs, root.CFrame:ToObjectSpace(d.CFrame))
					table.insert(rec.sizes, d.Size)
					if d.Name == "Eye" then rec.eye = d end
				end
			end
		end
		root:Destroy()
		m.Parent = kit.runtimeFolder()
		local fol = Instance.new("Part")
		fol.Name = "FxSeekerFollower"
		fol.Size = Vector3.one * 0.2
		fol.Transparency = 1
		fol.Anchored, fol.CanCollide, fol.CanQuery, fol.CanTouch = true, false, false, false
		fol.CFrame = CFrame.lookAt(car.Position, car.Position + look)
		fol.Parent = kit.runtimeFolder()
		rec.follower = fol
		local fly = T.get("Seeker", "Fly")
		if fly then
			local map = {}
			for _, x in fly:GetChildren() do
				if x:IsA("Attachment") and x.Name ~= "Dot" then
					local a = x:Clone()
					local off = a:GetAttribute("Offset")
					a.Position = typeof(off) == "Vector3" and off or Vector3.zero
					a.Parent = fol
					map[x] = a
					for _, e in a:GetChildren() do
						if e:IsA("ParticleEmitter") then
							if e.Name == "Blink" then rec.blink = e else e.Enabled = true; table.insert(rec.emitters, e) end
						elseif e:IsA("PointLight") then e.Enabled = true; table.insert(rec.lights, e) end
					end
				end
			end
			local rib = fly:FindFirstChild("Ribbon")
			if rib then
				local t = rib:Clone()
				t.Attachment0, t.Attachment1 = map[rib.Attachment0], map[rib.Attachment1]
				t.Enabled = true
				t.Parent = fol
				table.insert(rec.trails, t)
			end
			local lz, dot = fly:FindFirstChild("Laser"), fly:FindFirstChild("Dot")
			local eyeA = map[fly:FindFirstChild("Eye")]
			if lz and eyeA then
				local ta = Instance.new("Attachment")
				ta.Name = "FxSeekerTarget"
				ta.Parent = workspace.Terrain
				local b = lz:Clone()
				b.Attachment0, b.Attachment1 = eyeA, ta
				b.Enabled = false
				b.Parent = fol
				rec.laser, rec.tgtA = b, ta
				local da = (dot and dot:Clone()) or Instance.new("Attachment")
				da.Name = "FxSeekerDot"
				da.Parent = workspace.Terrain
				da.WorldPosition = Vector3.new(0, -1e4, 0)
				for _, e in da:GetChildren() do if e:IsA("ParticleEmitter") then e.Enabled = true end end
				rec.dotA = da
			end
		end
		recs[rec] = true
		if not conn then conn = STEP:Connect(step) end
		local p = car.Position
		T.play(T.get("Seeker", "Launch"), CFrame.lookAt(p, p + look))
		kit.sfx("Whoosh", p, { vol = 0.9, pitch = 0.7 })
		kit.sfx("Explosion", p, { vol = 0.3, pitch = 1.7, maxLen = 0.3 })
		kit.sfx("RocketBeep", p, { vol = 0.5, pitch = 1.2 })
		rec.loop = kit.sfx("RocketLoop", fol, { vol = 0.5, pitch = 0.85, looped = true })
		if kit.isLocal(kart) then kit.shake(0.2) end
	end

	local function SeekerBoom(pos: Vector3?)
		if typeof(pos) ~= "Vector3" then return end
		for rec in recs do
			if (rec.pos - pos).Magnitude < 12 then finish(rec) end
		end
		T.play(T.get("Seeker", "Boom"), CFrame.new(pos), { floor = kit.floorAt(pos) })
		kit.sfx("Explosion", pos, { vol = 1, pitch = 0.85 })
		kit.sfx("Debris", pos, { vol = 0.5, pitch = 1 })
		kit.shake(0.5, pos)
	end

	return { SeekerLaunch = SeekerLaunch, SeekerBoom = SeekerBoom }
end
