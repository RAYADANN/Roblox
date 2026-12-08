--!strict
-- Robux-покупка скина с витрины лобби: вид предложений "stand:<SkinKey>" для Catalog (PurchaseServer ведёт чек,
-- намерение, дедуп, подарки). Продукт — StandLogic.productFor (свой Skin_<Knife>_<Skin> или Limited по редкости).
-- Витрина с id продукта 0 покупку не запускает (клиент показывает «скоро» и открывает Shop).

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local EconomyConfig = require(ReplicatedStorage.shared.config.EconomyConfig)
local CaseLogic = require(ReplicatedStorage.shared.economy.CaseLogic)
local StandLogic = require(ReplicatedStorage.shared.lobbyhub.StandLogic)
local Catalog = require(script.Parent.Parent.economy.Catalog)

local StandOffers = {}

function StandOffers.start()
	Catalog.registerKind(StandLogic.OfferKind, {
		resolve = function(id: string)
			local info = StandLogic.info(id, "Robux")
			if not info or info.priceKind ~= "Robux" or not info.product then
				return nil
			end
			return { product = info.product }
		end,
		grant = function(data: any, id: string)
			local item, kind = StandLogic.item(id)
			if not item or not kind then
				return
			end
			local g = CaseLogic.grantItem(
				data.loadout,
				{ kind = kind, id = id, rarity = item.rarity } :: any,
				EconomyConfig.DuplicateCoins,
				EconomyConfig.GrantKnifeWithSkin,
				Catalog.knifeIsFree
			)
			if g.duplicate then
				data.coins += g.coins -- уже был (купил на другом сервере) — компенсация как у кейсов
			end
		end,
		owns = function(data: any, id: string): boolean
			local _, kind = StandLogic.item(id)
			local set = kind and data.loadout.owned[kind]
			return set ~= nil and set[id] == true
		end,
	})
end

return StandOffers
