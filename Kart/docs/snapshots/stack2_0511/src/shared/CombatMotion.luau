--!nonstrict
-- CombatMotion: card knock effects on a kart — Launch (trampoline, bowling flip), Pull (harpoon), Slow (hammer).
-- Applied by whoever simulates the chassis: the server for bots, the owning client for a player's kart
-- (server → remote "Knock" → ItemClient → CombatMotion.Apply). Velocity-only: works on top of KartController.
-- Interim until coder-kart ships KartService.Impulse/Slow (requested in docs/reports/coder-combat.md). Owner: coder-combat.
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local KartConfig = require(script.Parent:WaitForChild("KartConfig"))

local Motion = {}
-- Daniil 03.11 23:39: no launches, pulls or flattening ("shot, hit, kill"). Every kind is off; a kind must be
-- switched on here on purpose before any card can move a kart again.
Motion.Enabled = { Launch = false, Pull = false, Slow = false } :: { [string]: boolean }
local active: { [BasePart]: any } = {}

local function gravity(): number
	return workspace.Gravity + (KartConfig.AirGravityExtra or 0)
end

local function maxSpeed(chassis: BasePart): number
	local m = chassis.Parent
	local p = KartConfig.Profile(m and m:GetAttribute("Car"))
	return p.MaxSpeed
end

-- kind: "Launch" { Height, Side: Vector3? } | "Pull" { Target: Instance (kart/part), Time, Speed } | "Slow" { Time, Mul }
function Motion.Apply(chassis: BasePart?, kind: string, data: any)
	if not (chassis and chassis.Parent and type(data) == "table") or not Motion.Enabled[kind] then
		return
	end
	local st = active[chassis] or {}
	active[chassis] = st
	local now = os.clock()
	if kind == "Launch" then
		local h = math.clamp(tonumber(data.Height) or 0, 0, 60)
		local up = math.sqrt(2 * gravity() * h)
		local v = chassis.AssemblyLinearVelocity
		local side = typeof(data.Side) == "Vector3" and data.Side or Vector3.zero
		-- out of suspension reach first, or the springs eat the launch in the first frames
		chassis.CFrame += Vector3.new(0, 2.5, 0)
		chassis.AssemblyLinearVelocity = Vector3.new(v.X * 0.6 + side.X, up, v.Z * 0.6 + side.Z)
	elseif kind == "Pull" then
		st.Pull = { Target = data.Target, Until = now + math.clamp(tonumber(data.Time) or 0.6, 0, 2), Speed = tonumber(data.Speed) or 60 }
	elseif kind == "Slow" then
		st.SlowUntil = now + math.clamp(tonumber(data.Time) or 1, 0, 5)
		st.SlowMul = math.clamp(tonumber(data.Mul) or 0.5, 0.1, 1)
	end
end

local function targetPos(t: any): Vector3?
	if typeof(t) == "Vector3" then
		return t
	elseif typeof(t) == "Instance" then
		if t:IsA("BasePart") then
			return t.Position
		end
		local c = t:FindFirstChild("Chassis")
		return c and c.Position
	end
	return nil
end

RunService.Heartbeat:Connect(function()
	local now = os.clock()
	for chassis, st in active do
		if not chassis.Parent or chassis.Anchored then
			active[chassis] = nil
			continue
		end
		local v = chassis.AssemblyLinearVelocity
		local keep = false
		if st.Pull and now < st.Pull.Until then
			keep = true
			local tp = targetPos(st.Pull.Target)
			if tp then
				local d = Vector3.new(tp.X - chassis.Position.X, 0, tp.Z - chassis.Position.Z)
				if d.Magnitude > 7 then
					local pv = d.Unit * st.Pull.Speed
					v = Vector3.new(pv.X, v.Y, pv.Z)
				end
			end
		else
			st.Pull = nil
		end
		if st.SlowUntil and now < st.SlowUntil then
			keep = true
			local cap = maxSpeed(chassis) * st.SlowMul
			local flat = Vector3.new(v.X, 0, v.Z)
			if flat.Magnitude > cap then
				flat = flat.Unit * cap
				v = Vector3.new(flat.X, v.Y, flat.Z)
			end
		else
			st.SlowUntil = nil
		end
		chassis.AssemblyLinearVelocity = v
		if not keep then
			active[chassis] = nil
		end
	end
end)

-- Server: route to the simulating side. Bots → here; players → their client (remote Knock).
local knock: RemoteEvent? = nil
function Motion.Knock(kart: Model, kind: string, data: any)
	if not Motion.Enabled[kind] then
		return
	end
	if kart:GetAttribute("IsBot") then
		Motion.Apply(kart:FindFirstChild("Chassis"), kind, data)
		return
	end
	local owner = Players:GetPlayerByUserId(tonumber(kart.Name) or 0)
	if not owner then
		return
	end
	if not knock then
		local remotes = ReplicatedStorage:WaitForChild("Remotes")
		knock = remotes:FindFirstChild("Knock") :: RemoteEvent?
		if not knock and RunService:IsServer() then
			local r = Instance.new("RemoteEvent")
			r.Name = "Knock"
			r.Parent = remotes
			knock = r
		end
	end
	if knock then
		knock:FireClient(owner, kind, data)
	end
end

return Motion
