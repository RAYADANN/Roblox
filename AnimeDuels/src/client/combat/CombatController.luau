--!strict
-- Оркестратор клиентского боя (contracts §3): CombatController.start().
-- Связывает ввод → действия → предсказание/сеть, события сервера, камеру, оружие в руках.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local CombatConfig = require(ReplicatedStorage.shared.combat.CombatConfig)
local TechniqueConfig = require(ReplicatedStorage.shared.combat.TechniqueConfig)
local Logger = require(ReplicatedStorage.shared.util.Logger)
local InputRouter = require(script.Parent.Parent.input.InputRouter)
local MobileButtons = require(script.Parent.Parent.input.MobileButtons)
local CombatState = require(script.Parent.CombatState)
local WeaponActions = require(script.Parent.WeaponActions)
local CombatEvents = require(script.Parent.CombatEvents)
local ShoulderCamera = require(script.Parent.ShoulderCamera)
local AimAssist = require(script.Parent.AimAssist)
local CombatFeedback = require(script.Parent.CombatFeedback)
local WeaponVisuals = require(script.Parent.WeaponVisuals)
local MatchLighting = require(script.Parent.MatchLighting)
local EnemyOutline = require(script.Parent.EnemyOutline)

local CombatController = {}

local player = Players.LocalPlayer
local started = false
local CROUCH_SPEED_MULT = 0.55 -- [Решение coder-combat] присед v0.1 — просто медленный шаг

-- В каких состояниях матча оружие заблокировано (атрибут игрока MatchState, ставит сервер).
local LOCKED_STATES = { Countdown = true, Dead = true, RoundEnd = true, Results = true }

local function combatAllowed(): boolean
	local ms = player:GetAttribute("MatchState")
	return not (typeof(ms) == "string" and LOCKED_STATES[ms])
end

local function gated(f: () -> ()): () -> ()
	return function()
		if combatAllowed() then
			f()
		end
	end
end

local baseWalkSpeed: number? = nil
local function crouch(on: boolean)
	local c = player.Character
	local hum = c and c:FindFirstChildOfClass("Humanoid")
	if hum == nil then
		return
	end
	if on then
		baseWalkSpeed = baseWalkSpeed or hum.WalkSpeed
		hum.WalkSpeed = (baseWalkSpeed :: number) * CROUCH_SPEED_MULT
	elseif baseWalkSpeed then
		hum.WalkSpeed = baseWalkSpeed
		baseWalkSpeed = nil
	end
end

local function primaryBegin()
	if not combatAllowed() then
		return
	end
	if WeaponActions.state().weapon == "Gun" then
		WeaponActions.shoot()
	else
		WeaponActions.bladeBegin()
	end
end

local function primaryEnd()
	if WeaponActions.state().bladeHeldSince then
		WeaponActions.bladeEnd()
	end
end

local holdTrack: AnimationTrack? = nil
local holdCheckAt = 0

local function onCharacter(character: Model)
	holdTrack = nil
	CombatState.reset(WeaponActions.state())
	baseWalkSpeed = nil
	local hum = character:WaitForChild("Humanoid", 5)
	if hum and hum:IsA("Humanoid") then
		-- поза «держит оружие» (анимация своего персонажа реплицируется всем)
		local animator = hum:WaitForChild("Animator", 5)
		if animator and animator:IsA("Animator") then
			local anim = Instance.new("Animation")
			anim.AnimationId = CombatConfig.Anim.hold
			local ok, track = pcall(function()
				return animator:LoadAnimation(anim)
			end)
			if ok and track then
				track.Priority = Enum.AnimationPriority.Action
				track.Looped = true
				track:Play(0.1)
				holdTrack = track
			end
		end
		hum.Died:Connect(function()
			WeaponActions.state().alive = false
			WeaponActions.state().bladeHeldSince = nil
		end)
	end
end

-- Раз в кадр: кольца перезарядки, заряд броска, звук «перезаряжен».
local wasGunCooling = false
local wasCharging = false
local function tick()
	local st = WeaponActions.state()
	local gunCd = WeaponActions.gunCooldown()
	if wasGunCooling and gunCd <= 0 and st.alive then
		CombatFeedback.sound("combat_reload", 0.02)
	end
	wasGunCooling = gunCd > 0
	local charge = WeaponActions.chargeFraction()
	if charge and not wasCharging then
		CombatFeedback.sound("combat_charge", 0.02)
	end
	wasCharging = charge ~= nil
	MobileButtons.setCharge(charge)
	MobileButtons.setWeapon(st.weapon, gunCd)
	local techId = player:GetAttribute("Technique")
	local def = TechniqueConfig[if typeof(techId) == "string" then techId else CombatConfig.DefaultTechnique]
	local frac = WeaponActions.techniqueCooldown()
	MobileButtons.setCooldown(frac, if def then frac * def.cooldown else 0)
	CombatFeedback.setCrosshairVisible(st.alive)
	-- поза удержания оружия могла быть остановлена чужим Animate — возвращаем (раз в 0.5 с)
	local t = os.clock()
	if holdTrack and st.alive and t >= holdCheckAt then
		holdCheckAt = t + 0.5
		if not holdTrack.IsPlaying then
			holdTrack:Play(0.1)
		end
	end
end

function CombatController.start()
	if started then
		return
	end
	started = true
	CombatFeedback.mount()
	ShoulderCamera.start()
	ShoulderCamera.setAimFilter(AimAssist.filter)
	WeaponVisuals.start()
	MatchLighting.start()
	EnemyOutline.start()
	CombatEvents.start()

	InputRouter.start({
		primaryBegin = primaryBegin,
		primaryEnd = primaryEnd,
		shoot = gated(WeaponActions.shootButton),
		bladeBegin = gated(WeaponActions.bladeBegin),
		bladeEnd = WeaponActions.bladeEnd,
		selectBlade = gated(function()
			WeaponActions.swapTo("Blade")
		end),
		selectGun = gated(function()
			WeaponActions.swapTo("Gun")
		end),
		toggle = gated(WeaponActions.toggle),
		technique = gated(WeaponActions.technique),
		crouch = crouch,
	})

	player.CharacterAdded:Connect(onCharacter)
	if player.Character then
		task.spawn(onCharacter, player.Character)
	end
	RunService.RenderStepped:Connect(tick)
	Logger.info("combat", "CombatController started")
end

-- Настройки (для будущего экрана настроек ui).
CombatController.setFirstPerson = ShoulderCamera.setFirstPerson
CombatController.setCameraEnabled = ShoulderCamera.setEnabled
CombatController.setHudEnabled = CombatFeedback.setHudEnabled

return CombatController
