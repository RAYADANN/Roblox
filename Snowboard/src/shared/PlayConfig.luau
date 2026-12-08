--!strict
-- PlayConfig (play-menu, 11.11): карты и точки старта для кнопки PLAY (Daniil 12:00: «бегать от края до края долго»).
-- Карта = участок (Zone). Точка старта = Part тег `DropIn` этой зоны с атрибутом `Line` (= Id ниже). Список статичен,
-- потому что далёкие DropIn (Zone 2, X≈8000) не стримятся клиенту в лобби. Порядок = слева направо (по X).
-- Сервер (PlayService) принимает только пары zone+line отсюда и сам ищет DropIn по атрибутам Zone/Line.
local PlayConfig = {}

export type Line = { Id: string, Name: string, Diff: "green" | "blue" | "red", Recommended: boolean? }
export type Map = { Zone: number, Name: string, Sub: string, Theme: string, Lines: { Line }, Soon: boolean? }

PlayConfig.Maps = {
	{
		Zone = 1,
		Name = "PEAK",
		Sub = "Cave · cliffs · ice",
		Theme = "Peak",
		Lines = {
			{ Id = "Cornice", Name = "Cornice Drop", Diff = "red" },
			{ Id = "Left", Name = "Left Ridge", Diff = "blue" },
			{ Id = "Center", Name = "Main Line", Diff = "green", Recommended = true },
			{ Id = "Right", Name = "Right Ridge", Diff = "blue" },
			{ Id = "Pillows", Name = "Pillow Field", Diff = "red" },
		},
	},
	{
		Zone = 2,
		Name = "SUNSET PINES",
		Sub = "Forest · big airs",
		Theme = "Sunset",
		Lines = {
			{ Id = "LeftBank", Name = "Left Bank", Diff = "red" },
			{ Id = "Left", Name = "Left Pines", Diff = "blue" },
			{ Id = "Center", Name = "Main Line", Diff = "green", Recommended = true },
			{ Id = "Right", Name = "Right Pines", Diff = "blue" },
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
PlayConfig.ReplyTimeout = 12 -- с: клиент ждёт RunStart (перелёт + стриминг). errors 19.11: 8 → 12 (сервер: респаун ≤ 6 + стрим ≤ 4)
PlayConfig.StreamWait = 1 -- с: run_start_speed — сервер ждёт стрим точки старта не дольше (дальше землю ждёт клиент)
PlayConfig.PrepFresh = 60 -- с: PlayPrep считается свежим (область прогружена) столько после запроса
PlayConfig.PrepCooldown = 0.5 -- с: сервер — PlayPrep не чаще
PlayConfig.PrepStreamTimeout = 6 -- с: фоновый стрим по PlayPrep (игрок ещё смотрит итоги/меню)
PlayConfig.ReplyMargin = 1.5 -- с: сервер не начинает заезд позже ReplyTimeout − это (клиент уже сдался бы)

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
