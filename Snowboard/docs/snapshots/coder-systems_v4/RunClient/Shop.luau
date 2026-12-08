--!strict
-- Shop (coder-systems v3): действия кастомизации и Robux для ui (через RunClient). Ответы: Store.ShopReply,
-- Store.CaseResult, Store.DataChanged. Robux-покупки открывает клиент (MarketplaceService) по Id из конфигов;
-- Id = 0 (товар ещё не создан Daniil) → в Studio бесплатная выдача через DevAction, вне Studio — warn.
local RunService = game:GetService("RunService")
local Players = game:GetService("Players")
local MarketplaceService = game:GetService("MarketplaceService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Shared = ReplicatedStorage:WaitForChild("Shared")
local EconomyConfig = require(Shared:WaitForChild("EconomyConfig"))
local CosmeticConfig = require(Shared:WaitForChild("CosmeticConfig"))
local Net = require(script.Parent.Parent:WaitForChild("net"):WaitForChild("NetClient"))

local Shop = {}
local player = Players.LocalPlayer

local function dev(key: string)
	if RunService:IsStudio() then
		Net.DevAction.Fire({ key = key })
	else
		warn("[Shop] product id = 0 (not created yet):", key)
	end
end

function Shop.BuyItem(id: string)
	local it = CosmeticConfig.ById[id]
	if it and it.Source == "Robux" then
		if it.RobuxId and it.RobuxId ~= 0 then
			MarketplaceService:PromptProductPurchase(player, it.RobuxId)
		else
			dev("Items.All")
		end
		return
	end
	Net.BuyItem.Fire({ id = id })
end

-- Надеть предмет; слот берётся из каталога. Слоты доски — через SetBoardCustom.
function Shop.EquipItem(id: string)
	local it = CosmeticConfig.ById[id]
	if it then
		Net.EquipItem.Fire({ slot = it.Slot, id = id })
	end
end

function Shop.UnequipSlot(slot: string)
	Net.EquipItem.Fire({ slot = slot, id = "" })
end

-- part: "Graphic" | "EdgeColor" | "Bindings" | "Sticker"; id = "" → по умолчанию
function Shop.SetBoardCustom(boardId: string, part: string, id: string)
	Net.SetBoardCustom.Fire({ board = boardId, part = part :: any, id = id })
end

-- Кейс за Cash: count 1 | 3 | 10
function Shop.OpenCase(caseId: string, count: number)
	Net.OpenCase.Fire({ caseId = caseId, count = count })
end

-- Кейс за Robux: count 1 | 3 | 10
function Shop.BuyCaseRobux(caseId: string, count: number)
	local case = CosmeticConfig.CaseById[caseId]
	local prod = case and (case.Robux :: any)["x" .. count]
	if not prod then
		return
	end
	if prod.Id ~= 0 then
		MarketplaceService:PromptProductPurchase(player, prod.Id)
	else
		dev(("Case.%s.%d"):format(caseId, count))
	end
end

-- key: "CashX2" | "VIP" | "ExclusiveBoard"
function Shop.BuyPass(key: string)
	local pass = (EconomyConfig.Robux.Passes :: any)[key]
	if not pass then
		return
	end
	if pass.Id ~= 0 then
		MarketplaceService:PromptGamePassPurchase(player, pass.Id)
	else
		dev(({ CashX2 = "Robux.X2", VIP = "Robux.VIP", ExclusiveBoard = "Robux.Comet" } :: any)[key])
	end
end

-- i = 1..3 (EconomyConfig.Robux.CashPacks)
function Shop.BuyCashPack(i: number)
	local pack = EconomyConfig.Robux.CashPacks[i]
	if not pack then
		return
	end
	if pack.Id ~= 0 then
		MarketplaceService:PromptProductPurchase(player, pack.Id)
	else
		dev("Robux.Pack" .. i)
	end
end

return Shop
