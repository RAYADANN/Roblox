--!nonstrict
-- FxCards.SwordRain "Sword Rain" — VFX batch 4 (owner: vfx, 04.11). Anime gate-of-treasures skill: golden rippling
-- portals open in the air and glowing swords (gold + blue) shoot out of them and stab into the ground.
--   SwordRainStart(kart)            the caster's gate: 5 golden portals open in an arc behind/above the kart, sword tips
--                                   poke out of them (1.2 s), then they close
--   SwordPortal(pos, seconds?)      a golden portal opens HIGH above `pos` (ground point; height = V5.SwordRain.Portal
--                                   attr Height, 16), facing down; a sword slides out tip-first and hangs, shaking,
--                                   until SwordStrike at this spot (or `seconds`, default 3 s)
--   SwordStrike(pos)                the sword from the portal over `pos` (within 6 studs; if none, a new one appears at
--                                   the portal height) drops in 0.12 s and stabs the ground: flash, gold sparks, ring,
--                                   glowing crack, dust; it stays stuck 0.7 s and dissolves into gold glints;
--                                   the portal closes
-- Visual only (coder-combat owns targets and damage). One SwordPortal + one SwordStrike per sword.
-- Templates (edit by hand in Studio): ReplicatedStorage.Assets.Vfx.V5.SwordRain.{Sword, Portal, Strike, Fade}
--   Sword   — Model of parts (KartRoster style), PrimaryPart Root = crossguard centre, blade toward Root -Y (tip down).
--             attrs: Length (studs Root → tip), StuckDepth; attachments TrailA/TrailB + Trail (on during the drop)
--   Portal  — played with cf looking along the portal normal (down for SwordPortal); duration = open time
--   Strike  — cf = ground point; Fade — gold glints when a stuck sword dissolves
-- Budget per sword: portal ≈ 25 particles + 2 meshes, strike ≈ 55, fade ≈ 12; sword 14 parts (local, anchored).
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local T = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("FxTemplate"))

return function(kit)
	local rgb = kit.rgb
	local STEP = RunService:IsRunning() and RunService.RenderStepped or RunService.Heartbeat
	local pending = {} -- { pos, sword, portal, top, t } waiting for SwordStrike

	local function A(tpl, n, d) local v = tpl and tpl:GetAttribute(n); return type(v) == "number" and v or d end

	local function newSword(scale: number?)
		local tpl = T.get("SwordRain", "Sword")
		if not (tpl and tpl:IsA("Model") and tpl.PrimaryPart) then return nil end
		local m = tpl:Clone()
		if scale and scale ~= 1 then m:ScaleTo(scale) end
		local root = m.PrimaryPart
		local parts = {}
		for _, d in m:GetDescendants() do
			if d:IsA("BasePart") then
				d.Anchored, d.CanCollide, d.CanQuery, d.CanTouch, d.CastShadow = true, false, false, false, false
				if d ~= root then table.insert(parts, { p = d, off = root.CFrame:ToObjectSpace(d.CFrame), tr = d.Transparency }) end
			end
		end
		m.Parent = kit.runtimeFolder()
		local s = { m = m, root = root, parts = parts, len = A(tpl, "Length", 7.5) * (scale or 1), depth = A(tpl, "StuckDepth", 1.6) * (scale or 1) }
		function s.place(cf: CFrame)
			root.CFrame = cf
			for _, e in parts do e.p.CFrame = cf * e.off end
		end
		function s.alpha(a: number) -- 0 = as built, 1 = gone
			for _, e in parts do e.p.Transparency = e.tr + (1 - e.tr) * a end
		end
		function s.trail(on: boolean)
			for _, d in m:GetDescendants() do if d:IsA("Trail") then d.Enabled = on end end
		end
		s.trail(false)
		return s
	end

	-- slide a sword along -Y of `cf0` from `fromOut` to `toOut` studs (tip-first) over `dur`; then `done`
	local function slide(s, cf0: CFrame, fromOut: number, toOut: number, dur: number, style: string, done: (() -> ())?)
		local t0 = os.clock()
		local conn
		conn = STEP:Connect(function()
			if workspace:GetAttribute("FxPause") then return end -- screenshots: hold the pose
			if not s.m.Parent then conn:Disconnect() return end
			local u = math.clamp((os.clock() - t0) / dur, 0, 1)
			local e = style == "In" and u * u * u or (1 - (1 - u) ^ 3)
			s.place(cf0 * CFrame.new(0, -(fromOut + (toOut - fromOut) * e), 0))
			if s.alpha then s.alpha(math.clamp(1 - u * 3, 0, 1) * (fromOut < toOut and 1 or 0)) end
			if u >= 1 then
				conn:Disconnect()
				if done then done() end
			end
		end)
	end

	local function openPortal(cf: CFrame, seconds: number, scale: number?)
		return T.play(T.get("SwordRain", "Portal"), cf, { duration = seconds, scale = scale })
	end

	local function SwordRainStart(kart: Model?)
		local c = kit.chassisOf(kart)
		if not c then return end
		local lv = c.CFrame.LookVector
		local fwd = Vector3.new(lv.X, 0, lv.Z)
		fwd = fwd.Magnitude > 1e-3 and fwd.Unit or Vector3.new(0, 0, -1)
		local right = fwd:Cross(Vector3.yAxis)
		local s = kit.kartScale(kart)
		local base = c.Position - fwd * 3 * s
		local OPEN = 1.2
		for i = 1, 5 do
			local a = (i - 3) / 2 -- -1 .. 1
			local p = base + right * a * 7 * s + Vector3.new(0, (6.5 - math.abs(a) * 2) * s, 0) - fwd * math.abs(a) * 1.5 * s
			local aim = (p + fwd * 10 + Vector3.new(0, -1.5, 0))
			task.delay((i == 3 and 0 or math.abs(a) * 0.12) + math.random() * 0.04, function()
				local cf = CFrame.lookAt(p, aim)
				openPortal(cf, OPEN, 0.65 * s)
				local sw = newSword(0.6 * s)
				if not sw then return end
				-- the sword points along the portal normal (its -Y = cf look)
				local scf = cf * CFrame.Angles(math.rad(90), 0, 0)
				sw.alpha(1)
				slide(sw, scf, -sw.len * 0.9, sw.len * -0.35, 0.3, "Out", function()
					task.delay(OPEN - 0.6, function()
						slide(sw, scf, sw.len * -0.35, -sw.len * 1.0, 0.25, "In", function() sw.m:Destroy() end)
					end)
				end)
			end)
		end
		kit.sfx("Charge", c, { vol = 0.6, pitch = 1.6, maxLen = 0.8 })
		kit.sfx("Whoosh", c, { vol = 0.5, pitch = 0.7 })
		if kit.isLocal(kart) then kit.shake(0.12) end
	end

	local function SwordPortal(pos: Vector3?, seconds: number?)
		if typeof(pos) ~= "Vector3" then return end
		local ptpl = T.get("SwordRain", "Portal")
		local H = A(ptpl, "Height", 16)
		seconds = math.clamp(tonumber(seconds) or 3, 0.2, 6)
		local g = kit.floorAt(pos)
		local top = g + Vector3.new(0, H, 0)
		local cf = CFrame.lookAt(top, top - Vector3.yAxis, Vector3.zAxis)
		local h = openPortal(cf, seconds + 0.9)
		local rec = { pos = g, top = top, portal = h, t = os.clock() }
		local sw = newSword(1)
		rec.sword = sw
		table.insert(pending, rec)
		if sw then
			local yaw = math.random() * math.pi * 2
			rec.scf = CFrame.new(top) * CFrame.Angles(0, yaw, 0) * CFrame.Angles(0, 0, math.rad(math.random(-6, 6)))
			sw.alpha(1)
			slide(sw, rec.scf, -sw.len * 0.95, sw.len * 0.25, 0.35, "Out", function()
				-- hang + shake until the strike
				local t0 = os.clock()
				local conn
				conn = STEP:Connect(function()
					if workspace:GetAttribute("FxPause") then return end -- screenshots: hold the pose
					if rec.dropped or not sw.m.Parent then conn:Disconnect() return end
					local t = os.clock() - t0
					sw.place(rec.scf * CFrame.new(math.sin(t * 47) * 0.05, -sw.len * 0.25 + math.sin(t * 9) * 0.12, 0))
				end)
			end)
		end
		kit.sfx("Charge", top, { vol = 0.4, pitch = 2.1, maxLen = 0.4 })
		task.delay(seconds, function()
			if rec.dropped then return end
			rec.dropped = true
			local i = table.find(pending, rec)
			if i then table.remove(pending, i) end
			if sw and sw.m.Parent then slide(sw, rec.scf, sw.len * 0.25, -sw.len, 0.25, "In", function() sw.m:Destroy() end) end
		end)
	end

	local function strikeFx(g: Vector3)
		T.play(T.get("SwordRain", "Strike"), CFrame.new(g), { floor = g })
		kit.sfx("HookHit", g, { vol = 0.7, pitch = 1.25 })
		kit.sfx("Debris", g, { vol = 0.9, pitch = 1.2 })
		kit.shake(0.2, g)
	end

	local function SwordStrike(pos: Vector3?)
		if typeof(pos) ~= "Vector3" then return end
		local g = kit.floorAt(pos)
		local rec, bi, bd = nil, nil, 30 -- the target may have moved since SwordPortal: the sword flies at an angle
		for i, r in pending do
			local d = Vector3.new(r.pos.X - g.X, 0, r.pos.Z - g.Z).Magnitude
			if d < bd then rec, bi, bd = r, i, d end
		end
		if rec then table.remove(pending, bi) end
		if not rec then -- no portal announced here: a quick portal + sword right now
			local ptpl = T.get("SwordRain", "Portal")
			local top = g + Vector3.new(0, A(ptpl, "Height", 16), 0)
			rec = { pos = g, top = top, portal = openPortal(CFrame.lookAt(top, top - Vector3.yAxis, Vector3.zAxis), 0.9), sword = newSword(1) }
			rec.scf = CFrame.new(top) * CFrame.Angles(0, math.random() * math.pi * 2, 0)
		end
		rec.dropped = true
		local sw = rec.sword
		if not sw then strikeFx(g) return end
		sw.alpha(0)
		sw.trail(true)
		-- from the portal onto the target spot (blade along the flight line + slight random lean), tip StuckDepth in the floor
		local startCF = sw.root.CFrame
		local fly = g - (startCF.Position - startCF.UpVector * sw.len)
		local up = fly.Magnitude > 1e-3 and -fly.Unit or Vector3.yAxis
		if up.Y < 0.5 then up = (up + Vector3.new(0, 1, 0)).Unit end
		up = (up + Vector3.new(math.random() - 0.5, 0, math.random() - 0.5) * 0.15).Unit
		local rt = up:Cross(Vector3.zAxis)
		rt = rt.Magnitude > 1e-3 and rt.Unit or Vector3.xAxis
		local endCF = CFrame.fromMatrix(g + up * (sw.len - sw.depth), rt, up)
		local t0, DROP = os.clock(), 0.12
		local conn
		conn = STEP:Connect(function()
			if workspace:GetAttribute("FxPause") then return end -- screenshots: hold the pose
			if not sw.m.Parent then conn:Disconnect() return end
			local u = math.clamp((os.clock() - t0) / DROP, 0, 1)
			sw.place(startCF:Lerp(endCF, u * u))
			if u >= 1 then
				conn:Disconnect()
				sw.trail(false)
				strikeFx(g)
				-- stuck: tiny wobble, then dissolve into gold glints
				local t1 = os.clock()
				local c2
				c2 = STEP:Connect(function()
					if workspace:GetAttribute("FxPause") then return end -- screenshots: hold the pose
					local t = os.clock() - t1
					if not sw.m.Parent then c2:Disconnect() return end
					local w = math.exp(-t * 9) * math.sin(t * 55) * math.rad(5)
					sw.place(endCF * CFrame.new(0, -sw.len, 0) * CFrame.Angles(w, 0, w * 0.5) * CFrame.new(0, sw.len, 0))
					if t > 0.7 then sw.alpha(math.clamp((t - 0.7) / 0.35, 0, 1)) end
					if t > 1.05 then
						c2:Disconnect()
						sw.m:Destroy()
					end
				end)
				task.delay(0.7, function()
					T.play(T.get("SwordRain", "Fade"), endCF * CFrame.new(0, -sw.len * 0.5, 0))
				end)
			end
		end)
	end

	return { SwordRainStart = SwordRainStart, SwordPortal = SwordPortal, SwordStrike = SwordStrike }
end
