--!nonstrict
-- FxCards.RubberFist "Rubber Fist" — anime v2 «as in the series» (owner: vfx, 05.11; v1 04.11). Gear Third «Gigant Pistol /
-- Elephant Gun»: the fist balloons to a GIANT cartoon fist (Fist.Scale 3.2 → ~22 studs, 2.3× v1; the hit radius is NOT
-- changed, coder-combat owns it), puffing steam, shoots forward on a stretching rubber arm and snaps back.
--   RubberFistLaunch(kart, length)   inflate with an elastic overshoot + steam puff → shoot `length` studs (default 40) on a
--                                    wobbling, thinning rubber arm, speed lines, wind trail, steam → short hold → snap back.
--                                    The caster gets screen speed lines while it shoots. Rides the kart. Timing = Fist attrs.
--   RubberFistHit(pos)               giant cartoon BOOM: white puff, comic burst, shock rings on the floor (up to ~50 studs),
--                                    spiky crown, dust wall, flying slabs, stars, "POW!"; nearby players: impact frame,
--                                    dark speed lines, a contrast punch on the world (<= 0.5 s, no camera movement).
-- Visual only (coder-combat owns the hit). If a hit comes while a fist is flying, the fist "squashes" for a moment.
-- Templates (edit by hand in Studio): ReplicatedStorage.Assets.Vfx.V5.RubberFist.{Fist, Arm, Sleeve, Launch, Hit, Rocks}
--   Fist    — Model, PrimaryPart Root = fist centre, knuckles toward Root -Z. attrs: Inflate, Shoot, Hold, Back (s), StartScale,
--             Pop (overshoot), Scale (fist size), ArmScale (arm thickness), HalfHeight (studs at scale 1; keeps the fist above
--             the floor), Jiggle (rubber wobble after the pop), WristBack. Attachments under Root (positions scale with the fist):
--             TrailA/TrailB (wind trail), Lines (speed lines while shooting), Steam (Steam = on while inflated, Puff = burst)
--   Arm     — skin Cylinder from the bumper to the wrist (attr Width); Sleeve — red cuff at the bumper end
--   Launch  — puff ring + streaks at the bumper;  Hit — impact, attr Scale (2.2) = size multiplier;  Rocks — debris parts
-- Budget: launch ≈ 60 particles + fist 23 parts; hit ≈ 120 particles + 5 meshes + ≤ 14 rocks. Lights: hit 1.
local RunService = game:GetService("RunService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local T = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("FxTemplate"))
local FA = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("FxAnime"))

return function(kit)
	local rgb = kit.rgb
	local LEN = 40
	local Muzzle = nil
	pcall(function()
		local CC = require(ReplicatedStorage.Shared.CardConfig)
		Muzzle = CC.Muzzle
		local cfg = CC.Cards.RubberFist
		if cfg then LEN = cfg.Range or cfg.Length or LEN end
	end)
	local STEP = RunService:IsRunning() and RunService.RenderStepped or RunService.Heartbeat
	local NEAR = 70
	local flying = {} -- rec -> true

	local function muzzleOf(c: BasePart): (Vector3, Vector3)
		if Muzzle then
			local ok, p, f = pcall(Muzzle, c, 0.2)
			if ok and typeof(p) == "Vector3" then return p, f end
		end
		local lv = c.CFrame.LookVector
		local f = Vector3.new(lv.X, 0, lv.Z)
		f = f.Magnitude > 1e-3 and f.Unit or Vector3.new(0, 0, -1)
		return c.Position + f * (c.Size.Z * 0.5 + 0.2) + Vector3.new(0, 0.8, 0), f
	end

	local function local_(src: BasePart): BasePart
		local p = src:Clone()
		p.Anchored, p.CanCollide, p.CanQuery, p.CanTouch = true, false, false, false
		p.Parent = kit.runtimeFolder()
		return p
	end

	local function RubberFistLaunch(kart: Model?, length: number?)
		local c = kit.chassisOf(kart)
		local tpl = T.get("RubberFist", "Fist")
		if not (c and tpl and tpl:IsA("Model") and tpl.PrimaryPart) then return end
		local L = math.max(tonumber(length) or LEN, 6)
		local A = function(n, d) local v = tpl:GetAttribute(n); return type(v) == "number" and v or d end
		local tIn, tShoot, tHold, tBack = A("Inflate", 0.16), A("Shoot", 0.2), A("Hold", 0.1), A("Back", 0.24)
		local ks = kit.kartScale(kart)
		local s0, pop, S = A("StartScale", 0.3), A("Pop", 1.18), A("Scale", 1) * ks
		local armS, halfH, jig = A("ArmScale", 1.4) * ks, A("HalfHeight", 3.5), A("Jiggle", 0.1)
		local wristBack = A("WristBack", 2.3)
		local m = tpl:Clone()
		local root = m.PrimaryPart
		local parts, atts = {}, {}
		for _, d in m:GetDescendants() do
			if d:IsA("BasePart") then
				d.Anchored, d.CanCollide, d.CanQuery, d.CanTouch = true, false, false, false
				if d ~= root then table.insert(parts, { p = d, off = root.CFrame:ToObjectSpace(d.CFrame), size = d.Size }) end
			elseif d:IsA("Attachment") and d.Parent == root then
				table.insert(atts, { a = d, pos = d.Position })
			end
		end
		m.Parent = kit.runtimeFolder()
		local trail = root:FindFirstChildWhichIsA("Trail", true)
		local lines = root:FindFirstChild("Lines", true)
		local lineEms = {}
		if lines then for _, e in lines:GetChildren() do if e:IsA("ParticleEmitter") then e.Enabled = false; table.insert(lineEms, e) end end end
		local steamA = root:FindFirstChild("Steam")
		local steam = steamA and steamA:FindFirstChild("Steam")
		local puff = steamA and steamA:FindFirstChild("Puff")
		local armT, sleeveT = T.get("RubberFist", "Arm"), T.get("RubberFist", "Sleeve")
		local arm = armT and armT:IsA("BasePart") and local_(armT) or nil
		local sleeve = sleeveT and sleeveT:IsA("BasePart") and local_(sleeveT) or nil
		local armW = arm and (arm:GetAttribute("Width") or arm.Size.Y) or 1.4
		if sleeve then sleeve.Size *= armS / 1.4 end
		local floorY = kit.floorAt(c.Position).Y
		local rec = { squash = 0 }
		flying[rec] = true
		local t0 = os.clock()
		local launched, back, popped = false, false, false
		local total = tIn + tShoot + tHold + tBack
		local mine = kit.isLocal(kart)
		local conn
		local function finish()
			conn:Disconnect()
			flying[rec] = nil
			local _, f = muzzleOf(c.Parent and c or root)
			T.play(T.get("RubberFist", "Launch"), CFrame.lookAt(root.Position, root.Position + f), { scale = 0.6 * S })
			m:Destroy()
			if arm then arm:Destroy() end
			if sleeve then sleeve:Destroy() end
		end
		conn = STEP:Connect(function()
			if workspace:GetAttribute("FxPause") then return end -- screenshots: hold the pose
			local t = os.clock() - t0
			local fz = workspace:GetAttribute("FxPreviewFreeze")
			if type(fz) == "number" and t > fz then t = fz end
			if t >= total or not m.Parent then finish() return end
			local from, dir
			if c.Parent then from, dir = muzzleOf(c) else from, dir = root.Position, root.CFrame.LookVector end
			local sc, ext
			if t < tIn then -- balloon up in front of the bumper, pulled back a little (anticipation)
				local u = t / tIn
				local b = 1 + 2.70158 * (u - 1) ^ 3 + 1.70158 * (u - 1) ^ 2 -- Back out
				sc = s0 + (pop - s0) * b
				ext = -0.6 * u
				if not popped then
					popped = true
					if puff then puff:Emit(puff:GetAttribute("Burst") or 10) end
					if steam then steam.Enabled = true end
				end
			elseif t < tIn + tShoot then
				local u = (t - tIn) / tShoot
				sc = pop + (1 - pop) * u
				ext = L * (1 - (1 - u) ^ 3)
				if not launched then
					launched = true
					T.play(T.get("RubberFist", "Launch"), CFrame.lookAt(from, from + dir), { scale = S * 0.8 })
					kit.sfx("Whoosh", from, { vol = 1, pitch = 0.7 })
					if trail then trail.Enabled = true end
					for _, e in lineEms do e.Enabled = true end
					if mine then FA.speedLines(0.3, { colour = rgb(255, 255, 255), count = 40, inner = 0.4, dark = true }) end
				end
			elseif t < tIn + tShoot + tHold then
				sc, ext = 1, L + math.sin((t - tIn - tShoot) * 60) * 0.6
				for _, e in lineEms do e.Enabled = false end
			else
				local u = (t - tIn - tShoot - tHold) / tBack
				sc = 1 - 0.6 * u
				ext = L * (1 - u * u)
				if not back then
					back = true
					if steam then steam.Enabled = false end
					kit.sfx("Boing", c.Parent and c or root, { vol = 0.7, pitch = 1.4 })
				end
			end
			if t > tIn then -- rubber jiggle after the pop, dies out
				local j = t - tIn
				sc *= 1 + jig * math.sin(j * 46) * math.exp(-j * 7)
			end
			if rec.squash > 0 then
				local q = math.clamp((rec.squash - os.clock()) / 0.12, 0, 1)
				sc *= 1 + 0.15 * q
			end
			sc *= S
			local centre = from + dir * (math.max(ext, 0) + wristBack * sc)
			centre = Vector3.new(centre.X, math.max(centre.Y, floorY + halfH * sc * 0.92), centre.Z)
			local wrist = centre - dir * wristBack * sc
			local cf = CFrame.lookAt(centre, centre + dir)
			root.CFrame = cf
			for _, e in parts do
				e.p.Size = e.size * sc
				e.p.CFrame = cf * (e.off.Rotation + e.off.Position * sc)
			end
			for _, a in atts do a.a.Position = a.pos * sc end
			if arm then
				local len = math.max((wrist - from).Magnitude, 0.05)
				local rest = 6 * ks
				local thin = math.clamp(math.sqrt(rest / math.max(len, rest)), 0.55, 1) -- rubber gets thinner as it stretches
				local wob = 1 + math.sin(t * 45) * 0.1
				local w = armW * armS * wob * thin
				arm.Size = Vector3.new(len, w, w)
				arm.CFrame = CFrame.lookAt((from + wrist) / 2, wrist) * CFrame.Angles(0, math.rad(90), 0)
				arm.Transparency = len < 0.2 and 1 or 0
			end
			if sleeve then
				local sl = sleeve.Size.X
				local to = (wrist - from)
				to = to.Magnitude > 1e-3 and to.Unit or dir
				sleeve.CFrame = CFrame.lookAt(from + to * sl * 0.5, from + to * 2) * CFrame.Angles(0, math.rad(90), 0)
			end
		end)
		kit.sfx("Boing", c, { vol = 0.9, pitch = 0.5 })
		if mine then kit.shake(0.25) end
	end

	local function RubberFistHit(pos: Vector3?)
		if typeof(pos) ~= "Vector3" then return end
		for rec in flying do rec.squash = os.clock() + 0.12 end
		local cam = workspace.CurrentCamera
		local toCam = cam and (cam.CFrame.Position - pos) or Vector3.zAxis
		toCam = Vector3.new(toCam.X, 0, toCam.Z)
		toCam = toCam.Magnitude > 1e-3 and toCam.Unit or Vector3.zAxis
		local tpl = T.get("RubberFist", "Hit")
		local fl = kit.floorAt(pos)
		T.play(tpl, CFrame.lookAt(pos, pos + toCam), { floor = fl, scale = tpl and tpl:GetAttribute("Scale") or 2.2 })
		-- slabs fly out of the floor
		local rf = T.get("RubberFist", "Rocks")
		if rf then
			local list = rf:GetChildren()
			if #list > 0 then
				for i = 1, 14 do
					local a = i / 14 * math.pi * 2 + math.random() * 0.3
					local v = Vector3.new(math.cos(a), 0, math.sin(a)) * (16 + math.random() * 18) + Vector3.new(0, 20 + math.random() * 22, 0)
					FA.rock(list[math.random(1, #list)], Vector3.new(pos.X, fl.Y + 0.8, pos.Z) + Vector3.new(math.cos(a), 0, math.sin(a)) * 2,
						1 + math.random() * 1.8, v, 0.9 + math.random() * 0.5, kit.runtimeFolder())
				end
			end
		end
		kit.popWord(pos + Vector3.new(0, 7, 0), "POW!", rgb(255, 225, 60), 7)
		kit.sfx("HammerSlam", pos, { vol = 0.9, pitch = 1.2 })
		kit.sfx("Boing", pos, { vol = 0.8, pitch = 0.8 })
		kit.sfx("Debris", pos, { vol = 0.6 })
		kit.shake(0.55, pos)
		if FA.near(pos, NEAR) then
			FA.impactFrame(rgb(255, 252, 240))
			FA.speedLines(0.3, { colour = rgb(255, 255, 255), count = 50, inner = 0.36, dark = true })
			FA.dim(0.18, { fadeIn = 0.02, fadeOut = 0.25, brightness = -0.05, saturation = -0.2, contrast = 0.4, tint = rgb(255, 240, 225) })
		end
	end

	return { RubberFistLaunch = RubberFistLaunch, RubberFistHit = RubberFistHit }
end
