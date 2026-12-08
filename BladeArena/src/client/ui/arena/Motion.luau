--!strict
-- Время и кривые для экранов матча. Один источник «сейчас» для клиента и stories.

local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local React = require(ReplicatedStorage:WaitForChild("Packages").React)

local Motion = {}

-- Серверное время (как у MatchClient). В режиме редактирования Studio — запасной вариант.
function Motion.serverNow(): number
	local ok, t = pcall(function()
		return workspace:GetServerTimeNow()
	end)
	return if ok then t else os.time()
end

function Motion.clamp01(t: number): number
	return math.clamp(t, 0, 1)
end

function Motion.outCubic(t: number): number
	t = math.clamp(t, 0, 1)
	return 1 - (1 - t) ^ 3
end

function Motion.outBack(t: number): number
	t = math.clamp(t, 0, 1)
	local c1 = 1.70158
	local c3 = c1 + 1
	return 1 + c3 * (t - 1) ^ 3 + c1 * (t - 1) ^ 2
end

-- Прозрачность «жизни» элемента: появление за fadeIn, исчезновение за fadeOut перед концом life.
function Motion.lifeAlpha(age: number, life: number, fadeIn: number, fadeOut: number): number
	if age < 0 or age >= life then
		return 1
	end
	if age < fadeIn then
		return 1 - Motion.outCubic(age / fadeIn)
	end
	local left = life - age
	if left < fadeOut then
		return 1 - left / fadeOut
	end
	return 0
end

-- Пружинный «пик» масштаба: 1 → peak → 1 за dur (для pop-появлений по времени).
function Motion.popScale(age: number, from: number, dur: number): number
	if age >= dur then
		return 1
	end
	return from + (1 - from) * Motion.outBack(age / dur)
end

-- Часы кадра: binding os.clock(), обновляется каждый Heartbeat (работает и в Hoarcekat).
function Motion.useClock(): any
	local clock, setClock = React.useBinding(os.clock())
	React.useEffect(function()
		local conn = RunService.Heartbeat:Connect(function()
			setClock(os.clock())
		end)
		return function()
			conn:Disconnect()
		end
	end, {})
	return clock
end

-- Пульс UIScale при смене value (числа, стрик): ref вешается на UIScale.
function Motion.usePulse(value: any, peak: number?): any
	local ref = React.useRef(nil :: UIScale?)
	local first = React.useRef(true)
	React.useEffect(function()
		if first.current then
			first.current = false
			return
		end
		local scale = ref.current
		if scale then
			scale.Scale = peak or 1.2
			TweenService:Create(scale, TweenInfo.new(0.25, Enum.EasingStyle.Back, Enum.EasingDirection.Out), {
				Scale = 1,
			}):Play()
		end
	end, { value })
	return ref
end

-- Нажатие: сжатие 0.93 и отскок (ref на UIScale).
function Motion.press(scale: UIScale?, down: boolean)
	if not scale then
		return
	end
	local info = if down
		then TweenInfo.new(0.08, Enum.EasingStyle.Quad, Enum.EasingDirection.Out)
		else TweenInfo.new(0.2, Enum.EasingStyle.Back, Enum.EasingDirection.Out)
	TweenService:Create(scale, info, { Scale = if down then 0.93 else 1 }):Play()
end

return Motion
