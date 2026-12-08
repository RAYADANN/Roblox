--!strict
-- Типы паркура (общие для клиента и ботов на сервере).

export type MoveState = "Run" | "Slide" | "WallRun" | "Vault" | "Climb" | "Air"

-- Намерения на кадр. Игрок — MovementInput, бот — свой ИИ. Мир, а не экран:
-- move — горизонтальное направление (длина 0..1), look — куда смотрит (для поворота корпуса и прыжка со стены).
-- jump / slide — «зажато сейчас»; нажатия (фронты) ядро вычисляет само.
export type MoveInput = {
	move: Vector3,
	look: Vector3,
	jump: boolean,
	slide: boolean,
}

export type Body = {
	character: Model,
	humanoid: Humanoid,
	root: BasePart,
	rootHalf: number, -- половина высоты корня
	hip: number, -- HipHeight
	-- Направление, которым ядро ведёт Humanoid в этом кадре (единичное/ноль). Для своего персонажа на клиенте его
	-- передаёт движку ControlModule (MovementInput.setDriveSource) — иначе он двигал бы сырым WASD.
	driveDir: Vector3,
}

export type WallHit = {
	instance: BasePart,
	position: Vector3,
	normal: Vector3, -- горизонтальная, единичная
	side: number, -- -1 стена слева, 1 справа (относительно направления движения)
}

export type LedgeKind = "Vault" | "Climb"

export type Ledge = {
	kind: LedgeKind,
	instance: BasePart,
	forward: Vector3, -- горизонтальное направление «в препятствие»
	facePoint: Vector3, -- точка на передней грани
	topY: number,
	height: number, -- от ног до верха
	depth: number, -- толщина вдоль forward (math.huge = уступ)
	landY: number?, -- пол за препятствием (для Vault), nil = обрыв
}

return {}
