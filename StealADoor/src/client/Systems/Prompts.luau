--!strict
-- Systems/Prompts (coder-systems): локальная видимость промптов кражи. Промпты создаёт сервер (видны всем), клиент
-- раз в 0.25 с выставляет у себя: «Steal» — только на чужих незащищённых предметах и когда сам ничего не несёт;
-- выпавший предмет: свой — «Recover», чужой — «Steal». Сервер всё равно проверяет каждое действие.
local Players = game:GetService("Players")

local player = Players.LocalPlayer
local Prompts = {}

local TICK = 0.25

local function carrying(): boolean
	local h = player:GetAttribute("HeldItem")
	return type(h) == "string" and h ~= ""
end

local function promptOf(model: Instance, name: string): ProximityPrompt?
	local pp = if model:IsA("Model") then model.PrimaryPart else nil
	local pr = pp and pp:FindFirstChild(name)
	return if pr and pr:IsA("ProximityPrompt") then pr else nil
end

-- Только модели верхнего уровня (без обхода всех частей моделей питомцев).
local function updateBases(busy: boolean)
	local root = workspace:FindFirstChild("BaseItems")
	if not root then
		return
	end
	for _, baseFolder in root:GetChildren() do
		for _, model in baseFolder:GetChildren() do
			local pr = promptOf(model, "StealPrompt")
			if pr then
				local mine = model:GetAttribute("OwnerUserId") == player.UserId
				pr.Enabled = not busy and not mine and model:GetAttribute("Protected") ~= true
			end
		end
	end
end

local function updateDrops(busy: boolean)
	local root = workspace:FindFirstChild("DroppedItems")
	if not root then
		return
	end
	for _, model in root:GetChildren() do
		local pr = promptOf(model, "PickupPrompt")
		if pr then
			pr.Enabled = not busy
			pr.ActionText = if model:GetAttribute("OwnerUserId") == player.UserId then "Recover" else "Steal"
		end
	end
end

function Prompts.Start()
	task.spawn(function()
		while true do
			task.wait(TICK)
			local busy = carrying()
			updateBases(busy)
			updateDrops(busy)
		end
	end)
end

return Prompts
