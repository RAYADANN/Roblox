--!strict
-- CamZoom (coder-ride v8, Daniil 18:24 «камеру нельзя отдалять/приближать — всем по-разному нравится»): the player's
-- ride camera distance. Mouse wheel, two-finger pinch (phone), gamepad D-pad up / down (hold). Range
-- RideConfig.CamZoomMin..CamZoomMax studs, eased (CamZoomRate). The value is the LocalPlayer attribute
-- «Setting_CamZoom» (studs behind the rider at cruise; default = RideConfig.CamDistance): written here on change,
-- read back when the settings / profile set it. Only the ride camera uses it — the crash camera is untouched.
-- Active only while the ride camera follows the rider (Camera.Follow → SetActive(true); crash / release → false).

local Players = game:GetService("Players")
local UserInputService = game:GetService("UserInputService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Config = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("RideConfig"))

local ATTR = "Setting_CamZoom"

local CamZoom = {}

local player = Players.LocalPlayer
local active = false
local target: number? = nil -- nil = not set by the player: follows RideConfig.CamDistance (F8 knob)
local current: number? = nil
local lastWritten: number? = nil
local pinchFrom: number? = nil
local padDir = 0 -- −1 closer (D-pad up) / +1 farther (D-pad down)

local function clampZoom(v: number): number
	return math.clamp(v, Config.CamZoomMin, Config.CamZoomMax)
end

local function want(): number
	return target or Config.CamDistance
end

local function write()
	if not player or target == nil then
		return
	end
	local v = math.floor((target :: number) * 10 + 0.5) / 10
	if v ~= lastWritten then
		lastWritten = v
		player:SetAttribute(ATTR, v)
	end
end

local function nudge(delta: number)
	target = clampZoom(want() + delta)
end

local function readAttr()
	local v = player and player:GetAttribute(ATTR)
	if type(v) == "number" and v == v then
		if v ~= lastWritten then
			-- onboarding v3 (17.11, «камеру чуть отдали»): every profile holds the old default 8.2 → treat it as «not set by
			-- the player» so the new RideConfig.CamDistance applies; a value the player chose himself is kept
			local legacy = (Config :: any).CamZoomLegacyDefault
			if type(legacy) == "number" and math.abs(v - legacy) < 0.05 then
				target = nil
			else
				target = clampZoom(v)
			end
			lastWritten = v
		end
	end
end

UserInputService.InputChanged:Connect(function(i: InputObject, processed: boolean)
	if active and not processed and i.UserInputType == Enum.UserInputType.MouseWheel then
		nudge(-i.Position.Z * Config.CamZoomWheelStep) -- wheel forward = closer
		write()
	end
end)

UserInputService.InputBegan:Connect(function(i: InputObject, processed: boolean)
	if not active or processed then
		return
	end
	if i.KeyCode == Enum.KeyCode.DPadUp then
		padDir = -1
	elseif i.KeyCode == Enum.KeyCode.DPadDown then
		padDir = 1
	end
end)

UserInputService.InputEnded:Connect(function(i: InputObject)
	if i.KeyCode == Enum.KeyCode.DPadUp or i.KeyCode == Enum.KeyCode.DPadDown then
		if padDir ~= 0 then
			padDir = 0
			write()
		end
	end
end)

-- pinch: spread = closer. Touches that started on the HUD (stick / buttons) are «processed» — steering with two
-- thumbs never zooms.
UserInputService.TouchPinch:Connect(function(_: { Vector2 }, scale: number, _: number, state: Enum.UserInputState, processed: boolean)
	if not active then
		pinchFrom = nil
		return
	end
	if state == Enum.UserInputState.Begin then
		pinchFrom = if processed then nil else want()
	elseif state == Enum.UserInputState.Change and pinchFrom and not processed and scale > 0.05 then
		target = clampZoom((pinchFrom :: number) / (1 + (scale - 1) * Config.CamZoomPinchGain))
	elseif state == Enum.UserInputState.End or state == Enum.UserInputState.Cancel then
		if pinchFrom then
			write()
		end
		pinchFrom = nil
	end
end)

if player then
	player:GetAttributeChangedSignal(ATTR):Connect(readAttr)
	readAttr()
end

function CamZoom.SetActive(on: boolean, snap: boolean?)
	active = on
	if not on then
		padDir, pinchFrom = 0, nil
	end
	if snap then
		current = clampZoom(want())
	end
end

-- Eased distance (studs) for this frame.
function CamZoom.Step(dt: number): number
	if padDir ~= 0 then
		nudge(padDir * Config.CamZoomPadRate * dt)
	end
	local w = clampZoom(want())
	local c = current or w
	c += (w - c) * (1 - math.exp(-Config.CamZoomRate * dt))
	current = c
	return c
end

-- Current eased distance without stepping (nil before the first ride frame).
function CamZoom.Get(): number
	return current or clampZoom(want())
end

return CamZoom
