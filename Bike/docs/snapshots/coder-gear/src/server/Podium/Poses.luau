--!strict
-- Podium/Poses (coder-systems v4, GDD «Правки Daniil 10.11 16:35» п.6; Bike v1 13.11 — сидя на велосипеде): позы статуй пьедестала.
-- Статуя — серверный R15 (PodiumService): HumanoidRootPart Anchored, остальные части свободны → Motor6D.C0 задаёт позу
-- (C0 реплицируется всем, Transform — нет). Поза = поворот в суставе (градусы X/Y/Z, применяются к исходному C0) +
-- место доски («пространство деки» = центр между креплений на верхе деки, нос = −X, верх деки = +Y), заданное от
-- точки пола под HRP (верх пьедестала). Оси персонажа: вперёд −Z, вправо +X, вверх +Y.
--   Плечо: +X = рука вперёд/вверх (180 = над головой), +Z = правая рука в сторону (левой −Z).
--   Шея/Waist: +X = голова/корпус назад (взгляд вверх), Y = поворот.
--   Бедро: +Z = правая нога в сторону (левой −Z); стопу выравнивает Ankle с обратным знаком.
-- Числа подобраны на глаз по кадрам Studio (docs/reports/shots/systems_v4_*.jpg). Новая поза — одна запись.
local Poses = {}

export type Pose = {
	Name: string,
	Joints: { [string]: Vector3 }, -- имя Motor6D → градусы (X, Y, Z)
	Bike: CFrame, -- (сноуборд) дека относительно пола под HRP; у Seated не используется
	Seated: boolean?, -- Bike v1: сидит на велосипеде (Poses.Seated)
	Yaw: number?, -- Bike v1: поворот статуи вокруг вертикали, градусы
}

-- ══ Bike v1 (coder-systems 13.11): статуи СИДЯТ на велосипеде (как BikeRider в заезде: таз на седле, ступни у педалей,
-- руки на руле). Велосипед стоит колёсами на пьедестале, седло под тазом: PodiumService опускает HRP на высоту седла
-- (Poses.Seated) и ставит раму велосипеда так, чтобы точка Seat модели оказалась под HRP. Yaw — поворот всей статуи
-- (3/4 к зрителю, велосипед анфас не читается). Числа суставов — на глаз (R15: бедро +X = нога вперёд, колено −X = голень
-- назад, Waist −X = корпус вперёд), правятся одной строкой.
local SEAT_LEGS = { -- общая посадка: бёдра вперёд почти горизонтально, голени вниз к педалям
	RightHip = Vector3.new(72, 0, 4), LeftHip = Vector3.new(58, 0, -4),
	RightKnee = Vector3.new(-88, 0, 0), LeftKnee = Vector3.new(-62, 0, 0),
	RightAnkle = Vector3.new(14, 0, 0), LeftAnkle = Vector3.new(6, 0, 0),
}
local function withLegs(j: { [string]: Vector3 }): { [string]: Vector3 }
	for k, v in SEAT_LEGS do
		if j[k] == nil then
			j[k] = v
		end
	end
	return j
end

-- #1 «Чемпион»: сидит, левая рука на руле, правый кулак высоко вверх, взгляд вверх.
Poses.Champion = {
	Name = "Champion",
	Seated = true,
	Yaw = 28,
	Joints = withLegs({
		Waist = Vector3.new(-10, 0, 0),
		Neck = Vector3.new(16, 0, 0),
		RightShoulder = Vector3.new(0, 0, 165),
		RightElbow = Vector3.new(0, 0, -18),
		LeftShoulder = Vector3.new(62, 0, -8),
		LeftElbow = Vector3.new(18, 0, 0),
	}),
	Bike = CFrame.new(),
} :: Pose

-- #2 «Райдер»: обе руки на руле, корпус к рулю, голова вперёд — стойка перед спуском.
Poses.Rider = {
	Name = "Rider",
	Seated = true,
	Yaw = -28,
	Joints = withLegs({
		Waist = Vector3.new(-24, 0, 0),
		Neck = Vector3.new(20, 0, 0),
		RightShoulder = Vector3.new(70, 0, 8),
		LeftShoulder = Vector3.new(70, 0, -8),
		RightElbow = Vector3.new(20, 0, 0),
		LeftElbow = Vector3.new(20, 0, 0),
	}),
	Bike = CFrame.new(),
} :: Pose

-- #3 «No-Hander»: сидит прямо, обе руки в стороны (трюк No-Hander), голова чуть вбок.
Poses.NoHander = {
	Name = "NoHander",
	Seated = true,
	Yaw = 35,
	Joints = withLegs({
		Waist = Vector3.new(2, 0, 0),
		Neck = Vector3.new(6, 12, 0),
		RightShoulder = Vector3.new(10, 0, 95),
		LeftShoulder = Vector3.new(10, 0, -95),
		RightElbow = Vector3.new(0, 0, -12),
		LeftElbow = Vector3.new(0, 0, 12),
	}),
	Bike = CFrame.new(),
} :: Pose

-- Сидячая поза: где HRP над полом и где рама велосипеда относительно HRP.
-- seat — точка Seat в пространстве рамы велосипеда (земля между колёсами, −Z вперёд). Pelvis — от седла до центра HRP.
Poses.Pelvis = 0.55
function Poses.Seated(seat: Vector3): (number, CFrame)
	local rootY = seat.Y + Poses.Pelvis -- высота HRP над полом
	return rootY, CFrame.new(0, -rootY, -seat.Z) -- рама: колёса на полу, седло под HRP
end

-- Применить позу к R15 (до анкеровки). Неизвестные суставы пропускаются — аватар без них не ломается.
-- Риг из CreateHumanoidModelFromDescription бывает на AnimationConstraint (новые аватары) — там поворачиваем
-- Attachment0 сустава (его CFrame реплицируется, Transform — нет); у Motor6D — C0.
function Poses.Apply(model: Model, pose: Pose)
	for _, d in model:GetDescendants() do
		local deg = (d:IsA("Motor6D") or d:IsA("AnimationConstraint")) and pose.Joints[d.Name]
		if deg then
			local rot = CFrame.Angles(math.rad(deg.X), math.rad(deg.Y), math.rad(deg.Z))
			if d:IsA("Motor6D") then
				d.C0 = d.C0 * rot
			elseif d:IsA("AnimationConstraint") and d.Attachment0 then
				d.Attachment0.CFrame = d.Attachment0.CFrame * rot
			end
		end
	end
end

return Poses
