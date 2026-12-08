--!nonstrict
-- Layer (Snowboard ui 09.11, = Kart ui/hud/Layer): one HUD screen = a portal into its own ScreenGui in PlayerGui
-- (App hides «SnowLobby» by Enabled while a window is open). Props: name, displayOrder, playerGui, children, screenInsets.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local React = require(ReplicatedStorage:WaitForChild("Packages").React)
local ReactRoblox = require(ReplicatedStorage:WaitForChild("Packages").ReactRoblox)

local e = React.createElement

local function Layer(props)
	return ReactRoblox.createPortal({
		[props.name] = e("ScreenGui", {
			ResetOnSpawn = false,
			IgnoreGuiInset = true,
			ScreenInsets = props.screenInsets or Enum.ScreenInsets.DeviceSafeInsets, -- ui-phone v3: None for window layers (Results)
			ZIndexBehavior = Enum.ZIndexBehavior.Sibling,
			DisplayOrder = props.displayOrder or 5,
		}, props.children),
	}, props.playerGui)
end

return Layer
