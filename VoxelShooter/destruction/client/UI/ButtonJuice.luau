local Motion = require(script.Parent.Motion)
local Juice = require(script.Parent.Juice)

local ButtonJuice = {}

local HOVER = 1.05
local PRESS = 0.92
local PUNCH = 1.18

-- every button in the game feels the same because none of them decide how.
--
-- hover, press and release are one call at the call site, so a new panel gets the
-- house feel by being bound rather than by being styled.
-- the guard lives HERE, not at the call sites.
--
-- VoxelPanelController binds its panel buttons explicitly and then sweeps every
-- remaining button in the hud, checking an attribute nothing was setting -- so every
-- panel button got two sets of hover, press and click handlers, two tweens fighting
-- over the same scale and two click sounds. a caller cannot reasonably know whether
-- somebody else already bound a button; the button can.
function ButtonJuice.bind(button: GuiButton, options: { [string]: any }?)
	if button:GetAttribute("JuiceBase") then
		return
	end
	button:SetAttribute("JuiceBase", true)

	local spec = options or {}
	local scale = Motion.scale(button)
	local base = Motion.baseScale(button, scale)

	button.MouseEnter:Connect(function()
		Motion.play(scale, { Scale = base * HOVER }, "Snap")
		Juice.sound(spec.Hover ~= false and "UIHover" or nil)
	end)

	button.MouseLeave:Connect(function()
		Motion.play(scale, { Scale = base }, "Snap")
	end)

	button.MouseButton1Down:Connect(function()
		Motion.play(scale, { Scale = base * PRESS }, "Snap")
	end)

	button.MouseButton1Up:Connect(function()
		Motion.play(scale, { Scale = base * HOVER }, "Snap")
	end)

	button.Activated:Connect(function()
		Juice.sound(spec.Click or "UIClick")
	end)
end

-- a successful, weighty action. bigger than a click and worth saving for things
-- that actually changed something
function ButtonJuice.punch(button: GuiObject, sound: string?)
	Motion.punch(button, PUNCH)
	Juice.sound(sound)
end

-- refused.
--
-- a distinct animation and a distinct sound, deliberately. a button that does
-- nothing when clicked reads as broken; one that visibly recoils reads as "you
-- cannot afford that", which is the actual message. this is the single highest
-- value piece of juice in a game built on buying things.
function ButtonJuice.deny(button: GuiObject)
	local scale = Motion.scale(button)
	local base = Motion.baseScale(button, scale)

	scale.Scale = base * 0.9
	Motion.play(scale, { Scale = base }, "Spring")
	Juice.sound("UIDeny")
end

return ButtonJuice
