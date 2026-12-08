--!strict
-- Types (coder-core): общие типы Doors/Run.

-- Ключевые точки копии мира (contracts.md: ServerStorage.Worlds.<World>).
export type WorldParts = {
	Entry: BasePart,
	Exit: BasePart,
	SafeZone: BasePart,
	Pedestal: BasePart,
	GuardianSpawn: BasePart,
}

-- Дверь у базы игрока (одна на игрока, GDD §3).
export type Door = {
	Base: number,
	Owner: Player,
	Rarity: string,
	World: string,
	RecSpeed: number, -- стат Speed (DoorConfig)
	Model: Model, -- workspace.Doors.Base<N>
	Copy: Model, -- workspace.WorldCopies.Copy<N>
	Parts: WorldParts,
	ReturnCFrame: CFrame, -- куда возвращаем из мира (перед дверью)
}

return nil
