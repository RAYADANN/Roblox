--!strict
-- ui-fix4 (Daniil: «Battle Pass не прокручивается мышью, тачем тоже»). Общая плавная прокрутка кита.
--
-- Один движок физики (Engine) на все прокручиваемые области UI:
--   * колесо мыши — пружина Motion.S.scrollWheel к накопленной цели (быстрые щелчки складываются, без рывков);
--     у горизонтальных лент вертикальное колесо листает по горизонтали;
--   * перетаскивание мышью и свайп пальцем — содержимое идёт за курсором 1:1, после отпускания — инерция
--     (экспоненциальное затухание Motion.Scroll.decay), у каруселей — доводка к ближайшей карточке (scrollSnap);
--   * резиновый край: за границей содержимое тянется с сопротивлением (формула iOS, Motion.Scroll.rubber),
--     бросок в край даёт мягкий перелёт и возврат пружиной scrollEdge;
--   * клик после перетаскивания не срабатывает (Scroll.clickBlocked() — проверяют Kit.Button, RarityCard и др.).
-- Движок тикает в RenderStepped только пока движется; в покое соединения нет.
--
-- Два способа подключить:
--   Scroll.Frame — замена ScrollingFrame (те же свойства + axis / api / frameRef / wheelStep / enabled).
--     Нативная прокрутка выключена, CanvasPosition ведёт движок; резиновый край — сдвиг внутренней рамки Content.
--     Внешний код, читающий CanvasPosition / AbsoluteCanvasSize (якоря магазина, затухание фильтра), работает как раньше.
--   Scroll.useCarousel — для своих лент (Battle Pass, Ranked Pass): возвращает binding позиции (design px),
--     движок (scrollTo / jump / goal) и ref области ввода.

local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")
local GuiService = game:GetService("GuiService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local React = require(ReplicatedStorage:WaitForChild("Packages").React)
local Motion = require(script.Parent.Motion)
local e = React.createElement

local Scroll = {}

-- ===== Клик после перетаскивания =====
local blockUntil = 0
local activeDrags = 0
function Scroll.clickBlocked(): boolean
	return activeDrags > 0 or os.clock() < blockUntil
end

-- ===== Геометрия =====
-- Итоговый масштаб UIScale от объекта до ScreenGui (design px → px экрана).
local function scaleOf(g: Instance?): number
	local s = 1
	local node = g
	while node and not node:IsA("LayerCollector") do
		local u = node:FindFirstChildWhichIsA("UIScale")
		if u then
			s *= (u :: UIScale).Scale
		end
		node = node.Parent
	end
	return if s > 1e-3 then s else 1
end
Scroll.scaleOf = scaleOf

-- Видим ли объект на экране (вся цепочка Visible, ScreenGui.Enabled, не погашен CanvasGroup).
local function onScreen(g: GuiObject): boolean
	if g.AbsoluteSize.X < 2 or g.AbsoluteSize.Y < 2 then
		return false
	end
	local node: Instance? = g
	while node do
		if node:IsA("GuiObject") then
			if not (node :: GuiObject).Visible then
				return false
			end
			if node:IsA("CanvasGroup") and (node :: CanvasGroup).GroupTransparency > 0.9 then
				return false
			end
		elseif node:IsA("LayerCollector") then
			return (node :: LayerCollector).Enabled
		end
		node = node.Parent
	end
	return false
end

-- InputObject.Position и AbsolutePosition — в одной системе координат (от низа верхней полосы Roblox; у ScreenGui
-- с IgnoreGuiInset AbsolutePosition верха экрана = −inset). bugfix_v1 24.11: раньше здесь прибавлялся GetGuiInset —
-- зона ввода съезжала на 58 px вниз: лента фильтров Loadout (высота 28) не ловила колесо/свайп («дальше Tanto не
-- листается»), у сетки и лент низ зоны уходил за край.
local function inside(g: GuiObject?, pos: Vector2): boolean
	if not g or not onScreen(g) then
		return false
	end
	local p = pos
	local a, s = g.AbsolutePosition, g.AbsoluteSize
	return p.X >= a.X and p.X <= a.X + s.X and p.Y >= a.Y and p.Y <= a.Y + s.Y
end

-- Резиновый край (iOS): x — перетяг, d — размер окна. Растёт всё медленнее, никогда не больше d.
local function rubber(x: number, d: number): number
	local c = Motion.Scroll.rubber
	return (1 - 1 / (x * c / d + 1)) * d
end

-- ===== Движок =====
export type Engine = {
	pos: number,
	vel: number,
	min: number,
	max: number,
	dim: number,
	snap: number?,
	mode: string, -- rest | drag | decay | spring
	target: number?,
	goal: (self: Engine) -> number,
	jump: (self: Engine, p: number) -> (),
	scrollTo: (self: Engine, p: number, preset: string?) -> (),
	wheel: (self: Engine, delta: number) -> (),
	setBounds: (self: Engine, min: number, max: number, dim: number?) -> (),
	destroy: (self: Engine) -> (),
	[string]: any,
}

local Engine = {}
Engine.__index = Engine

function Engine.new(onChange: (number) -> (), initial: number?): Engine
	local self = setmetatable({
		pos = initial or 0,
		vel = 0,
		min = 0,
		max = 0,
		dim = 400,
		snap = nil,
		mode = "rest",
		target = nil,
		preset = Motion.S.scrollTo,
		onChange = onChange,
		conn = nil,
		samples = {},
		base = 0,
	}, Engine)
	return self :: any
end

function Engine:_clamp(p: number): number
	return math.clamp(p, self.min, self.max)
end
function Engine:_emit()
	self.onChange(self.pos)
end
function Engine:_run()
	if self.conn then
		return
	end
	self.conn = RunService.RenderStepped:Connect(function(dt: number)
		if not self:_step(math.min(dt, 0.1) * Motion.timeScale) then
			if self.conn then
				self.conn:Disconnect()
				self.conn = nil
			end
		end
	end)
end
function Engine:destroy()
	if self.conn then
		self.conn:Disconnect()
		self.conn = nil
	end
end

function Engine:goal(): number
	if self.mode == "spring" and self.target then
		return self.target
	end
	return self.pos
end

function Engine:setBounds(min: number, max: number, dim: number?)
	self.min, self.max = min, math.max(min, max)
	if dim and dim > 1 then
		self.dim = dim
	end
	if self.mode == "rest" then
		local c = self:_clamp(self.pos)
		if c ~= self.pos then
			self.pos = c
			self:_emit()
		end
	elseif self.mode == "spring" and self.target then
		self.target = self:_clamp(self.target)
		self:_run()
	end
end

function Engine:jump(p: number)
	self.mode, self.vel, self.target = "rest", 0, nil
	self.pos = self:_clamp(p)
	self:_emit()
end

function Engine:_snapped(p: number): number
	local s = self.snap
	if s and s > 0 then
		return math.floor((p - self.min) / s + 0.5) * s + self.min
	end
	return p
end

function Engine:scrollTo(p: number, preset: string?)
	if self.mode == "drag" then
		return
	end
	self.target = self:_clamp(p)
	self.mode = "spring"
	self.preset = Motion.S[preset or "scrollTo"] or Motion.S.scrollTo
	self:_run()
end

-- Колесо: цель копится от текущей цели (а не от позиции) — серия щелчков едет одним плавным движением.
function Engine:wheel(delta: number)
	if self.mode == "drag" then
		return
	end
	local t = self:goal() + delta
	if self.snap then
		t = self:_snapped(t)
	end
	self:scrollTo(t, "scrollWheel")
end

function Engine:dragBegin()
	self.mode, self.target, self.vel = "drag", nil, 0
	-- пойманная за краем лента: базой берём «сырую» позицию (обратная резинка) — без скачка под пальцем
	local p, d, c = self.pos, self.dim, Motion.Scroll.rubber
	local function unrubber(y: number): number
		local k = math.min(y / d, 0.95)
		return d / c * (1 / (1 - k) - 1)
	end
	if p < self.min then
		self.base = self.min - unrubber(self.min - p)
	elseif p > self.max then
		self.base = self.max + unrubber(p - self.max)
	else
		self.base = p
	end
	self.samples = { { t = os.clock(), p = self.pos } }
end

function Engine:dragMove(d: number)
	if self.mode ~= "drag" then
		return
	end
	local raw = self.base - d
	local p = raw
	if raw < self.min then
		p = self.min - rubber(self.min - raw, self.dim)
	elseif raw > self.max then
		p = self.max + rubber(raw - self.max, self.dim)
	end
	self.pos = p
	local s = self.samples
	table.insert(s, { t = os.clock(), p = p })
	if #s > 8 then
		table.remove(s, 1)
	end
	self:_emit()
end

function Engine:dragEnd()
	if self.mode ~= "drag" then
		return
	end
	local now = os.clock()
	local s = self.samples
	local first, last = nil, s[#s]
	for _, it in s do
		if now - it.t <= 0.1 then
			first = it
			break
		end
	end
	local v = 0
	-- палец замер перед отпусканием (> 60 мс без движения) — броска нет
	if first and last and last.t - first.t > 0.008 and now - last.t < 0.06 then
		v = (last.p - first.p) / (last.t - first.t)
	end
	local cap = Motion.Scroll.maxFling
	v = math.clamp(v, -cap, cap)
	self.vel = v
	if self.pos < self.min or self.pos > self.max then
		self.target = self:_clamp(self.pos)
		self.mode = "spring"
		self.preset = Motion.S.scrollEdge
	elseif self.snap then
		-- карусель: куда бы доехала инерция → ближайшая карточка, туда пружиной с текущей скоростью
		self.target = self:_clamp(self:_snapped(self.pos + v * Motion.Scroll.decay))
		self.mode = "spring"
		self.preset = Motion.S.scrollSnap
	else
		self.mode = "decay"
	end
	self:_run()
end

function Engine:_step(dt: number): boolean
	if dt <= 0 then
		return self.mode ~= "rest"
	end
	if self.mode == "decay" then
		local tau = Motion.Scroll.decay
		local k = math.exp(-dt / tau)
		self.pos += self.vel * tau * (1 - k) -- точный интеграл затухания за кадр
		self.vel *= k
		if self.pos < self.min or self.pos > self.max then
			-- бросок в край: мягкий перелёт и возврат (скорость в край ограничена — перелёт не больше ~50 px)
			local ev = Motion.Scroll.edgeVel
			self.vel = math.clamp(self.vel, -ev, ev)
			self.target = self:_clamp(self.pos)
			self.mode = "spring"
			self.preset = Motion.S.scrollEdge
		elseif math.abs(self.vel) < 6 then
			self.mode, self.vel = "rest", 0
			self:_emit()
			return false
		end
		self:_emit()
		return true
	elseif self.mode == "spring" and self.target then
		local pr = self.preset
		local w = 2 * math.pi * pr.frequency
		local z = pr.dampingRatio
		local n = math.max(1, math.ceil(dt * 240))
		local h = dt / n
		local target = self.target :: number
		for _ = 1, n do
			local a = w * w * (target - self.pos) - 2 * z * w * self.vel
			self.vel += a * h
			self.pos += self.vel * h
		end
		if math.abs(target - self.pos) < 0.25 and math.abs(self.vel) < 4 then
			self.pos, self.vel, self.mode, self.target = target, 0, "rest", nil
			self:_emit()
			return false
		end
		self:_emit()
		return true
	end
	return false
end

Scroll.Engine = Engine

-- ===== Ввод =====
export type InputOpts = {
	axis: string, -- "X" | "Y"
	enabled: boolean?,
	wheel: boolean?, -- false — колесо не трогаем
	wheelRef: { current: any }?, -- область колеса (по умолчанию — та же, что и для перетаскивания)
	unitsPerPx: () -> number, -- px экрана → единицы движка
	wheelStep: () -> number, -- единиц движка на один щелчок колеса
}

function Scroll.useInput(ref: { current: any }, engine: Engine, opts: InputOpts)
	local optsRef = React.useRef(opts)
	optsRef.current = opts
	React.useEffect(function()
		if opts.enabled == false then
			return nil
		end
		local cand: any = nil
		local function release(byEnd: boolean)
			if cand and cand.started then
				activeDrags = math.max(0, activeDrags - 1)
				blockUntil = os.clock() + 0.12
				;(engine :: any):dragEnd()
			end
			cand = nil
		end
		local c1 = UserInputService.InputBegan:Connect(function(input: InputObject)
			local t = input.UserInputType
			if t ~= Enum.UserInputType.MouseButton1 and t ~= Enum.UserInputType.Touch then
				return
			end
			if cand then
				return
			end
			local pos = Vector2.new(input.Position.X, input.Position.Y)
			if not inside(ref.current, pos) then
				return
			end
			cand = { input = input, touch = t == Enum.UserInputType.Touch, start = pos, started = false, dead = false }
			-- лента ещё летит после броска — касание сразу её «ловит» (как в iOS), клик при этом не срабатывает
			if engine.mode == "decay" or (engine.mode == "spring" and math.abs(engine.vel) > 60) then
				cand.started = true
				activeDrags += 1
				;(engine :: any):dragBegin()
			end
		end)
		local c2 = UserInputService.InputChanged:Connect(function(input: InputObject)
			local t = input.UserInputType
			local o = optsRef.current
			if t == Enum.UserInputType.MouseWheel then
				if o.wheel == false then
					return
				end
				local pos = Vector2.new(input.Position.X, input.Position.Y)
				local area = if o.wheelRef then o.wheelRef.current else ref.current
				if inside(area, pos) then
					engine:wheel(-input.Position.Z * o.wheelStep())
				end
				return
			end
			if not cand or cand.dead then
				return
			end
			if cand.touch then
				if input ~= cand.input then
					return
				end
			elseif t ~= Enum.UserInputType.MouseMovement then
				return
			end
			local pos = Vector2.new(input.Position.X, input.Position.Y)
			local d = pos - cand.start
			local along = if o.axis == "X" then d.X else d.Y
			local cross = if o.axis == "X" then d.Y else d.X
			if not cand.started then
				local slop = Motion.Scroll.slop
				if math.abs(along) < slop and math.abs(cross) < slop then
					return
				end
				if math.abs(cross) > math.abs(along) then
					cand.dead = true -- жест поперёк ленты — не наш (не мешаем соседней прокрутке/камере)
					return
				end
				cand.started = true
				cand.start = pos -- без скачка на величину порога
				activeDrags += 1
				;(engine :: any):dragBegin()
				return
			end
			;(engine :: any):dragMove(along * o.unitsPerPx())
		end)
		local c3 = UserInputService.InputEnded:Connect(function(input: InputObject)
			if not cand then
				return
			end
			if cand.touch then
				if input ~= cand.input then
					return
				end
			elseif input.UserInputType ~= Enum.UserInputType.MouseButton1 then
				return
			end
			release(true)
		end)
		return function()
			c1:Disconnect()
			c2:Disconnect()
			c3:Disconnect()
			release(false)
		end
	end, { opts.enabled ~= false, engine } :: { any })
end

-- ===== Scroll.Frame: ScrollingFrame с плавной прокруткой =====
local CUSTOM = { axis = true, enabled = true, api = true, frameRef = true, wheelStep = true, children = true, AutomaticCanvasSize = true }

function Scroll.Frame(props: any)
	local own = React.useRef(nil :: ScrollingFrame?)
	local sfRef = props.frameRef or own
	local axis: string = props.axis or (if props.ScrollingDirection == Enum.ScrollingDirection.X then "X" else "Y")
	local auto: Enum.AutomaticSize? = props.AutomaticCanvasSize
	local offset, setOffset = React.useBinding(0)
	local contentRef = React.useRef(nil :: Frame?)

	local engRef = React.useRef(nil :: any)
	if engRef.current == nil then
		engRef.current = Engine.new(function(pos: number)
			local sf = sfRef.current
			if not sf then
				return
			end
			local eng = engRef.current
			local c = math.clamp(pos, 0, eng.max)
			local cp = sf.CanvasPosition
			sf.CanvasPosition = if axis == "X" then Vector2.new(c, cp.Y) else Vector2.new(cp.X, c)
			setOffset((c - pos) / scaleOf(sf))
		end)
	end
	local eng: Engine = engRef.current

	React.useEffect(function()
		local sf = sfRef.current
		if not sf then
			return nil
		end
		local function sync()
			if auto ~= nil and auto ~= Enum.AutomaticSize.None and contentRef.current then
				-- размер холста — по содержимому (своя «автоматика»: штатная учла бы сдвиг резинового края)
				local cs = contentRef.current.AbsoluteSize / scaleOf(sf)
				sf.CanvasSize = if axis == "X" then UDim2.fromOffset(cs.X, 0) else UDim2.fromOffset(0, cs.Y)
			end
			local canvas = if axis == "X" then sf.AbsoluteCanvasSize.X else sf.AbsoluteCanvasSize.Y
			local win = if axis == "X" then sf.AbsoluteWindowSize.X else sf.AbsoluteWindowSize.Y
			eng:setBounds(0, canvas - win, win)
		end
		local conns = {
			sf:GetPropertyChangedSignal("AbsoluteCanvasSize"):Connect(sync),
			sf:GetPropertyChangedSignal("AbsoluteWindowSize"):Connect(sync),
		}
		if contentRef.current then
			table.insert(conns, contentRef.current:GetPropertyChangedSignal("AbsoluteSize"):Connect(sync))
		end
		sync()
		-- старт с текущей позиции (окно перемонтировано / CanvasPosition задан снаружи)
		eng.pos = if axis == "X" then sf.CanvasPosition.X else sf.CanvasPosition.Y
		if props.api then
			props.api.current = {
				frame = sf,
				engine = eng,
				scrollTo = function(p: number, instant: boolean?)
					if instant then
						eng:jump(p)
					else
						eng:scrollTo(p)
					end
				end,
			}
		end
		return function()
			for _, c in conns do
				c:Disconnect()
			end
			eng:destroy()
		end
	end, {})

	Scroll.useInput(sfRef, eng, {
		axis = axis,
		enabled = props.enabled ~= false,
		unitsPerPx = function()
			return 1 -- CanvasPosition — в px экрана
		end,
		wheelStep = function()
			return (props.wheelStep or 150) * scaleOf(sfRef.current)
		end,
	})

	local native: { [any]: any } = {}
	for k, v in props do
		if not CUSTOM[k] then
			native[k] = v
		end
	end
	native.ref = sfRef
	native.ScrollingEnabled = false
	native.ElasticBehavior = Enum.ElasticBehavior.Never
	native.ScrollingDirection = if axis == "X" then Enum.ScrollingDirection.X else Enum.ScrollingDirection.Y
	local autoOn = auto ~= nil and auto ~= Enum.AutomaticSize.None
	if autoOn then
		native.CanvasSize = nil -- ставит sync() по содержимому
	end
	return e("ScrollingFrame", native, {
		Content = e("Frame", {
			ref = contentRef,
			Name = "Content",
			BackgroundTransparency = 1,
			Size = if autoOn then (if axis == "X" then UDim2.fromScale(0, 1) else UDim2.fromScale(1, 0)) else UDim2.fromScale(1, 1),
			AutomaticSize = if autoOn then auto else Enum.AutomaticSize.None,
			Position = offset:map(function(o: number)
				return if axis == "X" then UDim2.fromOffset(o, 0) else UDim2.fromOffset(0, o)
			end),
		}, props.children),
	})
end

-- ===== Карусель (своя лента: Battle Pass, Ranked Pass) =====
export type CarouselOpts = {
	axis: string?,
	min: number,
	max: number,
	snap: number?, -- шаг карточки (доводка после броска, колесо — по одной карточке)
	dim: number?, -- ширина окна ленты (для резинового края), единицы движка
	initial: number?,
	enabled: boolean?,
	wheelRef: { current: any }?,
	onChange: ((number) -> ())?,
}

function Scroll.useCarousel(opts: CarouselOpts): (any, Engine, { current: any })
	local ref = React.useRef(nil :: GuiObject?)
	local pos, setPos = React.useBinding(opts.initial or 0)
	local cbRef = React.useRef(opts.onChange)
	cbRef.current = opts.onChange
	local engRef = React.useRef(nil :: any)
	if engRef.current == nil then
		engRef.current = Engine.new(function(p: number)
			setPos(p)
			local cb = cbRef.current
			if cb then
				cb(p)
			end
		end, opts.initial)
	end
	local eng: Engine = engRef.current
	eng.snap = opts.snap
	React.useEffect(function()
		eng:setBounds(opts.min, opts.max, opts.dim)
	end, { opts.min, opts.max, opts.dim } :: { any })
	React.useEffect(function()
		return function()
			eng:destroy()
		end
	end, {})
	Scroll.useInput(ref, eng, {
		axis = opts.axis or "X",
		enabled = opts.enabled,
		wheelRef = opts.wheelRef,
		unitsPerPx = function()
			return 1 / scaleOf(ref.current)
		end,
		wheelStep = function()
			return opts.snap or 120
		end,
	})
	return pos, eng, ref
end

return Scroll
