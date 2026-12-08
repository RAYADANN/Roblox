--!strict
-- Tricks (v4/v5, GDD §3-bis + §0-bis): turns what the Controller did into named tricks, points, bonuses, Hype.
--   Air trick at a judged landing: [Switch] [Uber] [Double] Backflip/Frontflip [FS/BS 540] [Grab] — e.g.
--   «Backflip BS 540 Indy». Points: TrickConfig (spin table, flips, grab base + per second, Uber), +MixBonus for 2+
--   parts, +SwitchBonus. A plain hop = «Ollie» / «Air». BIG AIR bonus by air time.
--   Rails: «50-50» / «Boardslide» (+ «Box »), points per second.
--   Bonuses on the go: NEAR MISS (≤ NearMissDist from an Obstacle at ≥ NearMissSpeed, once per obstacle), SPEED,
--   LONG CARVE. Every trick/bonus → Combo (multiplier, window, bank) and Hype. Boost/Uber gating → Controller.
-- Frontside = the chest turns toward the travel first: yaw sign −Stance × Dir at take-off.

local CollectionService = game:GetService("CollectionService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Trick = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("TrickConfig"))
local Combo = require(script.Parent.Combo)
local Hype = require(script.Parent.Hype)

local Tricks = {}
Tricks.__index = Tricks

export type Tricks = typeof(setmetatable(
	{} :: {
		Ctrl: any,
		Combo: Combo.Combo,
		Hype: Hype.Hype,
		SpeedT: number,
		SpeedPaid: boolean,
		CarveT: number,
		CarveSide: number,
		CarvePaid: boolean,
		CarveGap: number,
		NearT: number,
		Near: { [Instance]: boolean },
		NearPaid: { [Instance]: boolean },
		ObstacleAge: number,
		Overlap: OverlapParams,
	},
	Tricks
))

export type AirLike = { spin: number, flip: number, grabs: { [string]: number }, switch: boolean, dir: number, uber: string? }

local FLIP_WORD = { "", "Double ", "Triple " }

-- (name, points, parts) of an air trick. live = while still in the air (rounds to what is done so far).
function Tricks.AirName(s: AirLike, stance: number, live: boolean): (string, number, number)
	local words: { string } = {}
	local pts, parts = 0, 0
	if s.uber then
		table.insert(words, s.uber)
		pts += Trick.Ubers[s.uber].Points
		parts += 1
	end
	local flipDeg = math.deg(math.abs(s.flip))
	local flips = math.floor((flipDeg + (if live then 60 else Trick.FlipCountTolDeg)) / 360)
	if flips > 0 then
		local word = FLIP_WORD[flips] or (tostring(flips) .. "x ")
		table.insert(words, word .. (if s.flip > 0 then "Backflip" else "Frontflip"))
		pts += Trick.FlipPointsOf(flips)
		parts += 1
	end
	local n180 = math.floor(math.deg(math.abs(s.spin)) / 180 + (if live then 0.15 else 0.5))
	if n180 > 0 then
		local fs = (if s.spin >= 0 then 1 else -1) == -stance * s.dir
		table.insert(words, (if fs then "FS " else "BS ") .. tostring(n180 * 180))
		pts += Trick.SpinPointsOf(n180 * 180)
		parts += 1
	end
	local best, bestT = nil, 0
	for name, t in s.grabs do
		if t > bestT then
			best, bestT = name, t
		end
	end
	if best and (live or bestT >= Trick.GrabMinTime) then
		table.insert(words, best)
		local g = Trick.Grabs[best]
		pts += (if g then g.Points else 100) + Trick.GrabPointsPerSec * math.min(bestT, Trick.GrabMaxTime)
		parts += 1
	end
	if parts >= 2 then
		pts *= 1 + Trick.MixBonus
	end
	if s.switch and parts > 0 then
		table.insert(words, 1, "Switch")
		pts *= 1 + Trick.SwitchBonus
	end
	return table.concat(words, " "), math.floor(pts + 0.5), parts
end

function Tricks.new(ctrl: any, combo: Combo.Combo, hype: Hype.Hype): Tricks
	local overlap = OverlapParams.new()
	overlap.FilterType = Enum.RaycastFilterType.Include
	overlap.MaxParts = 16
	return setmetatable({
		Ctrl = ctrl, Combo = combo, Hype = hype,
		SpeedT = 0, SpeedPaid = false, CarveT = 0, CarveSide = 0, CarvePaid = false, CarveGap = 0,
		NearT = 0, Near = {}, NearPaid = {}, ObstacleAge = 99, Overlap = overlap,
	}, Tricks)
end

local function add(self: Tricks, name: string, points: number, kind: string)
	local pts = self.Combo:Add(name, points, kind)
	self.Hype:Add(pts * Trick.HypePerPoint)
end

local function landed(self: Tricks, quality: string, air: any)
	local c = self.Ctrl
	local name, pts, parts = Tricks.AirName(air, c.Stance, false)
	if parts == 0 and air.airTime >= Trick.OllieMinAir then
		name, pts = if air.popped then "Ollie" else "Air", Trick.OlliePoints
	end
	if pts > 0 then
		add(self, name, pts, "Air")
	end
	if air.airTime >= Trick.BigAirTime then
		add(self, "BIG AIR", Trick.BigAirPoints + Trick.BigAirPerSec * (air.airTime - Trick.BigAirTime), "Bonus")
	end
	self.Hype:Add(if quality == "Clean" then Trick.HypeClean else Trick.HypeSloppy)
	if quality == "Sloppy" then
		self.Combo:Bank(Trick.SloppyBankMul)
	else
		self.Combo:Refresh()
	end
end

function Tricks.OnEvent(self: Tricks, kind: string, value: any)
	if kind == "Landed" and type(value) == "table" then
		landed(self, value.quality, value.air)
	elseif kind == "GrindEnd" and type(value) == "table" then
		if value.time >= Trick.GrindMinTime then
			local per = Trick.GrindPoints[value.name] or 100
			local pts = (Trick.GrindEnterPoints + per * value.time) * (if value.box then Trick.GrindBoxMulPoints else 1)
			add(self, (if value.box then "Box " else "") .. value.name, pts, "Grind")
		else
			self.Combo:Refresh()
		end
	elseif kind == "UberStart" then
		self.Hype:Reset()
	elseif kind == "Finish" then
		self.Combo:Bank(1)
	end
end

-- The Obstacle model/part a part belongs to (the tagged ancestor) — one NEAR MISS per obstacle.
local function obstacleOf(part: Instance): Instance
	local node: Instance? = part
	while node and node ~= workspace do
		if CollectionService:HasTag(node, "Obstacle") then
			return node
		end
		node = node.Parent
	end
	return part
end

local function nearMiss(self: Tricks, dt: number)
	local c = self.Ctrl
	self.NearT += dt
	if self.NearT < 0.1 then
		return
	end
	self.NearT = 0
	self.ObstacleAge += 0.1
	if self.ObstacleAge >= 2 then -- streaming: refresh the list now and then
		self.ObstacleAge = 0
		self.Overlap.FilterDescendantsInstances = CollectionService:GetTagged("Obstacle")
	end
	local now: { [Instance]: boolean } = {}
	if c.Speed >= Trick.NearMissSpeed then
		local centre = c.Pos + c.Up * 2
		for _, p in workspace:GetPartBoundsInRadius(centre, Trick.NearMissDist + 1, self.Overlap) do
			now[obstacleOf(p)] = true
		end
	end
	for o in self.Near do
		if not now[o] and not self.NearPaid[o] then -- passed it without hitting it
			self.NearPaid[o] = true
			add(self, "NEAR MISS", Trick.NearMissPoints, "Bonus")
		end
	end
	self.Near = now
end

local function onTheGo(self: Tricks, dt: number, grounded: boolean)
	local c = self.Ctrl
	-- SPEED
	if c.Speed >= Trick.SpeedBonusAt then
		self.SpeedT += dt
		if self.SpeedT >= Trick.SpeedBonusTime and not self.SpeedPaid then
			self.SpeedPaid = true
			add(self, "SPEED", Trick.SpeedBonusPoints, "Bonus")
		end
	else
		self.SpeedT = 0
		if c.Speed < Trick.SpeedBonusReset then
			self.SpeedPaid = false
		end
	end
	-- LONG CARVE: one edge, deep enough, fast enough, long enough (a short gap is forgiven)
	local th = c.Edge.Theta
	local carving = grounded and not c.Braking and c.Spin <= 0 and math.abs(th) >= Trick.LongCarveDeg
		and c.Speed >= Trick.LongCarveSpeed
	local side = if th >= 0 then 1 else -1
	if carving and (side == self.CarveSide or self.CarveT == 0) then
		self.CarveSide, self.CarveGap = side, 0
		self.CarveT += dt
		if self.CarveT >= Trick.LongCarveTime and not self.CarvePaid then
			self.CarvePaid = true
			add(self, "LONG CARVE", Trick.LongCarvePoints, "Bonus")
		end
	else
		self.CarveGap += dt
		if self.CarveGap > 0.2 or (carving and side ~= self.CarveSide) then
			self.CarveT, self.CarvePaid, self.CarveSide = 0, false, 0
		end
	end
	return carving
end

function Tricks.Step(self: Tricks, dt: number)
	local c = self.Ctrl
	local grounded = not c.Airborne and c.Grind == nil
	local carving = onTheGo(self, dt, grounded)
	nearMiss(self, dt)
	self.Combo:Step(dt, not grounded, if carving then Trick.ComboCarveDrain else 1)
	if c.Boosting then
		self.Hype:Add(-Trick.HypeBoostDrain * dt)
	end
	c.BoostAllowed = self.Hype.Value >= (if c.Boosting then 0.01 else Trick.BoostMinHype)
	c.UberReady = self.Hype:Full()
	self.Hype:Step(dt)
end

-- The trick shown while it happens (attribute Trick): air trick so far, or the slide. "" otherwise.
function Tricks.Live(self: Tricks): string
	local c = self.Ctrl
	if c.Grind then
		return (if c.Grind.Box then "Box " else "") .. c.Grind.Name
	end
	local a = c.Air
	if a then
		local live = { spin = a.Spin, flip = a.Flip, grabs = a.Grabs, switch = a.Switch, dir = c.Dir,
			uber = if a.Uber then a.Uber.Name else nil }
		local name = Tricks.AirName(live, c.Stance, true)
		return name
	end
	return ""
end

return Tricks
