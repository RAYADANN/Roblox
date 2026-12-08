--!strict
-- Replay.Cameras: five replay cameras, all smoothed with frame-rate independent exponential easing.
--   Chase  «кино-сзади»: behind the rider along the travel direction, a little above, looks ahead of him.
--   Heli   «сбоку/вертолёт»: high off to the side, lazily follows (the crash-cam look of GDD «Правки 14:45» §4).
--   Orbit  «орбита»: around the rider; drag = rotate, wheel/pinch = distance; spins slowly when untouched.
--   Free   «свободная»: WASD + RMB-mouse / touch stick + drag; Q/E down/up, Shift fast.
--   Static «с места»: stays where the camera is when chosen (fly there in Free, then pick Static) and pans after
--          the rider.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Config = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("ReplayConfig"))
local Controls = require(script.Parent.Controls)

local Cameras = {}

export type State = {
	Mode: string,
	Cf: CFrame,
	Dir: Vector3, -- smoothed horizontal travel direction
	Look: Vector3, -- smoothed look target
	Side: number, -- heli side ±1
	Yaw: number,
	Pitch: number,
	Dist: number,
	Pos: Vector3,
	Idle: number, -- s since the last orbit input
}

local function ease(sharp: number, dt: number): number
	return 1 - math.exp(-sharp * dt)
end

local function flat(v: Vector3): Vector3?
	local f = Vector3.new(v.X, 0, v.Z)
	return if f.Magnitude > 1e-3 then f.Unit else nil
end

function Cameras.new(cf: CFrame, focus: Vector3, dir: Vector3): State
	return {
		Mode = Config.DefaultCamera,
		Cf = cf,
		Dir = flat(dir) or Vector3.new(0, 0, -1),
		Look = focus,
		Side = 1,
		Yaw = 0,
		Pitch = Config.Orbit.Pitch,
		Dist = Config.Orbit.Dist,
		Pos = cf.Position,
		Idle = 99,
	}
end

-- switching keeps the current frame (no cut); each mode starts from where the camera is
function Cameras.SetMode(st: State, mode: string, focus: Vector3)
	st.Mode = mode
	local cf = st.Cf
	if mode == "Orbit" then
		local off = cf.Position - focus
		st.Dist = math.clamp(off.Magnitude, Config.Orbit.MinDist, Config.Orbit.MaxDist)
		st.Yaw = math.atan2(off.X, off.Z)
		st.Pitch = math.clamp(math.asin(math.clamp(off.Y / math.max(off.Magnitude, 1e-3), -1, 1)), -0.2, 1.3)
		st.Idle = 0
	elseif mode == "Free" then
		local rx, ry = cf:ToOrientation()
		st.Pos, st.Pitch, st.Yaw = cf.Position, rx, ry
	elseif mode == "Static" then
		st.Pos = cf.Position
		st.Look = focus
	elseif mode == "Heli" then
		local right = st.Dir:Cross(Vector3.yAxis)
		st.Side = if (cf.Position - focus):Dot(right) >= 0 then 1 else -1
	end
end

local function lookAt(from: Vector3, to: Vector3): CFrame
	if (to - from).Magnitude < 1e-3 then
		return CFrame.new(from)
	end
	return CFrame.lookAt(from, to)
end

local function chase(st: State, dt: number, focus: Vector3): CFrame
	local c = Config.Chase
	local want = focus - st.Dir * c.Dist + Vector3.yAxis * c.Height
	local pos = st.Cf.Position:Lerp(want, ease(c.Sharp, dt))
	st.Look = st.Look:Lerp(focus + st.Dir * c.Lead, ease(c.Sharp * 1.5, dt))
	return lookAt(pos, st.Look)
end

local function heli(st: State, dt: number, focus: Vector3): CFrame
	local c = Config.Heli
	local right = st.Dir:Cross(Vector3.yAxis)
	local want = focus + right * (c.Dist * st.Side) + Vector3.yAxis * c.Height - st.Dir * c.Back
	local pos = st.Cf.Position:Lerp(want, ease(c.Sharp, dt))
	st.Look = st.Look:Lerp(focus, ease(c.LookSharp, dt))
	return lookAt(pos, st.Look)
end

local function orbit(st: State, dt: number, focus: Vector3, l: Vector2, z: number): CFrame
	local c = Config.Orbit
	local sens = if Controls.TouchSens() then c.TouchSens else c.Sens
	if l.Magnitude > 0 or z ~= 0 then
		st.Idle = 0
	else
		st.Idle += dt
	end
	st.Yaw -= l.X * sens
	st.Pitch = math.clamp(st.Pitch + l.Y * sens, -0.2, 1.3)
	st.Dist = math.clamp(st.Dist * (1 + z * 0.1), c.MinDist, c.MaxDist)
	if st.Idle > 1.5 then
		st.Yaw += c.AutoSpin * dt
	end
	st.Look = st.Look:Lerp(focus, ease(12, dt))
	local off = Vector3.new(math.sin(st.Yaw) * math.cos(st.Pitch), math.sin(st.Pitch), math.cos(st.Yaw) * math.cos(st.Pitch))
	return lookAt(st.Look + off * st.Dist, st.Look)
end

local function free(st: State, dt: number, l: Vector2, z: number): CFrame
	local c = Config.Free
	local sens = if Controls.TouchSens() then c.TouchSens else c.Sens
	st.Yaw -= l.X * sens
	st.Pitch = math.clamp(st.Pitch - l.Y * sens, -1.45, 1.45)
	local rot = CFrame.fromOrientation(st.Pitch, st.Yaw, 0)
	local mv, fast = Controls.Move()
	local speed = c.Speed * (if fast then c.FastMul else 1)
	local delta = rot.RightVector * mv.X + Vector3.yAxis * mv.Y + rot.LookVector * (mv.Z - z * 4)
	st.Pos += delta * speed * dt
	return CFrame.new(st.Pos) * rot
end

local function static(st: State, dt: number, focus: Vector3): CFrame
	st.Look = st.Look:Lerp(focus, ease(Config.Static.LookSharp, dt))
	return lookAt(st.Pos, st.Look)
end

-- dt = real frame time (the camera keeps easing while the replay is paused); vel = rider velocity (studs/s)
function Cameras.Step(st: State, dt: number, focus: Vector3, vel: Vector3): CFrame
	local d = flat(vel)
	if d and vel.Magnitude > 4 then
		st.Dir = st.Dir:Lerp(d, ease(Config.Chase.DirSharp, dt))
		st.Dir = flat(st.Dir) or d
	end
	local l, z = Controls.TakeLook()
	local cf: CFrame
	if st.Mode == "Heli" then
		cf = heli(st, dt, focus)
	elseif st.Mode == "Orbit" then
		cf = orbit(st, dt, focus, l, z)
	elseif st.Mode == "Free" then
		cf = free(st, dt, l, z)
	elseif st.Mode == "Static" then
		cf = static(st, dt, focus)
	else
		cf = chase(st, dt, focus)
	end
	st.Cf = cf
	return cf
end

-- hard cut to the rider (after a big seek the chase/heli cameras would fly across the map)
function Cameras.Snap(st: State, focus: Vector3)
	if st.Mode == "Chase" then
		local c = Config.Chase
		st.Cf = CFrame.new(focus - st.Dir * c.Dist + Vector3.yAxis * c.Height)
		st.Look = focus
	elseif st.Mode == "Heli" then
		local c = Config.Heli
		st.Cf = CFrame.new(focus + st.Dir:Cross(Vector3.yAxis) * (c.Dist * st.Side) + Vector3.yAxis * c.Height)
		st.Look = focus
	elseif st.Mode == "Orbit" then
		st.Look = focus
	end
end

return Cameras
