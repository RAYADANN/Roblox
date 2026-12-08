--!strict
-- 3D-предмет в ViewportFrame: нож (Assets.Knives.<id> или заглушка KnifeModel), лёжа по диагонали остриём вправо-вверх
-- (как револьверы в RA). spin — медленное покачивание, drag — «потяни, чтобы повернуть». Миниатюры — без анимации.

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")
local React = require(ReplicatedStorage:WaitForChild("Packages").React)

local e = React.createElement

export type Props = {
	knifeId: string,
	size: Vector2,
	pos: UDim2?,
	anchor: Vector2?,
	spin: boolean?, -- большое превью
	fill: number?, -- доля ширины кадра под длину ножа (0.85)
	tilt: number?, -- наклон, градусы
	z: number?,
}

local FOV = 30
local SWAY = math.rad(28) -- амплитуда покачивания
local SWAY_SPEED = 0.55 -- рад/с фазы
local DRAG_K = 0.012 -- рад на пиксель

local function knifeModule(): any
	local combat = ReplicatedStorage:FindFirstChild("shared") and ReplicatedStorage.shared:FindFirstChild("combat")
	local mod = combat and combat:FindFirstChild("KnifeModel")
	if mod and mod:IsA("ModuleScript") then
		local ok, result = pcall(require, mod)
		if ok then
			return result
		end
	end
	return nil
end

local function ItemViewport(props: Props): React.Node
	local frameRef = React.useRef(nil :: ViewportFrame?)

	React.useEffect(function()
		local frame = frameRef.current
		local KnifeModel = knifeModule()
		if not frame or not KnifeModel then
			return nil
		end
		local okClone, model = pcall(KnifeModel.clone, props.knifeId)
		if not okClone or not model then
			return nil
		end
		model:PivotTo(CFrame.identity)
		local box, size = model:GetBoundingBox()
		model.WorldPivot = box -- вращение вокруг центра
		local length = math.max(size.X, size.Y, size.Z, 0.1)
		local cam = Instance.new("Camera")
		cam.FieldOfView = FOV
		cam.Parent = frame
		frame.CurrentCamera = cam
		model.Parent = frame

		local tilt = math.rad(props.tilt or 22)
		local fill = props.fill or 0.85
		local yaw, phase, dragging = 0, 0, false
		local base = CFrame.Angles(0, 0, tilt) * CFrame.Angles(0, -math.pi / 2, 0) -- остриё (-Z) → вправо
		local function place()
			local abs = frame.AbsoluteSize
			local aspect = if abs.Y > 0 then abs.X / abs.Y else 2
			local hfov = 2 * math.atan(math.tan(math.rad(FOV) / 2) * aspect)
			local dist = (length / fill) / 2 / math.tan(hfov / 2) + size.Magnitude * 0.1
			local sway = if props.spin and not dragging then math.sin(phase) * SWAY else 0
			model:PivotTo(CFrame.Angles(0, yaw + sway, 0) * base)
			cam.CFrame = CFrame.new(0, 0, dist)
		end
		place()

		local conns: { RBXScriptConnection } = {}
		table.insert(conns, frame:GetPropertyChangedSignal("AbsoluteSize"):Connect(place))
		if props.spin then
			table.insert(conns, RunService.Heartbeat:Connect(function(dt)
				if not dragging then
					phase += dt * SWAY_SPEED
				end
				place()
			end))
			table.insert(conns, frame.InputBegan:Connect(function(input)
				local t = input.UserInputType
				if t == Enum.UserInputType.MouseButton1 or t == Enum.UserInputType.Touch then
					dragging = true
					yaw += math.sin(phase) * SWAY -- без скачка: текущий угол становится базой
					phase = 0
				end
			end))
			table.insert(conns, UserInputService.InputChanged:Connect(function(input)
				if dragging and (input.UserInputType == Enum.UserInputType.MouseMovement or input.UserInputType == Enum.UserInputType.Touch) then
					yaw += input.Delta.X * DRAG_K
				end
			end))
			table.insert(conns, UserInputService.InputEnded:Connect(function(input)
				local t = input.UserInputType
				if t == Enum.UserInputType.MouseButton1 or t == Enum.UserInputType.Touch then
					dragging = false
				end
			end))
		end
		return function()
			for _, c in conns do
				c:Disconnect()
			end
			model:Destroy()
			cam:Destroy()
		end
	end, { props.knifeId, props.spin } :: { any })

	return e("ViewportFrame", {
		ref = frameRef,
		BackgroundTransparency = 1,
		BorderSizePixel = 0,
		Ambient = Color3.fromRGB(170, 170, 180),
		LightColor = Color3.fromRGB(255, 250, 240),
		LightDirection = Vector3.new(-0.6, -1, -0.8),
		Size = UDim2.fromOffset(props.size.X, props.size.Y),
		Position = props.pos,
		AnchorPoint = props.anchor,
		ZIndex = props.z,
		Active = props.spin == true,
	})
end

return ItemViewport
