--!nonstrict
-- Screens (stories): story factories — each *.story file is one line `return Screens.X(...)`. They show the real UI
-- components on the mock bridge (see mount.luau / MockBridge.luau). No game, players, network or purchases.
local mount = require(script.Parent.mount)
local Mocks = require(script.Parent.Mocks)

local Screens = {}

-- ── windows (Bikes / Shop / Daily / Zones / Settings) through App, like the game ───────────────────────────
function Screens.Window(id: string, args, data, kind: string?)
	return mount.story(kind or "pc", function(env)
		env.Mock.setData(data or Mocks.player())
	end, function(env)
		return env.React.createElement(env.req("App"), { initial = { id = id, args = args } })
	end)
end

-- group-reward (11.11): FREE BIKE window. opts = { claimed, member, canPrompt, configured, claim (press CLAIM after 1 s),
-- equipped } — Mock.group drives Bridge.Group.
function Screens.FreeReward(kind: string?, opts)
	opts = opts or {}
	return mount.story(kind or "pc", function(env)
		local over = {}
		if opts.claimed then
			over.groupReward = true
			over.ownedBikes = { "Rookie", "CrewRider" }
			over.equippedBike = if opts.equipped then "CrewRider" else "Rookie"
		end
		env.Mock.setData(Mocks.player(over))
		local g = env.Mock.group
		g.member = opts.member == true
		g.canPrompt = opts.canPrompt ~= false
		g.configured = opts.configured ~= false
		if opts.claim then
			env.spawn(function()
				task.wait(1)
				env.Bridge.Group.Claim()
			end)
		end
	end, function(env)
		return env.React.createElement(env.req("App"), { initial = { id = "FreeReward", args = {} } })
	end)
end

-- ── results (UiRoot's ResultsHost without the signals) ──────────────────────────────────────────────────────
function Screens.Results(result, data, kind: string?)
	return mount.story(kind or "pc", function(env)
		env.Mock.setData(data or Mocks.player({ records = { { zone = 1, bestDistance = 1034, bestTime = 90.1, finished = true } } }))
	end, function(env)
		local e = env.React.createElement
		local noop = function() end
		return e(env.req("context.WindowContext").Provider, {
			value = { accent = env.req("Theme").Windows.Results, open = noop, close = noop },
		}, {
			Results = e(env.req("windows.Results"), {
				result = result,
				visible = true,
				touch = kind == "phone",
				onClosed = noop,
				onAgain = noop,
				onLobby = noop,
			}),
		})
	end)
end

-- ── lobby HUD (+ App so the tiles open the windows) ─────────────────────────────────────────────────────────
function Screens.Lobby(kind: string?, data)
	return mount.story(kind or "pc", function(env)
		env.Mock.setData(data or Mocks.player()) -- daily ready + enough Cash for zone 2 → both badges
		env.Mock.phase = "Lobby"
	end, function(env)
		local e = env.React.createElement
		local function layer(z, child)
			return e("Frame", { Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1, ZIndex = z }, { Child = child })
		end
		return e(env.React.Fragment, nil, {
			Hud = layer(1, e(env.req("hud.Canvas"), {
				mode = "tall",
				render = function()
					return { Lobby = e(env.req("hud.Lobby"), { phase = "Lobby" }) }
				end,
			})),
			App = layer(5, e(env.req("App"))),
		})
	end)
end

-- ── ride HUD ────────────────────────────────────────────────────────────────────────────────────────────────
-- opts: kind "pc"|"phone", phase ("Riding"), ride {speed, lean, zone, distance, time}, danger 0..1, ghost {delta, prog,
-- ghostProg} (turns «Hide Ghost» off), edge ("Toe"|"Heel"|"Flat"), edgeAngle (°), stance ("Regular"|"Goofy"), switch (bool) (v3: the stance / edge tag), cash, sway, stunts (loop FLIP / CRACK / AIRTIME / TUMBLE popups + live counters) (green only: the arrow and speed breathe), countdown (loop 3-2-1-GO), bones (loop CRACK popups)
-- v2 tricks: combo = n (static meter after n tricks, frozen window), comboLoop (build ×1→×6, then bank | lost per
-- opts.comboEnd = "bank"|"lost"), air (loop the trick name growing in the air + landing opts.landing "Clean"|"Sloppy"),
-- bonuses (loop the 5 bonus chips), demoJump (phone: JUMP charge loop + GRAB label while «airborne»)
-- v5 (trick-presentation): hype = n (static Hype 0..100), hypeLoop (fill → UBER READY → Boost drain), trickLong (long
-- off-axis name growing + tweak bar, lands as a repeat ×0.5 with an exclamation), exclaims (loop the 5 tiers)
-- tutorial 11.11: tutorial = 1..4 (static first-run hint), tutorialLoop (1 → NICE! → … → 3 → gone), device "pad" (gamepad keys)
function Screens.Ride(opts)
	local kind = opts.kind or "pc"
	local touch = kind == "phone"
	local phase = opts.phase or "Riding"
	return mount.story(kind, function(env)
		local Mock = env.Mock
		Mock.setData(Mocks.player())
		Mock.phase = phase
		local ride = { speed = 70, lean = 0, zone = "Green", distance = 1250, time = 38.4, greenHalf = 0.32 }
		for k, v in opts.ride or {} do
			ride[k] = v
		end
		for k, v in ride do
			Mock.ride[k] = v
		end
		Mock.attrs = {
			Danger = opts.danger or 0,
			Edge = opts.edge or "Toe",
			EdgeAngle = opts.edgeAngle or 28,
			Stance = opts.stance or "Regular",
			Switch = opts.switch == true,
			UberWindow = opts.uberWindow == true, -- v6: «UBER — press E» / pulsing UBER button
		}
		Mock.ghost = opts.ghost
		Mock.styleBase = opts.style -- v5: STYLE already banked when the story starts
		if opts.ghost then
			env.req("SettingsStore").set("HideGhost", false) -- v11: the ghost is on by default (kept explicit for the story)
		end
		if opts.combo then
			local c = Mocks.combo(opts.combo)
			Mock.ride.combo = { points = c.points, multiplier = c.multiplier, timeLeft = c.timeLeft }
			env.loop(30, function()
				Mock.Ride.ComboChanged:Fire(c)
			end)
		end
		if opts.comboLoop then
			env.loop(6.5, function()
				Mock.ride.combo = nil
				for n = 1, 6 do
					Mock.Ride.ComboChanged:Fire(Mocks.combo(n))
					task.wait(0.55)
				end
				task.wait(0.6)
				local c = Mocks.combo(6)
				if opts.comboEnd == "lost" then
					Mock.Ride.ComboLost:Fire({ points = c.points, multiplier = c.multiplier })
				else
					-- the HUD adds banked cash itself (useRide st.combos), LiveCash stays
					Mock.Ride.ComboBanked:Fire({ points = c.points, multiplier = c.multiplier, cash = math.floor(c.points * c.multiplier * 0.05), chain = c.chain })
					task.wait(1.6)
					Mock.Run.RunStarted:Fire(1, "Rookie") -- reset the run Cash so the loop does not grow forever
				end
			end)
		end
		if opts.air then
			env.loop(3.6, function()
				Mock.attrs.Airborne = true
				for _, t in Mocks.AirSteps do
					Mock.attrs.Trick = t
					task.wait(0.38)
				end
				Mock.Ride.Trick:Fire({ name = Mocks.AirSteps[#Mocks.AirSteps], points = 1250, kind = "Air" })
				Mock.attrs.Trick = ""
				Mock.attrs.Airborne = false
				Mock.Ride.Landed:Fire({ quality = opts.landing or "Clean" })
			end)
		end
		if opts.hype then
			Mock.attrs.Hype = opts.hype
			Mock.Ride.HypeChanged:Fire({ value = opts.hype, max = 100, uberReady = opts.hype >= 100 })
		end
		if opts.hypeLoop then
			env.loop(8, function()
				Mock.attrs.Boosting = false
				for v = 0, 100, 20 do
					Mock.attrs.Hype = v
					Mock.Ride.HypeChanged:Fire({ value = v, max = 100, uberReady = v >= 100 })
					task.wait(0.6)
				end
				task.wait(2.2)
				Mock.attrs.Boosting = true
				for v = 100, 0, -5 do
					Mock.attrs.Hype = v
					task.wait(0.08)
				end
				Mock.attrs.Boosting = false
				Mock.Ride.HypeChanged:Fire({ value = 0, max = 100, uberReady = false })
			end)
		end
		if opts.trickLong then
			env.loop(5, function()
				Mock.attrs.Airborne = true
				for _, st in Mocks.LongSteps do
					Mock.attrs.Trick, Mock.attrs.Grab, Mock.attrs.Tweak = st[1], st[2], st[3]
					task.wait(0.4)
				end
				local last = Mocks.LongSteps[#Mocks.LongSteps]
				Mock.attrs.Trick, Mock.attrs.Grab, Mock.attrs.Tweak = "", "", 0
				Mock.Ride.Trick:Fire({ name = last[1], points = 2650, kind = "Air", variety = 0.5, repeats = 1 })
				Mock.attrs.Airborne = false
				Mock.Ride.Landed:Fire({ quality = "Clean" })
			end)
		end
		if opts.exclaims then
			env.loop(2.2 * #Mocks.ExclaimTricks, function()
				for _, t in Mocks.ExclaimTricks do
					Mock.Ride.Trick:Fire(t)
					Mock.Ride.Landed:Fire({ quality = "Clean" })
					task.wait(2.2)
				end
			end)
		end
		if opts.bonuses then
			env.loop(3, function()
				for _, b in Mocks.Bonuses do
					Mock.Ride.Trick:Fire(b)
					task.wait(0.45)
				end
			end)
		end
		if opts.demoJump then
			env.spawn(function()
				while true do
					Mock.attrs.Airborne = (os.clock() % 4.4) > 2.2 -- TUCK ↔ GRAB label
					task.wait(0.1)
				end
			end)
		end
		if opts.tutorial then -- tutorial v2: static hint N (1 TURN … 5 UBER frozen, 6 READY)
			Mock.tutorialStep = opts.tutorial
			Mock.tutorialFrozen = opts.tutorial < 6
		end
		if opts.tutorialLoop then -- tutorial v2: the scripted run — freeze + hint, press, ride, next … READY
			env.loop(20, function()
				for step = 1, 6 do
					Mock.attrs.Airborne = step >= 3 and step <= 5
					Mock.setFrozen(step < 6)
					Mock.setTutorial(step)
					task.wait(if step == 6 then 2.6 else 2.2)
					Mock.setFrozen(false)
					Mock.setTutorial(nil)
					task.wait(if step == 2 or step == 1 then 1.2 else 0.5)
				end
				Mock.attrs.Airborne = false
				task.wait(3)
			end)
		end
		Mock.liveCash = opts.cash or 312
		if opts.sway then
			env.spawn(function()
				while true do
					local t = os.clock()
					Mock.ride.lean = 0.16 * math.sin(t * 1.4)
					Mock.ride.speed = 70 + 6 * math.sin(t * 0.7)
					Mock.ride.distance += 1.2
					Mock.ride.time += 1 / 30
					task.wait(1 / 30)
				end
			end)
		end
		if opts.countdown then
			env.loop(5, function()
				for n = 3, 0, -1 do
					Mock.Run.Countdown:Fire(n)
					task.wait(1)
				end
			end)
		end
		if opts.stunts then -- mixed stack: FLIP, CRACK, AIRTIME, TUMBLE (+ the live counters from the character attributes)
			Mock.attrs.CrashTumble, Mock.attrs.CrashAirtime, Mock.attrs.CrashFlips = 47, 1.4, 2
			env.loop(4.2, function()
				Mock.Run.RunStarted:Fire(1, "Rookie")
				Mock.Run.Stunt:Fire(Mocks.Stunts[1])
				task.wait(0.35)
				Mock.Run.BoneBroken:Fire(Mocks.Bones[1])
				task.wait(0.35)
				Mock.Run.Stunt:Fire(Mocks.Stunts[2])
				task.wait(0.35)
				Mock.Run.BoneBroken:Fire(Mocks.Bones[4])
				task.wait(0.35)
				Mock.Run.Stunt:Fire(Mocks.Stunts[3])
			end)
		end
		if opts.bones then
			env.loop(3.8, function()
				Mock.Run.RunStarted:Fire(1, "Rookie") -- clears the previous stack
				for i = 1, opts.bones do
					Mock.Run.BoneBroken:Fire(Mocks.Bones[i])
					task.wait(0.3)
				end
			end)
		end
	end, function(env)
		local e = env.React.createElement
		return e(env.req("hud.Canvas"), {
			mode = "hud",
			render = function(dw, dh, tier, scale)
				return {
					Touch = touch and phase ~= "Crashed" and e(env.req("hud.TouchControls"), { dh = dh, scale = scale, demoJump = opts.demoJump }) or nil,
					Hud = e(env.req("hud.RideHud"), { dw = dw, dh = dh, tier = tier, touch = touch, phase = phase, device = opts.device }),
					Countdown = e(env.req("hud.Countdown")),
					Bones = e(env.req("hud.BonePopups"), { phase = phase, position = UDim2.fromOffset(36, 210) }),
				}
			end,
		})
	end)
end

-- ── leaderboard (SurfaceGui content drawn into a plain frame, shown at 2× of its 585×335 canvas) ────────────────
-- ── v4: crash REVIVE offer (HUD canvas, phase Crashed); loops the 6 s offer. price 0 = FREE REVIVE ──────────
function Screens.Revive(kind: string?, price: number?)
	return mount.story(kind or "pc", function(env)
		env.Mock.setData(Mocks.player())
		env.Mock.phase = "Crashed"
		env.loop(7.5, function()
			env.Mock.Run.ReviveOffered:Fire({ runId = 1, price = price or 9, seconds = 6, expiresAt = os.clock() + 6, revives = 0, token = (price or 9) == 0 })
			task.wait(6)
			env.Mock.Run.ReviveEnded:Fire("Expired")
		end)
	end, function(env)
		local e = env.React.createElement
		return e(env.req("hud.Canvas"), {
			mode = "hud",
			render = function(dw, dh)
				return {
					Bones = e(env.req("hud.BonePopups"), { phase = "Crashed", position = UDim2.fromOffset(36, 210) }),
					Revive = e(env.req("hud.ReviveOffer"), { dw = dw, dh = dh, touch = kind == "phone" }),
				}
			end,
		})
	end)
end

-- ── v4: level-up popup (toast layer); loops two level-ups (cash only, then cash + items) ─────────────────────
function Screens.LevelUp(kind: string?)
	return mount.story(kind or "pc", function(env)
		env.Mock.setData(Mocks.player())
		local C = env.Bridge.Cfg.Cosmetics
		local Lv = env.Bridge.Cfg.Level
		-- the first level that gives items
		local withItems = 10
		for l = 2, 50 do
			if #C.LevelItems(l) > 0 then
				withItems = l
				break
			end
		end
		env.loop(8, function()
			local r = Lv.RewardFor(withItems)
			env.Mock.Run.LevelUp:Fire({ level = withItems, cash = r.Cash, items = r.Items })
			local r2 = Lv.RewardFor(12)
			env.Mock.Run.LevelUp:Fire({ level = 12, cash = r2.Cash, items = r2.Items })
		end)
	end, function(env)
		local e = env.React.createElement
		return e(env.req("hud.Canvas"), {
			mode = "hud",
			render = function()
				return { LevelUp = e(env.req("hud.LevelUp")) }
			end,
		})
	end)
end

-- ── v4: case roulette (imperative, drawn into the stage); replays every `period` s ──────────────────────────
function Screens.CaseOpening(caseId: string, count: number, kind: string?, forceRarity: string?)
	return mount.story(kind or "pc", function(env)
		env.Mock.setData(Mocks.player())
		env.Mock.forceRarity = forceRarity -- v7: e.g. "Secret" → the (best) item is of this rarity
	end, function(env)
		return function(stage)
			local CaseOpening = env.req("CaseOpening")
			local running = true
			local promise
			env.spawn(function()
				local seed = 7
				while running do
					seed += 1
					local done = false
					promise = CaseOpening.Play(env.Mock.caseResult(caseId, count, seed), function()
						done = true
					end, { parent = stage })
					while running and not done do
						task.wait(0.2)
					end
					task.wait(1)
				end
			end)
			return function()
				running = false
				if promise then
					promise:cancel()
				end
			end
		end
	end)
end

function Screens.LeaderBoard(entries)
	return mount.story("board", function(env)
		if entries then
			env.Mock.setLeaderboard(1, entries)
			env.Mock.setLeaderboard(2, entries)
		end
		env.Mock.setData(Mocks.player())
	end, function(env)
		return function(stage)
			local host = Instance.new("Frame")
			host.Name = "LeaderBoardFrame"
			host.Size = UDim2.fromOffset(585, 335)
			host.BackgroundTransparency = 1
			local sc = Instance.new("UIScale")
			sc.Scale = 2
			sc.Parent = host
			host.Parent = stage
			local stop = env.req("world.LeaderBoard").Start(stage, host)
			return function()
				stop()
				host:Destroy()
			end
		end
	end)
end


-- ── v10 music player: lobby HUD + full player (top right) / ride HUD + touch + quests + compact player ──────
-- opts: kind "pc"|"phone", ride (bool), paused, volume (bool: the volume slider open), cycle (Next every 4 s → the
-- «NOW PLAYING» chip), noMusic. The Roblox top bar is faked: 2 dark buttons top left, TopbarInset = x 116.. right edge.
function Screens.Music(opts)
	local kind = opts.kind or "pc"
	local touch = kind == "phone"
	local phase = if opts.ride then "Riding" else "Lobby"
	return mount.story(kind, function(env)
		local Mock = env.Mock
		Mock.setData(Mocks.player())
		Mock.phase = phase
		Mock.music.paused = opts.paused == true
		Mock.music.on = not opts.noMusic
		Mock.liveCash = 312
		Mock.attrs = { Danger = 0, Edge = "Toe", EdgeAngle = 28, Stance = "Regular" }
		for k, v in { speed = 70, lean = 0, zone = "Green", distance = 1250, time = 38.4, greenHalf = 0.32 } do
			Mock.ride[k] = v
		end
		if opts.cycle then
			env.loop(4, function()
				task.wait(1)
				Mock.Music.Next()
			end)
		end
	end, function(env)
		local e = env.React.createElement
		local size = if touch then Vector2.new(844, 390) else Vector2.new(1920, 1080)
		local topbar = Rect.new(116, 0, size.X, 58)
		local function layer(z, child)
			return e("Frame", { Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1, ZIndex = z }, { Child = child })
		end
		local fake = {}
		for i = 1, 2 do -- stand-ins for the Roblox top-bar buttons (menu, chat): 44 px, 12 px from the edge
			fake["Rbx" .. i] = e("Frame", {
				Size = UDim2.fromOffset(44, 44),
				Position = UDim2.fromOffset(12 + (i - 1) * 52, 12),
				BackgroundColor3 = Color3.fromRGB(18, 18, 22),
				BackgroundTransparency = 0.3,
				ZIndex = 50,
			}, { C = e("UICorner", { CornerRadius = UDim.new(1, 0) }) })
		end
		local Quests = require(script.Parent.ProgressionStories)
		return e(env.React.Fragment, nil, {
			Hud = layer(1, if opts.ride
				then e(env.req("hud.Canvas"), {
					mode = "hud",
					render = function(dw, dh, tier, scale)
						return {
							Touch = touch and e(env.req("hud.TouchControls"), { dh = dh, scale = scale }) or nil,
							Hud = e(env.req("hud.RideHud"), { dw = dw, dh = dh, tier = tier, touch = touch, phase = phase }),
							List = e(env.req("hud.QuestList"), {
								quests = Quests.Quests(),
								compact = true,
								maxRows = if touch then 1 else 3,
								width = if touch then 200 else 250,
								position = if touch then UDim2.fromOffset(dw - 90, 18) else UDim2.fromOffset(dw - 16, dh * 0.5),
								anchor = if touch then Vector2.new(1, 0) else Vector2.new(1, 0.5),
							}),
						}
					end,
				})
				else e(env.req("hud.Canvas"), {
					mode = "tall",
					render = function()
						return { Lobby = e(env.req("hud.Lobby"), { phase = "Lobby" }) }
					end,
				})),
			Music = layer(2, e(env.req("hud.Canvas"), {
				mode = "hud",
				render = function(dw, dh, tier, scale)
					return {
						Music = e(env.req("hud.MusicPlayer"), {
							dw = dw,
							dh = dh,
							scale = scale,
							touch = touch,
							phase = phase,
							topbar = topbar,
							demoVolume = opts.volume,
						}),
					}
				end,
			})),
			Topbar = layer(3, e("Frame", { Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1 }, fake)),
		})
	end)
end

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

return Screens
