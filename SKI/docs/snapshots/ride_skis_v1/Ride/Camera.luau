--!strict
-- Camera (GDD §4.2, §4.4, Daniil 21:12): chase cam behind-above the rider. Spring on position (lags on
-- boosts, catches up — never further than CamMaxLag), heading follows travel, pitch follows the slope,
-- look-ahead down the line, FOV 70→90 by speed, soft roll after the carve, closer on Tuck, trauma shake
-- (trauma², smooth noise; bumps / yellow zone / landings). Wall-safe. Crash mode: pulls back and watches
-- the body (coder-systems' ragdoll) without steering.
-- v3 (Daniil 11:44 «камера — продолжение игрока»): follows the travel direction (not the board nose — switch and
-- hockey stops stay calm), and answers the input through springs: edge right → slides right and banks a little
-- into the arc, looks ahead along the curving line; weight forward / Tuck → lower, closer, tips down the hill;
-- weight back / brake → pulls back and up; speed → further and lower, FOV up to ~100; dead straight → a barely
-- visible living sway. All offsets are smoothed (no snaps, no seasickness).
-- v4/v5 (SSX refs, docs/references/ssx): in the air it pulls back and rises with the air time (the height reads),
-- closer during an Uber; a short dip on touch-down (Camera.Dip), FOV kicks (Camera.Kick: clean landing, Uber), FOV
-- up with Boost; Follow(..., blend = true) blends from the current (walking) camera instead of snapping (drop-in).
-- v6 «кино» (Daniil 14:45): the heading is a critically damped spring (soft turns, no jolt when the line bends), the
-- lag limit is soft (no snap at the cap), low angle at speed, almost no roll (no seasickness), in big airs it pulls
-- back, rises and tips down at the drop (AirHeight), a fine buzz at top speed only. On a wall (OnWall) the target
-- stays level and keeps the last horizontal travel (init.cameraTarget) — the camera never swings round.
-- v7 (Daniil 16:35 «камера ближе, чтобы разглядеть трюки»): ~35 % closer, just above the shoulders, narrower FOV at
-- speed (the body and the board read big), smaller pull-back in the air, focus height smoothed (no jumping at speed).
-- v8 (Daniil 18:24): the player's zoom (CamZoom: wheel / pinch / D-pad, Setting_CamZoom) sets the base distance
-- (height grows with it); the uneven Terrain no longer shakes the camera — the focus height has a filtered vertical
-- velocity feed-forward (CamVelYFollow) and the slope normal goes through two low-pass stages (CamSlopeFollow).

local RunService = game:GetService("RunService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Config = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("RideConfig"))
local CamZoom = require(script.Parent.CamZoom)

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
	Edge: number?, -- v3: edge input −1..1 (+ = right of travel)
	Weight: number?, -- v3: fore/aft lean −1..1 (+ = toward the leading end)
	Brake: number?, -- v3: 0..1
	Turn: number?, -- v3: yaw rate rad/s (+ = right)
	Airborne: boolean?,
	AirTime: number?, -- v4
	Boost: number?, -- v5: 0..1
	Uber: number?, -- v5: 0..1
	AirHeight: number?, -- v6: studs above the snow below in the air
	OnWall: boolean?, -- v6: riding a wall (Ride/Wall)
	VelY: number?, -- v7: vertical velocity of the rider (focus smoothing feed-forward)
}

local cam = workspace.CurrentCamera
local active = false
local mode: "Ride" | "Crash" = "Ride"
local getTarget: (() -> Target?)? = nil
local crashPart: BasePart? = nil
local pos, vel = Vector3.zero, Vector3.zero
local heading = Vector3.new(0, 0, -1)
local headingVel = Vector3.zero -- v6: heading spring velocity
local slopeUp = Vector3.yAxis
local fov = Config.CamFovBase
local roll = 0
local trauma = 0
local t = 0
local dyn = { Edge = 0, Weight = 0, Brake = 0, Turn = 0, Air = 0, Uber = 0, Boost = 0, Drop = 0 } -- smoothed offsets
local fovKick = 0 -- v4: decaying extra FOV (clean landing, Uber)
local dip, dipVel = 0, 0 -- v4: touch-down dip (spring)
local blendFrom: CFrame? = nil -- v4: drop-in blend from the walking camera
local blendT = 1
local blockDist: number? = nil
local focusY: number? = nil -- v7: smoothed focus height (bumps don't shake the close camera); v9: offset along the slope normal
local velYS: number? = nil -- v8: low-passed vertical velocity (feed-forward without the bump jitter)
local upLP = Vector3.yAxis -- v8: first low-pass stage of the slope normal
local zoom = Config.CamDistance -- v8: this frame's eased player zoom (CamZoom)
local debugOn = RunService:IsStudio() and workspace:GetAttribute("RideCamDebug") == true
local params = RaycastParams.new()
params.FilterType = Enum.RaycastFilterType.Exclude
params.RespectCanCollide = true

local function rate(r: number, dt: number): number
	return 1 - math.exp(-r * dt)
end

function Camera.AddTrauma(amount: number)
	trauma = math.min(1, trauma + amount)
end

-- v4: a short FOV punch (degrees), decays by itself.
function Camera.Kick(deg: number)
	fovKick = math.max(fovKick, deg)
end

-- v4: touch-down dip (studs down), springs back in ~0.2 s.
function Camera.Dip(amount: number)
	dipVel -= amount * Config.CamDipKick
end

local function speed01Of(speed: number): number
	return math.clamp((speed - Config.CamFovSpeedLow) / (Config.CamFovSpeedHigh - Config.CamFovSpeedLow), 0, 1)
end

local function desiredFrom(tg: Target): (Vector3, Vector3)
	local speed01 = speed01Of(tg.Speed)
	local tuckD = 1 + (Config.CamTuckDistMul - 1) * tg.Tuck
	local tuckH = 1 + (Config.CamTuckHeightMul - 1) * tg.Tuck
	local fwd, back = math.max(dyn.Weight, 0), math.max(-dyn.Weight, 0)
	local lag = math.clamp(tg.Accel * Config.CamAccelLag, 0, Config.CamAccelLagMax)
	local dist = (zoom + speed01 * Config.CamSpeedPullback) * tuckD + lag
		- Config.CamFwdCloser * fwd + Config.CamBackFarther * back + Config.CamBrakeFarther * dyn.Brake
	local height = (Config.CamHeight + (zoom - Config.CamDistance) * Config.CamZoomHeightPerStud) * tuckH
		- Config.CamSpeedLower * speed01
		- Config.CamFwdLower * fwd + Config.CamBackHigher * back + Config.CamBrakeHigher * dyn.Brake
	-- SSX: in the air back and up (the height reads), closer in an Uber
	dist += Config.CamAirPullback * dyn.Air - Config.CamUberCloser * dyn.Uber
	height += Config.CamAirRise * dyn.Air + dip
	-- behind along the slope (so a steep run doesn't bury the camera in the snow), then up in world space
	local behind = heading - slopeUp * heading:Dot(slopeUp)
	behind = if behind.Magnitude > 1e-3 then behind.Unit else heading
	local right = behind:Cross(slopeUp)
	local focus = tg.Focus + Vector3.yAxis * Config.CamFocusHeight * tuckH
	-- slide toward the edge the rider asks for: the camera runs ahead of the arc
	local desired = focus - behind * dist + Vector3.yAxis * height + right * Config.CamEdgeShift * dyn.Edge
	-- look ahead along the curving line (turn rate × lead time) and a little into the arc
	local lead = math.clamp(dyn.Turn * Config.CamTurnLead, -0.6, 0.6)
	local ahead = behind * math.cos(lead) + right * math.sin(lead)
	local lookAt = focus + ahead * Config.CamLookAhead + right * Config.CamEdgeLook * dyn.Edge
		- Vector3.yAxis * (Config.CamFwdLookDown * fwd + dyn.Drop)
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

-- v7: the close camera magnifies every bump of the board — the focus follows with velocity feed-forward (no lag on a
-- real rise / fall), only the bump jitter is filtered (at most CamFocusYMax off).
-- v9 (Daniil 19:57, measured): the voxel ripple moves the contact along the SLOPE NORMAL, not along world Y — on a 25°
-- slope 40 % of it went sideways/along past the v8 Y-only filter (look jitter 0.15° rms). Now the filtered axis is the
-- smoothed slope normal on the snow (world Y in the air); along the slope the focus is the raw (smooth) position.
-- focusY = the focus offset from the raw contact along that axis; velYS = low-passed velocity along it.
local lastRaw: Vector3? = nil
local function smoothFocus(dt: number, tg: Target): Target
	local raw = tg.Focus
	local axis = if tg.Airborne or tg.OnWall then Vector3.yAxis else slopeUp
	local moved = if lastRaw then (raw - lastRaw):Dot(axis) else 0
	lastRaw = raw
	local vy = if dt > 1e-4 then moved / dt else 0
	local vs = velYS or vy
	vs += (vy - vs) * rate(if tg.Airborne then 30 else Config.CamVelYFollow, dt)
	velYS = vs
	local off = (focusY or 0) + vs * dt - moved -- feed-forward: the focus moves with the filtered velocity …
	off -= off * rate(Config.CamFocusYFollow * (if tg.Airborne then 2 else 1), dt) -- … and is pulled onto the raw one
	off = math.clamp(off, -Config.CamFocusYMax, Config.CamFocusYMax)
	focusY = off
	local out = table.clone(tg)
	out.Focus = raw + axis * off
	return out
end

local function rideUpdate(dt: number, tgIn: Target)
	local tg = smoothFocus(dt, tgIn)
	zoom = CamZoom.Step(dt) -- v8
	local k = rate(Config.CamInputFollow, dt)
	dyn.Edge += ((tg.Edge or 0) - dyn.Edge) * k
	dyn.Weight += ((tg.Weight or 0) - dyn.Weight) * k
	dyn.Brake += ((tg.Brake or 0) - dyn.Brake) * k
	dyn.Turn += ((if tg.Airborne then 0 else tg.Turn or 0) - dyn.Turn) * rate(Config.CamInputFollow * 0.7, dt)
	local airW = if tg.Airborne then math.clamp(((tg.AirTime or 0) - Config.CamAirFrom) / Config.CamAirFull, 0, 1)
		elseif tg.OnWall then math.max(dyn.Air, Config.CamWallPullback) else 0 -- v6: a wall ride reads like an air
	dyn.Air += (airW - dyn.Air) * rate(if tg.Airborne or tg.OnWall then Config.CamAirIn else Config.CamAirOut, dt)
	dyn.Uber += ((tg.Uber or 0) - dyn.Uber) * rate(4, dt)
	dyn.Boost += ((tg.Boost or 0) - dyn.Boost) * rate(4, dt)
	dipVel += (-dip * Config.CamDipStiffness - dipVel * Config.CamDipDamping) * dt
	dip += dipVel * dt
	fovKick = math.max(0, fovKick - Config.CamFovKickDecay * dt)
	-- v6: heading = critically damped spring (second order: the camera eases into a turn and out of it)
	local kh = Config.CamYawStiffness
	local dh = 2 * math.sqrt(kh) * Config.CamYawDampingMul
	local hsteps = math.max(1, math.ceil(dt / (1 / 120)))
	for _ = 1, hsteps do
		local hdt = dt / hsteps
		headingVel += ((tg.Heading - heading) * kh - headingVel * dh) * hdt
		heading += headingVel * hdt
	end
	heading = if heading.Magnitude > 1e-3 then heading.Unit else tg.Heading
	local drop = if tg.Airborne then math.min((tg.AirHeight or 0) * Config.CamAirLookDown, Config.CamAirLookDownMax) * dyn.Air else 0
	dyn.Drop += (drop - dyn.Drop) * rate(if tg.Airborne then Config.CamAirIn else Config.CamAirOut, dt)
	-- v8: two low-pass stages — a voxel ripple of the Terrain normal never reaches the camera, a real slope does
	upLP = upLP:Lerp(tg.Up, rate(Config.CamSlopeFollow * 2, dt)).Unit
	slopeUp = slopeUp:Lerp(upLP, rate(Config.CamSlopeFollow, dt)).Unit
	local desired, lookAt = desiredFrom(tg)
	springTo(desired, tg.Heading * tg.Speed, Config.CamStiffness, Config.CamDamping, dt)
	local off = pos - desired
	local excess = off.Magnitude - Config.CamMaxLag
	if excess > 0 then -- v6: soft limit — pulled in smoothly, never a snap at the cap
		pos -= off.Unit * excess * rate(Config.CamLagPull, dt)
	end
	local camPos = avoidWalls(tg.Focus + Vector3.yAxis * Config.CamFocusHeight, pos, dt)

	local speed01 = speed01Of(tg.Speed)
	fov += (Config.CamFovBase + (Config.CamFovFast - Config.CamFovBase) * speed01 + Config.CamBoostFov * dyn.Boost - fov)
		* rate(Config.CamFovRate, dt)
	local wantRoll = tg.Roll * Config.CamRollMul - math.rad(Config.CamEdgeRollDeg) * dyn.Edge
	roll += (wantRoll - roll) * rate(Config.CamRollRate, dt)
	trauma = math.max(trauma, Config.CamYellowTrauma * tg.Yellow * tg.Yellow,
		if tg.Airborne or tg.OnWall then 0 else Config.CamSpeedTrauma * speed01 * speed01)
	-- dead straight: a barely visible living sway (smooth noise, fades as soon as the rider edges)
	local calm = (1 - math.min(math.abs(dyn.Edge) * 2, 1)) * math.clamp(tg.Speed / 30, 0, 1)
	local f = Config.CamSwayFreq
	local sway = CFrame.new(math.noise(t * f, 3.1) * Config.CamSwayPos * calm, math.noise(t * f, 7.7) * Config.CamSwayPos * calm, 0)
		* CFrame.Angles(0, 0, math.rad(Config.CamSwayRollDeg) * math.noise(t * f * 0.8, 11.3) * calm)
	cam.FieldOfView = fov + fovKick
	local cf = shake(CFrame.lookAt(camPos, lookAt) * CFrame.Angles(0, 0, roll) * sway)
	if blendFrom and blendT < 1 then -- drop-in: ease from the walking camera, no snap
		blendT = math.min(1, blendT + dt / Config.CamBlendInTime)
		local e = 1 - (1 - blendT) ^ 3
		cf = blendFrom:Lerp(cf, e)
	end
	cam.CFrame = cf
	if debugOn then -- v9: measurement only (workspace attribute RideCamDebug, Studio): internals for the logger
		cam:SetAttribute("DbgFocus", tg.Focus)
		cam:SetAttribute("DbgRawFocus", tgIn.Focus)
		cam:SetAttribute("DbgLookAt", lookAt)
		cam:SetAttribute("DbgDesired", desired)
		cam:SetAttribute("DbgSlopeUp", slopeUp)
		cam:SetAttribute("DbgHeading", heading)
		cam:SetAttribute("DbgTrauma", trauma)
		cam:SetAttribute("DbgBlock", blockDist or -1)
		cam:SetAttribute("DbgRoll", roll)
		cam:SetAttribute("DbgAir", tg.Airborne == true)
	end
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
function Camera.Follow(target: () -> Target?, ignore: { Instance }, blend: boolean?)
	getTarget = target
	params.FilterDescendantsInstances = ignore
	pcall(function()
		params.CollisionGroup = "Rider" -- other riders never block the camera
	end)
	blendFrom, blendT = if blend then cam.CFrame else nil, if blend then 0 else 1
	fovKick, dip, dipVel, focusY, velYS, lastRaw = 0, 0, 0, nil, nil, nil
	CamZoom.SetActive(true, true)
	zoom = CamZoom.Get()
	local tg = target()
	if tg then
		heading, slopeUp, headingVel, upLP = tg.Heading, tg.Up, Vector3.zero, tg.Up
		pos = desiredFrom(tg)
		vel = tg.Heading * tg.Speed
	end
	mode, blockDist, trauma, roll = "Ride", nil, 0, 0
	dyn.Edge, dyn.Weight, dyn.Brake, dyn.Turn, dyn.Air, dyn.Uber, dyn.Boost, dyn.Drop = 0, 0, 0, 0, 0, 0, 0, 0
	fov = if blend then cam.FieldOfView else Config.CamFovBase
	if not active then
		active = true
		RunService:BindToRenderStep("SnowboardCamera", Enum.RenderPriority.Camera.Value + 1, update)
	end
end

-- After a crash: watch this part (e.g. UpperTorso of the ragdoll).
function Camera.WatchCrash(part: BasePart)
	mode, crashPart = "Crash", part
	CamZoom.SetActive(false)
end

function Camera.Release()
	if active then
		active = false
		RunService:UnbindFromRenderStep("SnowboardCamera")
	end
	getTarget, crashPart = nil, nil
	CamZoom.SetActive(false)
	cam.CameraType = Enum.CameraType.Custom
	cam.FieldOfView = Config.CamFovBase
end

function Camera.IsActive(): boolean
	return active
end

return Camera
