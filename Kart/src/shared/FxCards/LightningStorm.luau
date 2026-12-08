--!nonstrict
-- FxCards.LightningStorm "Lightning Storm" — VFX batch 7 (owner: vfx, 04.11). Epic card, whole arena.
--   StormStart(kart, duration)  duration s (default 6). Cast burst on the kart (cyan flash, upward sparks + bolts, ring).
--                               A deck of churning dark storm clouds forms over the arena (Cloud.Height above the floor,
--                               sized to workspace.Arena, Cloud.FadeIn), lit from inside by sheet-lightning flashes and
--                               cloud-to-cloud bolts; low thunder. In the game only (never in Edit) the sky darkens to a cold
--                               blue (own ColorCorrection + Lighting.OutdoorAmbient/Exposure + Atmosphere tween, restored
--                               EXACTLY, overlapping storms extend one tint). Ends by itself after `duration`.
--   StormWarn(pos, seconds?)    glowing warning circle on the floor for `seconds` (default 0.6): white-cyan rim, fill, ring
--                               closing onto the rim, crawling ground arcs, rising motes, cold light fading in.
--   StormStrike(pos)            a huge branching bolt from the clouds (white Neon core + cyan glow + halo, Chain Lightning
--                               look x2.3), sky flash in the clouds (+ a short world flash in the game), ground impact:
--                               white flash, electric burst, residual arcs, upward sparks, rock chunks, dust ring, double
--                               ring + shock mesh, glowing scorch mark; heavy thunder + shake.
--                               Server: StormWarn(p, 0.6) then StormStrike(p) 0.6 s later, damage at the strike.
-- Visual only (no stun / slow). coder-combat owns targets and timing.
-- Templates (edit by hand): ReplicatedStorage.Assets.Vfx.V5.Storm.{Cast, Cloud, Warn, Bolt, CloudBolt, Strike}
--   Cloud attrs: Height (studs above floor), FadeIn, FadeOut, MaxSize, BoltEvery (s), RefArea (Rate is per RefArea studs²)
--   Warn attrs: Radius (4.5)     Bolt / CloudBolt: copies of ChainLightning.Bolt attrs (SegLen, Jitter, Branches, widths …)
-- Budget: clouds ≈ 70-110 big alpha particles over the whole arena + ≈ 4/s flashes; strike ≈ 40 Neon parts + 16 beams
-- for 0.42 s + ≈ 110 particles + 1 light.
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")
local Lighting = game:GetService("Lighting")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local T = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("FxTemplate"))
local STEP = RunService:IsRunning() and RunService.RenderStepped or RunService.Heartbeat
local IN_GAME = RunService:IsRunning()

return function(kit)
	local function A(tpl, n, d) local v = tpl and tpl:GetAttribute(n); return type(v) == "number" and v or d end
	local rgb = kit.rgb

	local function perp(dir: Vector3): (Vector3, Vector3)
		local u = math.abs(dir.Y) < 0.95 and Vector3.yAxis or Vector3.xAxis
		local a = dir:Cross(u).Unit
		return a, dir:Cross(a).Unit
	end

	-- jagged flickering bolt (same build as FxCards.ChainLightning / TeslaCoil, template-driven)
	local function bolt(name: string, a0: Vector3, b0: Vector3)
		local tpl = T.get("Storm", name)
		if not tpl then return end
		local coreT, glowT, haloT = tpl:FindFirstChild("Core"), tpl:FindFirstChild("Glow"), tpl:FindFirstChild("Halo")
		if not (coreT and glowT) then return end
		local segLen, jit = A(tpl, "SegLen", 4.5), A(tpl, "Jitter", 3)
		local flick, life, fade = A(tpl, "Flicker", 0.05), A(tpl, "Life", 0.42), A(tpl, "Fade", 0.18)
		local nBr, brLen = A(tpl, "Branches", 6), A(tpl, "BranchLen", 9)
		local cw, gw, hw = A(tpl, "CoreWidth", 0.5), A(tpl, "GlowWidth", 1.4), A(tpl, "HaloWidth", 8)
		local folder = Instance.new("Folder")
		folder.Name = "FxStormBolt"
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
				local x0, x1 = Instance.new("Attachment"), Instance.new("Attachment")
				x0.Parent, x1.Parent = workspace.Terrain, workspace.Terrain
				local bm = haloT:Clone()
				bm.Attachment0, bm.Attachment1 = x0, x1
				bm.Parent = folder
				b = { a0 = x0, a1 = x1, bm = bm }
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
			local d = b0 - a0
			local L = d.Magnitude
			if L < 0.1 then return end
			local dir = d / L
			local u, v = perp(dir)
			local n = math.max(3, math.floor(L / segLen + 0.5))
			local pts = { a0 }
			for i = 1, n - 1 do
				local t = i / n
				local r = jit * math.sin(t * math.pi) ^ 0.6 * (0.45 + math.random() * 0.55)
				local ang = math.random() * math.pi * 2
				table.insert(pts, a0 + d * t + (u * math.cos(ang) + v * math.sin(ang)) * r)
			end
			table.insert(pts, b0)
			for i = 1, #pts - 1 do place(pts[i], pts[i + 1], 1, true) end
			for _ = 1, nBr do
				local j = math.random(2, math.max(2, #pts - 2))
				local p = pts[j]
				local ang = math.random() * math.pi * 2
				local side = (u * math.cos(ang) + v * math.sin(ang))
				local q1 = p + (dir * 0.8 + side).Unit * brLen * (0.5 + math.random() * 0.4)
				local q2 = q1 + (dir * 0.6 + side + (u * math.random() - v * math.random()) * 0.6).Unit * brLen * 0.5
				place(p, q1, 0.6, false)
				place(q1, q2, 0.4, false)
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
				rebuild(1)
			end
			for i = 1, used do pool[i].glow.Transparency = 1 - (1 - pool[i].gt) * k end
			for i = 1, used do pool[i].core.Transparency = k < 0.999 and (1 - k) * 0.8 or 0 end
			for i = 1, usedB do beams[i].bm.Transparency = NumberSequence.new(1 - 0.75 * k) end
		end)
	end

	---------------------------------------------------------------------------------------------------
	-- Sky: darken to a cold storm blue (game only, restored exactly; overlapping storms extend one tint)
	---------------------------------------------------------------------------------------------------
	local sky = { Until = 0, CC = nil, Saved = nil, Token = 0 }
	local function tw(inst, t, props, style, dir)
		local x = TweenService:Create(inst, TweenInfo.new(t, style or Enum.EasingStyle.Quad, dir or Enum.EasingDirection.Out), props)
		x:Play()
		return x
	end
	local function skyOn(seconds: number)
		if not IN_GAME then return end
		sky.Token += 1
		local my = sky.Token
		sky.Until = math.max(sky.Until, os.clock() + seconds)
		local atm = Lighting:FindFirstChildOfClass("Atmosphere")
		if not sky.Saved then
			sky.Saved = {
				OutdoorAmbient = Lighting.OutdoorAmbient, Exposure = Lighting.ExposureCompensation,
				Atm = atm and { Color = atm.Color, Decay = atm.Decay, Haze = atm.Haze, Glare = atm.Glare, Density = atm.Density } or nil,
			}
		end
		if not sky.CC or not sky.CC.Parent then
			local cc = Instance.new("ColorCorrectionEffect")
			cc.Name = "FxStormSky"
			cc.Parent = Lighting
			sky.CC = cc
		end
		local s = sky.Saved
		tw(sky.CC, 1, { TintColor = rgb(196, 208, 255), Brightness = -0.06, Contrast = 0.16, Saturation = -0.28 })
		tw(Lighting, 1, { OutdoorAmbient = rgb(78, 88, 122), ExposureCompensation = s.Exposure - 0.55 })
		if atm and s.Atm then
			tw(atm, 1, { Color = rgb(96, 108, 140), Decay = rgb(30, 34, 52), Haze = math.max(s.Atm.Haze, 2.2), Glare = 0, Density = math.max(s.Atm.Density, 0.38) })
		end
		task.delay(seconds, function()
			if my ~= sky.Token or os.clock() < sky.Until - 0.05 then return end
			local OUT = 1.4
			if sky.CC then
				local cc = sky.CC
				tw(cc, OUT, { TintColor = Color3.new(1, 1, 1), Brightness = 0, Contrast = 0, Saturation = 0 }, Enum.EasingStyle.Quad, Enum.EasingDirection.InOut)
				task.delay(OUT + 0.1, function() cc:Destroy() end)
				sky.CC = nil
			end
			tw(Lighting, OUT, { OutdoorAmbient = s.OutdoorAmbient, ExposureCompensation = s.Exposure }, Enum.EasingStyle.Quad, Enum.EasingDirection.InOut)
			if atm and s.Atm then tw(atm, OUT, s.Atm, Enum.EasingStyle.Quad, Enum.EasingDirection.InOut) end
			task.delay(OUT + 0.05, function()
				if my == sky.Token then
					Lighting.OutdoorAmbient, Lighting.ExposureCompensation = s.OutdoorAmbient, s.Exposure
					if atm and s.Atm then for k, v in s.Atm do atm[k] = v end end
					sky.Saved = nil
				end
			end)
		end)
	end
	local function skyFlash()
		if not IN_GAME or not sky.CC then return end
		local cc = sky.CC
		cc.Brightness = 0.22
		tw(cc, 0.25, { Brightness = -0.06 })
	end

	---------------------------------------------------------------------------------------------------
	-- Clouds over the arena
	---------------------------------------------------------------------------------------------------
	local storm = nil -- { deck, until, centre, size, y, nextBolt }
	local cloudConn = nil
	local function arenaBox(near: Vector3): (Vector3, Vector3)
		if kit.arenaBox then return kit.arenaBox() end
		local a = workspace:FindFirstChild("Arena")
		if a and a:IsA("Model") then
			local cf, s = a:GetBoundingBox()
			return Vector3.new(cf.Position.X, cf.Position.Y - s.Y / 2, cf.Position.Z), s
		end
		return near, Vector3.new(200, 0, 200)
	end
	local function cloudY(near: Vector3): number
		if storm then return storm.y end
		local tpl = T.get("Storm", "Cloud")
		return kit.floorAt(near).Y + A(tpl, "Height", 38)
	end
	local function cloudStep()
		if workspace:GetAttribute("FxPause") then return end
		local now = os.clock()
		local s = storm
		if not s then if cloudConn then cloudConn:Disconnect(); cloudConn = nil end return end
		if now >= s.Until then
			if not s.off then
				s.off = true
				for _, e in s.emitters do e.Enabled = false end
				local d = s.deck
				task.delay(s.fadeOut, function() d:Destroy() end)
			end
			if now >= s.Until + s.fadeOut then storm = nil end
			return
		end
		-- cloud-to-cloud bolts
		if now >= s.nextBolt then
			s.nextBolt = now + s.boltEvery * (0.6 + math.random() * 0.8)
			local hx, hz = s.size.X * 0.42, s.size.Z * 0.42
			local a = s.centre + Vector3.new((math.random() * 2 - 1) * hx, s.y - 1 + math.random() * 3, (math.random() * 2 - 1) * hz)
			local ang = math.random() * 6.28
			local b = a + Vector3.new(math.cos(ang), (math.random() - 0.5) * 0.3, math.sin(ang)) * (14 + math.random() * 16)
			bolt("CloudBolt", a, b)
		end
	end

	local function StormStart(kart: Model?, duration: number?)
		local dur = math.max(tonumber(duration) or 6, 0.5)
		local c = kit.chassisOf(kart)
		local tpl = T.get("Storm", "Cloud")
		if c then
			T.play(T.get("Storm", "Cast"), c.CFrame, { parent = c })
			kit.sfx("Charge", c.Position, { vol = 0.5, pitch = 1.3, maxLen = 0.5 })
		end
		local near = c and c.Position or Vector3.zero
		kit.sfx("Thunder", near, { vol = 0.55, pitch = 0.7 })
		skyOn(dur)
		if storm and not storm.off then
			storm.Until = math.max(storm.Until, os.clock() + dur)
			return
		end
		if storm and storm.deck then storm.deck:Destroy() end
		local deckT = tpl and tpl:FindFirstChild("Deck")
		if not deckT then return end
		local centre, size = arenaBox(near)
		local maxS = A(tpl, "MaxSize", 320)
		local sx, sz = math.min(size.X, maxS), math.min(size.Z, maxS)
		local y = kit.floorAt(Vector3.new(centre.X, near.Y + 5, centre.Z)).Y
		if c then y = math.min(y, kit.floorAt(near).Y) end
		y += A(tpl, "Height", 38)
		local deck = deckT:Clone()
		deck.Size = Vector3.new(sx, deck.Size.Y, sz)
		deck.CFrame = CFrame.new(centre.X, y, centre.Z)
		deck.Anchored, deck.CanCollide, deck.CanQuery, deck.CanTouch = true, false, false, false
		deck.Transparency = 1
		local areaK = (sx * sz) / A(tpl, "RefArea", 40000)
		local emitters = {}
		for _, e in deck:GetDescendants() do
			if e:IsA("ParticleEmitter") then
				e.Rate = e.Rate * areaK
				e.Enabled = true
				table.insert(emitters, e)
			end
		end
		deck.Parent = kit.runtimeFolder()
		-- pre-fill so the deck is already there after FadeIn
		local fadeIn = A(tpl, "FadeIn", 1.2)
		for _, e in emitters do
			if e:GetAttribute("Prefill") then e:Emit(math.floor(e.Rate * e.Lifetime.Max * 0.5 + 0.5)) end
		end
		storm = { deck = deck, emitters = emitters, Until = os.clock() + dur, centre = Vector3.new(centre.X, 0, centre.Z), size = Vector3.new(sx, 0, sz),
			y = y, nextBolt = os.clock() + fadeIn * 0.5, boltEvery = A(tpl, "BoltEvery", 0.6), fadeOut = A(tpl, "FadeOut", 2.5) }
		if not cloudConn then cloudConn = STEP:Connect(cloudStep) end
	end

	local function StormWarn(pos: Vector3?, seconds: number?)
		if typeof(pos) ~= "Vector3" then return end
		local S = math.max(tonumber(seconds) or 0.6, 0.1)
		local g = kit.floorAt(pos)
		local tpl = T.get("Storm", "Warn")
		T.play(tpl, CFrame.new(g), { floor = g, duration = S, scale = A(tpl, "Radius", 4.5) / 7 })
		kit.sfx("Charge", g, { vol = 0.35, pitch = 1.8 / math.max(S / 0.6, 0.5), maxLen = S })
	end

	local function StormStrike(pos: Vector3?)
		if typeof(pos) ~= "Vector3" then return end
		local g = kit.floorAt(pos)
		local top = Vector3.new(g.X + (math.random() * 2 - 1) * 7, cloudY(g), g.Z + (math.random() * 2 - 1) * 7)
		bolt("Bolt", top, g + Vector3.new(0, 0.2, 0))
		T.play(T.get("Storm", "Strike"), CFrame.new(g), { floor = g })
		T.play(T.get("Storm", "SkyFlash"), CFrame.new(top))
		skyFlash()
		kit.sfx("Thunder", g, { vol = 1, pitch = 0.95 })
		kit.sfx("BeamBlast", g, { vol = 0.4, pitch = 1.6, maxLen = 0.6 })
		kit.sfx("Debris", g, { vol = 0.35, pitch = 1.2 })
		kit.shake(0.45, g)
		local me = kit.localKart and kit.localKart()
		local mc = me and kit.chassisOf(me)
		if mc and (mc.Position - g).Magnitude < 40 then kit.screenFlash(Color3.fromRGB(220, 236, 255), 0.28, 0.14) end
	end

	return { StormStart = StormStart, StormWarn = StormWarn, StormStrike = StormStrike }
end
