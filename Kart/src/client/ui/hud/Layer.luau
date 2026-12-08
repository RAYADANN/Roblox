--!nonstrict
-- Layer (ui-hud 07.11): one screen of the HUD. Game: a portal into its own ScreenGui in PlayerGui (names kept from the
-- old screens — «CombatHud», «KartLobby», «KartDeath» — so KartShop / App can still switch them off by Enabled; the
-- React side never sets Enabled). Story: a plain full-size Frame (a ScreenGui does not render inside a Frame).
-- Props: name, displayOrder, insets (Enum.ScreenInsets), children.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local React = require(ReplicatedStorage:WaitForChild("Packages").React)
local ReactRoblox = require(ReplicatedStorage:WaitForChild("Packages").ReactRoblox)
local HudContext = require(script.Parent.HudContext)

local e = React.createElement

local function Layer(props)
	local ctx = React.useContext(HudContext)
	if ctx.playerGui then
		return ReactRoblox.createPortal({
			[props.name] = e("ScreenGui", {
				ResetOnSpawn = false,
				IgnoreGuiInset = true,
				ScreenInsets = props.insets or Enum.ScreenInsets.DeviceSafeInsets,
				ZIndexBehavior = Enum.ZIndexBehavior.Sibling,
				DisplayOrder = props.displayOrder or 5,
			}, props.children),
		}, ctx.playerGui)
	end
	return e("Frame", {
		Size = UDim2.fromScale(1, 1),
		BackgroundTransparency = 1,
		ZIndex = props.displayOrder or 5,
	}, props.children)
end

return Layer
