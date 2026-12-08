--!nonstrict
-- PlayerData (server, coder 05.11, stack stage 1): the ONLY owner of saved player data (ProfileStore 1.0.3,
-- ServerScriptService.ServerPackages.ProfileStore). Pattern = roblox-starter ProfileManager:
--   PlayerAdded → StartSessionAsync("<UserId>") (session lock: a second server waits / steals the session,
--   the old one gets OnSessionEnd → kick), AddUserId (GDPR), Reconcile (new TEMPLATE fields appear in old saves);
--   PlayerRemoving → EndSession (save + unlock); BindToClose → EndSession for everyone.
-- Studio without "Enable Studio Access to API Services": ProfileStore switches to mock by itself
-- (DataStoreState ~= "Access" → in-memory store, nothing is written, the game does not fail).
-- Other code never touches profile.Data directly: Get / Mutate / AddBucks (AddCoins = old alias) / AddStats; purchases: Monetization.
-- leaderstats.Bucks is only a MIRROR of Data.Bucks for the UI (written here after every change).
-- ui-hud2 07.11 (Daniil: the currency is BUCKS): Data.Coins → Data.Bucks, migrated once on load (migrate()).
-- Client sync (stack stage 2): Zap event PlayerDataSync (net.zap) — full snapshot after load and after every Mutate.
-- Inventory (coder 06.11): Zap event Equip (Kart / Skill / KillFx) → ownership check → Data + Player attributes
-- SelectedCar / Deck / KillFx → PlayerDataSync. Starter items (DefaultCar, DefaultDeck, KillFxConfig.Default) are always owned.
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local ServerScriptService = game:GetService("ServerScriptService")

local ProfileStore = require(ServerScriptService:WaitForChild("ServerPackages"):WaitForChild("ProfileStore"))
local Net = require(script.Parent:WaitForChild("net"):WaitForChild("NetServer"))
local Shared = game:GetService("ReplicatedStorage"):WaitForChild("Shared")
local KartConfig = require(Shared:WaitForChild("KartConfig"))
local CardConfig = require(Shared:WaitForChild("CardConfig"))
local KillFxConfig = require(Shared:WaitForChild("KillFxConfig"))

local PlayerData = {}

PlayerData.StoreName = "PlayerData_v1"
PlayerData.PurchaseCacheSize = 100 -- last N receipt PurchaseIds kept for ProcessReceipt idempotency

-- Profile.Data template. Add a field = it appears in old saves via Reconcile. Rename/remove = migration code here.
PlayerData.TEMPLATE = {
	Bucks = 0, -- the soft currency (was Coins before 07.11; old saves are migrated on load)
	Vip = false, -- VIP Game Pass owned (stage 2+: set from UserOwnsGamePassAsync / PromptGamePassPurchaseFinished)
	OwnedKarts = {}, -- { [carName] = true }; DefaultCar is always available and is not stored
	EquippedKart = "", -- "" = KartConfig.DefaultCar; otherwise a KartConfig.Cars key → Player attribute SelectedCar
	OwnedKillFx = {}, -- { [fxName] = true }; KillFxConfig.Default is always available and is not stored
	EquippedKillFx = "", -- "" = KillFxConfig.Default; otherwise a KillFxConfig id → Player attribute KillFx
	OwnedCards = {}, -- { [cardId] = true }; CardConfig.DefaultDeck cards are the starter set, always available, not stored
	Deck = {}, -- { cardId } in slot order (max CardConfig.DeckSize); {} = CardConfig.DefaultDeck → Player attribute Deck
	PurchaseHistory = {}, -- receipt PurchaseIds (strings), oldest first, max PurchaseCacheSize
	-- Matches = matches played (leaderboard "Played"); Wins = 1st place; BucksSpent = currency spent in the shop
	-- (flow 07.11: leaderboards Kills / Wins / Played / BucksSpent; Reconcile adds the new fields to old saves)
	Stats = { Kills = 0, Matches = 0, Wins = 0, BucksSpent = 0 },
	-- shop backend 07.11 (ShopService): daily login calendar. Day = last claimed day of the streak (0..7),
	-- LastDay = UTC day number (os.time() // 86400) of that claim, -1 = never
	DailyRewards = { Day = 0, LastDay = -1 },
	-- timed track (ShopService): Seconds = cumulative seconds online, Claimed = slot ids already taken.
	-- The live segment start stays in memory; Seconds is written through so a rejoin keeps the clock.
	PlaytimeRewards = { Seconds = 0, Claimed = {} },
	-- player settings (window Settings, client ui/SettingsStore; Zap SaveSettings / SettingsSync). Same keys as SettingsStore.Defaults
	Settings = { MusicVolume = 0.6, SfxVolume = 0.8, CameraShake = true, EffectsQuality = "High", Language = "EN" },
}

local store = ProfileStore.New(PlayerData.StoreName, PlayerData.TEMPLATE)
local profiles: { [Player]: any } = {}
local loaded = Instance.new("BindableEvent") -- (player, data)
PlayerData.OnLoaded = loaded.Event

-- renamed fields of old saves (before Reconcile, so the template default does not shadow them)
local function migrate(data)
	if data.Coins ~= nil then
		data.Bucks = math.max(0, math.floor((tonumber(data.Bucks) or 0) + (tonumber(data.Coins) or 0)))
		data.Coins = nil
	end
end

local function mirror(player: Player, data)
	local ls = player:FindFirstChild("leaderstats")
	if not ls then
		ls = Instance.new("Folder")
		ls.Name = "leaderstats"
		ls.Parent = player
	end
	local old = ls:FindFirstChild("Coins") -- pre-07.11 name (a stale RoundService.EnsureLeaderstats copy)
	if old then
		old:Destroy()
	end
	local v = ls:FindFirstChild("Bucks")
	if not v then
		v = Instance.new("IntValue")
		v.Name = "Bucks"
		v.Parent = ls
	end
	v.Value = data.Bucks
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

-- ownership incl. the always-available starter items (inventory / Equip use the same rule)
function PlayerData.OwnsKart(data, id: string): boolean
	return KartConfig.Cars[id] ~= nil and (id == KartConfig.DefaultCar or data.OwnedKarts[id] == true)
end
function PlayerData.OwnsCard(data, id: string): boolean
	return CardConfig.Cards[id] ~= nil and (table.find(CardConfig.DefaultDeck, id) ~= nil or data.OwnedCards[id] == true)
end
function PlayerData.OwnsKillFx(data, id: string): boolean
	return KillFxConfig.ById[id] ~= nil and (id == KillFxConfig.Default or data.OwnedKillFx[id] == true)
end

-- the match deck of the saved data: only owned, valid, unique cards; never empty (falls back to DefaultDeck)
function PlayerData.DeckOf(data): { string }
	local owned = {}
	for _, id in data.Deck do
		if type(id) == "string" and PlayerData.OwnsCard(data, id) then
			table.insert(owned, id)
		end
	end
	return CardConfig.ParseDeck(table.concat(owned, ","))
end

local function withDefaults(list: { string }, extra: { string }): { string }
	for _, id in extra do
		if not table.find(list, id) and #list < 64 then
			table.insert(list, id)
		end
	end
	table.sort(list)
	return list
end

local function equippedFx(data): string
	local id = data.EquippedKillFx
	return (id ~= "" and PlayerData.OwnsKillFx(data, id)) and id or KillFxConfig.Default
end

-- Player attributes the game reads (KartService: SelectedCar on spawn; ItemService: Deck on spawn; KillFx: vfx later).
-- The current kart gets the new deck at once (Equip in a match changes the cards of the next box).
local function applyAttrs(player: Player, data)
	local car = data.EquippedKart
	player:SetAttribute("SelectedCar", (car ~= "" and PlayerData.OwnsKart(data, car)) and car or KartConfig.DefaultCar)
	local deck = table.concat(PlayerData.DeckOf(data), ",")
	player:SetAttribute("Deck", deck)
	local karts = workspace:FindFirstChild("Karts")
	local kart = karts and karts:FindFirstChild(tostring(player.UserId))
	if kart then
		kart:SetAttribute("Deck", deck)
	end
	player:SetAttribute("KillFx", equippedFx(data))
end

local function sync(player: Player, data)
	Net.PlayerDataSync.Fire(player, {
		coins = math.clamp(math.floor(data.Bucks), 0, 4294967295), -- Zap field name stays "coins" (net.zap) = BUCKS
		vip = data.Vip == true,
		equippedKart = data.EquippedKart,
		ownedKarts = keys(data.OwnedKarts),
		ownedKillFx = withDefaults(keys(data.OwnedKillFx), { KillFxConfig.Default }),
		ownedCards = withDefaults(keys(data.OwnedCards), CardConfig.DefaultDeck),
		deck = PlayerData.DeckOf(data),
		equippedKillFx = equippedFx(data),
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

function PlayerData.AddBucks(player: Player, n: number): boolean
	n = math.floor(n)
	if n == 0 then
		return true
	end
	return PlayerData.Mutate(player, function(d)
		d.Bucks = math.max(0, d.Bucks + n)
	end)
end
PlayerData.AddCoins = PlayerData.AddBucks -- old name (RoundService.Coins.Payout), keep until coder renames

-- end of a match: kills / matches / wins counters
function PlayerData.AddStats(player: Player, kills: number, matches: number, wins: number?): boolean
	return PlayerData.Mutate(player, function(d)
		d.Stats.Kills += math.max(0, math.floor(kills))
		d.Stats.Matches += math.max(0, math.floor(matches))
		d.Stats.Wins = (d.Stats.Wins or 0) + math.max(0, math.floor(wins or 0))
	end)
end

-- leaderboard BucksSpent: whoever spends the currency (shop for bucks) calls this with the amount spent
function PlayerData.AddBucksSpent(player: Player, n: number): boolean
	n = math.floor(n)
	if n <= 0 then
		return true
	end
	return PlayerData.Mutate(player, function(d)
		d.Stats.BucksSpent = (d.Stats.BucksSpent or 0) + n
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
	migrate(profile.Data)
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
	applyAttrs(player, d) -- SelectedCar / Deck / KillFx (KartService / ItemService read them on the next spawn)
	print(("[PlayerData] loaded %s (%s): Bucks=%d Kills=%d Matches=%d"):format(player.Name,
		ProfileStore.DataStoreState == "Access" and "DataStore" or "MOCK " .. tostring(ProfileStore.DataStoreState),
		d.Bucks, d.Stats.Kills, d.Stats.Matches))
	loaded:Fire(player, d)
end

local function release(player: Player)
	local p = profiles[player]
	profiles[player] = nil
	if p and p:IsActive() then
		p:EndSession()
	end
end

-- Inventory EQUIP (Zap Equip, C→S). Ownership is checked here; anything else is ignored (no reply).
local function onEquip(player: Player, v)
	local p = PlayerData.Profile(player)
	if not p or type(v) ~= "table" or type(v.id) ~= "string" then
		return
	end
	local d, id = p.Data, v.id
	if v.kind == "Kart" then
		if not PlayerData.OwnsKart(d, id) then
			return
		end
		d.EquippedKart = id == KartConfig.DefaultCar and "" or id
	elseif v.kind == "Skill" then
		if not PlayerData.OwnsCard(d, id) then
			return
		end
		local deck = PlayerData.DeckOf(d)
		local at = table.find(deck, id)
		local slot = v.slot
		if slot and slot >= 1 and slot <= CardConfig.DeckSize then
			if at then
				slot = math.min(slot, #deck)
				deck[at], deck[slot] = deck[slot], deck[at] -- swap inside the deck
			else
				deck[math.min(slot, #deck + 1)] = id
			end
		elseif not at then
			if #deck >= CardConfig.DeckSize then
				table.remove(deck, 1) -- full deck: the oldest slot makes room (same rule as the inventory UI)
			end
			table.insert(deck, id)
		end
		d.Deck = deck
	elseif v.kind == "KillFx" then
		if not PlayerData.OwnsKillFx(d, id) then
			return
		end
		d.EquippedKillFx = id == KillFxConfig.Default and "" or id
	else
		return
	end
	applyAttrs(player, d)
	if v.kind == "Kart" then
		local KartService = require(script.Parent:WaitForChild("KartService"))
		local kart = KartService.GetKart(player)
		local car = player:GetAttribute("SelectedCar")
		if kart and type(car) == "string" then
			KartService.SetCar(kart, car)
		end
	end
	sync(player, d)
	print(("[PlayerData] Equip %s %s %s → car=%s deck=%s fx=%s"):format(player.Name, tostring(v.kind), id,
		tostring(player:GetAttribute("SelectedCar")), tostring(player:GetAttribute("Deck")), tostring(player:GetAttribute("KillFx"))))
end

local started = false
-- Idempotent: KartBoot and CombatBoot both call it (KartBoot runs even on the KartTestSpawn pad).
function PlayerData.Start()
	if started then
		return
	end
	started = true
	Net.Equip.On(onEquip)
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
		-- Studio only: ServerStorage.DevPlayerData:Invoke(player, { OwnedKarts = { id }, OwnedCards = { id }, OwnedKillFx = { id } })
		-- grants items on the LIVE module (execute_luau / tests get their own module copy, _G is not shared; Bindables
		-- do not carry functions). Returns true when the profile was loaded.
		local bf = Instance.new("BindableFunction")
		bf.Name = "DevPlayerData"
		bf.OnInvoke = function(player: Player, grants)
			PlayerData.WaitForProfile(player, 10)
			return PlayerData.Mutate(player, function(d)
				for _, set in { "OwnedKarts", "OwnedCards", "OwnedKillFx" } do
					for _, id in (type(grants) == "table" and grants[set]) or {} do
						d[set][id] = true
					end
				end
			end)
		end
		bf.Parent = game:GetService("ServerStorage")
		task.delay(3, function()
			if ProfileStore.DataStoreState ~= "Access" then
				print("[PlayerData] Studio: no DataStore API access → ProfileStore MOCK (nothing is saved)")
			end
		end)
	end
end

return PlayerData
