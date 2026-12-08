--!nonstrict
-- FxCards.SpiritWave "Spirit Wave" — VFX batch 4 v2 (owner: vfx, 04.11; Daniil: rebuilt, classic energy-wave look).
--   SpiritWaveCharge(kart)                0.6 s (CardConfig.Cards.SpiritWave.Charge overrides): a bright blue sphere with
--                                         a white core GROWS in front of the hood, aura + energy particles drawn into it
--   SpiritWaveBeam(kart, length, width)   (CardConfig.Cards.SpiritWave.Duration, default 1.0 s) a THICK continuous energy
--                                         cylinder: white Neon core, blue Neon body, ForceField soft edge, soft glow beam,
--                                         spiral energy rings running along it, a brighter head bulb at the front, shock
--                                         ring at the muzzle, flash at the far end, debris + dust kicked up along the floor.
--                                         Shoots out in 0.1 s, rides the kart, pulses, collapses in the last 0.22 s.
-- Visual only (coder-combat owns the hit line). Defaults: length 80, width 6.
-- Templates (edit by hand in Studio): ReplicatedStorage.Assets.Vfx.V5.SpiritWave.{Charge, ChargeParts, Beam, End}
--   Charge      — particles, played with parent = Chassis (LockedToPart); attachment "Orb" Offset = in front of the hood
--   ChargeParts — parts placed at Charge.Orb every frame: attrs StartSize/EndSize (diameters over the charge), Pulse;
--                 part "Suck" (invisible sphere) emits particles INWARD
--   Beam        — A (muzzle) / Z (head) attachments (code moves them); Beams/* : Beam layers wired A→Z (WidthMul × width);
--                 parts with attr Kind = "Cyl" (cylinder along the beam, WidthMul = diameter / width, Alpha, Pulse) or
--                 "Head" (ball at the front); Axis part along the beam and Floor part under it: emitters fire EmitPer10
--                 per 10 studs every EmitEvery s (spiral rings / sparks / debris / dust)
--   End         — far-end flash / ring / sparks when the wave reaches full length (scale = width/6)
-- Budget: charge ≈ 50 particles + 3 parts, beam ≈ 90 + 6 per 10 studs + 6 parts, end ≈ 30. Lights: 1 + 1 + 1.
local RunService = game:GetService("RunService")
local Debris = game:GetService("Debris")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local T = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("FxTemplate"))

return function(kit)
	local rgb = kit.rgb
	local CORE = rgb(225, 245, 255)
	local CHARGE, DUR, LEN, WIDTH = 0.6, 1.0, 80, 6
	local Muzzle = nil
	pcall(function()
		local CC = require(ReplicatedStorage.Shared.CardConfig)
		Muzzle = CC.Muzzle
		local cfg = CC.Cards.SpiritWave
		if cfg then
			CHARGE = cfg.Charge or cfg.ChargeTime or CHARGE
			DUR = cfg.Duration or cfg.BeamTime or DUR
			LEN = cfg.Range or cfg.Length or LEN
			WIDTH = cfg.Width or WIDTH
		end
	end)
	local STEP = RunService:IsRunning() and RunService.RenderStepped or RunService.Heartbeat
	local Y90 = CFrame.Angles(0, math.rad(90), 0)
	local charging = {} -- kart -> { h, hum, parts, conn }

	local function muzzleOf(c: BasePart): (Vector3, Vector3)
		if Muzzle then
			local ok, p, f = pcall(Muzzle, c, 1)
			if ok and typeof(p) == "Vector3" then return p - Vector3.new(0, c.Size.Y * 0.2, 0), f end
		end
		local lv = c.CFrame.LookVector
		local f = Vector3.new(lv.X, 0, lv.Z)
		f = f.Magnitude > 1e-3 and f.Unit or Vector3.new(0, 0, -1)
		return c.Position + f * (c.Size.Z * 0.5 + 1) + Vector3.new(0, 0.4, 0), f
	end
	local function localPart(src: BasePart): BasePart
		local p = src:Clone()
		p.Anchored, p.CanCollide, p.CanQuery, p.CanTouch, p.CastShadow = true, false, false, false, false
		p.Parent = kit.runtimeFolder()
		return p
	end

	local function stopCharge(kart)
		local ch = charging[kart]
		if not ch then return end
		charging[kart] = nil
		if ch.h then ch.h.Stop(0) end
		if ch.hum then ch.hum:Stop() end
		if ch.conn then ch.conn:Disconnect() end
		for _, e in ch.parts or {} do e.p:Destroy() end
	end

	local function SpiritWaveCharge(kart: Model?)
		local c = kit.chassisOf(kart)
		if not c then return end
		stopCharge(kart)
		local s = kit.kartScale(kart)
		local tpl = T.get("SpiritWave", "Charge")
		local h = T.play(tpl, c.CFrame, { parent = c, scale = s, duration = CHARGE })
		local off = Vector3.new(0, 1.1, -5.2)
		if h then
			for _, a in h.Parts do
				local o = a:IsA("Attachment") and a:GetAttribute("Offset")
				if typeof(o) == "Vector3" then a.Position = o * s; if a.Name == "Orb" then off = o end end
			end
		end
		-- growing sphere parts that ride the hood
		local parts = {}
		local pt = T.get("SpiritWave", "ChargeParts")
		if pt then
			for _, src in pt:GetChildren() do
				if src:IsA("BasePart") then
					local p = localPart(src)
					local s0 = src:GetAttribute("StartSize") or 0.2
					local s1 = src:GetAttribute("EndSize") or src.Size.X
					p.Size = Vector3.one * s0 * s
					for _, e in p:GetDescendants() do if e:IsA("ParticleEmitter") then e.Enabled = true end end
					table.insert(parts, { p = p, s0 = s0 * s, s1 = s1 * s, pulse = src:GetAttribute("Pulse") or 0, fixed = src:GetAttribute("Fixed") })
				end
			end
		end
		local t0 = os.clock()
		local conn = STEP:Connect(function()
			if workspace:GetAttribute("FxPause") then return end -- screenshots: hold the pose
			local t = os.clock() - t0
			local fz = workspace:GetAttribute("FxPreviewFreeze")
			if type(fz) == "number" and t > fz then t = fz end
			if not c.Parent then return end
			local u = math.clamp(t / CHARGE, 0, 1)
			local e = 1 - (1 - u) ^ 2
			local pos = c.CFrame:PointToWorldSpace(off * s)
			for _, x in parts do
				local d = x.fixed and x.s1 or (x.s0 + (x.s1 - x.s0) * e)
				d *= 1 + x.pulse * math.sin(t * 40)
				x.p.Size = Vector3.one * math.max(d, 0.05)
				x.p.CFrame = CFrame.new(pos) * CFrame.Angles(0, t * 6, t * 4)
			end
		end)
		local hum = kit.sfx("Charge", c, { vol = 1.1, pitch = 0.9, maxLen = CHARGE + 0.15, noJitter = true })
		charging[kart] = { h = h, hum = typeof(hum) == "Instance" and hum or nil, parts = parts, conn = conn }
		task.delay(CHARGE + 0.6, function()
			local ch = charging[kart]
			if ch and ch.h == h then stopCharge(kart) end
		end)
		if kit.isLocal(kart) then kit.shake(0.15) end
	end

	local function SpiritWaveBeam(kart: Model?, length: number?, width: number?)
		local c = kit.chassisOf(kart)
		if not c then return end
		stopCharge(kart)
		local L = math.max(tonumber(length) or LEN, 4)
		width = tonumber(width) or WIDTH
		local seconds = DUR
		local k = width / 6
		local from, dir = muzzleOf(c)
		local look = CFrame.lookAt(from, from + dir)
		local tpl = T.get("SpiritWave", "Beam")
		if not tpl then return end
		local h = T.play(tpl, look, { scale = k, duration = seconds })
		if not h then return end
		local A, Z = h.Parts.A, h.Parts.Z
		local bf = tpl:FindFirstChild("Beams")
		local beams, solids, lanes = {}, {}, {}
		local floorY = kit.floorAt(from).Y
		if A and Z and bf then
			Z.WorldCFrame = look
			for _, b in bf:GetChildren() do
				if b:IsA("Beam") then
					local x = b:Clone()
					x.Attachment0, x.Attachment1 = A, Z
					x.Width0, x.Width1 = 0, 0
					x.Parent = A
					table.insert(beams, { B = x, W = (x:GetAttribute("WidthMul") or 1) * width, Tip = x:GetAttribute("TipMul") or 0.95 })
				elseif b:IsA("BasePart") then
					local p = localPart(b)
					p.Size = Vector3.new(0.1, 0.1, 0.1)
					local kind = b:GetAttribute("Kind")
					if kind == "Cyl" or kind == "Head" then
						table.insert(solids, { p = p, kind = kind, w = (b:GetAttribute("WidthMul") or 1) * width,
							alpha = b:GetAttribute("Alpha") or 0, pulse = b:GetAttribute("Pulse") or 0.05, phase = math.random() * 6,
							spin = b:GetAttribute("Spin") or 0 })
					else -- emitter lanes (Axis along the beam, Floor under it)
						local em = {}
						for _, e in p:GetChildren() do
							if e:IsA("ParticleEmitter") then
								e.Enabled = false
								if k ~= 1 then e.Size = kit.scaleSeq(e.Size, k) end
								table.insert(em, { E = e, Per = e:GetAttribute("EmitPer10") or 1, Every = e:GetAttribute("EmitEvery") or 0.1, Next = 0 })
							end
						end
						table.insert(lanes, { p = p, floor = b.Name == "Floor", em = em })
					end
				end
			end
		end
		local t0 = os.clock()
		local OPEN, CLOSE = 0.1, math.min(0.22, seconds * 0.35)
		local endDone = false
		local conn
		conn = STEP:Connect(function()
			if workspace:GetAttribute("FxPause") then return end -- screenshots: hold the pose
			local t = os.clock() - t0
			local fz = workspace:GetAttribute("FxPreviewFreeze")
			if type(fz) == "number" and t > fz then t = fz end
			if t > seconds + 0.05 or not (A and A.Parent) then
				conn:Disconnect()
				for _, b in beams do b.B:Destroy() end
				for _, x in solids do x.p:Destroy() end
				for _, l in lanes do Debris:AddItem(l.p, 1.2) end
				return
			end
			if c.Parent then -- ride the kart (origin + direction)
				from, dir = muzzleOf(c)
				look = CFrame.lookAt(from, from + dir)
				A.WorldCFrame = look
			end
			local reach = math.clamp(t / OPEN, 0, 1)
			reach = 1 - (1 - reach) ^ 3
			local len = math.max(L * reach, 0.5)
			local endCF = look * CFrame.new(0, 0, -len)
			Z.WorldCFrame = endCF
			local env
			if t < OPEN then env = 0.4 + (t / OPEN) * 0.9
			elseif t < OPEN + 0.1 then env = 1.3 - (t - OPEN) / 0.1 * 0.3
			elseif t < seconds - CLOSE then env = 1
			else env = math.max(0, (seconds - t) / CLOSE) ^ 1.5 end
			for _, b in beams do
				b.B.Width0, b.B.Width1 = b.W * env * 0.85, b.W * env * b.Tip
			end
			local mid = look * CFrame.new(0, 0, -len / 2)
			for _, x in solids do
				local d = math.max(x.w * env * (1 + x.pulse * math.sin(t * 32 + x.phase)), 0.05)
				if x.kind == "Cyl" then
					x.p.Size = Vector3.new(len, d, d)
					x.p.CFrame = mid * Y90 * CFrame.Angles(t * x.spin, 0, 0)
				else
					x.p.Size = Vector3.one * d
					x.p.CFrame = endCF * CFrame.Angles(0, 0, t * x.spin)
				end
				x.p.Transparency = env < 0.05 and 1 or x.alpha
			end
			for _, l in lanes do
				if l.floor then
					l.p.Size = Vector3.new(width * 1.2, 0.2, math.max(len, 0.5))
					l.p.CFrame = CFrame.lookAt(Vector3.new(mid.Position.X, floorY + 0.3, mid.Position.Z), Vector3.new(endCF.Position.X, floorY + 0.3, endCF.Position.Z))
				else
					l.p.Size = Vector3.new(0.2, 0.2, math.max(len, 0.5))
					l.p.CFrame = mid
				end
				if reach >= 1 and t < seconds - CLOSE then
					for _, ae in l.em do
						if t >= ae.Next then
							ae.E:Emit(math.max(1, math.floor(ae.Per * len / 10 + 0.5)))
							ae.Next = t + ae.Every
						end
					end
				end
			end
			if reach >= 1 and not endDone then
				endDone = true
				local ep = endCF.Position
				T.play(T.get("SpiritWave", "End"), CFrame.lookAt(ep, ep - dir), { scale = k, floor = kit.floorAt(ep) })
				kit.sfx("BeamBlast", ep, { vol = 0.6, pitch = 1.25, maxLen = 0.6 })
				kit.shake(0.25, ep)
			end
		end)
		kit.sfx("BeamBlast", from, { vol = 1.2, pitch = 0.9 })
		kit.sfx("BeamRumble", c, { vol = 1, pitch = 0.8, maxLen = seconds })
		if kit.isLocal(kart) then
			kit.screenFlash(CORE, 0.3, 0.16)
			kit.shake(0.55)
		else
			kit.shake(0.3, from)
		end
	end

	return { SpiritWaveCharge = SpiritWaveCharge, SpiritWaveBeam = SpiritWaveBeam }
end
