--!nonstrict
-- Protect (ui v1): bottom-right button/state of the base protection (GDD §7: 30 s on join, button 60 s +10 s per
-- rebirth +10 s VIP, no cooldown — press again as soon as it ends, like Steal a Brainrot).
--   not protected → green «Lock Base» + shield (main action: idle shine) → Systems.LockBase() (server: only near your
--                   LockButton plate, else «Step on your Lock button!»)
--   protected     → blue «Locked 0:45» (timer, no click)
--   owner in a door → blue «Locked» (auto protection while you are in your world)
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local React = require(ReplicatedStorage:WaitForChild("Packages").React)
local ui = script.Parent.Parent
local Bridge = require(ui.Bridge)
local Format = require(ui.util.Format)
local Button = require(ui.components.Button)
local useData = require(ui.hooks.useData)
local useNow = require(ui.hooks.useNow)

local e = React.createElement

local function Protect()
	useData.bases()
	local now = useNow(0.25)
	local b = Bridge.Base(Bridge.MyBase())
	local left = b and math.max(0, (b.protectedUntil or 0) - now) or 0
	local text, sub, style, locked
	if b and b.ownerInWorld then
		text, sub, style, locked = "Locked", "while you're in a door", "Blue", true
	elseif left > 0 then
		text, sub, style, locked = "Locked " .. Format.Clock(left), "your items are safe", "Blue", true
	else
		text, sub, style, locked = "Lock Base", "protect your items", "Green", false
	end
	return e(Button, {
		text = text,
		sub = sub,
		icon = if locked then "Lock" else "Shield",
		style = style,
		shine = not locked,
		textSize = 30,
		size = UDim2.fromOffset(300, 92),
		onClick = function()
			if not locked then
				Bridge.Systems.LockBase()
			end
		end,
	})
end

return Protect
