--!nonstrict
-- FxCards.KartExplode — VFX batch 2 (owner: vfx, 04.11). Replaces Fx.KartExplode (kart knocked out; Health.luau fires it).
-- Look and timing live in the READY TEMPLATE ReplicatedStorage.Assets.Vfx.V5.KartExplode.Explode
-- (Euphoric VFX Pack + Toolbox fire flipbook + AstricFox Burst Shockwave; "Src" attribute = source). Code only plays it,
-- throws the kart's own parts as wreckage and hides the real kart until it respawns (kit.hideKart, Respawn restores).
--   0.00  white flash + anime star, light 45 studs
--   0.00  fireball (6) + realistic blast + flame tongues (10) + fire (6), 40 sparks, 12 scrap chunks
--   0.00  ground: anime ring 7→28, glowing crack, burst shockwave mesh 4→30, dust ring along the floor
--   0.10  dark smoke plume rising (2 s) — reads from across the arena
--   0.15  the wreck spot burns 2.2 s (flames, embers), smoke 2.6 s; scorch stays 3.2 s
-- Budget ≈ 110 particles at the peak, 1 light, 1 mesh, ≤ 10 wreck parts (near-weightless, never shove live karts).
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")
local Debris = game:GetService("Debris")
local RunService = game:GetService("RunService")
local T = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("FxTemplate"))

return function(kit)
	local rgb = kit.rgb

	local function wreckage(kart: Model, center: Vector3)
		local visual = kart:FindFirstChild("Visual")
		if not visual then return end
		local parts, named = {}, {}
		for _, d in visual:GetDescendants() do
			if d:IsA("BasePart") and d.Transparency < 1 then
				table.insert(parts, d)
				if d.Name:sub(1, 7) == "Debris_" then table.insert(named, d) end
			end
		end
		local pick = named
		if #pick < 4 then
			table.sort(parts, function(x, y) return x.Size.X * x.Size.Y * x.Size.Z > y.Size.X * y.Size.Y * y.Size.Z end)
			pick = { table.unpack(parts, 1, math.min(8, #parts)) }
		end
		local folder = kit.runtimeFolder()
		local sim = not RunService:IsRunning() -- Edit preview: no physics, fly the pieces by hand
		local flying = {}
		for i = 1, math.min(#pick, 10) do
			local src = pick[i]
			local d = src:Clone()
			for _, ch in d:GetChildren() do
				if not (ch:IsA("Decal") or ch:IsA("Texture") or ch:IsA("SpecialMesh") or ch:IsA("SurfaceAppearance")) then ch:Destroy() end
			end
			d.Anchored = false
			d.CanCollide, d.CanQuery, d.CanTouch = true, false, false
			d.CollisionGroup = "Default"
			d.CustomPhysicalProperties = PhysicalProperties.new(0.02, 0.4, 0.5)
			d.CFrame = src.CFrame
			d.LocalTransparencyModifier = 0
			d.Parent = folder
			-- charred: darken the colour a bit so the wreck reads as burnt
			d.Color = d.Color:Lerp(rgb(30, 26, 24), 0.45)
			local out = (src.Position - center) * Vector3.new(1, 0, 1)
			out = out.Magnitude > 0.1 and out.Unit or Vector3.new(math.random() - 0.5, 0, math.random() - 0.5).Unit
			local v = out * (22 + math.random() * 24) + Vector3.new(0, 36 + math.random() * 24, 0)
			local w = Vector3.new(math.random() - 0.5, math.random() - 0.5, math.random() - 0.5) * 26
			if sim then
				d.Anchored = true
				table.insert(flying, { P = d, V = v, W = w, Y = center.Y - 1.6 })
			else
				d.AssemblyLinearVelocity = v
				d.AssemblyAngularVelocity = w
			end
			task.delay(2.4, function()
				if d.Parent then TweenService:Create(d, TweenInfo.new(0.6), { Transparency = 1 }):Play() end
			end)
			Debris:AddItem(d, 3.1)
		end
		if sim and #flying > 0 then
			local conn
			conn = RunService.Heartbeat:Connect(function(dt)
				local fz = workspace:GetAttribute("FxPreviewFreeze")
				if type(fz) == "number" then return end
				local any = false
				for _, f in flying do
					if f.P.Parent then
						any = true
						if f.V.Magnitude > 0.5 then
							f.V += Vector3.new(0, -workspace.Gravity * dt, 0)
							local p = f.P.Position + f.V * dt
							if p.Y < f.Y then
								p = Vector3.new(p.X, f.Y, p.Z)
								f.V = Vector3.new(f.V.X * 0.4, -f.V.Y * 0.25, f.V.Z * 0.4)
								f.W *= 0.4
							end
							f.P.CFrame = CFrame.new(p) * f.P.CFrame.Rotation * CFrame.Angles(f.W.X * dt, f.W.Y * dt, f.W.Z * dt)
						end
					end
				end
				if not any then conn:Disconnect() end
			end)
		end
	end

	local function KartExplode(kart: Model?)
		local c = kit.chassisOf(kart)
		if not c then return end
		local s = kit.kartScale(kart)
		local center = c.Position
		local g = kit.groundY and Vector3.new(center.X, kit.groundY(c), center.Z) or kit.floorAt(center)
		T.play(T.get("KartExplode", "Explode"), CFrame.new(Vector3.new(center.X, g.Y, center.Z)), { floor = g, scale = s })
		wreckage(kart, center)
		if kit.hideKart then kit.hideKart(kart) end
		kit.sfx("Explosion", center, { vol = 1.2, pitch = 0.85 })
		kit.sfx("KartBreak", center)
		task.delay(0.06, function() kit.sfx("Debris", center, { vol = 1, pitch = 0.9 }) end)
		local lc = kit.chassisOf(kit.localKart())
		if lc then
			local d = (lc.Position - center).Magnitude
			if d < 45 then kit.shake(0.9 * (1 - d / 45) + 0.15, center) end
			if lc == c then kit.screenFlash(rgb(255, 170, 90), 0.45, 0.35) end
		end
	end

	return { KartExplode = KartExplode }
end
