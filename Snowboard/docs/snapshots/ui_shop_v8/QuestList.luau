--!nonstrict
-- QuestList (progression 11.11, GDD «Решения Daniil 11.11 12:06» п.1): список заданий справа по центру экрана.
--   Лобби (compact = false): REWARDS-плашка (награды за время: таймер / CLAIM!) → заголовок QUESTS + «new in hh:mm:ss» →
--     строки: иконка (кружок цвета вида: Daily лёд, Weekly золото, Chain зелёный), текст, полоска прогресса «3 / 5»,
--     награда справа ($ / кейс). Выполненные — зелёные «DONE», внизу.
--   Заезд (compact = true): только 3 невыполненные строки, ниже и уже, полупрозрачно, без заголовка и плашки.
-- Только отображение. Props: quests ({Quest из net.zap}), compact, dayEndsAt, weekEndsAt, now (os.time), playtime
--   ({ label, ready }? — плашка REWARDS), onRewards (нажатие плашки), width, dense (телефон: строки 52 px, чтобы 5 строк влезли по высоте), scale (UIScale).
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local React = require(ReplicatedStorage:WaitForChild("Packages").React)
local ui = script.Parent.Parent
local Theme = require(ui.Theme)
local Style = require(ui.util.Style)
local StrokeText = require(ui.components.StrokeText)
local Plate = require(ui.components.Plate)
local FadeIn = require(ui.components.FadeIn)
local useFx = require(ui.hooks.useFx)

local e = React.createElement
local H = Theme.Hud
local P = Theme.Ride
local rgb = Color3.fromRGB

local KIND = {
	Daily = { look = H.Ice, tag = nil },
	Weekly = { look = H.Gold, tag = "WEEKLY" },
	Chain = { look = H.Green, tag = "CHALLENGE" },
}
local CASE_NAME = { Gear = "GEAR CASE", Style = "STYLE CASE" }

local function hms(sec: number): string
	sec = math.max(0, math.floor(sec))
	local h, m = sec // 3600, (sec % 3600) // 60
	if h >= 24 then
		return ("%dd %dh"):format(h // 24, h % 24)
	end
	return ("%d:%02d:%02d"):format(h, m, sec % 60)
end

-- размер шрифта, при котором строка влезает в ширину (без переноса и обрезки)
local function fit(text: string, size: number, width: number, min: number): number
	while size > min and Style.TextWidth(text, size) > width do
		size -= 1
	end
	return size
end

local function num(v: number): string
	if v ~= math.floor(v) then
		return ("%.1f"):format(v)
	end
	return Style.Commas(v)
end

local function Row(props)
	local q = props.q
	local c = props.compact
	local k = KIND[q.kind] or KIND.Daily
	local dense = props.dense == true
	local w, h = props.width, if c then 44 elseif dense then 52 else 62
	local frac = if q.goal > 0 then math.clamp(q.progress / q.goal, 0, 1) else 0
	local done = q.done
	local icon = Theme.Img[q.icon] or Theme.Img.Star
	local reward = if q.caseId ~= "" then (CASE_NAME[q.caseId] or "CASE") else "$" .. Style.Commas(q.cash)
	local textSize = if c then 16 else 18
	local iconD = if c then 30 elseif dense then 36 else 42
	local rewardW = if c then 0 else 86
	local textX = iconD + (if c then 12 else 16)
	local countText = if done then "DONE" else num(q.progress) .. "/" .. num(q.goal)
	return e(Plate, {
		size = UDim2.fromOffset(w, h),
		layoutOrder = props.order,
		fill = if done then H.Green.fill else H.Dark.fill,
		edge = if done then H.Green.edge else P.Ink,
		thickness = if c then 1.5 else 2.5,
		corner = if c then 10 else 14,
		dots = if c then false else 120,
		bgT = props.bgT or 0,
	}, {
		Icon = e(Plate, {
			size = UDim2.fromOffset(iconD, iconD),
			position = UDim2.new(0, if c then 6 else 8, 0.5, 0),
			anchor = Vector2.new(0, 0.5),
			fill = k.look.fill,
			edge = k.look.edge,
			thickness = 2,
			corner = iconD // 2,
			dots = false,
			bgT = props.bgT or 0,
			zIndex = 3,
		}, {
			Img = e("ImageLabel", {
				Image = icon,
				BackgroundTransparency = 1,
				Size = UDim2.fromScale(0.72, 0.72),
				Position = UDim2.fromScale(0.5, 0.5),
				AnchorPoint = Vector2.new(0.5, 0.5),
				ScaleType = Enum.ScaleType.Fit,
				ZIndex = 4,
			}),
		}),
		Tag = (not c and k.tag) and e(StrokeText, {
			text = k.tag,
			textSize = 13,
			thickness = 1.5,
			color = k.look.fill[2],
			xAlign = Enum.TextXAlignment.Left,
			size = UDim2.fromOffset(120, 14),
			position = UDim2.fromOffset(textX, 2),
			zIndex = 4,
		}) or nil,
		Text = e(StrokeText, {
			text = q.text,
			textSize = fit(q.text, textSize, w - (textX + rewardW + 12), 11),
			thickness = 2,
			xAlign = Enum.TextXAlignment.Left,
			size = UDim2.new(1, -(textX + rewardW + 8), 0, textSize + 4),
			position = UDim2.fromOffset(textX, if c then 3 else (if k.tag then 14 else 8)),
			zIndex = 4,
		}),
		Bar = e("Frame", {
			Size = UDim2.new(1, -(textX + rewardW + (if c then 44 else 64)), 0, if c then 7 else 9),
			Position = UDim2.new(0, textX, 1, if c then -10 else -14),
			AnchorPoint = Vector2.new(0, 1),
			BackgroundColor3 = P.Panel,
			BackgroundTransparency = math.min(0.8, (props.bgT or 0) + 0.2),
			ZIndex = 4,
		}, {
			C = e("UICorner", { CornerRadius = UDim.new(1, 0) }),
			Fill = e("Frame", {
				Size = UDim2.fromScale(math.max(frac, 0.04), 1),
				BackgroundColor3 = if done then rgb(150, 255, 120) else P.Accent,
				BorderSizePixel = 0,
				ZIndex = 5,
			}, { C = e("UICorner", { CornerRadius = UDim.new(1, 0) }) }),
		}),
		Count = e(StrokeText, {
			text = countText,
			textSize = fit(countText, if c then 14 else 16, if c then 40 else 58, 9),
			thickness = 1.5,
			color = if done then rgb(220, 255, 200) else P.Muted,
			xAlign = Enum.TextXAlignment.Right,
			size = UDim2.fromOffset(if c then 40 else 58, 18),
			position = UDim2.new(1, -(rewardW + 6), 1, if c then -2 else -6),
			anchor = Vector2.new(1, 1),
			zIndex = 4,
		}),
		Reward = not c and e(StrokeText, {
			text = reward,
			textSize = if q.caseId ~= "" then 15 else 20,
			thickness = 2,
			scaled = true,
			wrapped = q.caseId ~= "",
			gradient = q.caseId == "" and Theme.Seq(H.Money.grad) or nil,
			stroke = if q.caseId == "" then H.Money.stroke else P.Ink,
			color = if q.caseId ~= "" then H.Gold.fill[2] else nil,
			size = UDim2.fromOffset(rewardW - 8, h - 12),
			position = UDim2.new(1, -8, 0.5, 0),
			anchor = Vector2.new(1, 0.5),
			zIndex = 4,
		}) or nil,
	})
end

local function RewardsPill(props)
	local pt = props.playtime
	local pulse = useFx.pulse(1, 1.06, 1.2)
	return e(Plate, {
		size = UDim2.fromOffset(props.width, 54),
		layoutOrder = 0,
		fill = if pt.ready then H.Gold.fill else Theme.Windows.Rewards.Pill,
		edge = if pt.ready then H.Gold.edge else Theme.Windows.Rewards.Edge,
		thickness = 3,
		corner = 16,
		dots = 120,
		shine = pt.ready,
		scale = if pt.ready then pulse else nil,
		onActivated = props.onRewards,
	}, {
		Icon = e("ImageLabel", {
			Image = Theme.Img.Gift,
			BackgroundTransparency = 1,
			Size = UDim2.fromOffset(44, 44),
			Position = UDim2.new(0, 8, 0.5, 0),
			AnchorPoint = Vector2.new(0, 0.5),
			ScaleType = Enum.ScaleType.Fit,
			ZIndex = 4,
		}),
		Title = e(StrokeText, {
			text = "FREE REWARDS",
			textSize = 20,
			thickness = 2,
			xAlign = Enum.TextXAlignment.Left,
			size = UDim2.new(1, -160, 0, 24),
			position = UDim2.new(0, 60, 0.5, 0),
			anchor = Vector2.new(0, 0.5),
			zIndex = 4,
		}),
		State = e(StrokeText, {
			text = pt.label,
			textSize = 22,
			thickness = 2,
			stroke = if pt.ready then H.Gold.edge else Theme.Color.Ink,
			xAlign = Enum.TextXAlignment.Right,
			size = UDim2.fromOffset(110, 26),
			position = UDim2.new(1, -12, 0.5, 0),
			anchor = Vector2.new(1, 0.5),
			zIndex = 4,
		}),
		Badge = (pt.count or 0) > 0 and e(Plate, {
			size = UDim2.fromOffset(28, 28),
			position = UDim2.new(0, 40, 0, -6),
			fill = H.Badge.fill,
			edge = H.Badge.edge,
			thickness = 2,
			corner = 14,
			dots = false,
			zIndex = 6,
		}, {
			N = e(StrokeText, { text = tostring(pt.count), textSize = 18, thickness = 1.5, zIndex = 7 }),
		}) or nil,
	})
end

local function sorted(quests, compact)
	local list = {}
	for i, q in quests or {} do
		if not (compact and q.done) then
			table.insert(list, { q = q, i = i })
		end
	end
	table.sort(list, function(a, b)
		if a.q.done ~= b.q.done then
			return not a.q.done
		end
		return a.i < b.i
	end)
	return list
end

local function QuestList(props)
	local compact = props.compact == true
	local width = props.width or (if compact then 250 else 340)
	local kids = {
		List = e("UIListLayout", {
			Padding = UDim.new(0, if compact then 5 else 8),
			SortOrder = Enum.SortOrder.LayoutOrder,
			HorizontalAlignment = Enum.HorizontalAlignment.Right,
		}),
	}
	if not compact and props.playtime then
		kids.Rewards = e(RewardsPill, { width = width, playtime = props.playtime, onRewards = props.onRewards })
	end
	if not compact then
		local now = props.now or os.time()
		kids.Header = e("Frame", { Size = UDim2.fromOffset(width, 30), BackgroundTransparency = 1, LayoutOrder = 1 }, {
			Title = e(StrokeText, {
				text = "QUESTS",
				textSize = 26,
				thickness = 2.5,
				color = P.Accent,
				xAlign = Enum.TextXAlignment.Left,
				size = UDim2.new(0.5, 0, 1, 0),
			}),
			Reset = props.dayEndsAt and e(StrokeText, {
				text = "new in " .. hms(props.dayEndsAt - now),
				textSize = 16,
				thickness = 1.5,
				color = P.Muted,
				xAlign = Enum.TextXAlignment.Right,
				size = UDim2.new(0.5, 0, 1, 0),
				position = UDim2.fromScale(0.5, 0),
			}) or nil,
		})
	end
	local rows = sorted(props.quests, compact)
	if #rows == 0 and props.quests and not compact then
		kids.Empty = e(StrokeText, { text = "All done - new quests tomorrow!", textSize = 18, thickness = 2, size = UDim2.fromOffset(width, 30), layoutOrder = 2 })
	end
	for n, r in rows do
		if compact and n > (props.maxRows or 3) then
			break
		end
		kids["Q" .. r.q.id] = e(Row, { q = r.q, compact = compact, dense = props.dense, width = width, order = 10 + n, bgT = if compact then 0.45 else 0.08 })
	end
	kids.Scale = props.scale and e("UIScale", { Scale = props.scale }) or nil
	return e("Frame", {
		Size = UDim2.fromOffset(width, 0),
		AutomaticSize = Enum.AutomaticSize.Y,
		Position = props.position,
		AnchorPoint = props.anchor,
		BackgroundTransparency = 1,
	}, kids)
end

return QuestList
