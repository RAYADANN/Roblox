--!nonstrict
-- Rewards (ui-react 07.11): daily login rewards — pink → orange accent (UiTheme.Windows.Rewards, 1100 × 700). Its own
-- layout: a 7-day calendar (days 1–6 in a 3 × 2 grid, day 7 = tall BIG PRIZE tile on the right), under it the streak
-- pill and the big CLAIM button (shine). Today pulses (glow + breathing), claimed days carry a check, future days a lock.
-- CLAIM (button or today's tile): the tile bursts, the check pops in, the button turns into «COME BACK IN hh:mm:ss».
-- Data: rewards = Shared.DailyRewardsConfig (mock); progress = args.daily { day, claimed } or the session mock below
-- (no server yet — coder: Net ClaimDaily + profile field DailyRewards, see docs/reports/ui_react_windows.md).
-- Props (from App): args = { daily = { day = 1..7, claimed = bool } }, visible, onClosed.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local React = require(ReplicatedStorage:WaitForChild("Packages").React)
local UiTheme = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("UiTheme"))
local DailyRewardsConfig = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("DailyRewardsConfig"))
local ui = script.Parent.Parent
local Window = require(ui.components.Window)
local FadeIn = require(ui.components.FadeIn)
local StrokeText = require(ui.components.StrokeText)
local ActionButton = require(ui.components.ActionButton)
local useTheme = require(ui.hooks.useTheme)
local useWindows = require(ui.hooks.useWindows)
local useClock = require(ui.hooks.useClock)
local DayTile = require(script.DayTile)

local e = React.createElement

-- session mock until the server sends the real progress (keeps a claim while the game runs)
local session = { day = 4, claimed = false }

local TILE = Vector2.new(228, 196)
local GAP = 16
local TOP = 120
local BIG = Vector2.new(308, TILE.Y * 2 + GAP)

local function ComeBack()
	local now = useClock.use()
	local left = (now // 86400 + 1) * 86400 - now -- next day 00:00 UTC (server decides later)
	return e(ActionButton, {
		look = "equipped",
		text = "COME BACK IN " .. useClock.hms(left),
		size = UDim2.fromOffset(400, 80),
		position = UDim2.fromOffset(550, 616),
		textSize = 28,
		corner = 20,
		disabled = true,
	})
end

local function Body(props)
	local accent = useTheme().accent
	local start = props.daily or session
	local day = math.clamp(start.day or 1, 1, #DailyRewardsConfig.Days)
	local claimed, setClaimed = React.useState(start.claimed == true)
	local justClaimed, setJust = React.useState(false)

	local function claim()
		if claimed then
			return
		end
		local r = DailyRewardsConfig.Days[day]
		print(("[Rewards] ClaimDaily day %d → %s — Net.ClaimDaily not made yet (coder)"):format(
			day, r.kind == "Coins" and (r.amount .. " coins") or tostring(r.caseId)))
		if not props.daily then
			session.claimed = true
		end
		setClaimed(true)
		setJust(true)
	end

	local tiles = {}
	for i, r in DailyRewardsConfig.Days do
		local st = if i < day then "claimed" elseif i > day then "future" elseif claimed then "done" else "today"
		local big = r.big == true
		local pos, size
		if big then
			pos, size = UDim2.fromOffset(30 + 3 * (TILE.X + GAP), TOP), BIG
		else
			local col, row = (i - 1) % 3, (i - 1) // 3
			pos, size = UDim2.fromOffset(30 + col * (TILE.X + GAP), TOP + row * (TILE.Y + GAP)), TILE
		end
		tiles["Day" .. i] = e(FadeIn, { size = UDim2.fromOffset(size.X, size.Y), position = pos, index = i, pad = 16, stagger = 0.05 }, {
			Tile = e(DayTile, {
				day = i,
				reward = r,
				state = st,
				size = size,
				justClaimed = i == day and justClaimed,
				onClaim = claim,
			}),
		})
	end

	tiles.Streak = e(FadeIn, { size = UDim2.fromOffset(300, 60), position = UDim2.fromOffset(30, 586), index = 8 }, {
		Pill = e("Frame", {
			Size = UDim2.fromScale(1, 1),
			BackgroundColor3 = UiTheme.Color.InkDeep,
			BackgroundTransparency = 0.3,
		}, {
			Corner = e("UICorner", { CornerRadius = UDim.new(1, 0) }),
			Edge = e("UIStroke", { Color = accent.Glow, Thickness = 2.5, Transparency = 0.2, ApplyStrokeMode = Enum.ApplyStrokeMode.Border }),
			Label = e(StrokeText, {
				text = ("STREAK  %d / %d"):format(claimed and day or day - 1, #DailyRewardsConfig.Days),
				textSize = 28,
				color = accent.Title,
				thickness = 2.5,
			}),
		}),
	})
	tiles.Hint = e(StrokeText, {
		text = "Log in every day — miss one and the streak starts over",
		textSize = 20,
		color = UiTheme.Text.Muted,
		thickness = 1.5,
		xAlign = Enum.TextXAlignment.Right,
		size = UDim2.fromOffset(290, 50),
		position = UDim2.fromOffset(1070, 616),
		anchor = Vector2.new(1, 0.5),
		wrapped = true,
	})
	tiles.Claim = claimed and e(ComeBack) or e(ActionButton, {
		look = "buy",
		text = "CLAIM",
		size = UDim2.fromOffset(340, 84),
		position = UDim2.fromOffset(550, 616),
		textSize = 44,
		corner = 22,
		shine = true,
		onActivated = claim,
	})
	return e(React.Fragment, nil, tiles)
end

local function Rewards(props)
	local windows = useWindows()
	local args = props.args or {}
	return e(Window, {
		id = "Rewards",
		title = "REWARDS",
		visible = props.visible,
		onClosed = props.onClosed,
		onClose = function()
			windows.close("Rewards")
		end,
	}, {
		Body = e(Body, { daily = args.daily }),
	})
end

return Rewards
