--!nonstrict
-- Leaderboards (ui v1.1): Lucky Block look for the lobby boards (coder-systems v1.3 LeaderboardService):
-- workspace.Lobby.Leaderboards.<CashBoard|SpeedBoard>.Screen.Gui.Rows.Row1..10 → TextLabels Rank / Name / Value.
-- The server owns the structure and writes only .Text (and Row attributes Rank / UserId) — here we change ONLY the
-- look, locally: warm row plates with a dark edge, top 3 gold / silver / bronze, FredokaOne + outline, Cash values
-- green / Speed values blue, MY row highlighted green. Rows are re-checked every 2 s (streaming may reload the lobby).
local CollectionService = game:GetService("CollectionService")
local ui = script.Parent.Parent
local Bridge = require(ui.Bridge)
local Theme = require(ui.Theme)

local _ = CollectionService
local Leaderboards = {}

local rgb = Color3.fromRGB
local MEDAL = { rgb(255, 205, 50), rgb(205, 215, 230), rgb(225, 140, 70) }
local PLATE = { Theme.Color.CardTop, Theme.Color.CardBot }
local MINE = rgb(120, 230, 80)

local function ensure(parent: Instance, class: string, name: string): Instance
	local o = parent:FindFirstChild(name)
	if not (o and o:IsA(class)) then
		o = Instance.new(class)
		o.Name = name
		o.Parent = parent
	end
	return o
end

local function styleLabel(l: TextLabel, color: Color3)
	l.FontFace = Theme.Font
	l.TextColor3 = color
	l.TextScaled = true
	local s = ensure(l, "UIStroke", "UiStroke") :: UIStroke
	s.Color = Theme.Color.Ink
	s.Thickness = 3
	s.LineJoinMode = Enum.LineJoinMode.Round
	local c = ensure(l, "UITextSizeConstraint", "UiFit") :: UITextSizeConstraint
	c.MaxTextSize = 60
end

-- one row (also used by stories): i = 1..10, board = "CashBoard" | "SpeedBoard"
function Leaderboards.StyleRow(r: Frame, i: number, board: string)
	local me = Bridge.Player
	local mine = me ~= nil and r:GetAttribute("UserId") == me.UserId
	local empty = false
	local name = r:FindFirstChild("Name")
	if name and name:IsA("TextLabel") then
		empty = name.Text == ""
	end
	r.BackgroundTransparency = if empty then 0.6 else 0
	r.BackgroundColor3 = Color3.new(1, 1, 1)
	r.BorderSizePixel = 0
	local corner = ensure(r, "UICorner", "UiCorner") :: UICorner
	corner.CornerRadius = UDim.new(0.25, 0)
	local stroke = ensure(r, "UIStroke", "UiEdge") :: UIStroke
	stroke.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
	stroke.Color = if mine then rgb(30, 90, 20) else Theme.Color.BodyEdge
	stroke.Thickness = if mine then 4 else 3
	local g = ensure(r, "UIGradient", "UiFill") :: UIGradient
	g.Rotation = 90
	local top = if mine then MINE elseif i <= 3 then MEDAL[i] else PLATE[1]
	g.Color = ColorSequence.new(Theme.Lighten(top, 0.12), Theme.Darken(top, 0.18))
	local pad = ensure(r, "UIPadding", "UiPad") :: UIPadding
	pad.PaddingLeft = UDim.new(0.02, 0)
	pad.PaddingRight = UDim.new(0.02, 0)
	pad.PaddingTop = UDim.new(0.1, 0)
	pad.PaddingBottom = UDim.new(0.1, 0)
	for _, l in r:GetChildren() do
		if l:IsA("TextLabel") then
			if l.Name == "Rank" then
				styleLabel(l, if i <= 3 then Theme.Color.White else Theme.Color.Muted)
			elseif l.Name == "Value" then
				styleLabel(l, if board == "SpeedBoard" then Theme.Color.SpeedBlue else Theme.Color.Cash)
				local s = l:FindFirstChild("UiStroke")
				if s and s:IsA("UIStroke") then
					s.Color = if board == "SpeedBoard" then rgb(10, 40, 80) else Theme.Color.CashStroke
				end
			else
				styleLabel(l, Theme.Color.White)
			end
		end
	end
end

function Leaderboards.StyleRows(rows: Instance, board: string)
	local list = rows:FindFirstChildOfClass("UIListLayout")
	if list then
		list.Padding = UDim.new(0.012, 0)
	end
	for i = 1, 10 do
		local r = rows:FindFirstChild("Row" .. i)
		if r and r:IsA("Frame") then
			Leaderboards.StyleRow(r, i, board)
		end
	end
end

local hooked: { [Instance]: boolean } = setmetatable({}, { __mode = "k" }) :: any

local function hook(rows: Instance, board: string)
	if hooked[rows] then
		return
	end
	hooked[rows] = true
	-- the server rewrites Name / Value text and the UserId attribute: re-style on change (my row, empty rows)
	for i = 1, 10 do
		local r = rows:FindFirstChild("Row" .. i)
		if r then
			r:GetAttributeChangedSignal("UserId"):Connect(function()
				Leaderboards.StyleRow(r, i, board)
			end)
			local n = r:FindFirstChild("Name")
			if n and n:IsA("TextLabel") then
				n:GetPropertyChangedSignal("Text"):Connect(function()
					Leaderboards.StyleRow(r, i, board)
				end)
			end
		end
	end
end

local function scan()
	local lobby = workspace:FindFirstChild("Lobby")
	local boards = lobby and lobby:FindFirstChild("Leaderboards")
	if not boards then
		return
	end
	for _, board in { "CashBoard", "SpeedBoard" } do
		local b = boards:FindFirstChild(board)
		local screen = b and b:FindFirstChild("Screen")
		local gui = screen and screen:FindFirstChild("Gui")
		local rows = gui and gui:FindFirstChild("Rows")
		if rows and rows:FindFirstChild("Row10") then
			if not hooked[rows] then
				Leaderboards.StyleRows(rows, board)
				hook(rows, board)
			end
		end
	end
end

function Leaderboards.Start()
	task.spawn(function()
		while true do
			pcall(scan)
			task.wait(2)
		end
	end)
end

return Leaderboards
