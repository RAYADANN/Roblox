--!strict
-- Мягкий аим-ассист (GDD §4.4): только телефон и геймпад, только ЗАМЕДЛЕНИЕ прицела у цели
-- («трение»), без автонаводки. Мышь не трогаем.

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local UserInputService = game:GetService("UserInputService")

local CombatConfig = require(ReplicatedStorage.shared.combat.CombatConfig)
local CombatLogic = require(ReplicatedStorage.shared.combat.CombatLogic)
local Targets = require(script.Parent.Targets)

local CFG = CombatConfig.AimAssist
local AimAssist = {}

local cache: { Model } = {}
local cacheAt = 0

local function activeForInput(): boolean
	local last = UserInputService:GetLastInputType()
	if last == Enum.UserInputType.Touch then
		return CFG.enabledTouch
	end
	if
		last == Enum.UserInputType.Gamepad1
		or last == Enum.UserInputType.Gamepad2
		or last == Enum.UserInputType.Gamepad3
		or last == Enum.UserInputType.Gamepad4
	then
		return CFG.enabledGamepad
	end
	return false
end

local function targetInCone(camPos: Vector3, look: Vector3): boolean
	local now = os.clock()
	if now - cacheAt > 0.25 then
		cache = Targets.enemies() -- раз в 0.25 с, а не каждый кадр
		cacheAt = now
	end
	for _, m in cache do
		local pos = Targets.rootPos(m)
		if pos then
			local to = pos - camPos
			if to.Magnitude <= CFG.maxDistance and CombatLogic.angleDeg(look, to) <= CFG.coneDeg then
				return true
			end
		end
	end
	return false
end

-- Фильтр для ShoulderCamera.setAimFilter.
function AimAssist.filter(prevLook: Vector3, curLook: Vector3, camPos: Vector3): Vector3
	if not activeForInput() then
		return curLook
	end
	if (curLook - prevLook).Magnitude < 1e-5 then
		return curLook
	end
	if not targetInCone(camPos, prevLook) then
		return curLook
	end
	return prevLook:Lerp(curLook, CFG.slowdown).Unit
end

return AimAssist
