--!nonstrict
-- DeckRow (ui-react 07.11): top of the Skills page — the 4 deck slots (the equipped skills) on a panel in the window
-- accent. A slot = mini rarity card with the skill model, name and slot number; tap = show it in the preview.
-- Pick mode (EQUIP on a skill while the deck is full): slots pulse in accent.Glow with REPLACE, tap = Equip into it.
-- Props: data, selectedId, pickId, onSlot(i), fade.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local React = require(ReplicatedStorage:WaitForChild("Packages").React)
local UiTheme = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("UiTheme"))
local ui = script.Parent.Parent.Parent
local Style = require(ui.util.Style)
local useTheme = require(ui.hooks.useTheme)
local useHoverPress = require(ui.hooks.useHoverPress)
local useFx = require(ui.hooks.useFx)
local StrokeText = require(ui.components.StrokeText)
local Dots = require(ui.components.Dots)
local RarityFrame = require(ui.components.RarityFrame)
local ItemViewport = require(ui.components.ItemViewport)
local RarityPlate = require(ui.components.RarityPlate)
local Items = require(script.Parent.Items)

local e = React.createElement
local SLOT = Vector2.new(150, 154)

local function PickRing(props)
	local pulse = useFx.pulse(0, 0.7, 0.9)
	return e("Frame", {
		Size = UDim2.new(1, 4, 1, 4), Position = UDim2.fromScale(0.5, 0.5), AnchorPoint = Vector2.new(0.5, 0.5),
		BackgroundTransparency = 1, ZIndex = 9, Interactable = false,
	}, {
		Corner = e("UICorner", { CornerRadius = UDim.new(0, 16) }),
		Ring = e("UIStroke", { Color = props.color, Thickness = 4, Transparency = pulse }),
	})
end

local function Slot(props)
	local theme = useTheme()
	local scale, events = useHoverPress({ hover = UiTheme.Motion.CardHoverScale })
	local it = props.item
	local p = {
		Text = "",
		AutoButtonColor = false,
		BackgroundColor3 = it and Color3.new(1, 1, 1) or UiTheme.Color.InkDeep,
		BackgroundTransparency = it and 0 or 0.5,
		Size = UDim2.fromOffset(SLOT.X, SLOT.Y),
		Position = UDim2.fromOffset(props.x, 85),
		AnchorPoint = Vector2.new(0, 0.5),
		ZIndex = 3,
		[React.Event.Activated] = props.onActivated,
	}
	for k, v in events do
		p[k] = v
	end
	return e("TextButton", p, {
		Scale = e("UIScale", { Scale = scale }),
		Corner = e("UICorner", { CornerRadius = UDim.new(0, 14) }),
		Fill = it and e("UIGradient", { Color = UiTheme.Seq(Style.RarityFill(it.rarity)), Rotation = 90 }) or nil,
		Rim = it and e(RarityFrame, { rarity = it.rarity, thickness = 3 })
			or e("UIStroke", { Color = Color3.new(1, 1, 1), Thickness = 2, Transparency = 0.5 }),
		Num = e("Frame", {
			Size = UDim2.fromOffset(30, 30), Position = UDim2.fromOffset(-6, -6), BackgroundColor3 = UiTheme.Color.Ink, ZIndex = 6,
		}, {
			Corner = e("UICorner", { CornerRadius = UDim.new(1, 0) }),
			Edge = e("UIStroke", { Color = theme.accent.Glow, Thickness = 2 }),
			Label = e(StrokeText, { text = tostring(props.i), textSize = 18, color = theme.accent.Glow, thickness = 1.5 }),
		}),
		Model = it and e(ItemViewport, {
			kind = "Skill", id = it.id, glyph = it.name, glyphSize = 60,
			size = UDim2.fromOffset(SLOT.X - 16, 96), position = UDim2.fromOffset(8, 6), zIndex = 2,
		}) or nil,
		Name = e(StrokeText, {
			text = it and it.name or "EMPTY", textSize = 17, scaled = true, minSize = 11, thickness = 2,
			color = it and Color3.new(1, 1, 1) or UiTheme.Text.Muted,
			size = it and UDim2.fromOffset(SLOT.X - 12, 24) or UDim2.fromScale(1, 1),
			position = it and UDim2.fromOffset(6, 102) or nil, zIndex = 4,
		}),
		Rarity = it and e(RarityPlate, { -- name + rarity on every card (Daniil 07.11)
			rarity = it.rarity, textSize = 16, zIndex = 4,
			size = UDim2.fromOffset(SLOT.X - 24, 20), position = UDim2.fromOffset(12, 128),
		}) or nil,
		Selected = props.selected and e("Frame", {
			Size = UDim2.new(1, 6, 1, 6), Position = UDim2.fromScale(0.5, 0.5), AnchorPoint = Vector2.new(0.5, 0.5),
			BackgroundTransparency = 1, ZIndex = 8, Interactable = false,
		}, {
			Corner = e("UICorner", { CornerRadius = UDim.new(0, 17) }),
			Ring = e("UIStroke", { Color = Color3.new(1, 1, 1), Thickness = 4 }),
		}) or nil,
		Pick = props.pick and e(PickRing, { color = theme.accent.Glow }) or nil,
		Replace = props.pick and e("Frame", {
			Size = UDim2.fromScale(1, 1), BackgroundColor3 = UiTheme.Color.InkDeep, BackgroundTransparency = 0.45, ZIndex = 7,
		}, {
			Corner = e("UICorner", { CornerRadius = UDim.new(0, 14) }),
			Label = e(StrokeText, { text = "REPLACE", textSize = 24, color = theme.accent.Glow, thickness = 2.5 }),
		}) or nil,
	})
end

local function DeckRow(props)
	local theme = useTheme()
	local d = props.data
	local children = {
		Corner = e("UICorner", { CornerRadius = UDim.new(0, 20) }),
		Fill = e("UIGradient", { Color = UiTheme.Seq(theme.accent.Panel), Rotation = 90 }),
		Edge = e("UIStroke", { Color = theme.accent.Edge, Thickness = 3, ApplyStrokeMode = Enum.ApplyStrokeMode.Border }),
		Dots = e(Dots, { tile = 120, corner = 20, zIndex = 0 }),
		Title = e(StrokeText, {
			text = "YOUR DECK", textSize = 28, thickness = 2.5, xAlign = Enum.TextXAlignment.Left,
			size = UDim2.fromOffset(150, 34), position = UDim2.fromOffset(18, 20), zIndex = 2,
		}),
		Hint = e(StrokeText, {
			text = props.pickId and "Tap a slot to put it in" or "Skills you get from item boxes in a match",
			textSize = 16, scaled = true, minSize = 11, thickness = 1.5, wrapped = true,
			color = props.pickId and theme.accent.Glow or Color3.new(1, 1, 1),
			xAlign = Enum.TextXAlignment.Left, size = UDim2.fromOffset(150, 52), position = UDim2.fromOffset(18, 56), zIndex = 2,
		}),
	}
	for i = 1, Items.DeckSize do
		local id = d.deck[i]
		children["Slot" .. i] = e(Slot, {
			i = i,
			x = 172 + (i - 1) * (SLOT.X + 10),
			item = id and Items.skill(id, d) or nil,
			selected = id ~= nil and id == props.selectedId and not props.pickId,
			pick = props.pickId ~= nil,
			onActivated = function()
				props.onSlot(i)
			end,
		})
	end
	return e("Frame", {
		Size = UDim2.fromOffset(812, 170),
		Position = UDim2.fromOffset(9, 52),
		BackgroundColor3 = Color3.new(1, 1, 1),
		ZIndex = 2,
	}, children)
end

return DeckRow
