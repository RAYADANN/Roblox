--!strict
-- Появление без CanvasGroup: сдвиг 20 px снизу (0,25 Quad Out, лесенка 0,04) + скрытие на закрытии.
-- Для панелей с вложенными CanvasGroup (карточки RarityCard): вложенная CanvasGroup внутри Appear рисуется блёкло.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local React = require(ReplicatedStorage:WaitForChild("Packages").React)
local Motion = require(script.Parent.Parent.Parent.kit.Motion)
local e = React.createElement

export type Props = { visible: boolean, index: number?, size: UDim2, position: UDim2?, children: any? }

local function Slide(props: Props)
	local a, aM = Motion.useMotor(0)
	React.useEffect(function()
		local th: thread? = nil
		if props.visible then
			Motion.set(aM, 0)
			th = task.delay((props.index or 0) * Motion.D.stagger, function()
				Motion.to(aM, 1, Motion.D.pageIn, Motion.Curve.out[1], Motion.Curve.out[2])
			end)
		else
			Motion.to(aM, 0, Motion.D.pageOut, Motion.Curve.exit[1], Motion.Curve.exit[2])
		end
		return function()
			if th then
				pcall(task.cancel, th)
			end
		end
	end, { props.visible })
	local base = props.position or UDim2.new()
	-- без CanvasGroup прозрачность не наследуется — оставляем scale 0,96→1 (от центра) + сдвиг, как у Appear
	local w, h = props.size.X.Offset, props.size.Y.Offset
	local function k(v: number): number
		return 0.96 + 0.04 * v
	end
	return e("Frame", {
		Size = props.size,
		Position = a:map(function(v: number)
			local d = 1 - k(v)
			return base + UDim2.fromOffset(w * d * 0.5, h * d * 0.5 + Motion.Px.pageIn * (1 - v))
		end),
		Visible = a:map(function(v: number)
			return v > 0.05
		end),
		BackgroundTransparency = 1,
	}, {
		Scale = e("UIScale", { Scale = a:map(k) }),
		Kids = e(React.Fragment, nil, props.children),
	})
end

return Slide
