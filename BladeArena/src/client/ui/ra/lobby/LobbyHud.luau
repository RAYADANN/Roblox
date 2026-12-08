--!strict
-- B1. HUD лобби (повтор RA 01_lobby): валюта сверху, голосование/инфо матча, Daily Quests + Daily Case слева,
-- сервер-лист справа, Play-кластер, нижний док с бейджами. Главное действие — Play. Чистая отрисовка: props.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local React = require(ReplicatedStorage:WaitForChild("Packages").React)
local Kit = require(script.Parent.Parent.kit)
local Canvas = require(script.Parent.Canvas)
local LobbyConfig = require(script.Parent.LobbyConfig)
local CameraConfig = require(ReplicatedStorage.shared.config.CameraConfig)
local FOLLOW = (CameraConfig.Lobby :: any).Mode == "Follow" -- lobby_v4: ходячий хаб — ввод мимо кнопок идёт в мир
local Dock = require(script.Parent.parts.Dock)
local DailyQuests = require(script.Parent.parts.DailyQuests)
local ServerList = require(script.Parent.parts.ServerList)
local MapVote = require(script.Parent.parts.MapVote)
local PlayCluster = require(script.Parent.parts.PlayCluster)
local FreeSkinWindow = require(script.Parent.Parent.freeskin.FreeSkinWindow) -- ui-freeskin 01.12
local e = React.createElement

export type Props = {
	visible: boolean,
	coins: number,
	gems: number,
	badges: { [string]: number },
	vote: any?,
	match: any?, -- MatchClient state { phase, endsAt, mapName }
	now: number,
	server: { ServerList.Entry },
	pending: boolean,
	onPlay: () -> (),
	onDock: (id: string) -> (),
	onVote: (i: number) -> (),
	onDailyCase: () -> (),
	onTasks: (() -> ())?, -- этап 6: панель квестов / готовый Daily Case → окно Tasks
	quests: any?, -- этап 6: QuestData.Lobby
	onPlus: () -> (),
}

-- Раскладка = замер RA 01_lobby (кадр 1919×1009) × 1080/1009, в design px холста высотой 1080 (ui-lobbyscale).
local EDGE = 30 -- RA: квесты от левого края 28 px
local EDGE_R = 22 -- RA: сервер-лист от правого края 21 px (из 1009)
local TOP = 22 -- RA: валюта и сервер-лист от верха 21 px
local VOTE_TOP = 86 -- RA: плашка VOTE NEXT MAP с y 80
local QUESTS_TOP = 330 -- RA: панель квестов с y 308
local PLAY_BOTTOM = 180 -- RA: низ Play на 168 px выше низа кадра
local DOCK_BOTTOM = 12 -- RA: низ полосы дока на 11 px выше низа
local DOCK_SCALE = 1.05 -- кит-док 60 / шаг 112 → RA 62 / 118
local CUR_SCALE = 1.09 -- кит-валюта: плашки 44×322 → RA 49×343
local FREESKIN_BOTTOM = 196 -- ui-freeskin: низ кнопки FREE SKIN над доком справа
local VOTE_SHIFT = 65 -- RA: голосование (плашка + карты) центрировано на 61 px (из 1009) ЛЕВЕЕ центра экрана

local function LobbyHud(props: Props)
	local match = props.match
	return e("Frame", { Name = "LobbyHud", Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1 }, {
		-- клики мимо кнопок не уходят в бой (Modal — курсор свободен).
		-- lobby_v4 (30.11): в ходячем хабе (CameraConfig.Lobby.Mode = "Follow") полноэкранный Catch съедал ВЕСЬ ввод
		-- мимо кнопок (processed = true): ПКМ-орбита, колесо-зум, свайп обзора и тач-стик ходьбы не работали.
		-- В Follow ловушка нулевого размера: Modal по-прежнему держит курсор свободным, но ввод уходит в мир.
		Catch = e("TextButton", {
			Text = "",
			AutoButtonColor = false,
			Modal = true,
			BackgroundTransparency = 1,
			Size = if FOLLOW then UDim2.fromOffset(0, 0) else UDim2.fromScale(1, 1),
			ZIndex = 0,
		}),
		Canvas = e(Canvas, {
			boost = LobbyConfig.LobbyBoost,
			render = function(m: Canvas.Metrics)
				local listW = 331
				local questW = 460
				-- низкий холст (телефон в ландшафте): квесты поднимаются вверх слева, голосование сужается между колонками;
				-- обычный (ПК, планшет) — как RA: квесты под голосованием.
				local compact = m.h < 860
				local side = if compact then math.max(listW, questW) + EDGE + 20 else listW + EDGE_R + 24
				local voteW = math.min(m.w - 2 * side, 950)
				local cw = math.clamp(math.floor((voteW - 38) / 3), 150, 303)
				local voteBottom = VOTE_TOP + 61 + math.floor(cw * 0.607) + 22
				-- как RA: квесты слева на уровне низа карт; если карты (узкий холст) заходят на колонку квестов — под ними
				-- сдвиг влево как у RA, но не на колонку квестов (на 16:9 места нет — карты по центру)
				local cardsLeft0 = m.w / 2 - (3 * cw + 38) / 2
				local shift = if compact then 0 else math.clamp(cardsLeft0 - (EDGE + questW + 18), 0, VOTE_SHIFT)
				local cardsLeft = cardsLeft0 - shift
				local questsTop = if compact then VOTE_TOP elseif cardsLeft >= EDGE + questW - 10 then QUESTS_TOP else math.max(QUESTS_TOP, voteBottom + 10)
				local playTop = m.h - PLAY_BOTTOM - 92
				return {
					Currency = e(Kit.Appear, { visible = props.visible, index = 0, size = UDim2.fromOffset(378, 66), anchorPoint = Vector2.new(0.5, 0), position = UDim2.new(0, m.w / 2, 0, TOP - 9) }, {
						Bar = e("Frame", { Size = UDim2.fromOffset(346, 60), BackgroundTransparency = 1 }, {
							Scale = e("UIScale", { Scale = CUR_SCALE }),
							Bar = e(Kit.CurrencyBar, { coins = props.coins, gems = props.gems, onPlus = props.onPlus }),
						}),
					}),
					Vote = e(Kit.Appear, { visible = props.visible, index = 1, size = UDim2.fromOffset(m.w, 280), position = UDim2.fromOffset(0, VOTE_TOP) }, {
						V = e(MapVote, {
							vote = props.vote,
							phase = if match then match.phase else nil,
							endsAt = if match then match.endsAt else 0,
							mapName = if match then match.mapName else nil,
							now = props.now,
							width = voteW,
							touch = m.touch,
							position = UDim2.new(0.5, -shift, 0, 0),
							onVote = props.onVote,
						}),
					}),
					Quests = e(Kit.Appear, { visible = props.visible, index = 2, size = UDim2.fromOffset(640, 400), position = UDim2.fromOffset(EDGE, questsTop) }, {
						Q = e(DailyQuests, { position = UDim2.fromOffset(0, 0), now = props.now, onCase = props.onDailyCase, onTasks = props.onTasks, quests = props.quests, compact = compact }),
					}),
					Server = e(Kit.Appear, { visible = props.visible, index = 2, size = UDim2.fromOffset(listW, 520), anchorPoint = Vector2.new(1, 0), position = UDim2.new(0, m.w - EDGE_R, 0, TOP) }, {
						S = e(ServerList, { entries = props.server, position = UDim2.fromOffset(0, 0) }),
					}),
					-- ui-freeskin 01.12: кнопка FREE SKIN справа над доком (как RA); исчезает после получения награды
					FreeSkin = e(Kit.Appear, { visible = props.visible, index = 3, size = UDim2.fromOffset(120, 136), anchorPoint = Vector2.new(1, 1), position = UDim2.new(0, m.w - EDGE_R - 8, 0, m.h - FREESKIN_BOTTOM) }, {
						B = e(FreeSkinWindow.SideButton, { position = UDim2.fromScale(1, 1) }),
					}),
					-- Play: не в CanvasGroup (идл-блик и подсказка должны жить и без Appear)
					Play = e(PlayCluster, { position = UDim2.new(0, m.w / 2, 0, playTop), pending = props.pending, onPlay = props.onPlay }),
					Dock = e(Kit.Appear, { visible = props.visible, index = 3, size = UDim2.fromOffset(m.w, 160), position = UDim2.new(0, 0, 0, m.h - 160) }, {
						-- точка-якорь внизу по центру: UIScale растит док вокруг неё
						Pin = e("Frame", { AnchorPoint = Vector2.new(0.5, 1), Position = UDim2.new(0.5, 0, 1, -DOCK_BOTTOM), Size = UDim2.fromOffset(0, 0), BackgroundTransparency = 1 }, {
							Scale = e("UIScale", { Scale = DOCK_SCALE }),
							D = e(Dock, { page = nil, badges = props.badges, onClick = props.onDock, position = UDim2.new(0.5, 0, 1, 0) }),
						}),
					}),
				}
			end,
		}),
	})
end

return LobbyHud
