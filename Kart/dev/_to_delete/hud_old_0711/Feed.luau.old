--!nonstrict
-- Feed (client, ui): kill feed top-right — «убийца [иконка карточки] жертва» (both names white), newest on top, 5 rows, 6 s life.
-- Accepts a table { Killer = kartName, Victim = kartName, Card = cardId } (v2, wanted from coder-combat) or the
-- v1 string "A → B (Item)".
local Theme = require(script.Parent.Theme)
local Ui = require(script.Parent.Ui)
local Icons = require(script.Parent.Icons)
local World = require(script.Parent.World) -- workspace (game) or MockData (Hoarcekat story)

local Feed = {}
local AT = Theme.AT
local box
local MAX_ROWS = 5
local LIFE = 6
local ROW_H = 30
Feed.Width = 300

function Feed.Build(root: Frame)
	MAX_ROWS = 5
	box = Ui.Frame(root, "Feed", UDim2.fromOffset(Feed.Width, MAX_ROWS * (ROW_H + 6)), UDim2.new(1, -16, 0, 12), nil, 1)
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
	local k = World.Kart(name)
	local display = k and (k:GetAttribute("DisplayName") or k.Name) or (name or "?")
	local col = k and k:GetAttribute("Color")
	return tostring(display), typeof(col) == "Color3" and col or Theme.White
end

local function nameLabel(parent, text, color, order)
	local t = Ui.Label(parent, "N" .. order, text, UDim2.fromOffset(0, ROW_H), UDim2.new(), color, AT.Text.Tiny)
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
	local kName = kartInfo(killer)
	local vName = kartInfo(victim)
	if killer == nil then
		kName = ""
	end
	local mine = (killer and killer == me) or (victim and victim == me)

	-- Toast chip: bg3, radius 10, thin border; own rows get a gold (you knocked out) / red (you) border
	local row = Ui.Chip(box, "Row", UDim2.fromOffset(0, ROW_H), UDim2.new(), AT.Colors.bg3, mine and 0.05 or 0.25)
	row.AutomaticSize = Enum.AutomaticSize.X
	row.LayoutOrder = -math.floor(os.clock() * 1000)
	if mine then
		row.Border.Color = killer == me and AT.Colors.gold or AT.Hud.saleRed
		row.Border.Thickness = AT.Stroke.thick
	end
	local pad = Instance.new("UIPadding")
	pad.PaddingLeft, pad.PaddingRight = UDim.new(0, 10), UDim.new(0, 10)
	pad.Parent = row
	local l = Instance.new("UIListLayout")
	l.FillDirection = Enum.FillDirection.Horizontal
	l.VerticalAlignment = Enum.VerticalAlignment.Center
	l.SortOrder = Enum.SortOrder.LayoutOrder
	l.Padding = UDim.new(0, 6)
	l.Parent = row

	-- ui-fix 06.11 (Daniil): killer (left) and victim (right) are plain white, the weapon icon sits between them
	if kName ~= "" then
		nameLabel(row, kName, AT.Hud.titleWhite, 1)
	end
	local info = Theme.Card(card)
	-- card: small stud tile in the rarity colour with the 3D icon
	local iconHolder = Ui.Stud(row, "IconBg", UDim2.fromOffset(26, 26), UDim2.new(), info and info.Color or AT.Colors.bg4, 6, 9)
	iconHolder.LayoutOrder = 2
	iconHolder.Outline.Thickness = AT.Stroke.thick
	if info then
		local vf = Icons.Card(iconHolder, "Icon", UDim2.fromScale(1.25, 1.25), UDim2.fromScale(-0.125, -0.125), card)
		vf.ZIndex = 2
	else
		Ui.Label(iconHolder, "X", "X", UDim2.fromScale(1, 1), UDim2.new(), AT.Hud.titleWhite, AT.Text.Tiny).ZIndex = 2
	end
	nameLabel(row, vName, AT.Hud.titleWhite, 3)

	-- pop in (POP_PEAK, Back)
	Ui.Pop(row, AT.Motion.POP_PEAK + 0.1, 0.25)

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
	local row = Ui.Chip(box, "Row", UDim2.fromOffset(0, ROW_H), UDim2.new(), AT.Colors.bg3, 0.25)
	row.AutomaticSize = Enum.AutomaticSize.X
	row.LayoutOrder = -math.floor(os.clock() * 1000)
	local pad = Instance.new("UIPadding")
	pad.PaddingLeft, pad.PaddingRight = UDim.new(0, 10), UDim.new(0, 10)
	pad.Parent = row
	local t = Ui.Label(row, "T", text, UDim2.fromOffset(0, ROW_H), UDim2.new(), AT.Colors.textSub, AT.Text.Tiny)
	t.AutomaticSize = Enum.AutomaticSize.X
	Ui.Pop(row, AT.Motion.POP_PEAK, 0.2)
	task.delay(LIFE, function()
		if row.Parent then
			Ui.FadeGroup(row, 0.4, true)
		end
	end)
end

return Feed
