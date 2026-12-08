--!strict
-- BoneConfig (coder-systems): кости для краха (GDD §5) и суставы рэгдолла R15.
-- Кость ломается, когда часть тела Part бьётся о мир с относительной скоростью ≥ RunConfig.BoneImpactSpeed.
-- Каждая кость — один раз за заезд; у части тела несколько костей — ломаются по Order (сначала меньший).
-- Деньги за кость = Base × Mult × множитель скорости (EconomyConfig.BoneSpeedMultiplier). Голова/позвоночник: Mult > 1.
-- Name — английское имя для всплывашки «CRACK! Left Femur +$12».

export type Bone = { Id: string, Name: string, Part: string, Base: number, Mult: number, Order: number }

local BoneConfig = {}

BoneConfig.List = {
	{ Id = "Skull", Name = "Skull", Part = "Head", Base = 20, Mult = 2.0, Order = 1 },
	{ Id = "Jaw", Name = "Jaw", Part = "Head", Base = 12, Mult = 1.5, Order = 2 },
	{ Id = "Neck", Name = "Neck", Part = "Head", Base = 18, Mult = 2.0, Order = 3 }, -- шейный отдел позвоночника
	{ Id = "Ribs", Name = "Ribs", Part = "UpperTorso", Base = 14, Mult = 1.0, Order = 1 },
	{ Id = "Collarbone", Name = "Collarbone", Part = "UpperTorso", Base = 10, Mult = 1.0, Order = 2 },
	{ Id = "Spine", Name = "Spine", Part = "UpperTorso", Base = 22, Mult = 2.0, Order = 3 },
	{ Id = "Pelvis", Name = "Pelvis", Part = "LowerTorso", Base = 16, Mult = 1.0, Order = 1 },
	{ Id = "Tailbone", Name = "Tailbone", Part = "LowerTorso", Base = 12, Mult = 1.5, Order = 2 },
	{ Id = "LeftHumerus", Name = "Left Humerus", Part = "LeftUpperArm", Base = 10, Mult = 1.0, Order = 1 },
	{ Id = "RightHumerus", Name = "Right Humerus", Part = "RightUpperArm", Base = 10, Mult = 1.0, Order = 1 },
	{ Id = "LeftRadius", Name = "Left Radius", Part = "LeftLowerArm", Base = 8, Mult = 1.0, Order = 1 },
	{ Id = "RightRadius", Name = "Right Radius", Part = "RightLowerArm", Base = 8, Mult = 1.0, Order = 1 },
	{ Id = "LeftWrist", Name = "Left Wrist", Part = "LeftHand", Base = 6, Mult = 1.0, Order = 1 },
	{ Id = "RightWrist", Name = "Right Wrist", Part = "RightHand", Base = 6, Mult = 1.0, Order = 1 },
	{ Id = "LeftFemur", Name = "Left Femur", Part = "LeftUpperLeg", Base = 14, Mult = 1.0, Order = 1 },
	{ Id = "RightFemur", Name = "Right Femur", Part = "RightUpperLeg", Base = 14, Mult = 1.0, Order = 1 },
	{ Id = "LeftTibia", Name = "Left Tibia", Part = "LeftLowerLeg", Base = 10, Mult = 1.0, Order = 1 },
	{ Id = "RightTibia", Name = "Right Tibia", Part = "RightLowerLeg", Base = 10, Mult = 1.0, Order = 1 },
	{ Id = "LeftAnkle", Name = "Left Ankle", Part = "LeftFoot", Base = 6, Mult = 1.0, Order = 1 },
	{ Id = "RightAnkle", Name = "Right Ankle", Part = "RightFoot", Base = 6, Mult = 1.0, Order = 1 },
} :: { Bone }

BoneConfig.ById = {} :: { [string]: Bone }
BoneConfig.ByPart = {} :: { [string]: { Bone } } -- отсортировано по Order
for _, b in BoneConfig.List do
	BoneConfig.ById[b.Id] = b
	local list = BoneConfig.ByPart[b.Part] or {}
	table.insert(list, b)
	BoneConfig.ByPart[b.Part] = list
end
for _, list in BoneConfig.ByPart do
	table.sort(list, function(a, b)
		return a.Order < b.Order
	end)
end
BoneConfig.Count = #BoneConfig.List

-- Суставы рэгдолла R15 (имя Motor6D → ограничения). Углы в градусах.
-- Ball: ось X сустава направлена вдоль кости (Axis "Down" — конечность висит вниз, "Up" — голова/торс вверх),
--   Cone = макс. отклонение от оси, Twist = поворот вокруг кости ±.
-- Hinge (колено, локоть): ось — правый вектор персонажа; Lower/Upper — диапазон сгиба
--   (колено гнётся назад = отрицательный угол, локоть вперёд = положительный).
-- Friction — трение сустава (гасит «желе» и вечное болтание), × JointFrictionScale = момент трения.
export type Joint = {
	Kind: "Ball" | "Hinge",
	Axis: ("Up" | "Down")?,
	Cone: number?,
	Twist: number?,
	Lower: number?,
	Upper: number?,
	Friction: number,
}

BoneConfig.Joints = {
	Neck = { Kind = "Ball", Axis = "Up", Cone = 35, Twist = 45, Friction = 2 },
	Waist = { Kind = "Ball", Axis = "Up", Cone = 30, Twist = 35, Friction = 3 },
	LeftShoulder = { Kind = "Ball", Axis = "Down", Cone = 100, Twist = 70, Friction = 1 },
	RightShoulder = { Kind = "Ball", Axis = "Down", Cone = 100, Twist = 70, Friction = 1 },
	LeftElbow = { Kind = "Hinge", Lower = 0, Upper = 140, Friction = 0.6 },
	RightElbow = { Kind = "Hinge", Lower = 0, Upper = 140, Friction = 0.6 },
	LeftWrist = { Kind = "Ball", Axis = "Down", Cone = 55, Twist = 25, Friction = 0.3 },
	RightWrist = { Kind = "Ball", Axis = "Down", Cone = 55, Twist = 25, Friction = 0.3 },
	LeftHip = { Kind = "Ball", Axis = "Down", Cone = 75, Twist = 30, Friction = 2 },
	RightHip = { Kind = "Ball", Axis = "Down", Cone = 75, Twist = 30, Friction = 2 },
	LeftKnee = { Kind = "Hinge", Lower = -140, Upper = 0, Friction = 1 },
	RightKnee = { Kind = "Hinge", Lower = -140, Upper = 0, Friction = 1 },
	LeftAnkle = { Kind = "Ball", Axis = "Down", Cone = 35, Twist = 12, Friction = 0.5 },
	RightAnkle = { Kind = "Ball", Axis = "Down", Cone = 35, Twist = 12, Friction = 0.5 },
} :: { [string]: Joint }

-- Масса конечности R15 ≈ 1–2, момент от гравитации ≈ m·g·l ≈ 200: трение 25–100 заметно гасит болтание,
-- но не держит конечность (тело не «деревянное»).
-- coder-crash v2: 25 → 16. При 25 талия (4 × 25 = 100) и бёдра (50) почти не гнулись в кувырке — тело летело
-- «склеенным» поленом. 16: руки/ноги болтаются, но не «желе» (лимиты суставов прежние).
-- ВАЖНО: момент трения пишется в риг при Ragdoll.Build (CharacterService, спавн персонажа) — новое значение
-- действует на персонажах, заспавненных после синка.
BoneConfig.JointFrictionScale = 16
-- Коллайдеры конечностей: доля размера части тела (меньше — нет дрожи в суставах)
BoneConfig.ColliderScale = 0.85

return table.freeze(BoneConfig)
