--!nonstrict
-- TrampolineMine = "Fire Mine" for players (Common). Daniil 04.11 14:59: drops THREE mines in a small fan behind the
-- kart; a mine never goes off by itself — only when a RIVAL drives onto it (trigger = the mine's own radius from its
-- model + the kart's half-width), then 40 + Burn 20 over 3 s to every rival within BlastRadius (no launch), and the
-- one who triggered it spills 20% of its coins. The owner never triggers / takes his own mines. After Life (35 s) a
-- mine just disappears. Hover karts float over. Bullets / ball / hammer / meteors pop it.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local CFG = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("CardConfig")).Cards.TrampolineMine

local Card = {}

local function placeholder(cf: CFrame): BasePart
	local root = Instance.new("Part")
	root.Shape = Enum.PartType.Cylinder
	root.Size = Vector3.new(0.8, 4.4, 4.4)
	root.Color = Color3.fromRGB(40, 40, 50)
	root.Material = Enum.Material.SmoothPlastic
	root.CFrame = cf * CFrame.Angles(0, 0, math.rad(90))
	local pad = Instance.new("Part")
	pad.Name = "Pad"
	pad.Shape = Enum.PartType.Cylinder
	pad.Size = Vector3.new(0.3, 3.6, 3.6)
	pad.Color = Color3.fromRGB(255, 80, 160)
	pad.Material = Enum.Material.Neon
	pad.CFrame = root.CFrame * CFrame.new(0.45, 0, 0)
	pad.Anchored = true
	pad.CanCollide, pad.CanQuery, pad.CanTouch = false, false, false
	pad.Parent = root
	return root
end

-- horizontal radius of a mine body: the middle of its 3 sizes (a flat cylinder 0.8 × 4.4 × 4.4 → 2.2)
local function mineRadius(part: BasePart): number
	local d = { part.Size.X, part.Size.Y, part.Size.Z }
	table.sort(d)
	return d[2] * 0.5
end

local function drop(kart: Model, ctx, cf: CFrame)
	local P = ctx.P
	local part = P.Body("TrampolineMine", cf, placeholder)
	for _, d in part:GetDescendants() do
		if d:IsA("BasePart") then
			d.Anchored = true
			d.CanCollide, d.CanQuery, d.CanTouch = false, false, false
		end
	end
	part.Anchored = true
	part.CanCollide, part.CanQuery, part.CanTouch = false, false, false
	part:SetAttribute("Card", "TrampolineMine")
	part:SetAttribute("Owner", kart.Name)
	part.Parent = P.Folder
	ctx.fx("TrampolineMine", part)

	-- cap: the oldest mine goes first (turrets share the list: skip them)
	local live = 0
	for _, m in P.Mines do
		if not m.Dead and m.Kind == "Mine" then
			live += 1
		end
	end
	if live >= CFG.MaxActive then
		for _, m in P.Mines do
			if not m.Dead and m.Kind == "Mine" then
				m:Pop(false)
				break
			end
		end
	end

	local radius = mineRadius(part)
	local mine = { Kind = "Mine", Part = part, Owner = kart }
	function mine:Pop(shot: boolean)
		if self.Dead then
			return
		end
		self.Dead = true
		if shot and self.Part.Parent then
			ctx.fx("CardHit", "TrampolineMine", self.Part.Position, nil)
		end
		if self.Part.Parent then
			self.Part:Destroy()
		end
	end
	function mine:Blow(k: Model, pos: Vector3)
		self.Dead = true
		local owner = self.Owner.Parent and self.Owner or nil
		for _, e2 in P.Karts() do
			local k2 = e2.Kart
			if k2 ~= self.Owner and k2:GetAttribute("Hover") ~= true then
				local d2 = e2.Chassis.Position - pos
				if k2 == k or (Vector3.new(d2.X, 0, d2.Z).Magnitude < CFG.BlastRadius and math.abs(d2.Y) < 7) then
					ctx.fx("CardHit", "TrampolineMine", pos, k2)
					local applied, out = P.Damage(k2, owner, CFG.Damage, "TrampolineMine", { Pos = pos })
					if applied and not out then
						ctx.Round.Status.Burn(k2, owner, "TrampolineMine", CFG.BurnTick, CFG.BurnTicks, CFG.BurnInterval)
					end
				end
			end
		end
	end
	function mine:Step(_dt: number): boolean
		if os.clock() - self.Born > CFG.Life then
			return false -- expires quietly: no timer blast (Daniil)
		end
		local pos = self.Part.Position
		for _, e in P.Karts() do
			local k = e.Kart
			if k == self.Owner or k:GetAttribute("Hover") == true then
				continue
			end
			local d = e.Chassis.Position - pos
			local reach = radius + e.Chassis.Size.X * 0.5 + CFG.TriggerPad
			if Vector3.new(d.X, 0, d.Z).Magnitude < reach and math.abs(d.Y) < 7 then
				self:Blow(k, pos)
				return false
			end
		end
		return true
	end
	P.Add(mine)
	table.insert(P.Mines, mine)
end

function Card.Fire(kart: Model, ctx)
	local P = ctx.P
	local c = kart:FindFirstChild("Chassis") :: BasePart
	local back = -P.Flat(c.CFrame.LookVector)
	local right = back:Cross(Vector3.yAxis)
	local n = CFG.Count
	local base = c.Position + back * (c.Size.Z * 0.5 + CFG.BackGap)
	for i = 1, n do
		local side = (i - (n + 1) / 2) -- -1, 0, 1
		-- small fan: the middle one sits a bit further back
		local spot = base + right * side * CFG.Spread + back * (side == 0 and 1.5 or 0)
		local gy = P.Ground(spot, 6, 30) or (c.Position.Y - 2)
		local at = Vector3.new(spot.X, gy + 0.4, spot.Z)
		drop(kart, ctx, CFrame.lookAt(at, at - back))
	end
	return true
end

return Card
