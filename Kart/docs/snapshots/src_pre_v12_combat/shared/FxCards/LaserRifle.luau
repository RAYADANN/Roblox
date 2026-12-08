--!nonstrict
-- FxCards.LaserRifle "Laser Rifle" — VFX batch 5 (owner: vfx, 04.11).
--   LaserCharge(kart)               0.3 s charge at the hood (rides the kart): red ring closing in, a second spinning
--                                   ring, a growing white-red core, energy drawn in, a thin flickering aim line forward
--                                   (stops at walls). Ends by itself after Charge.Time or when LaserFire comes.
--   LaserFire(kart, endPos, hits)   instant thin beam muzzle → endPos (fixed at the moment of the shot): white Neon core
--                                   + red Neon body + soft red halo, a 0.06 s "kick" (wider), then the BURN: the core goes
--                                   out first, the body darkens to orange-red and thins away over Beam.Burn (0.3 s),
--                                   embers + haze along the line. Muzzle flash/star/sparks; an impact on every hit
--                                   (hits = list of karts and/or Vector3) and a smaller one at endPos.
-- Visual only (coder-combat owns the ray and the kill).
-- Templates (edit by hand in Studio): ReplicatedStorage.Assets.Vfx.V5.LaserRifle.{Charge, Beam, Muzzle, Hit}
--   Charge — attachment Muzzle (emitters, LockedToPart) + part AimLine; attrs Time, AimLength
--   Beam   — parts Core / Outer + Beam Halo + attachment Burn (embers/haze per EmberEvery studs); attrs Burn, CoreWidth,
--            OuterWidth, HaloWidth, Flash, EmberEvery, BurnColor
-- Budget: charge ≈ 30 particles + 1 part; fire = 2 parts + 1 beam + ≈ 3 particles per 9 studs + 50 per hit. Lights 1+1.
local RunService = game:GetService("RunService")
local Debris = game:GetService("Debris")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local T = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("FxTemplate"))
local STEP = RunService:IsRunning() and RunService.RenderStepped or RunService.Heartbeat

return function(kit)
	local Muzzle = nil
	pcall(function() Muzzle = require(ReplicatedStorage.Shared.CardConfig).Muzzle end)
	local charging = {} -- [kart] = stop fn
	local function A(tpl, n, d) local v = tpl:GetAttribute(n); return v ~= nil and v or d end

	local function muzzleOf(c: BasePart): (Vector3, Vector3)
		if Muzzle then
			local ok, p, f = pcall(Muzzle, c, 0.4)
			if ok and typeof(p) == "Vector3" and typeof(f) == "Vector3" then return p, f end
		end
		local lv = c.CFrame.LookVector
		local f = Vector3.new(lv.X, 0, lv.Z)
		f = f.Magnitude > 1e-3 and f.Unit or Vector3.new(0, 0, -1)
		return c.Position + f * (c.Size.Z * 0.5 + 0.4) + Vector3.new(0, 0.8, 0), f
	end

	local rp = RaycastParams.new()
	rp.FilterType = Enum.RaycastFilterType.Exclude
	local function wallDist(from: Vector3, dir: Vector3, maxD: number): number
		local ex = {}
		for _, n in { "Karts", "Projectiles", "FxRuntime" } do
			local f = workspace:FindFirstChild(n)
			if f then table.insert(ex, f) end
		end
		rp.FilterDescendantsInstances = ex
		local hit = workspace:Raycast(from, dir * maxD, rp)
		return hit and (hit.Position - from).Magnitude or maxD
	end

	local function LaserCharge(kart: Model?)
		local c = kit.chassisOf(kart)
		local tpl = T.get("LaserRifle", "Charge")
		if not (c and tpl) then return end
		if charging[kart] then charging[kart]() end
		local dur = A(tpl, "Time", 0.3)
		local aimLen = A(tpl, "AimLength", 140)
		local h = T.play(tpl, c.CFrame, { parent = c, duration = dur })
		local mz = h and h.Parts.Muzzle
		local aim = h and h.Parts.AimLine
		local function place()
			local p, f = muzzleOf(c)
			if mz and mz.Parent then mz.WorldCFrame = CFrame.lookAt(p, p + f) end
			return p, f
		end
		place()
		local w0 = aim and aim.Size.X or 0.08
		local t0 = os.clock()
		local conn
		local function stop()
			if conn then conn:Disconnect(); conn = nil end
			charging[kart] = nil
			if aim then aim:Destroy() end
			if mz and mz.Parent then
				for _, e in mz:GetChildren() do
					if e:IsA("ParticleEmitter") then e.Enabled = false; e:Clear() elseif e:IsA("PointLight") then e.Enabled = false end
				end
			end
		end
		charging[kart] = stop
		conn = STEP:Connect(function()
			if workspace:GetAttribute("FxPause") then return end
			local t = os.clock() - t0
			if t > dur + 0.08 or not c.Parent then stop() return end
			local p, f = place()
			if aim then
				local L = wallDist(p, f, aimLen)
				local u = math.clamp(t / dur, 0, 1)
				local w = w0 * (0.6 + 0.8 * u) * (0.85 + math.random() * 0.3)
				aim.Size = Vector3.new(w, w, L)
				aim.CFrame = CFrame.lookAt(p + f * L * 0.5, p + f * L)
				aim.Transparency = 0.75 - 0.35 * u + math.random() * 0.12
			end
		end)
		kit.sfx("Charge", c, { vol = 0.55, pitch = 2.2, maxLen = dur })
	end

	local function posOf(x: any): Vector3?
		if typeof(x) == "Vector3" then return x end
		if typeof(x) == "Instance" then
			local c = kit.chassisOf(x) or kit.partOf(x)
			return c and c.Position + Vector3.new(0, 0.8, 0)
		end
		return nil
	end

	local function LaserFire(kart: Model?, endPos: Vector3?, hits: { any }?)
		local c = kit.chassisOf(kart)
		if kart and charging[kart] then charging[kart]() end
		local tpl = T.get("LaserRifle", "Beam")
		if not (c and tpl and typeof(endPos) == "Vector3") then return end
		local from = muzzleOf(c)
		local d = endPos - from
		local L = d.Magnitude
		if L < 0.5 then return end
		local dir = d / L
		local cf = CFrame.lookAt((from + endPos) / 2, endPos)
		local burn, kick = A(tpl, "Burn", 0.3), A(tpl, "Flash", 0.06)
		local cw, ow, hw = A(tpl, "CoreWidth", 0.34), A(tpl, "OuterWidth", 0.8), A(tpl, "HaloWidth", 3.6)
		local burnCol = A(tpl, "BurnColor", Color3.fromRGB(255, 106, 32))
		local folder = Instance.new("Folder")
		folder.Name = "FxLaser"
		folder.Parent = kit.runtimeFolder()
		local core = tpl.Core:Clone()
		local outer = tpl.Outer:Clone()
		core.CFrame, outer.CFrame = cf, cf
		core.Parent, outer.Parent = folder, folder
		local col0, ot0 = outer.Color, outer.Transparency
		local a0, a1 = Instance.new("Attachment"), Instance.new("Attachment")
		a0.Parent, a1.Parent = workspace.Terrain, workspace.Terrain
		a0.WorldPosition, a1.WorldPosition = from, endPos
		local halo = tpl:FindFirstChild("Halo") and tpl.Halo:Clone()
		if halo then
			halo.Attachment0, halo.Attachment1 = a0, a1
			halo.Parent = folder
		end
		local function kill()
			if folder.Parent then folder:Destroy() end
			if a0.Parent then a0:Destroy() end
			if a1.Parent then a1:Destroy() end
		end
		task.delay(kick + burn + 1, kill) -- safety; the step loop below normally cleans up
		local t0 = os.clock()
		local conn
		conn = STEP:Connect(function()
			if workspace:GetAttribute("FxPause") then return end
			local t = os.clock() - t0
			if t > kick + burn or not folder.Parent then conn:Disconnect(); kill() return end
			local wk, u
			if t < kick then wk, u = 1.6 - 0.6 * (t / kick), 0 else wk, u = 1, (t - kick) / burn end
			local cu = math.clamp(u / 0.35, 0, 1) -- the white core goes out first
			local c1 = cw * wk * (1 - cu)
			core.Size = Vector3.new(c1, c1, L)
			core.Transparency = cu
			local o1 = ow * wk * (1 - 0.7 * u)
			outer.Size = Vector3.new(o1, o1, L)
			outer.Color = col0:Lerp(burnCol, math.clamp(u * 1.6, 0, 1)):Lerp(Color3.fromRGB(120, 24, 12), math.clamp(u * 1.3 - 0.3, 0, 1))
			outer.Transparency = ot0 + (1 - ot0) * u * u
			if halo then
				halo.Width0, halo.Width1 = hw * wk * (1 - 0.5 * u), hw * wk * (1 - 0.5 * u)
				halo.Transparency = NumberSequence.new(math.clamp(0.2 + 0.8 * math.clamp(u / 0.6, 0, 1), 0, 1))
			end
		end)
		-- burn embers / haze along the line
		local burnA = tpl:FindFirstChild("Burn")
		local every = A(tpl, "EmberEvery", 9)
		if burnA then
			for s = every * 0.5, L, every do
				local a = burnA:Clone()
				a.Parent = workspace.Terrain
				a.WorldPosition = from + dir * (s + (math.random() - 0.5) * every * 0.6)
				for _, e in a:GetChildren() do
					if e:IsA("ParticleEmitter") then e:Emit(e:GetAttribute("EmitCount") or 1) end
				end
				task.delay(0.9, function() a:Destroy() end)
			end
		end
		T.play(T.get("LaserRifle", "Muzzle"), CFrame.lookAt(from, endPos))
		local back = CFrame.lookAt(Vector3.zero, -dir).Rotation
		local hitAny = false
		for _, x in (type(hits) == "table" and hits or {}) do
			local p = posOf(x)
			if p then
				hitAny = true
				T.play(T.get("LaserRifle", "Hit"), CFrame.new(p) * back)
				kit.sfx("HookHit", p, { vol = 0.55, pitch = 1.7 })
				kit.shake(0.2, p)
			end
		end
		T.play(T.get("LaserRifle", "Hit"), CFrame.new(endPos) * back, { scale = 0.6 })
		kit.sfx("BeamBlast", from, { vol = 0.75, pitch = 2, maxLen = 0.45 })
		if kit.isLocal(kart) then kit.shake(hitAny and 0.2 or 0.14) end
	end

	return { LaserCharge = LaserCharge, LaserFire = LaserFire }
end
