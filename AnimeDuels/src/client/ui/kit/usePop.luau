--!strict
-- Появление «pop»: UIScale 0.85 → 1 (Back Out, 0.24 с) при монтировании и при смене key.
-- Возвращает ref для UIScale. Ввод не блокирует.

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")
local React = require(ReplicatedStorage:WaitForChild("Packages").React)

local theme = require(script.Parent.Parent.theme)

local function usePop(key: any?, from: number?, duration: number?): { current: UIScale? }
	local ref = React.useRef(nil :: UIScale?)
	React.useEffect(function()
		local s = ref.current
		if s == nil then
			return
		end
		s.Scale = from or theme.Motion.popFrom
		local tw = TweenService:Create(
			s,
			TweenInfo.new(duration or theme.Motion.popIn, Enum.EasingStyle.Back, Enum.EasingDirection.Out),
			{ Scale = 1 }
		)
		tw:Play()
		return function()
			tw:Cancel()
		end
	end, { key })
	return ref :: any
end

return usePop
