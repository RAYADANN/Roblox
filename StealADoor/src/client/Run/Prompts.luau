--!strict
-- Prompts (coder-core, клиент): локальный текст/видимость серверных промптов забега (раз в 0.25 с):
-- GrabPrompt на Pedestal — только владельцу двери в состоянии InWorld. Входа/выхода промптами больше нет —
-- шаг сквозь проём (Run/Portals, GDD §21). Плюс табличка над дверью у базы (Signs). Сервер проверяет всё сам.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Signs = require(script.Parent:WaitForChild("Signs"))
local DoorConfig = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("DoorConfig"))

local player = Players.LocalPlayer

local Prompts = {}

local TICK = 0.25

local function prompt(holder: Instance?, name: string): ProximityPrompt?
	local p = holder and holder:FindFirstChild(name, true)
	return if p and p:IsA("ProximityPrompt") then p else nil
end

local function updateDoors(_state: string)
	local folder = workspace:FindFirstChild("Doors")
	if not folder then
		return
	end
	for _, door in folder:GetChildren() do
		if door:IsA("Model") then
			local mine = door:GetAttribute("OwnerUserId") == player.UserId
			local holder = DoorConfig.SignAnchor(door) -- верх модели (v1.2), иначе PrimaryPart
			if holder and not holder:FindFirstChild("DoorSign") then
				local name = tostring(door:GetAttribute("OwnerName") or "")
				Signs.Make(holder, tostring(door:GetAttribute("Rarity") or "Common"), if mine then "Your door" else name .. "'s door")
			end
		end
	end
end

-- Промпты копии мира ищем один раз (копия может быть большой — без обхода всех потомков каждый тик).
local cache: { [Instance]: ProximityPrompt } = setmetatable({}, { __mode = "k" }) :: any

local function grabOf(copy: Instance): ProximityPrompt?
	local c = cache[copy]
	if c and c.Parent then
		return c
	end
	local fresh = prompt(copy, "GrabPrompt")
	if fresh then
		cache[copy] = fresh
	end
	return fresh
end

local function updateWorld(state: string, base: number)
	local copies = workspace:FindFirstChild("WorldCopies")
	if not copies then
		return
	end
	for _, copy in copies:GetChildren() do
		local here = copy:GetAttribute("Base") == base and state ~= "Lobby"
		local grab = grabOf(copy)
		if grab then
			grab.Enabled = here and state == "InWorld" and Prompts.IsOwner(base)
		end
	end
end

-- Задаётся из Run/init: владелец ли я двери base.
Prompts.IsOwner = function(_base: number): boolean
	return false
end

function Prompts.Start(getState: () -> (string, number))
	task.spawn(function()
		while true do
			task.wait(TICK)
			local state, base = getState()
			updateDoors(state)
			updateWorld(state, base)
		end
	end)
end

return Prompts
