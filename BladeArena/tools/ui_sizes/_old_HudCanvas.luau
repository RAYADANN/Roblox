--!strict
-- Холст HUD v4: ОДИН адаптивный UI для ПК и телефона. Все элементы в design px 1080p.
-- UIScale = min(w/1920, h/1080) × (TouchBoost на сенсорных экранах), холст = экран / UIScale —
-- края холста всегда совпадают с краями экрана (16:9, 19,5:9, 4:3), элементы держатся якорями к краям/центру.
-- Ширина/высота холста и масштаб отдаются потомкам через props (render-функция).

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")
local GuiService = game:GetService("GuiService")
local React = require(ReplicatedStorage:WaitForChild("Packages").React)
local e = React.createElement

local REF = Vector2.new(1920, 1080)
local TOUCH_BOOST = 1.4 -- телефон: физически маленький экран — всё крупнее (без отдельной раскладки)

export type Metrics = {
	w: number, -- ширина холста, design px
	h: number,
	scale: number,
	touch: boolean,
	topbarX: number, -- design px: правый край кнопок Roblox слева сверху
	topbarY: number, -- design px: центр полосы кнопок Roblox по высоте
}

local function compute(touch: boolean, area: GuiObject?): Metrics
	-- область ScreenGui (AbsoluteSize), а не Camera.ViewportSize: на телефоне/в эмуляторе они расходятся,
	-- и холст «уплывал влево» (ui-polish 22.11). Камера — запасной вариант до первого кадра.
	local vp = if area and area.AbsoluteSize.X > 2 and area.AbsoluteSize.Y > 2 then area.AbsoluteSize else nil
	if not vp then
		local cam = Workspace.CurrentCamera
		vp = if cam then cam.ViewportSize else REF
	end
	if vp.X < 2 or vp.Y < 2 then
		vp = REF
	end
	local s = math.min(vp.X / REF.X, vp.Y / REF.Y) * (if touch then TOUCH_BOOST else 1)
	local inset = GuiService.TopbarInset
	local tbx, tby = 0, 0
	local ok = pcall(function()
		tbx = inset.Min.X
		tby = (inset.Min.Y + inset.Max.Y) / 2
	end)
	if not ok or inset.Height <= 0 then
		tbx, tby = 70, 30
	end
	return { w = vp.X / s, h = vp.Y / s, scale = s, touch = touch, topbarX = tbx / s, topbarY = tby / s }
end

local function HudCanvas(props: { touch: boolean, render: (Metrics) -> any })
	local areaRef = React.useRef(nil :: Frame?)
	local m, setM = React.useState(compute(props.touch, nil))
	React.useEffect(function()
		local conns: { RBXScriptConnection } = {}
		local camConn: RBXScriptConnection? = nil
		local function update()
			setM(compute(props.touch, areaRef.current))
		end
		if areaRef.current then
			table.insert(conns, areaRef.current:GetPropertyChangedSignal("AbsoluteSize"):Connect(update))
		end
		local function hook()
			if camConn then
				camConn:Disconnect()
			end
			local cam = Workspace.CurrentCamera
			if cam then
				camConn = cam:GetPropertyChangedSignal("ViewportSize"):Connect(update)
			end
			update()
		end
		hook()
		table.insert(conns, Workspace:GetPropertyChangedSignal("CurrentCamera"):Connect(hook))
		table.insert(conns, GuiService:GetPropertyChangedSignal("TopbarInset"):Connect(update))
		return function()
			for _, c in conns do
				c:Disconnect()
			end
			if camConn then
				camConn:Disconnect()
			end
		end
	end, { props.touch })
	return e("Frame", {
		Name = "HudArea",
		ref = areaRef,
		Size = UDim2.fromScale(1, 1),
		BackgroundTransparency = 1,
	}, {
		HudV4 = e("Frame", {
			Name = "HudV4",
			Size = UDim2.fromOffset(m.w, m.h),
			BackgroundTransparency = 1,
		}, {
			Scale = e("UIScale", { Scale = m.scale }),
			Content = e(React.Fragment, nil, props.render(m)),
		}),
	})
end

return HudCanvas
