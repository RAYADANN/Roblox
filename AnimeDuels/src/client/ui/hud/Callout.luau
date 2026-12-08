--!strict
-- Короткая надпись события боя (DEFLECT! / ELIMINATED / CLASH!) — небольшая, выше прицела,
-- не баннер: pop 1.3 → 1 и затухание через 0.6 с. Центр экрана не закрывает.

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")
local React = require(ReplicatedStorage:WaitForChild("Packages").React)

local theme = require(script.Parent.Parent.theme)
local usePop = require(script.Parent.Parent.kit.usePop)

local e = React.createElement

export type CalloutItem = { id: number, text: string, color: Color3? }

local function Callout(p: { item: CalloutItem? }): React.Node
	local item = p.item
	local pop = usePop(if item then item.id else 0, 1.3, 0.14)
	local labelRef = React.useRef(nil :: TextLabel?)

	React.useEffect(function()
		local l = labelRef.current
		if l == nil or item == nil then
			return
		end
		l.TextTransparency = 0
		local stroke = l:FindFirstChildOfClass("UIStroke")
		if stroke then
			stroke.Transparency = 0
		end
		local info = TweenInfo.new(0.25, Enum.EasingStyle.Quad, Enum.EasingDirection.In, 0, false, 0.6)
		local t1 = TweenService:Create(l, info, { TextTransparency = 1 })
		t1:Play()
		local t2 = if stroke then TweenService:Create(stroke, info, { Transparency = 1 }) else nil
		if t2 then
			t2:Play()
		end
		return function()
			t1:Cancel()
			if t2 then
				t2:Cancel()
			end
		end
	end, { if item then item.id else 0 })

	return e("Frame", {
		Name = "Callout",
		BackgroundTransparency = 1,
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.fromScale(0.5, 0.34),
		Size = UDim2.fromOffset(400, 44),
	}, {
		Pop = e("UIScale", { ref = pop }),
		Label = e("TextLabel", {
			ref = labelRef,
			BackgroundTransparency = 1,
			Size = UDim2.fromScale(1, 1),
			Text = if item then item.text else "",
			TextTransparency = if item then 0 else 1,
			TextSize = theme.TextSize.title,
			FontFace = theme.Face.heavy,
			TextColor3 = if item and item.color then item.color else theme.Colors.white,
		}, {
			Stroke = e("UIStroke", { Color = theme.Colors.ink, Thickness = theme.Stroke.textBig }),
		}),
	})
end

return Callout
