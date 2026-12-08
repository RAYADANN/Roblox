--!nonstrict
-- FxCards.Turret — VFX batch 3 (owner: vfx, 04.11). Replaces the Fx.luau placeholders.
--   TurretSpawn(turret: BasePart)  deploy: the real (server) turret is hidden locally for 0.35 s while a local copy pops
--                                  up out of the floor (Back ease), + ground ring / dust / deploy beam / sparks
--   TurretDestroyed(pos)           small cel-fire blast + blue electric arcs + metal bits; the turret's own parts fly
--                                  off as debris (copied from the live turret, or from the copy taken at spawn)
-- Shots are FxCards.MachineGun (MachineGunShot(nil, from, dir, speed): no kart = muzzle at `from`, no follow).
-- Body = server model from Assets.Cards.Turret (vfx, KartRoster style; Head + its children are turned by the server).
-- Templates (edit by hand in Studio): ReplicatedStorage.Assets.Vfx.V5.Turret.{Spawn, Destroyed}
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")
local Debris = game:GetService("Debris")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local T = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("FxTemplate"))

local POP = 0.35

return function(kit)
	local known = {} -- [root] = { snap = Model (copy at spawn), at = Vector3 }

	local function parts(root: Instance): { BasePart }
		local out = {}
		if root:IsA("BasePart") then table.insert(out, root) end
		for _, d in root:GetDescendants() do
			if d:IsA("BasePart") then table.insert(out, d) end
		end
		return out
	end

	-- a clean anchored, non-colliding copy of the turret as a Model (for the pop-up and for debris)
	local function copyOf(root: BasePart): Model
		local m = Instance.new("Model")
		m.Name = "TurretFx"
		local c = root:Clone()
		for _, d in c:GetDescendants() do
			if d:IsA("WeldConstraint") or d:IsA("Weld") or d:IsA("BaseScript") or d:IsA("ParticleEmitter") or d:IsA("Sound") then d:Destroy() end
		end
		for _, p in parts(c) do
			p.Anchored = true
			p.CanCollide, p.CanQuery, p.CanTouch = false, false, false
			p.LocalTransparencyModifier = 0
		end
		c.Parent = m
		m.PrimaryPart = c
		return m
	end

	local function setHidden(root: BasePart, on: boolean)
		for _, p in parts(root) do p.LocalTransparencyModifier = on and 1 or 0 end
	end

	local function TurretSpawn(turret: BasePart?)
		if typeof(turret) ~= "Instance" or not turret:IsA("BasePart") then return end
		local at = turret.Position
		local g = kit.floorAt(at + Vector3.new(0, 1, 0))
		T.play(T.get("Turret", "Spawn"), CFrame.new(g) * turret.CFrame.Rotation, { floor = g })
		kit.sfx("Land", g, { vol = 0.8, pitch = 1.3 })
		kit.sfx("Debris", g, { vol = 0.35, pitch = 1.6 })
		local snap = copyOf(turret)
		known[turret] = { snap = snap, at = at }
		turret.Destroying:Connect(function()
			task.delay(1, function() known[turret] = nil end)
		end)
		-- pop-up: hide the real one, grow a local copy from the floor (Back ease), then show the real one again
		local pop = copyOf(turret)
		pop.Parent = kit.runtimeFolder()
		setHidden(turret, true)
		local base = turret.CFrame
		local t0 = os.clock()
		local conn
		conn = (RunService:IsRunning() and RunService.RenderStepped or RunService.Heartbeat):Connect(function()
			local a = math.clamp((os.clock() - t0) / POP, 0, 1)
			local s = TweenService:GetValue(a, Enum.EasingStyle.Back, Enum.EasingDirection.Out)
			s = math.max(s, 0.05)
			if pop.Parent then
				pop:ScaleTo(s)
				pop:PivotTo(base * CFrame.Angles(0, (1 - s) * math.pi * 0.6, 0))
			end
			if a >= 1 or not turret.Parent then
				conn:Disconnect()
				pop:Destroy()
				if turret.Parent then setHidden(turret, false) end
			end
		end)
	end

	-- debris: the biggest parts fly out on a hand-made arc (anchored: never shoves karts, same in Edit and game)
	local function debris(src: Instance, center: Vector3)
		local list = parts(src)
		table.sort(list, function(a, b) return a.Size.Magnitude > b.Size.Magnitude end)
		local floorY = kit.floorAt(center + Vector3.new(0, 1, 0)).Y
		local folder = kit.runtimeFolder()
		local fly = {}
		for i = 1, math.min(#list, 9) do
			local p = list[i]
			if p.Transparency < 1 then
				local d = p:Clone()
				for _, ch in d:GetChildren() do ch:Destroy() end
				d.Anchored = true
				d.CanCollide, d.CanQuery, d.CanTouch = false, false, false
				d.LocalTransparencyModifier = 0
				d.Color = d.Color:Lerp(Color3.fromRGB(30, 26, 24), 0.4)
				d.CFrame = p.CFrame
				d.Parent = folder
				local out = (p.Position - center) * Vector3.new(1, 0, 1)
				out = out.Magnitude > 0.1 and out.Unit or Vector3.new(math.random() - 0.5, 0, math.random() - 0.5).Unit
				table.insert(fly, {
					P = d,
					V = out * (8 + math.random() * 12) + Vector3.new(0, 20 + math.random() * 16, 0),
					W = Vector3.new(math.random() - 0.5, math.random() - 0.5, math.random() - 0.5) * 16,
					H = d.Size.Y * 0.5,
				})
				task.delay(1.1, function()
					if d.Parent then TweenService:Create(d, TweenInfo.new(0.5), { Transparency = 1 }):Play() end
				end)
				Debris:AddItem(d, 1.7)
			end
		end
		if #fly == 0 then return end
		local conn
		conn = RunService.Heartbeat:Connect(function(dt)
			local alive = false
			for _, f in fly do
				local d = f.P
				if d.Parent then
					alive = true
					f.V += Vector3.new(0, -80 * dt, 0)
					local pos = d.Position + f.V * dt
					if pos.Y < floorY + f.H then
						pos = Vector3.new(pos.X, floorY + f.H, pos.Z)
						f.V = Vector3.new(f.V.X * 0.5, math.abs(f.V.Y) * 0.3, f.V.Z * 0.5)
						f.W *= 0.5
					end
					d.CFrame = CFrame.new(pos) * CFrame.Angles(f.W.X * dt, f.W.Y * dt, f.W.Z * dt) * d.CFrame.Rotation
				end
			end
			if not alive then conn:Disconnect() end
		end)
	end

	local function TurretDestroyed(pos: Vector3?)
		if typeof(pos) ~= "Vector3" then return end
		local best, bd = nil, 4
		for root, rec in known do
			local d = (rec.at - pos).Magnitude
			if d < bd then best, bd = root, d end
		end
		local g = kit.floorAt(pos + Vector3.new(0, 1, 0))
		T.play(T.get("Turret", "Destroyed"), CFrame.new(g), { floor = g })
		if best then
			local rec = known[best]
			known[best] = nil
			if best.Parent then
				debris(best, g)
				setHidden(best, true) -- the server removes it right after
			else
				debris(rec.snap, g)
			end
			rec.snap:Destroy()
		end
		kit.sfx("Explosion", g, { vol = 0.6, pitch = 1.25, maxLen = 0.8 })
		kit.sfx("KartBreak", g, { vol = 0.5, pitch = 1.4 })
		kit.shake(0.18, g)
	end

	return { TurretSpawn = TurretSpawn, TurretDestroyed = TurretDestroyed }
end
