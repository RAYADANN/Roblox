--!strict
-- B1. Слева: панель Daily Quests (календарь + заголовок 22 + таймер сброса; 3 строки: иконка, название, «0 / 35»,
-- полоса #3AD5FF h6, награда 🪙 +100) и синяя кнопка Daily Case с искрами + «5 quests to a free case».
-- ДАННЫЕ (этап 6) — props.quests из QuestClient (ra/tasks/QuestData.useLobby); пока синка нет — LobbyConfig.StubQuests.
-- Клик по панели — окно Tasks; кнопка Daily Case — Tasks, если бесплатный кейс готов к Claim, иначе Cases.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local React = require(ReplicatedStorage:WaitForChild("Packages").React)
local Kit = require(script.Parent.Parent.Parent.kit)
local LobbyConfig = require(script.Parent.Parent.LobbyConfig)
local Txt = require(script.Parent.Txt)
local e = React.createElement
local T = Kit.Tokens

-- Геометрия = замер RA 01_lobby (кадр 1009) × 1080/1009, design px (ui-lobbyscale): панель 411×279 → 440×298,
-- шаг строк 69 → 74. Кегль = прописная RA × 1080/1009 / 0,56 (у Builder Sans прописная = 0,56 TextSize, замер в Studio):
-- заголовок 15 px → 29, название 11,5 → 22, счёт 10 → 19, награда/таймер 9 → 17, Daily Case 14 → 27, подпись 10 → 19.
local W, ROW_H = 460, 74 -- RA 440; +20: Builder Sans при той же высоте букв на ~20 % шире шрифта RA, название не влезало
local ROW0 = 50 -- верх первой строки в панели
local FS = { title = 29, name = 22, count = 19, reward = 17, timer = 17, case = 27, hint = 19 }

local function fmtCount(q: any): string
	if q.stat == "playtime" then
		local function m(s: number): string
			s = math.floor(s)
			return if s >= 3600 then `{s // 3600}h` else `{s // 60}m`
		end
		return `{m(q.progress)} / {m(q.goal)}`
	end
	return `{T.comma(math.floor(q.progress))} / {T.comma(q.goal)}`
end

local function Row(p: { q: any, order: number })
	local q = p.q
	local frac = if q.goal > 0 then math.clamp(q.progress / q.goal, 0, 1) else 0
	local fill = Kit.Motion.useAnimated(math.max(frac, 0.02), 0.5) -- прогресс доезжает (Quint Out)
	local fillColor = Kit.Motion.useAnimatedColor(if p.q.ready then T.C.positive else T.C.questBar) -- ui-fix4
	return e("Frame", {
		Position = UDim2.fromOffset(0, ROW0 + (p.order - 1) * ROW_H),
		Size = UDim2.fromOffset(W, ROW_H),
		BackgroundTransparency = 1,
	}, {
		Icon = e("ImageLabel", {
			AnchorPoint = Vector2.new(0.5, 0.5),
			Position = UDim2.fromOffset(28, 42),
			Size = UDim2.fromOffset(44, 44), -- ui-polish: иконки квестов заметно крупнее (было 26)
			BackgroundTransparency = 1,
			Image = q.icon,
		}),
		Name = e(Txt.T, {
			text = q.name,
			size = FS.name,
			color = if q.ready then T.C.positiveHi else nil,
			box = UDim2.fromOffset(240, 28),
			anchor = Vector2.new(0, 0.5),
			position = UDim2.fromOffset(56, 36),
			align = Enum.TextXAlignment.Left,
			truncate = true,
		}),
		Count = e(Txt.T, {
			text = fmtCount(q),
			size = FS.count,
			font = T.Font.Bold,
			box = UDim2.fromOffset(60, 28),
			anchor = Vector2.new(1, 0.5),
			position = UDim2.fromOffset(347, 36),
			align = Enum.TextXAlignment.Right,
		}),
		BarBg = e("Frame", {
			Position = UDim2.fromOffset(56, 59),
			Size = UDim2.fromOffset(291, 8),
			BackgroundColor3 = T.C.questBarBg,
			BorderSizePixel = 0,
		}, {
			C = e("UICorner", { CornerRadius = UDim.new(0.5, 0) }),
			Fill = e("Frame", {
				Size = fill:map(function(v: number)
					return UDim2.new(v, 0, 1, 0)
				end),
				BackgroundColor3 = fillColor,
				BorderSizePixel = 0,
			}, { C = e("UICorner", { CornerRadius = UDim.new(0.5, 0) }) }),
		}),
		Coin = e("ImageLabel", {
			AnchorPoint = Vector2.new(0.5, 0.5),
			Position = UDim2.fromOffset(386, 43),
			Size = UDim2.fromOffset(38, 38), -- было 28
			BackgroundTransparency = 1,
			Image = T.Icon.coin,
		}),
		Reward = e(Txt.T, {
			text = `+{q.reward}`,
			size = FS.reward,
			color = T.C.coinText,
			stroke = 1.5,
			box = UDim2.fromOffset(48, 24),
			anchor = Vector2.new(0, 0.5),
			position = UDim2.fromOffset(407, 43),
			align = Enum.TextXAlignment.Left,
		}),
	})
end

-- compact (низкий экран телефона): подпись «N quests to a free case» под кнопкой, а не справа (иначе наезжает на Play).
export type Props = {
	position: UDim2,
	now: number,
	onCase: () -> (),
	onTasks: (() -> ())?,
	compact: boolean?,
	quests: any?, -- QuestData.Lobby (этап 6); nil/не загружено — заглушка
}

local function DailyQuests(props: Props)
	local reset = 86400 - (props.now % 86400)
	local live = props.quests ~= nil and props.quests.loaded
	local list = if live then props.quests.rows else LobbyConfig.StubQuests
	local rows: { [string]: any } = {}
	for i, q in list do
		rows[(q.id or "Q") .. i] = e(Row, { key = q.id, q = q, order = i })
	end
	local caseReady = live and props.quests.caseStatus == "claim"
	local hint = if live then props.quests.caseText else `{LobbyConfig.StubDailyCaseLeft} quests to a free case`
	local panelH = ROW0 + (math.max(#list, 1) - 1) * ROW_H + 67 + 32 -- 3 строки → 298 (RA 279)
	return e("Frame", { Name = "DailyQuests", Position = props.position, Size = UDim2.fromOffset(W, panelH + 90), BackgroundTransparency = 1 }, {
		Panel = e("Frame", {
			Size = UDim2.fromOffset(W, panelH),
			BackgroundColor3 = T.C.panelSoft,
			BackgroundTransparency = 0.15,
			BorderSizePixel = 0,
		}, {
			C = e("UICorner", { CornerRadius = UDim.new(0, T.R.panel) }),
			Cal = e("ImageLabel", {
				AnchorPoint = Vector2.new(0, 0.5),
				Position = UDim2.fromOffset(10, 33),
				Size = UDim2.fromOffset(50, 50), -- было 38
				BackgroundTransparency = 1,
				Image = T.Icon.calendar,
			}),
			Title = e(Txt.T, {
				text = LobbyConfig.Text.dailyQuests,
				size = FS.title,
				box = UDim2.fromOffset(240, 36),
				anchor = Vector2.new(0, 0.5),
				position = UDim2.fromOffset(64, 33),
				align = Enum.TextXAlignment.Left,
			}),
			Clock = e("ImageLabel", {
				AnchorPoint = Vector2.new(0.5, 0.5),
				Position = UDim2.fromOffset(350, 33),
				Size = UDim2.fromOffset(32, 32), -- было 22
				BackgroundTransparency = 1,
				Image = T.Icon.clock,
			}),
			Timer = e(Txt.T, {
				text = Txt.hhmmss(reset),
				size = FS.timer,
				font = T.Font.Bold,
				box = UDim2.fromOffset(88, 24),
				anchor = Vector2.new(0, 0.5),
				position = UDim2.fromOffset(369, 33),
				align = Enum.TextXAlignment.Left,
			}),
			Rows = e(React.Fragment, nil, rows),
			-- вся панель — кнопка в окно Tasks
			Hit = if props.onTasks
				then e("TextButton", { Text = "", AutoButtonColor = false, BackgroundTransparency = 1, Size = UDim2.fromScale(1, 1), ZIndex = 5, [React.Event.Activated] = props.onTasks })
				else nil,
		}),
		Case = e(Kit.Button, {
			variant = "blue",
			size = Vector2.new(300, 63), -- RA 280×59
			text = LobbyConfig.Text.dailyCase,
			textSize = FS.case,
			shine = true,
			position = UDim2.fromOffset(0, panelH + 17),
			idleSweep = if caseReady then 2.6 else nil,
			onClick = if caseReady and props.onTasks then props.onTasks else props.onCase,
		}, {
			SparkL = e("ImageLabel", {
				AnchorPoint = Vector2.new(0.5, 0.5),
				Position = UDim2.new(0, 34, 0.5, 0),
				Size = UDim2.fromOffset(28, 28),
				BackgroundTransparency = 1,
				Image = T.Tex.spark,
				ZIndex = 6,
			}),
			SparkR = e("ImageLabel", {
				AnchorPoint = Vector2.new(0.5, 0.5),
				Position = UDim2.new(1, -34, 0.5, 0),
				Size = UDim2.fromOffset(28, 28),
				BackgroundTransparency = 1,
				Image = T.Tex.spark,
				ZIndex = 6,
			}),
		}),
		Hint = e(Txt.T, {
			text = hint,
			color = if caseReady then T.C.positiveHi else nil,
			size = FS.hint,
			font = T.Font.Bold,
			stroke = 2,
			anchor = Vector2.new(0, 0.5),
			position = if props.compact then UDim2.fromOffset(4, panelH + 17 + 63 + 16) else UDim2.fromOffset(317, panelH + 17 + 31),
			align = Enum.TextXAlignment.Left,
		}),
	})
end

return DailyQuests
