--!strict
-- Анимированные детали модельных скинов ножей (skins_system_v1). Только клиент, один RenderStep на всех.
-- Деталь скина (BasePart, НЕ корневой Body) с атрибутом Anim двигается кодом относительно PrimaryPart модели:
--   Anim       = "Spin"  — вращение вокруг оси через pivot детали (PivotOffset; без него — центр); AnimSpeed — град/с (90)
--                "Float" — парение туда-обратно вдоль оси;               AnimSpeed — Гц (0.5), AnimAmp — studs (0.03)
--                "Orbit" — облёт вокруг оси через AnimCenter;            AnimSpeed — град/с (60)
--                "Sway"  — покачивание (поворот туда-обратно вокруг pivot); AnimSpeed — Гц (0.6), AnimAmp — град (12)
--                "Pulse" — пульсация размера 1 .. 1+AnimAmp вокруг pivot;  AnimSpeed — Гц (1), AnimAmp — доля (0.15)
--                "Scroll" — бегущая лента/цепь: пила-сдвиг вдоль оси на 1 период и мгновенный возврат (бесшовно,
--                           если узор повторяется с шагом AnimAmp); AnimSpeed — studs/с (знак = направление, 0.06),
--                           AnimAmp — шаг звена, studs (0.008). Против строба: |AnimSpeed|·множитель/60 < AnimAmp/2.
--                "Blink" — мигание яркости (Neon-огоньки): деталь не двигается, Color = исходный × (1 − AnimAmp·(0.5+0.5·sin));
--                          AnimSpeed — Гц (2), AnimAmp — глубина 0..1 (0.65 = яркость 1.0 ↔ 0.35)
--                "Chase" — бегущие огни (import_v4a): Neon-меши одной группы по очереди меняют яркость, деталь не двигается.
--                          Color = исходный × (1 − глубина·(0.5−0.5·sin(2π(ChaseSpeed·t − (i−1)/N)))) — плавно, без ступенек,
--                          волна идёт от индекса 1 к N. Глубина 0.65 → яркость 0.35 ↔ 1.0.
--   Chase-атрибуты (работают и на детали с другим Anim — тогда она и двигается, и «бежит», напр. лучи под Pulse):
--   ChaseGroup = string — группа (деталь с ChaseGroup или Anim="Chase" — участник; без ChaseGroup группа = имя без цифр в конце)
--   ChaseIndex = 1..N — место в очереди (по умолчанию — число в конце имени: Glow_fw3 → 3); N = макс. индекс в группе модели
--   ChaseSpeed = Гц — оборотов волны в секунду (1.2); ChaseDepth = 0..1 (0.65)
--   AnimAxis   = Vector3 в осях Body (по умолчанию — ось клинка Grip→Tip)
--   AnimPhase  = 0..1 сдвиг фазы (несколько деталей не в такт)
--   AnimCenter = Vector3 в осях Body, только Orbit (по умолчанию — точка Grip)
-- Числа — в масштабе шаблона; при ScaleTo (вьюмодель, 3-е лицо) амплитуды масштабируются сами.
-- Экономия: невидимые ножи (за камерой, дальше MaxDistance, полностью прозрачные, в пуле под картой) не считаются.
-- KnifeModel.clone регистрирует модель сам; модель уходит из списка по Destroying.

local RunService = game:GetService("RunService")

local KnifeSkinAnim = {}

KnifeSkinAnim.MaxDistance = 140 -- studs от камеры
KnifeSkinAnim.Defaults = {
	Spin = { speed = 90, amp = 0 },
	Float = { speed = 0.5, amp = 0.03 },
	Orbit = { speed = 60, amp = 0 },
	Sway = { speed = 0.6, amp = 12 },
	Pulse = { speed = 1, amp = 0.15 },
	Scroll = { speed = 0.06, amp = 0.008 },
	Blink = { speed = 2, amp = 0.65 },
	Chase = { speed = 1.2, amp = 0.65 },
} :: { [string]: { speed: number, amp: number } }

type Track = {
	part: BasePart,
	kind: string,
	rel: CFrame, -- pivot детали (CFrame * PivotOffset) относительно root (масштаб шаблона)
	po: CFrame, -- PivotOffset детали (масштаб шаблона)
	size0: Vector3, -- Size детали при регистрации (Pulse)
	color0: Color3, -- Color детали при регистрации (Blink)
	axis: Vector3, -- ось в осях root (единичная)
	axisPart: Vector3, -- та же ось в осях детали (Spin/Sway)
	center: Vector3, -- точка в осях root (Orbit)
	speed: number,
	amp: number,
	phase: number,
}

type Entry = {
	model: Model,
	root: BasePart,
	size0: number,
	tracks: { Track },
}

local entries: { [Model]: Entry } = {}
-- Детали, которые сейчас двигает эффект скина (vfx-integrate2: бубенцы Jingle Bells J2 в KnifeFxMythic) — их не трогаем.
KnifeSkinAnim.Hold = setmetatable({}, { __mode = "k" }) :: { [BasePart]: boolean }
local count = 0
local bound = false
local TAU = math.pi * 2

local parts: { BasePart } = {}
local frames: { CFrame } = {}

local function num(v: any, default: number): number
	return if type(v) == "number" then v else default
end

local function vec(v: any): Vector3?
	return if typeof(v) == "Vector3" and v.Magnitude > 1e-4 then v else nil
end

local function bladeAxis(root: BasePart): Vector3
	local grip = root:FindFirstChild("Grip", true)
	local tip = root:FindFirstChild("Tip", true)
	if grip and tip and grip:IsA("Attachment") and tip:IsA("Attachment") then
		local d = root.CFrame:VectorToObjectSpace(tip.WorldPosition - grip.WorldPosition)
		if d.Magnitude > 1e-4 then
			return d.Unit
		end
	end
	return Vector3.zAxis
end

local function gripPoint(root: BasePart): Vector3
	local grip = root:FindFirstChild("Grip", true)
	if grip and grip:IsA("Attachment") then
		return root.CFrame:PointToObjectSpace(grip.WorldPosition)
	end
	return Vector3.zero
end

local function isVisible(e: Entry, camPos: Vector3, camLook: Vector3): boolean
	local root = e.root
	if root.Transparency >= 0.99 or root.LocalTransparencyModifier >= 0.99 then
		return false
	end
	if not root:IsDescendantOf(workspace) then
		return true -- превью Loadout (ViewportFrame/WorldModel): одна модель, всегда анимируем
	end
	local offset = root.Position - camPos
	local dist = offset.Magnitude
	if dist > KnifeSkinAnim.MaxDistance then
		return false
	end
	if dist < 6 then
		return true -- вьюмодель / нож в руке у самого лица
	end
	return offset:Dot(camLook) > -0.2 * dist -- впереди камеры (с запасом на широкий FOV)
end

local function step()
	if count == 0 then
		return
	end
	local camera = workspace.CurrentCamera
	if not camera then
		return
	end
	local camCF = camera.CFrame
	local camPos, camLook = camCF.Position, camCF.LookVector
	local t = os.clock()
	local n = 0
	for model, e in entries do
		if model.Parent == nil or e.root.Parent == nil then
			continue
		end
		if not isVisible(e, camPos, camLook) then
			continue
		end
		-- perf_ui_v1: плитка KnifeViewport стоит статичным кадром — детали скина не двигаем (иначе вьюпорт
		-- перерисовывается каждый кадр); под курсором KnifeViewport снимает атрибут, анимация идёт как раньше
		if model:GetAttribute("BA_Still") == true then
			continue
		end
		local rootCF = e.root.CFrame
		local k = if e.size0 > 0 then e.root.Size.Magnitude / e.size0 else 1
		for _, tr in e.tracks do
			if tr.part.Parent == nil or KnifeSkinAnim.Hold[tr.part] then
				continue
			end
			if tr.kind == "Blink" then
				local f = 1 - tr.amp * (0.5 + 0.5 * math.sin(TAU * (tr.speed * t + tr.phase)))
				local c = tr.color0
				tr.part.Color = Color3.new(c.R * f, c.G * f, c.B * f)
				continue
			elseif tr.kind == "Chase" then
				local f = 1 - tr.amp * (0.5 - 0.5 * math.sin(TAU * (tr.speed * t - tr.phase)))
				local c = tr.color0
				tr.part.Color = Color3.new(c.R * f, c.G * f, c.B * f)
				continue
			end
			local rel = if k ~= 1 then CFrame.new(tr.rel.Position * k) * tr.rel.Rotation else tr.rel
			local cf: CFrame
			if tr.kind == "Spin" then
				cf = rootCF * rel * CFrame.fromAxisAngle(tr.axisPart, math.rad(tr.speed * t + tr.phase * 360))
			elseif tr.kind == "Float" then
				local s = math.sin(TAU * (tr.speed * t + tr.phase))
				cf = rootCF * CFrame.new(tr.axis * (tr.amp * k * s)) * rel
			elseif tr.kind == "Orbit" then
				local c = tr.center * k
				local rot = CFrame.fromAxisAngle(tr.axis, math.rad(tr.speed * t + tr.phase * 360))
				cf = rootCF * CFrame.new(c) * rot * CFrame.new(-c) * rel
			elseif tr.kind == "Scroll" then
				local p = tr.amp * k
				local off = if p > 0 then (math.abs(tr.speed) * k * t + tr.phase * p) % p else 0
				cf = rootCF * CFrame.new(tr.axis * (off * math.sign(tr.speed))) * rel
			elseif tr.kind == "Pulse" then
				local f = 1 + tr.amp * (0.5 + 0.5 * math.sin(TAU * (tr.speed * t + tr.phase)))
				tr.part.Size = tr.size0 * (k * f)
				cf = rootCF * rel
			else -- Sway
				local a = math.rad(tr.amp * math.sin(TAU * (tr.speed * t + tr.phase)))
				cf = rootCF * rel * CFrame.fromAxisAngle(tr.axisPart, a)
			end
			if tr.po ~= CFrame.identity then
				local po = if k ~= 1 then CFrame.new(tr.po.Position * k) * tr.po.Rotation else tr.po
				cf = cf * po:Inverse() -- pivot -> CFrame детали
			end
			n += 1
			parts[n] = tr.part
			frames[n] = cf
		end
	end
	if n > 0 then
		for i = #parts, n + 1, -1 do
			parts[i] = nil
			frames[i] = nil
		end
		workspace:BulkMoveTo(parts, frames, Enum.BulkMoveMode.FireCFrameChanged)
	end
end

local function ensureBound()
	if bound or not RunService:IsClient() then
		return
	end
	bound = true
	RunService:BindToRenderStep("BA_KnifeSkinAnim", Enum.RenderPriority.Last.Value, step)
end

-- Зарегистрировать модель ножа (зовёт KnifeModel.clone). Вернёт число анимированных деталей.
function KnifeSkinAnim.register(model: Model): number
	if entries[model] or not RunService:IsClient() then
		return 0
	end
	local root = model.PrimaryPart or model:FindFirstChildWhichIsA("BasePart", true)
	if not root then
		return 0
	end
	local axisDefault = bladeAxis(root)
	local centerDefault = gripPoint(root)
	local tracks: { Track } = {}
	local chase: { [string]: { { track: Track, index: number } } } = {}
	for _, d in model:GetDescendants() do
		if not d:IsA("BasePart") or d == root then
			continue
		end
		local kind = d:GetAttribute("Anim")
		local group = d:GetAttribute("ChaseGroup")
		if kind == "Chase" or type(group) == "string" then
			local g = if type(group) == "string" and group ~= "" then group else (string.gsub(d.Name, "%d+$", ""))
			local idx = d:GetAttribute("ChaseIndex")
			if type(idx) ~= "number" then
				idx = tonumber(string.match(d.Name, "(%d+)$")) or 0
			end
			local def = KnifeSkinAnim.Defaults.Chase
			local tr: Track = {
				part = d,
				kind = "Chase",
				rel = CFrame.identity,
				po = CFrame.identity,
				size0 = d.Size,
				color0 = d.Color,
				axis = Vector3.zAxis,
				axisPart = Vector3.zAxis,
				center = Vector3.zero,
				speed = num(d:GetAttribute("ChaseSpeed"), def.speed),
				amp = math.clamp(num(d:GetAttribute("ChaseDepth"), def.amp), 0, 1),
				phase = 0,
			}
			table.insert(tracks, tr)
			local list = chase[g]
			if not list then
				list = {}
				chase[g] = list
			end
			table.insert(list, { track = tr, index = idx :: number })
		end
		if type(kind) ~= "string" or kind == "Chase" then
			continue
		end
		local def = KnifeSkinAnim.Defaults[kind]
		if not def then
			warn(`[KnifeSkinAnim] {model.Name}.{d.Name}: неизвестный Anim "{kind}" (Spin/Float/Orbit/Sway/Pulse/Scroll/Blink/Chase)`)
			continue
		end
		local rel = root.CFrame:ToObjectSpace(d:GetPivot())
		local axis = (vec(d:GetAttribute("AnimAxis")) or axisDefault).Unit
		d.Anchored = true
		table.insert(tracks, {
			part = d,
			kind = kind,
			rel = rel,
			po = d.PivotOffset,
			size0 = d.Size,
			color0 = d.Color,
			axis = axis,
			axisPart = rel.Rotation:VectorToObjectSpace(axis),
			center = vec(d:GetAttribute("AnimCenter")) or centerDefault,
			speed = num(d:GetAttribute("AnimSpeed"), def.speed),
			amp = num(d:GetAttribute("AnimAmp"), def.amp),
			phase = num(d:GetAttribute("AnimPhase"), 0),
		})
	end
	-- Chase: фаза по месту в группе; без индекса — по порядку обхода после индексированных
	for _, list in chase do
		local n = 0
		for _, it in list do
			n = math.max(n, it.index)
		end
		for _, it in list do
			if it.index <= 0 then
				n += 1
				it.index = n
			end
		end
		n = math.max(n, #list)
		for _, it in list do
			it.track.phase = (it.index - 1) / n
		end
	end
	if #tracks == 0 then
		return 0
	end
	entries[model] = { model = model, root = root, size0 = root.Size.Magnitude, tracks = tracks }
	count += 1
	model.Destroying:Connect(function()
		KnifeSkinAnim.unregister(model)
	end)
	ensureBound()
	return #tracks
end

function KnifeSkinAnim.unregister(model: Model)
	if entries[model] then
		entries[model] = nil
		count -= 1
	end
end

-- Один шаг вручную (проверки без рендера; в игре зовёт RenderStep).
KnifeSkinAnim.step = step

-- Отладка: сколько моделей под анимацией.
function KnifeSkinAnim.count(): number
	return count
end

return KnifeSkinAnim
