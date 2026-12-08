--!nonstrict
-- DEV ONLY: scripted input for measuring kart feel in Studio (agents can't press keys).
-- Runs only in Studio AND when workspace attributes KartAutopilot = true and KartTestSpawn = true.
-- v3: one run per car (accel, top speed, brake, turn radius, drift without turbo, turn on the spot, wall 45°,
-- ramp crest). Set workspace KartTestCar = "<car>" (server respawns the kart), then
-- KartAutopilotRun = "<car>". Result: workspace attribute KartAutopilotResult_<car> (JSON) + "[Autopilot]" lines.
local RunService = game:GetService("RunService")
local HttpService = game:GetService("HttpService")
if not RunService:IsStudio() or workspace:GetAttribute("KartAutopilot") ~= true or workspace:GetAttribute("KartTestSpawn") ~= true then
	return
end

local Config = require(game:GetService("ReplicatedStorage"):WaitForChild("Shared"):WaitForChild("KartConfig"))
local pad = workspace:WaitForChild("_KartTestPad")
local O = (pad:GetAttribute("StartPos") :: Vector3) + Vector3.new(0, 2, 0)
local NORTH = CFrame.lookAt(Vector3.zero, Vector3.new(0, 0, -1))

local function r2(x)
	return math.floor(x * 100 + 0.5) / 100
end

local function ownFor(car: string)
	local t0 = os.clock()
	while os.clock() - t0 < 10 do
		local D = _G.KartDev
		local c = D and D.Own()
		if c and c.Model:GetAttribute("Car") == car and c.Chassis.Parent then
			return D, c
		end
		task.wait(0.1)
	end
	return nil
end

local function runCar(car: string)
	local D, ctrl = ownFor(car)
	if not ctrl then
		warn("[Autopilot] no own kart of car", car)
		return
	end
	local P = ctrl.P
	local chassis = ctrl.Chassis
	local input = { 0, 0 }
	D.Input.SetOverride(function()
		return input[1], input[2], false
	end)
	local R = { car = car, max_cfg = P.MaxSpeed, t95_cfg = P.Car.Accel0to95 }
	local function speed()
		local v = chassis.AssemblyLinearVelocity
		return Vector3.new(v.X, 0, v.Z).Magnitude
	end
	local function log(k, v)
		R[k] = v
		print("[Autopilot]", car, k, v)
	end
	local function waitUntil(fn, timeout)
		local t0 = os.clock()
		while not fn() and os.clock() - t0 < timeout do
			RunService.PreSimulation:Wait()
		end
		return os.clock() - t0
	end
	local function hold(sec, fn)
		local t0 = os.clock()
		while os.clock() - t0 < sec do
			RunService.PreSimulation:Wait()
			if fn then
				fn(os.clock() - t0)
			end
		end
	end
	local function reset(pos)
		ctrl:ResetTo(NORTH + pos + Vector3.new(0, (ctrl.Scale or 1) * 2, 0))
		input = { 0, 0 }
		task.wait(0.7)
	end
	local everDrift = false
	local function watchDrift()
		if ctrl.Drifting then
			everDrift = true
		end
	end
	-- client-only test geometry: the client simulates its own kart, so local parts collide with it
	local geo = Instance.new("Folder")
	geo.Name = "_AutopilotGeo"
	geo.Parent = workspace
	local function part(cls, size, cf)
		local b = Instance.new(cls)
		b.Anchored, b.Size, b.CFrame = true, size, cf
		b.Material = Enum.Material.SmoothPlastic
		b.Parent = geo
		return b
	end
	local function flatYaw(look)
		return math.deg(math.atan2(-look.X, -look.Z))
	end
	local function angDiff(a, b)
		return math.abs((a - b + 180) % 360 - 180)
	end

	-- 1) acceleration 0 → 95 % of max, top speed, brake, ride height
	reset(O + Vector3.new(-60, 0, 0))
	log("ride_height", r2(chassis.Position.Y - (O.Y - 2)))
	input = { 1, 0 }
	log("t_0_to_95pct", r2(waitUntil(function() return speed() >= 0.95 * P.MaxSpeed end, 6)))
	hold(1.0)
	log("top_speed", r2(speed()))
	input = { -1, 0 }
	log("t_brake_to_0", r2(waitUntil(function() return ctrl.ForwardSpeed < 1 end, 4)))

	-- 1b) FrozenUntil (FrostCannon): at top speed, frozen 1.5 s with full gas + full lock held → stops, no turn
	reset(O + Vector3.new(-60, 0, 0))
	input = { 1, 0 }
	hold(1.6)
	local hF = ctrl.Heading
	ctrl.Model:SetAttribute("FrozenUntil", workspace:GetServerTimeNow() + 1.5)
	input = { 1, 1 }
	log("frozen_t_to_0", r2(waitUntil(function() return speed() < 1 end, 1.5)))
	hold(0.3)
	log("frozen_yaw_deg", r2(math.deg(math.abs(ctrl.Heading - hF))))
	ctrl.Model:SetAttribute("FrozenUntil", nil)

	-- 2) grip turn at top speed, stick 75 % (below auto-drift): radius = speed / yaw rate, must not drift
	reset(O + Vector3.new(60, 0, 0))
	input = { 1, 0 }
	hold(1.6)
	everDrift = false
	input = { 1, -0.75 }
	hold(0.5, watchDrift)
	local hA, tA = ctrl.Heading, os.clock()
	hold(1.0, watchDrift)
	local rate = math.abs(ctrl.Heading - hA) / (os.clock() - tA)
	log("turn75_radius", r2(speed() / math.max(rate, 1e-3)))
	log("turn75_speed", r2(speed()))
	log("turn75_drift", everDrift)
	-- full lock radius before the drift kicks in (first AutoDriftHold s): steering response
	reset(O + Vector3.new(60, 0, 0))
	input = { 1, 0 }
	hold(1.6)
	local h0 = ctrl.Heading
	input = { 1, -1 }
	hold(0.1)
	log("yaw_after_0.1s_deg", r2(math.deg(math.abs(ctrl.Heading - h0))))
	hold(0.15)
	log("yaw_after_0.25s_deg", r2(math.deg(math.abs(ctrl.Heading - h0))))
	input = { 1, 0 }
	hold(0.15)
	log("yaw_rate_0.15s_after_release", r2(math.deg(math.abs(ctrl.YawRate))))

	-- 3) keyboard corrections: full-lock taps 0.15 s on / 0.25 s off: must NOT drift
	reset(O + Vector3.new(60, 0, 0))
	input = { 1, 0 }
	hold(1.5)
	everDrift = false
	for i = 1, 6 do
		input = { 1, i % 2 == 0 and 1 or -1 }
		hold(0.15, watchDrift)
		input = { 1, 0 }
		hold(0.25, watchDrift)
	end
	log("taps_drift", everDrift)

	-- 4) auto-drift: full lock 3.2 s; then release → NO turbo (speed must not go over max)
	reset(O + Vector3.new(-120, 0, 0))
	input = { 1, 0 }
	hold(1.6)
	input = { 1, -1 }
	local tDrift, times, peak = -1, {}, 0
	local angleSum, n = 0, 0
	local hD, tD = nil, nil
	hold(3.2, function(t)
		if ctrl.Drifting and tDrift < 0 then
			tDrift = r2(t)
			hD, tD = ctrl.Heading, os.clock()
		end
		local lvl = ctrl.DriftLevel
		if lvl > 0 and not times[lvl] then
			times[lvl] = r2(t)
		end
		peak = math.max(peak, speed())
		local v = chassis.AssemblyLinearVelocity
		if ctrl.Drifting and v.Magnitude > 10 then
			local look = chassis.CFrame.LookVector
			angleSum += math.deg(math.acos(math.clamp(Vector3.new(look.X, 0, look.Z).Unit:Dot(Vector3.new(v.X, 0, v.Z).Unit), -1, 1)))
			n += 1
		end
	end)
	if hD then
		local rateD = math.abs(ctrl.Heading - hD) / (os.clock() - tD)
		log("drift_radius", r2(speed() / math.max(rateD, 1e-3)))
	end
	log("autodrift_start_t", tDrift)
	log("spark_lvl1_t", times[1] or -1)
	log("spark_lvl3_t", times[3] or -1)
	log("drift_angle_avg", n > 0 and math.floor(angleSum / n) or -1)
	log("drift_speed", r2(speed()))
	input = { 1, 0 }
	hold(0.3)
	log("drift_ended_after_release", not ctrl.Drifting)
	hold(0.6, function()
		peak = math.max(peak, speed())
	end)
	log("peak_speed_drift_and_after", r2(peak))

	-- 5) turn on the spot: from rest, no gas, full lock → time to 180°
	reset(O + Vector3.new(-60, 0, 0))
	local hs = ctrl.Heading
	input = { 0, 1 }
	log("t_180_on_spot", r2(waitUntil(function() return math.abs(ctrl.Heading - hs) >= math.pi end, 5)))
	log("drift_on_spot", ctrl.Drifting)

	-- 6) wall at 45°: full speed into a wall, heading 45° off its normal. Chassis yaw must stay (<5° at 0.5 s),
	-- no bounce (speed away from the wall ≈ 0), then straight driving works.
	local wallX = O.X + 40
	local wall = part("Part", Vector3.new(2, 12, 200), CFrame.new(wallX, O.Y + 4, O.Z - 60))
	wall.Name = "TestWall45"
	ctrl:ResetTo(CFrame.new(O + Vector3.new(-10, 2, 40)) * CFrame.Angles(0, -math.rad(45), 0)) -- nose north-east
	input = { 1, 0 }
	local yaw0 = flatYaw(chassis.CFrame.LookVector)
	local hitT = nil
	waitUntil(function()
		if chassis.Position.X > wallX - 6 then
			hitT = hitT or os.clock()
		end
		return hitT ~= nil
	end, 6)
	local inSpeed = speed()
	local awayMax, yawMax = 0, 0
	local t0 = os.clock()
	hold(0.5, function()
		local v = chassis.AssemblyLinearVelocity
		awayMax = math.max(awayMax, -v.X) -- wall normal = -X
		yawMax = math.max(yawMax, angDiff(flatYaw(chassis.CFrame.LookVector), yaw0))
	end)
	log("wall45_in_speed", r2(inSpeed))
	log("wall45_yaw_dev_0.5s", r2(angDiff(flatYaw(chassis.CFrame.LookVector), yaw0)))
	log("wall45_yaw_dev_max", r2(yawMax))
	log("wall45_bounce_away_speed", r2(awayMax))
	log("wall45_slide_speed_0.5s", r2(speed()))
	-- steer away and drive straight 1 s: heading must hold
	input = { 1, -1 }
	hold(0.35)
	input = { 1, 0 }
	hold(0.2)
	local yS = flatYaw(chassis.CFrame.LookVector)
	hold(1.0)
	log("after_wall_straight_drift_deg", r2(angDiff(flatYaw(chassis.CFrame.LookVector), yS)))
	wall:Destroy()

	-- 7) ramp crest: up 6 studs over 25, straight down again, at top speed → height of flight over the crest
	local rx = O.X - 140
	local up = part("WedgePart", Vector3.new(16, 6, 25), CFrame.new(rx, O.Y - 2 + 3, O.Z - 60) * CFrame.Angles(0, math.pi, 0))
	local down = part("WedgePart", Vector3.new(16, 6, 25), CFrame.new(rx, O.Y - 2 + 3, O.Z - 85))
	ctrl:ResetTo(CFrame.new(O + Vector3.new(rx - O.X, 2, 40)))
	input = { 1, 0 }
	local maxAir, gap = 0, 0
	local airStart = nil
	hold(2.6, function()
		if not ctrl.Grounded then
			airStart = airStart or os.clock()
			maxAir = math.max(maxAir, os.clock() - airStart)
		else
			airStart = nil
		end
		local r = workspace:Raycast(chassis.Position, Vector3.new(0, -30, 0), ctrl.Params)
		if r then
			gap = math.max(gap, chassis.Position.Y - r.Position.Y)
		end
	end)
	log("crest_max_air_time", r2(maxAir))
	log("crest_max_gap", r2(gap))
	log("crest_ride_gap_normal", r2(ctrl.HalfHeight + Config.VisualHover * ctrl.Scale))
	up:Destroy()
	down:Destroy()
	geo:Destroy()

	D.Input.SetOverride(nil)
	workspace:SetAttribute("KartAutopilotResult_" .. car, HttpService:JSONEncode(R))
	print("[Autopilot] DONE", car)
end

workspace:GetAttributeChangedSignal("KartAutopilotRun"):Connect(function()
	local car = workspace:GetAttribute("KartAutopilotRun")
	if type(car) == "string" and car ~= "" then
		task.spawn(runCar, car)
	end
end)
print("[Autopilot] ready")
