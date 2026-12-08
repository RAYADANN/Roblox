--!nonstrict
-- QuestToast (progression 11.11): всплывашка «QUEST COMPLETE!» — золотая плашка въезжает справа (Back), текст задания и
-- награда «+$600  +120 XP» (+ «+ GEAR CASE»), живёт 3 с, уезжает. Очередь: по одной (несколько заданий за заезд).
-- Только отображение. Props: queue ({Quest}) + onDone(id) — хост убирает показанную; position, anchor.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local React = require(ReplicatedStorage:WaitForChild("Packages").React)
local ui = script.Parent.Parent
local Theme = require(ui.Theme)
local Style = require(ui.util.Style)
local StrokeText = require(ui.components.StrokeText)
local Plate = require(ui.components.Plate)
local useTween = require(ui.hooks.useTween)

local e = React.createElement
local H = Theme.Hud
local W, HH = 400, 112
local LIFE = 3
local CASE_NAME = { Gear = "GEAR CASE", Style = "STYLE CASE" }

local function Card(props)
	local q = props.q
	local x, animX = useTween(1)
	React.useEffect(function()
		animX(0, 0.35, Enum.EasingStyle.Back, Enum.EasingDirection.Out, 1)
		local t1 = task.delay(LIFE, function()
			animX(1.2, 0.2, Enum.EasingStyle.Quad, Enum.EasingDirection.In)
		end)
		local t2 = task.delay(LIFE + 0.25, props.onDone)
		return function()
			pcall(task.cancel, t1)
			pcall(task.cancel, t2)
		end
	end, {})
	local reward = "+$" .. Style.Commas(q.cash) .. (if q.xp > 0 then "   +" .. Style.Commas(q.xp) .. " XP" else "")
	if q.caseId ~= "" then
		reward ..= "   + " .. (CASE_NAME[q.caseId] or "CASE")
	end
	return e("Frame", {
		Size = UDim2.fromOffset(W, HH),
		Position = x:map(function(v)
			return UDim2.fromOffset(v * (W + 40), 0)
		end),
		BackgroundTransparency = 1,
	}, {
		Plate = e(Plate, {
			size = UDim2.fromScale(1, 1),
			fill = H.Gold.fill,
			edge = H.Gold.edge,
			thickness = 3,
			corner = 18,
			dots = 120,
			shine = true,
		}, {
			Title = e(StrokeText, {
				text = if q.kind == "Weekly" then "WEEKLY COMPLETE!" elseif q.kind == "Chain" then "CHALLENGE COMPLETE!" else "QUEST COMPLETE!",
				textSize = 30,
				thickness = 3,
				stroke = H.Gold.edge,
				size = UDim2.new(1, -20, 0, 34),
				position = UDim2.fromOffset(10, 8),
				zIndex = 4,
			}),
			Text = e(StrokeText, {
				text = q.text,
				textSize = 18,
				thickness = 2,
				scaled = true,
				size = UDim2.new(1, -24, 0, 22),
				position = UDim2.fromOffset(12, 44),
				zIndex = 4,
			}),
			Reward = e(StrokeText, {
				text = reward,
				textSize = 26,
				thickness = 2.5,
				scaled = true,
				gradient = Theme.Seq(H.Money.grad),
				stroke = H.Money.stroke,
				size = UDim2.new(1, -24, 0, 30),
				position = UDim2.fromOffset(12, 72),
				zIndex = 4,
			}),
		}),
	})
end

local function QuestToast(props)
	local q = props.queue and props.queue[1]
	return e("Frame", {
		Size = UDim2.fromOffset(W, HH),
		Position = props.position,
		AnchorPoint = props.anchor,
		BackgroundTransparency = 1,
		ClipsDescendants = false,
	}, {
		[q and ("T" .. tostring(q.seq or q.id)) or "None"] = q and e(Card, {
			q = q,
			onDone = function()
				props.onDone(q)
			end,
		}) or nil,
	})
end

return QuestToast
