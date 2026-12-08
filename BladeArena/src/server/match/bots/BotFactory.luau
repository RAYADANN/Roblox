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
local slimTemplates: { [number]: Model } = {} -- perf-match2: облегчённая копия шаблона (её и клонируем)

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

-- perf-match2 30.11: облегчение рига бота (~205–250 → ~130–150 инстансов). Каждый спавн бота реплицируется всем
-- клиентам целиком, в Studio это 35–75 мс кадра. Убираем то, что боту не нужно после сборки модели:
--   Vector3Value OriginalSize/OriginalPosition (~70: нужны только для смены масштаба Humanoid — боты не масштабируются,
--   AutomaticScalingEnabled = false, иначе Humanoid создаёт их заново),
--   HumanoidDescription и его *Description (описание уже применено), ThumbnailCamera аксессуаров,
--   FaceControls (лицо бота не анимируется), WrapTarget (клетки слоистой одежды; оставляем у головы,
--   если есть WrapLayer — брови/макияж).
-- Рэгдолл и так создаётся лениво при смерти (Ragdoll.apply); BallSocket/AnimationConstraint/NoCollision —
-- суставы нового R15-рига, без них тело разваливается, их не трогаем.
-- Studio A/B: workspace.BA_PerfLegacy = true / "match" / "match2" — клонируется полный шаблон, как было (на лету).
local RunService = game:GetService("RunService")
local function slimOff(): boolean
	local v = workspace:GetAttribute("BA_PerfLegacy")
	return RunService:IsStudio() and (v == true or v == "match" or v == "match2")
end

local function slimRig(model: Model): number
	-- Без этого Humanoid при появлении в мире заново создаёт OriginalSize/OriginalPosition (масштаб уже применён)
	local humanoid = model:FindFirstChildOfClass("Humanoid")
	if humanoid then
		humanoid.AutomaticScalingEnabled = false
	end
	local hasWrapLayer = false
	for _, d in model:GetDescendants() do
		if d:IsA("WrapLayer") then
			hasWrapLayer = true
			break
		end
	end
	local doomed: { Instance } = {}
	for _, d in model:GetDescendants() do
		if d:IsA("Vector3Value") and (d.Name == "OriginalSize" or d.Name == "OriginalPosition") then
			table.insert(doomed, d)
		elseif d:IsA("HumanoidDescription") or d:IsA("Camera") or d:IsA("FaceControls") then
			table.insert(doomed, d)
		elseif d:IsA("WrapTarget") and not (hasWrapLayer and d.Parent and d.Parent.Name == "Head") then
			table.insert(doomed, d)
		end
	end
	local n = 0
	for _, d in doomed do
		if d.Parent then
			n += #d:GetDescendants() + 1
			d:Destroy()
		end
	end
	return n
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
	if not slimOff() then
		local slim = slimTemplates[botId]
		if not slim then
			slim = template:Clone()
			slim:SetAttribute("SlimRemoved", slimRig(slim))
			slimTemplates[botId] = slim
		end
		template = slim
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
	local slim = slimTemplates[botId]
	if slim then
		slimTemplates[botId] = nil
		slim:Destroy()
	end
end

return BotFactory
