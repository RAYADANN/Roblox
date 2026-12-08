--!strict
-- Fx/Base (vfx v1): эффекты базы.
--   Lasers: под защищённым предметом — 4 красных лазера-стойки из пола (как Steal a Brainrot) + светящаяся плита;
--           вкл — вырастают снизу вверх за 0.35 с с искрами у основания, выкл — уходят в пол. Лёгкое мерцание.
--   Income: «+$12» над питомцем (BillboardGui из пула), всплывает и тает.
--   Coins:  воксельные монетки фонтаном (пул Part) → летят к игроку или падают, исчезают с блеском.
--   Drop:   выпавший предмет — подпрыгивает при падении, пуф, пульс-кольцо пока лежит.
local TweenService = game:GetService("TweenService")
local Players = game:GetService("Players")

local Lib = require(script.Parent:WaitForChild("Lib"))
local Templates = require(script.Parent:WaitForChild("Templates"))

local Base = {}

local LASER = Templates.C.Laser

-- ── лазеры ────────────────────────────────────────────────────────────────────────────────────────────────────
-- Стойки — Neon-части (днём читаются лучше Beam), растут из пола; плита — полупрозрачный неон под предметом.
type Laser = {
	model: Model,
	root: Part,
	floor: CFrame,
	bars: { { p: Part, x: number, z: number } },
	posts: { Part },
	plate: Part,
	height: number,
	k: number,
	to: number,
	phase: number,
	spark: { Instance },
}
local lasers: { [Model]: Laser } = {}

local function slotPart(model: Model): BasePart?
	local b, s = model:GetAttribute("Base"), model:GetAttribute("Slot")
	local lobby = workspace:FindFirstChild("Lobby")
	local bases = lobby and lobby:FindFirstChild("Bases")
	local base = bases and bases:FindFirstChild("Base" .. tostring(b))
	local slots = base and base:FindFirstChild("Slots")
	local p = slots and slots:FindFirstChild("Slot" .. tostring(s))
	return if p and p:IsA("BasePart") then p else nil
end

local function newPart(name: string, size: Vector3): Part
	local p = Instance.new("Part")
	p.Name = name
	p.Size = size
	p.Anchored = true
	p.CanCollide = false
	p.CanQuery = false
	p.CanTouch = false
	p.CastShadow = false
	return p
end

local function buildLaser(model: Model): Laser?
	local bcf, bsize = model:GetBoundingBox()
	local sp = slotPart(model)
	local floorCf: CFrame
	local w, d: number
	if sp then
		floorCf = sp.CFrame * CFrame.new(0, sp.Size.Y / 2 + 0.03, 0)
		w, d = sp.Size.X, sp.Size.Z
	else
		floorCf = CFrame.new(bcf.Position - Vector3.new(0, bsize.Y / 2, 0)) * bcf.Rotation
		w, d = bsize.X + 1, bsize.Z + 1
	end
	w, d = math.max(w, 3), math.max(d, 3)
	local height = math.max(bsize.Y + 2.2, 5)
	local root = newPart("FxLaser", Vector3.new(0.2, 0.2, 0.2))
	root.Transparency = 1
	root.CFrame = floorCf
	local plate = newPart("Plate", Vector3.new(w - 0.3, 0.06, d - 0.3))
	plate.Material = Enum.Material.Neon
	plate.Color = LASER
	plate.Transparency = 1
	plate.CFrame = floorCf
	plate.Parent = root
	local bars = {}
	local posts = {}
	local ix, iz = w / 2 - 0.45, d / 2 - 0.45
	for _, c in { { -1, -1 }, { 1, -1 }, { 1, 1 }, { -1, 1 } } do
		local x, z = c[1] * ix, c[2] * iz
		local post = newPart("Post", Vector3.new(0.6, 0.3, 0.6))
		post.Material = Enum.Material.SmoothPlastic
		post.Color = Color3.fromRGB(70, 70, 78)
		post.Transparency = 1
		post.CFrame = floorCf * CFrame.new(x, 0.15, z)
		post.Parent = root
		table.insert(posts, post)
		local bar = newPart("Bar", Vector3.new(0.34, 0.05, 0.34))
		bar.Material = Enum.Material.Neon
		bar.Color = LASER
		bar.Transparency = 1
		bar.CFrame = floorCf * CFrame.new(x, 0.3, z)
		bar.Parent = root
		table.insert(bars, { p = bar, x = x, z = z })
	end
	root.Parent = Lib.Runtime()
	local spark = Lib.Loop("ProtectSpark", root, nil)
	return {
		model = model,
		root = root,
		floor = floorCf,
		bars = bars,
		posts = posts,
		plate = plate,
		height = height,
		k = 0,
		to = 0,
		phase = math.random() * 6,
		spark = spark,
	}
end

local function burstSparks(l: Laser)
	for _, n in l.spark do
		if n:IsA("Attachment") then
			for _, b in l.bars do
				n.Position = Vector3.new(b.x, 0.35, b.z)
				for _, e in n:GetChildren() do
					if e:IsA("ParticleEmitter") then
						e:Emit(tonumber(e:GetAttribute("Emit")) or 4)
					end
				end
			end
		end
	end
end

-- on/off защиты предмета (модель из workspace.BaseItems)
function Base.Protect(model: any, on: boolean)
	if typeof(model) ~= "Instance" or not model:IsA("Model") then
		return
	end
	local l = lasers[model]
	if on and not l then
		if not Lib.Near(model:GetPivot().Position, 260) then
			return
		end
		local nl = buildLaser(model)
		if not nl then
			return
		end
		lasers[model] = nl
		l = nl
	end
	if not l then
		return
	end
	local want = if on then 1 else 0
	if l.to ~= want then
		l.to = want
		if on then
			burstSparks(l)
		end
	end
end

function Base.StepLasers(now: number, dt: number)
	local cam = Lib.CamPos()
	for model, l in lasers do
		if not model.Parent then
			l.root:Destroy()
			lasers[model] = nil
			continue
		end
		local speed = if l.to > l.k then 2.9 else 3.6
		if l.k ~= l.to then
			l.k = if l.to > l.k then math.min(l.to, l.k + dt * speed) else math.max(l.to, l.k - dt * speed)
		end
		if l.k <= 0 and l.to == 0 then
			l.root:Destroy()
			lasers[model] = nil
			continue
		end
		if cam and (l.root.Position - cam).Magnitude > 220 then
			continue
		end
		local e = Lib.OutQuad(l.k)
		local h = math.max(l.height * e, 0.05)
		for i, b in l.bars do
			b.p.Size = Vector3.new(0.34, h, 0.34)
			b.p.CFrame = l.floor * CFrame.new(b.x, 0.3 + h / 2, b.z)
			b.p.Transparency = 0.08 + 0.1 * (0.5 + 0.5 * math.sin(now * 19 + i * 1.7 + l.phase))
		end
		for _, p in l.posts do
			p.Transparency = 1 - math.min(1, l.k * 3)
		end
		l.plate.Transparency = 1 - 0.3 * e * (0.85 + 0.15 * math.sin(now * 3 + l.phase))
	end
end

-- ── доход: «+$X» ──────────────────────────────────────────────────────────────────────────────────────────────
local incomePool: { BillboardGui } = {}
local ii = 0
local function short(n: number): string
	local steps = { 1e12, 1e9, 1e6, 1e3 }
	local names = { "T", "B", "M", "K" }
	for i, s in steps do
		if n >= s then
			local v = n / s
			return (if v >= 100 then ("%d"):format(math.floor(v)) else ("%.1f"):format(math.floor(v * 10) / 10)) .. names[i]
		end
	end
	return tostring(math.floor(n))
end
Base.Short = short

function Base.Income(model: any, amount: number)
	if typeof(model) ~= "Instance" or not model:IsA("Model") or amount <= 0 then
		return
	end
	local pp = model.PrimaryPart
	if not pp or not Lib.Near(pp.Position, 80) then
		return
	end
	if #incomePool == 0 then
		for i = 1, 16 do
			local g = Instance.new("BillboardGui")
			g.Name = "FxIncome" .. i
			g.Size = UDim2.fromOffset(110, 34)
			g.LightInfluence = 0
			g.AlwaysOnTop = false
			g.MaxDistance = 80
			g.Enabled = false
			local t = Instance.new("TextLabel")
			t.Name = "T"
			t.Size = UDim2.fromScale(1, 1)
			t.BackgroundTransparency = 1
			t.Font = Enum.Font.FredokaOne
			t.TextScaled = true
			t.TextColor3 = Color3.fromRGB(120, 255, 120)
			local st = Instance.new("UIStroke")
			st.Thickness = 2
			st.Color = Color3.fromRGB(20, 60, 20)
			st.Parent = t
			t.Parent = g
			g.Parent = Lib.Runtime()
			table.insert(incomePool, g)
		end
	end
	ii = ii % #incomePool + 1
	local g = incomePool[ii]
	local t = g:FindFirstChild("T") :: TextLabel
	local _, size = model:GetBoundingBox()
	g.Adornee = pp
	g.StudsOffsetWorldSpace = Vector3.new(0, size.Y * 0.5 + 0.6, 0)
	g.Enabled = true
	t.Text = "+$" .. short(amount)
	t.TextTransparency = 0
	local st = t:FindFirstChildOfClass("UIStroke") :: UIStroke
	st.Transparency = 0
	g.Size = UDim2.fromOffset(70, 22)
	TweenService:Create(g, TweenInfo.new(0.25, Enum.EasingStyle.Back, Enum.EasingDirection.Out), { Size = UDim2.fromOffset(100, 32) }):Play()
	TweenService:Create(g, TweenInfo.new(1.1, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), {
		StudsOffsetWorldSpace = Vector3.new(0, size.Y * 0.5 + 2.6, 0),
	}):Play()
	task.delay(0.55, function()
		TweenService:Create(t, TweenInfo.new(0.5), { TextTransparency = 1 }):Play()
		TweenService:Create(st, TweenInfo.new(0.5), { Transparency = 1 }):Play()
	end)
	task.delay(1.15, function()
		if t.TextTransparency > 0.95 then
			g.Enabled = false
		end
	end)
end

-- ── монетки ───────────────────────────────────────────────────────────────────────────────────────────────────
type Coin = { p: Part, busy: boolean }
local coins: { Coin } = {}
local GOLD = Color3.fromRGB(255, 204, 64)
local function coinPool()
	if #coins > 0 then
		return
	end
	for i = 1, 28 do
		local p = newPart("FxCoin" .. i, Vector3.new(0.22, 1.1, 1.1))
		p.Shape = Enum.PartType.Cylinder
		p.Material = Enum.Material.SmoothPlastic
		p.Color = GOLD
		p.Reflectance = 0.15
		p.Transparency = 1
		local rim = Instance.new("SelectionBox") -- тёмный кант читается на светлом полу
		rim.Visible = false
		rim.Parent = p
		p.Parent = Lib.Runtime()
		table.insert(coins, { p = p, busy = false })
	end
end

-- n монеток из pos; target (Player/BasePart) — долетают до него, иначе падают и тают
function Base.Coins(pos: Vector3, n: number, target: any?)
	if not Lib.IS_CLIENT or not Lib.Near(pos, 160) then
		return
	end
	coinPool()
	local count = math.clamp(math.floor(n), 1, 14)
	for _ = 1, count do
		local c: Coin? = nil
		for _, x in coins do
			if not x.busy then
				c = x
				break
			end
		end
		if not c then
			return
		end
		local coin = c :: Coin
		coin.busy = true
		local p = coin.p
		p.Transparency = 0
		local ang = math.random() * math.pi * 2
		local v = Vector3.new(math.cos(ang) * (4 + math.random() * 6), 16 + math.random() * 8, math.sin(ang) * (4 + math.random() * 6))
		local spin = (math.random() - 0.5) * 30
		local t0 = os.clock()
		local start = pos + Vector3.new(0, 0.5, 0)
		local fly = 0.42 + math.random() * 0.12
		task.spawn(function()
			local last = start
			while true do
				local t = os.clock() - t0
				local cf: CFrame
				if t < fly then
					local q = start + v * t + Vector3.new(0, -46, 0) * t * t * 0.5
					cf = CFrame.new(q) * CFrame.Angles(0, t * spin, math.pi / 2)
					last = q
				else
					local r = Lib.RootOf(target)
					local tp: Vector3? = if r then r.Position else (if typeof(target) == "Instance" and target:IsA("BasePart") then target.Position else nil)
					if not tp then
						break
					end
					local x = math.clamp((t - fly) / 0.28, 0, 1)
					local q = last:Lerp(tp :: Vector3, x * x)
					cf = CFrame.new(q) * CFrame.Angles(0, t * spin, math.pi / 2)
					if x >= 1 then
						break
					end
				end
				p.CFrame = cf
				task.wait()
				if t > 1.6 then
					break
				end
			end
			Lib.Play("CoinSparkle", p.Position, { far = 160 })
			p.Transparency = 1
			coin.busy = false
		end)
	end
end

-- ── выпавший предмет ──────────────────────────────────────────────────────────────────────────────────────────
function Base.Drop(model: any, color: Color3?)
	if typeof(model) ~= "Instance" or not model:IsA("Model") then
		return
	end
	local pivot = model:GetPivot()
	if not Lib.Near(pivot.Position, 200) then
		return
	end
	local c = color or Lib.Color(model:GetAttribute("Rarity") or model:GetAttribute("Door"))
	-- падение с отскоком (локально)
	task.spawn(function()
		local t0 = os.clock()
		while model.Parent do
			local t = os.clock() - t0
			if t > 0.55 then
				break
			end
			local y: number
			if t < 0.28 then
				y = 3.2 * (1 - (t / 0.28) ^ 2)
			else
				local u = (t - 0.28) / 0.27
				y = math.sin(u * math.pi) * 0.7
			end
			model:PivotTo(pivot * CFrame.new(0, y, 0) * CFrame.Angles(0, (1 - math.min(t / 0.55, 1)) * 2, 0))
			task.wait()
		end
		if model.Parent then
			model:PivotTo(pivot)
		end
	end)
	task.delay(0.28, function()
		Lib.Play("ItemDrop", pivot.Position, { color = c })
	end)
	local pp = model.PrimaryPart or model:FindFirstChildWhichIsA("BasePart", true)
	if pp then
		local nodes = Lib.Loop("DropAura", pp, c)
		for _, n in nodes do
			if n:IsA("Attachment") then
				n.WorldCFrame = CFrame.new(Lib.Ground(pivot.Position, { model :: Instance }))
			end
		end
		task.delay(0.4, function()
			Lib.SetRate(nodes, 1)
		end)
	end
end

-- подсветка вора (Highlight на персонаже, только локально)
function Base.Thief(char: any, on: boolean)
	if typeof(char) ~= "Instance" or not char:IsA("Model") then
		return
	end
	local h = char:FindFirstChild("FxThief")
	if on and not h then
		local nh = Instance.new("Highlight")
		nh.Name = "FxThief"
		nh.FillColor = Color3.fromRGB(255, 70, 70)
		nh.FillTransparency = 0.82
		nh.OutlineColor = Color3.fromRGB(255, 90, 90)
		nh.OutlineTransparency = 0.05
		nh.DepthMode = Enum.HighlightDepthMode.AlwaysOnTop
		nh.Parent = char
	elseif not on and h then
		h:Destroy()
	end
end

function Base.LocalPlayer(): Player?
	return Players.LocalPlayer
end

return Base
