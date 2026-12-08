--!strict
-- Tricks (v4/v5, GDD §3-bis + §0-bis): turns what the Controller did into named tricks, points, bonuses, Hype.
--   Air trick at a judged landing (v5): [Uber] [Cab/Switch] [Double] [Frontside/Backside] [Rodeo/Misty/Cork/McTwist/
--   Underflip] [540] [Grab chain] [Tweak] — e.g. «Backside Rodeo 720 Mute Tweak», «Cab 540 Indy Method». Points: TrickConfig (spin table, flips, grab base + per second, Uber), +MixBonus for 2+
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

export type AirLike = {
	spin: number,
	flip: number,
	grabs: { [string]: number },
	switch: boolean,
	dir: number,
	uber: string?,
	ubers: { string }?, -- v8: every Uber of the air in order (wins over uber)
	list: { any }?, -- v5: grabs in order {Name, T, Tweak, TweakT}
}

local COUNT_WORD = { "", "Double ", "Triple ", "Quad " }

-- v5 rotation name (GDD §3-ter): spins «Frontside/Backside 540» («Cab» = switch frontside), flips «Backflip» /
-- «Frontflip», both in one air = off-axis: spin-led «Cork», back inversion «Rodeo» (backside ≤ UnderflipMaxSpin =
-- «Underflip»), forward «Misty» (frontside) / «McTwist» (backside). Returns (words, points, parts, axis).
local function rotation(n180: number, fs: boolean, flips: number, back: boolean, switch: boolean): (string, number, number, string)
	local deg = n180 * 180
	local side = if fs then "Frontside" else "Backside"
	local pre = if switch then (if fs then "Cab" else "Switch Backside") else side
	if flips == 0 and n180 == 0 then
		return "", 0, 0, ""
	elseif flips == 0 then
		return pre .. " " .. tostring(deg), Trick.SpinPointsOf(deg), 1, "Y"
	end
	local count = COUNT_WORD[flips] or (tostring(flips) .. "x ")
	local flipPts = Trick.FlipPointsOf(flips)
	if n180 == 0 then
		return (if switch then "Switch " else "") .. count .. (if back then "Backflip" else "Frontflip"), flipPts, 1, "X"
	end
	local pts = (Trick.SpinPointsOf(deg) + flipPts) * (1 + Trick.OffAxisBonus)
	local inv: string
	local sideWord = true
	if deg / flips >= Trick.CorkSpinPerInvert then
		inv = "Cork"
	elseif back then
		if not fs and deg <= Trick.UnderflipMaxSpin then
			inv, sideWord = "Underflip", false
		else
			inv = "Rodeo"
		end
	elseif fs then
		inv = "Misty"
	else
		inv, sideWord = "McTwist", false
	end
	local head = if sideWord then pre .. " " else (if switch then "Switch " else "")
	if switch and sideWord and fs then
		head = "Cab " -- «Cab Double Cork 1080»
	end
	return head .. count .. inv .. " " .. tostring(deg), pts, 2, "XY"
end
Tricks.Rotation = rotation

-- Grab words and points: each grab of the chain (in order) + «Tweak» when held stretched long enough. The same grab
-- twice in one air pays half the second time.
local function grabPart(s: AirLike, live: boolean): ({ string }, number, number)
	local words, pts, parts = {}, 0, 0
	local list = s.list
	if not list or #list == 0 then -- v4 summary (no order): the longest grab
		list = {}
		for name, t in s.grabs do
			table.insert(list, { Name = name, T = t, Tweak = 0, TweakT = 0 })
		end
		table.sort(list, function(x, y)
			return x.T > y.T
		end)
		list = { list[1] }
	end
	local seen: { [string]: number } = {}
	local last = ""
	for i, g in list :: { any } do
		if not (live and i == #list) and g.T < Trick.GrabMinTime then
			continue
		end
		local def = Trick.Grabs[g.Name]
		local base = if def then def.Points else 100
		local p = base + Trick.GrabPointsPerSec * math.min(g.T, Trick.GrabMaxTime) + base * Trick.TweakPointsMul * g.Tweak
		local n = seen[g.Name] or 0
		seen[g.Name] = n + 1
		pts += p * 0.5 ^ n
		parts += 1
		local tweaked = g.TweakT >= Trick.TweakNameHold
		-- bike v2: a stretched trick has its own name (Double Barspin, Full Superman…), else «… Tweak»
		local word = if tweaked and def and def.TweakName then def.TweakName elseif tweaked then g.Name .. " Tweak" else g.Name
		if word ~= last and #words < 3 then
			table.insert(words, word)
		end
		last = word
	end
	return words, pts, parts
end

-- (name, points, parts, axis) of an air trick. live = while still in the air (rounds to what is done so far).
-- «[Uber] [Cab/Switch] [Double] [Frontside/Backside] [Rodeo/Misty/Cork/McTwist/Underflip] [540] [Grabs] [Tweak]».
function Tricks.AirName(s: AirLike, stance: number, live: boolean): (string, number, number, string)
	local words: { string } = {}
	local pts, parts = 0, 0
	-- v8: an air may hold several Ubers (the air goes on after one): each next one pays × (1 + UberChainBonus·k)
	local ubers = s.ubers or (if s.uber then { s.uber } else {})
	for i, name in ubers do
		local def = Trick.Ubers[name]
		if def then
			if i == 1 or name ~= ubers[i - 1] then
				table.insert(words, name)
			end
			pts += def.Points * (1 + Trick.UberChainBonus * (i - 1))
			parts += 1
		end
	end
	if #ubers >= 2 then
		table.insert(words, 1, "Uber Chain")
	end
	local flipDeg = math.deg(math.abs(s.flip))
	local flips = math.floor((flipDeg + (if live then 60 else Trick.FlipCountTolDeg)) / 360)
	local n180 = math.floor(math.deg(math.abs(s.spin)) / 180 + (if live then 0.15 else 0.5))
	local fs = (if s.spin >= 0 then 1 else -1) == -stance * s.dir
	local rot, rp, rparts, axis = rotation(n180, fs, flips, s.flip > 0, s.switch)
	if rot ~= "" then
		table.insert(words, rot)
		pts += rp
		parts += rparts
	end
	local gw, gp, gparts = grabPart(s, live)
	for _, w in gw do
		table.insert(words, w)
	end
	pts += gp
	parts += gparts
	if parts >= 2 then
		pts *= 1 + Trick.MixBonus
	end
	if s.switch and parts > 0 then
		if rot == "" then
			table.insert(words, 1, "Switch")
		end
		pts *= 1 + Trick.SwitchBonus
	end
	return table.concat(words, " "), math.floor(pts + 0.5), parts, axis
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
	elseif kind == "WallLaunch" and type(value) == "table" then -- v6: a wall ride pays a bonus (combo goes on)
		local t = tonumber(value.time) or 0
		if t >= Trick.WallRideMinTime then
			add(self, "WALL RIDE", Trick.WallRidePoints + Trick.WallRidePerSec * t, "Bonus")
		end
	elseif kind == "GrindEnd" and type(value) == "table" then
		local parts = value.parts or { { Name = value.name, T = value.time } }
		local paid = false
		for i, p in parts do
			if p.T >= Trick.GrindMinTime or (i == 1 and value.time >= Trick.GrindMinTime and #parts == 1) then
				local per = Trick.GrindPoints[p.Name] or 100
				local pts = ((if i == 1 then Trick.GrindEnterPoints else 0) + per * p.T)
					* (if value.box then Trick.GrindBoxMulPoints else 1)
				add(self, (if value.box then "Box " else "") .. p.Name, pts, "Grind")
				paid = true
			end
		end
		if not paid then
			self.Combo:Refresh()
		end
	elseif kind == "ManualEnd" and type(value) == "table" then -- bike v2: wheelie on the back wheel
		local t = tonumber(value.time) or 0
		if t >= Trick.ManualMinTime then
			add(self, "Manual", Trick.ManualEnterPoints + Trick.ManualPointsPerSec * t, "Grind")
		else
			self.Combo:Refresh()
		end
	elseif kind == "UberStart" then -- v7: part of the meter stays (the next Uber comes sooner)
		self.Hype:Reset()
		self.Hype:Add(Trick.HypeMax * Trick.UberHypeKeep)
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
	-- v10: a micro-air counts as the snow (no combo hold, carving goes on)
	local grounded = (not c.Airborne or (c.Air ~= nil and c.Air.Micro == true)) and c.Grind == nil
	local carving = onTheGo(self, dt, grounded)
	nearMiss(self, dt)
	-- bike v2: a manual holds the window like a rail (GDD §4.4 «продлевает комбо»)
	self.Combo:Step(dt, not grounded or c.Manual ~= nil, if carving then Trick.ComboCarveDrain else 1)
	if c.Boosting then
		self.Hype:Add(-Trick.HypeBoostDrain * dt)
	end
	c.BoostAllowed = self.Hype.Value >= (if c.Boosting then 0.01 else Trick.BoostMinHype)
	c.UberReady = self.Hype:Full()
	self.Hype:Step(dt)
end

-- v8: finished Ubers of the air + the running one (nil = none).
local function ubersOf(a: any): { string }?
	local out = table.clone(a.UberDone or {})
	if a.Uber then
		table.insert(out, a.Uber.Name)
	end
	return if #out > 0 then out else nil
end

-- The trick shown while it happens (attribute Trick): air trick so far, or the slide. "" otherwise.
function Tricks.Live(self: Tricks): string
	local c = self.Ctrl
	if c.Grind then
		return (if c.Grind.Box then "Box " else "") .. c.Grind.Name
	end
	if c.Manual and c.Manual.T >= 0.15 then
		return "Manual"
	end
	local a = c.Air
	if a and not a.Micro then
		local live = { spin = a.Spin, flip = a.Flip, grabs = a.Grabs, switch = a.Switch, dir = if a.Switch then -1 else 1,
			uber = if a.Uber then a.Uber.Name else nil, list = a.List, ubers = ubersOf(a) }
		local name = Tricks.AirName(live, c.Stance, true)
		return name
	end
	return ""
end

return Tricks
