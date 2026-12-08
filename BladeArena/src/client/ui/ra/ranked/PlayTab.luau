--!strict
-- Ranked → Play (RA 11): слева карта ранга (эмблема 280, «BRONZE I», «✦ 0 Elo», полоса до следующего ранга,
-- MATCHES / WINS / BEST); справа сверху «Free for All» + 8 чипов очков за место + большая зелёная Play (очередь);
-- справа снизу блок Ranked Pass (лучи, билет, «NEXT AT BRONZE II · 150 coins», синяя Open Pass с бейджем).
-- Координаты — px RA (кадр 1009), от левого верха колонки (x 306, y 217).

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local React = require(ReplicatedStorage:WaitForChild("Packages").React)

local RankedConfig = require(ReplicatedStorage.shared.config.RankedConfig)
local RankedLogic = require(ReplicatedStorage.shared.ranked.RankedLogic)
local Kit = require(script.Parent.Parent.kit)
local Txt = require(script.Parent.Parent.lobby.parts.Txt)
local RankedData = require(script.Parent.RankedData)
local RankUi = require(script.Parent.RankUi)
local e = React.createElement
local T = Kit.Tokens
local TX = RankedData.Text

export type Props = {
	visible: boolean,
	st: any,
	nextAt: number?,
	now: number,
	passReady: number,
	onPlay: () -> (),
	onCancel: () -> (),
	onOpenPass: () -> (),
}

local function RankCard(p: Props)
	local s = RankedData.logic(p.st)
	local rank, nxt = RankedLogic.rankOf(s.elo)
	local top, bottom = RankUi.tierColors(rank.tier)
	local color = T.hex(rank.color)
	-- эмблема: мягкое «дыхание» (идл) — единственный идл на экране, кроме блика Play
	local bob, bobM = Kit.Motion.useMotor(0)
	React.useEffect(function()
		local alive = true
		task.spawn(function()
			local up = true
			while alive do
				Kit.Motion.to(bobM, if up then 1 else 0, 1.6, Enum.EasingStyle.Sine, Enum.EasingDirection.InOut)
				up = not up
				task.wait(1.6)
			end
		end)
		return function()
			alive = false
		end
	end, {})
	return e(RankUi.Card, {
		size = UDim2.fromOffset(598, 653),
		top = top,
		bottom = bottom,
		rays = { color = color, transparency = 0.86, size = 760, center = Vector2.new(0.5, 0.29) },
	}, {
		Emblem = e("ImageLabel", {
			AnchorPoint = Vector2.new(0.5, 0.5),
			Position = bob:map(function(v: number)
				return UDim2.fromOffset(299, 190 - 6 * v)
			end),
			Size = UDim2.fromOffset(300, 300),
			BackgroundTransparency = 1,
			Image = RankedData.emblem(rank),
		}),
		Name = e(Txt.T, { text = rank.name, size = 60, stroke = 3, anchor = Vector2.new(0.5, 0.5), position = UDim2.fromOffset(299, 380) }),
		Elo = e(RankUi.EloLine, { elo = s.elo, size = 32, position = UDim2.fromOffset(299, 432) }),
		Bar = e(RankUi.Bar, { frac = RankedLogic.progress(s.elo), size = Vector2.new(483, 22), position = UDim2.fromOffset(58, 472), color = color }),
		Next = if nxt
			then e("Frame", {
				AnchorPoint = Vector2.new(0.5, 0.5),
				Position = UDim2.fromOffset(299, 523),
				AutomaticSize = Enum.AutomaticSize.X,
				Size = UDim2.fromOffset(0, 40),
				BackgroundTransparency = 1,
			}, {
				L = e("UIListLayout", {
					FillDirection = Enum.FillDirection.Horizontal,
					VerticalAlignment = Enum.VerticalAlignment.Center,
					Padding = UDim.new(0, 8),
					SortOrder = Enum.SortOrder.LayoutOrder,
				}),
				A = e(Txt.T, { text = string.format(TX.eloTo, math.ceil(nxt.min - s.elo)), size = 21, font = T.Font.Bold, color = T.C.textSecondary, order = 1 }),
				I = e("ImageLabel", { Size = UDim2.fromOffset(38, 38), BackgroundTransparency = 1, Image = RankedData.emblem(nxt), LayoutOrder = 2 }),
				B = e(Txt.T, { text = nxt.name, size = 21, color = T.hex(nxt.color), stroke = 1.5, order = 3 }),
			})
			else e(Txt.T, { text = TX.topRank, size = 21, color = color, stroke = 1.5, anchor = Vector2.new(0.5, 0.5), position = UDim2.fromOffset(299, 523) }),
		Stats = e(RankUi.Stats, { values = { s.matches, s.wins, s.best }, xs = { 99, 299, 497 }, y = 583 }),
	})
end

local function Chip(p: { i: number, x: number })
	local v = RankedConfig.PlacePoints[p.i]
	return e("Frame", {
		Position = UDim2.fromOffset(p.x, 89),
		Size = UDim2.fromOffset(73, 56),
		BackgroundColor3 = T.hex("#0F1420"),
		BackgroundTransparency = 0.15,
		BorderSizePixel = 0,
	}, {
		C = e("UICorner", { CornerRadius = UDim.new(0, 8) }),
		L = e(Txt.T, { text = TX.places[p.i], size = 14, font = T.Font.Bold, color = T.C.textSecondary, anchor = Vector2.new(0.5, 0.5), position = UDim2.fromOffset(36, 16) }),
		V = e(Txt.T, {
			text = (if v > 0 then "+" else "") .. tostring(v),
			size = 25,
			color = if v > 0 then T.C.positive else T.C.negative,
			stroke = 1.5,
			anchor = Vector2.new(0.5, 0.5),
			position = UDim2.fromOffset(36, 38),
		}),
	})
end

local function FfaCard(p: Props)
	local chips: { [string]: any } = {}
	for i = 1, #RankedConfig.PlacePoints do
		chips["C" .. i] = e(Chip, { i = i, x = 28 + (i - 1) * 80.6 })
	end
	local st = p.st
	local queued = st.queued == true
	local info: string? = nil
	if queued then
		local left = if p.nextAt then Txt.mmss(p.nextAt - p.now) else "…"
		info = if (st.queueSize or 0) >= (st.queueMin or 1)
			then string.format(TX.queueInfo, st.queueSize or 0, st.queueMin or 1, left)
			else string.format(TX.queueWait, st.queueSize or 0, st.queueMin or 1)
	elseif st.ranked and not st.inRanked then
		info = TX.rankedLive
	end
	-- «Searching…» — точки бегут (текст, без примитивов)
	local dots = string.rep(".", 1 + math.floor(p.now * 2) % 3)
	return e(RankUi.Card, {
		size = UDim2.fromOffset(691, 307),
		position = UDim2.fromOffset(616, 0),
		top = T.hex("#1E3C86"),
		bottom = T.hex("#0F1A36"),
	}, {
		Title = e(Txt.T, { text = TX.ffa, size = 40, stroke = 2.5, anchor = Vector2.new(0, 0.5), position = UDim2.fromOffset(28, 46), align = Enum.TextXAlignment.Left }),
		Per = e(Txt.T, {
			text = string.format(TX.perKill, tostring(RankedConfig.KillPoints)),
			size = 18,
			color = T.C.positive,
			anchor = Vector2.new(1, 0.5),
			position = UDim2.fromOffset(663, 46),
			align = Enum.TextXAlignment.Right,
		}),
		Chips = e(React.Fragment, nil, chips),
		Info = if info
			then e(Txt.T, { text = info, size = 17, font = T.Font.Bold, color = T.C.hint, anchor = Vector2.new(0.5, 0.5), position = UDim2.fromOffset(346, 169) })
			else nil,
		Play = e(Kit.Button, {
			key = if queued then "q" else "p",
			variant = if queued then "grey" else "green",
			size = Vector2.new(637, 93),
			position = UDim2.fromOffset(28, 193),
			text = if queued then `{TX.searching}{dots}  ·  {TX.cancel}` else TX.play,
			textSize = if queued then 34 else 46,
			shine = not queued,
			idleSweep = if queued then nil else Kit.Motion.D.idleSweep,
			onClick = if queued then p.onCancel else p.onPlay,
		}),
	})
end

local function PassCard(p: Props)
	local s = RankedData.logic(p.st)
	local nr, reward = RankedLogic.nextFree(s)
	local valueText = TX.allClaimedPass
	if reward then
		valueText = if reward.kind == "coins"
			then string.format(TX.coinsN, T.comma(reward.amount or 0))
			elseif reward.kind == "gems" then string.format(TX.gemsN, T.comma(reward.amount or 0))
			else RankedData.rewardText(reward) .. " " .. string.lower(RankedData.Text.kinds[reward.kind] or "")
	end
	return e(RankUi.Card, {
		size = UDim2.fromOffset(691, 326),
		position = UDim2.fromOffset(616, 327),
		top = T.hex("#7A1A2C"),
		bottom = T.hex("#2A1018"),
		rays = { color = T.hex("#FF3A5A"), transparency = 0.72, size = 620, center = Vector2.new(0.19, 0.47) },
	}, {
		Ticket = e("ImageLabel", {
			AnchorPoint = Vector2.new(0.5, 0.5),
			Position = UDim2.fromOffset(128, 153),
			Size = UDim2.fromOffset(230, 230),
			BackgroundTransparency = 1,
			Image = RankedConfig.Icon.ticket,
		}),
		Title = e(Txt.T, { text = TX.rankedPass, size = 34, stroke = 2.5, anchor = Vector2.new(0, 0.5), position = UDim2.fromOffset(257, 39), align = Enum.TextXAlignment.Left }),
		Box = e("Frame", {
			Position = UDim2.fromOffset(257, 74),
			Size = UDim2.fromOffset(416, 149),
			BackgroundColor3 = T.hex("#0E0A0E"),
			BackgroundTransparency = 0.25,
			BorderSizePixel = 0,
		}, {
			C = e("UICorner", { CornerRadius = UDim.new(0, 10) }),
			I = e("ImageLabel", {
				AnchorPoint = Vector2.new(0.5, 0.5),
				Position = UDim2.fromOffset(83, 75),
				Size = UDim2.fromOffset(100, 100),
				BackgroundTransparency = 1,
				Image = if reward then RankedData.rewardIcon(reward) else RankedConfig.Icon.ticket,
			}),
			N = e(Txt.T, {
				text = if nr then string.format(TX.nextAt, nr.name) else "",
				size = 16,
				color = T.hex("#FF5C6C"),
				anchor = Vector2.new(0, 0.5),
				position = UDim2.fromOffset(162, 50),
				align = Enum.TextXAlignment.Left,
			}),
			V = e(Txt.T, { text = valueText, size = 26, stroke = 1.5, anchor = Vector2.new(0, 0.5), position = UDim2.fromOffset(162, 96), align = Enum.TextXAlignment.Left }),
		}),
		Open = e(Kit.Button, {
			variant = "blue",
			size = Vector2.new(414, 69),
			position = UDim2.fromOffset(257, 233),
			text = TX.openPass,
			textSize = 30,
			shine = true,
			onClick = p.onOpenPass,
		}, {
			Badge = e(Kit.NotifBadge, { count = p.passReady, position = UDim2.new(1, 4, 0, -4), anchorPoint = Vector2.new(0.5, 0.5) }),
		}),
	})
end

local function PlayTab(p: Props)
	return e("Frame", { Size = UDim2.fromOffset(1308, 653), BackgroundTransparency = 1 }, {
		L = e(Kit.Appear, { visible = p.visible, index = 1, size = UDim2.fromOffset(598, 653) }, { C = e(RankCard, p) }),
		R1 = e(Kit.Appear, { visible = p.visible, index = 2, size = UDim2.fromOffset(1308, 307) }, { C = e(FfaCard, p) }),
		R2 = e(Kit.Appear, { visible = p.visible, index = 3, size = UDim2.fromOffset(1308, 653) }, { C = e(PassCard, p) }),
	})
end

return PlayTab
