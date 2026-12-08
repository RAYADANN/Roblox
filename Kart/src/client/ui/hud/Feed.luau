--!nonstrict
-- Feed (ui-hud 07.11, React version of Hud/Feed): kill feed top-right — «killer [weapon icon] victim», both names
-- white (Daniil 06.11), newest on top, 5 rows (3 on narrow screens), each lives 6 s and fades. My rows get a gold rim
-- (I knocked out) / red rim (I was knocked out). System lines (Hud.Feed("text")) — one muted row.
-- Events: HudBus "feed" (table { Killer, Victim, Card } or v1 string "A → B (Item)") and "text".
-- Props: position, anchor, maxRows.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local React = require(ReplicatedStorage:WaitForChild("Packages").React)
local ui = script.Parent.Parent
local Client = ui.Parent
local World = require(Client:WaitForChild("Hud"):WaitForChild("World"))
local HudTheme = require(Client.Hud:WaitForChild("Theme"))
local useTween = require(ui.hooks.useTween)
local StrokeText = require(ui.components.StrokeText)
local Plate = require(ui.components.Plate)
local HudBus = require(script.Parent.HudBus)
local CardIcon = require(script.Parent.CardIcon)
local S = require(script.Parent.HudStyle)

local e = React.createElement

local LIFE, FADE = 6, 0.4
local ROW_H = 32
local WIDTH = 300

local function display(name: string?): string
	local k = World.Kart(name)
	return tostring(k and (k:GetAttribute("DisplayName") or k.Name) or name or "?")
end

local function parse(data)
	local killer, victim, card
	if type(data) == "table" then
		killer, victim, card = data.Killer or data.Attacker, data.Victim, data.Card or data.Item
	elseif type(data) == "string" then
		local a, b = data:match("^(.-)%s*→%s*(.-)%s*%(")
		local c = data:match("%((.-)%)%s*$")
		if a then
			killer, victim, card = a, b, c
		else
			victim = data
		end
	end
	return killer, victim, card
end

local nextId = 0

local function Row(props)
	local r = props.row
	local fade, animFade = useTween(1)
	local pop, animPop = useTween(1.24)
	React.useEffect(function()
		animPop(1, 0.25, Enum.EasingStyle.Back)
		animFade(0, FADE, Enum.EasingStyle.Quad, Enum.EasingDirection.In, 1, LIFE - FADE)
	end, {})
	local info = r.card and HudTheme.Card(r.card)
	local rim = r.mine == "killer" and S.Gold.fill[2] or r.mine == "victim" and S.HotRed or nil
	local w = 20
	if r.text then
		w += S.TextWidth(r.text, 16)
	else
		w += (r.killer and S.TextWidth(r.killer, 18) + 6 or 0) + 26 + 6 + S.TextWidth(r.victim, 18)
	end
	w = math.min(w + 4, WIDTH)
	return e("CanvasGroup", {
		Size = UDim2.fromOffset(w + 6, ROW_H + 6),
		BackgroundTransparency = 1,
		LayoutOrder = r.order,
		GroupTransparency = fade:map(function(v)
			return 1 - v
		end),
	}, {
		Plate = e(Plate, {
			size = UDim2.fromOffset(w, ROW_H),
			position = UDim2.fromOffset(3, 3),
			fill = S.Dark.fill,
			bgT = r.text and 0.35 or (r.mine and 0.05 or S.DarkT),
			edge = rim or S.Dark.edge,
			edgeT = rim and 0 or S.Dark.edgeT,
			thickness = rim and 2.5 or 1.5,
			corner = 10,
			dots = 70,
			scale = pop,
		}, {
			Pad = e("UIPadding", { PaddingLeft = UDim.new(0, 10), PaddingRight = UDim.new(0, 10) }),
			List = e("UIListLayout", {
				FillDirection = Enum.FillDirection.Horizontal,
				VerticalAlignment = Enum.VerticalAlignment.Center,
				SortOrder = Enum.SortOrder.LayoutOrder,
				Padding = UDim.new(0, 6),
			}),
			Text = r.text and e(StrokeText, {
				text = r.text, textSize = 16, color = S.Muted, thickness = 1.5, autoX = true,
				size = UDim2.fromOffset(0, ROW_H), layoutOrder = 1, zIndex = 3,
			}) or nil,
			Killer = (not r.text and r.killer) and e(StrokeText, {
				text = r.killer, textSize = 18, thickness = 2, autoX = true,
				size = UDim2.fromOffset(0, ROW_H), layoutOrder = 1, zIndex = 3,
			}) or nil,
			Icon = not r.text and e(Plate, {
				size = UDim2.fromOffset(26, 26),
				fill = info and { info.Color:Lerp(Color3.new(1, 1, 1), 0.45), info.Color, info.Color:Lerp(Color3.new(), 0.3) } or S.Dark.fill,
				edge = S.Ink,
				thickness = 2,
				corner = 7,
				dots = false,
				layoutOrder = 2,
				zIndex = 3,
			}, {
				Model = info and e(CardIcon, {
					card = r.card, size = UDim2.fromScale(1.3, 1.3), position = UDim2.fromScale(0.5, 0.5),
					anchor = Vector2.new(0.5, 0.5), zIndex = 4,
				}) or e(StrokeText, { text = "X", textSize = 16, thickness = 1.5, zIndex = 4 }),
			}) or nil,
			Victim = not r.text and e(StrokeText, {
				text = r.victim, textSize = 18, thickness = 2, autoX = true,
				size = UDim2.fromOffset(0, ROW_H), layoutOrder = 3, zIndex = 3,
			}) or nil,
		}),
	})
end

local function Feed(props)
	local rows, setRows = React.useState({})
	local maxRows = props.maxRows or 5

	React.useEffect(function()
		local alive = true
		local function add(row)
			nextId += 1
			row.id = nextId
			row.order = -nextId
			setRows(function(old)
				local n = { row }
				for i = 1, math.min(#old, maxRows - 1) do
					table.insert(n, old[i])
				end
				return n
			end)
			task.delay(LIFE, function()
				if alive then
					setRows(function(old)
						local n = {}
						for _, x in old do
							if x.id ~= row.id then
								table.insert(n, x)
							end
						end
						return n
					end)
				end
			end)
		end
		local stop = HudBus.on(function(kind, data)
			if kind == "feed" then
				local killer, victim, card = parse(data)
				if not victim then
					return
				end
				local me = World.MeName()
				add({
					killer = killer and display(killer) or nil,
					victim = display(victim),
					card = card,
					mine = (killer and killer == me) and "killer" or (victim == me) and "victim" or nil,
				})
			elseif kind == "text" and type(data) == "string" then
				add({ text = data })
			end
		end)
		return function()
			alive = false
			stop()
		end
	end, { maxRows })

	local children = {
		List = e("UIListLayout", {
			HorizontalAlignment = Enum.HorizontalAlignment.Right,
			SortOrder = Enum.SortOrder.LayoutOrder,
			Padding = UDim.new(0, 0),
		}),
	}
	for i, r in rows do
		if i <= maxRows then
			children["R" .. r.id] = e(Row, { row = r })
		end
	end
	return e("Frame", {
		Name = "Feed",
		Size = UDim2.fromOffset(WIDTH, maxRows * (ROW_H + 6)),
		Position = props.position,
		AnchorPoint = Vector2.new(1, 0),
		BackgroundTransparency = 1,
	}, children)
end

return Feed
