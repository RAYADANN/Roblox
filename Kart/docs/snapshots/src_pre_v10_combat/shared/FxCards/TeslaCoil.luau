--!nonstrict
-- FxCards.TeslaCoil "Tesla Coil" — VFX batch 6 (owner: vfx, 04.11).
--   TeslaSpawn(model)          model = the server Tesla object (Model or BasePart, hidden locally; its pivot = ground
--                              centre). A Tesla coil built from parts (steel plinth with a hazard band, ceramic insulators,
--                              a copper helix on a dark rod, a steel toroid and a glowing Neon orb in a ForceField shell)
--                              RISES OUT OF THE FLOOR (Coil.RiseTime 0.5 s, overshoot) with a dust ring, debris, sparks and a
--                              floor ring; at the top the orb charges up (flash, ring, bolts). Then it idles: the orb pulses,
--                              crackles with small arcs (flipbook arcs + jagged mini-bolts to the toroid / the air every
--                              Coil.ArcEvery s), sparks on the coil, cyan light, a low hum.
--   TeslaZap(model, targetPos) targetPos = Vector3 or a kart Model. A big branching bolt (Chain Lightning look) from the orb to
--                              the target, orb discharge flash, the Chain Lightning hit + floor mark on the target.
--   TeslaEnd(model)            overload (orb swells and goes white, Coil.Overload 0.22 s) → burst of lightning, sparks,
--                              copper scrap, smoke; the coil tilts and sinks back into the floor (Coil.SinkTime).
--                              Removing the server model without TeslaEnd also plays the end.
-- Visual only (coder-combat owns placing, targets and timing).
-- Templates (edit by hand in Studio): ReplicatedStorage.Assets.Vfx.V5.TeslaCoil.{Coil, Idle, Spawn, Bolt, Arc, Zap, End}
--   Coil attrs: RiseTime, SinkTime, Pulse (Hz), ArcEvery (s), ArcReach (studs), OrbY (orb height), Scale, Overload (s)
--   Bolt / Arc — copies of ChainLightning.Bolt (same attrs: SegLen, Jitter, Flicker, Life, Fade, Branches, widths)
-- Budget: coil 125 parts (local, BulkMoveTo only while rising/sinking) + ≈ 35 particles idle + 1 light; zap ≈ 26 Neon
-- parts + 8 beams for 0.3 s + ≈ 70 particles (Chain hit); end ≈ 90 particles.
local RunService = game:GetService("RunService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local T = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("FxTemplate"))
local STEP = RunService:IsRunning() and RunService.RenderStepped or RunService.Heartbeat

return function(kit)
	local function A(tpl, n, d) local v = tpl and tpl:GetAttribute(n); return type(v) == "number" and v or d end
	local coils = {} -- [server instance] = rec (strong keys; removed on end)
	local conn = nil

	local function perp(dir: Vector3): (Vector3, Vector3)
		local u = math.abs(dir.Y) < 0.95 and Vector3.yAxis or Vector3.xAxis
		local a = dir:Cross(u).Unit
		return a, dir:Cross(a).Unit
	end

	-- jagged flickering bolt between two live points (same build as FxCards.ChainLightning, template-driven)
	local function bolt(name: string, fa: () -> Vector3, fb: () -> Vector3)
		local tpl = T.get("TeslaCoil", name)
		if not tpl then return end
		local coreT, glowT, haloT = tpl:FindFirstChild("Core"), tpl:FindFirstChild("Glow"), tpl:FindFirstChild("Halo")
		if not (coreT and glowT) then return end
		local segLen, jit = A(tpl, "SegLen", 3.2), A(tpl, "Jitter", 1.5)
		local flick, life, fade = A(tpl, "Flicker", 0.045), A(tpl, "Life", 0.3), A(tpl, "Fade", 0.12)
		local nBr, brLen = A(tpl, "Branches", 3), A(tpl, "BranchLen", 4.5)
		local cw, gw, hw = A(tpl, "CoreWidth", 0.22), A(tpl, "GlowWidth", 0.62), A(tpl, "HaloWidth", 3.4)
		local folder = Instance.new("Folder")
		folder.Name = "FxTeslaBolt"
		folder.Parent = kit.runtimeFolder()
		local pool, beams = {}, {}
		local function seg(i)
			local s = pool[i]
			if not s then
				s = { core = coreT:Clone(), glow = glowT:Clone() }
				s.core.Parent, s.glow.Parent = folder, folder
				s.gt = s.glow.Transparency
				pool[i] = s
			end
			return s
		end
		local function beam(i)
			local b = beams[i]
			if not b and haloT then
				local a0, a1 = Instance.new("Attachment"), Instance.new("Attachment")
				a0.Parent, a1.Parent = workspace.Terrain, workspace.Terrain
				local bm = haloT:Clone()
				bm.Attachment0, bm.Attachment1 = a0, a1
				bm.Parent = folder
				b = { a0 = a0, a1 = a1, bm = bm }
				beams[i] = b
			end
			return b
		end
		local used, usedB = 0, 0
		local function place(p0: Vector3, p1: Vector3, k: number, main: boolean)
			local L = (p1 - p0).Magnitude
			if L < 0.05 then return end
			used += 1
			local s = seg(used)
			local cf = CFrame.lookAt((p0 + p1) / 2, p1)
			s.core.Size = Vector3.new(cw * k, cw * k, L + cw * 0.5)
			s.glow.Size = Vector3.new(gw * k, gw * k, L + gw * 0.5)
			s.core.CFrame, s.glow.CFrame = cf, cf
			if main then
				usedB += 1
				local b = beam(usedB)
				if b then
					b.a0.WorldPosition, b.a1.WorldPosition = p0, p1
					b.bm.Width0, b.bm.Width1 = hw * k, hw * k
					b.bm.Enabled = true
				end
			end
		end
		local function rebuild(k: number)
			used, usedB = 0, 0
			local a, b = fa(), fb()
			local d = b - a
			local L = d.Magnitude
			if L < 0.1 then return end
			local dir = d / L
			local u, v = perp(dir)
			local n = math.max(3, math.floor(L / segLen + 0.5))
			local pts = { a }
			for i = 1, n - 1 do
				local t = i / n
				local r = jit * math.sin(t * math.pi) * (0.5 + math.random() * 0.5)
				local ang = math.random() * math.pi * 2
				table.insert(pts, a + d * t + (u * math.cos(ang) + v * math.sin(ang)) * r)
			end
			table.insert(pts, b)
			for i = 1, #pts - 1 do place(pts[i], pts[i + 1], k, true) end
			for _ = 1, nBr do
				local j = math.random(2, #pts - 1)
				local p = pts[j]
				local ang = math.random() * math.pi * 2
				local side = (u * math.cos(ang) + v * math.sin(ang))
				local q1 = p + (dir * 0.6 + side).Unit * brLen * (0.5 + math.random() * 0.3)
				local q2 = q1 + (dir * 0.3 + side + (u * math.random() - v * math.random()) * 0.6).Unit * brLen * 0.45
				place(p, q1, 0.7, false)
				place(q1, q2, 0.45, false)
			end
			for i = used + 1, #pool do pool[i].core.Size, pool[i].glow.Size = Vector3.zero, Vector3.zero end
			for i = usedB + 1, #beams do beams[i].bm.Enabled = false end
		end
		local t0, nextJ = os.clock(), 0
		local cn
		cn = STEP:Connect(function()
			if workspace:GetAttribute("FxPause") then return end
			local t = os.clock() - t0
			if t >= life then
				cn:Disconnect()
				folder:Destroy()
				for _, b in beams do b.a0:Destroy(); b.a1:Destroy() end
				return
			end
			local k = t < life - fade and 1 or math.max((life - t) / fade, 0.05)
			if t >= nextJ then
				nextJ = t + flick
				rebuild(k)
			end
			for i = 1, used do pool[i].glow.Transparency = 1 - (1 - pool[i].gt) * k end
			for i = 1, usedB do beams[i].bm.Transparency = NumberSequence.new(1 - 0.75 * k) end
		end)
	end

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
		if inst:IsA("Model") then cf = inst:GetPivot()
		elseif inst:IsA("BasePart") then cf = inst.CFrame end
		if not cf then return nil end
		local f = kit.floorAt(cf.Position)
		local look = Vector3.new(cf.LookVector.X, 0, cf.LookVector.Z)
		look = look.Magnitude > 1e-3 and look.Unit or Vector3.zAxis
		return CFrame.lookAt(f, f + look)
	end

	local function orbPos(rec): Vector3
		return (rec.cf * CFrame.new(0, rec.orbY * rec.scale + rec.y, 0)).Position
	end

	local function place(rec, y: number, tilt: CFrame?)
		local parts, cfs = {}, {}
		local base = rec.cf * CFrame.new(0, y, 0) * (tilt or CFrame.identity)
		for i, d in rec.parts do
			local off = rec.offs[i]
			table.insert(parts, d)
			table.insert(cfs, base * (off.Rotation + off.Position * rec.scale))
		end
		workspace:BulkMoveTo(parts, cfs, Enum.BulkMoveMode.FireCFrameChanged)
	end

	local function easeBack(t: number): number -- 0..1 with a small overshoot
		local c1 = 1.4
		local x = t - 1
		return 1 + (c1 + 1) * x * x * x + c1 * x * x
	end

	local endCoil -- forward

	local function step(dt)
		if workspace:GetAttribute("FxPause") then return end
		local now = os.clock()
		for inst, rec in coils do
			local t = now - rec.t0
			if not rec.ending and (not inst.Parent) then
				endCoil(inst)
			elseif rec.ending then
				local e = now - rec.ending
				if e < rec.overload then -- orb swells and goes white
					local k = e / rec.overload
					rec.orb.Size = rec.orbSize * (1 + 0.7 * k)
					rec.halo.Size = rec.haloSize * (1 + 0.9 * k)
					rec.halo.Transparency = 0.78 - 0.45 * k
					rec.orb.Color = rec.orbColor:Lerp(Color3.new(1, 1, 1), k)
				else
					if not rec.popped then
						rec.popped = true
						rec.orb.Transparency, rec.shell.Transparency, rec.halo.Transparency = 1, 1, 1
						T.play(T.get("TeslaCoil", "End"), rec.cf, { floor = rec.cf.Position })
						kit.sfx("Explosion", orbPos(rec), { vol = 0.55, pitch = 1.6, maxLen = 0.6 })
						kit.sfx("Thunder", orbPos(rec), { vol = 0.6, pitch = 1.4, maxLen = 0.8 })
						kit.shake(0.2, orbPos(rec))
					end
					local s = math.clamp((e - rec.overload) / rec.sinkTime, 0, 1)
					rec.y = -s * s * rec.height
					place(rec, rec.y, CFrame.fromAxisAngle(rec.tiltAxis, math.rad(14) * s))
					if s >= 1 then
						coils[inst] = nil
						rec.model:Destroy()
						task.delay(0.6, function() rec.follower:Destroy() end)
					end
				end
			else
				-- rise
				if not rec.risen then
					local u = math.clamp(t / rec.riseTime, 0, 1)
					rec.y = u >= 1 and 0 or -(1 - easeBack(u)) * rec.height
					place(rec, rec.y)
					if u >= 1 then
						rec.y = 0
						rec.risen = true
						for _, e in rec.emitters do e.Enabled = true end
						for _, l in rec.lights do l.Enabled = true end
						kit.sfx("Thunder", orbPos(rec), { vol = 0.45, pitch = 1.6, maxLen = 0.6 })
						kit.sfx("Charge", orbPos(rec), { vol = 0.4, pitch = 2, maxLen = 0.35 })
						rec.hum = kit.sfx("BeamRumble", rec.follower, { vol = 0.22, pitch = 1.6, looped = true })
					end
				end
				-- orb pulse + discharge kick
				local kick = math.clamp(1 - (now - rec.kick) / 0.18, 0, 1)
				local pulse = 1 + 0.06 * math.sin(t * rec.pulse * math.pi * 2) + 0.3 * kick
				rec.orb.Size = rec.orbSize * pulse
				rec.halo.Size = rec.haloSize * (pulse + 0.1 * kick)
				rec.halo.Transparency = 0.78 - 0.08 * math.sin(t * rec.pulse * math.pi * 2) - 0.3 * kick
				-- mini arcs
				if rec.risen and now >= rec.nextArc then
					rec.nextArc = now + rec.arcEvery * (0.6 + math.random() * 0.8)
					local o = orbPos(rec)
					local a = math.random() * math.pi * 2
					local target
					if math.random() < 0.55 then -- to the toroid rim
						target = (rec.cf * CFrame.new(math.cos(a) * 1.75 * rec.scale, 8.75 * rec.scale, math.sin(a) * 1.75 * rec.scale)).Position
					else -- into the air
						local dir = Vector3.new(math.cos(a), 0.2 + math.random() * 0.8, math.sin(a)).Unit
						target = o + dir * rec.arcReach * (0.6 + math.random() * 0.4)
					end
					local from = o + (target - o).Unit * 1.1 * rec.scale
					bolt("Arc", function() return from end, function() return target end)
				end
			end
		end
		if next(coils) == nil and conn then conn:Disconnect(); conn = nil end
	end

	local function TeslaSpawn(model: Instance?)
		if typeof(model) ~= "Instance" or coils[model] then return end
		local tpl = T.get("TeslaCoil", "Coil")
		local cf = groundCF(model)
		if not (tpl and tpl:IsA("Model") and tpl.PrimaryPart and cf) then return end
		hide(model)
		local m = tpl:Clone()
		local root = m.PrimaryPart
		local sc = A(tpl, "Scale", 1)
		local rec = { cf = cf, t0 = os.clock(), model = m, parts = {}, offs = {}, emitters = {}, lights = {}, scale = sc,
			riseTime = math.max(A(tpl, "RiseTime", 0.5), 0.05), sinkTime = math.max(A(tpl, "SinkTime", 0.45), 0.05),
			overload = math.max(A(tpl, "Overload", 0.22), 0.01), pulse = A(tpl, "Pulse", 3), arcEvery = math.max(A(tpl, "ArcEvery", 0.2), 0.05),
			arcReach = A(tpl, "ArcReach", 4.5), orbY = A(tpl, "OrbY", 9.7), height = 12 * sc, y = -12 * sc, kick = 0, nextArc = 0,
			tiltAxis = Vector3.new(math.random() - 0.5, 0, math.random() - 0.5).Unit }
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
		rec.orb, rec.shell, rec.halo = m:FindFirstChild("Orb"), m:FindFirstChild("OrbShell"), m:FindFirstChild("Halo")
		if not (rec.orb and rec.shell and rec.halo) then m:Destroy(); return end
		rec.orbSize, rec.haloSize, rec.orbColor = rec.orb.Size, rec.halo.Size, rec.orb.Color
		-- the orb and halo are resized every frame: keep them out of the offset scale (they are spheres at the axis)
		place(rec, rec.y)
		m.Parent = kit.runtimeFolder()
		local fol = Instance.new("Part")
		fol.Name = "FxTeslaFollower"
		fol.Size = Vector3.one * 0.2
		fol.Transparency = 1
		fol.Anchored, fol.CanCollide, fol.CanQuery, fol.CanTouch = true, false, false, false
		fol.CFrame = cf
		fol.Parent = kit.runtimeFolder()
		rec.follower = fol
		local idle = T.get("TeslaCoil", "Idle")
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
		coils[model] = rec
		if not conn then conn = STEP:Connect(step) end
		T.play(T.get("TeslaCoil", "Spawn"), cf, { floor = cf.Position, scale = sc })
		kit.sfx("HammerSlam", cf.Position, { vol = 0.4, pitch = 1.5, maxLen = 0.5 })
		kit.sfx("Debris", cf.Position, { vol = 0.4, pitch = 1.3 })
	end

	local function TeslaZap(model: Instance?, targetPos: any)
		local rec = typeof(model) == "Instance" and coils[model] or nil
		local from
		if rec and not rec.ending then
			rec.kick = os.clock()
			from = function() return orbPos(rec) end
		else
			local cf = typeof(model) == "Instance" and groundCF(model)
			if not cf then return end
			local p = (cf * CFrame.new(0, 9.7, 0)).Position
			from = function() return p end
		end
		local to, chassis
		if typeof(targetPos) == "Vector3" then
			to = function() return targetPos end
		elseif typeof(targetPos) == "Instance" then
			chassis = kit.chassisOf(targetPos) or kit.partOf(targetPos)
			if not chassis then return end
			local last = chassis.Position + Vector3.new(0, 1.2, 0)
			to = function()
				if chassis.Parent then last = chassis.Position + Vector3.new(0, 1.2, 0) end
				return last
			end
		else
			return
		end
		local o, p = from(), to()
		local start = function() local a = from(); return a + (to() - a).Unit * 1.1 end
		bolt("Bolt", start, to)
		T.play(T.get("TeslaCoil", "Zap"), CFrame.new(o))
		if chassis and chassis.Parent then
			T.play(T.get("ChainLightning", "Hit"), chassis.CFrame, { parent = chassis })
		else
			T.play(T.get("ChainLightning", "Hit"), CFrame.new(p - Vector3.new(0, 1.2, 0)))
		end
		local f = kit.floorAt(p)
		T.play(T.get("ChainLightning", "HitGround"), CFrame.new(f), { floor = f })
		kit.sfx("Thunder", p, { vol = 0.65, pitch = 1.35, maxLen = 0.9 })
		kit.sfx("HitConfirm", p, { vol = 0.4, pitch = 1.5 })
		kit.shake(0.2, p)
	end

	endCoil = function(model: Instance)
		local rec = coils[model]
		if not rec or rec.ending then return end
		rec.ending = os.clock()
		if not rec.risen then rec.y = 0; rec.risen = true; place(rec, 0) end
		for _, e in rec.emitters do e.Enabled = false end
		for _, l in rec.lights do l.Enabled = false end
		if rec.hum then rec.hum:Stop() end
		local o = orbPos(rec)
		for i = 1, 3 do
			local a = math.random() * math.pi * 2
			local tgt = o + Vector3.new(math.cos(a), 0.3 + math.random() * 0.5, math.sin(a)).Unit * rec.arcReach * 1.2
			bolt("Arc", function() return o end, function() return tgt end)
		end
		kit.sfx("Charge", o, { vol = 0.45, pitch = 2.6, maxLen = 0.25 })
		if not conn then conn = STEP:Connect(step) end
	end

	local function TeslaEnd(model: Instance?)
		if typeof(model) ~= "Instance" then return end
		endCoil(model)
	end

	return { TeslaSpawn = TeslaSpawn, TeslaZap = TeslaZap, TeslaEnd = TeslaEnd }
end
