--!strict
-- Только Studio: симуляция касаний для проверки стика и обзора без телефона (mobile_input_v1).
-- Скрипт из командной строки/MCP живёт в другом окружении модулей, поэтому касания идут через BindableEvent
-- `BA_SimTouch` у LocalPlayer: Fire(phase: "Began"|"Changed"|"Ended", id: number, x: number, y: number, processed: boolean?)
-- — те же обработчики, что у UserInputService. В опубликованной игре не создаётся.

local Players = game:GetService("Players")
local RunService = game:GetService("RunService")

local TouchStick = require(script.Parent.TouchStick)
local LookInput = require(script.Parent.Parent.camera.LookInput)

local TouchSim = {}

function TouchSim.start()
	if not RunService:IsStudio() then
		return
	end
	local event = Instance.new("BindableEvent")
	event.Name = "BA_SimTouch"
	event.Parent = Players.LocalPlayer
	local touches: { [number]: any } = {}
	event.Event:Connect(function(phase: string, id: number, x: number, y: number, processed: boolean?)
		local input = touches[id]
		if phase == "Began" then
			input = { UserInputType = Enum.UserInputType.Touch, Position = Vector3.new(x, y, 0), KeyCode = Enum.KeyCode.Unknown }
			touches[id] = input
			TouchStick.onBegan(input, processed == true)
			LookInput.onTouchBegan(input, processed == true)
		elseif input then
			input.Position = Vector3.new(x, y, 0)
			if phase == "Changed" then
				TouchStick.onChanged(input)
				LookInput.onTouchChanged(input)
			else
				touches[id] = nil
				TouchStick.onEnded(input)
				LookInput.onTouchEnded(input)
			end
		end
	end)
end

return TouchSim
