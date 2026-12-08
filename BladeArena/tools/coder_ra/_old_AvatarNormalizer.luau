--!strict
-- Нормализация аватаров (gameplay_tune_v1): один размер для всех бойцов. Числа — AvatarConfig.
-- normalize(desc) правит описание на месте; forPlayer(player) — нормализованная копия внешности игрока
-- (кэш по UserId, запрос к сайту может ждать — звать из task). Тестовые игроки Studio (UserId ≤ 0) —
-- стандартное описание.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local AvatarConfig = require(ReplicatedStorage.shared.config.AvatarConfig)
local Logger = require(ReplicatedStorage.shared.util.Logger)

type Cached = { desc: HumanoidDescription, at: number }

local AvatarNormalizer = {}

local cache: { [number]: Cached } = {}

function AvatarNormalizer.normalize(desc: HumanoidDescription): HumanoidDescription
	local d = desc :: any
	for prop, value in AvatarConfig.Scales do
		d[prop] = value
	end
	for _, prop in AvatarConfig.ResetBodyParts do
		d[prop] = 0
	end
	return desc
end

local function fetch(userId: number): HumanoidDescription
	if userId > 0 then
		local ok, result = pcall(function()
			return Players:GetHumanoidDescriptionFromUserId(userId)
		end)
		if ok and typeof(result) == "Instance" and result:IsA("HumanoidDescription") then
			return result
		end
		Logger.warn("Avatar", `внешность {userId} не получена: {tostring(result)} — стандартная`)
	end
	return Instance.new("HumanoidDescription")
end

-- Нормализованная копия (вызывающий владеет ею: LoadCharacterWithHumanoidDescription / Destroy).
function AvatarNormalizer.forPlayer(player: Player): HumanoidDescription
	local userId = player.UserId
	local entry = cache[userId]
	local now = os.clock()
	if not entry or now - entry.at > AvatarConfig.DescriptionCacheTime then
		local desc = AvatarNormalizer.normalize(fetch(userId))
		if entry then
			entry.desc:Destroy()
		end
		entry = { desc = desc, at = now }
		cache[userId] = entry
	end
	return (entry :: Cached).desc:Clone()
end

-- Загрузить персонажа игрока в нормализованной внешности (yield).
function AvatarNormalizer.loadCharacter(player: Player)
	if not AvatarConfig.Enabled then
		player:LoadCharacter()
		return
	end
	local desc = AvatarNormalizer.forPlayer(player)
	if player.Parent ~= Players then
		desc:Destroy()
		return
	end
	player:LoadCharacterWithHumanoidDescription(desc)
end

function AvatarNormalizer.forget(player: Player)
	local entry = cache[player.UserId]
	if entry then
		cache[player.UserId] = nil
		entry.desc:Destroy()
	end
end

return AvatarNormalizer
