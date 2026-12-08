--!nonstrict
-- FxCards.BowlingBall — VFX v5 (owner: vfx). Replaces Fx.BowlingRoll / Fx.BowlingStrike.
-- Look and timing live in READY TEMPLATES: ReplicatedStorage.Assets.Vfx.V5.BowlingBall.{Roll, RollHalo, Bounce, Strike}
-- (built from the Euphoric VFX Pack + AstricFox meshes by tools/vfx5_build.luau; each emitter/mesh has a "Src"
-- attribute naming its pack source; timing = EmitCount/EmitDelay/Duration attributes, see Shared.FxTemplate).
-- This code only clones, positions, emits and cleans up. Extra logic here: following the ball, pins, word, sound, camera.
-- Budget: roll ≈ 36 live particles per ball, strike ≈ 56 + 2 meshes; lights: ball 1 + strike flash 1.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Debris = game:GetService("Debris")
local T = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("FxTemplate"))

return function(kit)
	local rgb = kit.rgb
	local LIL = rgb(204, 173, 255)
	local GOLD = rgb(255, 210, 70)
	local UP = Vector3.new(0, 1, 0)

	local function BowlingRoll(ball: Instance?)
		if typeof(ball) ~= "Instance" or not ball.Parent then return end -- StreamingEnabled: may arrive nil
		local ground, haloH, gb, gc
		local f = kit.follow(ball, "BowlingBall", {
			spin = 2,
			onBounce = function(pos, normal)
				-- coder-combat fires Fx.WallHit too; we add the card slash + sparks along the new direction
				T.play(T.get("BowlingBall", "Bounce"), CFrame.lookAt(pos, pos + normal))
				kit.shake(0.25, pos)
			end,
			onStep = function(fl, _dt, vel)
				if not ground then return end
				local p = fl.Model.PrimaryPart.Position
				local floor = Vector3.new(p.X, p.Y - 1.9, p.Z)
				local flat = Vector3.new(vel.X, 0, vel.Z)
				local back = flat.Magnitude > 1 and -flat.Unit or Vector3.zAxis
				-- emitters point backwards-up from the contact point, so the wake trails behind the ball
				ground.WorldCFrame = CFrame.lookAt(floor, floor + back) * CFrame.Angles(math.rad(-60), 0, 0)
				gb.WorldPosition = floor + UP * 0.35
				gc.WorldPosition = floor + UP * 3.4
			end,
			onEnd = function(fl)
				if fl.Data.Roll then fl.Data.Roll.Stop(0.4) end
				if haloH then haloH.Stop() end
				for _, x in { gb, gc } do if x then Debris:AddItem(x, 0.8) end end
			end,
		})
		if not f then return end
		local root = f.Model.PrimaryPart
		local p0 = root.Position - UP * 1.9
		local tpl = T.get("BowlingBall", "Roll")
		local h = T.play(tpl, CFrame.new(p0))
		if not h then return end
		f.Data.Roll = h
		ground = h.Parts.Ground
		gb = kit.terrainAttachment(CFrame.new(p0 + UP * 0.35), "FxBowlTrailA")
		gc = kit.terrainAttachment(CFrame.new(p0 + UP * 3.4), "FxBowlTrailB")
		local trT = tpl:FindFirstChild("Trail")
		if trT and ground then
			local tr = trT:Clone()
			tr.Attachment0, tr.Attachment1 = gb, gc
			tr.Enabled = true
			tr.Parent = ground
		end
		haloH = T.play(T.get("BowlingBall", "RollHalo"), root.CFrame, { parent = root })
		kit.sfx("BowlingRoll", root, { looped = true, vol = 1, pitch = 0.55, noJitter = true })
	end

	-- STRIKE: the 3rd kart hit by one ball. pos = chassis of that kart.
	local function flyPins(pos: Vector3, n: number, force: number)
		local t = kit.CardModels and kit.CardModels:FindFirstChild("Pin")
		if not t then return end
		for i = 1, n do
			local m = t:Clone()
			local root = m.PrimaryPart
			if not root then m:Destroy() return end
			root.Anchored = false
			root.CanCollide = true
			root.CanQuery, root.CanTouch = false, false
			root.CustomPhysicalProperties = PhysicalProperties.new(0.05, 0.4, 0.5)
			local ang = (i / n) * math.pi * 2 + math.random() * 0.6
			local out = Vector3.new(math.cos(ang), 0, math.sin(ang))
			m:PivotTo(CFrame.new(pos + out * 1.5 + UP * 1.5) * CFrame.Angles(math.random() * 6, math.random() * 6, 0))
			m.Parent = kit.runtimeFolder()
			root.AssemblyLinearVelocity = out * force * (0.6 + math.random() * 0.5) + UP * force * (0.9 + math.random() * 0.5)
			root.AssemblyAngularVelocity = Vector3.new(math.random() - 0.5, math.random() - 0.5, math.random() - 0.5) * 30
			task.delay(1.5, function()
				if m.Parent then kit.fadeModel(m, 0.4) end
			end)
			Debris:AddItem(m, 2.1)
		end
	end

	local function BowlingStrike(pos: Vector3?)
		if typeof(pos) ~= "Vector3" then return end
		T.play(T.get("BowlingBall", "Strike"), CFrame.new(pos), { floor = kit.floorAt(pos) })
		flyPins(pos, 7, 30)
		kit.popWord(pos + UP * 7, "STRIKE!", GOLD, 5.5)
		kit.sfx("BowlingStrike", pos, { vol = 1 })
		kit.sfx("CrowdCheer", nil, { vol = 1, maxLen = 2.5 })
		kit.shake(0.6, pos)
		local lc = kit.chassisOf(kit.localKart())
		if lc and (lc.Position - pos).Magnitude < 35 then kit.screenFlash(LIL, 0.22, 0.25) end
	end

	return {
		BowlingRoll = BowlingRoll,
		BowlingStrike = BowlingStrike,
	}
end
