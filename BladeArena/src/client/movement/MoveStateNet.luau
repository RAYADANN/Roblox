--!strict
-- Отправка своего MoveState серверу (Zap MoveStateChanged) — для атрибута персонажа у других клиентов
-- и анти-чита. Только по смене состояния и при появлении персонажа; паркур сам не трогаем.

local MovementController = require(script.Parent.MovementController)
local Zap = require(script.Parent.Parent.net.NetClient)

type MoveStateName = "Run" | "Slide" | "WallRun" | "Vault" | "Climb" | "Air"

local MoveStateNet = {}

local started = false
local lastSent: string? = nil

local function send(state: string)
	if state == lastSent then
		return
	end
	lastSent = state
	Zap.MoveStateChanged.Fire({ state = state :: MoveStateName })
end

function MoveStateNet.start()
	if started then
		return
	end
	started = true
	MovementController.StateChanged:Connect(function(new: string)
		send(new)
	end)
	MovementController.CharacterReady:Connect(function()
		lastSent = nil -- сервер сбросил атрибут нового персонажа в "Run"
		send(MovementController.getState())
	end)
end

return MoveStateNet
