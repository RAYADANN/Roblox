--!strict
-- EconomyService (coder-systems): деньги. Пассивный доход раз в IncomeTick с питомцев на базе (× множитель
-- перерождений, GDD §7–§8), офлайн-доход при входе, API трат для всех сервисов и coder-core (двери).
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Net = require(script.Parent.Parent:WaitForChild("net"):WaitForChild("NetServer"))
local EconomyConfig = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("EconomyConfig"))
local DataService = require(script.Parent:WaitForChild("DataService"))
local Notifier = require(script.Parent:WaitForChild("Notifier"))

local EconomyService = {}

-- Начислить деньги (уже посчитанные, без множителя). n < 0 не принимается — для трат TrySpend.
function EconomyService.AddCash(player: Player, n: number): boolean
	if n ~= n or n <= 0 then
		return false
	end
	return DataService.Mutate(player, function(d)
		d.Cash = math.min(d.Cash + n, EconomyConfig.MaxCash)
		d.Stats.CashEarned += n
	end)
end

function EconomyService.GetCash(player: Player): number
	local d = DataService.Get(player)
	return if d then d.Cash else 0
end

-- Атомарная трата: хватает → списать и true; иначе false и Notify «Not enough cash». API для coder-core (BuyDoor).
function EconomyService.TrySpend(player: Player, amount: number, quiet: boolean?): boolean
	amount = math.floor(amount)
	local d = DataService.Get(player)
	if not d or amount < 0 or amount ~= amount then
		return false
	end
	if d.Cash < amount then
		if not quiet then
			Notifier.Error(player, "Not enough cash!")
		end
		return false
	end
	return DataService.Mutate(player, function(data)
		data.Cash -= amount
	end)
end

local function tick(dt: number)
	local now = os.time()
	for _, player in Players:GetPlayers() do
		local d = DataService.Get(player)
		if d then
			local income = DataService.Income(d)
			if income > 0 then
				EconomyService.AddCash(player, income * dt)
			end
			d.LastOnline = now
		end
	end
end

-- Офлайн-доход: доля обычного дохода за время отсутствия (до OfflineCapHours).
local function offline(player: Player, d: DataService.Data)
	local last = d.LastOnline
	d.LastOnline = os.time()
	if last <= 0 then
		return
	end
	local seconds = math.min(os.time() - last, EconomyConfig.OfflineCapHours * 3600)
	if seconds < EconomyConfig.OfflineMinSeconds then
		return
	end
	local cash = math.floor(DataService.Income(d) * seconds * EconomyConfig.OfflineRate)
	if cash > 0 and EconomyService.AddCash(player, cash) then
		Net.OfflineEarnings.Fire(player, { cash = cash, seconds = seconds })
	end
end

function EconomyService.Start()
	DataService.OnLoaded:Connect(offline)
	task.spawn(function()
		local prev = os.clock()
		while true do
			task.wait(EconomyConfig.IncomeTick)
			local now = os.clock()
			tick(now - prev)
			prev = now
		end
	end)
end

return EconomyService
