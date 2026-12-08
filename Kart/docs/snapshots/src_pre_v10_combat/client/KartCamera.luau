--!nonstrict
-- KartCamera (client): chase camera with a spring on position, heading that lags the kart a little (so drifts
-- read), speed FOV, light drift roll, trauma shake (trauma² with noise), wall-safe (pulls in on obstacles).
-- v3: closer/lower for the smaller car, looks further ahead (aiming). No boost FOV.
-- Distance/height grow with the kart's Scale attribute (car size, leader growth); at Scale 1 = CamDistance.

local RunService = game:GetService("RunService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Config = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("KartConfig"))

local KartCamera = {}
local camera = workspace.CurrentCamera
local target: Model? = nil
local controller = nil
local pos, vel = Vector3.zero, Vector3.zero
local heading = 0
local fov = Config.CamFovBase
local fovKick = 0
local roll = 0
local trauma = 0
local t = 0
KartCamera.ShakeEnabled = true
local camScale = 1

local params = RaycastParams.new()
params.FilterType = Enum.RaycastFilterType.Exclude

function KartCamera.AddTrauma(amount: number)
	trauma = math.clamp(trauma + amount, 0, 1)
end

function KartCamera.Kick(fovAdd: number)
	fovKick = math.max(fovKick, fovAdd)
end

local function expLerp(a, b, rate, dt)
	return a + (b - a) * (1 - math.exp(-rate * dt))
end

local function angleLerp(a, b, rate, dt)
	local d = (b - a + math.pi) % (2 * math.pi) - math.pi
	return a + d * (1 - math.exp(-rate * dt))
end

function KartCamera.Follow(model: Model?, ctrl)
	target, controller = model, ctrl
	if model then
		local chassis = model:FindFirstChild("Chassis") :: BasePart
		local look = chassis.CFrame.LookVector
		heading = math.atan2(-look.X, -look.Z)
		camScale = (model:GetAttribute("Scale") or 1) ^ Config.CamScaleExp
		pos = chassis.Position + Vector3.new(0, Config.CamHeight * camScale, 0) - look * Config.CamDistance * camScale
		vel = Vector3.zero
		params.FilterDescendantsInstances = { workspace:FindFirstChild("Karts") or model }
		camera.CameraType = Enum.CameraType.Scriptable
	else
		camera.CameraType = Enum.CameraType.Custom
	end
end

local function update(dt: number)
	if not target or not target.Parent then
		return
	end
	local chassis = target:FindFirstChild("Chassis") :: BasePart?
	if not chassis then
		return
	end
	t += dt
	if camera.CameraType ~= Enum.CameraType.Scriptable then
		camera.CameraType = Enum.CameraType.Scriptable -- PlayerModule may reset it on respawn
	end
	local v = chassis.AssemblyLinearVelocity
	local flatV = Vector3.new(v.X, 0, v.Z)
	local speed = flatV.Magnitude
	local ctrl = controller
	-- camera heading follows travel heading (not the drifted body) — the slide angle stays visible
	local wantHeading = ctrl and ctrl.Heading or math.atan2(-chassis.CFrame.LookVector.X, -chassis.CFrame.LookVector.Z)
	if ctrl and ctrl.ForwardSpeed < -2 then
		wantHeading = math.atan2(-chassis.CFrame.LookVector.X, -chassis.CFrame.LookVector.Z)
	end
	heading = angleLerp(heading, wantHeading, Config.CamYawFollow, dt)
	local fwd = Vector3.new(-math.sin(heading), 0, -math.cos(heading))

	camScale = expLerp(camScale, (target:GetAttribute("Scale") or 1) ^ Config.CamScaleExp, 3, dt)
	local maxSpeed = ctrl and ctrl.P and ctrl.P.MaxSpeed or Config.MaxSpeed
	local speed01 = math.clamp(speed / maxSpeed, 0, 1.4)
	local dist = (Config.CamDistance + speed01 * Config.CamSpeedPullback) * camScale
	local focusH = Config.CamFocusHeight * camScale
	local focus = chassis.Position + Vector3.new(0, focusH, 0)
	local desired = focus - fwd * dist + Vector3.new(0, Config.CamHeight * camScale - focusH, 0)
	-- spring (semi-implicit Euler, substepped for stability)
	local steps = math.max(1, math.ceil(dt / (1 / 120)))
	local sdt = dt / steps
	for _ = 1, steps do
		local acc = (desired - pos) * Config.CamStiffness - (vel - flatV) * Config.CamDamping -- damp relative to the kart: no steady lag at speed
		vel += acc * sdt
		pos += vel * sdt
	end
	-- never fall too far behind at high speed
	local off = pos - desired
	if off.Magnitude > 3.5 then
		pos = desired + off.Unit * 3.5
	end
	-- keep the camera out of walls
	local lookAt = focus + fwd * Config.CamLookAhead * camScale
	local camPos = pos
	local ray = workspace:Raycast(focus, camPos - focus, params)
	if ray then
		camPos = ray.Position + ray.Normal * 0.6
	end

	-- FOV: speed only
	local wantFov = Config.CamFovBase + (Config.CamFovSpeed - Config.CamFovBase) * math.clamp(speed01, 0, 1)
	fovKick = expLerp(fovKick, 0, 4, dt)
	fov = expLerp(fov, wantFov, 5, dt)
	camera.FieldOfView = fov + fovKick

	-- roll into drifts
	local driftDir = ctrl and ctrl.Drifting and ctrl.DriftDir or 0
	roll = expLerp(roll, -driftDir * math.rad(Config.CamDriftRoll), 4, dt)

	-- shake: trauma² with smooth noise
	trauma = math.max(trauma - Config.CamTraumaDecay * dt, 0)
	local shake = KartCamera.ShakeEnabled and trauma * trauma or 0
	local nx = math.noise(t * 25, 1.3) * shake * Config.CamShakeMax
	local ny = math.noise(t * 25, 7.1) * shake * Config.CamShakeMax
	local nr = math.noise(t * 25, 13.7) * shake * math.rad(Config.CamShakeRotMax)

	local cf = CFrame.lookAt(camPos, lookAt) * CFrame.Angles(0, 0, roll + nr)
	camera.CFrame = cf * CFrame.new(nx, ny, 0)
end

function KartCamera.Start()
	RunService:BindToRenderStep("KartCamera", Enum.RenderPriority.Camera.Value + 1, update)
end

return KartCamera
