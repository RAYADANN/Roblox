--!strict
-- Analytics/Hooks (coder analytics, 14.11; v2 19.11): доменные вызовы аналитики поверх ядра AnalyticsService.
-- Сервисы зовут их одной строкой: Analytics.RunRiding(player, zone), Analytics.Cash(...), Analytics.Prompt(...) и т. д.
-- Здесь же: id товара → ключ для отказов от покупки. Сессия, выход (Leave) и шаги онбординга по заездам — Analytics/Session.
local MarketplaceService = game:GetService("MarketplaceService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local ProductConfig = require(Shared:WaitForChild("ProductConfig"))
local EconomyConfig = require(Shared:WaitForChild("EconomyConfig"))
local Config = require(script.Parent:WaitForChild("Config"))

local E = Config.Events

return function(A: any, _states: { [Player]: any })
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

	-- старт принят сервером (PlayService GO! / RunManager drop-in) → воронка Run + онбординг Go
	function A.RunStartChosen(player: Player, how: string, line: string?)
		local step = A.FunnelStep(player, "Run")
		A.Funnel(player, "Run", "StartChosen", step == 0 or step >= 3, how, line)
		A.OnbGo(player)
	end

	function A.RunRiding(player: Player, zone: number)
		local st = A.State(player)
		st.runs += 1
		st.trick, st.uber, st.zone = false, false, zone
		st.inRun, st.runT0 = true, os.clock()
		local step = A.FunnelStep(player, "Run")
		A.Funnel(player, "Run", "Riding", step == 0 or step >= 3, zone)
		A.OnbRide(player) -- онбординг: RideStarted (1-й) / Run2Start (после Run1End)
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
		A.RunEndEvent(player, Config.OutcomeReasons[info.outcome] or info.outcome)
		local bones = math.clamp(math.floor(info.bones), 0, info.total)
		A.Cash(player, "Source", info.total - bones, "Gameplay", "Run", info.outcome, info.zone)
		A.Cash(player, "Source", bones, "Gameplay", "Bones", info.outcome, info.zone)
		if info.record then
			A.Custom(player, E.Record, 1, info.record, info.zone)
		end
		A.OnbRunEnded(player) -- онбординг: Run1End / Run2End / … (после туториала)
	end

	-- RunManager cancel(why): заезд снят без итогов (наверх / новый PLAY / таймаут / новый персонаж)
	function A.RunCancelled(player: Player, why: string)
		A.RunEndEvent(player, Config.CancelReasons[why] or "Other")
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
		if id == "Offer" then
			st.offerBought = false
			A.Custom(player, E.Offer, 1, "Shown", src)
		elseif id == "Play" then
			A.Onboarding(player, "PlayOpen")
			if rideState(player) == "Lobby" then
				A.RunEntry(player, if src == "DropIn" then "DropIn" else "PlayMenu")
			end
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
		pcall(function()
			MarketplaceService.PromptProductPurchaseFinished:Connect(function(userId: number, productId: number, bought: boolean)
				local player = game:GetService("Players"):GetPlayerByUserId(userId)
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
