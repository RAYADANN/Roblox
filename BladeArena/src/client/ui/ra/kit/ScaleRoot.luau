--!strict
-- Корень RA-экрана: холст 1920×1080 design px по центру + UIScale = min(w/1920, h/1080).
-- Все компоненты кита задаются в px спецификации (1080p) — масштаб делает только этот UIScale.

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")
local React = require(ReplicatedStorage:WaitForChild("Packages").React)
local e = React.createElement

local REF = Vector2.new(1920, 1080)

local function getScale(): number
	local cam = Workspace.CurrentCamera
	local vp = if cam then cam.ViewportSize else REF
	return math.min(vp.X / REF.X, vp.Y / REF.Y)
end

local function ScaleRoot(props: { children: any? })
	local scale, setScale = React.useBinding(getScale())
	React.useEffect(function()
		local conns = {}
		local function hook()
			local cam = Workspace.CurrentCamera
			if cam then
				table.insert(conns, cam:GetPropertyChangedSignal("ViewportSize"):Connect(function()
					setScale(getScale())
				end))
			end
			setScale(getScale())
		end
		hook()
		table.insert(conns, Workspace:GetPropertyChangedSignal("CurrentCamera"):Connect(hook))
		return function()
			for _, c in conns do
				c:Disconnect()
			end
		end
	end, {})
	return e("Frame", {
		Name = "RA_Canvas",
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.fromScale(0.5, 0.5),
		Size = UDim2.fromOffset(REF.X, REF.Y),
		BackgroundTransparency = 1,
		ZIndex = 5,
	}, {
		Scale = e("UIScale", { Scale = scale }),
		Content = e(React.Fragment, nil, props.children),
	})
end

return ScaleRoot
