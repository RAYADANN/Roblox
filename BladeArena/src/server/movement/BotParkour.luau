--!strict
-- Паркур ботов на сервере тем же ядром, что у игроков (shared/movement/ParkourMotor).
-- Подключение (coder-systems, один раз при старте матча):
--   BotNavigator.setTraversalHook(BotParkour.traversalHook)
-- Хук берёт отрезок пути, если на нём прыжок или подъём (перелаз/подъём/прыжок ведёт ядро), держит
-- атрибут модели Traversing = true, пока ведёт, и отдаёт бота навигатору, когда закончил.
-- BotParkour.drive — общий случай для ИИ: «веди бота этими намерениями N секунд» (слайд, стена).

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local MovementConfig = require(ReplicatedStorage.shared.config.MovementConfig)
local ParkourMotor = require(ReplicatedStorage.shared.movement.ParkourMotor)

type MoveInput = ParkourMotor.MoveInput

local BotParkour = {}

local TRAVERSE_TIMEOUT = 1.6 -- с: дольше — отдаём навигатору (не застреваем навсегда)
local REACH = 1.5 -- studs по горизонтали до точки: «дошёл»
local JUMP_HOLD = 0.15 -- с удержания «прыжка» в начале отрезка
local MIN_RISE = MovementConfig.Vault.MinHeight -- ниже — обычная ступенька Humanoid

-- Намерения на кадр: (t — время с начала, motor) -> MoveInput? ; nil — закончить.
export type InputFn = (t: number, motor: ParkourMotor.ParkourMotor) -> MoveInput?

local active: { [Model]: boolean } = {}

-- Ведёт бота ядром паркура, пока inputFn не вернёт nil или не выйдет maxTime. onDone — по окончании.
function BotParkour.drive(bot: Model, inputFn: InputFn, maxTime: number, onDone: (() -> ())?): boolean
	if active[bot] then
		return false
	end
	local motor = ParkourMotor.new(bot)
	if not motor then
		return false
	end
	active[bot] = true
	bot:SetAttribute("Traversing", true)
	local t = 0
	local conn: RBXScriptConnection? = nil
	local function finish()
		if conn then
			conn:Disconnect()
			conn = nil
		end
		motor:destroy()
		active[bot] = nil
		if bot.Parent then
			bot:SetAttribute("Traversing", false)
		end
		if onDone then
			onDone()
		end
	end
	conn = RunService.PreSimulation:Connect(function(dt: number)
		t += dt
		local humanoid = bot:FindFirstChildOfClass("Humanoid")
		if not bot.Parent or not humanoid or humanoid.Health <= 0 or t > maxTime then
			finish()
			return
		end
		local input = inputFn(t, motor)
		if not input then
			finish()
			return
		end
		motor:step(dt, input)
	end)
	return true
end

local function needsParkour(from: PathWaypoint, to: PathWaypoint): boolean
	if to.Action == Enum.PathWaypointAction.Jump then
		return true
	end
	local rise = to.Position.Y - from.Position.Y
	return rise >= MIN_RISE and rise <= MovementConfig.Climb.MaxHeight
end

-- Хук для BotNavigator.setTraversalHook.
function BotParkour.traversalHook(bot: Model, _humanoid: Humanoid, from: PathWaypoint, to: PathWaypoint): boolean
	if not needsParkour(from, to) then
		return false
	end
	local root = bot:FindFirstChild("HumanoidRootPart")
	if not root or not root:IsA("BasePart") then
		return false
	end
	local target = to.Position
	local sawTraverse = false
	return BotParkour.drive(bot, function(t, motor)
		local state = motor:getState()
		if state == "Vault" or state == "Climb" then
			sawTraverse = true
		end
		local delta = target - root.Position
		local flat = Vector3.new(delta.X, 0, delta.Z)
		local reached = flat.Magnitude <= REACH and math.abs(delta.Y) < 4
		if (reached or sawTraverse) and state == "Run" then
			return nil -- на месте / перелез и встал: навигатор продолжает
		end
		local dir = if flat.Magnitude > 0.1 then flat.Unit else root.CFrame.LookVector
		return {
			move = dir,
			look = dir,
			jump = t < JUMP_HOLD,
			slide = false,
		}
	end, TRAVERSE_TIMEOUT)
end

return BotParkour
