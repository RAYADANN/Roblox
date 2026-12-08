--!nonstrict
-- ShopService (server, coder-shop 07.11): everything the player gets from the shops except the receipt itself.
--   BuyCase (Zap C→S)      bucks cases of the BUCKS SHOP (Shared.BucksShopConfig.Cases, x1/x3/x10 + deal of the day)
--   GrantRobuxCase(p, n)   the Robux case (BucksShopConfig.RobuxCase) — called by Monetization from ProcessReceipt
--   GrantBucksPack / GrantVip / CheckVip — Robux bucks packs and the VIP Game Pass (Monetization)
--   ClaimDaily (C→S) → DailyState (S→C)      daily calendar, Shared.DailyRewardsConfig, profile Data.DailyRewards
--   ClaimPlaytime (C→S) → PlaytimeState (S→C)  timed track, Shared.PlaytimeRewardsConfig, profile Data.PlaytimeRewards
--   SkipPlaytime(player)  Robux Skip All (Monetization): set the clock to the last slot. Claims stay in order.
--   SaveSettings (C→S) / SettingsSync (S→C)  profile Data.Settings
-- Every reward goes through PlayerData.Mutate (profile + PlayerDataSync). Chances / prices are read ONLY from the shared
-- configs, the client just asks. One Random per server (seeded from engine entropy) — the client never sees a seed.
-- Duplicates: [Решение lead] BucksShopConfig.DuplicateRefund share of the per-item price back in bucks (refund in CaseResult).
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local Shared = game:GetService("ReplicatedStorage"):WaitForChild("Shared")

local PlayerData = require(script.Parent:WaitForChild("PlayerData"))
local Net = require(script.Parent:WaitForChild("net"):WaitForChild("NetServer"))
local BucksShopConfig = require(Shared:WaitForChild("BucksShopConfig"))
local DailyRewardsConfig = require(Shared:WaitForChild("DailyRewardsConfig"))
local PlaytimeRewardsConfig = require(Shared:WaitForChild("PlaytimeRewardsConfig"))
local PlaytimeRewardsLogic = require(Shared:WaitForChild("PlaytimeRewardsLogic"))
local ProductConfig = require(Shared:WaitForChild("ProductConfig"))
local KartConfig = require(Shared:WaitForChild("KartConfig"))
local CardConfig = require(Shared:WaitForChild("CardConfig"))
local KillFxConfig = require(Shared:WaitForChild("KillFxConfig"))

local ShopService = {}
ShopService.MinBuyGap = 0.4 -- s between two BuyCase of one player (spam guard)
ShopService.MinSettingsGap = 0.5 -- s between two SaveSettings

local rng = Random.new() -- server-only; Random.new() without a seed = engine entropy
local lastBuy: { [Player]: number } = {}
local lastSettings: { [Player]: number } = {}

-- ---------------------------------------------------------------------------------------------------------- items

local function rarityOf(kind: string, id: string): string
	if kind == "Skill" then
		local c = CardConfig.Cards[id]
		return c and c.Rarity or "Common"
	elseif kind == "KillFx" then
		local f = KillFxConfig.ById[id]
		return f and f.rarity or "Common"
	end
	local b = BucksShopConfig.BucksCarById[id]
	local k = KartConfig.Cars[id]
	return (b and b.rarity) or (k and k.Rarity) or "Common"
end

local SET = { Skill = "OwnedCards", KillFx = "OwnedKillFx", Kart = "OwnedKarts" }

local function owns(d, kind: string, id: string): boolean
	if kind == "Skill" then
		return d.OwnedCards[id] == true or table.find(CardConfig.DefaultDeck, id) ~= nil
	elseif kind == "KillFx" then
		return d.OwnedKillFx[id] == true or id == KillFxConfig.Default
	end
	return d.OwnedKarts[id] == true or id == KartConfig.DefaultCar
end

local function rollOne(case): string
	local total = 0
	for _, r in case.rewards do
		total += r.chance
	end
	local x = rng:NextNumber() * total
	for _, r in case.rewards do
		x -= r.chance
		if x < 0 then
			return r.id
		end
	end
	return case.rewards[#case.rewards].id
end

-- rolls `count` items of `case`, writes them into the profile (inside Mutate: d = profile.Data) and adds refunds.
-- refundEach = bucks back per duplicate. Returns items for CaseResult and the refund total.
local function rollInto(d, case, count: number, refundEach: number)
	local items, refund = {}, 0
	for _ = 1, count do
		local id = rollOne(case)
		local isNew = not owns(d, case.kind, id)
		local back = isNew and 0 or refundEach
		if isNew then
			d[SET[case.kind]][id] = true
		end
		refund += back
		table.insert(items, { kind = case.kind, id = id, rarity = rarityOf(case.kind, id), isNew = isNew, refund = back })
	end
	d.Bucks += refund
	return items, refund
end

local function fail(player: Player, caseId: string, source: string, err: string)
	Net.CaseResult.Fire(player, { caseId = caseId, source = source, ok = false, error = err, spent = 0, refund = 0, items = {} })
end

-- free / already-paid roll (Robux receipt, daily reward): grant + CaseResult. false = profile not loaded.
local function grantCase(player: Player, case, count: number, refundEach: number, source: string): boolean
	local items, refund
	local ok = PlayerData.Mutate(player, function(d)
		items, refund = rollInto(d, case, count, refundEach)
	end)
	if not ok then
		return false
	end
	print(("[ShopService] %s case %s x%d → %d items, refund %d"):format(player.Name, case.id, count, #items, refund))
	Net.CaseResult.Fire(player, { caseId = case.id, source = source, ok = true, spent = 0, refund = refund, items = items })
	return true
end

-- ---------------------------------------------------------------------------------------------------------- bucks cases

local function onBuyCase(player: Player, v)
	local caseId = type(v) == "table" and type(v.caseId) == "string" and v.caseId or ""
	local case = BucksShopConfig.ById[caseId]
	local count = type(v) == "table" and v.count or 0
	if not case or not (count == 1 or count == 3 or count == 10) then
		return fail(player, caseId, "Bucks", "BadCase")
	end
	local now = os.clock()
	if lastBuy[player] and now - lastBuy[player] < ShopService.MinBuyGap then
		return fail(player, caseId, "Bucks", "Busy")
	end
	lastBuy[player] = now
	local price
	if v.deal then
		local today = BucksShopConfig.featured(os.time())
		if today ~= case or count ~= BucksShopConfig.Featured.amount then
			return fail(player, caseId, "Bucks", "DealOver") -- the deal rotated (00:00 UTC) or a wrong amount
		end
		price = BucksShopConfig.featuredPrice(case)
	else
		price = case.prices["x" .. count]
	end
	if type(price) ~= "number" or price <= 0 then
		return fail(player, caseId, "Bucks", "BadCase")
	end
	local d = PlayerData.Get(player)
	if not d then
		return fail(player, caseId, "Bucks", "NotLoaded")
	end
	if d.Bucks < price then
		return fail(player, caseId, "Bucks", "NoBucks")
	end
	local refundEach = math.floor(price / count * BucksShopConfig.DuplicateRefund)
	local items, refund
	PlayerData.Mutate(player, function(data) -- no yield between the balance check and the charge
		data.Bucks -= price
		items, refund = rollInto(data, case, count, refundEach)
	end)
	PlayerData.AddBucksSpent(player, price)
	print(("[ShopService] %s BuyCase %s x%d%s: -%d bucks, %d items, refund %d"):format(player.Name, caseId, count,
		v.deal and " (deal)" or "", price, #items, refund))
	Net.CaseResult.Fire(player, { caseId = caseId, source = "Bucks", ok = true, spent = price, refund = refund, items = items })
end

-- ---------------------------------------------------------------------------------------------------------- Robux (Monetization)

-- Robux case (Developer Product ShopCases[i].Count). Returns false when the profile is not loaded (receipt retried).
function ShopService.GrantRobuxCase(player: Player, count: number): boolean
	local case = BucksShopConfig.RobuxCase
	return grantCase(player, case, math.clamp(math.floor(count), 1, 10), case.refundBucks or 0, "Robux")
end

function ShopService.GrantBucksPack(player: Player, bucks: number): boolean
	print(("[ShopService] %s bucks pack +%d"):format(player.Name, bucks))
	return PlayerData.AddBucks(player, bucks)
end

function ShopService.GrantVip(player: Player): boolean
	return PlayerData.Mutate(player, function(d)
		d.Vip = true -- mirror() sets Player attribute Vip
		local kart = ProductConfig.VIP.Kart
		if type(kart) == "string" and kart ~= "" then
			d.OwnedKarts[kart] = true
		end
	end)
end

-- on join: the pass may have been bought outside the game (or on another server)
function ShopService.CheckVip(player: Player)
	local id = ProductConfig.VIP.GamePassId
	if id == 0 then
		return
	end
	local ok, owned = pcall(function()
		return game:GetService("MarketplaceService"):UserOwnsGamePassAsync(player.UserId, id)
	end)
	if ok and owned then
		local d = PlayerData.Get(player)
		if d and not d.Vip then
			ShopService.GrantVip(player)
		end
	end
end

-- ---------------------------------------------------------------------------------------------------------- daily

local DAYS = #DailyRewardsConfig.Days

-- → day 1..7 to claim / claimed today, claimed?, streak shown, today's UTC day number
local function dailyOf(d, now: number)
	local r = d.DailyRewards
	local today = now // 86400
	if r.LastDay == today then
		local day = math.clamp(r.Day, 1, DAYS)
		return day, true, day, today
	end
	local day
	if r.LastDay == today - 1 then
		day = r.Day % DAYS + 1 -- next day of the streak (after day 7 → day 1)
	elseif DailyRewardsConfig.ResetOnMiss or r.LastDay < 0 then
		day = 1
	else
		day = r.Day % DAYS + 1
	end
	return day, false, day - 1, today
end

local function sendDaily(player: Player, justClaimed: boolean, bucks: number)
	local d = PlayerData.Get(player)
	if not d then
		return
	end
	local now = os.time()
	local day, claimed, streak, today = dailyOf(d, now)
	Net.DailyState.Fire(player, {
		day = day,
		claimed = claimed,
		streak = streak,
		nextAt = (today + 1) * 86400,
		justClaimed = justClaimed,
		bucks = bucks,
	})
end

local function onClaimDaily(player: Player)
	local d = PlayerData.Get(player)
	if not d then
		return
	end
	local day, claimed, _, today = dailyOf(d, os.time())
	if claimed then
		return sendDaily(player, false, 0)
	end
	local reward = DailyRewardsConfig.Days[day]
	local bucks = 0
	PlayerData.Mutate(player, function(data)
		data.DailyRewards.Day = day
		data.DailyRewards.LastDay = today
		if reward.kind == "Bucks" then
			bucks = math.max(0, math.floor(reward.amount or 0))
			data.Bucks += bucks
		end
	end)
	print(("[ShopService] %s ClaimDaily day %d → %s"):format(player.Name, day,
		reward.kind == "Bucks" and (bucks .. " bucks") or tostring(reward.caseId)))
	sendDaily(player, true, bucks)
	if reward.kind == "Case" then
		local case = BucksShopConfig.ById[reward.caseId]
		if case then
			grantCase(player, case, 1, math.floor(case.prices.x1 * BucksShopConfig.DuplicateRefund), "Daily")
		else
			warn("[ShopService] DailyRewardsConfig: unknown caseId", reward.caseId)
		end
	end
end

-- ---------------------------------------------------------------------------------------------------------- playtime

-- Live segment. base + (now - at) = cumulative seconds. claimed mirrors the profile so a rejoin cannot pay a slot twice.
local playSessions: { [Player]: { base: number, at: number, claimed: { [string]: boolean } } } = {}

local function playNow(): number
	return workspace:GetServerTimeNow()
end

local function playSeconds(s): number
	return PlaytimeRewardsLogic.played(s.base, s.at, playNow())
end

local function claimedList(set: { [string]: boolean }): { string }
	local ids = {}
	for _, slot in PlaytimeRewardsConfig.Slots do
		if set[slot.id] then
			table.insert(ids, slot.id)
		end
	end
	return ids
end

local function ensurePlay(player: Player)
	local existing = playSessions[player]
	if existing then
		return existing
	end
	local d = PlayerData.Get(player)
	local saved = d and d.PlaytimeRewards or nil
	local claimed = PlaytimeRewardsLogic.claimedSet(saved and saved.Claimed or nil)
	local session = {
		base = math.max(0, math.floor(saved and saved.Seconds or 0)),
		at = playNow(),
		claimed = claimed,
	}
	playSessions[player] = session
	return session
end

local function sendPlaytime(player: Player)
	local s = playSessions[player]
	if not s then
		return
	end
	local seconds = playSeconds(s)
	Net.PlaytimeState.Fire(player, {
		seconds = math.clamp(seconds, 0, 4294967295),
		at = playNow(),
		claimed = claimedList(s.claimed),
	})
end

-- Write the clock onto the profile without PlayerDataSync (the track has its own event).
local function storeSeconds(player: Player, seconds: number)
	local d = PlayerData.Get(player)
	if d and type(d.PlaytimeRewards) == "table" then
		d.PlaytimeRewards.Seconds = seconds
	end
end

local function onClaimPlaytime(player: Player, id: any)
	if type(id) ~= "string" or not PlayerData.Get(player) then
		return
	end
	local s = ensurePlay(player)
	local played = playSeconds(s)
	local ok = PlaytimeRewardsLogic.canClaim(id, played, s.claimed)
	if not ok then
		sendPlaytime(player)
		return
	end
	local slot = PlaytimeRewardsConfig.Get(id)
	if not slot then
		return
	end
	local bucks = 0
	local wrote = PlayerData.Mutate(player, function(data)
		local track = data.PlaytimeRewards
		if type(track) ~= "table" then
			track = { Seconds = 0, Claimed = {} }
			data.PlaytimeRewards = track
		end
		track.Seconds = played
		if type(track.Claimed) ~= "table" then
			track.Claimed = {}
		end
		if slot.kind == "Bucks" then
			bucks = math.max(0, math.floor(slot.amount or 0))
			data.Bucks += bucks
		end
		if not table.find(track.Claimed, id) then
			table.insert(track.Claimed, id)
		end
	end)
	if not wrote then
		return
	end
	s.claimed[id] = true
	s.base = played
	s.at = playNow()
	print(("[ShopService] %s ClaimPlaytime %s → %s"):format(player.Name, id,
		slot.kind == "Bucks" and (bucks .. " bucks") or tostring(slot.caseId)))
	sendPlaytime(player)
	if slot.kind == "Case" then
		local case = BucksShopConfig.ById[slot.caseId]
		if case then
			grantCase(player, case, 1, math.floor(case.prices.x1 * BucksShopConfig.DuplicateRefund), "Playtime")
		else
			warn("[ShopService] PlaytimeRewardsConfig: unknown caseId", slot.caseId)
		end
	end
end

-- Robux Skip All. Unlocks every slot by writing the last offset onto the profile. Does not claim them.
function ShopService.SkipPlaytime(player: Player): boolean
	if not PlayerData.Get(player) then
		return false
	end
	local s = ensurePlay(player)
	local played = math.max(playSeconds(s), PlaytimeRewardsLogic.maxOffsetSec())
	local wrote = PlayerData.Mutate(player, function(data)
		local track = data.PlaytimeRewards
		if type(track) ~= "table" then
			track = { Seconds = 0, Claimed = {} }
			data.PlaytimeRewards = track
		end
		track.Seconds = played
	end)
	if not wrote then
		return false
	end
	s.base = played
	s.at = playNow()
	print(("[ShopService] %s SkipPlaytime → %d s"):format(player.Name, played))
	sendPlaytime(player)
	return true
end

-- ---------------------------------------------------------------------------------------------------------- settings

local function sendSettings(player: Player)
	local d = PlayerData.Get(player)
	if not d then
		return
	end
	local s = d.Settings
	Net.SettingsSync.Fire(player, {
		musicVolume = s.MusicVolume,
		sfxVolume = s.SfxVolume,
		cameraShake = s.CameraShake == true,
		effectsQuality = s.EffectsQuality == "Low" and "Low" or "High",
		language = s.Language == "RU" and "RU" or "EN",
	})
end

local function onSaveSettings(player: Player, v)
	local now = os.clock()
	if type(v) ~= "table" or (lastSettings[player] and now - lastSettings[player] < ShopService.MinSettingsGap) then
		return
	end
	lastSettings[player] = now
	local function vol(x)
		return (type(x) == "number" and x == x) and math.clamp(x, 0, 1) or nil
	end
	local d = PlayerData.Get(player)
	if not d then
		return
	end
	local s = d.Settings -- settings are not shown by PlayerDataSync → write directly, no resync needed
	s.MusicVolume = vol(v.musicVolume) or s.MusicVolume
	s.SfxVolume = vol(v.sfxVolume) or s.SfxVolume
	s.CameraShake = v.cameraShake == true
	s.EffectsQuality = v.effectsQuality == "Low" and "Low" or "High"
	s.Language = v.language == "RU" and "RU" or "EN"
end

-- ---------------------------------------------------------------------------------------------------------- start

local function check()
	for _, case in BucksShopConfig.Cases do
		for _, r in case.rewards do
			local okId = (case.kind == "Skill" and CardConfig.Cards[r.id]) or (case.kind == "KillFx" and KillFxConfig.ById[r.id])
				or (case.kind == "Kart" and BucksShopConfig.BucksCarById[r.id])
			if not okId then
				warn(("[ShopService] BucksShopConfig %s: unknown %s id %s"):format(case.id, case.kind, r.id))
			end
		end
	end
	for _, r in BucksShopConfig.RobuxCase.rewards do
		if not KartConfig.Cars[r.id] then
			warn("[ShopService] RobuxCase: unknown kart", r.id)
		end
	end
end

local function onLoaded(player: Player)
	sendDaily(player, false, 0)
	ensurePlay(player)
	sendPlaytime(player)
	sendSettings(player)
	task.spawn(ShopService.CheckVip, player)
end

local started = false
function ShopService.Start()
	if started then
		return
	end
	started = true
	check()
	Net.BuyCase.On(onBuyCase)
	Net.ClaimDaily.On(onClaimDaily)
	Net.ClaimPlaytime.On(onClaimPlaytime)
	Net.SaveSettings.On(onSaveSettings)
	PlayerData.OnLoaded:Connect(onLoaded)
	for _, p in Players:GetPlayers() do
		if PlayerData.IsLoaded(p) then
			task.spawn(onLoaded, p)
		end
	end
	Players.PlayerRemoving:Connect(function(p)
		local s = playSessions[p]
		if s then
			storeSeconds(p, playSeconds(s))
			playSessions[p] = nil
		end
		lastBuy[p] = nil
		lastSettings[p] = nil
	end)
	-- Persist the clock between claims. PlayerData.PlayerRemoving can EndSession first, so this is the save.
	task.spawn(function()
		while true do
			task.wait(5)
			for player, s in playSessions do
				if player.Parent then
					local played = playSeconds(s)
					storeSeconds(player, played)
					s.base = played
					s.at = playNow()
					sendPlaytime(player)
				end
			end
		end
	end)
	if RunService:IsStudio() then
		ShopService.Dev = true -- Monetization wires ShopTest (Robux keys need its product tables)
	end
end

-- Studio-only helpers for ShopTest (Monetization)
function ShopService.DevResetDaily(player: Player)
	PlayerData.Mutate(player, function(d)
		d.DailyRewards.LastDay = d.DailyRewards.LastDay - 1 -- «yesterday» → the streak continues, today claimable
	end)
	sendDaily(player, false, 0)
end

return ShopService
