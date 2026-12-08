--!strict
-- TestHook (coder-core): тест-команды ТОЛЬКО в Studio (RunService:IsStudio()). В проде Start ничего не создаёт.
-- Доступ: BindableFunction ServerStorage.__SAD_TEST и _G.__SAD_TEST (тот же обработчик).
--   execute_luau (Server): game.ServerStorage.__SAD_TEST:Invoke("cash", { amount = 5000 })
-- Команды (opts.player — Player или имя; по умолчанию первый игрок). Ответ: (ok: boolean, info: any).
--   help                                  — список команд
--   cash   { amount }                     — выдать деньги (EconomyService.AddCash)
--   tp     { to }                         — телепорт без AntiCheat (белый список AllowSeconds): to = Vector3 | CFrame |
--                                           "Door" | "Entry" | "Pedestal" | "Exit" | "SafeZone" | "GuardianSpawn" (мир своей двери)
--   world  { world? }                     — все следующие двери игрока ведут в world (мимо EnabledWorlds); без world — снять
--   door   { rarity?, world? }            — бесплатно поставить дверь у базы (rarity = Common по умолчанию)
--   skip   {}                             — пропустить таймер распаковки всех лутбоксов на базе
--   state  {}                             — State/Cash/мир двери/состояние хранителя/дистанция до него
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local ServerStorage = game:GetService("ServerStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local WorldConfig = require(Shared:WaitForChild("WorldConfig"))
local DoorConfig = require(Shared:WaitForChild("DoorConfig"))
local Services = script.Parent:WaitForChild("Services")
local EconomyService = require(Services:WaitForChild("EconomyService"))
local LootboxService = require(Services:WaitForChild("LootboxService"))
local Doors = require(script.Parent:WaitForChild("Doors"))
local AntiCheat = require(script.Parent:WaitForChild("Run"):WaitForChild("AntiCheat"))

local TestHook = {}

local NAME = "__SAD_TEST"
local ALLOW_SECONDS = 1 -- белый список AntiCheat после тест-телепорта
local TP_UP = 3 -- studs над точкой

type Opts = { [string]: any }

local function playerOf(opts: Opts): Player?
	local p = opts.player
	if typeof(p) == "Instance" and p:IsA("Player") then
		return p
	elseif type(p) == "string" then
		return Players:FindFirstChild(p) :: Player?
	end
	return Players:GetPlayers()[1]
end

local function pointOf(player: Player, to: any): CFrame?
	if typeof(to) == "CFrame" then
		return to
	elseif typeof(to) == "Vector3" then
		return CFrame.new(to)
	elseif type(to) ~= "string" then
		return nil
	end
	local door = Doors.OfOwner(player)
	if not door then
		return nil
	elseif to == "Door" then
		return door.ReturnCFrame
	end
	local part = (door.Parts :: any)[to]
	return if typeof(part) == "Instance" and part:IsA("BasePart") then part.CFrame + Vector3.new(0, TP_UP, 0) else nil
end

local commands: { [string]: (Player, Opts) -> (boolean, any) } = {}

commands.cash = function(player, opts)
	local n = tonumber(opts.amount) or 1000
	return EconomyService.AddCash(player, n), EconomyService.GetCash(player)
end

commands.tp = function(player, opts)
	local cf = pointOf(player, opts.to)
	local char = player.Character
	if not cf or not char then
		return false, "bad target or no character (named targets need your door)"
	end
	AntiCheat.Allow(player, ALLOW_SECONDS)
	char:PivotTo(cf)
	return true, cf.Position
end

commands.world = function(player, opts)
	local w = opts.world
	if w ~= nil and not WorldConfig.ById[w] then
		return false, "unknown world " .. tostring(w)
	end
	Doors.ForceWorld(player, w)
	return true, w or "random (EnabledWorlds)"
end

commands.door = function(player, opts)
	local rarity = opts.rarity or "Common"
	if not DoorConfig.ById[rarity] then
		return false, "unknown rarity " .. tostring(rarity)
	end
	local w = opts.world
	if w ~= nil then
		if not WorldConfig.ById[w] then
			return false, "unknown world " .. tostring(w)
		end
		Doors.ForceWorld(player, w)
	end
	local door = Doors.Place(player, rarity)
	if w ~= nil then
		Doors.ForceWorld(player, nil)
	end
	return door ~= nil, if door then door.World else "can't place (no base / already has a door)"
end

commands.skip = function(player, _opts)
	local n = 0
	while LootboxService.Skip(player, 0) and n < 50 do
		n += 1
	end
	return n > 0, n
end

commands.state = function(player, _opts)
	local door = Doors.OfOwner(player)
	local info: { [string]: any } = {
		State = player:GetAttribute("State"),
		Cash = EconomyService.GetCash(player),
		World = door and door.World,
	}
	local g = door and door.Copy:FindFirstChild("Guardian")
	local char = player.Character
	local root = char and char:FindFirstChild("HumanoidRootPart")
	if g and g:IsA("Model") then
		info.Guardian = g:GetAttribute("State")
		if root and root:IsA("BasePart") then
			info.GuardianDist = math.floor((g:GetPivot().Position - root.Position).Magnitude * 10) / 10
		end
	end
	return true, info
end

commands.help = function(_player, _opts)
	local list = {}
	for k in commands do
		table.insert(list, k)
	end
	table.sort(list)
	return true, table.concat(list, ", ")
end

local function handle(cmd: any, opts: any): (boolean, any)
	local fn = if type(cmd) == "string" then commands[cmd] else nil
	if not fn then
		return false, "unknown command, try help"
	end
	local o: Opts = if type(opts) == "table" then opts else {}
	local player = playerOf(o)
	if not player then
		return false, "no player"
	end
	local ok, a, b = pcall(fn, player, o)
	if not ok then
		warn("[TestHook]", cmd, a)
		return false, a
	end
	return a, b
end

function TestHook.Start()
	if not RunService:IsStudio() then
		return -- прод: ничего не создаём
	end
	local old = ServerStorage:FindFirstChild(NAME)
	if old then
		old:Destroy()
	end
	local bf = Instance.new("BindableFunction")
	bf.Name = NAME
	bf.OnInvoke = handle
	bf.Parent = ServerStorage
	_G[NAME] = handle
	print("[TestHook] Studio test hook ready: ServerStorage." .. NAME .. ':Invoke("help")')
end

return TestHook
