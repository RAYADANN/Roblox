--!strict
-- BladeArena (ui-snowstyle 20.11): copy of Snowboard/src/client/ui/hooks/useFx.luau, unchanged.
-- useFx (ui-react 07.11): idle loops on the shared FxClock (one Heartbeat for the whole UI).
--   useFx.dots(ref, tile, speed, animate)  crawl only when animate is true (window / panel backgrounds)
--   useFx.spin(ref, degPerSec)     turns a ViewportFrame camera around its Center attribute (one model per screen!)
--   useFx.rotate(ref, degPerSec)   UIGradient.Rotation loop (Mythic rainbow)
--   useFx.pulse(lo, hi, period)    → binding oscillating lo..hi (equipped glow)
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local React = require(ReplicatedStorage:WaitForChild("Packages").React)
local UiTheme = require(script.Parent.Parent.Theme)
local FxClock = require(script.Parent.Parent.util.FxClock)

local useFx = {}

function useFx.dots(ref: { current: ImageLabel? }, tile: number, speed: number?, animate: boolean?)
	React.useEffect(function()
		if not animate then
			return nil
		end
		local sp = speed or UiTheme.DotsCfg.Speed
		local ang = math.rad(UiTheme.DotsCfg.Angle)
		local dir = Vector2.new(math.cos(ang), math.sin(ang))
		local t = 0
		return FxClock.add(function(_, dt)
			local img = ref.current
			if not img then
				return
			end
			t = (t + dt * sp) % tile
			img.Position = UDim2.fromOffset(-tile + dir.X * t, -tile + dir.Y * t)
		end)
	end, { tile, speed, animate } :: { any })
end

function useFx.spin(ref: { current: ViewportFrame? }, degPerSec: number)
	React.useEffect(function()
		return FxClock.add(function(_, dt)
			local vf = ref.current
			if vf and vf.Visible then
				local cam, c = vf.CurrentCamera, vf:GetAttribute("Center")
				if cam and typeof(c) == "Vector3" then
					cam.CFrame = CFrame.lookAt(c + CFrame.Angles(0, math.rad(degPerSec * dt), 0) * (cam.CFrame.Position - c), c)
				end
			end
		end)
	end, { degPerSec })
end

function useFx.rotate(ref: { current: UIGradient? }, degPerSec: number)
	React.useEffect(function()
		return FxClock.add(function(_, dt)
			local g = ref.current
			if g then
				g.Rotation = (g.Rotation + degPerSec * dt) % 360
			end
		end)
	end, { degPerSec })
end

-- v7: UIGradient.Offset.X loops 0 → 1 (seamless when the sequence starts and ends on the same colour) — Secret text shimmer
function useFx.slide(ref: { current: UIGradient? }, perSec: number)
	React.useEffect(function()
		return FxClock.add(function(_, dt)
			local g = ref.current
			if g then
				local x = g.Offset.X + perSec * dt
				if x > 0.5 then
					x -= 1
				end
				g.Offset = Vector2.new(x, 0)
			end
		end)
	end, { perSec })
end

function useFx.pulse(lo: number, hi: number, period: number)
	local b, set = React.useBinding(lo)
	React.useEffect(function()
		return FxClock.add(function(now)
			set(lo + (hi - lo) * (0.5 + 0.5 * math.sin(now * 2 * math.pi / period)))
		end)
	end, { lo, hi, period })
	return b
end

return useFx
