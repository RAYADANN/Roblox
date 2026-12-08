--!strict
-- Анимации кита: Flipper SingleMotor + кастомный goal Ease (длительность + EasingStyle),
-- чтобы тайминги шли точно по таблице D спецификации (0,10 Quad Out и т.д.).

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")
local React = require(ReplicatedStorage:WaitForChild("Packages").React)
local Flipper = require(ReplicatedStorage:WaitForChild("Packages").Flipper)

local Motion = {}

-- Замедление всех анимаций кита для раскадровки (только Studio-проверка): LocalPlayer:SetAttribute("BA_MotionSlow", 0.05).
Motion.timeScale = 1
do
	local Players = game:GetService("Players")
	local lp = Players.LocalPlayer
	if lp then
		local function upd()
			local v = lp:GetAttribute("BA_MotionSlow")
			Motion.timeScale = if type(v) == "number" and v > 0 then v else 1
		end
		upd()
		lp:GetAttributeChangedSignal("BA_MotionSlow"):Connect(upd)
	end
end

local Ease = {}
Ease.__index = Ease

function Ease.new(target: number, duration: number, style: Enum.EasingStyle?, dir: Enum.EasingDirection?)
	return setmetatable({
		_target = target,
		_d = math.max(duration, 1e-3),
		_style = style or Enum.EasingStyle.Quint, -- по умолчанию easeOutQuint (Motion.Curve.out)
		_dir = dir or Enum.EasingDirection.Out,
		_t = 0,
		_from = nil :: number?,
	}, Ease)
end

function Ease:step(state: any, dt: number)
	if self._from == nil then
		self._from = state.value
	end
	self._t += dt * Motion.timeScale
	local a = math.clamp(self._t / self._d, 0, 1)
	local from = self._from :: number
	local v = from + (self._target - from) * TweenService:GetValue(a, self._style, self._dir)
	local done = a >= 1
	return { complete = done, value = if done then self._target else v, velocity = 0 }
end

Motion.Ease = Ease

-- ===================== MOTION-ТОКЕНЫ (одно место на весь UI; ui-polish 22.11) =====================
-- Уровень iOS / Material motion: всё на кривых Quint Out / Back и пружинах, линейных и мгновенных смен нет.
-- Новые окна берут тайминги ТОЛЬКО отсюда: Motion.D (длительности), Motion.Curve (кривые), Motion.S (пружины).

-- Длительности, сек (таблица D спецификации + полировка)
Motion.D = {
	hover = 0.12,
	press = 0.07,
	release = 0.12,
	pageIn = 0.30, -- окно: scale 0,96→1 + fade + blur
	pageOut = 0.18,
	tab = 0.22, -- фон/текст вкладки, сегменты
	tabSlide = 0.30, -- индикатор-полоска переезжает к новой вкладке
	content = 0.24, -- кроссфейд содержимого вкладки (+сдвиг Motion.Px.content)
	toggle = 0.22, -- OFF→ON: пилюля, цвет фона, цвет текста
	fill = 0.18, -- заливка деления слайдера
	fillStagger = 0.014, -- деления заливаются волной
	cardHover = 0.14,
	badge = 0.24,
	stagger = 0.035, -- лесенка строк/панелей
	count = 0.45, -- докрутка чисел
	morph = 0.26, -- превью прицела: интерполяция параметров
	color = 0.2, -- любая смена цвета
	sweep = 0.55, -- блик-свип больших кнопок (две белые косые полосы слева направо)
	idleSweep = 3.0, -- период идл-блика главной кнопки (PLAY)
}

-- Кривые
Motion.Curve = {
	out = { Enum.EasingStyle.Quint, Enum.EasingDirection.Out }, -- появление, перемещение (easeOutQuint)
	inOut = { Enum.EasingStyle.Quint, Enum.EasingDirection.InOut },
	exit = { Enum.EasingStyle.Quint, Enum.EasingDirection.In }, -- исчезновение (быстрее появления)
	back = { Enum.EasingStyle.Back, Enum.EasingDirection.Out }, -- игривый доезд
}

-- Сдвиги, design px
Motion.Px = { content = 10, pageIn = 16, exit = 10 }

-- Пружины (Flipper.Spring): частота, Гц / демпфирование. < 1 — лёгкий перелёт (живой отскок).
Motion.S = {
	hover = { frequency = 5.5, dampingRatio = 0.72 },
	press = { frequency = 9, dampingRatio = 1 },
	release = { frequency = 4.5, dampingRatio = 0.62 }, -- ui-fix4: было 0.5
	pop = { frequency = 4, dampingRatio = 0.52 }, -- ui-fix4: было 0.45
	slide = { frequency = 3.6, dampingRatio = 0.78 }, -- пилюля тумблера, индикатор вкладок
	soft = { frequency = 3, dampingRatio = 1 },
	-- ui-fix4: прокрутка (Kit.Scroll). Колесо — быстрая критическая пружина (докатывается без перелёта),
	-- scrollTo — переезд к якорю/странице, snap — доводка карусели к ближайшей карточке с лёгким «дыханием»,
	-- edge — резиновый край: возврат после перетяга/броска за край, без колебаний.
	scrollWheel = { frequency = 5.2, dampingRatio = 1 },
	scrollTo = { frequency = 3.4, dampingRatio = 1 },
	scrollSnap = { frequency = 3.2, dampingRatio = 0.86 },
	scrollEdge = { frequency = 3.6, dampingRatio = 1 },
}

-- ui-fix4: параметры прокрутки. decay — постоянная времени инерции броска, с (iOS ≈ 0,33);
-- rubber — жёсткость резинового края (iOS 0,55); slop — порог начала перетаскивания, px экрана;
-- maxFling — потолок скорости броска, единиц/с.
Motion.Scroll = { decay = 0.34, rubber = 0.55, slop = 8, maxFling = 5200, edgeVel = 2400 }

export type Motor = any

-- Binding + мотор. to(target, dur, style, dir) / set(v) мгновенно.
function Motion.useMotor(initial: number): (any, Motor)
	local binding, setBinding = React.useBinding(initial)
	local ref = React.useRef(nil :: any)
	if ref.current == nil then
		local m = Flipper.SingleMotor.new(initial)
		m:onStep(setBinding)
		ref.current = m
	end
	React.useEffect(function()
		return function()
			if ref.current then
				ref.current:destroy()
			end
		end
	end, {})
	return binding, ref.current
end

function Motion.to(motor: Motor, target: number, duration: number, style: Enum.EasingStyle?, dir: Enum.EasingDirection?)
	motor:setGoal(Ease.new(target, duration, style, dir))
end

-- Анимация с явной стартовой точки (повторяющиеся эффекты: блик-свип и т.п.).
function Motion.fromTo(motor: Motor, from: number, target: number, duration: number, style: Enum.EasingStyle?, dir: Enum.EasingDirection?)
	local g = Ease.new(target, duration, style, dir)
	g._from = from
	motor:setGoal(g)
end

function Motion.set(motor: Motor, value: number)
	motor:setGoal(Flipper.Instant.new(value))
end

-- Пружина по пресету Motion.S (сохраняет скорость при смене цели — без рывков).
function Motion.spring(motor: Motor, target: number, preset: string?)
	local s = Motion.S[preset or "soft"] or Motion.S.soft
	local inner = Flipper.Spring.new(target, s)
	motor:setGoal({
		step = function(_, state: any, dt: number)
			return inner:step(state, dt * Motion.timeScale)
		end,
	})
end
-- Пружина с явной стартовой точки (pop бейджа и т.п.): значение ставится сразу, без кадра задержки.
function Motion.springFrom(motor: Motor, from: number, target: number, preset: string?)
	motor._state = { complete = false, value = from, velocity = 0 }
	Motion.spring(motor, target, preset)
end
-- Готовые реакции на ввод (все кнопки кита): hover — мягкая пружина, press — быстрая без перелёта,
-- release — пружина с отскоком.
function Motion.hover(motor: Motor, target: number)
	Motion.spring(motor, target, "hover")
end
function Motion.press(motor: Motor, target: number)
	Motion.spring(motor, target, "press")
end
function Motion.release(motor: Motor, target: number)
	Motion.spring(motor, target, "release")
end

-- Значение, которое само анимируется к props-значению при каждом изменении (число → binding).
-- mode: "ease" (Motion.D[dur] Quint Out) или имя пружины из Motion.S.
function Motion.useAnimated(value: number, dur: number?, mode: string?): any
	local b, m = Motion.useMotor(value)
	React.useEffect(function()
		if mode and Motion.S[mode] then
			Motion.spring(m, value, mode)
		else
			Motion.to(m, value, dur or Motion.D.tab)
		end
	end, { value })
	return b
end

-- Цвет, который плавно перетекает к новому значению (никаких мгновенных смен цвета).
function Motion.useAnimatedColor(color: Color3, dur: number?): any
	local fromRef = React.useRef(color)
	local toRef = React.useRef(color)
	local t, tm = Motion.useMotor(1)
	React.useEffect(function()
		if toRef.current == color then
			return
		end
		-- старт — текущий видимый цвет (если смена пришла посреди анимации)
		local cur = t:getValue()
		fromRef.current = (fromRef.current :: Color3):Lerp(toRef.current :: Color3, math.clamp(cur, 0, 1))
		toRef.current = color
		Motion.fromTo(tm, 0, 1, dur or Motion.D.color)
	end, { color })
	return t:map(function(v: number): Color3
		return (fromRef.current :: Color3):Lerp(toRef.current :: Color3, math.clamp(v, 0, 1))
	end)
end

-- Число докручивается (текст): binding строки по format.
function Motion.useCountText(value: number, format: (number) -> string, dur: number?): any
	local b = Motion.useAnimated(value, dur or Motion.D.count)
	return b:map(function(v: number): string
		return format(v)
	end)
end

function Motion.lerpColor(a: Color3, b: Color3): (number) -> Color3
	return function(t: number): Color3
		return a:Lerp(b, math.clamp(t, 0, 1))
	end
end

return Motion
