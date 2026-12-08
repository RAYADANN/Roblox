--!strict
-- Кто участвует в бою: персонажи игроков (где бы ни лежали) + модели с Humanoid
-- в workspace.Participants (боты). Используется клиентом (aim assist, авто-бросок)
-- и сервером (поиск владельца части).

local Players = game:GetService("Players")

local CombatConfig = require(script.Parent.Parent.config.CombatConfig)

local Participants = {}

function Participants.folder(): Folder?
	local f = workspace:FindFirstChild(CombatConfig.ParticipantsFolder)
	if f and f:IsA("Folder") then
		return f
	end
	return nil
end

function Participants.humanoid(model: Model): Humanoid?
	return model:FindFirstChildOfClass("Humanoid")
end

function Participants.isAlive(model: Model): boolean
	local h = model:FindFirstChildOfClass("Humanoid")
	return h ~= nil and h.Health > 0 and model:FindFirstChild("HumanoidRootPart") ~= nil
end

-- Все живые бойцы. Аллоцирует массив — вызывать с частотой поиска цели, не каждый кадр.
function Participants.listAlive(): { Model }
	local out: { Model } = {}
	local seen: { [Model]: boolean } = {}
	for _, player in Players:GetPlayers() do
		local char = player.Character
		if char and Participants.isAlive(char) then
			seen[char] = true
			table.insert(out, char)
		end
	end
	local folder = Participants.folder()
	if folder then
		for _, child in folder:GetChildren() do
			if child:IsA("Model") and not seen[child] and Participants.isAlive(child) then
				table.insert(out, child)
			end
		end
	end
	return out
end

-- Модель бойца, которой принадлежит часть (часть тела, аксессуар, торчащий нож).
function Participants.modelFromPart(part: Instance): Model?
	local current: Instance? = part
	while current and current ~= workspace do
		if current:IsA("Model") and current:FindFirstChildOfClass("Humanoid") then
			return current
		end
		current = current.Parent
	end
	return nil
end

function Participants.player(model: Model): Player?
	return Players:GetPlayerFromCharacter(model)
end

-- Имя для kill-feed: DisplayName игрока или имя модели бота.
function Participants.displayName(model: Model): string
	local player = Players:GetPlayerFromCharacter(model)
	if player then
		return player.DisplayName
	end
	local custom = model:GetAttribute("DisplayName")
	if typeof(custom) == "string" then
		return custom
	end
	return model.Name
end

return Participants
