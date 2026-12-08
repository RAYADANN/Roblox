
-- ── ui play-race (14.11): PLAY v2 (variants A / B / C + RACE tab) and the race screens ──────────────────────────
-- Mock race data in the shapes of docs/contracts.md «Race» (RaceStart racers, RaceState entries, RaceFinish).
Screens.RaceMock = {}
local BOTS = { "TurboTaco", "Shredder99", "MudRunner", "xX_Flip_Xx", "PedalPusher", "SkyHopper", "DirtDiva", "RampRat", "KickerKid" }

-- n riders, me in slot `me`; places: me at `place`, the others in slot order around me
function Screens.RaceMock.state(n: number, me: number, place: number, opts)
	opts = opts or {}
	local racers, entries = {}, {}
	local order = {}
	for s = 1, n do
		if s ~= me then
			table.insert(order, s)
		end
	end
	table.insert(order, place, me)
	for p, s in order do
		local isMe = s == me
		table.insert(racers, { slot = s, userId = if isMe then 1 else 0, name = if isMe then "Daniil" else BOTS[(s - 1) % #BOTS + 1], bot = not isMe and s % 3 ~= 0, bikeId = "Rookie" })
		local fin = opts.finishedTop and p <= opts.finishedTop
		table.insert(entries, {
			slot = s,
			place = p,
			gates = if fin then 8 else math.max(0, (opts.gate or 3) + (place - p)),
			finished = fin or false,
			dnf = opts.dnf ~= nil and p == n and opts.dnf,
			time = if fin then 78.4 + p * 2.3 else 0,
			gap = (p - 1) * 1.37,
			progress = 0.4,
		})
	end
	table.sort(racers, function(a, b)
		return a.slot < b.slot
	end)
	return racers, entries
end

-- RaceHud on the hud canvas. opts = { riders, me, place, gate, gates, time, missed (gate n), arrow (deg), closesIn,
-- finishedTop, countdown (loop 3-2-1-GO under the HUD) }
function Screens.RaceHud(kind: string?, opts)
	opts = opts or {}
	return mount.story(kind or "pc", function(env)
		env.Mock.setData(Mocks.player())
		env.Mock.phase = "Riding"
	end, function(env)
		local e = env.React.createElement
		local RaceHud = env.req("hud.Race.RaceHud")
		local n = opts.riders or 6
		local racers, entries = Screens.RaceMock.state(n, opts.me or 2, opts.place or 2, opts)
		local names = {}
		for _, r in racers do
			names[r.slot] = r
		end
		local list = {}
		for _, en in entries do
			local r = names[en.slot]
			table.insert(list, { slot = en.slot, place = en.place, name = r.name, bot = r.bot, me = en.slot == (opts.me or 2), finished = en.finished, dnf = en.dnf, gap = en.gap, time = en.time })
		end
		local race = {
			place = opts.place or 2,
			total = n,
			gate = opts.gate or 3,
			gates = opts.gates or 8,
			time = opts.time or 37.6,
			gap = ((opts.place or 2) - 1) * 1.37,
			closesIn = opts.closesIn,
			finished = opts.finished,
			standings = list,
			missed = opts.missed and { gate = opts.missed } or nil,
		}
		local function Spin()
			local a, set = env.React.useBinding(opts.arrow or -35)
			env.React.useEffect(function()
				if not opts.spinArrow then
					return nil
				end
				local alive = true
				task.spawn(function()
					local t = 0
					while alive do
						t += task.wait()
						set(math.sin(t * 0.8) * 120)
					end
				end)
				return function()
					alive = false
				end
			end, {})
			return e(env.req("hud.Canvas"), {
				mode = "hud",
				render = function(dw, dh, tier)
					return { Hud = e(RaceHud, { race = race, dw = dw, dh = dh, tier = tier, arrow = a }) }
				end,
			})
		end
		return e(Spin)
	end)
end

-- 3 · 2 · 1 · GO! in a loop (1 s per step, 2 s pause)
function Screens.RaceCountdown(kind: string?)
	return mount.story(kind or "pc", function(env)
		env.Mock.setData(Mocks.player())
	end, function(env)
		local e = env.React.createElement
		local RaceCountdown = env.req("hud.Race.RaceCountdown")
		local function Loop()
			local v, setV = env.React.useState(3)
			env.React.useEffect(function()
				local alive = true
				task.spawn(function()
					while alive do
						for _, n in { 3, 2, 1, 0 } do
							if not alive then
								return
							end
							setV(n)
							task.wait(1)
						end
						setV(nil)
						task.wait(1.6)
					end
				end)
				return function()
					alive = false
				end
			end, {})
			return e(env.req("hud.Canvas"), {
				mode = "hud",
				render = function(dw, dh)
					return { C = e(RaceCountdown, { value = v, riders = 6, position = UDim2.fromOffset(dw / 2, dh * 0.4) }) }
				end,
			})
		end
		return e(Loop)
	end)
end

-- race results window. opts = { riders, place (mine), dnf (bool: I did not finish), newBest }
function Screens.RaceResults(kind: string?, opts)
	opts = opts or {}
	return mount.story(kind or "pc", function(env)
		env.Mock.setData(Mocks.player())
	end, function(env)
		local e = env.React.createElement
		local noop = function() end
		local n = opts.riders or 6
		local me = 1
		local racers, entries = Screens.RaceMock.state(n, me, opts.place or 1, { finishedTop = if opts.dnf then n - 1 else n })
		local cash = { 1500, 1000, 700, 300, 300, 300, 300, 300, 300, 300 }
		local results = {}
		for _, en in entries do
			local r
			for _, x in racers do
				if x.slot == en.slot then
					r = x
				end
			end
			local fin = en.finished and not (opts.dnf and en.slot == me)
			table.insert(results, {
				slot = en.slot,
				place = en.place,
				userId = r.userId,
				name = r.name,
				bot = r.bot,
				finished = fin,
				time = if fin then en.time else 0,
				cash = if fin then cash[en.place] else 0,
				xp = if fin then 120 - en.place * 10 else 10,
				trickBonus = if en.slot == me and fin then 320 else 0,
			})
		end
		local res = { raceId = 7, results = results, myCash = 1820, myXp = 110, bestTime = 76.9, newBest = opts.newBest == true }
		return e(env.req("context.WindowContext").Provider, {
			value = { accent = env.req("Theme").Windows.RaceResults, open = noop, close = noop },
		}, {
			R = e(env.req("hud.Race.RaceResults"), {
				result = res,
				mySlot = me,
				visible = true,
				onClosed = noop,
				onAgain = noop,
				onFreeride = noop,
				onLobby = noop,
			}),
		})
	end)
end

-- the pad signs (world/RacePads.Sign) in their states, side by side on the stage
function Screens.RacePads(kind: string?)
	return mount.story(kind or "pc", function(env)
		env.Mock.setData(Mocks.player())
	end, function(env)
		local e = env.React.createElement
		local Sign = env.req("world.RacePads").Sign
		local states = {
			{ label = "QUICK RACE", count = 0, max = 6 },
			{ label = "QUICK RACE", count = 2, max = 6, secs = 3, mine = true },
			{ label = "BIG RACE", count = 4, max = 10, secs = 9 },
			{ label = "QUICK RACE", count = 6, max = 6, secs = 1 },
		}
		local kids = {}
		for i, s in states do
			local p = table.clone(s)
			p.position = UDim2.fromOffset(60 + ((i - 1) % 2) * 520, 80 + math.floor((i - 1) / 2) * 260)
			kids["S" .. i] = e(Sign, p)
		end
		return e("Frame", { Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1 }, kids)
	end)
end
