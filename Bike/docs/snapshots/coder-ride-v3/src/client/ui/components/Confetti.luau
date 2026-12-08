--!nonstrict
-- Confetti (group-reward 11.11): one-shot burst of paper confetti over a window (success of a free reward claim).
-- Imperative (TweenService) inside one Frame: ~70 small rotated rectangles shoot up from `origin` and fall with spin,
-- then are destroyed. Never blocks input (Active = false). Props: burst (number; each new value > 0 fires once),
-- origin (UDim2 inside the frame, default centre), colors ({Color3}), count, zIndex.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")
local React = require(ReplicatedStorage:WaitForChild("Packages").React)

local e = React.createElement
local rgb = Color3.fromRGB
local COLORS = { rgb(95, 216, 255), rgb(255, 255, 255), rgb(255, 213, 74), rgb(56, 152, 255), rgb(255, 120, 190), rgb(140, 245, 110) }

local function fire(root: Frame, props)
	local colors = props.colors or COLORS
	local n = props.count or 70
	local origin = props.origin or UDim2.fromScale(0.5, 0.55)
	local rng = Random.new()
	for i = 1, n do
		local p = Instance.new("Frame")
		p.BorderSizePixel = 0
		p.AnchorPoint = Vector2.new(0.5, 0.5)
		p.Size = UDim2.fromOffset(rng:NextInteger(10, 18), rng:NextInteger(18, 30))
		p.Position = origin
		p.Rotation = rng:NextNumber(0, 360)
		p.BackgroundColor3 = colors[(i - 1) % #colors + 1]
		p.ZIndex = props.zIndex or 40
		p.Parent = root
		local corner = Instance.new("UICorner")
		corner.CornerRadius = UDim.new(0, 3)
		corner.Parent = p
		-- up and out (ease-out), then fall below the frame with spin (ease-in)
		local dx = rng:NextNumber(-0.55, 0.55)
		local up = UDim2.new(origin.X.Scale + dx * 0.6, 0, origin.Y.Scale - rng:NextNumber(0.25, 0.6), 0)
		local down = UDim2.new(origin.X.Scale + dx, 0, 1.15, 0)
		local t1 = rng:NextNumber(0.35, 0.55)
		local t2 = rng:NextNumber(1.1, 1.8)
		local a = TweenService:Create(p, TweenInfo.new(t1, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), { Position = up, Rotation = p.Rotation + rng:NextNumber(-180, 180) })
		a:Play()
		a.Completed:Once(function()
			if p.Parent then
				TweenService:Create(p, TweenInfo.new(t2, Enum.EasingStyle.Quad, Enum.EasingDirection.In), {
					Position = down,
					Rotation = p.Rotation + rng:NextNumber(-540, 540),
					BackgroundTransparency = 0.3,
				}):Play()
			end
		end)
		task.delay(t1 + t2 + 0.1, function()
			p:Destroy()
		end)
	end
end

local function Confetti(props)
	local ref = React.useRef(nil)
	React.useEffect(function()
		if (props.burst or 0) > 0 and ref.current then
			fire(ref.current, props)
		end
		return nil
	end, { props.burst })
	return e("Frame", {
		ref = ref,
		Size = UDim2.fromScale(1, 1),
		BackgroundTransparency = 1,
		Active = false,
		ZIndex = props.zIndex or 40,
	})
end

return Confetti
