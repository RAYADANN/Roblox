--!strict
-- Revive (coder-systems v3): клиент кнопки «возрождение» на экране краха (GDD: 9 Robux — продолжить заезд).
--   Offer(runId, used, onClose) — при крахе (RunClient): если ещё можно → сигнал Offered(info) для ui, окно
--   EconomyConfig.Revive.OfferSeconds. Пока предложение открыто (или идёт покупка) RunClient НЕ отправляет итоги.
--   Request() — игрок нажал REVIVE → ReviveReq (сервер: жетон / покупка Products[n] / Studio бесплатно).
--   Закрытие → Ended(reason) и onClose(revived): "Revived" | "Expired" | "Declined" | "Failed" | "Cancelled".
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local MarketplaceService = game:GetService("MarketplaceService")
local Players = game:GetService("Players")
local Signal = require(ReplicatedStorage:WaitForChild("Packages"):WaitForChild("Signal"))
local EconomyConfig = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("EconomyConfig"))
local Net = require(script.Parent.Parent:WaitForChild("net"):WaitForChild("NetClient"))
local Store = require(script.Parent:WaitForChild("Store"))

export type OfferInfo = {
	runId: number,
	price: number, -- Robux (0 = жетон: уже оплачено раньше)
	seconds: number, -- длина окна
	expiresAt: number, -- os.clock()
	revives: number, -- уже было в этом заезде
	token: boolean,
}
type Offer = { runId: number, expiresAt: number, buying: boolean, onClose: (boolean) -> () }

local Revive = {}
Revive.Offered = Signal.new() -- (OfferInfo)
Revive.Ended = Signal.new() -- (reason)

local cfg = EconomyConfig.Revive
local offer: Offer? = nil

local function close(reason: string, revived: boolean)
	local o = offer
	if not o then
		return
	end
	offer = nil
	Revive.Ended:Fire(reason)
	o.onClose(revived)
end

function Revive.Offer(runId: number, used: number, onClose: (boolean) -> ()): boolean
	close("Cancelled", false)
	if used >= cfg.MaxPerRun then
		return false
	end
	local tokens = if Store.Data then (Store.Data :: any).reviveTokens or 0 else 0
	local prod = cfg.Products[math.min(used + 1, #cfg.Products)]
	local o: Offer = { runId = runId, expiresAt = os.clock() + cfg.OfferSeconds, buying = false, onClose = onClose }
	offer = o
	Revive.Offered:Fire({
		runId = runId,
		price = if tokens > 0 then 0 else prod.PriceR,
		seconds = cfg.OfferSeconds,
		expiresAt = o.expiresAt,
		revives = used,
		token = tokens > 0,
	} :: OfferInfo)
	task.delay(cfg.OfferSeconds, function()
		if offer == o and not o.buying then
			close("Expired", false)
		end
	end)
	return true
end

function Revive.Pending(): boolean
	return offer ~= nil
end

function Revive.Request(): boolean
	local o = offer
	if not o or o.buying or os.clock() > o.expiresAt then
		return false
	end
	o.buying = true
	Net.ReviveReq.Fire({ runId = o.runId })
	task.delay(cfg.BuyTimeout, function()
		if offer == o then
			close("Failed", false)
		end
	end)
	return true
end

function Revive.Decline()
	if offer and not (offer :: Offer).buying then
		close("Declined", false)
	end
end

function Revive.Succeeded(runId: number)
	if offer and (offer :: Offer).runId == runId then
		close("Revived", true)
	end
end

-- Игрок ушёл (R / наверх): закрыть без отправки итогов из onClose.
function Revive.Cancel()
	local o = offer
	if o then
		offer = nil
		Revive.Ended:Fire("Cancelled")
	end
end

function Revive.Start()
	local ids: { [number]: boolean } = {}
	for _, p in cfg.Products do
		if p.Id ~= 0 then
			ids[p.Id] = true
		end
	end
	MarketplaceService.PromptProductPurchaseFinished:Connect(function(userId: number, productId: number, purchased: boolean)
		if userId == Players.LocalPlayer.UserId and ids[productId] and not purchased and offer and (offer :: Offer).buying then
			close("Failed", false)
		end
	end)
	Store.ShopReply:Connect(function(v: any)
		if v.action == "Revive" and not v.ok and offer and (offer :: Offer).buying then
			close("Failed", false)
		end
	end)
end

return Revive
