--!strict
-- Race/Bots (coder-systems race, 14.11): серверные боты-райдеры гонки (GDD «Боты»). Дешёвые: без физики езды.
--   Модель: R15-болванка (Players:CreateHumanoidModelFromDescription, цвета случайные) + велосипед Assets.Bikes через
--   BikeService.Attach (BikeRig), тег RaceBot, в workspace.RaceBots. Корень ведут AlignPosition/AlignOrientation
--   (Rigidity, владелец — сервер) каждый Heartbeat → физическая репликация сглаживает у клиентов.
--   Движение: s вдоль пути гонки (RacePath) + «гуляние» поперёк, высота — луч к рельефу/рампам каждый кадр.
--   Скорость: профиль по уклону пути (Skill.Flat → Cruise при SlopeRef, потолок MaxSpeed) + лёгкий rubber band.
--   Полёт: земля ушла вниз от траектории больше TakeoffGap → баллистика (Gravity, Hang у вершины) — так боты сами
--   прыгают с рамп и дропов. В полёте — трюк (атрибут Trick) и спин 360 (Spin), если прогноз полёта позволяет.
--   Падение: на приземлении после BigAir с шансом Skill.CrashChance (или недокрученный спин) → лежит CrashTime
--   (атрибут Crashed), затем респаун на последних пройденных воротах со скоростью 0.
-- Поза (руки/ноги/педали/трюки) — клиент coder-ride по тегу RaceBot и атрибутам (contracts.md «Race»).
local CollectionService = game:GetService("CollectionService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local RaceConfig = require(Shared:WaitForChild("RaceConfig"))
local RacePath = require(Shared:WaitForChild("RacePath"))
local Ground = require(script.Parent:WaitForChild("Ground"))
local BikeService = require(script.Parent.Parent:WaitForChild("Services"):WaitForChild("BikeService"))

local Bots = {}

local B = RaceConfig.Bot
local rng = Random.new()
local template: Model? = nil
local templateBusy = false
local folder: Folder? = nil

export type Bot = {
	Slot: number,
	Name: string,
	BikeId: string,
	Skill: RaceConfig.Skill,
	Model: Model,
	Root: BasePart,
	AlignP: AlignPosition,
	AlignO: AlignOrientation,
	Path: RacePath.Path,
	Grid: CFrame, -- место на решётке
	GridLateral: number, -- боковое смещение решётки (тает на первых 300 studs)
	S: number, -- studs вдоль пути
	Speed: number,
	Y: number, -- высота земли/полёта (низ «рамы»)
	Vy: number,
	Air: boolean,
	AirT: number,
	AirEst: number, -- прогноз длительности полёта на отрыве
	Trick: string,
	TrickT: number, -- с до конца позы трюка
	Spin: number, -- градусы
	SpinOn: boolean,
	Crashed: boolean,
	CrashT: number,
	LanePhase: number,
	Lateral: number,
	Up: Vector3,
	Yaw: number, -- для Steer
	Steer: number,
	LastGateS: number, -- s последних пройденных ворот (респаун)
	LastAttr: number,
	Finished: boolean,
	Started: boolean,
}

local function strip(m: Model)
	for _, d in m:GetDescendants() do
		if d:IsA("Script") or d:IsA("LocalScript") then
			d:Destroy() -- Animate и т.п.: позу делает клиент
		elseif d:IsA("BasePart") then
			d.CanCollide = false
			d.CanQuery = false
			d.CanTouch = false
			d.Massless = d.Name ~= "HumanoidRootPart"
		end
	end
end

-- Шаблон R15 (один раз, с ожиданием). Не вышло — простая модель: корень + Humanoid (виден только велосипед).
local function buildTemplate(): Model
	local ok, m = pcall(function()
		local desc = Instance.new("HumanoidDescription")
		return Players:CreateHumanoidModelFromDescription(desc, Enum.HumanoidRigType.R15)
	end)
	if ok and m then
		strip(m)
		return m
	end
	warn("[Race] bot R15 template failed — root-only bots:", m)
	local fb = Instance.new("Model")
	local root = Instance.new("Part")
	root.Name = "HumanoidRootPart"
	root.Size = Vector3.new(2, 2, 1)
	root.Transparency = 1
	root.Parent = fb
	fb.PrimaryPart = root
	local hum = Instance.new("Humanoid")
	hum.Parent = fb
	strip(fb)
	return fb
end

function Bots.Init()
	local f = workspace:FindFirstChild("RaceBots")
	if not f then
		local nf = Instance.new("Folder")
		nf.Name = "RaceBots"
		nf.Parent = workspace
		f = nf
	end
	folder = f :: Folder
	Ground.Ignore(f :: Instance)
	task.spawn(function()
		templateBusy = true
		template = buildTemplate()
		templateBusy = false
	end)
end

local function getTemplate(): Model
	local t0 = os.clock()
	while not template and templateBusy and os.clock() - t0 < 5 do
		task.wait(0.1)
	end
	if not template then
		template = buildTemplate()
	end
	return template :: Model
end

local function paint(m: Model)
	local skin = Color3.fromHSV(rng:NextNumber(0.03, 0.1), rng:NextNumber(0.25, 0.6), rng:NextNumber(0.35, 0.95))
	local shirt = Color3.fromHSV(rng:NextNumber(), rng:NextNumber(0.5, 0.9), rng:NextNumber(0.5, 0.95))
	local pants = Color3.fromHSV(rng:NextNumber(), rng:NextNumber(0.1, 0.5), rng:NextNumber(0.15, 0.45))
	local bc = m:FindFirstChildOfClass("BodyColors") or Instance.new("BodyColors")
	bc.HeadColor3 = skin
	bc.LeftArmColor3, bc.RightArmColor3 = skin, skin
	bc.TorsoColor3 = shirt
	bc.LeftLegColor3, bc.RightLegColor3 = pants, pants
	bc.Parent = m
end

-- Имена: вымышленные ники + цифры, без повторов в гонке.
function Bots.Names(n: number): { string }
	local pool = table.clone(RaceConfig.BotNames)
	local out = {}
	for _ = 1, n do
		if #pool == 0 then
			pool = table.clone(RaceConfig.BotNames)
		end
		local name = table.remove(pool, rng:NextInteger(1, #pool)) :: string
		if rng:NextNumber() < 0.6 then
			name ..= tostring(rng:NextInteger(7, 99))
		end
		table.insert(out, name)
	end
	return out
end

-- Создать бота на решётке (ждёт до GO). grid — CFrame корня на решётке.
function Bots.Spawn(slot: number, name: string, skillName: string, bikeId: string, grid: CFrame, path: RacePath.Path, raceId: number): Bot?
	local skill = RaceConfig.Skills[skillName] or RaceConfig.Skills.Medium
	local m = getTemplate():Clone()
	m.Name = ("Bot_%d_%d"):format(raceId, slot)
	local root = m:FindFirstChild("HumanoidRootPart") :: BasePart?
	local hum = m:FindFirstChildOfClass("Humanoid")
	if not root or not hum then
		m:Destroy()
		return nil
	end
	m.PrimaryPart = root
	paint(m)
	hum.DisplayName = ("%s [%s]"):format(name, RaceConfig.BotTag)
	hum.DisplayDistanceType = Enum.HumanoidDisplayDistanceType.Viewer
	hum.NameDisplayDistance = 120
	hum.HealthDisplayType = Enum.HumanoidHealthDisplayType.AlwaysOff
	hum.PlatformStand = true
	hum.EvaluateStateMachine = false
	hum.BreakJointsOnDeath = false
	hum.RequiresNeck = false
	m:PivotTo(grid)
	local bike = BikeService.Attach(m, bikeId, nil)
	if not bike then
		warn("[Race] bot bike attach failed:", bikeId)
	end
	strip(m) -- велосипед тоже: без коллизий и запросов
	root.Anchored = false
	local att = Instance.new("Attachment")
	att.Name = "BotAlign"
	att.Parent = root
	local ap = Instance.new("AlignPosition")
	ap.Mode = Enum.PositionAlignmentMode.OneAttachment
	ap.Attachment0 = att
	ap.RigidityEnabled = true
	ap.Position = grid.Position
	ap.Parent = root
	local ao = Instance.new("AlignOrientation")
	ao.Mode = Enum.OrientationAlignmentMode.OneAttachment
	ao.Attachment0 = att
	ao.RigidityEnabled = true
	ao.CFrame = grid.Rotation
	ao.Parent = root
	for k, v in {
		Speed = 0, Steer = 0, Pedal = 0, Airborne = false, Trick = "", Spin = 0, Crashed = false,
		BikeId = bikeId, Slot = slot, BotName = name, Skill = skill.Name, RaceId = raceId,
	} :: { [string]: any } do
		m:SetAttribute(k, v)
	end
	m.Parent = folder
	pcall(root.SetNetworkOwner, root, nil)
	CollectionService:AddTag(m, "RaceBot")
	local s0, lat = path:Project(grid.Position, 0, 200)
	local signed = lat * (if (grid.Position - (path:At(s0))):Dot(Vector3.new(-path.D[1].Z, 0, path.D[1].X)) < 0 then -1 else 1)
	return {
		Slot = slot,
		Name = name,
		BikeId = bikeId,
		Skill = skill,
		Model = m,
		Root = root,
		AlignP = ap,
		AlignO = ao,
		Path = path,
		Grid = grid,
		GridLateral = signed,
		S = s0,
		Speed = 0,
		Y = grid.Position.Y - B.Hip,
		Vy = 0,
		Air = false,
		AirT = 0,
		AirEst = 0,
		Trick = "",
		TrickT = 0,
		Spin = 0,
		SpinOn = false,
		Crashed = false,
		CrashT = 0,
		LanePhase = rng:NextNumber(0, math.pi * 2),
		Lateral = signed,
		Up = Vector3.yAxis,
		Yaw = math.atan2(-path.D[1].X, -path.D[1].Z),
		Steer = 0,
		LastGateS = -1,
		LastAttr = 0,
		Finished = false,
		Started = false,
	}
end

local function setAttrs(b: Bot, now: number)
	if now - b.LastAttr < 1 / B.AttrRate then
		return
	end
	b.LastAttr = now
	local m = b.Model
	m:SetAttribute("Speed", math.floor(b.Speed * 10) / 10)
	m:SetAttribute("Steer", math.floor(b.Steer * 100) / 100)
	m:SetAttribute("Pedal", if not b.Air and not b.Crashed and b.Speed < b.Skill.Flat + 6 and b.Started then 1 else 0)
	m:SetAttribute("Airborne", b.Air and b.AirT >= B.AirMin)
	m:SetAttribute("Trick", b.Trick)
	m:SetAttribute("Spin", math.floor(b.Spin))
	m:SetAttribute("Crashed", b.Crashed)
end

-- Целевая скорость по уклону пути + rubber band (leadS — s лучшего человека; nil — без).
local function target(b: Bot, leadS: number?): number
	local k = b.Skill
	local slope = b.Path:Slope(b.S, 16)
	local f = math.clamp(slope / B.SlopeRef, 0, 1.3)
	local v = k.Flat + (k.Cruise - k.Flat) * f
	if leadS then
		local gap = leadS - b.S -- > 0: бот позади лучшего человека
		v *= 1 + B.RubberBand * math.clamp(gap / B.RubberGap, -1, 1)
	end
	return math.min(v, B.MaxSpeed)
end

local function respawn(b: Bot)
	local s = math.max(b.LastGateS, 0)
	b.S = if b.LastGateS >= 0 then s else b.Path:Project(b.Grid.Position, 0, 200)
	b.Speed, b.Vy, b.Air, b.AirT = 0, 0, false, 0
	b.Crashed, b.CrashT, b.Spin, b.SpinOn, b.Trick = false, 0, 0, false, ""
	b.Lateral = 0
	local pos = b.Path:At(b.S)
	b.Y = Ground.Deep(pos) or pos.Y
end

local function land(b: Bot)
	local spinBad = b.SpinOn and b.Spin < 300
	local big = b.AirT >= B.BigAir
	b.Air, b.Vy = false, 0
	if spinBad or (big and rng:NextNumber() < b.Skill.CrashChance) then
		b.Crashed, b.CrashT = true, 0
	end
	b.AirT, b.Spin, b.SpinOn, b.Trick, b.TrickT = 0, 0, false, "", 0
end

local function takeoff(b: Bot)
	b.Air, b.AirT = true, 0
	b.AirEst = math.max(0, 2 * b.Vy / B.Gravity) + 0.3
	if b.AirEst >= B.TrickAir and rng:NextNumber() < b.Skill.TrickChance then
		b.Trick = RaceConfig.BotTricks[rng:NextInteger(1, #RaceConfig.BotTricks)]
		b.TrickT = math.min(b.AirEst * 0.6, 1.4)
	end
	b.SpinOn = b.AirEst >= B.SpinAir and rng:NextNumber() < b.Skill.SpinChance
	b.Spin = 0
end

-- Один шаг бота. go = гонка идёт (после GO). leadS — s лучшего живого человека (rubber band).
function Bots.Step(b: Bot, dt: number, now: number, go: boolean, leadS: number?)
	if not b.Model.Parent then
		return
	end
	if not go then
		b.AlignP.Position = b.Grid.Position
		b.AlignO.CFrame = b.Grid.Rotation
		return
	end
	b.Started = true
	local path = b.Path
	if b.Crashed then
		b.CrashT += dt
		b.Speed = math.max(0, b.Speed - b.Speed / math.max(B.CrashSlide, 0.1) * dt)
		if b.CrashT >= RaceConfig.CrashTime then
			respawn(b)
		end
	elseif b.Finished then
		b.Speed = math.max(0, b.Speed - B.Decel * dt) -- выкатился за финиш и встал
	elseif not b.Air then
		local v = target(b, leadS)
		b.Speed += math.clamp(v - b.Speed, -B.Decel * dt, B.Accel * dt)
	end
	b.S += b.Speed * dt
	-- «гуляние» поперёк линии; решётка тает за первые 300 studs
	local fade = math.clamp(b.S / 300, 0, 1)
	b.LanePhase += B.LaneSpeed * dt
	b.Lateral = b.GridLateral * (1 - fade) + b.Skill.Lane * math.sin(b.LanePhase) * fade
	local center, dir = path:At(b.S)
	local right = Vector3.new(-dir.Z, 0, dir.X)
	local flat = Vector3.new(center.X, 0, center.Z) + right * b.Lateral
	local probe = Vector3.new(flat.X, math.max(b.Y, center.Y - 60), flat.Z)
	local gy, normal = Ground.At(probe, B.RayUp, B.RayDown)
	if not gy then
		gy, normal = Ground.Deep(Vector3.new(flat.X, center.Y, flat.Z))
	end
	local g = gy or center.Y
	if b.Crashed then
		b.Y = g
		b.Vy = 0
	elseif b.Air then
		b.AirT += dt
		local grav = B.Gravity * (if math.abs(b.Vy) < 8 then B.Hang else 1)
		b.Vy -= grav * dt
		b.Y += b.Vy * dt
		if b.TrickT > 0 then
			b.TrickT -= dt
			if b.TrickT <= 0 then
				b.Trick = ""
			end
		end
		if b.SpinOn and b.AirT > 0.1 then
			b.Spin = math.min(360, b.Spin + 360 / B.SpinTime * dt)
		end
		if b.Y <= g then
			b.Y = g
			land(b)
		end
	else
		local predicted = b.Y + b.Vy * dt - 0.5 * B.Gravity * dt * dt
		if g < predicted - B.TakeoffGap then
			b.Y = predicted
			takeoff(b)
		else
			local raw = (g - b.Y) / math.max(dt, 1e-3)
			b.Vy += (raw - b.Vy) * 0.5 -- сглаживание (рельеф вокселями 4 studs)
			b.Y = g
		end
	end
	-- ориентация: на земле — по нормали, в полёте — по скорости; спин вокруг вертикали; падение — на боку
	local upT = if b.Air or not normal then Vector3.yAxis else normal
	b.Up = b.Up:Lerp(upT, math.clamp(dt * 10, 0, 1))
	local fwd: Vector3
	if b.Air then
		local v3 = dir * math.max(b.Speed, 1) + Vector3.new(0, b.Vy * 0.5, 0)
		fwd = v3.Unit
	else
		local f = dir - b.Up * dir:Dot(b.Up)
		fwd = if f.Magnitude > 1e-3 then f.Unit else dir
	end
	local pos = Vector3.new(flat.X, b.Y, flat.Z)
	local cf = CFrame.lookAt(pos, pos + fwd, b.Up) + b.Up * B.Hip
	if b.Spin > 0 then
		cf *= CFrame.Angles(0, math.rad(b.Spin), 0)
	end
	if b.Crashed then
		cf = CFrame.new(pos + Vector3.new(0, 1.2, 0)) * cf.Rotation * CFrame.Angles(0, 0, math.rad(80))
	end
	b.AlignP.Position = cf.Position
	b.AlignO.CFrame = cf.Rotation
	-- Steer: скорость поворота пути (рыскание) → −1..1
	local yaw = math.atan2(-dir.X, -dir.Z)
	local dyaw = (yaw - b.Yaw + math.pi) % (2 * math.pi) - math.pi
	b.Yaw = yaw
	local steerNow = math.clamp(-math.deg(dyaw / math.max(dt, 1e-3)) / 70, -1, 1)
	b.Steer += (steerNow - b.Steer) * math.clamp(dt * 6, 0, 1)
	setAttrs(b, now)
end

function Bots.Destroy(b: Bot)
	CollectionService:RemoveTag(b.Model, "RaceBot")
	b.Model:Destroy()
end

return Bots
