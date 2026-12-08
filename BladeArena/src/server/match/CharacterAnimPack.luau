--!strict
-- Пак анимаций тела игроков (anim_pack_v1): подменяет id в стандартном Animate персонажа на пак
-- BotConfig.AnimPack (тот же, что у ботов). Правка на сервере реплицируется в LocalScript Animate,
-- он перечитывает id (Changed у Animation) — и играет пак; трек игрока реплицируется всем.
-- Свою внешнюю анимацию аватара игрока (HumanoidDescription) пак перекрывает — все бойцы выглядят одинаково.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local BotConfig = require(ReplicatedStorage.shared.config.BotConfig)
local Logger = require(ReplicatedStorage.shared.util.Logger)

local CharacterAnimPack = {}

local REAPPLY_DELAY = 0.5 -- с: повтор после загрузки внешности (описание может переписать Animate)
local ANIMATE_WAIT = 5 -- с: ожидание скрипта Animate

-- папка в Animate → { имя Animation, ключ в AnimSet }
local SLOTS: { { string } } = {
	{ "idle", "Animation1", "Idle" },
	{ "idle", "Animation2", "Idle2" },
	{ "walk", "WalkAnim", "Walk" },
	{ "run", "RunAnim", "Run" },
	{ "jump", "JumpAnim", "Jump" },
	{ "fall", "FallAnim", "Fall" },
	{ "climb", "ClimbAnim", "Climb" },
}

function CharacterAnimPack.apply(character: Model)
	local animate = character:WaitForChild("Animate", ANIMATE_WAIT)
	if not animate then
		Logger.warn("Anim", `{character.Name}: нет Animate — пак не применён`)
		return
	end
	local set = BotConfig.Animations :: any
	for _, slot in SLOTS do
		local folder = animate:FindFirstChild(slot[1])
		local anim = folder and folder:FindFirstChild(slot[2])
		local id = set[slot[3]]
		if anim and anim:IsA("Animation") and id and id ~= "" and anim.AnimationId ~= id then
			anim.AnimationId = id
		end
	end
end

local function watch(player: Player)
	player.CharacterAdded:Connect(function(character)
		task.spawn(CharacterAnimPack.apply, character)
		task.delay(REAPPLY_DELAY, function()
			if character.Parent then
				CharacterAnimPack.apply(character)
			end
		end)
	end)
end

function CharacterAnimPack.start()
	Players.PlayerAdded:Connect(watch)
	for _, player in Players:GetPlayers() do
		watch(player)
		if player.Character then
			task.spawn(CharacterAnimPack.apply, player.Character)
		end
	end
	Logger.info("Anim", `пак анимаций тела: {BotConfig.AnimPack}`)
end

return CharacterAnimPack
