--!nonstrict
-- FxCards.MeteorRain — VFX batch 2 (owner: vfx, 04.11). Mythic card: 6 s, ~3 meteors/s, 0.7 s warning, 45 dmg + fire patch.
-- Replaces Fx.MeteorRainStart / Fx.MeteorWarn / Fx.MeteorImpact; CardCast / CardHit only for cardId "MeteorRain".
-- Look and timing live in READY TEMPLATES: ReplicatedStorage.Assets.Vfx.V5.MeteorRain.{Start, Warn, Meteor, Impact, GroundFire}
-- (Euphoric VFX Pack, Toolbox fire flipbooks, AstricFox meshes; "Src" attribute = source). Code only plays them, moves the rock
-- (Assets.Cards.Meteor) along its fall, tints the sky and shows the banner.
--   Start       caster: flash, fire column into the sky, ring 4→30, sparks; a burning rim + licks + embers follow the caster
--               for the whole rain (the caster is never a target — server rule).
--   Warn        floor: red rim at the exact radius, orange fill, white-gold ring closing onto the rim at impact, a dark shadow
--               that grows; red light fades in. Meanwhile a burning rock falls from the sky on a slant (all meteors of one
--               rain come from the same side), accelerating; fire wrap, flame tail, dark smoke trail, embers, Trail, shell.
--   Impact      flash, fireball + realistic blast + flame tongues, sparks, rocks, smoke; ground ring, glowing crater, scorch,
--               burst shockwave mesh.
--   GroundFire  the burning patch (CardConfig PatchRadius / PatchTime): lava glow, 6 flame spots, embers, smoke, light.
--   Sky         (game only, never in Edit) darker red tint via own ColorCorrection + Atmosphere/OutdoorAmbient tween, restored
--               exactly; several casts extend one tint (token), no conflicts.
-- Budget (worst case 3 meteors/s): ~70 particles per falling meteor, ~95 per impact, ~45 per fire patch. Lights ≤ 1 per event.
local TweenService = game:GetService("TweenService")
local RunService = game:GetService("RunService")
local Debris = game:GetService("Debris")
local Lighting = game:GetService("Lighting")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local T = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("FxTemplate"))

return function(kit)
	local rgb = kit.rgb
	local WHITE = kit.WHITE
	local COL = kit.CARD_COL and kit.CARD_COL.MeteorRain or rgb(255, 130, 40)
	local HOT = rgb(255, 246, 215)
	local YEL = rgb(255, 205, 80)
	local RED = rgb(225, 45, 20)
	local EMBER = rgb(150, 25, 10)
	local prevCast, prevHit = kit.impl.CardCast, kit.impl.CardHit
	local STEP = RunService:IsRunning() and RunService.RenderStepped or RunService.Heartbeat
	local IN_GAME = RunService:IsRunning()

	local RADIUS, PATCH_R, PATCH_T = 7, 6, 2
	do
		local ok, cc = pcall(function() return require(ReplicatedStorage.Shared.CardConfig) end)
		local m = ok and type(cc) == "table" and cc.Cards and cc.Cards.MeteorRain
		if m then
			RADIUS = tonumber(m.Radius) or RADIUS
			PATCH_R = tonumber(m.PatchRadius) or PATCH_R
			PATCH_T = tonumber(m.PatchTime) or PATCH_T
		end
	end

	local function tw(o: Instance, t: number, props, style: Enum.EasingStyle?, dir: Enum.EasingDirection?)
		local x = TweenService:Create(o, TweenInfo.new(t, style or Enum.EasingStyle.Quint, dir or Enum.EasingDirection.Out), props)
		x:Play()
		return x
	end
	local function seq(...)
		local a, k = { ... }, {}
		for i = 1, #a, 2 do table.insert(k, NumberSequenceKeypoint.new(a[i], a[i + 1])) end
		return NumberSequence.new(k)
	end
	local function cseq(...)
		local a, k = { ... }, {}
		for i = 1, #a, 2 do table.insert(k, ColorSequenceKeypoint.new(a[i], a[i + 1])) end
		return ColorSequence.new(k)
	end

	---------------------------------------------------------------------------------------------------
	-- Sky: darken + redden (own ColorCorrection + Atmosphere/OutdoorAmbient tween, restored exactly). Game only.
	---------------------------------------------------------------------------------------------------
	local sky = { Until = 0, CC = nil :: ColorCorrectionEffect?, Saved = nil :: any, Token = 0 }
	local function skyOn(seconds: number)
		if not IN_GAME then return end -- Edit preview must never touch the real Lighting
		sky.Token += 1
		local my = sky.Token
		sky.Until = math.max(sky.Until, os.clock() + seconds)
		local atm = Lighting:FindFirstChildOfClass("Atmosphere")
		if not sky.Saved then
			sky.Saved = {
				OutdoorAmbient = Lighting.OutdoorAmbient,
				Exposure = Lighting.ExposureCompensation,
				Atm = atm and { Color = atm.Color, Decay = atm.Decay, Haze = atm.Haze, Glare = atm.Glare, Density = atm.Density } or nil,
			}
		end
		if not sky.CC or not sky.CC.Parent then
			local cc = Instance.new("ColorCorrectionEffect")
			cc.Name = "FxMeteorSky"
			cc.Parent = Lighting
			sky.CC = cc
		end
		local s = sky.Saved
		local IN = 0.9
		tw(sky.CC, IN, { TintColor = rgb(255, 196, 170), Brightness = -0.05, Contrast = 0.14, Saturation = 0.12 }, Enum.EasingStyle.Quad)
		tw(Lighting, IN, { OutdoorAmbient = rgb(150, 78, 66), ExposureCompensation = s.Exposure - 0.3 }, Enum.EasingStyle.Quad)
		if atm and s.Atm then
			tw(atm, IN, {
				Color = rgb(210, 96, 72), Decay = rgb(80, 14, 22), Haze = math.max(s.Atm.Haze, 1.7),
				Glare = math.max(s.Atm.Glare, 0.6), Density = s.Atm.Density,
			}, Enum.EasingStyle.Quad)
		end
		task.delay(seconds, function()
			if my ~= sky.Token or os.clock() < sky.Until - 0.05 then return end
			local OUT = 1.3
			if sky.CC then
				tw(sky.CC, OUT, { TintColor = WHITE, Brightness = 0, Contrast = 0, Saturation = 0 }, Enum.EasingStyle.Quad, Enum.EasingDirection.InOut)
				Debris:AddItem(sky.CC, OUT + 0.1)
				sky.CC = nil
			end
			tw(Lighting, OUT, { OutdoorAmbient = s.OutdoorAmbient, ExposureCompensation = s.Exposure }, Enum.EasingStyle.Quad, Enum.EasingDirection.InOut)
			if atm and s.Atm then tw(atm, OUT, s.Atm, Enum.EasingStyle.Quad, Enum.EasingDirection.InOut) end
			task.delay(OUT + 0.05, function()
				if my == sky.Token then
					-- hard restore (tween may have been interrupted)
					Lighting.OutdoorAmbient, Lighting.ExposureCompensation = s.OutdoorAmbient, s.Exposure
					if atm and s.Atm then for k, v in s.Atm do atm[k] = v end end
					sky.Saved = nil
				end
			end)
		end)
	end

	---------------------------------------------------------------------------------------------------
	-- Banner "METEOR RAIN!" (screen text; v3 look, Daniil liked it)
	---------------------------------------------------------------------------------------------------
	local function banner(text: string, big: boolean)
		local lp = Players.LocalPlayer
		local pg = lp and lp:FindFirstChildOfClass("PlayerGui")
		if not pg then return end
		local g = Instance.new("ScreenGui")
		g.Name = "FxMeteorBanner"
		g.IgnoreGuiInset = true
		g.ResetOnSpawn = false
		g.DisplayOrder = 6
		g.Parent = pg
		local holder = Instance.new("Frame")
		holder.BackgroundTransparency = 1
		holder.AnchorPoint = Vector2.new(0.5, 0.5)
		holder.Position = UDim2.fromScale(0.5, big and 0.3 or 0.2)
		holder.Size = UDim2.fromScale(big and 0.62 or 0.4, big and 0.15 or 0.09)
		holder.Rotation = -5
		holder.Parent = g
		local sc = Instance.new("UIScale")
		sc.Scale = 2.4
		sc.Parent = holder
		-- slash bar behind the word
		local bar = Instance.new("Frame")
		bar.BorderSizePixel = 0
		bar.AnchorPoint = Vector2.new(0.5, 0.5)
		bar.Position = UDim2.fromScale(0.5, 0.55)
		bar.Size = UDim2.fromScale(0, 0.62)
		bar.BackgroundColor3 = RED
		bar.Parent = holder
		local bg = Instance.new("UIGradient")
		bg.Color = cseq(0, EMBER, 0.5, RED, 1, EMBER)
		bg.Transparency = seq(0, 1, 0.12, 0.1, 0.88, 0.1, 1, 1)
		bg.Parent = bar
		local core = bar:Clone()
		core.Size = UDim2.fromScale(0, 0.1)
		core.BackgroundColor3 = HOT
		core:FindFirstChildOfClass("UIGradient").Color = cseq(0, HOT, 1, YEL)
		core.Position = UDim2.fromScale(0.5, 0.88)
		core.Parent = holder
		local t = Instance.new("TextLabel")
		t.BackgroundTransparency = 1
		t.Size = UDim2.fromScale(1, 1)
		t.Font = Enum.Font.LuckiestGuy
		t.TextScaled = true
		t.Text = text
		t.TextColor3 = WHITE
		t.Parent = holder
		local grad = Instance.new("UIGradient")
		grad.Color = cseq(0, HOT, 0.45, YEL, 0.75, COL, 1, RED)
		grad.Rotation = 90
		grad.Parent = t
		local st = Instance.new("UIStroke")
		st.Thickness = big and 5 or 3
		st.Color = rgb(70, 8, 4)
		st.Parent = t
		tw(sc, 0.28, { Scale = 1 }, Enum.EasingStyle.Back)
		tw(bar, 0.22, { Size = UDim2.fromScale(1.15, 0.62) }, Enum.EasingStyle.Quint)
		tw(core, 0.3, { Size = UDim2.fromScale(1.05, 0.1) }, Enum.EasingStyle.Quint)
		-- small impact jitter after the slam
		task.delay(0.28, function()
			for i = 1, 4 do
				if not holder.Parent then return end
				holder.Position = UDim2.fromScale(0.5 + (math.random() - 0.5) * 0.012, (big and 0.3 or 0.2) + (math.random() - 0.5) * 0.012)
				task.wait(0.03)
			end
			holder.Position = UDim2.fromScale(0.5, big and 0.3 or 0.2)
			tw(grad, 1.2, { Offset = Vector2.new(0, 0.15) }, Enum.EasingStyle.Sine)
		end)
		task.delay(big and 1.5 or 1.1, function()
			tw(holder, 0.3, { Position = UDim2.fromScale(0.5, (big and 0.3 or 0.2) - 0.06) }, Enum.EasingStyle.Quint, Enum.EasingDirection.In)
			tw(sc, 0.3, { Scale = 0.85 }, Enum.EasingStyle.Quint, Enum.EasingDirection.In)
			tw(t, 0.3, { TextTransparency = 1 })
			tw(st, 0.3, { Transparency = 1 })
			tw(bar, 0.3, { BackgroundTransparency = 1 })
			tw(core, 0.3, { BackgroundTransparency = 1 })
		end)
		Debris:AddItem(g, (big and 1.5 or 1.1) + 0.4)
	end


	---------------------------------------------------------------------------------------------------
	-- MeteorRainStart(kart, seconds)
	---------------------------------------------------------------------------------------------------
	local rainDir = Vector3.new(-0.55, 0, -0.83) -- side the rocks come from (per rain: from behind the caster)
	local function MeteorRainStart(kart: Model?, seconds: number?)
		local S = math.clamp(tonumber(seconds) or 6, 0.5, 15)
		local c = kit.chassisOf(kart)
		if c then
			local lv = Vector3.new(c.CFrame.LookVector.X, 0, c.CFrame.LookVector.Z)
			if lv.Magnitude > 0.1 then rainDir = (-lv.Unit + Vector3.new(lv.Z, 0, -lv.X).Unit * 0.5).Unit end
			local s = kit.kartScale(kart)
			local g = kit.floorAt(c.Position)
			local p0 = c.Position
			T.play(T.get("MeteorRain", "Start"), CFrame.new(g), { floor = g, scale = s, duration = S, follow = function(): Vector3?
				local cc = kart and kart.Parent and kit.chassisOf(kart)
				return cc and (cc.Position - p0) or nil
			end })
			kit.popWord(c.Position + Vector3.new(0, 6 * s, 0), "METEOR RAIN!", YEL, 5)
		end
		skyOn(S)
		kit.sfx("Thunder", nil, { vol = 1.1, pitch = 0.85 })
		task.delay(0.2, function() kit.sfx("BeamBlast", nil, { vol = 0.5, pitch = 0.55, maxLen = 1.6 }) end)
		task.delay(S * 0.45, function() kit.sfx("Thunder", nil, { vol = 0.7, pitch = 0.75 }) end)
		kit.screenFlash(rgb(255, 150, 70), 0.3, 0.5)
		kit.shake(0.25)
		banner("METEOR RAIN!", kit.isLocal(kart))
	end

	---------------------------------------------------------------------------------------------------
	-- MeteorWarn(pos, seconds): floor warning + the falling rock (lands when the closing ring meets the rim)
	---------------------------------------------------------------------------------------------------
	local pending = {}
	local whistles = 0
	local seq0 = 0

	local function spawnRock(g: Vector3, S: number, entry)
		local tpl = T.get("MeteorRain", "Meteor")
		if not tpl then return end
		local A = function(n, d) local v = tpl:GetAttribute(n); return type(v) == "number" and v or d end
		local m = kit.localModel("Meteor")
		if not m or not m.PrimaryPart then return end
		m:ScaleTo(A("RockScale", 0.75) * (0.85 + math.random() * 0.3))
		local root = m.PrimaryPart
		local H, slant = A("StartHeight", 95), A("Slant", 45)
		local side = Vector3.new(rainDir.Z, 0, -rainDir.X) * (math.random() - 0.5) * 16
		local start = g + Vector3.new(0, H, 0) + rainDir * slant + side
		local endP = g + Vector3.new(0, 1.5, 0)
		local dir = (endP - start).Unit
		m:PivotTo(CFrame.new(start))
		local h = T.play(tpl, root.CFrame, { parent = root, duration = S + 0.3 })
		-- trail + shell (template parts flagged Follow)
		local a0, a1 = Instance.new("Attachment"), Instance.new("Attachment")
		a0.Position, a1.Position = Vector3.new(0, 1.6, 0), Vector3.new(0, -1.6, 0)
		a0.Parent, a1.Parent = root, root
		local trT = tpl:FindFirstChild("Trail")
		if trT then
			local tr = trT:Clone()
			tr.Attachment0, tr.Attachment1 = a0, a1
			tr.Enabled = true
			tr.Parent = root
		end
		local shells = {}
		for _, p in tpl:GetChildren() do
			if p:IsA("BasePart") and p:GetAttribute("Follow") then
				local x = p:Clone()
				x.Parent = kit.runtimeFolder()
				table.insert(shells, { P = x, S = x.Size })
			end
		end
		entry.Rock, entry.Handle, entry.Shells = m, h, shells
		local spin = CFrame.Angles(math.random() * 6, math.random() * 6, 0)
		local t0 = os.clock()
		local conn
		conn = STEP:Connect(function()
			local t = os.clock() - t0
			local fz = workspace:GetAttribute("FxPreviewFreeze")
			if type(fz) == "number" and t > fz then t = fz end
			if entry.Landed or not m.Parent then
				conn:Disconnect()
				return
			end
			local k = math.clamp(t / S, 0, 1)
			local p = start:Lerp(endP, k ^ 1.6) -- accelerating
			m:PivotTo(CFrame.new(p) * spin * CFrame.Angles(t * 6, t * 4, 0))
			for _, sh in shells do
				sh.P.CFrame = CFrame.lookAt(p, p + dir) * CFrame.Angles(0, 0, t * 9)
				sh.P.Size = sh.S * (0.85 + math.random() * 0.3)
			end
		end)
		if whistles < 2 then
			whistles += 1
			kit.sfx("FallWhistle", root, { vol = 0.55, pitch = math.clamp(0.8 / S, 1, 2.6), maxLen = S + 0.1 })
			task.delay(S, function() whistles -= 1 end)
		end
	end

	local function removeRock(entry)
		entry.Landed = true
		if entry.Handle then entry.Handle.Stop(0) end
		for _, sh in entry.Shells or {} do sh.P:Destroy() end
		if entry.Rock then
			-- the tail/smoke/trail keep fading on their own: detach emitters' host by hiding the rock and leaving it 0.9 s
			for _, d in entry.Rock:GetDescendants() do
				if d:IsA("BasePart") then d.LocalTransparencyModifier = 1 end
				if d:IsA("Trail") then d.Enabled = false end
			end
			Debris:AddItem(entry.Rock, 1.2)
		end
	end

	local function MeteorWarn(pos: Vector3?, seconds: number?)
		if typeof(pos) ~= "Vector3" then return end
		local S = math.clamp(tonumber(seconds) or 0.7, 0.15, 3)
		local g = kit.floorAt(pos)
		T.play(T.get("MeteorRain", "Warn"), CFrame.new(g), { floor = g, scale = RADIUS / 7, duration = S })
		seq0 += 1
		local key = seq0
		local entry = { Pos = g, T = os.clock() }
		pending[key] = entry
		spawnRock(g, S, entry)
		task.delay(S + 1.5, function() -- impact never arrived (round ended): clean up
			if pending[key] then
				pending[key] = nil
				removeRock(entry)
			end
		end)
	end

	---------------------------------------------------------------------------------------------------
	-- MeteorImpact(pos)
	---------------------------------------------------------------------------------------------------
	local lastBoom = 0
	local function MeteorImpact(pos: Vector3?)
		if typeof(pos) ~= "Vector3" then return end
		local best, bestKey, bd = nil, nil, 8
		for key, e in pending do
			local d = (Vector3.new(e.Pos.X, 0, e.Pos.Z) - Vector3.new(pos.X, 0, pos.Z)).Magnitude
			if d < bd then best, bestKey, bd = e, key, d end
		end
		local g = best and best.Pos or kit.floorAt(pos)
		if best then
			pending[bestKey] = nil
			removeRock(best)
		end
		T.play(T.get("MeteorRain", "Impact"), CFrame.new(g), { floor = g, scale = RADIUS / 7 })
		T.play(T.get("MeteorRain", "GroundFire"), CFrame.new(g), { floor = g, scale = PATCH_R / 6, duration = PATCH_T })
		local lc = kit.chassisOf(kit.localKart())
		if lc then
			local d = (lc.Position - g).Magnitude
			if d < 40 then kit.shake(0.55 * (1 - d / 40) + 0.08, g) end
			if d < RADIUS + 3 then kit.screenFlash(rgb(255, 170, 90), 0.25, 0.3) end
		end
		local now = os.clock()
		local busy = now - lastBoom < 0.2
		lastBoom = now
		kit.sfx("Explosion", g, { vol = 0.75, pitch = 0.85 + math.random() * 0.3 })
		kit.sfx("HammerSlam", g, { vol = 0.4, pitch = 1.2 + math.random() * 0.2 })
		if not busy then kit.sfx("Debris", g, { vol = 0.8, pitch = 1 }) end
	end

	---------------------------------------------------------------------------------------------------
	-- CardCast / CardHit (MeteorRain only). The cast visuals are in MeteorRainStart (Start template).
	---------------------------------------------------------------------------------------------------
	local function CardCast(kart: Model, cardId: string)
		if cardId ~= "MeteorRain" then
			if prevCast then return prevCast(kart, cardId) end
			return
		end
		local c = kit.chassisOf(kart)
		if not c then return end
		kit.sfx("Charge", c, { vol = 0.6, pitch = 1.4, maxLen = 0.6 })
		kit.sfx("Whoosh", c, { vol = 0.8, pitch = 0.7 })
		if kit.isLocal(kart) then kit.shake(0.2) end
	end

	local function CardHit(cardId: string, pos: Vector3?, victimKart: Model?)
		if cardId ~= "MeteorRain" then
			if prevHit then return prevHit(cardId, pos, victimKart) end
			return
		end
		local c = kit.chassisOf(victimKart)
		if not c then return end
		-- the ground blast is MeteorImpact; the victim burns for a moment (same Burn template as Fire Mine)
		local look = Vector3.new(c.CFrame.LookVector.X, 0, c.CFrame.LookVector.Z)
		if look.Magnitude < 1e-3 then look = Vector3.zAxis end
		local p0 = c.Position
		T.play(T.get("TrampolineMine", "Burn"), CFrame.lookAt(p0, p0 + look.Unit), {
			scale = kit.kartScale(victimKart), duration = 1,
			follow = function(): Vector3?
				local cc = victimKart and victimKart.Parent and kit.chassisOf(victimKart)
				return cc and (cc.Position - p0) or nil
			end,
		})
		kit.sfx("KartBump", pos or p0, { vol = 1.0, pitch = 0.7 })
	end

	return {
		MeteorRainStart = MeteorRainStart,
		MeteorWarn = MeteorWarn,
		MeteorImpact = MeteorImpact,
		CardCast = CardCast,
		CardHit = CardHit,
	}
end
