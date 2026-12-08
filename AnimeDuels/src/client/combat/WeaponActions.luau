--!strict
-- Действия оружия и техник: проверка локальных откатов → мгновенное предсказание
-- (звук, Fx, камера) → отправка намерения на сервер (CombatInput/TechniqueInput).
-- Сервер решает; Rejected откатывает предсказание (CombatEvents).

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local CombatConfig = require(ReplicatedStorage.shared.combat.CombatConfig)
local CombatLogic = require(ReplicatedStorage.shared.combat.CombatLogic)
local TechniqueConfig = require(ReplicatedStorage.shared.combat.TechniqueConfig)
local Fx = require(ReplicatedStorage.shared.vfx.Fx)
local Zap = require(script.Parent.Parent.net.NetClient)
local CombatState = require(script.Parent.CombatState)
local ShoulderCamera = require(script.Parent.ShoulderCamera)
local CombatFeedback = require(script.Parent.CombatFeedback)
local WeaponVisuals = require(script.Parent.WeaponVisuals)
local ThrowVisual = require(script.Parent.ThrowVisual)
local Techniques = require(script.Parent.Techniques)

type State = CombatState.State
local FEEL = CombatConfig.Feel
local player = Players.LocalPlayer

local WeaponActions = {}
local state: State = CombatState.new()
local localThrow: ThrowVisual.Handle? = nil

function WeaponActions.state(): State
	return state
end

local function now(): number
	return os.clock()
end

local function character(): Model?
	local c = player.Character
	local hum = c and c:FindFirstChildOfClass("Humanoid")
	if c and hum and hum.Health > 0 then
		return c
	end
	return nil
end

local function skin(kind: "Blade" | "Gun"): string
	local v = player:GetAttribute(if kind == "Blade" then "BladeSkin" else "GunSkin")
	return if typeof(v) == "string" then v else (if kind == "Blade" then "BladeBase" else "GunBase")
end

-- Точка вылета у персонажа — та же, что сервер считает «грудью» (World.chest: корень + 1.2 по Y).
-- Сервер принимает origin только в пределах MaxOriginOffset от своего корня и не за стеной от груди.
local CHEST_OFFSET = Vector3.new(0, 1.2, 0)

local function chest(c: Model): Vector3
	local root = c:FindFirstChild("HumanoidRootPart")
	if root and root:IsA("BasePart") then
		return root.Position + CHEST_OFFSET
	end
	return c:GetPivot().Position + CHEST_OFFSET
end

-- Прицел: луч камеры через центр экрана → точка попадания; origin = грудь персонажа,
-- dir = единичный вектор от груди к этой точке (а не от камеры — иначе сервер отвечает Rejected "origin").
local function aim(c: Model, range: number): (Vector3, Vector3, RaycastResult?)
	local cam = workspace.CurrentCamera
	local params = RaycastParams.new()
	params.FilterType = Enum.RaycastFilterType.Exclude
	local excl: { Instance } = { c }
	local thrown = workspace:FindFirstChild("ThrownBlades")
	if thrown then
		table.insert(excl, thrown)
	end
	params.FilterDescendantsInstances = excl
	local origin = chest(c)
	local camRay = cam:ViewportPointToRay(cam.ViewportSize.X / 2, cam.ViewportSize.Y / 2)
	-- дальность луча камеры = дальность оружия + расстояние камера→грудь (камера стоит позади)
	local camRange = range + (origin - camRay.Origin).Magnitude
	local camHit = workspace:Raycast(camRay.Origin, camRay.Direction * camRange, params)
	local target = if camHit then camHit.Position else camRay.Origin + camRay.Direction * camRange
	local dir = target - origin
	-- точка прицела позади/вплотную к груди (камера упёрлась в стену у плеча) → просто направление камеры
	if dir.Magnitude < 0.5 or dir:Dot(camRay.Direction) <= 0 then
		dir = camRay.Direction
	end
	dir = dir.Unit
	local hit = workspace:Raycast(origin, dir * range, params)
	return origin, dir, hit
end

local function send(action: "Shoot" | "Slash" | "Throw" | "Swap", origin: Vector3, dir: Vector3, charge: number, undo: () -> ())
	local seq = CombatState.nextSeq(state)
	CombatState.remember(state, seq, action, now(), undo)
	Zap.CombatInput.Fire({
		seq = seq,
		action = action,
		origin = origin,
		dir = dir,
		charge = charge,
		t = workspace:GetServerTimeNow(),
	})
end

function WeaponActions.swapTo(weapon: "Blade" | "Gun")
	if state.weapon == weapon or not state.alive then
		return
	end
	local c = character()
	if c == nil then
		return
	end
	local prev = state.weapon
	state.weapon = weapon
	state.swapUntil = now() + CombatConfig.SwapTime
	state.bladeHeldSince = nil
	WeaponVisuals.set(c, weapon, not CombatState.hasBlade(state, now()))
	CombatFeedback.sound("combat_swap", 0.04)
	-- dir должен быть единичным (InputGate отклоняет |dir| < 0.5 как "vector") — шлём взгляд персонажа
	local look = c:GetPivot().LookVector
	send("Swap", chest(c), look, if weapon == "Blade" then 1 else 0, function()
		state.weapon = prev
		WeaponVisuals.set(c, prev)
	end)
end

function WeaponActions.toggle()
	WeaponActions.swapTo(if state.weapon == "Gun" then "Blade" else "Gun")
end

function WeaponActions.shoot()
	local t = now()
	local c = character()
	if c == nil or state.weapon ~= "Gun" or not CombatState.canShoot(state, t) then
		return
	end
	local prevShot = state.lastShot
	state.lastShot = t
	local origin, dir, hit = aim(c, CombatConfig.Gun.range)
	local muzzle = WeaponVisuals.muzzlePos(c) or origin
	local to = if hit then hit.Position else origin + dir * CombatConfig.Gun.range
	local gun = WeaponVisuals.model(c, "Gun")
	if gun then
		Fx.Muzzle(gun, skin("Gun"))
	end
	Fx.Tracer(muzzle, to, skin("Gun"))
	if hit then
		Fx.Impact(hit.Position, hit.Normal, hit.Material.Name)
	end
	CombatFeedback.sound("combat_shot")
	CombatFeedback.haptic(0.4, 0.06)
	ShoulderCamera.addTrauma(FEEL.shootTrauma)
	ShoulderCamera.kick(FEEL.recoilPitchDeg)
	send("Shoot", origin, dir, 0, function()
		state.lastShot = prevShot
	end)
end

function WeaponActions.slash()
	local t = now()
	local c = character()
	if c == nil or not CombatState.canSlash(state, t) then
		return
	end
	local prev = state.lastSlash
	state.lastSlash = t
	local origin, dir = aim(c, CombatConfig.Blade.slashRange)
	local blade = WeaponVisuals.model(c, "Blade")
	if blade then
		Fx.Slash(blade, skin("Blade"))
	end
	CombatFeedback.sound("combat_slash")
	ShoulderCamera.addTrauma(FEEL.slashTrauma)
	send("Slash", origin, dir, 0, function()
		state.lastSlash = prev
	end)
end

function WeaponActions.throw()
	local t = now()
	local c = character()
	if c == nil or not CombatState.canAttack(state, t) or not CombatState.hasBlade(state, t) then
		return
	end
	local origin, dir = aim(c, 300)
	local prevAway = state.bladeAwayUntil
	state.bladeAwayUntil = t + CombatConfig.Blade.returnTime
	WeaponVisuals.setBladeAway(c, true)
	localThrow = ThrowVisual.launch(origin + dir * 1.5, dir, skin("Blade"), { c })
	CombatFeedback.sound("combat_throw")
	ShoulderCamera.addTrauma(FEEL.slashTrauma)
	-- авто-возврат клинка в руку (сервер подтвердит ThrowReturn; это — подстраховка)
	task.delay(CombatConfig.Blade.returnTime, function()
		if now() >= state.bladeAwayUntil and player.Character == c then
			WeaponVisuals.setBladeAway(c, false)
		end
	end)
	send("Throw", origin, dir, 1, function()
		state.bladeAwayUntil = prevAway
		WeaponVisuals.setBladeAway(c, false)
		if localThrow then
			localThrow.stop(nil)
			localThrow = nil
		end
	end)
end

function WeaponActions.localThrow(): ThrowVisual.Handle?
	return localThrow
end

-- Кнопка клинка: нажатие начинает отсчёт; отпускание — тап (удар) или бросок (если заряжен).
function WeaponActions.bladeBegin()
	if state.weapon ~= "Blade" then
		WeaponActions.swapTo("Blade")
	end
	state.bladeHeldSince = now()
end

function WeaponActions.bladeEnd()
	local since = state.bladeHeldSince
	state.bladeHeldSince = nil
	if since == nil then
		return
	end
	local held = now() - since
	if CombatLogic.chargeReady(held, CombatConfig.Blade.chargeTime) then
		WeaponActions.throw()
	else
		-- тап или недозаряд — удар (игра на стороне игрока: нажатие не теряется)
		WeaponActions.slash()
	end
end

-- Доля заряда 0..1 для UI (кольцо заряда); nil — кнопка не зажата.
function WeaponActions.chargeFraction(): number?
	local since = state.bladeHeldSince
	if since == nil then
		return nil
	end
	local held = now() - since
	if not CombatLogic.isThrowHold(held, CombatConfig.Blade.tapMaxHold) then
		return nil
	end
	return math.clamp(held / CombatConfig.Blade.chargeTime, 0, 1)
end

-- Кнопка SHOOT/RT: пистолет; если в руке клинок — быстрая смена и выстрел после неё.
function WeaponActions.shootButton()
	if state.weapon ~= "Gun" then
		WeaponActions.swapTo("Gun")
		task.delay(CombatConfig.SwapTime + 0.01, WeaponActions.shoot)
		return
	end
	WeaponActions.shoot()
end

function WeaponActions.technique()
	local id = player:GetAttribute("Technique")
	if typeof(id) ~= "string" then
		id = CombatConfig.DefaultTechnique
	end
	local def = TechniqueConfig[id :: string]
	local t = now()
	local c = character()
	if def == nil or c == nil or not state.alive or not Techniques.supported(def.id) then
		return
	end
	if not CombatLogic.ready(t, state.techniqueLast, def.cooldown) then
		return
	end
	local _, aimDir = aim(c, 300)
	local res = Techniques.cast(def.id, c, aimDir)
	if res == nil then
		return
	end
	local prev = state.techniqueLast
	state.techniqueLast = t
	if def.noAttackTime then
		state.noAttackUntil = t + def.noAttackTime
	end
	CombatFeedback.sound("combat_technique")
	local seq = CombatState.nextSeq(state)
	CombatState.remember(state, seq, "Technique", t, function()
		state.techniqueLast = prev
		res.undo()
	end)
	Zap.TechniqueInput.Fire({
		seq = seq,
		id = def.id,
		origin = res.origin,
		dir = res.dir,
		t = workspace:GetServerTimeNow(),
	})
end

-- Доля оставшейся перезарядки техники (для кольца на кнопке TECH).
function WeaponActions.techniqueCooldown(): number
	local id = player:GetAttribute("Technique")
	local def = TechniqueConfig[if typeof(id) == "string" then id else CombatConfig.DefaultTechnique]
	if def == nil then
		return 0
	end
	return CombatLogic.cooldownFraction(now(), state.techniqueLast, def.cooldown)
end

function WeaponActions.gunCooldown(): number
	return CombatLogic.cooldownFraction(now(), state.lastShot, CombatConfig.Gun.cooldown)
end

return WeaponActions
