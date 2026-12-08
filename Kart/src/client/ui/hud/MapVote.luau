--!nonstrict
-- MapVote (coder flow 07.11, React foundation; the ui agent polishes the look): the map vote panel of the lobby —
-- shown in the Lobby phase above PLAY. 3 cards (preview, map name, vote counter); my vote gets the gold rim; a
-- press sends Zap VoteMap(i) (pressing another card moves the vote). Header: "VOTE FOR THE MAP" + seconds to start.
-- Data (server truth, read only): ReplicatedStorage.MapVote — attributes Open, EndsAt; Option1..3 (Map, Display,
-- Image, Votes); Player attribute VotedMap. Props: mock ({ options = { {display, image, votes} }, voted, left }) for stories.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local React = require(ReplicatedStorage:WaitForChild("Packages").React)
local ui = script.Parent.Parent
local FxClock = require(ui.util.FxClock)
local StrokeText = require(ui.components.StrokeText)
local Plate = require(ui.components.Plate)
local S = require(script.Parent.HudStyle)

local e = React.createElement

local CARD = Vector2.new(210, 178)
local GAP = 18

local function read()
	local f = ReplicatedStorage:FindFirstChild("MapVote")
	local out = { open = false, options = {}, left = 0, voted = 0 }
	if not f then
		return out, "none"
	end
	out.open = f:GetAttribute("Open") == true
	out.left = math.max(0, math.ceil((f:GetAttribute("EndsAt") or 0) - workspace:GetServerTimeNow()))
	local p = Players.LocalPlayer
	out.voted = p and p:GetAttribute("VotedMap") or 0
	local key = { tostring(out.open), out.left, out.voted }
	for i = 1, 3 do
		local o = f:FindFirstChild("Option" .. i)
		local map = o and o:GetAttribute("Map") or ""
		if map ~= "" then
			out.options[i] = { map = map, display = o:GetAttribute("Display") or map, image = o:GetAttribute("Image") or "",
				votes = o:GetAttribute("Votes") or 0 }
			table.insert(key, map .. ":" .. out.options[i].votes)
		end
	end
	return out, table.concat(key, "|")
end

local function useVote(mock)
	local st, setSt = React.useState(function()
		return mock or (read())
	end)
	React.useEffect(function()
		if mock then
			return nil
		end
		local acc, last = 0, ""
		return FxClock.add(function(_, dt)
			acc += dt
			if acc < 0.2 then
				return
			end
			acc = 0
			local s, k = read()
			if k ~= last then
				last = k
				setSt(s)
			end
		end)
	end, { mock })
	return st
end

local function Card(props)
	local o, i = props.option, props.index
	local mine = props.mine
	return e(Plate, {
		name = "Map" .. i,
		size = UDim2.fromOffset(CARD.X, CARD.Y),
		position = UDim2.fromOffset((i - 1) * (CARD.X + GAP) + CARD.X / 2, CARD.Y / 2),
		anchor = Vector2.new(0.5, 0.5),
		fill = mine and S.Gold.fill or S.Dark.fill,
		edge = mine and S.Gold.edge or S.Ink,
		thickness = mine and 5 or 3,
		corner = 16,
		dots = 120,
		onActivated = props.onVote,
	}, {
		Preview = o.image ~= "" and e("ImageLabel", {
			Image = o.image,
			BackgroundTransparency = 1,
			ScaleType = Enum.ScaleType.Crop,
			Size = UDim2.new(1, -16, 0, 104),
			Position = UDim2.fromOffset(8, 8),
			ZIndex = 3,
		}, { Corner = e("UICorner", { CornerRadius = UDim.new(0, 12) }) }) or e("Frame", { -- NEED_IMG_MapPreview
			Name = "NEED_IMG_MapPreview",
			BackgroundColor3 = Color3.new(1, 1, 1),
			BackgroundTransparency = 0.75,
			Size = UDim2.new(1, -16, 0, 104),
			Position = UDim2.fromOffset(8, 8),
			ZIndex = 3,
		}, {
			Corner = e("UICorner", { CornerRadius = UDim.new(0, 12) }),
			Q = e(StrokeText, { text = "?", textSize = 56, thickness = 3, zIndex = 4 }),
		}),
		Name = e(StrokeText, {
			text = o.display,
			textSize = 28,
			scaled = true,
			thickness = 3,
			size = UDim2.new(1, -60, 0, 40),
			position = UDim2.fromOffset(8, 124),
			xAlign = Enum.TextXAlignment.Left,
			zIndex = 4,
		}),
		Votes = e(Plate, {
			name = "Votes",
			size = UDim2.fromOffset(46, 40),
			position = UDim2.new(1, -54, 0, 124),
			fill = S.Green.fill,
			edge = S.Green.edge,
			thickness = 3,
			corner = 12,
			dots = false,
			zIndex = 5,
		}, {
			N = e(StrokeText, { text = tostring(o.votes), textSize = 28, thickness = 2.5, stroke = S.Green.text, zIndex = 3 }),
		}),
	})
end

local function MapVote(props)
	local st = useVote(props.mock)
	local n = 0
	local cards = {}
	for i = 1, 3 do
		local o = st.options[i]
		if o then
			n = i
			cards["Map" .. i] = e(Card, {
				option = o,
				index = i,
				mine = st.voted == i,
				onVote = function()
					if props.mock then
						print("[MapVote] vote (story)", i)
						return
					end
					local Net = require(ui.Parent:WaitForChild("net"):WaitForChild("NetClient"))
					Net.VoteMap.Fire(i)
				end,
			})
		end
	end
	if n == 0 or (not props.mock and not st.open) then
		return nil
	end
	local w = n * CARD.X + (n - 1) * GAP
	return e("Frame", {
		Name = "MapVote",
		Size = UDim2.fromOffset(w, CARD.Y + 52),
		Position = UDim2.new(0.5, 0, 0, 566),
		AnchorPoint = Vector2.new(0.5, 0),
		BackgroundTransparency = 1,
	}, {
		Title = e(StrokeText, {
			text = ("VOTE FOR THE MAP  ·  %d"):format(st.left),
			textSize = 34,
			thickness = 3,
			size = UDim2.new(1, 0, 0, 42),
			zIndex = 4,
		}),
		Cards = e("Frame", {
			Size = UDim2.fromOffset(w, CARD.Y),
			Position = UDim2.fromOffset(0, 52),
			BackgroundTransparency = 1,
		}, cards),
	})
end

return MapVote
