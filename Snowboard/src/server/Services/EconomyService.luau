--!strict
-- EconomyService (coder-systems): магазин за Cash — покупка/экипировка доски, покупка участка (подъёмника),
-- ежедневная награда. Все проверки здесь, клиент шлёт только намерение (Zap), ответ — ShopReply + PlayerDataSync.
-- Доска на персонаже появляется при старте заезда (RunManager → BoardService) по EquippedBoard; атрибут Player.Board
-- обновляется сразу (DataService), витрина/UI читают его.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Shared = ReplicatedStorage:WaitForChild("Shared")
local Net = require(script.Parent.Parent:WaitForChild("net"):WaitForChild("NetServer"))
local BoardConfig = require(Shared:WaitForChild("BoardConfig"))
local EconomyConfig = require(Shared:WaitForChild("EconomyConfig"))
local RunConfig = require(Shared:WaitForChild("RunConfig"))
local DataService = require(script.Parent:WaitForChild("DataService"))
local Analytics = require(script.Parent:WaitForChild("AnalyticsService")) -- analytics 14.11

local EconomyService = {}

export type Action = "BuyBoard" | "EquipBoard" | "UnlockZone" | "ClaimDaily" | "Robux" | "Run" | "BuyItem" | "EquipItem" | "Customize" | "Revive" | "Play" | "Weekly" | "UnlockStart" | "Group" -- group-reward: Group; v5: Weekly; play_unlocks: UnlockStart
export type Err = "NotLoaded" | "NoCash" | "Owned" | "NotOwned" | "Locked" | "BadId" | "NotReady" | "RobuxOnly" | "Busy" | "NoTrack"
	| "LevelLow" | "NotForSale" | "Expired" | "Limit" | "NotInGroup" | "NotConfigured" -- group-reward

local busy: { [Player]: number } = {}
local COOLDOWN = 0.25 -- с между действиями магазина (двойной клик)

function EconomyService.Reply(player: Player, action: Action, ok: boolean, err: Err?, id: string?, amount: number?)
	if err == "NoCash" then -- analytics: где не хватает денег (действие + что хотел)
		Analytics.NoCash(player, action, id)
	elseif action == "Group" then -- analytics: FREE board (Claimed / NotInGroup / NotConfigured / Owned / Busy …)
		Analytics.FreeBoard(player, if ok then "Claimed" else tostring(err))
	end
	Net.ShopReply.Fire(player, {
		action = action,
		ok = ok,
		error = err,
		id = id,
		amount = if amount then math.clamp(math.floor(amount), 0, 4294967295) else nil,
	})
end

function EconomyService.Gate(player: Player): boolean
	local now = os.clock()
	if busy[player] and now - busy[player] < COOLDOWN then
		return false
	end
	busy[player] = now
	return true
end

local function buyBoard(player: Player, v: { id: string })
	if not EconomyService.Gate(player) then
		return
	end
	local d = DataService.Get(player)
	local b = BoardConfig.ById[v.id]
	if not d then
		return EconomyService.Reply(player, "BuyBoard", false, "NotLoaded", v.id)
	elseif not b then
		return EconomyService.Reply(player, "BuyBoard", false, "BadId", v.id)
	elseif DataService.OwnsBoard(d, b.Id) then
		return EconomyService.Reply(player, "BuyBoard", false, "Owned", b.Id)
	elseif b.RobuxOnly then
		return EconomyService.Reply(player, "BuyBoard", false, "RobuxOnly", b.Id)
	elseif d.Level < (b.Level or 1) then -- v4: фантазийные доски открываются уровнем
		return EconomyService.Reply(player, "BuyBoard", false, "LevelLow", b.Id, b.Level)
	elseif d.Cash < b.Price then
		return EconomyService.Reply(player, "BuyBoard", false, "NoCash", b.Id, b.Price - d.Cash)
	end
	DataService.Mutate(player, function(data)
		data.Cash -= b.Price
		data.OwnedBoards[b.Id] = true
		data.EquippedBoard = b.Id -- купил — сразу надел (как в топ-играх: мгновенная радость)
	end)
	print(("[Economy] %s bought %s for %d"):format(player.Name, b.Id, b.Price))
	Analytics.Cash(player, "Sink", b.Price, "Shop", "Board." .. b.Id, b.Rarity)
	EconomyService.Reply(player, "BuyBoard", true, nil, b.Id, b.Price)
end

local function equipBoard(player: Player, v: { id: string })
	if not EconomyService.Gate(player) then
		return
	end
	local d = DataService.Get(player)
	if not d then
		return EconomyService.Reply(player, "EquipBoard", false, "NotLoaded", v.id)
	elseif not DataService.OwnsBoard(d, v.id) then
		return EconomyService.Reply(player, "EquipBoard", false, "NotOwned", v.id)
	end
	DataService.Mutate(player, function(data)
		data.EquippedBoard = if v.id == BoardConfig.Default then "" else v.id
	end)
	EconomyService.Reply(player, "EquipBoard", true, nil, v.id)
end

-- play_unlocks (Daniil 18:19): открыть старт карты за Cash. Строго следующий по EconomyConfig.StartUnlocks[zone];
-- первый старт карты = покупка карты (UnlockedZones). Проверки: профиль, старт есть, не открыт, по порядку, уровень,
-- баланс → Mutate (списание + Starts) → ShopReply{UnlockStart, id = "zone:line", amount = цена}.
local function buyStart(player: Player, zone: number, line: string, action: Action)
	local d = DataService.Get(player)
	local id = ("%d:%s"):format(zone, line)
	local list = EconomyConfig.StartUnlocks[zone]
	local index = EconomyConfig.StartIndex(zone, line)
	if not d then
		return EconomyService.Reply(player, action, false, "NotLoaded", id)
	elseif not list or not index or zone > RunConfig.ZoneCount then
		return EconomyService.Reply(player, action, false, "BadId", id)
	end
	local opened = DataService.StartsOpen(d, zone)
	local s = list[index]
	if index <= opened then
		return EconomyService.Reply(player, action, false, "Owned", id)
	elseif index ~= opened + 1 then
		return EconomyService.Reply(player, action, false, "Locked", id) -- строго по порядку
	elseif index == 1 and not EconomyConfig.ZoneOpen(zone - 1, d.UnlockedZones) then
		return EconomyService.Reply(player, action, false, "Locked", id) -- карты тоже по порядку
	elseif d.Level < (s.Level or 1) then
		return EconomyService.Reply(player, action, false, "LevelLow", id, s.Level)
	elseif d.Cash < s.Price then
		return EconomyService.Reply(player, action, false, "NoCash", id, s.Price - d.Cash)
	end
	DataService.Mutate(player, function(data)
		data.Cash -= s.Price
		if type(data.Starts) ~= "table" then
			data.Starts = {}
		end
		data.Starts[tostring(zone)] = index
		if index == 1 then
			data.UnlockedZones = math.max(data.UnlockedZones, zone)
		end
	end)
	print(("[Economy] %s unlocked start %s (#%d) for %d"):format(player.Name, id, index, s.Price))
	Analytics.StartUnlocked(player, zone, line, index, s.Price) -- economy Sink + progression Map<N> + онбординг
	EconomyService.Reply(player, action, true, nil, id, s.Price)
end

local function unlockStart(player: Player, v: { zone: number, line: string })
	if not EconomyService.Gate(player) then
		return
	end
	buyStart(player, v.zone, v.line, "UnlockStart")
end

local function unlockZone(player: Player, v: { zone: number })
	if not EconomyService.Gate(player) then
		return
	end
	local first = EconomyConfig.StartUnlocks[v.zone] and EconomyConfig.StartUnlocks[v.zone][1]
	if first then -- play_unlocks: карта со стартами покупается первым стартом (та же цена и проверки)
		return buyStart(player, v.zone, first.Line, "UnlockStart")
	end
	local d = DataService.Get(player)
	local z = EconomyConfig.Zones[v.zone]
	local id = tostring(v.zone)
	if not d then
		return EconomyService.Reply(player, "UnlockZone", false, "NotLoaded", id)
	elseif not z or v.zone > RunConfig.ZoneCount then
		return EconomyService.Reply(player, "UnlockZone", false, "BadId", id)
	elseif v.zone <= d.UnlockedZones then
		return EconomyService.Reply(player, "UnlockZone", false, "Owned", id)
	elseif v.zone ~= d.UnlockedZones + 1 then
		return EconomyService.Reply(player, "UnlockZone", false, "Locked", id) -- строго по порядку
	elseif d.Cash < z.Price then
		return EconomyService.Reply(player, "UnlockZone", false, "NoCash", id, z.Price - d.Cash)
	end
	DataService.Mutate(player, function(data)
		data.Cash -= z.Price
		data.UnlockedZones = v.zone
	end)
	print(("[Economy] %s unlocked zone %d for %d"):format(player.Name, v.zone, z.Price))
	Analytics.StartUnlocked(player, v.zone, "Zone", 1, z.Price)
	EconomyService.Reply(player, "UnlockZone", true, nil, id, z.Price)
end

-- Ежедневная награда: серия 1..7 (после 7 → снова 1); перерыв > BreakHours — серия сначала.
function EconomyService.DailyState(d: DataService.Data, now: number): (boolean, number, number)
	local cfg = EconomyConfig.Daily
	local last = d.Daily.LastClaim
	local ready = last <= 0 or now >= last + cfg.CooldownHours * 3600
	local streak = d.Daily.Streak
	if last > 0 and now - last > cfg.BreakHours * 3600 then
		streak = 0
	end
	local nextDay = streak % #cfg.Rewards + 1
	return ready, nextDay, cfg.Rewards[nextDay]
end

local function claimDaily(player: Player)
	if not EconomyService.Gate(player) then
		return
	end
	local d = DataService.Get(player)
	if not d then
		return EconomyService.Reply(player, "ClaimDaily", false, "NotLoaded")
	end
	local now = os.time()
	local ready, day, reward = EconomyService.DailyState(d, now)
	if not ready then
		return EconomyService.Reply(player, "ClaimDaily", false, "NotReady", nil, DataService.DailyNextAt(d) - now)
	end
	-- v12 (Daniil 12.11): день с доской (Daily.Boards) — доска; уже есть (или нет в BoardConfig) — Cash-компенсация Rewards[day]
	local boardId = EconomyConfig.Daily.Boards[day]
	local giveBoard = boardId ~= nil and BoardConfig.ById[boardId] ~= nil and d.OwnedBoards[boardId] ~= true
	if boardId and not BoardConfig.ById[boardId] then
		warn("[Economy] Daily.Boards[" .. day .. "] is not in BoardConfig: " .. boardId .. " — paying Cash instead")
	end
	-- ui v13 (Daniil 17.11): день с кейсом (Daily.Cases) — бесплатный кейс x1 тем же путём, что кейсы Playtime
	local caseId = EconomyConfig.Daily.Cases and EconomyConfig.Daily.Cases[day]
	local CaseConfig = caseId and require(Shared:WaitForChild("CaseConfig")) or nil
	if caseId and CaseConfig and not CaseConfig.ById[caseId] then
		warn("[Economy] Daily.Cases[" .. day .. "] is not in CaseConfig: " .. caseId .. " — paying Cash instead")
		caseId = nil
	end
	if caseId then
		DataService.Mutate(player, function(data)
			data.Daily.Streak = day
			data.Daily.LastClaim = now
		end)
		local CaseService = require(script.Parent:WaitForChild("CaseService")) -- lazy: без цикла require на старте
		if CaseService.GrantRobuxCase(player, caseId, 1) then
			print(("[Economy] %s daily day %d case %s"):format(player.Name, day, caseId))
			return EconomyService.Reply(player, "ClaimDaily", true, nil, "Case." .. caseId, 0) -- ui: «Free <case>!» + CaseOpening
		end
		warn("[Economy] daily case grant failed: " .. player.Name .. " " .. caseId .. " — paying Cash instead")
		DataService.Mutate(player, function(data)
			data.Cash += reward
		end)
		Analytics.Cash(player, "Source", reward, "TimedReward", "Daily", "Day " .. day)
		return EconomyService.Reply(player, "ClaimDaily", true, nil, tostring(day), reward)
	end
	DataService.Mutate(player, function(data)
		data.Daily.Streak = day
		data.Daily.LastClaim = now
		if giveBoard and boardId then
			data.OwnedBoards[boardId] = true
		else
			data.Cash += reward
		end
	end)
	if giveBoard and boardId then
		print(("[Economy] %s daily day %d board %s"):format(player.Name, day, boardId))
		return EconomyService.Reply(player, "ClaimDaily", true, nil, boardId, 0) -- id = доска → ui: «<name> unlocked!»
	end
	print(("[Economy] %s daily day %d +%d"):format(player.Name, day, reward))
	Analytics.Cash(player, "Source", reward, "TimedReward", "Daily", "Day " .. day)
	EconomyService.Reply(player, "ClaimDaily", true, nil, tostring(day), reward)
end

function EconomyService.DevResetDaily(player: Player)
	DataService.Mutate(player, function(d)
		d.Daily.LastClaim = math.max(0, d.Daily.LastClaim - EconomyConfig.Daily.CooldownHours * 3600)
	end)
end

function EconomyService.Start()
	Net.BuyBoard.On(buyBoard)
	Net.EquipBoard.On(equipBoard)
	Net.UnlockZone.On(unlockZone)
	Net.UnlockStart.On(unlockStart)
	Net.ClaimDaily.On(claimDaily)
	game:GetService("Players").PlayerRemoving:Connect(function(p)
		busy[p] = nil
	end)
end

return EconomyService
