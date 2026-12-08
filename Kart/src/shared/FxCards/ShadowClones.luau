--!nonstrict
-- FxCards.ShadowClones "Shadow Clones" — anime v2 05.11 (owner: vfx; refs docs/references/anime_v2/ShadowClones).
-- Ninja shadow-clone skill (no names / logos / text).
--   ShadowClonesSpawn(kart, clones: {BasePart})  BIG white cartoon smoke "boom" at the caster (×2.2 of batch 5) + 5 white
--                                    smoke ribbons that swirl out and up + a chakra seal ring on the floor + radial
--                                    streaks; on the caster's screen: white-blue speed lines (≤ 0.4 s, Shared.FxAnime).
--                                    On EVERY carrier: a white "poof" with 2 ribbons, then a bright chakra copy of the
--                                    CASTER's kart (light-blue see-through Neon body, white Highlight outline, blue
--                                    chakra flames front/middle/back, white wisps, arcs, motes, blue-white trail). The
--                                    copy follows its carrier every frame: position = carrier position treated as a kart
--                                    CHASSIS centre, heading = direction of travel (the carrier's own rotation is ignored).
--                                    The server carrier is hidden locally. Carrier removed without a hit → small poof.
--   ShadowCloneHit(pos)              the nearest live clone (≤ 14 studs) vanishes in the signature white "poof" (×1.9,
--                                    3 ribbons, seal ring) + a fire pop and a blue shock ring; a white flash on the
--                                    screen (camera within 30 studs): anime impact frame (Shared.FxAnime). With no clone nearby the poof still plays.
-- Visual only (coder-combat owns carriers, fan-out, homing and the kill).
-- Templates (edit by hand in Studio): ReplicatedStorage.Assets.Vfx.V5.ShadowClones.{Puff, Pop, Clone, Vanish}
--   Puff / Pop / Vanish attrs Ribbons, RibbonR0, RibbonR1, RibbonTime, RibbonTurns, RibbonH, RibbonW (code ribbons).
--   Clone — attrs BodyColor, BodyTransparency, BodyMaterial, FillColor/FillTransparency/OutlineColor/OutlineTransparency
--           (Highlight), FadeIn, Scale; children Aura* attachments (flames/wisps/arcs/motes) + TA/TB + Trail → on the carrier
-- Budget: per clone = the kart's Visual parts (~300, local, anchored, BulkMoveTo) + 1 Highlight + ≈ 60 particles;
--         cast ≈ 110 particles + 5 trails; vanish ≈ 140 + 3 trails + 1 mesh. Lights: 1 per poof.
local RunService = game:GetService("RunService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local T = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("FxTemplate"))
local LIVE = RunService:IsRunning()
local STEP = LIVE and RunService.RenderStepped or RunService.Heartbeat
local MAX_LIFE = 15
local HIT_RADIUS = 14
local TRAIL_TEX = "rbxassetid://9035707329" -- Euphoric vfx pack / Projectile Trail

-- screen accents: shared Shared.FxAnime (local, <= 0.5 s, same look as the other anime skills)
local FxA = require(ReplicatedStorage.Shared:WaitForChild("FxAnime"))

return function(kit)
	local live = {} -- [rec] = true
	local conn = nil

	local KILL = { "Decal", "Texture", "ParticleEmitter", "Trail", "Beam", "PointLight", "SpotLight", "SurfaceLight", "Sound",
		"BillboardGui", "SurfaceGui", "Highlight", "SurfaceAppearance", "Fire", "Smoke", "Sparkles" }
	local function strip(d: Instance): boolean
		if d:IsA("LuaSourceContainer") or d:IsA("JointInstance") or d:IsA("WeldConstraint") or d:IsA("Constraint") then return true end
		for _, c in KILL do if d:IsA(c) then return true end end
		return false
	end

	-- chakra copy of the caster's Visual; offsets are relative to the caster's chassis
	local function makeBody(kart: Model, c: BasePart, tpl: Instance)
		local vis = kart:FindFirstChild("Visual")
		if not vis then return nil end
		local m = vis:Clone()
		m.Name = "FxShadowClone"
		local col = tpl:GetAttribute("BodyColor") or Color3.fromRGB(140, 200, 255)
		local tr = tpl:GetAttribute("BodyTransparency") or 0.45
		local mat = Enum.Material[tpl:GetAttribute("BodyMaterial") or "Neon"] or Enum.Material.Neon
		local k = tpl:GetAttribute("Scale") or 1
		local list, offs, targets = {}, {}, {}
		local inv = c.CFrame:Inverse()
		for _, d in m:GetDescendants() do
			if strip(d) then
				d:Destroy()
			elseif d:IsA("BasePart") then
				if d.Transparency >= 0.98 then
					d:Destroy()
				else
					d.Anchored, d.CanCollide, d.CanQuery, d.CanTouch, d.CastShadow = true, false, false, false, false
					d.Color, d.Material, d.Reflectance = col, mat, 0
					if d:IsA("MeshPart") then pcall(function() d.TextureID = "" end) end
					if d:IsA("UnionOperation") then d.UsePartColor = true end
					local off = inv * d.CFrame
					if k ~= 1 then off = off.Rotation + off.Position * k; d.Size *= k end
					table.insert(list, d)
					table.insert(offs, off)
					table.insert(targets, math.max(d.Transparency, tr))
					d.Transparency = 1
				end
			end
		end
		local hl = Instance.new("Highlight")
		hl.Name = "FxShadowOutline"
		hl.FillColor = tpl:GetAttribute("FillColor") or Color3.fromRGB(70, 150, 255)
		hl.OutlineColor = tpl:GetAttribute("OutlineColor") or Color3.fromRGB(235, 248, 255)
		hl.FillTransparency, hl.OutlineTransparency = 1, 1
		hl.DepthMode = Enum.HighlightDepthMode.Occluded
		hl.Adornee = m
		hl.Parent = m
		m.Parent = kit.runtimeFolder()
		return { model = m, parts = list, offs = offs, targets = targets, hl = hl,
			fill = tpl:GetAttribute("FillTransparency") or 0.6, outline = tpl:GetAttribute("OutlineTransparency") or 0 }
	end

	local function hide(inst: Instance)
		local out = {}
		if inst:IsA("BasePart") then table.insert(out, inst) end
		for _, d in inst:GetDescendants() do
			if d:IsA("BasePart") then table.insert(out, d)
			elseif d:IsA("ParticleEmitter") or d:IsA("Trail") or d:IsA("Beam") then d.Enabled = false end
		end
		for _, p in out do p.LocalTransparencyModifier = 1 end
	end

	-- white smoke ribbons swirling out and up around a point (Kakashi / JJS-Naruto smoke swirl); params on the template
	local function ribbons(tpl: Instance?, ground: Vector3, k: number?)
		if not tpl then return end
		local n = tpl:GetAttribute("Ribbons") or 0
		if n <= 0 then return end
		k = k or 1
		local r0 = (tpl:GetAttribute("RibbonR0") or 3) * k
		local r1 = (tpl:GetAttribute("RibbonR1") or 12) * k
		local dur = tpl:GetAttribute("RibbonTime") or 0.6
		local turns = tpl:GetAttribute("RibbonTurns") or 1.2
		local H = (tpl:GetAttribute("RibbonH") or 5) * k
		local W = (tpl:GetAttribute("RibbonW") or 2) * k
		local items = {}
		local base = math.random() * math.pi * 2
		for i = 1, n do
			local p = Instance.new("Part")
			p.Name = "FxSmokeRibbon"
			p.Size = Vector3.new(0.2, 0.2, 0.2)
			p.Transparency = 1
			p.Anchored, p.CanCollide, p.CanQuery, p.CanTouch, p.CastShadow = true, false, false, false, false
			p.CFrame = CFrame.new(ground)
			local a0, a1 = Instance.new("Attachment"), Instance.new("Attachment")
			a0.Position, a1.Position = Vector3.new(0, W / 2, 0), Vector3.new(0, -W / 2, 0)
			a0.Parent, a1.Parent = p, p
			local t = Instance.new("Trail")
			t.Attachment0, t.Attachment1 = a0, a1
			t.Texture = TRAIL_TEX
			t.TextureMode = Enum.TextureMode.Stretch
			t.FaceCamera = true
			t.LightEmission, t.LightInfluence, t.Brightness = 0.25, 0.3, 1.3
			t.Lifetime = dur * 0.6
			t.MinLength = 0.2
			t.Color = ColorSequence.new(Color3.new(1, 1, 1), Color3.fromRGB(205, 220, 245))
			t.Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.05), NumberSequenceKeypoint.new(0.6, 0.35), NumberSequenceKeypoint.new(1, 1) })
			t.WidthScale = NumberSequence.new({ NumberSequenceKeypoint.new(0, 1), NumberSequenceKeypoint.new(1, 0.15) })
			t.Parent = p
			p.Parent = kit.runtimeFolder()
			table.insert(items, { p = p, t = t, ph = base + (i - 1) / n * math.pi * 2, tilt = (math.random() - 0.5) * 0.6, dirn = (i % 2 == 0) and -1 or 1 })
		end
		local t0 = os.clock()
		local c2
		c2 = STEP:Connect(function()
			if workspace:GetAttribute("FxPause") then return end
			local u = (os.clock() - t0) / dur
			if u >= 1 then
				c2:Disconnect()
				for _, it in items do
					it.t.Enabled = false
					task.delay(it.t.Lifetime + 0.1, function() it.p:Destroy() end)
				end
				return
			end
			local e = 1 - (1 - u) ^ 2.4 -- fast out, slow tail
			for _, it in items do
				local ang = it.ph + it.dirn * turns * math.pi * 2 * e
				local r = r0 + (r1 - r0) * e
				local h = H * (0.15 + 0.85 * e ^ 0.8) + math.sin(ang * 2) * it.tilt * r * 0.3
				it.p.CFrame = CFrame.new(ground + Vector3.new(math.cos(ang) * r, h, math.sin(ang) * r))
			end
		end)
	end

	local function floorCF(pos: Vector3, look: Vector3?): (CFrame, Vector3)
		local f = kit.floorAt(pos)
		return CFrame.lookAt(pos, pos + (look or Vector3.zAxis)), f
	end

	local function poof(name: string, pos: Vector3)
		local cf, f = floorCF(pos)
		local tpl = T.get("ShadowClones", name)
		T.play(tpl, cf, { floor = f })
		ribbons(tpl, f + Vector3.new(0, 0.5, 0))
	end

	local function destroyRec(rec, fade: number?)
		if rec.dead then return end
		rec.dead = true
		live[rec] = nil
		for _, x in rec.fx do
			if x:IsA("Trail") then x.Enabled = false end
			for _, e in x:GetChildren() do if e:IsA("ParticleEmitter") then e.Enabled = false end end
			task.delay(0.8, function() x:Destroy() end)
		end
		local b = rec.body
		if b then
			local t = fade or 0
			if t <= 0 then b.model:Destroy() else
				rec.fadeOut = { t0 = os.clock(), dur = t }
				task.delay(t + 0.1, function() b.model:Destroy() end)
			end
		end
	end

	local function step(dt)
		if workspace:GetAttribute("FxPause") then return end
		local now = os.clock()
		local parts, cfs = {}, {}
		for rec in live do
			local car = rec.carrier
			local alive = car.Parent ~= nil and now - rec.t0 < MAX_LIFE
			if alive then
				local p = car.Position
				local mv = Vector3.new(p.X - rec.last.X, 0, p.Z - rec.last.Z)
				if mv.Magnitude > 0.02 then rec.heading = rec.heading:Lerp(mv.Unit, math.clamp(dt * 14, 0, 1)) end
				rec.last = p
				rec.pos = p
				local h = rec.heading.Magnitude > 1e-3 and rec.heading.Unit or Vector3.zAxis
				local cf = CFrame.lookAt(p, p + h)
				local b = rec.body
				if b then
					for i, d in b.parts do
						table.insert(parts, d)
						table.insert(cfs, cf * b.offs[i])
					end
					local u = math.clamp((now - rec.t0) / rec.fadeIn, 0, 1)
					if u < 1 or not rec.shown then
						for i, d in b.parts do d.Transparency = 1 - (1 - b.targets[i]) * u end
						b.hl.FillTransparency = 1 - (1 - b.fill) * u
						b.hl.OutlineTransparency = 1 - (1 - b.outline) * u
						rec.shown = u >= 1
					end
				end
			elseif not rec.goneAt then
				rec.goneAt = now -- carrier removed: wait a moment for a ShadowCloneHit that may claim it
				if rec.body then rec.body.model.Parent = nil end
			elseif now - rec.goneAt > 0.15 then
				if not rec.hit then poof("Pop", rec.pos) end
				destroyRec(rec)
			end
		end
		if #parts > 0 then workspace:BulkMoveTo(parts, cfs, Enum.BulkMoveMode.FireCFrameChanged) end
		if next(live) == nil and conn then conn:Disconnect(); conn = nil end
	end

	local function ShadowClonesSpawn(kart: Model?, clones: { BasePart }?)
		local c = kit.chassisOf(kart)
		local tpl = T.get("ShadowClones", "Clone")
		if not c then return end
		local look = Vector3.new(c.CFrame.LookVector.X, 0, c.CFrame.LookVector.Z)
		look = look.Magnitude > 1e-3 and look.Unit or Vector3.zAxis
		local f = kit.floorAt(c.Position)
		local ks = kit.kartScale(kart)
		local puff = T.get("ShadowClones", "Puff")
		T.play(puff, CFrame.lookAt(c.Position, c.Position + look), { floor = f, scale = ks })
		ribbons(puff, f + Vector3.new(0, 0.5, 0), ks)
		kit.sfx("BalloonPop", c.Position, { vol = 1, pitch = 0.45 })
		kit.sfx("Whoosh", c.Position, { vol = 0.8, pitch = 0.6 })
		if kit.isLocal(kart) then
			kit.shake(0.12)
			FxA.speedLines(0.4, { colour = Color3.fromRGB(150, 205, 255), count = 36 })
		end
		if not tpl or type(clones) ~= "table" then return end
		for _, car in clones do
			local p = kit.partOf(car)
			if p then
				hide(car)
				local rec = { carrier = p, t0 = os.clock(), last = p.Position, pos = p.Position, heading = look, fx = {},
					fadeIn = tpl:GetAttribute("FadeIn") or 0.2 }
				rec.body = makeBody(kart, c, tpl)
				for _, a in tpl:GetChildren() do
					if a:IsA("Attachment") and a.Name:sub(1, 4) == "Aura" then
						local x = a:Clone()
						x.Parent = p
						for _, e in x:GetChildren() do if e:IsA("ParticleEmitter") then e.Enabled = true end end
						table.insert(rec.fx, x)
					end
				end
				local ta, tb = tpl:FindFirstChild("TA"), tpl:FindFirstChild("TB")
				local trail = tpl:FindFirstChildWhichIsA("Trail")
				if ta and tb and trail then
					local a0, a1, t = ta:Clone(), tb:Clone(), trail:Clone()
					a0.Parent, a1.Parent = p, p
					t.Attachment0, t.Attachment1 = a0, a1
					t.Enabled = true
					t.Parent = p
					table.insert(rec.fx, a0); table.insert(rec.fx, a1); table.insert(rec.fx, t)
				end
				live[rec] = true
				poof("Pop", p.Position)
			end
		end
		if not conn and next(live) then conn = STEP:Connect(step) end
	end

	local function ShadowCloneHit(pos: Vector3?)
		if typeof(pos) ~= "Vector3" then return end
		local best, bd = nil, HIT_RADIUS
		for rec in live do
			if not rec.hit then
				local d = (rec.pos - pos).Magnitude
				if d < bd then best, bd = rec, d end
			end
		end
		if best then
			best.hit = true
			destroyRec(best)
		end
		local cf, f = floorCF(pos)
		local tpl = T.get("ShadowClones", "Vanish")
		T.play(tpl, cf, { floor = f })
		ribbons(tpl, f + Vector3.new(0, 0.5, 0))
		kit.sfx("BalloonPop", pos, { vol = 1, pitch = 0.45 })
		kit.sfx("Explosion", pos, { vol = 0.5, pitch = 1.25, maxLen = 0.8 })
		kit.shake(0.3, pos)
		if FxA.near(pos, 30) then FxA.impactFrame() end
	end

	return { ShadowClonesSpawn = ShadowClonesSpawn, ShadowCloneHit = ShadowCloneHit }
end
