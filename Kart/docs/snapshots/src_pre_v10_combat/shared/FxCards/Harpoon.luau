--!nonstrict
-- FxCards.Harpoon — vfx v3 (agent vfx N=4). Mood: "caught and robbed".
-- Replaces Fx.HarpoonFly(projectile), Fx.HarpoonPull(kart, target, seconds) and the Harpoon branch of
-- Fx.CardCast / Fx.CardHit (other cards fall through to the previous impl, so modules can stack in any order).
-- Phases: shot (recoil flash + sparks) → flight (bright hook, energy chain, lock-on reticle on the target)
-- → hit (white core, shock rings, anime spikes, reflected sparks, "HOOKED!") → pull (taut trembling chain, yank streak)
-- → loot (coins pop out of the victim and slide along the chain into the shooter, "+N" + cha-ching) → reel-in.
-- Assets: Assets.Cards.Harpoon (hook model), Assets.Vfx.V3.Harpoon (bursts, sounds). Builder: tools/vfx3_harpoon.luau.
-- StreamingEnabled-safe: every argument is checked (nil / no Parent → short wait or silent exit); projectiles that
-- arrive later than the Fx call are picked up from workspace.Projectiles.
-- Budget: ≤ ~170 particles in the worst moment (hit + yank + coins), ≤ 2 PointLights alive at once.
return function(kit)
	local RunService = game:GetService("RunService")
	local TweenService = game:GetService("TweenService")
	local Debris = game:GetService("Debris")
	local Players = game:GetService("Players")
	local SoundService = game:GetService("SoundService")

	local rgb = kit.rgb
	local WHITE, GOLD = kit.WHITE, kit.GOLD
	local COL = kit.CARD_COL.Harpoon or rgb(30, 225, 200)
	local COL_HI = WHITE:Lerp(COL, 0.35)
	local DEEP = rgb(0, 95, 115)
	local GOLD_HI = rgb(255, 245, 190)
	local DANGER = kit.HIT_RED or rgb(255, 55, 50)
	local TEX_STAR = kit.TEX_STAR
	local MESH_RING = "rbxassetid://3270017"
	local HOOK_SCALE = 1.35 -- local copy is drawn bigger than the server body: reads from 11.5 studs behind at 40-120 studs
	local RING_K = 1 -- torus mesh: Scale 1 ≈ 1 stud outer diameter per unit of part size (calibrated in Studio)

	local prevCast, prevHit = kit.impl.CardCast, kit.impl.CardHit
	local function V3(): Instance?
		local v = kit.Vfx and kit.Vfx:FindFirstChild("V3")
		return v and v:FindFirstChild("Harpoon")
	end

	---------------------------------------------------------------------------------------------------
	-- small helpers
	---------------------------------------------------------------------------------------------------
	local function tw(inst: Instance, t: number, props: { [string]: any }, style: Enum.EasingStyle?, dir: Enum.EasingDirection?)
		local tween = TweenService:Create(inst, TweenInfo.new(t, style or Enum.EasingStyle.Quint, dir or Enum.EasingDirection.Out), props)
		tween:Play()
		return tween
	end
	local function alive(inst: any): boolean
		return typeof(inst) == "Instance" and inst.Parent ~= nil
	end
	local function part(shape: Enum.PartType, size: Vector3, colour: Color3, cf: CFrame, material: Enum.Material?, transp: number?): Part
		local p = Instance.new("Part")
		p.Name = "FxHarpoon"
		p.Shape = shape
		p.Size = size
		p.Color = colour
		p.Material = material or Enum.Material.Neon
		p.Transparency = transp or 0
		p.Anchored = true
		p.CanCollide, p.CanQuery, p.CanTouch = false, false, false
		p.CastShadow = false
		p.CFrame = cf
		p.Parent = kit.runtimeFolder()
		return p
	end
	-- torus ring (axis = cf.LookVector) of outer diameter d
	local function ring(cf: CFrame, d: number, thick: number, colour: Color3): (Part, SpecialMesh)
		local p = part(Enum.PartType.Block, Vector3.new(1, 1, 1), colour, cf)
		local sm = Instance.new("SpecialMesh")
		sm.MeshType = Enum.MeshType.FileMesh
		sm.MeshId = MESH_RING
		sm.Scale = Vector3.new(d * RING_K, d * RING_K, thick)
		sm.Parent = p
		return p, sm
	end
	local function ringPop(cf: CFrame, d0: number, d1: number, thick: number, colour: Color3, dur: number, delayT: number?)
		local function go()
			local p, sm = ring(cf, d0, thick, colour)
			tw(sm, dur, { Scale = Vector3.new(d1 * RING_K, d1 * RING_K, thick * 0.35) }, Enum.EasingStyle.Quint)
			tw(p, dur, { Transparency = 1 }, Enum.EasingStyle.Quad, Enum.EasingDirection.In)
			Debris:AddItem(p, dur + 0.05)
		end
		if delayT and delayT > 0 then task.delay(delayT, go) else go() end
	end
	-- white core flash: snaps to full size in ~1 frame, holds, then shrinks + fades
	local function coreFlash(pos: Vector3, d: number, hold: number, colour: Color3?)
		local p = part(Enum.PartType.Ball, Vector3.one * d * 0.3, colour or WHITE, CFrame.new(pos))
		tw(p, 0.04, { Size = Vector3.one * d }, Enum.EasingStyle.Quad)
		task.delay(0.04 + hold, function()
			tw(p, 0.14, { Size = Vector3.one * d * 0.2, Transparency = 1 }, Enum.EasingStyle.Quad, Enum.EasingDirection.In)
		end)
		Debris:AddItem(p, 0.3 + hold)
	end
	-- anime impact spikes: thin neon needles radiating in the camera plane
	local function spikes(pos: Vector3, n: number, len: number, colour: Color3)
		local cam = workspace.CurrentCamera
		local look = cam and (pos - cam.CFrame.Position).Unit or Vector3.zAxis
		local base = CFrame.lookAt(pos, pos + look)
		local off = math.random() * math.pi
		for i = 1, n do
			local a = off + (i / n) * math.pi * 2 + (math.random() - 0.5) * 0.35
			local l = len * (0.65 + math.random() * 0.6)
			local dirCF = base * CFrame.Angles(0, 0, a)
			local p = part(Enum.PartType.Block, Vector3.new(0.35, 0.2, 0.2), i % 2 == 0 and WHITE or colour, dirCF * CFrame.new(0, 1.2, 0))
			tw(p, 0.07, { Size = Vector3.new(0.35, l, 0.2), CFrame = dirCF * CFrame.new(0, 1.2 + l * 0.5, 0) }, Enum.EasingStyle.Quad)
			task.delay(0.09, function()
				tw(p, 0.14, { Size = Vector3.new(0.05, l * 0.4, 0.05), CFrame = dirCF * CFrame.new(0, 1.2 + l * 1.1, 0), Transparency = 1 },
					Enum.EasingStyle.Quad, Enum.EasingDirection.In)
			end)
			Debris:AddItem(p, 0.3)
		end
	end
	local function burstV3(name: string, cf: CFrame, scale: number?, density: number?): Attachment?
		local f = V3()
		local t = f and f:FindFirstChild(name)
		if not t then return nil end
		return kit.burstFrom(t, cf, scale, density)
	end
	-- own sounds (Vfx.V3.Harpoon.Sfx) with ±7% pitch jitter; falls back to the shared Fx sound bank by name
	local function snd(name: string, where: any, vol: number?, pitch: number?, maxLen: number?): Sound?
		local f = V3()
		local bank = f and f:FindFirstChild("Sfx")
		local src = bank and bank:FindFirstChild(name)
		if not src then return kit.sfx(name, where, { vol = vol, pitch = pitch, maxLen = maxLen }) end
		local s = src:Clone()
		s.Volume = src.Volume * (vol or 1)
		s.PlaybackSpeed = src.PlaybackSpeed * (pitch or 1) * (0.93 + math.random() * 0.14)
		local holder: Instance = SoundService
		if typeof(where) == "Vector3" then
			holder = kit.terrainAttachment(CFrame.new(where), "FxSound")
			Debris:AddItem(holder, maxLen or 4)
		elseif typeof(where) == "Instance" then
			holder = where
		end
		local g = SoundService:FindFirstChild("SFX")
		if g and g:IsA("SoundGroup") then s.SoundGroup = g end
		s.Parent = holder
		s:Play()
		if maxLen then
			task.delay(math.max(maxLen - 0.2, 0), function()
				if s.Parent then tw(s, 0.2, { Volume = 0 }, Enum.EasingStyle.Linear) end
			end)
		end
		Debris:AddItem(s, maxLen or 4)
		return s
	end
	local camMod: any = nil
	local function fovKick(add: number)
		if camMod == nil then
			camMod = false
			local lp = Players.LocalPlayer
			local ps = lp and lp:FindFirstChild("PlayerScripts")
			local mod = ps and ps:FindFirstChild("KartCamera", true)
			if mod and mod:IsA("ModuleScript") then
				local ok, res = pcall(require, mod)
				if ok and type(res) == "table" and type(res.Kick) == "function" then camMod = res end
			end
		end
		if camMod then pcall(camMod.Kick, add) end
	end
	-- kart may still be streaming in: wait a few frames for its chassis
	local function chassisSoon(kart: any, timeout: number?): BasePart?
		if typeof(kart) ~= "Instance" then return nil end
		local c = kit.chassisOf(kart)
		local t0 = os.clock()
		while not (c and c.Parent) and os.clock() - t0 < (timeout or 0.25) do
			task.wait()
			if not kart.Parent then return nil end
			c = kit.chassisOf(kart)
		end
		return (c and c.Parent) and c or nil
	end
	local function bumper(kart: Model, c: BasePart, name: string): Attachment
		local a = Instance.new("Attachment")
		a.Name = name
		a.Position = kit.chassisFront(c, 0.3) * kit.kartScale(kart)
		a.Parent = c
		return a
	end

	---------------------------------------------------------------------------------------------------
	-- energy chain: textured glow Beam + solid white-teal core + neon links only near both ends
	-- (a long chain of links shimmered/aliased in v2; the beam texture is smooth at any length)
	---------------------------------------------------------------------------------------------------
	local function makeChain(a0: Attachment, a1: Attachment)
		local ch = { A0 = a0, A1 = a1, Beams = {}, Links = {}, Curve = 0, Tremble = 0, Phase = math.random() * 6 }
		-- soft teal body (solid, additive)
		local glow = Instance.new("Beam")
		glow.Name = "ChainGlow"
		glow.Width0, glow.Width1 = 1.7, 1.3
		glow.Color = ColorSequence.new(COL)
		glow.LightEmission = 1
		glow.LightInfluence = 0
		glow.Brightness = 1.6
		glow.FaceCamera = true
		glow.Segments = 24
		glow.Transparency = NumberSequence.new({
			NumberSequenceKeypoint.new(0, 0.45), NumberSequenceKeypoint.new(0.5, 0.65), NumberSequenceKeypoint.new(1, 0.4),
		})
		-- energy flow: star texture scrolling along the chain (direction set by ch.Flow: +1 → hook, -1 → shooter)
		local flow = Instance.new("Beam")
		flow.Name = "ChainFlow"
		flow.Texture = TEX_STAR
		flow.TextureMode = Enum.TextureMode.Static
		flow.TextureLength = 1.6
		flow.TextureSpeed = 2.5
		flow.Width0, flow.Width1 = 1.4, 1.1
		flow.Color = ColorSequence.new(COL_HI)
		flow.LightEmission = 1
		flow.LightInfluence = 0
		flow.Brightness = 1.5
		flow.FaceCamera = true
		flow.Segments = 24
		flow.Transparency = NumberSequence.new(0.1)
		ch.FlowBeam = flow
		local core = Instance.new("Beam")
		core.Name = "ChainCore"
		core.Width0, core.Width1 = 0.34, 0.3
		core.Color = ColorSequence.new(COL_HI, WHITE)
		core.LightEmission = 1
		core.LightInfluence = 0
		core.Brightness = 2.5
		core.FaceCamera = true
		core.Segments = 24
		core.Transparency = NumberSequence.new(0.05)
		for _, b in { glow, flow, core } do
			b.Attachment0, b.Attachment1 = a0, a1
			b.Parent = a0
			table.insert(ch.Beams, b)
		end
		-- 3 links at each end, alternating 90° and colour (silhouette reads as "chain" up close, no aliasing far away)
		for e = 0, 1 do
			for i = 1, 3 do
				local p = ring(CFrame.new(), 0.9, 0.9, (i % 2 == 0) and WHITE or COL)
				p.Size = Vector3.new(0.5, 0.5, 0.5)
				table.insert(ch.Links, { P = p, End = e, I = i })
			end
		end
		function ch:Update(dt: number, t: number)
			if not (self.A0.Parent and self.A1.Parent) then return false end
			local p0, p1 = self.A0.WorldPosition, self.A1.WorldPosition
			local d = p1 - p0
			local len = d.Magnitude
			if len < 0.05 then return true end
			local u = d / len
			-- slack while flying / tremble while pulled (decaying sine), applied to both curve handles
			local tr = self.Tremble
			local wob = tr > 0 and math.sin(t * 55 + self.Phase) * tr or 0
			local wob2 = tr > 0 and math.sin(t * 47 + self.Phase * 2) * tr or 0
			for _, b in self.Beams do
				b.CurveSize0 = self.Curve + wob
				b.CurveSize1 = -self.Curve * 0.6 + wob2
			end
			local up = math.abs(u.Y) > 0.95 and Vector3.xAxis or Vector3.yAxis
			for _, l in self.Links do
				local s = math.min(l.I * 0.62, len * 0.3)
				local pos = l.End == 0 and (p0 + u * s) or (p1 - u * s)
				local cf = CFrame.lookAt(pos, pos + up:Cross(u)) -- ring axis ⟂ chain, link plane contains the chain
				if l.I % 2 == 0 then cf = CFrame.lookAt(pos, pos + up:Cross(u):Cross(u)) end
				l.P.CFrame = cf
			end
			return true
		end
		function ch:Fade(dur: number)
			for _, b in self.Beams do
				tw(b, dur, { Width0 = 0, Width1 = 0 }, Enum.EasingStyle.Quad, Enum.EasingDirection.In)
			end
			for _, l in self.Links do
				tw(l.P, dur, { Transparency = 1 }, Enum.EasingStyle.Quad)
				Debris:AddItem(l.P, dur + 0.05)
			end
		end
		function ch:Destroy()
			for _, b in self.Beams do b:Destroy() end
			for _, l in self.Links do l.P:Destroy() end
		end
		return ch
	end

	---------------------------------------------------------------------------------------------------
	-- state shared between Fly → Hit → Pull
	---------------------------------------------------------------------------------------------------
	local flying = setmetatable({}, { __mode = "k" }) -- projectile → true (dedupe Fx call vs ChildAdded pickup)
	local lastDir: { [string]: { Dir: Vector3, T: number } } = {} -- target kart name → hook direction at impact

	---------------------------------------------------------------------------------------------------
	-- CardCast (Harpoon): recoil flash — white core, teal muzzle rings, forward streak sparks, smoke, light, kick
	---------------------------------------------------------------------------------------------------
	local function cast(kart: Model)
		local c = chassisSoon(kart, 0.15)
		if not c then return end
		local s = kit.kartScale(kart)
		local fwd = Vector3.new(c.CFrame.LookVector.X, 0, c.CFrame.LookVector.Z)
		fwd = fwd.Magnitude > 0.01 and fwd.Unit or Vector3.zAxis
		local pos = c.CFrame:PointToWorldSpace(kit.chassisFront(c, 0.6) * s)
		local cf = CFrame.lookAt(pos, pos + fwd)
		coreFlash(pos, 2 * s, 0.03)
		ringPop(cf * CFrame.new(0, 0, -0.6), 1.2 * s, 5.5 * s, 1.2, COL, 0.2)
		ringPop(cf * CFrame.new(0, 0, -2.6), 0.8 * s, 3.4 * s, 0.8, COL_HI, 0.18, 0.03)
		-- forward blast: a neon spindle shoots out of the bumper (directional muzzle flash) + 4 short side spikes
		local spindle = part(Enum.PartType.Ball, Vector3.new(0.9, 0.9, 1) * s, WHITE, cf * CFrame.new(0, 0, -0.5))
		tw(spindle, 0.06, { Size = Vector3.new(1.3, 1.3, 9) * s, CFrame = cf * CFrame.new(0, 0, -4.8 * s) }, Enum.EasingStyle.Quad)
		task.delay(0.07, function()
			tw(spindle, 0.14, { Size = Vector3.new(0.1, 0.1, 12) * s, CFrame = cf * CFrame.new(0, 0, -7 * s), Transparency = 1, Color = COL },
				Enum.EasingStyle.Quad, Enum.EasingDirection.In)
		end)
		Debris:AddItem(spindle, 0.3)
		for i = 0, 3 do
			local a = math.rad(45 + i * 90)
			local base = cf * CFrame.new(0, 0, -0.8) * CFrame.Angles(0, 0, a)
			local sp = part(Enum.PartType.Block, Vector3.new(0.3, 0.3, 0.3) * s, COL, base)
			tw(sp, 0.07, { Size = Vector3.new(0.3 * s, 3.2 * s, 0.3 * s), CFrame = base * CFrame.new(0, 1.8 * s, -0.6 * s) * CFrame.Angles(math.rad(-25), 0, 0) },
				Enum.EasingStyle.Quad)
			task.delay(0.08, function()
				tw(sp, 0.12, { Size = Vector3.new(0.05, 1, 0.05) * s, Transparency = 1 }, Enum.EasingStyle.Quad, Enum.EasingDirection.In)
			end)
			Debris:AddItem(sp, 0.25)
		end
		burstV3("Muzzle", cf, s, 1)
		kit.flashLight(c, COL, 16, 4, 0.18)
		snd("Shot", pos, 1, 1)
		kit.sfx("Whoosh", pos, { vol = 0.5, pitch = 0.8 })
		if kit.isLocal(kart) then
			kit.shake(0.16)
			fovKick(4)
		end
	end
	local function CardCast(kart: Model, cardId: string)
		if cardId ~= "Harpoon" then
			if prevCast then return prevCast(kart, cardId) end
			return
		end
		if typeof(kart) ~= "Instance" then return end
		task.spawn(cast, kart)
	end

	---------------------------------------------------------------------------------------------------
	-- HarpoonFly: local hook copy (oriented along flight), energy chain from the shooter's bumper,
	-- lock-on reticle under the target (red + "!" + beeps for the local target), flight light + rattle loop.
	---------------------------------------------------------------------------------------------------
	local function reticle(target: Model, tc: BasePart, mine: boolean)
		local col = mine and DANGER or COL
		local s = kit.kartScale(target)
		local a = Instance.new("Attachment")
		a.Name = "FxHarpoonLock"
		a.Parent = tc
		local r, sm = ring(CFrame.new(), 12 * s, 0.6, col)
		r.Transparency = 0.15
		local r2, sm2 = ring(CFrame.new(), 6 * s, 0.4, WHITE)
		r2.Transparency = 0.3
		tw(sm, 0.4, { Scale = Vector3.new(7.5 * s * RING_K, 7.5 * s * RING_K, 0.6) }, Enum.EasingStyle.Back)
		local bb: BillboardGui? = nil
		if mine then
			bb = Instance.new("BillboardGui")
			bb.Size = UDim2.fromScale(3, 3)
			bb.StudsOffsetWorldSpace = Vector3.new(0, 6 * s, 0)
			bb.AlwaysOnTop = true
			bb.LightInfluence = 0
			bb.Parent = a
			local t = Instance.new("TextLabel")
			t.BackgroundTransparency = 1
			t.Size = UDim2.fromScale(1, 1)
			t.Font = Enum.Font.FredokaOne
			t.TextScaled = true
			t.Text = "!"
			t.TextColor3 = DANGER
			local st = Instance.new("UIStroke")
			st.Thickness = 3
			st.Color = WHITE
			st.Parent = t
			t.Parent = bb
		end
		local lock = { R = r, R2 = r2, A = a, T0 = os.clock() }
		function lock:Step(t: number)
			if not tc.Parent then return end
			local g = kit.floorAt(tc.Position)
			local base = CFrame.new(g + Vector3.new(0, 0.25, 0)) * CFrame.Angles(math.rad(90), 0, 0)
			self.R.CFrame = base * CFrame.Angles(0, 0, t * 2.5)
			self.R2.CFrame = base * CFrame.Angles(0, 0, -t * 4)
			if bb then bb.Enabled = math.floor(t * 10) % 2 == 0 end
		end
		function lock:Done()
			tw(self.R, 0.12, { Transparency = 1 })
			tw(self.R2, 0.12, { Transparency = 1 })
			Debris:AddItem(self.R, 0.15)
			Debris:AddItem(self.R2, 0.15)
			Debris:AddItem(self.A, 0.05)
		end
		return lock
	end

	local function fly(projectile: Instance)
		if flying[projectile] then return end
		flying[projectile] = true
		-- the projectile part (or its root) may still be streaming children in
		local root = kit.partOf(projectile)
		local t0 = os.clock()
		while not root and os.clock() - t0 < 0.2 and projectile.Parent do
			task.wait()
			root = kit.partOf(projectile)
		end
		if not root or not projectile.Parent then return end
		local owner = kit.kartByName(projectile:GetAttribute("Owner"))
		local target = kit.kartByName(projectile:GetAttribute("Target"))
		local oc = owner and kit.chassisOf(owner)
		local tc = target and kit.chassisOf(target)
		local mine = target ~= nil and kit.isLocal(target)

		local start = (owner and oc) and bumper(owner, oc, "FxHarpoonChain0") or nil
		local chain, lock, light, loop = nil, nil, nil, nil
		local f
		f = kit.follow(projectile, "Harpoon", {
			face = true,
			onStep = function(ff, dt)
				local t = ff.Age
				if chain then
					chain.Curve = 2.2 * math.max(1 - t / 0.35, 0) -- slack whips straight in the first 0.35 s
					chain:Update(dt, t)
				end
				if lock then lock:Step(t) end
				if target and ff.Dir then lastDir[target.Name] = { Dir = ff.Dir, T = os.clock() } end
			end,
			onEnd = function(ff)
				if chain then chain:Fade(0.08); task.delay(0.1, function() chain:Destroy() end) end
				if lock then lock:Done() end
				if loop then loop:Destroy() end
				if start then Debris:AddItem(start, 0.12) end
			end,
		})
		if not f then
			if start then start:Destroy() end
			return
		end
		local hroot = f.Model.PrimaryPart
		-- server-side chain beams of older templates: never draw them on the copy
		for _, d in f.Model:GetDescendants() do
			if d:IsA("Beam") then d.Enabled = false end
		end
		local back = hroot and hroot:FindFirstChild("ChainAttach")
		if start and back then chain = makeChain(start, back) end
		if target and tc then lock = reticle(target, tc, mine) end
		-- pop-in: hook scales up from 60% with a Back overshoot (reads as "launched")
		local k, k1 = 0.6, HOOK_SCALE
		f.Model:ScaleTo(k)
		task.spawn(function()
			local s0 = os.clock()
			while f.Model.Parent and os.clock() - s0 < 0.12 do
				local x = (os.clock() - s0) / 0.12
				local c1 = 1.70158
				local e = 1 + (c1 + 1) * (x - 1) ^ 3 + c1 * (x - 1) ^ 2
				f.Model:ScaleTo(math.max(k + (k1 - k) * e, 0.1))
				RunService.RenderStepped:Wait()
			end
			if f.Model.Parent then f.Model:ScaleTo(k1) end
		end)
		if hroot then
			light = Instance.new("PointLight")
			light.Color = COL
			light.Range = 12
			light.Brightness = 2.5
			light.Shadows = false
			light.Parent = hroot
			loop = kit.sfx("ChainRattle", hroot, { looped = true, vol = 0.6, pitch = 1.35 })
			if loop then loop.Looped = true end
			kit.sfx("Whoosh", hroot, { vol = 0.8, pitch = 1.05 })
		end
		if mine then
			for i = 0, 2 do
				task.delay(i * 0.1, function() kit.sfx("RocketBeep", nil, { pitch = 1.7 + i * 0.1, noJitter = true }) end)
			end
		end
	end
	local function HarpoonFly(projectile: Instance?)
		if typeof(projectile) == "Instance" and projectile.Parent then
			task.spawn(fly, projectile)
		end
		-- nil / not yet streamed: the ChildAdded pickup below catches it when it arrives
	end
	if not kit.IS_SERVER then
		task.spawn(function()
			local folder = workspace:WaitForChild("Projectiles", 30)
			if not folder then return end
			folder.ChildAdded:Connect(function(ch)
				task.defer(function()
					if ch.Parent and ch:GetAttribute("Card") == "Harpoon" then
						-- give the Fx call a frame to arrive first (same result either way, dedupe by flying[])
						task.wait()
						if ch.Parent and not flying[ch] then fly(ch) end
					end
				end)
			end)
		end)
	end

	---------------------------------------------------------------------------------------------------
	-- CardHit (Harpoon): kart hit = white core, double shock ring, anime spikes, reflected sparks/shards/smoke,
	-- light, "HOOKED!". Wall/floor hit = small clank (sparks + ring).
	---------------------------------------------------------------------------------------------------
	local function hitFx(pos: Vector3, victim: Model?)
		if victim then
			local rec = lastDir[victim.Name]
			local dir = rec and os.clock() - rec.T < 1 and rec.Dir or nil
			if not dir then
				local cam = workspace.CurrentCamera
				dir = cam and cam.CFrame.LookVector or Vector3.zAxis
			end
			local back = -dir
			local cf = CFrame.lookAt(pos, pos + back)
			coreFlash(pos, 5, 0.06)
			ringPop(cf, 2, 11, 1.2, COL_HI, 0.3)
			ringPop(cf * CFrame.Angles(math.rad(90), 0, 0), 1.5, 8, 0.8, WHITE, 0.24, 0.04)
			spikes(pos, 7, 4.5, COL)
			burstV3("Hit", cf, 1, 1)
			local a = kit.terrainAttachment(CFrame.new(pos), "FxHarpoonLight")
			kit.flashLight(a, COL, 20, 5, 0.35)
			Debris:AddItem(a, 0.4)
			snd("Shot", pos, 0.5, 0.7) -- metallic body under the hook hit
			kit.sfx("HookHit", pos, { vol = 1.1 })
			local s = kit.kartScale(victim)
			kit.popWord(pos + Vector3.new(0, 5.5 * s, 0), "HOOKED!", rgb(120, 255, 235), 3.2)
			if kit.isLocal(victim) then
				kit.screenFlash(COL, 0.22, 0.25)
			end
		else
			local cf = CFrame.new(pos)
			coreFlash(pos, 2.4, 0.02)
			ringPop(cf * CFrame.Angles(math.rad(90), 0, 0), 1, 5, 0.7, COL_HI, 0.2)
			burstV3("Hit", cf * CFrame.Angles(math.rad(90), 0, 0), 0.6, 0.45)
			kit.sfx("WallHit", pos, { vol = 0.6, pitch = 1.4 })
			kit.sfx("HookHit", pos, { vol = 0.45, pitch = 1.3 })
		end
	end
	local function CardHit(cardId: string, pos: Vector3?, victimKart: Model?)
		if cardId ~= "Harpoon" then
			if prevHit then return prevHit(cardId, pos, victimKart) end
			return
		end
		local victim = (typeof(victimKart) == "Instance" and victimKart.Parent) and victimKart or nil
		if typeof(pos) ~= "Vector3" then
			local c = victim and kit.chassisOf(victim)
			if not c then return end
			pos = c.Position
		end
		hitFx(pos :: Vector3, victim)
	end

	---------------------------------------------------------------------------------------------------
	-- HarpoonPull: hook stuck in the victim, chain snaps taut and trembles, victim gets a yank streak + dust,
	-- stolen coins pop out of the victim and slide along the chain into the shooter ("+N", pitch-ladder dings,
	-- cha-ching), then the hook reels back in.
	---------------------------------------------------------------------------------------------------
	local function stolenAmount(kart: Model): number
		-- server sets kart.LastSteal right AFTER this Fx call → wait briefly for the replicated value
		local before = kart:GetAttribute("LastSteal")
		local t0 = os.clock()
		while os.clock() - t0 < 0.2 do
			task.wait()
			if not kart.Parent then break end
			if kart:GetAttribute("LastSteal") ~= before then break end
		end
		return math.max(math.floor(tonumber(kart:GetAttribute("LastSteal")) or 0), 0)
	end

	local function coinFlow(kart: Model, target: Model?, a0: Attachment, a1: Attachment, n: number, onDone: () -> ())
		local visible = math.clamp(math.ceil(n / 2), 3, 12)
		local launched, landed = 0, 0
		local stream: Beam? = nil
		-- gold stream along the chain (shooter end brighter)
		stream = Instance.new("Beam")
		stream.Name = "FxHarpoonGold"
		stream.Attachment0, stream.Attachment1 = a1, a0
		stream.Texture = TEX_STAR
		stream.TextureMode = Enum.TextureMode.Static
		stream.TextureLength = 2
		stream.TextureSpeed = 4
		stream.Width0, stream.Width1 = 0.2, 0.2
		stream.Color = ColorSequence.new(GOLD, GOLD_HI)
		stream.LightEmission = 1
		stream.LightInfluence = 0
		stream.Brightness = 2
		stream.FaceCamera = true
		stream.Segments = 16
		stream.Transparency = NumberSequence.new(0.1)
		stream.Parent = a1
		tw(stream, 0.15, { Width0 = 1.2, Width1 = 1.2 }, Enum.EasingStyle.Back)
		if target then
			burstV3("CoinPop", CFrame.new(a1.WorldPosition), 1, 1)
			local tc = kit.chassisOf(target)
			if tc then kit.floatText(tc.Position + Vector3.new(0, 4, 0), "-" .. n, rgb(255, 120, 110), 1.8) end
		end
		kit.sfx("CoinsDrop", a1.WorldPosition, { vol = 0.8, pitch = 1.15 })
		local tpl = kit.CardModels and kit.CardModels:FindFirstChild("Coin")
		for i = 1, visible do
			task.delay(0.02 + (i - 1) * 0.045, function()
				if not (a0.Parent and a1.Parent) then return end
				launched += 1
				local coin: Model? = tpl and kit.localModel("Coin") or nil
				local body: BasePart
				if coin then
					coin:ScaleTo(0.85)
					body = coin.PrimaryPart
					-- loot must glow: neon gold rim, pale-gold face (reads on any background, at any distance)
					for _, d in coin:GetDescendants() do
						if d:IsA("BasePart") and d.Transparency < 1 then
							d.Material = Enum.Material.Neon
							d.Color = d.Name == "Face" and GOLD_HI or GOLD
						end
					end
				else
					body = part(Enum.PartType.Cylinder, Vector3.new(0.3, 1.3, 1.3), GOLD, CFrame.new(a1.WorldPosition))
				end
				-- gold trail behind each coin
				local ta, tb = Instance.new("Attachment"), Instance.new("Attachment")
				ta.Position, tb.Position = Vector3.new(0, 0.45, 0), Vector3.new(0, -0.45, 0)
				ta.Parent, tb.Parent = body, body
				local trl = Instance.new("Trail")
				trl.Attachment0, trl.Attachment1 = ta, tb
				trl.Lifetime = 0.16
				trl.FaceCamera = true
				trl.LightEmission = 1
				trl.LightInfluence = 0
				trl.Color = ColorSequence.new(GOLD_HI, GOLD)
				trl.Transparency = NumberSequence.new(0.2, 1)
				trl.WidthScale = NumberSequence.new(1, 0.2)
				trl.Parent = body
				local side = Vector3.new(math.random() - 0.5, 0, math.random() - 0.5)
				side = side.Magnitude > 0.01 and side.Unit or Vector3.xAxis
				local hop = 1.4 + math.random() * 1.2
				local spin = (math.random() < 0.5 and -1 or 1) * (10 + math.random() * 8)
				local wob = math.random() * 6
				local popT, slideT = 0.17, 0.36 + math.random() * 0.06
				local born = os.clock()
				local function place(cf: CFrame)
					if coin then coin:PivotTo(cf) else body.CFrame = cf end
				end
				local conn
				conn = RunService.RenderStepped:Connect(function()
					local t = os.clock() - born
					if not (a0.Parent and a1.Parent) then
						conn:Disconnect()
						if coin then coin:Destroy() else body:Destroy() end
						return
					end
					local p1, p0 = a1.WorldPosition, a0.WorldPosition
					local rot = CFrame.Angles(t * spin, t * spin * 0.7, math.rad(90))
					if t < popT then
						-- pop up and out of the victim (fast out, slows at the top)
						local x = t / popT
						local e = 1 - (1 - x) ^ 3
						local top = p1 + side * 1.6 + Vector3.new(0, hop, 0)
						place(CFrame.new(p1:Lerp(top, e)) * rot)
					else
						local x = math.min((t - popT) / slideT, 1)
						local e = x * x * (1.6 - 0.6 * x) -- ease-in: sucked toward the shooter
						local top = p1 + side * 1.6 + Vector3.new(0, hop, 0)
						local along = top:Lerp(p0, e)
						local d = (p0 - top)
						local perp = d.Magnitude > 0.1 and d.Unit:Cross(Vector3.yAxis) or Vector3.xAxis
						local w = math.sin(x * math.pi) * (math.sin(t * 18 + wob) * 0.5)
						place(CFrame.new(along + perp * w + Vector3.new(0, math.sin(x * math.pi) * 0.8, 0)) * rot)
						if x >= 1 then
							conn:Disconnect()
							if coin then coin:Destroy() else body:Destroy() end
							landed += 1
							burstV3("CoinLand", CFrame.new(p0), 0.8, 1)
							if landed % 2 == 1 or landed == visible then
								kit.sfx("CoinPickup", p0, { vol = 0.55, pitch = 1 + landed * 0.05, noJitter = true })
							end
							if landed == visible then
								-- final: "+N", cha-ching, gold light pop on the shooter
								local c = kit.chassisOf(kart)
								if c then
									local s = kit.kartScale(kart)
									kit.floatText(c.Position + Vector3.new(0, 5 * s, 0), "+" .. n, GOLD, kit.isLocal(kart) and 3.4 or 2.6)
									kit.flashLight(c, GOLD, 16, 3.5, 0.4)
									ringPop(CFrame.new(c.Position + Vector3.new(0, 1.5 * s, 0)) * CFrame.Angles(math.rad(90), 0, 0), 2 * s, 6 * s, 0.3, GOLD_HI, 0.22)
								end
								kit.sfx("CoinPickup", p0, { vol = 0.9, pitch = 1.6, noJitter = true })
								kit.sfx("HitConfirm", kit.isLocal(kart) and nil or p0, { vol = 0.8, pitch = 2.4, noJitter = true })
								if stream then tw(stream, 0.18, { Width0 = 0, Width1 = 0 }, Enum.EasingStyle.Quad) end
								onDone()
							end
						end
					end
				end)
			end)
		end
		-- safety: never hang the chain if something failed
		task.delay(0.02 + visible * 0.045 + 0.8, function()
			if landed < visible then
				if stream then stream:Destroy() end
				onDone()
			end
		end)
	end

	local function pull(kart: Model, target: Model, seconds: number)
		local c = chassisSoon(kart, 0.25)
		local tc = chassisSoon(target, 0.25)
		if not c or not tc then return end
		local s = kit.kartScale(kart)
		local a0 = bumper(kart, c, "FxHarpoonChain0")
		local a1 = Instance.new("Attachment")
		local hookA = a1
		a1.Name = "FxHarpoonHook"
		a1.Position = Vector3.new(0, 0.9, 0) * kit.kartScale(target)
		a1.Parent = tc
		local chain = makeChain(a0, a1)
		chain.Tremble = 2.4
		chain.Curve = 0
		chain.FlowBeam.TextureSpeed = -3 -- energy now flows back to the shooter (with the coins)
		-- chain snaps taut: glow widens for a beat
		for _, b in chain.Beams do
			local w0, w1 = b.Width0, b.Width1
			b.Width0, b.Width1 = w0 * 1.8, w1 * 1.8
			tw(b, 0.2, { Width0 = w0, Width1 = w1 }, Enum.EasingStyle.Quad)
		end
		-- hook stuck in the victim, pointing away from the shooter
		local hook = kit.localModel("Harpoon")
		if hook then
			hook:ScaleTo(HOOK_SCALE)
			for _, d in hook:GetDescendants() do
				if d:IsA("Beam") then d.Enabled = false end
			end
		end
		-- victim yank: trail streak on the chassis + dust from the wheels + speed streaks toward the shooter
		local ts = kit.kartScale(target)
		local ya, yb = Instance.new("Attachment"), Instance.new("Attachment")
		ya.Position, yb.Position = Vector3.new(0, 1.2 * ts, 0), Vector3.new(0, -0.6 * ts, 0)
		ya.Parent, yb.Parent = tc, tc
		local yt = Instance.new("Trail")
		yt.Attachment0, yt.Attachment1 = ya, yb
		yt.Lifetime = 0.28
		yt.FaceCamera = true
		yt.LightEmission = 1
		yt.LightInfluence = 0
		yt.Color = ColorSequence.new(WHITE, COL)
		yt.Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.35), NumberSequenceKeypoint.new(1, 1) })
		yt.WidthScale = NumberSequence.new(1, 0.3)
		yt.Parent = tc
		local toShooter = c.Position - tc.Position
		toShooter = Vector3.new(toShooter.X, 0, toShooter.Z)
		toShooter = toShooter.Magnitude > 0.1 and toShooter.Unit or Vector3.zAxis
		local g = kit.floorAt(tc.Position)
		burstV3("Yank", CFrame.lookAt(g + Vector3.new(0, 0.6, 0), g + Vector3.new(0, 0.6, 0) + toShooter), ts, 1)
		ringPop(CFrame.lookAt(tc.Position, tc.Position + toShooter), 3 * ts, 7 * ts, 0.7, COL_HI, 0.22)
		snd("Rattle", c, 1, 1.15, seconds + 0.5)
		kit.sfx("ChainRattle", tc, { vol = 0.8, pitch = 1.6, maxLen = seconds + 0.2 })
		if kit.isLocal(target) then kit.shake(0.35) end
		if kit.isLocal(kart) then kit.shake(0.12) end

		local t0 = os.clock()
		local reel: number? = nil -- os.clock when the reel-in started
		local reelFrom: Vector3? = nil
		local done = false
		local conn
		local function finish()
			if done then return end
			done = true
			conn:Disconnect()
			chain:Destroy()
			if hook then hook:Destroy() end
			Debris:AddItem(a0, 0.05)
			Debris:AddItem(a1, 0.05)
			Debris:AddItem(hookA, 0.05)
			Debris:AddItem(ya, 0.05)
			Debris:AddItem(yb, 0.05)
			Debris:AddItem(yt, 0.05)
		end
		local coinsDone = false
		local function startReel()
			if reel or done then return end
			reel = os.clock()
			reelFrom = a1.WorldPosition
			-- detach the hook end from the victim: it flies back to the bumper
			local free = kit.terrainAttachment(CFrame.new(reelFrom), "FxHarpoonReel")
			chain.A1 = free
			for _, b in chain.Beams do b.Attachment1 = free end
			Debris:AddItem(free, 0.5)
			a1 = free
			Debris:AddItem(hookA, 0.3) -- gold stream lives on it; coins are done by now
			yt.Enabled = false
			Debris:AddItem(ya, 0.35)
			Debris:AddItem(yb, 0.35)
			Debris:AddItem(yt, 0.35)
			kit.sfx("Whoosh", c, { vol = 0.5, pitch = 1.4 })
		end
		conn = RunService.RenderStepped:Connect(function(dt)
			local t = os.clock() - t0
			if not c.Parent then finish() return end
			if not reel and not tc.Parent then startReel() end
			-- tremble decays over the pull, stays a little alive while coins flow
			chain.Tremble = math.max(2.4 * math.exp(-t * 3.2), coinsDone and 0 or 0.25)
			if reel then
				local x = math.min((os.clock() - reel) / 0.2, 1)
				local e = x * x
				a1.WorldPosition = (reelFrom :: Vector3):Lerp(a0.WorldPosition, e)
				chain.Tremble = 0
				if hook and not hook:GetAttribute("Fading") then
					hook:SetAttribute("Fading", true)
					kit.fadeModel(hook, 0.16) -- never lands in the shooter's face
					hook = nil
				end
				if x >= 1 then
					burstV3("CoinLand", CFrame.new(a0.WorldPosition), 0.6, 0.7)
					finish()
					return
				end
			end
			chain:Update(dt, t)
			if hook then
				local p = a1.WorldPosition
				local back = a0.WorldPosition - p
				if back.Magnitude > 0.1 then
					local u = back.Unit
					-- tip buried ~1.2 studs into the victim; during reel the hook faces the shooter's way back
					hook:PivotTo(CFrame.lookAt(p + u * 3.2, p - u))
				end
			end
			if t > 3 then finish() end
		end)

		task.spawn(function()
			local n = stolenAmount(kart)
			if done then return end
			local endPull = function()
				coinsDone = true
				local wait = math.max(seconds - (os.clock() - t0), 0.08)
				task.delay(wait, startReel)
			end
			if n > 0 and target.Parent then
				coinFlow(kart, target, a0, a1, n, endPull)
			else
				endPull()
			end
		end)
	end
	local function HarpoonPull(kart: Model?, target: Model?, seconds: number?)
		if typeof(kart) ~= "Instance" or typeof(target) ~= "Instance" then return end
		if not kart.Parent or not target.Parent then return end
		local sec = math.clamp(tonumber(seconds) or 0.6, 0.1, 3)
		task.spawn(pull, kart, target, sec)
	end

	return {
		CardCast = CardCast,
		CardHit = CardHit,
		HarpoonFly = HarpoonFly,
		HarpoonPull = HarpoonPull,
	}
end
