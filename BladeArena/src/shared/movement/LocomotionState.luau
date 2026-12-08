--!strict
-- Бег и полёт: собственный вектор горизонтальной скорости (разгон/торможение, сохранение импульса),
-- прыжок с coyote time и буфером, переходы в слайд, перелаз, подъём, бег по стене, приземление.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local MovementConfig = require(ReplicatedStorage.shared.config.MovementConfig)
local MotorCore = require(script.Parent.MotorCore)
local ParkourMath = require(script.Parent.ParkourMath)
local SlideState = require(script.Parent.SlideState)
local TraverseState = require(script.Parent.TraverseState)
local WallRunState = require(script.Parent.WallRunState)
local WallSlide = require(script.Parent.WallSlide)

type MotorData = MotorCore.MotorData

local VAULT = MovementConfig.Vault
local CLIMB = MovementConfig.Climb
local SLIDE = MovementConfig.Slide
local GROUND = MovementConfig.Ground
local BHOP = MovementConfig.BHop
local NEVER = MotorCore.NEVER
local KEEP_TURN_COS = math.cos(math.rad(MovementConfig.KeepSpeedTurnDeg))

local LocomotionState = {}

local function moveToward(v: Vector3, target: Vector3, maxStep: number): Vector3
	local delta = target - v
	local dist = delta.Magnitude
	if dist <= maxStep or dist < 1e-4 then
		return target
	end
	return v + delta * (maxStep / dist)
end

local function rotateToward(dir: Vector3, target: Vector3, maxAngle: number): Vector3
	local angle = math.acos(math.clamp(dir:Dot(target), -1, 1))
	if angle <= maxAngle or angle < 1e-4 then
		return target
	end
	return dir:Lerp(target, maxAngle / angle).Unit
end

-- Упёрлись во что-то — импульс выше бега обрезается до реальной скорости (+ запас).
-- Только если упор держится OverspeedClampDelay: кант/шов/ступенька на кадр-два не съедает импульс слайда.
local function clampOverspeed(m: MotorData, dt: number)
	local mag = m.planar.Magnitude
	if mag <= MovementConfig.RunSpeed then
		m.blockedFor = 0
		return
	end
	local cap = math.max(MovementConfig.RunSpeed, MotorCore.horizontalSpeed(m) + MovementConfig.OverspeedSlack)
	if mag <= cap then
		m.blockedFor = 0
		return
	end
	m.blockedFor += dt
	if m.blockedFor >= MovementConfig.OverspeedClampDelay or MotorCore.legacy() then
		m.planar = m.planar * (cap / mag)
	end
end

local function inBHopWindow(m: MotorData): boolean
	return m.now - m.landedAt <= BHOP.Window
end

local function groundVelocity(m: MotorData, dt: number)
	local dir, mag = MotorCore.moveDir(m)
	local run = MovementConfig.RunSpeed
	local speed = m.planar.Magnitude
	if speed > run + 0.01 and inBHopWindow(m) then
		-- Окно бхопа: импульс не гаснет, направление тянется к вводу (успел прыгнуть — скорость сохранена).
		local heading = m.planar / speed
		if mag > 0 and dir:Dot(heading) > -0.5 then
			m.planar = rotateToward(heading, dir, math.rad(MovementConfig.TurnRateDeg) * dt) * speed
		end
	elseif speed > run + 0.01 then
		-- Импульс после слайда/перелаза плавно гаснет, направление тянется к вводу.
		local newSpeed = math.max(run, speed - MovementConfig.OverspeedDecel * dt * (if mag > 0 then 1 else 2))
		local heading = m.planar / speed
		if mag > 0 then
			heading = rotateToward(heading, dir, math.rad(MovementConfig.TurnRateDeg) * dt)
		end
		m.planar = heading * newSpeed
	elseif mag > 0 and speed > 0.5 and dir:Dot(m.planar / speed) >= KEEP_TURN_COS and not MotorCore.legacy() then
		-- Стрейф / поворот мышью / диагональ: направление поворачивается, модуль скорости не проседает
		-- (раньше вектор шёл по хорде к цели: замер W→W+D — провал до 93 %, ±80° — до 78 %).
		local heading = rotateToward(m.planar / speed, dir, math.rad(MovementConfig.RunTurnRateDeg) * dt)
		local targetSpeed = run * mag
		local rate = if targetSpeed >= speed then MovementConfig.GroundAccel else MovementConfig.GroundDecel
		m.planar = heading * ParkourMath.approach(speed, targetSpeed, rate * dt)
	else
		local target = dir * (run * mag)
		local rate = if mag > 0 then MovementConfig.GroundAccel else MovementConfig.GroundDecel
		m.planar = moveToward(m.planar, target, rate * dt)
	end
	clampOverspeed(m, dt)
end

local function airVelocity(m: MotorData, dt: number)
	local dir, mag = MotorCore.moveDir(m)
	local speed = m.planar.Magnitude
	local heading = if speed > 0.01 then m.planar / speed else Vector3.zero
	if mag > 0 and speed > MovementConfig.RunSpeed and dir:Dot(heading) > -0.2 then
		-- Air strafe: импульс выше бега поворачивает за вводом, скорость сохраняется.
		m.planar = rotateToward(heading, dir, math.rad(MovementConfig.AirSteerDeg) * mag * dt) * speed
	elseif mag > 0 then
		local cap = math.max(speed, MovementConfig.RunSpeed)
		local v = m.planar + dir * (MovementConfig.AirAccel * mag * dt)
		if v.Magnitude > cap then
			v = v.Unit * cap
		end
		m.planar = v
	end
	if MovementConfig.AirDrag > 0 and m.planar.Magnitude > 0 then
		local s = m.planar.Magnitude
		m.planar = m.planar * (math.max(0, s - MovementConfig.AirDrag * dt) / s)
	end
	clampOverspeed(m, dt)
end

-- Прыжок рядом с препятствием = перелаз/подъём (Space — «прыжок / стена / перелаз», GDD §4.4).
-- Только когда игрок идёт на препятствие: прыжок на месте у укрытия — обычный прыжок.
local function tryLedgeOnJump(m: MotorData): boolean
	if not TraverseState.canStart(m) then
		return false
	end
	local _, mag = MotorCore.moveDir(m)
	if CLIMB.RequireMoveInput and mag < 0.5 then
		return false
	end
	local maxHeight = math.max(CLIMB.MaxHeight, CLIMB.TaggedMaxHeight)
	local ledge = MotorCore.ledgeAhead(m, maxHeight, VAULT.MinForwardDot)
	if ledge then
		MotorCore.debugLog(m, "ledge by jump")
		TraverseState.enter(m, ledge)
		return true
	end
	return false
end

-- Авто-перелаз без Space: только при явном беге прямо на препятствие (или из слайда).
-- fromSlide — вызов из слайда (Vault.AutoInSlide), иначе — с бега (Vault.AutoOnRun).
function LocomotionState.tryAutoVault(m: MotorData, fromSlide: boolean?): boolean
	local allowed = if fromSlide then VAULT.AutoInSlide else VAULT.AutoOnRun
	if not allowed or m.planar.Magnitude < VAULT.AutoMinSpeed or not TraverseState.canStart(m) then
		return false
	end
	local dir, mag = MotorCore.moveDir(m)
	if mag < 0.9 or dir:Dot(m.planar.Unit) < VAULT.AutoMinInputDot then
		return false
	end
	local ledge = MotorCore.ledgeAhead(m, VAULT.AutoMaxHeight, VAULT.AutoMinInputDot, VAULT.AutoMinHeight)
	if ledge and ledge.kind == "Vault" then
		MotorCore.debugLog(m, if fromSlide then "auto vault (slide)" else "auto vault (run)")
		TraverseState.enter(m, ledge)
		return true
	end
	return false
end

function LocomotionState.run(m: MotorData, dt: number)
	if MotorCore.humanoidGrounded(m) then
		MotorCore.touchGround(m)
	else
		-- Humanoid на швах, кромках и ступеньке вниз на кадр-два «теряет» пол. Пока пол рядом и не прошло
		-- Ground.LeaveGrace — остаёмся в беге (иначе Air: слабее управление, авто-хваты, отклик приземления).
		if m.lostGroundAt == NEVER then
			m.lostGroundAt = m.now
		end
		local _, dist = m.probe:ground(m.body)
		if dist > GROUND.SnapDistance or m.now - m.lostGroundAt > GROUND.LeaveGrace then
			-- Сошёл с края: coyote time разрешит прыжок ещё немного.
			local h = m.body.humanoid
			MotorCore.setState(
				m,
				"Air",
				string.format("run:lostGround dist=%.2f hum=%s floor=%s", dist, h:GetState().Name, h.FloorMaterial.Name)
			)
			LocomotionState.air(m, dt)
			return
		end
	end
	MotorCore.refreshGround(m)

	if MotorCore.pressedJump(m) then
		if tryLedgeOnJump(m) then
			return
		end
		MotorCore.consumeJump(m)
		local speed = m.planar.Magnitude
		if inBHopWindow(m) and speed >= BHOP.MinSpeed then
			-- Бхоп: прыжок сразу после приземления — импульс сохраняется и чуть растёт (до BHop.MaxSpeed).
			local newSpeed = if speed >= BHOP.MaxSpeed then speed else math.min(speed + BHOP.Boost, BHOP.MaxSpeed)
			m.landedAt = MotorCore.NEVER
			MotorCore.launch(m, "BHop", m.planar * (newSpeed / speed), MotorCore.jumpVelocity())
			return
		end
		MotorCore.launch(m, "Ground", m.planar, MotorCore.jumpVelocity())
		return
	end
	if MotorCore.pressedSlide(m) and SlideState.canStart(m) then
		SlideState.enter(m)
		return
	end
	if LocomotionState.tryAutoVault(m) then
		return
	end
	groundVelocity(m, dt)
	-- Импульс (m.planar) не трогаем: проекция на стену — только для привода Humanoid, отвернул от стены —
	-- сразу полная скорость.
	local drive = if MotorCore.legacy() then m.planar else WallSlide.apply(m.probe.params, m.body, m.planar, dt)
	MotorCore.driveHumanoid(m, drive)
end

local function land(m: MotorData)
	local fall = m.fallSpeed
	m.fallSpeed = 0
	MotorCore.touchGround(m)
	m.landedAt = m.now
	if fall >= MovementConfig.LandMinSpeed then
		m.landed:Fire(fall, fall >= MovementConfig.LandHardSpeed)
	end
	local wantsSlide = MotorCore.pressedSlide(m) or (SLIDE.LandIntoSlide and m.input.slide)
	if wantsSlide and SlideState.canStart(m) then
		SlideState.enter(m)
	else
		MotorCore.setState(m, "Run", string.format("air:land fall=%.1f", fall))
	end
end

local function tryAirLedge(m: MotorData): boolean
	if not TraverseState.canStart(m) then
		return false
	end
	local _, mag = MotorCore.moveDir(m)
	-- Авто-хват в воздухе — только в своём прыжке (сошёл с кромки/цоколя — просто падаешь).
	local autoOk = CLIMB.AutoInAir and mag > 0.5 and (m.jumpedSinceGround or not CLIMB.AutoInAirNeedsJump)
	local byJump = MotorCore.pressedJump(m)
	if not (byJump or autoOk) then
		return false
	end
	local ledge = MotorCore.ledgeAhead(m, CLIMB.AirReach, CLIMB.MinForwardDot, CLIMB.AirMinHeight, CLIMB.AirMinHeight)
	if ledge then
		MotorCore.debugLog(m, if byJump then "air ledge by jump" else "air ledge auto")
		TraverseState.enter(m, ledge)
		return true
	end
	return false
end

function LocomotionState.air(m: MotorData, dt: number)
	local vy = m.body.root.AssemblyLinearVelocity.Y
	if -vy > m.fallSpeed then
		m.fallSpeed = -vy
	end
	if MotorCore.humanoidGrounded(m) then
		land(m)
		return
	end
	-- Coyote: прыжок ещё разрешён сразу после схода с края.
	local coyote = not m.jumpedSinceGround and m.now - m.groundedAt <= MovementConfig.CoyoteTime
	if coyote and MotorCore.pressedJump(m) then
		MotorCore.consumeJump(m)
		MotorCore.launch(m, "Coyote", m.planar, MotorCore.jumpVelocity())
		return
	end
	if tryAirLedge(m) then
		return
	end
	if WallRunState.tryEnter(m) then
		return
	end
	airVelocity(m, dt)
	MotorCore.driveHumanoid(m, m.planar)
end

return LocomotionState
