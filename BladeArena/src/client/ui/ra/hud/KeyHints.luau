--!strict
-- RA C9: подсказки клавиш снизу слева — чипы #1A1C22 h38 (UICorner 8, шаг 8): keycap + подпись 16.
-- Slide · Aim · Reload · Inspect · Pose · Loadout. Пока зажат прицел — чип Aim золотой (рамка #FFD84A + фон).
-- Скрываются при смерти и при Tab (решает HudRoot). На телефоне не рисуются (там кнопки).

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local React = require(ReplicatedStorage:WaitForChild("Packages").React)

local Kit = require(script.Parent.Parent.kit)
local HudKit = require(script.Parent.HudKit)
local SettingsBridge = require(script.Parent.Parent.settings.Bridge)

local e = React.createElement
local C = HudKit.C

-- bind — действие из настроек (Settings → Keybinds): на чипе первая назначенная клавиша
local HINTS = {
	{ key = "C", label = "Slide", bind = "Slide" },
	{ key = "RMB", label = "Aim", action = "aim", bind = "Aim" },
	{ key = "R", label = "Reload", action = "reload", bind = "Reload" },
	{ key = "F", label = "Inspect", bind = "Inspect" },
	{ key = "V", label = "Pose" },
	{ key = "B", label = "Loadout", bind = "Loadout" },
}
local SHORT = { ["Mouse 1"] = "LMB", ["Mouse 2"] = "RMB", ["Mouse 3"] = "MMB" }

export type Props = { aiming: boolean, reloading: boolean, position: UDim2 }

local function KeyHints(props: Props)
	local _ = SettingsBridge.useBindsRev()
	local chips: { [string]: any } = {
		L = e("UIListLayout", {
			FillDirection = Enum.FillDirection.Horizontal,
			VerticalAlignment = Enum.VerticalAlignment.Center,
			Padding = UDim.new(0, 8),
			SortOrder = Enum.SortOrder.LayoutOrder,
		}),
	}
	for i, h in HINTS do
		local active = (h.action == "aim" and props.aiming) or (h.action == "reload" and props.reloading)
		chips["h" .. i] = e("Frame", {
			Size = UDim2.fromOffset(0, 40), -- RA: 3,7 % высоты экрана
			AutomaticSize = Enum.AutomaticSize.X,
			BackgroundColor3 = if active then Color3.fromHex("#5A4A12") else C.chip,
			BackgroundTransparency = if active then 0.05 else 0.12,
			BorderSizePixel = 0,
			LayoutOrder = i,
		}, {
			Corner = e("UICorner", { CornerRadius = UDim.new(0, 8) }),
			Stroke = if active then e("UIStroke", { Color = C.gold, Thickness = 2, ApplyStrokeMode = Enum.ApplyStrokeMode.Border }) else nil,
			Pad = e("UIPadding", { PaddingLeft = UDim.new(0, 6), PaddingRight = UDim.new(0, 12) }),
			L = e("UIListLayout", {
				FillDirection = Enum.FillDirection.Horizontal,
				VerticalAlignment = Enum.VerticalAlignment.Center,
				Padding = UDim.new(0, 8),
				SortOrder = Enum.SortOrder.LayoutOrder,
			}),
			K = e(Kit.KeyHint, { label = (function()
				if not h.bind then
					return h.key
				end
				local l = SettingsBridge.keyLabel(h.bind, h.key)
				return SHORT[l] or l
			end)(), height = 30, textSize = 15, layoutOrder = 1 }),
			T = e(HudKit.Text, {
				text = h.label,
				size = 18,
				color = if active then C.gold else C.white,
				order = 2,
			}),
		})
	end
	return e("Frame", {
		Name = "KeyHints",
		AnchorPoint = Vector2.new(0, 1),
		Position = props.position,
		Size = UDim2.fromOffset(0, 40),
		AutomaticSize = Enum.AutomaticSize.X,
		BackgroundTransparency = 1,
	}, chips)
end

return KeyHints
