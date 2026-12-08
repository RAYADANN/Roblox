--!strict
-- Run (coder-core): забег за дверью (GDD §4): вход/зрители, лутбокс, хранитель, сейф-зона, выход, анти-чит.
-- Состояние игрока — атрибут State (contracts.md): "Lobby" | "InWorld" | "Carrying" | "Spectating"
-- (WalkSpeed по нему ставит SpeedService). RunState — игроку, GuardianState — всем в этой копии мира.
-- Вход/выход — «живой портал» (GDD §21): без промптов, шагом сквозь проём. Клиент (client/Run/Portals) переносит
-- себя сам в тот же кадр и шлёт EnterDoor/ExitDoor; здесь — все проверки (Transit), отскок при отказе и запасной
-- серверный телепорт. GrabPrompt на Pedestal остаётся (клиент только показывает его владельцу).
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Net = require(script.Parent:WaitForChild("net"):WaitForChild("NetServer"))
local Shared = ReplicatedStorage:WaitForChild("Shared")
local WorldConfig = require(Shared:WaitForChild("WorldConfig"))
local DoorConfig = require(Shared:WaitForChild("DoorConfig"))
local Services = script.Parent:WaitForChild("Services")
local BaseService = require(Services:WaitForChild("BaseService"))
local DataService = require(Services:WaitForChild("DataService"))
local LootboxService = require(Services:WaitForChild("LootboxService"))
local RagdollService = require(Services:WaitForChild("RagdollService"))
local StealService = require(Services:WaitForChild("StealService"))
local Notifier = require(Services:WaitForChild("Notifier"))
local RateLimit = require(script.Parent:WaitForChild("Util"):WaitForChild("RateLimit"))
local Doors = require(script.Parent:WaitForChild("Doors"))
local Types = require(script.Parent:WaitForChild("Doors"):WaitForChild("Types"))
local Loot = require(script:WaitForChild("Loot"))
local Guardian = require(script:WaitForChild("Guardian"))
local AntiCheat = require(script:WaitForChild("AntiCheat"))
local Transit = require(script:WaitForChild("Transit"))

type Door = Types.Door
type Rec = {
	Door: Door,
	Loot: Loot.Loot,
	Guardian: Guardian.Guardian,
	Carrier: Player?,
	Safe: boolean,
	Inside: { [Player]: boolean },
	Last: { [Player]: Vector3 }, -- позиция в мире на прошлом тике (проверка выхода сквозь Exit)
	Past: { [Player]: number }, -- с какого времени игрок за плоскостью Exit (клиент не перенёс себя)
}

local R, G = WorldConfig.Run, WorldConfig.Guardian

local Run = {}

local runs: { [number]: Rec } = {}
local where: { [Player]: number } = {} -- игрок → база, в чьей копии мира он сейчас
local busy: { [Player]: boolean } = {} -- идёт проверка перехода (ждём репликацию)
local ticks = 0

local function now(): number
	return workspace:GetServerTimeNow()
end

local function rootOf(player: Player): (BasePart?, Humanoid?)
	local char = player.Character
	local r = char and char:FindFirstChild("HumanoidRootPart")
	local h = char and char:FindFirstChildOfClass("Humanoid")
	if r and r:IsA("BasePart") and h and h.Health > 0 then
		return r, h
	end
	return nil, nil
end

-- Точка внутри Part-объёма (+pad).
local function inside(part: BasePart, pos: Vector3, pad: number): boolean
	local p = part.CFrame:PointToObjectSpace(pos)
	local h = part.Size / 2 + Vector3.new(pad, pad, pad)
	return math.abs(p.X) <= h.X and math.abs(p.Y) <= h.Y and math.abs(p.Z) <= h.Z
end

local function teleport(player: Player, cf: CFrame)
	local char = player.Character
	if char and player.Parent == Players then
		char:PivotTo(cf)
		AntiCheat.Reset(player)
	end
end

local function sendState(player: Player, rec: Rec?, state: string, firstVisit: boolean?)
	if player.Parent ~= Players then
		return
	end
	local door = rec and rec.Door
	Net.RunState.Fire(player, {
		state = state :: any,
		base = if door then door.Base else 0,
		world = if door then door.World :: any else nil,
		firstVisit = firstVisit == true,
		recSpeed = if door then door.RecSpeed else 0,
	})
end

local function broadcastGuardian(rec: Rec, state: string)
	local list = {}
	for p in rec.Inside do
		table.insert(list, p)
	end
	if #list > 0 then
		Net.GuardianState.FireList(list, { base = rec.Door.Base, state = state :: any, at = now() })
	end
end

-- ── лутбокс ──

local function returnLoot(rec: Rec)
	local carrier = rec.Carrier
	rec.Carrier, rec.Safe = nil, false
	rec.Loot:Return()
	if rec.Guardian.State == "Chase" or rec.Guardian.State == "Wake" then
		rec.Guardian:Stop()
	end
	if carrier and where[carrier] == rec.Door.Base then
		carrier:SetAttribute("State", "InWorld")
	end
end

-- Поимка: лутбокс возвращается сразу; отброс, рэгдолл и пакет Caught (звук/VFX/UI у клиента) — на маркере Impact
-- клипа Hit (Guardian.Hit), чтобы удар лапы и полёт игрока совпали.
local function caught(rec: Rec, player: Player, root: BasePart)
	rec.Carrier, rec.Safe = nil, false
	rec.Loot:Return()
	player:SetAttribute("State", "InWorld")
	local base = rec.Door.Base
	rec.Guardian:Hit(function()
		if where[player] ~= base or not root.Parent then
			return -- вышел из мира / перерождается за время замаха
		end
		local dir = root.Position - rec.Guardian.Root.Position
		local flat = Vector3.new(dir.X, 0, dir.Z)
		flat = if flat.Magnitude > 0.1 then flat.Unit else root.CFrame.LookVector
		RagdollService.Ragdoll(player, G.HitRagdoll, flat * G.HitImpulse + Vector3.new(0, G.HitUp, 0))
		AntiCheat.Reset(player)
		sendState(player, rec, "Caught")
	end)
end

-- ── вход / выход ──

local function leave(player: Player, rec: Rec?, state: "Lobby" | "Done", move: boolean)
	local base = where[player]
	where[player] = nil
	if rec then
		rec.Inside[player] = nil
		rec.Last[player] = nil
		rec.Past[player] = nil
		if rec.Carrier == player then
			returnLoot(rec)
		end
		if rec.Door.Owner == player then
			BaseService.SetOwnerInWorld(player, false)
		end
	end
	if player.Parent ~= Players then
		return
	end
	player:SetAttribute("State", "Lobby")
	if move and rec then
		teleport(player, rec.Door.ReturnCFrame)
	end
	sendState(player, rec, state)
	if base and not rec then
		warn("[Run] leave without run record", player.Name, base)
	end
end

-- Можно ли войти (без побочных эффектов, кроме подсказки «положи предмет»).
local function canEnter(player: Player, rec: Rec, root: BasePart): boolean
	local state = player:GetAttribute("State")
	if where[player] or busy[player] or (state ~= nil and state ~= "Lobby") then
		return false
	elseif rec.Door.Model:GetAttribute("Closing") == true or RagdollService.IsRagdolled(player) then
		return false
	elseif StealService.IsCarrying(player) then
		Notifier.Error(player, "Drop what you're carrying first!")
		return false
	end
	-- у двери (ещё не реплицировался перенос) или уже у Exit (клиент перенёс себя сам)
	local atDoor = (root.Position - rec.Door.Model:GetPivot().Position).Magnitude <= DoorConfig.Door.EnterRange
	return atDoor or Transit.NearExit(rec.Door, root.Position, R.TransitAccept)
end

-- Отказ после клиентского переноса: персонаж уже в мире — вернуть к двери.
local function bounce(player: Player, rec: Rec, root: BasePart)
	if not where[player] and Transit.NearExit(rec.Door, root.Position, R.ExitAccept) then
		teleport(player, rec.Door.ReturnCFrame)
	end
end

local function enter(player: Player, base: number)
	local rec = runs[base]
	local root = rootOf(player)
	if not rec or not root then
		return
	elseif not canEnter(player, rec, root) then
		return bounce(player, rec, root)
	end
	busy[player] = true
	local door = rec.Door
	local moved = Transit.Await(root, function(pos)
		return Transit.NearExit(door, pos, R.TransitAccept)
	end)
	if not moved then -- клиент не перенёс себя (нет копии/старый клиент) — стрим и серверный телепорт
		pcall(function()
			player:RequestStreamAroundAsync(door.Parts.Exit.Position, R.StreamTimeout)
		end)
	end
	busy[player] = nil
	-- за время ожидания всё могло поменяться
	root = rootOf(player)
	if runs[base] ~= rec or where[player] or not root or StealService.IsCarrying(player) then
		if root and runs[base] == rec then
			bounce(player, rec, root)
		end
		return
	end
	local owner = door.Owner == player
	where[player] = base
	rec.Inside[player] = true
	if moved then
		AntiCheat.Reset(player)
	else
		teleport(player, Transit.ArriveWorld(door))
	end
	player:SetAttribute("State", if owner then "InWorld" else "Spectating")
	if owner then
		BaseService.SetOwnerInWorld(player, true)
	end
	-- кат-сцена первого входа отменена (GDD §21), флаг WorldConfig.FirstEntryCutscene возвращает её
	local first = WorldConfig.FirstEntryCutscene and not DataService.CutsceneSeen(player, door.World)
	if first then
		DataService.MarkCutsceneSeen(player, door.World) -- нет события «досмотрел»: отмечаем при показе
	end
	sendState(player, rec, if owner then "InWorld" else "Spectating", first)
	Net.GuardianState.Fire(player, { base = base, state = rec.Guardian.State :: any, at = now() })
end

-- move = false: персонаж уже у двери в лобби (перенёс себя сам).
local function complete(rec: Rec, owner: Player, move: boolean)
	local door = rec.Door
	rec.Carrier = nil
	rec.Loot.Model:Destroy() -- лутбокс «переезжает» на базу (LootboxService рисует свой)
	local placed = LootboxService.GiveLootbox(owner, door.World, door.Rarity)
	if not placed then
		Notifier.Tell(owner, "Info", "Your base is full! The lootbox will appear when a slot frees up.")
	end
	leave(owner, rec, "Done", move)
	for p in rec.Inside do
		leave(p, rec, "Lobby", true)
	end
	Doors.Remove(door.Base) -- → onRemoving: копия и хранитель удаляются
end

-- Выход сквозь Exit (ExitDoor или тик увидел персонажа у двери). С лутбоксом — только через проём Exit
-- (сейчас или на прошлом тике), без лутбокса — в любой момент (дверь остаётся).
local function exitTo(player: Player, rec: Rec, root: BasePart, canWait: boolean)
	local door = rec.Door
	local atDoor = Transit.NearDoor(door, root.Position)
	local viaExit = atDoor or Transit.NearExit(door, root.Position, R.ExitAccept)
	viaExit = viaExit and (atDoor == false or Transit.NearExit(door, rec.Last[player], R.ExitAccept))
	if rec.Carrier == player and not viaExit then
		if atDoor then
			teleport(player, Transit.ArriveWorld(door)) -- в лобби без прохода сквозь Exit — назад в мир
		end
		return Notifier.Error(player, "Reach the exit portal!")
	end
	if viaExit and not atDoor and canWait then -- клиент перенёс себя — ждём репликацию, без серверного рывка
		busy[player] = true
		atDoor = Transit.Await(root, function(pos)
			return Transit.NearDoor(door, pos)
		end)
		busy[player] = nil
		if where[player] ~= door.Base or runs[door.Base] ~= rec then
			return
		end
	end
	if rec.Carrier == player then
		complete(rec, player, not atDoor)
	else
		leave(player, rec, "Lobby", not atDoor)
	end
end

local function exitRequest(player: Player)
	local base = where[player]
	local rec = base and runs[base]
	local root = rootOf(player)
	if not rec or not root or busy[player] or not RateLimit.Allow(player, "RunExit", R.ActionCooldown) then
		return
	end
	exitTo(player, rec, root, true)
end

local function grab(player: Player)
	local base = where[player]
	local rec = base and runs[base]
	local root = rootOf(player)
	if not rec or not root or rec.Door.Owner ~= player or rec.Carrier or rec.Loot.Held then
		return
	elseif player:GetAttribute("State") ~= "InWorld" or RagdollService.IsRagdolled(player) then
		return
	elseif not RateLimit.Allow(player, "RunGrab", R.ActionCooldown) then
		return
	elseif (root.Position - rec.Door.Parts.Pedestal.Position).Magnitude > R.GrabRange then
		return
	end
	rec.Carrier, rec.Safe = player, false
	rec.Loot:Attach(root)
	player:SetAttribute("State", "Carrying")
	rec.Guardian:Wake(root)
	sendState(player, rec, "Carrying")
end

-- ── тик ──

local function tickCarrier(rec: Rec)
	local player = rec.Carrier :: Player
	local root = rootOf(player)
	if not root then
		return returnLoot(rec)
	elseif Transit.NearDoor(rec.Door, root.Position) then
		return -- уже шагнул сквозь Exit в лобби — выход засчитает tickPlayers / ExitDoor
	end
	local parts = rec.Door.Parts
	local safe = inside(parts.SafeZone, root.Position, 0)
	if safe and not rec.Safe then
		rec.Safe = true
		rec.Guardian:Stop()
		sendState(player, rec, "Safe")
	elseif not safe and rec.Safe then
		rec.Safe = false -- вышел из сейф-зоны с лутбоксом — погоня снова
		rec.Guardian:Wake(root)
		sendState(player, rec, "Carrying")
	elseif not safe and rec.Guardian:CanCatch(root.Position) then
		caught(rec, player, root)
	end
end

local function tickPlayers(rec: Rec)
	for p in rec.Inside do
		local root, hum = rootOf(p)
		if root and hum and not busy[p] then
			if Transit.NearDoor(rec.Door, root.Position) and Transit.NearExit(rec.Door, rec.Last[p], R.ExitAccept) then
				exitTo(p, rec, root, false) -- клиент прошёл сквозь Exit, ExitDoor ещё в пути
			elseif Transit.PastExit(rec.Door, root.Position) and now() - (rec.Past[p] or now()) >= R.TransitWait * 2 then
				exitTo(p, rec, root, false) -- клиент за Exit, но не перенёс себя — выводим сервером
			else
				if Transit.PastExit(rec.Door, root.Position) then
					rec.Past[p] = rec.Past[p] or now()
				else
					rec.Past[p] = nil
				end
				local back = AntiCheat.Check(p, root, hum)
				if back then
					if rec.Carrier == p then
						returnLoot(rec)
						Notifier.Error(p, "Too fast! The lootbox went back.")
					end
					teleport(p, CFrame.new(back + Vector3.new(0, 1, 0)) * root.CFrame.Rotation)
				else
					rec.Last[p] = root.Position
				end
			end
		end
	end
end

local function inWorld(p: Player): boolean
	return where[p] ~= nil
end

local function stepRuns()
	ticks += 1
	local stream = ticks % 5 == 0
	for _, rec in runs do
		if stream then
			Transit.Persist(rec.Door, inWorld)
		end
		if rec.Carrier then
			tickCarrier(rec)
		end
		if runs[rec.Door.Base] == rec then
			rec.Guardian:Update()
			tickPlayers(rec)
		end
	end
end

-- ── жизненный цикл двери ──

local function onPlaced(door: Door)
	local rec: Rec
	rec = {
		Door = door,
		Loot = Loot.new(door),
		Guardian = Guardian.new(door, function(state)
			if rec then
				broadcastGuardian(rec, state)
			end
		end),
		Carrier = nil,
		Safe = false,
		Inside = {},
		Last = {},
		Past = {},
	}
	runs[door.Base] = rec
	rec.Loot.Prompt.Triggered:Connect(grab)
end

local function onRemoving(door: Door)
	local rec = runs[door.Base]
	if not rec then
		return
	end
	for p in rec.Inside do
		leave(p, rec, "Lobby", true)
	end
	runs[door.Base] = nil
	rec.Guardian:Destroy()
	rec.Loot:Destroy()
end

local function onCharacterGone(player: Player)
	local base = where[player]
	if base then
		leave(player, runs[base], "Lobby", false) -- новый персонаж появится в лобби
	end
end

function Run.Start()
	Guardian.Setup()
	Doors.Placed:Connect(onPlaced)
	Doors.Removing:Connect(onRemoving)
	Net.EnterDoor.On(function(player, data)
		if RateLimit.Allow(player, "RunEnter", R.ActionCooldown) then
			enter(player, data.base)
		end
	end)
	Net.ExitDoor.On(exitRequest)
	Net.GrabLootbox.On(grab)
	local function onPlayer(p: Player)
		p:SetAttribute("State", "Lobby")
		p.CharacterRemoving:Connect(function()
			onCharacterGone(p)
		end)
	end
	Players.PlayerAdded:Connect(onPlayer)
	for _, p in Players:GetPlayers() do
		onPlayer(p)
	end
	Players.PlayerRemoving:Connect(function(p)
		onCharacterGone(p)
		busy[p] = nil
	end)
	task.spawn(function()
		while true do
			task.wait(R.Tick)
			local ok, err = pcall(stepRuns :: any)
			if not ok then
				warn("[Run] tick error:", err)
			end
		end
	end)
end

return Run
