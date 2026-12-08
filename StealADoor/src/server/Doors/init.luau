--!strict
-- Doors (coder-core): конвейер, покупка двери, дверь у базы и копия мира (GDD §2–§3, §4.9).
-- Жизнь двери: BuyDoor → дверь на Base<N>.DoorSpot (сразу открыта) + выбор мира из пула редкости + копия мира в
-- слот базы + стрим вокруг Entry владельцу → (Run: забег) → Doors.Remove: Closing → удаление, копия удаляется.
-- API (для Run): Get(base), OfOwner(player), Remove(base), сигналы Placed(door), Removing(door) — Removing
-- срабатывает ДО удаления копии (Run синхронно выводит всех из мира).
-- Модель у базы: workspace.Doors.Base<N> (атрибуты Base, OwnerUserId, OwnerName, Rarity, World, Closing) — для ui/vfx.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Signal = require(ReplicatedStorage:WaitForChild("Packages"):WaitForChild("Signal")) :: any
local Net = require(script.Parent:WaitForChild("net"):WaitForChild("NetServer"))
local Shared = ReplicatedStorage:WaitForChild("Shared")
local DoorConfig = require(Shared:WaitForChild("DoorConfig"))
local WorldConfig = require(Shared:WaitForChild("WorldConfig"))
local Services = script.Parent:WaitForChild("Services")
local BaseService = require(Services:WaitForChild("BaseService"))
local EconomyService = require(Services:WaitForChild("EconomyService"))
local Notifier = require(Services:WaitForChild("Notifier"))
local RateLimit = require(script.Parent:WaitForChild("Util"):WaitForChild("RateLimit"))
local Types = require(script:WaitForChild("Types"))
local Conveyor = require(script:WaitForChild("Conveyor"))
local WorldCopy = require(script:WaitForChild("WorldCopy"))
local Walkable = require(script:WaitForChild("Walkable"))

type Door = Types.Door

local Doors = {}

Doors.Placed = Signal.new() -- (door)
Doors.Removing = Signal.new() -- (door)

local byBase: { [number]: Door } = {}
local byOwner: { [Player]: Door } = {}
local rng = Random.new()
local doorFolder: Folder
local forcedWorld: { [Player]: string } = {} -- тест-хук Studio: мир для следующих дверей игрока

function Doors.Get(base: number): Door?
	return byBase[base]
end

function Doors.OfOwner(player: Player): Door?
	return byOwner[player]
end

-- Тест-хук (только Studio): все следующие двери игрока ведут в worldId (мимо EnabledWorlds); nil — снять.
function Doors.ForceWorld(player: Player, worldId: string?)
	if worldId then
		forcedWorld[player] = worldId
	else
		forcedWorld[player] = nil
	end
end

local function rootOf(player: Player): BasePart?
	local char = player.Character
	local r = char and char:FindFirstChild("HumanoidRootPart")
	return if r and r:IsA("BasePart") then r else nil
end

-- CFrame низа двери у базы и точка возврата из мира (перед дверью).
local function doorSpot(base: number, player: Player): (CFrame, CFrame)
	local model = BaseService.BaseModel(base)
	local spot = model and model:FindFirstChild("DoorSpot", true)
	local cf: CFrame
	if spot and spot:IsA("BasePart") then
		cf = spot.CFrame * CFrame.new(0, spot.Size.Y / 2, 0)
	else
		warn(("[Doors] Base%d.DoorSpot not found — placing door next to the player"):format(base))
		local root = rootOf(player)
		local at = if root then root.CFrame * CFrame.new(0, -3, -10) else CFrame.new(0, 0, 0)
		cf = CFrame.lookAt(at.Position, at.Position - at.LookVector) -- лицом к игроку
	end
	local back = cf + cf.LookVector * WorldConfig.Run.ReturnDistance + Vector3.new(0, WorldConfig.Run.TeleportUp, 0)
	return cf, CFrame.lookAt(back.Position, back.Position + cf.LookVector)
end

local function stream(player: Player, pos: Vector3)
	task.spawn(function()
		pcall(function()
			player:RequestStreamAroundAsync(pos, WorldConfig.Run.StreamTimeout)
		end)
	end)
end

-- Поставить дверь игрока у его базы (после оплаты). → Door или nil.
function Doors.Place(player: Player, rarity: string): Door?
	local base = BaseService.GetBase(player)
	local info = DoorConfig.ById[rarity]
	if not base or not info or byOwner[player] or byBase[base] then
		return nil
	end
	local world = forcedWorld[player] or DoorConfig.PickWorld(rarity, rng)
	local copy, parts = WorldCopy.Create(base, world, rarity)
	local spotCF, returnCF = doorSpot(base, player)
	local model = DoorConfig.MakeModel(rarity)
	model.Name = "Base" .. base
	model:SetAttribute("Base", base)
	model:SetAttribute("OwnerUserId", player.UserId)
	model:SetAttribute("OwnerName", player.DisplayName)
	model:SetAttribute("World", world)
	model:SetAttribute("Closing", false)
	model.ModelStreamingMode = Enum.ModelStreamingMode.Persistent -- проём нужен клиенту и из мира (выход), 8 дверей — дёшево
	model:PivotTo(spotCF)
	Walkable.Apply(model) -- проём проходим шагом (живой портал, GDD §21)
	model.Parent = doorFolder
	local door: Door = {
		Base = base,
		Owner = player,
		Rarity = rarity,
		World = world,
		RecSpeed = info.RecSpeed,
		Model = model,
		Copy = copy,
		Parts = parts,
		ReturnCFrame = returnCF,
	}
	byBase[base], byOwner[player] = door, door
	copy:AddPersistentPlayer(player) -- GDD §4.9: копия у владельца с момента покупки (целиком, без выгрузки)
	stream(player, parts.Exit.Position)
	Net.DoorPlaced.FireAll({ base = base, ownerId = player.UserId, world = world :: any, rarity = rarity :: any })
	Doors.Placed:Fire(door)
	return door
end

function Doors.Remove(base: number)
	local door = byBase[base]
	if not door then
		return
	end
	byBase[base] = nil
	if byOwner[door.Owner] == door then
		byOwner[door.Owner] = nil
	end
	Doors.Removing:Fire(door)
	Net.DoorRemoved.FireAll({ base = base })
	door.Model:SetAttribute("Closing", true) -- vfx/анимация закрытия
	local model = door.Model
	task.delay(DoorConfig.Door.CloseDelay, function()
		model:Destroy()
	end)
	door.Copy:Destroy()
end

local function onBuy(player: Player, id: number)
	if not RateLimit.Allow(player, "BuyDoor", DoorConfig.Conveyor.BuyCooldown) then
		return
	end
	local function fail(reason: string, text: string?)
		if text then
			Notifier.Error(player, text)
		end
		Net.BuyDoorResult.Fire(player, { id = id, ok = false, reason = reason })
	end
	local d = Conveyor.Find(id)
	local state = player:GetAttribute("State")
	if not d then
		return fail("Gone", "This door is gone!")
	elseif not BaseService.GetBase(player) then
		return fail("NoBase")
	elseif state ~= nil and state ~= "Lobby" then
		return fail("Busy")
	elseif byOwner[player] then
		return fail("HasDoor", "You already have a door! Finish your run first.")
	elseif not BaseService.HasFreeSlot(player) then
		return fail("BaseFull", "Your base is full! Sell or upgrade to make room.")
	end
	local pos, root = Conveyor.PositionOf(d), rootOf(player)
	if pos and (not root or (root.Position - pos).Magnitude > DoorConfig.Conveyor.BuyRange) then
		return fail("TooFar")
	end
	if not EconomyService.TrySpend(player, d.price) then
		return fail("NoCash") -- TrySpend сам пишет «Not enough cash!»
	end
	Conveyor.Remove(id)
	if not Doors.Place(player, d.rarity) then
		EconomyService.AddCash(player, d.price) -- возврат: не смогли поставить
		return fail("Error", "Couldn't place the door, cash refunded.")
	end
	Net.BuyDoorResult.Fire(player, { id = id, ok = true, reason = "" })
end

function Doors.Start()
	doorFolder = Instance.new("Folder")
	doorFolder.Name = "Doors"
	doorFolder.Parent = workspace
	local copies = workspace:FindFirstChild("WorldCopies") or Instance.new("Folder")
	copies.Name = "WorldCopies"
	copies.Parent = workspace
	Conveyor.Start()
	Net.BuyDoor.On(function(player, data)
		onBuy(player, data.id)
	end)
	Players.PlayerAdded:Connect(function(p)
		for _, door in byBase do
			Net.DoorPlaced.Fire(p, { base = door.Base, ownerId = door.Owner.UserId, world = door.World :: any, rarity = door.Rarity :: any })
		end
	end)
	Players.PlayerRemoving:Connect(function(p)
		forcedWorld[p] = nil
		local door = byOwner[p]
		if door then
			Doors.Remove(door.Base)
		end
	end)
end

return Doors
