--!nonstrict
-- Playtime (progression 11.11, = Kart windows/Rewards): награды за время в игре — 12 слотов 6 × 2 (PlaytimeConfig).
-- Карточка: Cash (зелёная, как в Kart) или кейс (цвет редкости: Gear = Epic, Style = Legendary), снизу — таймер до
-- открытия / CLAIM! (готова: блик + пульс кольца, нажатие = забрать) / CLAIMED. Часы копятся за день (сброс 00:00 UTC).
-- Данные: Client.Progression.Playtime() + PlaytimeChanged; CLAIM → Progression.ClaimPlaytime(id).
-- Сторис / без Progression: args.playtime = { seconds, at, claimed } (мок: 7 минут, p1 забран).
-- Регистрируется в Registry во время работы (ProgressionBoot): WindowStore.open("Playtime").
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local React = require(ReplicatedStorage:WaitForChild("Packages").React)
local PlaytimeConfig = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("PlaytimeConfig"))
local CaseConfig = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("CaseConfig"))
local ui = script.Parent.Parent
local Theme = require(ui.Theme)
local Style = require(ui.util.Style)
local Window = require(ui.components.Window)
local FadeIn = require(ui.components.FadeIn)
local Plate = require(ui.components.Plate)
local StrokeText = require(ui.components.StrokeText)
local useWindows = require(ui.hooks.useWindows)
local useFx = require(ui.hooks.useFx)

local Progression = nil
do
	local client = script:FindFirstAncestor("Client")
	local m = client and client:FindFirstChild("Progression")
	local ok, res = pcall(function()
		return m and require(m) or nil
	end)
	Progression = ok and res or nil
end

local e = React.createElement
local rgb = Color3.fromRGB
local A = Theme.Windows.Rewards
local TILE = Vector2.new(160, 220)
local GAP, COLS, TOP = 14, 6, 128
local LEFT = math.floor((1100 - (COLS * TILE.X + (COLS - 1) * GAP)) / 2)
local MONEY = { fill = { rgb(168, 230, 110), rgb(72, 176, 64), rgb(28, 112, 48) }, edge = rgb(18, 64, 28) }
local CASE_RARITY = { Gear = "Epic", Style = "Legendary" }
local CLAIMED = { fill = { rgb(170, 175, 200), rgb(120, 126, 160), rgb(80, 86, 120) }, edge = rgb(40, 44, 70) }

local function serverNow()
	return workspace:GetServerTimeNow()
end

local function Ring()
	local p = useFx.pulse(0, 0.6, 1.1)
	return e("Frame", { Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1, ZIndex = 6 }, {
		Corner = e("UICorner", { CornerRadius = UDim.new(0, 18) }),
		Ring = e("UIStroke", { Color = rgb(255, 255, 255), Thickness = 5, Transparency = p, ApplyStrokeMode = Enum.ApplyStrokeMode.Border }),
	})
end

local function Card(props)
	local slot = props.slot
	local left = PlaytimeConfig.Remaining(slot, props.played)
	local claimed = props.claimed
	local ready = not claimed and left <= 0
	local look = if claimed then CLAIMED
		elseif slot.kind == "Case" then { fill = Style.RarityFill(CASE_RARITY[slot.caseId] or "Epic"), edge = Style.RarityEdge(CASE_RARITY[slot.caseId] or "Epic") }
		else MONEY
	local big = slot.kind == "Cash" and (slot.amount or 0) >= 1000
	local case = slot.kind == "Case" and CaseConfig.ById[slot.caseId or ""] or nil
	local caseIcon = case and case.Icon or nil -- fx-icons 12.11: the case's own icon instead of the gift
	return e(Plate, {
		size = UDim2.fromScale(1, 1),
		fill = look.fill,
		edge = look.edge,
		thickness = 3,
		corner = 18,
		dots = 120,
		shine = ready,
		onActivated = ready and function()
			props.onClaim(slot.id)
		end or nil,
	}, {
		Time = e(StrokeText, {
			text = ("%d MIN"):format(slot.min),
			textSize = 22,
			thickness = 2,
			stroke = look.edge,
			size = UDim2.new(1, 0, 0, 28),
			position = UDim2.fromOffset(0, 8),
			zIndex = 3,
		}),
		Icon = e("ImageLabel", {
			Image = if slot.kind == "Case" then (caseIcon or Theme.Img.Gift) elseif big then Theme.Img.CashStack else Theme.Img.Cash,
			BackgroundTransparency = 1,
			Size = if caseIcon then UDim2.fromOffset(104, 104) else UDim2.fromOffset(92, 92),
			Position = UDim2.new(0.5, 0, 0, 86),
			AnchorPoint = Vector2.new(0.5, 0.5),
			ScaleType = Enum.ScaleType.Fit,
			ImageTransparency = if claimed then 0.45 else 0,
			ZIndex = 3,
		}),
		Amount = e(StrokeText, {
			text = if slot.kind == "Cash" then "$" .. Style.Commas(slot.amount or 0) else string.upper(slot.caseId or "") .. " CASE",
			textSize = if slot.kind == "Cash" then 30 else 22,
			thickness = 2.5,
			gradient = slot.kind == "Cash" and not claimed and Theme.Seq(Theme.Hud.Money.grad) or nil,
			stroke = if slot.kind == "Cash" and not claimed then Theme.Hud.Money.stroke else look.edge,
			size = UDim2.new(1, -10, 0, 34),
			position = UDim2.new(0.5, 0, 0, 150),
			anchor = Vector2.new(0.5, 0.5),
			zIndex = 3,
		}),
		State = e(Plate, {
			size = UDim2.new(1, -16, 0, 38),
			position = UDim2.new(0.5, 0, 1, -8),
			anchor = Vector2.new(0.5, 1),
			fill = if ready then Theme.Hud.Gold.fill else Theme.Hud.Dark.fill,
			edge = if ready then Theme.Hud.Gold.edge else Theme.Color.InkDeep,
			thickness = 2,
			corner = 12,
			dots = false,
			bgT = if claimed then 0.4 else 0,
			zIndex = 4,
		}, {
			T = e(StrokeText, {
				text = if claimed then "CLAIMED" elseif ready then "CLAIM!" else PlaytimeConfig.Clock(left),
				textSize = if ready then 24 else 22,
				thickness = 2,
				color = if claimed then Theme.Text.Muted else Color3.new(1, 1, 1),
				stroke = if ready then Theme.Hud.Gold.edge else Theme.Color.Ink,
				zIndex = 5,
			}),
		}),
		Ring = ready and e(Ring) or nil,
	})
end

local function Body(props)
	local story = props.playtime ~= nil or Progression == nil
	local snap, setSnap = React.useState(function()
		if story then
			local m = props.playtime or { seconds = 7 * 60, claimed = { "p1" } }
			return { seconds = m.seconds or 0, at = m.at or serverNow(), claimed = m.claimed or {} }
		end
		return Progression.Playtime()
	end)
	local now, setNow = React.useState(serverNow)
	React.useEffect(function()
		local c1 = if not story then Progression.PlaytimeChanged:Connect(setSnap) else nil
		local acc = 0
		local c2 = RunService.Heartbeat:Connect(function(dt)
			acc += dt
			if acc >= 0.25 then
				acc = 0
				setNow(serverNow())
			end
		end)
		return function()
			if c1 then
				c1:Disconnect()
			end
			c2:Disconnect()
		end
	end, {})
	local view = snap or { seconds = 0, at = now, claimed = {} }
	local played = PlaytimeConfig.Played(view.seconds, view.at, now)
	local claimed = PlaytimeConfig.ClaimedSet(view.claimed)
	local function onClaim(id)
		if story then
			local list = table.clone(view.claimed or {})
			table.insert(list, id)
			setSnap({ seconds = view.seconds, at = view.at, claimed = list })
			print("[Playtime] story claim", id)
		else
			Progression.ClaimPlaytime(id)
		end
	end
	local kids = {}
	for i, slot in PlaytimeConfig.Slots do
		local col, row = (i - 1) % COLS, (i - 1) // COLS
		kids[slot.id] = e(FadeIn, {
			size = UDim2.fromOffset(TILE.X, TILE.Y),
			position = UDim2.fromOffset(LEFT + col * (TILE.X + GAP), TOP + row * (TILE.Y + GAP)),
			index = i,
			pad = 16,
			stagger = 0.04,
		}, {
			Card = e(Card, { slot = slot, played = played, claimed = claimed[slot.id] == true, onClaim = onClaim }),
		})
	end
	local endsAt = view.dayEndsAt
	kids.Played = e(StrokeText, {
		text = "PLAYED TODAY  " .. PlaytimeConfig.Clock(played),
		textSize = 28,
		color = A.Title,
		thickness = 2.5,
		xAlign = Enum.TextXAlignment.Left,
		size = UDim2.fromOffset(520, 40),
		position = UDim2.fromOffset(LEFT, 620),
	})
	kids.Hint = e(StrokeText, {
		text = if endsAt then "New rewards in " .. PlaytimeConfig.Clock(math.max(0, endsAt - os.time())) else "New rewards every day",
		textSize = 22,
		color = Theme.Text.Muted,
		thickness = 1.5,
		xAlign = Enum.TextXAlignment.Right,
		size = UDim2.fromOffset(460, 40),
		position = UDim2.new(0, 1100 - LEFT, 0, 620),
		anchor = Vector2.new(1, 0),
	})
	return e(React.Fragment, nil, kids)
end

local function Playtime(props)
	local windows = useWindows()
	local args = props.args or {}
	return e(Window, {
		id = "Rewards",
		icon = Theme.Img.Gift,
		title = "REWARDS",
		size = Vector2.new(1100, 690),
		phoneFit = Vector2.new(1140, 720), -- ui-phone-audit: ×0.53 on a 749 × 381 phone (was ×0.46)
		visible = props.visible,
		onClosed = props.onClosed,
		onClose = function()
			windows.close("Playtime")
		end,
	}, {
		Body = e(Body, { playtime = args.playtime }),
	})
end

return Playtime
