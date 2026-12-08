--!strict
-- Экономика на клиенте (UI v4 этап 5): состояние EconomyClient (для UI магазина/кейсов) и VIP-тег в чате.

local economy = script.Parent:WaitForChild("economy")
require(economy:WaitForChild("EconomyClient")).start()
require(economy:WaitForChild("ChatTags")).start()
