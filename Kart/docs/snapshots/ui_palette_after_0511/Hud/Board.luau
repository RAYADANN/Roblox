--!nonstrict
-- Board (client, ui): top centre — match timer in a frame, ranking row #1–#8 (avatar, place colour, kills,
-- red BOSS badge = BossKart), boss plate «BOSS: name». v6: no richest badge, no bounty.
-- Reads workspace MatchPhase/MatchEndsAt/BossKart and kart Kills/MatchCoins/DisplayName.
local Theme = require(script.Parent.Theme)
local Ui = require(script.Parent.Ui)
local Icons = require(script.Parent.Icons)

local Board = {}
local AT = Theme.AT
-- design px, 720p base (AnimeTycoon ViewportLayout)
local SLOT_W, GAP, TILE, AV = 64, 8, 60, 52
local ROW_W = SLOT_W * 8 + GAP * 7
local ROW_Y, ROW_H = 60, 90
local PLATE_Y, PLATE_H = 156, 34
local MATCH_TIME = 300

local top, timerBox, timerLbl, row, bossPlate, bossLbl
local slots = {} -- [kartName] = slot frame
local lastSec = -1
local bossShown = ""

local function fmt(sec: number): string
	sec = math.max(0, math.ceil(sec))
	return ("%02d:%02d"):format(sec // 60, sec % 60)
end

function Board.Build(root: Frame)
	top = Ui.Frame(root, "Top", UDim2.fromOffset(ROW_W, PLATE_Y + PLATE_H + 8), UDim2.new(0.5, 0, 0, 8), nil, 1)
	top.AnchorPoint = Vector2.new(0.5, 0)

	-- timer: dark chip (ResourceChip) with the gold accent bar, FredokaOne digits
	timerBox = Ui.Chip(top, "Timer", UDim2.fromOffset(150, 50), UDim2.new(0.5, 0, 0, 0), AT.Colors.bgChip, 0.08)
	timerBox.AnchorPoint = Vector2.new(0.5, 0)
	-- 05.11 shop palette: the timer plate = the active shop tab pill (blue → purple, white rim, shine)
	timerBox.BackgroundColor3 = AT.Colors.white
	Theme.UiTheme.ApplyGradient(timerBox, AT.TimerPill, 0)
	timerBox.Border.Thickness = AT.Stroke.tile
	Ui.AccentBar(timerBox, AT.Colors.white)
	Theme.UiTheme.Shine(timerBox, 3, Theme.UiTheme.ShineCfg.HalfButton)
	Theme.UiTheme.ShineLoop({ timerBox.Shine.UIGradient })
	timerLbl = Ui.Label(timerBox, "T", "05:00", UDim2.new(1, -16, 1, 0), UDim2.fromOffset(12, 0), AT.Hud.titleWhite, AT.Text.Big)

	row = Ui.Frame(top, "Rank", UDim2.fromOffset(ROW_W, ROW_H), UDim2.fromOffset(0, ROW_Y), nil, 1)

	-- KING plate: yellow stud button image (buyYellow) + crown, white text with black outline
	bossPlate = Ui.Image(top, "Boss", AT.Assets.buyYellow, UDim2.fromOffset(0, PLATE_H), UDim2.new(0.5, 0, 0, PLATE_Y), Enum.ScaleType.Stretch)
	bossPlate.AnchorPoint = Vector2.new(0.5, 0)
	bossPlate.AutomaticSize = Enum.AutomaticSize.X
	local ps = Instance.new("UIStroke")
	ps.Color = AT.Hud.titleShadow
	ps.Thickness = AT.Stroke.tile
	ps.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
	ps.Parent = bossPlate
	local gl = Instance.new("UIListLayout")
	gl.FillDirection = Enum.FillDirection.Horizontal
	gl.HorizontalAlignment = Enum.HorizontalAlignment.Center
	gl.VerticalAlignment = Enum.VerticalAlignment.Center
	gl.SortOrder = Enum.SortOrder.LayoutOrder
	gl.Padding = UDim.new(0, 6)
	gl.Parent = bossPlate
	local pad = Instance.new("UIPadding")
	pad.PaddingLeft, pad.PaddingRight = UDim.new(0, 10), UDim.new(0, 14)
	pad.Parent = bossPlate
	local crown = Ui.Image(bossPlate, "Crown", AT.Assets.crown, UDim2.fromOffset(26, 26), UDim2.new())
	crown.LayoutOrder = 0
	bossLbl = Ui.Label(bossPlate, "T", "", UDim2.fromOffset(0, PLATE_H), UDim2.new(), AT.Hud.titleWhite, AT.Text.Small)
	bossLbl.AutomaticSize = Enum.AutomaticSize.X
	bossLbl.LayoutOrder = 1
	bossPlate.Visible = false
end

local function newSlot(kart: Instance): Frame
	local s = Ui.Frame(row, "S_" .. kart.Name, UDim2.fromOffset(SLOT_W, ROW_H), UDim2.fromOffset(0, 0), nil, 1)
	-- stud tile in the place colour around the head-shot
	local ring = Ui.Stud(s, "Ring", UDim2.fromOffset(TILE, TILE), UDim2.new(0.5, 0, 0, 14), AT.Colors.bg4, 10, 14)
	ring.AnchorPoint = Vector2.new(0.5, 0)
	local av = Icons.Avatar(ring, "Av", AV, UDim2.fromScale(0.5, 0.5))
	av.AnchorPoint = Vector2.new(0.5, 0.5)
	av.ZIndex = 2
	for _, d in av:GetDescendants() do
		if d:IsA("GuiObject") then
			d.ZIndex = 2
		end
	end
	local place = Ui.Label(s, "Place", "#1", UDim2.fromOffset(40, 22), UDim2.fromOffset(-4, 2), AT.Hud.titleWhite, AT.Text.Small)
	place.TextXAlignment = Enum.TextXAlignment.Left
	place.ZIndex = 4
	local kills = Ui.Label(s, "Kills", "0", UDim2.fromOffset(40, 26), UDim2.new(1, 2, 0, 60), AT.Hud.titleWhite, AT.Text.Mid)
	kills.AnchorPoint = Vector2.new(1, 0)
	kills.TextXAlignment = Enum.TextXAlignment.Right
	kills.ZIndex = 4
	-- KING: crown above the tile
	local crown = Ui.Image(s, "BossTag", AT.Assets.crown, UDim2.fromOffset(34, 34), UDim2.new(0.5, 14, 0, -14))
	crown.ImageColor3 = AT.Colors.gold -- white crown icon tinted AnimeTycoon gold
	crown.AnchorPoint = Vector2.new(0.5, 0)
	crown.Rotation = 14
	crown.ZIndex = 5
	crown.Visible = false
	Icons.SetAvatar(av, kart)
	slots[kart.Name] = s
	return s
end

local PLACE = { AT.Colors.gold, AT.Colors.silver, AT.Colors.bronze }

local function setPlaceStyle(s: Frame, place: number, isMe: boolean)
	local col = PLACE[place]
	s.Place.Text = "#" .. place
	s.Place.TextColor3 = col or AT.Hud.titleWhite
	s.Ring.BackgroundColor3 = col or AT.Colors.bg4
	local outer = s.Ring.Outline
	outer.Color = isMe and AT.Colors.primary or AT.Hud.titleShadow
	outer.Thickness = isMe and 4 or AT.Stroke.tile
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
		local hot = phase == "Play" and sec <= 30
		timerLbl.TextColor3 = hot and AT.Hud.saleRed or AT.Hud.titleWhite
		if hot and sec ~= lastSec and sec > 0 then
			Ui.Pop(timerBox, sec <= 10 and AT.Motion.POP_PEAK + 0.04 or 1.06, 0.25)
		end
		lastSec = sec
	end

	-- ranking: server Rank, else kills desc, coins desc, name (stable)
	local list = table.clone(karts)
	table.sort(list, function(a, b)
		local ra, rb = a:GetAttribute("Rank"), b:GetAttribute("Rank")
		if ra and rb and ra ~= rb then
			return ra < rb -- server ranking (RoundService) wins when present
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
	local order = {}
	for i, k in list do
		if i > 8 then
			break
		end
		alive[k.Name] = true
		local s = slots[k.Name] or newSlot(k)
		Icons.SetAvatar(s.Ring.Av, k)
		setPlaceStyle(s, i, k.Name == me)
		local kills = k:GetAttribute("Kills") or 0
		if s.Kills.Text ~= tostring(kills) then
			s.Kills.Text = tostring(kills)
			Ui.Pop(s.Kills, 1.5, AT.Motion.POP.Time)
		end
		s.BossTag.Visible = boss == k.Name
		local x = (i - 1) * (SLOT_W + GAP)
		local target = UDim2.fromOffset(x, 0)
		if s.Position ~= target and s:GetAttribute("TargetX") ~= x then
			s:SetAttribute("TargetX", x)
			Ui.Tween(s, 0.3, { Position = target }, Enum.EasingStyle.Back)
		end
		table.insert(order, k.Name)
	end
	for name, s in slots do
		if not alive[name] then
			s:Destroy()
			slots[name] = nil
		end
	end
	-- centre a short row (fewer than 8 karts)
	local n = #order
	row.Position = UDim2.fromOffset((ROW_W - (n * SLOT_W + math.max(0, n - 1) * GAP)) / 2, ROW_Y)

	-- boss plate
	local bossKart = boss and boss ~= "" and workspace:FindFirstChild("Karts") and workspace.Karts:FindFirstChild(boss)
	if bossKart then
		local text = boss == me and "YOU ARE THE KING!" or ("KING: " .. tostring(bossKart:GetAttribute("DisplayName") or boss))
		bossLbl.Text = text
		if bossShown ~= text then
			if bossShown == "" then
				Ui.Appear(bossPlate)
			end
			bossShown = text
		end
		bossPlate.Visible = true
	else
		bossPlate.Visible = false
		bossShown = ""
	end
end

function Board.Height(): number
	return bossPlate.Visible and (PLATE_Y + PLATE_H + 16) or (ROW_Y + ROW_H + 12)
end

return Board
