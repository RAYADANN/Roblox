--!strict
-- BaseVisuals (coder-systems): модели предметов на местах баз (только представление, логика — BaseService).
-- Мир (runtime, создаёт этот модуль): workspace.BaseItems.Base<N>.Slot<K> — Model предмета, атрибуты для ui/vfx:
--   Kind ("Pet"|"Lootbox"), Pet, Rarity, Mutation, Level, Income ($/с), World, Door, ReadyAt, Robux,
--   Base, Slot, OwnerUserId, Protected (bool). ProximityPrompt "StealPrompt" (ActionText "Steal") в PrimaryPart.
-- Модели: ReplicatedStorage.Assets.Pets.<PetId> / лутбокс — DoorConfig.LootboxSource(World, Door) (3d). Нет модели → куб-заглушка цвета редкости.
-- Место: workspace.Lobby.Bases.Base<N>.Slots.Slot<K> (Part, builder). Нет Part → предмет не рисуется (данные целы).
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local BaseConfig = require(Shared:WaitForChild("BaseConfig"))
local PetConfig = require(Shared:WaitForChild("PetConfig"))
local RarityConfig = require(Shared:WaitForChild("RarityConfig"))
local DoorConfig = require(Shared:WaitForChild("DoorConfig")) -- coder-core: LootboxSource (варианты лутбокса по миру/двери)

local BaseVisuals = {}

local root: Folder
local signatures: { [number]: { [number]: string } } = {} -- base → slot → подпись отрисованного (diff)
local warned: { [string]: boolean } = {}

local function warnOnce(key: string, msg: string)
	if not warned[key] then
		warned[key] = true
		warn(msg)
	end
end

local function folderFor(base: number): Folder
	local name = "Base" .. base
	local f = root:FindFirstChild(name)
	if f and f:IsA("Folder") then
		return f
	end
	local n = Instance.new("Folder")
	n.Name = name
	n.Parent = root
	return n
end

function BaseVisuals.BaseModel(base: number): Instance?
	local lobby = workspace:FindFirstChild("Lobby")
	local bases = lobby and lobby:FindFirstChild("Bases")
	return bases and bases:FindFirstChild("Base" .. base)
end

function BaseVisuals.SlotPart(base: number, slot: number): BasePart?
	local b = BaseVisuals.BaseModel(base)
	local slots = b and b:FindFirstChild("Slots")
	local p = slots and slots:FindFirstChild("Slot" .. slot)
	if p and p:IsA("BasePart") then
		return p
	end
	return nil
end

local function asset(kind: string, name: string): Instance?
	local assets = ReplicatedStorage:FindFirstChild("Assets")
	local f = assets and assets:FindFirstChild(kind)
	return f and f:FindFirstChild(name)
end

local function placeholder(color: Color3, neon: boolean): Model
	local m = Instance.new("Model")
	local p = Instance.new("Part")
	p.Name = "Body"
	p.Size = BaseConfig.PlaceholderSize
	p.Color = color
	p.Material = if neon then Enum.Material.Neon else Enum.Material.SmoothPlastic
	p.Parent = m
	m.PrimaryPart = p
	return m
end

-- Модель предмета (питомец/лутбокс) — всё заякорено, без коллизий. Используется и для «несёт над головой».
function BaseVisuals.MakeModel(item: any): Model
	local src: Instance?
	local rarity = "Common"
	if item.Kind == "Pet" then
		local cfg = PetConfig.ById[item.Pet]
		rarity = if cfg then cfg.Rarity else "Common"
		src = asset("Pets", item.Pet)
	else
		rarity = item.Door
		-- Assets.LootboxVariants.<World>.<Door> или Assets.Lootboxes.<World>. Части только заякориваются (без сварки) —
		-- Lid остаётся отдельной частью, vfx поднимает её при распаковке.
		src = DoorConfig.LootboxSource(item.World, item.Door)
	end
	local model: Model
	if src and src:IsA("Model") then
		model = src:Clone()
	else
		local info = RarityConfig.ById[rarity]
		model = placeholder(if info then info.Color else Color3.new(1, 1, 1), item.Kind == "Lootbox")
	end
	-- Риг (3d-B): HumanoidRootPart = PrimaryPart, части на Motor6D. Якорим ТОЛЬКО корень — иначе idle не играет.
	local hrp = model:FindFirstChild("HumanoidRootPart")
	local rig = hrp ~= nil and hrp:IsA("BasePart")
	if rig then
		model.PrimaryPart = hrp :: BasePart
	elseif not model.PrimaryPart then
		model.PrimaryPart = model:FindFirstChildWhichIsA("BasePart", true)
	end
	for _, d in model:GetDescendants() do
		if d:IsA("BasePart") then
			d.Anchored = not rig or d == model.PrimaryPart
			d.CanCollide = false
			d.CanTouch = false
			d.CanQuery = d == model.PrimaryPart -- для ProximityPrompt и наведения
			if rig and d ~= model.PrimaryPart then
				d.Massless = true
			end
		end
	end
	model:SetAttribute("Kind", item.Kind)
	model:SetAttribute("Pet", item.Pet)
	model:SetAttribute("Rarity", rarity)
	model:SetAttribute("Mutation", item.Mutation)
	model:SetAttribute("Level", item.Level)
	model:SetAttribute("Income", if item.Kind == "Pet" then PetConfig.Income(item.Pet, item.Level, item.Mutation) else 0)
	model:SetAttribute("World", item.World)
	model:SetAttribute("Door", item.Door)
	model:SetAttribute("ReadyAt", item.ReadyAt)
	model:SetAttribute("Robux", item.Robux)
	return model
end

-- Idle питомца в цикле: Assets.Anims.Pet<Id>Idle или общая PetIdle; нет анимации/Animator — ничего.
-- Сервер играет на Animator модели — анимация реплицируется всем клиентам.
function BaseVisuals.PlayIdle(model: Model, petId: string)
	local animator = model:FindFirstChildWhichIsA("Animator", true)
	local assets = ReplicatedStorage:FindFirstChild("Assets")
	local anims = assets and assets:FindFirstChild("Anims")
	local anim = anims and (anims:FindFirstChild("Pet" .. petId .. "Idle") or anims:FindFirstChild("PetIdle"))
	if not animator or not anim or not anim:IsA("Animation") then
		return
	end
	task.defer(function()
		if model.Parent then
			local ok, track = pcall((animator :: Animator).LoadAnimation, animator :: Animator, anim)
			if ok and track then
				track.Looped = true
				track:Play(0.2)
			end
		end
	end)
end

local function signature(item: any): string
	return table.concat({ item.Kind, item.Pet, item.Level, item.Mutation, item.World, item.Door, item.ReadyAt }, "|")
end

local function addPrompt(model: Model, base: number, slot: number)
	local pp = model.PrimaryPart
	if not pp then
		return
	end
	local prompt = Instance.new("ProximityPrompt")
	prompt.Name = "StealPrompt"
	prompt.ActionText = "Steal"
	prompt.ObjectText = ""
	prompt.HoldDuration = BaseConfig.Steal.PromptHold
	prompt.MaxActivationDistance = BaseConfig.Steal.PromptDistance
	prompt.RequiresLineOfSight = false
	prompt:SetAttribute("Base", base)
	prompt:SetAttribute("Slot", slot)
	prompt.Parent = pp
end

-- Перерисовать базу по данным владельца (items = Data.Items или nil — база свободна). onPrompt(player, base, slot).
function BaseVisuals.Render(base: number, items: { [string]: any }?, ownerId: number, protected: boolean, onPrompt: (Player, number, number) -> ())
	local folder = folderFor(base)
	local sig = signatures[base] or {}
	signatures[base] = sig
	for slot = 1, BaseConfig.MaxSlots do
		local item = items and items[tostring(slot)]
		local want = if item and not item.Carried then signature(item) else nil
		local name = "Slot" .. slot
		local existing = folder:FindFirstChild(name) :: Model?
		if want ~= sig[slot] or (want and not existing) then
			if existing then
				existing:Destroy()
				existing = nil
			end
			sig[slot] = want
			if want then
				local part = BaseVisuals.SlotPart(base, slot)
				if not part then
					warnOnce(base .. ":" .. slot, ("[Base] no Slot part Lobby.Bases.Base%d.Slots.Slot%d — item not shown"):format(base, slot))
					sig[slot] = nil
				else
					local m = BaseVisuals.MakeModel(item)
					m.Name = name
					local _, size = m:GetBoundingBox()
					m:PivotTo(part.CFrame * CFrame.new(0, part.Size.Y / 2 + size.Y / 2, 0))
					m:SetAttribute("Base", base)
					m:SetAttribute("Slot", slot)
					addPrompt(m, base, slot)
					local prompt = m.PrimaryPart and m.PrimaryPart:FindFirstChild("StealPrompt") :: ProximityPrompt?
					if prompt then
						prompt.Triggered:Connect(function(player)
							onPrompt(player, base, slot)
						end)
					end
					m.Parent = folder
					existing = m
					if item.Kind == "Pet" then
						BaseVisuals.PlayIdle(m, item.Pet)
					end
				end
			end
		end
		if existing then
			existing:SetAttribute("OwnerUserId", ownerId)
			existing:SetAttribute("Protected", protected)
			local prompt = existing.PrimaryPart and existing.PrimaryPart:FindFirstChild("StealPrompt") :: ProximityPrompt?
			if prompt then
				prompt.Enabled = not protected
			end
		end
	end
end

-- Модель над головой (несёт предмет): незаякорена, приварена к root, родитель — персонаж (физика у клиента).
function BaseVisuals.AttachAbove(item: any, root: BasePart, char: Model, height: number): Model?
	local m = BaseVisuals.MakeModel(item)
	m.Name = "HeldItem"
	local pp = m.PrimaryPart
	if not pp then
		m:Destroy()
		return nil
	end
	local _, size = m:GetBoundingBox()
	m:PivotTo(root.CFrame * CFrame.new(0, height + size.Y / 2, 0))
	for _, d in m:GetDescendants() do
		if d:IsA("BasePart") then
			d.Anchored = false
			d.Massless = true
			d.CanQuery = false
			if d ~= pp and not m:FindFirstChild("HumanoidRootPart") then -- риг: части держат Motor6D
				local w = Instance.new("WeldConstraint")
				w.Part0, w.Part1 = pp, d
				w.Parent = d
			end
		end
	end
	local w = Instance.new("WeldConstraint")
	w.Part0, w.Part1 = root, pp
	w.Parent = pp
	m.Parent = char
	return m
end

-- Выпавший предмет: лежит на земле под pos (луч вниз), промпт "PickupPrompt" → onPick(player).
function BaseVisuals.MakeDrop(item: any, id: number, ownerId: number, pos: Vector3, parent: Instance, onPick: (Player) -> ()): Model
	local m = BaseVisuals.MakeModel(item)
	m.Name = "Drop" .. id
	m:SetAttribute("DropId", id)
	m:SetAttribute("OwnerUserId", ownerId)
	local params = RaycastParams.new()
	params.FilterDescendantsInstances = { parent, root }
	for _, p in Players:GetPlayers() do
		if p.Character then
			params:AddToFilter(p.Character)
		end
	end
	local hit = workspace:Raycast(pos + Vector3.new(0, 4, 0), Vector3.new(0, -60, 0), params)
	local _, size = m:GetBoundingBox()
	m:PivotTo(CFrame.new((if hit then hit.Position else pos) + Vector3.new(0, size.Y / 2, 0)))
	local pp = m.PrimaryPart
	if pp then
		local prompt = Instance.new("ProximityPrompt")
		prompt.Name = "PickupPrompt"
		prompt.ActionText = "Pick up"
		prompt.HoldDuration = 0
		prompt.MaxActivationDistance = BaseConfig.Steal.PromptDistance
		prompt.RequiresLineOfSight = false
		prompt.Triggered:Connect(onPick)
		prompt.Parent = pp
	end
	m.Parent = parent
	if item.Kind == "Pet" then
		BaseVisuals.PlayIdle(m, item.Pet)
	end
	return m
end

function BaseVisuals.Start()
	local f = workspace:FindFirstChild("BaseItems")
	if not f then
		f = Instance.new("Folder")
		f.Name = "BaseItems"
		f.Parent = workspace
	end
	root = f :: Folder
end

return BaseVisuals
