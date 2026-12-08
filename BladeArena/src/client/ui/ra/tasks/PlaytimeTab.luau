--!strict
-- RA B4 Playtime (скрин 07): синяя панель «PLAYED TODAY 2:08» + справа «Next: +25 in 2:52»; 6 карточек-вех 172×198
-- (MIN, 3D-награда, сумма/кейс, «🔒 2:52 to go»); трек с точками, текущая веха — белое кольцо 36 с голубым свечением.
-- Ниже полоса статистики TODAY / THIS WEEK / THIS MONTH / ALL TIME. Достигнутая веха → кнопка CLAIM на карточке.

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local React = require(ReplicatedStorage:WaitForChild("Packages").React)

local CasesConfig = require(ReplicatedStorage.shared.config.CasesConfig)
local QuestConfig = require(ReplicatedStorage.shared.config.QuestConfig)
local Kit = require(script.Parent.Parent.kit)
local Txt = require(script.Parent.Parent.lobby.parts.Txt)
local TasksConfig = require(script.Parent.TasksConfig)
local e = React.createElement
local T = Kit.Tokens
local FS = TasksConfig.FS
local L = TasksConfig.L
local TX = TasksConfig.Text

local PlaytimeTab = {}

local CARD_W, CARD_H, CARD_TOP, CARD_X0, PITCH = 172, 198, 82, 34, 213.4

local function rewardLabel(r: any): string
	if r.case then
		local c = CasesConfig.get(r.case)
		return if c then c.name else r.case
	end
	return "+" .. T.comma(r.coins or 0)
end

local function Card(p: { i: number, m: any, today: number, claimed: boolean, onClaim: (slot: GuiObject?) -> () })
	local reached = p.today >= p.m.min * 60
	local slotRef = React.useRef(nil :: GuiObject?)
	local left = math.max(0, p.m.min * 60 - p.today)
	local r = p.m.reward
	local isCase = r.case ~= nil
	local lift = Kit.Motion.useAnimated(if reached and not p.claimed then 1 else 0, 0.3)
	local claimedB = Kit.Motion.useAnimated(if p.claimed then 1 else 0, Kit.Motion.D.color) -- ui-fix4: гаснет плавно
	return e("Frame", {
		Position = UDim2.fromOffset(CARD_X0 + (p.i - 1) * PITCH, CARD_TOP),
		Size = UDim2.fromOffset(CARD_W, CARD_H),
		BackgroundColor3 = T.hex("#1A2236"),
		BackgroundTransparency = claimedB:map(function(c: number)
			return 0.15 + 0.3 * c
		end),
		BorderSizePixel = 0,
	}, {
		C = e("UICorner", { CornerRadius = UDim.new(0, T.R.card) }),
		S = e("UIStroke", {
			Color = T.C.positive,
			Thickness = 2,
			Transparency = lift:map(function(v: number)
				return 1 - v
			end),
		}),
		Head = e(Txt.T, { text = string.format(TX.min, p.m.min), size = FS.cardHead, font = T.Font.ExtraBold, color = T.hex("#C8CCD6"), anchor = Vector2.new(0.5, 0.5), position = UDim2.fromOffset(CARD_W / 2, 22) }),
		Icon = e("ImageLabel", {
			AnchorPoint = Vector2.new(0.5, 0.5),
			Position = UDim2.fromOffset(CARD_W / 2, if isCase then 78 else 76),
			Size = if isCase then UDim2.fromOffset(104, 104) else UDim2.fromOffset(66, 66),
			BackgroundTransparency = 1,
			Image = if isCase then TasksConfig.CaseIcon[r.case] or T.Icon.case_daily else T.Icon.coin,
			ImageTransparency = claimedB:map(function(c: number)
				return 0.5 * c
			end),
		}),
		Reward = e(Txt.T, {
			text = rewardLabel(r),
			size = if isCase then FS.cardCase else FS.cardReward,
			color = if isCase then T.hex("#70B5FF") else T.C.coinText,
			stroke = 2,
			anchor = Vector2.new(0.5, 0.5),
			position = UDim2.fromOffset(CARD_W / 2, 126),
		}),
		Foot = if reached and not p.claimed
			then e("Frame", { ref = slotRef, AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromOffset(CARD_W / 2, 170), Size = UDim2.fromOffset(140, 40), BackgroundTransparency = 1 }, {
				B = e(Kit.Button, {
					variant = "green",
					size = Vector2.new(140, 40),
					text = TX.claim,
					textSize = 20,
					lip = 4,
					idleSweep = 2.6,
					onClick = function()
						p.onClaim(slotRef.current)
					end,
				}),
			})
			else e("Frame", { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromOffset(CARD_W / 2, 171), Size = UDim2.fromOffset(CARD_W, 24), BackgroundTransparency = 1 }, {
				L = e("UIListLayout", { FillDirection = Enum.FillDirection.Horizontal, HorizontalAlignment = Enum.HorizontalAlignment.Center, VerticalAlignment = Enum.VerticalAlignment.Center, Padding = UDim.new(0, 6) }),
				I = if p.claimed then nil else e("ImageLabel", { Size = UDim2.fromOffset(22, 22), BackgroundTransparency = 1, Image = T.Icon.lock, LayoutOrder = 1 }),
				T = e(Txt.T, {
					text = if p.claimed then TX.claimed else string.format(TX.toGo, Txt.mmss(left)),
					size = FS.cardFoot,
					font = T.Font.Bold,
					color = if p.claimed then T.C.positive else T.C.white,
					order = 2,
				}),
			}),
	})
end

local function Track(p: { today: number, width: number })
	-- точки под центрами карточек; текущая (первая недостигнутая) — белое кольцо 36 со свечением
	local cur = #QuestConfig.Playtime + 1
	for i, m in QuestConfig.Playtime do
		if p.today < m.min * 60 then
			cur = i
			break
		end
	end
	local kids: { [string]: any } = {
		Line = e("Frame", {
			AnchorPoint = Vector2.new(0, 0.5),
			Position = UDim2.fromOffset(CARD_X0 + CARD_W / 2, 0),
			Size = UDim2.fromOffset(PITCH * (#QuestConfig.Playtime - 1), 6),
			BackgroundColor3 = T.hex("#0E1424"),
			BackgroundTransparency = 0.3,
			BorderSizePixel = 0,
		}),
	}
	for i = 1, #QuestConfig.Playtime do
		local x = CARD_X0 + (i - 1) * PITCH + CARD_W / 2
		local isCur = i == cur
		local done = i < cur
		kids["d" .. i] = e("Frame", {
			AnchorPoint = Vector2.new(0.5, 0.5),
			Position = UDim2.fromOffset(x, 0),
			Size = if isCur then UDim2.fromOffset(36, 36) else UDim2.fromOffset(20, 20),
			BackgroundColor3 = if isCur then T.hex("#4AB4FF") elseif done then T.C.positive else T.hex("#1A2030"),
			BorderSizePixel = 0,
		}, {
			C = e("UICorner", { CornerRadius = UDim.new(0.5, 0) }),
			S = if isCur then e("UIStroke", { Color = Color3.new(1, 1, 1), Thickness = 5 }) else nil,
			Glow = if isCur
				then e("ImageLabel", { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromScale(2.6, 2.6), BackgroundTransparency = 1, Image = T.Tex.glow, ImageColor3 = T.hex("#53C8FF"), ImageTransparency = 0.35, ZIndex = 0 })
				else nil,
		})
	end
	return e("Frame", { Position = UDim2.fromOffset(0, 319), Size = UDim2.fromOffset(p.width, 0), BackgroundTransparency = 1 }, kids)
end

local function Stat(p: { i: number, icon: string, label: string, value: string })
	return e("Frame", { Position = UDim2.fromOffset(38 + (p.i - 1) * 327, 0), Size = UDim2.fromOffset(300, L.ptStatsH), BackgroundTransparency = 1 }, {
		I = e("ImageLabel", { AnchorPoint = Vector2.new(0, 0.5), Position = UDim2.fromOffset(0, L.ptStatsH / 2 - 2), Size = UDim2.fromOffset(70, 70), BackgroundTransparency = 1, Image = p.icon }),
		L = e(Txt.T, { text = p.label, size = FS.statLabel, font = T.Font.ExtraBold, color = T.hex("#DDE3EE"), anchor = Vector2.new(0, 0.5), position = UDim2.fromOffset(86, 54), align = Enum.TextXAlignment.Left }),
		V = e(Txt.T, { text = p.value, size = FS.statValue, stroke = 2, anchor = Vector2.new(0, 0.5), position = UDim2.fromOffset(84, 95), align = Enum.TextXAlignment.Left }),
	})
end

local function short(sec: number): string
	sec = math.max(0, math.floor(sec))
	local h, m = sec // 3600, (sec // 60) % 60
	if h > 0 then
		return if m > 0 then `{h}h {m}m` else `{h}h`
	end
	return `{m}m`
end

export type Props = { pt: { today: number, week: number, month: number, total: number }, claimed: { [string]: boolean }, width: number, onClaim: (id: string, slot: GuiObject?) -> () }

function PlaytimeTab.Component(p: Props)
	local today = p.pt.today
	local nextM = nil
	for _, m in QuestConfig.Playtime do
		if today < m.min * 60 then
			nextM = m
			break
		end
	end
	local cards: { [string]: any } = {}
	for i, m in QuestConfig.Playtime do
		cards["c" .. i] = e(Card, {
			i = i,
			m = m,
			today = today,
			claimed = p.claimed[tostring(i)] == true,
			onClaim = function(slot)
				p.onClaim(tostring(i), slot)
			end,
		})
	end
	return e("Frame", { Size = UDim2.fromOffset(p.width, L.ptPanelH + L.ptGap + L.ptStatsH), BackgroundTransparency = 1 }, {
		Panel = e("Frame", { Size = UDim2.fromOffset(p.width, L.ptPanelH), BackgroundColor3 = Color3.new(1, 1, 1), BorderSizePixel = 0 }, {
			C = e("UICorner", { CornerRadius = UDim.new(0, T.R.panel) }),
			G = e("UIGradient", { Rotation = 90, Color = ColorSequence.new(T.hex("#22406E"), T.hex("#14203A")) }),
			Label = e(Txt.T, { text = TX.playedToday, size = FS.ptLabel, color = T.hex("#DDE3EE"), anchor = Vector2.new(0, 0.5), position = UDim2.fromOffset(37, 41), align = Enum.TextXAlignment.Left }),
			Value = e(Txt.T, { text = Txt.mmss(today), size = FS.ptValue, stroke = 2, anchor = Vector2.new(0, 0.5), position = UDim2.fromOffset(206, 41), align = Enum.TextXAlignment.Left }),
			Next = e(Txt.T, {
				text = if nextM then string.format(TX.next, rewardLabel(nextM.reward), Txt.mmss(nextM.min * 60 - today)) else TX.allClaimed,
				size = FS.ptNext,
				color = T.C.hint,
				anchor = Vector2.new(1, 0.5),
				position = UDim2.fromOffset(p.width - 34, 41),
				align = Enum.TextXAlignment.Right,
			}),
			Cards = e(React.Fragment, nil, cards),
			Track = e(Track, { today = today, width = p.width }),
		}),
		Stats = e("Frame", { Position = UDim2.fromOffset(0, L.ptPanelH + L.ptGap), Size = UDim2.fromOffset(p.width, L.ptStatsH), BackgroundColor3 = Color3.new(1, 1, 1), BorderSizePixel = 0 }, {
			C = e("UICorner", { CornerRadius = UDim.new(0, T.R.panel) }),
			G = e("UIGradient", { Color = ColorSequence.new(T.hex("#22406E"), T.hex("#161A24")) }),
			A = e(Stat, { i = 1, icon = T.Icon.clock, label = TX.today, value = short(today) }),
			B = e(Stat, { i = 2, icon = T.Icon.lightning, label = TX.week, value = short(p.pt.week) }),
			Cc = e(Stat, { i = 3, icon = T.Icon.trophy, label = TX.month, value = short(p.pt.month) }),
			D = e(Stat, { i = 4, icon = T.Icon.gamepad, label = TX.allTime, value = short(p.pt.total) }),
		}),
	})
end

PlaytimeTab.HEIGHT = L.ptPanelH + L.ptGap + L.ptStatsH

return PlaytimeTab
