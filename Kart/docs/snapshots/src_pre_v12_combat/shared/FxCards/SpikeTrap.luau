--!nonstrict
-- FxCards.SpikeTrap "Spike Trap" — VFX batch 7 (owner: vfx, 04.11). Common card, placed behind the kart.
--   SpikeSpawn(model)        model = the server trap object (Model or BasePart, hidden locally; the floor is found by a
--                            ray down, yaw = its LookVector). A square diamond-plate steel pad with a yellow-black hazard
--                            frame, 4 red corner LEDs and a 4x4 grid of steel pyramid spikes on shafts. The pad SLAMS onto
--                            the floor (dust ring, clank), then the spikes punch up out of their sockets in a wave from the
--                            centre (Trap.Stagger, overshoot) with small sparks. Idle: spike tips glint dimly (Neon tips
--                            flicker + glints), the LEDs pulse.
--   SpikeHit(model, pos)     pos = where the victim is (Vector3; nil = trap centre). The spikes FIRE UP to Trap.StrikeH in
--                            Trap.StrikeTime (white tips), hold, then drop back; white flash, star, upward fan of sparks,
--                            metal shards + chunks, dust ring, metallic crunch. If the server removes the trap after the hit
--                            the spikes retract and the pad sinks (also when it is removed without a hit).
-- Visual only (no slow / stun). coder-combat owns placing, triggering and damage.
-- Templates (edit by hand): ReplicatedStorage.Assets.Vfx.V5.SpikeTrap.{Trap, Idle, Spawn, Hit, End}
--   Trap attrs: Scale, DropTime, RiseTime, Stagger, StrikeH (extra studs on hit), StrikeTime, HoldTime, ReturnTime, SinkTime
--   Trap parts with attribute G = spike group index (moved together), Tip = flickering tip, Led = pulsing corner LED.
-- Budget: trap ≈ 120 local parts (BulkMoveTo only while animating) + ≈ 8 particles/s idle; hit ≈ 110 particles + 1 light.
local RunService = game:GetService("RunService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local T = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("FxTemplate"))
local STEP = RunService:IsRunning() and RunService.RenderStepped or RunService.Heartbeat

return function(kit)
	local function A(tpl, n, d) local v = tpl and tpl:GetAttribute(n); return type(v) == "number" and v or d end
	local traps = {}
	local conn = nil

	local function hide(inst: Instance)
		local list = inst:IsA("BasePart") and { inst } or {}
		for _, d in inst:GetDescendants() do
			if d:IsA("BasePart") then table.insert(list, d)
			elseif d:IsA("ParticleEmitter") or d:IsA("Trail") or d:IsA("Beam") then d.Enabled = false end
		end
		for _, p in list do p.LocalTransparencyModifier = 1 end
	end
	local function groundCF(inst: Instance): CFrame?
		local cf
		if inst:IsA("Model") then cf = inst:GetPivot() elseif inst:IsA("BasePart") then cf = inst.CFrame end
		if not cf then return nil end
		local f = kit.floorAt(cf.Position)
		local look = Vector3.new(cf.LookVector.X, 0, cf.LookVector.Z)
		look = look.Magnitude > 1e-3 and look.Unit or Vector3.zAxis
		return CFrame.lookAt(f, f + look)
	end
	local function easeBack(t: number): number
		local c1 = 1.7
		local x = t - 1
		return 1 + (c1 + 1) * x * x * x + c1 * x * x
	end

	-- pad offset py, spike offsets ys[g] (studs, along the trap's up)
	local function place(rec, py: number)
		local parts, cfs = {}, {}
		local base = rec.cf * CFrame.new(0, py, 0)
		for i, d in rec.parts do
			local off = rec.offs[i]
			local g = rec.grp[i]
			local y = g > 0 and (rec.ys[g] or 0) or 0
			table.insert(parts, d)
			table.insert(cfs, base * CFrame.new(0, y, 0) * (off.Rotation + off.Position * rec.scale))
		end
		workspace:BulkMoveTo(parts, cfs, Enum.BulkMoveMode.FireCFrameChanged)
	end

	local function finish(inst, rec)
		traps[inst] = nil
		rec.model:Destroy()
		rec.follower:Destroy()
	end

	local function step(dt)
		if workspace:GetAttribute("FxPause") then return end
		local now = os.clock()
		for inst, rec in traps do
			local t = now - rec.t0
			if not rec.ending and not inst.Parent then
				rec.ending = now
				for _, e in rec.emitters do e.Enabled = false end
				kit.sfx("WallHit", rec.cf.Position, { vol = 0.3, pitch = 1.4 })
			end
			local py = 0
			local hidden = -(rec.spikeH + 0.4 * rec.scale)
			if rec.ending then
				local e = now - rec.ending
				local u = math.clamp(e / rec.sink, 0, 1)
				for g, y0 in rec.ysFrom or {} do rec.ys[g] = y0 + (hidden - y0) * (u * u) end
				if not rec.ysFrom then
					rec.ysFrom = {}
					for g = 1, rec.nG do rec.ysFrom[g] = rec.ys[g] or 0 end
				end
				if u >= 1 then
					local v = math.clamp((e - rec.sink) / 0.25, 0, 1)
					py = -v * 0.5 * rec.scale
					if not rec.puffed then
						rec.puffed = true
						T.play(T.get("SpikeTrap", "End"), rec.cf, { floor = rec.cf.Position, scale = rec.scale })
					end
					for i, d in rec.parts do d.Transparency = rec.tr[i] + (1 - rec.tr[i]) * v end
					if v >= 1 then finish(inst, rec) end
				end
				place(rec, py)
			else
				-- drop of the pad
				if t < rec.drop then
					local u = t / rec.drop
					py = (1 - u * u) * 2.2 * rec.scale
					for g = 1, rec.nG do rec.ys[g] = hidden end
					place(rec, py)
				else
					if not rec.slammed then
						rec.slammed = true
						for i, d in rec.parts do if rec.grp[i] > 0 then d.LocalTransparencyModifier = 0 end end
						T.play(T.get("SpikeTrap", "Spawn"), rec.cf, { floor = rec.cf.Position, scale = rec.scale })
						kit.sfx("HammerSlam", rec.cf.Position, { vol = 0.35, pitch = 1.7, maxLen = 0.4 })
						kit.sfx("HookHit", rec.cf.Position, { vol = 0.4, pitch = 0.8 })
					end
					local moving = false
					local hitE = rec.hitT and (now - rec.hitT) or nil
					for g = 1, rec.nG do
						local y
						if hitE then
							local d = hitE - rec.hitDelay[g]
							if d < 0 then y = rec.ys[g] or 0
							elseif d < rec.strikeT then local u = d / rec.strikeT; y = rec.strikeH * (1 - (1 - u) * (1 - u))
							elseif d < rec.strikeT + rec.hold then y = rec.strikeH
							elseif d < rec.strikeT + rec.hold + rec.ret then
								local u = (d - rec.strikeT - rec.hold) / rec.ret
								y = rec.strikeH * (1 - u) * (1 - u)
							else y = 0 end
							moving = true
						else
							local d = t - rec.drop - rec.rise0[g]
							local u = math.clamp(d / rec.rise, 0, 1)
							y = hidden + (0 - hidden) * easeBack(u)
							if u < 1 then moving = true end
							if u > 0 and not rec.popSnd[g] then
								rec.popSnd[g] = true
								if g % 5 == 1 then kit.sfx("HookHit", rec.cf.Position, { vol = 0.18, pitch = 1.6 + math.random() * 0.3 }) end
							end
						end
						rec.ys[g] = y
					end
					if hitE and hitE > rec.strikeT + rec.hold + rec.ret + 0.1 then
						rec.hitT = nil
						for _, tip in rec.tips do tip.Color = rec.tipCol end
					end
					if moving or not rec.settled then
						place(rec, 0)
						if not moving then
							rec.settled = true
							for _, e in rec.emitters do e.Enabled = true end
						end
					end
					-- idle flicker of the tips + LED pulse
					for i, tip in rec.tips do
						local f = 0.5 + 0.5 * math.sin(t * (5 + (i % 4) * 1.7) + i * 1.3)
						tip.Transparency = rec.hitT and 0 or (0.75 - 0.6 * f * f * f)
					end
					local lp = 0.5 + 0.5 * math.sin(t * 4.2)
					for _, l in rec.leds do l.Transparency = 0.1 + 0.6 * (1 - lp) end
				end
			end
		end
		if next(traps) == nil and conn then conn:Disconnect(); conn = nil end
	end

	local function SpikeSpawn(model: Instance?)
		if typeof(model) ~= "Instance" or traps[model] then return end
		local tpl = T.get("SpikeTrap", "Trap")
		local cf = groundCF(model)
		if not (tpl and tpl:IsA("Model") and tpl.PrimaryPart and cf) then return end
		hide(model)
		local m = tpl:Clone()
		local root = m.PrimaryPart
		local sc = A(tpl, "Scale", 1)
		local rec = { cf = cf, t0 = os.clock(), model = m, parts = {}, offs = {}, grp = {}, tr = {}, ys = {}, tips = {}, leds = {},
			emitters = {}, rise0 = {}, popSnd = {}, hitDelay = {}, nG = 0, scale = sc,
			drop = math.max(A(tpl, "DropTime", 0.16), 0.02), rise = math.max(A(tpl, "RiseTime", 0.3), 0.02),
			stagger = A(tpl, "Stagger", 0.16), spikeH = A(tpl, "SpikeH", 1.6) * sc, strikeH = A(tpl, "StrikeH", 2.2) * sc,
			strikeT = math.max(A(tpl, "StrikeTime", 0.05), 0.01), hold = A(tpl, "HoldTime", 0.3), ret = math.max(A(tpl, "ReturnTime", 0.25), 0.02),
			sink = math.max(A(tpl, "SinkTime", 0.3), 0.02) }
		local centres = {}
		for _, d in m:GetDescendants() do
			if d:IsA("BasePart") then
				d.Anchored, d.CanCollide, d.CanQuery, d.CanTouch, d.CastShadow = true, false, false, false, false
				if d ~= root then
					d.Size *= sc
					local off = root.CFrame:ToObjectSpace(d.CFrame)
					local g = d:GetAttribute("G") or 0
					table.insert(rec.parts, d)
					table.insert(rec.offs, off)
					table.insert(rec.grp, g)
					table.insert(rec.tr, d.Transparency)
					if g > 0 then
						rec.nG = math.max(rec.nG, g)
						centres[g] = centres[g] or Vector3.new(off.Position.X, 0, off.Position.Z)
					end
					if d:GetAttribute("Tip") then table.insert(rec.tips, d) end
					if d:GetAttribute("Led") then table.insert(rec.leds, d) end
				end
			end
		end
		root:Destroy()
		rec.tipCol = rec.tips[1] and rec.tips[1].Color or Color3.new(1, 1, 1)
		local maxR = 0.01
		for _, c in centres do maxR = math.max(maxR, c.Magnitude) end
		for g = 1, rec.nG do
			local r = centres[g] and centres[g].Magnitude / maxR or 0
			rec.rise0[g] = r * rec.stagger + math.random() * 0.03
			rec.ys[g] = -(rec.spikeH + 0.4 * sc)
		end
		for i, d in rec.parts do if rec.grp[i] > 0 then d.LocalTransparencyModifier = 1 end end -- spikes hidden until the pad lands
		place(rec, 2.2 * sc)
		m.Parent = kit.runtimeFolder()
		local fol = Instance.new("Part")
		fol.Name = "FxSpikeFollower"
		fol.Size = Vector3.one * 0.2
		fol.Transparency = 1
		fol.Anchored, fol.CanCollide, fol.CanQuery, fol.CanTouch = true, false, false, false
		fol.CFrame = cf
		fol.Parent = kit.runtimeFolder()
		rec.follower = fol
		local idle = T.get("SpikeTrap", "Idle")
		if idle then
			for _, x in idle:GetChildren() do
				if x:IsA("BasePart") then -- emitter area (emits over the part surface)
					local p = x:Clone()
					p.Size = Vector3.new(p.Size.X * sc, p.Size.Y, p.Size.Z * sc)
					p.Anchored, p.CanCollide, p.CanQuery, p.CanTouch = true, false, false, false
					p.Transparency = 1
					local off = p:GetAttribute("Offset")
					p.CFrame = cf * CFrame.new((typeof(off) == "Vector3" and off or Vector3.zero) * sc)
					p.Parent = fol
					for _, e in p:GetChildren() do if e:IsA("ParticleEmitter") then e.Enabled = false; table.insert(rec.emitters, e) end end
				end
			end
		end
		traps[model] = rec
		if not conn then conn = STEP:Connect(step) end
		kit.sfx("Whoosh", cf.Position, { vol = 0.3, pitch = 1.7, maxLen = 0.25 })
	end

	local function SpikeHit(model: Instance?, pos: Vector3?)
		local rec = typeof(model) == "Instance" and traps[model] or nil
		local at = typeof(pos) == "Vector3" and pos or nil
		if rec and not rec.ending then
			rec.hitT = os.clock()
			rec.settled = true
			local c = rec.cf.Position
			local hp = at or c
			for g = 1, rec.nG do rec.hitDelay[g] = math.random() * 0.025 end
			for _, tip in rec.tips do tip.Color = Color3.new(1, 1, 1); tip.Transparency = 0 end
			at = at or (c + Vector3.new(0, 1.5, 0))
			-- the strike happens on the pad: keep the burst near the pad even if pos is the kart centre
			local flat = Vector3.new(hp.X - c.X, 0, hp.Z - c.Z)
			if flat.Magnitude > 3.5 * rec.scale then flat = flat.Unit * 3.5 * rec.scale end
			at = Vector3.new(c.X + flat.X, c.Y + 1.2 * rec.scale, c.Z + flat.Z)
		elseif not at then
			local cf = typeof(model) == "Instance" and groundCF(model)
			if not cf then return end
			at = cf.Position + Vector3.new(0, 1.2, 0)
		end
		local f = kit.floorAt(at)
		T.play(T.get("SpikeTrap", "Hit"), CFrame.new(at), { floor = f })
		kit.sfx("HookHit", at, { vol = 0.9, pitch = 0.75 })
		kit.sfx("KartBreak", at, { vol = 0.5, pitch = 1.5 })
		kit.sfx("Debris", at, { vol = 0.4, pitch = 1.6 })
		kit.shake(0.35, at)
	end

	return { SpikeSpawn = SpikeSpawn, SpikeHit = SpikeHit }
end
