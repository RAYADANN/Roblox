--!strict
-- Ввод движения ПК / геймпад / телефон (GDD §4.4) → MoveInput для ParkourMotor.
-- Ходьба: WASD/стрелки и левый стик геймпада напрямую (PlayerModule в проекте нет), на телефоне — свой динамический
-- стик TouchStick (mobile_input_v1; стик движка выключен: DevTouchMovementMode = Scriptable).
-- Прыжок: Space / A и сенсорная кнопка Roblox — состояние кнопки из ControlModule (не Humanoid.Jump: его может
-- выставить движок/чужой скрипт); кнопки ui — setJump.
-- Слайд: Ctrl / C / B; кнопка ui — setSlide. Визуал мобильных кнопок делает ui (здесь только логика + API).

local ContextActionService = game:GetService("ContextActionService")
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")

local TouchStick = require(script.Parent.TouchStick)
local Keybinds = require(script.Parent.Parent.settings.Keybinds)

local MovementInput = {}

export type MoveInput = {
	move: Vector3,
	look: Vector3,
	jump: boolean,
	slide: boolean,
}

local SLIDE_ACTION = "BA_Slide"
local SLIDE_PAD = { Enum.KeyCode.ButtonB } -- клавиатура/мышь — из настроек (Keybinds "Slide": L Ctrl / C)

local controls: any = nil
local slideKeysDown: { [EnumItem]: boolean } = {}
local virtualJump = false
local virtualSlide = false
local moveOverride: Vector2? = nil
local enabled = true
local started = false
local isStudio = RunService:IsStudio()

local driveSource: (() -> Vector3?)? = nil
local lookOverride: ((move: Vector3) -> Vector3?)? = nil
local engineMove = Vector3.zero -- ввод встроенного управления движка (мир), снятый до нашего Player:Move в кадре
local ownDirection = false -- в этом кадре направление бега задаёт ядро (клавиатура/геймпад/свой джойстик/отладка)

local MOVE_KEYS: { [Enum.KeyCode]: Vector2 } = {
	[Enum.KeyCode.W] = Vector2.new(0, 1),
	[Enum.KeyCode.Up] = Vector2.new(0, 1),
	[Enum.KeyCode.S] = Vector2.new(0, -1),
	[Enum.KeyCode.Down] = Vector2.new(0, -1),
	[Enum.KeyCode.A] = Vector2.new(-1, 0),
	[Enum.KeyCode.Left] = Vector2.new(-1, 0),
	[Enum.KeyCode.D] = Vector2.new(1, 0),
	[Enum.KeyCode.Right] = Vector2.new(1, 0),
}
local STICK_DEADZONE = 0.2
local CAPTURE_STEP = "BA_MoveInputCapture"
local DRIVE_STEP = "BA_MoveDrive"
local bindEngineControls: () -> () -- ниже (нужны stick-функции)

-- ControlModule каждый RenderStep зовёт Player:Move(сырой WASD относительно камеры), и движок ставит это выше
-- Humanoid:Move ядра: бег шёл сырым вводом, ядро задавало лишь WalkSpeed (замер movement_slowdown_fix — в т.ч. бег
-- «в стену» под углом залипал до 0–5 studs/s). Вызов Player:Move из другого места (PreSimulation) движок применяет
-- рвано (провалы 26 → 0–15 на ровном полу), поэтому оставляем вызов в ControlModule, но с направлением ядра.
local function takeOverMove(c: any)
	local original = c and c.moveFunction
	if typeof(original) ~= "function" then
		warn("[Movement] ControlModule.moveFunction не найден — направление бега задаёт ControlModule, а не ядро")
		return
	end
	c.moveFunction = function(player: Player, vector: Vector3, relative: boolean)
		local dir = if driveSource then driveSource() else nil
		if dir then
			original(player, dir, false)
		else
			original(player, vector, relative)
		end
	end
end

local function getControls(): any
	if controls then
		return controls
	end
	local playerScripts = Players.LocalPlayer:FindFirstChild("PlayerScripts")
	local module = playerScripts and playerScripts:FindFirstChild("PlayerModule")
	if module and module:IsA("ModuleScript") then
		local ok, playerModule = pcall(require, module)
		if ok and playerModule then
			controls = (playerModule :: any):GetControls()
			takeOverMove(controls)
		end
	end
	return controls
end

local function onSlideAction(_: string, state: Enum.UserInputState, input: InputObject): Enum.ContextActionResult
	local id: EnumItem = if input.KeyCode ~= Enum.KeyCode.Unknown then input.KeyCode else input.UserInputType
	if state == Enum.UserInputState.Begin then
		if Keybinds.isCapturing() then
			return Enum.ContextActionResult.Pass
		end
		slideKeysDown[id] = true
	elseif state == Enum.UserInputState.End or state == Enum.UserInputState.Cancel then
		slideKeysDown[id] = nil
	end
	return Enum.ContextActionResult.Pass
end

local function slideHeld(): boolean
	return virtualSlide or next(slideKeysDown) ~= nil
end

function MovementInput.start()
	if started then
		return
	end
	started = true
	local function bindSlide()
		ContextActionService:UnbindAction(SLIDE_ACTION)
		table.clear(slideKeysDown)
		ContextActionService:BindActionAtPriority(
			SLIDE_ACTION,
			onSlideAction,
			false,
			Enum.ContextActionPriority.High.Value,
			table.unpack(Keybinds.casInputs("Slide", SLIDE_PAD))
		)
	end
	bindSlide()
	Keybinds.onChanged(bindSlide) -- игрок переназначил слайд в Settings
	bindEngineControls()
	TouchStick.start()
	require(script.Parent.TouchSim).start() -- только Studio
	-- Потеря фокуса: ничего не «залипает».
	UserInputService.WindowFocusReleased:Connect(function()
		table.clear(slideKeysDown)
		virtualJump = false
		virtualSlide = false
	end)
end

-- Зажат ли прыжок в стандартном ControlModule. Humanoid.Jump — только запасной путь (модуль не найден).
local function jumpHeld(humanoid: Humanoid): boolean
	local c = getControls()
	local active = c and c.activeController
	if active and active.GetIsJumping then
		local held = active:GetIsJumping()
		local touch = c.touchJumpController
		if not held and touch and touch.GetIsJumping then
			held = touch:GetIsJumping()
		end
		return held == true
	end
	return humanoid.Jump
end

-- Прыжок с учётом настроек (Keybinds "Jump"): назначенная клавиша/кнопка мыши; ControlModule держит прыжок на Space —
-- если Space с прыжка снят, его нажатие не считается (геймпад A и тач-прыжок работают как раньше).
local function jumpInput(humanoid: Humanoid): boolean
	if Keybinds.isDown("Jump") then
		return true
	end
	local held = jumpHeld(humanoid)
	if held and UserInputService:IsKeyDown(Enum.KeyCode.Space) and not table.find(Keybinds.keys("Jump"), "Space") then
		return false
	end
	return held
end

-- Клавиатура и левый стик геймпада напрямую (когда стандартного PlayerModule нет: встроенное управление движка
-- не отдаёт вектор скриптам). Вне фокуса текстового поля (чат).
local function rawStick(): Vector2?
	if UserInputService:GetFocusedTextBox() then
		return Vector2.zero
	end
	local v = Vector2.zero
	local any = false
	for key, dir in MOVE_KEYS do
		if UserInputService:IsKeyDown(key) then
			v += dir
			any = true
		end
	end
	if any then
		return if v.Magnitude > 1 then v.Unit else v
	end
	for _, pad in UserInputService:GetConnectedGamepads() do
		for _, input in UserInputService:GetGamepadState(pad) do
			if input.KeyCode == Enum.KeyCode.Thumbstick1 then
				local p = Vector2.new(input.Position.X, input.Position.Y)
				if p.Magnitude > STICK_DEADZONE then
					return if p.Magnitude > 1 then p.Unit else p
				end
			end
		end
	end
	-- Телефон: свой стик (mobile_input_v1). Отпущен — «стоим» (ноль), направление всё равно задаёт ядро.
	if TouchStick.isActive() then
		return TouchStick.getVector()
	end
	-- Ничего не нажато: на ПК/геймпаде/телефоне со своим стиком это «стоим». nil — запасной путь, если своего стика
	-- нет: тогда стик рисует движок, и его ввод читаем как engineMove (своего Player:Move не зовём — без петли).
	if UserInputService:GetLastInputType() == Enum.UserInputType.Touch and not TouchStick.isAvailable() then
		return nil
	end
	return Vector2.zero
end

-- Вектор ходьбы в осях камеры: X — вправо, Y — вперёд (как у джойстика). nil — источника нет (тогда ввод
-- встроенного управления движка, engineMove).
local function stickVector(): Vector2?
	if moveOverride then
		return moveOverride
	end
	if TouchStick.isActive() then
		return TouchStick.getVector()
	end
	local c = getControls()
	if c then
		local v: Vector3 = c:GetMoveVector()
		return Vector2.new(v.X, -v.Z)
	end
	return rawStick()
end

-- Встроенное управление движка (без PlayerModule) каждый кадр ставит Player:Move сырым вводом ДО RenderStep и
-- перебивает Humanoid:Move ядра: ядро не видело WASD, а WalkSpeed оставался от последнего слайда/перелаза
-- (замер movement_slowdown_fix: после торможения ядра 0,05–3,5 studs/s — бег «ползком» до следующего слайда).
-- Решение: (1) снимаем ввод движка в начале RenderStep; (2) сразу после Input сами зовём Player:Move направлением
-- ядра — так в физику идёт ровно то, что посчитало ядро (стрейф без провалов, скольжение вдоль стен).
function bindEngineControls()
	RunService:BindToRenderStep(CAPTURE_STEP, Enum.RenderPriority.First.Value, function()
		local character = Players.LocalPlayer.Character
		local humanoid = character and character:FindFirstChildOfClass("Humanoid")
		engineMove = if humanoid then humanoid.MoveDirection else Vector3.zero
	end)
	RunService:BindToRenderStep(DRIVE_STEP, Enum.RenderPriority.Input.Value + 1, function()
		if controls or not ownDirection or not driveSource then
			return -- PlayerModule есть (направление ядра идёт через его moveFunction) или ввод — встроенный тач
		end
		local dir = driveSource()
		if dir then
			Players.LocalPlayer:Move(dir, false)
		end
	end)
end

-- Намерения на кадр в мировых осях. camera — текущая камера (yaw берётся из неё).
function MovementInput.read(camera: Camera, humanoid: Humanoid): MoveInput
	local camLook = camera.CFrame.LookVector
	local look = camLook
	if not enabled then
		return { move = Vector3.zero, look = look, jump = false, slide = false }
	end
	local flatLook = Vector3.new(camLook.X, 0, camLook.Z)
	flatLook = if flatLook.Magnitude > 1e-3 then flatLook.Unit else Vector3.new(0, 0, -1)
	local right = flatLook:Cross(Vector3.yAxis)
	local stick = stickVector()
	local move: Vector3
	if stick then
		move = right * stick.X + flatLook * stick.Y
		ownDirection = true
	else
		-- Тач/иное встроенное управление: направление оставляем движку, ядро задаёт только скорость (WalkSpeed).
		move = Vector3.new(engineMove.X, 0, engineMove.Z)
		ownDirection = false
	end
	-- Studio-отладка маршрутов: workspace-атрибуты BA_DebugMove (Vector3, мир), BA_DebugJump и BA_DebugSlide (bool)
	-- подменяют ввод ходьбы/прыжка/слайда. В опубликованной игре не читаются.
	local debugJump = false
	local debugSlide = false
	if isStudio then
		local dbg = workspace:GetAttribute("BA_DebugMove")
		if typeof(dbg) == "Vector3" then
			move = Vector3.new(dbg.X, 0, dbg.Z)
			ownDirection = true
		end
		debugJump = workspace:GetAttribute("BA_DebugJump") == true
		debugSlide = workspace:GetAttribute("BA_DebugSlide") == true
	end
	if move.Magnitude > 1 then
		move = move.Unit
	end
	-- lobby_v3: камера 3-го лица — корпус смотрит по ходу, а не по взгляду камеры (подменяет LobbyClient)
	if lookOverride then
		local o = lookOverride(move)
		if o then
			look = o
		end
	end
	return {
		move = move,
		look = look,
		jump = virtualJump or debugJump or jumpInput(humanoid),
		slide = debugSlide or slideHeld(),
	}
end

-- lobby_v3: куда смотрит корпус (fn(move) -> Vector3?); nil — взгляд камеры (бой от 1-го лица).
function MovementInput.setLookOverride(fn: ((move: Vector3) -> Vector3?)?)
	lookOverride = fn
end

-- Источник направления бега (MovementController: ядро текущего персонажа). nil из источника — сырой ввод.
function MovementInput.setDriveSource(source: (() -> Vector3?)?)
	driveSource = source
end

-- API для мобильных кнопок ui (и для катсцен/меню).
function MovementInput.setJump(down: boolean)
	virtualJump = down
end

function MovementInput.setSlide(down: boolean)
	virtualSlide = down
end

-- Свой джойстик ui вместо стандартного: X вправо, Y вперёд, длина 0..1. nil — вернуть стандартный.
function MovementInput.setMoveOverride(vector: Vector2?)
	moveOverride = vector
end

-- Меню/экран смерти: движение не читается.
function MovementInput.setEnabled(value: boolean)
	enabled = value
	TouchStick.setEnabled(value)
	if not value then
		virtualJump = false
		virtualSlide = false
		table.clear(slideKeysDown)
	end
end

function MovementInput.isEnabled(): boolean
	return enabled
end

return MovementInput
