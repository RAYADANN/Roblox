--!strict
-- Клиент боя: предсказание бросков и обоймы, визуал ножей, сигналы для ui/vfx/sound/animator.
-- Публичный API и сигналы — см. docs/contracts.md («Интерфейсы → Бой»).

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local CombatConfig = require(ReplicatedStorage.shared.config.CombatConfig)
local CombatTypes = require(ReplicatedStorage.shared.combat.CombatTypes)
local KnifeMagazine = require(ReplicatedStorage.shared.combat.KnifeMagazine)
local KnifeModel = require(ReplicatedStorage.shared.combat.KnifeModel)
local Signal = require(ReplicatedStorage.Packages.Signal)
local AimAssist = require(script.Parent.AimAssist)
local AutoThrow = require(script.Parent.AutoThrow)
local CombatInput = require(script.Parent.CombatInput)
local CombatNetClient = require(script.Parent.CombatNetClient)
local KnifeFlights = require(script.Parent.KnifeFlights)
local KnifePool = require(script.Parent.KnifePool)
local ThrowAim = require(script.Parent.ThrowAim)

local CombatClient = {}

-- Сигналы (клиент).
CombatClient.Thrown = Signal.new() -- (hand: "Right"|"Left", knivesLeft: number) — свой бросок, мгновенно
CombatClient.RemoteThrown = Signal.new() -- (shooter: Model, hand) — чужой бросок (анимация 3-го лица)
CombatClient.HitPredicted = Signal.new() -- (victim: Model, position) — свой нож вошёл в стандартный хитбокс врага локально. НЕЙТРАЛЬНЫЙ: хитмаркер/числа/звук/VFX попадания вешать на Hit(mine)/Kill (coder-hitreg 30.11)
CombatClient.Hit = Signal.new() -- (victim: Model, position, mine: boolean) — подтверждено сервером
CombatClient.Kill = Signal.new() -- (killer: Model?, victim: Model?, killerName, victimName, streak, knifeId, coins, headshot) — headshot: попадание в Head (coder-hs); knifeId: нож убийцы (UI v4); coins: награда убийце от сервера (UI v4 fix)
CombatClient.Stuck = Signal.new() -- (part, material: string, position, normal, mine: boolean)
CombatClient.ReloadStart = Signal.new() -- ()
CombatClient.ReloadEnd = Signal.new() -- ()
CombatClient.AmmoChanged = Signal.new() -- (knives: number, reloading: boolean) — предсказанное значение
CombatClient.AimChanged = Signal.new() -- (aiming: boolean)

local MAG_PARAMS: KnifeMagazine.Params = {
	capacity = CombatConfig.MagazineSize,
	throwInterval = CombatConfig.ThrowInterval,
	reloadTime = CombatConfig.ReloadTime,
}

local player = Players.LocalPlayer
local magazine = KnifeMagazine.new(CombatConfig.MagazineSize)
local seq = 0
local triggerHeld = false
local bufferUntil = -math.huge
local aiming = false
local lastThrowClock = -math.huge
local lastResync = -math.huge
local knifeId = CombatConfig.DefaultKnifeId

local function emitAmmo()
	CombatClient.AmmoChanged:Fire(magazine.knives, magazine.reloading)
end

local function aliveCharacter(): Model?
	local char = player.Character
	local humanoid = char and char:FindFirstChildOfClass("Humanoid")
	if char and humanoid and humanoid.Health > 0 then
		return char
	end
	return nil
end

local function startReload(now: number, notifyServer: boolean)
	if KnifeMagazine.startReload(magazine, now, MAG_PARAMS) then
		if notifyServer then
			CombatNetClient.sendReload()
		end
		emitAmmo()
		CombatClient.ReloadStart:Fire()
	end
end

local function throwNow(char: Model, now: number, forcedAim: ThrowAim.Aim?)
	local aim = forcedAim or ThrowAim.compute(char, aiming)
	if not aim then
		return
	end
	local direction = if forcedAim then forcedAim.direction else AimAssist.adjustThrow(aim.origin, aim.direction)
	local hand = KnifeMagazine.consume(magazine, now)
	lastThrowClock = now
	seq = (seq + 1) % 65536

	KnifeFlights.launch({
		key = CombatNetClient.key(char, seq),
		knifeId = (function(): string
			-- Loadout: выбранный нож (атрибут KnifeId на LocalPlayer), иначе по умолчанию
			local chosen = player:GetAttribute("KnifeId")
			local id = if type(chosen) == "string" and chosen ~= "" then chosen else knifeId
			return KnifeModel.key(id, KnifeModel.skinOf(player)) -- модельный скин: "Kunai@Grave"
		end)(),
		origin = aim.origin,
		direction = direction,
		startTau = 0,
		visualStart = ThrowAim.handPoint(hand),
		own = true,
	})
	CombatNetClient.sendThrow(seq, aim.origin, direction, hand)
	emitAmmo()
	CombatClient.Thrown:Fire(CombatTypes.handName(hand), magazine.knives)

	if magazine.knives <= 0 and CombatConfig.AutoReloadOnEmpty then
		startReload(now, false) -- сервер начнёт авто-перезарядку сам
	end
end

-- Пытается бросить сейчас. true — бросок состоялся.
local function tryThrow(now: number): boolean
	local char = aliveCharacter()
	-- lobby_v3: в лобби игрок ходит и кликает по миру — броска нет (лобби = социальный хаб, как у RA)
	if not char or player:GetAttribute("InLobby") == true then
		return false
	end
	local ok, reason = KnifeMagazine.canThrow(magazine, now, MAG_PARAMS)
	if ok then
		bufferUntil = -math.huge
		throwNow(char, now)
		return true
	end
	if reason == "empty" and CombatConfig.AutoReloadOnEmpty then
		startReload(now, true)
	end
	return false
end

-- Сверка с сервером, когда предсказание разошлось (потерянный пакет, отказ без ответа).
local function resync(now: number)
	if now - lastResync < 0.25 or now - lastThrowClock < CombatConfig.AmmoResyncDelay or magazine.reloading then
		return
	end
	lastResync = now
	local serverKnives = player:GetAttribute("Knives")
	local serverReloading = player:GetAttribute("Reloading")
	if typeof(serverKnives) == "number" and serverReloading ~= true and serverKnives ~= magazine.knives then
		magazine.knives = serverKnives
		emitAmmo()
	end
end

local function update()
	local now = os.clock()
	local camera = workspace.CurrentCamera
	if camera then
		AimAssist.update(camera.CFrame, now)
		AutoThrow.update(camera.CFrame, now, AimAssist.device())
	end
	if KnifeMagazine.update(magazine, now, MAG_PARAMS) then
		emitAmmo()
		CombatClient.ReloadEnd:Fire()
	end
	local wants = (triggerHeld and CombatConfig.HoldToThrow) or now < bufferUntil or AutoThrow.wants(now)
	if wants then
		tryThrow(now)
	end
	resync(now)
	KnifeFlights.update()
end

-- Намерения (ПК/геймпад — из CombatInput, телефон — кнопки ui).
function CombatClient.setTriggerHeld(held: boolean)
	triggerHeld = held
	if held then
		local now = os.clock()
		bufferUntil = now + CombatConfig.InputBufferTime
		tryThrow(now) -- отклик в тот же кадр
	end
end

function CombatClient.throwOnce()
	local now = os.clock()
	bufferUntil = now + CombatConfig.InputBufferTime
	tryThrow(now)
end

function CombatClient.setAiming(value: boolean)
	if aiming == value then
		return
	end
	aiming = value
	AimAssist.setAiming(value)
	player:SetAttribute("Aiming", value) -- локально: камера coder-feel читает для FOV
	CombatClient.AimChanged:Fire(value)
end

function CombatClient.reload()
	if aliveCharacter() then
		startReload(os.clock(), true)
	end
end

function CombatClient.getKnives(): (number, boolean)
	return magazine.knives, magazine.reloading
end

function CombatClient.isAiming(): boolean
	return aiming
end

-- gameplay_v2: авто-бросок активен на текущем устройстве (телефон) — ui прячет кнопку броска
-- (CombatConfig.AutoThrow.HideTouchButtons).
function CombatClient.isAutoThrow(): boolean
	return AutoThrow.enabledFor(AimAssist.device())
end

-- Враг под прицелом для авто-броска (или nil) — для отклика прицела ui.
function CombatClient.getAutoTarget(): Model?
	return AutoThrow.target()
end

-- Для камеры coder-feel: угловая поправка aim assist за кадр (yaw, pitch в радианах).
function CombatClient.getAimAssistDelta(cameraCFrame: CFrame, dt: number): (number, number)
	return AimAssist.getDelta(cameraCFrame, dt)
end

-- Для вьюмодели coder-feel: мировая точка ножа в руке (hand "Right"/"Left") — откуда
-- визуально вылетает свой нож. Без провайдера — смещение от камеры из CombatConfig.
function CombatClient.setHandPointProvider(provider: ((hand: CombatTypes.HandName) -> Vector3?)?)
	ThrowAim.setHandPointProvider(provider)
end

local function onCharacter()
	KnifeMagazine.refill(magazine, CombatConfig.MagazineSize)
	triggerHeld = false
	bufferUntil = -math.huge
	CombatClient.setAiming(false)
	AutoThrow.reset()
	emitAmmo()
end

local started = false

function CombatClient.start()
	if started then
		return
	end
	started = true
	KnifePool.prewarm(knifeId, CombatConfig.PoolPrewarm)
	AimAssist.start()
	KnifeFlights.setCallbacks({
		onStuck = function(part, material, position, normal, own)
			CombatClient.Stuck:Fire(part, material, position, normal, own)
		end,
		onPredictedHit = function(victim, position)
			CombatClient.HitPredicted:Fire(victim, position)
		end,
	})
	CombatNetClient.start({
		onRemoteThrown = function(shooter, hand)
			CombatClient.RemoteThrown:Fire(shooter, hand)
		end,
		onHit = function(victim, position, mine)
			CombatClient.Hit:Fire(victim, position, mine)
		end,
		onKill = function(killer, victim, killerName, victimName, streak, knifeId, coins, headshot)
			CombatClient.Kill:Fire(killer, victim, killerName, victimName, streak, knifeId, coins, headshot)
		end,
		onRejected = function(knives, reloading)
			magazine.knives = knives
			if reloading and not magazine.reloading then
				magazine.reloading = true
				magazine.reloadEndsAt = os.clock() + CombatConfig.ReloadTime
			end
			emitAmmo()
		end,
	})
	CombatInput.start({
		setTrigger = CombatClient.setTriggerHeld,
		setAiming = CombatClient.setAiming,
		reload = CombatClient.reload,
	})
	player.CharacterAdded:Connect(onCharacter)
	RunService.RenderStepped:Connect(update)
	if RunService:IsStudio() then
		-- Studio (coder-hitreg): бросок от головы в точку — проверка регистрации попаданий без мыши.
		-- LocalPlayer.BA_ThrowTest:Invoke(worldPoint) → true, если нож брошен.
		local fn = Instance.new("BindableFunction")
		fn.Name = "BA_ThrowTest"
		fn.OnInvoke = function(point: Vector3): boolean
			local char = aliveCharacter()
			local head = char and char:FindFirstChild("Head")
			local now = os.clock()
			if not char or not head or not head:IsA("BasePart") or not (KnifeMagazine.canThrow(magazine, now, MAG_PARAMS)) then
				return false
			end
			local offset = point - head.Position
			throwNow(char, now, { origin = head.Position, direction = offset.Unit })
			return true
		end
		fn.Parent = player
	end
	emitAmmo()
end

return CombatClient
