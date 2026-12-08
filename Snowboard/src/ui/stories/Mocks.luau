--!nonstrict
-- Mocks (stories): mock player data, run results and leaderboards. Shapes follow RunClient.Store (Data / Entry) and the
-- RunResult of net.zap. No game, no network. Plain data, safe to require from any story.
local Mocks = {}

-- PlayerData of Store.Data; `over` overrides fields
function Mocks.player(over)
	local d = {
		cash = 8420,
		equippedBoard = "Rookie",
		ownedBoards = { "Rookie" },
		unlockedZones = 1,
		vip = false,
		cashX2 = false,
		records = { { zone = 1, bestDistance = 1034, bestTime = 0, finished = false } },
		dailyStreak = 0,
		dailyNextAt = 0, -- 0 = a daily reward is ready
		totalRuns = 7,
		-- v4
		level = 7,
		xp = 260,
		xpNext = 480,
		bestStyle = 5120,
		reviveTokens = 0,
		items = {},
		equipped = {},
		boardCustom = {},
		casePity = { { caseId = "Gear", left = 7, every = 10 }, { caseId = "Style", left = 1, every = 10 }, { caseId = "Secret", left = 4, every = 10 } }, -- v6 (+v7 Secret)
		-- v7 shop
		xpX2 = false,
		starterPack = false,
		bundles = {},
		starts = { 1, 0, 0 }, -- play_unlocks: PEAK Main Line only (a fresh / migrated profile)
		offerEndsAt = 0, -- offers_onboarding: Limited Offer end (unix); stories set os.time() + N, 0 = no offer
	}
	for k, v in over or {} do
		d[k] = v
	end
	return d
end

-- v4: a player with a locker full of things (ids from CosmeticConfig — whatever is in the catalogue)
function Mocks.lockerPlayer(over)
	local C = require(game:GetService("ReplicatedStorage"):WaitForChild("Shared"):WaitForChild("CosmeticConfig"))
	local items, equipped, seen = {}, {}, {}
	for i, it in C.List do
		if i % 3 ~= 0 then
			table.insert(items, it.Id)
			if not seen[it.Slot] and C.SlotKind(it.Slot) ~= "Board" then
				seen[it.Slot] = true
				table.insert(equipped, { slot = it.Slot, id = it.Id })
			end
		end
	end
	local custom = { board = "Rookie", graphic = "", edgeColor = "", bindings = "", sticker = "" }
	for _, it in C.List do
		if it.Slot == "Graphic" and custom.graphic == "" and table.find(items, it.Id) then
			custom.graphic = it.Id
		elseif it.Slot == "Bindings" and custom.bindings == "" and table.find(items, it.Id) then
			custom.bindings = it.Id
		end
	end
	local d = Mocks.player({
		cash = 12400,
		level = 14,
		xp = 610,
		xpNext = 1120,
		ownedBoards = { "Rookie", "Pine", "Glacier" },
		items = items,
		equipped = equipped,
		boardCustom = { custom },
	})
	for k, v in over or {} do
		d[k] = v
	end
	return d
end

-- v4: the run's style / xp on top of a result
function Mocks.withStyle(r, style, combos, crash, xp, kind)
	r.styleScore = style
	r.styleCombos = combos
	r.styleCrash = crash
	r.xp = xp
	if kind then
		r.newRecord = true
		r.recordKind = kind
	end
	return r
end

-- finished clean run with a new best time
function Mocks.finishResult()
	return {
		runId = 1,
		zone = 1,
		finished = true,
		aborted = false,
		distance = 1290,
		time = 83.42,
		maxSpeed = 96,
		newRecord = true,
		recordKind = "Time",
		bones = {},
		tumble = 0,
		airtime = 0,
		flips = 0,
		cashStunts = 0,
		cashCombos = 0,
		cashDistance = 645,
		cashBones = 0,
		cashPickups = 205,
		cashFinish = 300,
		multiplier = 1.2,
		total = 1380,
	}
end

-- crash with 6 broken bones
function Mocks.crashResult()
	local bones = {
		{ bone = "Skull", cash = 96 },
		{ bone = "LeftFemur", cash = 42 },
		{ bone = "RightRadius", cash = 24 },
		{ bone = "Ribs", cash = 28 },
		{ bone = "Spine", cash = 88 },
		{ bone = "LeftAnkle", cash = 18 },
	}
	return {
		runId = 2,
		zone = 1,
		finished = false,
		aborted = false,
		distance = 820,
		time = 41.6,
		maxSpeed = 118,
		newRecord = false,
		bones = bones,
		tumble = 47,
		airtime = 1.4,
		flips = 2,
		cashStunts = 135, -- 47 m·1 + 1.4 s·20 + 2 flips·10 + ... (EconomyConfig.Stunt)
		cashDistance = 410,
		cashBones = 296,
		cashPickups = 60,
		cashFinish = 0,
		multiplier = 1,
		total = 901, -- = 410 + 296 + 135 + 60 + 0
	}
end

-- BoneBroken infos for the popup stack
Mocks.Bones = {
	{ bone = "LeftFemur", name = "Left Femur", cash = 24 },
	{ bone = "Ribs", name = "Ribs", cash = 28 },
	{ bone = "RightRadius", name = "Right Radius", cash = 16 },
	{ bone = "Skull", name = "Skull", cash = 96 },
}

-- RunClient.Stunt events (coder-crash v2): «FLIP x2 +$20», «AIRTIME 1.4s +$28», «TUMBLE 47m +$47»
Mocks.Stunts = {
	{ kind = "Flip", value = 2, cash = 20 },
	{ kind = "Air", value = 1.4, cash = 28 },
	{ kind = "Tumble", value = 47, cash = 47 },
}

-- v4 tricks (contracts v4 Ride signals): a combo chain and its points as it grows
Mocks.Chain = { "Ollie", "Backflip 360", "Near Miss", "Frontside 540 Indy", "Big Air", "50-50 Grind", "Long Carve", "Speed", "Cork 720 Melon", "Near Miss" }
Mocks.ChainPoints = { 100, 450, 100, 700, 200, 380, 150, 80, 900, 100 }

-- combo state after n tricks: points, multiplier = n (max 10), chain
function Mocks.combo(n)
	local pts, chain = 0, {}
	for i = 1, n do
		local k = (i - 1) % #Mocks.Chain + 1
		pts += Mocks.ChainPoints[k]
		table.insert(chain, Mocks.Chain[k])
	end
	return { points = pts, multiplier = math.min(n, 10), timeLeft = 1.7, chain = chain }
end

-- bonus chips (Ride.Trick kind Bonus / Grind)
Mocks.Bonuses = {
	{ name = "Near Miss", points = 100, kind = "Bonus" },
	{ name = "Speed", points = 80, kind = "Bonus" },
	{ name = "Big Air", points = 200, kind = "Bonus" },
	{ name = "Long Carve", points = 150, kind = "Bonus" },
	{ name = "50-50 Grind", points = 380, kind = "Grind" },
}

-- the trick name growing in the air (character attribute Trick), then Ride.Trick Air with the final points
Mocks.AirSteps = { "Ollie", "Backflip", "Backflip 360", "Backflip 540", "Backflip 540 Indy" }
-- v5 (trick-presentation): a long off-axis trick growing in the air: {Trick, Grab, Tweak}
Mocks.LongSteps = {
	{ "Ollie", "", 0 },
	{ "Backside 360", "", 0 },
	{ "Backside Rodeo 540", "", 0 },
	{ "Backside Rodeo 720", "", 0 },
	{ "Backside Rodeo 720 Mute", "Mute", 0.2 },
	{ "Backside Rodeo 720 Mute", "Mute", 0.55 },
	{ "Backside Rodeo 720 Mute Tweak", "Mute", 0.85 },
	{ "Cab Double Rodeo 1080 Indy Method Tweak", "Method", 1 },
}
-- landed tricks for the exclamation tiers (TrickLook.Exclaims): none / NICE / HUGE / MASSIVE / INSANE
Mocks.ExclaimTricks = {
	{ name = "Frontside 180", points = 100, kind = "Air", variety = 1, repeats = 0 },
	{ name = "Backflip 360", points = 380, kind = "Air", variety = 1, repeats = 0 },
	{ name = "Backside 540 Indy Tweak", points = 920, kind = "Air", variety = 0.5, repeats = 1 },
	{ name = "Frontside Cork 720 Mute Tweak", points = 1850, kind = "Air", variety = 1, repeats = 0 },
	{ name = "Superman Backside 360", points = 3150, kind = "Air", variety = 1, repeats = 0 },
}

-- crash after a combo-heavy run: Combos line + best combo; 1,140 + 520 + 296 + 135 + 60 = 2,151
function Mocks.comboResult()
	local r = Mocks.crashResult()
	r.runId = 3
	r.cashCombos = 1140
	r.bestCombo = { points = 2380, multiplier = 6, cash = 714 }
	r.combos = 3
	r.cashDistance = 520
	r.distance = 1040
	r.total = 1140 + 520 + 296 + 135 + 60
	return r
end

-- zone leaderboard: 10 riders, "You" (userId 1) at place 4; finishers show a time, the rest a distance
function Mocks.leaderboard()
	local names = { "SnowKing99", "IceQueen", "Frostbite", "You", "PineRider", "Glacierz", "Avalanche_X", "NoBrakes", "BunnyHop", "Slushie" }
	local list = {}
	for i, n in names do
		local finished = i <= 5
		table.insert(list, {
			userId = if n == "You" then 1 else 1000 + i,
			name = n,
			finished = finished,
			time = if finished then 71.2 + i * 3.7 else 0,
			distance = if finished then 1290 else 1240 - i * 80,
			rank = i,
			style = 52000 - i * 4100,
		})
	end
	return list
end

return Mocks
