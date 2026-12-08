--!strict
-- Клиент Battle Pass (UI v4 этап 7): состояние из PassSync + действия. Ничего не решает сам — тиры, Claim и
-- покупки проверяет сервер (PassServer / PurchaseServer). UI окна Pass читает только отсюда.

local HttpService = game:GetService("HttpService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Signal = require(ReplicatedStorage.Packages.Signal)
local PassConfig = require(ReplicatedStorage.shared.config.PassConfig)
local PassLogic = require(ReplicatedStorage.shared.pass.PassLogic)
local Zap = require(script.Parent.Parent.net.NetClient)

export type State = {
	loaded: boolean,
	season: number,
	xp: number,
	premium: boolean,
	free: string,
	prem: string,
	endsAt: number,
}

local PassClient = {}

PassClient.Changed = Signal.new() -- (state)
PassClient.Event = Signal.new() -- (kind, data) — claimed | claimFailed | xp (см. net.zap PassEvent)

local state: State = {
	loaded = false,
	season = PassConfig.Season.number,
	xp = 0,
	premium = false,
	free = string.rep("0", PassConfig.Tiers),
	prem = string.rep("0", PassConfig.Tiers),
	endsAt = PassConfig.Season.endsAt,
}

function PassClient.getState(): State
	return state
end

-- Наград, готовых к CLAIM (бейдж дока).
function PassClient.claimable(s: State?): number
	local st = s or state
	if not st.loaded then
		return 0
	end
	return PassLogic.countClaimable(st :: any, PassConfig :: any)
end

function PassClient.request()
	Zap.PassRequest.Fire({ v = 1 })
end

function PassClient.claim(tier: number, track: string)
	Zap.PassClaim.Fire({ tier = tier, track = track })
end

-- Robux: "Premium" | "Tier1" | "Tier10"; giftTo — UserId друга (только Premium). Окно оплаты открывает сервер.
function PassClient.purchase(what: string, giftTo: number?)
	Zap.ShopPurchase.Fire({ offer = "bp:" .. what, giftTo = giftTo })
end

local started = false
function PassClient.start()
	if started then
		return
	end
	started = true
	Zap.PassSync.On(function(data)
		local ok, t = pcall(HttpService.JSONDecode, HttpService, data.json)
		if not ok or type(t) ~= "table" then
			warn("[Pass] bad PassSync")
			return
		end
		state = {
			loaded = true,
			season = tonumber(t.season) or PassConfig.Season.number,
			xp = tonumber(t.xp) or 0,
			premium = t.premium == true,
			free = if type(t.free) == "string" then t.free else state.free,
			prem = if type(t.prem) == "string" then t.prem else state.prem,
			endsAt = tonumber(t.endsAt) or PassConfig.Season.endsAt,
		}
		PassClient.Changed:Fire(state)
	end)
	Zap.PassEvent.On(function(data)
		local ok, t = pcall(HttpService.JSONDecode, HttpService, data.json)
		PassClient.Event:Fire(data.kind, if ok then t else {})
	end)
	-- Покупка пасса/тиров (или подарок пасса мне) прошла — состояние пасса изменилось: запросить заново.
	Zap.ShopResult.On(function(r)
		if r.ok and type(r.offer) == "string" and string.sub(r.offer, 1, 3) == "bp:" then
			PassClient.request()
		end
	end)
	Zap.GiftReceived.On(function(g)
		if type(g.offer) == "string" and string.sub(g.offer, 1, 3) == "bp:" then
			PassClient.request()
		end
	end)
	PassClient.request()
end

return PassClient
