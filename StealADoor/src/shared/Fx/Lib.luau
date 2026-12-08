--!strict
-- Fx/Lib (vfx v1): ядро проигрывания. Пулы разовых эффектов (Attachment в Terrain / Part-держатели в FxRuntime),
-- перекраска по редкости, свет-вспышка, экранная вспышка, тряска камеры, кривые. Только клиент.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local Players = game:GetService("Players")
local TweenService = game:GetService("TweenService")

local Templates = require(script.Parent:WaitForChild("Templates"))

local Lib = {}

Lib.IS_CLIENT = RunService:IsClient()
Lib.FAR = 320 -- разовые эффекты дальше от камеры не играют
Lib.POOL = 4 -- слотов на разовый эффект (одновременно)

-- ── палитра VFX (сдержанные цвета редкостей; один источник для всех эффектов) ─────────────────────────────────
local RARITY: { [string]: Color3 } = {
	Common = Color3.fromRGB(214, 226, 240),
	Uncommon = Color3.fromRGB(110, 226, 120),
	Rare = Color3.fromRGB(80, 165, 255),
	Epic = Color3.fromRGB(150, 95, 255),
	Legendary = Color3.fromRGB(255, 188, 56),
	Mythic = Color3.fromRGB(255, 78, 200),
	Godly = Color3.fromRGB(255, 238, 140),
	Secret = Color3.fromRGB(200, 120, 255),
}
local TIER: { [string]: number } = { Common = 1, Uncommon = 2, Rare = 3, Epic = 4, Legendary = 5, Mythic = 6, Godly = 7, Secret = 8 }
local MUTATION: { [string]: Color3 } = {
	Gold = Color3.fromRGB(255, 205, 70),
	Rainbow = Color3.fromRGB(255, 120, 200),
	Crystal = Color3.fromRGB(150, 235, 255),
}

function Lib.Color(rarity: any): Color3
	return RARITY[tostring(rarity)] or RARITY.Common
end
function Lib.Tier(rarity: any): number
	return TIER[tostring(rarity)] or 1
end
function Lib.MutationColor(m: any): Color3?
	return MUTATION[tostring(m)]
end

local RAINBOW = ColorSequence.new({
	ColorSequenceKeypoint.new(0, Color3.fromRGB(255, 90, 90)),
	ColorSequenceKeypoint.new(0.2, Color3.fromRGB(255, 190, 70)),
	ColorSequenceKeypoint.new(0.4, Color3.fromRGB(120, 240, 110)),
	ColorSequenceKeypoint.new(0.6, Color3.fromRGB(80, 200, 255)),
	ColorSequenceKeypoint.new(0.8, Color3.fromRGB(150, 110, 255)),
	ColorSequenceKeypoint.new(1, Color3.fromRGB(255, 100, 210)),
})
Lib.RAINBOW = RAINBOW

-- ядро светлее → чистый цвет (градиент по жизни частицы)
function Lib.TintSeq(c: Color3): ColorSequence
	return ColorSequence.new({
		ColorSequenceKeypoint.new(0, c:Lerp(Color3.new(1, 1, 1), 0.55)),
		ColorSequenceKeypoint.new(0.35, c:Lerp(Color3.new(1, 1, 1), 0.15)),
		ColorSequenceKeypoint.new(1, c),
	})
end

-- ── шаблоны ───────────────────────────────────────────────────────────────────────────────────────────────────
local built: Instance? = nil
function Lib.Root(): Instance?
	local a = ReplicatedStorage:FindFirstChild("Assets")
	local v = a and a:FindFirstChild("Vfx")
	if v and (tonumber(v:GetAttribute("Version")) or 0) >= Templates.VERSION then
		return v
	end
	if not built then
		built = Templates.Build() -- place без шаблонов (не сохранили) — те же данные из кода
	end
	return built
end

function Lib.Template(group: string, name: string): Instance?
	local r = Lib.Root()
	local g = r and r:FindFirstChild(group)
	return g and g:FindFirstChild(name)
end

-- ── мелочи ────────────────────────────────────────────────────────────────────────────────────────────────────
function Lib.CamPos(): Vector3?
	local cam = workspace.CurrentCamera
	return cam and cam.CFrame.Position
end
function Lib.Near(pos: Vector3, far: number?): boolean
	local c = Lib.CamPos()
	return c == nil or (c - pos).Magnitude <= (far or Lib.FAR)
end

local runtime: Folder? = nil
function Lib.Runtime(): Folder
	if runtime and runtime.Parent then
		return runtime
	end
	local f = workspace:FindFirstChild("FxRuntime")
	if not (f and f:IsA("Folder")) then
		local nf = Instance.new("Folder")
		nf.Name = "FxRuntime"
		nf.Parent = workspace
		f = nf
	end
	runtime = f :: Folder
	return runtime :: Folder
end

local rayParams = RaycastParams.new()
rayParams.FilterType = Enum.RaycastFilterType.Exclude
rayParams.IgnoreWater = true
-- точка на земле под pos (луч вниз), игнорируя персонажей и FxRuntime
function Lib.Ground(pos: Vector3, ignore: { Instance }?): Vector3
	local list: { Instance } = { Lib.Runtime() }
	for _, p in Players:GetPlayers() do
		if p.Character then
			table.insert(list, p.Character)
		end
	end
	if ignore then
		for _, i in ignore do
			table.insert(list, i)
		end
	end
	rayParams.FilterDescendantsInstances = list
	local hit = workspace:Raycast(pos + Vector3.new(0, 1.5, 0), Vector3.new(0, -30, 0), rayParams)
	return if hit then hit.Position + Vector3.new(0, 0.12, 0) else pos
end

-- CFrame, у которого UpVector (= ось Top, куда летят частицы) = dir
function Lib.UpTo(pos: Vector3, dir: Vector3): CFrame
	local d = if dir.Magnitude > 1e-4 then dir.Unit else Vector3.yAxis
	local ref = if math.abs(d.Y) < 0.95 then Vector3.yAxis else Vector3.xAxis
	local x = ref:Cross(d).Unit
	return CFrame.fromMatrix(pos, x, d)
end

local function scaleSeq(seq: NumberSequence, k: number): NumberSequence
	if k == 1 then
		return seq
	end
	local kp = {}
	for _, p in seq.Keypoints do
		table.insert(kp, NumberSequenceKeypoint.new(p.Time, p.Value * k, p.Envelope * k))
	end
	return NumberSequence.new(kp)
end
Lib.ScaleSeq = scaleSeq

function Lib.RootOf(player: any): BasePart?
	if typeof(player) ~= "Instance" then
		return nil
	end
	local char = if player:IsA("Player") then player.Character else player
	local r = char and char:FindFirstChild("HumanoidRootPart")
	return if r and r:IsA("BasePart") then r else nil
end

function Lib.PosOf(x: any): Vector3?
	if typeof(x) == "Vector3" then
		return x
	elseif typeof(x) == "CFrame" then
		return x.Position
	elseif typeof(x) == "Instance" then
		if x:IsA("Player") then
			local r = Lib.RootOf(x)
			return r and r.Position
		elseif x:IsA("BasePart") then
			return x.Position
		elseif x:IsA("Attachment") then
			return x.WorldPosition
		elseif x:IsA("Model") then
			if x.Parent == nil then
				return nil
			end
			local cf, _ = x:GetBoundingBox()
			return cf.Position
		end
	end
	return nil
end

-- ── пул разовых эффектов ──────────────────────────────────────────────────────────────────────────────────────
type Emit = { e: ParticleEmitter, size: NumberSequence, color: ColorSequence, n: number, delay: number, tint: boolean, minTier: number }
type Node = { inst: Instance, key: string, flat: boolean, emits: { Emit } }
type Slot = { nodes: { Node } }
type Pool = { slots: { Slot }, i: number }
local pools: { [string]: Pool } = {}

local function buildSlot(tpl: Instance, name: string, idx: number): Slot
	local slot: Slot = { nodes = {} }
	for _, child in tpl:GetChildren() do
		local uname = ("Fx_%s_%s_%d"):format(name, child.Name, idx)
		local parent: Instance = if child:IsA("Attachment") then workspace.Terrain else Lib.Runtime()
		-- защита от двойного require (command bar / execute_luau): берём уже созданные по уникальному имени
		local c: Instance? = parent:FindFirstChild(uname)
		if not c then
			local nc = child:Clone()
			nc.Name = uname
			nc.Parent = parent
			c = nc
		end
		local node: Node = { inst = c :: Instance, key = child.Name, flat = child:GetAttribute("Flat") == true, emits = {} }
		for _, e in (c :: Instance):GetChildren() do
			if e:IsA("ParticleEmitter") then
				local te = child:FindFirstChild(e.Name) :: ParticleEmitter?
				local src = te or e
				table.insert(node.emits, {
					e = e,
					size = src.Size,
					color = src.Color,
					n = tonumber(src:GetAttribute("Emit")) or 0,
					delay = tonumber(src:GetAttribute("Delay")) or 0,
					tint = src:GetAttribute("Tint") == true,
					minTier = tonumber(src:GetAttribute("MinTier")) or 0,
				})
			end
		end
		table.insert(slot.nodes, node)
	end
	return slot
end

local function poolOf(name: string): Pool?
	local p = pools[name]
	if p then
		local n = p.slots[1] and p.slots[1].nodes[1]
		if n == nil or n.inst.Parent ~= nil then
			return p
		end
	end
	local tpl = Lib.Template("OneShot", name)
	if not tpl then
		return nil
	end
	local np: Pool = { slots = {}, i = 0 }
	for i = 1, Lib.POOL do
		table.insert(np.slots, buildSlot(tpl, name, i))
	end
	pools[name] = np
	return np
end

export type PlayOpts = {
	color: Color3?, -- перекраска слоёв с Tint
	rainbow: boolean?, -- радужная перекраска (мутация Rainbow)
	scale: number?, -- размер
	count: number?, -- множитель количества
	tier: number?, -- 1..8, слои с MinTier выше — пропускаются
	dir: Vector3?, -- ось Top для не-плоских узлов (по умолчанию вверх)
	ground: Vector3?, -- точка земли для плоских узлов (иначе луч вниз от pos)
	offsets: { [string]: Vector3 }?, -- сдвиг узла по имени (например Head)
	far: number?,
}

-- Разовый эффект name в точке pos. Ничего не создаёт на лету — только пул.
function Lib.Play(name: string, pos: Vector3, opts: PlayOpts?)
	if not Lib.IS_CLIENT then
		return
	end
	local o: PlayOpts = opts or {}
	if not Lib.Near(pos, o.far) then
		return
	end
	local p = poolOf(name)
	if not p then
		return
	end
	p.i = p.i % #p.slots + 1
	local slot = p.slots[p.i]
	local k = o.scale or 1
	local cm = o.count or 1
	local tier = o.tier or 99
	local groundPos: Vector3? = o.ground
	for _, node in slot.nodes do
		local off = o.offsets and o.offsets[node.key] or Vector3.zero
		local cf: CFrame
		if node.flat then
			if not groundPos then
				groundPos = Lib.Ground(pos)
			end
			cf = CFrame.new((groundPos :: Vector3) + off)
		else
			cf = Lib.UpTo(pos + off, o.dir or Vector3.yAxis)
		end
		if node.inst:IsA("Attachment") then
			(node.inst :: Attachment).WorldCFrame = cf
		elseif node.inst:IsA("BasePart") then
			(node.inst :: BasePart).CFrame = cf
		end
		for _, em in node.emits do
			if em.n <= 0 or em.minTier > tier then
				continue
			end
			local e = em.e
			e.Size = scaleSeq(em.size, k)
			if em.tint and o.rainbow then
				e.Color = RAINBOW
			elseif em.tint and o.color then
				e.Color = Lib.TintSeq(o.color)
			else
				e.Color = em.color
			end
			local n = math.max(1, math.round(em.n * cm))
			if em.delay > 0 then
				task.delay(em.delay, function()
					if e.Parent then
						e:Emit(n)
					end
				end)
			else
				e:Emit(n)
			end
		end
	end
end

-- Петля: клон шаблона Loop.<name> на parent. Возвращает клоны (Attachment/Part/Trail), эмиттеры выключены.
function Lib.Loop(name: string, parent: Instance, color: Color3?): { Instance }
	local tpl = Lib.Template("Loop", name)
	local out: { Instance } = {}
	if not tpl then
		return out
	end
	for _, child in tpl:GetChildren() do
		local c = child:Clone()
		for _, e in c:GetDescendants() do
			if e:IsA("ParticleEmitter") and color and e:GetAttribute("Tint") == true then
				e.Color = Lib.TintSeq(color)
			end
		end
		if c:IsA("Trail") and color and c:GetAttribute("Tint") == true then
			c.Color = Lib.TintSeq(color)
		end
		if c:IsA("BasePart") then
			c.Parent = Lib.Runtime()
		else
			c.Parent = parent
		end
		table.insert(out, c)
	end
	return out
end

-- Включить/выключить эмиттеры петли (Rate = MaxRate × k)
function Lib.SetRate(nodes: { Instance }, k: number)
	for _, n in nodes do
		local list = n:GetDescendants()
		table.insert(list, n)
		for _, e in list do
			if e:IsA("ParticleEmitter") then
				local mr = tonumber(e:GetAttribute("MaxRate")) or e.Rate
				if e:GetAttribute("MaxRate") == nil then
					e:SetAttribute("MaxRate", mr)
				end
				e.Rate = mr * k
				e.Enabled = k > 0
			elseif e:IsA("Trail") then
				e.Enabled = k > 0
			end
		end
	end
end

-- ── свет-вспышка (пул PointLight) ─────────────────────────────────────────────────────────────────────────────
local lights: { { a: Attachment, l: PointLight, tw: Tween? } } = {}
local li = 0
function Lib.Light(pos: Vector3, color: Color3, range: number, brightness: number, dur: number)
	if not Lib.IS_CLIENT or not Lib.Near(pos, 220) then
		return
	end
	if #lights == 0 then
		for i = 1, 6 do
			local name = "Fx_Light_" .. i
			local a = workspace.Terrain:FindFirstChild(name) :: Attachment?
			if not a then
				local na = Instance.new("Attachment")
				na.Name = name
				local l = Instance.new("PointLight")
				l.Brightness = 0
				l.Shadows = false
				l.Parent = na
				na.Parent = workspace.Terrain
				a = na
			end
			local l = (a :: Attachment):FindFirstChildOfClass("PointLight") :: PointLight
			table.insert(lights, { a = a :: Attachment, l = l })
		end
	end
	li = li % #lights + 1
	local s = lights[li]
	if s.tw then
		s.tw:Cancel()
	end
	s.a.WorldPosition = pos
	s.l.Color = color
	s.l.Range = range
	s.l.Brightness = brightness
	local tw = TweenService:Create(s.l, TweenInfo.new(dur, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), { Brightness = 0 })
	s.tw = tw
	tw:Play()
end

-- ── экран: вспышка цвета ──────────────────────────────────────────────────────────────────────────────────────
local flashFrame: Frame? = nil
local flashTw: Tween? = nil
function Lib.ScreenFlash(color: Color3, strength: number, inTime: number, outTime: number)
	if not Lib.IS_CLIENT then
		return
	end
	local pg = Players.LocalPlayer and Players.LocalPlayer:FindFirstChildOfClass("PlayerGui")
	if not pg then
		return
	end
	if not (flashFrame and flashFrame.Parent and flashFrame.Parent.Parent) then
		local g = pg:FindFirstChild("FxScreen") :: ScreenGui?
		if not g then
			local ng = Instance.new("ScreenGui")
			ng.Name = "FxScreen"
			ng.IgnoreGuiInset = true
			ng.ResetOnSpawn = false
			ng.DisplayOrder = 50 -- над HUD: короткая вспышка перехода
			ng.Parent = pg
			g = ng
		end
		local f = Instance.new("Frame")
		f.Name = "Flash"
		f.Size = UDim2.fromScale(1, 1)
		f.BorderSizePixel = 0
		f.BackgroundTransparency = 1
		f.Active = false
		local grad = Instance.new("UIGradient") -- края плотнее центра: не «белый экран», а свет по краям
		grad.Transparency = NumberSequence.new({
			NumberSequenceKeypoint.new(0, 0),
			NumberSequenceKeypoint.new(0.5, 0.35),
			NumberSequenceKeypoint.new(1, 0),
		})
		grad.Parent = f
		f.Parent = g
		flashFrame = f
	end
	local f = flashFrame :: Frame
	if flashTw then
		flashTw:Cancel()
	end
	f.BackgroundColor3 = color
	local target = 1 - math.clamp(strength, 0, 1)
	local t1 = TweenService:Create(f, TweenInfo.new(inTime, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), { BackgroundTransparency = target })
	flashTw = t1
	t1:Play()
	task.delay(inTime, function()
		if flashTw ~= t1 then
			return
		end
		local t2 = TweenService:Create(f, TweenInfo.new(outTime, Enum.EasingStyle.Quad, Enum.EasingDirection.In), { BackgroundTransparency = 1 })
		flashTw = t2
		t2:Play()
	end)
end

-- ── тряска камеры: смещение поверх кадра камеры (после Camera в RenderStep), затухает ─────────────────────────
local shakeAmp, shakeT0, shakeDur = 0, 0, 0
local shakeBound = false
function Lib.Shake(amp: number, dur: number, at: Vector3?)
	if not Lib.IS_CLIENT then
		return
	end
	if at then -- слабее с расстоянием (0 на 90 studs)
		local c = Lib.CamPos()
		if c then
			amp *= math.clamp(1 - (c - at).Magnitude / 90, 0, 1)
		end
	end
	if amp <= 0.01 then
		return
	end
	local now = os.clock()
	local left = shakeAmp * math.max(0, 1 - (now - shakeT0) / math.max(shakeDur, 1e-3))
	if amp < left then
		return
	end
	shakeAmp, shakeT0, shakeDur = amp, now, dur
	if not shakeBound then
		shakeBound = true
		RunService:BindToRenderStep("FxShake", Enum.RenderPriority.Camera.Value + 1, function()
			local t = os.clock() - shakeT0
			if t > shakeDur or shakeAmp <= 0 then
				return
			end
			local k = shakeAmp * (1 - t / shakeDur) ^ 2
			local cam = workspace.CurrentCamera
			if cam then
				local x = math.noise(t * 22, 0.3) * k
				local y = math.noise(0.7, t * 22) * k
				local r = math.noise(t * 18, 5.1) * k * 0.02
				cam.CFrame = cam.CFrame * CFrame.new(x, y, 0) * CFrame.Angles(0, 0, r)
			end
		end)
	end
end

-- ── кривые ────────────────────────────────────────────────────────────────────────────────────────────────────
function Lib.BackOut(x: number, s: number?): number
	local c1 = s or 1.70158
	local c3 = c1 + 1
	return 1 + c3 * (x - 1) ^ 3 + c1 * (x - 1) ^ 2
end
function Lib.OutQuad(x: number): number
	return 1 - (1 - x) * (1 - x)
end

-- Прогрев: собрать пулы и подгрузить текстуры заранее (без фриза при первом показе)
function Lib.Prewarm(names: { string })
	if not Lib.IS_CLIENT then
		return
	end
	for _, n in names do
		poolOf(n)
	end
	task.spawn(function()
		local ids = {}
		for _, v in Templates.T do
			table.insert(ids, v)
		end
		pcall(function()
			game:GetService("ContentProvider"):PreloadAsync(ids)
		end)
	end)
end

return Lib
