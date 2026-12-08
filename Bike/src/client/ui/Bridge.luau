--!nonstrict
-- Bridge (Snowboard ui 09.11): the ONE place where the UI touches game code. Everything else in ui/ only renders.
--   Bridge.Run   = Client.RunClient (coder-systems API: RequestRun / Again / Leave / BuyBike / … + signals)
--   Bridge.Store = RunClient.Store  (Data, DataChanged, ShopReply, Record, Owns, Unlocked)
--   Bridge.Ride  = Client.Ride      (coder-ride: GetState, SetTouchInput, SetGhostHidden, Input.SetBuiltinTouchUi)
--   Bridge.Cfg   = shared configs (BikeConfig, EconomyConfig, RunConfig, BoneConfig, v4: CosmeticConfig, LevelConfig)
--   Bridge.Replay = Client.Replay (v4, coder-replay) or nil
--   Bridge.Music  = Client.Audio.MusicPlayer (v10, sound v3) or nil
--   Bridge.Tutorial = Client.Tutorial (tutorial 11.11) or nil
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local client = script.Parent.Parent -- StarterPlayerScripts.Client
local Shared = ReplicatedStorage:WaitForChild("Shared")

local Bridge = {}
Bridge.Run = require(client:WaitForChild("RunClient"))
Bridge.Store = Bridge.Run.Store
do
	local ok, ride = pcall(function()
		return require(client:WaitForChild("Ride", 10))
	end)
	Bridge.Ride = ok and ride or nil
	if not ok then
		warn("[UI] Ride module not loaded:", ride)
	end
end
Bridge.Cfg = {
	Bikes = require(Shared:WaitForChild("BikeConfig")),
	Economy = require(Shared:WaitForChild("EconomyConfig")),
	Run = require(Shared:WaitForChild("RunConfig")),
	Bones = require(Shared:WaitForChild("BoneConfig")),
	-- v4: customization catalogue + levels (coder-systems v3)
	Cosmetics = require(Shared:WaitForChild("CosmeticConfig")),
	Level = require(Shared:WaitForChild("LevelConfig")),
	Play = require(Shared:WaitForChild("PlayConfig")), -- play-menu: maps + start zones
	-- v7 shop (Монетизация v5, coder-systems): Robux products, bundles, weekly showcase, cases with chances
	Products = require(Shared:WaitForChild("ProductConfig")),
	Bundles = require(Shared:WaitForChild("BundleConfig")),
	Weekly = require(Shared:WaitForChild("WeeklyConfig")),
	Cases = require(Shared:WaitForChild("CaseConfig")),
}
-- ui play-race (14.11): RaceConfig (coder-systems, docs/contracts.md «Race») — optional; race UI is nil-safe without it.
-- The race API itself is Bridge.Run.Race (= RunClient.Race).
do
	local m = Shared:FindFirstChild("RaceConfig")
	if m then
		local ok, c = pcall(require, m)
		Bridge.Cfg.Race = if ok then c else nil
		if not ok then
			warn("[UI] RaceConfig not loaded:", c)
		end
	end
end
Bridge.Player = Players.LocalPlayer
-- v4: run replay (coder-replay: Open / Close / Available) — optional, nil-safe
do
	local ok, replay = pcall(function()
		return require(client:WaitForChild("Replay", 10))
	end)
	Bridge.Replay = ok and replay or nil
	if not ok then
		warn("[UI] Replay module not loaded:", replay)
	end
end

-- ui v10: music player API (sound v3: Client.Audio.MusicPlayer — Next / Prev / Toggle / SetVolume / GetCurrent + signals)
do
	local ok, music = pcall(function()
		return require(client:WaitForChild("Audio", 10):WaitForChild("MusicPlayer", 10))
	end)
	Bridge.Music = ok and music or nil
	if not ok then
		warn("[UI] MusicPlayer not loaded:", music)
	end
end

-- tutorial (11.11): first-run hints logic (client/Tutorial: Step / Changed / Completed / Reset / Active) — nil-safe
do
	local ok, tut = pcall(function()
		return require(client:WaitForChild("Tutorial", 10))
	end)
	Bridge.Tutorial = ok and tut or nil
	if ok then
		tut.Start()
	else
		warn("[UI] Tutorial not loaded:", tut)
	end
end

-- group-reward (11.11): Client.GroupReward (Configured / Claimed / Claim / CanPrompt / PromptJoin / IsMember / Name / Link)
do
	local ok, g = pcall(function()
		return require(client:WaitForChild("GroupReward", 10))
	end)
	Bridge.Group = ok and g or nil
	if not ok then
		warn("[UI] GroupReward not loaded:", g)
	end
end

-- speed in the HUD: studs/s → mph (1 stud = 0.28 m; mph like SKI / Broken Bones — the English-speaking audience)
function Bridge.Mph(studsPerSecond: number): number
	return math.floor(studsPerSecond * Bridge.Cfg.Run.MetersPerStud * 2.23694 + 0.5)
end
function Bridge.Meters(studs: number): number
	return math.floor(studs * Bridge.Cfg.Run.MetersPerStud)
end

function Bridge.Data()
	return Bridge.Store.Data
end

function Bridge.Cash(): number
	local d = Bridge.Store.Data
	return d and d.cash or 0
end

-- daily state like the server (EconomyService.DailyState): ready, day 1..7 to claim (or the next one), seconds left
function Bridge.Daily(now: number?)
	local d = Bridge.Store.Data
	local cfg = Bridge.Cfg.Economy.Daily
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

-- the zone the PLAY button rides: the highest open one (zones are bought in order)
function Bridge.BestZone(): number
	local d = Bridge.Store.Data
	local z = d and d.unlockedZones or 1
	return math.clamp(z, 1, Bridge.Cfg.Run.ZoneCount)
end

return Bridge
