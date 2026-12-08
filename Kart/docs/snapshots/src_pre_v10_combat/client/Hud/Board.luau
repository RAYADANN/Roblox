--!nonstrict
-- Board (client, ui): top centre — match timer in a frame, ranking row #1–#8 (avatar, place colour, kills,
-- red BOSS badge = BossKart), boss plate «BOSS: name». v6: no richest badge, no bounty.
-- Reads workspace MatchPhase/MatchEndsAt/BossKart and kart Kills/MatchCoins/DisplayName.
local Theme = require(script.Parent.Theme)
local Ui = require(script.Parent.Ui)
local Icons = require(script.Parent.Icons)

local Board = {}
local SLOT_W, GAP, AV = 70, 10, 60
local ROW_W = SLOT_W * 8 + GAP * 7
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
	top = Ui.Frame(root, "Top", UDim2.fromOffset(ROW_W, 230), UDim2.new(0.5, 0, 0, 6), nil, 1)
	top.AnchorPoint = Vector2.new(0.5, 0)

	timerBox = Ui.Panel(top, "Timer", UDim2.fromOffset(176, 62), UDim2.new(0.5, 0, 0, 0), Theme.Panel, 12)
	timerBox.AnchorPoint = Vector2.new(0.5, 0)
	local inner = Ui.Frame(timerBox, "Inner", UDim2.new(1, -10, 1, -10), UDim2.fromOffset(5, 5), Theme.Ink, 0.35)
	Ui.Round(inner, 8)
	timerLbl = Ui.Text(timerBox, "T", "05:00", UDim2.fromScale(1, 1), UDim2.new(), Theme.White, Theme.Size.Big)

	row = Ui.Frame(top, "Rank", UDim2.fromOffset(ROW_W, 100), UDim2.fromOffset(0, 70), nil, 1)

	bossPlate = Ui.Panel(top, "Boss", UDim2.fromOffset(360, 42), UDim2.new(0.5, 0, 0, 176), Theme.Boss, 21)
	bossPlate.AnchorPoint = Vector2.new(0.5, 0)
	bossPlate:FindFirstChildOfClass("UIStroke").Color = Theme.Ink
	local gl = Instance.new("UIListLayout")
	gl.FillDirection = Enum.FillDirection.Horizontal
	gl.HorizontalAlignment = Enum.HorizontalAlignment.Center
	gl.VerticalAlignment = Enum.VerticalAlignment.Center
	gl.Padding = UDim.new(0, 8)
	gl.Parent = bossPlate
	bossLbl = Ui.Text(bossPlate, "T", "", UDim2.fromOffset(0, 40), UDim2.new(), Theme.White, Theme.Size.Small)
	bossLbl.AutomaticSize = Enum.AutomaticSize.X
	bossLbl.LayoutOrder = 1
	local coin = Ui.Coin(bossPlate, 28, UDim2.new())
	coin.LayoutOrder = 2
	coin.Visible = false -- v6: no bounty on the plate
	bossPlate.AutomaticSize = Enum.AutomaticSize.X
	local pad = Instance.new("UIPadding")
	pad.PaddingLeft, pad.PaddingRight = UDim.new(0, 18), UDim.new(0, 14)
	pad.Parent = bossPlate
	bossPlate.Size = UDim2.fromOffset(0, 42)
	bossPlate.Visible = false
end

local function newSlot(kart: Instance): Frame
	local s = Ui.Frame(row, "S_" .. kart.Name, UDim2.fromOffset(SLOT_W, 100), UDim2.fromOffset(0, 0), nil, 1)
	local ring = Ui.Circle(s, "Ring", AV + 8, UDim2.new(0.5, 0, 0, 24), Theme.White, 0)
	ring.AnchorPoint = Vector2.new(0.5, 0)
	local rs = Ui.Stroke(ring, 3, Theme.Ink)
	rs.Name = "Outer"
	local av = Icons.Avatar(ring, "Av", AV, UDim2.fromScale(0.5, 0.5))
	av.AnchorPoint = Vector2.new(0.5, 0.5)
	local place = Ui.Text(s, "Place", "#1", UDim2.new(1, 0, 0, 30), UDim2.fromOffset(0, 0), Theme.White, Theme.Size.Mid)
	place.ZIndex = 3
	local kills = Ui.Text(s, "Kills", "0", UDim2.fromOffset(40, 30), UDim2.new(1, -30, 0, 72), Theme.White, Theme.Size.Mid)
	kills.TextXAlignment = Enum.TextXAlignment.Right
	kills.ZIndex = 3
	-- richest: gold coin badge top-left of the avatar
	local rich = Ui.Coin(s, 26, UDim2.fromOffset(0, 26))
	rich.Name = "Rich"
	rich.ZIndex = 4
	for _, d in rich:GetDescendants() do
		if d:IsA("GuiObject") then
			d.ZIndex = 4
		end
	end
	rich.Visible = false
	-- boss: red pill top-right
	local boss = Ui.Panel(s, "BossTag", UDim2.fromOffset(34, 20), UDim2.new(1, -30, 0, 24), Theme.Boss, 10)
	boss.ZIndex = 4
	local bt = Ui.Text(boss, "T", "KING", UDim2.fromScale(1, 1), UDim2.new(), Theme.White, 12, true)
	bt.ZIndex = 4
	boss.Visible = false
	Icons.SetAvatar(av, kart)
	slots[kart.Name] = s
	return s
end

local function setPlaceStyle(s: Frame, place: number, isMe: boolean)
	local col = Theme.PlaceColor[place] or Theme.White
	s.Place.Text = "#" .. place
	s.Place.TextColor3 = col
	s.Ring.BackgroundColor3 = place <= 3 and col or Color3.fromRGB(235, 238, 250)
	local outer = s.Ring.Outer
	outer.Color = isMe and Theme.Cyan or Theme.Ink
	outer.Thickness = isMe and 4 or 3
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
		timerLbl.TextColor3 = hot and Theme.Red or Theme.White
		if hot and sec ~= lastSec and sec > 0 then
			Ui.Pop(timerBox, sec <= 10 and 1.18 or 1.08, 0.25)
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
			Ui.Pop(s.Kills, 1.6, 0.3)
		end
		s.Rich.Visible = false -- v6: no richest kart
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
	row.Position = UDim2.fromOffset((ROW_W - (n * SLOT_W + math.max(0, n - 1) * GAP)) / 2, 70)

	-- boss plate
	local bossKart = boss and boss ~= "" and workspace:FindFirstChild("Karts") and workspace.Karts:FindFirstChild(boss)
	if bossKart then
		local text = boss == me and "YOU ARE THE KING!" or ("KING: " .. tostring(bossKart:GetAttribute("DisplayName") or boss))
		bossLbl.Text = text
		if bossShown ~= text then
			if bossShown == "" then
				Ui.Pop(bossPlate, 1.5, 0.35)
			end
			bossShown = text
		end
		bossPlate.Visible = true
		-- slow breathing glow on the stroke
		bossPlate:FindFirstChildOfClass("UIStroke").Color = Theme.Ink:Lerp(Theme.Gold, (math.sin(now * 4) + 1) * 0.35)
	else
		bossPlate.Visible = false
		bossShown = ""
	end
end

function Board.Height(): number
	return bossPlate.Visible and 222 or 172
end

return Board
