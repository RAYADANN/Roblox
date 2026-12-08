--!nonstrict
-- FreeReward (group-reward 11.11 — Daniil: «как во всех играх — Rare-доска за вступление в нашу группу и лайк игре»):
-- the FREE BOARD window. Opens from the lobby kiosk «FREE» (world/FreeRewardKiosk). One main action: CLAIM.
--   left  — Snow Crew big, spinning (BoardView), Rare glow, name + rarity plate
--   right — «Rare board - yours forever», step 1 JOIN OUR GROUP (JOIN → GroupService:PromptJoinAsync; no API →
--           group name + copyable ID text), step 2 LIKE THE GAME 👍 (hint only — Roblox has no API to check a like),
--           CLAIM → server checks the group → confetti + toast «Snow Crew is yours!» + EQUIP, or
--           «Join the group first, then press CLAIM again».
-- Data: Bridge.Group (Client.GroupReward), GroupConfig.BOARD, Store.Data.groupReward / equippedBoard, ShopReply{Group}.
-- Phone (Theme.Tier "phone"): own fit 1000 × 620 like Offer (×0.63 on 844 × 390: CLAIM 92 design px ≈ 58 px).
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local React = require(ReplicatedStorage:WaitForChild("Packages").React)
local ui = script.Parent.Parent
local Theme = require(ui.Theme)
local Style = require(ui.util.Style)
local Bridge = require(ui.Bridge)
local Window = require(ui.components.Window)
local StrokeText = require(ui.components.StrokeText)
local BoardView = require(ui.components.BoardView)
local RarityPlate = require(ui.components.RarityPlate)
local ActionButton = require(ui.components.ActionButton)
local Confetti = require(ui.components.Confetti)
local Toast = require(ui.components.Toast)
local ClaimSfx = require(ui.util.ClaimSfx)
local useWindows = require(ui.hooks.useWindows)
local useStore = require(ui.hooks.useStore)
local useSignal = require(ui.hooks.useSignal)
local useFx = require(ui.hooks.useFx)

local e = React.createElement
local rgb = Color3.fromRGB
local A = Theme.Windows.FreeReward
local PHONE_FIT = Vector2.new(1000, 620)
local CLAIM_TIMEOUT = 8 -- s: no server reply → CLAIM is pressable again
local MSG_NOT_IN_GROUP = "Join the group first, then press CLAIM again"

local CARD_FILL = rgb(14, 30, 70)
local GOOD = rgb(140, 245, 110)

local function group()
	return Bridge.Group
end

local function boardId(): string
	local g = group()
	return g and g.Config and g.Config.BOARD or "Community"
end

-- step number in a round badge (green check when done)
local function StepBadge(props)
	return e("Frame", {
		Size = UDim2.fromOffset(64, 64),
		Position = UDim2.fromOffset(18, props.y or 18),
		BackgroundColor3 = if props.done then GOOD else rgb(255, 213, 74),
		ZIndex = 5,
	}, {
		Corner = e("UICorner", { CornerRadius = UDim.new(1, 0) }),
		Edge = e("UIStroke", { Color = if props.done then rgb(25, 70, 20) else rgb(110, 55, 10), Thickness = 3 }),
		T = e(StrokeText, {
			text = if props.done then "✓" else tostring(props.n),
			textSize = 38,
			stroke = if props.done then rgb(25, 70, 20) else rgb(110, 55, 10),
			thickness = 2.5,
			zIndex = 6,
		}),
	})
end

local function StepCard(props)
	return e("Frame", {
		Size = UDim2.fromOffset(450, props.h),
		Position = UDim2.fromOffset(515, props.y),
		BackgroundColor3 = CARD_FILL,
		BackgroundTransparency = if props.dim then 0.55 else 0.2,
		ZIndex = 4,
	}, {
		Corner = e("UICorner", { CornerRadius = UDim.new(0, 18) }),
		Edge = e("UIStroke", { Color = if props.done then GOOD else A.Title, Thickness = 3, Transparency = 0.25, ApplyStrokeMode = Enum.ApplyStrokeMode.Border }),
	}, props.children)
end

-- step 1: JOIN OUR GROUP — PromptJoinAsync button, or the group name + copyable ID when the prompt is not available
local function JoinStep(props)
	local g = group()
	local configured = g ~= nil and g.Configured()
	local canPrompt = configured and g.CanPrompt()
	local sub
	if not configured then
		sub = e(StrokeText, { text = "Group link coming soon", textSize = 22, color = rgb(190, 205, 235), thickness = 2, xAlign = Enum.TextXAlignment.Left, size = UDim2.fromOffset(240, 28), position = UDim2.fromOffset(98, 74), zIndex = 5 })
	elseif canPrompt then
		sub = e(StrokeText, { text = g.Name(), textSize = 22, color = rgb(190, 205, 235), thickness = 2, xAlign = Enum.TextXAlignment.Left, size = UDim2.fromOffset(200, 28), position = UDim2.fromOffset(98, 74), zIndex = 5 })
	else
		-- copyable text (TextBox, read-only): «Snow Crew · ID 123456» — search it in Roblox / open the link
		sub = e("TextBox", {
			Text = ("%s · ID %d"):format(g.Name(), g.Id()),
			TextEditable = false,
			ClearTextOnFocus = false,
			FontFace = Style.Font,
			TextSize = 22,
			TextColor3 = rgb(255, 236, 140),
			TextXAlignment = Enum.TextXAlignment.Left,
			BackgroundColor3 = rgb(8, 18, 44),
			BackgroundTransparency = 0.2,
			Size = UDim2.fromOffset(330, 34),
			Position = UDim2.fromOffset(98, 72),
			ZIndex = 5,
		}, {
			Corner = e("UICorner", { CornerRadius = UDim.new(0, 8) }),
			Pad = e("UIPadding", { PaddingLeft = UDim.new(0, 10) }),
		})
	end
	return e(StepCard, { y = 150, h = 124, done = props.member, dim = props.claimed }, {
		Badge = e(StepBadge, { n = 1, done = props.member or props.claimed, y = 30 }),
		Title = e(StrokeText, { text = "JOIN OUR GROUP", textSize = 34, color = Color3.new(1, 1, 1), stroke = A.Edge, thickness = 2.5, xAlign = Enum.TextXAlignment.Left, size = UDim2.fromOffset(330, 42), position = UDim2.fromOffset(98, 24), zIndex = 5 }),
		Sub = sub,
		Join = canPrompt and not props.member and not props.claimed and e(ActionButton, {
			look = "blue",
			text = if props.joining then "..." else "JOIN",
			textSize = 28,
			size = UDim2.fromOffset(120, 56),
			position = UDim2.fromOffset(372, 84),
			disabled = props.joining,
			zIndex = 6,
			onActivated = props.onJoin,
		}) or nil,
		Joined = (props.member and not props.claimed) and e(StrokeText, { text = "JOINED!", textSize = 26, color = GOOD, stroke = rgb(25, 70, 20), thickness = 2.5, xAlign = Enum.TextXAlignment.Right, size = UDim2.fromOffset(140, 30), position = UDim2.fromOffset(292, 76), zIndex = 5 }) or nil,
	})
end

local function LikeStep(props)
	return e(StepCard, { y = 288, h = 112, dim = props.claimed }, {
		Badge = e(StepBadge, { n = 2, done = props.claimed, y = 24 }),
		Title = e(StrokeText, { text = "LIKE THE GAME 👍", textSize = 34, color = Color3.new(1, 1, 1), stroke = A.Edge, thickness = 2.5, xAlign = Enum.TextXAlignment.Left, size = UDim2.fromOffset(340, 42), position = UDim2.fromOffset(98, 18), zIndex = 5 }),
		Sub = e(StrokeText, { text = "Tap 👍 on the game page - it helps a lot!", textSize = 20, color = rgb(190, 205, 235), thickness = 2, xAlign = Enum.TextXAlignment.Left, size = UDim2.fromOffset(340, 26), position = UDim2.fromOffset(98, 66), zIndex = 5 }),
	})
end

local function Body(props)
	local data = useStore()
	local id = boardId()
	local b = Bridge.Cfg.Boards.ById[id]
	local glow = useFx.pulse(0.15, 0.45, 1.6)
	local claimed = data ~= nil and data.groupReward == true
	local equipped = data ~= nil and data.equippedBoard == id
	local member, setMember = React.useState(false)
	local joining, setJoining = React.useState(false)
	local pending, setPending = React.useState(false)
	local msg, setMsg = React.useState(nil)
	local burst, setBurst = React.useState(0)
	local alive = React.useRef(true)

	React.useEffect(function() -- step 1 check mark (client cache; the server decides on CLAIM anyway)
		alive.current = true
		local g = group()
		if g and g.Configured() and not claimed then
			task.spawn(function()
				local m = g.IsMember()
				if alive.current and m then
					setMember(true)
				end
			end)
		end
		return function()
			alive.current = false
		end
	end, {})

	useSignal(Bridge.Store.ShopReply, function(r)
		if r.action ~= "Group" then
			return
		end
		setPending(false)
		if r.ok then
			setMsg(nil)
			setBurst(function(n)
				return n + 1
			end)
		elseif r.error == "NotInGroup" then
			setMember(false)
			setMsg(MSG_NOT_IN_GROUP)
		elseif r.error == "NotConfigured" then
			setMsg("Coming soon - the group is not set up yet")
		else
			setMsg(nil)
		end
	end)

	local function onJoin()
		local g = group()
		if not g or joining then
			return
		end
		setJoining(true)
		task.spawn(function()
			local st = g.PromptJoin()
			if not alive.current then
				return
			end
			setJoining(false)
			if st == "Joined" or st == "Already" then
				setMember(true)
				setMsg(nil)
			elseif st == "Pending" then
				Toast.show("Join request sent - wait for approval", "info")
			end
		end)
	end

	local function onClaim()
		local g = group()
		if pending or not g then
			return
		end
		if claimed then
			if not equipped then
				Bridge.Run.EquipBoard(id)
			end
			return
		end
		setPending(true)
		setMsg(nil)
		if member then -- fix-1119: the client already sees the membership → «ding» now (else the server reply plays it)
			ClaimSfx.play("Group")
		end
		g.Claim()
		task.delay(CLAIM_TIMEOUT, function()
			if alive.current then
				setPending(false)
			end
		end)
	end

	local look, text
	if claimed then
		look, text = if equipped then "equipped" else "equip", if equipped then "EQUIPPED" else "EQUIP"
	else
		look, text = "gold", if pending then "CHECKING..." else "CLAIM"
	end
	local rarity = b and b.Rarity or "Rare"
	return e(React.Fragment, nil, {
		Glow = e("ImageLabel", {
			Image = "rbxassetid://243664672",
			BackgroundTransparency = 1,
			ImageColor3 = (Theme.Rarity[rarity] or Theme.Rarity.Rare).Color:Lerp(Color3.new(1, 1, 1), 0.35),
			ImageTransparency = glow,
			Size = UDim2.fromOffset(560, 520),
			Position = UDim2.fromOffset(-30, 70),
			ZIndex = 1,
		}),
		Board = e(BoardView, { id = id, size = UDim2.fromOffset(460, 410), position = UDim2.fromOffset(20, 100), spin = 40, fill = 0.72, zIndex = 2 }),
		Name = e(StrokeText, {
			text = string.upper(b and b.Name or "Snow Crew"),
			textSize = 48,
			gradient = Theme.Seq({ rgb(255, 255, 255), A.Title }),
			stroke = A.Edge,
			thickness = 3.5,
			size = UDim2.fromOffset(460, 54),
			position = UDim2.fromOffset(20, 506),
			zIndex = 4,
		}),
		Rarity = e(RarityPlate, { rarity = rarity, size = UDim2.fromOffset(160, 38), position = UDim2.fromOffset(250, 586), anchor = Vector2.new(0.5, 0.5), textSize = 26, zIndex = 4 }),
		Sub = e(StrokeText, {
			text = if claimed then "It's yours - thanks for joining!" else string.upper(rarity) .. " BOARD - yours forever!",
			textSize = 28,
			color = rgb(255, 236, 120),
			stroke = A.Edge,
			thickness = 2.5,
			xAlign = Enum.TextXAlignment.Left,
			size = UDim2.fromOffset(450, 34),
			position = UDim2.fromOffset(517, 104),
			zIndex = 4,
		}),
		Join = e(JoinStep, { member = member, claimed = claimed, joining = joining, onJoin = onJoin }),
		Like = e(LikeStep, { claimed = claimed }),
		Msg = msg and e(StrokeText, {
			text = msg,
			textSize = 24,
			color = rgb(255, 120, 120),
			stroke = rgb(60, 6, 20),
			thickness = 2.5,
			wrapped = true,
			size = UDim2.fromOffset(450, 56),
			position = UDim2.fromOffset(515, 408),
			zIndex = 5,
		}) or nil,
		Claim = e(ActionButton, {
			look = look,
			text = text,
			textSize = 40,
			size = UDim2.fromOffset(450, 92),
			position = UDim2.fromOffset(740, 540),
			shine = not claimed and not pending,
			disabled = pending or (claimed and equipped),
			corner = 18,
			zIndex = 6,
			onActivated = onClaim,
		}),
		Confetti = e(Confetti, { burst = burst, origin = UDim2.fromScale(0.5, 0.45), zIndex = 40 }),
	})
end

local function FreeReward(props)
	local windows = useWindows()
	local phone, setPhone = React.useState(nil)
	local close = function()
		windows.close("FreeReward")
	end
	return e("Frame", {
		Size = UDim2.fromScale(1, 1),
		BackgroundTransparency = 1,
		[React.Change.AbsoluteSize] = function(rbx)
			setPhone(Theme.Tier(rbx.AbsoluteSize) == "phone")
		end,
		ref = function(rbx)
			if rbx and rbx.AbsoluteSize.X > 0 then
				task.defer(setPhone, Theme.Tier(rbx.AbsoluteSize) == "phone")
			end
		end,
	}, {
		Window = phone ~= nil and e(Window, {
			id = "FreeReward",
			title = "FREE BOARD!",
			icon = Theme.Img.Gift,
			headerSize = 54,
			fit = if phone then PHONE_FIT else nil,
			visible = props.visible,
			onClosed = props.onClosed,
			onClose = close,
		}, {
			Body = e(Body),
		}) or nil,
	})
end

return FreeReward
