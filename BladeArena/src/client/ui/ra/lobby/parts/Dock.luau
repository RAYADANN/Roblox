--!strict
-- B0. Нижний док: тёмная полоса #191D27, 3D-иконки выступают над ней, бейджи. В лобби — 7 вкладок; на странице —
-- красная Leave + вкладки, активная подсвечена (подложка + зелёная подпись). Кнопки — DockItem кита.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local React = require(ReplicatedStorage:WaitForChild("Packages").React)
local Kit = require(script.Parent.Parent.Parent.kit)
local LobbyConfig = require(script.Parent.Parent.LobbyConfig)
local e = React.createElement

export type Props = {
	page: string?, -- nil — лобби (без Leave)
	badges: { [string]: number },
	onClick: (id: string) -> (),
	onLeave: (() -> ())?,
	position: UDim2,
}

local ITEM_W = 112

local function Dock(props: Props)
	local items: { [string]: any } = {}
	local n = 0
	if props.page then
		n += 1
		items.Leave = e(Kit.DockItem, {
			icon = Kit.Tokens.Icon.close_x,
			label = LobbyConfig.Text.leave,
			redButton = true,
			layoutOrder = 0,
			onClick = props.onLeave,
		})
	end
	for i, d in LobbyConfig.Dock do
		if props.page and d.id == "Settings" then -- RA: на страницах док без Settings (Leave … Shop)
			continue
		end
		n += 1
		items[d.id] = e(Kit.DockItem, {
			icon = d.icon,
			label = d.label,
			active = props.page == d.id,
			badge = props.badges[d.id],
			layoutOrder = i,
			onClick = function()
				props.onClick(d.id)
			end,
		})
	end
	local W = n * ITEM_W + 28
	return e("Frame", {
		Name = "Dock",
		AnchorPoint = Vector2.new(0.5, 1),
		Position = props.position,
		Size = UDim2.fromOffset(W, 60),
		BackgroundColor3 = Kit.Tokens.C.dock,
		BackgroundTransparency = 0.1,
		BorderSizePixel = 0,
	}, {
		Corner = e("UICorner", { CornerRadius = UDim.new(0, 12) }),
		Row = e("Frame", {
			Size = UDim2.fromScale(1, 1),
			BackgroundTransparency = 1,
		}, {
			L = e("UIListLayout", {
				FillDirection = Enum.FillDirection.Horizontal,
				HorizontalAlignment = Enum.HorizontalAlignment.Center,
				VerticalAlignment = Enum.VerticalAlignment.Bottom,
				Padding = UDim.new(0, ITEM_W - 104),
				SortOrder = Enum.SortOrder.LayoutOrder,
			}),
			Items = e(React.Fragment, nil, items),
		}),
	})
end

return Dock
