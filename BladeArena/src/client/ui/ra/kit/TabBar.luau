--!strict
-- B0/B4/B8. Вкладки RA: [Q] … [E]; вкладка с 3D-иконкой, вылезающей за верх слева;
-- неактивная #111318, активная белая + тёмный текст + зелёная полоска 40×4 снизу.
-- Переключение: пилюля-индикатор переезжает (см. Tabs ниже). Q/E листают (bindKeys).

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local UserInputService = game:GetService("UserInputService")
local React = require(ReplicatedStorage:WaitForChild("Packages").React)

local Tokens = require(script.Parent.Tokens)
local Motion = require(script.Parent.Motion)
local KeyHint = require(script.Parent.KeyHint)
local Sfx = require(script.Parent.Sfx)
local e = React.createElement

export type Tab = { id: string, label: string, icon: string? }

export type Props = {
	tabs: { Tab },
	active: string,
	onChange: (id: string) -> (),
	tabSize: Vector2?,
	textSize: number?,
	iconSize: number?,
	bindKeys: boolean?,
	position: UDim2?,
	anchorPoint: Vector2?,
	gap: number?,
	hideKeys: boolean?,
}

-- Motion (ui-polish 22.11): белая подложка активной вкладки + зелёная полоска — ОДНА пилюля, которая переезжает к новой
-- вкладке (Quint Out, Motion.D.tabSlide) и на полпути слегка тянется; цвет текста каждой вкладки перетекает по тому,
-- насколько пилюля её накрывает. Слои: Bg (тёмные подложки, hover) → Pill → Fg (иконка, текст, хит-зоны).

type TabItemProps = {
	tab: Tab,
	i: number,
	pos: any, -- binding: дробный индекс пилюли (0-based)
	x: number,
	size: Vector2,
	textSize: number,
	iconSize: number,
	onClick: () -> (),
	hov: any,
	sc: any,
}

local function cover(pos: number, i: number): number
	return math.clamp(1 - math.abs(pos - (i - 1)), 0, 1)
end

-- Нижний слой: тёмная подложка вкладки (hover светлее), обводка гаснет под пилюлей.
local function TabBg(p: TabItemProps)
	local bgFrom = Tokens.C.tabIdle
	local bgHover = Color3.fromHex("#1C1F27")
	return e("Frame", {
		Name = "Bg_" .. p.tab.id,
		Position = UDim2.fromOffset(p.x, 0),
		Size = UDim2.fromOffset(p.size.X, p.size.Y),
		BackgroundColor3 = p.hov.binding:map(function(h: number)
			return bgFrom:Lerp(bgHover, h)
		end),
		BackgroundTransparency = 0.1,
		BorderSizePixel = 0,
	}, {
		Scale = e("UIScale", { Scale = p.sc.binding }),
		Corner = e("UICorner", { CornerRadius = UDim.new(0, Tokens.R.tab) }),
		Stroke = e("UIStroke", {
			Color = Tokens.C.tabIdleStroke,
			Thickness = 1,
			Transparency = p.pos:map(function(v: number)
				return cover(v, p.i)
			end),
		}),
	})
end

-- Верхний слой: иконка, подпись, хит-зоны (вся вкладка + выступающая 3D-иконка; одно hover-состояние).
local function TabFg(p: TabItemProps)
	local W, H = p.size.X, p.size.Y
	local hasIcon = p.tab.icon ~= nil
	local textLeft = if hasIcon then math.floor(p.iconSize * 0.62) else 0
	local over = React.useRef(0)
	local function sync()
		if over.current > 0 then
			Motion.to(p.hov.motor, 1, Motion.D.hover)
		else
			Motion.to(p.hov.motor, 0, Motion.D.hover)
			Motion.release(p.sc.motor, 1)
		end
	end
	local handlers = {
		[React.Event.MouseEnter] = function()
			over.current += 1
			Sfx.hover()
			sync()
		end,
		[React.Event.MouseLeave] = function()
			over.current = math.max(0, over.current - 1)
			task.defer(sync)
		end,
		[React.Event.MouseButton1Down] = function()
			Motion.press(p.sc.motor, 0.95)
		end,
		[React.Event.MouseButton1Up] = function()
			Motion.release(p.sc.motor, 1)
		end,
		[React.Event.Activated] = p.onClick,
	}
	local iconHit: any = nil
	if hasIcon then
		local hp: { [any]: any } = {
			Name = "IconHit",
			Position = UDim2.fromOffset(-math.floor(p.iconSize * 0.08), -math.floor(p.iconSize * 0.42)),
			Size = UDim2.fromOffset(p.iconSize, math.floor(p.iconSize * 0.42)),
			BackgroundTransparency = 1,
			Text = "",
			AutoButtonColor = false,
			ZIndex = 4,
		}
		for k, v in handlers do
			hp[k] = v
		end
		iconHit = e("TextButton", hp)
	end
	local rootProps: { [any]: any } = {
		Name = "Tab_" .. p.tab.id,
		Position = UDim2.fromOffset(p.x, 0),
		Size = UDim2.fromOffset(W, H),
		BackgroundTransparency = 1,
		Text = "",
		AutoButtonColor = false,
	}
	for k, v in handlers do
		rootProps[k] = v
	end
	return e("TextButton", rootProps, {
		IconHit = iconHit,
		Inner = e("Frame", { Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1 }, {
			Scale = e("UIScale", { Scale = p.sc.binding }),
			Icon = if hasIcon
				then e("ImageLabel", {
					Position = UDim2.fromOffset(-math.floor(p.iconSize * 0.08), -math.floor(p.iconSize * 0.42)),
					Size = UDim2.fromOffset(p.iconSize, p.iconSize),
					BackgroundTransparency = 1,
					Image = p.tab.icon,
					ZIndex = 3,
				})
				else nil,
			Label = e("TextLabel", {
				Position = UDim2.fromOffset(textLeft, 0),
				Size = UDim2.new(1, -textLeft, 1, if hasIcon then 2 else 0),
				BackgroundTransparency = 1,
				FontFace = Tokens.Font.ExtraBold,
				Text = p.tab.label,
				TextSize = p.textSize,
				TextColor3 = p.pos:map(function(v: number)
					return Tokens.C.white:Lerp(Tokens.C.tabActiveText, cover(v, p.i))
				end),
				ZIndex = 2,
			}),
		}),
	})
end

local function useMotorPair(initial: number)
	local b, m = Motion.useMotor(initial)
	return { binding = b, motor = m }
end

-- Пилюля и вкладки (без Q/E): абсолютные позиции, чтобы пилюля знала, куда ехать.
local function Tabs(p: {
	tabs: { Tab },
	idx: number,
	size: Vector2,
	gap: number,
	textSize: number,
	iconSize: number,
	onChange: (id: string) -> (),
	layoutOrder: number,
})
	local pos, posM = Motion.useMotor(p.idx - 1)
	React.useEffect(function()
		Motion.to(posM, p.idx - 1, Motion.D.tabSlide, Motion.Curve.out[1], Motion.Curve.out[2])
	end, { p.idx })
	local W, H, G = p.size.X, p.size.Y, p.gap
	local hovs: { any } = {}
	local scs: { any } = {}
	for i = 1, 12 do -- фиксированное число хуков (вкладок не больше 12)
		hovs[i] = useMotorPair(0)
		scs[i] = useMotorPair(1)
	end
	local bg: { [string]: any } = {}
	local fg: { [string]: any } = {}
	local anyIcon = false
	for i, t in ipairs(p.tabs) do
		if i > 12 then
			break
		end
		anyIcon = anyIcon or t.icon ~= nil
		local ip: TabItemProps = {
			tab = t,
			i = i,
			pos = pos,
			x = (i - 1) * (W + G),
			size = p.size,
			textSize = p.textSize,
			iconSize = p.iconSize,
			hov = hovs[i],
			sc = scs[i],
			onClick = function()
				Sfx.tab()
				p.onChange(t.id)
			end,
		}
		bg["B" .. i] = e(TabBg, ip)
		fg["F" .. i] = e(TabFg, ip)
	end
	local textLeft = if anyIcon then math.floor(p.iconSize * 0.62) else 0
	local n = math.min(#p.tabs, 12)
	return e("Frame", {
		Name = "Tabs",
		Size = UDim2.fromOffset(n * W + (n - 1) * G, H),
		BackgroundTransparency = 1,
		LayoutOrder = p.layoutOrder,
	}, {
		Bg = e("Frame", { Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1, ZIndex = 1 }, bg),
		Pill = e("Frame", {
			Name = "Pill",
			AnchorPoint = Vector2.new(0.5, 0.5),
			Position = pos:map(function(v: number)
				return UDim2.fromOffset(v * (W + G) + W / 2, H / 2)
			end),
			Size = pos:map(function(v: number)
				local frac = v - math.floor(v)
				return UDim2.fromOffset(W * (1 + 0.1 * math.sin(frac * math.pi)), H)
			end),
			BackgroundColor3 = Tokens.C.tabActive,
			BorderSizePixel = 0,
			ZIndex = 2,
		}, {
			Corner = e("UICorner", { CornerRadius = UDim.new(0, Tokens.R.tab) }),
			Bar = e("Frame", {
				AnchorPoint = Vector2.new(0.5, 1),
				Position = UDim2.new(0.5, math.floor(textLeft / 2), 1, -5),
				Size = UDim2.fromOffset(40, 4),
				BackgroundColor3 = Tokens.C.tabBar,
				BorderSizePixel = 0,
			}, { Corner = e("UICorner", { CornerRadius = UDim.new(0.5, 0) }) }),
		}),
		Fg = e("Frame", { Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1, ZIndex = 3 }, fg),
	})
end

local function TabBar(props: Props)
	local size = props.tabSize or Vector2.new(165, 48)
	local idx = 1
	for i, t in ipairs(props.tabs) do
		if t.id == props.active then
			idx = i
		end
	end

	local latest = React.useRef(props)
	latest.current = props
	React.useEffect(function()
		if not props.bindKeys then
			return nil
		end
		local conn = UserInputService.InputBegan:Connect(function(input, gp)
			if gp then
				return
			end
			local p = latest.current
			local cur = 1
			for i, t in ipairs(p.tabs) do
				if t.id == p.active then
					cur = i
				end
			end
			if input.KeyCode == Enum.KeyCode.Q and cur > 1 then
				p.onChange(p.tabs[cur - 1].id)
			elseif input.KeyCode == Enum.KeyCode.E and cur < #p.tabs then
				p.onChange(p.tabs[cur + 1].id)
			end
		end)
		return function()
			conn:Disconnect()
		end
	end, { props.bindKeys })

	local items: { [string]: any } = {
		List = e("UIListLayout", {
			FillDirection = Enum.FillDirection.Horizontal,
			VerticalAlignment = Enum.VerticalAlignment.Center,
			Padding = UDim.new(0, props.gap or 10),
			SortOrder = Enum.SortOrder.LayoutOrder,
		}),
		Q = if props.hideKeys then nil else e(KeyHint, { label = "Q", layoutOrder = 0 }),
		E = if props.hideKeys then nil else e(KeyHint, { label = "E", layoutOrder = #props.tabs + 1 }),
	}
	items.Tabs = e(Tabs, {
		tabs = props.tabs,
		idx = idx,
		size = size,
		gap = props.gap or 10,
		textSize = props.textSize or 17,
		iconSize = props.iconSize or 56,
		onChange = props.onChange,
		layoutOrder = 1,
	})

	return e("Frame", {
		Name = "TabBar",
		AutomaticSize = Enum.AutomaticSize.X,
		Size = UDim2.fromOffset(0, size.Y),
		Position = props.position,
		AnchorPoint = props.anchorPoint,
		BackgroundTransparency = 1,
	}, items)
end

return TabBar
