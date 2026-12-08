local TweenService = game:GetService("TweenService")

local Motion = {}

local Style = Enum.EasingStyle
local Dir = Enum.EasingDirection

Motion.Preset = {
	Snap = TweenInfo.new(0.12, Style.Quad, Dir.Out),
	Ease = TweenInfo.new(0.22, Style.Quad, Dir.Out),
	Pop = TweenInfo.new(0.2, Style.Back, Dir.Out),
	Punch = TweenInfo.new(0.22, Style.Back, Dir.Out),
	Settle = TweenInfo.new(0.3, Style.Quint, Dir.Out),
	Spring = TweenInfo.new(0.4, Style.Elastic, Dir.Out),
	SlowIn = TweenInfo.new(0.18, Style.Quad, Dir.In),
}

function Motion.info(preset): TweenInfo
	if typeof(preset) == "TweenInfo" then
		return preset
	end
	return Motion.Preset[preset] or Motion.Preset.Ease
end

function Motion.play(instance: Instance, goal: { [string]: any }, preset): Tween
	local tween = TweenService:Create(instance, Motion.info(preset), goal)
	tween:Play()
	return tween
end

function Motion.scale(element: GuiObject): UIScale
	local scale = element:FindFirstChildOfClass("UIScale")
	if not scale then
		scale = Instance.new("UIScale")
		scale.Parent = element
	end
	return scale
end

function Motion.baseScale(element: GuiObject, scale: UIScale): number
	local attr = element:GetAttribute("JuiceBase")
	if type(attr) == "number" and attr > 0 then
		return attr
	end
	local base = scale.Scale > 0 and scale.Scale or 1
	element:SetAttribute("JuiceBase", base)
	return base
end

function Motion.punch(element: GuiObject, amount: number?, preset): Tween
	local scale = Motion.scale(element)
	local base = Motion.baseScale(element, scale)
	scale.Scale = base * (amount or 1.16)
	return Motion.play(scale, { Scale = base }, preset or "Punch")
end

function Motion.popIn(element: GuiObject, from: number?): Tween
	local scale = Motion.scale(element)
	local base = Motion.baseScale(element, scale)
	scale.Scale = base * (from or 0.6)
	return Motion.play(scale, { Scale = base }, "Pop")
end

return Motion
