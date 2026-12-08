--!nonstrict
-- BarrelBomb "Barrel Bomb" (Common, v12 skills v6, deploys itself): an explosive barrel BackGap studs behind the kart
-- for Life s. It goes off when a RIVAL's chassis box touches it (never the owner) or a rival's shot / blast reaches it
-- (Projectiles.ShootMines / BlastMines → Pop(true)): Damage to every rival whose chassis box is within BlastRadius
-- (Projectiles.Blast, the owner is never hit, the kill is the owner's). A blast sets off other barrels near it (chain).
-- It sits in Projectiles.Mines with Kind "Turret" (= a placed object the owner's own shots skip), Card "BarrelBomb".
-- Server object = an anchored stub part (FxCards.BarrelBomb hides it locally, finds the floor with a ray).
-- Fx: BarrelSpawn(stub); BarrelBoom(pos, BlastRadius) — the stub stays EndDelay s so the clients find the barrel.
-- After Life it is removed quietly (the clients play a small fizzle). Cap: MaxActive barrels on the map (oldest goes).
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Debris = game:GetService("Debris")
local CFG = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("CardConfig")).Cards.BarrelBomb

local Card = {}

local function isOwner(k: Model, owner: Model): boolean
	return k == owner or k.Name == owner.Name
end

local function makeStub(base: Vector3, fwd: Vector3): BasePart
	local stub = Instance.new("Part")
	stub.Name = "BarrelBomb"
	stub.Shape = Enum.PartType.Cylinder
	stub.Size = Vector3.new(CFG.Height, CFG.Radius * 2, CFG.Radius * 2) -- cylinder axis = X → stood upright below
	stub.CFrame = CFrame.lookAt(base, base + fwd) * CFrame.new(0, CFG.Height * 0.5, 0) * CFrame.Angles(0, 0, math.rad(90))
	stub.Anchored = true
	stub.CanCollide, stub.CanQuery, stub.CanTouch, stub.CastShadow = false, false, false, false
	stub.Material = Enum.Material.SmoothPlastic
	stub.Color = Color3.fromRGB(255, 58, 32) -- placeholder look if FxCards.BarrelBomb is missing (it hides the stub)
	return stub
end

function Card.Fire(kart: Model, ctx)
	local P = ctx.P
	local c = kart:FindFirstChild("Chassis") :: BasePart?
	if not c then
		return false
	end
	local fwd = P.Flat(c.CFrame.LookVector)
	local spot = c.Position - fwd * (c.Size.Z * 0.5 + CFG.BackGap)
	local gy = P.Ground(spot, 6, 30) or (c.Position.Y - c.Size.Y)
	local base = Vector3.new(spot.X, gy, spot.Z)
	local centre = base + Vector3.new(0, CFG.Height * 0.5, 0)

	P.CapPlaced("BarrelBomb", CFG.MaxActive)
	local stub = makeStub(base, fwd)
	stub:SetAttribute("Card", "BarrelBomb")
	stub:SetAttribute("Owner", kart.Name)
	stub.Parent = P.Folder
	ctx.fx("BarrelSpawn", stub)

	local b = { Kind = "Turret", Card = "BarrelBomb", Part = stub, Owner = kart, HitRadius = CFG.HitRadius }
	local function gone()
		b.Dead = true
		b.Part = nil -- Projectiles must not destroy it at once: the event has to reach the clients first
		Debris:AddItem(stub, CFG.EndDelay)
	end
	local function boom(reason: string, direct: Model?)
		if b.Dead then
			return
		end
		gone()
		ctx.fx("BarrelBoom", centre, CFG.BlastRadius)
		local hit = P.Blast(centre, CFG.BlastRadius, kart, CFG.Damage, "BarrelBomb", direct)
		print(("[Card] barrel of %s boom (%s), hit %d"):format(kart.Name, reason, #hit))
	end
	function b:Pop(shot: boolean)
		if self.Dead then
			return
		end
		if not shot then
			gone() -- cap / round reset: quiet fizzle on the clients
			return
		end
		self.Arming = true -- a rival's shot or another blast: go off after a beat (reads as a chain)
		task.delay(CFG.ChainDelay, function()
			if ctx.Round.IsLive() then
				boom("shot")
			else
				gone()
			end
		end)
	end
	function b:Step(_dt: number): boolean
		if self.Dead then
			return false
		end
		if os.clock() - self.Born > CFG.Life or not ctx.Round.IsLive() or not stub.Parent then
			gone()
			return false
		end
		if self.Arming then
			return true
		end
		for _, e in P.Karts() do
			local k = e.Kart
			if not isOwner(k, kart) and k:GetAttribute("Invulnerable") ~= true then
				local dy = e.Chassis.Position.Y - centre.Y
				if math.abs(dy) < CFG.Height and P.FlatBoxDist(e.Chassis, centre) <= CFG.Radius + CFG.TriggerPad then
					boom("touch " .. k.Name, k)
					return false
				end
			end
		end
		return true
	end
	P.Add(b)
	table.insert(P.Mines, b)
	return true
end

return Card
