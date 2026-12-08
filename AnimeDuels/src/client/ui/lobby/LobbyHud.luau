--!strict
-- Лобби-HUD (сборка): уровень и гемы сверху, столбик меню слева, статус площадки снизу.

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local React = require(ReplicatedStorage:WaitForChild("Packages").React)

local Types = require(script.Parent.Parent.types)
local TopBar = require(script.Parent.TopBar)
local MenuColumn = require(script.Parent.MenuColumn)
local PadPanel = require(script.Parent.PadPanel)

local e = React.createElement

export type Props = {
	profile: Types.Profile,
	match: Types.MatchView,
	menuBadges: { [string]: boolean }?,
	onOpen: (id: string) -> (),
	onAddGems: () -> (),
	onLeavePad: () -> (),
}

local function LobbyHud(p: Props): React.Node
	local b: { [string]: boolean } = p.menuBadges or {}
	return e("Frame", { Name = "LobbyHud", BackgroundTransparency = 1, Size = UDim2.fromScale(1, 1) }, {
		Top = e(TopBar, { profile = p.profile, onAddGems = p.onAddGems }),
		Menu = e(MenuColumn, {
			items = {
				{ id = "Shop", label = "SHOP", icon = "menu_shop", color = "yellow", badge = b.Shop },
				{ id = "Cases", label = "CASES", icon = "menu_cases", color = "purple", badge = b.Cases },
				{ id = "Inventory", label = "INVENTORY", icon = "menu_inventory", color = "blue", badge = b.Inventory },
			},
			onOpen = p.onOpen,
		}),
		Pad = e(PadPanel, { match = p.match, onLeave = p.onLeavePad }),
	})
end

return LobbyHud
