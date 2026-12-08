--!nonstrict
-- FxCards.SpiritWave "Spirit Wave" — anime v2 «as in the series» (owner: vfx, 05.11; v2 04.11). Kamehameha-style beam.
--   SpiritWaveCharge(kart)                Charge s (CardConfig.Cards.SpiritWave.Charge, 0.6): a blue energy ball with a white
--                                         core GROWS in front of the hood (up to ~11 studs), particles are sucked in; on the
--                                         floor a spinning blue vortex + closing rings, dust and sparks rise, rocks lift off
--                                         the ground around the kart and hang in the air, the ground shakes (local), the world
--                                         slowly darkens for players nearby.
--   SpiritWaveBeam(kart, length, width)   (Duration, 1.0 s) a HUGE beam: VISUAL width = width × Beam.VisualMul (2.5 → 15
--                                         studs for width 6; the hit width is NOT changed, coder-combat owns it). White Neon core,
--                                         blue body, ForceField edge, glow + spiral beams, brightest head sphere, shock rings
--                                         running along it, the floor under it is torn up (scar + rocks flung to both sides +
--                                         dust). Start: impact frame + world darkens + speed lines + chromatic edge (nearby
--                                         players only, <= 0.5 s, no camera movement). The rising rocks are blasted away. End:
--                                         when the beam collapses, a big explosion at the head (dome, floor rings, dust wall).
-- Visual only. Defaults: length 80, width 6. Rides the kart (origin + direction follow the chassis every frame).
-- Templates (edit by hand in Studio): ReplicatedStorage.Assets.Vfx.V5.SpiritWave.{Charge, ChargeParts, ChargeFx, Beam, End, Blast}
--   Charge      — particles, parent = Chassis (LockedToPart); attachment "Orb" Offset = in front of the hood
--   ChargeParts — parts placed at Charge.Orb every frame: StartSize/EndSize (diameters over the charge), Pulse; "Suck" emits INWARD
--   ChargeFx    — Vortex / VortexRing* meshes on the floor (StartSize/EndSize, Height, Spin deg/s, Alpha, Delay); Rocks/* (rock
--                 parts, cloned); GroundDust part (emitters on during the charge)
--   Beam        — attrs VisualMul (visual width / hit width), Lift (axis >= floor + visualWidth*Lift). A / Z attachments; Beams/*:
--                 Beam layers (WidthMul), parts Kind = "Cyl" | "Head" | "Ring" (shock ring: WidthMul → EndMul over Travel s,
--                 every Every s) | "Scar" (floor strip, WidthMul, Linger s); Axis / Floor emitter lanes (EmitPer10, EmitEvery)
--   End         — far-end flash when the wave first reaches full length (scale = visual width / 6 × 0.7)
--   Blast       — final explosion at the head when the beam collapses (scale = visual width / 6)
-- Budget (peak, beam start): ≈ 300 particles, ≤ 40 rocks, ~14 parts; lights 1 (charge) + 1 (muzzle) + 1 (blast).
local RunService = game:GetService("RunService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local T = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("FxTemplate"))
local FA = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("FxAnime"))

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
	local X90 = CFrame.Angles(math.rad(90), 0, 0)
	local NEAR = 90 -- studs: players closer than this get the screen accents
	local charging = {} -- kart -> { h, hum, parts, conn, rocks }

	local function pause(): boolean return workspace:GetAttribute("FxPause") == true end
	local function frozenT(t: number): number
		local fz = workspace:GetAttribute("FxPreviewFreeze")
		if type(fz) == "number" and t > fz then return fz end
		return t
	end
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
	local function flatYaw(c: BasePart): CFrame
		local lv = c.CFrame.LookVector
		local f = Vector3.new(lv.X, 0, lv.Z)
		f = f.Magnitude > 1e-3 and f.Unit or Vector3.new(0, 0, -1)
		return CFrame.lookAt(Vector3.zero, f)
	end
	local function rockTpls(): { BasePart }
		local cf = T.get("SpiritWave", "ChargeFx")
		local r = cf and cf:FindFirstChild("Rocks")
		local list = {}
		if r then for _, x in r:GetChildren() do if x:IsA("BasePart") then table.insert(list, x) end end end
		return list
	end

	local function stopCharge(kart, blastDir: Vector3?)
		local ch = charging[kart]
		if not ch then return end
		charging[kart] = nil
		if ch.h then ch.h.Stop(0) end
		if ch.hum then ch.hum:Stop() end
		if ch.conn then ch.conn:Disconnect() end
		for _, e in ch.parts or {} do e.p:Destroy() end
		for _, v in ch.ground or {} do v.p:Destroy() end
		if ch.dust then
			for _, e in ch.dust:GetChildren() do if e:IsA("ParticleEmitter") then e.Enabled = false end end
			task.delay(1.2, function() ch.dust:Destroy() end)
		end
		-- the hanging rocks: blasted away by the beam (or simply drop if the charge was cancelled)
		for _, r in ch.rocks or {} do
			local pos = r.p.Position
			local sz = r.size
			r.p:Destroy()
			local v
			if blastDir then
				local side = (pos - r.origin)
				side = Vector3.new(side.X, 0, side.Z)
				side = side.Magnitude > 1e-3 and side.Unit or Vector3.zero
				v = blastDir * (30 + math.random() * 40) + side * (14 + math.random() * 16) + Vector3.new(0, 16 + math.random() * 20, 0)
			else
				v = Vector3.new(0, -4, 0)
			end
			FA.rock(r.tpl, pos, sz, v, 0.9 + math.random() * 0.5, kit.runtimeFolder())
		end
	end

	local function SpiritWaveCharge(kart: Model?)
		local c = kit.chassisOf(kart)
		if not c then return end
		stopCharge(kart)
		local s = kit.kartScale(kart)
		local tpl = T.get("SpiritWave", "Charge")
		local h = T.play(tpl, c.CFrame, { parent = c, scale = s, duration = CHARGE })
		local off = Vector3.new(0, 4.2, -9.5)
		if h then
			for _, a in h.Parts do
				local o = a:IsA("Attachment") and a:GetAttribute("Offset")
				if typeof(o) == "Vector3" then a.Position = o * s; if a.Name == "Orb" then off = o end end
			end
		end
		-- growing energy ball parts that ride the hood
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
		-- floor: vortex meshes, ground dust, rocks lifting off
		local ground, rocks, dust = {}, {}, nil
		local gfx = T.get("SpiritWave", "ChargeFx")
		local floorY = kit.floorAt(c.Position).Y
		if gfx then
			for _, src in gfx:GetChildren() do
				if src:IsA("BasePart") and src.Name ~= "GroundDust" then
					local p = localPart(src)
					p.Transparency = 1
					table.insert(ground, { p = p, s0 = (src:GetAttribute("StartSize") or 8) * s, s1 = (src:GetAttribute("EndSize") or 20) * s,
						hgt = src:GetAttribute("Height") or 0.3, spin = math.rad(src:GetAttribute("Spin") or 200), alpha = src:GetAttribute("Alpha") or 0.3,
						delay = src:GetAttribute("Delay") or 0, ys = src.Size.Y / src.Size.X })
				end
			end
			local gd = gfx:FindFirstChild("GroundDust")
			if gd then
				dust = localPart(gd)
				for _, e in dust:GetChildren() do if e:IsA("ParticleEmitter") then e.Enabled = true end end
			end
			local list = rockTpls()
			if #list > 0 then
				for i = 1, 10 do
					local a = (i / 10) * math.pi * 2 + math.random() * 0.5
					local r = (6 + math.random() * 8) * s
					local size = (0.7 + math.random() * 1.3) * s
					table.insert(rocks, { tpl = list[math.random(1, #list)], ang = a, rad = r, size = size,
						rise = (2.5 + math.random() * 5) * s, delay = math.random() * CHARGE * 0.4, spin = Vector3.new(math.random() - 0.5, math.random() - 0.5, math.random() - 0.5) * 3, p = nil, origin = c.Position })
				end
			end
		end
		local t0 = os.clock()
		local lastShake = 0
		local local_ = kit.isLocal(kart)
		local conn = STEP:Connect(function()
			if pause() then return end
			local t = frozenT(os.clock() - t0)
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
			local yaw = flatYaw(c)
			local base = Vector3.new(c.Position.X, floorY, c.Position.Z)
			for _, g in ground do
				local gu = math.clamp((t - g.delay) / math.max(CHARGE - g.delay, 0.05), 0, 1)
				local d = g.s0 + (g.s1 - g.s0) * (1 - (1 - gu) ^ 2)
				g.p.Size = Vector3.new(d, math.max(d * g.ys, 0.2), d)
				g.p.CFrame = CFrame.new(base + Vector3.new(0, g.hgt, 0)) * CFrame.Angles(0, t * g.spin, 0)
				g.p.Transparency = t < g.delay and 1 or (g.alpha + (1 - g.alpha) * (1 - math.min(gu * 4, 1)))
			end
			if dust then dust.CFrame = CFrame.new(base + Vector3.new(0, 0.3, 0)) * yaw.Rotation end
			for _, r in rocks do
				if t >= r.delay then
					if not r.p then
						r.p = r.tpl:Clone()
						r.p.Anchored, r.p.CanCollide, r.p.CanQuery, r.p.CanTouch, r.p.CastShadow = true, false, false, false, false
						r.p.Size = r.tpl.Size * r.size
						r.p.Parent = kit.runtimeFolder()
					end
					local ru = math.clamp((t - r.delay) / 0.45, 0, 1)
					local h = r.rise * (1 - (1 - ru) ^ 3) + math.sin(t * 9 + r.ang * 3) * 0.25
					local lp = Vector3.new(math.cos(r.ang) * r.rad, 0, math.sin(r.ang) * r.rad)
					r.origin = base
					r.p.CFrame = CFrame.new(base + yaw:VectorToWorldSpace(lp) + Vector3.new(0, r.tpl.Size.Y * r.size * 0.4 + h, 0))
						* CFrame.Angles(t * r.spin.X, t * r.spin.Y, t * r.spin.Z)
				end
			end
			if local_ and t - lastShake > 0.14 then -- the ground trembles
				lastShake = t
				kit.shake(0.06 + 0.1 * u)
			end
		end)
		local hum = kit.sfx("Charge", c, { vol = 1.2, pitch = 0.85, maxLen = CHARGE + 0.15, noJitter = true })
		kit.sfx("BeamRumble", c, { vol = 0.6, pitch = 0.6, maxLen = CHARGE + 0.1 })
		charging[kart] = { h = h, hum = typeof(hum) == "Instance" and hum or nil, parts = parts, conn = conn, ground = ground, rocks = rocks, dust = dust }
		task.delay(CHARGE + 0.6, function()
			local ch = charging[kart]
			if ch and ch.h == h then stopCharge(kart) end
		end)
		if local_ or FA.near(c.Position, NEAR) then
			FA.dim(CHARGE * 0.5, { fadeIn = CHARGE * 0.5, fadeOut = 0.25, brightness = -0.08, saturation = -0.2, contrast = 0.1, tint = rgb(205, 220, 255) })
		end
	end

	local function SpiritWaveBeam(kart: Model?, length: number?, width: number?)
		local c = kit.chassisOf(kart)
		if not c then return end
		local L = math.max(tonumber(length) or LEN, 4)
		width = tonumber(width) or WIDTH
		local tpl = T.get("SpiritWave", "Beam")
		if not tpl then stopCharge(kart) return end
		local VW = width * (tpl:GetAttribute("VisualMul") or 2.5) -- visual width (hit width untouched)
		local LIFT = tpl:GetAttribute("Lift") or 0.42
		local seconds = DUR
		local k = VW / 6
		local from, dir = muzzleOf(c)
		local floorY = kit.floorAt(from).Y
		local function lifted(p: Vector3): Vector3
			return Vector3.new(p.X, math.max(p.Y, floorY + VW * LIFT), p.Z)
		end
		from = lifted(from)
		stopCharge(kart, dir)
		local look = CFrame.lookAt(from, from + dir)
		local h = T.play(tpl, look, { scale = k, duration = seconds })
		if not h then return end
		local A, Z = h.Parts.A, h.Parts.Z
		local bf = tpl:FindFirstChild("Beams")
		local beams, solids, lanes, ringT, scars = {}, {}, {}, {}, {}
		if A and Z and bf then
			Z.WorldCFrame = look
			for _, b in bf:GetChildren() do
				if b:IsA("Beam") then
					local x = b:Clone()
					x.Attachment0, x.Attachment1 = A, Z
					x.Width0, x.Width1 = 0, 0
					x.Parent = A
					table.insert(beams, { B = x, W = (x:GetAttribute("WidthMul") or 1) * VW, Tip = x:GetAttribute("TipMul") or 0.95 })
				elseif b:IsA("BasePart") then
					local kind = b:GetAttribute("Kind")
					if kind == "Ring" then
						table.insert(ringT, { src = b, w0 = (b:GetAttribute("WidthMul") or 1.1) * VW, w1 = (b:GetAttribute("EndMul") or 1.8) * VW,
							every = b:GetAttribute("Every") or 0.1, travel = b:GetAttribute("Travel") or 0.3, alpha = b:GetAttribute("Alpha") or 0.2,
							ys = b.Size.Y / b.Size.X, next = 0 })
					elseif kind == "Scar" then
						local p = localPart(b)
						p.Size = Vector3.new(0.1, b.Size.Y, 0.1)
						table.insert(scars, { p = p, w = (b:GetAttribute("WidthMul") or 0.8) * VW, linger = b:GetAttribute("Linger") or 1.2,
							alpha = b:GetAttribute("Alpha") or 0, lift = b:GetAttribute("Lift") or 0 })
					else
						local p = localPart(b)
						p.Size = Vector3.new(0.1, 0.1, 0.1)
						if kind == "Cyl" or kind == "Head" then
							table.insert(solids, { p = p, kind = kind, w = (b:GetAttribute("WidthMul") or 1) * VW,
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
		end
		local rocks = rockTpls()
		local rings = {} -- live shock rings
		local t0 = os.clock()
		local OPEN, CLOSE = 0.1, math.min(0.22, seconds * 0.35)
		local endDone, blastDone = false, false
		local nextRock = 0
		local scarStart, scarEnd = nil, nil
		local conn
		conn = STEP:Connect(function()
			if pause() then return end
			local t = frozenT(os.clock() - t0)
			if t > seconds + 0.05 or not (A and A.Parent) then
				conn:Disconnect()
				for _, b in beams do b.B:Destroy() end
				for _, x in solids do x.p:Destroy() end
				for _, r in rings do r.p:Destroy() end
				for _, l in lanes do task.delay(1.2, function() l.p:Destroy() end) end
				for _, sc in scars do -- the torn floor stays a moment, then fades
					local p = sc.p
					task.delay(sc.linger, function()
						if not p.Parent then return end
						game:GetService("TweenService"):Create(p, TweenInfo.new(0.5), { Transparency = 1 }):Play()
						task.delay(0.55, function() p:Destroy() end)
					end)
				end
				return
			end
			if c.Parent then -- ride the kart (origin + direction)
				from, dir = muzzleOf(c)
				from = lifted(from)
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
			-- shock rings travelling from the muzzle to the head
			if t < seconds - CLOSE then
				for _, rt in ringT do
					if t >= rt.next then
						rt.next = t + rt.every
						local p = localPart(rt.src)
						table.insert(rings, { p = p, t0 = t, rt = rt })
					end
				end
			end
			for i = #rings, 1, -1 do
				local r = rings[i]
				local u = (t - r.t0) / r.rt.travel
				if u >= 1 then
					r.p:Destroy()
					table.remove(rings, i)
				else
					local d = (r.rt.w0 + (r.rt.w1 - r.rt.w0) * u) * math.max(env, 0.3)
					r.p.Size = Vector3.new(d, math.max(d * r.rt.ys, 0.3), d)
					r.p.CFrame = look * CFrame.new(0, 0, -len * (0.05 + 0.95 * u)) * X90
					r.p.Transparency = r.rt.alpha + (1 - r.rt.alpha) * u ^ 2
				end
			end
			-- the floor is torn up under the beam
			local fs = Vector3.new(from.X, floorY, from.Z)
			local fe = Vector3.new(endCF.Position.X, floorY, endCF.Position.Z)
			scarStart = fs
			scarEnd = fe
			if (fe - fs).Magnitude > 0.5 then
				for _, sc in scars do
					local d = (fe - fs).Magnitude
					sc.p.Size = Vector3.new(sc.w, sc.p.Size.Y, d)
					sc.p.CFrame = CFrame.lookAt((fs + fe) / 2 + Vector3.new(0, 0.06 + sc.lift, 0), fe + Vector3.new(0, 0.06 + sc.lift, 0))
					sc.p.Transparency = sc.alpha
				end
			end
			for _, l in lanes do
				if l.floor then
					l.p.Size = Vector3.new(VW * 1.1, 0.2, math.max(len, 0.5))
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
			-- rocks ripped out on both sides of the beam
			if #rocks > 0 and t >= nextRock and t > OPEN * 0.5 and t < seconds - CLOSE and FA.rockCount() < 40 then
				nextRock = t + 0.07
				local right = look.RightVector
				for side = -1, 1, 2 do
					local along = (0.08 + math.random() * 0.9) * len
					local p = Vector3.new(from.X, floorY + 0.5, from.Z) + dir * along + right * side * VW * (0.45 + math.random() * 0.2)
					local v = right * side * (14 + math.random() * 18) + dir * (6 + math.random() * 12) + Vector3.new(0, 22 + math.random() * 20, 0)
					FA.rock(rocks[math.random(1, #rocks)], p, 0.6 + math.random() * 1.4, v, 0.8 + math.random() * 0.5, kit.runtimeFolder())
				end
			end
			if reach >= 1 and not endDone then
				endDone = true
				local ep = endCF.Position
				T.play(T.get("SpiritWave", "End"), CFrame.lookAt(ep, ep - dir), { scale = k * 0.7, floor = kit.floorAt(ep) })
				kit.sfx("BeamBlast", ep, { vol = 0.6, pitch = 1.25, maxLen = 0.6 })
				kit.shake(0.25, ep)
			end
			if not blastDone and t >= seconds - CLOSE then -- the final explosion at the head
				blastDone = true
				local ep = endCF.Position
				local fl = kit.floorAt(ep)
				T.play(T.get("SpiritWave", "Blast"), CFrame.lookAt(ep, ep - dir), { scale = k, floor = fl })
				if #rocks > 0 then
					for i = 1, 12 do
						local a = i / 12 * math.pi * 2
						local v = Vector3.new(math.cos(a), 0, math.sin(a)) * (18 + math.random() * 20) + Vector3.new(0, 26 + math.random() * 22, 0)
						FA.rock(rocks[math.random(1, #rocks)], Vector3.new(ep.X, fl.Y + 1, ep.Z), 0.9 + math.random() * 1.6, v, 1 + math.random() * 0.5, kit.runtimeFolder())
					end
				end
				kit.sfx("BeamBlast", ep, { vol = 1.1, pitch = 0.7 })
				kit.sfx("Debris", ep, { vol = 0.8 })
				kit.shake(0.5, ep)
				if FA.near(ep, NEAR * 0.7) then
					FA.impactFrame(CORE)
					FA.edge(0.3)
				end
			end
		end)
		kit.sfx("BeamBlast", from, { vol = 1.3, pitch = 0.85 })
		kit.sfx("BeamRumble", c, { vol = 1.1, pitch = 0.75, maxLen = seconds })
		local mine = kit.isLocal(kart)
		if mine or FA.near(from, NEAR) or FA.near(from + dir * L * 0.5, NEAR * 0.6) then
			-- culmination: impact frame, the world darkens for ~1 s, speed lines + chromatic edge (<= 0.5 s)
			FA.impactFrame(CORE)
			FA.dim(0.55, { fadeIn = 0.04, fadeOut = 0.45, brightness = -0.22, saturation = -0.45, contrast = 0.35, tint = rgb(160, 190, 255) })
			FA.speedLines(0.4, { colour = rgb(225, 245, 255), count = 46, inner = 0.44 })
			FA.edge(0.35)
		end
		if mine then
			kit.screenFlash(CORE, 0.25, 0.16)
			kit.shake(0.6)
		else
			kit.shake(0.35, from)
		end
	end

	return { SpiritWaveCharge = SpiritWaveCharge, SpiritWaveBeam = SpiritWaveBeam }
end
