--!strict
-- Analytics/Hooks (coder analytics, 14.11): доменные вызовы аналитики поверх ядра AnalyticsService.
-- Сервисы зовут их одной строкой: Analytics.RunRiding(player, zone), Analytics.Cash(...), Analytics.Prompt(...) и т. д.
-- Здесь же: сессия (Joined / SessionStart), выход (Exit / ExitInfo), id товара → ключ для отказов от покупки.
local Players = game:GetService("Players")
local MarketplaceService = game:GetService("MarketplaceService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local ProductConfig = require(Shared:WaitForChild("ProductConfig"))
local EconomyConfig = require(Shared:WaitForChild("EconomyConfig"))
local Config = require(script.Parent:WaitForChild("Config"))
local DataService = require(script.Parent.Parent:WaitForChild("Services"):WaitForChild("DataService"))

local E = Config.Events

return function(A: any, states: { [Player]: any })
	local function rideState(player: Player): string
		local s = player:GetAttribute("RideState")
		return if type(s) == "string" then s else "Lobby"
	end

	-- ── Run ────────────────────────────────────────────────────────────────────────────────────────────
	-- Вход в цикл заезда: PlayMenu (окно PLAY) / DropIn (окно PLAY с арки) / Again (с итогов). Сессия до Riding — та же.
	function A.RunEntry(player: Player, how: string)
		local step = A.FunnelStep(player, "Run")
		A.Funnel(player, "Run", "Entry", step == 0 or step >= 3, how)
	end

	function A.RunStartChosen(player: Player, how: string, line: string?)
		local step = A.FunnelStep(player, "Run")
		A.Funnel(player, "Run", "StartChosen", step == 0 or step >= 3, how, line)
	end

	function A.RunRiding(player: Player, zone: number)
		local st = A.State(player)
		st.runs += 1
		st.trick, st.uber, st.zone = false, false, zone
		local step = A.FunnelStep(player, "Run")
		A.Funnel(player, "Run", "Riding", step == 0 or step >= 3, zone)
		local d = DataService.Get(player)
		if d and d.Stats.Runs >= 1 then
			A.Onboarding(player, "SecondRun")
		end
	end

	function A.RunTrick(player: Player, kind: string)
		local st = A.State(player)
		if st.trick or rideState(player) ~= "Riding" then
			return
		end
		st.trick = true
		A.Funnel(player, "Run", "FirstTrick", false, kind, st.zone)
	end

	function A.RunUber(player: Player, name: string)
		local st = A.State(player)
		if st.uber then
			return
		end
		st.uber = true
		A.Funnel(player, "Run", "FirstUber", false, name, st.zone)
		A.Custom(player, E.Uber, 1, name, st.zone, st.device)
	end

	function A.RunCrash(player: Player, crashType: string)
		local st = A.State(player)
		A.Custom(player, E.Crash, 1, crashType, st.zone, st.device)
	end

	-- info: outcome Finish|Crash|Abort, zone, meters, total (Cash заезда), bones (Cash за кости × множитель), record?
	function A.RunEnded(player: Player, info: { outcome: string, zone: number, meters: number, total: number, bones: number, record: string? })
		A.Funnel(player, "Run", "RunOver", false, info.outcome, info.zone)
		A.Funnel(player, "Run", "Results", false, info.outcome, info.zone)
		A.Onboarding(player, "FirstRunFinished")
		A.Custom(player, E.RunEnd, info.total, info.outcome, info.zone, Config.Bucket(Config.MeterBuckets, info.meters))
		local bones = math.clamp(math.floor(info.bones), 0, info.total)
		A.Cash(player, "Source", info.total - bones, "Gameplay", "Run", info.outcome, info.zone)
		A.Cash(player, "Source", bones, "Gameplay", "Bones", info.outcome, info.zone)
		if info.record then
			A.Custom(player, E.Record, 1, info.record, info.zone)
		end
	end

	-- После итогов: Again (новый старт) | Lobby (назад). Только если итоги были в этой сессии воронки.
	function A.RunNext(player: Player, how: string)
		if A.FunnelStep(player, "Run") >= 6 then
			A.Funnel(player, "Run", "Next", false, how)
		end
	end

	function A.Revive(player: Player, how: string, n: number)
		A.Custom(player, E.Revive, 1, how, n, A.State(player).zone, true)
	end

	-- ── прогресс ───────────────────────────────────────────────────────────────────────────────────────
	function A.LevelUp(player: Player, level: number, cash: number)
		A.State(player).level = level
		A.Progress(player, "PlayerLevel", level, "Level " .. level)
		A.Cash(player, "Source", cash, "Gameplay", "LevelUp", level)
	end

	function A.StartUnlocked(player: Player, zone: number, line: string, index: number, price: number)
		A.Cash(player, "Sink", price, "Shop", ("Start.%d.%s"):format(zone, line), index)
		A.Progress(player, "Map" .. zone, index, line)
		A.Onboarding(player, "FirstZoneUnlock")
	end

	function A.NoCash(player: Player, action: string, what: string?)
		A.Custom(player, E.NoCash, 1, action, what, A.State(player).device)
	end

	-- ── окна / магазин / кейсы ─────────────────────────────────────────────────────────────────────────
	function A.Window(player: Player, id: string, src: string)
		local st = A.State(player)
		st.window = id
		A.Custom(player, E.Window, 1, id, src, st.device)
		if id == "Shop" then
			A.Funnel(player, "RobuxPurchase", "ShopOpen", true, src)
		end
		if id == "Shop" or id == "CashShop" then
			A.Onboarding(player, "FirstShopOpen")
		elseif id == "Offer" then
			st.offerBought = false
			A.Custom(player, E.Offer, 1, "Shown", src)
		elseif id == "Play" and rideState(player) == "Lobby" then
			A.RunEntry(player, if src == "DropIn" then "DropIn" else "PlayMenu")
		end
	end

	function A.WindowClose(player: Player)
		local st = A.State(player)
		if st.window == "Offer" and not st.offerBought then
			A.Custom(player, E.Offer, 1, "Closed")
		elseif st.window == "Shop" and A.FunnelStep(player, "RobuxPurchase") < 3 then
			A.EndFunnel(player, "RobuxPurchase") -- закрыл, не нажав купить: следующая сессия — с нового ShopOpen
		end
		st.window = nil
	end

	function A.Tab(player: Player, kind: string, tab: string)
		A.Custom(player, E.Tab, 1, kind, tab)
		if kind == "Robux" and A.FunnelStep(player, "RobuxPurchase") >= 1 then
			A.Funnel(player, "RobuxPurchase", "TabView", false, tab)
		end
		if tab == "Cases" then
			local step = A.FunnelStep(player, "CaseOpen")
			A.Funnel(player, "CaseOpen", "CaseView", step == 0 or step >= 3, kind)
		end
	end

	function A.CaseContents(player: Player, caseId: string)
		A.Funnel(player, "CaseOpen", "ContentsView", A.FunnelStep(player, "CaseOpen") >= 3, caseId)
	end

	function A.CaseOpened(player: Player, caseId: string, count: number, source: string)
		A.Funnel(player, "CaseOpen", "Open", A.FunnelStep(player, "CaseOpen") >= 3, caseId, ("x%d %s"):format(count, source))
	end

	function A.CaseReveal(player: Player, caseId: string, rarity: string)
		if A.FunnelStep(player, "CaseOpen") == 3 then
			A.Funnel(player, "CaseOpen", "Reveal", false, caseId, rarity)
		end
	end

	function A.SecretPity(player: Player, itemId: string, n: number)
		A.Custom(player, E.SecretPity, n, itemId, nil, nil, true)
	end

	function A.FreeBoard(player: Player, result: string)
		A.Custom(player, E.FreeBoard, 1, result, A.State(player).device)
	end

	function A.Setting(player: Player, name: string, value: string)
		A.Custom(player, E.Setting, 1, name, value)
	end

	-- ── Robux ──────────────────────────────────────────────────────────────────────────────────────────
	function A.Prompt(player: Player, key: string, src: string)
		local st = A.State(player)
		st.prompt = { key = key, src = src, at = os.clock() }
		A.Custom(player, E.Prompt, 1, key, src, st.device, true)
		A.Onboarding(player, "FirstRobuxPrompt")
		if A.FunnelStep(player, "RobuxPurchase") >= 1 then
			A.Funnel(player, "RobuxPurchase", "ProductPrompted", false, key, src)
		end
	end

	local function srcOf(st: any, key: string): string
		local p = st.prompt
		return if p and p.key == key then p.src else "Unknown"
	end

	function A.Purchased(player: Player, key: string)
		local st = A.State(player)
		local p = ProductConfig.ByKey[key]
		local src = srcOf(st, key)
		A.Custom(player, E.Purchase, if p then p.PriceR else 0, key, src, st.device, true)
		A.Onboarding(player, "FirstRobuxPurchase")
		if A.FunnelStep(player, "RobuxPurchase") >= 1 then
			A.Funnel(player, "RobuxPurchase", "Purchased", false, key, src)
		end
		if string.match(key, "^Offer%.") then
			st.offerBought = true
			A.Custom(player, E.Offer, 1, "Bought", src, nil, true)
		end
		st.prompt = nil
	end

	function A.Cancelled(player: Player, key: string)
		local st = A.State(player)
		A.Custom(player, E.Cancel, 1, key, srcOf(st, key), st.device, true)
		st.prompt = nil
	end

	-- ── сессия и выход ─────────────────────────────────────────────────────────────────────────────────
	local function onLoaded(player: Player, d: any)
		local st = A.State(player)
		st.tutorial = d.TutorialDone == true
		st.level = tonumber(d.Level) or 1
		A.Onboarding(player, "Joined")
	end

	function A.SessionStart(player: Player)
		local st = A.State(player)
		local d = DataService.Get(player)
		local runs = if d then d.Stats.Runs else 0
		A.Custom(player, E.Session, 1, st.device, if runs == 0 then "New" else "Returning", Config.Bucket(Config.LevelBuckets, st.level))
	end

	local function onRemoving(player: Player)
		local st = states[player]
		if not st then
			return
		end
		local phase = if st.window then "Window:" .. st.window else rideState(player)
		local secs = os.clock() - st.t0
		A.Custom(player, E.Exit, math.floor(secs / 6) / 10, phase, Config.Bucket(Config.DurationBuckets, secs),
			Config.Bucket(Config.RunBuckets, st.runs), true)
		A.Custom(player, E.ExitInfo, 1, if st.tutorial then "TutorialDone" else "TutorialNotDone", st.device,
			Config.Bucket(Config.LevelBuckets, st.level), true)
		task.defer(function()
			states[player] = nil
		end)
	end

	-- id developer product / game pass → ключ ProductConfig (для отказов и покупок пропусков)
	local productKey: { [number]: string } = {}
	local passKey: { [number]: string } = {}
	local function buildIds()
		for _, p in ProductConfig.List do
			if p.Id ~= 0 then
				if p.Kind == "Pass" then
					passKey[p.Id] = p.Key
				else
					productKey[p.Id] = p.Key
				end
			end
		end
		for _, p in (EconomyConfig :: any).Revive.Products do
			if p.Id ~= 0 then
				productKey[p.Id] = "Revive"
			end
		end
	end

	function A.StartHooks()
		buildIds()
		DataService.OnLoaded:Connect(onLoaded)
		for _, p in Players:GetPlayers() do
			local d = DataService.Get(p)
			if d then
				onLoaded(p, d)
			end
		end
		Players.PlayerRemoving:Connect(onRemoving)
		pcall(function()
			MarketplaceService.PromptProductPurchaseFinished:Connect(function(userId: number, productId: number, bought: boolean)
				local player = Players:GetPlayerByUserId(userId)
				local key = productKey[productId]
				if player and key and not bought then
					A.Cancelled(player, key) -- купленное логирует ProductService.Grant (после выдачи)
				end
			end)
		end)
		MarketplaceService.PromptGamePassPurchaseFinished:Connect(function(player: Player, passId: number, bought: boolean)
			local key = passKey[passId]
			if key then
				if bought then
					A.Purchased(player, key)
				else
					A.Cancelled(player, key)
				end
			end
		end)
	end
end
