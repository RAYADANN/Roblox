--!nonstrict
-- FxCards.BlackHole = "Hollow Void" (VFX batch 4, owner: vfx, 04.11; Daniil: red + blue merge into a purple void).
-- Same events and mechanics as before (coder-combat owns the ball / speed):
--   BlackHoleSpawn(kart, orb: BasePart)  0.28 s: a RED and a BLUE sphere spiral in from both sides of the ball and
--                                        MERGE (flash) → purple sphere with a white core, purple lightning, swirl rings;
--                                        an erasing strip on the floor + a wide purple trail stay behind it (follow)
--   BlackHoleExplode(pos, radius)        0.13 s compress → purple-white flash, lightning, blast sphere, ground ring that
--                                        stops EXACTLY at `radius` and holds 0.35 s (shows who was inside)
-- Templates (edit by hand in Studio): ReplicatedStorage.Assets.Vfx.V5.BlackHole.{Twins, Spawn, Orb, Explode}
--   Twins   — Model: Red / Blue Neon balls, each with an attachment "Fx" (glow + arcs, LockedToPart) + attrs
--             MergeTime (s), StartSide (studs left/right of the ball), Turns (spiral turns)
--   Orb     — Core (white core, purple rim/corona, dark distortion halo, LockedToPart), Disc (purple swirl), Pull part
--             (lightning on the sphere surface, wake sparks), Suck part (motes drawn INWARD), Ground (blast-radius ring +
--             erasing strip on the floor, world space = stays behind)
--   OrbParts— pulsing Neon aura + ForceField shell + 3 spinning energy rings around the live ball (code-driven)
--   Explode — sizes for R = 10 (ScaleWithRadius / ScaleUniform, scale = radius / 10)
-- Body = server ball Assets.Cards.BlackHole (violet Neon core + lilac ForceField shell; batch 4 recolour only).
-- Budget: twins ≈ 20, orb ≈ 90 particles alive (strip ≈ 40 of them), explode ≈ 90 + 3 parts, 1 light each.
local RunService = game:GetService("RunService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local T = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("FxTemplate"))
local okCC, CardConfig = pcall(require, ReplicatedStorage.Shared:WaitForChild("CardConfig"))
local CFG = okCC and CardConfig.Cards and CardConfig.Cards.BlackHole or {}
local LIFE = (CFG.Life or 3) + 1
local R0 = 10 -- template sizes are for this radius
local STEP = RunService:IsRunning() and RunService.RenderStepped or RunService.Heartbeat
local TRAIL_TEX = "rbxassetid://9035707329" -- Euphoric vfx pack / Projectile Trail

return function(kit)
	local rgb = kit.rgb
	local holes = {} -- [orb] = rec

	local function bodyParts(orb: BasePart): { BasePart }
		local out = { orb }
		local m = orb.Parent
		if m and m:IsA("Model") and m ~= workspace then
			for _, d in m:GetDescendants() do
				if d:IsA("BasePart") and d ~= orb then table.insert(out, d) end
			end
		end
		return out
	end

	local function stopRec(rec)
		if rec.done then return end
		rec.done = true
		holes[rec.orb] = nil
		local h = rec.h
		if h then
			for _, p in h.Parts do
				if p:IsA("BasePart") then
					for _, e in p:GetDescendants() do
						if e:IsA("ParticleEmitter") then e.Enabled = false; e:Clear() end
					end
				elseif p:IsA("Attachment") then
					for _, e in p:GetChildren() do
						if e:IsA("ParticleEmitter") then
							e.Enabled = false
							if e.LockedToPart then e:Clear() end -- the floor strip (world space) fades out by itself
						end
						if e:IsA("PointLight") then e.Enabled = false end
					end
				end
			end
			if h.FollowConn then h.FollowConn:Disconnect() end
			h.Stop()
		end
		for _, x in rec.trail or {} do
			if x:IsA("Trail") then x.Enabled = false end
			game:GetService("Debris"):AddItem(x, 0.6)
		end
		if rec.hum then rec.hum:Destroy() end
		if rec.twins then for _, t in rec.twins do t:Destroy() end end
		if rec.orbParts then for _, e in rec.orbParts do e.p:Destroy() end end
		if rec.hidden then for _, p in rec.hidden do if p.Parent then p.LocalTransparencyModifier = 0 end end end
	end

	-- wide purple trail glued to the server ball (vertical + horizontal ribbon)
	local function addTrail(rec, orb: BasePart)
		local r = math.max(orb.Size.X, 3.6) * 0.55
		local col = ColorSequence.new({
			ColorSequenceKeypoint.new(0, rgb(255, 255, 255)),
			ColorSequenceKeypoint.new(0.25, rgb(205, 150, 255)),
			ColorSequenceKeypoint.new(1, rgb(110, 30, 220)),
		})
		rec.trail = {}
		local dark = ColorSequence.new(rgb(60, 14, 110), rgb(20, 4, 40))
		for i, axis in { Vector3.yAxis, Vector3.xAxis, Vector3.yAxis * 1.5 } do
			local a0, a1 = Instance.new("Attachment"), Instance.new("Attachment")
			a0.Name, a1.Name = "FxVoidT" .. i .. "a", "FxVoidT" .. i .. "b"
			a0.Position, a1.Position = axis * r, -axis * r
			a0.Parent, a1.Parent = orb, orb
			local t = Instance.new("Trail")
			t.Name = "FxVoidTrail" .. i
			t.Attachment0, t.Attachment1 = a0, a1
			t.Texture = TRAIL_TEX
			t.TextureMode = Enum.TextureMode.Stretch
			t.LightEmission, t.LightInfluence, t.Brightness = 1, 0, 1.4
			t.Lifetime = 0.32
			t.Color = col
			t.Transparency = NumberSequence.new({
				NumberSequenceKeypoint.new(0, 0.15), NumberSequenceKeypoint.new(0.5, 0.55), NumberSequenceKeypoint.new(1, 1),
			})
			if i == 3 then -- dark "erased space" wake: alpha, no glow, longer
				t.Color, t.LightEmission, t.Brightness, t.Lifetime = dark, 0, 1, 0.55
				t.Transparency = NumberSequence.new({
					NumberSequenceKeypoint.new(0, 0.35), NumberSequenceKeypoint.new(0.6, 0.6), NumberSequenceKeypoint.new(1, 1),
				})
			end
			t.WidthScale = NumberSequence.new({ NumberSequenceKeypoint.new(0, 1), NumberSequenceKeypoint.new(1, 0.25) })
			t.FaceCamera = false
			t.Parent = orb
			table.insert(rec.trail, a0); table.insert(rec.trail, a1); table.insert(rec.trail, t)
		end
	end

	-- red + blue spheres spiral in from both sides and merge into the ball (they chase its live position)
	local function playTwins(rec, orb: BasePart, kart: Model?)
		local tpl = T.get("BlackHole", "Twins")
		if not tpl then return 0 end
		local MT = tpl:GetAttribute("MergeTime") or 0.28
		local SIDE = tpl:GetAttribute("StartSide") or 4.5
		local TURNS = tpl:GetAttribute("Turns") or 0.75
		local c = kit.chassisOf(kart)
		local fwd = c and Vector3.new(c.CFrame.LookVector.X, 0, c.CFrame.LookVector.Z) or Vector3.new(0, 0, -1)
		fwd = fwd.Magnitude > 1e-3 and fwd.Unit or Vector3.new(0, 0, -1)
		local right = fwd:Cross(Vector3.yAxis)
		rec.twins = {}
		local balls = {}
		for _, n in { "Red", "Blue" } do
			local src = tpl:FindFirstChild(n)
			if src then
				local b = src:Clone()
				b.Anchored, b.CanCollide, b.CanQuery, b.CanTouch = true, false, false, false
				b.Parent = kit.runtimeFolder()
				for _, e in b:GetDescendants() do
					if e:IsA("ParticleEmitter") then e.Enabled = true end
				end
				table.insert(rec.twins, b)
				table.insert(balls, { b = b, side = n == "Red" and -1 or 1, size = src.Size })
			end
		end
		rec.hidden = bodyParts(orb)
		for _, p in rec.hidden do p.LocalTransparencyModifier = 1 end
		local t0 = os.clock()
		local conn
		conn = STEP:Connect(function()
			if workspace:GetAttribute("FxPause") then return end -- screenshots: hold the pose
			local t = os.clock() - t0
			local fz = workspace:GetAttribute("FxPreviewFreeze")
			if type(fz) == "number" and t > fz then t = fz end
			if rec.done or not orb.Parent or t >= MT then
				conn:Disconnect()
				for _, x in balls do x.b:Destroy() end
				rec.twins = nil
				return
			end
			local u = t / MT
			local e = u * u -- accelerate into each other
			local p = orb.Position
			for _, x in balls do
				local ang = x.side * (1 - e) * TURNS * math.pi * 2
				local radial = (right * math.cos(ang) + Vector3.yAxis * math.sin(ang) * 0.6) * x.side * SIDE * (1 - e)
				x.b.CFrame = CFrame.new(p + radial)
				x.b.Size = x.size * (1 + 0.35 * e)
			end
		end)
		return MT
	end

	-- V5.BlackHole.OrbParts: Neon/ForceField shells that pulse (attrs Pulse, Hz) and Ring meshes that spin (attrs Tilt
	-- Vector3 deg, Spin deg/s) around the live ball; local anchored copies, removed with the orb
	local function startOrbParts(rec, orb: BasePart)
		local tpl = T.get("BlackHole", "OrbParts")
		if not tpl then return end
		local list = {}
		for _, src in tpl:GetChildren() do
			if src:IsA("BasePart") then
				local p = src:Clone()
				p.Anchored, p.CanCollide, p.CanQuery, p.CanTouch, p.CastShadow = true, false, false, false, false
				local tilt = p:GetAttribute("Tilt") or Vector3.zero
				table.insert(list, {
					p = p, size = src.Size, pulse = p:GetAttribute("Pulse") or 0, hz = p:GetAttribute("Hz") or 6,
					spin = math.rad(p:GetAttribute("Spin") or 0), phase = math.random() * 6,
					tilt = CFrame.Angles(math.rad(tilt.X), math.rad(tilt.Y), math.rad(tilt.Z)),
					grow = p:GetAttribute("GrowIn") or 0.12,
				})
				p.Size = src.Size * 0.2
				p.Parent = kit.runtimeFolder()
			end
		end
		rec.orbParts = list
		local t0 = os.clock()
		local conn
		conn = STEP:Connect(function()
			if workspace:GetAttribute("FxPause") then return end -- screenshots: hold the pose
			if rec.done or not orb.Parent then
				conn:Disconnect()
				for _, e in list do e.p:Destroy() end
				return
			end
			local t = os.clock() - t0
			local pos = orb.Position
			for _, e in list do
				local g = math.clamp(t / e.grow, 0, 1)
				g = 1 + 2.2 * (g - 1) ^ 3 + 1.2 * (g - 1) ^ 2 -- slight overshoot
				local k = g * (1 + e.pulse * math.sin(t * e.hz * math.pi * 2 + e.phase))
				e.p.Size = e.size * k
				e.p.CFrame = CFrame.new(pos) * e.tilt * CFrame.Angles(0, t * e.spin, 0)
			end
		end)
	end

	local function startOrb(rec, orb: BasePart)
		if rec.done or not orb.Parent then return end
		if rec.hidden then
			for _, p in rec.hidden do if p.Parent then p.LocalTransparencyModifier = 0 end end
			rec.hidden = nil
		end
		local p0 = orb.Position
		T.play(T.get("BlackHole", "Spawn"), CFrame.new(p0), {
			follow = function(): Vector3? return orb.Parent and (orb.Position - p0) or nil end,
		})
		kit.sfx("BeamBlast", p0, { vol = 0.45, pitch = 1.5, maxLen = 0.5 })
		rec.h = T.play(T.get("BlackHole", "Orb"), CFrame.new(p0), {
			duration = LIFE,
			floor = kit.floorAt(p0),
			follow = function(): Vector3?
				if rec.done then return nil end
				if not orb.Parent then
					task.defer(stopRec, rec)
					return nil
				end
				return orb.Position - p0
			end,
		})
		addTrail(rec, orb)
		startOrbParts(rec, orb)
	end

	local function BlackHoleSpawn(kart: Model?, orb: BasePart?)
		local c = kit.chassisOf(kart)
		if c then kit.sfx("Charge", c.Position, { vol = 0.6, pitch = 1.1, maxLen = 0.35 }) end
		if typeof(orb) ~= "Instance" or not orb:IsA("BasePart") then return end
		local rec = { orb = orb }
		holes[orb] = rec
		local mt = playTwins(rec, orb, kart)
		if mt > 0 then task.delay(mt, startOrb, rec, orb) else startOrb(rec, orb) end
		local hum = kit.sfx("BeamRumble", orb, { vol = 0.5, pitch = 0.6, looped = true })
		rec.hum = typeof(hum) == "Instance" and hum or nil
		task.delay(LIFE + 0.5, function() stopRec(rec) end)
	end

	local function BlackHoleExplode(pos: Vector3?, radius: number?)
		if typeof(pos) ~= "Vector3" then return end
		local r = tonumber(radius) or CFG.BlastRadius or R0
		for orb, rec in holes do -- the ball that went off: drop its look now (the server removes the part next)
			if not orb.Parent or (orb.Position - pos).Magnitude < 8 then stopRec(rec) end
		end
		T.play(T.get("BlackHole", "Explode"), CFrame.new(pos), { floor = kit.floorAt(pos), scale = r / R0 })
		kit.sfx("Charge", pos, { vol = 0.5, pitch = 2.4, maxLen = 0.15 })
		task.delay(0.13, function()
			kit.sfx("Explosion", pos, { vol = 1, pitch = 0.75 })
			kit.sfx("BeamBlast", pos, { vol = 0.6, pitch = 0.8, maxLen = 0.8 })
			kit.shake(0.4, pos)
			local lc = kit.chassisOf(kit.localKart())
			if lc and (lc.Position - pos).Magnitude <= r + 3 then kit.screenFlash(rgb(226, 196, 255), 0.4, 0.3) end
		end)
	end

	return { BlackHoleSpawn = BlackHoleSpawn, BlackHoleExplode = BlackHoleExplode }
end
