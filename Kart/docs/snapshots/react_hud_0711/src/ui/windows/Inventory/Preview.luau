--!nonstrict
-- Preview (ui-react 07.11): left panel of the inventory — the selected item big: fill in its rarity colour, dots, dark
-- stage with a light spot + floor shadow and the ONLY turning model of the window (22°/s), rarity tag, EQUIPPED tag,
-- name / type / description, the main button (EQUIP / EQUIPPED / PICK A SLOT / GET IN SHOP / LOCKED) with the idle shine.
-- Slides in from the left on open; on a new item: pop 0.96 → 1 (Back) + white flash.
-- Props: item, button = { look, text, onActivated }, fade (window binding).
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local React = require(ReplicatedStorage:WaitForChild("Packages").React)
local UiTheme = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("UiTheme"))
local ui = script.Parent.Parent.Parent
local Style = require(ui.util.Style)
local useTween = require(ui.hooks.useTween)
local StrokeText = require(ui.components.StrokeText)
local Dots = require(ui.components.Dots)
local Shine = require(ui.components.Shine)
local RarityFrame = require(ui.components.RarityFrame)
local Badge = require(ui.components.Badge)
local ActionButton = require(ui.components.ActionButton)
local ItemViewport = require(ui.components.ItemViewport)

local e = React.createElement
local W, H = 392, 682

local function Preview(props)
	local item = props.item
	local slide, animSlide = useTween(0)
	local pop, animPop = useTween(1)
	local flash, animFlash = useTween(1)
	React.useEffect(function()
		animSlide(1, 0.4, Enum.EasingStyle.Quint, Enum.EasingDirection.Out, 0)
	end, {})
	React.useEffect(function()
		animPop(1, 0.3, Enum.EasingStyle.Back, Enum.EasingDirection.Out, 0.96)
		animFlash(1, 0.35, Enum.EasingStyle.Quad, Enum.EasingDirection.Out, 0.55)
	end, { item and item.kind, item and item.id })

	if not item then
		return nil
	end
	local rc = Style.RarityColor(item.rarity)
	local fade = props.fade
	local groupT = fade and React.joinBindings({ s = slide, f = fade }):map(function(v)
		return 1 - math.clamp(v.s, 0, 1) * v.f
	end) or slide:map(function(s)
		return 1 - s
	end)
	local btn = props.button or {}
	return e("CanvasGroup", {
		Size = UDim2.fromOffset(W + 24, H + 24),
		Position = slide:map(function(s)
			return UDim2.fromOffset(30 - 12 - (1 - s) * 40, 118 - 12)
		end),
		BackgroundTransparency = 1,
		GroupTransparency = groupT,
	}, {
		Body = e("Frame", {
			Size = UDim2.fromOffset(W, H),
			Position = UDim2.fromScale(0.5, 0.5),
			AnchorPoint = Vector2.new(0.5, 0.5),
			BackgroundColor3 = Color3.new(1, 1, 1),
		}, {
			Scale = e("UIScale", {
				Scale = React.joinBindings({ s = slide, p = pop }):map(function(v)
					return (0.94 + 0.06 * v.s) * v.p
				end),
			}),
			Corner = e("UICorner", { CornerRadius = UDim.new(0, 24) }),
			Fill = e("UIGradient", { Color = UiTheme.Seq(Style.RarityFill(item.rarity)), Rotation = 90 }),
			Rim = e(RarityFrame, { rarity = item.rarity, thickness = 3 }),
			Dots = e(Dots, { tile = 140, corner = 24, zIndex = 0 }),
			Stage = e("Frame", {
				Size = UDim2.fromOffset(356, 392),
				Position = UDim2.fromOffset(18, 64),
				BackgroundColor3 = UiTheme.Color.InkDeep,
				BackgroundTransparency = 0.72,
				ZIndex = 2,
			}, {
				Corner = e("UICorner", { CornerRadius = UDim.new(0, 20) }),
				Spot = e("Frame", {
					Size = UDim2.fromOffset(300, 300), Position = UDim2.fromOffset(178, 180), AnchorPoint = Vector2.new(0.5, 0.5),
					BackgroundColor3 = Color3.new(1, 1, 1), BackgroundTransparency = 0.82, ZIndex = 1,
				}, { Corner = e("UICorner", { CornerRadius = UDim.new(1, 0) }) }),
				Floor = e("Frame", {
					Size = UDim2.fromOffset(250, 40), Position = UDim2.fromOffset(178, 330), AnchorPoint = Vector2.new(0.5, 0.5),
					BackgroundColor3 = Color3.new(0, 0, 0), BackgroundTransparency = 0.55, ZIndex = 2,
				}, {
					Corner = e("UICorner", { CornerRadius = UDim.new(1, 0) }),
					Soft = e("UIGradient", {
						Transparency = NumberSequence.new({
							NumberSequenceKeypoint.new(0, 1), NumberSequenceKeypoint.new(0.5, 0), NumberSequenceKeypoint.new(1, 1),
						}),
					}),
				}),
				Model = e(ItemViewport, {
					kind = item.kind, id = item.id, glyph = item.name, glyphSize = 100, spin = 22, fill = 0.95,
					needIcon = "KillFxPreview", zIndex = 3,
				}),
				Lock = not item.owned and e("ImageLabel", {
					Image = Style.Lock, BackgroundTransparency = 1, Size = UDim2.fromOffset(64, 64),
					Position = UDim2.fromOffset(344, 12), AnchorPoint = Vector2.new(1, 0), ZIndex = 6,
				}) or nil,
			}),
			Rarity = e("Frame", {
				Size = UDim2.fromOffset(150, 34), Position = UDim2.fromOffset(18, 18),
				BackgroundColor3 = UiTheme.Color.Ink, ZIndex = 5,
			}, {
				Corner = e("UICorner", { CornerRadius = UDim.new(1, 0) }),
				Edge = e(RarityFrame, { rarity = item.rarity, thickness = 2 }),
				Label = e(StrokeText, { text = string.upper(Style.RarityName(item.rarity)), textSize = 20, color = rc, thickness = 1.5 }),
			}),
			Equipped = item.equipped and e(Badge, {
				kind = "tag",
				text = item.slot and ("IN DECK · " .. item.slot) or "EQUIPPED",
				size = UDim2.fromOffset(150, 34),
				position = UDim2.fromOffset(W - 18, 18),
				anchor = Vector2.new(1, 0),
				rotation = 0,
				textSize = 18,
				zIndex = 6,
			}) or nil,
			Name = e(StrokeText, {
				text = item.name, textSize = 40, scaled = true, minSize = 24, thickness = 3,
				size = UDim2.fromOffset(356, 48), position = UDim2.fromOffset(18, 466), zIndex = 5,
			}),
			Sub = e(StrokeText, {
				text = item.sub, textSize = 22, color = UiTheme.Text.Muted, thickness = 2,
				size = UDim2.fromOffset(356, 28), position = UDim2.fromOffset(18, 512), zIndex = 5,
			}),
			Desc = e(StrokeText, {
				text = item.desc or "", textSize = 18, scaled = true, minSize = 11, thickness = 1.5, wrapped = true,
				size = UDim2.fromOffset(340, 58), position = UDim2.fromOffset(26, 541), zIndex = 5,
			}),
			Button = e(ActionButton, {
				look = btn.look or "equip",
				text = btn.text,
				size = UDim2.fromOffset(300, 62),
				position = UDim2.fromOffset(W / 2, 635),
				textSize = 32,
				corner = 16,
				shine = true,
				disabled = btn.disabled,
				onActivated = btn.onActivated,
				zIndex = 6,
			}),
			Shine = e(Shine, { corner = 24, half = UiTheme.ShineCfg.HalfCard, index = 1, pause = 1, zIndex = 8 }),
			Flash = e("Frame", {
				Size = UDim2.fromScale(1, 1), BackgroundColor3 = Color3.new(1, 1, 1), BackgroundTransparency = flash,
				ZIndex = 9, Interactable = false,
			}, { Corner = e("UICorner", { CornerRadius = UDim.new(0, 24) }) }),
		}),
	})
end

return Preview
