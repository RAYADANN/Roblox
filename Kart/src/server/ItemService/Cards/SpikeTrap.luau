--!nonstrict
-- SpikeTrap "Spike Trap" (Common, v12 skills v6, deploys itself): a Size × Size spike plate behind the kart for Life s.
-- The first RIVAL whose chassis box reaches into the square (never the owner, not a respawn-protected car) takes
-- Damage (a kill) — one use, no slow. Rivals' shots / blasts break it (Pop(true)); the owner's own shots skip it.
-- It sits in Projectiles.Mines with Kind "Turret" (= a placed object the owner's shots skip), Card "SpikeTrap".
-- Server object = an anchored flat stub (FxCards.SpikeTrap hides it locally; floor by a ray, turn by its LookVector).
-- Fx: SpikeSpawn(stub); SpikeHit(stub, victimPos). Removing the stub = spikes sink on the clients, so the stub stays
-- EndDelay s after the hit / break. After Life it is removed quietly. Cap: MaxActive traps on the map (oldest goes).
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Debris = game:GetService("Debris")
local CFG = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("CardConfig")).Cards.SpikeTrap

local Card = {}

local function isOwner(k: Model, owner: Model): boolean
	return k == owner or k.Name == owner.Name
end

-- does the chassis box reach into the trap square? Closest point of the square to the chassis centre (trap space,
-- flat) must lie inside the chassis box (+ TriggerPad, measured into the square)
local function overlaps(P, trapCF: CFrame, ch: BasePart): boolean
	local half = CFG.Size * 0.5 - CFG.TriggerPad
	local l = trapCF:PointToObjectSpace(ch.Position)
	if math.abs(l.Y) > 5 then
		return false
	end
	local q = trapCF:PointToWorldSpace(Vector3.new(math.clamp(l.X, -half, half), 0, math.clamp(l.Z, -half, half)))
	return P.FlatBoxDist(ch, q) <= 0.01
end

function Card.Fire(kart: Model, ctx)
	local P = ctx.P
	local c = kart:FindFirstChild("Chassis") :: BasePart?
	if not c then
		return false
	end
	local fwd = P.Flat(c.CFrame.LookVector)
	local spot = c.Position - fwd * (c.Size.Z * 0.5 + CFG.BackGap + CFG.Size * 0.5)
	local gy = P.Ground(spot, 6, 30) or (c.Position.Y - c.Size.Y)
	local base = Vector3.new(spot.X, gy, spot.Z)
	local trapCF = CFrame.lookAt(base, base + fwd)

	P.CapPlaced("SpikeTrap", CFG.MaxActive)
	local stub = Instance.new("Part")
	stub.Name = "SpikeTrap"
	stub.Size = Vector3.new(CFG.Size, 0.4, CFG.Size)
	stub.CFrame = trapCF * CFrame.new(0, 0.2, 0)
	stub.Anchored = true
	stub.CanCollide, stub.CanQuery, stub.CanTouch, stub.CastShadow = false, false, false, false
	stub.Material = Enum.Material.DiamondPlate
	stub.Color = Color3.fromRGB(200, 204, 212) -- placeholder look if FxCards.SpikeTrap is missing (it hides the stub)
	stub:SetAttribute("Card", "SpikeTrap")
	stub:SetAttribute("Owner", kart.Name)
	stub.Parent = P.Folder
	ctx.fx("SpikeSpawn", stub)

	local t = { Kind = "Turret", Card = "SpikeTrap", Part = stub, Owner = kart, HitRadius = CFG.HitRadius }
	local function gone(reason: string)
		if t.Dead then
			return
		end
		t.Dead = true
		t.Part = nil -- the clients sink the spikes when the stub goes: keep it EndDelay s
		Debris:AddItem(stub, CFG.EndDelay)
		print(("[Card] spike trap of %s gone (%s)"):format(kart.Name, reason))
	end
	function t:Pop(shot: boolean)
		if shot then
			ctx.fx("CardHit", "MachineGun", stub.Position, nil) -- small hit spark on the plate
		end
		gone(shot and "broken" or "removed")
	end
	function t:Step(_dt: number): boolean
		if self.Dead then
			return false
		end
		if os.clock() - self.Born > CFG.Life or not ctx.Round.IsLive() or not stub.Parent then
			gone("expired")
			return false
		end
		for _, e in P.Karts() do
			local k = e.Kart
			if not isOwner(k, kart) and k:GetAttribute("Invulnerable") ~= true and overlaps(P, trapCF, e.Chassis) then
				ctx.fx("SpikeHit", stub, e.Chassis.Position)
				P.Damage(k, kart.Parent and kart or nil, CFG.Damage, "SpikeTrap", { Pos = e.Chassis.Position })
				gone("hit " .. k.Name)
				return false
			end
		end
		return true
	end
	P.Add(t)
	table.insert(P.Mines, t)
	return true
end

return Card
