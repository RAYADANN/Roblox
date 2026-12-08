--!nonstrict
-- FxCards.Firework "Firework Show" — VFX batch 7 (owner: vfx, 04.11). Common card, whole arena.
--   FireworkStart(kart, shells?)   shells: {Vector3}? = sky burst points (nil = Rocket.Count points, Rocket.Spread studs
--                                  around the kart, Rocket.SkyY above its floor). Launch burst on the kart roof (flash, sparks
--                                  fan, smoke puff, ring), then one rocket every Rocket.Gap s: a small striped firework rocket
--                                  on a stick curves up into the sky with a spark shower, glow, white smoke and a gold trail;
--                                  at the top it calls FireworkShell itself (one colour per rocket, palette cycles).
--   FireworkShell(pos, hue?)       sky burst ("chrysanthemum") at pos: white flash, ring, a sphere of drooping coloured stars +
--                                  streak petals, inner pistil in a second colour, delayed white crackle glitter, smoke puff,
--                                  light. hue = 1..5 (gold, pink, cyan, green, violet), nil = next.
--   FireworkStrike(pos, fall?)     a mini rocket falls onto pos: ground marker (coloured rim + fill + closing ring) for `fall`
--                                  s (default Mini.Fall 0.6); the mini rocket dives from the nearest recent shell (or from the
--                                  sky above) with a sparkling trail and a whistle, hitting at +fall: "party popper" blast —
--                                  white flash, star, multi-colour confetti, gold sparks, coloured smoke, ring, small scorch.
--                                  Server: apply damage at +fall.
-- Visual only. coder-combat owns targets, timing and damage.
-- Templates (edit by hand): ReplicatedStorage.Assets.Vfx.V5.Firework.{Launch, Rocket, Fly, Shell, Mini, MiniFly, Marker, Pop}
--   Rocket attrs: Count, Gap, FlyTime, SkyY, Spread, Scale      Mini attrs: Fall, Height, Scale      Marker: Radius (4)
--   Shell emitters with attribute Tint = recoloured per hue (Tint = "A" main hue, "B" pistil hue).
-- Budget: per rocket ≈ 45 particles/s + 5 parts + 1 trail; shell ≈ 200 particles + 1 light (2 s); strike ≈ 120 particles.
local RunService = game:GetService("RunService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local T = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("FxTemplate"))
local STEP = RunService:IsRunning() and RunService.RenderStepped or RunService.Heartbeat

return function(kit)
	local function A(tpl, n, d) local v = tpl and tpl:GetAttribute(n); return type(v) == "number" and v or d end
	local function CS(a, b, c)
		return ColorSequence.new({ ColorSequenceKeypoint.new(0, a), ColorSequenceKeypoint.new(0.45, b), ColorSequenceKeypoint.new(1, c) })
	end
	local H = Color3.fromHex
	-- { light, main, dark } per hue
	local HUES = {
		{ H("fff6c8"), H("ffc830"), H("ff6a10") }, -- gold
		{ H("ffe6f6"), H("ff46b9"), H("b0106e") }, -- pink
		{ H("e8fbff"), H("46cdff"), H("1a5aff") }, -- cyan
		{ H("efffe0"), H("6aff4a"), H("10a030") }, -- green
		{ H("f2e6ff"), H("b070ff"), H("5a20d0") }, -- violet
	}
	local nextHue = 0
	local tinted = {} -- [hue] = tinted clone of Shell (not parented)
	local recentShells = {} -- { pos, t }
	local flights = {}
	local conn = nil

	local function shellTpl(h: number)
		if tinted[h] and tinted[h].Parent == nil and tinted[h]:GetAttribute("_Src") == true then return tinted[h] end
		local src = T.get("Firework", "Shell")
		if not src then return nil end
		local c = src:Clone()
		c:SetAttribute("_Src", true)
		local a, b = HUES[h], HUES[(h + 1) % #HUES + 1]
		for _, e in c:GetDescendants() do
			if e:IsA("ParticleEmitter") then
				local t = e:GetAttribute("Tint")
				if t == "A" then e.Color = CS(a[1], a[2], a[3])
				elseif t == "B" then e.Color = CS(b[1], b[2], b[3]) end
			elseif e:IsA("PointLight") then e.Color = a[2] end
		end
		tinted[h] = c
		return c
	end

	local function bodyModel(name: string, hue: number): (Model?, BasePart?, { BasePart }?, { CFrame }?)
		local tpl = T.get("Firework", name)
		if not (tpl and tpl:IsA("Model") and tpl.PrimaryPart) then return nil end
		local m = tpl:Clone()
		local sc = A(tpl, "Scale", 1)
		local root = m.PrimaryPart
		local rcf = root.CFrame
		local parts, offs = {}, {}
		for _, d in m:GetDescendants() do
			if d:IsA("BasePart") then
				d.Anchored, d.CanCollide, d.CanQuery, d.CanTouch, d.CastShadow = true, false, false, false, false
				if d ~= root then
					local off = rcf:ToObjectSpace(d.CFrame)
					d.Size *= sc
					table.insert(parts, d)
					table.insert(offs, off.Rotation + off.Position * sc)
					if d:GetAttribute("Tint") then d.Color = HUES[hue][2] end
				end
			end
		end
		root.Transparency = 1
		m.Parent = kit.runtimeFolder()
		return m, root, parts, offs
	end

	local function attachFly(name: string, root: BasePart, sc: number, hue: number)
		local tr = T.get("Firework", name)
		local emitters, trails = {}, {}
		if not tr then return emitters, trails end
		local map = {}
		for _, x in tr:GetChildren() do
			if x:IsA("Attachment") then
				local a = x:Clone()
				local off = a:GetAttribute("Offset")
				a.Position = (typeof(off) == "Vector3" and off or Vector3.zero) * sc
				a.Parent = root
				map[x] = a
				for _, e in a:GetChildren() do
					if e:IsA("ParticleEmitter") then
						if e:GetAttribute("Tint") then e.Color = CS(HUES[hue][1], HUES[hue][2], HUES[hue][3]) end
						e.Enabled = true
						table.insert(emitters, e)
					end
				end
			end
		end
		for _, x in tr:GetChildren() do
			if x:IsA("Trail") then
				local t = x:Clone()
				t.Attachment0, t.Attachment1 = map[tr:FindFirstChild("TA")], map[tr:FindFirstChild("TB")]
				if t:GetAttribute("Tint") then t.Color = CS(HUES[hue][1], HUES[hue][2], HUES[hue][3]) end
				t.Enabled = true
				t.Parent = root
				table.insert(trails, t)
			end
		end
		return emitters, trails
	end

	local function endFlight(f)
		for _, e in f.emitters do e.Enabled = false end
		for _, t in f.trails do t.Enabled = false end
		for _, d in f.model:GetDescendants() do if d:IsA("BasePart") then d.Transparency = 1 end end
		local m = f.model
		task.delay(0.9, function() m:Destroy() end)
	end

	local function step(dt)
		if workspace:GetAttribute("FxPause") then return end
		local now = os.clock()
		for i = #flights, 1, -1 do
			local f = flights[i]
			local u = math.clamp((now - f.t0) / f.dur, 0, 1)
			local e = f.ease(u)
			local p = f.path(e)
			local p2 = f.path(math.min(e + 0.02, 1))
			local dir = p2 - p
			if dir.Magnitude < 1e-3 then dir = f.lastDir or Vector3.yAxis end
			f.lastDir = dir
			f.spin += dt * 9
			local cf = CFrame.lookAt(p, p + dir) * CFrame.Angles(0, 0, f.spin)
			f.root.CFrame = cf
			local cfs = table.create(#f.parts)
			for j, o in f.offs do cfs[j] = cf * o end
			workspace:BulkMoveTo(f.parts, cfs, Enum.BulkMoveMode.FireCFrameChanged)
			if u >= 1 then
				table.remove(flights, i)
				endFlight(f)
				if f.done then f.done(p) end
			end
		end
		for i = #recentShells, 1, -1 do if now - recentShells[i].t > 4 then table.remove(recentShells, i) end end
		if #flights == 0 and conn then conn:Disconnect(); conn = nil end
	end

	local function fly(name: string, flyName: string, hue: number, path, dur: number, ease, done)
		local m, root, parts, offs = bodyModel(name, hue)
		if not m then if done then task.delay(dur, function() done(path(1)) end) end return end
		local tpl = T.get("Firework", name)
		root.CFrame = CFrame.new(path(0))
		local emitters, trails = attachFly(flyName, root, A(tpl, "Scale", 1), hue)
		table.insert(flights, { model = m, root = root, parts = parts, offs = offs, emitters = emitters, trails = trails, t0 = os.clock(), dur = dur,
			path = path, ease = ease, done = done, spin = math.random() * 6 })
		if not conn then conn = STEP:Connect(step) end
	end

	local function FireworkShell(pos: Vector3?, hue: number?)
		if typeof(pos) ~= "Vector3" then return end
		local h = tonumber(hue)
		if not h then nextHue = nextHue % #HUES + 1; h = nextHue end
		h = math.clamp(math.floor(h), 1, #HUES)
		T.play(shellTpl(h), CFrame.new(pos) * CFrame.Angles(0, math.random() * 6.28, 0))
		table.insert(recentShells, { pos = pos, t = os.clock() })
		kit.sfx("Fireworks", pos, { vol = 0.7, pitch = 0.9 + math.random() * 0.25, maxLen = 2.2 })
		kit.sfx("Explosion", pos, { vol = 0.25, pitch = 1.7, maxLen = 0.4 })
	end

	local function FireworkStart(kart: Model?, shells: { Vector3 }?)
		local c = kit.chassisOf(kart)
		if not c then return end
		local tpl = T.get("Firework", "Rocket")
		local n = (type(shells) == "table" and #shells > 0) and #shells or math.floor(A(tpl, "Count", 8) + 0.5)
		local gap, dur0 = A(tpl, "Gap", 0.09), A(tpl, "FlyTime", 0.85)
		local skyY, spread = A(tpl, "SkyY", 30), A(tpl, "Spread", 36)
		T.play(T.get("Firework", "Launch"), c.CFrame, { parent = c })
		kit.sfx("Whoosh", c.Position, { vol = 0.8, pitch = 1.6 })
		if kit.isLocal(kart) then kit.shake(0.12) end
		local floorY = kit.floorAt(c.Position).Y
		local look = Vector3.new(c.CFrame.LookVector.X, 0, c.CFrame.LookVector.Z)
		look = look.Magnitude > 1e-3 and look.Unit or Vector3.zAxis
		local a0 = math.atan2(look.Z, look.X)
		for i = 1, n do
			task.delay((i - 1) * gap, function()
				if not c.Parent then return end
				local start = c.Position + Vector3.new(0, 1.8, 0)
				local goal
				if type(shells) == "table" and typeof(shells[i]) == "Vector3" then goal = shells[i]
				else
					local a = a0 + (i / n) * math.pi * 2 + (math.random() - 0.5) * 0.5
					local r = spread * (0.55 + math.random() * 0.45)
					goal = Vector3.new(c.Position.X + math.cos(a) * r, floorY + skyY * (0.85 + math.random() * 0.3), c.Position.Z + math.sin(a) * r)
				end
				nextHue = nextHue % #HUES + 1
				local hue = nextHue
				local ctrl = Vector3.new(start.X + (goal.X - start.X) * 0.15, goal.Y + 4, start.Z + (goal.Z - start.Z) * 0.15)
				local function path(t)
					local q = 1 - t
					return start * q * q + ctrl * 2 * q * t + goal * t * t
				end
				local dur = dur0 * (0.85 + math.random() * 0.3)
				fly("Rocket", "Fly", hue, path, dur, function(u) return 1 - (1 - u) * (1 - u) end, function(p) FireworkShell(p, hue) end)
				kit.sfx("Whoosh", start, { vol = 0.35, pitch = 2 + math.random() * 0.4, maxLen = 0.5 })
			end)
		end
	end

	local function FireworkStrike(pos: Vector3?, fall: number?)
		if typeof(pos) ~= "Vector3" then return end
		local mt = T.get("Firework", "Mini")
		local S = tonumber(fall) or A(mt, "Fall", 0.6)
		S = math.max(S, 0.15)
		local g = kit.floorAt(pos)
		local mk = T.get("Firework", "Marker")
		T.play(mk, CFrame.new(g), { floor = g, duration = S, scale = A(mk, "Radius", 4) / 7 })
		-- origin: nearest recent shell, else straight above with a slant
		local origin, bd = nil, math.huge
		for _, s in recentShells do
			local d = (Vector3.new(s.pos.X, 0, s.pos.Z) - Vector3.new(g.X, 0, g.Z)).Magnitude
			if d < bd then origin, bd = s.pos, d end
		end
		if not origin or bd > 70 then
			local a = math.random() * 6.28
			origin = g + Vector3.new(math.cos(a) * 9, A(mt, "Height", 34), math.sin(a) * 9)
		end
		nextHue = nextHue % #HUES + 1
		local hue = nextHue
		local target = g + Vector3.new(0, 0.6, 0)
		local ctrl = Vector3.new(origin.X + (target.X - origin.X) * 0.3, origin.Y + 3, origin.Z + (target.Z - origin.Z) * 0.3)
		local function path(t)
			local q = 1 - t
			return origin * q * q + ctrl * 2 * q * t + target * t * t
		end
		fly("Mini", "MiniFly", hue, path, S, function(u) return u * u * (0.35 + 0.65 * u) end, function()
			T.play(T.get("Firework", "Pop"), CFrame.new(g + Vector3.new(0, 0.8, 0)), { floor = g })
			kit.sfx("BalloonPop", g, { vol = 0.8, pitch = 0.75 })
			kit.sfx("Explosion", g, { vol = 0.45, pitch = 1.45, maxLen = 0.6 })
			kit.sfx("Fireworks", g, { vol = 0.35, pitch = 1.3, maxLen = 0.8 })
			kit.shake(0.25, g)
		end)
		kit.sfx("FallWhistle", origin, { vol = 0.4, pitch = 1.5 / math.max(S / 0.6, 0.5), maxLen = S + 0.05 })
	end

	return { FireworkStart = FireworkStart, FireworkShell = FireworkShell, FireworkStrike = FireworkStrike }
end
