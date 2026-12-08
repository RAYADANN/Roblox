--!nonstrict
-- Fx (Bike v1, coder-systems 13.11; API — контракт GDD Snowboard §9.1 + «v5 трюки», имена функций не менять).
-- Только клиент; на сервере вызовы — no-op. Никогда не бросает ошибку наружу и не ждёт (вызывающие и так pcall).
-- Проигрывает ГОТОВЫЕ шаблоны vfx v2 из ReplicatedStorage.Assets.Vfx (docs/reports/vfx_v2.md §3) через Shared.FxBike:
--   Петли на велосипеде (rig, якоря — Attachment велосипеда: оси колёс, TrailPoint, Seat):
--     DustTrail.<Forest|Canyon> (пыль из-под заднего колеса ∝ скорости, биом — материал Terrain под колесом),
--     TireTrack.<биом> (след колёс на земле), BrakeSkid.<биом> (тормоз / занос: атрибут Brake / Skid),
--     ManualDust (атрибут Manual, цвет — биом), LeafKick (трава), WaterSplash.Spray (вода), SpeedLines (только свой),
--     ComboTrail (TrickTrail, цвет — тир множителя), Boost (Stream + LineL/LineR/Wake), GrindSparks, косметика Trail.<Id>.
--   Разовые: LandDust.<биом> (Land), CleanLand (LandClean), TrickFlash (Trick / ComboBank), UberBurst (Uber),
--     BoneCrack (BoneBreak), CrashImpact.<биом> + CrashFinisher.<Id> (Crash), NewRecord (Record), LevelUp, DropIn,
--     WaterSplash.Splash (въезд в воду), Boost.Kick (Boost).
--   Косметика (атрибут игрока Fx_<Slot>): Trail и CrashFinisher — шаблоны v2 (Assets.Vfx.Trail / CrashFinisher);
--     Landing и UberFx — как в Snowboard (Shared.FxCosmetic + FxShapes, собираются кодом).
-- Бюджет: разовые дальше FAR от камеры пропускаются; петли чужих — только ближе 160 studs (Ambient, 5 Гц).
local RunService = game:GetService("RunService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Players = game:GetService("Players")

local FxBike = require(script.Parent:WaitForChild("FxBike"))
local FxCosmetic = nil
pcall(function()
	FxCosmetic = require(script.Parent:FindFirstChild("FxCosmetic"))
end)
local FxShapes = nil
pcall(function()
	FxShapes = require(script.Parent:FindFirstChild("FxShapes"))
end)

local Fx = {}
Fx.FAR = 260
Fx.CONFIG = {
	DustFrom = 8, -- studs/s: пыль начинается
	DustFull = 88, -- полная пыль
	TrackFrom = 4, -- след колёс на земле
	SkidFull = 60, -- скорость полной струи тормоза
	SkidMin = 0.2, -- атрибут Skid выше — занос
	SpeedLinesFull = 140, -- studs/s = 1.0 для SpeedLines (Rate = MaxRate × max(0, s01 − 0.6) / 0.4)
	TrailFrom = 18, -- косметический след включается
	OtherNear = 160, -- петли чужих райдеров
	FinisherCooldown = 6, -- один финишер на крах
	LandMin = 10, -- удар слабее — без пыли
}

local IS_CLIENT = RunService:IsClient() or not RunService:IsRunning()

local function camPos(): Vector3?
	local cam = workspace.CurrentCamera
	return cam and cam.CFrame.Position
end

local function near(pos: Vector3, far: number?): boolean
	local c = camPos()
	return c == nil or (c - pos).Magnitude <= (far or Fx.FAR)
end

-- ── косметика: шаблоны и Id райдера ───────────────────────────────────────────────────────────────────────────────
local V2_SLOT = { Trail = "Trail", CrashFinisher = "CrashFinisher" } -- слот → папка Assets.Vfx (шаблоны vfx v2)
local cosRoot: Instance? = nil
local function cosmeticRoot(): Instance? -- Landing / UberFx (Snowboard FxCosmetic, собираются кодом)
	if cosRoot then
		return cosRoot
	end
	if not FxCosmetic then
		return nil
	end
	local ok, built = pcall(FxCosmetic.BuildAll)
	if ok and built then
		built:SetAttribute("Local", true)
		cosRoot = built
	end
	return cosRoot
end

-- шаблон косметики слота или nil
function Fx.CosTemplate(slot: string, id: string?): Instance?
	if type(id) ~= "string" or id == "" then
		return nil
	end
	local v2 = V2_SLOT[slot]
	if v2 then
		return FxBike.Tpl(v2, id)
	end
	local r = cosmeticRoot()
	local s = r and r:FindFirstChild(slot)
	return s and s:FindFirstChild(id)
end

-- Id эффекта слота у райдера (nil = по умолчанию). Атрибут модели Fx_<Slot> → игрок персонажа → LocalPlayer (манекен повтора).
local function fxId(rider: Instance, slot: string): string?
	if typeof(rider) ~= "Instance" then
		return nil
	end
	local key = "Fx_" .. slot
	local v = rider:GetAttribute(key)
	if v == nil then
		local plr = Players:GetPlayerFromCharacter(rider)
		if not plr and rider:IsA("Model") and IS_CLIENT then
			plr = Players.LocalPlayer
		end
		v = plr and plr:GetAttribute(key)
	end
	if type(v) ~= "string" or v == "" then
		return nil
	end
	return if Fx.CosTemplate(slot, v) then v else nil
end
Fx.EffectId = fxId

-- ── rig райдера ──────────────────────────────────────────────────────────────────────────────────────────────────
type Rig = { [string]: any }
local rigs: { [Model]: Rig } = setmetatable({}, { __mode = "k" }) :: any

local function bikeOf(char: Instance): Model?
	if typeof(char) ~= "Instance" then
		return nil
	end
	local b = char:FindFirstChild("Bike")
	return if b and b:IsA("Model") and b:FindFirstChild("AxleBack", true) then b else nil
end

local function destroyRig(r: Rig)
	for _, h in r.H do
		pcall(h.Destroy, h)
	end
	if r.Cos then
		pcall(r.Cos.Destroy, r.Cos)
	end
end

local function rigFor(char: Model): Rig?
	if not IS_CLIENT then
		return nil
	end
	local bike = bikeOf(char)
	if not bike then
		return nil
	end
	local r = rigs[char]
	if r and r.Bike == bike and r.Host.Parent and r.Alive then
		return r
	end
	if r then
		destroyRig(r)
	end
	local A, host = FxBike.Anchors(bike)
	if not (A and host) then
		return nil
	end
	local opts = { anchors = A, host = host } -- петли заезда: Rate = MaxRate × сила (vfx_v2: DustTrail = MaxRate × speed01)
	local H = {}
	local function mount(name: string, ...: string)
		local h = FxBike.Mount(FxBike.Tpl(...), nil, opts)
		if h then
			H[name] = h
		end
	end
	mount("DustForest", "DustTrail", "Forest")
	mount("DustCanyon", "DustTrail", "Canyon")
	mount("TrackForest", "TireTrack", "Forest")
	mount("TrackCanyon", "TireTrack", "Canyon")
	mount("SkidForest", "BrakeSkid", "Forest")
	mount("SkidCanyon", "BrakeSkid", "Canyon")
	mount("Manual", "ManualDust")
	mount("Leaf", "LeafKick")
	mount("Boost", "Boost")
	mount("Combo", "ComboTrail")
	mount("Grind", "GrindSparks")
	local water = FxBike.Tpl("WaterSplash")
	if water then -- только петли (Spray / Ripple); Splash — разовый
		H.Water = FxBike.Mount(water, nil, opts)
	end
	r = {
		Bike = bike, Host = host, A = A, H = H, Alive = true, Last = os.clock(), Biome = "Forest", InWater = false,
		BoostToken = 0, BoostHeld = false, TrickOn = false, Cos = nil, CosId = nil, Own = char == (Players.LocalPlayer and Players.LocalPlayer.Character),
	}
	if r.Own then
		mount("Lines", "SpeedLines")
	end
	rigs[char] = r
	return r
end

local function set(r: Rig, name: string, k: number, trails: boolean?)
	local h = r.H[name]
	if h then
		h:Set(k, trails)
	end
end

-- цвет ManualDust по биому = цвет пыли этого биома
local function tintManual(r: Rig)
	local h = r.H.Manual
	local src = FxBike.Tpl("DustTrail", r.Biome)
	local plume = src and src:FindFirstChild("Plume", true)
	if h and plume and plume:IsA("ParticleEmitter") then
		for _, it in h.Emitters do
			it.e.Color = plume.Color
		end
	end
end

-- косметический след (Fx_Trail): шаблон Assets.Vfx.Trail.<Id>, включён при скорости > TrailFrom, в полёте и в трюке
local function cosTrail(r: Rig, rider: Model, speed: number)
	local id = fxId(rider, "Trail")
	if r.CosId ~= id or (r.Cos and not r.Cos:Alive()) then
		if r.Cos then
			r.Cos:Destroy()
		end
		r.Cos, r.CosId = nil, id
		if id then
			r.Cos = FxBike.Mount(Fx.CosTemplate("Trail", id), r.Bike) -- якоря заново: велосипед уже сдвинулся
		end
	end
	if not r.Cos then
		return
	end
	local k = 0
	if speed > Fx.CONFIG.TrailFrom then
		k = math.clamp((speed - Fx.CONFIG.TrailFrom) / 50, 0.35, 1)
	elseif r.TrickOn then
		k = 0.8
	elseif rider:GetAttribute("Airborne") == true then
		k = 0.6
	end
	r.Cos:Set(k, k > 0)
end

local function stopRig(char: Model)
	local r = rigs[char]
	if not r then
		return
	end
	for _, h in r.H do
		h:Set(0, false)
	end
	if r.Cos then
		r.Cos:Set(0, false)
	end
	r.BoostToken += 1
	r.BoostHeld = false
	r.TrickOn = false
end
Fx.StopRider = stopRig

-- rider: персонаж. speed: studs/s (0 = в воздухе / на перилах). 10 Гц из Ride (и 5 Гц для чужих из Ambient).
function Fx.SnowSpray(rider: Model, speed: number)
	local r = rigFor(rider)
	if not r then
		return
	end
	speed = tonumber(speed) or 0
	r.Last = os.clock()
	local C = Fx.CONFIG
	local grounded = speed > 0.5
	local mat = nil
	if grounded then
		local tp = r.Bike:FindFirstChild("TrailPoint", true)
		local p = if tp and tp:IsA("Attachment") then tp.WorldPosition else r.Host.Position
		mat = FxBike.Ground(p, { rider }, 3, true)
		if mat == nil then
			grounded = false -- микро-подлёт: под колесом пусто
		end
	end
	local water = mat == Enum.Material.Water
	if water and not r.InWater and near(r.Host.Position) then
		FxBike.OneShot(FxBike.Tpl("WaterSplash"), r.Bike, { ignore = { rider } })
	end
	r.InWater = water
	if grounded and not water then
		local b = FxBike.Biome(mat)
		if b ~= r.Biome then
			r.Biome = b
			tintManual(r)
		end
	end
	local k = if grounded and not water then math.clamp((speed - C.DustFrom) / (C.DustFull - C.DustFrom), 0, 1) ^ 0.8 else 0
	local other = if r.Biome == "Forest" then "Canyon" else "Forest"
	set(r, "Dust" .. r.Biome, k)
	set(r, "Dust" .. other, 0)
	local track = grounded and not water and speed > C.TrackFrom
	set(r, "Track" .. r.Biome, 0, track)
	set(r, "Track" .. other, 0, false)
	-- тормоз / занос: заднее колесо (атрибуты Ride: Brake, Skid)
	local skid = 0
	if grounded and not water and (rider:GetAttribute("Brake") == true or (tonumber(rider:GetAttribute("Skid")) or 0) > C.SkidMin) then
		skid = math.clamp(speed / C.SkidFull, 0, 1)
	end
	set(r, "Skid" .. r.Biome, skid)
	set(r, "Skid" .. other, 0)
	set(r, "Manual", if grounded and not water and rider:GetAttribute("Manual") == true then math.clamp(speed / 60, 0.3, 1) else 0)
	set(r, "Leaf", if grounded and mat and FxBike.Leafy[mat] then k else 0)
	set(r, "Water", if water then math.clamp(speed / 60, 0.3, 1) else 0)
	if r.H.Lines then
		local s01 = (tonumber(rider:GetAttribute("Speed")) or speed) / C.SpeedLinesFull
		set(r, "Lines", math.clamp((s01 - 0.6) / 0.4, 0, 1))
	end
	pcall(cosTrail, r, rider, speed)
end

-- Ускоритель / Boost: вспышка Kick + струя и полосы на 1 с
function Fx.Boost(rider: Model)
	local r = rigFor(rider)
	if not r then
		return
	end
	if near(r.Host.Position) then
		FxBike.OneShot(FxBike.Tpl("Boost"), r.Bike, { ignore = { rider } })
	end
	r.BoostToken += 1
	local tok = r.BoostToken
	set(r, "Boost", 1, true)
	task.delay(1, function()
		if r.BoostToken == tok and not r.BoostHeld then
			set(r, "Boost", 0, false)
		end
	end)
end

-- зажатый Boost (E): струя + полосы, пока on
function Fx.BoostTrail(rider: Model, on: boolean)
	local r = rigFor(rider)
	if not r then
		return
	end
	r.BoostHeld = on == true
	r.BoostToken += 1
	set(r, "Boost", if on then 1 else 0, on == true)
end

-- [legacy Snowboard] нервный баланс — у велосипеда нет шаблона
function Fx.Wobble(_rider: Model, _level: number) end

local function oneShotAt(name: string, rider: Model, opts: any?): boolean
	local bike = bikeOf(rider)
	local root = rider:FindFirstChild("HumanoidRootPart") :: BasePart?
	local pos = if bike then bike:GetPivot().Position elseif root then root.Position else nil
	if not pos or not near(pos) then
		return false
	end
	local tpl = FxBike.Tpl(name)
	if not tpl then
		return false
	end
	opts = opts or {}
	opts.ignore = opts.ignore or { rider }
	if bike then
		return FxBike.OneShot(tpl, bike, opts) ~= nil
	end
	local _, gp = FxBike.Ground((root :: BasePart).Position, { rider }, 8)
	return FxBike.OneShot(tpl, CFrame.new(gp or (root :: BasePart).Position - Vector3.new(0, 3, 0)) * (root :: BasePart).CFrame.Rotation, opts) ~= nil
end

local function biomeAt(rider: Model, pos: Vector3): (string, boolean)
	local mat = FxBike.Ground(pos, { rider }, 8, true)
	return FxBike.Biome(mat), mat == Enum.Material.Water
end

-- приземление: кольцо пыли по силе удара (studs/s; 60 = большое)
function Fx.Land(rider: Model, impact: number)
	impact = tonumber(impact) or 0
	if impact < Fx.CONFIG.LandMin or typeof(rider) ~= "Instance" then
		return
	end
	local bike = bikeOf(rider)
	local root = rider:FindFirstChild("HumanoidRootPart") :: BasePart?
	local pos = if bike then bike:GetPivot().Position elseif root then root.Position else nil
	if not pos or not near(pos) then
		return
	end
	local biome, water = biomeAt(rider, pos)
	local k = math.clamp(impact / 60, 0.6, 1.5)
	local tpl = if water then FxBike.Tpl("WaterSplash") else FxBike.Tpl("LandDust", biome)
	if bike then
		FxBike.OneShot(tpl, bike, { scale = 0.7 + 0.3 * k, count = k, ignore = { rider } })
	elseif root then
		FxBike.OneShot(tpl, CFrame.new(root.Position - Vector3.new(0, 3, 0)), { scale = 0.7 + 0.3 * k, count = k, ignore = { rider } })
	end
end

-- CLEAN: вспышка-ударная волна + косметика Landing (Fx_Landing, Snowboard FxShapes)
function Fx.LandClean(rider: Model)
	if typeof(rider) ~= "Instance" then
		return
	end
	oneShotAt("CleanLand", rider)
	local id = fxId(rider, "Landing")
	local tpl = id and Fx.CosTemplate("Landing", id)
	local root = rider:FindFirstChild("HumanoidRootPart") :: BasePart?
	if tpl and FxShapes and root and near(root.Position) then
		pcall(FxShapes.Play, tpl, { pos = root.Position - Vector3.new(0, 2.5, 0), rider = rider, ignore = { rider } })
	end
end

function Fx.LandSloppy(_rider: Model) end -- пыль уже даёт Fx.Land; без вспышки (не награда)

-- отрыв (bunny hop / кромка): маленький выброс пыли из-под колёс
function Fx.Pop(rider: Model)
	local r = rigFor(rider)
	if not r or r.InWater or not near(r.Host.Position) then
		return
	end
	local mat = FxBike.Ground(r.Host.Position, { rider }, 4)
	if mat then
		FxBike.OneShot(FxBike.Tpl("LandDust", FxBike.Biome(mat)), r.Bike, { scale = 0.6, count = 0.5, ignore = { rider } })
	end
end

function Fx.SpinRing(_rider: Model, _axis: Vector3) end -- нет шаблона v2 (TrickFlash на каждом трюке)
function Fx.Grab(_rider: Model, _grabName: string) end -- вспышка — по завершении трюка (Fx.TrickFlash)

-- трюк выполнен (в воздухе): вспышка у райдера, цвет — тир комбо
local TIER = { "Tier1", "Tier1", "Tier2", "Tier2", "Tier2", "Tier3" }
local function tierOf(mult: number): string
	if mult < 0 then
		return "Uber"
	end
	return TIER[math.clamp(math.floor(mult), 1, #TIER)] or "Tier3"
end
local function tierColor(tier: string): ColorSequence?
	local t = FxBike.Tpl("ComboTrail")
	local c = t and t:GetAttribute(tier)
	return if typeof(c) == "ColorSequence" then c else nil
end
Fx.TrailLook = tierOf

function Fx.TrickFlash(rider: Model, mult: number?)
	if typeof(rider) ~= "Instance" then
		return
	end
	local m = tonumber(mult) or tonumber(rider:GetAttribute("ComboMult")) or 1
	oneShotAt("TrickFlash", rider, { color = tierColor(tierOf(m)) })
end

-- Uber-трюк: UberBurst + косметика UberFx (Fx_UberFx)
function Fx.Uber(rider: Model, _uberName: string)
	if typeof(rider) ~= "Instance" then
		return
	end
	oneShotAt("UberBurst", rider)
	local id = fxId(rider, "UberFx")
	local tpl = id and Fx.CosTemplate("UberFx", id)
	local root = rider:FindFirstChild("HumanoidRootPart") :: BasePart?
	if tpl and FxShapes and root and near(root.Position) then
		pcall(FxShapes.Play, tpl, { pos = root.Position, follow = root, rider = rider, ignore = { rider } })
	end
end

-- банк комбо: крупная золотая вспышка
function Fx.ComboBank(rider: Model, _cash: number)
	if typeof(rider) == "Instance" then
		oneShotAt("TrickFlash", rider, { scale = 1.35, count = 1.5, color = tierColor("Tier2") })
	end
end

-- цветной след комбо на осях колёс: mult = множитель на отрыве (0 = стоп, −1 = Uber)
function Fx.TrickTrail(rider: Model, mult: number)
	local r = rigFor(rider)
	if not r then
		return
	end
	mult = tonumber(mult) or 0
	r.TrickOn = mult ~= 0
	local h = r.H.Combo
	if not h then
		return
	end
	if mult == 0 or not near(r.Host.Position) then
		h:Set(0, false)
		return
	end
	local tier = if rider:GetAttribute("Uber") ~= nil and rider:GetAttribute("Uber") ~= "" then "Uber" else tierOf(mult)
	local seq = tierColor(tier)
	if seq then
		h:Color(seq, { RearGlow = true, FrontGlow = true, RearHaze = true, FrontHaze = true })
	end
	h:Set(1, true)
end

function Fx.GrindStart(rider: Model)
	local r = rigFor(rider)
	if r and near(r.Host.Position) then
		set(r, "Grind", 1)
	end
end

function Fx.GrindStop(rider: Model)
	local r = rigs[rider]
	if r then
		set(r, "Grind", 0)
	end
end

-- мануал (Ride/Feedback: ManualStart / ManualEnd); дальше пыль ведёт SnowSpray по атрибуту Manual
function Fx.Manual(rider: Model, on: boolean)
	local r = rigFor(rider)
	if r then
		set(r, "Manual", if on then 0.6 else 0)
	end
end

-- [vfx] гасит rig, который никто не обновлял 0.5 с (заезд кончился / игрок ушёл). Ambient 5 Гц.
function Fx.Sweep()
	local now = os.clock()
	for char, r in rigs do
		if not char.Parent or not r.Host.Parent then
			destroyRig(r)
			rigs[char] = nil
		elseif now - r.Last > 0.5 and r.Last ~= math.huge then
			stopRig(char)
			r.Last = math.huge
		end
	end
end

local finAt: { [Instance]: number } = setmetatable({}, { __mode = "k" }) :: any
-- крах: удар о землю (биом) + косметический финишер (Fx_CrashFinisher, один раз на крах)
function Fx.Crash(rider: Model, impact: number)
	if typeof(rider) ~= "Instance" then
		return
	end
	stopRig(rider)
	local root = rider:FindFirstChild("HumanoidRootPart") :: BasePart?
	if not root or not near(root.Position) then
		return
	end
	local k = math.clamp((tonumber(impact) or 40) / 80, 0.6, 1.6)
	local biome, water = biomeAt(rider, root.Position)
	local _, gp = FxBike.Ground(root.Position, { rider }, 10)
	local look = root.AssemblyLinearVelocity
	look = Vector3.new(look.X, 0, look.Z)
	local rot = if look.Magnitude > 1 then CFrame.lookAt(Vector3.zero, look) else root.CFrame.Rotation
	local ground = CFrame.new(gp or (root.Position - Vector3.new(0, 2.5, 0))) * rot
	local tpl = if water then FxBike.Tpl("WaterSplash") else FxBike.Tpl("CrashImpact", biome)
	FxBike.OneShot(tpl, ground, { scale = 0.7 + 0.35 * k, count = k, ignore = { rider } })
	local fin = fxId(rider, "CrashFinisher")
	local ftpl = fin and Fx.CosTemplate("CrashFinisher", fin)
	local now = os.clock()
	if ftpl and now - (finAt[rider] or -100) > Fx.CONFIG.FinisherCooldown then
		finAt[rider] = now
		task.delay(0.04, function()
			FxBike.OneShot(ftpl, ground, { ignore = { rider }, life = ftpl:GetAttribute("Life") })
		end)
	end
end

-- кость: CRACK у части тела (part — часть R15, amount — Cash)
local lastBone = 0
function Fx.BoneBreak(part: BasePart, _boneName: string, amount: number)
	if typeof(part) ~= "Instance" or not part:IsA("BasePart") or not near(part.Position) then
		return
	end
	local now = os.clock()
	local crowded = now - lastBone < 0.08
	lastBone = now
	local big = (tonumber(amount) or 0) >= 40
	local A = FxBike.PointAnchors(CFrame.new(part.Position - Vector3.new(0, 1.5, 0)))
	A.Root = CFrame.new(part.Position - Vector3.new(0, 1.2, 0)) -- Core Offset (0, 1.2, 0) → точно в кость
	FxBike.OneShot(FxBike.Tpl("BoneCrack"), A, { scale = if big then 1.25 else 1, count = if crowded then 0.5 else 1 })
end

function Fx.Pickup(_part: BasePart) end -- пикапов в Bike нет (нет шаблона)

-- новый рекорд / уровень / старт заезда — у райдера
function Fx.Record(rider: Model)
	if typeof(rider) == "Instance" then
		oneShotAt("NewRecord", rider)
	end
end
function Fx.LevelUp(rider: Model)
	if typeof(rider) == "Instance" then
		oneShotAt("LevelUp", rider)
	end
end
function Fx.DropIn(rider: Model)
	if typeof(rider) == "Instance" then
		oneShotAt("DropIn", rider)
	end
end

-- [vfx] предзагрузка текстур шаблонов (Ambient при старте): без рывка на первом эффекте
function Fx.Prewarm()
	local root = FxBike.Root()
	if root and RunService:IsRunning() then
		pcall(Fx.EnsurePreviewModels)
		task.spawn(function()
			pcall(function()
				game:GetService("ContentProvider"):PreloadAsync({ root })
			end)
		end)
	end
end

-- [vfx] чужие райдеры (их Fx-вызовы до нас не доходят): петли по реплицированной скорости + посадка по лучу. Ambient 5 Гц.
local otherAir: { [Model]: number } = setmetatable({}, { __mode = "k" }) :: any
local otherParams = RaycastParams.new()
otherParams.FilterType = Enum.RaycastFilterType.Exclude
otherParams.IgnoreWater = true
function Fx.RiderOther(char: Model, speed: number)
	local root = char:FindFirstChild("HumanoidRootPart")
	if root and near(root.Position, Fx.CONFIG.OtherNear) then
		otherParams.FilterDescendantsInstances = { char }
		local hit = workspace:Raycast(root.Position, Vector3.new(0, -7, 0), otherParams)
		Fx.SnowSpray(char, if hit then speed else 0)
		local now = os.clock()
		if not hit then
			otherAir[char] = otherAir[char] or now
		else
			local t0 = otherAir[char]
			otherAir[char] = nil
			if t0 and now - t0 >= 0.5 then
				Fx.Land(char, 40)
				Fx.LandClean(char)
			end
		end
	else
		otherAir[char] = nil
		stopRig(char)
	end
end

-- ══ превью косметики (LOCKER / магазин) ══════════════════════════════════════════════════════════════════════════
-- замороженная модель эффекта для ViewportFrame (частицы во VPF не рисуются). nil = неизвестный Id.
function Fx.PreviewModel(id: string): Model?
	local slotOf, it = nil, nil
	for _, slot in { "Trail", "CrashFinisher", "Landing", "UberFx" } do
		if not it then
			it = Fx.CosTemplate(slot, id)
			slotOf = it and slot
		end
	end
	if not (it and FxCosmetic) then
		return nil
	end
	local src = it
	if V2_SLOT[slotOf] then -- шаблон v2: Snapshot ждёт атрибуты Slot / Width и Ribbon (Trail)
		src = it:Clone()
		src:SetAttribute("Slot", slotOf)
		src:SetAttribute("Width", src:GetAttribute("Width") or 1.5)
		for _, d in src:GetDescendants() do
			if d:IsA("Attachment") and d:GetAttribute("Anchor") == "Ground" then
				d:SetAttribute("Flat", true)
			end
		end
	end
	local ok, m = pcall(FxCosmetic.Snapshot, src)
	if src ~= it then
		src:Destroy()
	end
	return if ok then m else nil
end

-- Assets.FxPreview.<Id> (ui util/Cosmetics.fx) — собирается на клиенте, если в place нет
function Fx.EnsurePreviewModels()
	local a = ReplicatedStorage:FindFirstChild("Assets")
	if not a or a:FindFirstChild("FxPreview") then
		return
	end
	local f = Instance.new("Folder")
	f.Name = "FxPreview"
	local ok, Cfg = pcall(require, script.Parent:FindFirstChild("CosmeticConfig"))
	if ok then
		for _, it in Cfg.List do
			if Cfg.SlotKind(it.Slot) == "Fx" then
				local m = Fx.PreviewModel(it.Id)
				if m then
					m.Name = it.Id
					m.Parent = f
				end
			end
		end
	end
	f.Parent = a
end

-- Живое превью в МИРЕ (манекен LOCKER / стойка). target: Model / BasePart / Attachment / CFrame / Vector3 (корень райдера,
-- ноги ≈ 3 studs ниже). ViewportFrame — замороженная модель. Возвращает { Stop }.
function Fx.Preview(slot: string, id: string, target: any)
	local handle = { Alive = true }
	local objs = {}
	function handle.Stop()
		handle.Alive = false
		for _, o in objs do
			pcall(o.Destroy, o)
		end
		table.clear(objs)
	end
	if typeof(target) == "Instance" and target:IsA("ViewportFrame") then
		local m = Fx.PreviewModel(id)
		if m then
			m.Name = "FxPreview"
			m.Parent = target
			table.insert(objs, m)
			if not target.CurrentCamera then
				local cf, size = m:GetBoundingBox()
				local cam = Instance.new("Camera")
				cam.FieldOfView = 30
				cam.CFrame = CFrame.lookAt(cf.Position + Vector3.new(0.55, 0.35, -1).Unit * size.Magnitude * 1.7, cf.Position)
				cam.Parent = target
				target.CurrentCamera = cam
				table.insert(objs, cam)
			end
		end
		return handle
	end
	local base: CFrame? = nil
	if typeof(target) == "CFrame" then
		base = target
	elseif typeof(target) == "Vector3" then
		base = CFrame.new(target)
	elseif typeof(target) == "Instance" then
		if target:IsA("Model") then
			local root = target:FindFirstChild("HumanoidRootPart")
			base = if root and root:IsA("BasePart") then root.CFrame else target:GetPivot()
		elseif target:IsA("BasePart") then
			base = target.CFrame
		elseif target:IsA("Attachment") then
			base = target.WorldCFrame
		end
	end
	local tpl = Fx.CosTemplate(slot, id)
	if not (base and tpl) then
		return handle
	end
	local feet = (base :: CFrame) * CFrame.new(0, -3, 0)
	if slot == "Trail" then
		-- носитель кружит вокруг стойки (r = 6): трейл рисуется, частицы в полную силу
		local carrier = Instance.new("Part")
		carrier.Name = "FxPreviewCarrier"
		carrier.Anchored, carrier.CanCollide, carrier.CanQuery, carrier.CanTouch = true, false, false, false
		carrier.Transparency = 1
		carrier.Size = Vector3.new(0.2, 0.2, 0.2)
		carrier.CFrame = feet
		carrier.Parent = workspace
		table.insert(objs, carrier)
		local A = FxBike.PointAnchors(CFrame.new())
		for k, v in A do
			A[k] = feet * v
		end
		local h = FxBike.Mount(tpl, nil, { anchors = A, host = carrier })
		if h then
			h:Set(1, true)
		end
		local t0 = os.clock()
		task.spawn(function()
			while handle.Alive and carrier.Parent do
				local ang = (os.clock() - t0) * 2.6
				carrier.CFrame = feet * CFrame.Angles(0, -ang, 0) * CFrame.new(6, 0, 0)
				RunService.Heartbeat:Wait()
			end
		end)
		return handle
	end
	task.spawn(function()
		while handle.Alive do
			if V2_SLOT[slot] then
				local hld = FxBike.OneShot(tpl, feet, {})
				if hld then
					table.insert(objs, hld)
				end
			elseif FxShapes then
				pcall(FxShapes.Play, tpl, { pos = (base :: CFrame).Position, isLocal = false })
			end
			task.wait(if slot == "CrashFinisher" then 3 else 2.2)
		end
	end)
	return handle
end

Fx.V5 = { "SpinRing", "TrickTrail", "Grab", "Uber", "Pop", "LandClean", "LandSloppy", "GrindStart", "GrindStop", "BoostTrail", "ComboBank" }

return Fx
