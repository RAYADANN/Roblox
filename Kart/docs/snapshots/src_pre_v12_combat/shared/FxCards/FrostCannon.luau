--!nonstrict
-- FxCards.FrostCannon — VFX batch 1 (owner: vfx, 04.11). Own events instead of the borrowed machine-gun look:
--   FrostShot(kart, from, dir)  — muzzle frost puff + a flying ice orb (local copy, CardConfig.FrostCannon.Speed)
--   FrostHit(pos, victimKart?)  — ice explosion: white core, cyan ring, shatter flipbook, ice shards, frost mist,
--                                 ice spikes from the floor, frost crack on the ground
--   FrostCharge(kart, seconds)  — batch 3: 0.25 s ice charge at the muzzle (rides the kart: parent = Chassis, the
--                                 attachment sits on CardConfig.Muzzle): closing ring, energy, growing white core,
--                                 ice glints, mist, light fading in. Template V5.FrostCannon.Charge
--   FrozenAura(kart, seconds)   — ice block + ice spikes around the kart, frost mist and glints; shatters at the end.
--                                 Played automatically on every client from the kart attribute FrozenUntil
--                                 (server time, set by RoundService.Status.Freeze); 0 / past = removed at once.
-- Old CardHit("MachineGun" | "FrostCannon" | "Frost") from FrostCannon keeps working (routes to FrostHit).
-- Templates: ReplicatedStorage.Assets.Vfx.V5.FrostCannon.{Shot, Orb, Hit, Frozen}. Code only plays them.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Shared = ReplicatedStorage:WaitForChild("Shared")
local T = require(Shared:WaitForChild("FxTemplate"))
local okCC, CardConfig = pcall(require, Shared:WaitForChild("CardConfig"))
local CFG = okCC and CardConfig.Cards and CardConfig.Cards.FrostCannon or {}

return function(kit)
	local baseHit = kit.impl.CardHit
	local SPEED, RANGE = CFG.Speed or 200, CFG.Range or 170
	local params = RaycastParams.new()
	params.FilterType = Enum.RaycastFilterType.Exclude
	local flying = {} -- [stopFn] = function(): Vector3 (current orb position)

	local function kill(h)
		if not h then return end
		if h.FollowConn then h.FollowConn:Disconnect() end
		for _, p in h.Parts do p:Destroy() end
	end

	-- orb (4th arg, coder-combat 04.11): the server's ice-ball part — the Orb rides on it (slow homing shot)
	local function FrostShot(kart: Model?, from: Vector3?, dir: Vector3?, orb: BasePart?)
		if typeof(from) ~= "Vector3" or typeof(dir) ~= "Vector3" or dir.Magnitude < 1e-3 then return end
		dir = dir.Unit
		local cf = CFrame.lookAt(from, from + dir)
		T.play(T.get("FrostCannon", "Shot"), cf)
		kit.sfx("BeamBlast", from, { vol = 0.35, pitch = 2.2, maxLen = 0.45 })
		kit.sfx("Whoosh", from, { vol = 0.6, pitch = 1.5 })
		if kit.isLocal(kart) then kit.shake(0.12) end
		local c = kit.chassisOf(kart)
		local speed = SPEED + (c and math.max(c.AssemblyLinearVelocity:Dot(dir), 0) or 0)
		local ignore = { kit.runtimeFolder() }
		if kart then table.insert(ignore, kart) end
		local pf = workspace:FindFirstChild("Projectiles")
		if pf then table.insert(ignore, pf) end
		local t0, travelled, done = os.clock(), 0, false
		local h, stop
		stop = function()
			if done then return end
			done = true
			flying[stop] = nil
			if h then
				for _, p in h.Parts do
					if p:IsA("BasePart") then p.Transparency = 1 end
				end
				h.Stop()
			end
		end
		local riding = typeof(orb) == "Instance"
		h = T.play(T.get("FrostCannon", "Orb"), cf, {
			-- on the server ball: it lives until the ball is gone (homing paths are longer than RANGE / speed)
			duration = riding and 8 or RANGE / speed + 0.5,
			follow = function(): Vector3?
				if done then return nil end
				if typeof(orb) == "Instance" then
					if not orb.Parent then task.defer(stop); return nil end
					local o = orb.Position - from
					travelled = o.Magnitude
					return o
				end
				local want = math.min((os.clock() - t0) * speed, RANGE)
				if want > travelled then
					params.FilterDescendantsInstances = ignore
					local hit = workspace:Raycast(from + dir * travelled, dir * (want - travelled), params)
					if hit then
						travelled = (hit.Position - from).Magnitude
						task.defer(stop) -- the burst itself comes from the server (FrostHit)
						return dir * travelled
					end
					travelled = want
				end
				if travelled >= RANGE then task.defer(stop) end
				return dir * travelled
			end,
		})
		flying[stop] = function() return (typeof(orb) == "Instance" and orb.Parent) and orb.Position or from + dir * travelled end
	end

	-- FrostCharge(kart, seconds): the server sets Charging for `seconds`, then FrostShot comes
	local charging: { [Model]: any } = {}
	local function FrostCharge(kart: Model?, seconds: number?)
		local c = kit.chassisOf(kart)
		if not c then return end
		local S = math.clamp(tonumber(seconds) or 0.25, 0.05, 2)
		local old = charging[kart]
		if old then old.Stop() end
		local s = kit.kartScale(kart)
		local h = T.play(T.get("FrostCannon", "Charge"), c.CFrame, { parent = c, scale = s, duration = S })
		if h then
			local muzzle = okCC and CardConfig.Muzzle and CardConfig.Muzzle(c) or (c.Position + c.CFrame.LookVector * c.Size.Z * 0.5)
			local loc = c.CFrame:PointToObjectSpace(muzzle)
			for _, a in h.Parts do
				if a:IsA("Attachment") then a.Position = loc + (a:GetAttribute("Offset") or Vector3.zero) * s end
			end
			charging[kart] = h
			task.delay(S + 0.05, function()
				if charging[kart] == h then charging[kart] = nil; h.Stop() end
			end)
		end
		kit.sfx("Charge", c, { vol = 0.45, pitch = 1.9, maxLen = S + 0.1 })
		kit.sfx("BalloonPop", c, { vol = 0.25, pitch = 0.4 })
	end

	local function FrostHit(pos: Vector3?, victimKart: Model?)
		if typeof(pos) ~= "Vector3" then
			local c = kit.chassisOf(victimKart)
			if not c then return end
			pos = c.Position
		end
		for stop, at in flying do -- the server homes, the local orb flies straight: drop the one that "arrived"
			if (at() - pos).Magnitude < 14 then stop() end
		end
		local g = kit.floorAt(pos)
		T.play(T.get("FrostCannon", "Hit"), CFrame.new(pos), { floor = g })
		kit.sfx("BalloonPop", pos, { vol = 0.9, pitch = 0.55 })
		kit.sfx("Debris", pos, { vol = 0.6, pitch = 1.7 })
		kit.sfx("BeamBlast", pos, { vol = 0.3, pitch = 1.8, maxLen = 0.5 })
		local lc = kit.chassisOf(kit.localKart())
		if lc and (lc.Position - pos).Magnitude < 18 then kit.shake(0.3, pos) end
	end

	-- FrozenAura(kart, seconds): seconds <= 0 removes the aura
	local auras: { [Model]: any } = {}
	local function FrozenAura(kart: Model?, seconds: number?)
		if typeof(kart) ~= "Instance" then return end
		local old = auras[kart]
		if old then auras[kart] = nil; kill(old.h) end
		local S = tonumber(seconds) or 1.5
		if S <= 0.05 then return end
		local c = kit.chassisOf(kart)
		if not c then return end
		local g = kit.floorAt(c.Position)
		local look = Vector3.new(c.CFrame.LookVector.X, 0, c.CFrame.LookVector.Z)
		if look.Magnitude < 1e-3 then look = Vector3.zAxis end
		local base = CFrame.lookAt(g, g + look.Unit)
		local k = kit.kartScale(kart)
		local h = T.play(T.get("FrostCannon", "Frozen"), base, {
			floor = g, scale = k, duration = math.max(S - 0.2, 0.1),
			follow = function(): Vector3?
				local cc = kart.Parent and kit.chassisOf(kart)
				if not cc then return nil end
				return Vector3.new(cc.Position.X - g.X, 0, cc.Position.Z - g.Z)
			end,
		})
		local rec = { h = h }
		auras[kart] = rec
		kit.sfx("BalloonPop", c, { vol = 0.7, pitch = 0.45 })
		task.delay(math.max(S - 0.2, 0.1), function()
			if auras[kart] ~= rec then return end
			auras[kart] = nil
			local cc = kit.chassisOf(kart)
			if cc then
				kit.sfx("BalloonPop", cc, { vol = 0.8, pitch = 0.8 })
				kit.sfx("Debris", cc, { vol = 0.5, pitch = 1.9 })
			end
		end)
	end

	local function CardHit(cardId: string, pos: Vector3?, victimKart: Model?)
		if cardId == "FrostCannon" or cardId == "Frost" then return FrostHit(pos, victimKart) end
		return baseHit(cardId, pos, victimKart)
	end

	-- client: FrozenUntil (server time) on any kart → aura for the time left
	if not kit.IS_SERVER then
		task.spawn(function()
			local karts = workspace:WaitForChild("Karts", 30)
			if not karts then return end
			local function watch(k: Instance)
				if not k:IsA("Model") then return end
				local function upd()
					local u = tonumber(k:GetAttribute("FrozenUntil")) or 0
					local left = u - workspace:GetServerTimeNow()
					if left > 0.1 then FrozenAura(k, left) elseif auras[k] then FrozenAura(k, 0) end
				end
				k:GetAttributeChangedSignal("FrozenUntil"):Connect(function() pcall(upd) end)
				pcall(upd)
			end
			for _, k in karts:GetChildren() do watch(k) end
			karts.ChildAdded:Connect(watch)
			karts.ChildRemoved:Connect(function(k) local r = auras[k]; if r then auras[k] = nil; kill(r.h) end end)
		end)
	end

	return { FrostCharge = FrostCharge, FrostShot = FrostShot, FrostHit = FrostHit, FrozenAura = FrozenAura, CardHit = CardHit }
end
