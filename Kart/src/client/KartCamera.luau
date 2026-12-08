--!nonstrict
-- KartCamera (client): chase camera with a spring on position, heading that lags the kart a little (so drifts
-- read), speed FOV, light drift roll, wall-safe (pulls in on obstacles, eases back out).
-- v3: closer/lower for the smaller car, looks further ahead (aiming). No boost FOV.
-- v5 (04.11, Daniil «камера при попадании куда-то отдаляется»): combat never moves the camera. No FOV kicks
-- (Kick = no-op), no trauma shake from Fx / walls / explosions (AddTrauma = no-op), distance follows forward
-- speed only (capped at max speed: a shove doesn't pull it back), obstruction rays ignore non-colliding Fx
-- parts. The only combat shake left is Jolt(): ≤ CamJoltAmp studs for CamJoltTime s (own hit / own kill).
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
local roll = 0
local jolt = 0 -- s left of the current jolt
local t = 0
local blockDist: number? = nil -- smoothed camera distance while something stands between us and the kart
KartCamera.ShakeEnabled = true
local camScale = 1
-- 05.11 respawn fly-in (Daniil chose «пролёт камеры»): the camera swoops from high above the kart down into
-- the chase position. Start pose is relative to the kart, so it tracks the kart while it already drives.
local fly = nil -- { T0, Dur, Height, Back, Fov }

local params = RaycastParams.new()
params.FilterType = Enum.RaycastFilterType.Exclude
params.RespectCanCollide = true -- VFX shells / shields / projectiles (CanCollide off) never pull the camera in

-- Legacy API kept so old callers (Fx.shake fallback, Harpoon fovKick, ItemClient, KartClient) don't break.
function KartCamera.AddTrauma(_amount: number) end
function KartCamera.Kick(_fovAdd: number) end

-- The one combat shake: tiny and short (own hit / own kill). Re-triggering restarts it, never stacks.
function KartCamera.Jolt()
	jolt = Config.CamJoltTime
end

local function expLerp(a, b, rate, dt)
	return a + (b - a) * (1 - math.exp(-rate * dt))
end

local function angleLerp(a, b, rate, dt)
	local d = (b - a + math.pi) % (2 * math.pi) - math.pi
	return a + d * (1 - math.exp(-rate * dt))
end

function KartCamera.FlyIn(dur: number?, height: number?, back: number?, fovStart: number?)
	fly = { T0 = os.clock(), Dur = math.max(dur or 0.7, 0.05), Height = height or 55, Back = back or 18,
		Fov = fovStart or 80, Snap = true }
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
	local fwdSpeed = ctrl and math.max(ctrl.ForwardSpeed, 0) or speed
	local speed01 = math.clamp(fwdSpeed / maxSpeed, 0, 1) -- a hit/shove adds no pull-back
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
	local toCam = camPos - focus
	local ray = workspace:Raycast(focus, toCam, params)
	local full = toCam.Magnitude
	if ray then
		local d = math.max((ray.Position - focus).Magnitude - 0.6, 1)
		blockDist = math.min(blockDist or full, d) -- in at once (never see through a wall)
	elseif blockDist then
		blockDist = expLerp(blockDist, full, 5, dt) -- then ease back out instead of snapping
		if full - blockDist < 0.05 then
			blockDist = nil
		end
	end
	if blockDist and full > 1e-3 then
		camPos = focus + toCam * (math.min(blockDist, full) / full)
	end

	-- FOV: speed only
	local wantFov = Config.CamFovBase + (Config.CamFovSpeed - Config.CamFovBase) * math.clamp(speed01, 0, 1)
	fov = expLerp(fov, wantFov, 5, dt)
	camera.FieldOfView = fov

	-- roll into drifts
	local driftDir = ctrl and ctrl.Drifting and ctrl.DriftDir or 0
	roll = expLerp(roll, -driftDir * math.rad(Config.CamDriftRoll), 4, dt)

	-- jolt: position-only, smooth noise, quadratic fade, ≤ CamJoltAmp (noise is within ±0.5 → ×2)
	jolt = math.max(jolt - dt, 0)
	local k = KartCamera.ShakeEnabled and (jolt / Config.CamJoltTime) ^ 2 or 0
	local amp = k * Config.CamJoltAmp * 2
	local nx = math.clamp(math.noise(t * 30, 1.3) * amp, -Config.CamJoltAmp, Config.CamJoltAmp)
	local ny = math.clamp(math.noise(t * 30, 7.1) * amp, -Config.CamJoltAmp, Config.CamJoltAmp)

	local cf = CFrame.lookAt(camPos, lookAt) * CFrame.Angles(0, 0, roll)
	if fly then
		if fly.Snap then -- the spring starts at the new spot (no whip across the map from the death place)
			fly.Snap = false
			pos, vel, blockDist = desired, flatV, nil
			heading = wantHeading
		end
		local u = math.clamp((os.clock() - fly.T0) / fly.Dur, 0, 1)
		local e = 1 - (1 - u) ^ 3 -- ease-out cubic
		local top = focus + Vector3.new(0, fly.Height * camScale, 0) - fwd * fly.Back * camScale
		local fromCf = CFrame.lookAt(top, focus + fwd * 4 * camScale)
		cf = fromCf:Lerp(cf, e)
		camera.FieldOfView = fly.Fov + (fov - fly.Fov) * e
		if u >= 1 then
			fly = nil
		end
	end
	camera.CFrame = cf * CFrame.new(nx, ny, 0)
end

function KartCamera.Start()
	RunService:BindToRenderStep("KartCamera", Enum.RenderPriority.Camera.Value + 1, update)
end

return KartCamera
