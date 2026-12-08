--!strict
-- PlayConfig (play-menu, 11.11): карты и точки старта для кнопки PLAY (Daniil 12:00: «бегать от края до края долго»).
-- Карта = участок (Zone). Точка старта = Part тег `DropIn` этой зоны с атрибутом `Line` (= Id ниже). Список статичен,
-- потому что далёкие DropIn (Zone 2, X≈8000) не стримятся клиенту в лобби. Порядок = слева направо (по X).
-- Сервер (PlayService) принимает только пары zone+line отсюда и сам ищет DropIn по атрибутам Zone/Line.
local PlayConfig = {}

export type Line = { Id: string, Name: string, Diff: "green" | "blue" | "red", Recommended: boolean? }
export type Map = { Zone: number, Name: string, Sub: string, Theme: string, Lines: { Line }, Soon: boolean? }

PlayConfig.Maps = {
	{ -- level-V1-build (15.11): V1 «Slopestyle Valley» — workspace.Mountain_V1 (X 0); DropIn Line = Id ниже (Center ×2: x ±150 у парка)
		Zone = 1,
		Name = "SLOPESTYLE VALLEY",
		Sub = "Park · tables · rails",
		Theme = "Peak",
		Lines = {
			{ Id = "LeftBank", Name = "Left Bank", Diff = "red" },
			{ Id = "Left", Name = "Left Field", Diff = "blue" },
			{ Id = "Center", Name = "Slopestyle", Diff = "green", Recommended = true },
			{ Id = "Right", Name = "Right Field", Diff = "blue" },
			{ Id = "RightBank", Name = "Right Bank", Diff = "red" },
		},
	},
	{ -- level-V2-build (15.11): V2 «Big Air Cliffs» — workspace.Mountain_V2 (X 4000); DropIn Line = Id ниже (Center ×2: x ±140)
		Zone = 2,
		Name = "BIG AIR CLIFFS",
		Sub = "Cliffs · giant tables · drops",
		Theme = "Sunset",
		Lines = {
			{ Id = "LeftBank", Name = "Left Bank", Diff = "red" },
			{ Id = "Left", Name = "Left Cliffs", Diff = "blue" },
			{ Id = "Center", Name = "Cascade", Diff = "green", Recommended = true },
			{ Id = "Right", Name = "Right Cliffs", Diff = "blue" },
			{ Id = "RightBank", Name = "Right Bank", Diff = "red" },
		},
	},
	{ Zone = 3, Name = "ICE CANYON", Sub = "Coming soon", Theme = "Ice", Lines = {}, Soon = true },
} :: { Map }

PlayConfig.DiffName = { green = "EASY", blue = "MEDIUM", red = "HARD" }

PlayConfig.BackOffset = 2 -- studs: старт за задней гранью коробки DropIn (ровная площадка перед краем)
PlayConfig.StartSpeed = 18 -- studs/s: начальная скорость вниз (как шаг ходьбой, чуть быстрее)
PlayConfig.GroundRay = 120 -- studs: луч вниз для высоты старта
PlayConfig.RootHeight = 3.2 -- studs: корень над землёй (HipHeight R15 ≈ 2 + половина HRP)
PlayConfig.Cooldown = 1.5 -- с: сервер — не чаще одного PlayStart
PlayConfig.GroundWait = 3 -- с: клиент ждёт, пока под точкой старта прогрузится земля (тело закреплено)
PlayConfig.ReplyTimeout = 8 -- с: клиент ждёт RunStart (перелёт + стриминг)

function PlayConfig.Map(zone: number): Map?
	for _, m in PlayConfig.Maps do
		if m.Zone == zone then
			return m
		end
	end
	return nil
end

function PlayConfig.Line(zone: number, id: string): Line?
	local m = PlayConfig.Map(zone)
	if m then
		for _, l in m.Lines do
			if l.Id == id then
				return l
			end
		end
	end
	return nil
end

function PlayConfig.Recommended(zone: number): string?
	local m = PlayConfig.Map(zone)
	if not m then
		return nil
	end
	for _, l in m.Lines do
		if l.Recommended then
			return l.Id
		end
	end
	return if m.Lines[1] then m.Lines[1].Id else nil
end

return PlayConfig
