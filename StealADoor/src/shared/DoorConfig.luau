--!strict
-- DoorConfig (coder-core): двери (GDD §3) и конвейер (GDD §2). Общий для сервера и клиента.
-- Цены / рекомендуемая скорость (стат, GDD §15) — [Решение lead] (contracts.md); шансы конвейера и имена — [Решение coder, тюнит Daniil].
-- Модель двери: ReplicatedStorage.Assets.Doors.<Rarity> (3d; pivot модели = низ по центру, лицо = LookVector),
-- если нет — временная заглушка (MakeModel). Цвет редкости — из RarityConfig (один источник).
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local RarityConfig = require(script.Parent:WaitForChild("RarityConfig"))
local SpeedConfig = require(script.Parent:WaitForChild("SpeedConfig"))
local WorldConfig = require(script.Parent:WaitForChild("WorldConfig"))

export type DoorInfo = {
	Id: string, -- редкость = имя модели Assets.Doors.<Id>
	Order: number,
	Name: string, -- отображаемое имя (англ.)
	Price: number,
	RecSpeed: number, -- рекомендуемая скорость в единицах СТАТА Speed (GDD §15); хранитель — WalkSpeedFromStat(RecSpeed)
	Weight: number, -- вес появления на конвейере
	Worlds: { string }, -- пул миров (GDD §3), мир выбирается случайно при покупке
	Color: Color3,
}

local DoorConfig = {}

local function color(id: string): Color3
	local r = RarityConfig.ById[id]
	return if r then r.Color else Color3.new(1, 1, 1)
end

DoorConfig.List = {
	{ Id = "Common", Order = 1, Name = "Wooden Door", Price = 100, RecSpeed = 0, Weight = 60, Worlds = { "Forest", "Ice" }, Color = color("Common") },
	{ Id = "Rare", Order = 2, Name = "Iron Door", Price = 1_500, RecSpeed = 5_000, Weight = 25, Worlds = { "Forest", "Ice", "Desert" }, Color = color("Rare") },
	{ Id = "Epic", Order = 3, Name = "Crystal Door", Price = 30_000, RecSpeed = 100_000, Weight = 10, Worlds = { "Desert", "Volcano", "Ocean" }, Color = color("Epic") },
	{ Id = "Legendary", Order = 4, Name = "Golden Door", Price = 300_000, RecSpeed = 2_500_000, Weight = 4, Worlds = { "Volcano", "Ocean", "SkyIslands" }, Color = color("Legendary") },
	{ Id = "Mythic", Order = 5, Name = "Cosmic Door", Price = 3_000_000, RecSpeed = 100_000_000, Weight = 1, Worlds = { "SkyIslands", "Space" }, Color = color("Mythic") },
} :: { DoorInfo }

DoorConfig.ById = {} :: { [string]: DoorInfo }
for _, d in DoorConfig.List do
	DoorConfig.ById[d.Id] = d
end

-- Конвейер. Двери едут по workspace.Lobby.Conveyor (Parts ConveyorNode, атрибут Index) с постоянной скоростью.
DoorConfig.Conveyor = {
	Speed = 6, -- studs/с вдоль пути
	SpawnInterval = 3, -- с между новыми дверями
	MaxDoors = 28, -- одновременно на ленте (≤ 32 — лимит ConveyorSync в net.zap)
	FallbackTravelTime = 60, -- с, пока пути нет (builder ещё не построил) — двери живут логически
	BuyRange = 16, -- studs: сервер проверяет дистанцию игрока до двери при покупке
	BuyCooldown = 0.4, -- с между запросами BuyDoor
	FacingYaw = 90, -- град.: базовый разворот v1 (лицом вбок от ленты, к базам) — не трогать, крутить ConveyorYawDeg
	-- [Daniil 17.11 §20] Тюнинг одной цифрой:
	ConveyorReverse = true, -- true: едут от последнего ConveyorNode к первому (справа налево); false — как в v1
	ConveyorYawDeg = 90, -- град. поверх FacingYaw (вокруг вертикали): 90 → фасад смотрит к ConveyorNode 1 (= по ходу при Reverse); -90 — назад; 0 — как v1 (на базы)
	RuntimeFolder = "CoreRuntime", -- ReplicatedStorage.<это>: атрибуты ConveyorCount, ConveyorP<i> (путь для клиента)
}

-- Дверь у базы (DoorSpot) и заглушки.
DoorConfig.Door = {
	EnterRange = 14, -- studs: дистанция до двери для входа (сервер)
	PromptDistance = 10, -- ProximityPrompt «Enter»/«Spectate»
	CloseDelay = 0.8, -- с между Closing=true и удалением модели (время на анимацию/VFX закрытия)
	StubSize = Vector3.new(6, 10, 1.2), -- заглушка, пока нет Assets.Doors.<Rarity>
	SignHeight = 3, -- studs над верхом двери (bounding box модели) — табличка; якорь — часть SignAnchor
	PromptHeight = 6, -- studs над низом двери — Attachment PromptPoint (промпты Buy/Enter): на уровне глаз, не под табличкой
	LeafOpenDeg = 100, -- град.: створки Leaf_L/Leaf_R распахиваются наружу (к LookVector) у двери на базе
	LeafOpenTime = 0.7, -- с, Back Out (лёгкий перехлёст — «сочно»)
	LeafOpenDelay = 0.15, -- с после появления двери (успевает отработать Fx.DoorOpen)
	LeafCloseTime = 0.35, -- с, при Closing=true (< CloseDelay)
	SignMaxDistance = 80,
}

-- Стат Speed → WalkSpeed: единственная формула — SpeedConfig.WalkSpeedFromStat (владелец coder-systems).
function DoorConfig.WalkSpeedFromStat(stat: number): number
	return SpeedConfig.WalkSpeedFromStat(stat)
end

-- Короткая запись больших чисел для табличек: 950, 5K, 2.5M, 100M, 1.2B.
function DoorConfig.Short(n: number): string
	local steps = { 1e12, 1e9, 1e6, 1e3 }
	local names = { "T", "B", "M", "K" }
	for i, step in steps do
		if n >= step then
			local v = n / step
			local s = if v >= 100 then ("%d"):format(math.floor(v)) else ("%.1f"):format(math.floor(v * 10) / 10)
			return (s:gsub("%.0$", "")) .. names[i]
		end
	end
	return tostring(math.floor(n))
end

-- Доля пути 0..1 от ConveyorNode 1 по времени жизни двери t (0..1) с учётом ConveyorReverse. Сервер и клиент.
function DoorConfig.ConveyorAlpha(t: number): number
	local a = math.clamp(t, 0, 1)
	return if DoorConfig.Conveyor.ConveyorReverse then 1 - a else a
end

-- Взвешенный выбор редкости новой двери на конвейере.
function DoorConfig.Roll(rng: Random): DoorInfo
	local total = 0
	for _, d in DoorConfig.List do
		total += d.Weight
	end
	local r = rng:NextNumber() * total
	for _, d in DoorConfig.List do
		r -= d.Weight
		if r <= 0 then
			return d
		end
	end
	return DoorConfig.List[1]
end

-- Мир из пула редкости (равновероятно), только включённые WorldConfig.EnabledWorlds (вертикальный срез).
-- В пуле нет включённых — первый включённый мир по порядку WorldConfig.List.
function DoorConfig.PickWorld(id: string, rng: Random): string
	local d = DoorConfig.ById[id] or DoorConfig.List[1]
	local pool = {}
	for _, w in d.Worlds do
		if WorldConfig.IsEnabled(w) then
			table.insert(pool, w)
		end
	end
	if #pool == 0 then
		for _, w in WorldConfig.List do
			if WorldConfig.IsEnabled(w.Id) then
				return w.Id
			end
		end
		return d.Worlds[1]
	end
	return pool[rng:NextInteger(1, #pool)]
end

local function stub(info: DoorInfo): Model
	local s = DoorConfig.Door.StubSize
	local m = Instance.new("Model")
	local frame = Instance.new("Part")
	frame.Name = "Frame"
	frame.Size = s
	frame.CFrame = CFrame.new(0, s.Y / 2, 0)
	frame.Color = info.Color:Lerp(Color3.new(0, 0, 0), 0.35)
	frame.Material = Enum.Material.SmoothPlastic
	frame.Anchored = true
	frame.Parent = m
	local panel = Instance.new("Part")
	panel.Name = "Portal"
	panel.Size = Vector3.new(s.X - 1.2, s.Y - 1.2, s.Z + 0.1)
	panel.CFrame = frame.CFrame
	panel.Color = info.Color
	panel.Material = Enum.Material.Neon
	panel.Anchored = true
	panel.CanCollide = false
	panel.Parent = m
	m.PrimaryPart = frame
	m.WorldPivot = CFrame.identity -- низ по центру
	return m
end

-- Высота модели над её pivot (pivot = низ по центру): верх bounding box в пространстве pivot.
local function heightOf(m: Model): number
	local cf, size = m:GetBoundingBox()
	return m:GetPivot():PointToObjectSpace(cf.Position).Y + size.Y / 2
end

-- Невидимая часть-якорь таблички на верху двери (ui DoorSign/Signs ставят Billboard над adornee.Size.Y/2 —
-- у мелкого якоря это ≈ 0, значит табличка встаёт над настоящим верхом модели 14.5–16 studs).
local function addMarkers(m: Model)
	local pivot = m:GetPivot()
	local anchor = Instance.new("Part")
	anchor.Name = "SignAnchor"
	anchor.Size = Vector3.new(0.2, 0.2, 0.2)
	anchor.Transparency = 1
	anchor.CanCollide = false
	anchor.CanQuery = false
	anchor.CanTouch = false
	anchor.CastShadow = false
	anchor.Anchored = true
	anchor.CFrame = pivot * CFrame.new(0, heightOf(m), 0)
	anchor.Parent = m
	local holder = m.PrimaryPart :: BasePart
	local att = Instance.new("Attachment")
	att.Name = "PromptPoint"
	att.WorldCFrame = pivot * CFrame.new(0, DoorConfig.Door.PromptHeight, 0)
	att.Parent = holder
end

-- Где вешать табличку / промпт (fallback — PrimaryPart, для моделей без маркеров).
function DoorConfig.SignAnchor(m: Model): BasePart?
	local a = m:FindFirstChild("SignAnchor")
	return if a and a:IsA("BasePart") then a else m.PrimaryPart
end
function DoorConfig.PromptHolder(m: Model): Instance?
	local holder = m.PrimaryPart
	local a = holder and holder:FindFirstChild("PromptPoint")
	return a or holder
end

-- Источник модели лутбокса (НЕ клон): Assets.LootboxVariants.<World>.<DoorRarity> → Assets.Lootboxes.<World> → nil
-- (вызывающий делает заглушку). Общий для Run/Loot (пьедестал и в руках) и BaseVisuals (coder-systems).
function DoorConfig.LootboxSource(world: string, doorRarity: string?): Model?
	local assets = ReplicatedStorage:FindFirstChild("Assets")
	if not assets then
		return nil
	end
	local variants = assets:FindFirstChild("LootboxVariants")
	local w = variants and variants:FindFirstChild(world)
	local v = w and doorRarity and w:FindFirstChild(doorRarity)
	if v and v:IsA("Model") then
		return v
	end
	local legacy = assets:FindFirstChild("Lootboxes")
	local l = legacy and legacy:FindFirstChild(world)
	return if l and l:IsA("Model") then l else nil
end

-- Модель двери: Assets.Doors.<Id> или заглушка. Все части anchored. PrimaryPart гарантирован.
-- Маркеры: SignAnchor (верх модели) и PrimaryPart.PromptPoint (Attachment на PromptHeight).
function DoorConfig.MakeModel(id: string): Model
	local info = DoorConfig.ById[id] or DoorConfig.List[1]
	local assets = ReplicatedStorage:FindFirstChild("Assets")
	local folder = assets and assets:FindFirstChild("Doors")
	local src = folder and folder:FindFirstChild(info.Id)
	local m: Model
	if src and src:IsA("Model") then
		m = src:Clone()
		if not m.PrimaryPart then
			m.PrimaryPart = m:FindFirstChildWhichIsA("BasePart", true)
		end
	else
		m = stub(info)
	end
	for _, d in m:GetDescendants() do
		if d:IsA("BasePart") then
			d.Anchored = true
		end
	end
	addMarkers(m)
	m.Name = "Door_" .. info.Id
	m:SetAttribute("Rarity", info.Id)
	return m
end

return DoorConfig
