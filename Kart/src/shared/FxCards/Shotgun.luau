--!nonstrict
-- FxCards.Shotgun "Shotgun" — VFX batch 6 (owner: vfx, 04.11).
--   ShotgunFire(kart, dirs, range)  dirs = {Vector3} world directions of the pellets (8–10; nil/empty = a 9-pellet fan
--                                   along the kart's look), range = studs (default 30). A big muzzle blast at the hood:
--                                   white flash, muzzle-flash star, a forward FIRE CONE (D classic glow over a dark body),
--                                   spark jet, ring, a smoke cloud; a red shell ejected to the right that bounces on the
--                                   floor. Each pellet = a hot white/orange streak racing out to `range` (stops at walls).
--   ShotgunHit(pos)                 one pellet hit (call per pellet that hits, several per frame is fine): flash, small
--                                   burst, sparks, embers, chips. Sounds are throttled.
-- Visual only (coder-combat owns spread, damage and hit tests).
-- Templates (edit by hand in Studio): ReplicatedStorage.Assets.Vfx.V5.Shotgun.{Muzzle, Shell, Pellet, Hit}
--   Pellet attrs: Speed (studs/s), Len (streak length), Fade (s), Jitter (s, random start delay), Height (muzzle above chassis)
--   Shell attrs: Eject (Vector3 local right/up/back speed), Spin (deg/s), Life (s), Delay (s)
-- Budget: muzzle ≈ 50 particles + 1 light; pellets 2 Neon parts each (≈ 0.15 s); shell 2 parts (0.9 s); hit ≈ 20 particles.
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local T = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("FxTemplate"))
local STEP = RunService:IsRunning() and RunService.RenderStepped or RunService.Heartbeat

return function(kit)
	local function A(tpl, n, d) local v = tpl and tpl:GetAttribute(n); return type(v) == "number" and v or d end

	local rp = RaycastParams.new()
	rp.FilterType = Enum.RaycastFilterType.Exclude
	local function wallDist(o: Vector3, d: Vector3, range: number): number
		local ex = {}
		for _, n in { "Karts", "Projectiles", "FxRuntime" } do
			local f = workspace:FindFirstChild(n)
			if f then table.insert(ex, f) end
		end
		rp.FilterDescendantsInstances = ex
		local hit = workspace:Raycast(o, d * range, rp)
		return hit and (hit.Position - o).Magnitude or range
	end

	-- pellets: one loop moves every live streak
	local live = {}
	local conn = nil
	local function step()
		if workspace:GetAttribute("FxPause") then return end
		local now = os.clock()
		local i = 1
		while i <= #live do
			local r = live[i]
			local t = now - r.t0
			if t >= 0 then
				local head = math.min(t * r.speed, r.dist)
				local tail = math.max(head - r.len, 0)
				local over = t - r.dist / r.speed
				if over > 0 then -- reached the end: the tail catches up and the streak fades
					local ft = over / r.fade
					if ft >= 1 then
						r.core:Destroy()
						r.glow:Destroy()
						table.remove(live, i)
						continue
					end
					tail = head - math.min(r.len, head) * (1 - ft)
					r.core.Transparency = ft
					r.glow.Transparency = r.gt + (1 - r.gt) * ft
				end
				local a, b = r.o + r.d * tail, r.o + r.d * head
				local L = math.max((b - a).Magnitude, 0.05)
				local mid = (a + b) / 2
				local cf = CFrame.lookAt(mid, mid + r.d)
				r.core.Size = Vector3.new(r.cw, r.cw, L)
				r.glow.Size = Vector3.new(r.gw, r.gw, L + r.gw * 0.5)
				r.core.CFrame, r.glow.CFrame = cf, cf
			end
			i += 1
		end
		if #live == 0 and conn then conn:Disconnect(); conn = nil end
	end

	local function pellet(o: Vector3, d: Vector3, dist: number)
		local tpl = T.get("Shotgun", "Pellet")
		if not tpl then return end
		local coreT, glowT = tpl:FindFirstChild("Core"), tpl:FindFirstChild("Glow")
		if not (coreT and glowT) then return end
		local core, glow = coreT:Clone(), glowT:Clone()
		core.Size, glow.Size = Vector3.zero, Vector3.zero
		core.Parent, glow.Parent = kit.runtimeFolder(), kit.runtimeFolder()
		table.insert(live, {
			o = o, d = d, dist = dist, t0 = os.clock() + math.random() * A(tpl, "Jitter", 0.02),
			speed = A(tpl, "Speed", 300), len = A(tpl, "Len", 5), fade = math.max(A(tpl, "Fade", 0.07), 0.01),
			core = core, glow = glow, cw = coreT.Size.X, gw = glowT.Size.X, gt = glowT.Transparency,
		})
		if not conn then conn = STEP:Connect(step) end
	end

	-- the shell: a little red cartridge flying out to the right, bouncing once or twice
	local function eject(c: BasePart)
		local tpl = T.get("Shotgun", "Shell")
		if not (tpl and tpl:IsA("Model") and tpl.PrimaryPart) then return end
		local m = tpl:Clone()
		local root = m.PrimaryPart
		local parts, offs = {}, {}
		for _, d in m:GetDescendants() do
			if d:IsA("BasePart") and d ~= root then
				d.Anchored, d.CanCollide, d.CanQuery, d.CanTouch = true, false, false, false
				table.insert(parts, d)
				table.insert(offs, root.CFrame:ToObjectSpace(d.CFrame))
			end
		end
		root:Destroy()
		local cf = c.CFrame
		local ej = tpl:GetAttribute("Eject")
		ej = typeof(ej) == "Vector3" and ej or Vector3.new(11, 12, 4)
		local pos = (cf * CFrame.new(0.9, 1.3, -c.Size.Z * 0.5 + 1.4)).Position
		local vel = cf.RightVector * ej.X + Vector3.yAxis * ej.Y - cf.LookVector * ej.Z + c.AssemblyLinearVelocity
		local axis = (cf.LookVector + Vector3.new(0, 0.4, 0)).Unit
		local spin, life = math.rad(A(tpl, "Spin", 900)), A(tpl, "Life", 0.9)
		local fy = kit.floorAt(pos).Y + 0.2
		local ang, t0 = 0, os.clock()
		local fading = false
		m.Parent = kit.runtimeFolder()
		local cn
		cn = STEP:Connect(function(dt)
			if workspace:GetAttribute("FxPause") then return end
			dt = math.min(dt, 1 / 20)
			vel += Vector3.new(0, -80, 0) * dt
			pos += vel * dt
			if pos.Y < fy then
				pos = Vector3.new(pos.X, fy, pos.Z)
				vel = Vector3.new(vel.X * 0.45, -vel.Y * 0.35, vel.Z * 0.45)
				spin *= 0.6
			end
			ang += spin * dt
			local base = CFrame.new(pos) * CFrame.fromAxisAngle(axis, ang) * cf.Rotation
			for i, p in parts do p.CFrame = base * offs[i] end
			local t = os.clock() - t0
			if t > life and not fading then
				fading = true
				for _, p in parts do TweenService:Create(p, TweenInfo.new(0.2), { Transparency = 1 }):Play() end
			end
			if t > life + 0.25 then cn:Disconnect(); m:Destroy() end
		end)
	end

	local function ShotgunFire(kart: Model?, dirs: { Vector3 }?, range: number?)
		local c = kit.chassisOf(kart)
		if not c then return end
		local tpl = T.get("Shotgun", "Pellet")
		local cf = c.CFrame
		local look = cf.LookVector
		local o = (cf * CFrame.new(0, A(tpl, "Height", 0.9), -c.Size.Z * 0.5 - 0.8)).Position
		T.play(T.get("Shotgun", "Muzzle"), CFrame.lookAt(o, o + look))
		local R = tonumber(range) or 30
		local list = {}
		if type(dirs) == "table" then
			for _, d in dirs do if typeof(d) == "Vector3" and d.Magnitude > 1e-3 then table.insert(list, d.Unit) end end
		end
		if #list == 0 then -- default fan: 9 pellets, ±12° yaw, a little vertical scatter
			for i = 1, 9 do
				local yaw = math.rad((i - 5) * 3 + (math.random() - 0.5) * 2)
				local pitch = math.rad((math.random() - 0.5) * 3)
				table.insert(list, (CFrame.lookAt(Vector3.zero, look) * CFrame.Angles(pitch, yaw, 0)).LookVector)
			end
		end
		for _, d in list do pellet(o, d, wallDist(o, d, R * (0.9 + math.random() * 0.1))) end
		task.delay(A(T.get("Shotgun", "Shell"), "Delay", 0.05), function() if c.Parent then eject(c) end end)
		kit.sfx("MGShot", o, { vol = 1, pitch = 0.55 })
		kit.sfx("Explosion", o, { vol = 0.35, pitch = 2.3, maxLen = 0.3 })
		if kit.isLocal(kart) then kit.shake(0.25) end
	end

	local lastHit = 0
	local function ShotgunHit(pos: Vector3?)
		if typeof(pos) ~= "Vector3" then return end
		T.play(T.get("Shotgun", "Hit"), CFrame.new(pos))
		local now = os.clock()
		if now - lastHit > 0.05 then -- 9 pellets land together: one sound per frame group
			lastHit = now
			kit.sfx("HookHit", pos, { vol = 0.55, pitch = 1.6 })
			kit.sfx("HitConfirm", pos, { vol = 0.35, pitch = 1.3 })
			kit.shake(0.12, pos)
		end
	end

	return { ShotgunFire = ShotgunFire, ShotgunHit = ShotgunHit }
end
