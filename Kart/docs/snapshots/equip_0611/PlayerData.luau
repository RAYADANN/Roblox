--!nonstrict
-- PlayerData (server, coder 05.11, stack stage 1): the ONLY owner of saved player data (ProfileStore 1.0.3,
-- ServerScriptService.ServerPackages.ProfileStore). Pattern = roblox-starter ProfileManager:
--   PlayerAdded → StartSessionAsync("<UserId>") (session lock: a second server waits / steals the session,
--   the old one gets OnSessionEnd → kick), AddUserId (GDPR), Reconcile (new TEMPLATE fields appear in old saves);
--   PlayerRemoving → EndSession (save + unlock); BindToClose → EndSession for everyone.
-- Studio without "Enable Studio Access to API Services": ProfileStore switches to mock by itself
-- (DataStoreState ~= "Access" → in-memory store, nothing is written, the game does not fail).
-- Other code never touches profile.Data directly: Get / Mutate / AddCoins / AddStats; purchases: Monetization.
-- leaderstats.Coins is only a MIRROR of Data.Coins for the UI (written here after every change).
-- Client sync (stack stage 2): Zap event PlayerDataSync (net.zap) — full snapshot after load and after every Mutate.
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local ServerScriptService = game:GetService("ServerScriptService")

local ProfileStore = require(ServerScriptService:WaitForChild("ServerPackages"):WaitForChild("ProfileStore"))
local Net = require(script.Parent:WaitForChild("net"):WaitForChild("NetServer"))
local KartConfig = require(game:GetService("ReplicatedStorage"):WaitForChild("Shared"):WaitForChild("KartConfig"))

local PlayerData = {}

PlayerData.StoreName = "PlayerData_v1"
PlayerData.PurchaseCacheSize = 100 -- last N receipt PurchaseIds kept for ProcessReceipt idempotency

-- Profile.Data template. Add a field = it appears in old saves via Reconcile. Rename/remove = migration code here.
PlayerData.TEMPLATE = {
	Coins = 0,
	Vip = false, -- VIP Game Pass owned (stage 2+: set from UserOwnsGamePassAsync / PromptGamePassPurchaseFinished)
	OwnedKarts = {}, -- { [carName] = true }; DefaultCar is always available and is not stored
	EquippedKart = "", -- "" = KartConfig.DefaultCar; otherwise a KartConfig.Cars key → Player attribute SelectedCar
	OwnedKillFx = {}, -- { [fxName] = true }
	PurchaseHistory = {}, -- receipt PurchaseIds (strings), oldest first, max PurchaseCacheSize
	Stats = { Kills = 0, Matches = 0 },
}

local store = ProfileStore.New(PlayerData.StoreName, PlayerData.TEMPLATE)
local profiles: { [Player]: any } = {}
local loaded = Instance.new("BindableEvent") -- (player, data)
PlayerData.OnLoaded = loaded.Event

local function mirror(player: Player, data)
	local ls = player:FindFirstChild("leaderstats")
	if not ls then
		ls = Instance.new("Folder")
		ls.Name = "leaderstats"
		ls.Parent = player
	end
	local v = ls:FindFirstChild("Coins")
	if not v then
		v = Instance.new("IntValue")
		v.Name = "Coins"
		v.Parent = ls
	end
	v.Value = data.Coins
	player:SetAttribute("Vip", data.Vip == true)
end

local function keys(set): { string }
	local out = {}
	for k, v in set do
		if v and type(k) == "string" and #out < 64 then
			table.insert(out, k)
		end
	end
	table.sort(out)
	return out
end

local function sync(player: Player, data)
	Net.PlayerDataSync.Fire(player, {
		coins = math.clamp(math.floor(data.Coins), 0, 4294967295),
		vip = data.Vip == true,
		equippedKart = data.EquippedKart,
		ownedKarts = keys(data.OwnedKarts),
		ownedKillFx = keys(data.OwnedKillFx),
		kills = data.Stats.Kills,
		matches = data.Stats.Matches,
	})
end

-- Active profile of a player (nil while loading / after leaving). For Monetization only.
function PlayerData.Profile(player: Player)
	local p = profiles[player]
	if p and p:IsActive() then
		return p
	end
	return nil
end

function PlayerData.Get(player: Player)
	local p = PlayerData.Profile(player)
	return p and p.Data or nil
end

function PlayerData.IsLoaded(player: Player): boolean
	return PlayerData.Profile(player) ~= nil
end

-- Waits until the profile is loaded or the player leaves / timeout (s, default 30). Returns the profile or nil.
function PlayerData.WaitForProfile(player: Player, timeout: number?)
	local t0 = os.clock()
	while player.Parent == Players and os.clock() - t0 < (timeout or 30) do
		local p = PlayerData.Profile(player)
		if p then
			return p
		end
		task.wait(0.1)
	end
	return PlayerData.Profile(player)
end

-- fn(data) changes the data (must not yield); the leaderstats mirror is refreshed after it. false = not loaded.
function PlayerData.Mutate(player: Player, fn: (any) -> ()): boolean
	local p = PlayerData.Profile(player)
	if not p then
		return false
	end
	fn(p.Data)
	mirror(player, p.Data)
	sync(player, p.Data)
	return true
end

function PlayerData.AddCoins(player: Player, n: number): boolean
	n = math.floor(n)
	if n == 0 then
		return true
	end
	return PlayerData.Mutate(player, function(d)
		d.Coins = math.max(0, d.Coins + n)
	end)
end

-- end of a match: kills / matches counters
function PlayerData.AddStats(player: Player, kills: number, matches: number): boolean
	return PlayerData.Mutate(player, function(d)
		d.Stats.Kills += math.max(0, math.floor(kills))
		d.Stats.Matches += math.max(0, math.floor(matches))
	end)
end

-- Resend the snapshot (e.g. after Monetization changed profile.Data directly). No-op while not loaded.
function PlayerData.Sync(player: Player)
	local d = PlayerData.Get(player)
	if d then
		sync(player, d)
	end
end

local function load(player: Player)
	if profiles[player] then
		return
	end
	local profile = store:StartSessionAsync(tostring(player.UserId), {
		Cancel = function()
			return player.Parent ~= Players
		end,
	})
	if profile == nil then
		if player.Parent == Players then
			player:Kick("Could not load your data - please rejoin")
		end
		return
	end
	profile:AddUserId(player.UserId)
	profile:Reconcile()
	profile.OnSessionEnd:Connect(function()
		profiles[player] = nil
		if player.Parent == Players then
			player:Kick("Your data session ended (joined another server?) - please rejoin")
		end
	end)
	if player.Parent ~= Players then
		profile:EndSession()
		return
	end
	profiles[player] = profile
	local d = profile.Data
	mirror(player, d)
	sync(player, d)
	if d.EquippedKart ~= "" and KartConfig.Cars[d.EquippedKart] and player:GetAttribute("SelectedCar") == nil then
		player:SetAttribute("SelectedCar", d.EquippedKart) -- KartService reads it on the next spawn
	end
	print(("[PlayerData] loaded %s (%s): Coins=%d Kills=%d Matches=%d"):format(player.Name,
		ProfileStore.DataStoreState == "Access" and "DataStore" or "MOCK " .. tostring(ProfileStore.DataStoreState),
		d.Coins, d.Stats.Kills, d.Stats.Matches))
	loaded:Fire(player, d)
end

local function release(player: Player)
	local p = profiles[player]
	profiles[player] = nil
	if p and p:IsActive() then
		p:EndSession()
	end
end

local started = false
-- Idempotent: KartBoot and CombatBoot both call it (KartBoot runs even on the KartTestSpawn pad).
function PlayerData.Start()
	if started then
		return
	end
	started = true
	Players.PlayerAdded:Connect(load)
	Players.PlayerRemoving:Connect(release)
	for _, p in Players:GetPlayers() do
		task.spawn(load, p)
	end
	game:BindToClose(function()
		for p in profiles do
			release(p)
		end
	end)
	if RunService:IsStudio() then
		task.delay(3, function()
			if ProfileStore.DataStoreState ~= "Access" then
				print("[PlayerData] Studio: no DataStore API access → ProfileStore MOCK (nothing is saved)")
			end
		end)
	end
end

return PlayerData
