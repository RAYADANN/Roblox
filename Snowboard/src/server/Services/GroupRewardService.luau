--!strict
-- GroupRewardService (coder group-reward, 11.11): доска GroupConfig.BOARD (Snow Crew, Rare) за вступление в группу Roblox.
-- Клиент шлёт только намерение (Zap ClaimGroupReward); всё решает сервер:
--   1) профиль загружен; награда ещё не получена (флаг GroupRewardClaimed) → иначе ShopReply Owned;
--   2) GROUP_ID = 0: Studio → выдаём для теста (warn), живая игра → NotConfigured;
--   3) членство: Player:IsInGroupAsync (у сервера кэш на всю сессию игрока — вступил после первой проверки → false),
--      поэтому при false — свежая проверка GroupService:GetGroupsAsync(userId). Всё в pcall; ошибка API → Busy
--      («try again»). Свой кэш: «состоит» помним CACHE_TTL с; чаще MIN_RECHECK с не проверяем (спам CLAIM);
--   4) состоит → OwnedBoards[BOARD] = true, GroupRewardClaimed = true → ShopReply{Group, ok, id = BOARD} + PlayerDataSync.
-- Лайк игре проверить нельзя (API нет) — не условие. Доску не надеваем сами: в окне кнопка EQUIP.
local GroupService = game:GetService("GroupService")
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Shared = ReplicatedStorage:WaitForChild("Shared")
local Net = require(script.Parent.Parent:WaitForChild("net"):WaitForChild("NetServer"))
local GroupConfig = require(Shared:WaitForChild("GroupConfig"))
local BoardConfig = require(Shared:WaitForChild("BoardConfig"))
local DataService = require(script.Parent:WaitForChild("DataService"))
local EconomyService = require(script.Parent:WaitForChild("EconomyService"))

local GroupRewardService = {}

type Check = { member: boolean, at: number }
local cache: { [Player]: Check } = {}
local inFlight: { [Player]: boolean } = {}

-- true / false = ответ Roblox; nil = API не ответил (оба способа упали)
local function queryMember(player: Player, groupId: number): boolean?
	local ok, res = pcall(function(): boolean
		local p = player :: any
		if p.IsInGroupAsync then -- 2025+: IsInGroup помечен deprecated
			return p:IsInGroupAsync(groupId)
		end
		return p:IsInGroup(groupId)
	end)
	if ok and res == true then
		return true
	end
	-- серверный кэш IsInGroupAsync не обновляется до перезахода → свежий список групп игрока
	local ok2, groups = pcall(function()
		return GroupService:GetGroupsAsync(player.UserId)
	end)
	if ok2 and type(groups) == "table" then
		for _, g in groups :: any do
			if type(g) == "table" and tonumber(g.Id) == groupId then
				return true
			end
		end
		return false
	end
	if ok then
		return false
	end
	warn(("[GroupReward] membership check failed for %s: %s / %s"):format(player.Name, tostring(res), tostring(groups)))
	return nil
end

-- членство с кэшем; force = игрок снова нажал CLAIM (проверяем заново, если прошло ≥ MIN_RECHECK)
function GroupRewardService.IsMember(player: Player, force: boolean?): boolean?
	local now = os.clock()
	local c = cache[player]
	if c then
		local age = now - c.at
		if c.member and age < GroupConfig.CACHE_TTL then
			return true -- «состоит» помним TTL
		elseif age < GroupConfig.MIN_RECHECK then
			return c.member -- спам CLAIM: не дёргаем Roblox чаще MIN_RECHECK
		elseif not force and age < GroupConfig.CACHE_TTL then
			return c.member
		end
	end
	local m = queryMember(player, GroupConfig.GROUP_ID)
	if m ~= nil and player.Parent == Players then
		cache[player] = { member = m, at = os.clock() }
	end
	return m
end

local function grant(player: Player)
	local id = GroupConfig.BOARD
	DataService.Mutate(player, function(d)
		d.OwnedBoards[id] = true
		d.GroupRewardClaimed = true
	end)
	print(("[GroupReward] %s got %s (group %d)"):format(player.Name, id, GroupConfig.GROUP_ID))
	EconomyService.Reply(player, "Group", true, nil, id)
end

local function onClaim(player: Player)
	local id = GroupConfig.BOARD
	if inFlight[player] then
		return EconomyService.Reply(player, "Group", false, "Busy", id)
	end
	local d = DataService.Get(player)
	if not d then
		return EconomyService.Reply(player, "Group", false, "NotLoaded", id)
	elseif d.GroupRewardClaimed then
		return EconomyService.Reply(player, "Group", false, "Owned", id)
	elseif not BoardConfig.ById[id] then
		warn("[GroupReward] GroupConfig.BOARD is not in BoardConfig: " .. id)
		return EconomyService.Reply(player, "Group", false, "BadId", id)
	end
	if not GroupConfig.Configured() then
		if RunService:IsStudio() then
			warn("[GroupReward] GROUP_ID = 0 — Studio test grant without the group check (set GroupConfig.GROUP_ID)")
			return grant(player)
		end
		return EconomyService.Reply(player, "Group", false, "NotConfigured", id)
	end
	inFlight[player] = true
	local member = GroupRewardService.IsMember(player, true) -- yields (web)
	inFlight[player] = nil
	if player.Parent ~= Players then
		return
	end
	d = DataService.Get(player) -- профиль мог смениться за время запроса
	if not d then
		return EconomyService.Reply(player, "Group", false, "NotLoaded", id)
	elseif d.GroupRewardClaimed then
		return EconomyService.Reply(player, "Group", false, "Owned", id)
	elseif member == nil then
		return EconomyService.Reply(player, "Group", false, "Busy", id)
	elseif not member then
		return EconomyService.Reply(player, "Group", false, "NotInGroup", id)
	end
	grant(player)
end

local started = false
function GroupRewardService.Start()
	if started then
		return
	end
	started = true
	Net.ClaimGroupReward.On(function(player: Player)
		onClaim(player)
	end)
	Players.PlayerRemoving:Connect(function(p)
		cache[p] = nil
		inFlight[p] = nil
	end)
	if not GroupConfig.Configured() then
		warn("[GroupReward] GroupConfig.GROUP_ID = 0 — FREE board: Studio grants without a check, live game replies NotConfigured")
	end
end

return GroupRewardService
