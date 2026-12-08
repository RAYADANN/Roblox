--!nonstrict
-- FxCards.SwordRain "Sword Rain" — anime v2 (owner: vfx, 05.11; v1 = batch 4). Gate of Babylon (Fate): dozens of golden
-- ripple portals open in the sky at once, different glowing weapons (sword / spear / axe) poke out, then fire in a salvo;
-- the world turns gold; the blades stab the ground and dissolve into golden dust.
--   SwordRainStart(kart)            the "sky of portals": ~6 portals in an arc behind/above the caster + ~26 over the
--                                   arena ahead (mesh-only, no particles), ~16 of them armed; the world tints gold for
--                                   ~1.9 s (own ColorCorrection, destroyed after = exact return); at 1.15 s the decorative
--                                   blades fire in a salvo (gold tracers, cheap MiniStrike, stuck ~1 s, dissolve)
--   SwordPortal(pos, seconds?)      COMBAT portal (danger): big portal HIGH above `pos` (V5.SwordRain.Portal attr Height,
--                                   20) = particle Portal + mesh SkyPortal (x CombatScale), a big random weapon slides out
--                                   and hangs; under it an orange danger ring (Warn) whose inner ring shrinks for
--                                   `seconds` (default 3) + a light column down to the target
--   SwordStrike(pos)                the weapon from the nearest pending portal (within 30 studs) drops in 0.14 s with a
--                                   gold tracer and stabs the ground: Strike (flash, star, pillar, shock rings, sparks,
--                                   crack); impact frame (flash + gold radial lines) only for a local kart within 24 studs;
--                                   it stays stuck 1.5 s, turns gold and dissolves into rising glints. No portal = a quick one.
-- Visual only (coder-combat owns targets and damage). One SwordPortal + one SwordStrike per blade.
-- Templates (edit by hand in Studio): ReplicatedStorage.Assets.Vfx.V5.SwordRain.
--   Sword / Spear / Axe  Models of parts, PrimaryPart Root, head toward Root -Y. attrs Length (Root -> tip), StuckDepth;
--                        TrailA/TrailB + Trail (on during flight), Aura glints
--   SkyPortal  mesh-only portal (Ripple FX / Ring meshes + Neon discs), model +Y = normal. attrs on it: Diameter;
--              on parts: Spin (deg/s), Tr (base transparency). Layout attrs: SkyCount, NearCount, SkyArmed, Tint* (see below)
--   Portal     particle portal (combat), attrs Height, CombatScale;  Warn  danger marker;  Strike / MiniStrike / Fade
-- Budget: cast ≈ 33 mesh portals x 6 parts + 16 weapons x ~17 parts (anchored, BulkMoveTo), ≈ 16 x 10 particles at the
--   salvo; combat portal ≈ 25 particles + 6 + 4 parts; strike ≈ 70 particles + 3 meshes; 1 light per strike.
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")
local Lighting = game:GetService("Lighting")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local T = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("FxTemplate"))
local FA = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("FxAnime")) -- shared anime screen accents + debris

local KINDS = { "Sword", "Spear", "Axe" }
local GOLD_LINE = Color3.fromRGB(255, 212, 90)
local WHITE_LINE = Color3.fromRGB(255, 250, 230)

return function(kit)
	local STEP = RunService:IsRunning() and RunService.RenderStepped or RunService.Heartbeat
	local pending = {} -- combat portals waiting for SwordStrike

	local function A(tpl, n, d) local v = tpl and tpl:GetAttribute(n); return type(v) == "number" and v or d end
	local function paused() return workspace:GetAttribute("FxPause") end
	local function bulk(parts, cfs)
		if #parts == 0 then return end
		local ok = pcall(workspace.BulkMoveTo, workspace, parts, cfs, Enum.BulkMoveMode.FireCFrameChanged)
		if not ok then for i, p in parts do p.CFrame = cfs[i] end end
	end

	-- stale tint of the old (pre-FxAnime) version, copied from an Edit preview into Play
	if RunService:IsRunning() and not kit.IS_SERVER then
		for _, e in Lighting:GetChildren() do if e.Name == "FxSwordTint" then e:Destroy() end end
	end

	---------------------------------------------------------------------------------------------------------------
	-- weapons
	---------------------------------------------------------------------------------------------------------------
	local function newWeapon(kind: string?, scale: number?)
		kind = kind or KINDS[math.random(1, #KINDS)]
		local tpl = T.get("SwordRain", kind) or T.get("SwordRain", "Sword")
		if not (tpl and tpl:IsA("Model") and tpl.PrimaryPart) then return nil end
		local m = tpl:Clone()
		scale = scale or 1
		if scale ~= 1 then m:ScaleTo(scale) end
		local root = m.PrimaryPart
		local parts, offs, trs, cfs = {}, {}, {}, {}
		for _, d in m:GetDescendants() do
			if d:IsA("BasePart") then
				d.Anchored, d.CanCollide, d.CanQuery, d.CanTouch, d.CastShadow = true, false, false, false, false
				if d ~= root then
					table.insert(parts, d)
					table.insert(offs, root.CFrame:ToObjectSpace(d.CFrame))
					table.insert(trs, d.Transparency)
				end
			end
		end
		table.insert(parts, root)
		table.insert(offs, CFrame.identity)
		table.insert(trs, root.Transparency)
		m.Parent = kit.runtimeFolder()
		local s = { m = m, root = root, parts = parts, len = A(tpl, "Length", 7.5) * scale, depth = A(tpl, "StuckDepth", 1.6) * scale }
		function s.place(cf: CFrame)
			for i, o in offs do cfs[i] = cf * o end
			bulk(parts, cfs)
		end
		function s.alpha(a: number) -- 0 = as built, 1 = gone
			for i, p in parts do if p ~= root then p.Transparency = trs[i] + (1 - trs[i]) * a end end
		end
		function s.trail(on: boolean)
			for _, d in m:GetDescendants() do if d:IsA("Trail") then d.Enabled = on end end
		end
		function s.goldify() -- dissolve: the whole weapon turns glowing gold
			for _, p in parts do
				if p ~= root then p.Material = Enum.Material.Neon; p.Color = Color3.fromRGB(255, 214, 110) end
			end
		end
		s.trail(false)
		s.alpha(1)
		return s
	end

	-- slide along -Y of `cf0` from `fromOut` to `toOut` studs (tip-first) over `dur`; then `done`
	local function slide(s, cf0: CFrame, fromOut: number, toOut: number, dur: number, style: string, done: (() -> ())?)
		local t, conn = 0, nil
		conn = STEP:Connect(function(dt)
			if paused() then return end
			if not s.m.Parent then conn:Disconnect() return end
			t += dt
			local u = math.clamp(t / dur, 0, 1)
			local e = style == "In" and u * u * u or (1 - (1 - u) ^ 3)
			s.place(cf0 * CFrame.new(0, -(fromOut + (toOut - fromOut) * e), 0))
			if fromOut < toOut then s.alpha(math.clamp(1 - u * 3, 0, 1)) end
			if u >= 1 then
				conn:Disconnect()
				if done then done() end
			end
		end)
	end

	-- fly a weapon from where it is to stab `g` (tip `depth` into the ground); then stuck + dissolve
	local function stab(s, g: Vector3, flyT: number, stuckT: number, onHit: ((CFrame) -> ())?, fade: boolean?)
		s.alpha(0)
		s.trail(true)
		local startCF = s.root.CFrame
		local tip0 = startCF.Position - startCF.UpVector * s.len
		local fly = g - tip0
		local up = fly.Magnitude > 1e-3 and -fly.Unit or Vector3.yAxis
		if up.Y < 0.35 then up = (up + Vector3.new(0, 0.6, 0)).Unit end
		up = (up + Vector3.new(math.random() - 0.5, 0, math.random() - 0.5) * 0.18).Unit
		local rt = up:Cross(Vector3.zAxis)
		rt = rt.Magnitude > 1e-3 and rt.Unit or Vector3.xAxis
		local endCF = CFrame.fromMatrix(g + up * (s.len - s.depth), rt, up)
		local t, conn = 0, nil
		conn = STEP:Connect(function(dt)
			if paused() then return end
			if not s.m.Parent then conn:Disconnect() return end
			t += dt
			local u = math.clamp(t / flyT, 0, 1)
			s.place(startCF:Lerp(endCF, u * u))
			if u < 1 then return end
			conn:Disconnect()
			if onHit then onHit(endCF) end
			task.delay(0.12, function() s.trail(false) end)
			local t1, c2 = 0, nil
			local dissolving = false
			c2 = STEP:Connect(function(dt2)
				if paused() then return end
				if not s.m.Parent then c2:Disconnect() return end
				t1 += dt2
				local w = math.exp(-t1 * 9) * math.sin(t1 * 55) * math.rad(6)
				s.place(endCF * CFrame.new(0, -s.len, 0) * CFrame.Angles(w, 0, w * 0.5) * CFrame.new(0, s.len, 0))
				if t1 > stuckT then
					if not dissolving then
						dissolving = true
						s.goldify()
						if fade then T.play(T.get("SwordRain", "Fade"), endCF * CFrame.new(0, -s.len * 0.45, 0)) end
					end
					s.alpha(math.clamp((t1 - stuckT) / 0.4, 0, 1))
				end
				if t1 > stuckT + 0.42 then
					c2:Disconnect()
					s.m:Destroy()
				end
			end)
		end)
	end

	---------------------------------------------------------------------------------------------------------------
	-- mesh portals (SkyPortal template) — one shared animator
	---------------------------------------------------------------------------------------------------------------
	local live, pconn = {}, nil
	local OPEN, CLOSE = 0.3, 0.25
	local function backOut(u) local c1 = 1.9; local c3 = c1 + 1; return 1 + c3 * (u - 1) ^ 3 + c1 * (u - 1) ^ 2 end
	local function thin(size: Vector3, k: number): Vector3
		local mn = math.min(size.X, size.Y, size.Z)
		return Vector3.new(size.X == mn and size.X or size.X * k, size.Y == mn and size.Y or size.Y * k, size.Z == mn and size.Z or size.Z * k)
	end
	local function animate(dt)
		if paused() then return end
		for i = #live, 1, -1 do
			local r = live[i]
			if not r.m.Parent then table.remove(live, i) continue end
			r.t += dt
			if r.t < 0 then continue end
			local ko = backOut(math.clamp(r.t / OPEN, 0, 1))
			local kc = 1
			if r.closeAt and r.t >= r.closeAt then
				local u = math.clamp((r.t - r.closeAt) / CLOSE, 0, 1)
				kc = 1 - u * u
				if u >= 1 then r.m:Destroy(); table.remove(live, i); continue end
			end
			local k = math.max(ko * kc, 0.02) * r.scale
			local resize = r.t < OPEN + 0.05 or kc < 1
			for j, e in r.parts do
				local spin = e.spin ~= 0 and CFrame.Angles(0, math.rad(e.spin * r.t), 0) or CFrame.identity
				r.cfs[j] = r.base * CFrame.new(e.off.Position * k) * e.off.Rotation * spin
				if resize then e.p.Size = thin(e.size, k) end
				local tr = e.tr
				if e.p.Name == "Fill" then tr += 0.08 * math.sin(r.t * 9 + r.phase) end
				if kc < 1 then tr += (1 - tr) * (1 - kc) end
				if r.t < 0.06 then tr = 1 end
				e.p.Transparency = tr
			end
			bulk(r.ps, r.cfs)
		end
		if #live == 0 and pconn then pconn:Disconnect(); pconn = nil end
	end
	-- cf: LookVector = portal normal. delay: seconds before it opens. Returns rec (rec.close(after?))
	local function meshPortal(cf: CFrame, scale: number, life: number?, delay: number?)
		local tpl = T.get("SwordRain", "SkyPortal")
		if not (tpl and tpl.PrimaryPart) then return nil end
		local m = tpl:Clone()
		local root = m.PrimaryPart
		local r = { m = m, parts = {}, ps = {}, cfs = {}, t = -(delay or 0), scale = scale, phase = math.random() * 6,
			base = cf * CFrame.Angles(-math.pi / 2, math.random() * math.pi * 2, 0) }
		for _, p in m:GetChildren() do
			if p:IsA("BasePart") and p ~= root then
				p.Anchored, p.CanCollide, p.CanQuery, p.CanTouch, p.CastShadow = true, false, false, false, false
				p.Transparency = 1
				table.insert(r.parts, { p = p, off = root.CFrame:ToObjectSpace(p.CFrame), size = p.Size, tr = p:GetAttribute("Tr") or p.Transparency,
					spin = (p:GetAttribute("Spin") or 0) * (0.7 + math.random() * 0.6) })
				table.insert(r.ps, p)
				table.insert(r.cfs, CFrame.identity)
			end
		end
		root:Destroy()
		m.Parent = kit.runtimeFolder()
		function r.close(after: number?)
			local at = math.max(r.t, 0) + (after or 0)
			r.closeAt = r.closeAt and math.min(r.closeAt, at) or at
		end
		if life then r.closeAt = life end
		table.insert(live, r)
		if not pconn then pconn = STEP:Connect(animate) end
		return r
	end

	---------------------------------------------------------------------------------------------------------------
	-- world tint + screen accents: shared FxAnime (own ColorCorrection per call, destroyed after = exact return;
	-- in Edit only while workspace.FxScreenPreview = true, so previews never tint other stages)
	---------------------------------------------------------------------------------------------------------------
	local function goldWorld(seconds: number, near: Vector3)
		if not FA.near(near, 260) then return end
		local tpl = T.get("SwordRain", "SkyPortal")
		local tc = tpl and tpl:GetAttribute("TintColor")
		FA.dim(seconds, {
			tint = typeof(tc) == "Color3" and tc or Color3.fromRGB(255, 226, 165),
			brightness = A(tpl, "TintBrightness", 0.05), contrast = A(tpl, "TintContrast", 0.14), saturation = A(tpl, "TintSaturation", 0.12),
			fadeIn = 0.22, fadeOut = 0.45,
		})
	end
	local function speedLines(dur: number, inner: number)
		FA.speedLines(dur, { colour = GOLD_LINE, count = 40, inner = inner })
	end

	local function localNear(p: Vector3, r: number): boolean
		local lc = kit.chassisOf(kit.localKart())
		return lc ~= nil and (lc.Position - p).Magnitude <= r
	end

	---------------------------------------------------------------------------------------------------------------
	-- events
	---------------------------------------------------------------------------------------------------------------
	local function landing(p: Vector3, n: Vector3, gy: number): Vector3
		local t = n.Y < -0.08 and (gy - p.Y) / n.Y or 45
		return kit.floorAt(p + n * math.clamp(t, 5, 70))
	end

	local function SwordRainStart(kart: Model?)
		local c = kit.chassisOf(kart)
		if not c then return end
		local lv = c.CFrame.LookVector
		local fwd = Vector3.new(lv.X, 0, lv.Z)
		fwd = fwd.Magnitude > 1e-3 and fwd.Unit or Vector3.new(0, 0, -1)
		local right = fwd:Cross(Vector3.yAxis)
		local ks = kit.kartScale(kart)
		local g = kit.floorAt(c.Position)
		local tpl = T.get("SwordRain", "SkyPortal")
		local NEAR, SKY, ARMED = A(tpl, "NearCount", 6), A(tpl, "SkyCount", 26), A(tpl, "SkyArmed", 10)
		local SALVO, LIFE = A(tpl, "SalvoAt", 1.15), A(tpl, "Life", 1.75)
		local slots = {}
		-- near gate: an arc behind / above the caster, aiming forward
		-- (two "wings" left and right of the kart, so the caster's view ahead stays clear)
		for i = 1, NEAR do
			local side = i % 2 == 1 and -1 or 1
			local j = math.ceil(i / 2) -- 1 .. NEAR/2, outward
			local p = c.Position - fwd * (1 + j * 2.2) * ks + right * side * (8 + j * 4.5) * ks + Vector3.new(0, (7 + j * 2.6 + math.random() * 1.2) * ks, 0)
			local n = (fwd * 10 + Vector3.new(0, -2.4, 0) - right * side * 1.5).Unit
			table.insert(slots, { p = p, n = n, sc = (0.38 + math.random() * 0.14) * ks, d = 0.02 + j * 0.07, armed = true })
		end
		-- sky over the arena ahead: jittered grid, normals down / slightly back toward the caster
		local cols, rows = 7, math.max(1, math.ceil(SKY / 7))
		local k = 0
		for r = 1, rows do
			for q = 1, cols do
				k += 1
				if k > SKY then break end
				local u = (q - (cols + 1) / 2) / ((cols - 1) / 2)
				local v = (r - 1) / math.max(rows - 1, 1)
				local p = g + fwd * (26 + v * 36 + (math.random() - 0.5) * 6) + right * (u * 46 + (math.random() - 0.5) * 7)
					+ Vector3.new(0, 21 + v * 9 + math.abs(u) * 4 + (math.random() - 0.5) * 5, 0)
				local n = (Vector3.new(0, -1, 0) - fwd * (0.22 + math.random() * 0.12) + right * (math.random() - 0.5) * 0.2).Unit
				local big = math.random() < 0.18
				local sc = (big and (1.15 + math.random() * 0.35) or (0.45 + math.random() * 0.45))
				table.insert(slots, { p = p, n = n, sc = sc, d = 0.08 + (p - c.Position).Magnitude / 70 * 0.4 + math.random() * 0.05, armed = false })
			end
		end
		-- arm ARMED random sky portals (prefer big ones)
		local sky = {}
		for i = NEAR + 1, #slots do table.insert(sky, slots[i]) end
		table.sort(sky, function(a, b) return a.sc > b.sc end)
		for i = 1, math.min(ARMED, #sky) do sky[math.random(1, math.min(#sky, ARMED + 6))].armed = true end
		local fired = 0
		for _, sl in slots do
			local cf = CFrame.lookAt(sl.p, sl.p + sl.n)
			local closeAfter = LIFE - sl.d
			local mp = meshPortal(cf, sl.sc, closeAfter, sl.d)
			if sl.armed and mp then
				local ws = 0.55 + sl.sc * 0.5
				task.delay(sl.d + 0.12, function()
					local sw = newWeapon(nil, ws)
					if not sw then return end
					local scf = cf * CFrame.Angles(math.rad(90), 0, 0) * CFrame.Angles(0, math.random() * math.pi * 2, 0)
					sw.place(scf * CFrame.new(0, sw.len * 0.95, 0))
					slide(sw, scf, -sw.len * 0.95, -sw.len * (0.45 + math.random() * 0.2), 0.32 + math.random() * 0.1, "Out")
					fired += 1
					local my = fired
					-- the salvo: all at once, a ragged volley over ~0.3 s
					task.delay(math.max(SALVO - sl.d - 0.12, 0.2) + math.random() * 0.3, function()
						if not sw.m.Parent then return end
						local L = landing(sw.root.Position, sl.n, g.Y)
						stab(sw, L, 0.16 + math.random() * 0.05, 0.8 + math.random() * 0.4, function()
							T.play(T.get("SwordRain", "MiniStrike"), CFrame.new(L), { floor = L, scale = 0.8 + sl.sc * 0.4 })
							if my % 4 == 1 then kit.sfx("HookHit", L, { vol = 0.35, pitch = 1.3 + math.random() * 0.3 }) end
						end, false)
						if mp then mp.close(0.15) end
						if my % 3 == 1 then kit.sfx("Whoosh", sw.root.Position, { vol = 0.4, pitch = 1.3 + math.random() * 0.4 }) end
					end)
				end)
			end
		end
		goldWorld(LIFE + 0.2, c.Position)
		kit.sfx("Charge", c, { vol = 0.7, pitch = 1.35, maxLen = 1.1 })
		kit.sfx("Whoosh", c, { vol = 0.6, pitch = 0.6 })
		task.delay(SALVO, function() kit.sfx("BeamBlast", c.Position + fwd * 30, { vol = 0.45, pitch = 1.5 }) end)
		if kit.isLocal(kart) then
			kit.shake(0.12)
			task.delay(SALVO, function() speedLines(0.4, 0.5) end)
		end
	end

	local function newWarn(g: Vector3, top: Vector3, seconds: number, scale: number)
		local tpl = T.get("SwordRain", "Warn")
		if not (tpl and tpl.PrimaryPart) then return nil end
		local m = tpl:Clone()
		local root = m.PrimaryPart
		local base = CFrame.new(g)
		local parts = {}
		for _, p in m:GetChildren() do
			if p:IsA("BasePart") and p ~= root then
				p.Anchored, p.CanCollide, p.CanQuery, p.CanTouch, p.CastShadow = true, false, false, false, false
				table.insert(parts, { p = p, off = root.CFrame:ToObjectSpace(p.CFrame), size = p.Size, tr = p:GetAttribute("Tr") or p.Transparency })
			end
		end
		root:Destroy()
		local H = (top - g).Magnitude
		m.Parent = kit.runtimeFolder()
		local t, conn = 0, nil
		local rec = { m = m }
		conn = STEP:Connect(function(dt)
			if paused() then return end
			if not m.Parent then conn:Disconnect() return end
			t += dt
			local u = math.clamp(t / seconds, 0, 1)
			local pop = backOut(math.clamp(t / 0.2, 0, 1))
			local pulse = 0.5 + 0.5 * math.sin(t * (10 + u * 16))
			for _, e in parts do
				local p = e.p
				if p.Name == "Column" then
					local w = 0.35 + 0.25 * pulse
					p.Size = Vector3.new(H, w, w)
					p.CFrame = CFrame.new(g + Vector3.new(0, H * 0.5, 0)) * CFrame.Angles(0, 0, math.rad(90))
					p.Transparency = math.clamp(e.tr + 0.25 * (1 - pulse) + (t < 0.1 and 1 or 0), 0, 1)
				elseif p.Name == "Ring2" then -- countdown: shrinks from 2.2x onto the ring
					local k = (1 + 1.2 * (1 - u)) * scale
					p.Size = thin(e.size, k)
					p.CFrame = base * CFrame.new(e.off.Position) * e.off.Rotation
					p.Transparency = e.tr + 0.3 * (1 - u)
				else
					p.Size = thin(e.size, pop * scale)
					p.CFrame = base * CFrame.new(e.off.Position) * e.off.Rotation * CFrame.Angles(0, t * 1.5, 0)
					p.Transparency = math.clamp(e.tr + (p.Name == "Ring" and 0.35 * pulse or 0.1 * pulse), 0, 1)
				end
			end
		end)
		function rec.stop()
			for _, e in parts do TweenService:Create(e.p, TweenInfo.new(0.18), { Transparency = 1 }):Play() end
			task.delay(0.2, function() conn:Disconnect(); m:Destroy() end)
		end
		task.delay(seconds + 1.2, function() if m.Parent then rec.stop() end end)
		return rec
	end

	local function combatPortal(g: Vector3, seconds: number)
		local ptpl = T.get("SwordRain", "Portal")
		local H, K = A(ptpl, "Height", 20), A(ptpl, "CombatScale", 1.5)
		local top = g + Vector3.new(0, H, 0)
		-- the portal looks down AND toward this viewer's camera (a flat portal straight overhead reads edge-on from the
		-- kart camera); the blade hangs along that normal and still stabs the target point
		local n = -Vector3.yAxis
		local cam = workspace.CurrentCamera
		if cam then
			local d = cam.CFrame.Position - top
			local h = Vector3.new(d.X, 0, d.Z)
			if h.Magnitude > 1 then n = (n + h.Unit * A(ptpl, "FaceCamera", 0.85)).Unit end
		end
		local cf = CFrame.lookAt(top, top + n)
		local rec = { pos = g, top = top, t = os.clock() }
		rec.portal = T.play(ptpl, cf, { duration = seconds + 0.9, scale = K })
		rec.mesh = meshPortal(cf, 0.85 * K, seconds + 1.2)
		rec.warn = newWarn(g, top, seconds, 1)
		rec.sword = newWeapon(nil, K)
		if rec.sword then
			rec.scf = cf * CFrame.Angles(math.rad(90), 0, 0) * CFrame.Angles(0, math.random() * math.pi * 2, 0)
			rec.sword.place(rec.scf * CFrame.new(0, rec.sword.len * 0.95, 0)) -- hidden inside the portal until it slides out
		end
		return rec
	end

	local function SwordPortal(pos: Vector3?, seconds: number?)
		if typeof(pos) ~= "Vector3" then return end
		seconds = math.clamp(tonumber(seconds) or 3, 0.2, 6)
		local g = kit.floorAt(pos)
		local rec = combatPortal(g, seconds)
		table.insert(pending, rec)
		local sw = rec.sword
		if sw then
			slide(sw, rec.scf, -sw.len * 0.95, sw.len * 0.3, 0.4, "Out", function()
				local t, conn = 0, nil
				conn = STEP:Connect(function(dt)
					if paused() then return end
					if rec.dropped or not sw.m.Parent then conn:Disconnect() return end
					t += dt
					sw.place(rec.scf * CFrame.new(math.sin(t * 47) * 0.06, -sw.len * 0.3 + math.sin(t * 9) * 0.15, 0))
				end)
			end)
		end
		kit.sfx("Charge", rec.top, { vol = 0.45, pitch = 2.0, maxLen = 0.45 })
		task.delay(seconds, function()
			if rec.dropped then return end
			rec.dropped = true
			local i = table.find(pending, rec)
			if i then table.remove(pending, i) end
			if rec.warn then rec.warn.stop() end
			if rec.mesh then rec.mesh.close(0.2) end
			if sw and sw.m.Parent then slide(sw, rec.scf, sw.len * 0.3, -sw.len, 0.25, "In", function() sw.m:Destroy() end) end
		end)
	end

	local function strikeFx(g: Vector3)
		T.play(T.get("SwordRain", "Strike"), CFrame.new(g), { floor = g, scale = A(T.get("SwordRain", "Portal"), "StrikeScale", 1.35) })
		kit.sfx("HookHit", g, { vol = 0.8, pitch = 1.2 })
		kit.sfx("HammerSlam", g, { vol = 0.5, pitch = 1.5 })
		kit.sfx("Debris", g, { vol = 0.8, pitch = 1.2 })
		kit.shake(0.25, g)
		if localNear(g, 24) then -- impact frame for those right there (<= 0.35 s, no camera move)
			FA.impactFrame(WHITE_LINE)
			speedLines(0.3, 0.42)
			FA.edge(0.25, GOLD_LINE)
		end
		-- chunks of the floor fly out (shared FxAnime debris, budget <= 40 alive)
		local rf = T.get("SwordRain", "Rocks")
		local list = rf and rf:GetChildren() or {}
		if #list > 0 then
			for i = 1, 6 do
				if FA.rockCount() >= 40 then break end
				local a = i / 6 * math.pi * 2 + math.random() * 0.5
				local d = Vector3.new(math.cos(a), 0, math.sin(a))
				FA.rock(list[math.random(1, #list)], g + d * 1.5 + Vector3.new(0, 0.6, 0), 0.6 + math.random() * 0.9,
					d * (10 + math.random() * 12) + Vector3.new(0, 16 + math.random() * 16, 0), 0.7 + math.random() * 0.4, kit.runtimeFolder())
			end
		end
	end

	local function SwordStrike(pos: Vector3?)
		if typeof(pos) ~= "Vector3" then return end
		local g = kit.floorAt(pos)
		local rec, bi, bd = nil, nil, 30 -- the target may have moved since SwordPortal: the blade flies at an angle
		for i, r in pending do
			local d = Vector3.new(r.pos.X - g.X, 0, r.pos.Z - g.Z).Magnitude
			if d < bd then rec, bi, bd = r, i, d end
		end
		if rec then table.remove(pending, bi) end
		if not rec then -- no portal announced here: a quick one right now
			rec = combatPortal(g, 0.4)
			if rec.sword then rec.sword.place(rec.scf * CFrame.new(0, -rec.sword.len * 0.3, 0)) end
		end
		rec.dropped = true
		if rec.warn then rec.warn.stop() end
		if rec.mesh then rec.mesh.close(0.3) end
		local sw = rec.sword
		if not sw then strikeFx(g) return end
		stab(sw, g, 0.14, 1.5, function() strikeFx(g) end, true)
	end

	return { SwordRainStart = SwordRainStart, SwordPortal = SwordPortal, SwordStrike = SwordStrike }
end
