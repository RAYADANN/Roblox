--!strict
-- A5. «Сочная» кнопка RA: корпус-градиент, блик 40 % сверху, диагональные полосы (shine),
-- нижняя губа 5 px, обводка 2 px цвета губы. Состояния: hover 1,04 (+8 % яркости, 0,10 Quad Out),
-- press −4 px и 0,95 (0,06 Quad Out), release 0,12 Back Out, disabled (серый + замок), selected.

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local React = require(ReplicatedStorage:WaitForChild("Packages").React)

local Tokens = require(script.Parent.Tokens)
local Motion = require(script.Parent.Motion)
local Sfx = require(script.Parent.Sfx)
local Scroll = require(script.Parent.Scroll)

local e = React.createElement

export type Variant = "green" | "blue" | "yellow" | "red" | "orange" | "grey" | "disabled" | "white"

export type Props = {
	variant: Variant?,
	size: Vector2,
	text: string?,
	textSize: number?,
	icon: string?,
	iconSize: number?,
	iconRight: boolean?,
	shine: boolean?,
	sweep: boolean?, -- блик-свип (2 белые косые полосы слева направо) на hover; nil — авто: green/blue/yellow высотой ≥ 56
	idleSweep: number?, -- период идл-блика, с (только главная кнопка экрана, напр. PLAY ≈ 3)
	sfx: (string | boolean)?, -- звук клика: nil — ui_click, false — без звука, строка — eventId из SoundDatabase
	hoverScale: number?, -- увеличение на hover (по умолчанию 1,04 — таблица D)
	disabled: boolean?,
	locked: boolean?,
	lip: number?,
	radius: number?,
	textXAlign: Enum.TextXAlignment?,
	onClick: (() -> ())?,
	position: UDim2?,
	anchorPoint: Vector2?,
	layoutOrder: number?,
	zIndex: number?,
	children: any?,
}

-- Две косые полосы блика (широкая + узкая), как в RA; прозрачность 0,2/0,3.
local SWEEP_ROT = 22
local SWEEP_BANDS = NumberSequence.new({
	NumberSequenceKeypoint.new(0, 1),
	NumberSequenceKeypoint.new(0.36, 1),
	NumberSequenceKeypoint.new(0.375, 0.2),
	NumberSequenceKeypoint.new(0.46, 0.2),
	NumberSequenceKeypoint.new(0.475, 1),
	NumberSequenceKeypoint.new(0.505, 1),
	NumberSequenceKeypoint.new(0.515, 0.3),
	NumberSequenceKeypoint.new(0.55, 0.3),
	NumberSequenceKeypoint.new(0.56, 1),
	NumberSequenceKeypoint.new(1, 1),
})

-- ui-fix4: смена варианта (×1 grey → yellow, EQUIP → EQUIPPED, доступно → недоступно) — цвета корпуса, губы,
-- блика, текста и обводки текста перетекают за Motion.D.color вместо мгновенной подмены.
local KEYS = { "top", "mid", "bot", "lip", "text" }
local function snapshot(st: any, sk: number): any
	return { top = st.top, mid = st.mid, bot = st.bot, lip = st.lip, text = st.text, sk = sk }
end
local function useStyleBlend(st: any): (string) -> any
	local sk = if st.stroke then 0 else 1
	local fromRef = React.useRef(snapshot(st, sk))
	local toRef = React.useRef(snapshot(st, sk))
	local curStyle = React.useRef(st)
	local t, tm = Motion.useMotor(1)
	React.useEffect(function()
		if curStyle.current == st then
			return
		end
		curStyle.current = st
		local a = math.clamp(t:getValue(), 0, 1)
		local f, to = fromRef.current, toRef.current
		local now: any = { sk = f.sk + (to.sk - f.sk) * a }
		for _, k in KEYS do
			now[k] = (f[k] :: Color3):Lerp(to[k], a)
		end
		fromRef.current = now
		toRef.current = snapshot(st, sk)
		Motion.fromTo(tm, 0, 1, Motion.D.color)
	end, { st })
	return function(key: string): any
		return t:map(function(v: number): any
			local f, to = fromRef.current, toRef.current
			if key == "sk" then
				return f.sk + (to.sk - f.sk) * v
			elseif key == "grad" then
				return ColorSequence.new({
					ColorSequenceKeypoint.new(0, (f.mid :: Color3):Lerp(to.mid, v)),
					ColorSequenceKeypoint.new(1, (f.bot :: Color3):Lerp(to.bot, v)),
				})
			end
			return (f[key] :: Color3):Lerp(to[key], v)
		end)
	end
end

local function Button(props: Props)
	local variant: string = if props.disabled then "disabled" else (props.variant or "green")
	local st = Tokens.Button[variant]
	local col = useStyleBlend(st)
	local W, H = props.size.X, props.size.Y
	local lip = props.lip or (if H >= 56 then 5 else 4)
	local radius = props.radius or Tokens.R.button
	local bodyH = H - lip

	local scale, scaleM = Motion.useMotor(1)
	local push, pushM = Motion.useMotor(0)
	local hover, hoverM = Motion.useMotor(0)
	local hovering = React.useRef(false)
	local pressing = React.useRef(false)
	local interactive = not props.disabled
	local hoverScale = props.hoverScale or 1.04
	-- Блик-свип: общий для всех «больших» кнопок кита (green/blue/yellow) — как у Play в RA.
	local big = if props.sweep ~= nil
		then props.sweep
		else (variant == "green" or variant == "blue" or variant == "yellow") and H >= 56
	local sweep, sweepM = Motion.useMotor(1)
	local function runSweep()
		if big then
			Motion.fromTo(sweepM, 0, 1, Motion.D.sweep, Enum.EasingStyle.Quad, Enum.EasingDirection.InOut)
		end
	end
	React.useEffect(function()
		if not (big and props.idleSweep) then
			return nil
		end
		local alive = true
		local period = props.idleSweep :: number
		task.spawn(function()
			task.wait(0.8)
			while alive do
				if not pressing.current then
					runSweep()
				end
				task.wait(period)
			end
		end)
		return function()
			alive = false
		end
	end, { big, props.idleSweep } :: { any })

	local function onEnter()
		hovering.current = true
		if not interactive then
			return
		end
		Motion.hover(scaleM, hoverScale)
		Motion.to(hoverM, 1, Motion.D.hover)
		Sfx.hover()
		runSweep()
	end
	local function onLeave()
		hovering.current = false
		pressing.current = false
		Motion.release(scaleM, 1)
		Motion.release(pushM, 0)
		Motion.to(hoverM, 0, Motion.D.hover)
	end
	local function onDown()
		if not interactive then
			return
		end
		pressing.current = true
		Motion.press(scaleM, 0.95)
		Motion.press(pushM, 1)
	end
	local function onUp()
		if not pressing.current then
			return
		end
		pressing.current = false
		Motion.release(scaleM, if hovering.current then hoverScale else 1)
		Motion.release(pushM, 0)
	end

	local textSize = props.textSize or math.floor(math.clamp(bodyH * 0.5, 14, 44))
	local iconSize = props.iconSize or math.floor(bodyH * 0.78)

	local content: { [string]: any } = {
		List = e("UIListLayout", {
			FillDirection = Enum.FillDirection.Horizontal,
			HorizontalAlignment = if props.textXAlign == Enum.TextXAlignment.Left then Enum.HorizontalAlignment.Left else Enum.HorizontalAlignment.Center,
			VerticalAlignment = Enum.VerticalAlignment.Center,
			Padding = UDim.new(0, math.floor(textSize * 0.3)),
			SortOrder = Enum.SortOrder.LayoutOrder,
		}),
	}
	if props.textXAlign == Enum.TextXAlignment.Left then
		content.Pad = e("UIPadding", { PaddingLeft = UDim.new(0, 20) })
	end
	if props.icon then
		content.Icon = e("ImageLabel", {
			LayoutOrder = if props.iconRight then 2 else 0,
			Size = UDim2.fromOffset(iconSize, iconSize),
			BackgroundTransparency = 1,
			Image = props.icon,
			ScaleType = Enum.ScaleType.Fit,
			ImageColor3 = if props.disabled then Color3.fromRGB(170, 170, 170) else Color3.new(1, 1, 1),
		})
	end
	if props.text and props.text ~= "" then
		content.Label = e("TextLabel", {
			LayoutOrder = 1,
			AutomaticSize = Enum.AutomaticSize.X,
			Size = UDim2.fromOffset(0, bodyH),
			BackgroundTransparency = 1,
			FontFace = Tokens.Font.ExtraBold,
			Text = props.text,
			TextSize = textSize,
			TextColor3 = col("text"),
		}, {
			-- обводка есть всегда, у вариантов без неё прозрачна — появляется/гаснет плавно при смене варианта
			Stroke = e("UIStroke", { Color = col("lip"), Transparency = col("sk"), Thickness = if textSize >= 30 then 3 else 2, LineJoinMode = Enum.LineJoinMode.Round }),
		})
	end

	return e("Frame", {
		Name = "RAButton",
		Size = UDim2.fromOffset(W, H),
		Position = props.position,
		AnchorPoint = props.anchorPoint,
		BackgroundTransparency = 1,
		LayoutOrder = props.layoutOrder,
		ZIndex = props.zIndex,
	}, {
		Hit = e("TextButton", {
			AnchorPoint = Vector2.new(0.5, 0.5),
			Position = UDim2.fromScale(0.5, 0.5),
			Size = UDim2.fromScale(1, 1),
			BackgroundTransparency = 1,
			Text = "",
			AutoButtonColor = false,
			Selectable = interactive,
			[React.Event.MouseEnter] = onEnter,
			[React.Event.MouseLeave] = onLeave,
			[React.Event.InputBegan] = function(_, input: InputObject)
				if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
					onDown()
				end
			end,
			[React.Event.InputEnded] = function(_, input: InputObject)
				if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
					onUp()
				end
			end,
			[React.Event.Activated] = function()
				if Scroll.clickBlocked() then
					return -- ui-fix4: отпускание после перетаскивания ленты — не клик
				end
				if interactive and props.onClick then
					if props.sfx ~= false then
						Sfx.play(if type(props.sfx) == "string" then props.sfx else "ui_click")
					end
					props.onClick()
				end
			end,
		}, {
			Scale = e("UIScale", { Scale = scale }),
			-- нижняя губа (толщина)
			Lip = e("Frame", {
				Position = UDim2.fromOffset(0, lip),
				Size = UDim2.fromOffset(W, bodyH),
				BackgroundColor3 = col("lip"),
				BorderSizePixel = 0,
			}, {
				Corner = e("UICorner", { CornerRadius = UDim.new(0, radius) }),
				Stroke = e("UIStroke", { Color = col("lip"), Thickness = 2 }),
			}),
			Lock = if props.locked
				then e("ImageLabel", {
					AnchorPoint = Vector2.new(0.5, 0.5),
					Position = UDim2.new(1, -8, 0, 8),
					Size = UDim2.fromOffset(math.floor(bodyH * 0.46), math.floor(bodyH * 0.46)),
					BackgroundTransparency = 1,
					Image = Tokens.Icon.lock,
					ZIndex = 6,
				})
				else nil,
			Body = e("Frame", {
				Position = push:map(function(p: number)
					return UDim2.fromOffset(0, math.floor(p * (lip - 1) + 0.5))
				end),
				Size = UDim2.fromOffset(W, bodyH),
				BackgroundColor3 = Color3.new(1, 1, 1),
				BorderSizePixel = 0,
				-- ui-fix3 23.11: корпус больше не обрезает детей (резал бейдж в углу кнопки, Ranked → Play); обрезка — только у блика
			}, {
				Corner = e("UICorner", { CornerRadius = UDim.new(0, radius) }),
				Grad = e("UIGradient", {
					Rotation = 90,
					Color = col("grad"),
				}),
				Stroke = e("UIStroke", { Color = col("lip"), Thickness = 2 }),
				-- верхний блик (40 % высоты, вписан в корпус)
				Gloss = e("Frame", {
					Position = UDim2.fromOffset(3, 3),
					Size = UDim2.new(1, -6, 0.42, 0),
					BackgroundColor3 = col("top"),
					BackgroundTransparency = 0.08,
					BorderSizePixel = 0,
					ZIndex = 1,
				}, {
					Corner = e("UICorner", { CornerRadius = UDim.new(0, math.max(radius - 3, 4)) }),
					Grad = e("UIGradient", {
						Rotation = 90,
						Transparency = NumberSequence.new({
							NumberSequenceKeypoint.new(0, 0.05),
							NumberSequenceKeypoint.new(0.75, 0.25),
							NumberSequenceKeypoint.new(1, 0.55),
						}),
					}),
				}),
				-- 2 диагональные полосы справа (крупные кнопки)
				Shine = if props.shine
					then e("Frame", {
						Size = UDim2.fromScale(1, 1),
						BackgroundTransparency = 1,
						ClipsDescendants = true,
						ZIndex = 2,
					}, {
						Img = e("ImageLabel", {
							AnchorPoint = Vector2.new(1, 0),
							Position = UDim2.new(1, -2, 0, 0),
							Size = UDim2.fromOffset(bodyH * 2, bodyH),
							BackgroundTransparency = 1,
							Image = Tokens.Tex.btnShine,
							ImageTransparency = 0.25,
							ZIndex = 2,
						}),
					})
					else nil,
				-- блик-свип: белая плашка по форме корпуса, UIGradient оставляет 2 косые полосы и едет слева направо
				Sweep = if big
					then e("Frame", {
						Size = UDim2.fromScale(1, 1),
						BackgroundColor3 = Color3.new(1, 1, 1),
						BorderSizePixel = 0,
						Visible = sweep:map(function(v: number)
							return v > 0.001 and v < 0.999
						end),
						ZIndex = 5,
					}, {
						Corner = e("UICorner", { CornerRadius = UDim.new(0, radius) }),
						Grad = e("UIGradient", {
							Rotation = SWEEP_ROT,
							Transparency = SWEEP_BANDS,
							Offset = sweep:map(function(v: number)
								return Vector2.new(-1.25 + 2.5 * v, 0)
							end),
						}),
					})
					else nil,
				-- подсветка hover (+8 %)
				Hover = e("Frame", {
					Size = UDim2.fromScale(1, 1),
					BackgroundColor3 = Color3.new(1, 1, 1),
					BackgroundTransparency = hover:map(function(h: number)
						return 1 - 0.08 * h
					end),
					BorderSizePixel = 0,
					ZIndex = 4,
				}, { Corner = e("UICorner", { CornerRadius = UDim.new(0, radius) }) }),
				Content = e("Frame", {
					Size = UDim2.fromScale(1, 1),
					BackgroundTransparency = 1,
					ZIndex = 3,
				}, content),
				Extra = if props.children then e(React.Fragment, nil, props.children) else nil,
			}),
		}),
	})
end

return Button
