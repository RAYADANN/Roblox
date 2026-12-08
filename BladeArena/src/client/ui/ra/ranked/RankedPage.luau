--!strict
-- Окно Ranked (RA B6, скрины 11–13): шапка по вкладке (эмблема ранга / билет + заголовок + подзаголовок), валюта по
-- центру, справа «Season 1 ends in ⏰ 14d 05h», вкладки [Q] Play / Leaderboard / Ranked Pass (бейдж) / Quests (бейдж) [E]
-- (187×48, от левого края колонки x 306, y 149), тело вкладки, внизу док с Leave. Лобби размыто (Backdrop).
-- Открытие — Appear лесенкой (kit/Motion), смена вкладки — новая вкладка проявляется Appear.
-- ОДИН адаптивный UI: холст окна (Canvas, PageBoost), тело ужимается UIScale, если не влезает (телефон, 4:3).

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local React = require(ReplicatedStorage:WaitForChild("Packages").React)

local RankedConfig = require(ReplicatedStorage.shared.config.RankedConfig)
local RankedLogic = require(ReplicatedStorage.shared.ranked.RankedLogic)
local Kit = require(script.Parent.Parent.kit)
local Canvas = require(script.Parent.Parent.lobby.Canvas)
local Dock = require(script.Parent.Parent.lobby.parts.Dock)
local RankedData = require(script.Parent.RankedData)
local PlayTab = require(script.Parent.PlayTab)
local BoardTab = require(script.Parent.BoardTab)
local PassTab = require(script.Parent.PassTab)
local QuestsTab = require(script.Parent.QuestsTab)
local e = React.createElement
local T = Kit.Tokens
local TX = RankedData.Text

export type Props = {
	visible: boolean,
	st: any,
	board: any?,
	match: any?,
	now: number,
	coins: number,
	gems: number,
	badges: { [string]: number },
	tab: string,
	setTab: (id: string) -> (),
	passReady: number,
	questReady: number,
	onPlay: () -> (),
	onCancel: () -> (),
	onClaim: (track: string, i: number) -> (),
	onQuest: (id: string) -> (),
	onBuy: () -> (),
	onGift: () -> (),
	onClose: () -> (),
	onDock: (id: string) -> (),
	onPlus: (() -> ())?,
	overlay: ((m: any) -> any)?,
}

local TABS = { "Play", "Leaderboard", "Pass", "Quests" }
local TAB_SIZE = Vector2.new(187, 48)
local TAB_GAP = 8
local TOP = 217 -- верх тела (Play / Leaderboard / Quests)
local PASS_TOP = 207 -- Ranked Pass: тело выше и шире (витрина слева, 7 карточек)
local COL_W = 1308

local function RankedPage(p: Props)
	local s = RankedData.logic(p.st)
	local rank = RankedLogic.rankOf(s.elo)
	local tabs = {
		{ id = "Play", label = TX.tabs.Play, icon = RankedConfig.Icon.play },
		{ id = "Leaderboard", label = TX.tabs.Leaderboard, icon = T.Icon.trophy },
		{ id = "Pass", label = TX.tabs.Pass, icon = RankedConfig.Icon.ticket },
		{ id = "Quests", label = TX.tabs.Quests, icon = T.Icon.calendar },
	}
	local head = (TX.head :: any)[p.tab] or TX.head.Play
	local headIcon = if p.tab == "Pass" then RankedConfig.Icon.ticket elseif p.tab == "Quests" then T.Icon.calendar else RankedData.emblem(rank)
	local sub = if p.tab == "Pass" then string.format(head.sub, s.season) else head.sub
	local seasonLeft = (p.st.seasonEnds or 0) - os.time()

	return e("Frame", { Name = "RankedPage", Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1 }, {
		Blur = e(Kit.Backdrop, { active = p.visible }),
		Catch = e("TextButton", { Text = "", AutoButtonColor = false, Modal = true, BackgroundTransparency = 1, Size = UDim2.fromScale(1, 1), ZIndex = 0 }),
		Canvas = e(Canvas, {
			render = function(m: Canvas.Metrics)
				local edge = math.clamp(m.w * 0.052, 40, 100)
				local isPass = p.tab == "Pass"
				local W = if isPass then 1720 else COL_W
				local H = 663
				local top = if isPass then PASS_TOP else TOP
				local sc = math.min(1, (m.h - top - 150 + 12) / H, (m.w - 2 * (if isPass then 24 else edge)) / W)
				local colLeft = m.w / 2 - COL_W * math.min(1, (m.w - 2 * edge) / COL_W) / 2
				local body
				if p.tab == "Play" then
					body = e(PlayTab, {
						visible = p.visible,
						st = p.st,
						nextAt = RankedData.nextMatchAt(p.match),
						now = p.now,
						passReady = p.passReady,
						onPlay = p.onPlay,
						onCancel = p.onCancel,
						onOpenPass = function()
							p.setTab("Pass")
						end,
					})
				elseif p.tab == "Leaderboard" then
					body = e(BoardTab, { visible = p.visible, st = p.st, board = p.board, onPlay = p.onPlay })
				elseif p.tab == "Pass" then
					body = e(PassTab, { visible = p.visible, st = p.st, onClaim = p.onClaim, onBuy = p.onBuy, onGift = p.onGift })
				else
					body = e(QuestsTab, { visible = p.visible, st = p.st, now = p.now, onGo = p.onPlay, onClaim = p.onQuest })
				end
				local tabBadges = { Pass = p.passReady, Quests = p.questReady }
				local badges: { [string]: any } = {}
				for i, id in TABS do
					local n = tabBadges[id]
					if n and n > 0 then
						badges[id] = e(Kit.NotifBadge, {
							count = n,
							anchorPoint = Vector2.new(0.5, 0.5),
							position = UDim2.fromOffset(44 + (i - 1) * (TAB_SIZE.X + TAB_GAP) + TAB_SIZE.X - 12, 2),
							zIndex = 10,
						})
					end
				end
				return {
					Head = e(Kit.Appear, { visible = p.visible, index = 0, size = UDim2.fromOffset(820, 110), position = UDim2.fromOffset(edge + 18, 35) }, {
						H = e(Kit.ScreenHeader, { key = p.tab, icon = headIcon, title = head.title, subtitle = sub, position = UDim2.fromOffset(0, 10) }),
					}),
					Currency = e(Kit.Appear, { visible = p.visible, index = 0, size = UDim2.fromOffset(346, 60), anchorPoint = Vector2.new(0.5, 0), position = UDim2.new(0, m.w / 2, 0, 13) }, {
						Bar = e(Kit.CurrencyBar, { coins = p.coins, gems = p.gems, onPlus = p.onPlus }),
					}),
					Timer = e(Kit.Appear, { visible = p.visible, index = 0, size = UDim2.fromOffset(440, 44), anchorPoint = Vector2.new(1, 0), position = UDim2.fromOffset(m.w - 119, 58) }, {
						T = e(Kit.Timer, {
							label = if isPass then TX.seasonEndsShort else string.format(TX.seasonEnds, s.season),
							value = RankedData.fmtLeft(seasonLeft),
							anchorPoint = Vector2.new(1, 0),
							position = UDim2.new(1, 0, 0, 2),
						}),
					}),
					Tabs = e(Kit.Appear, { visible = p.visible, index = 0, size = UDim2.fromOffset(880, 60), position = UDim2.fromOffset(colLeft - 44, 149 - 6) }, {
						Bar = e(Kit.TabBar, {
							tabs = tabs,
							active = p.tab,
							onChange = p.setTab,
							tabSize = TAB_SIZE,
							iconSize = 52,
							textSize = 18,
							gap = TAB_GAP,
							bindKeys = p.visible,
							position = UDim2.fromOffset(0, 6),
						}),
						Badges = e(React.Fragment, nil, badges),
					}),
					Body = e("Frame", {
						key = p.tab,
						AnchorPoint = Vector2.new(0.5, 0),
						Position = UDim2.fromOffset(m.w / 2, top),
						Size = UDim2.fromOffset(W, H),
						BackgroundTransparency = 1,
					}, {
						Scale = e("UIScale", { Scale = sc }),
						B = body,
					}),
					Dock = e(Kit.Appear, { visible = p.visible, index = 3, size = UDim2.fromOffset(m.w, 150), position = UDim2.new(0, 0, 0, m.h - 150) }, {
						D = e(Dock, { page = "Ranked", badges = p.badges, onClick = p.onDock, onLeave = p.onClose, position = UDim2.new(0.5, 0, 1, -18) }),
					}),
					Overlay = if p.overlay then e(React.Fragment, nil, p.overlay(m)) else nil,
				}
			end,
		}),
	})
end

return RankedPage
