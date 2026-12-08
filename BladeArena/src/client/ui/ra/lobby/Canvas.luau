--!strict
-- Холст лобби/страниц: ОДИН адаптивный UI. UIScale = min(w/1920, h/1080) × TouchBoost (тач), холст = экран / UIScale —
-- края холста = края экрана (16:9, 19,5:9, 4:3); элементы держатся якорями к краям/центру. Метрики — в render(m).

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local UserInputService = game:GetService("UserInputService")
local Workspace = game:GetService("Workspace")
local React = require(ReplicatedStorage:WaitForChild("Packages").React)
local LobbyConfig = require(script.Parent.LobbyConfig)
local e = React.createElement

local REF = Vector2.new(1920, 1080)

export type Metrics = { w: number, h: number, scale: number, touch: boolean }

local Players = game:GetService("Players")

-- Studio-проверка телефонной раскладки без эмулятора: атрибут LocalPlayer.BA_ForceTouch = true.
local function isTouch(): boolean
	local p = Players.LocalPlayer
	if p and p:GetAttribute("BA_ForceTouch") == true then
		return true
	end
	return UserInputService.TouchEnabled and not UserInputService.KeyboardEnabled
end

-- boost: свой масштаб экрана поверх базового (лобби крупнее страниц: см. LobbyConfig.LobbyBoost).
export type Boost = { pc: number, touch: number }

-- Размер области GUI. Берём AbsoluteSize самого ScreenGui-слоя (рамка 1×1 вокруг холста), а НЕ Camera.ViewportSize:
-- на телефоне/в эмуляторе Studio ViewportSize может не совпадать с областью ScreenGui (другие единицы/вырезы) —
-- холст тогда получался уже экрана и весь UI «уплывал влево» (ui-polish 22.11). Камера — только запасной вариант.
local function viewport(area: GuiObject?): Vector2
	if area and area.AbsoluteSize.X > 2 and area.AbsoluteSize.Y > 2 then
		return area.AbsoluteSize
	end
	local cam = Workspace.CurrentCamera
	local vp = if cam then cam.ViewportSize else REF
	if vp.X < 2 or vp.Y < 2 then
		vp = REF
	end
	return vp
end

local function compute(boost: Boost?, area: GuiObject?): Metrics
	local vp = viewport(area)
	local touch = isTouch()
	-- ОДНА шкала для лобби и всех окон (ui-polish 22.11): масштаб по ВЫСОТЕ экрана, как у RA.
	-- Лобби (boost): design px = px RA × 1080/1009 (зашито в константы). Окна (без boost): design px = px RA (кадр 1009),
	-- поэтому UIScale = высота / 1009 (LobbyConfig.PageBoost). Холст не уже 1280 design px (4:3 + тач).
	local b = boost or LobbyConfig.PageBoost
	local k = if touch then b.touch else b.pc
	local s = math.min(vp.Y / REF.Y * k, vp.X / 1280)
	return { w = vp.X / s, h = vp.Y / s, scale = s, touch = touch }
end

local function Canvas(props: { render: (Metrics) -> any, zIndex: number?, boost: Boost? })
	local areaRef = React.useRef(nil :: Frame?)
	local m, setM = React.useState(compute(props.boost, nil))
	React.useEffect(function()
		local camConn: RBXScriptConnection? = nil
		local function update()
			local nm = compute(props.boost, areaRef.current)
			setM(function(old: Metrics)
				if math.abs(old.w - nm.w) < 0.5 and math.abs(old.h - nm.h) < 0.5 and old.scale == nm.scale and old.touch == nm.touch then
					return old
				end
				return nm
			end)
		end
		local areaConn = if areaRef.current then areaRef.current:GetPropertyChangedSignal("AbsoluteSize"):Connect(update) else nil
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
		local c2 = Workspace:GetPropertyChangedSignal("CurrentCamera"):Connect(hook)
		local c3 = if Players.LocalPlayer then Players.LocalPlayer:GetAttributeChangedSignal("BA_ForceTouch"):Connect(update) else nil
		return function()
			c2:Disconnect()
			if areaConn then
				areaConn:Disconnect()
			end
			if c3 then
				c3:Disconnect()
			end
			if camConn then
				camConn:Disconnect()
			end
		end
	end, {})
	-- Area — область ScreenGui (замер); холст внутри неё от левого верхнего угла, ровно на весь экран.
	return e("Frame", {
		Name = "CanvasArea",
		ref = areaRef,
		Size = UDim2.fromScale(1, 1),
		BackgroundTransparency = 1,
		ZIndex = props.zIndex,
	}, {
		Canvas = e("Frame", {
			Name = "LobbyCanvas",
			Size = UDim2.fromOffset(m.w, m.h),
			BackgroundTransparency = 1,
			ZIndex = props.zIndex,
		}, {
			Scale = e("UIScale", { Scale = m.scale }),
			Content = e(React.Fragment, nil, props.render(m)),
		}),
	})
end

return Canvas
