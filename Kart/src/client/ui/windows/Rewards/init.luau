--!nonstrict
-- Rewards: the timed playtime track (12 slots, 4 × 3 vertical cards). The lobby Rewards button opens this.
-- Daily login is a separate window (DailyRewards) with no button — it opens itself on join.
-- Progress: ShopClient.playtime() { seconds, at, claimed }. Live time = seconds + (serverNow - at).
-- Story (no ShopClient): args.playtime, or the mock below (12 minutes in, r1 already claimed).
-- Props (from App): args = { playtime = { seconds, at, claimed } }, visible, onClosed.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local React = require(ReplicatedStorage:WaitForChild("Packages").React)
local PlaytimeRewardsConfig = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("PlaytimeRewardsConfig"))
local PlaytimeRewardsLogic = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("PlaytimeRewardsLogic"))
local ProductConfig = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("ProductConfig"))
local ui = script.Parent.Parent
local Window = require(ui.components.Window)
local ActionButton = require(ui.components.ActionButton)
local StrokeText = require(ui.components.StrokeText)
local useWindows = require(ui.hooks.useWindows)
local RewardCard = require(script.RewardCard)
local HudStyle = require(ui.hud.HudStyle)

local ShopClient = nil
do
	local client = script:FindFirstAncestor("Client")
	local m = client and client:FindFirstChild("ShopClient")
	ShopClient = m and require(m) or nil
end

local e = React.createElement

-- Portrait cards, a bit wider than the shop item card (155 × 212), four across, three down.
local TILE = Vector2.new(184, 212)
local GAP = 14
local COLS = 4
local LEFT = math.floor((1100 - (COLS * TILE.X + (COLS - 1) * GAP)) / 2)
local TOP = 118

local function mockAt()
	return workspace:GetServerTimeNow()
end

local function stamp(state)
	local src = state or { seconds = 12 * 60, claimed = { "r1" } }
	return {
		seconds = src.seconds or 0,
		at = type(src.at) == "number" and src.at or mockAt(),
		claimed = src.claimed or {},
	}
end

local function livePlaytime()
	if ShopClient and type(ShopClient.playtime) == "function" then
		return ShopClient.playtime()
	end
	return nil
end

local function Body(props)
	local story, setStory = React.useState(function()
		return if props.playtime or not ShopClient then stamp(props.playtime) else nil
	end)
	local snap, setSnap = React.useState(function()
		return if story then nil else livePlaytime()
	end)
	local now, setNow = React.useState(mockAt)
	local _, setTick = React.useState(0)

	React.useEffect(function()
		if props.playtime or not (ShopClient and ShopClient.playtimeChanged) then
			return nil
		end
		local c = ShopClient.playtimeChanged:Connect(function(s)
			setSnap(s)
			setTick(function(n)
				return n + 1
			end)
		end)
		return function()
			c:Disconnect()
		end
	end, {})

	React.useEffect(function()
		local acc = 0
		local conn = game:GetService("RunService").Heartbeat:Connect(function(dt)
			acc += dt
			if acc < 0.25 then
				return
			end
			acc = 0
			setNow(mockAt())
		end)
		return function()
			conn:Disconnect()
		end
	end, {})

	local view = story or snap or { seconds = 0, at = now, claimed = {} }
	local played = PlaytimeRewardsLogic.played(view.seconds or 0, view.at, now)
	local claimed = PlaytimeRewardsLogic.claimedSet(view.claimed)
	local function onSkip()
		local target = PlaytimeRewardsLogic.maxOffsetSec()
		if story then
			print("[Rewards] skip all (story: no purchase)")
			setStory({
				seconds = math.max(view.seconds or 0, target),
				at = view.at,
				claimed = view.claimed,
			})
			return
		end
		if ShopClient and type(ShopClient.skipPlaytime) == "function" then
			ShopClient.skipPlaytime()
		end
	end

	local locked = false
	for _, slot in PlaytimeRewardsConfig.Slots do
		if not claimed[slot.id] and played < slot.offsetMin * 60 then
			locked = true
			break
		end
	end

	local cards = {}
	for i, slot in PlaytimeRewardsConfig.Slots do
		local col, row = (i - 1) % COLS, (i - 1) // COLS
		cards[slot.id] = e(RewardCard, {
			slot = slot,
			played = played,
			claimed = claimed[slot.id] == true,
			size = TILE,
			position = UDim2.fromOffset(LEFT + col * (TILE.X + GAP), TOP + row * (TILE.Y + GAP)),
		})
	end
	local rows = math.ceil(#PlaytimeRewardsConfig.Slots / COLS)
	local skipY = TOP + rows * TILE.Y + (rows - 1) * GAP + 4
	cards.Skip = locked and e("Frame", {
		BackgroundTransparency = 1,
		Size = UDim2.fromOffset(280, 78),
		Position = UDim2.fromOffset(550, skipY),
		AnchorPoint = Vector2.new(0.5, 0),
		ZIndex = 5,
	}, {
		Button = e(ActionButton, {
			look = "shop",
			text = "Skip All",
			size = UDim2.fromOffset(280, 50),
			position = UDim2.fromOffset(0, 0),
			anchor = Vector2.new(0, 0),
			textSize = 32,
			zIndex = 5,
			onActivated = onSkip,
		}),
		-- Price sits on the bottom edge and hangs just below the button.
		Price = e("Frame", {
			BackgroundTransparency = 1,
			Size = UDim2.fromOffset(120, 28),
			Position = UDim2.fromOffset(140, 40),
			AnchorPoint = Vector2.new(0.5, 0),
			ZIndex = 7,
		}, {
			List = e("UIListLayout", {
				FillDirection = Enum.FillDirection.Horizontal,
				HorizontalAlignment = Enum.HorizontalAlignment.Center,
				VerticalAlignment = Enum.VerticalAlignment.Center,
				Padding = UDim.new(0, 6),
				SortOrder = Enum.SortOrder.LayoutOrder,
			}),
			Icon = e("ImageLabel", {
				Image = HudStyle.Img.Robux,
				BackgroundTransparency = 1,
				ScaleType = Enum.ScaleType.Fit,
				Size = UDim2.fromOffset(26, 26),
				LayoutOrder = 1,
			}),
			Amount = e(StrokeText, {
				text = tostring(ProductConfig.PlaytimeSkip.PriceRobux),
				textSize = 24,
				size = UDim2.fromOffset(48, 26),
				layoutOrder = 2,
			}),
		}),
	}) or nil
	return e(React.Fragment, nil, cards)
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
		Body = e(Body, { playtime = args.playtime }),
	})
end

return Rewards
