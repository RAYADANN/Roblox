--!nonstrict
-- Board (ui-hud 07.11, React version of Hud/Board): top centre — match timer, ranking row #1–#8 (head-shot / bot
-- initial, place, kills; my portrait gets a blue rim; places 1–3 look like all the others — Daniil 06.11), crown on
-- the KING (BossKart) and the KING plate under the row. Same in the lobby and in the match (Daniil 05.11).
-- Props: snap (useMatch), visible. The timer has its own FxClock job and re-renders once a second.
-- Height under it: 162 design px (row) / 208 (with the KING plate) — HudRoot puts the narrow-screen feed there.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local React = require(ReplicatedStorage:WaitForChild("Packages").React)
local ui = script.Parent.Parent
local World = require(ui.Parent:WaitForChild("Hud"):WaitForChild("World"))
local FxClock = require(ui.util.FxClock)
local useTween = require(ui.hooks.useTween)
local StrokeText = require(ui.components.StrokeText)
local Plate = require(ui.components.Plate)
local Avatar = require(script.Parent.Avatar)
local S = require(script.Parent.HudStyle)

local e = React.createElement

local SLOT_W, GAP, TILE = 64, 8, 60
local ROW_W = SLOT_W * 8 + GAP * 7 -- 568
local ROW_Y, ROW_H = 60, 90
local PLATE_Y, PLATE_H = 156, 36
local MATCH_TIME = 300

local function fmt(sec: number): string
	return ("%02d:%02d"):format(sec // 60, sec % 60)
end

local function secondsLeft(): (number, boolean)
	local phase = World.Attr("MatchPhase") or World.Attr("RoundPhase")
	local endsAt = World.Attr("MatchEndsAt") or World.Attr("RoundEndsAt")
	local left = MATCH_TIME
	if phase == "Play" and endsAt then
		left = endsAt - workspace:GetServerTimeNow()
	elseif phase == "Podium" then
		left = 0
	end
	local sec = math.max(0, math.ceil(left))
	return sec, phase == "Play" and sec <= 30
end

local function Timer()
	local st, setSt = React.useState(function()
		local s, h = secondsLeft()
		return { sec = s, hot = h }
	end)
	local pop, animPop = useTween(1)
	React.useEffect(function()
		local last = st.sec
		return FxClock.add(function()
			local s, h = secondsLeft()
			if s ~= last then
				last = s
				setSt({ sec = s, hot = h })
				if h and s > 0 then
					animPop(1, 0.25, Enum.EasingStyle.Back, nil, s <= 10 and 1.18 or 1.07)
				end
			end
		end)
	end, {})
	local look = st.hot and S.Red or S.Dark
	return e(Plate, {
		name = "Timer",
		size = UDim2.fromOffset(150, 50),
		position = UDim2.new(0.5, 0, 0, 0),
		anchor = Vector2.new(0.5, 0),
		fill = look.fill,
		edge = st.hot and look.edge or S.Dark.edge,
		edgeT = st.hot and 0 or S.Dark.edgeT,
		thickness = 2.5,
		corner = 14,
		dots = 100,
		scale = pop,
	}, {
		Label = e(StrokeText, { text = fmt(st.sec), textSize = 36, thickness = 3, zIndex = 3 }),
	})
end

local function Slot(props)
	local d = props.d
	local x = (props.index - 1) * (SLOT_W + GAP)
	local xb, animX = useTween(x)
	local kpop, animK = useTween(1)
	local first = React.useRef(true)
	React.useEffect(function()
		if first.current then
			first.current = false
			return
		end
		animX(x, 0.3, Enum.EasingStyle.Back)
	end, { x })
	local firstK = React.useRef(true)
	React.useEffect(function()
		if firstK.current then
			firstK.current = false
			return
		end
		animK(1, 0.3, Enum.EasingStyle.Back, nil, 1.5)
	end, { d.kills })
	return e("Frame", {
		Size = UDim2.fromOffset(SLOT_W, ROW_H),
		Position = xb:map(function(v)
			return UDim2.fromOffset(v, 0)
		end),
		BackgroundTransparency = 1,
	}, {
		Tile = e(Plate, {
			size = UDim2.fromOffset(TILE, TILE),
			position = UDim2.new(0.5, 0, 0, 14),
			anchor = Vector2.new(0.5, 0),
			fill = S.Dark.fill,
			edge = props.isMe and S.Me or S.Ink,
			thickness = props.isMe and 4 or 2.5,
			corner = 12,
			dots = 80,
		}, {
			Av = e(Avatar, { name = d.name, display = d.display, color = d.color, face = d.face, size = 50, zIndex = 3 }),
		}),
		Place = e(StrokeText, {
			text = "#" .. props.index,
			textSize = 20,
			thickness = 2,
			size = UDim2.fromOffset(40, 22),
			position = UDim2.fromOffset(-4, 2),
			xAlign = Enum.TextXAlignment.Left,
			zIndex = 6,
		}),
		Kills = e(StrokeText, {
			text = tostring(d.kills),
			textSize = 26,
			thickness = 2.5,
			size = UDim2.fromOffset(40, 26),
			position = UDim2.new(1, 2, 0, 60),
			anchor = Vector2.new(1, 0),
			xAlign = Enum.TextXAlignment.Right,
			zIndex = 6,
		}),
		Crown = props.isBoss and e("ImageLabel", {
			Image = S.Img.Crown,
			ImageColor3 = Color3.fromRGB(255, 212, 38),
			BackgroundTransparency = 1,
			Size = UDim2.fromOffset(34, 34),
			Position = UDim2.new(0.5, 14, 0, -14),
			AnchorPoint = Vector2.new(0.5, 0),
			Rotation = 14,
			ZIndex = 7,
		}) or nil,
		Pop = e("UIScale", { Scale = kpop:map(function(v)
			return 1 + (v - 1) * 0.15
		end) }),
	})
end

local function KingPlate(props)
	local pop, anim = useTween(1)
	React.useEffect(function()
		anim(1, 0.32, Enum.EasingStyle.Back, nil, 0.6)
	end, { props.text })
	return e(Plate, {
		name = "King",
		size = UDim2.fromOffset(10 + 26 + 6 + S.TextWidth(props.text, 20) + 16, PLATE_H),
		position = UDim2.new(0.5, 0, 0, PLATE_Y),
		anchor = Vector2.new(0.5, 0),
		fill = S.Gold.fill,
		edge = S.Gold.edge,
		thickness = 2.5,
		corner = 12,
		dots = 80,
		shine = true,
		scale = pop,
	}, {
		Pad = e("UIPadding", { PaddingLeft = UDim.new(0, 10), PaddingRight = UDim.new(0, 14) }),
		List = e("UIListLayout", {
			FillDirection = Enum.FillDirection.Horizontal,
			VerticalAlignment = Enum.VerticalAlignment.Center,
			SortOrder = Enum.SortOrder.LayoutOrder,
			Padding = UDim.new(0, 6),
		}),
		Crown = e("ImageLabel", {
			Image = S.Img.Crown,
			BackgroundTransparency = 1,
			Size = UDim2.fromOffset(26, 26),
			LayoutOrder = 0,
			ZIndex = 3,
		}),
		Text = e(StrokeText, {
			text = props.text,
			textSize = 20,
			thickness = 2,
			stroke = S.Gold.edge,
			size = UDim2.fromOffset(S.TextWidth(props.text, 20) + 4, PLATE_H),
			layoutOrder = 1,
			zIndex = 3,
		}),
	})
end

local function Board(props)
	local snap = props.snap
	local n = math.min(8, #snap.karts)
	local slots = {}
	for i = 1, n do
		local d = snap.karts[i]
		slots[d.name] = e(Slot, { d = d, index = i, isMe = d.name == snap.me, isBoss = snap.boss == d.name })
	end
	local king = nil
	if snap.boss then
		local bk
		for _, d in snap.karts do
			if d.name == snap.boss then
				bk = d
			end
		end
		if bk then
			king = snap.boss == snap.me and "YOU ARE THE KING!" or ("KING: " .. bk.display)
		end
	end
	return e("Frame", {
		Name = "Top",
		Size = UDim2.fromOffset(ROW_W, PLATE_Y + PLATE_H + 8),
		Position = UDim2.new(0.5, 0, 0, 8),
		AnchorPoint = Vector2.new(0.5, 0),
		BackgroundTransparency = 1,
		Visible = props.visible ~= false,
	}, {
		Timer = e(Timer),
		Rank = e("Frame", {
			Size = UDim2.fromOffset(ROW_W, ROW_H),
			Position = UDim2.fromOffset((ROW_W - (n * SLOT_W + math.max(0, n - 1) * GAP)) / 2, ROW_Y),
			BackgroundTransparency = 1,
		}, slots),
		King = king and e(KingPlate, { text = king }) or nil,
	})
end

return Board
