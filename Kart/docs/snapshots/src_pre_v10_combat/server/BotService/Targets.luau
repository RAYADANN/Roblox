--!nonstrict
-- Targets: who/what a bot goes for. Hunts weight the Boss, rich karts and grown leaders up (the match always has
-- a goal), spreads bots out (claims, jitter, commitment), keeps a fresh player alive at the start (grace + one
-- hunter + a gap between bot shots at a player), coin piles on the way, roam goals far away and ahead.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Config = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("ItemConfig"))
local Geo = require(script.Parent.Geo)

local B = Config.Bot
local Targets = {}
local lastShotAt: { [Model]: number } = {}

function Targets.IsPlayer(round, kart: Model?): boolean
	local e = kart and round.Participants[kart]
	return e ~= nil and e.Player ~= nil
end

function Targets.InGrace(): boolean
	local go = workspace:GetAttribute("GoTime") or 0
	return workspace:GetServerTimeNow() - go < B.PlayerGrace
end

-- may a bot shoot at this kart right now?
function Targets.CanShootAt(round, victim: Model?): boolean
	if not victim or not Targets.IsPlayer(round, victim) then
		return true
	end
	return not Targets.InGrace() and os.clock() - (lastShotAt[victim] or -math.huge) >= B.PlayerFireGap
end

function Targets.NoteShot(round, victim: Model?)
	if victim and Targets.IsPlayer(round, victim) then
		lastShotAt[victim] = os.clock()
	end
end

function Targets.Clear()
	table.clear(lastShotAt)
end

-- turning around costs a slow U-turn: a goal behind counts up to TurnCost studs further away
local function turnCost(c: BasePart, p: Vector3): number
	local d = Geo.Flat(p - c.Position)
	if d.Magnitude < 0.1 then
		return 0
	end
	return (1 - d.Unit:Dot(Geo.Unit(c.CFrame.LookVector))) * 0.5 * B.TurnCost
end

local function hunters(states, target: Model, except): number
	local n = 0
	for _, st in states do
		if st ~= except and st.Hunt == target then
			n += 1
		end
	end
	return n
end

-- value of a target: the Boss and grown karts count as much closer (v6: coins play no part)
local function appeal(kart: Model): number
	local v = (kart:GetAttribute("GrowthLevel") or 0) * B.GrowthWeight
	if workspace:GetAttribute("BossKart") == kart.Name then
		v += B.BossWeight
	end
	return v
end

function Targets.PickHunt(round, c: BasePart, st, rivals, states): Model?
	local best, bs = nil, math.huge
	local boss = workspace:GetAttribute("BossKart")
	for _, e in rivals do
		local isPlayer = Targets.IsPlayer(round, e.Kart)
		local h = hunters(states, e.Kart, st)
		local cap = e.Kart.Name == boss and B.MaxHuntersBoss or B.MaxHuntersPerBot
		if isPlayer and (Targets.InGrace() or h >= B.MaxHuntersPerPlayer) then
			continue
		end
		if h >= cap then
			continue
		end
		local score = (e.Chassis.Position - c.Position).Magnitude + h * B.ClaimPenalty + math.random() * B.HuntJitter
			+ turnCost(c, e.Chassis.Position) - appeal(e.Kart)
		if score < bs then
			best, bs = e.Kart, score
		end
	end
	return best
end

-- nearest box, penalised for every other bot already heading to it; `allowed(pos)` filters risky boxes
function Targets.PickBox(c: BasePart, st, boxes, states, allowed): Vector3?
	local best, bs = nil, math.huge
	for _, box in boxes do
		local bp = box:GetAttribute("BasePos") or box.Position
		local claims = 0
		for _, o in states do
			if o ~= st and o.BoxGoal and (o.BoxGoal - bp).Magnitude < 1 then
				claims += 1
			end
		end
		local score = (bp - c.Position).Magnitude + claims * B.ClaimPenalty + turnCost(c, bp)
		if score < bs and allowed(bp) then
			best, bs = bp, score
		end
	end
	return best
end

-- v6: a frozen rival close and roughly ahead — driving into it kills it (FrostCannon ram)
function Targets.PickFrozen(c: BasePart, rivals): any?
	local now = workspace:GetServerTimeNow()
	local fwd = Geo.Unit(c.CFrame.LookVector)
	local best, bs = nil, B.FrozenRamRange
	for _, e in rivals do
		local left = (e.Kart:GetAttribute("FrozenUntil") or 0) - now
		local d = Geo.Flat(e.Chassis.Position - c.Position)
		local m = d.Magnitude
		-- reachable before the ice melts (~37 studs/s) and not behind
		if left > 0.2 and m < bs and m < left * 35 and (m < 8 or d.Unit:Dot(fwd) > 0.2) then
			best, bs = e, m
		end
	end
	return best
end

-- a waypoint far away, preferably ahead, so the bot keeps its speed instead of circling
function Targets.Roam(c: BasePart, nodes): Vector3
	local fwd = Geo.Unit(c.CFrame.LookVector)
	local pool = {}
	for _, n in nodes do
		local d = Geo.Flat(n.Pos - c.Position)
		local m = d.Magnitude
		if m > B.RoamMin and m < B.RoamMax and d.Unit:Dot(fwd) > -0.2 then
			table.insert(pool, n.Pos)
		end
	end
	if #pool == 0 then
		return c.Position + fwd * B.ExtendDist
	end
	return pool[math.random(1, #pool)]
end

return Targets
