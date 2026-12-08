--!nonstrict
-- Zones (Snowboard ui 09.11, GDD §3.3): choose the mountain zone. Orange accent (Theme.Windows.Zones), 3 tall cards in a
-- row (shop card shape): zone number + NAME, best record (distance m or best time), state:
--   open     — green RIDE (closes the window, RunClient.RequestRun(zone))
--   next     — lock + BUY LIFT with the Cash price (RunClient.UnlockZone) — red price when not enough Cash
--   later    — lock + «Unlock <previous> first»
-- Props (from App): args = { focus = zone? } (ZoneLocked opens it on that zone), visible, onClosed.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local React = require(ReplicatedStorage:WaitForChild("Packages").React)
local ui = script.Parent.Parent
local Theme = require(ui.Theme)
local Style = require(ui.util.Style)
local Bridge = require(ui.Bridge)
local Window = require(ui.components.Window)
local Panel = require(ui.components.Panel)
local FadeIn = require(ui.components.FadeIn)
local StrokeText = require(ui.components.StrokeText)
local ActionButton = require(ui.components.ActionButton)
local Toast = require(ui.components.Toast)
local useWindows = require(ui.hooks.useWindows)
local useStore = require(ui.hooks.useStore)
local useFx = require(ui.hooks.useFx)

local e = React.createElement
local rgb = Color3.fromRGB

-- one look per zone (GDD §3.3 themes): Bunny Slope green forest, Pine Ridge dark pines, Ice Canyon ice blue
local LOOK = {
	{ fill = { rgb(190, 250, 170), rgb(110, 210, 110), rgb(50, 150, 70) }, edge = rgb(20, 70, 30), tag = "EASY" },
	{ fill = { rgb(150, 220, 170), rgb(60, 150, 110), rgb(25, 90, 70) }, edge = rgb(10, 50, 35), tag = "MEDIUM" },
	{ fill = { rgb(200, 245, 255), rgb(110, 200, 250), rgb(50, 120, 220) }, edge = rgb(10, 45, 110), tag = "HARD" },
}
local CARD = Vector2.new(340, 520)

local function Focus(props)
	local p = useFx.pulse(0, 0.7, 1.2)
	return e("Frame", { Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1, ZIndex = 6 }, {
		Corner = e("UICorner", { CornerRadius = UDim.new(0, 26) }),
		Ring = e("UIStroke", { Color = Color3.new(1, 1, 1), Thickness = 5, Transparency = p, ApplyStrokeMode = Enum.ApplyStrokeMode.Border }),
	})
end

local function ZoneCard(props)
	local z = props.zone
	local look = LOOK[z.Id] or LOOK[1]
	local rec = props.record
	local recText = "No record yet"
	if rec and rec.finished then
		recText = "Best time  " .. Style.Time(rec.bestTime)
	elseif rec and rec.bestDistance > 0 then
		recText = ("Best  %s m"):format(Style.Commas(rec.bestDistance))
	end
	local btn
	if props.state == "open" then
		btn = e(ActionButton, {
			look = "buy",
			text = "RIDE",
			size = UDim2.fromOffset(280, 78),
			position = UDim2.new(0.5, 0, 1, -56),
			textSize = 44,
			corner = 20,
			shine = props.best,
			onActivated = props.onRide,
		})
	elseif props.state == "next" then
		local can = props.cash >= z.Price
		btn = e(ActionButton, {
			look = if can then "buy" else "locked",
			text = Style.Commas(z.Price),
			size = UDim2.fromOffset(280, 78),
			position = UDim2.new(0.5, 0, 1, -56),
			textSize = 40,
			corner = 20,
			shine = can,
			icon = e("ImageLabel", { Image = Theme.Img.Cash, BackgroundTransparency = 1, Size = UDim2.fromOffset(48, 48), LayoutOrder = 1 }),
			onActivated = props.onBuy,
		})
	else
		btn = e(StrokeText, {
			text = "Unlock " .. props.prevName .. " first",
			textSize = 22,
			color = Theme.Text.Muted,
			thickness = 2,
			wrapped = true,
			size = UDim2.fromOffset(280, 60),
			position = UDim2.new(0.5, 0, 1, -56),
			anchor = Vector2.new(0.5, 0.5),
		})
	end
	local locked = props.state ~= "open"
	return e(Panel, { size = UDim2.fromScale(1, 1), fill = look.fill, edge = look.edge, corner = 26, dotsTile = 130, shine = not locked }, {
		Num = e(StrokeText, {
			text = "ZONE " .. z.Id,
			textSize = 26,
			thickness = 2.5,
			stroke = look.edge,
			size = UDim2.fromOffset(CARD.X, 30),
			position = UDim2.fromOffset(0, 18),
		}),
		Name = e(StrokeText, {
			text = string.upper(z.Name),
			textSize = 46,
			thickness = 3.5,
			stroke = look.edge,
			size = UDim2.fromOffset(CARD.X - 20, 54),
			position = UDim2.fromOffset(10, 48),
			scaled = true,
		}),
		Tag = e("Frame", {
			Size = UDim2.fromOffset(130, 32),
			Position = UDim2.new(0.5, 0, 0, 108),
			AnchorPoint = Vector2.new(0.5, 0),
			BackgroundColor3 = look.edge,
			BackgroundTransparency = 0.3,
		}, {
			Corner = e("UICorner", { CornerRadius = UDim.new(1, 0) }),
			T = e(StrokeText, { text = look.tag, textSize = 20, thickness = 2, stroke = look.edge }),
		}),
		Mountain = e("Frame", { -- a stud-style peak silhouette (forms only, no new art)
			Size = UDim2.fromOffset(260, 170),
			Position = UDim2.new(0.5, 0, 0, 158),
			AnchorPoint = Vector2.new(0.5, 0),
			BackgroundTransparency = 1,
		}, (function()
			local t = {}
			for i = 0, 5 do
				local w = 260 - i * 44
				t["S" .. i] = e("Frame", {
					Size = UDim2.fromOffset(w, 26),
					Position = UDim2.new(0.5, 0, 1, -(i + 1) * 26),
					AnchorPoint = Vector2.new(0.5, 0),
					BackgroundColor3 = if i >= 4 then Color3.new(1, 1, 1) else look.edge:Lerp(look.fill[2], 0.35 + i * 0.1),
					BorderSizePixel = 0,
				}, { Corner = e("UICorner", { CornerRadius = UDim.new(0, 6) }) })
			end
			return t
		end)()),
		Record = e("Frame", {
			Size = UDim2.fromOffset(CARD.X - 40, 46),
			Position = UDim2.fromOffset(20, 348),
			BackgroundColor3 = Theme.Color.InkDeep,
			BackgroundTransparency = 0.45,
		}, {
			Corner = e("UICorner", { CornerRadius = UDim.new(0, 12) }),
			Star = e("ImageLabel", { Image = Theme.Img.Star, BackgroundTransparency = 1, Size = UDim2.fromOffset(40, 40), Position = UDim2.fromOffset(6, 3) }),
			T = e(StrokeText, { text = recText, textSize = 24, thickness = 2, xAlign = Enum.TextXAlignment.Left, size = UDim2.new(1, -56, 1, 0), position = UDim2.fromOffset(52, 0) }),
		}),
		Veil = locked and e("Frame", {
			Size = UDim2.fromOffset(260, 170),
			Position = UDim2.new(0.5, 0, 0, 158),
			AnchorPoint = Vector2.new(0.5, 0),
			BackgroundTransparency = 1,
			ZIndex = 4,
		}, {
			Lock = e("ImageLabel", {
				Image = Theme.Img.Lock,
				BackgroundTransparency = 1,
				Size = UDim2.fromOffset(110, 110),
				Position = UDim2.fromScale(0.5, 0.55),
				AnchorPoint = Vector2.new(0.5, 0.5),
			}),
		}) or nil,
		Button = btn,
		Focus = props.focus and e(Focus) or nil,
	})
end

local function Body(props)
	local data = useStore()
	local unlocked = data and data.unlockedZones or 1
	local cash = data and data.cash or 0
	local kids = {}
	local zones = Bridge.Cfg.Economy.Zones
	for i, z in zones do
		local state = if i <= unlocked then "open" elseif i == unlocked + 1 then "next" else "later"
		kids["Z" .. i] = e(FadeIn, {
			size = UDim2.fromOffset(CARD.X, CARD.Y),
			position = UDim2.fromOffset(40 + (i - 1) * (CARD.X + 40), 140),
			index = i,
			pad = 16,
		}, {
			Card = e(ZoneCard, {
				zone = z,
				state = state,
				best = i == unlocked,
				focus = props.focus == i,
				record = Bridge.Store.Record(i),
				cash = cash,
				prevName = zones[i - 1] and zones[i - 1].Name or "",
				onRide = function()
					props.onRide(i)
				end,
				onBuy = function()
					if cash >= z.Price then
						Bridge.Run.UnlockZone(i)
					else
						Toast.show(("Need %s more Cash"):format(Style.Commas(z.Price - cash)), "bad")
					end
				end,
			}),
		})
	end
	return e(React.Fragment, nil, kids)
end

local function Zones(props)
	local windows = useWindows()
	local args = props.args or {}
	return e(Window, {
		id = "Zones",
		title = "ZONES",
		visible = props.visible,
		onClosed = props.onClosed,
		onClose = function()
			windows.close("Zones")
		end,
	}, {
		Body = e(Body, {
			focus = args.focus,
			onRide = function(zone)
				windows.close("Zones")
				Bridge.Run.RequestRun(zone)
			end,
		}),
	})
end

return Zones
