--!nonstrict
-- Play/Unlock (play_unlocks 11.11, Daniil 18:19 «карты и зоны открываются за деньги, чтобы игроки стремились к чему-то»):
-- the locked-start pieces of the PLAY window. Numbers live in EconomyConfig.StartUnlocks (the server is the source of
-- truth: EconomyService.UnlockStart); here only display + intent.
--   Unlock.State(zone, line) → { open, index, price, level, isNext, levelOk, cashOk, need, nextName, mapLocked }
--   Unlock.RoundGlow   — pulsing selection ring that follows the plate's corner radius (Daniil: «обводка квадратная»)
--   Unlock.PriceTag    — [LVL n] [lock] [cash] 12,000 — right-aligned row tag of a locked start / map
--   Unlock.PinLock     — small lock badge over a start pin on the map strip
--   Unlock.Burst       — one-shot «UNLOCKED!» flash + lock flying off (after the purchase)
--   Unlock.Confirm     — modal «UNLOCK? Left Ridge · 6,000» CANCEL / UNLOCK
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local React = require(ReplicatedStorage:WaitForChild("Packages").React)
local ui = script.Parent.Parent.Parent
local Theme = require(ui.Theme)
local Style = require(ui.util.Style)
local Bridge = require(ui.Bridge)
local Panel = require(ui.components.Panel)
local StrokeText = require(ui.components.StrokeText)
local ActionButton = require(ui.components.ActionButton)
local useFx = require(ui.hooks.useFx)
local useTween = require(ui.hooks.useTween)

local e = React.createElement
local rgb = Color3.fromRGB

local Unlock = {}

local LEVEL_OK = { fill = Theme.Hud.Gold.fill, edge = Theme.Hud.Gold.edge }
local LEVEL_LOW = { fill = { rgb(150, 150, 168), rgb(96, 98, 118) }, edge = rgb(30, 30, 45) }

-- Everything the window needs to draw one start (or the map's first start) and pick its button.
function Unlock.State(zone: number, line: string?)
	local Eco = Bridge.Cfg.Economy
	local Play = Bridge.Cfg.Play
	local store = Bridge.Store
	local list = Eco.StartUnlocks and Eco.StartUnlocks[zone]
	local opened = if store.StartsOpen then store.StartsOpen(zone) else 1
	local mapLocked = not store.Unlocked(zone)
	if mapLocked then
		opened = 0
	end
	local index = line and Eco.StartIndex and Eco.StartIndex(zone, line)
	local s = list and index and list[index]
	local d = store.Data
	local cash, level = d and d.cash or 0, d and d.level or 1
	local price = s and s.Price or 0
	local nextS = list and list[opened + 1]
	local nextLine = nextS and Play.Line(zone, nextS.Line)
	return {
		open = not mapLocked and (index == nil and list == nil or (index ~= nil and index <= opened)),
		index = index,
		price = price,
		level = s and s.Level,
		isNext = index ~= nil and index == opened + 1,
		levelOk = level >= (s and s.Level or 1),
		cashOk = cash >= price,
		need = math.max(0, price - cash),
		nextName = nextLine and nextLine.Name,
		mapLocked = mapLocked,
	}
end

function Unlock.RoundGlow(props)
	local p = useFx.pulse(0, 0.35, 1.2)
	return e("Frame", { Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1, ZIndex = props.zIndex or 5 }, {
		Corner = e("UICorner", { CornerRadius = UDim.new(0, props.corner or 16) }),
		Ring = e("UIStroke", {
			Color = props.color,
			Thickness = props.thickness or 5,
			Transparency = p,
			ApplyStrokeMode = Enum.ApplyStrokeMode.Border,
		}),
	})
end

local function Pill(props)
	local look = if props.ok then LEVEL_OK else LEVEL_LOW
	return e("Frame", {
		Size = UDim2.fromOffset(props.w or 84, props.h or 30),
		BackgroundColor3 = Color3.new(1, 1, 1),
		LayoutOrder = props.layoutOrder,
		ZIndex = props.zIndex,
	}, {
		Corner = e("UICorner", { CornerRadius = UDim.new(1, 0) }),
		Fill = e("UIGradient", { Color = Theme.Seq(look.fill), Rotation = 90 }),
		Edge = e("UIStroke", { Color = look.edge, Thickness = 2.5, ApplyStrokeMode = Enum.ApplyStrokeMode.Border }),
		T = e(StrokeText, { text = props.text, textSize = props.textSize or 18, thickness = 2, stroke = look.edge, zIndex = (props.zIndex or 4) + 1 }),
	})
end

-- props: price, level?, levelOk, cashOk, position, anchor (default right-centre), textSize (28), zIndex
function Unlock.PriceTag(props)
	local z = props.zIndex or 5
	local ts = props.textSize or 28
	return e("Frame", {
		Size = UDim2.fromOffset(0, ts + 12),
		AutomaticSize = Enum.AutomaticSize.X,
		Position = props.position,
		AnchorPoint = props.anchor or Vector2.new(1, 0.5),
		BackgroundTransparency = 1,
		ZIndex = z,
	}, {
		List = e("UIListLayout", {
			FillDirection = Enum.FillDirection.Horizontal,
			HorizontalAlignment = Enum.HorizontalAlignment.Right,
			VerticalAlignment = Enum.VerticalAlignment.Center,
			Padding = UDim.new(0, 6),
			SortOrder = Enum.SortOrder.LayoutOrder,
		}),
		Level = props.level and e(Pill, { text = "LVL " .. props.level, ok = props.levelOk, layoutOrder = 1, zIndex = z }) or nil,
		Lock = e("ImageLabel", { Image = Theme.Img.Lock, BackgroundTransparency = 1, Size = UDim2.fromOffset(ts + 4, ts + 4), LayoutOrder = 2, ZIndex = z }),
		Cash = props.price > 0 and e("ImageLabel", { Image = Theme.Img.Cash, BackgroundTransparency = 1, Size = UDim2.fromOffset(ts + 6, ts + 6), LayoutOrder = 3, ZIndex = z }) or nil,
		Price = e(StrokeText, {
			text = if props.price > 0 then Style.Commas(props.price) else "FREE",
			textSize = ts,
			thickness = 2.5,
			color = if props.cashOk then Theme.Hud.Money.text else Theme.Text.Muted,
			stroke = if props.cashOk then Theme.Hud.Money.stroke else Theme.Text.Stroke,
			size = UDim2.new(0, 0, 1, 0),
			autoX = true,
			layoutOrder = 4,
			zIndex = z,
		}),
	})
end

function Unlock.PinLock(props)
	return e("ImageLabel", {
		Image = Theme.Img.Lock,
		BackgroundTransparency = 1,
		Size = UDim2.fromOffset(props.size or 26, props.size or 26),
		Position = props.position,
		AnchorPoint = Vector2.new(0.5, 0.5),
		ZIndex = props.zIndex or 11,
	})
end

-- one-shot: white flash over the plate, the lock grows / turns / fades, «UNLOCKED!» pops (≈ 0.9 s; key = remount)
function Unlock.Burst(props)
	local t, animate = useTween(0)
	React.useEffect(function()
		animate(1, 0.9, Enum.EasingStyle.Quad, Enum.EasingDirection.Out, 0)
		return nil
	end, {})
	local z = props.zIndex or 20
	return e("Frame", { Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1, ZIndex = z }, {
		Flash = e("Frame", {
			Size = UDim2.fromScale(1, 1),
			BackgroundColor3 = Color3.new(1, 1, 1),
			BackgroundTransparency = t:map(function(a)
				return 0.25 + 0.75 * a
			end),
			ZIndex = z,
		}, { Corner = e("UICorner", { CornerRadius = UDim.new(0, props.corner or 16) }) }),
		Lock = e("ImageLabel", {
			Image = Theme.Img.Lock,
			BackgroundTransparency = 1,
			Size = UDim2.fromOffset(props.lockSize or 56, props.lockSize or 56),
			Position = props.lockPosition or UDim2.fromScale(0.85, 0.5),
			AnchorPoint = Vector2.new(0.5, 0.5),
			ImageTransparency = t:map(function(a)
				return math.clamp((a - 0.25) / 0.6, 0, 1)
			end),
			Rotation = t:map(function(a)
				return -30 * a
			end),
			ZIndex = z + 2,
		}, {
			S = e("UIScale", { Scale = t:map(function(a)
				return 1 + 1.4 * a
			end) }),
		}),
		Text = e("Frame", { Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1, ZIndex = z + 3 }, {
			S = e("UIScale", { Scale = t:map(function(a)
				return 0.6 + 0.4 * math.min(a * 5, 1) + 0.08 * math.sin(math.min(a * 5, 1) * math.pi)
			end) }),
			T = e(StrokeText, {
				text = "UNLOCKED!",
				textSize = props.textSize or 40,
				thickness = 3,
				color = Theme.Hud.Gold.fill[2],
				stroke = Theme.Hud.Gold.edge,
				transparency = t:map(function(a)
					return math.clamp((a - 0.65) / 0.35, 0, 1)
				end),
				zIndex = z + 3,
			}),
		}),
	})
end

-- modal confirm. props: title, name, sub, price, onYes, onNo
function Unlock.Confirm(props)
	local a, animate = useTween(0)
	React.useEffect(function()
		animate(1, 0.24, Enum.EasingStyle.Back, Enum.EasingDirection.Out, 0)
		return nil
	end, {})
	local W, H = 600, 350
	return e("TextButton", { -- dim layer: blocks the window under it, tap outside = cancel
		Text = "",
		AutoButtonColor = false,
		Size = UDim2.fromScale(1, 1),
		BackgroundColor3 = rgb(6, 10, 30),
		BackgroundTransparency = a:map(function(v)
			return 1 - 0.5 * math.clamp(v, 0, 1)
		end),
		ZIndex = 60,
		[React.Event.Activated] = props.onNo,
	}, {
		Corner = e("UICorner", { CornerRadius = UDim.new(0, 28) }),
		Box = e(Panel, {
			size = UDim2.fromOffset(W, H),
			position = UDim2.fromScale(0.5, 0.52),
			anchor = Vector2.new(0.5, 0.5),
			corner = 26,
			zIndex = 61,
		}, {
			Scale = e("UIScale", { Scale = a:map(function(v)
				return 0.85 + 0.15 * v
			end) }),
			Sink = e("TextButton", { Text = "", AutoButtonColor = false, BackgroundTransparency = 1, Size = UDim2.fromScale(1, 1), ZIndex = 1 }),
			Title = e(StrokeText, { text = props.title or "UNLOCK?", textSize = 46, thickness = 3, color = Theme.Windows.Play.Title, size = UDim2.fromOffset(W, 60), position = UDim2.fromOffset(0, 18), zIndex = 3 }),
			Name = e(StrokeText, { text = props.name, textSize = 36, thickness = 2.5, size = UDim2.fromOffset(W - 40, 44), position = UDim2.fromOffset(20, 84), scaled = true, zIndex = 3 }),
			Sub = props.sub and e(StrokeText, { text = props.sub, textSize = 22, thickness = 2, color = Theme.Text.Muted, size = UDim2.fromOffset(W - 40, 30), position = UDim2.fromOffset(20, 128), zIndex = 3 }) or nil,
			Price = e(Unlock.PriceTag, {
				price = props.price,
				cashOk = true,
				textSize = 44,
				position = UDim2.fromOffset(W / 2, 190),
				anchor = Vector2.new(0.5, 0.5),
				zIndex = 3,
			}),
			No = e(ActionButton, {
				look = "equipped",
				text = "CANCEL",
				size = UDim2.fromOffset(230, 80),
				position = UDim2.fromOffset(W / 2 - 135, H - 70),
				textSize = 34,
				corner = 20,
				zIndex = 3,
				onActivated = props.onNo,
			}),
			Yes = e(ActionButton, {
				look = "buy",
				text = "UNLOCK",
				size = UDim2.fromOffset(230, 80),
				position = UDim2.fromOffset(W / 2 + 135, H - 70),
				textSize = 36,
				corner = 20,
				shine = true,
				zIndex = 3,
				onActivated = props.onYes,
			}),
		}),
	})
end

return Unlock
