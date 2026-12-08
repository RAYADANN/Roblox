--!nonstrict
-- DailyRewards (ui-react 07.11, moved off the Rewards button): the 7-day login calendar.
-- No lobby button. KartUI / ShopClient opens this once per join when today's reward is still unclaimed.
-- Same layout as the old Rewards window: days 1–6 in a 3 × 2 grid, day 7 = tall tile, streak + CLAIM.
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
local DayTile = require(script.Parent.Rewards.DayTile)

local ShopClient = nil
do
	local client = script:FindFirstAncestor("Client")
	local m = client and client:FindFirstChild("ShopClient")
	ShopClient = m and require(m) or nil
end

local e = React.createElement

local session = { day = 4, claimed = false }

local TILE = Vector2.new(228, 196)
local GAP = 16
local TOP = 120
local BIG = Vector2.new(308, TILE.Y * 2 + GAP)

local function ComeBack()
	local now = useClock.use()
	local left = (now // 86400 + 1) * 86400 - now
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
	local server = ShopClient and ShopClient.daily()
	local start = props.daily or server or session
	local day = math.clamp(start.day or 1, 1, #DailyRewardsConfig.Days)
	local claimed, setClaimed = React.useState(start.claimed == true)
	local justClaimed, setJust = React.useState(false)
	local _, setTick = React.useState(0)
	React.useEffect(function()
		if not ShopClient or props.daily then
			return nil
		end
		local c = ShopClient.dailyChanged:Connect(function(s)
			setClaimed(s.claimed == true)
			setTick(function(n)
				return n + 1
			end)
		end)
		return function()
			c:Disconnect()
		end
	end, {})

	local function claim()
		if claimed then
			return
		end
		local r = DailyRewardsConfig.Days[day]
		if not props.daily and ShopClient and ShopClient.daily() and ShopClient.claimDaily() then
			-- optimistic; DailyState confirms (a case day also fires CaseResult)
		else
			print(("[DailyRewards] ClaimDaily day %d → %s (story: no server)"):format(
				day, r.kind == "Bucks" and (r.amount .. " bucks") or tostring(r.caseId)))
			if not props.daily then
				session.claimed = true
			end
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
			Flame = e("ImageLabel", {
				Image = UiTheme.Assets.Flame,
				BackgroundTransparency = 1,
				Size = UDim2.fromOffset(36, 36),
				Position = UDim2.new(0, 16, 0.5, 0),
				AnchorPoint = Vector2.new(0, 0.5),
				ScaleType = Enum.ScaleType.Fit,
				ZIndex = 3,
			}),
			Label = e(StrokeText, {
				text = ("STREAK  %d / %d"):format(claimed and day or day - 1, #DailyRewardsConfig.Days),
				textSize = 28,
				color = accent.Title,
				thickness = 2.5,
				xAlign = Enum.TextXAlignment.Left,
				size = UDim2.new(1, -68, 1, 0),
				position = UDim2.fromOffset(60, 0),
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

local function DailyRewards(props)
	local windows = useWindows()
	local args = props.args or {}
	return e(Window, {
		id = "DailyRewards",
		title = "DAILY",
		visible = props.visible,
		onClosed = props.onClosed,
		onClose = function()
			windows.close("DailyRewards")
		end,
	}, {
		Body = e(Body, { daily = args.daily }),
	})
end

return DailyRewards
