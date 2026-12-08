--!nonstrict
-- useRide (Snowboard ui 09.11): live numbers of the ride as React BINDINGS (one FxClock job, no re-render per frame).
--   speed (studs/s), lean (−1..1), zone ("Green"|"Yellow"|"Red"), dist (studs), time (s), cash (Cash so far, incl.
--   broken bones), prog / ghostProg (0..1 of the zone track, −1 = unknown), delta (s vs the best-run ghost: < 0 ahead,
--   > 0 behind, nil = no ghost), green (half-width of the green zone for this board, = Ride Balance.GreenHalf),
--   danger (0..1), v3: edge ("Heel"|"Toe"|"Flat"), edgeAngle (°), stance ("Regular"|"Goofy"), switch (bool) — character
--   attributes Edge / EdgeAngle / Stance / Switch set by coder-ride.
-- Ghost delta: the ghost model (workspace.RideGhost, coder-ride) is projected on the zone's TrackNode line with a second
-- Ride.Track; both progress histories give «when did the other one pass this distance».
-- v2 (10.11): cash also counts banked combos (Ride.ComboBanked.cash) like the bones — RunClient.LiveCash() is distance +
-- pickups; if coder-systems starts counting combos in LiveCash, drop st.combos here.
-- Props: none. Returns b (bindings), ev (event state: boneCash, boardId, zone).
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local React = require(ReplicatedStorage:WaitForChild("Packages").React)
local ui = script.Parent.Parent
local Bridge = require(ui.Bridge)
local FxClock = require(ui.util.FxClock)
local useSignal = require(ui.hooks.useSignal)

local RideCfg = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("RideConfig"))

local function firstAt(hist, d): number?
	-- hist = { {t, d}, … } with d non-decreasing → time of the first sample with d ≥ given
	local lo, hi = 1, #hist
	if hi == 0 or hist[hi][2] < d then
		return nil
	end
	while lo < hi do
		local mid = (lo + hi) // 2
		if hist[mid][2] >= d then
			hi = mid
		else
			lo = mid + 1
		end
	end
	return hist[lo][1]
end

local function useRide()
	local speed, setSpeed = React.useBinding(0)
	local lean, setLean = React.useBinding(0)
	local zone, setZone = React.useBinding("Green")
	local dist, setDist = React.useBinding(0)
	local time, setTime = React.useBinding(0)
	local cash, setCash = React.useBinding(0)
	local prog, setProg = React.useBinding(-1)
	local gprog, setGprog = React.useBinding(-1)
	local delta, setDelta = React.useBinding(nil :: number?)
	local green, setGreen = React.useBinding(RideCfg.GreenHalf)
	local danger, setDanger = React.useBinding(0)
	local edge, setEdge = React.useBinding("Flat")
	local edgeAngle, setEdgeAngle = React.useBinding(0)
	local stance, setStance = React.useBinding("Regular")
	local switch, setSwitch = React.useBinding(false)
	local style, setStyle = React.useBinding(0) -- v5: STYLE of the run so far = Σ banked (points × multiplier), as the server
	local st = React.useRef({ bones = 0, combos = 0, style = 0, track = nil, gtrack = nil, my = {}, gh = {}, len = 0 }).current

	local function reset(zoneId: number?, boardId: string?)
		st.bones = 0
		st.combos = 0
		st.style = 0
		st.seeded = false
		setStyle(0)
		st.my, st.gh = {}, {}
		st.track, st.gtrack, st.len = nil, nil, 0
		local stab = 1
		if boardId then
			local b = Bridge.Cfg.Boards.ById[boardId]
			stab = b and b.Stability or 1
		end
		setGreen(math.min(RideCfg.GreenHalf * stab, RideCfg.YellowHalf - 0.05))
		local Ride = Bridge.Ride
		local char = Bridge.Player and Bridge.Player.Character
		local root = char and char:FindFirstChild("HumanoidRootPart")
		if zoneId and Ride and Ride.Track and root then
			local ok1, t1 = pcall(Ride.Track.new, zoneId, root.Position, root.CFrame.LookVector, { char })
			local ok2, t2 = pcall(Ride.Track.new, zoneId, root.Position, root.CFrame.LookVector, { char })
			if ok1 and ok2 then
				st.track, st.gtrack = t1, t2
				st.len = t1:Length()
			end
		end
	end

	useSignal(Bridge.Run.RunStarted, function(zoneId, boardId)
		reset(zoneId, boardId)
	end)
	useSignal(Bridge.Run.BoneBroken, function(info)
		st.bones += info.cash or 0
	end)
	useSignal(Bridge.Ride and Bridge.Ride.ComboBanked, function(b)
		if type(b) == "table" and type(b.cash) == "number" then
			st.combos += b.cash
		end
		if type(b) == "table" and type(b.points) == "number" then
			st.style += math.floor(b.points * (tonumber(b.multiplier) or 1) + 0.5)
			setStyle(st.style) -- final number comes from RunResult.styleScore (crash style is added by the server)
		end
	end)

	React.useEffect(function()
		return FxClock.add(function()
			local Ride = Bridge.Ride
			if not Ride then
				return
			end
			local s = Ride.GetState()
			local phase = Bridge.Run.Phase()
			if phase ~= "Riding" and phase ~= "Crashed" then
				return
			end
			if s.active or phase == "Riding" then
				setSpeed(s.speed)
				setLean(s.lean)
				setZone(s.zone)
				if s.greenHalf then
					setGreen(s.greenHalf)
				end
				local ch = Bridge.Player and Bridge.Player.Character
				local d = ch and ch:GetAttribute("Danger")
				setDanger(math.clamp(if type(d) == "number" then d else (s.danger or 0), 0, 1))
				local ed = ch and ch:GetAttribute("Edge")
				setEdge(if ed == "Heel" or ed == "Toe" then ed else "Flat")
				local ea = ch and ch:GetAttribute("EdgeAngle")
				setEdgeAngle(if type(ea) == "number" then math.floor(math.abs(ea) + 0.5) else 0)
				local sn = ch and ch:GetAttribute("Stance")
				setStance(if sn == "Goofy" then "Goofy" else "Regular")
				setSwitch(ch ~= nil and ch:GetAttribute("Switch") == true)
			elseif phase == "Crashed" then
				setDanger(0)
			end
			if s.distance > 0 or s.time > 0 then
				setDist(s.distance)
				setTime(s.time)
			end
			setCash(Bridge.Run.LiveCash() + st.bones + st.combos)
			local ov = Bridge.StoryOverride -- stories only (nil in the game): fixed ghost / progress values
			if ov then
				local o = ov()
				if o.styleBase and not st.seeded then -- stories only: start with some STYLE banked
					st.seeded = true
					st.style = o.styleBase
					setStyle(st.style)
				end
				setProg(o.prog or -1)
				setGprog(o.ghostProg or -1)
				setDelta(o.delta)
				return
			end
			-- progress + ghost
			if st.len > 1 then
				setProg(math.clamp(s.distance / st.len, 0, 1))
			else
				setProg(-1)
			end
			local g = workspace:FindFirstChild("RideGhost")
			local groot = g and g:FindFirstChild("HumanoidRootPart")
			if not (groot and st.gtrack and s.active) then
				if not groot then
					setDelta(nil)
					setGprog(-1)
				end
				return
			end
			local t = s.time
			local dm = s.distance
			local dg = st.gtrack:Progress(groot.Position)
			local my, gh = st.my, st.gh
			if #my == 0 or my[#my][2] < dm then
				table.insert(my, { t, dm })
			end
			if #gh == 0 or gh[#gh][2] < dg then
				table.insert(gh, { t, dg })
			end
			setGprog(if st.len > 1 then math.clamp(dg / st.len, 0, 1) else -1)
			if t < 1.5 then
				setDelta(0)
				return
			end
			if dg >= dm then
				local tg = firstAt(gh, dm)
				setDelta(tg and (t - tg) or nil) -- behind: the ghost passed here tg seconds ago
			else
				local tm = firstAt(my, dg)
				setDelta(tm and -(t - tm) or nil) -- ahead
			end
		end)
	end, {})

	return {
		speed = speed,
		lean = lean,
		zone = zone,
		dist = dist,
		time = time,
		cash = cash,
		prog = prog,
		ghostProg = gprog,
		delta = delta,
		green = green,
		danger = danger,
		edge = edge,
		edgeAngle = edgeAngle,
		stance = stance,
		switch = switch,
		style = style,
	}
end

return useRide
