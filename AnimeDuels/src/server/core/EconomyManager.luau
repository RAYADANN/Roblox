--!strict
-- Гемы, XP/уровень, награды за матч, ProfileSync и атрибуты игрока (GDD §6.1, contracts §4).

local Players = game:GetService("Players")
local HttpService = game:GetService("HttpService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local EconomyConfig = require(ReplicatedStorage.shared.data.EconomyConfig)
local ProgressionLogic = require(ReplicatedStorage.shared.data.ProgressionLogic)
local PlayerDataModule = require(ReplicatedStorage.shared.types.PlayerData)
local Zap = require(script.Parent.Parent.net.NetServer)
local GameAnalytics = require(script.Parent.GameAnalytics)
local ProfileManager = require(script.Parent.ProfileManager)

type PlayerData = PlayerDataModule.PlayerData

export type MatchResult = {
	won: boolean,
	kills: number,
	roundsWon: number,
	mvp: boolean,
	vsBot: boolean,
	opponents: { number },
}
export type Deps = {
	profileManager: ProfileManager.ProfileManager,
	notify: (player: Player, kind: string, payload: string) -> (),
	onEquipped: (player: Player, data: PlayerData) -> (),
}

local EconomyManager = {}
EconomyManager.__index = EconomyManager

function EconomyManager.new(deps: Deps)
	return setmetatable({
		_deps = deps,
		_repeat = {} :: { [Player]: { key: string, streak: number } },
	}, EconomyManager) :: any
end

local function keys(t: { [string]: boolean }): { string }
	local out = {}
	for k, v in t do
		if v then
			table.insert(out, k)
		end
	end
	table.sort(out)
	return out
end

-- Полная синхронизация профиля клиенту + атрибуты игрока.
function EconomyManager:sync(player: Player)
	local data = self._deps.profileManager:get(player)
	if data == nil then
		return
	end
	player:SetAttribute("Technique", data.equipped.Technique)
	player:SetAttribute("BladeSkin", data.equipped.BladeSkin)
	player:SetAttribute("GunSkin", data.equipped.GunSkin)
	player:SetAttribute("Level", data.level)
	player:SetAttribute("VIP", data.vip)
	self._deps.onEquipped(player, data)
	Zap.ProfileSync.Fire(player, {
		gems = data.gems,
		level = math.clamp(data.level, 0, 65535),
		xp = data.xp,
		vip = data.vip,
		json = HttpService:JSONEncode({
			ownedTechniques = keys(data.ownedTechniques),
			ownedSkins = keys(data.ownedSkins),
			equipped = data.equipped,
			xpToNext = ProgressionLogic.xpToNext(data.level, EconomyConfig),
			stats = data.stats,
		}),
	})
end

function EconomyManager:getLevel(player: Player): number
	local data = self._deps.profileManager:get(player)
	return if data then data.level else 1
end

function EconomyManager:addGems(player: Player, amount: number, reason: string): boolean
	if amount ~= amount or amount == 0 then
		return false
	end
	local ok = self._deps.profileManager:mutate(player, function(d: PlayerData)
		d.gems = math.max(0, d.gems + math.floor(amount))
	end)
	if ok then
		GameAnalytics.log(player, `gems_{reason}`, amount)
		self:sync(player)
	end
	return ok
end

-- Списать гемы (атомарно: mutate без yield). false — не хватает.
function EconomyManager:spendGems(player: Player, amount: number, mutateExtra: ((d: PlayerData) -> ())?): boolean
	local data = self._deps.profileManager:get(player)
	if data == nil or amount < 0 or data.gems < amount then
		return false
	end
	return self._deps.profileManager:mutate(player, function(d: PlayerData)
		d.gems -= amount
		if mutateExtra then
			mutateExtra(d)
		end
	end)
end

function EconomyManager:repeatStreak(player: Player, opponents: { number }): number
	local sorted = table.clone(opponents)
	table.sort(sorted)
	local key = table.concat(sorted, ",")
	local entry: { key: string, streak: number }? = self._repeat[player]
	if entry and entry.key == key and key ~= "" then
		entry.streak += 1
		return entry.streak
	end
	self._repeat[player] = { key = key, streak = 1 } :: any
	return 1
end

-- Награда за матч (GDD §6.1, боты 30%, лимит, повторы). Шлёт Notify "MatchReward" (JSON).
function EconomyManager:grantMatch(player: Player, r: MatchResult)
	local data = self._deps.profileManager:get(player)
	if data == nil then
		return
	end
	local streak = if r.vsBot then 0 else self:repeatStreak(player, r.opponents)
	local reward = ProgressionLogic.matchReward({
		kills = r.kills,
		roundsWon = r.roundsWon,
		wonMatch = r.won,
		mvp = r.mvp,
		vsBot = r.vsBot,
		vip = data.vip,
		repeatStreak = streak,
	}, EconomyConfig)
	local levelsGained = 0
	self._deps.profileManager:mutate(player, function(d: PlayerData)
		d.gems += reward.gems
		local lvl, xp, gained = ProgressionLogic.addXp(d.level, d.xp, reward.xp, EconomyConfig)
		d.level, d.xp, levelsGained = lvl, xp, gained
		d.stats.matches += 1
		if r.won then
			d.stats.wins += 1
		end
		if not r.vsBot then
			d.stats.kills += r.kills -- убийства ботов не идут в статистику/задания (GDD §3.3)
		end
	end)
	GameAnalytics.log(player, "match_end", if r.won then 1 else 0)
	self._deps.notify(
		player,
		"MatchReward",
		HttpService:JSONEncode({
			gems = reward.gems,
			xp = reward.xp,
			won = r.won,
			mvp = r.mvp,
			kills = r.kills,
			levelUp = levelsGained,
			vsBot = r.vsBot,
		})
	)
	self:sync(player)
end

function EconomyManager:start()
	Players.PlayerRemoving:Connect(function(player)
		self._repeat[player] = nil
	end)
end

return EconomyManager
