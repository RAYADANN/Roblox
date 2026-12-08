--!strict
-- Пул визуальных моделей ножей на клиенте (полёт + воткнутые). Без Instance.new в бою.
-- След: шаблон ReplicatedStorage.Assets.Vfx.KnifeTrail (Trail, делает vfx), иначе заглушка.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local CombatConfig = require(ReplicatedStorage.shared.config.CombatConfig)
local KnifeModel = require(ReplicatedStorage.shared.combat.KnifeModel)
local KnifeFxBind = require(ReplicatedStorage.shared.vfx.KnifeFxBind)

export type Item = {
	knifeId: string,
	model: Model,
	info: KnifeModel.Info,
	trail: Trail?,
	parts: { BasePart },
	fx5: KnifeFxBind.Handle?, -- KnifeFxV5 по скину (ключ "Kunai@Grave"), lite; виден только в полёте
}

local KnifePool = {}

local PARK = CFrame.new(0, -10000, 0)
local free: { [string]: { Item } } = {}
local folder: Folder? = nil

function KnifePool.folder(): Folder
	if folder and folder.Parent then
		return folder
	end
	local existing = workspace:FindFirstChild(CombatConfig.ClientFxFolder)
	if existing and existing:IsA("Folder") then
		folder = existing
		return existing
	end
	local f = Instance.new("Folder")
	f.Name = CombatConfig.ClientFxFolder
	f.Parent = workspace
	folder = f
	return f
end

local function placeholderTrail(): Trail
	local trail = Instance.new("Trail")
	trail.Lifetime = 0.07
	trail.MinLength = 0.05
	trail.FaceCamera = true
	trail.LightEmission = 0.6
	trail.Color = ColorSequence.new(Color3.fromRGB(235, 240, 255))
	trail.Transparency = NumberSequence.new(0.35, 1)
	trail.WidthScale = NumberSequence.new(1, 0.2)
	return trail
end

local function makeTrail(model: Model): Trail?
	local a = KnifeModel.findAttachment(model, "TrailA")
	local b = KnifeModel.findAttachment(model, "TrailB")
	if not a or not b then
		return nil
	end
	local assets = ReplicatedStorage:FindFirstChild("Assets")
	local vfx = assets and assets:FindFirstChild("Vfx")
	local template = vfx and vfx:FindFirstChild("KnifeTrail")
	local trail = if template and template:IsA("Trail") then template:Clone() else placeholderTrail()
	trail.Attachment0 = a
	trail.Attachment1 = b
	trail.Enabled = false
	trail.Parent = a.Parent
	return trail
end

local function create(knifeId: string): Item
	local model = KnifeModel.clone(knifeId)
	local parts: { BasePart } = {}
	for _, d in model:GetDescendants() do
		if d:IsA("BasePart") then
			table.insert(parts, d)
		end
	end
	local item: Item = {
		knifeId = knifeId,
		model = model,
		info = KnifeModel.info(knifeId),
		trail = makeTrail(model),
		parts = parts,
		fx5 = KnifeFxBind.attach(model, knifeId, nil, true),
	}
	KnifeFxBind.setVisible(item.fx5, false) -- в пуле и в стене — без эффекта
	model:PivotTo(PARK)
	model.Parent = KnifePool.folder()
	return item
end

function KnifePool.acquire(knifeId: string): Item
	local bucket = free[knifeId]
	local item = if bucket and #bucket > 0 then table.remove(bucket) :: Item else create(knifeId)
	if item.model.Parent == nil then
		item.model.Parent = KnifePool.folder()
	end
	return item
end

-- Настройка Graphics → Tracers (ui-settings): false — след ножа в полёте не рисуется (эффект скина — по Skin effects).
KnifePool.tracers = true

function KnifePool.setTrail(item: Item, enabled: boolean)
	local trail = item.trail
	if trail then
		trail.Enabled = enabled and KnifePool.tracers
		if not enabled then
			trail:Clear()
		end
	end
	-- след включён ровно на время полёта (launch → stick/release): эффект скина живёт столько же
	KnifeFxBind.setVisible(item.fx5, enabled)
	if enabled then
		KnifeFxBind.burst(item.fx5) -- vfx-integrate2: реакция Mythic-эффекта на бросок (Vampire — разлёт стаи)
	end
end

function KnifePool.setFade(item: Item, alpha: number)
	for _, p in item.parts do
		p.LocalTransparencyModifier = alpha
	end
end

function KnifePool.release(item: Item)
	KnifePool.setTrail(item, false)
	KnifePool.setFade(item, 0)
	item.model:PivotTo(PARK)
	local bucket = free[item.knifeId]
	if not bucket then
		bucket = {}
		free[item.knifeId] = bucket
	end
	table.insert(bucket, item)
end

-- Прогрев пула на экране загрузки, чтобы первый бросок не клонировал модель.
function KnifePool.prewarm(knifeId: string, count: number)
	local items: { Item } = {}
	for _ = 1, count do
		table.insert(items, KnifePool.acquire(knifeId))
	end
	for _, item in items do
		KnifePool.release(item)
	end
end

return KnifePool
