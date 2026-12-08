--!strict
-- Модель ножа: ReplicatedStorage.Assets.Knives.<Id> (точки-Attachment Grip, Tip, TrailA, TrailB),
-- а пока её нет — временная заглушка из кода. Заменить = положить модель в Assets, код не трогать.
-- Ориентация: KnifeModel.placeTip ставит острие (Tip) в точку и направляет Grip→Tip по вектору.
-- Модельные скины (skins_system_v1): ReplicatedStorage.Assets.KnifeSkins.<KnifeId>.<Skin> — своя геометрия и текстура,
-- те же Attachment Grip/Tip/TrailA/TrailB. clone(knifeId, skin) берёт модель скина, если она есть, иначе базовую.
-- Ключ «нож+скин» одной строкой: KnifeModel.key("Kunai", "Grave") = "Kunai@Grave" (пул ножей, полёт) —
-- info/clone принимают и ключ. Детали с атрибутом Anim анимирует на клиенте KnifeSkinAnim.

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local KnifeModel = {}

KnifeModel.SkinAttribute = "KnifeSkin" -- атрибут Player/персонажа/модели ножа: имя скина или ""
KnifeModel.SkinsFolder = "KnifeSkins" -- ReplicatedStorage.Assets.KnifeSkins.<KnifeId>.<Skin>
local SEP = "@"

export type Info = {
	template: Model,
	animated: boolean, -- в модели есть детали с атрибутом Anim
	tipOffset: CFrame, -- pivot модели относительно «кадра острия» (Tip, -Z = Grip→Tip)
	length: number,
}

local cache: { [string]: Info } = {}
local placeholder: Model? = nil

local function makePart(name: string, size: Vector3, color: Color3, material: Enum.Material): Part
	local p = Instance.new("Part")
	p.Name = name
	p.Size = size
	p.Color = color
	p.Material = material
	p.Anchored = true
	p.CanCollide = false
	p.CanQuery = false
	p.CanTouch = false
	p.CastShadow = false
	p.Massless = true
	return p
end

local function makeAttachment(name: string, parent: BasePart, position: Vector3)
	local a = Instance.new("Attachment")
	a.Name = name
	a.Position = position
	a.Parent = parent
end

-- Временная заглушка: рукоять + лезвие. Нож смотрит по -Z (LookVector) острием вперёд.
local function buildPlaceholder(): Model
	local model = Instance.new("Model")
	model.Name = "PlaceholderKnife"

	local handle = makePart("Handle", Vector3.new(0.16, 0.2, 0.5), Color3.fromRGB(35, 35, 40), Enum.Material.SmoothPlastic)
	local blade = makePart("Blade", Vector3.new(0.05, 0.22, 0.85), Color3.fromRGB(200, 205, 215), Enum.Material.Metal)
	handle.CFrame = CFrame.new(0, 0, 0.25)
	blade.CFrame = CFrame.new(0, 0, -0.425)
	handle.Parent = model
	blade.Parent = model
	model.PrimaryPart = handle

	makeAttachment("Grip", handle, Vector3.zero)
	makeAttachment("Tip", blade, Vector3.new(0, 0, -0.425))
	makeAttachment("TrailA", blade, Vector3.new(0, 0.1, 0.1))
	makeAttachment("TrailB", blade, Vector3.new(0, -0.1, 0.1))
	return model
end

-- lookAt без вырождения, когда forward почти вертикален (нож в пол/потолок).
local function lookAlong(position: Vector3, forward: Vector3): CFrame
	local up = if math.abs(forward.Y) > 0.999 then Vector3.xAxis else Vector3.yAxis
	return CFrame.lookAt(position, position + forward, up)
end
KnifeModel.lookAlong = lookAlong

local function findAttachment(model: Model, name: string): Attachment?
	local found = model:FindFirstChild(name, true)
	if found and found:IsA("Attachment") then
		return found
	end
	return nil
end

-- Ключ модели: "Kunai" или "Kunai@Grave". Пустой/nil скин — базовая модель.
function KnifeModel.key(knifeId: string, skinId: string?): string
	if skinId and skinId ~= "" then
		return knifeId .. SEP .. skinId
	end
	return knifeId
end

-- Обратно: "Kunai@Grave" -> ("Kunai", "Grave"); "Kunai" -> ("Kunai", nil).
function KnifeModel.split(key: string): (string, string?)
	local at = string.find(key, SEP, 1, true)
	if at then
		local skin = string.sub(key, at + 1)
		return string.sub(key, 1, at - 1), if skin ~= "" then skin else nil
	end
	return key, nil
end

-- Скин бойца/модели: атрибут KnifeSkin (строка; "" = базовый нож).
function KnifeModel.skinOf(inst: Instance?): string?
	local v = inst and inst:GetAttribute(KnifeModel.SkinAttribute)
	return if type(v) == "string" and v ~= "" then v else nil
end

-- Модель скина Assets.KnifeSkins.<knifeId>.<skinId> или nil.
function KnifeModel.skinTemplate(knifeId: string, skinId: string?): Model?
	if not skinId or skinId == "" then
		return nil
	end
	local assets = ReplicatedStorage:FindFirstChild("Assets")
	local skins = assets and assets:FindFirstChild(KnifeModel.SkinsFolder)
	local folder = skins and skins:FindFirstChild(knifeId)
	local template = folder and folder:FindFirstChild(skinId)
	if template and template:IsA("Model") then
		return template
	end
	return nil
end

-- Список имён модельных скинов ножа (для каталога/проверок).
function KnifeModel.listSkins(knifeId: string): { string }
	local out = {}
	local assets = ReplicatedStorage:FindFirstChild("Assets")
	local skins = assets and assets:FindFirstChild(KnifeModel.SkinsFolder)
	local folder = skins and skins:FindFirstChild(knifeId)
	if folder then
		for _, m in folder:GetChildren() do
			if m:IsA("Model") then
				table.insert(out, m.Name)
			end
		end
	end
	table.sort(out)
	return out
end

local function resolveTemplate(knifeId: string, skinId: string?): Model
	local skinned = KnifeModel.skinTemplate(knifeId, skinId)
	if skinned then
		return skinned
	end
	local assets = ReplicatedStorage:FindFirstChild("Assets")
	local knives = assets and assets:FindFirstChild("Knives")
	local template = knives and knives:FindFirstChild(knifeId)
	if template and template:IsA("Model") then
		return template
	end
	if not placeholder then
		placeholder = buildPlaceholder()
	end
	return placeholder :: Model
end

-- perf v4 28.11: упрощённые модели для сеток (Loadout, кейсы/лента рулетки, Shop, Pass) — ~2,5 тыс. треугольников
-- вместо 5–9 тыс. Assets.KnifeSkinsLOD.<KnifeId>.<Skin> и Assets.KnivesLOD.<KnifeId> — клоны полных моделей
-- (те же части, атрибуты, Anim, Grip/Tip/TrailA/TrailB), у MeshPart упрощённый меш (Blender decimate,
-- assets/models/lod_v4). Нет LOD-копии — берётся полная модель. В руке, в полёте и в большом превью — только полная.
KnifeModel.LodSkinsFolder = "KnifeSkinsLOD"
KnifeModel.LodKnivesFolder = "KnivesLOD"

local function lodTemplate(knifeId: string, skinId: string?): Model?
	local assets = ReplicatedStorage:FindFirstChild("Assets")
	if not assets then
		return nil
	end
	local found: Instance? = nil
	if skinId and skinId ~= "" then
		local skins = assets:FindFirstChild(KnifeModel.LodSkinsFolder)
		local folder = skins and skins:FindFirstChild(knifeId)
		found = folder and folder:FindFirstChild(skinId)
		-- LOD есть только у скина, который сам есть в KnifeSkins (иначе clone отдаёт базовый нож)
		if not KnifeModel.skinTemplate(knifeId, skinId) then
			found = nil
			local base = assets:FindFirstChild(KnifeModel.LodKnivesFolder)
			found = base and base:FindFirstChild(knifeId)
		end
	else
		local base = assets:FindFirstChild(KnifeModel.LodKnivesFolder)
		found = base and base:FindFirstChild(knifeId)
	end
	return if found and found:IsA("Model") then found else nil
end

local function buildInfo(template: Model): Info
	local pivot = template:GetPivot()
	local tip = findAttachment(template, "Tip")
	local grip = findAttachment(template, "Grip")
	local tipPos: Vector3
	local forward: Vector3
	if tip and grip and (tip.WorldPosition - grip.WorldPosition).Magnitude > 1e-3 then
		tipPos = tip.WorldPosition
		forward = (tip.WorldPosition - grip.WorldPosition).Unit
	else
		local _, size = template:GetBoundingBox()
		forward = pivot.LookVector
		tipPos = pivot.Position + forward * (size.Z * 0.5)
	end
	local tipFrame = lookAlong(tipPos, forward)
	local _, bbox = template:GetBoundingBox()
	local animated = false
	for _, d in template:GetDescendants() do
		if d:IsA("BasePart") and type(d:GetAttribute("Anim")) == "string" then
			animated = true
			break
		end
	end
	return {
		template = template,
		animated = animated,
		tipOffset = tipFrame:ToObjectSpace(pivot),
		length = math.max(bbox.X, bbox.Y, bbox.Z),
	}
end

-- knifeId — id ножа или ключ "Kunai@Grave"; skinId (необязательно) перекрывает скин из ключа.
function KnifeModel.info(knifeId: string, skinId: string?): Info
	local id, keySkin = KnifeModel.split(knifeId)
	local skin = if skinId ~= nil then skinId else keySkin
	local key = KnifeModel.key(id, skin)
	local template = resolveTemplate(id, skin)
	local cached = cache[key]
	if cached and cached.template == template then
		return cached
	end
	local info = buildInfo(template)
	cache[key] = info
	return info
end

local skinAnim: any = false
local function animModule(): any
	if skinAnim == false then
		skinAnim = nil
		if RunService:IsClient() then
			local mod = script.Parent:FindFirstChild("KnifeSkinAnim")
			if mod and mod:IsA("ModuleScript") then
				local ok, result = pcall(require, mod)
				if ok then
					skinAnim = result
				else
					warn("[KnifeModel] KnifeSkinAnim: " .. tostring(result))
				end
			end
		end
	end
	return skinAnim
end

-- Новая копия модели: все части якорные, без коллизий и запросов (визуал не мешает лучам).
-- Множитель цвета для частей с текстурой (TextureID). Свет и блики нарисованы в текстуре ножа, а Lighting.Brightness = 3
-- + Bloom добавляют сверху ещё солнце/небо: светлые места текстуры выгорают в белый и нож читается «голым хромом»
-- (arms_v4). Color у MeshPart с TextureID умножается на текстуру — чуть приглушаем, оттенки остаются.
KnifeModel.TextureTint = Color3.new(0.8, 0.8, 0.8)

local function lodInfo(knifeId: string, skinId: string?): Info?
	local id, keySkin = KnifeModel.split(knifeId)
	local skin = if skinId ~= nil then skinId else keySkin
	local template = lodTemplate(id, skin)
	if not template then
		return nil
	end
	local key = KnifeModel.key(id, skin) .. "#lod"
	local cached = cache[key]
	if cached and cached.template == template then
		return cached
	end
	local info = buildInfo(template)
	cache[key] = info
	return info
end

-- Есть ли упрощённая модель для ключа ("Kunai" / "Kunai@Grave").
function KnifeModel.hasLod(knifeId: string, skinId: string?): boolean
	return lodInfo(knifeId, skinId) ~= nil
end

-- lod = true — упрощённая модель для плиток сеток (если её нет — полная).
function KnifeModel.clone(knifeId: string, skinId: string?, lod: boolean?): Model
	local info = if lod then lodInfo(knifeId, skinId) or KnifeModel.info(knifeId, skinId) else KnifeModel.info(knifeId, skinId)
	local model = info.template:Clone()
	local id, keySkin = KnifeModel.split(knifeId)
	local skin = if skinId ~= nil then skinId else keySkin
	local skinT = if skin then KnifeModel.skinTemplate(id, skin) else nil
	if skin and skinT and (info.template == skinT or info.template:GetAttribute("LodOf") ~= nil) then
		model:SetAttribute(KnifeModel.SkinAttribute, skin) -- метка «это модель скина» (отладка/VFX)
	end
	for _, d in model:GetDescendants() do
		if d:IsA("MeshPart") and d.TextureID ~= "" and d.Color == Color3.new(1, 1, 1) then
			d.Color = KnifeModel.TextureTint
		end
		if d:IsA("BasePart") then
			d.Anchored = true
			d.CanCollide = false
			d.CanQuery = false
			d.CanTouch = false
			d.CastShadow = false
		end
	end
	if info.animated then
		local anim = animModule()
		if anim then
			anim.register(model) -- клиент: вращение/парение деталей (только видимые ножи)
		end
	end
	return model
end

-- CFrame pivot, при котором острие стоит в tipPos и смотрит вдоль forward.
function KnifeModel.pivotForTip(info: Info, tipPos: Vector3, forward: Vector3, roll: number): CFrame
	local tipFrame = lookAlong(tipPos, forward) * CFrame.Angles(0, 0, roll)
	return tipFrame * info.tipOffset
end

function KnifeModel.findAttachment(model: Model, name: string): Attachment?
	return findAttachment(model, name)
end

return KnifeModel
