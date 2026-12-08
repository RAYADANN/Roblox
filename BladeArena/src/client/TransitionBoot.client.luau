--!strict
-- Переходы-«шторки» лобби ↔ матч (ui-victory 27.11): ui/ra/transition/LobbyTransition слушает LobbyClient.

local Players = game:GetService("Players")
local RunService = game:GetService("RunService")

local client = script.Parent
local lobby = require(client:WaitForChild("lobby"):WaitForChild("LobbyClient"))
local ui = client:WaitForChild("ui"):WaitForChild("ra"):WaitForChild("transition")
require(ui:WaitForChild("LobbyTransition")).start(lobby)

-- Studio-only хук для агентов (ui-curtain2): модули из command bar — отдельная копия, поэтому переход
-- запускается атрибутом игрока BA_DevCurtain = "play" | "lobby" (ставит сервер / command bar). Вне Studio не подключается.
if RunService:IsStudio() then
	local player = Players.LocalPlayer
	player:GetAttributeChangedSignal("BA_DevCurtain"):Connect(function()
		local v = player:GetAttribute("BA_DevCurtain")
		if v == "play" then
			lobby.play()
		elseif v == "lobby" then
			lobby.toLobby()
		end
	end)
end
