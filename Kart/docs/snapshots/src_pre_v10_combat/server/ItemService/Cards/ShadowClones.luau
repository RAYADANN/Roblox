--!nonstrict
-- ShadowClones "Shadow Clones" (Epic, v9 skills v6, homing): Count invisible server carriers (FxCards.ShadowClones draws
-- a dark copy of the caster's kart on each, carrier = chassis centre) fan out ±SpreadDeg for FanTime, then chase their
-- targets (≤ TurnDeg deg/s) at Speed for Life s. Targets: #1 = the shared CardTarget pick (lock frame), then the next
-- nearest rivals in front; clone i gets target ((i-1) % n) + 1 (fewer rivals = shared). Target gone → the clone picks
-- the nearest rival in front of itself, or runs on straight. A clone that touches a rival's chassis box (≤ HitRadius):
-- Damage (a kill) + Fx.ShadowCloneHit(pos), the clone is gone. Walls: the clone slides along them. Never hits the caster.
-- Fx.ShadowClonesSpawn(kart, clones) once.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Shared = ReplicatedStorage:WaitForChild("Shared")
local CFG = require(Shared:WaitForChild("CardConfig")).Cards.ShadowClones
local CardTarget = require(Shared:WaitForChild("CardTarget"))

local Card = {}

local function ok(kart: Model, k: Model): boolean
	return k ~= kart and k.Name ~= kart.Name and k:GetAttribute("Invulnerable") ~= true
		and k:GetAttribute("Dead") ~= true and k:GetAttribute("Alive") == true
end

local function rotY(v: Vector3, deg: number): Vector3
	return CFrame.Angles(0, math.rad(deg), 0):VectorToWorldSpace(v)
end

-- rivals in front of pos/fwd (flat ≤ range, half-plane), nearest first
local function ahead(kart: Model, list, pos: Vector3, fwd: Vector3, range: number, skip): { Model }
	local out, dist = {}, {}
	for _, e in list do
		if ok(kart, e.Kart) and not (skip and skip[e.Kart]) then
			local d = e.Chassis.Position - pos
			local flat = Vector3.new(d.X, 0, d.Z)
			if flat.Magnitude > 1 and flat.Magnitude <= range and flat.Unit:Dot(fwd) >= 0 and math.abs(d.Y) < 30 then
				table.insert(out, e.Kart)
				dist[e.Kart] = flat.Magnitude
			end
		end
	end
	table.sort(out, function(a, b)
		return dist[a] < dist[b]
	end)
	return out
end

-- up to Count distinct targets; first = aim / CardTarget pick
function Card.Targets(kart: Model, c: BasePart, aim: Model?, list): { Model }
	local first = aim or CardTarget.Pick("ShadowClones", kart, c, list)
	if not first then
		return {}
	end
	local out = { first }
	local lv = c.CFrame.LookVector
	local fwd = Vector3.new(lv.X, 0, lv.Z).Unit
	for _, k in ahead(kart, list, c.Position, fwd, CFG.FallbackRange, { [first] = true }) do
		if #out >= CFG.Count then
			break
		end
		table.insert(out, k)
	end
	return out
end

local function slide(dir: Vector3, n: Vector3): Vector3?
	local f = Vector3.new(n.X, 0, n.Z)
	if f.Magnitude < 1e-3 then
		return dir
	end
	f = f.Unit
	local s = dir - f * dir:Dot(f)
	s = Vector3.new(s.X, 0, s.Z)
	return s.Magnitude > 0.25 and s.Unit or nil
end

local function spawnClone(ctx, kart: Model, c: BasePart, i: number, target: Model?, hOff: number)
	local P = ctx.P
	local fwd = P.Flat(c.CFrame.LookVector)
	local n = CFG.Count
	local ang = n > 1 and (-CFG.SpreadDeg + (i - 1) * (2 * CFG.SpreadDeg / (n - 1))) or 0
	local dir = rotY(fwd, ang)
	local right = fwd:Cross(Vector3.yAxis)
	local side = n > 1 and (ang / CFG.SpreadDeg) or 0
	local start = c.Position + fwd * (c.Size.Z * 0.3) + right * side * c.Size.X * 0.9
	local part = Instance.new("Part")
	part.Name = "ShadowClones"
	part.Size = Vector3.new(1, 1, 1)
	part.Transparency = 1
	part.CFrame = CFrame.lookAt(start, start + dir)
	P.Prepare(part)
	part:SetAttribute("Card", "ShadowClones")
	part:SetAttribute("Owner", kart.Name)
	if target then
		part:SetAttribute("Target", target.Name)
	end
	local move = P.Mover(part)
	move(dir * CFG.Speed, dir)
	part.Parent = P.Folder
	part:SetNetworkOwner(nil)

	local r = { Kind = "ShadowClones", Part = part, Owner = kart, Dir = dir, Last = start, Target = target }
	function r:Step(dt: number): boolean
		local pos = self.Part.Position
		local from = self.Last
		self.Last = pos
		local age = os.clock() - self.Born
		if age > CFG.Life then
			return false -- the visual plays its small poof when the carrier goes
		end
		local victim = P.HitKart(from, pos, CFG.HitRadius, self.Owner)
		if victim and ok(self.Owner, victim) then
			local vc = victim:FindFirstChild("Chassis")
			local hp = vc and vc.Position or pos
			ctx.fx("ShadowCloneHit", pos)
			P.Damage(victim, self.Owner.Parent and self.Owner or nil, CFG.Damage, "ShadowClones", { Pos = hp })
			return false
		end
		P.ShootMines(from, pos, 2, self.Owner)
		if age >= CFG.FanTime then
			if not (self.Target and self.Target.Parent and ok(self.Owner, self.Target)) then
				self.Target = ahead(self.Owner, P.Karts(), pos, self.Dir, CFG.RetargetRange)[1]
			end
			local tc = self.Target and self.Target:FindFirstChild("Chassis")
			if tc then
				local d = Vector3.new(tc.Position.X - pos.X, 0, tc.Position.Z - pos.Z)
				if d.Magnitude > 0.5 then
					local want = d.Unit
					local dot = math.clamp(self.Dir:Dot(want), -1, 1)
					local a = math.acos(dot)
					local maxA = math.rad(CFG.TurnDeg) * dt
					if a <= maxA then
						self.Dir = want
					else
						-- rotate toward `want` around Y by maxA (works even when it is right behind)
						local sgn = self.Dir:Cross(want).Y >= 0 and 1 or -1
						self.Dir = rotY(self.Dir, math.deg(maxA) * sgn)
					end
				end
			end
		end
		local ray = P.Cast(from, pos + self.Dir * 2)
		if ray and ray.Normal.Y < 0.55 then
			local s = slide(self.Dir, ray.Normal)
			if not s then
				return false -- head-on into a wall: the clone breaks up
			end
			self.Dir = s
		end
		local gy = P.Ground(pos, 4, 30)
		local vy = gy and math.clamp((gy + hOff - pos.Y) * 12, -40, 60) or -40
		move(self.Dir * CFG.Speed + Vector3.new(0, vy, 0), self.Dir)
		return pos.Y > -50
	end
	P.Add(r)
	return part
end

function Card.Fire(kart: Model, ctx, aim: Model?)
	local P = ctx.P
	local c = kart:FindFirstChild("Chassis") :: BasePart?
	if not c then
		return false
	end
	local targets = Card.Targets(kart, c, aim, P.Karts())
	local gy = P.Ground(c.Position, 2, 20)
	local hOff = gy and math.clamp(c.Position.Y - gy, 1, 6) or 2.2 -- carrier = chassis centre height (visual contract)
	local clones = {}
	for i = 1, CFG.Count do
		local t = #targets > 0 and targets[((i - 1) % #targets) + 1] or nil
		table.insert(clones, spawnClone(ctx, kart, c, i, t, hOff))
	end
	ctx.fx("ShadowClonesSpawn", kart, clones)
	return true
end

return Card
