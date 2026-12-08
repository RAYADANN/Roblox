--!strict
-- Camera (GDD §4.2, §4.4, Daniil 21:12): chase cam behind-above the rider. Spring on position (lags on
-- boosts, catches up — never further than CamMaxLag), heading follows travel, pitch follows the slope,
-- look-ahead down the line, FOV 70→90 by speed, soft roll after the carve, closer on Tuck, trauma shake
-- (trauma², smooth noise; bumps / yellow zone / landings). Wall-safe. Crash mode: pulls back and watches
-- the body (coder-systems' ragdoll) without steering.

local RunService = game:GetService("RunService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Config = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("RideConfig"))

local Camera = {}
Camera.ShakeEnabled = true -- settings toggle (ui role)

export type Target = {
	Focus: Vector3, -- board contact point (the camera adds CamFocusHeight)
	Heading: Vector3, -- travel direction
	Up: Vector3, -- slope normal
	Speed: number,
	Accel: number,
	Roll: number, -- carve roll, rad
	Tuck: number,
	Yellow: number, -- 0..1
}

local cam = workspace.CurrentCamera
local active = false
local mode: "Ride" | "Crash" = "Ride"
local getTarget: (() -> Target?)? = nil
local crashPart: BasePart? = nil
local pos, vel = Vector3.zero, Vector3.zero
local heading = Vector3.new(0, 0, -1)
local slopeUp = Vector3.yAxis
local fov = Config.CamFovBase
local roll = 0
local trauma = 0
local t = 0
local blockDist: number? = nil
local params = RaycastParams.new()
params.FilterType = Enum.RaycastFilterType.Exclude
params.RespectCanCollide = true

local function rate(r: number, dt: number): number
	return 1 - math.exp(-r * dt)
end

function Camera.AddTrauma(amount: number)
	trauma = math.min(1, trauma + amount)
end

local function desiredFrom(tg: Target): (Vector3, Vector3)
	local speed01 = math.clamp((tg.Speed - Config.CamFovSpeedLow) / (Config.CamFovSpeedHigh - Config.CamFovSpeedLow), 0, 1)
	local tuckD = 1 + (Config.CamTuckDistMul - 1) * tg.Tuck
	local tuckH = 1 + (Config.CamTuckHeightMul - 1) * tg.Tuck
	local lag = math.clamp(tg.Accel * Config.CamAccelLag, 0, Config.CamAccelLagMax)
	local dist = (Config.CamDistance + speed01 * Config.CamSpeedPullback) * tuckD + lag
	-- behind along the slope (so a steep run doesn't bury the camera in the snow), then up in world space
	local back = heading - slopeUp * heading:Dot(slopeUp)
	back = if back.Magnitude > 1e-3 then back.Unit else heading
	local focus = tg.Focus + Vector3.yAxis * Config.CamFocusHeight * tuckH
	local desired = focus - back * dist + Vector3.yAxis * Config.CamHeight * tuckH
	local lookAt = focus + back * Config.CamLookAhead
	return desired, lookAt
end

local function avoidWalls(focus: Vector3, camPos: Vector3, dt: number): Vector3
	local toCam = camPos - focus
	local full = toCam.Magnitude
	if full < 1e-3 then
		return camPos
	end
	local hit = workspace:Raycast(focus, toCam, params)
	if hit then
		blockDist = math.min(blockDist or full, math.max((hit.Position - focus).Magnitude - 0.6, 1))
	elseif blockDist then
		blockDist += (full - blockDist) * rate(5, dt)
		if full - blockDist < 0.05 then
			blockDist = nil
		end
	end
	return if blockDist then focus + toCam * (math.min(blockDist, full) / full) else camPos
end

local function shake(cf: CFrame): CFrame
	if not Camera.ShakeEnabled or trauma <= 0 then
		return cf
	end
	local s = trauma * trauma
	local f = Config.CamShakeFreq
	local p = Config.CamShakePos * s
	local r = math.rad(Config.CamShakeRotDeg) * s
	return cf
		* CFrame.new(math.noise(t * f, 1.3) * 2 * p, math.noise(t * f, 4.7) * 2 * p, 0)
		* CFrame.Angles(math.noise(t * f, 9.1) * 2 * r, math.noise(t * f, 12.5) * 2 * r, math.noise(t * f, 15.2) * 2 * r)
end

local function springTo(desired: Vector3, follow: Vector3, k: number, d: number, dt: number)
	local steps = math.max(1, math.ceil(dt / (1 / 120)))
	local sdt = dt / steps
	for _ = 1, steps do
		vel += ((desired - pos) * k - (vel - follow) * d) * sdt
		pos += vel * sdt
	end
end

local function rideUpdate(dt: number, tg: Target)
	heading = heading:Lerp(tg.Heading, rate(Config.CamYawFollow, dt))
	heading = if heading.Magnitude > 1e-3 then heading.Unit else tg.Heading
	slopeUp = slopeUp:Lerp(tg.Up, rate(Config.CamSlopeFollow, dt)).Unit
	local desired, lookAt = desiredFrom(tg)
	springTo(desired, tg.Heading * tg.Speed, Config.CamStiffness, Config.CamDamping, dt)
	local off = pos - desired
	if off.Magnitude > Config.CamMaxLag then
		pos = desired + off.Unit * Config.CamMaxLag
	end
	local camPos = avoidWalls(tg.Focus + Vector3.yAxis * Config.CamFocusHeight, pos, dt)

	local speed01 = math.clamp((tg.Speed - Config.CamFovSpeedLow) / (Config.CamFovSpeedHigh - Config.CamFovSpeedLow), 0, 1)
	fov += (Config.CamFovBase + (Config.CamFovFast - Config.CamFovBase) * speed01 - fov) * rate(Config.CamFovRate, dt)
	roll += (tg.Roll * Config.CamRollMul - roll) * rate(Config.CamRollRate, dt)
	trauma = math.max(trauma, Config.CamYellowTrauma * tg.Yellow * tg.Yellow)
	cam.FieldOfView = fov
	cam.CFrame = shake(CFrame.lookAt(camPos, lookAt) * CFrame.Angles(0, 0, roll))
end

local function crashUpdate(dt: number, part: BasePart)
	local focus = part.Position
	local desired = focus - heading * Config.CrashCamDistance + Vector3.yAxis * Config.CrashCamHeight
	springTo(desired, Vector3.zero, Config.CrashCamStiffness, Config.CamDamping, dt)
	local camPos = avoidWalls(focus, pos, dt)
	roll += (0 - roll) * rate(Config.CamRollRate, dt)
	fov += (Config.CamFovBase - fov) * rate(2, dt)
	cam.FieldOfView = fov
	local cf = CFrame.lookAt(camPos, focus) * CFrame.Angles(0, 0, roll)
	cam.CFrame = shake(cf)
end

local function update(dt: number)
	if not active then
		return
	end
	t += dt
	trauma = math.max(0, trauma - Config.CamTraumaDecay * dt)
	if cam.CameraType ~= Enum.CameraType.Scriptable then
		cam.CameraType = Enum.CameraType.Scriptable
	end
	if mode == "Crash" then
		local part = crashPart
		if part and part.Parent then
			crashUpdate(dt, part)
		end
		return
	end
	local tg = getTarget and getTarget()
	if tg then
		rideUpdate(dt, tg)
	end
end

-- Snap behind the rider and start following. ignore = rider character (rays skip it).
function Camera.Follow(target: () -> Target?, ignore: { Instance })
	getTarget = target
	params.FilterDescendantsInstances = ignore
	local tg = target()
	if tg then
		heading, slopeUp = tg.Heading, tg.Up
		pos = desiredFrom(tg)
		vel = tg.Heading * tg.Speed
	end
	mode, blockDist, trauma, roll = "Ride", nil, 0, 0
	fov = Config.CamFovBase
	if not active then
		active = true
		RunService:BindToRenderStep("SnowboardCamera", Enum.RenderPriority.Camera.Value + 1, update)
	end
end

-- After a crash: watch this part (e.g. UpperTorso of the ragdoll).
function Camera.WatchCrash(part: BasePart)
	mode, crashPart = "Crash", part
end

function Camera.Release()
	if active then
		active = false
		RunService:UnbindFromRenderStep("SnowboardCamera")
	end
	getTarget, crashPart = nil, nil
	cam.CameraType = Enum.CameraType.Custom
	cam.FieldOfView = Config.CamFovBase
end

function Camera.IsActive(): boolean
	return active
end

return Camera
