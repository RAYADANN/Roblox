--!strict
-- Динамический стик движения на телефоне (mobile_input_v1, как в RA): касание в левой зоне экрана ставит центр
-- стика под палец, отклонение пальца = вектор ходьбы. Правая зона — обзор (LookInput), кнопки ui — GuiButton
-- (их касания приходят processed и сюда не попадают). Мультитач: у стика своё касание, у обзора своё.
-- Логика здесь, визуал — ui (arena/mobile/MobileStick) через getVisual + Changed. Числа — MovementConfig.TouchStick.

local GuiService = game:GetService("GuiService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local UserInputService = game:GetService("UserInputService")
local Workspace = game:GetService("Workspace")

local MovementConfig = require(ReplicatedStorage.shared.config.MovementConfig)
local Signal = require(ReplicatedStorage.Packages.Signal)

export type Config = typeof(MovementConfig.TouchStick)
export type Visual = { active: boolean, origin: Vector2, knob: Vector2, radius: number }

local TouchStick = {}

TouchStick.Changed = Signal.new() -- () — начало/движение/конец касания стика (для визуала ui)

local cfg: Config = MovementConfig.TouchStick
local touch: InputObject? = nil
local origin = Vector2.zero
local finger = Vector2.zero
local radius = 60
local vector = Vector2.zero
local enabled = true
local started = false

-- Размер экрана в координатах касаний (без верхней полосы Roblox).
local function inputViewport(): Vector2
	local camera = Workspace.CurrentCamera
	local size = if camera then camera.ViewportSize else Vector2.new(1280, 720)
	local inset = GuiService:GetGuiInset()
	return Vector2.new(size.X, size.Y - inset.Y)
end

function TouchStick.radiusFor(viewport: Vector2, config: Config?): number
	local c = config or cfg
	return math.max(c.MinRadiusPx, math.min(viewport.X, viewport.Y) * c.RadiusFrac)
end

-- Касание в зоне стика? (Доля ширины экрана, общая с LookInput.)
function TouchStick.inZone(position: Vector2, viewport: Vector2?): boolean
	local vp = viewport or inputViewport()
	return position.X < vp.X * cfg.ZoneFrac
end

-- Чистая математика (тестируется без касаний): центр + палец → вектор (X вправо, Y вперёд, 0..1) и новый центр.
function TouchStick.compute(center: Vector2, pos: Vector2, r: number, config: Config?): (Vector2, Vector2)
	local c = config or cfg
	local delta = pos - center
	local dist = delta.Magnitude
	if c.FollowFinger and dist > r then
		center = pos - delta.Unit * r
		delta = pos - center
		dist = r
	end
	local rel = dist / math.max(r, 1)
	if rel <= c.Deadzone or dist < 1e-3 then
		return Vector2.zero, center
	end
	local m = math.clamp((rel - c.Deadzone) / math.max(c.FullAt - c.Deadzone, 1e-3), 0, 1) ^ c.Exponent
	local dir = delta / dist
	return Vector2.new(dir.X, -dir.Y) * m, center -- экран: Y вниз → «вперёд» = вверх
end

local function clampOrigin(pos: Vector2, vp: Vector2, r: number): Vector2
	local margin = r * cfg.EdgeMarginFrac
	return Vector2.new(
		math.clamp(pos.X, margin, math.max(margin, vp.X - margin)),
		math.clamp(pos.Y, margin, math.max(margin, vp.Y - margin))
	)
end

local function reset()
	if touch == nil and vector == Vector2.zero then
		return
	end
	touch = nil
	vector = Vector2.zero
	TouchStick.Changed:Fire()
end

local function update(pos: Vector2)
	finger = pos
	vector, origin = TouchStick.compute(origin, pos, radius)
	TouchStick.Changed:Fire()
end

-- Обработчики открыты для проверки в Studio (симуляция касаний) — в игре их зовёт только UserInputService.
function TouchStick.onBegan(input: InputObject, processed: boolean)
	if processed or not enabled or touch or input.UserInputType ~= Enum.UserInputType.Touch then
		return
	end
	local pos = Vector2.new(input.Position.X, input.Position.Y)
	local vp = inputViewport()
	if not TouchStick.inZone(pos, vp) then
		return
	end
	touch = input
	radius = TouchStick.radiusFor(vp)
	origin = clampOrigin(pos, vp, radius)
	update(pos)
end

function TouchStick.onChanged(input: InputObject)
	if input == touch then
		update(Vector2.new(input.Position.X, input.Position.Y))
	end
end

function TouchStick.onEnded(input: InputObject)
	if input == touch then
		reset()
	end
end

function TouchStick.start()
	if started then
		return
	end
	started = true
	UserInputService.InputBegan:Connect(TouchStick.onBegan)
	UserInputService.InputChanged:Connect(TouchStick.onChanged)
	UserInputService.InputEnded:Connect(TouchStick.onEnded)
	UserInputService.WindowFocusReleased:Connect(reset)
end

-- Работает ли стик на этом устройстве (есть тач и модуль запущен).
function TouchStick.isAvailable(): boolean
	return started and UserInputService.TouchEnabled
end

function TouchStick.isActive(): boolean
	return touch ~= nil
end

function TouchStick.getVector(): Vector2
	return vector
end

-- Для визуала: позиции в координатах касаний (как InputObject.Position; ui вычитает AbsolutePosition корня).
function TouchStick.getVisual(): Visual
	local delta = finger - origin
	if delta.Magnitude > radius then
		delta = delta.Unit * radius
	end
	return { active = touch ~= nil, origin = origin, knob = origin + delta, radius = radius }
end

-- Меню / смерть: стик отпускается и не ловит касания.
function TouchStick.setEnabled(value: boolean)
	enabled = value
	if not value then
		reset()
	end
end

return TouchStick
