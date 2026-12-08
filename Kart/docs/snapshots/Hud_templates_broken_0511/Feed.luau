--!nonstrict
-- Feed (client, ui): kill feed top-right — «killer [card icon] victim», newest on top, MaxRows rows, Life s.
-- Template: KartHUD.Root.Play.Feed {UIListLayout, Row_Template {Killer, CardIcon{Icon, NoCard}, Victim},
-- TextRow_Template {Label}}; attributes MaxRows / CompactRows / Life on Feed, Me*/Mine* on Row_Template.
-- Code changes only: clones of the templates (Text, Visible, LayoutOrder), name colours (kart colour, me = gold/red),
-- CardIcon colour = card rarity, own-row border colour/thickness, fade-out. Feed.Position only on narrow screens.
-- Accepts { Killer = kartName, Victim = kartName, Card = cardId } or the v1 string "A → B (Item)".
local Theme = require(script.Parent.Theme)
local Ui = require(script.Parent.Ui)
local Icons = require(script.Parent.Icons)
local Tpl = require(script.Parent.Tpl)

local Feed = {}
local AT = Theme.AT
local box, rowTpl, textTpl, basePos
local maxRows = 5

function Feed.Bind(play: Frame)
	box = Tpl.Find(play, "Feed")
	rowTpl = Tpl.Find(box, "Row_Template")
	textTpl = Tpl.Find(box, "TextRow_Template")
	rowTpl.Visible, textTpl.Visible = false, false
	basePos = box.Position
	maxRows = Tpl.Attr(box, "MaxRows", 5)
end

-- wide screen: Daniil's position; narrow: under the ranking row (y = topBottom design px), fewer rows
function Feed.SetCompact(compact: boolean, topBottom: number)
	if compact then
		box.Position = UDim2.new(basePos.X.Scale, basePos.X.Offset + 4, 0, topBottom + 4)
		maxRows = Tpl.Attr(box, "CompactRows", 3)
	else
		box.Position = basePos
		maxRows = Tpl.Attr(box, "MaxRows", 5)
	end
end

function Feed.Width(): number
	return box.Size.X.Offset
end

local function kartInfo(name: string?)
	local karts = workspace:FindFirstChild("Karts")
	local k = name and karts and karts:FindFirstChild(name)
	local display = k and (k:GetAttribute("DisplayName") or k.Name) or (name or "?")
	local col = k and k:GetAttribute("Color")
	return tostring(display), typeof(col) == "Color3" and col or nil
end

local function prune()
	local rows = {}
	for _, r in box:GetChildren() do
		if r:IsA("GuiObject") and (r.Name == "Row" or r.Name == "TextRow") then
			table.insert(rows, r)
		end
	end
	table.sort(rows, function(a, b)
		return a.LayoutOrder < b.LayoutOrder
	end)
	for k = maxRows + 1, #rows do
		rows[k]:Destroy()
	end
end

local function expire(row: GuiObject)
	task.delay(Tpl.Attr(box, "Life", 6), function()
		if row.Parent then
			Ui.FadeGroup(row, 0.4, true)
		end
	end)
end

local function nameColor(label: TextLabel, kartCol: Color3?): Color3
	return kartCol and kartCol:Lerp(AT.Hud.titleWhite, 0.55) or Tpl.Base(label, "TextColor3")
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
	local mine = (killer and killer == me) or (victim and victim == me)

	local row = Tpl.Clone(rowTpl, box)
	row.LayoutOrder = -math.floor(os.clock() * 1000)
	if mine then
		row.BackgroundTransparency = Tpl.Attr(rowTpl, "MineAlpha", 0.05)
		local border = row:FindFirstChild("Border")
		if border then
			border.Color = killer == me and Tpl.Attr(rowTpl, "MeKillerColor", AT.Colors.gold) or Tpl.Attr(rowTpl, "MeVictimColor", AT.Hud.saleRed)
			border.Thickness = Tpl.Attr(rowTpl, "MineBorderThickness", AT.Stroke.thick)
		end
	end
	local kl, vl = row.Killer, row.Victim
	kl.Visible = killer ~= nil
	kl.Text = kName
	kl.TextColor3 = killer == me and Tpl.Attr(rowTpl, "MeKillerColor", AT.Colors.gold) or nameColor(rowTpl.Killer, kCol)
	vl.Text = vName
	vl.TextColor3 = victim == me and Tpl.Attr(rowTpl, "MeVictimColor", AT.Hud.saleRed) or nameColor(rowTpl.Victim, vCol)

	local info = Theme.Card(card)
	local iconBg = row.CardIcon
	if info then
		iconBg.BackgroundColor3 = info.Color
	end
	Icons.SetCard(iconBg.Icon, info and card or nil)
	iconBg.Icon.Visible = info ~= nil
	iconBg.NoCard.Visible = info == nil

	Ui.Pop(row, AT.Motion.POP_PEAK + 0.1, 0.25)
	prune()
	expire(row)
end

-- system line (e.g. «Time is up!»): one muted row
function Feed.PushText(text: string)
	local row = Tpl.Clone(textTpl, box)
	row.LayoutOrder = -math.floor(os.clock() * 1000)
	row.Label.Text = text
	Ui.Pop(row, AT.Motion.POP_PEAK, 0.2)
	prune()
	expire(row)
end

return Feed
