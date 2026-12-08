--!strict
-- Модели ботов: R15 из HumanoidDescription — наряд RA (OutfitService, coder-ra 27.11; было: цвета из BotConfig). Шаблон строится один раз на бота
-- (CreateHumanoidModelFromDescription может ждать), каждый респаун — мгновенный Clone.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local BotConfig = require(ReplicatedStorage.shared.config.BotConfig)
local Logger = require(ReplicatedStorage.shared.util.Logger)
local ParticipantKeys = require(script.Parent.Parent.ParticipantKeys)
local AvatarNormalizer = require(script.Parent.Parent.AvatarNormalizer)
local OutfitService = require(script.Parent.Parent.OutfitService)

local BotFactory = {}

local templates: { [number]: Model } = {}

local function pick<T>(list: { T }, rng: Random): T
	return list[rng:NextInteger(1, #list)]
end

local function describe(botId: number): HumanoidDescription
	-- наряд места в составе (Roster → OutfitService.assign); не назначен — по botId
	local outfit = OutfitService.indexOf(ParticipantKeys.bot(botId))
	if BotConfig.UseRaOutfits ~= false then
		return OutfitService.describe(outfit or botId)
	end
	local rng = Random.new(botId * 7919)
	local skin = pick(BotConfig.SkinColors, rng)
	local shirt = pick(BotConfig.ShirtColors, rng)
	local pants = shirt:Lerp(Color3.new(0, 0, 0), 0.45)
	local desc = Instance.new("HumanoidDescription")
	desc.HeadColor = skin
	desc.LeftArmColor = skin
	desc.RightArmColor = skin
	desc.TorsoColor = shirt
	desc.LeftLegColor = pants
	desc.RightLegColor = pants
	return AvatarNormalizer.normalize(desc) -- тот же размер, что у игроков (AvatarConfig)
end

-- Строит шаблон (может ждать). nil — Roblox не смог собрать модель (ошибка в логе).
function BotFactory.template(botId: number, name: string): Model?
	local existing = templates[botId]
	if existing then
		return existing
	end
	local desc = describe(botId)
	local ok, result = pcall(function()
		return Players:CreateHumanoidModelFromDescription(desc, Enum.HumanoidRigType.R15)
	end)
	desc:Destroy()
	if not ok or typeof(result) ~= "Instance" or not result:IsA("Model") then
		Logger.error("Bots", `bot {botId}: CreateHumanoidModelFromDescription failed: {tostring(result)}`)
		return nil
	end
	local model = result :: Model
	local animate = model:FindFirstChild("Animate")
	if animate then
		animate:Destroy() -- LocalScript у NPC не работает; анимации — BotAnimator
	end
	model.Name = name
	OutfitService.stripAccessories(model)
	local humanoid = model:FindFirstChildOfClass("Humanoid")
	if humanoid then
		humanoid.DisplayName = name
		humanoid.WalkSpeed = BotConfig.WalkSpeed
		humanoid.UseJumpPower = true
		humanoid.JumpPower = BotConfig.JumpPower
	end
	templates[botId] = model
	return model
end

-- Новая жизнь бота: клон шаблона в точке cf, внутри parent. Атрибуты ставятся до Parent,
-- чтобы бой (ActorRegistry) и счёт сразу видели ключ участника.
function BotFactory.spawn(botId: number, name: string, cf: CFrame, parent: Instance): Model?
	local template = BotFactory.template(botId, name)
	if not template then
		return nil
	end
	local model = template:Clone()
	model:SetAttribute(ParticipantKeys.Attribute, ParticipantKeys.bot(botId))
	model:SetAttribute(ParticipantKeys.BotIdAttribute, botId)
	model:SetAttribute("DisplayName", name)
	model:SetAttribute("IsBot", true)
	model:PivotTo(cf)
	model.Parent = parent
	local root = model:FindFirstChild("HumanoidRootPart")
	if root and root:IsA("BasePart") then
		pcall(function()
			root:SetNetworkOwner(nil) -- физика бота — на сервере (ИИ и лаг-компенсация)
		end)
	end
	return model
end

function BotFactory.forget(botId: number)
	local template = templates[botId]
	if template then
		templates[botId] = nil
		template:Destroy()
	end
end

return BotFactory
