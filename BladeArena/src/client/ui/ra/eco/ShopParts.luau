--!strict
-- Этап 5 UI: детали карточек магазина (RA B7, скрины 14–19): фон-арт редкости (градиент + лучи + свечение +
-- белая внутренняя рамка), угловая лента редкости, «ушко» на верхней кромке (MOST BOUGHT / NEW / SAVE %),
-- наклейка под наклоном (BEST VALUE), белый чип, цена R$ (зелёная) + подарок (синяя), чип содержимого.

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local React = require(ReplicatedStorage:WaitForChild("Packages").React)

local Kit = require(script.Parent.Parent.kit)
local T = Kit.Tokens
local M = Kit.Motion
local EcoData = require(script.Parent.EcoData)
local Fx = require(script.Parent.Fx)
local Txt = require(script.Parent.Parent.lobby.parts.Txt)
local e = React.createElement

local P = {}

-- Фон карточки: цвета (верх → низ), лучи, свечение, белая внутренняя рамка (отступ 8), рамка редкости.
function P.CardBg(p: { top: Color3, bot: Color3, frame: Color3?, rainbow: boolean?, rays: boolean?, raysAt: UDim2?, inner: boolean?, hover: any? })
	local spin = React.useRef(nil)
	local _ = spin
	return e(React.Fragment, nil, {
		Bg = e("Frame", { Size = UDim2.fromScale(1, 1), BackgroundColor3 = Color3.new(1, 1, 1), BorderSizePixel = 0, ZIndex = 0 }, {
			C = e("UICorner", { CornerRadius = UDim.new(0, 14) }),
			G = e("UIGradient", { Rotation = 90, Color = ColorSequence.new(p.top, p.bot) }),
			Clip = e("Frame", { Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1, ClipsDescendants = true }, {
				Rays = if p.rays ~= false then e(Fx.Rays, { color = p.top:Lerp(Color3.new(1, 1, 1), 0.35), size = 1400, position = p.raysAt or UDim2.fromScale(0.65, 0.45), spin = 2, transparency = 0.82 }) else nil,
				Glow = e(Fx.Glow, { color = p.top:Lerp(Color3.new(1, 1, 1), 0.5), size = 700, position = p.raysAt or UDim2.fromScale(0.65, 0.45), transparency = 0.6 }),
			}),
		}),
		Inner = if p.inner ~= false
			then e("Frame", { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.new(1, -16, 1, -16), BackgroundTransparency = 1, ZIndex = 1 }, {
				C = e("UICorner", { CornerRadius = UDim.new(0, 10) }),
				S = e("UIStroke", { Color = T.C.white, Thickness = 2, Transparency = 0.25 }),
			})
			else nil,
		Frame = e("Frame", { Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1, ZIndex = 1 }, {
			C = e("UICorner", { CornerRadius = UDim.new(0, 14) }),
			S = e("UIStroke", {
				Color = if p.rainbow then T.C.white else (p.frame or p.top),
				Thickness = 4,
				ApplyStrokeMode = Enum.ApplyStrokeMode.Border,
			}, { G = if p.rainbow then e("UIGradient", { Color = T.Rainbow }) else nil }),
		}),
	})
end

-- Угловая диагональная лента (справа сверху): «MYTHIC», «FOREVER».
function P.Ribbon(p: { text: string, color: Color3, textColor: Color3? })
	return e("Frame", { Name = "Ribbon", Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1, ClipsDescendants = true, ZIndex = 4 }, {
		C = e("UICorner", { CornerRadius = UDim.new(0, 14) }),
		Band = e("Frame", {
			AnchorPoint = Vector2.new(0.5, 0.5),
			Position = UDim2.new(1, -52, 0, 52),
			Size = UDim2.fromOffset(240, 34),
			Rotation = 45,
			BackgroundColor3 = p.color,
			BorderSizePixel = 0,
			ZIndex = 4,
		}, {
			S = e("UIStroke", { Color = Color3.new(1, 1, 1), Thickness = 2, Transparency = 0.3, ApplyStrokeMode = Enum.ApplyStrokeMode.Border }),
			T = e(Txt.T, { text = T.spaced(p.text), size = 15, color = p.textColor or T.C.white, box = UDim2.fromScale(1, 1), z = 5 }),
		}),
	})
end

-- «Ушко» на верхней кромке: MOST BOUGHT (золото, тёмный текст), NEW (красное), SAVE 24% (зелёное). tilt — наклейка.
function P.Ear(p: { text: string, kind: string, position: UDim2, anchor: Vector2?, tilt: number?, size: number? })
	local st = if p.kind == "gold" then Kit.Tokens.Button.yellow elseif p.kind == "green" then Kit.Tokens.Button.green else Kit.Tokens.Button.red
	local ts = p.size or 22
	local pop, popM = M.useMotor(0)
	React.useEffect(function()
		local th = task.delay(0.25 + math.random() * 0.2, function()
			M.springFrom(popM, 0.6, 1, "pop")
		end)
		return function()
			pcall(task.cancel, th)
		end
	end, {})
	return e("Frame", {
		Name = "Ear",
		AnchorPoint = p.anchor or Vector2.new(0, 0.5),
		Position = p.position,
		Size = UDim2.fromOffset(0, ts + 18),
		AutomaticSize = Enum.AutomaticSize.X,
		BackgroundColor3 = st.mid,
		BorderSizePixel = 0,
		Rotation = p.tilt or 0,
		ZIndex = 6,
	}, {
		Sc = e("UIScale", { Scale = pop }),
		C = e("UICorner", { CornerRadius = UDim.new(0, 8) }),
		G = e("UIGradient", { Rotation = 90, Color = ColorSequence.new(st.top, st.bot) }),
		S = e("UIStroke", { Color = st.lip, Thickness = 2, ApplyStrokeMode = Enum.ApplyStrokeMode.Border }),
		Pad = e("UIPadding", { PaddingLeft = UDim.new(0, 20), PaddingRight = UDim.new(0, 20) }),
		T = e("TextLabel", {
			Size = UDim2.new(0, 0, 1, 0),
			AutomaticSize = Enum.AutomaticSize.X,
			BackgroundTransparency = 1,
			FontFace = T.Font.ExtraBold,
			Text = p.text,
			TextSize = ts,
			TextColor3 = st.text,
			ZIndex = 7,
		}, { S = if st.stroke then e("UIStroke", { Color = st.lip, Thickness = 2 }) else nil }),
	})
end

-- Белый чип («5 CASES», «MATCHING PAIR») и чип содержимого (иконка + текст на белом).
function P.Chip(p: { text: string, color: Color3?, icon: string?, position: UDim2?, order: number?, size: number? })
	local ts = p.size or 18
	return e("Frame", {
		Name = "Chip",
		Position = p.position,
		Size = UDim2.fromOffset(0, ts + 16),
		AutomaticSize = Enum.AutomaticSize.X,
		BackgroundColor3 = T.C.white,
		BorderSizePixel = 0,
		LayoutOrder = p.order,
		ZIndex = 5,
	}, {
		C = e("UICorner", { CornerRadius = UDim.new(0, if p.icon then 999 else 6) }),
		Pad = e("UIPadding", { PaddingLeft = UDim.new(0, if p.icon then 6 else 12), PaddingRight = UDim.new(0, 12) }),
		L = e("UIListLayout", { FillDirection = Enum.FillDirection.Horizontal, VerticalAlignment = Enum.VerticalAlignment.Center, Padding = UDim.new(0, 6), SortOrder = Enum.SortOrder.LayoutOrder }),
		I = if p.icon then e("ImageLabel", { Size = UDim2.fromOffset(ts + 12, ts + 12), BackgroundTransparency = 1, Image = p.icon, LayoutOrder = 1, ZIndex = 6 }) else nil,
		T = e(Txt.T, { text = p.text, size = ts, color = p.color or T.C.textDark, order = 2, z = 6 }),
	})
end

-- Цена R$ (зелёная) + подарок (синяя). owned — серая «OWNED» без подарка.
function P.Price(p: { robux: number, onBuy: () -> (), onGift: (() -> ())?, owned: boolean?, width: number?, height: number?, giftFirst: boolean?, position: UDim2?, anchor: Vector2? })
	local h = p.height or 70
	local w = p.width or 200
	return e("Frame", {
		Name = "Price",
		AnchorPoint = p.anchor,
		Position = p.position,
		Size = UDim2.fromOffset(w + (if p.onGift and not p.owned then h + 10 else 0), h + 6),
		BackgroundTransparency = 1,
		ZIndex = 6,
	}, {
		L = e("UIListLayout", { FillDirection = Enum.FillDirection.Horizontal, VerticalAlignment = Enum.VerticalAlignment.Center, HorizontalAlignment = Enum.HorizontalAlignment.Center, Padding = UDim.new(0, 10), SortOrder = Enum.SortOrder.LayoutOrder }),
		Buy = e(Kit.Button, {
			variant = if p.owned then "grey" else "green",
			disabled = p.owned,
			size = Vector2.new(w, h),
			icon = if p.owned then nil else EcoData.Icon.robux,
			iconSize = math.floor(h * 0.48),
			text = if p.owned then EcoData.Text.owned else T.comma(p.robux),
			textSize = math.floor(h * 0.5),
			layoutOrder = if p.giftFirst then 2 else 1,
			onClick = p.onBuy,
		}),
		Gift = if p.onGift and not p.owned
			then e(Kit.Button, {
				variant = "blue",
				size = Vector2.new(h, h),
				icon = EcoData.Icon.gift,
				iconSize = math.floor(h * 0.78),
				layoutOrder = if p.giftFirst then 1 else 2,
				onClick = p.onGift,
			})
			else nil,
	})
end

return P
