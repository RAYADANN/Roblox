--!strict
-- Визуал динамического стика движения (mobile_input_v1). Логика и касания — client.movement.TouchStick
-- (этот компонент касаний не ловит: Active = false, свайпы и кнопки не перехватывает).
-- В покое — бледное кольцо в углу (подсказка, где стик); под пальцем — кольцо в точке касания + ручка.
-- Вид как у мобильных кнопок (плашка tokens.plate + белая обводка). Картинки — слоты UiConfig.Icons
-- MobileStickBase / MobileStickKnob (пусто — простые круги).

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local React = require(ReplicatedStorage:WaitForChild("Packages").React)

local Atoms = require(script.Parent.Parent.components.Atoms)
local UiConfig = require(script.Parent.Parent.UiConfig)
local tokens = require(script.Parent.Parent.tokens)

local e = React.createElement

local function findTouchStick(): any
	local scripts = Players.LocalPlayer and Players.LocalPlayer:FindFirstChild("PlayerScripts")
	local client = scripts and scripts:FindFirstChild("client")
	local movement = client and client:FindFirstChild("movement")
	local module = movement and movement:FindFirstChild("TouchStick")
	if module and module:IsA("ModuleScript") then
		local ok, result = pcall(require, module)
		if ok then
			return result
		end
		warn(`[ui] TouchStick не загрузился: {result}`)
	end
	return nil
end

local function circle(ref: any, name: string, icon: string, z: number, stroke: number): React.Node
	local hasIcon = Atoms.hasIcon(icon)
	return e("Frame", {
		Name = name,
		ref = ref,
		Active = false,
		BackgroundColor3 = tokens.Colors.plate,
		BackgroundTransparency = 1, -- ставит apply()
		BorderSizePixel = 0,
		AnchorPoint = Vector2.new(0.5, 0.5),
		ZIndex = z,
	}, {
		Corner = e("UICorner", { CornerRadius = UDim.new(1, 0) }),
		Stroke = if hasIcon
			then nil
			else e("UIStroke", {
				Color = tokens.Colors.white,
				Thickness = 2,
				Transparency = stroke,
				ApplyStrokeMode = Enum.ApplyStrokeMode.Border,
			}),
		Image = e("ImageLabel", {
			Name = "Icon_" .. icon,
			Image = (UiConfig.Icons :: any)[icon] or "",
			BackgroundTransparency = 1,
			ScaleType = Enum.ScaleType.Fit,
			Size = UDim2.fromScale(1, 1),
			ZIndex = z,
		}),
	})
end

local function MobileStick(): React.Node
	local rootRef = React.useRef(nil :: Frame?)
	local baseRef = React.useRef(nil :: Frame?)
	local knobRef = React.useRef(nil :: Frame?)

	React.useEffect(function()
		local stick = findTouchStick()
		local root, base, knob = rootRef.current, baseRef.current, knobRef.current
		if not stick or not root or not base or not knob then
			return nil
		end
		local cfg = UiConfig.MobileStick
		-- С картинкой из слота заливку не рисуем (картинка и есть кольцо/ручка).
		local baseFill = not Atoms.hasIcon("MobileStickBase")
		local knobFill = not Atoms.hasIcon("MobileStickKnob")
		local function apply()
			local v = stick.getVisual()
			local offset = root.AbsolutePosition -- корень и касания в одних координатах (учёт верхней полосы)
			local r = v.radius
			base.Size = UDim2.fromOffset(r * 2, r * 2)
			knob.Size = UDim2.fromOffset(r * cfg.KnobFrac * 2, r * cfg.KnobFrac * 2)
			if v.active then
				base.Position = UDim2.fromOffset(v.origin.X - offset.X, v.origin.Y - offset.Y)
				knob.Position = UDim2.fromOffset(v.knob.X - offset.X, v.knob.Y - offset.Y)
				base.BackgroundTransparency = if baseFill then tokens.Alpha.button else 1
				knob.BackgroundTransparency = if knobFill then cfg.KnobAlpha else 1
				knob.Visible = true
			else
				base.Position = UDim2.fromScale(cfg.IdleX, cfg.IdleY)
				base.BackgroundTransparency = if baseFill then cfg.IdleAlpha else 1
				knob.Position = base.Position
				knob.Visible = false
			end
		end
		apply()
		local conns = {
			stick.Changed:Connect(apply),
			root:GetPropertyChangedSignal("AbsoluteSize"):Connect(apply),
		}
		return function()
			for _, c in conns do
				c:Disconnect()
			end
		end
	end, {})

	return e("Frame", {
		Name = "MobileStick",
		ref = rootRef,
		Active = false,
		BackgroundTransparency = 1,
		Size = UDim2.fromScale(1, 1),
		ZIndex = 3,
	}, {
		Base = circle(baseRef, "Base", "MobileStickBase", 3, 0.45),
		Knob = circle(knobRef, "Knob", "MobileStickKnob", 4, 0.2),
	})
end

return MobileStick
