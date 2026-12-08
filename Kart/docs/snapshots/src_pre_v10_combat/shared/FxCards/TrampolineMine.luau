--!nonstrict
-- FxCards.TrampolineMine ("Fire Mine") — VFX batch 1 (owner: vfx, 04.11). Replaces Fx.TrampolineMine and the CardHit
-- look for "TrampolineMine"; adds BurnAura.
--   TrampolineMine(mine)            — local copy of Assets.Cards.TrampolineMine (fire mine model, pops in), blinking red
--                                     core, + template Idle: pulsing danger ring on the floor, fuse flame, embers, glow
--   CardHit("TrampolineMine", pos)  — template Explode: white-orange core, fireball flipbooks, flame tongues, ring,
--                                     ground burst mesh, sparks, cartoon smoke, scorch. One per spot (the server sends
--                                     one CardHit per victim of the same blast).
--   BurnAura(kart, seconds)         — template Burn on the kart: cartoon flames, embers, smoke. Played automatically
--                                     from the kart attribute Burning (server time the burn ends; 0 = off).
-- Templates: ReplicatedStorage.Assets.Vfx.V5.TrampolineMine.{Idle, Explode, Burn}. Code only plays them.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local T = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("FxTemplate"))

return function(kit)
	local baseHit = kit.impl.CardHit

	local function kill(h)
		if not h then return end
		if h.FollowConn then h.FollowConn:Disconnect() end
		for _, p in h.Parts do p:Destroy() end
	end

	local function TrampolineMine(mine: Instance?)
		if typeof(mine) ~= "Instance" then return end
		local f = kit.follow(mine, "TrampolineMine", {
			onStep = function(f, _dt)
				local t = f.Age
				local blink = f.Data.Blink
				if blink then blink.Transparency = (math.sin(t * 9) > 0) and 0 or 0.55 end
				if f.Data.Scale ~= false then
					if t < 0.35 then
						local k = t / 0.35
						local s = 1 + math.sin(k * math.pi * 2.2) * (1 - k) * 0.35
						f.Model:ScaleTo(math.max(s * math.min(k * 3, 1), 0.05))
					else
						f.Model:ScaleTo(1)
						f.Data.Scale = false
					end
				end
			end,
		})
		local root = kit.partOf(mine)
		if not root then return end
		if f then
			f.Data.Blink = f.Model:FindFirstChild("Blink", true)
			f.Model:ScaleTo(0.05)
		end
		local g = kit.floorAt(root.Position)
		local h = T.play(T.get("TrampolineMine", "Idle"), CFrame.new(g), { floor = g, duration = 30 })
		local conn
		conn = mine.AncestryChanged:Connect(function(_, parent)
			if parent then return end
			conn:Disconnect()
			if h then h.Stop() end
		end)
		kit.sfx("Land", root, { vol = 0.8, pitch = 1.3 })
		kit.sfx("RocketBeep", root, { vol = 0.4, pitch = 1.4, maxLen = 0.4 })
	end

	local lastBoom: { { any } } = {}
	local function explode(pos: Vector3)
		local now = os.clock()
		for i = #lastBoom, 1, -1 do
			local b = lastBoom[i]
			if now - b[2] > 0.4 then table.remove(lastBoom, i)
			elseif (b[1] - pos).Magnitude < 4 then return end -- same blast, another victim
		end
		table.insert(lastBoom, { pos, now })
		local g = kit.floorAt(pos)
		T.play(T.get("TrampolineMine", "Explode"), CFrame.new(g + Vector3.new(0, 1, 0)), { floor = g })
		kit.sfx("Explosion", g, { vol = 1, pitch = 1.05 })
		kit.sfx("Debris", g, { vol = 0.6, pitch = 1.1 })
		local lc = kit.chassisOf(kit.localKart())
		if lc then
			local d = (lc.Position - g).Magnitude
			if d < 30 then kit.shake(0.55 * (1 - d / 30) + 0.1, g) end
		end
	end

	local function CardHit(cardId: string, pos: Vector3?, victimKart: Model?)
		if cardId ~= "TrampolineMine" then return baseHit(cardId, pos, victimKart) end
		if typeof(pos) ~= "Vector3" then
			local c = kit.chassisOf(victimKart)
			if not c then return end
			pos = c.Position
		end
		explode(pos)
	end

	local auras: { [Model]: any } = {}
	local function BurnAura(kart: Model?, seconds: number?)
		if typeof(kart) ~= "Instance" then return end
		local old = auras[kart]
		if old then
			auras[kart] = nil
			old.Stop()
		end
		local S = tonumber(seconds) or 3
		if S <= 0.05 then return end
		local c = kit.chassisOf(kart)
		if not c then return end
		local look = Vector3.new(c.CFrame.LookVector.X, 0, c.CFrame.LookVector.Z)
		if look.Magnitude < 1e-3 then look = Vector3.zAxis end
		local p0 = c.Position
		local h = T.play(T.get("TrampolineMine", "Burn"), CFrame.lookAt(p0, p0 + look.Unit), {
			scale = kit.kartScale(kart), duration = S,
			follow = function(): Vector3?
				local cc = kart.Parent and kit.chassisOf(kart)
				return cc and (cc.Position - p0) or nil
			end,
		})
		if h then auras[kart] = h end
		kit.sfx("BeamRumble", c, { vol = 0.35, pitch = 1.6, maxLen = math.min(S, 3) })
	end

	if not kit.IS_SERVER then
		task.spawn(function()
			local karts = workspace:WaitForChild("Karts", 30)
			if not karts then return end
			local function watch(k: Instance)
				if not k:IsA("Model") then return end
				local function upd()
					local u = tonumber(k:GetAttribute("Burning")) or 0
					local left = u - workspace:GetServerTimeNow()
					if left > 0.1 then BurnAura(k, left) elseif auras[k] then BurnAura(k, 0) end
				end
				k:GetAttributeChangedSignal("Burning"):Connect(function() pcall(upd) end)
				pcall(upd)
			end
			for _, k in karts:GetChildren() do watch(k) end
			karts.ChildAdded:Connect(watch)
			karts.ChildRemoved:Connect(function(k) local h = auras[k]; if h then auras[k] = nil; kill(h) end end)
		end)
	end

	return { TrampolineMine = TrampolineMine, CardHit = CardHit, BurnAura = BurnAura }
end
