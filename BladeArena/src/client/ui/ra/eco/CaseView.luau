--!strict
-- Этап 5 UI: настоящая 3D-модель кейса во ViewportFrame (наши Blender-меши: Base + Lid + обводка inverted hull,
-- одна запечённая текстура на кейс). Части собираются из SpecialMesh в коде — места не сохраняем.
-- Покой: мягкое покачивание. Кадр — RenderStepped (ui-fix3: Heartbeat давал рывки). Мышь/палец — поворот (drag). F — spin (оборот 0,9 с, Back Out).
-- control (изменяемая таблица, читается каждый кадр): shake 0..1 (тряска перед открытием), open 0..1 (крышка),
-- pop (масштаб), spinAt (os.clock() — запустить оборот).

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")
local UserInputService = game:GetService("UserInputService")
local React = require(ReplicatedStorage:WaitForChild("Packages").React)

local Motion = require(script.Parent.Parent.kit.Motion)
local EcoData = require(script.Parent.EcoData)
local Probe = require(script.Parent.Parent.kit.PerfProbe)
local e = React.createElement

local FOV = 28
local UNIT = 0.01 -- см меша → studs
local BASE_YAW = -28 -- как у 3D-иконки (i_case.py: rot −28°)
local BASE_PITCH = 14
local LID_MAX = math.rad(105)

export type Control = { shake: number, open: number, pop: number, spinAt: number }

export type Props = {
	caseId: string,
	size: UDim2,
	position: UDim2?,
	anchorPoint: Vector2?,
	zIndex: number?,
	drag: boolean?,
	sway: number?, -- амплитуда покачивания, град (по умолчанию 14)
	control: Control?,
	zoom: number?,
}

local function newControl(): Control
	return { shake = 0, open = 0, pop = 1, spinAt = -100 }
end

local function build(caseId: string, vp: ViewportFrame): { [string]: { part: BasePart, mesh: SpecialMesh?, pos: Vector3, lid: boolean } }
	local look = EcoData.look(caseId)
	local shape = EcoData.Shapes[look.shape]
	local model = Instance.new("Model")
	model.Name = "Case_" .. caseId
	local out = {}
	for name, def in shape.parts do
		local p = Instance.new("Part")
		p.Name = name
		p.Anchored = true
		p.CanCollide = false
		p.CastShadow = false
		p.Size = Vector3.new(1, 1, 1)
		p.Material = Enum.Material.SmoothPlastic
		p.Color = if def.outline then Color3.fromHex("#14161C") else Color3.new(1, 1, 1)
		local m = Instance.new("SpecialMesh")
		m.MeshType = Enum.MeshType.FileMesh
		m.MeshId = def.mesh
		m.TextureId = if def.outline then "" else look.tex
		m.Scale = Vector3.new(UNIT, UNIT, UNIT)
		m.Parent = p
		p.Parent = model
		out[name] = { part = p, mesh = m, pos = (def.pos - shape.center) * UNIT, lid = string.sub(name, 1, 3) == "Lid" }
	end
	model.Parent = vp
	return out
end

local function CaseView(props: Props)
	local vpRef = React.useRef(nil :: ViewportFrame?)
	local dragRef = React.useRef({ yaw = 0, pitch = 0, vel = 0, down = false })
	local ctlRef = React.useRef(props.control or newControl())
	ctlRef.current = props.control or ctlRef.current

	React.useEffect(function()
		local vp = vpRef.current
		if not vp then
			return nil
		end
		local cam = Instance.new("Camera")
		cam.FieldOfView = FOV
		cam.Parent = vp
		vp.CurrentCamera = cam
		local tb = os.clock()
		local parts = build(props.caseId, vp)
		Probe.add("case.build", os.clock() - tb)
		local shape = EcoData.Shapes[EcoData.look(props.caseId).shape]
		local hinge = (shape.hinge - shape.center) * UNIT
		local extent = shape.extent * UNIT
		local dist = (extent * 0.5) / math.tan(math.rad(FOV / 2)) * 1.25 / (props.zoom or 1)
		cam.CFrame = CFrame.new(Vector3.new(0, extent * 0.12, -dist), Vector3.new(0, 0, 0))
		local t0 = os.clock()
		local spinFrom = -100
		-- ui-fix3 23.11: RenderStepped (кадр отрисовки) вместо Heartbeat — поворот считается в том же кадре, что рисуется
		local conn = RunService.RenderStepped:Connect(function(dt)
			local ctl = ctlRef.current
			local d = dragRef.current
			local now = os.clock()
			local t = (now - t0) * Motion.timeScale
			-- инерция после броска мышью
			if not d.down and math.abs(d.vel) > 0.5 then
				d.yaw += d.vel * dt
				d.vel *= math.exp(-4 * dt)
			end
			if not d.down then
				d.pitch *= math.exp(-3 * dt)
			end
			-- spin: оборот 360° за 0,9 с
			if ctl.spinAt ~= spinFrom and now - ctl.spinAt < 2 then
				spinFrom = ctl.spinAt
			end
			local spin = 0
			local ks = (now - spinFrom) / (0.9 / math.max(Motion.timeScale, 1e-3))
			if ks >= 0 and ks < 1 then
				spin = 360 * TweenService:GetValue(ks, Enum.EasingStyle.Back, Enum.EasingDirection.Out)
			end
			local sway = (props.sway or 14) * math.sin(t * 2 * math.pi / 6)
			local sh = ctl.shake
			local jx, jy, jz = 0, 0, 0
			if sh > 0 then
				jx = math.noise(t * 22, 1.3) * 10 * sh
				jy = math.noise(t * 25, 7.1) * 14 * sh
				jz = math.noise(t * 23, 3.7) * 12 * sh
			end
			local yaw = math.rad(BASE_YAW + sway + d.yaw + spin + jy)
			local pitch = math.rad(-BASE_PITCH * 0.5 + d.pitch + jx)
			local s = ctl.pop
			local root = CFrame.Angles(pitch, 0, 0) * CFrame.Angles(0, yaw, math.rad(jz)) -- вокруг центра модели
			local lidA = LID_MAX * math.clamp(ctl.open, 0, 1)
			for _, it in parts do
				local local_ = CFrame.new(it.pos * s)
				if it.lid then
					local_ = CFrame.new(hinge * s) * CFrame.Angles(lidA, 0, 0) * CFrame.new(-hinge * s) * local_
				end
				it.part.CFrame = root * local_
				local m = it.mesh
				if m and m.Scale.X ~= UNIT * s then
					m.Scale = Vector3.new(UNIT * s, UNIT * s, UNIT * s)
				end
			end
		end)
		return function()
			conn:Disconnect()
			for _, it in parts do
				it.part:Destroy()
			end
			cam:Destroy()
		end
	end, { props.caseId })

	-- поворот мышью/пальцем
	local function onInput(input: InputObject)
		if not props.drag then
			return
		end
		if input.UserInputType ~= Enum.UserInputType.MouseButton1 and input.UserInputType ~= Enum.UserInputType.Touch then
			return
		end
		local d = dragRef.current
		d.down = true
		d.vel = 0
		local last = input.Position
		local lastT = os.clock()
		local moveConn, endConn
		moveConn = UserInputService.InputChanged:Connect(function(io)
			if io.UserInputType == Enum.UserInputType.MouseMovement or io.UserInputType == Enum.UserInputType.Touch then
				local delta = io.Position - last
				last = io.Position
				local now = os.clock()
				local dtt = math.max(now - lastT, 1 / 240)
				lastT = now
				d.yaw += delta.X * 0.5
				d.pitch = math.clamp(d.pitch - delta.Y * 0.3, -30, 30)
				d.vel = d.vel * 0.6 + (delta.X * 0.5 / dtt) * 0.4
			end
		end)
		endConn = UserInputService.InputEnded:Connect(function(io)
			if io.UserInputType == input.UserInputType then
				d.down = false
				if moveConn then
					moveConn:Disconnect()
				end
				if endConn then
					endConn:Disconnect()
				end
			end
		end)
	end

	return e("Frame", {
		Name = "Case3D",
		Size = props.size,
		Position = props.position,
		AnchorPoint = props.anchorPoint,
		BackgroundTransparency = 1,
		ZIndex = props.zIndex,
	}, {
		VP = e("ViewportFrame", {
			ref = vpRef,
			Size = UDim2.fromScale(1, 1),
			BackgroundTransparency = 1,
			Ambient = Color3.fromRGB(150, 150, 160),
			LightColor = Color3.fromRGB(255, 248, 235),
			LightDirection = Vector3.new(0.5, -1, 0.7),
			ZIndex = props.zIndex,
		}),
		Hit = if props.drag
			then e("TextButton", {
				Text = "",
				AutoButtonColor = false,
				BackgroundTransparency = 1,
				Size = UDim2.fromScale(0.8, 0.8),
				AnchorPoint = Vector2.new(0.5, 0.5),
				Position = UDim2.fromScale(0.5, 0.5),
				ZIndex = props.zIndex,
				[React.Event.InputBegan] = function(_, io: InputObject)
					onInput(io)
				end,
			})
			else nil,
	})
end

return {
	View = CaseView,
	newControl = newControl,
}
