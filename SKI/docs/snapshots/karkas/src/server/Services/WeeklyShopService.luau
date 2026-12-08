--!strict
-- WeeklyShopService (coder-systems, Монетизация v5): витрина недели — покупка за Cash (Zap BuyWeekly).
-- Состав витрины считает WeeklyConfig.Current(os.time()) — так же, как клиент (детерминированно, без сети).
-- Robux-предметы витрины продаются как developer product "Weekly.<Id>" (ProductService, ProcessReceipt).
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Shared = ReplicatedStorage:WaitForChild("Shared")
local Net = require(script.Parent.Parent:WaitForChild("net"):WaitForChild("NetServer"))
local WeeklyConfig = require(Shared:WaitForChild("WeeklyConfig"))
local DataService = require(script.Parent:WaitForChild("DataService"))
local EconomyService = require(script.Parent:WaitForChild("EconomyService"))
local Analytics = require(script.Parent:WaitForChild("AnalyticsService")) -- analytics 14.11

local WeeklyShopService = {}
WeeklyShopService.MinGap = 0.5 -- с между покупками одного игрока

local last: { [Player]: number } = {}

function WeeklyShopService.Current(): WeeklyConfig.Rotation
	return WeeklyConfig.Current(os.time())
end

local function owns(d: any, e: WeeklyConfig.Entry): boolean
	return if e.Kind == "Board" then d.OwnedBoards[e.Id] == true else d.Cosmetics.Owned[e.Id] == true
end

local function onBuy(player: Player, v: { id: string })
	local e = WeeklyConfig.ById[v.id]
	local now = os.clock()
	if last[player] and now - last[player] < WeeklyShopService.MinGap then
		return EconomyService.Reply(player, "Weekly", false, "Busy", v.id)
	end
	last[player] = now
	local d = DataService.Get(player)
	if not d then
		return EconomyService.Reply(player, "Weekly", false, "NotLoaded", v.id)
	elseif not e or not WeeklyConfig.IsCurrent(e.Id, os.time()) then
		return EconomyService.Reply(player, "Weekly", false, if e then "Expired" else "BadId", v.id)
	elseif not e.Cash then
		return EconomyService.Reply(player, "Weekly", false, "RobuxOnly", e.Id)
	elseif owns(d, e) then
		return EconomyService.Reply(player, "Weekly", false, "Owned", e.Id)
	elseif d.Cash < e.Cash then
		return EconomyService.Reply(player, "Weekly", false, "NoCash", e.Id)
	end
	local price = e.Cash :: number
	DataService.Mutate(player, function(data: any)
		data.Cash -= price
		if e.Kind == "Board" then
			data.OwnedBoards[e.Id] = true
		else
			data.Cosmetics.Owned[e.Id] = true
		end
	end)
	print(("[Weekly] %s bought %s for %d Cash"):format(player.Name, e.Id, price))
	Analytics.Cash(player, "Sink", price, "Shop", "Weekly." .. e.Id, e.Kind)
	EconomyService.Reply(player, "Weekly", true, nil, e.Id, price)
end

function WeeklyShopService.Start()
	Net.BuyWeekly.On(onBuy)
	Players.PlayerRemoving:Connect(function(p)
		last[p] = nil
	end)
	local r = WeeklyShopService.Current()
	local ids = {}
	for _, e in r.items do
		table.insert(ids, e.Id)
	end
	print(("[Weekly] week %d: %s (ends in %.1f h)"):format(r.week, table.concat(ids, ", "), (r.endsAt - os.time()) / 3600))
end

return WeeklyShopService
