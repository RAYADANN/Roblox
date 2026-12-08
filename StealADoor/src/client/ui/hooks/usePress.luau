--!nonstrict
-- usePress (ui v1, studio-ui §4): hover grows (mouse only), press squeezes to 0.93, release bounces back (spring).
--   local scale, events = usePress({ disabled = false })
--   e("TextButton", join(events, {...}), { Scale = e("UIScale", { Scale = scale }) })
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local UserInputService = game:GetService("UserInputService")
local React = require(ReplicatedStorage:WaitForChild("Packages").React)
local Theme = require(script.Parent.Parent.Theme)
local useSpring = require(script.Parent.useSpring)

local M = Theme.Motion

local function usePress(opts)
	local disabled = opts and opts.disabled or false
	local hoverS = opts and opts.hover or M.HoverScale
	local scale, go = useSpring(1)
	local hov = React.useRef(false)
	local down, setDown = React.useBinding(false)

	local events = React.useMemo(function()
		local function rest()
			return if hov.current and UserInputService.MouseEnabled and not disabled then hoverS else 1
		end
		local function isPress(i: InputObject)
			return i.UserInputType == Enum.UserInputType.MouseButton1 or i.UserInputType == Enum.UserInputType.Touch
		end
		return {
			[React.Event.MouseEnter] = function()
				hov.current = true
				go(rest(), { frequency = 6, dampingRatio = 0.7 })
			end,
			[React.Event.MouseLeave] = function()
				hov.current = false
				setDown(false)
				go(1, { frequency = 6, dampingRatio = 0.7 })
			end,
			[React.Event.InputBegan] = function(_, i: InputObject)
				if isPress(i) then
					setDown(true)
					go(M.PressScale, { frequency = 9, dampingRatio = 1 })
				end
			end,
			[React.Event.InputEnded] = function(_, i: InputObject)
				if isPress(i) then
					if i.UserInputType == Enum.UserInputType.Touch then
						hov.current = false
					end
					setDown(false)
					go(rest(), { frequency = 5, dampingRatio = 0.45 })
				end
			end,
		}
	end, { disabled, hoverS })

	return scale, events, down
end

return usePress
