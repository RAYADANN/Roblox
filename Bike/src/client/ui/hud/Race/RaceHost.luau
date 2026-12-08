--!nonstrict
-- RaceHost (ui play-race 14.11): wires RunClient.Race (docs/contracts.md «Race» → «RunClient.Race (для ui)») to the
-- race screens. Nil-safe: without RunClient.Race nothing renders.
--   RaceHost.Hud     — countdown (RaceCountdown) + RaceHud while a race is on. Mount in its own layer over the ride
--                      HUD (UiRoot «SnowRace», DisplayOrder 7, hud canvas).
--   RaceHost.Results — the results window on RunClient.Race.Results(RaceFinish). UiRoot «SnowRaceResults».
--   RaceHost.Active() — a race is on (Race.Active() or the player attribute Mode == "Race") → UiRoot hides the normal
--                      Results window for that run.
-- Signals used: Started(info) · Countdown(n) · StateChanged(state) · GatePassed(index, total) ·
--   MissedChanged(missed, gatePos) · Finished(myEntry) · Results(res) · Ended(). Functions: Active, Info, State,
--   NextGate, Respawn, Leave, Queue(pad). Buttons of the results: RACE AGAIN → Race.Queue(lastPad) if present, else
--   GoToPads(lastPad) (back to the pads); FREERIDE → Leave + open PLAY; LOBBY → Leave.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local React = require(ReplicatedStorage:WaitForChild("Packages").React)
local ui = script.Parent.Parent.Parent
local Theme = require(ui.Theme)
local FxClock = require(ui.util.FxClock)
local WindowStore = require(ui.WindowStore)
local WindowContext = require(ui.context.WindowContext)
local useSignal = require(ui.hooks.useSignal)
local R = require(script.Parent.RaceStyle)
local RaceHud = require(script.Parent.RaceHud)
local RaceCountdown = require(script.Parent.RaceCountdown)
local RaceResults = require(script.Parent.RaceResults)

local e = React.createElement

local RaceHost = {}

local function serverNow(): number
	return workspace:GetServerTimeNow()
end

RaceHost.Active = R.Active

local function call(name, ...)
	local api = R.Api()
	if api and api[name] then
		return api[name](...)
	end
	return nil
end

-- builds the RaceHud props from the last info / state
local function build(info, state, gateLocal, finished, now)
	local racers = {}
	for _, r in info.racers or {} do
		racers[r.slot] = r
	end
	local me, list = nil, {}
	local leaderTime = nil
	for _, en in (state and state.entries) or {} do
		local rr = racers[en.slot] or {}
		local row = {
			slot = en.slot,
			place = en.place,
			name = rr.name or ("Rider " .. tostring(en.slot)),
			bot = rr.bot == true,
			me = en.slot == info.slot,
			finished = en.finished,
			dnf = en.dnf,
			gap = en.gap,
			time = en.time,
		}
		table.insert(list, row)
		if row.me then
			me = en
		end
		if en.place == 1 then
			leaderTime = en.time
		end
	end
	if #list == 0 then -- before the first RaceState: the grid in slot order
		for _, r in info.racers or {} do
			table.insert(list, { slot = r.slot, place = r.slot, name = r.name, bot = r.bot, me = r.slot == info.slot, gap = 0 })
		end
	end
	local gates = #(info.gates or {})
	local api = R.Api()
	local t = if finished and finished.time then finished.time
		elseif api and api.Time then api.Time() -- RunClient.Race.Time(): client clock from GO
		elseif info.goTime then math.max(0, now - info.goTime)
		else 0
	return {
		place = me and me.place or info.slot or 1,
		total = math.max(#list, #(info.racers or {})),
		gate = math.max(gateLocal or 0, me and me.gates or 0),
		gates = gates,
		time = t,
		gap = me and me.gap or 0,
		finished = finished ~= nil or (me and me.finished) or false,
		closesIn = if state and (state.closesAt or 0) > 0 then math.max(0, state.closesAt - now) else nil,
		standings = list,
		leaderTime = leaderTime,
	}
end

function RaceHost.Hud(props)
	local info, setInfo = React.useState(nil)
	local state, setState = React.useState(nil)
	local gate, setGate = React.useState(0)
	local missed, setMissed = React.useState(nil)
	local finished, setFinished = React.useState(nil)
	local count, setCount = React.useState(nil)
	local now, setNow = React.useState(serverNow())
	local arrow, setArrow = React.useBinding(0)

	local function reset()
		setInfo(nil)
		setState(nil)
		setGate(0)
		setMissed(nil)
		setFinished(nil)
		setCount(nil)
	end
	useSignal(R.Signal("Started"), function(i)
		reset()
		setInfo(i)
	end)
	useSignal(R.Signal("Countdown"), function(n)
		setCount(n)
		if n == 0 then
			task.delay(1.2, function()
				setCount(function(c)
					return if c == 0 then nil else c
				end)
			end)
		end
	end)
	useSignal(R.Signal("StateChanged"), function(s)
		setState(s)
	end)
	useSignal(R.Signal("GatePassed"), function(index)
		setGate(index)
	end)
	useSignal(R.Signal("MissedChanged", "Missed"), function(m, pos)
		if m then
			local idx = call("NextGate")
			setMissed({ gate = idx or (gate + 1), pos = pos })
		else
			setMissed(nil)
		end
	end)
	useSignal(R.Signal("Finished"), function(entry)
		setFinished(entry or { time = nil })
		setMissed(nil)
	end)
	useSignal(R.Signal("Ended"), reset)

	-- joined mid-way (UI reloaded): take the current info / state from the API
	React.useEffect(function()
		if RaceHost.Active() then
			local i = call("Info")
			if i then
				setInfo(i)
				setState(call("State"))
			end
		end
	end, {})

	-- clock 10 Hz while racing (timer, DNF countdown); arrow every frame while a gate is missed
	React.useEffect(function()
		if not info then
			return nil
		end
		local acc = 0
		return FxClock.add(function(_, dt)
			acc += dt
			if acc >= 0.1 then
				acc = 0
				setNow(serverNow())
			end
		end)
	end, { info })
	React.useEffect(function()
		if not (missed and missed.pos) then
			return nil
		end
		return FxClock.add(function()
			local cam = workspace.CurrentCamera
			if cam then
				local rel = cam.CFrame:PointToObjectSpace(missed.pos)
				setArrow(math.deg(math.atan2(rel.X, -rel.Z)))
			end
		end)
	end, { missed })

	if not info then
		return e(RaceCountdown, { value = count })
	end
	local race = build(info, state, gate, finished, now)
	race.missed = missed
	return e(React.Fragment, nil, {
		Hud = e(RaceHud, { race = race, dw = props.dw, dh = props.dh, tier = props.tier, arrow = arrow }),
		Countdown = e(RaceCountdown, { value = count, riders = race.total, position = UDim2.fromOffset((props.dw or 1280) / 2, (props.dh or 720) * 0.4) }),
	})
end

function RaceHost.Results(props)
	local res, setRes = React.useState(nil)
	local visible, setVisible = React.useState(false)
	local slot, setSlot = React.useState(nil)
	local pad = React.useRef(nil)
	useSignal(R.Signal("Started"), function(i)
		setSlot(i and i.slot)
		pad.current = i and i.pad
	end)
	useSignal(R.Signal("Results", "Result"), function(r)
		local i = call("Info")
		if i and i.slot then
			setSlot(i.slot)
		end
		setRes(r)
		setVisible(true)
	end)
	useSignal(R.Signal("Ended"), function()
		setVisible(false)
	end)
	if not res then
		return nil
	end
	return e(WindowContext.Provider, { value = { accent = Theme.Windows.RaceResults, open = WindowStore.open, close = WindowStore.close } }, {
		[tostring(res.raceId or 0)] = e(RaceResults, {
			result = res,
			mySlot = slot,
			visible = visible,
			onClosed = function()
				setRes(nil)
			end,
			onAgain = function()
				setVisible(false)
				local p = pad.current
				call("Leave")
				if not R.FindRace(p) and p then
					call("Queue", p)
				end
			end,
			onFreeride = function()
				setVisible(false)
				call("Leave")
				task.delay(0.6, function()
					WindowStore.open("Play", { tab = "freeride" })
				end)
			end,
			onLobby = function()
				setVisible(false)
				call("Leave")
			end,
		}),
	})
end

return RaceHost
