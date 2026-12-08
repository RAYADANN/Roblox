--!nonstrict
-- FxCards.SkyHammer — VFX v5 (owner: vfx). Replaces Fx.SkyHammerWarn / Fx.SkyHammerSlam. No flattening (Daniil 03.11):
-- the victim gets the generic Fx.CardHit (impact + dizzy stars) and Fx.Damage from combat.
-- Look and timing live in READY TEMPLATES: ReplicatedStorage.Assets.Vfx.V5.SkyHammer.{Warn, Slam}
-- (built from the Euphoric VFX Pack + AstricFox meshes by tools/vfx5_build.luau; "Src" attribute = pack source;
-- sizes marked ScaleWithRadius are per 1 stud of diameter). This code only clones, positions, emits and cleans up.
-- Warn: red spinning portal rim at the exact radius + red fill, gold ring closing in = countdown, red ForceField
--       light shaft from the sky, gold energy gathering above, red light fading in.
-- Slam: white core, gold lightning bolt + AstricFox twist pillar, ground flash ring, burst shockwave, glowing cracks
--       → dark cracks (1.8 s), rubble, embers, sparks, wind rings, dust.
-- Hammer (vfx batch 1, Daniil 04.11 "a REAL hammer"): model V5.SkyHammer.Hammer (parts in the KartRoster style,
-- timing in its attributes: StartHeight, DropTime, Tilt, Hold, OutTime, FadeIn, HeadPerRadius). It hangs high above the
-- shadow while it tracks (same `follow` as the zone), swings down in the last DropTime and is planted by the Slam,
-- then rises and fades so the slam VFX stays readable. Budget: warn ≈ 16 particles, slam ≈ 90 + 2 meshes; lights 1 + 1.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local T = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("FxTemplate"))

return function(kit)
	local WHITE = kit.WHITE
	-- homing (coder-combat 04.11): the warn zone follows `target` for `track` s, then sticks to the server's lock spot
	local locks: { [Instance]: { any } } = {} -- target -> pending lock spots (several hammers on one target)

	-- the hammer model ------------------------------------------------------------------------------------------
	local hammers = {}
	local function spawnHammer(g: Vector3, r: number, S: number, follow: (() -> Vector3?)?)
		local tpl = T.get("SkyHammer", "Hammer")
		if not (tpl and tpl:IsA("Model")) then return nil end
		local A = function(n, d) local v = tpl:GetAttribute(n); return type(v) == "number" and v or d end
		local m = tpl:Clone()
		m:ScaleTo(math.max(r * A("HeadPerRadius", 0.85) / 6.45, 0.3))
		local parts = {}
		for _, d in m:GetDescendants() do
			if d:IsA("BasePart") and d ~= m.PrimaryPart then
				table.insert(parts, d)
				d.LocalTransparencyModifier = 1
			end
		end
		m.Parent = kit.runtimeFolder()
		local rec = { g = g, off = Vector3.zero, t0 = os.clock(), S = S, yaw = math.random() * math.pi * 2 }
		local H0, drop, tilt = A("StartHeight", 30), math.min(A("DropTime", 0.3), S), A("Tilt", 40)
		local hold, out, fin = A("Hold", 0.2), A("OutTime", 0.25), A("FadeIn", 0.15)
		local function alpha(a: number)
			for _, p in parts do p.LocalTransparencyModifier = a end
		end
		rec.conn = RunService.RenderStepped:Connect(function()
			local t = os.clock() - rec.t0
			if follow and not rec.slamAt then
				local o = follow()
				if typeof(o) == "Vector3" then rec.off = o end
			end
			local base = rec.slamAt or (g + rec.off)
			rec.base = base
			local h, tl, a = 0, 0, 0
			local tSlam = rec.slamT and (rec.slamT - rec.t0) or S
			local fz = workspace:GetAttribute("FxPreviewFreeze") -- screenshots: hold the pose N s after the slam
			if type(fz) == "number" and t > tSlam + fz then t = tSlam + fz end
			if t < tSlam - drop then -- hanging in the sky, tilted back, slow turn
				h = H0 + math.sin(t * 6) * 0.4
				tl = tilt
				a = 1 - math.clamp(t / math.max(fin, 0.01), 0, 1)
			elseif t < tSlam then -- the swing down: accelerates, tilt → 0 at impact
				local k = math.clamp((t - (tSlam - drop)) / drop, 0, 1)
				h = H0 * (1 - k * k)
				tl = tilt * (1 - k) ^ 1.6
			else -- planted, then out
				local k = math.clamp((t - tSlam - hold) / math.max(out, 0.01), 0, 1)
				h = -0.35 + 2.5 * k * k
				a = k
				if k >= 1 then
					rec.conn:Disconnect()
					m:Destroy()
					local i = table.find(hammers, rec)
					if i then table.remove(hammers, i) end
					return
				end
			end
			alpha(a)
			local yaw = rec.yaw + (t < tSlam and t * 0.8 or tSlam * 0.8)
			m:PivotTo(CFrame.new(base + Vector3.new(0, h, 0)) * CFrame.Angles(0, yaw, 0) * CFrame.Angles(0, 0, math.rad(tl)))
		end)
		table.insert(hammers, rec)
		task.delay(S + hold + out + 3, function() -- safety
			if m.Parent and not workspace:GetAttribute("FxPreviewFreeze") then rec.conn:Disconnect(); m:Destroy() end
		end)
		return rec
	end

	local function followFn(target: Model, g: Vector3, track: number)
		local t0 = os.clock()
		local lock: Vector3? = nil
		local box = { nil }
		locks[target] = locks[target] or {}
		table.insert(locks[target], box)
		task.delay(track + 2, function() -- lock never came (round ended / target left): forget the slot
			local list = locks[target]
			local i = list and table.find(list, box)
			if i then table.remove(list, i) end
			if list and #list == 0 then locks[target] = nil end
		end)
		return function(): Vector3?
			if box[1] then lock = box[1] end
			if lock then return lock - g end
			if os.clock() - t0 > track + 0.25 then return nil end -- no lock arrived: keep the last offset
			local c = kit.chassisOf(target)
			if not (c and c.Parent) then return nil end
			return kit.floorAt(c.Position) - g
		end
	end

	-- SkyHammerLock(target, pos): the shadow freezes here (server spot, the damage uses it)
	local function SkyHammerLock(target: Instance?, pos: Vector3?)
		if typeof(target) ~= "Instance" or typeof(pos) ~= "Vector3" then return end
		local list = locks[target]
		if not list then return end
		for i, box in list do
			if not box[1] then
				box[1] = kit.floorAt(pos)
				table.remove(list, i)
				break
			end
		end
		if #list == 0 then locks[target] = nil end
	end

	-- SkyHammerWarn(pos, radius, seconds, target?, track?) — target/track only for the homing hammer
	local function SkyHammerWarn(pos: Vector3?, radius: number?, seconds: number?, target: Instance?, track: number?)
		if typeof(pos) ~= "Vector3" then return end
		local r = math.clamp(tonumber(radius) or 9, 2, 40)
		local S = math.clamp(tonumber(seconds) or 0.5, 0.15, 3)
		local g = kit.floorAt(pos)
		local follow = nil
		if typeof(target) == "Instance" and target:IsA("Model") then
			follow = followFn(target, g, math.clamp(tonumber(track) or 0.6, 0, S))
		end
		T.play(T.get("SkyHammer", "Warn"), CFrame.new(pos), { floor = g, scale = r * 2, duration = S, follow = follow })
		spawnHammer(g, r, S, follow)
		kit.sfx("Charge", g, { vol = 0.7, pitch = 1.25 * math.clamp(0.5 / S, 0.6, 1.6), maxLen = S + 0.05 })
		task.delay(math.max(S - 0.22, 0), function() kit.sfx("Whoosh", g, { vol = 1.1, pitch = 0.55 }) end)
	end

	local function SkyHammerSlam(pos: Vector3?, radius: number?)
		if typeof(pos) ~= "Vector3" then return end
		local r = math.clamp(tonumber(radius) or 9, 2, 40)
		local g = kit.floorAt(pos)
		-- plant the hammer that fell here (nearest live one), or drop an instant one if the warn was missed
		local best, bd = nil, r * 2.5
		for _, h in hammers do
			if not h.slamAt and h.base then
				local d = (Vector3.new(h.base.X, 0, h.base.Z) - Vector3.new(g.X, 0, g.Z)).Magnitude
				if d < bd then best, bd = h, d end
			end
		end
		if best then
			best.slamAt, best.slamT = g, os.clock()
		else
			local h = spawnHammer(g, r, 0.01, nil)
			if h then h.slamAt, h.slamT = g, os.clock() end
		end
		T.play(T.get("SkyHammer", "Slam"), CFrame.new(pos), { floor = g, scale = r * 2 })
		kit.sfx("HammerSlam", g, { vol = 1.2, pitch = 0.92 })
		kit.sfx("Explosion", g, { vol = 0.55, pitch = 0.62 })
		kit.sfx("Thunder", g, { vol = 0.5, pitch = 1.5, maxLen = 1.4 })
		task.delay(0.08, function() kit.sfx("Debris", g, { vol = 1.1, pitch = 0.8 }) end)
		kit.shake(1, g)
		local lc = kit.chassisOf(kit.localKart())
		if lc then
			local d = (lc.Position - g).Magnitude
			if d < r * 4 then kit.screenFlash(WHITE, 0.5 - 0.35 * math.clamp(d / (r * 4), 0, 1), 0.22) end
		end
	end

	return {
		SkyHammerWarn = SkyHammerWarn,
		SkyHammerSlam = SkyHammerSlam,
		SkyHammerLock = SkyHammerLock,
	}
end
