--!nonstrict
-- ShopClient (client, coder-shop 07.11): the client end of the shop backend (server ShopService / Monetization).
-- Windows call the request functions; the server answers with Zap events:
--   ShopClient.buyCase(caseId, count, deal?)  → Net.BuyCase       → CaseResult → CaseOpening.Play(result) (queued)
--   ShopClient.claimDaily()                   → Net.ClaimDaily    → DailyState (+ CaseResult source=Daily)
--   ShopClient.daily() → { day, claimed, streak, nextAt, justClaimed, bucks }? ; ShopClient.dailyChanged (Signal)
--   ShopClient.claimPlaytime(id)              → Net.ClaimPlaytime → PlaytimeState (+ CaseResult source=Playtime)
--   ShopClient.skipPlaytime()                 → PromptProductPurchase, or ShopTest "Playtime.Skip" while the id is 0
--   ShopClient.playtime() → { seconds, at, claimed }? ; ShopClient.playtimeChanged (Signal)
--   The first DailyState of a join with claimed = false opens the DailyRewards window (no lobby button).
--   ShopClient.caseResult (Signal: result) — every CaseResult, also failed ones (ok = false, error = ...)
--   ShopClient.devPurchase(key) → Net.ShopTest (Studio, product id 0)
-- Settings: SettingsStore changes are saved to the profile (Net.SaveSettings, 1 s debounce); SettingsSync after the
-- profile loads fills SettingsStore. Start() is called once by KartUI.client. Net is required lazily, so Hoarcekat
-- stories that require windows (BucksShop/Info, Rewards) do not need the game running.
local RunService = game:GetService("RunService")
local MarketplaceService = game:GetService("MarketplaceService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Signal = require(ReplicatedStorage:WaitForChild("Packages").Signal)
local ProductConfig = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("ProductConfig"))

local ShopClient = {}
ShopClient.dailyChanged = Signal.new()
ShopClient.playtimeChanged = Signal.new()
ShopClient.caseResult = Signal.new()

local Net = nil
local function net()
	if not Net and RunService:IsRunning() and RunService:IsClient() then
		Net = require(script.Parent:WaitForChild("net"):WaitForChild("NetClient"))
	end
	return Net
end

local daily = nil
local playtime = nil
local openedDaily = false

function ShopClient.daily()
	return daily
end

function ShopClient.playtime()
	return playtime
end

function ShopClient.buyCase(caseId: string, count: number, deal: boolean?): boolean
	local n = net()
	if not n then
		return false
	end
	n.BuyCase.Fire({ caseId = caseId, count = count, deal = deal == true })
	return true
end

function ShopClient.claimDaily(): boolean
	local n = net()
	if not n then
		return false
	end
	n.ClaimDaily.Fire()
	return true
end

function ShopClient.claimPlaytime(id: string): boolean
	local n = net()
	if not n or type(id) ~= "string" then
		return false
	end
	n.ClaimPlaytime.Fire(id)
	return true
end

-- Unlock every remaining timed-reward slot. Product id 0: Studio grants it through ShopTest; live game waits
-- for the Developer Product id. A real id opens the Robux prompt (Monetization grants it from the receipt).
function ShopClient.skipPlaytime(): boolean
	local product = ProductConfig.PlaytimeSkip
	if not product or product.ProductId == 0 then
		return ShopClient.devPurchase("Playtime.Skip")
	end
	MarketplaceService:PromptProductPurchase(Players.LocalPlayer, product.ProductId)
	return true
end

function ShopClient.devPurchase(key: string): boolean
	local n = net()
	if not n or not RunService:IsStudio() then
		return false
	end
	n.ShopTest.Fire(key)
	return true
end

-- CaseOpening queue: one scene at a time
local queue, busy = {}, false
local function pump()
	if busy or #queue == 0 then
		return
	end
	busy = true
	local result = table.remove(queue, 1)
	local CaseOpening = require(script.Parent:WaitForChild("ui"):WaitForChild("CaseOpening"))
	local ok, p = pcall(CaseOpening.Play, result)
	local function nextOne()
		busy = false
		pump()
	end
	if ok and type(p) == "table" and p.finally then
		p:finally(nextOne)
	else
		if not ok then
			warn("[ShopClient] CaseOpening.Play failed:", p)
		end
		nextOne()
	end
end

local started = false
function ShopClient.Start()
	if started or not net() then
		return
	end
	started = true
	local SettingsStore = require(script.Parent:WaitForChild("ui"):WaitForChild("SettingsStore"))

	Net.CaseResult.On(function(r)
		if r.ok then
			print(("[ShopClient] CaseResult %s (%s): %d items, spent %d, refund %d"):format(r.caseId, r.source, #r.items, r.spent, r.refund))
			table.insert(queue, r)
			pump()
		else
			print(("[ShopClient] CaseResult %s refused: %s"):format(r.caseId, tostring(r.error)))
		end
		ShopClient.caseResult:Fire(r)
	end)
	Net.DailyState.On(function(s)
		daily = s
		ShopClient.dailyChanged:Fire(s)
		-- Next-day reward: show the calendar once per join. The Rewards button is the timed track.
		if not openedDaily and s.claimed == false then
			openedDaily = true
			local ui = script.Parent:FindFirstChild("ui")
			local store = ui and ui:FindFirstChild("WindowStore")
			if store then
				require(store).open("DailyRewards")
			end
		end
	end)
	Net.PlaytimeState.On(function(s)
		playtime = s
		ShopClient.playtimeChanged:Fire(s)
	end)

	local loading = false
	Net.SettingsSync.On(function(s)
		loading = true
		SettingsStore.load({
			MusicVolume = s.musicVolume,
			SfxVolume = s.sfxVolume,
			CameraShake = s.cameraShake,
			EffectsQuality = s.effectsQuality,
			Language = s.language,
		})
		loading = false
	end)
	local pending = false
	SettingsStore.changed:Connect(function()
		if loading or pending then
			return
		end
		pending = true
		task.delay(1, function()
			pending = false
			local v = SettingsStore.all()
			Net.SaveSettings.Fire({
				musicVolume = v.MusicVolume,
				sfxVolume = v.SfxVolume,
				cameraShake = v.CameraShake == true,
				effectsQuality = v.EffectsQuality == "Low" and "Low" or "High",
				language = v.Language == "RU" and "RU" or "EN",
			})
		end)
	end)
end

return ShopClient
