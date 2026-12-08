--!strict
-- B0. Кнопка нижнего дока: 3D-иконка ≈ 90 выступает над полосой, подпись Bold 16 белая;
-- hover/active — тёмная подложка + зелёная подпись #8EC949 (0,10 Quad Out); бейдж справа сверху.
-- Хит-зона = ВЕСЬ визуальный элемент: TextButton высотой с выступающую иконку (HIT_H), а не только полоса подписи;
-- иконка/тень/подпись — неактивные метки внутри (Active=false), ввод не перехватывают.

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local React = require(ReplicatedStorage:WaitForChild("Packages").React)

local Tokens = require(script.Parent.Tokens)
local Motion = require(script.Parent.Motion)
local Sfx = require(script.Parent.Sfx)
local NotifBadge = require(script.Parent.NotifBadge)
local Button = require(script.Parent.Button)
local e = React.createElement

export type Props = {
	icon: string,
	label: string,
	active: boolean?,
	badge: number?,
	redButton: boolean?, -- «Leave»: красная кнопка с 3D-крестиком вместо иконки
	onClick: (() -> ())?,
	layoutOrder: number?,
}

local ITEM_W, BAR_H, HIT_H = 104, 56, 136 -- полоса подписи 56 + иконка выступает на ~80 вверх

local function DockItem(props: Props)
	local hov, hovM = Motion.useMotor(0)
	local act, actM = Motion.useMotor(if props.active then 1 else 0)
	local sc, scM = Motion.useMotor(1)
	React.useEffect(function()
		Motion.to(actM, if props.active then 1 else 0, Motion.D.hover)
	end, { props.active })
	local both = React.joinBindings({ h = hov, a = act })
	return e("TextButton", {
		Name = "Dock_" .. props.label,
		Size = UDim2.fromOffset(ITEM_W, HIT_H),
		BackgroundTransparency = 1,
		Text = "",
		AutoButtonColor = false,
		LayoutOrder = props.layoutOrder,
		[React.Event.MouseEnter] = function()
			Sfx.hover()
			Motion.to(hovM, 1, Motion.D.hover)
		end,
		[React.Event.MouseLeave] = function()
			Motion.to(hovM, 0, Motion.D.hover)
			Motion.release(scM, 1)
		end,
		[React.Event.MouseButton1Down] = function()
			Motion.press(scM, 0.95)
		end,
		[React.Event.MouseButton1Up] = function()
			Motion.release(scM, 1)
		end,
		[React.Event.Activated] = function()
			if props.onClick then
				Sfx.tab()
				props.onClick()
			end
		end,
	}, {
		Scale = e("UIScale", { Scale = sc }),
		-- визуал как раньше (полоса 104×56 у низа хит-зоны), иконка выступает вверх внутри хит-зоны
		Body = e("Frame", {
			AnchorPoint = Vector2.new(0, 1),
			Position = UDim2.fromScale(0, 1),
			Size = UDim2.fromOffset(ITEM_W, BAR_H),
			BackgroundTransparency = 1,
			Active = false,
		}, {
		Plate = e("Frame", {
			AnchorPoint = Vector2.new(0.5, 1),
			Position = UDim2.new(0.5, 0, 1, -4),
			Size = UDim2.fromOffset(94, 40),
			BackgroundColor3 = Color3.fromHex("#2E323C"),
			BackgroundTransparency = both:map(function(v: any)
				return 1 - 0.6 * math.max(v.h, v.a)
			end),
			BorderSizePixel = 0,
		}, { Corner = e("UICorner", { CornerRadius = UDim.new(0, 8) }) }),
		Shadow = if props.redButton then nil else e("ImageLabel", {
			AnchorPoint = Vector2.new(0.5, 0.5),
			Position = UDim2.new(0.5, 0, 0, -12),
			Size = UDim2.fromOffset(110, 110),
			BackgroundTransparency = 1,
			Image = Tokens.Tex.glow,
			ImageColor3 = Color3.new(0, 0, 0),
			ImageTransparency = 0.55,
		}),
		Red = if props.redButton
			then e(Button, {
				variant = "red",
				size = Vector2.new(60, 58),
				icon = Tokens.Icon.close_x,
				iconSize = 36,
				anchorPoint = Vector2.new(0.5, 1),
				position = UDim2.new(0.5, 0, 0, 20),
				onClick = props.onClick,
			})
			else nil,
		Icon = if props.redButton then nil else e("ImageLabel", {
			AnchorPoint = Vector2.new(0.5, 1),
			Position = UDim2.new(0.5, 0, 0, 24),
			Size = UDim2.fromOffset(84, 84),
			BackgroundTransparency = 1,
			Image = props.icon,
			ZIndex = 2,
		}, {
			Pop = e("UIScale", {
				Scale = hov:map(function(h: number)
					return 1 + 0.08 * h
				end),
			}),
			Badge = if props.badge and props.badge > 0 then e(NotifBadge, { count = props.badge, position = UDim2.new(1, -10, 0, 12) }) else nil,
		}),
		Label = e("TextLabel", {
			AnchorPoint = Vector2.new(0.5, 1),
			Position = UDim2.new(0.5, 0, 1, -8),
			Size = UDim2.fromOffset(110, 26),
			BackgroundTransparency = 1,
			FontFace = Tokens.Font.ExtraBold,
			Text = props.label,
			TextSize = 20, -- RA: прописная подписи 11 px из 1009 (в лобби док ×1,05 → 21)
			TextColor3 = both:map(function(v: any)
				return Tokens.C.white:Lerp(Tokens.C.dockActive, math.max(v.h, v.a))
			end),
			ZIndex = 3,
		}, { Stroke = e("UIStroke", { Color = Tokens.C.outline, Thickness = 1.5, Transparency = 0.3 }) }),
		}),
	})
end

return DockItem
