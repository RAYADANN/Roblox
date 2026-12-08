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
	Boards = require(Shared:WaitForChild("BoardConfig")),
	Economy = require(Shared:WaitForChild("EconomyConfig")),
	Run = require(Shared:WaitForChild("RunConfig")),
	Bones = require(Shared:WaitForChild("BoneConfig")),
}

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
function Store.Owns(id)
	return Store.Data ~= nil and table.find(Store.Data.ownedBoards, id) ~= nil
end
function Store.Unlocked(zone)
	return zone == 1 or (Store.Data ~= nil and zone <= Store.Data.unlockedZones)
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
function Run.Leave() end
function Run.Restart() end
function Run.Dev() end
function Run.Leaderboard(zone)
	return Store.Leaderboards[zone] or {}
end
-- purchases change the MOCK copy only (so BUY / EQUIP / CLAIM can be clicked in a story)
function Run.BuyBoard(id)
	local b = Cfg.Boards.ById[id]
	local d = Store.Data
	if not (b and d) then
		return
	end
	if d.cash < b.Price then
		Store.ShopReply:Fire({ action = "BuyBoard", ok = false, error = "NoCash", id = id, amount = b.Price - d.cash })
		return
	end
	local owned = table.clone(d.ownedBoards)
	table.insert(owned, id)
	patch({ cash = d.cash - b.Price, ownedBoards = owned })
	Store.ShopReply:Fire({ action = "BuyBoard", ok = true, id = id })
end
function Run.EquipBoard(id)
	patch({ equippedBoard = id })
end
function Run.UnlockZone(zone)
	local d = Store.Data
	local z = Cfg.Economy.Zones[zone]
	if d and z and d.cash >= z.Price then
		patch({ cash = d.cash - z.Price, unlockedZones = zone })
		Store.ShopReply:Fire({ action = "UnlockZone", ok = true, id = tostring(zone) })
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
Bridge.Run = Run
Mock.Run = Run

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
-- hud/useRide: fixed ghost delta / progress instead of the live ghost model
Mock.Ride = Bridge.Ride
Bridge.StoryOverride = function()
	return Mock.ghost or {}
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
