--!nonstrict
-- FxCards.HomingRockets "Rocket Salvo" — VFX batch 3 (owner: vfx, 04.11). Replaces the Fx.luau placeholders.
--   RocketLaunch(kart, rockets: {BasePart})  once per salvo: launch puff per rocket + a trail that RIDES each rocket
--   RocketExplode(pos)                        per rocket: small cel-fire blast (radius 4)
-- Body = server part from Assets.Cards.HomingRockets (vfx model in the KartRoster style, forward -Z).
-- Templates (edit by hand in Studio): ReplicatedStorage.Assets.Vfx.V5.HomingRockets.{Launch, Trail, Explode}
--   Launch  — flash, ring, cel fire + smoke puff + sparks out of the nozzle (backwards), light 0.12 s
--   Trail   — attachments (Offset = rocket local, back = +Z) set onto the rocket every frame: cel flame + hot core
--             (LockedToPart), stylised white smoke + embers in world space, Trail TA->TB, light. When the rocket is
--             gone the emitters stop and the smoke fades where it is.
--   Explode — clone of the Fire Mine blast (cel fire after the restyle) x0.6
-- Budget: trail ≈ 35 particles per rocket alive, blast ≈ 30 → a full salvo ≈ 400 at the peak (6 rockets).
local RunService = game:GetService("RunService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local T = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("FxTemplate"))
local okCC, CardConfig = pcall(require, ReplicatedStorage.Shared:WaitForChild("CardConfig"))
local CFG = okCC and CardConfig.Cards and CardConfig.Cards.HomingRockets or {}
local LIFE = (CFG.Life or 2.5) + 0.5

return function(kit)
	-- Edit preview: Heartbeat (RenderStepped only ticks while the viewport renders); game: RenderStepped
	local step = RunService:IsRunning() and RunService.RenderStepped or RunService.Heartbeat

	-- trail on one rocket: Terrain attachments moved to rocket.CFrame * Offset every frame
	local function ride(rocket: BasePart)
		local tpl = T.get("HomingRockets", "Trail")
		local h = T.play(tpl, rocket.CFrame, { duration = LIFE })
		if not h then return end
		local offs = {}
		for _, a in h.Parts do
			if a:IsA("Attachment") then
				offs[a] = a:GetAttribute("Offset") or Vector3.zero
			end
		end
		local trail = tpl:FindFirstChild("Trail")
		if trail and h.Parts.TA and h.Parts.TB then
			local t = trail:Clone()
			t.Attachment0, t.Attachment1 = h.Parts.TA, h.Parts.TB
			t.Parent = h.Parts.TA
		end
		local conn
		local function finish()
			conn:Disconnect()
			local n = h.Parts.Nozzle
			if n then
				for _, e in n:GetChildren() do
					if e:IsA("ParticleEmitter") and e.LockedToPart then e:Clear() end -- flame + core die with the rocket
					if e:IsA("PointLight") then e.Enabled = false end
				end
			end
			h.Stop()
		end
		conn = step:Connect(function()
			if not rocket.Parent then
				finish()
				return
			end
			local cf = rocket.CFrame
			for a, o in offs do
				if a.Parent then a.WorldCFrame = cf * CFrame.new(o) end
			end
		end)
		task.delay(LIFE + 1, function() if conn.Connected then finish() end end)
	end

	local function RocketLaunch(kart: Model?, rockets: { BasePart }?)
		local c = kit.chassisOf(kart)
		local any = c and c.Position
		if type(rockets) == "table" then
			for i, r in rockets do
				if typeof(r) == "Instance" and r:IsA("BasePart") then
					any = any or r.Position
					task.delay((i - 1) * 0.012, function() -- tiny stagger: the puffs never stack into one blob
						if not r.Parent then return end
						T.play(T.get("HomingRockets", "Launch"), r.CFrame)
						ride(r)
					end)
				end
			end
		end
		if any then
			kit.sfx("Whoosh", any, { vol = 0.8, pitch = 1.25 })
			kit.sfx("Explosion", any, { vol = 0.25, pitch = 2.2, maxLen = 0.25 })
		end
		if kit.isLocal(kart) then kit.shake(0.12) end
	end

	local lastBoom = 0
	local function RocketExplode(pos: Vector3?)
		if typeof(pos) ~= "Vector3" then return end
		T.play(T.get("HomingRockets", "Explode"), CFrame.new(pos), { floor = kit.floorAt(pos) })
		local now = os.clock()
		if now - lastBoom > 0.06 then -- six rockets often land together: one sound per ~frame group
			lastBoom = now
			kit.sfx("Explosion", pos, { vol = 0.45, pitch = 1.35, maxLen = 0.7 })
		end
		kit.shake(0.1, pos)
	end

	return { RocketLaunch = RocketLaunch, RocketExplode = RocketExplode }
end
