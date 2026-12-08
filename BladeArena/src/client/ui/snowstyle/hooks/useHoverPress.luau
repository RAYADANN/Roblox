--!strict
-- BladeArena (ui-snowstyle 20.11): copy of Snowboard/src/client/ui/hooks/useHoverPress.luau, unchanged.
-- useHoverPress (ui-react 07.11, pattern of roblox-starter): the shop button feel — hover grows (mouse only), press
-- squeezes, release bounces back (Back). Values from Shared.UiTheme.Motion.
--   local scale, events = useHoverPress({ hover = UiTheme.Motion.CardHoverScale })
--   createElement("TextButton", { [React.Event.MouseEnter] = events.enter, ... }) or spread with join(props, events.props)
-- `scale` is a binding → UIScale.Scale. Put the UIScale on a child that has room around it (see Card: shell margin).
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local UserInputService = game:GetService("UserInputService")
local React = require(ReplicatedStorage:WaitForChild("Packages").React)
local UiTheme = require(script.Parent.Parent.Theme)
local useTween = require(script.Parent.useTween)

local M = UiTheme.Motion

export type Options = { hover: number?, press: number?, disabled: boolean? }

local function useHoverPress(opts: Options?)
	local hoverS = opts and opts.hover or M.HoverScale
	local pressS = opts and opts.press or M.PressScale
	local disabled = opts and opts.disabled or false
	local scale, animate = useTween(1)
	local hov = React.useRef(false)

	local events = React.useMemo(function()
		local function rest()
			return if hov.current and UserInputService.MouseEnabled then hoverS else 1
		end
		local function isPress(i: InputObject)
			return i.UserInputType == Enum.UserInputType.MouseButton1 or i.UserInputType == Enum.UserInputType.Touch
		end
		local props = {
			[React.Event.MouseEnter] = function()
				hov.current = true
				if not disabled then
					animate(rest(), M.HoverTime)
				end
			end,
			[React.Event.MouseLeave] = function()
				hov.current = false
				animate(1, M.HoverTime + 0.02)
			end,
			[React.Event.InputBegan] = function(_, i: InputObject)
				if isPress(i) and not disabled then
					animate(pressS, M.PressTime)
				end
			end,
			[React.Event.InputEnded] = function(_, i: InputObject)
				if isPress(i) then
					if i.UserInputType == Enum.UserInputType.Touch then
						hov.current = false
					end
					animate(rest(), M.ReleaseTime, Enum.EasingStyle.Back)
				end
			end,
		}
		return props
	end, { hoverS, pressS, disabled } :: { any })

	return scale, events
end

return useHoverPress
