--!nonstrict
-- FxCards.BlackHole = "Hollow Void" (anime v2 05.11, owner: vfx; refs docs/references/anime_v2/HollowVoid).
-- Same events and mechanics as before (coder-combat owns the ball / speed):
--   BlackHoleSpawn(kart, orb: BasePart)  0.55 s MERGE: a RED and a BLUE sphere (4 studs) orbit the ball from 10 studs out,
--                                        spiral in, a flickering violet arc joins them; the world dims for the people
--                                        near (local ColorCorrection). Merge = soft white flash + star + cross streaks +
--                                        rings + speed lines on the caster's screen. Then the void sphere (×2.2 of batch 4:
--                                        white Neon core 6, violet aura 12, ForceField rims 14/16, 3 rings 17–23) flies and
--                                        ERASES its path: violet curtain trail, dark erased wake, a dark scar 13 studs wide
--                                        on the floor with glowing violet edges, rocks ripped out of the ground, dust.
--   BlackHoleExplode(pos, radius)        0.13 s compress → white-violet flash, violet dome (1.5R), vertical rim rings
--                                        (2.6R, facing the camera), lightning, debris; floor ring EXACTLY at `radius`
--                                        (0.35 s hold); echo 1.5 s (embers, arcs, smoke, crater). Screen (only when near,
--                                        ≤ 0.5 s): white impact frame → violet high-contrast frame → back; speed lines,
--                                        chromatic edge (all via Shared.FxAnime). No camera motion apart from the micro shake.
-- Templates (edit by hand in Studio): ReplicatedStorage.Assets.Vfx.V5.BlackHole.{Twins, Spawn, Orb, OrbParts, Explode, Tunnel}
--   Twins attrs MergeTime, StartSide, Turns, Lift; Tunnel attrs ScarWidth, ScarLife, EdgeLife, RockEvery, RockMax,
--   RockLife, RockUp, RockSide, WallLife, WallHeight (+ parts Rock / RockGlow).
-- Budget: merge ≈ 80 particles; flight ≈ 150 particles + 8 parts + 6 trails + ≤ 48 rocks; explode ≈ 330 + 6 parts
--         + 18 rocks; ≤ 2 PointLights alive. Screen layers are local GUI (no extra lights).
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local T = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("FxTemplate"))
local okCC, CardConfig = pcall(require, ReplicatedStorage.Shared:WaitForChild("CardConfig"))
local CFG = okCC and CardConfig.Cards and CardConfig.Cards.BlackHole or {}
local LIFE = (CFG.Life or 3) + 1
local R0 = 10 -- template sizes are for this radius
local LIVE = RunService:IsRunning()
local STEP = LIVE and RunService.RenderStepped or RunService.Heartbeat
local TRAIL_TEX = "rbxassetid://9035707329" -- Euphoric vfx pack / Projectile Trail

-- screen / world accents + debris: shared Shared.FxAnime (same look for all anime skills; local, <= 0.5 s, exact restore)
local FxA = require(ReplicatedStorage.Shared:WaitForChild("FxAnime"))
local VIOLET = Color3.fromRGB(200, 120, 255)

return function(kit)
	local rgb = kit.rgb
	local holes = {} -- [orb] = rec

	local function near(pos: Vector3, d: number, kart: Model?): boolean
		if kart and LIVE and kit.isLocal(kart) then return true end
		return FxA.near(pos, d)
	end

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

	local function newPart(src: BasePart?, size: Vector3?): BasePart
		local p = src and src:Clone() or Instance.new("Part")
		p.Anchored, p.CanCollide, p.CanQuery, p.CanTouch, p.CastShadow = true, false, false, false, false
		if size then p.Size = size end
		return p
	end

	-- rocks ripped out of the ground: Shared.FxAnime.rock (ballistic, shared stepper); life = until they land again
	local ROCK_CAP = 40
	local function addRock(tpl: Instance, pos: Vector3, vel: Vector3, _floorY: number, life: number, max: number)
		if FxA.rockCount() >= math.min(max, ROCK_CAP) then return end
		local src = tpl:FindFirstChild(math.random() < 0.3 and "RockGlow" or "Rock")
		local land = math.max(vel.Y, 4) * 2 / 70 + 0.08
		FxA.rock(src, pos, 0.6 + math.random() * 0.9, vel, math.min(life, land), kit.runtimeFolder())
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
			task.delay(x:IsA("Trail") and x.Lifetime + 0.1 or 3, function() x:Destroy() end)
		end
		if rec.tunnelConn then rec.tunnelConn:Disconnect() end
		if rec.scar then
			local s = rec.scar
			task.delay(3, function() s:Destroy() end)
			for _, t in s:GetChildren() do if t:IsA("Trail") then t.Enabled = false end end
		end
		if rec.hum then rec.hum:Destroy() end
		if rec.twins then for _, t in rec.twins do t:Destroy() end end
		if rec.orbParts then for _, e in rec.orbParts do e.p:Destroy() end end
		if rec.hidden then for _, p in rec.hidden do if p.Parent then p.LocalTransparencyModifier = 0 end end end
	end

	local function mkTrail(name: string, parent: BasePart, p0: Vector3, p1: Vector3, props)
		local a0, a1 = Instance.new("Attachment"), Instance.new("Attachment")
		a0.Name, a1.Name = name .. "a", name .. "b"
		a0.Position, a1.Position = p0, p1
		a0.Parent, a1.Parent = parent, parent
		local t = Instance.new("Trail")
		t.Name = name
		t.Attachment0, t.Attachment1 = a0, a1
		t.Texture = TRAIL_TEX
		t.TextureMode = Enum.TextureMode.Stretch
		t.LightInfluence = 0
		t.FaceCamera = false
		for k, v in props do t[k] = v end
		t.Parent = parent
		return { a0, a1, t }
	end

	-- violet curtain + dark erased wake glued to the ball (vertical ribbons, ×2.2 of batch 4)
	local function addTrail(rec, orb: BasePart)
		local tun = T.get("BlackHole", "Tunnel")
		local r = (tun and tun:GetAttribute("WallHeight") or 11) * 0.55
		local wl = tun and tun:GetAttribute("WallLife") or 0.6
		rec.trail = {}
		local glow = ColorSequence.new({
			ColorSequenceKeypoint.new(0, rgb(255, 255, 255)),
			ColorSequenceKeypoint.new(0.2, rgb(215, 150, 255)),
			ColorSequenceKeypoint.new(1, rgb(110, 30, 220)),
		})
		local fade = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.1), NumberSequenceKeypoint.new(0.5, 0.5), NumberSequenceKeypoint.new(1, 1) })
		local list = {
			mkTrail("FxVoidT1", orb, Vector3.yAxis * r, -Vector3.yAxis * r * 0.6, { Color = glow, LightEmission = 1, Brightness = 1.4, Lifetime = wl, Transparency = fade }),
			mkTrail("FxVoidT2", orb, Vector3.xAxis * r, -Vector3.xAxis * r, { Color = glow, LightEmission = 1, Brightness = 1.2, Lifetime = wl * 0.6, Transparency = fade }),
			mkTrail("FxVoidT3", orb, Vector3.yAxis * r * 1.3, -Vector3.yAxis * r * 0.6, {
				Color = ColorSequence.new(rgb(60, 14, 110), rgb(18, 4, 36)), LightEmission = 0, Brightness = 1, Lifetime = wl * 1.6,
				Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.3), NumberSequenceKeypoint.new(0.6, 0.55), NumberSequenceKeypoint.new(1, 1) }),
			}),
		}
		for _, l in list do
			l[3].WidthScale = NumberSequence.new({ NumberSequenceKeypoint.new(0, 1), NumberSequenceKeypoint.new(1, 0.35) })
			for _, x in l do table.insert(rec.trail, x) end
		end
	end

	-- the erased swath on the floor: a follower part at floor height, oriented along the motion, carrying a wide dark scar
	-- trail + two glowing edge ribbons; rocks are torn out of the edges every RockEvery studs
	local function startTunnel(rec, orb: BasePart)
		local tun = T.get("BlackHole", "Tunnel")
		if not tun then return end
		local W = tun:GetAttribute("ScarWidth") or 13
		local every = tun:GetAttribute("RockEvery") or 2.2
		local rmax = tun:GetAttribute("RockMax") or 48
		local rlife = tun:GetAttribute("RockLife") or 1.4
		local up = tun:GetAttribute("RockUp") or 22
		local side = tun:GetAttribute("RockSide") or 10
		local s = newPart(nil, Vector3.new(0.2, 0.2, 0.2))
		s.Name = "FxVoidScar"
		s.Transparency = 1
		local f0 = kit.floorAt(orb.Position)
		s.CFrame = CFrame.new(f0 + Vector3.new(0, 0.08, 0))
		s.Parent = kit.runtimeFolder()
		rec.scar = s
		local sl = tun:GetAttribute("ScarLife") or 2.6
		local el = tun:GetAttribute("EdgeLife") or 1.1
		local segLen = tun:GetAttribute("SegLen") or 3
		local scarSrc, edgeSrc = tun:FindFirstChild("Scar"), tun:FindFirstChild("Edge")
		-- one strip of erased floor: a dark slab + 2 glowing violet edges, they fade (edges first)
		local function segment(at: Vector3, dir: Vector3)
			local cf = CFrame.lookAt(at, at + dir)
			local list = {}
			local slab = newPart(scarSrc, Vector3.new(W, 0.12, segLen + 0.4))
			slab.CFrame = cf + Vector3.new(0, 0.07, 0)
			slab.Parent = kit.runtimeFolder()
			table.insert(list, { slab, sl })
			for _, sg in { -1, 1 } do
				local e = newPart(edgeSrc, Vector3.new(0.7, 0.35, segLen + 0.4))
				e.CFrame = cf * CFrame.new(sg * W / 2, 0.16, 0)
				e.Parent = kit.runtimeFolder()
				table.insert(list, { e, el })
			end
			for _, x in list do
				local p, life = x[1], x[2]
				local t0 = p.Transparency
				task.delay(life * 0.35, function()
					if not p.Parent then return end
					local ti = TweenInfo.new(life * 0.65, Enum.EasingStyle.Quad, Enum.EasingDirection.In)
					TweenService:Create(p, ti, { Transparency = 1 }):Play()
					for _, dc in p:GetChildren() do
						if dc:IsA("Decal") then TweenService:Create(dc, ti, { Transparency = 1 }):Play() end
					end
					task.delay(life * 0.65 + 0.05, function() p:Destroy() end)
				end)
				p.Transparency = t0
			end
		end
		-- backfill the swath from the launch point (the ball flew during the merge)
		local from = rec.from and kit.floorAt(rec.from) or f0
		local back = Vector3.new(f0.X - from.X, 0, f0.Z - from.Z)
		if back.Magnitude > segLen then
			local dir = back.Unit
			for k = 0, math.ceil(back.Magnitude / segLen) - 1 do
				local at = from + dir * (k + 0.5) * segLen
				segment(at, dir)
				if k % 2 == 0 then
					local right = dir:Cross(Vector3.yAxis)
					local sg = math.random() < 0.5 and -1 or 1
					addRock(tun, at + right * sg * W * 0.4 + Vector3.new(0, 0.4, 0), Vector3.new(0, up * 0.7, 0) + right * sg * side * 0.6, at.Y, rlife, rmax)
				end
			end
		end
		local last = f0
		local acc = 0
		local segAcc = 0
		rec.tunnelConn = STEP:Connect(function()
			if workspace:GetAttribute("FxPause") then return end
			if rec.done or not orb.Parent then return end
			local f = kit.floorAt(orb.Position)
			local mv = Vector3.new(f.X - last.X, 0, f.Z - last.Z)
			local d = mv.Magnitude
			if d > 0.05 then
				local dir = mv.Unit
				s.CFrame = CFrame.lookAt(f + Vector3.new(0, 0.08, 0), f + Vector3.new(0, 0.08, 0) + dir)
				acc += d
				segAcc += d
				while segAcc >= segLen do
					segAcc -= segLen
					segment(f - dir * (segAcc + segLen * 0.5), dir)
				end
				local right = dir:Cross(Vector3.yAxis)
				while acc >= every do
					acc -= every
					for _, sg in { -1, 1 } do
						local o = right * sg * (W * 0.5 * (0.45 + math.random() * 0.55))
						local v = Vector3.new(0, up * (0.6 + math.random() * 0.5), 0) + right * sg * side * (0.4 + math.random() * 0.6) + dir * math.random() * 8
						addRock(tun, f + o + Vector3.new(0, 0.4, 0), v, f.Y, rlife, rmax)
					end
				end
			end
			last = f
		end)
	end

	-- red + blue spheres orbit and spiral into the ball (chasing its live position), joined by a flickering arc
	local function playTwins(rec, orb: BasePart, kart: Model?)
		local tpl = T.get("BlackHole", "Twins")
		if not tpl then return 0 end
		local MT = tpl:GetAttribute("MergeTime") or 0.55
		local SIDE = tpl:GetAttribute("StartSide") or 10
		local TURNS = tpl:GetAttribute("Turns") or 1.15
		local LIFT = tpl:GetAttribute("Lift") or 2.5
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
		-- violet arc between them: 3 Neon segments re-jittered every frame
		local segs = {}
		for i = 1, 3 do
			local p = newPart(nil, Vector3.new(0.35, 0.35, 1))
			p.Material = Enum.Material.Neon
			p.Color = i == 2 and rgb(255, 235, 255) or rgb(190, 90, 255)
			p.Parent = kit.runtimeFolder()
			table.insert(segs, p)
			table.insert(rec.twins, p)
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
				for _, p in segs do p:Destroy() end
				rec.twins = nil
				return
			end
			local u = t / MT
			local e = u * u * (3 - 2 * u) * 0.35 + u * u * u * 0.65 -- slow orbit, then a snap into each other
			local p = orb.Position + Vector3.new(0, LIFT * (1 - e), 0)
			local pts = {}
			for _, x in balls do
				local ang = x.side * (1 - e) * TURNS * math.pi * 2
				local radial = (right * math.cos(ang) + fwd * math.sin(ang) * 0.5 + Vector3.yAxis * math.sin(ang) * 0.35) * x.side * SIDE * (1 - e)
				x.b.CFrame = CFrame.new(p + radial)
				x.b.Size = x.size * (1 + 0.4 * e)
				table.insert(pts, p + radial)
			end
			if #pts == 2 then
				local a, b = pts[1], pts[2]
				local span = (b - a).Magnitude
				local j = math.min(span * 0.18, 2.2)
				local m1 = a:Lerp(b, 0.33) + Vector3.new(math.random() - 0.5, math.random() - 0.5, math.random() - 0.5) * j
				local m2 = a:Lerp(b, 0.66) + Vector3.new(math.random() - 0.5, math.random() - 0.5, math.random() - 0.5) * j
				for i, q in { { a, m1 }, { m1, m2 }, { m2, b } } do
					local l = (q[2] - q[1]).Magnitude
					segs[i].Size = Vector3.new(0.3 + 0.2 * e, 0.3 + 0.2 * e, math.max(l, 0.05))
					segs[i].CFrame = CFrame.lookAt((q[1] + q[2]) / 2, q[2])
					segs[i].Transparency = math.random() < 0.15 and 1 or 0
				end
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

	local function startOrb(rec, orb: BasePart, kart: Model?)
		if rec.done or not orb.Parent then return end
		if rec.hidden then
			for _, p in rec.hidden do if p.Parent then p.LocalTransparencyModifier = 0 end end
			rec.hidden = nil
		end
		local p0 = orb.Position
		T.play(T.get("BlackHole", "Spawn"), CFrame.new(p0), {
			follow = function(): Vector3? return orb.Parent and (orb.Position - p0) or nil end,
		})
		kit.sfx("BeamBlast", p0, { vol = 0.6, pitch = 1.3, maxLen = 0.6 })
		kit.sfx("Explosion", p0, { vol = 0.35, pitch = 1.6, maxLen = 0.4 })
		if near(p0, 70, kart) then
			FxA.impactFrame(rgb(255, 240, 255))
			FxA.speedLines(0.4, { colour = VIOLET, count = 40 })
		end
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
		startTunnel(rec, orb)
	end

	local function BlackHoleSpawn(kart: Model?, orb: BasePart?)
		local c = kit.chassisOf(kart)
		if c then kit.sfx("Charge", c.Position, { vol = 0.75, pitch = 0.9, maxLen = 0.6 }) end
		if typeof(orb) ~= "Instance" or not orb:IsA("BasePart") then return end
		local rec = { orb = orb, from = orb.Position }
		holes[orb] = rec
		-- the world holds its breath for the people near: darker, desaturated, violet
		if near(orb.Position, 70, kart) then
			FxA.dim(0.45, { tint = rgb(215, 190, 255), brightness = -0.14, saturation = -0.45, contrast = 0.2, fadeIn = 0.15, fadeOut = 0.3 })
		end
		local mt = playTwins(rec, orb, kart)
		if mt > 0 then task.delay(mt, startOrb, rec, orb, kart) else startOrb(rec, orb, kart) end
		local hum = kit.sfx("BeamRumble", orb, { vol = 0.55, pitch = 0.55, looped = true })
		rec.hum = typeof(hum) == "Instance" and hum or nil
		task.delay(LIFE + 0.5, function() stopRec(rec) end)
	end

	local function BlackHoleExplode(pos: Vector3?, radius: number?)
		if typeof(pos) ~= "Vector3" then return end
		local r = tonumber(radius) or CFG.BlastRadius or R0
		for orb, rec in holes do -- the ball that went off: drop its look now (the server removes the part next)
			if not orb.Parent or (orb.Position - pos).Magnitude < 8 then stopRec(rec) end
		end
		-- face the camera so the vertical rim rings read as circles
		local cam = workspace.CurrentCamera
		local cp = cam and cam.CFrame.Position or (pos + Vector3.new(0, 10, -30))
		local look = Vector3.new(cp.X - pos.X, 0, cp.Z - pos.Z)
		local cf = look.Magnitude > 0.1 and CFrame.lookAt(pos, pos + look) or CFrame.new(pos)
		local f = kit.floorAt(pos)
		T.play(T.get("BlackHole", "Explode"), cf, { floor = f, scale = r / R0 })
		kit.sfx("Charge", pos, { vol = 0.6, pitch = 2.4, maxLen = 0.15 })
		local close = near(pos, r * 3 + 25)
		if close then FxA.dim(0.2, { tint = rgb(215, 190, 255), brightness = -0.12, saturation = -0.3, contrast = 0.2, fadeIn = 0.1, fadeOut = 0.2 }) end
		task.delay(0.13, function()
			kit.sfx("Explosion", pos, { vol = 1, pitch = 0.7 })
			kit.sfx("BeamBlast", pos, { vol = 0.7, pitch = 0.7, maxLen = 1 })
			kit.shake(0.45, pos)
			local tun = T.get("BlackHole", "Tunnel")
			if tun then
				for _ = 1, 18 do
					local a = math.random() * math.pi * 2
					local d = Vector3.new(math.cos(a), 0, math.sin(a))
					addRock(tun, f + d * r * 0.4 + Vector3.new(0, 0.5, 0), d * (14 + math.random() * 18) + Vector3.new(0, 20 + math.random() * 22, 0), f.Y, 1.6, 40)
				end
			end
			if close then
				-- impact frame: white → violet high-contrast "negative" → back (≤ 0.5 s total)
				FxA.impactFrame()
				FxA.speedLines(0.45, { colour = VIOLET, count = 48, dark = true })
				FxA.edge(0.4, rgb(150, 90, 255))
			end
		end)
	end

	return { BlackHoleSpawn = BlackHoleSpawn, BlackHoleExplode = BlackHoleExplode }
end
