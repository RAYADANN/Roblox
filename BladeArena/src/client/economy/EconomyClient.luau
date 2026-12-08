--!strict
-- Клиент экономики (UI v4 этап 5): состояние из EconomySync + действия. UI магазина/кейсов читает только отсюда.
-- Ничего не решает сам: цены/шансы/владение проверяет сервер; клиент лишь показывает и шлёт запросы.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Signal = require(ReplicatedStorage.Packages.Signal)
local Zap = require(script.Parent.Parent.net.NetClient)

export type State = {
	loaded: boolean,
	coins: number,
	gems: number,
	cases: { [string]: number }, -- caseId → сколько в инвентаре
	dailyAt: number, -- UTC: следующий бесплатный Daily Case
	doubleCoins: boolean,
	vip: boolean,
	limited: { string }, -- offer "limited:<скин>" × 3 (слоты по порядку)
	limitedEnds: number, -- UTC: смена ротации («New skins in 3m 47s»)
	featured: { string }, -- offer'ы Featured (первый — большая карточка)
	bought: { [string]: number }, -- offer → сколько раз куплено
	pity: { [string]: number }, -- ui-vote: caseId → открытий подряд без гарантированной редкости (CasesConfig.pity)
}

local EconomyClient = {}

EconomyClient.Changed = Signal.new() -- (state)
EconomyClient.CaseOpened = Signal.new() -- (payload CaseOpened: { caseId, results = { kind, id, rarity, duplicate, coins, knifeUnlocked?, win, tiles } })
EconomyClient.Result = Signal.new() -- (payload ShopResult: { action, ok, reason?, offer?, giftTo? })
EconomyClient.GiftReceived = Signal.new() -- (payload: { offer, fromUserId, fromName })

local state: State = {
	loaded = false,
	coins = 0,
	gems = 0,
	cases = {},
	dailyAt = 0,
	doubleCoins = false,
	vip = false,
	limited = {},
	limitedEnds = 0,
	featured = {},
	bought = {},
	pity = {},
}

function EconomyClient.getState(): State
	return state
end

function EconomyClient.request()
	Zap.EconomyRequest.Fire({ v = 1 })
end

function EconomyClient.buyCase(caseId: string, count: number, useGems: boolean)
	Zap.CaseBuy.Fire({ caseId = caseId, count = count, gems = useGems })
end

function EconomyClient.openCase(caseId: string, count: number)
	Zap.CaseOpen.Fire({ caseId = caseId, count = count })
end

-- Robux-покупка или подарок (giftTo — UserId друга). Окно оплаты откроет сервер.
function EconomyClient.purchase(offer: string, giftTo: number?)
	Zap.ShopPurchase.Fire({ offer = offer, giftTo = giftTo })
end

local started = false
function EconomyClient.start()
	if started then
		return
	end
	started = true
	Zap.EconomySync.On(function(data)
		local cases = {}
		for _, c in data.cases do
			cases[c.id] = c.n
		end
		local bought = {}
		for _, b in data.bought do
			bought[b.offer] = b.n
		end
		local pity = {}
		for _, p in data.pity do
			pity[p.id] = p.n
		end
		state = {
			loaded = true,
			coins = data.coins,
			gems = data.gems,
			cases = cases,
			dailyAt = data.dailyAt,
			doubleCoins = data.doubleCoins,
			vip = data.vip,
			limited = data.limited,
			limitedEnds = data.limitedEnds,
			featured = data.featured,
			bought = bought,
			pity = pity,
		}
		EconomyClient.Changed:Fire(state)
	end)
	Zap.CaseOpened.On(function(data)
		EconomyClient.CaseOpened:Fire(data)
	end)
	Zap.ShopResult.On(function(data)
		EconomyClient.Result:Fire(data)
	end)
	Zap.GiftReceived.On(function(data)
		EconomyClient.GiftReceived:Fire(data)
	end)
	EconomyClient.request()
end

return EconomyClient
