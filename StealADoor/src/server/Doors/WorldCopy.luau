--!strict
-- WorldCopy (coder-core): копия мира для двери (GDD §2, §4.9). Шаблон ServerStorage.Worlds.<World> клонируется и
-- ставится pivot-ом на workspace.WorldSlots.Slot<N> (N = номер базы). Нет шаблона / не хватает точек — мир-заглушка.
-- Копия: workspace.WorldCopies.Copy<N> (атрибуты Base, World, Rarity), ModelStreamingMode = PersistentPerPlayer —
-- мир приходит игроку целиком и не выгружается (StreamOutBehavior = Opportunistic выгружал копию за 4000 studs):
-- владельцу — с покупки, остальным — у двери и пока внутри (Run/Transit.Persist). Живой портал требует копию заранее.
local ServerStorage = game:GetService("ServerStorage")

local Types = require(script.Parent:WaitForChild("Types"))
local StubWorld = require(script.Parent:WaitForChild("StubWorld"))
local WorldConfig = require(game:GetService("ReplicatedStorage"):WaitForChild("Shared"):WaitForChild("WorldConfig"))

type WorldParts = Types.WorldParts

local WorldCopy = {}

local REQUIRED = { "Entry", "Exit", "SafeZone", "Pedestal", "GuardianSpawn" }
local warned: { [string]: boolean } = {}

local function warnOnce(key: string, ...: any)
	if not warned[key] then
		warned[key] = true
		warn("[Doors]", ...)
	end
end

local function folder(name: string): Folder
	local f = workspace:FindFirstChild(name)
	if f and f:IsA("Folder") then
		return f
	end
	local nf = Instance.new("Folder")
	nf.Name = name
	nf.Parent = workspace
	return nf
end

-- Точки мира (поиск по всей глубине — builder может раскладывать по папкам).
local function findParts(model: Instance): WorldParts?
	local found: { [string]: BasePart } = {}
	for _, name in REQUIRED do
		local p = model:FindFirstChild(name, true)
		-- 3d может заменить Part моделью с тем же именем (Forest: Pedestal = Model, PrimaryPart Top) — берём её
		-- PrimaryPart (верхняя плита: на неё ставится лутбокс, от неё GrabRange). Нет PrimaryPart — Top / первая часть.
		if p and p:IsA("Model") then
			local m = p
			p = m.PrimaryPart or m:FindFirstChild("Top", true) or m:FindFirstChildWhichIsA("BasePart", true)
			if not m.PrimaryPart then
				warnOnce("pp" .. m:GetFullName(), ("%s is a Model without PrimaryPart — using %s"):format(m:GetFullName(), if p then p.Name else "nothing"))
			end
		end
		if not (p and p:IsA("BasePart")) then
			return nil
		end
		found[name] = p
	end
	return {
		Entry = found.Entry,
		Exit = found.Exit,
		SafeZone = found.SafeZone,
		Pedestal = found.Pedestal,
		GuardianSpawn = found.GuardianSpawn,
	}
end

local function slotCFrame(base: number): CFrame
	local slots = workspace:FindFirstChild("WorldSlots")
	local slot = slots and slots:FindFirstChild("Slot" .. base)
	if slot and slot:IsA("PVInstance") then
		return slot:GetPivot()
	end
	warnOnce("slot", "workspace.WorldSlots.Slot<N> not found — using fallback world positions")
	return WorldConfig.FallbackSlot(base)
end

local function template(worldId: string): Model?
	local worlds = ServerStorage:FindFirstChild("Worlds")
	local t = worlds and worlds:FindFirstChild(worldId)
	if t and t:IsA("Model") then
		if findParts(t) then
			return t
		end
		warnOnce("parts" .. worldId, ("ServerStorage.Worlds.%s lacks Entry/Exit/SafeZone/Pedestal/GuardianSpawn — using stub"):format(worldId))
		return nil
	end
	warnOnce("tpl" .. worldId, ("ServerStorage.Worlds.%s not found — using stub world"):format(worldId))
	return nil
end

-- → копия (уже в workspace) и её точки. Не yield-ит.
function WorldCopy.Create(base: number, worldId: string, rarity: string): (Model, WorldParts)
	local t = template(worldId)
	local copy = if t then t:Clone() else StubWorld.Build(worldId)
	copy.Name = "Copy" .. base
	copy:SetAttribute("Base", base)
	copy:SetAttribute("World", worldId)
	copy:SetAttribute("Rarity", rarity)
	copy.ModelStreamingMode = Enum.ModelStreamingMode.PersistentPerPlayer
	copy:PivotTo(slotCFrame(base))
	local old = folder("WorldCopies"):FindFirstChild(copy.Name)
	if old then
		old:Destroy() -- страховка от «висящей» копии
	end
	copy.Parent = folder("WorldCopies")
	return copy, findParts(copy) :: WorldParts
end

return WorldCopy
