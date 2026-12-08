--!nonstrict
-- Feed (client, ui): kill feed top-right — «убийца [иконка карточки] жертва», newest on top, 5 rows, 6 s life.
-- Accepts a table { Killer = kartName, Victim = kartName, Card = cardId } (v2, wanted from coder-combat) or the
-- v1 string "A → B (Item)".
local Theme = require(script.Parent.Theme)
local Ui = require(script.Parent.Ui)
local Icons = require(script.Parent.Icons)

local Feed = {}
local box
local MAX_ROWS = 5
local LIFE = 6
local ROW_H = 38
Feed.Width = 380

function Feed.Build(root: Frame)
	box = Ui.Frame(root, "Feed", UDim2.fromOffset(Feed.Width, MAX_ROWS * (ROW_H + 6)), UDim2.new(1, -16, 0, 64), nil, 1)
	box.AnchorPoint = Vector2.new(1, 0)
	local l = Instance.new("UIListLayout")
	l.HorizontalAlignment = Enum.HorizontalAlignment.Right
	l.SortOrder = Enum.SortOrder.LayoutOrder
	l.Padding = UDim.new(0, 6)
	l.Parent = box
end

function Feed.Place(pos: UDim2, rows: number)
	box.Position = pos
	MAX_ROWS = rows
end

local function kartInfo(name: string?)
	local karts = workspace:FindFirstChild("Karts")
	local k = name and karts and karts:FindFirstChild(name)
	local display = k and (k:GetAttribute("DisplayName") or k.Name) or (name or "?")
	local col = k and k:GetAttribute("Color")
	return tostring(display), typeof(col) == "Color3" and col or Theme.White
end

local function nameLabel(parent, text, color, order)
	local t = Ui.Text(parent, "N" .. order, text, UDim2.fromOffset(0, ROW_H), UDim2.new(), color, Theme.Size.Small)
	t.AutomaticSize = Enum.AutomaticSize.X
	t.LayoutOrder = order
	return t
end

-- data: table or string; me = my kart name
function Feed.Push(data, me: string?)
	local killer, victim, card
	if type(data) == "table" then
		killer, victim, card = data.Killer or data.Attacker, data.Victim, data.Card or data.Item
	elseif type(data) == "string" then
		local a, b = data:match("^(.-)%s*→%s*(.-)%s*%(")
		local c = data:match("%((.-)%)%s*$")
		if a then
			killer, victim, card = a, b, c
		else
			killer, victim = nil, data
		end
	else
		return
	end
	local kName, kCol = kartInfo(killer)
	local vName, vCol = kartInfo(victim)
	if killer == nil then
		kName = ""
	end
	local mine = (killer and killer == me) or (victim and victim == me)

	local row = Ui.Frame(box, "Row", UDim2.fromOffset(0, ROW_H), UDim2.new(), Theme.Ink, mine and 0.15 or 0.45)
	row.AutomaticSize = Enum.AutomaticSize.X
	row.LayoutOrder = -math.floor(os.clock() * 1000)
	Ui.Round(row, 12)
	if mine then
		Ui.Stroke(row, 3, killer == me and Theme.Yellow or Theme.Red)
	end
	local pad = Instance.new("UIPadding")
	pad.PaddingLeft, pad.PaddingRight = UDim.new(0, 12), UDim.new(0, 12)
	pad.Parent = row
	local l = Instance.new("UIListLayout")
	l.FillDirection = Enum.FillDirection.Horizontal
	l.VerticalAlignment = Enum.VerticalAlignment.Center
	l.SortOrder = Enum.SortOrder.LayoutOrder
	l.Padding = UDim.new(0, 8)
	l.Parent = row

	if kName ~= "" then
		nameLabel(row, kName, killer == me and Theme.Yellow or kCol:Lerp(Theme.White, 0.45), 1)
	end
	local info = Theme.Card(card)
	local iconHolder = Ui.Circle(row, "IconBg", 34, UDim2.new(), info and info.Color or Theme.Muted, 0)
	iconHolder.LayoutOrder = 2
	Ui.Stroke(iconHolder, 2.5, Theme.Ink)
	if info then
		Icons.Card(iconHolder, "Icon", UDim2.fromScale(1.2, 1.2), UDim2.fromScale(-0.1, -0.1), card)
	else
		Ui.Text(iconHolder, "X", "✕", UDim2.fromScale(1, 1), UDim2.new(), Theme.White, Theme.Size.Small)
	end
	nameLabel(row, vName, victim == me and Theme.Red or vCol:Lerp(Theme.White, 0.45), 3)

	-- slide in from the right with a pop
	Ui.Pop(row, 1.25, 0.25)

	local rows = {}
	for _, r in box:GetChildren() do
		if r:IsA("Frame") then
			table.insert(rows, r)
		end
	end
	table.sort(rows, function(a, b)
		return a.LayoutOrder < b.LayoutOrder
	end)
	for k = MAX_ROWS + 1, #rows do
		rows[k]:Destroy()
	end
	task.delay(LIFE, function()
		if row.Parent then
			Ui.FadeGroup(row, 0.4, true)
		end
	end)
end

-- system line (e.g. «Время вышло!»): one muted row
function Feed.PushText(text: string)
	local row = Ui.Frame(box, "Row", UDim2.fromOffset(0, ROW_H), UDim2.new(), Theme.Ink, 0.45)
	row.AutomaticSize = Enum.AutomaticSize.X
	row.LayoutOrder = -math.floor(os.clock() * 1000)
	Ui.Round(row, 12)
	local pad = Instance.new("UIPadding")
	pad.PaddingLeft, pad.PaddingRight = UDim.new(0, 12), UDim.new(0, 12)
	pad.Parent = row
	local t = Ui.Text(row, "T", text, UDim2.fromOffset(0, ROW_H), UDim2.new(), Theme.Muted, Theme.Size.Tiny)
	t.AutomaticSize = Enum.AutomaticSize.X
	Ui.Pop(row, 1.2, 0.2)
	task.delay(LIFE, function()
		if row.Parent then
			Ui.FadeGroup(row, 0.4, true)
		end
	end)
end

return Feed
