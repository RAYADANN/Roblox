--!strict
-- Окно Tasks (RA B4, скрины 06–09): шапка по вкладке (иконка + заголовок + подзаголовок), валюта по центру,
-- справа «Resets in ⏰ 12:05:47», вкладки [Q] Daily / Playtime / Weekly / Monthly [E] под шапкой от левого края колонки,
-- тело вкладки (колонка 1308), внизу док с Leave. Лобби размыто. Открытие — Appear лесенкой, смена вкладки —
-- кроссфейд со сдвигом (как Settings). Claim: монеты летят из кнопки в валютную плашку, число докручивается по прилёту.
-- ОДИН адаптивный UI: холст окна (Canvas, PageBoost), тело ужимается UIScale, если не влезает (телефон, 4:3).

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local React = require(ReplicatedStorage:WaitForChild("Packages").React)

local QuestConfig = require(ReplicatedStorage.shared.config.QuestConfig)
local CasesConfig = require(ReplicatedStorage.shared.config.CasesConfig)
local Kit = require(script.Parent.Parent.kit)
local Canvas = require(script.Parent.Parent.lobby.Canvas)
local Dock = require(script.Parent.Parent.lobby.parts.Dock)
local Txt = require(script.Parent.Parent.lobby.parts.Txt)
local TasksConfig = require(script.Parent.TasksConfig)
local QuestRows = require(script.Parent.QuestRows)
local PlaytimeTab = require(script.Parent.PlaytimeTab)
local e = React.createElement
local L = TasksConfig.L
local TX = TasksConfig.Text

export type Props = {
	visible: boolean,
	q: any?, -- QuestClient.State.q
	resets: { daily: number, weekly: number, monthly: number },
	pt: { today: number, week: number, month: number, total: number },
	now: number,
	coins: number,
	gems: number,
	badges: { [string]: number },
	tab: string,
	setTab: (id: string) -> (),
	onClaim: (kind: string, id: string, slot: GuiObject?) -> (),
	onGo: () -> (),
	onClose: () -> (),
	onDock: (id: string) -> (),
	onPlus: (() -> ())?,
	currencyRef: any, -- ref рамки валютной плашки (цель полёта монет)
}

-- Слой вкладки при смене (как Settings): новая въезжает со стороны направления, старая уезжает (её строки гаснут Appear).
local function ShiftLayer(p: { leaving: boolean, dir: number, children: any? })
	local x, xM = Kit.Motion.useMotor(if p.leaving then 0 else p.dir * Kit.Motion.Px.content)
	React.useEffect(function()
		local M = Kit.Motion
		if p.leaving then
			M.to(xM, -p.dir * M.Px.content, M.D.pageOut, M.Curve.exit[1], M.Curve.exit[2])
		else
			M.to(xM, 0, M.D.content, M.Curve.out[1], M.Curve.out[2])
		end
	end, { p.leaving })
	return e("Frame", {
		Size = UDim2.fromScale(1, 1),
		Position = x:map(function(v: number)
			return UDim2.fromOffset(v, 0)
		end),
		BackgroundTransparency = 1,
	}, p.children)
end

local function fmtLeft(sec: number, long: boolean): string
	sec = math.max(0, math.floor(sec))
	if long and sec >= 86400 then
		return `{sec // 86400}d {(sec // 3600) % 24}h`
	end
	return Txt.hhmmss(sec)
end

local function caseName(id: string): string
	local c = CasesConfig.get(id)
	return if c then c.name else id
end

-- Список строк одной вкладки (Daily / Weekly / Monthly) + баннер.
local function listBody(p: Props, tab: string, width: number): (any, number)
	local q = p.q
	local rows: { [string]: any } = {}
	local y = 0
	local compact = tab ~= "Daily"
	local rowH = if compact then L.compactRowH else L.dailyRowH
	local gap = if compact then L.compactGap else L.dailyGap
	local order = 0
	local function addRow(quest: any, prog: number, status: string, kind: string)
		order += 1
		rows["r_" .. quest.id] = e("Frame", { Position = UDim2.fromOffset(0, y), Size = UDim2.fromOffset(width, rowH), BackgroundTransparency = 1 }, {
			A = e(Kit.Appear, { visible = p.visible, index = order, size = UDim2.fromOffset(width, rowH) }, {
				R = e(QuestRows.Row, {
					quest = quest,
					p = prog,
					status = status,
					compact = compact,
					order = order,
					width = width,
					onGo = p.onGo,
					onClaim = function(slot)
						p.onClaim(kind, quest.id, slot)
					end,
				}),
			}),
		})
		y += rowH + gap
	end
	local bannerCase, bannerTitle, bannerSub, count, total, status, bannerKind
	if tab == "Daily" then
		local d = q and q.daily
		for _, s in (if d then d.slots else {}) :: { any } do
			local quest = QuestConfig.get(s.id)
			if quest then
				addRow(quest, s.p, if s.p >= quest.goal then "claim" else "play", "daily")
			end
		end
		if order == 0 then -- пул исчерпан: все квесты дня взяты
			rows.Done = e("Frame", { Position = UDim2.fromOffset(0, 0), Size = UDim2.fromOffset(width, rowH), BackgroundTransparency = 1 }, {
				A = e(Kit.Appear, { visible = p.visible, index = 1, size = UDim2.fromOffset(width, rowH) }, {
					P = e(Kit.Panel, { size = UDim2.fromScale(1, 1), soft = true }, {
						T = e(Txt.T, { text = TX.allDone, size = 30, stroke = 2, position = UDim2.fromScale(0.5, 0.4), anchor = Vector2.new(0.5, 0.5) }),
						S = e(Txt.T, { text = TX.allDoneSub, size = 18, font = Kit.Tokens.Font.Bold, color = Kit.Tokens.C.textSecondary, position = UDim2.fromScale(0.5, 0.68), anchor = Vector2.new(0.5, 0.5) }),
					}),
				}),
			})
			y += rowH + gap
		end
		local cfg = QuestConfig.Daily
		bannerCase = cfg.caseId
		bannerTitle = string.format(TX.dailyBanner, cfg.caseEvery, "Daily Case")
		bannerSub = TX.dailySub
		count, total = if d then d.claims else 0, cfg.caseEvery
		status = if d and d.caseClaimed then "claimed" elseif count >= total then "claim" else "locked"
		bannerKind = "dailyBonus"
	else
		local cfg = if tab == "Weekly" then QuestConfig.Weekly else QuestConfig.Monthly
		local period = q and (if tab == "Weekly" then q.weekly else q.monthly)
		local kind = string.lower(tab)
		local claimedN = 0
		for _, quest in cfg.list do
			local prog = if period then period.p[quest.id] or 0 else 0
			local claimed = period ~= nil and period.claimed[quest.id] == true
			if claimed then
				claimedN += 1
			end
			addRow(quest, prog, if claimed then "claimed" elseif prog >= quest.goal then "claim" else "play", kind)
		end
		bannerCase = cfg.bonusCase
		bannerTitle = string.format(if tab == "Weekly" then TX.weeklyBanner else TX.monthlyBanner, caseName(cfg.bonusCase))
		bannerSub = if tab == "Weekly" then TX.weeklySub else TX.monthlySub
		count, total = claimedN, #cfg.list
		status = if period and period.bonus then "claimed" elseif claimedN >= total then "claim" else "locked"
		bannerKind = kind .. "Bonus"
	end
	local bh = if compact then L.compactBannerH else L.bannerH
	y += L.bannerGap - gap
	rows.Banner = e("Frame", { Position = UDim2.fromOffset(0, y), Size = UDim2.fromOffset(width, bh), BackgroundTransparency = 1 }, {
		A = e(Kit.Appear, { visible = p.visible, index = order + 1, size = UDim2.fromOffset(width, bh) }, {
			B = e(QuestRows.Banner, {
				caseId = bannerCase,
				title = bannerTitle,
				sub = bannerSub,
				count = count,
				total = total,
				status = status,
				height = bh,
				width = width,
				onClaim = function(slot)
					p.onClaim(bannerKind, "case", slot)
				end,
			}),
		}),
	})
	return rows, y + bh
end

local function TasksPage(p: Props)
	local leaving, setLeaving = React.useState(nil :: { id: string, dir: number }?)
	local dir, setDir = React.useState(1)
	local function idx(id: string): number
		for i, t in TasksConfig.Tabs do
			if t.id == id then
				return i
			end
		end
		return 1
	end
	local function setTab(id: string)
		if id == p.tab then
			return
		end
		local d = if idx(id) > idx(p.tab) then 1 else -1
		setDir(d)
		setLeaving({ id = p.tab, dir = d })
		p.setTab(id)
	end
	React.useEffect(function()
		if not leaving then
			return nil
		end
		local th = task.delay(Kit.Motion.D.pageOut + 0.08, function()
			setLeaving(nil)
		end)
		return function()
			pcall(task.cancel, th)
		end
	end, { leaving } :: { any })

	local head = TasksConfig.Head[p.tab] or TasksConfig.Head.Daily
	local resetAt = if p.tab == "Weekly" then p.resets.weekly elseif p.tab == "Monthly" then p.resets.monthly else p.resets.daily

	return e("Frame", { Name = "TasksPage", Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1 }, {
		Blur = e(Kit.Backdrop, { active = p.visible }),
		Catch = e("TextButton", { Text = "", AutoButtonColor = false, Modal = true, BackgroundTransparency = 1, Size = UDim2.fromScale(1, 1), ZIndex = 0 }),
		Canvas = e(Canvas, {
			render = function(m: Canvas.Metrics)
				local edge = math.clamp(m.w * 0.052, 40, 100)
				local W = L.colW
				local function bodyFor(tab: string, visible: boolean): any
					local content, h
					if tab == "Playtime" then
						content = { P = e(Kit.Appear, { visible = visible, index = 1, size = UDim2.fromOffset(W, PlaytimeTab.HEIGHT) }, {
							T = e(PlaytimeTab.Component, {
								pt = p.pt,
								claimed = if p.q then p.q.pt.claimed else {},
								width = W,
								onClaim = function(id, slot)
									p.onClaim("playtime", id, slot)
								end,
							}),
						}) }
						h = PlaytimeTab.HEIGHT
					else
						local pp = table.clone(p)
						pp.visible = visible
						content, h = listBody(pp, tab, W)
					end
					local s = math.min(1, (m.h - L.top - 150) / h, (m.w - 2 * edge) / W)
					return e("Frame", {
						Name = "Body",
						AnchorPoint = Vector2.new(0.5, 0),
						Position = UDim2.fromOffset(m.w / 2, L.top),
						Size = UDim2.fromOffset(W, h),
						BackgroundTransparency = 1,
					}, {
						Scale = e("UIScale", { Scale = s }),
						C = e(React.Fragment, nil, content),
					})
				end
				local sW = math.min(1, (m.w - 2 * edge) / W)
				local colLeft = m.w / 2 - W * sW / 2
				local layers: { [string]: any } = {}
				if leaving and leaving.id ~= p.tab then
					layers[leaving.id] = e(ShiftLayer, { leaving = true, dir = leaving.dir }, { B = bodyFor(leaving.id, false) })
				end
				layers[p.tab] = e(ShiftLayer, { leaving = false, dir = dir }, { B = bodyFor(p.tab, p.visible) })
				return {
					Head = e(Kit.Appear, { visible = p.visible, index = 0, size = UDim2.fromOffset(760, 110), position = UDim2.fromOffset(edge + 18, 35) }, {
						H = e(Kit.ScreenHeader, { key = p.tab, icon = head.icon, title = head.title, subtitle = head.sub, position = UDim2.fromOffset(0, 10) }),
					}),
					Currency = e(Kit.Appear, { visible = p.visible, index = 0, size = UDim2.fromOffset(346, 60), anchorPoint = Vector2.new(0.5, 0), position = UDim2.new(0, m.w / 2, 0, 13) }, {
						Ref = e("Frame", { ref = p.currencyRef, Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1 }, {
							Bar = e(Kit.CurrencyBar, { coins = p.coins, gems = p.gems, onPlus = p.onPlus }),
						}),
					}),
					Timer = e(Kit.Appear, { visible = p.visible, index = 0, size = UDim2.fromOffset(420, 44), anchorPoint = Vector2.new(1, 0), position = UDim2.fromOffset(m.w - L.timerRight, L.timerY) }, {
						T = e(Kit.Timer, { label = head.timer, value = fmtLeft(resetAt - p.now, p.tab ~= "Daily" and p.tab ~= "Playtime"), anchorPoint = Vector2.new(1, 0), position = UDim2.new(1, 0, 0, 2) }),
					}),
					Tabs = e(Kit.Appear, { visible = p.visible, index = 0, size = UDim2.fromOffset(800, 60), position = UDim2.fromOffset(colLeft - 42, L.tabsTop - 6) }, {
						Bar = e(Kit.TabBar, {
							tabs = TasksConfig.Tabs,
							active = p.tab,
							onChange = setTab,
							tabSize = L.tabSize,
							iconSize = 52,
							textSize = 18,
							gap = L.tabGap,
							bindKeys = p.visible,
							position = UDim2.fromOffset(0, 6),
						}),
					}),
					Body = e("Frame", { Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1 }, layers),
					Dock = e(Kit.Appear, { visible = p.visible, index = 3, size = UDim2.fromOffset(m.w, 150), position = UDim2.new(0, 0, 0, m.h - 150) }, {
						D = e(Dock, { page = "Tasks", badges = p.badges, onClick = p.onDock, onLeave = p.onClose, position = UDim2.new(0.5, 0, 1, -18) }),
					}),
				}
			end,
		}),
	})
end

return TasksPage
