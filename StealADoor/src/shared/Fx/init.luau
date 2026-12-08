--!strict
-- Fx (владелец vfx): ЕДИНСТВЕННАЯ точка эффектов Steal a Door. Только клиент; на сервере любой вызов — no-op.
-- Внешний код зовёт Fx.<Name>(...) (coder-core через Client/Run/FxHook, pcall). Любой аргумент может быть nil —
-- функция тогда тихо ничего не делает. Не уступает (no yield), не кидает ошибок наружу.
-- Шаблоны: ReplicatedStorage.Assets.Vfx (tools/vfx/build_vfx.luau) или те же данные из Fx/Templates.
--
-- Хуки coder-core (v1.2):  DoorOpen(door) · DoorClose(door) · PortalEnter(player) · PortalExit(player) ·
--   GuardianWake(guardian?) · LootboxGrab(carrier?, box?) · Caught(player?) · Safe(player)
-- Свои (зовёт src/client/Vfx по сигналам Systems/атрибутам):  DoorSpawn(door) · DoorVanish(cframe, rarity) ·
--   Unpack(target, rarity, mutation?, own?) · BatHit(position, victim?, dropped?) · ItemDrop(model) ·
--   Coins(position, n, target?) · Income(model, amount) · Rebirth(player) · Protect(model, on) · Thief(char, on)
-- Runtime: Fx.Track*(model) — idle-анимации; Fx.Step(dt) — раз в кадр (ведёт src/client/Vfx/Main).
local Players = game:GetService("Players")

local Lib = require(script:WaitForChild("Lib"))
local Doors = require(script:WaitForChild("Doors"))
local Lootbox = require(script:WaitForChild("Lootbox"))
local Base = require(script:WaitForChild("Base"))
local Templates = require(script:WaitForChild("Templates"))

local Fx = {}

Fx.Templates = Templates
Fx.Lib = Lib
Fx.Color = Lib.Color
Fx.Tier = Lib.Tier

local IS_CLIENT = Lib.IS_CLIENT

local function inst(x: any, class: string): any
	if typeof(x) == "Instance" and x:IsA(class) and x.Parent ~= nil then
		return x
	end
	return nil
end

-- Цвет мира/двери, в которой сейчас персонаж (для входа/выхода): ближайшая копия мира или дверь
local function nearestRarity(pos: Vector3, folderName: string): string?
	local f = workspace:FindFirstChild(folderName)
	if not f then
		return nil
	end
	local best, bestD = nil, math.huge
	for _, m in f:GetChildren() do
		if m:IsA("Model") then
			local r = m:GetAttribute("Rarity")
			if type(r) == "string" then
				local d = (m:GetPivot().Position - pos).Magnitude
				if d < bestD then
					best, bestD = r, d
				end
			end
		end
	end
	return best
end

-- ── двери ─────────────────────────────────────────────────────────────────────────────────────────────────────
function Fx.DoorOpen(door: any)
	if not IS_CLIENT or not inst(door, "Model") then
		return
	end
	Doors.Open(door)
end

function Fx.DoorClose(door: any)
	if not IS_CLIENT or not inst(door, "Model") then
		return
	end
	Doors.Close(door)
end

-- Дверь выехала из портала конвейера (масштаб ведёт client/Vfx/Conveyor)
function Fx.DoorSpawn(door: any)
	if not IS_CLIENT or not inst(door, "Model") then
		return
	end
	local m = door :: Model
	local pivot = m:GetPivot()
	local c = Lib.Color(m:GetAttribute("Rarity"))
	Lib.Play("DoorSpawn", pivot.Position + Vector3.new(0, 6, 0), { color = c, ground = pivot.Position + Vector3.new(0, 0.1, 0), far = 260 })
end

function Fx.DoorVanish(cf: any, rarity: any)
	if not IS_CLIENT or typeof(cf) ~= "CFrame" then
		return
	end
	local c = Lib.Color(rarity)
	Lib.Play("DoorVanish", cf.Position + Vector3.new(0, 6, 0), { color = c, far = 260 })
end

-- ── портал: вход/выход (видит только сам игрок) ───────────────────────────────────────────────────────────────
local function portalBody(player: any, entering: boolean)
	local root = Lib.RootOf(player)
	if not root then
		return
	end
	local folder = if entering then "WorldCopies" else "Doors"
	local rarity = nearestRarity(root.Position, folder) or nearestRarity(root.Position, "Doors") or "Common"
	local c = Lib.Color(rarity)
	local isMe = player == Players.LocalPlayer
	if isMe then
		Lib.ScreenFlash(c:Lerp(Color3.new(1, 1, 1), 0.55), 0.85, 0.08, 0.4)
	end
	-- игрок уже стоит на месте после телепорта — свечение вокруг него
	task.delay(0.05, function()
		local r = Lib.RootOf(player)
		if r then
			Lib.Play("PortalBody", r.Position, { color = c, ground = Lib.Ground(r.Position) })
			Lib.Light(r.Position, c, 20, 4, 0.6)
		end
	end)
end

function Fx.PortalEnter(player: any)
	if not IS_CLIENT or not inst(player, "Player") then
		return
	end
	portalBody(player, true)
end

function Fx.PortalExit(player: any)
	if not IS_CLIENT or not inst(player, "Player") then
		return
	end
	portalBody(player, false)
end

-- ── хранитель ─────────────────────────────────────────────────────────────────────────────────────────────────
local function headPos(model: Model): (Vector3, Vector3)
	local cf, size = model:GetBoundingBox()
	local head = model:FindFirstChild("Head", true)
	local hp = if head and head:IsA("BasePart") then head.Position else cf.Position + Vector3.new(0, size.Y * 0.3, 0)
	return hp, cf.Position - Vector3.new(0, size.Y / 2, 0)
end

function Fx.GuardianWake(guardian: any)
	if not IS_CLIENT or not inst(guardian, "Model") then
		return
	end
	local m = guardian :: Model
	if not m.Parent then
		return
	end
	local hp, feet = headPos(m)
	-- рык сразу: вызов уже стоит на маркере Roar клипа Wake (Run/GuardianMarkers) — своей задержки нет
	Lib.Play("GuardianWake", feet, {
		ground = Lib.Ground(feet + Vector3.new(0, 1, 0), { m :: Instance }),
		offsets = { Head = hp - feet },
	})
	Lib.Shake(0.55, 0.55, feet)
	Lib.Light(hp, Color3.fromRGB(255, 230, 190), 26, 3, 0.4)
end

function Fx.GuardianStep(guardian: any)
	if not IS_CLIENT or not inst(guardian, "Model") then
		return
	end
	local _, feet = headPos(guardian :: Model)
	Lib.Play("GuardianStep", feet, { ground = Lib.Ground(feet + Vector3.new(0, 1, 0), { guardian }), far = 160 })
	Lib.Shake(0.08, 0.15, feet)
end

-- головокружение: звёздочки вокруг головы ~1.8 с
local dizzyBusy: { [Instance]: boolean } = {}
local function dizzy(char: Model)
	local head = char:FindFirstChild("Head")
	if not (head and head:IsA("BasePart")) or dizzyBusy[head] then
		return
	end
	dizzyBusy[head] = true
	local nodes = Lib.Loop("Dizzy", head, nil)
	for _, n in nodes do
		if n:IsA("Attachment") then
			n.Position = Vector3.new(0, head.Size.Y * 0.7, 0)
		end
	end
	Lib.SetRate(nodes, 1)
	task.delay(1.8, function()
		Lib.SetRate(nodes, 0)
		task.delay(1, function()
			for _, n in nodes do
				n:Destroy()
			end
			dizzyBusy[head] = nil
		end)
	end)
end

function Fx.Caught(player: any)
	if not IS_CLIENT then
		return
	end
	local root = Lib.RootOf(player)
	if not root then
		return
	end
	local pos = root.Position
	Lib.Play("Caught", pos + Vector3.new(0, 0.5, 0), { far = 200 })
	Lib.Light(pos, Color3.fromRGB(255, 220, 140), 18, 4, 0.3)
	Lib.Shake(0.7, 0.45, pos)
	if player == Players.LocalPlayer then
		Lib.ScreenFlash(Color3.fromRGB(255, 70, 60), 0.45, 0.04, 0.35)
	end
	local char = (player :: Player).Character
	if char then
		dizzy(char)
	end
end

-- Safe: зелёный купол раскрывается вокруг игрока + кольцо + конфетти
local dome: Part? = nil
function Fx.Safe(player: any)
	if not IS_CLIENT then
		return
	end
	local root = Lib.RootOf(player)
	if not root then
		return
	end
	local ground = Lib.Ground(root.Position)
	Lib.Play("Safe", root.Position, { ground = ground })
	Lib.Light(root.Position, Color3.fromRGB(120, 255, 150), 24, 3, 0.8)
	if not (dome and dome.Parent) then
		local d = Instance.new("Part")
		d.Name = "FxSafeDome"
		d.Shape = Enum.PartType.Ball
		d.Material = Enum.Material.ForceField
		d.Color = Color3.fromRGB(90, 255, 130)
		d.Anchored = true
		d.CanCollide = false
		d.CanQuery = false
		d.CanTouch = false
		d.CastShadow = false
		d.Parent = Lib.Runtime()
		dome = d
	end
	local d = dome :: Part
	local TweenService = game:GetService("TweenService")
	d.CFrame = CFrame.new(ground)
	d.Size = Vector3.new(3, 3, 3)
	d.Transparency = 0
	TweenService:Create(d, TweenInfo.new(0.55, Enum.EasingStyle.Back, Enum.EasingDirection.Out), { Size = Vector3.new(26, 26, 26) }):Play()
	task.delay(0.6, function()
		TweenService:Create(d, TweenInfo.new(0.7, Enum.EasingStyle.Quad, Enum.EasingDirection.In), { Transparency = 1 }):Play()
	end)
	task.delay(1.35, function()
		if d.Transparency > 0.99 then
			d.CFrame = CFrame.new(0, -1e4, 0) -- ForceField виден и при Transparency 1 — убираем из кадра
		end
	end)
	if player == Players.LocalPlayer then
		Lib.ScreenFlash(Color3.fromRGB(140, 255, 160), 0.3, 0.06, 0.45)
	end
end

-- ── лутбокс ───────────────────────────────────────────────────────────────────────────────────────────────────
function Fx.LootboxGrab(carrier: any, box: any)
	if not IS_CLIENT then
		return
	end
	local m = inst(box, "Model")
	local pos = (m and Lib.PosOf(m)) or (function()
		local r = Lib.RootOf(carrier)
		return r and r.Position
	end)()
	if not pos then
		return
	end
	local c = Lib.Color(if m then (m:GetAttribute("Door") or m:GetAttribute("Rarity")) else nil)
	Lib.Play("LootboxGrab", pos, { color = c, ground = Lib.Ground(pos - Vector3.new(0, 2, 0), if m then { m :: Instance } else nil) })
	Lib.Light(pos, c, 22, 5, 0.5)
	Lib.Shake(0.18, 0.25, pos)
	if m then
		Lootbox.Track(m, "pedestal")
	end
end

-- Раскрытие питомца. target: модель питомца (появляется «pop») / BasePart / Vector3. own — моя база (вспышка экрана).
function Fx.Unpack(target: any, rarity: any, mutation: any?, own: boolean?)
	if not IS_CLIENT then
		return
	end
	local pos = Lib.PosOf(target)
	if not pos then
		return
	end
	local tier = Lib.Tier(rarity)
	local c = Lib.Color(rarity)
	local k = 0.75 + tier * 0.09
	Lib.Play("Unpack", pos + Vector3.new(0, 0.6, 0), {
		color = c,
		tier = tier,
		scale = k,
		count = 0.7 + tier * 0.12,
		ground = Lib.Ground(pos, if typeof(target) == "Instance" then { target } else nil),
	})
	local mc = Lib.MutationColor(mutation)
	if mc then
		task.delay(0.1, function()
			Lib.Play("Mutation", pos + Vector3.new(0, 0.8, 0), { color = mc, rainbow = mutation == "Rainbow", scale = k })
		end)
	end
	Lib.Light(pos + Vector3.new(0, 2, 0), mc or c, 16 + tier * 3, 3 + tier * 0.8, 0.5 + tier * 0.08)
	if tier >= 5 then
		Lib.Shake(0.15 + (tier - 5) * 0.12, 0.35, pos)
	end
	if own and tier >= 5 then
		Lib.ScreenFlash(c:Lerp(Color3.new(1, 1, 1), 0.5), 0.35 + (tier - 5) * 0.1, 0.06, 0.5)
	end
	-- питомец «выпрыгивает»: масштаб 0.2 → 1 (back-out)
	local m = inst(target, "Model")
	if m then
		local model = m :: Model
		local s0 = model:GetScale()
		task.spawn(function()
			local t0 = os.clock()
			while model.Parent do
				local x = math.clamp((os.clock() - t0) / 0.45, 0, 1)
				model:ScaleTo(s0 * math.max(0.05, 0.2 + 0.8 * Lib.BackOut(x, 2.2)))
				if x >= 1 then
					break
				end
				task.wait()
			end
			if model.Parent then
				model:ScaleTo(s0)
			end
		end)
	end
end

-- ── бита / кража ──────────────────────────────────────────────────────────────────────────────────────────────
function Fx.BatHit(position: any, victim: any?, dropped: boolean?)
	if not IS_CLIENT or typeof(position) ~= "Vector3" then
		return
	end
	local hit = position :: Vector3
	local vr = Lib.RootOf(victim)
	if victim == nil then
		Lib.Play("BatHit", hit, { scale = 0.6, count = 0.5, far = 160 }) -- промах — маленький «вжух»
		return
	end
	if vr then
		hit = vr.Position + Vector3.new(0, 0.8, 0)
	end
	Lib.Play("BatHit", hit, { far = 200 })
	Lib.Light(hit, Color3.fromRGB(255, 230, 160), 14, 3, 0.25)
	Lib.Shake(if victim == Players.LocalPlayer then 0.6 else 0.25, 0.3, hit)
	local char = if typeof(victim) == "Instance" and victim:IsA("Player") then victim.Character else nil
	if char then
		dizzy(char)
		Base.Thief(char, false)
	end
	if victim == Players.LocalPlayer then
		Lib.ScreenFlash(Color3.fromRGB(255, 255, 255), 0.35, 0.03, 0.25)
	end
end

function Fx.ItemDrop(model: any)
	if not IS_CLIENT then
		return
	end
	Base.Drop(model)
end

function Fx.Thief(char: any, on: boolean)
	if not IS_CLIENT then
		return
	end
	Base.Thief(char, on)
end

function Fx.Protect(model: any, on: boolean)
	if not IS_CLIENT then
		return
	end
	Base.Protect(model, on == true)
end

-- ── деньги ────────────────────────────────────────────────────────────────────────────────────────────────────
function Fx.Income(model: any, amount: any)
	if not IS_CLIENT or type(amount) ~= "number" then
		return
	end
	Base.Income(model, amount)
end

function Fx.Coins(position: any, n: any, target: any?)
	if not IS_CLIENT or typeof(position) ~= "Vector3" then
		return
	end
	Base.Coins(position, tonumber(n) or 6, target)
end

-- Перерождение: кульминация — вспышка, столб, лучи, конфетти, двойное кольцо, шейк, экран
function Fx.Rebirth(player: any)
	if not IS_CLIENT then
		return
	end
	local root = Lib.RootOf(player)
	if not root then
		return
	end
	local pos = root.Position
	local c = Color3.fromRGB(255, 214, 90)
	Lib.Play("Rebirth", pos, { color = c, rainbow = false, ground = Lib.Ground(pos), far = 400 })
	task.delay(0.25, function()
		Lib.Play("Mutation", pos + Vector3.new(0, 1, 0), { color = Color3.fromRGB(255, 236, 160), scale = 1.5, count = 1.2, far = 400 })
	end)
	Lib.Light(pos + Vector3.new(0, 3, 0), c, 40, 8, 1.2)
	Lib.Shake(0.8, 0.6, pos)
	if player == Players.LocalPlayer then
		Lib.ScreenFlash(Color3.fromRGB(255, 240, 190), 0.8, 0.08, 0.9)
		task.delay(0.4, function()
			Base.Coins(pos + Vector3.new(0, 2, 0), 14, player)
		end)
	end
end

-- ── runtime (src/client/Vfx/Main) ─────────────────────────────────────────────────────────────────────────────
function Fx.TrackDoor(model: any)
	if IS_CLIENT then
		Doors.Track(model)
	end
end
function Fx.UntrackDoor(model: any)
	if IS_CLIENT and typeof(model) == "Instance" and model:IsA("Model") then
		Doors.Untrack(model)
	end
end
function Fx.PauseDoor(model: any, paused: boolean)
	if IS_CLIENT and typeof(model) == "Instance" and model:IsA("Model") then
		Doors.SetPaused(model, paused)
	end
end
-- открыть портал без вспышки (дверь уже стояла открытой, когда игрок зашёл / витрина)
function Fx.DoorShowOpen(model: any)
	if IS_CLIENT and typeof(model) == "Instance" and model:IsA("Model") then
		Doors.Open(model, true)
	end
end
function Fx.StaticPortal(part: any, forward: any, color: any)
	if IS_CLIENT and typeof(part) == "Instance" and part:IsA("BasePart") and typeof(forward) == "Vector3" then
		Doors.StaticPortal(part, forward, if typeof(color) == "Color3" then color else Color3.fromRGB(150, 215, 255))
	end
end
function Fx.TrackLootbox(model: any, kind: string?)
	if IS_CLIENT then
		Lootbox.Track(model, kind or "base")
	end
end
function Fx.UntrackLootbox(model: any)
	if IS_CLIENT and typeof(model) == "Instance" and model:IsA("Model") then
		Lootbox.Untrack(model)
	end
end
function Fx.LootboxCharging(model: any): boolean
	return typeof(model) == "Instance" and model:IsA("Model") and Lootbox.WasCharging(model)
end

local last = os.clock()
function Fx.Step()
	if not IS_CLIENT then
		return
	end
	local now = os.clock()
	local dt = math.min(now - last, 0.1)
	last = now
	Doors.Step(now)
	Lootbox.Step(now)
	Base.StepLasers(now, dt)
end

function Fx.Prewarm()
	Lib.Prewarm({
		"DoorOpen",
		"DoorClose",
		"DoorSpawn",
		"DoorVanish",
		"PortalBody",
		"GuardianWake",
		"GuardianStep",
		"Caught",
		"Safe",
		"LootboxGrab",
		"Unpack",
		"Mutation",
		"BatHit",
		"ItemDrop",
		"CoinSparkle",
		"Rebirth",
	})
end

-- Защита: внешний вызов никогда не роняет игру (FxHook и так в pcall; Main тоже зовёт через pcall)
local warned: { [string]: boolean } = {}
for name, fn in Fx :: any do
	if type(fn) == "function" and name ~= "Color" and name ~= "Tier" then
		(Fx :: any)[name] = function(...)
			local ok, res = pcall(fn, ...)
			if not ok then
				if not warned[name] then
					warned[name] = true
					warn(("[Fx] %s: %s"):format(name, tostring(res)))
				end
				return nil
			end
			return res
		end
	end
end

return Fx
