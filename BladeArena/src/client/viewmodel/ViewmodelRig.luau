--!strict
-- Риг рук от первого лица, v4 (docs/reports/arms_v4.md): «как в Revolver Arena» — короткие блочные Roblox-руки
-- цвета аватара низко в нижних углах кадра; видны кисть и чуть запястья, предплечье и плечо за краем экрана.
-- Кунай в кулаке — главный объект кадра. Правая рука ближе/ниже, левая скромнее (Pose.Left).
-- Почему блоки, а не меши аватара: R15/Rthro-меши разной длины, плечо-шар попадало в кадр (v2).
--
-- Устройство (контракт для animator, docs/contracts.md → «Руки вьюмодели»):
--   Model "Viewmodel", PrimaryPart "VMRoot" (невидимый якорь у камеры, Anchored).
--   БЕЗ Humanoid (movement_fix_v1: Humanoid + часть с R15-именем UpperTorso → движок включал ей коллизии,
--   и якорь у глаз толкал персонажа). Для настоящих анимаций — AnimationController > Animator.
--   Motor6D: RightShoulder (VMRoot→RightUpperArm), RightElbow (→RightLowerArm), RightWrist (→RightHand), то же Left*.
--   В C0 запечена базовая поза (CameraConfig.Viewmodel.Pose) — клипы отсчитываются от неё.
--   Attachment "KnifeR"/"KnifeL" в RightHand/LeftHand — туда встаёт Grip ножа (-Z = лезвие).
--   Цвет: BodyColors персонажа напрямую (рукав и кулак = цвет руки); если надета Shirt — рукав получает
--   вырезку шаблона рубашки (Texture на гранях предплечья).
-- Модель строится в единицах рук и уменьшается до CameraConfig.Viewmodel.Scale.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local CameraConfig = require(ReplicatedStorage.shared.config.CameraConfig)

export type ProcTarget = { pos: string?, rot: string }

export type Rig = {
	model: Model,
	root: BasePart,
	animator: Animator,
	joints: { [string]: Motor6D }, -- R15-имена: RightShoulder, RightElbow, RightWrist, Left*
	baseC0: { [string]: CFrame },
	jointRot: { [string]: CFrame }, -- поворот кадра сустава в осях корня (для процедурных смещений)
	procMap: { [string]: ProcTarget }, -- процедурные ключи (ShoulderR/WristR...) → суставы R15
	knifeR: Attachment,
	knifeL: Attachment,
	source: "Avatar" | "Default",
	pose: any, -- итоговая поза (база + пресет Pose.Knife.Presets[...]); её же читают ViewmodelKnives (Scale, Fan)
}

local ViewmodelRig = {}

local Players = game:GetService("Players")

local VM = CameraConfig.Viewmodel
local BASE_POSE = VM.Pose

-- Пресеты позы ножей (vm-pose, docs/reports/vm_pose_variants.md): Pose.Knife.Presets.<A..F> — частичная поза
-- (Wrist/LowerDir/UpperDir/HandDir/RollDeg/HandRollDeg/Knife/Left/Fan), накладывается поверх базовой.
-- Какой включён: атрибут VMPose на LocalPlayer (тест, "" — база) → иначе Pose.Knife.Preset (выбор Daniil) → база.
local function presetName(): string?
	local lp = Players.LocalPlayer
	local attr = lp and lp:GetAttribute("VMPose")
	if type(attr) == "string" then
		return if attr ~= "" then attr else nil
	end
	local p = (BASE_POSE.Knife :: any).Preset
	return if type(p) == "string" and p ~= "" then p else nil
end

-- Слияние: таблицы-«узлы» (Knife, Left) сливаются по полям, остальное заменяется целиком.
local function merge(base: any, over: any): any
	local out = table.clone(base)
	for k, v in over do
		if type(v) == "table" and type(out[k]) == "table" and (k == "Knife" or k == "Left") then
			out[k] = merge(out[k], v)
		else
			out[k] = v
		end
	end
	return out
end

-- Итоговая поза: база + пресет (имя или таблица — для подбора из командной строки).
function ViewmodelRig.resolvePose(preset: (string | { [string]: any })?): any
	local name = preset
	if name == nil then
		name = presetName()
	end
	local over: any = nil
	if type(name) == "table" then
		over = name
	elseif type(name) == "string" then
		over = ((BASE_POSE.Knife :: any).Presets or {})[name]
		if not over then
			warn("[Viewmodel] нет пресета позы " .. name .. " — базовая поза")
		end
	end
	local pose = merge(BASE_POSE, {})
	pose.Knife = table.clone(BASE_POSE.Knife)
	pose.Knife.Presets = nil
	if over then
		pose = merge(pose, over)
	end
	pose.PresetName = if type(name) == "string" and over then name else nil
	return pose
end
local ARM = VM.Arm
local SIDES = { { prefix = "Right", suffix = "R", sign = 1 }, { prefix = "Left", suffix = "L", sign = -1 } }
local DEFAULT_SKIN = BrickColor.new("Light orange").Color

-- Процедурные клипы (ProceduralAnims) писались под «плечо у локтя + кисть»: смещение плеча двигает
-- всю руку (pos → плечо R15), поворот — от локтя; кисть — кисть.
local PROC_MAP: { [string]: ProcTarget } = {
	ShoulderR = { pos = "RightShoulder", rot = "RightElbow" },
	ShoulderL = { pos = "LeftShoulder", rot = "LeftElbow" },
	WristR = { rot = "RightWrist" },
	WristL = { rot = "LeftWrist" },
}

-- Цвет руки аватара: BodyColors персонажа (источник правды, есть и у R6, и у R15) → цвет части → дефолт.
-- v3 читал part.Color, а он мог быть ещё не применён (внешность догружается) → серый/чёрный по умолчанию.
local function avatarColor(character: Model?, r15: string, r6: string, bodyColorsProp: string): (Color3, boolean)
	if character then
		local bc = character:FindFirstChildOfClass("BodyColors")
		if bc then
			return (bc :: any)[bodyColorsProp], true
		end
		local part = character:FindFirstChild(r15) or character:FindFirstChild(r6)
		if part and part:IsA("BasePart") then
			return part.Color, true
		end
	end
	return DEFAULT_SKIN, false
end

-- Области рук на шаблоне рубашки Roblox (585×559): передняя/боковые/задняя грани руки, x0, ширина.
-- Y-диапазон граней 355..483 (128 px); предплечью соответствует нижняя часть (манжета у кисти).
local TEMPLATE_W, TEMPLATE_H = 585, 559
local SLEEVE_FACES = {
	Right = { [Enum.NormalId.Front] = 217, [Enum.NormalId.Left] = 19, [Enum.NormalId.Back] = 85, [Enum.NormalId.Right] = 151 },
	Left = { [Enum.NormalId.Front] = 308, [Enum.NormalId.Left] = 374, [Enum.NormalId.Back] = 440, [Enum.NormalId.Right] = 506 },
}
local SLEEVE_Y0, SLEEVE_Y1 = 355, 483

-- Вырезка рукава из шаблона рубашки: Texture с масштабом/сдвигом так, что грань показывает только свой
-- прямоугольник шаблона. Вызывается ПОСЛЕ ScaleTo (размеры граней уже в studs).
local function applySleeve(part: BasePart, template: string, prefix: string)
	local faces = SLEEVE_FACES[prefix]
	local fromFrac: number = ARM.SleeveFrom or 0.5 -- какая доля высоты руки на шаблоне видна на предплечье
	local y0 = SLEEVE_Y0 + (SLEEVE_Y1 - SLEEVE_Y0) * fromFrac
	local rh = SLEEVE_Y1 - y0
	for face, x0 in faces do
		local w = if face == Enum.NormalId.Front or face == Enum.NormalId.Back then part.Size.X else part.Size.Z
		local h = part.Size.Y
		local t = Instance.new("Texture")
		t.Name = "Sleeve"
		t.Texture = template
		t.Face = face
		t.StudsPerTileU = w * TEMPLATE_W / 64
		t.StudsPerTileV = h * TEMPLATE_H / rh
		t.OffsetStudsU = -x0 / TEMPLATE_W * t.StudsPerTileU
		t.OffsetStudsV = -y0 / TEMPLATE_H * t.StudsPerTileV
		t.Parent = part
	end
end

local function shirtTemplate(character: Model?): string?
	local shirt = character and character:FindFirstChildOfClass("Shirt")
	if shirt and shirt.ShirtTemplate ~= "" then
		return shirt.ShirtTemplate
	end
	return nil
end

local function block(name: string, size: Vector3, color: Color3): Part
	local p = Instance.new("Part")
	p.Name = name
	p.Size = size
	p.Color = color
	p.Material = Enum.Material.SmoothPlastic
	p.TopSurface = Enum.SurfaceType.Smooth
	p.BottomSurface = Enum.SurfaceType.Smooth
	return p
end

local function rigAttachment(part: BasePart, name: string, y: number)
	local a = Instance.new("Attachment")
	a.Name = name
	a.Position = Vector3.new(0, y, 0)
	a.Parent = part
end

-- Три блока руки (локальная -Y = вдоль руки к кулаку, как у R15). Точки суставов — Attachment'ы *RigAttachment.
local function limbs(character: Model?, prefix: string, pose: any?): ({ BasePart }, boolean)
	local sleeve, okS = avatarColor(character, prefix .. "LowerArm", prefix .. " Arm", prefix .. "ArmColor3")
	local skin, okH = sleeve, okS -- у BodyColors одна краска на всю руку (кисть того же цвета, как в RA)
	local t = ARM.Thickness
	local lenL = ARM.LowerLength
	local lenU = ARM.UpperLength
	local hs: Vector3 = (pose and pose.HandSize) or ARM.HandSize -- поза G: плоская ладонь

	-- Плечевой блок: от локтя (низ) назад на UpperLength; ось «плеча» — ShoulderFromElbow от локтя.
	local upper = block(prefix .. "UpperArm", Vector3.new(t, lenU, t), sleeve)
	rigAttachment(upper, prefix .. "ElbowRigAttachment", -lenU / 2)
	rigAttachment(upper, prefix .. "ShoulderRigAttachment", -lenU / 2 + ARM.ShoulderFromElbow)
	-- Предплечье заходит на t/2 за локоть: при сгибе нет щели между блоками.
	local lower = block(prefix .. "LowerArm", Vector3.new(t * 0.98, lenL + t / 2, t * 0.98), sleeve)
	rigAttachment(lower, prefix .. "ElbowRigAttachment", (lenL + t / 2) / 2 - t / 2)
	rigAttachment(lower, prefix .. "WristRigAttachment", -(lenL + t / 2) / 2)
	local hand = block(prefix .. "Hand", hs, skin)
	if pose and pose.HideHands then
		hand.Transparency = 1 -- поза G3: просто руки, без отдельного блока-кисти (сустав и Attachment остаются)
	end
	rigAttachment(hand, prefix .. "WristRigAttachment", hs.Y / 2)
	return { upper, lower, hand }, okS and okH
end

-- Поворот сегмента: локальная -Y части (вдоль руки у R15) смотрит по dir, +X — к hint (как у висящей руки).
local function aim(dir: Vector3, rollDeg: number): CFrame
	local y = -dir.Unit
	local hint = Vector3.xAxis
	local x = hint - y * hint:Dot(y)
	if x.Magnitude < 1e-3 then
		x = Vector3.zAxis
	end
	x = x.Unit
	local z = x:Cross(y)
	return CFrame.fromAxisAngle(dir.Unit, math.rad(rollDeg)) * CFrame.fromMatrix(Vector3.zero, x, y, z)
end

local function motor(name: string, p0: BasePart, p1: BasePart, c0: CFrame, c1: CFrame): Motor6D
	local m = Instance.new("Motor6D")
	m.Name = name
	m.Part0 = p0
	m.Part1 = p1
	m.C0 = c0
	m.C1 = c1
	m.Parent = p1 -- как у R15: сустав живёт в дочерней части
	return m
end

local function mirror(v: Vector3, sign: number): Vector3
	return Vector3.new(v.X * sign, v.Y, v.Z)
end

local function attachmentPos(part: BasePart, name: string): Vector3
	local a = part:FindFirstChild(name) :: Attachment
	return a.Position
end

-- Раскрытые пальцы (поза G «Blade Storm», жест «магии» без хвата): тонкие блоки от края ладони (-Y кисти),
-- веером по X; большой палец сбоку. Только визуал, на Weld к кисти. cfg: { Size, Spread (град), Curl (град),
-- Thumb = { Pos, RotDeg } } — в единицах рук, для правой руки (левая зеркалится по X).
local function addFingers(hand: BasePart, cfg: any, sign: number)
	local hs = hand.Size
	local fs: Vector3 = cfg.Size
	local n = 4
	for i = 1, n do
		local u = (i - 1) / (n - 1) - 0.5 -- -0.5..0.5 поперёк ладони
		local f = block("Finger" .. i, if i == 1 or i == n then fs * Vector3.new(1, 0.85, 1) else fs, hand.Color)
		local x = u * (hs.X - fs.X) * sign
		local spread = math.rad(u * cfg.Spread * sign) -- крайние пальцы наружу
		local curl = math.rad(cfg.Curl)
		local w = Instance.new("Weld")
		w.Part0 = hand
		w.Part1 = f
		-- корень пальца на краю ладони; палец вдоль -Y, чуть веером и подогнут к ладони (curl вокруг X)
		w.C0 = CFrame.new(x, -hs.Y / 2, 0) * CFrame.Angles(curl, 0, spread)
		w.C1 = CFrame.new(0, f.Size.Y / 2, 0)
		w.Parent = f
		f.Parent = hand.Parent
	end
	local th = cfg.Thumb
	if th then
		local t = block("Thumb", fs * Vector3.new(1.1, 0.8, 1.1), hand.Color)
		local tp: Vector3 = th.Pos
		local rd: Vector3 = th.RotDeg
		local w = Instance.new("Weld")
		w.Part0 = hand
		w.Part1 = t
		w.C0 = CFrame.new(tp.X * hs.X * sign, tp.Y * hs.Y, tp.Z * hs.Z)
			* CFrame.Angles(math.rad(rd.X), math.rad(rd.Y * sign), math.rad(rd.Z * sign))
		w.C1 = CFrame.new(0, t.Size.Y / 2, 0)
		w.Parent = t
		t.Parent = hand.Parent
	end
end

type Built = { joints: { [string]: Motor6D }, jointRot: { [string]: CFrame }, knife: Attachment }

-- Одна рука: поза задаётся точкой кисти и направлениями сегментов (единицы рук от корня).
local function buildArm(model: Model, root: BasePart, parts: { BasePart }, side: { prefix: string, suffix: string, sign: number }, POSE: any): Built
	local upper, lower, hand = parts[1], parts[2], parts[3]
	local p = side.prefix
	local sShoulder = attachmentPos(upper, p .. "ShoulderRigAttachment")
	local sElbowU = attachmentPos(upper, p .. "ElbowRigAttachment")
	local sElbowL = attachmentPos(lower, p .. "ElbowRigAttachment")
	local sWristL = attachmentPos(lower, p .. "WristRigAttachment")
	local sWristH = attachmentPos(hand, p .. "WristRigAttachment")
	local lenU = (sShoulder - sElbowU).Magnitude
	local lenL = (sElbowL - sWristL).Magnitude

	-- Левая рука: свои значения из Pose.Left (в координатах правой, зеркалятся), остальное — как у правой.
	local P: any = POSE
	if side.sign < 0 and POSE.Left then
		P = setmetatable(table.clone(POSE.Left :: any), { __index = POSE })
	end
	local roll = P.RollDeg * side.sign
	local dirU = mirror(P.UpperDir, side.sign).Unit
	local dirL = mirror(P.LowerDir, side.sign).Unit
	local dirH = mirror(P.HandDir, side.sign).Unit
	local ru, rl, rh = aim(dirU, roll), aim(dirL, roll), aim(dirH, roll + P.HandRollDeg * side.sign)
	local wrist = mirror(P.Wrist, side.sign)
	local elbow = wrist - dirL * lenL
	local shoulder = elbow - dirU * lenU

	for _, part in parts do
		part.Parent = model
	end
	local shoulderM = motor(p .. "Shoulder", root, upper, CFrame.new(shoulder) * ru, CFrame.new(sShoulder))
	local elbowM = motor(p .. "Elbow", upper, lower, CFrame.new(sElbowU) * ru:Inverse() * rl, CFrame.new(sElbowL))
	local wristM = motor(p .. "Wrist", lower, hand, CFrame.new(sWristL) * rl:Inverse() * rh, CFrame.new(sWristH))

	-- Нож в кулаке: рукоять поперёк пальцев, лезвие вперёд-вверх (кунай перед броском).
	local knife = Instance.new("Attachment")
	knife.Name = "Knife" .. side.suffix
	local k = P.Knife
	knife.CFrame = CFrame.new(mirror(k.Offset, side.sign))
		* CFrame.Angles(math.rad(k.RotDeg.X), math.rad(k.RotDeg.Y * side.sign), math.rad(k.RotDeg.Z * side.sign))
	knife.Parent = hand

	if POSE.Fingers then
		addFingers(hand, POSE.Fingers, side.sign)
	end

	return {
		joints = { [p .. "Shoulder"] = shoulderM, [p .. "Elbow"] = elbowM, [p .. "Wrist"] = wristM },
		jointRot = { [p .. "Shoulder"] = ru, [p .. "Elbow"] = rl, [p .. "Wrist"] = rh },
		knife = knife,
	}
end

-- Только визуал: без коллизий, запросов, касаний и теней на мир.
local function prepareParts(model: Model, root: BasePart)
	for _, d in model:GetDescendants() do
		if d:IsA("BasePart") then
			d.Anchored = d == root
			d.CanCollide = false -- movement_fix_v1: ничто у глаз не сталкивается с персонажем
			d.CanQuery = false
			d.CanTouch = false
			d.CastShadow = false
			d.Massless = true
		end
	end
end

function ViewmodelRig.build(character: Model?, preset: (string | { [string]: any })?): Rig
	local pose = ViewmodelRig.resolvePose(preset)
	local model = Instance.new("Model")
	model.Name = "Viewmodel"
	local root = Instance.new("Part")
	root.Name = "VMRoot" -- НЕ R15-имя: часть с именем UpperTorso движок считал телом персонажа (movement_fix_v1)
	root.Size = Vector3.new(0.2, 0.2, 0.2)
	root.Transparency = 1
	root.Parent = model
	model.PrimaryPart = root

	-- Без Humanoid: только AnimationController > Animator (для настоящих анимаций, если их положат в Assets).
	local controller = Instance.new("AnimationController")
	local animator = Instance.new("Animator")
	animator.Parent = controller

	local joints: { [string]: Motor6D } = {}
	local jointRot: { [string]: CFrame } = {}
	local knives: { [string]: Attachment } = {}
	local fromAvatar = true
	for _, side in SIDES do
		local parts, real = limbs(character, side.prefix, pose)
		fromAvatar = fromAvatar and real
		local built = buildArm(model, root, parts, side, pose)
		for name, m in built.joints do
			joints[name] = m
		end
		for name, r in built.jointRot do
			jointRot[name] = r
		end
		knives[side.suffix] = built.knife
	end
	controller.Parent = model
	prepareParts(model, root)
	model:SetAttribute("Source", if fromAvatar then "Avatar" else "Default")
	model:SetAttribute("Pose", pose.PresetName or "")

	model:ScaleTo(VM.Scale)
	local shirt = shirtTemplate(character)
	if shirt and ARM.ShirtSleeves ~= false then
		for _, side in SIDES do
			local lower = model:FindFirstChild(side.prefix .. "LowerArm")
			if lower and lower:IsA("BasePart") then
				applySleeve(lower, shirt, side.prefix)
			end
		end
	end
	local baseC0: { [string]: CFrame } = {}
	for name, m in joints do
		baseC0[name] = m.C0
	end
	return {
		model = model,
		root = root,
		animator = animator,
		joints = joints,
		baseC0 = baseC0,
		jointRot = jointRot,
		procMap = PROC_MAP,
		knifeR = knives.R,
		knifeL = knives.L,
		source = if fromAvatar then "Avatar" else "Default",
		pose = pose,
	}
end

-- Части аватара, от которых зависит вид рук (смена цвета — пересборка).
ViewmodelRig.SourceNames = {
	"RightUpperArm",
	"RightLowerArm",
	"RightHand",
	"LeftUpperArm",
	"LeftLowerArm",
	"LeftHand",
	"Right Arm",
	"Left Arm",
}

function ViewmodelRig.destroy(rig: Rig)
	rig.model:Destroy()
end

return ViewmodelRig
