--!strict
-- Podium/Poses (coder-systems v4, GDD «Правки Daniil 10.11 16:35» п.6): статичные позы статуй пьедестала.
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
	Board: CFrame, -- дека относительно пола под HRP
}

local function deck(pos: Vector3, noseDir: Vector3, deckUp: Vector3): CFrame
	local x = (-noseDir).Unit -- ось деки +X = к хвосту
	local up = (deckUp - x * deckUp:Dot(x)).Unit
	return CFrame.fromMatrix(pos, x, up)
end

-- #1 «Трофей»: доска над головой двумя руками, низом (графикой) к зрителю; грудь вперёд, взгляд вверх.
Poses.Trophy = {
	Name = "Trophy",
	Joints = {
		Waist = Vector3.new(6, 0, 0),
		Neck = Vector3.new(14, 0, 0),
		RightShoulder = Vector3.new(0, 0, 160),
		LeftShoulder = Vector3.new(0, 0, -160),
		RightElbow = Vector3.new(0, 0, -22),
		LeftElbow = Vector3.new(0, 0, 22),
		RightHip = Vector3.new(0, 0, 9),
		LeftHip = Vector3.new(0, 0, -9),
		RightAnkle = Vector3.new(0, 0, -9),
		LeftAnkle = Vector3.new(0, 0, 9),
	},
	Board = deck(Vector3.new(0, 6.15, 0.3), Vector3.new(-1, 0, 0), Vector3.new(0, 0, 1)),
} :: Pose

-- #2 «На плече»: доска на правом плече носом вперёд-вверх, правая рука держит, левый кулак вверх.
Poses.Shoulder = {
	Name = "Shoulder",
	Joints = {
		Waist = Vector3.new(0, -10, 0),
		Neck = Vector3.new(6, 14, 0),
		RightShoulder = Vector3.new(150, 0, 18),
		RightElbow = Vector3.new(55, 0, 0),
		LeftShoulder = Vector3.new(20, 0, -150),
		LeftElbow = Vector3.new(0, 0, 35),
		RightHip = Vector3.new(0, 0, 6),
		LeftHip = Vector3.new(-8, 0, -6),
		LeftKnee = Vector3.new(14, 0, 0),
		RightAnkle = Vector3.new(0, 0, -6),
		LeftAnkle = Vector3.new(-6, 0, 6),
	},
	Board = deck(Vector3.new(1.15, 5.0, 0.15), Vector3.new(0, 0.45, -0.9), Vector3.new(0, 1, 0)),
} :: Pose

-- #3 «Опора»: доска стоит вертикально слева (нос вверх), левая рука на ней; правая показывает на зрителя.
Poses.Lean = {
	Name = "Lean",
	Joints = {
		Waist = Vector3.new(0, 8, 4),
		Neck = Vector3.new(4, -8, 0),
		LeftShoulder = Vector3.new(15, 0, -42),
		LeftElbow = Vector3.new(30, 0, 0),
		RightShoulder = Vector3.new(95, 0, 12),
		RightElbow = Vector3.new(10, 0, 0),
		RightHip = Vector3.new(0, 0, 4),
		LeftHip = Vector3.new(0, 0, -10),
		LeftAnkle = Vector3.new(0, 0, 10),
		RightAnkle = Vector3.new(0, 0, -4),
	},
	Board = deck(Vector3.new(-2.15, 3.6, 0.1), Vector3.new(0, 1, 0), Vector3.new(0, 0, 1)),
} :: Pose

Poses.ByRank = { Poses.Trophy, Poses.Shoulder, Poses.Lean } :: { Pose }

function Poses.ForRank(rank: number): Pose
	return Poses.ByRank[rank] or Poses.Lean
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
