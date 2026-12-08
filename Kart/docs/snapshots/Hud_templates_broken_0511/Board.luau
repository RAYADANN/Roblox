--!nonstrict
-- Board (client, ui): top centre — match timer, ranking row #1–#8 (avatar, place colour, kills, KING crown),
-- KING plate. Template: KartHUD.Root.Top {Timer.Label, Players.Slot_Template, King.Label} (Daniil edits it in Studio).
-- Code changes only: Timer.Label Text (+ HotColor in the last HotSeconds), slot clones (LayoutOrder = place,
-- Place.Text, Kills.Text, Crown.Visible, Avatar), place colours from Players attributes, King Visible/Text.
-- Reads workspace MatchPhase/MatchEndsAt/BossKart and kart Kills/MatchCoins/DisplayName/Rank.
local Theme = require(script.Parent.Theme)
local Ui = require(script.Parent.Ui)
local Icons = require(script.Parent.Icons)
local Tpl = require(script.Parent.Tpl)

local Board = {}
local AT = Theme.AT
local MATCH_TIME = 300

local top, timerBox, timerLbl, row, slotTpl, kingPlate, kingLbl
local slots = {} -- [kartName] = slot frame
local lastSec = -1
local kingShown = ""

local function fmt(sec: number): string
	sec = math.max(0, math.ceil(sec))
	return ("%02d:%02d"):format(sec // 60, sec % 60)
end

function Board.Bind(root: Frame)
	top = Tpl.Find(root, "Top")
	timerBox = Tpl.Find(top, "Timer")
	timerLbl = Tpl.Find(timerBox, "Label")
	row = Tpl.Find(top, "Players")
	slotTpl = Tpl.Find(row, "Slot_Template")
	slotTpl.Visible = false
	kingPlate = Tpl.Find(top, "King")
	kingLbl = Tpl.Find(kingPlate, "Label")
	kingPlate.Visible = false
	Tpl.Base(timerLbl, "TextColor3")
end

local function newSlot(kart: Instance): Frame
	local s = Tpl.Clone(slotTpl, row, "Slot_" .. kart.Name)
	s.Crown.Visible = false
	slots[kart.Name] = s
	return s
end

local function setPlaceStyle(s: Frame, place: number, isMe: boolean)
	local col = row:GetAttribute("Place" .. place .. "Color")
	local ring, label = s.Ring, s.Place
	-- defaults = Slot_Template's own values (a clone may already carry an earlier place's colour)
	label.Text = "#" .. place
	label.TextColor3 = col or slotTpl.Place.TextColor3
	ring.BackgroundColor3 = col or slotTpl.Ring.BackgroundColor3
	local outer, tplOuter = ring:FindFirstChild("Outline"), slotTpl.Ring:FindFirstChild("Outline")
	if outer and tplOuter then
		outer.Color = isMe and Tpl.Attr(row, "MeStrokeColor", AT.Colors.primary) or tplOuter.Color
		outer.Thickness = isMe and Tpl.Attr(row, "MeStrokeThickness", 4) or tplOuter.Thickness
	end
end

-- karts: array of kart Models; me: my kart name
function Board.Update(karts, me: string?, now: number)
	-- timer
	local phase = workspace:GetAttribute("MatchPhase") or workspace:GetAttribute("RoundPhase")
	local endsAt = workspace:GetAttribute("MatchEndsAt") or workspace:GetAttribute("RoundEndsAt")
	local left = MATCH_TIME
	if phase == "Play" and endsAt then
		left = endsAt - now
	elseif phase == "Podium" then
		left = 0
	end
	local sec = math.max(0, math.ceil(left))
	if sec ~= lastSec then
		timerLbl.Text = fmt(sec)
		local hot = phase == "Play" and sec <= Tpl.Attr(timerBox, "HotSeconds", 30)
		timerLbl.TextColor3 = hot and Tpl.Attr(timerBox, "HotColor", AT.Hud.saleRed) or Tpl.Base(timerLbl, "TextColor3")
		if hot and sec > 0 then
			Ui.Pop(timerBox, sec <= 10 and AT.Motion.POP_PEAK + 0.04 or 1.06, 0.25)
		end
		lastSec = sec
	end

	-- ranking: server Rank, else kills desc, coins desc, name (stable)
	local list = table.clone(karts)
	table.sort(list, function(a, b)
		local ra, rb = a:GetAttribute("Rank"), b:GetAttribute("Rank")
		if ra and rb and ra ~= rb then
			return ra < rb
		end
		local ka, kb = a:GetAttribute("Kills") or 0, b:GetAttribute("Kills") or 0
		if ka ~= kb then
			return ka > kb
		end
		local ca, cb = a:GetAttribute("MatchCoins") or 0, b:GetAttribute("MatchCoins") or 0
		if ca ~= cb then
			return ca > cb
		end
		return a.Name < b.Name
	end)
	local alive = {}
	local boss = workspace:GetAttribute("BossKart")
	for i, k in list do
		if i > 8 then
			break
		end
		alive[k.Name] = true
		local s = slots[k.Name] or newSlot(k)
		Icons.SetAvatar(s.Ring.Avatar, k)
		setPlaceStyle(s, i, k.Name == me)
		local kills = k:GetAttribute("Kills") or 0
		if s.Kills.Text ~= tostring(kills) then
			s.Kills.Text = tostring(kills)
			Ui.Pop(s.Kills, 1.5, AT.Motion.POP.Time)
		end
		s.Crown.Visible = boss == k.Name
		if s.LayoutOrder ~= i then
			local moved = s:GetAttribute("Placed") == true
			s.LayoutOrder = i -- Players.UIListLayout puts the slot in its place (Daniil edits Padding / alignment)
			s:SetAttribute("Placed", true)
			if moved then
				Ui.Pop(s, 1.12, 0.25)
			end
		end
	end
	for name, s in slots do
		if not alive[name] then
			s:Destroy()
			slots[name] = nil
		end
	end

	-- KING plate
	local bossKart = boss and boss ~= "" and workspace:FindFirstChild("Karts") and workspace.Karts:FindFirstChild(boss)
	if bossKart then
		local text = boss == me and "YOU ARE THE KING!" or ("KING: " .. tostring(bossKart:GetAttribute("DisplayName") or boss))
		kingLbl.Text = text
		if kingShown ~= text then
			if kingShown == "" then
				Ui.Appear(kingPlate)
			end
			kingShown = text
		end
		kingPlate.Visible = true
	else
		kingPlate.Visible = false
		kingShown = ""
	end
end

-- bottom of the top block in design px (the feed goes under it on narrow screens)
function Board.Height(): number
	local y = top.Position.Y.Offset
	local last = kingPlate.Visible and kingPlate or row
	return y + last.Position.Y.Offset + last.Size.Y.Offset + 8
end

return Board
