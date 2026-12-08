--!nonstrict
-- QuestDrawer (ui-phone v2, 12.11 — Daniil: «квесты — выезжающая панель»): the lobby quest list on a phone.
--   closed (default) — a small tab «QUESTS (n)» at the right edge, under the music player (n = quests not done yet);
--   tap the tab → the list (hud/QuestList, dense) slides in from the right edge under the tab (Back 0.28 s);
--   tap the tab again or anywhere outside the list → it slides out (Quad In 0.18 s).
-- PC keeps the always-open list (ProgressionHost). Outside taps are read from UserInputService (no full-screen
-- catcher button), so the thumbstick / JUMP keep working while the list is open.
-- Props: quests, dayEndsAt, weekEndsAt, now, dw (hud design width), top (design y of the tab), open (stories).
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local UserInputService = game:GetService("UserInputService")
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local React = require(ReplicatedStorage:WaitForChild("Packages").React)
local ui = script.Parent.Parent
local Theme = require(ui.Theme)
local useTween = require(ui.hooks.useTween)
local Plate = require(ui.components.Plate)
local StrokeText = require(ui.components.StrokeText)
local QuestList = require(script.Parent.QuestList)

local e = React.createElement
local H = Theme.Hud
local P = Theme.Ride

local TAB = Vector2.new(150, 42) -- small tab (≈ 129 × 36 pt on a phone)
local EDGE = 12 -- gap from the right edge (design px)
local SLIDE = 340 -- list width 340 × 0.78 + room

local function inside(o: GuiObject?, p: Vector2): boolean
	if not (o and o.Visible) then
		return false
	end
	local a, s = o.AbsolutePosition, o.AbsoluteSize
	return p.X >= a.X and p.X <= a.X + s.X and p.Y >= a.Y and p.Y <= a.Y + s.Y
end

local function QuestDrawer(props)
	local open, setOpen = React.useState(props.open == true)
	local k, anim = useTween(if props.open then 1 else 0)
	local tabRef = React.useRef(nil)
	local holderRef = React.useRef(nil)
	local first = React.useRef(true)
	React.useEffect(function()
		if first.current then
			first.current = false
			return
		end
		if open then
			anim(1, 0.28, Enum.EasingStyle.Back, Enum.EasingDirection.Out)
		else
			anim(0, 0.18, Enum.EasingStyle.Quad, Enum.EasingDirection.In)
		end
	end, { open })
	-- dev hook for agent checks (Studio only): LocalPlayer attribute UiDevQuests = true / false opens / closes
	React.useEffect(function()
		local lp = Players.LocalPlayer
		if not (lp and RunService:IsStudio()) then
			return nil
		end
		local c = lp:GetAttributeChangedSignal("UiDevQuests"):Connect(function()
			local v = lp:GetAttribute("UiDevQuests")
			if v ~= nil then
				setOpen(v == true)
				lp:SetAttribute("UiDevQuests", nil)
			end
		end)
		return function()
			c:Disconnect()
		end
	end, {})
	-- tap outside the list / tab → close
	React.useEffect(function()
		if not open then
			return nil
		end
		local c = UserInputService.InputBegan:Connect(function(i)
			if i.UserInputType ~= Enum.UserInputType.Touch and i.UserInputType ~= Enum.UserInputType.MouseButton1 then
				return
			end
			-- InputObject.Position and AbsolutePosition share one space (both measured below the GUI inset)
			local p = Vector2.new(i.Position.X, i.Position.Y)
			if inside(tabRef.current, p) then
				return
			end
			local holder = holderRef.current
			local list = holder and holder:FindFirstChildWhichIsA("Frame")
			if inside(list, p) then
				return
			end
			setOpen(false)
		end)
		return function()
			c:Disconnect()
		end
	end, { open })

	local n = 0
	for _, q in props.quests or {} do
		if not q.done then
			n += 1
		end
	end
	local dw, top = props.dw, props.top or 66
	local listTop = top + TAB.Y + 8
	return e("Frame", { Name = "QuestDrawer", Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1 }, {
		Tab = e("Frame", {
			Name = "QuestTab",
			Size = UDim2.fromOffset(TAB.X, TAB.Y),
			Position = UDim2.fromOffset(dw - EDGE, top),
			AnchorPoint = Vector2.new(1, 0),
			BackgroundTransparency = 1,
			ref = tabRef,
		}, {
			P = e(Plate, {
				size = UDim2.fromScale(1, 1),
				fill = if open then H.Ice.fill else H.Dark.fill,
				edge = if open then H.Ice.edge else Theme.Color.Ink,
				thickness = 3,
				corner = 16,
				dots = 90,
				hover = 1.04,
				onActivated = function()
					setOpen(not open)
				end,
			}, {
				Label = e(StrokeText, {
					text = ("QUESTS (%d)"):format(n),
					textSize = 26,
					scaled = true,
					thickness = 2.5,
					color = if open then nil else P.Accent,
					stroke = if open then H.Ice.edge else nil,
					size = UDim2.new(1, -20, 1, -12),
					position = UDim2.fromScale(0.5, 0.5),
					anchor = Vector2.new(0.5, 0.5),
					zIndex = 4,
				}),
			}),
		}),
		Holder = e("Frame", {
			Name = "QuestPanel",
			Size = UDim2.fromOffset(0, 0),
			Position = k:map(function(v)
				return UDim2.fromOffset(dw - EDGE + (1 - v) * SLIDE, listTop)
			end),
			BackgroundTransparency = 1,
			Visible = k:map(function(v)
				return v > 0.01
			end),
			ref = holderRef,
		}, {
			List = e(QuestList, {
				quests = props.quests,
				dayEndsAt = props.dayEndsAt,
				weekEndsAt = props.weekEndsAt,
				now = props.now,
				dense = true,
				position = UDim2.fromOffset(0, 0),
				anchor = Vector2.new(1, 0),
			}),
		}),
	})
end

return QuestDrawer
