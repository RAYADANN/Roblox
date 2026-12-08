--!strict
-- SpeedService (coder-systems): скорость по системе Steal An Egg (GDD §15). ЕДИНСТВЕННЫЙ, кто ставит Humanoid.WalkSpeed:
--   лобби (State nil/"Lobby") — у всех SpeedConfig.LobbySpeed [Утверждено]; вор с чужим предметом × ThiefSpeedMult;
--   в мире (State "InWorld"/"Carrying"/"Spectating", ставит coder-core) — SpeedConfig.WalkSpeedFromStat(стат Speed).
-- Стат Speed (Data.Speed, f64) растёт: на беговой дорожке (тег Treadmill; в базе — только у владельца) со скоростью
--   DataService.SpeedRate (уровень дорожки × трейл × x2 pass); паки Speed Shop (MonetizationService → AddSpeed);
--   награда за группу (SpeedConfig.GroupId). Уровни дорожки и трейлы — за Cash (UpgradeTreadmill / BuyTrail / EquipTrail).
-- API для coder-core: GetSpeedStat(player), GetWorldSpeed(player) (= WalkSpeed в мирах), Refresh(player).
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local CollectionService = game:GetService("CollectionService")

local Net = require(script.Parent.Parent:WaitForChild("net"):WaitForChild("NetServer"))
local Shared = ReplicatedStorage:WaitForChild("Shared")
local SpeedConfig = require(Shared:WaitForChild("SpeedConfig"))
local BaseConfig = require(Shared:WaitForChild("BaseConfig"))
local EconomyConfig = require(Shared:WaitForChild("EconomyConfig"))
local DataService = require(script.Parent:WaitForChild("DataService"))
local EconomyService = require(script.Parent:WaitForChild("EconomyService"))
local BaseService = require(script.Parent:WaitForChild("BaseService"))
local Notifier = require(script.Parent:WaitForChild("Notifier"))
local RateLimit = require(script.Parent.Parent:WaitForChild("Util"):WaitForChild("RateLimit"))

local SpeedService = {}

local WORLD_STATES = { InWorld = true, Carrying = true, Spectating = true }
local gained: { [Player]: number } = {} -- накоплено с последнего SpeedTrain

function SpeedService.GetSpeedStat(player: Player): number
	local d = DataService.Get(player)
	return if d then d.Speed else SpeedConfig.StartStat
end

-- WalkSpeed игрока в мирах (единая формула SpeedConfig.WalkSpeedFromStat).
function SpeedService.GetWorldSpeed(player: Player): number
	return SpeedConfig.WalkSpeedFromStat(SpeedService.GetSpeedStat(player))
end

function SpeedService.Refresh(player: Player)
	local char = player.Character
	local hum = char and char:FindFirstChildOfClass("Humanoid")
	if not hum then
		return
	end
	local state = player:GetAttribute("State")
	local speed: number
	if type(state) == "string" and WORLD_STATES[state] then
		speed = SpeedService.GetWorldSpeed(player)
	else
		speed = SpeedConfig.LobbySpeed
		if player:GetAttribute("HeldStolen") == true then
			speed *= BaseConfig.Steal.ThiefSpeedMult
		end
	end
	hum.WalkSpeed = speed
end

-- Добавить стат Speed (Speed Shop, группа). Синк и SpeedTrain-отклик.
function SpeedService.AddSpeed(player: Player, amount: number): boolean
	if amount ~= amount or amount <= 0 then
		return false
	end
	local ok = DataService.Mutate(player, function(d)
		d.Speed = math.min(d.Speed + amount, SpeedConfig.MaxStat)
	end)
	if ok then
		Net.SpeedTrain.Fire(player, { speed = SpeedService.GetSpeedStat(player), gain = amount })
		SpeedService.Refresh(player)
	end
	return ok
end

-- ── дорожки ──

-- Дорожка внутри чужой базы не работает (каждому — своя у базы, как в Steal An Egg).
local function usable(t: BasePart, player: Player, rebirths: number): boolean
	if rebirths < (tonumber(t:GetAttribute("MinRebirths")) or 0) then
		return false
	end
	for base = 1, BaseConfig.Count do
		local model = BaseService.BaseModel(base)
		if model and t:IsDescendantOf(model) then
			return BaseService.GetOwner(base) == player
		end
	end
	return true
end

local function onTreadmill(pos: Vector3, player: Player, rebirths: number): boolean
	for _, t in CollectionService:GetTagged(SpeedConfig.TreadmillTag) do
		if t:IsA("BasePart") then
			local p = t.CFrame:PointToObjectSpace(pos)
			local half = t.Size / 2
			if math.abs(p.X) <= half.X and math.abs(p.Z) <= half.Z and p.Y >= half.Y - 0.5 and p.Y <= half.Y + SpeedConfig.StandHeight then
				if usable(t, player, rebirths) then
					return true
				end
			end
		end
	end
	return false
end

local function train(dt: number)
	for _, player in Players:GetPlayers() do
		local d = DataService.Get(player)
		local char = player.Character
		local root = char and char:FindFirstChild("HumanoidRootPart") :: BasePart?
		local state = player:GetAttribute("State")
		if d and root and (state == nil or state == "Lobby") and d.Speed < SpeedConfig.MaxStat then
			if onTreadmill(root.Position, player, d.Rebirths) then
				local gain = DataService.SpeedRate(d) * dt
				DataService.MutateQuiet(player, function(data)
					data.Speed = math.min(data.Speed + gain, SpeedConfig.MaxStat)
				end)
				player:SetAttribute("Speed", d.Speed)
				gained[player] = (gained[player] or 0) + gain
			end
		end
	end
end

local function flushGains()
	for player, g in gained do
		local d = DataService.Get(player)
		if d and player.Parent == Players then
			Net.SpeedTrain.Fire(player, { speed = d.Speed, gain = g })
			DataService.Sync(player)
		end
	end
	table.clear(gained)
end

-- ── покупки за Cash ──

local function onUpgradeTreadmill(player: Player)
	local d = DataService.Get(player)
	if not d or not RateLimit.Allow(player, "Treadmill", EconomyConfig.RequestInterval) then
		return
	end
	local level = d.TreadmillLevel + 1
	local price = SpeedConfig.TreadmillPrice(level)
	if not price then
		Notifier.Tell(player, "Info", "Your treadmill is max level!")
		return
	end
	if EconomyService.TrySpend(player, price) then
		DataService.Mutate(player, function(data)
			data.TreadmillLevel = level
		end)
		Notifier.Tell(player, "Success", ("Treadmill level %d!"):format(level))
	end
end

local function onBuyTrail(player: Player, v: { id: string })
	local t = SpeedConfig.TrailById[v.id]
	local d = DataService.Get(player)
	if not t or not d or not RateLimit.Allow(player, "Trail", EconomyConfig.RequestInterval) then
		return
	end
	if d.Trails[t.Id] then
		Notifier.Tell(player, "Info", "You already own this trail!")
		return
	end
	if EconomyService.TrySpend(player, t.Price) then
		DataService.Mutate(player, function(data)
			data.Trails[t.Id] = true
			data.Trail = t.Id
		end)
		Notifier.Tell(player, "Success", ("%s trail equipped! x%s speed gain"):format(t.Name, tostring(t.Mult)))
	end
end

local function onEquipTrail(player: Player, v: { id: string })
	if not RateLimit.Allow(player, "Trail", EconomyConfig.RequestInterval) then
		return
	end
	DataService.Mutate(player, function(d)
		if v.id == "" or d.Trails[v.id] then
			d.Trail = v.id
		end
	end)
end

-- Награда за группу J-inx Games: при входе (тихо, если не в группе) и по кнопке ui.
local function claimGroup(player: Player, fromButton: boolean)
	local d = DataService.Get(player)
	if not d or d.GroupReward then
		return
	end
	local ok, inGroup = pcall(player.IsInGroupAsync, player, SpeedConfig.GroupId)
	if not ok or not inGroup then
		if fromButton then
			Notifier.Tell(player, "Info", "Join the J-inx Games group to get free Speed!")
		end
		return
	end
	DataService.Mutate(player, function(data)
		data.GroupReward = true
	end)
	SpeedService.AddSpeed(player, SpeedConfig.GroupReward)
	Notifier.Tell(player, "Success", ("Thanks for joining! +%s Speed"):format(Notifier.Money(SpeedConfig.GroupReward):sub(2)))
end

function SpeedService.Start()
	local function onPlayer(p: Player)
		p:GetAttributeChangedSignal("State"):Connect(function()
			SpeedService.Refresh(p)
		end)
		p:GetAttributeChangedSignal("HeldStolen"):Connect(function()
			SpeedService.Refresh(p)
		end)
		p.CharacterAdded:Connect(function(char)
			char:WaitForChild("Humanoid", 10)
			SpeedService.Refresh(p)
		end)
		if p.Character then
			SpeedService.Refresh(p)
		end
	end
	Players.PlayerAdded:Connect(onPlayer)
	for _, p in Players:GetPlayers() do
		onPlayer(p)
	end
	Players.PlayerRemoving:Connect(function(p)
		gained[p] = nil
	end)
	DataService.OnLoaded:Connect(function(p)
		claimGroup(p, false)
	end)
	Net.UpgradeTreadmill.On(onUpgradeTreadmill)
	Net.BuyTrail.On(onBuyTrail)
	Net.EquipTrail.On(onEquipTrail)
	Net.ClaimGroupReward.On(function(p)
		if RateLimit.Allow(p, "Group", 3) then
			claimGroup(p, true)
		end
	end)
	task.spawn(function()
		local acc = 0
		while true do
			local dt = task.wait(SpeedConfig.Tick)
			train(dt)
			acc += dt
			if acc >= SpeedConfig.SyncEvery then
				acc = 0
				flushGains()
			end
		end
	end)
end

return SpeedService
