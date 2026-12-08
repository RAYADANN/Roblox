--!nonstrict
-- MockBridge (stories): drop-in for ui/Bridge in the Hoarcekat clone of the UI. Same shape as the real Bridge
-- (Run / Store / Ride / Cfg / Player + Mph / Meters / Data / Cash / Daily / BestZone), but no network, no RunClient, no
-- Ride, no LocalPlayer. mount.env() clones this module over `Bridge` inside the cloned UI folder, so it must be
-- self-contained (no script.Parent requires). The story drives it through Bridge.Mock:
--   Mock.setData(data) · Mock.setPhase(p) · Mock.ride (GetState table) · Mock.attrs (character attributes, e.g. Danger)
--   Mock.ghost = { delta, prog, ghostProg } · Mock.Ride (Trick / ComboChanged / ComboBanked / ComboLost / Landed signals) · Mock.setLeaderboard(zone, entries) · Mock.spawn(fn) (cancelled on destroy)
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Signal = require(ReplicatedStorage:WaitForChild("Packages"):WaitForChild("Signal"))
local Shared = ReplicatedStorage:WaitForChild("Shared")

local Cfg = {
	Bikes = require(Shared:WaitForChild("BikeConfig")),
	Economy = require(Shared:WaitForChild("EconomyConfig")),
	Run = require(Shared:WaitForChild("RunConfig")),
	Bones = require(Shared:WaitForChild("BoneConfig")),
	Cosmetics = require(Shared:WaitForChild("CosmeticConfig")), -- v4
	Level = require(Shared:WaitForChild("LevelConfig")),
	Play = require(Shared:WaitForChild("PlayConfig")), -- play-menu
	-- v7 shop (Монетизация v5, coder-systems): Robux products, bundles, weekly showcase, cases with chances
	Products = require(Shared:WaitForChild("ProductConfig")),
	Bundles = require(Shared:WaitForChild("BundleConfig")),
	Weekly = require(Shared:WaitForChild("WeeklyConfig")),
	Cases = require(Shared:WaitForChild("CaseConfig")),
}

-- ui play-race (14.11): RaceConfig if coder-systems has written it, else MOCK numbers (stories only, not the game's)
do
	local m = Shared:FindFirstChild("RaceConfig")
	local ok, c = false, nil
	if m then
		ok, c = pcall(require, m)
	end
	Cfg.Race = if ok and c then c else {
		Pads = { { Id = "Quick", Label = "QUICK RACE", Size = 6 }, { Id = "Big", Label = "BIG RACE", Size = 10 } },
		MinRiders = 4,
		Gates = 8,
		Rewards = { { Cash = 1500, XP = 120 }, { Cash = 1000, XP = 90 }, { Cash = 700, XP = 70 }, { From = 4, Cash = 300, XP = 40 } },
	}
end

local Bridge = {}
local Mock = { phase = "Lobby", liveCash = 0, attrs = {}, threads = {}, ghost = nil }
Bridge.Mock = Mock

-- ── Store ──────────────────────────────────────────────────────────────────────────────────────────────────
local Store = {
	Data = nil,
	Leaderboards = {},
	DataChanged = Signal.new(),
	LeaderboardChanged = Signal.new(),
	ShopReply = Signal.new(),
}
function Store.Record(zone)
	local d = Store.Data
	if d then
		for _, r in d.records do
			if r.zone == zone then
				return r
			end
		end
	end
	return nil
end
-- v6: opens until the guaranteed Epic+ (1 = the next one), period; nil = no data (like RunClient.Store.CasePity)
function Store.CasePity(caseId)
	for _, p in (Store.Data and Store.Data.casePity) or {} do
		if p.caseId == caseId then
			return p.left, p.every
		end
	end
	return nil, nil
end
function Store.Owns(id)
	return Store.Data ~= nil and table.find(Store.Data.ownedBikes, id) ~= nil
end
-- v4 (coder-systems v3 Store API)
Store.LevelUp = Signal.new()
Store.CaseResult = Signal.new()
Store.PodiumChanged = Signal.new()
function Store.OwnsItem(id)
	return Store.Data ~= nil and table.find(Store.Data.items or {}, id) ~= nil
end
function Store.EquippedIn(slot)
	for _, q in (Store.Data and Store.Data.equipped) or {} do
		if q.slot == slot then
			return q.id
		end
	end
	return ""
end
function Store.BikeCustom(bikeId)
	for _, c in (Store.Data and Store.Data.bikeCustom) or {} do
		if c.bike == bikeId then
			return c
		end
	end
	return { bike = bikeId, graphic = "", edgeColor = "", bindings = "", sticker = "" }
end
function Store.Unlocked(zone)
	return (Cfg.Economy.FreeZones or {})[zone] == true or zone == 1 or (Store.Data ~= nil and zone <= Store.Data.unlockedZones)
end
-- play_unlocks: same rules as RunClient.Store (starts[zone] = opened starts, in EconomyConfig.StartUnlocks order)
function Store.StartsOpen(zone)
	local d = Store.Data
	local n = d and d.starts and d.starts[zone]
	return math.max(n or 0, Cfg.Economy.DefaultStarts(zone))
end
function Store.StartOpen(zone, line)
	return Store.Unlocked(zone) and Cfg.Economy.StartOpen(zone, line, Store.StartsOpen(zone))
end
Bridge.Store = Store

function Mock.setData(d)
	Store.Data = d
	Store.DataChanged:Fire(d)
end
function Mock.setLeaderboard(zone, entries)
	Store.Leaderboards[zone] = entries
	Store.LeaderboardChanged:Fire(zone, entries)
end
function Mock.setPhase(p)
	Mock.phase = p
	Bridge.Run.PhaseChanged:Fire(p)
end
function Mock.spawn(fn)
	local th = task.spawn(fn)
	table.insert(Mock.threads, th)
	return th
end
function Mock.destroy()
	for _, th in Mock.threads do
		pcall(task.cancel, th)
	end
	Mock.threads = {}
end

local function patch(fields)
	local d = table.clone(Store.Data)
	for k, v in fields do
		d[k] = v
	end
	Mock.setData(d)
end

-- ── Run (RunClient) ────────────────────────────────────────────────────────────────────────────────────────
local Run = {
	PhaseChanged = Signal.new(),
	Countdown = Signal.new(),
	RunStarted = Signal.new(),
	BoneBroken = Signal.new(),
	Stunt = Signal.new(),
	PickupTaken = Signal.new(),
	Result = Signal.new(),
	ZoneLocked = Signal.new(),
	OffTrack = Signal.new(),
	LeaderboardChanged = Store.LeaderboardChanged,
	Store = Store,
}
function Run.Phase()
	return Mock.phase
end
function Run.LiveCash()
	return Mock.liveCash
end
function Run.SetResultsUi() end
function Run.RequestRun() end
function Run.Again() end
-- play-menu
Run.PlayFailed = Signal.new()
Run.StartLocked = Signal.new() -- play_unlocks
Run.LastStartChanged = Signal.new()
Mock.lastStart = { zone = 1, line = "Center" }
function Run.PlayStart(zone, line)
	Mock.lastStart = { zone = zone, line = line or "Center" }
	Run.LastStartChanged:Fire(zone, Mock.lastStart.line)
	return true
end
function Run.QuickPlay()
	return Run.PlayStart(Mock.lastStart.zone, Mock.lastStart.line)
end
function Run.LastStart()
	return Mock.lastStart.zone, Mock.lastStart.line
end
function Run.Leave() end
function Run.Restart() end
function Run.Dev() end
function Run.Leaderboard(zone)
	return Store.Leaderboards[zone] or {}
end
-- purchases change the MOCK copy only (so BUY / EQUIP / CLAIM can be clicked in a story)
function Run.BuyBike(id)
	local b = Cfg.Bikes.ById[id]
	local d = Store.Data
	if not (b and d) then
		return
	end
	if d.cash < b.Price then
		Store.ShopReply:Fire({ action = "BuyBike", ok = false, error = "NoCash", id = id, amount = b.Price - d.cash })
		return
	end
	local owned = table.clone(d.ownedBikes)
	table.insert(owned, id)
	patch({ cash = d.cash - b.Price, ownedBikes = owned })
	Store.ShopReply:Fire({ action = "BuyBike", ok = true, id = id })
end
function Run.EquipBike(id)
	patch({ equippedBike = id })
end
function Run.UnlockZone(zone)
	local d = Store.Data
	local z = Cfg.Economy.Zones[zone]
	if d and z and d.cash >= z.Price then
		patch({ cash = d.cash - z.Price, unlockedZones = zone })
		Store.ShopReply:Fire({ action = "UnlockZone", ok = true, id = tostring(zone) })
	end
end
-- play_unlocks: the mock server — same checks as EconomyService (order / level / Cash), click UNLOCK in a story
function Run.UnlockStart(zone, line)
	local d = Store.Data
	local list = Cfg.Economy.StartUnlocks[zone]
	local i = Cfg.Economy.StartIndex(zone, line)
	local id = ("%d:%s"):format(zone, line)
	if not (d and list and i) then
		return
	end
	local s = list[i]
	local opened = if Store.Unlocked(zone) then Store.StartsOpen(zone) else 0
	if i ~= opened + 1 then
		Store.ShopReply:Fire({ action = "UnlockStart", ok = false, error = "Locked", id = id })
	elseif d.level < (s.Level or 1) then
		Store.ShopReply:Fire({ action = "UnlockStart", ok = false, error = "LevelLow", id = id, amount = s.Level })
	elseif d.cash < s.Price then
		Store.ShopReply:Fire({ action = "UnlockStart", ok = false, error = "NoCash", id = id, amount = s.Price - d.cash })
	else
		local starts = table.clone(d.starts or {})
		starts[zone] = i
		patch({ cash = d.cash - s.Price, starts = starts, unlockedZones = if i == 1 then math.max(d.unlockedZones, zone) else d.unlockedZones })
		Store.ShopReply:Fire({ action = "UnlockStart", ok = true, id = id, amount = s.Price })
	end
end
function Run.ClaimDaily()
	local d = Store.Data
	if d then
		local day = Bridge.Daily().day
		local amount = Cfg.Economy.Daily.Rewards[day] or 0
		patch({ cash = d.cash + amount, dailyStreak = d.dailyStreak + 1, dailyNextAt = os.time() + Cfg.Economy.Daily.CooldownHours * 3600 })
		Store.ShopReply:Fire({ action = "ClaimDaily", ok = true, amount = amount })
	end
end
-- ── v4: revive / levels / customization / cases (mock: change the copy only) ───────────────────────────────
Run.ReviveOffered = Signal.new()
Run.ReviveEnded = Signal.new()
Run.Revived = Signal.new()
Run.LevelUp = Store.LevelUp
Run.CaseOpened = Store.CaseResult
Run.PodiumChanged = Store.PodiumChanged
function Run.Revive()
	Mock.spawn(function()
		task.wait(0.8)
		Run.ReviveEnded:Fire("Revived")
	end)
	return true
end
function Run.DeclineRevive()
	Run.ReviveEnded:Fire("Declined")
end
local Cos = Cfg.Cosmetics
function Run.BuyItem(id)
	local it, d = Cos.ById[id], Store.Data
	if not (it and d) then
		return
	end
	local items = table.clone(d.items or {})
	if not table.find(items, id) then
		table.insert(items, id)
	end
	patch({ cash = d.cash - (if it.Source == "Shop" then it.Cash or 0 else 0), items = items })
	Store.ShopReply:Fire({ action = "BuyItem", ok = true, id = id })
end
function Run.EquipItem(id)
	local it, d = Cos.ById[id], Store.Data
	if not (it and d) then
		return
	end
	local eq = {}
	for _, q in d.equipped or {} do
		if q.slot ~= it.Slot then
			table.insert(eq, q)
		end
	end
	table.insert(eq, { slot = it.Slot, id = id })
	patch({ equipped = eq })
	Store.ShopReply:Fire({ action = "EquipItem", ok = true, id = id })
end
function Run.UnequipSlot(slot)
	local d = Store.Data
	local eq = {}
	for _, q in (d and d.equipped) or {} do
		if q.slot ~= slot then
			table.insert(eq, q)
		end
	end
	patch({ equipped = eq })
end
local CK = { Graphic = "graphic", EdgeColor = "edgeColor", Bindings = "bindings", Sticker = "sticker" }
function Run.SetBikeCustom(bikeId, part, id)
	local d = Store.Data
	local list, found = {}, nil
	for _, c in (d and d.bikeCustom) or {} do
		local cc = table.clone(c)
		if cc.bike == bikeId then
			found = cc
		end
		table.insert(list, cc)
	end
	if not found then
		found = { bike = bikeId, graphic = "", edgeColor = "", bindings = "", sticker = "" }
		table.insert(list, found)
	end
	found[CK[part]] = id
	patch({ bikeCustom = list })
	Store.ShopReply:Fire({ action = "Customize", ok = true, id = id })
end
-- a case result like the server (v7: CaseConfig.Roll — same weights as CONTENTS, PityMin+ guaranteed in any x10)
function Mock.caseResult(caseId, count, seed)
	local Cases = Cfg.Cases
	local c = Cases.ById[caseId] or Cases.List[1]
	local rng = Random.new(seed or os.clock() * 1000)
	local items, hit = {}, false
	for i = 1, count do
		local it = Cases.Roll(c, rng:NextNumber(), i == count and count >= 10 and not hit)
		if Cases.IsPityHit(c, it.Rarity) then
			hit = true
		end
		local isNew = rng:NextNumber() < 0.6
		local refund = if c.Kind == "Bike" then (c.RobuxRefund or 0) else math.floor((c.Cash and c.Cash.x1 or 0) * (c.RefundShare or 0))
		table.insert(items, { id = it.Id, rarity = it.Rarity, isNew = isNew, refund = if isNew then 0 else refund })
	end
	if Mock.forceRarity then -- v7 stories: show a given rarity win
		for _, it in c.Items do
			if it.Rarity == Mock.forceRarity then
				items[#items] = { id = it.Id, rarity = it.Rarity, isNew = true, refund = 0 }
				break
			end
		end
	end
	return { caseId = c.Id, source = if c.Cash then "Cash" else "Robux", ok = true, spent = c.Cash and c.Cash["x" .. count] or 0, refund = 0, items = items }
end
function Run.OpenCase(caseId, count)
	Store.CaseResult:Fire(Mock.caseResult(caseId, count))
end
function Run.BuyCaseRobux(caseId, count)
	Run.OpenCase(caseId, count)
end
function Run.BuyPass() end
function Run.BuyCashPack(i)
	Run.BuyProduct("Cash." .. i)
end
-- v7 shop: BuyProduct(key) grants into the mock copy (like the Studio DevAction) + ShopReply{action = "Robux"}
Mock.bought = {} -- keys bought in this story (tests)
function Run.BuyProduct(key)
	local d = Store.Data
	if not d then
		return
	end
	table.insert(Mock.bought, key)
	local kind, id = key:match("^(%a+)%.?(.*)$")
	local f = {}
	local function addBike(b)
		local owned = table.clone(f.ownedBikes or d.ownedBikes)
		if not table.find(owned, b) then
			table.insert(owned, b)
		end
		f.ownedBikes = owned
	end
	local function addItems(list)
		local items = table.clone(f.items or d.items or {})
		for _, x in list do
			if not table.find(items, x) then
				table.insert(items, x)
			end
		end
		f.items = items
	end
	if kind == "Pass" then
		f[({ VIP = "vip", CashX2 = "cashX2", XpX2 = "xpX2" })[id] or "vip"] = true
		if id == "VIP" then
			addBike("GoldenAurora")
		end
	elseif kind == "Bike" or kind == "Offer" then -- offers_onboarding: Offer.<Bike> = the Limited Offer bike
		addBike(id)
	elseif kind == "Bundle" then
		local b = Cfg.Bundles.ById[id]
		local list = table.clone(d.bundles or {})
		table.insert(list, id)
		f.bundles = list
		for _, x in b.Bikes do
			addBike(x)
		end
		addItems(b.Items)
		f.cash = d.cash + b.Cash
	elseif kind == "Starter" then
		local sp = Cfg.Economy.Robux.StarterPack
		f.starterPack = true
		addBike(sp.BikePool[1])
		addItems(sp.Items)
		f.cash = d.cash + sp.Cash
	elseif kind == "Cash" then
		f.cash = d.cash + Cfg.Economy.Robux.CashPacks[tonumber(id) or 1].Cash
	elseif kind == "Weekly" then
		local w = Cfg.Weekly.ById[id]
		if w and w.Kind == "Bike" then
			addBike(id)
		elseif w then
			addItems({ id })
		end
	end
	patch(f)
	Store.ShopReply:Fire({ action = "Robux", ok = true, id = key })
end
function Run.Weekly()
	return Cfg.Weekly.Current(Mock.now or os.time())
end
-- offers_onboarding: Limited Offer (seconds left from Store.Data.offerEndsAt; 0 when the bike is owned)
function Run.OfferSecondsLeft()
	local d = Store.Data
	local ends = d and d.offerEndsAt or 0
	if ends <= 0 or table.find(d.ownedBikes or {}, Cfg.Economy.Robux.LimitedOffer.Bike) then
		return 0
	end
	return math.max(0, ends - (Mock.now or os.time()))
end
function Run.BuyOffer()
	Run.BuyProduct("Offer." .. Cfg.Economy.Robux.LimitedOffer.Bike)
end
function Run.WeeklySecondsLeft()
	return math.max(0, Run.Weekly().endsAt - (Mock.now or os.time()))
end
function Run.BuyWeekly(id)
	local w = Cfg.Weekly.ById[id]
	local d = Store.Data
	if not (w and d) then
		return
	end
	if w.Cash then
		if d.cash < w.Cash then
			Store.ShopReply:Fire({ action = "Weekly", ok = false, error = "NoCash", id = id, amount = w.Cash - d.cash })
			return
		end
		Run.BuyProduct("Weekly." .. id)
		patch({ cash = Store.Data.cash - w.Cash })
	else
		Run.BuyProduct("Weekly." .. id)
	end
end
function Run.Podium()
	return {}
end
-- ui play-race (14.11): RunClient.Race mock (docs/contracts.md «Race» → «RunClient.Race (для ui)»): signals a story may
-- fire, functions are no-ops / return Mock.race. Stories mostly pass race data straight into the components.
local Race = {
	QueueChanged = Signal.new(),
	Started = Signal.new(),
	Countdown = Signal.new(),
	StateChanged = Signal.new(),
	GatePassed = Signal.new(),
	MissedChanged = Signal.new(),
	Finished = Signal.new(),
	Results = Signal.new(),
	Ended = Signal.new(),
}
Mock.race = { active = false, info = nil, state = nil, nextGate = 1 }
function Race.Active()
	return Mock.race.active
end
function Race.Info()
	return Mock.race.info
end
function Race.State()
	return Mock.race.state
end
function Race.NextGate()
	return Mock.race.nextGate, nil, 8
end
function Race.Queue() end
function Race.MyPad()
	return nil
end
function Race.GoToPads() end
function Race.Respawn() end
function Race.Leave() end
Run.Race = Race
Bridge.Run = Run
Mock.Run = Run

-- ── Replay (coder-replay) ──────────────────────────────────────────────────────────────────────────────────
Mock.replayAvailable = true
Bridge.Replay = {
	Open = function()
		print("[stories] Replay.Open()")
		return true
	end,
	Close = function() end,
	Available = function()
		return Mock.replayAvailable
	end,
}

-- ── Ride (coder-ride API used by the HUD) ──────────────────────────────────────────────────────────────────
Mock.ride = {
	active = true,
	speed = 0,
	lean = 0,
	zone = "Green",
	distance = 0,
	time = 0,
	greenHalf = nil,
	danger = 0,
}
Bridge.Ride = {
	-- v4 trick signals (contracts v4): stories fire them through Mock.Ride
	Trick = Signal.new(),
	ComboChanged = Signal.new(),
	ComboBanked = Signal.new(),
	ComboLost = Signal.new(),
	Landed = Signal.new(),
	HypeChanged = Signal.new(), -- v5: {value, max, uberReady}
	Boost = Signal.new(),
	Event = Signal.new(),
	GetState = function()
		return Mock.ride -- Mock.ride.combo = {points, multiplier, timeLeft} freezes the combo window bar
	end,
	SetTouchInput = function() end,
	SetGhostHidden = function() end,
	Input = { SetBuiltinTouchUi = function() end },
}
-- tutorial (v2 12.11): Client.Tutorial API for hud/TutorialHint — stories set Mock.tutorialStep (1..6) / Mock.setFrozen
Mock.tutorialStep = nil
Mock.tutorialFrozen = false
Bridge.Tutorial = {
	Changed = Signal.new(),
	Completed = Signal.new(),
	FrozenChanged = Signal.new(),
	Frozen = function()
		return Mock.tutorialFrozen
	end,
	Step = function()
		return Mock.tutorialStep
	end,
	Active = function()
		return Mock.tutorialStep ~= nil
	end,
	Reset = function()
		print("[stories] Tutorial.Reset()")
	end,
}
function Mock.setTutorial(step)
	Mock.tutorialStep = step
	Bridge.Tutorial.Changed:Fire(step)
end
function Mock.setFrozen(on)
	Mock.tutorialFrozen = on == true
	Bridge.Tutorial.FrozenChanged:Fire(on == true)
end
-- hud/useRide: fixed ghost delta / progress instead of the live ghost model
Mock.Ride = Bridge.Ride
Bridge.StoryOverride = function()
	local o = table.clone(Mock.ghost or {})
	o.styleBase = Mock.styleBase -- v5: STYLE already banked at the start of the story
	return o
end

-- ── Player (no LocalPlayer in Edit) ────────────────────────────────────────────────────────────────────────
Bridge.Player = {
	UserId = 1,
	Name = "You",
	Character = {
		GetAttribute = function(_, k)
			return Mock.attrs[k]
		end,
		FindFirstChild = function()
			return nil
		end,
	},
}


-- ── Music (v10: sound v3 Audio/MusicPlayer API) ────────────────────────────────────────────────────────────
Mock.music = {
	list = {
		{ Name = "Primal Instinct", Artist = "APM Music (Juice Music)" },
		{ Name = "Rock the Chequered Flag", Artist = "APM Music (Cezame Metal Factory)" },
		{ Name = "Boardercross", Artist = "APM Music" },
		{ Name = "Raw Dawg (Underscore)", Artist = "APM Music" },
	},
	index = 1,
	paused = false,
	volume = 0.6,
	on = true, -- false = no music yet (GetCurrent → nil)
}
local Music = {
	TrackChanged = Signal.new(),
	PausedChanged = Signal.new(),
	VolumeChanged = Signal.new(),
}
function Music.GetCurrent()
	local m = Mock.music
	if not m.on then
		return nil
	end
	local t = m.list[m.index]
	return { Name = t.Name, Artist = t.Artist, Index = m.index, Count = #m.list, Id = 0, Length = 120, Mode = "Ride", Paused = m.paused }
end
function Music.IsPaused()
	return Mock.music.paused
end
function Music.PlayIndex(i)
	local m = Mock.music
	m.index = (i - 1) % #m.list + 1
	Music.TrackChanged:Fire(Music.GetCurrent())
end
function Music.Next()
	print("[stories] Music.Next()")
	Music.PlayIndex(Mock.music.index + 1)
end
function Music.Prev()
	print("[stories] Music.Prev()")
	Music.PlayIndex(Mock.music.index - 1)
end
function Music.Toggle()
	print("[stories] Music.Toggle()")
	Mock.music.paused = not Mock.music.paused
	Music.PausedChanged:Fire(Mock.music.paused)
end
Music.Pause = function()
	Mock.music.paused = true
	Music.PausedChanged:Fire(true)
end
Music.Resume = function()
	Mock.music.paused = false
	Music.PausedChanged:Fire(false)
end
function Music.GetPlaylist()
	return Mock.music.list
end
function Music.GetVolume()
	return Mock.music.volume
end
function Music.SetVolume(v)
	Mock.music.volume = math.clamp(v, 0, 1)
	Music.VolumeChanged:Fire(Mock.music.volume)
end
Bridge.Music = Music
Mock.Music = Music

-- group-reward (11.11): mock of Client.GroupReward. Story drives Mock.group = { configured, canPrompt, member, id, name }.
-- Claim: member (or not configured — like the Studio branch) → bike + groupReward in the copy, ShopReply ok; else NotInGroup.
local GroupConfig = require(Shared:WaitForChild("GroupConfig"))
Mock.group = { configured = true, canPrompt = true, member = false, id = 35124870, name = "Snow Crew Riders" }
Bridge.Group = {
	Config = GroupConfig,
	Configured = function()
		return Mock.group.configured
	end,
	Claimed = function()
		return Store.Data ~= nil and Store.Data.groupReward == true
	end,
	CanPrompt = function()
		return Mock.group.configured and Mock.group.canPrompt
	end,
	PromptJoin = function()
		task.wait(0.4)
		Mock.group.member = true
		return "Joined"
	end,
	IsMember = function()
		return Mock.group.member
	end,
	Id = function()
		return Mock.group.id
	end,
	Name = function()
		return Mock.group.name
	end,
	Link = function()
		return ("roblox.com/communities/%d"):format(Mock.group.id)
	end,
	Claim = function()
		local d = Store.Data
		if not d then
			return
		end
		if Mock.group.member or not Mock.group.configured then
			local owned = table.clone(d.ownedBikes)
			table.insert(owned, GroupConfig.BIKE)
			patch({ ownedBikes = owned, groupReward = true })
			Store.ShopReply:Fire({ action = "Group", ok = true, id = GroupConfig.BIKE })
		else
			Store.ShopReply:Fire({ action = "Group", ok = false, error = "NotInGroup", id = GroupConfig.BIKE })
		end
	end,
}

Bridge.Cfg = Cfg

-- ── same helpers as the real Bridge ────────────────────────────────────────────────────────────────────────
function Bridge.Mph(studsPerSecond)
	return math.floor(studsPerSecond * Cfg.Run.MetersPerStud * 2.23694 + 0.5)
end
function Bridge.Meters(studs)
	return math.floor(studs * Cfg.Run.MetersPerStud)
end
function Bridge.Data()
	return Store.Data
end
function Bridge.Cash()
	return Store.Data and Store.Data.cash or 0
end
function Bridge.Daily(now)
	local d = Store.Data
	local cfg = Cfg.Economy.Daily
	local t = now or os.time()
	if not d then
		return { ready = false, day = 1, left = 0, streak = 0 }
	end
	local nextAt = d.dailyNextAt or 0
	local ready = nextAt <= 0 or t >= nextAt
	local streak = d.dailyStreak or 0
	local last = nextAt > 0 and nextAt - cfg.CooldownHours * 3600 or 0
	if last > 0 and t - last > cfg.BreakHours * 3600 then
		streak = 0
	end
	local day = streak % #cfg.Rewards + 1
	return { ready = ready, day = day, left = math.max(0, nextAt - t), streak = streak }
end
function Bridge.BestZone()
	local d = Store.Data
	return math.clamp(d and d.unlockedZones or 1, 1, Cfg.Run.ZoneCount)
end

return Bridge
