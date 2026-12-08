--!strict
-- Бег по стене: подход со скоростью под острым углом, короткий, с уменьшенной гравитацией.
-- Прыжок — отталкивание от стены (с поправкой на взгляд). Та же стена — повторно только после земли.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local MovementConfig = require(ReplicatedStorage.shared.config.MovementConfig)
local MotorCore = require(script.Parent.MotorCore)
local ParkourMath = require(script.Parent.ParkourMath)

type MotorData = MotorCore.MotorData

local CFG = MovementConfig.WallRun
local UP = Vector3.yAxis

local WallRunState = {}

-- Направление вдоль стены по текущему вектору (сохраняет «куда бежали»).
local function alongWall(dir: Vector3, normal: Vector3): Vector3
	local along = dir - normal * dir:Dot(normal)
	along = Vector3.new(along.X, 0, along.Z)
	return if along.Magnitude > 1e-3 then along.Unit else normal:Cross(UP)
end

local function inputAllows(m: MotorData, along: Vector3, normal: Vector3): boolean
	local dir, mag = MotorCore.moveDir(m)
	if mag > 0 and dir:Dot(normal) > CFG.PushOffDot then
		return false -- тянут от стены
	end
	if not CFG.RequireForwardInput then
		return true
	end
	return mag > 0.3 and dir:Dot(along) > 0.1
end

-- Пытается зацепиться за стену из полёта. true — вошли в WallRun.
function WallRunState.tryEnter(m: MotorData): boolean
	if m.wallsThisAir >= CFG.MaxPerAir or m.now - m.wallEndAt < CFG.ReattachCooldown then
		return false
	end
	-- Только в своём прыжке (с земли, слайда или от другой стены): сход с края у стены не цепляет.
	if CFG.RequireJump and not m.jumpedSinceGround then
		return false
	end
	local speed = m.planar.Magnitude
	if speed < CFG.MinSpeed then
		return false
	end
	local _, groundDist = m.probe:ground(m.body)
	if groundDist < CFG.MinHeight then
		return false
	end
	local forward = m.planar / speed
	local wall = m.probe:wall(m.body, forward)
	if not wall then
		return false
	end
	local intoWall = forward:Dot(-wall.normal)
	local approach = ParkourMath.approachAngleDeg(intoWall)
	if approach < CFG.MinApproachDeg or approach > CFG.MaxApproachDeg then
		return false
	end
	local last = m.lastWallNormal
	if last and m.wallsThisAir > 0 and last:Dot(wall.normal) > CFG.SameWallDot then
		return false
	end
	local along = alongWall(forward, wall.normal)
	if not inputAllows(m, along, wall.normal) then
		return false
	end

	local vy = m.body.root.AssemblyLinearVelocity.Y
	m.wallNormal = wall.normal
	m.wallSide = if wall.normal:Dot(forward:Cross(UP)) < 0 then 1 else -1
	m.wallAlong = along
	m.wallSpeed = math.max(CFG.MinSpeed, speed * CFG.SpeedKeep)
	m.wallVy = math.clamp(math.max(vy, CFG.EntryLift), -CFG.MaxFall, CFG.MaxEntryUp)
	m.wallsThisAir += 1
	m.lastWallNormal = wall.normal
	MotorCore.setState(m, "WallRun", `wall:{wall.instance.Name}`)
	return true
end

local function leave(m: MotorData, planar: Vector3)
	m.wallEndAt = m.now
	m.wallSide = 0
	m.planar = planar
end

local function wallJump(m: MotorData)
	MotorCore.consumeJump(m)
	local horizontal = m.wallNormal * CFG.JumpOut + m.wallAlong * (m.wallSpeed * CFG.JumpAlongKeep)
	local look = MotorCore.flat(m.input.look)
	if look.Magnitude > 0 and look:Dot(m.wallNormal) > -0.2 then
		-- Взгляд немного направляет прыжок (но не в стену).
		horizontal = horizontal:Lerp(look * horizontal.Magnitude, CFG.JumpLookInfluence)
	end
	leave(m, horizontal)
	MotorCore.launch(m, "Wall", horizontal, CFG.JumpUp)
end

-- true — бег по стене продолжается.
function WallRunState.step(m: MotorData, dt: number): boolean
	if MotorCore.pressedJump(m) then
		wallJump(m)
		return false
	end
	if MotorCore.humanoidGrounded(m) then
		leave(m, m.wallAlong * m.wallSpeed)
		MotorCore.touchGround(m)
		MotorCore.setState(m, "Run", "wall:ground")
		return false
	end
	local hit = m.probe:wallStill(m.body, m.wallNormal)
	local timedOut = m.stateTime >= CFG.Duration
	if not hit or timedOut or m.wallSpeed < CFG.MinSpeed * 0.6 or not inputAllows(m, m.wallAlong, m.wallNormal) then
		-- Отрыв без прыжка: лёгкий отход от стены, импульс вдоль сохраняется.
		leave(m, m.wallAlong * m.wallSpeed + m.wallNormal * 2)
		MotorCore.setState(m, "Air", "wall:detach")
		return false
	end

	m.wallNormal = MotorCore.flat(hit.Normal)
	m.wallAlong = alongWall(m.wallAlong, m.wallNormal)
	m.wallSpeed = math.max(0, m.wallSpeed - CFG.SpeedDecay * dt)
	m.wallVy = math.max(-CFG.MaxFall, m.wallVy - MotorCore.gravity() * CFG.GravityScale * dt)

	local planar = m.wallAlong * m.wallSpeed
	m.planar = planar
	-- Физика за кадр добавит g·dt вниз; половина компенсирует среднее падение внутри кадра.
	local vy = m.wallVy + MotorCore.gravity() * dt * 0.5
	MotorCore.setVelocity(m, planar - m.wallNormal * CFG.Stick + UP * vy)
	MotorCore.driveHumanoid(m, planar)
	return true
end

return WallRunState
