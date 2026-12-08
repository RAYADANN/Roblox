--!nonstrict
-- FxCards.EnergyWave — VFX batch 2 (owner: vfx, 04.11). Replaces Fx.EnergyWaveCharge / Fx.EnergyWaveBeam and the
-- EnergyWave branch of Fx.CardCast / Fx.CardHit (other cards pass through).
-- Look and timing live in READY TEMPLATES: ReplicatedStorage.Assets.Vfx.V5.EnergyWave.{Charge, Beam, Hit}
-- (Euphoric VFX Pack emitters/beam textures; "Src" attribute on each = pack source). Code only clones, positions, emits.
--   Charge  (parent = shooter Chassis, LockedToPart): cyan/violet energy flipbooks gather in front of the bumper, white
--           core, streaks, a portal ring closing in over the charge time, little arcs, light fades in.
--   Beam    muzzle flash + magic circle (visible ~0.25 s), shock rings, forward sparks; 4 Beam layers (violet outer wind,
--           cyan flow, white streaks, white core) + Neon rod wired A -> Z; a "Lane" box along the beam emits streaks, arcs
--           and haze; the end slides out in 0.07 s, width opens with overshoot, pulses, collapses in the last 0.22 s.
--   Hit     on a victim / at the wall end: flash, anime burst, ring, sparks back at the shooter, electric shock, smoke.
-- Budget: charge ≈ 60 live particles, beam ≈ 80 + 3/10 studs, hit ≈ 30. Lights: charge 1, beam 1, hit 1.
local RunService = game:GetService("RunService")
local Debris = game:GetService("Debris")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local T = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("FxTemplate"))

return function(kit)
	local rgb = kit.rgb
	local COL = rgb(70, 205, 255)
	local CORE = rgb(225, 250, 255)
	local RANGE, WIDTH = 400, 7
	pcall(function()
		local cfg = require(ReplicatedStorage.Shared.CardConfig).Cards.EnergyWave
		RANGE = cfg.Range or RANGE
		WIDTH = cfg.Width or WIDTH
	end)
	local prevCast, prevHit = kit.impl.CardCast, kit.impl.CardHit
	local STEP = RunService:IsRunning() and RunService.RenderStepped or RunService.Heartbeat

	local charging = {} -- kart -> { h = handle, t = os.clock() }
	local lastBeam = nil

	local function nearestKart(pos, maxDist)
		local best, bd = nil, maxDist
		local f = workspace:FindFirstChild("Karts")
		if not f then return nil end
		for _, k in f:GetChildren() do
			local c = kit.chassisOf(k)
			if c then
				local d = (c.Position - pos).Magnitude
				if d < bd then best, bd = k, d end
			end
		end
		return best
	end

	local function stopCharge(kart)
		local ch = charging[kart]
		if not ch then return end
		charging[kart] = nil
		if ch.h then ch.h.Stop(0) end
		if ch.hum then ch.hum:Stop() end
	end

	local function EnergyWaveCharge(kart, seconds)
		local c = kit.chassisOf(kart)
		if not c then return end
		seconds = math.clamp(tonumber(seconds) or 0.6, 0.1, 3)
		stopCharge(kart)
		local s = kit.kartScale(kart)
		local tpl = T.get("EnergyWave", "Charge")
		local h = T.play(tpl, c.CFrame, { parent = c, scale = s, duration = seconds })
		if h then
			for _, a in h.Parts do
				local off = a:IsA("Attachment") and a:GetAttribute("Offset")
				if typeof(off) == "Vector3" then a.Position = off * s end
			end
		end
		local hum = kit.sfx("Charge", c, { vol = 1.1, maxLen = seconds + 0.2, noJitter = true })
		charging[kart] = { h = h, t = os.clock(), hum = typeof(hum) == "Instance" and hum or nil }
		task.delay(seconds + 0.6, function()
			local ch = charging[kart]
			if ch and ch.h == h then stopCharge(kart) end
		end)
		if kit.isLocal(kart) then kit.shake(0.12) end
	end

	local function EnergyWaveBeam(from, to, width, seconds)
		if typeof(from) ~= "Vector3" or typeof(to) ~= "Vector3" then return end
		width = tonumber(width) or WIDTH
		seconds = math.clamp(tonumber(seconds) or 0.8, 0.1, 4)
		local d = to - from
		local L = d.Magnitude
		if L < 1 then return end
		local dir = d / L
		lastBeam = { Dir = dir, T = os.clock() }
		local k = width / 7
		local look = CFrame.lookAt(from, to)
		-- shooter = the kart that was charging near `from`
		local shooter = nil
		for kk in charging do
			local kc = kit.chassisOf(kk)
			if kc and (kc.Position - from).Magnitude < 14 * kit.kartScale(kk) then shooter = kk end
		end
		shooter = shooter or nearestKart(from - dir * 3, 10)
		if shooter then stopCharge(shooter) end

		local tpl = T.get("EnergyWave", "Beam")
		if not tpl then return end
		local h = T.play(tpl, look, { scale = k, duration = seconds })
		if not h then return end
		local A, Z = h.Parts.A, h.Parts.Z
		local bf = tpl:FindFirstChild("Beams")
		local beams, rod, lane = {}, nil, nil
		if A and Z and bf then
			Z.WorldCFrame = look
			for _, b in bf:GetChildren() do
				if b:IsA("Beam") then
					local x = b:Clone()
					x.Attachment0, x.Attachment1 = A, Z
					x.Width0, x.Width1 = 0, 0
					x.Parent = A
					table.insert(beams, { B = x, W = (x:GetAttribute("WidthMul") or 1) * width })
				elseif b.Name == "Rod" and b:IsA("BasePart") then
					rod = b:Clone()
					rod.Size = Vector3.new(0.1, 0.1, 0.1)
					rod.Parent = kit.runtimeFolder()
				elseif b.Name == "Lane" and b:IsA("BasePart") then
					lane = b:Clone()
					lane.Size = Vector3.new(width * 0.8, width * 0.8, L)
					lane.CFrame = look * CFrame.new(0, 0, -L / 2)
					lane.Parent = kit.runtimeFolder()
				end
			end
		end
		local laneEm = {}
		if lane then
			for _, e in lane:GetChildren() do
				if e:IsA("ParticleEmitter") then
					e.Enabled = false
					if k ~= 1 then e.Size = kit.scaleSeq(e.Size, k) end
					local n = math.max(1, math.floor((e:GetAttribute("EmitPer10") or 1) * L / 10 + 0.5))
					table.insert(laneEm, { E = e, N = n, Every = e:GetAttribute("EmitEvery"), Next = 0 })
				end
			end
		end
		local t0 = os.clock()
		local OPEN, CLOSE = 0.07, math.min(0.22, seconds * 0.4)
		local hitDone = false
		local conn
		conn = STEP:Connect(function()
			local t = os.clock() - t0
			local fz = workspace:GetAttribute("FxPreviewFreeze")
			if type(fz) == "number" and t > fz then t = fz end
			if t > seconds + 0.05 or not (A and A.Parent) then
				conn:Disconnect()
				for _, b in beams do b.B:Destroy() end
				if rod then rod:Destroy() end
				if lane then Debris:AddItem(lane, 0.7) end
				return
			end
			local reach = math.clamp(t / OPEN, 0, 1)
			reach = 1 - (1 - reach) ^ 3
			local len = math.max(L * reach, 0.5)
			Z.WorldCFrame = look * CFrame.new(0, 0, -len)
			-- width envelope: overshoot open, pulse, collapse to a thread
			local env
			if t < OPEN then env = (t / OPEN) * 1.25
			elseif t < OPEN + 0.08 then env = 1.25 - (t - OPEN) / 0.08 * 0.25
			elseif t < seconds - CLOSE then env = 1 + math.sin(t * 38) * 0.06
			else env = math.max(0, (seconds - t) / CLOSE) ^ 1.6 end
			for _, b in beams do
				b.B.Width0, b.B.Width1 = b.W * env, b.W * env * 0.92
			end
			if rod then
				local rw = width * 0.32 * env
				rod.Size = Vector3.new(len, math.max(rw, 0.05), math.max(rw, 0.05))
				rod.CFrame = look * CFrame.new(0, 0, -len / 2) * CFrame.Angles(0, math.rad(90), 0)
				rod.Transparency = env < 0.05 and 1 or 0.15
			end
			if reach >= 1 then
				for _, le in laneEm do
					if t >= le.Next and t < seconds - CLOSE then
						le.E:Emit(le.N)
						le.Next = le.Every and (t + le.Every) or math.huge
					end
				end
				if not hitDone then
					hitDone = true
					if L < RANGE - 1 then -- the beam hits a wall
						T.play(T.get("EnergyWave", "Hit"), CFrame.lookAt(to, from), { scale = k * 1.3 })
						kit.sfx("HammerSlam", to, { vol = 0.55, pitch = 1.35 })
						kit.sfx("Debris", to, { vol = 1.0, pitch = 1.1 })
					end
				end
			end
		end)
		kit.sfx("BeamBlast", from, { vol = 1.2 })
		kit.sfx("BeamRumble", from, { vol = 0.9, pitch = 0.9, maxLen = seconds })
		if shooter and kit.isLocal(shooter) then
			kit.screenFlash(CORE, 0.35, 0.18)
			kit.shake(0.6)
		else
			kit.shake(0.35, from)
		end
	end

	local function CardCast(kart, cardId)
		if cardId ~= "EnergyWave" then
			if prevCast then return prevCast(kart, cardId) end
			return
		end
		local c = kit.chassisOf(kart)
		if not c then return end
		local s = kit.kartScale(kart)
		kit.popWord(c.Position + Vector3.new(0, 6.5 * s, 0), "ENERGY WAVE!", COL, 3)
		kit.sfx("Whoosh", c, { vol = 0.6, pitch = 1.3 })
	end

	local function CardHit(cardId, pos, victimKart)
		if cardId ~= "EnergyWave" then
			if prevHit then return prevHit(cardId, pos, victimKart) end
			return
		end
		local vc = kit.chassisOf(victimKart)
		if typeof(pos) ~= "Vector3" then
			if not vc then return end
			pos = vc.Position
		end
		local dir = (lastBeam and os.clock() - lastBeam.T < 2) and lastBeam.Dir or Vector3.zAxis
		T.play(T.get("EnergyWave", "Hit"), CFrame.lookAt(pos, pos - dir), { scale = victimKart and kit.kartScale(victimKart) or 1 })
		kit.sfx("BeamBlast", pos, { vol = 0.5, pitch = 1.6, maxLen = 0.6 })
		kit.sfx("DartHit", pos, { vol = 0.9, pitch = 0.8 })
	end

	return {
		EnergyWaveCharge = EnergyWaveCharge,
		EnergyWaveBeam = EnergyWaveBeam,
		CardCast = CardCast,
		CardHit = CardHit,
	}
end
