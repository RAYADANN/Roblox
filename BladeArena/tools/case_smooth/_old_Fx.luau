--!strict
-- Этап 5 UI: эффекты окон кейсов/магазина (UI-слой, без 3D): лучи (sunburst), мягкое свечение и частицы-спрайты.
-- Спрайты — наши Blender-рендеры (spark, crystal, petal), не примитивы кода. Частицы создаются императивно в одном
-- RenderStepped на эмиттер (не по React-элементу на частицу). Учитывают Motion.timeScale (раскадровка BA_MotionSlow).

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local React = require(ReplicatedStorage:WaitForChild("Packages").React)

local Tokens = require(script.Parent.Parent.kit.Tokens)
local Motion = require(script.Parent.Parent.kit.Motion)
local EcoData = require(script.Parent.EcoData)
local e = React.createElement

local Fx = {}

-- perf_ui_v1 24.11: на телефоне (только тач, или Studio BA_ForceTouch) частиц окна вдвое меньше, взрывы — 60 %.
local UserInputService = game:GetService("UserInputService")
local function liteMul(): number
	local lp = game:GetService("Players").LocalPlayer
	local forced = lp ~= nil and lp:GetAttribute("BA_ForceTouch") == true
	if forced or (UserInputService.TouchEnabled and not UserInputService.KeyboardEnabled) then
		return 0.5
	end
	return 1
end

-- Вращающиеся лучи цвета редкости. spin — оборотов в минуту; transparency — число/binding.
function Fx.Rays(p: { color: Color3, size: number, position: UDim2?, spin: number?, transparency: any?, zIndex: number?, rainbow: boolean?, scale: any? })
	local rot, setRot = React.useBinding(0)
	React.useEffect(function()
		local a = 0
		local spin = p.spin or 4
		local c = RunService.RenderStepped:Connect(function(dt) -- ui-fix3: кадр отрисовки, без рывков
			a = (a + dt * Motion.timeScale * spin * 6) % 360
			setRot(a)
		end)
		return function()
			c:Disconnect()
		end
	end, { p.spin })
	return e("ImageLabel", {
		Name = "Rays",
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = p.position or UDim2.fromScale(0.5, 0.5),
		Size = UDim2.fromOffset(p.size, p.size),
		BackgroundTransparency = 1,
		Image = Tokens.Tex.sunburst,
		ImageColor3 = if p.rainbow then Color3.new(1, 1, 1) else p.color,
		ImageTransparency = p.transparency or 0.35,
		Rotation = rot,
		ZIndex = p.zIndex,
	}, {
		Grad = if p.rainbow then e("UIGradient", { Color = Tokens.Rainbow, Rotation = rot:map(function(v: number)
			return -v * 2
		end) }) else nil,
		Scale = if p.scale then e("UIScale", { Scale = p.scale }) else nil,
	})
end

function Fx.Glow(p: { color: Color3, size: number, position: UDim2?, transparency: any?, zIndex: number?, scale: any? })
	return e("ImageLabel", {
		Name = "Glow",
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = p.position or UDim2.fromScale(0.5, 0.5),
		Size = UDim2.fromOffset(p.size, p.size),
		BackgroundTransparency = 1,
		Image = Tokens.Tex.glow,
		ImageColor3 = p.color,
		ImageTransparency = p.transparency or 0.3,
		ZIndex = p.zIndex,
	}, { Scale = if p.scale then e("UIScale", { Scale = p.scale }) else nil })
end

-- ===== Частицы =====
type Particle = {
	gui: ImageLabel,
	x: number,
	y: number,
	vx: number,
	vy: number,
	g: number,
	age: number,
	life: number,
	rot: number,
	vrot: number,
	size: number,
	grow: number,
	twinkle: number,
	orbit: { r: number, a: number, w: number, cx: number, cy: number }?,
}

local SPRITE = {
	sparks = Tokens.Tex.spark,
	crystals = EcoData.Icon.crystal,
	petals = EcoData.Icon.petal,
}

export type EmitterProps = {
	kind: string, -- "none" | "sparks" | "crystals" | "petals" (окружение кейса)
	color: Color3?,
	size: Vector2, -- область, design px
	position: UDim2?,
	anchorPoint: Vector2?,
	active: boolean?,
	rate: number?, -- частиц в секунду (окружение)
	burst: number?, -- ключ: при каждом изменении — разовый взрыв
	burstCount: number?,
	burstColors: { Color3 }?, -- цвета искр взрыва (Mythic — радуга)
	burstSpeed: number?,
	zIndex: number?,
}

local RAINBOW = {
	Color3.fromHex("#FF2A3A"),
	Color3.fromHex("#FF8A1A"),
	Color3.fromHex("#FFE02A"),
	Color3.fromHex("#4AE03A"),
	Color3.fromHex("#2AD8FF"),
	Color3.fromHex("#3A6AFF"),
	Color3.fromHex("#B04AFF"),
}
Fx.RAINBOW = RAINBOW

function Fx.Emitter(p: EmitterProps)
	local ref = React.useRef(nil :: Frame?)
	local live = React.useRef({} :: { Particle })
	local propsRef = React.useRef(p)
	propsRef.current = p
	local poolRef = React.useRef({} :: { ImageLabel })
	local pool = poolRef.current :: { ImageLabel }
	local lite = liteMul()

	local function spawn(kind: string, burst: boolean, color: Color3?)
		local holder = ref.current
		-- perf_case 30.11: рамку эмиттера React уже снёс (unmount), а очистка эффекта ещё не дошла — RenderStepped
		-- успевал спавнить: пул (спрайты-дети рамки) уничтожен вместе с ней → «Parent property of ImageLabel is locked».
		if not holder or holder.Parent == nil then
			return
		end
		local cp = propsRef.current
		local W, H = cp.size.X, cp.size.Y
		-- perf_ui_v1: спрайты из пула эмиттера (раньше Instance.new/Destroy на каждую частицу — 150–240 GUI/с при открытии)
		-- perf_case: спрайт пула живой, только пока он ребёнок своей рамки (уничтоженный — Parent = nil) — мёртвые выкидываем
		local g: ImageLabel? = nil
		while #pool > 0 do
			local c = table.remove(pool) :: ImageLabel
			if c.Parent == holder then
				g = c
				break
			end
		end
		if not g then
			g = Instance.new("ImageLabel")
		end
		local g = g :: ImageLabel
		g.BackgroundTransparency = 1
		g.AnchorPoint = Vector2.new(0.5, 0.5)
		g.ImageColor3 = Color3.new(1, 1, 1)
		g.Rotation = 0
		g.Visible = true
		g.ZIndex = cp.zIndex or 1
		local pt: Particle = {
			gui = g,
			x = W / 2,
			y = H / 2,
			vx = 0,
			vy = 0,
			g = 0,
			age = 0,
			life = 1,
			rot = math.random() * 360,
			vrot = 0,
			size = 24,
			grow = 0,
			twinkle = 0,
		}
		if burst then
			local a = math.random() * math.pi * 2
			local sp = (cp.burstSpeed or 520) * (0.45 + math.random() * 0.75)
			pt.vx, pt.vy = math.cos(a) * sp, math.sin(a) * sp
			pt.g = 260
			pt.life = 0.7 + math.random() * 0.6
			pt.size = 22 + math.random() * 30
			pt.vrot = (math.random() - 0.5) * 360
			g.Image = Tokens.Tex.spark
			g.ImageColor3 = color or Color3.new(1, 1, 1)
		elseif kind == "sparks" then
			pt.x, pt.y = W * (0.15 + math.random() * 0.7), H * (0.2 + math.random() * 0.7)
			pt.vy = -20 - math.random() * 30
			pt.life = 1.2 + math.random() * 1.2
			pt.size = 18 + math.random() * 26
			pt.twinkle = 1
			g.Image = Tokens.Tex.spark
			g.ImageColor3 = if math.random() < 0.5 then Color3.new(1, 1, 1) else (cp.color or Color3.new(1, 0.85, 0.4))
		elseif kind == "crystals" then
			-- кристаллы плавают по кругу вокруг кейса (RA Holo), плюс белые 4-лучевые вспышки
			if math.random() < 0.45 then
				pt.orbit = { r = math.min(W, H) * (0.36 + math.random() * 0.12), a = math.random() * math.pi * 2, w = (math.random() < 0.5 and -1 or 1) * (0.25 + math.random() * 0.2), cx = W / 2, cy = H / 2 }
				pt.life = 3 + math.random() * 2
				pt.size = 34 + math.random() * 30
				pt.vrot = (math.random() - 0.5) * 40
				g.Image = EcoData.Icon.crystal
			else
				pt.x, pt.y = W * (0.12 + math.random() * 0.76), H * (0.12 + math.random() * 0.76)
				pt.life = 0.5 + math.random() * 0.5
				pt.size = 26 + math.random() * 34
				pt.twinkle = 1
				g.Image = Tokens.Tex.spark
				g.ImageColor3 = if math.random() < 0.7 then Color3.new(1, 1, 1) else (cp.color or Color3.new(0.6, 0.9, 1))
			end
		elseif kind == "petals" then
			-- кольцо лепестков сакуры вокруг кейса (RA Shogun)
			pt.orbit = { r = math.min(W, H) * (0.34 + math.random() * 0.14), a = math.random() * math.pi * 2, w = 0.45 + math.random() * 0.25, cx = W / 2, cy = H / 2 }
			pt.life = 2.6 + math.random() * 1.8
			pt.size = 22 + math.random() * 18
			pt.vrot = 60 + math.random() * 120
			g.Image = EcoData.Icon.petal
		end
		g.Size = UDim2.fromOffset(pt.size, pt.size)
		g.Position = UDim2.fromOffset(pt.x, pt.y)
		g.ImageTransparency = 1
		g.Parent = holder
		table.insert(live.current, pt)
	end

	React.useEffect(function()
		local acc = 0
		local c = RunService.RenderStepped:Connect(function(rdt)
			local dt = rdt * Motion.timeScale
			local cp = propsRef.current
			if cp.active ~= false and cp.kind ~= "none" then
				acc += dt * (cp.rate or 6) * lite
				while acc >= 1 do
					acc -= 1
					spawn(cp.kind, false, nil)
				end
			end
			local list = live.current
			local h = ref.current
			if not h or h.Parent == nil then
				return -- perf_case: рамка снесена, ждём очистку эффекта (частицы уничтожены вместе с ней)
			end
			for i = #list, 1, -1 do
				local pt = list[i]
				pt.age += dt
				local k = pt.age / pt.life
				if k >= 1 or pt.gui.Parent ~= h then
					pt.gui.Visible = false
					if pt.gui.Parent == h then
						table.insert(pool, pt.gui)
					end
					table.remove(list, i)
					continue
				end
				if pt.orbit then
					local o = pt.orbit
					o.a += o.w * dt
					pt.x = o.cx + math.cos(o.a) * o.r
					pt.y = o.cy + math.sin(o.a) * o.r * 0.42 - 8 * math.sin(pt.age * 2)
				else
					pt.vy += pt.g * dt
					pt.vx *= (1 - 1.6 * dt)
					pt.x += pt.vx * dt
					pt.y += pt.vy * dt
				end
				pt.rot += pt.vrot * dt
				-- прозрачность: вход 15 %, выход 35 %; искры мерцают (scale-пульс)
				local a = if k < 0.15 then k / 0.15 elseif k > 0.65 then (1 - k) / 0.35 else 1
				local s = pt.size
				if pt.twinkle > 0 then
					s = pt.size * math.sin(math.min(k, 1) * math.pi)
				end
				pt.gui.Position = UDim2.fromOffset(pt.x, pt.y)
				pt.gui.Size = UDim2.fromOffset(s, s)
				pt.gui.Rotation = pt.rot
				pt.gui.ImageTransparency = 1 - a
			end
		end)
		return function()
			c:Disconnect()
			for _, pt in live.current do
				pt.gui:Destroy()
			end
			live.current = {}
			for _, g in pool do
				g:Destroy()
			end
			table.clear(pool)
		end
	end, {})

	-- разовый взрыв
	React.useEffect(function()
		if not p.burst or p.burst == 0 then
			return
		end
		local colors = p.burstColors or { Color3.new(1, 1, 1) }
		local n = math.max(1, math.floor((p.burstCount or 40) * (if lite < 1 then 0.6 else 1) + 0.5))
		for i = 1, n do
			spawn("burst", true, colors[(i - 1) % #colors + 1])
		end
	end, { p.burst })

	return e("Frame", {
		Name = "Emitter",
		ref = ref,
		Size = UDim2.fromOffset(p.size.X, p.size.Y),
		Position = p.position,
		AnchorPoint = p.anchorPoint,
		BackgroundTransparency = 1,
		ZIndex = p.zIndex,
	})
end

return Fx
