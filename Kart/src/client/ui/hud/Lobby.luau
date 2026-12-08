--!nonstrict
-- Lobby (ui-hud 07.11, React version of StarterGui.KartLobby + KartLobby.client/KartLobbyView): the lobby HUD in the
-- shop style, layout 1:1 with the approved Kart Arena one (1920×1010 reference, docs/reports/ui_lobby_hud.md):
--   left   — tiles Inventory / Shop / Settings / Rewards (2×2) with red badges;
--   right  — 3 offers (icon, struck-out old price, new price with the Robux icon — the price never runs over the icon,
--            timer, «!» badge);
--   bottom-left — bucks (leaderstats.Bucks, else PlayerData bucks) and the account level bar (player Level / XP /
--            XPNeed; the level badge is S.Img.Level);
--   bottom-centre — PLAY! (the one idle shine of the screen) with the bobbing arrow (NEED_ICON_PlayArrow).
-- Timer / portraits / kill feed come from the combat HUD layer (same look in the lobby and in the match, Daniil 05.11).
-- Tiles open React windows through WindowStore (ids of ui/windows/Registry: Inventory, Settings, Rewards, BucksShop —
-- a window that is not registered yet only prints); Shop and the offers open the old KartShop (Open:Fire(section)).
-- Props: playerData (PlayerDataContext data), badges ({ [tile] = text }, story), level ({ level, xp, need }, story).
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local React = require(ReplicatedStorage:WaitForChild("Packages").React)
local ui = script.Parent.Parent
local WindowStore = require(ui.WindowStore)
local Registry = require(ui.windows.Registry)
local FxClock = require(ui.util.FxClock)
local useAppear = require(ui.hooks.useAppear)
local StrokeText = require(ui.components.StrokeText)
local Plate = require(ui.components.Plate)
local HudContext = require(script.Parent.HudContext)
local S = require(script.Parent.HudStyle)
local useQueue = require(script.Parent.useQueue) -- coder flow 07.11: PLAY → JoinMatch / LeaveQueue

local e = React.createElement
local rgb = Color3.fromRGB

local TILE = Vector2.new(121, 120)
local COL_GAP = 36 -- horizontal only; the old 8px gap let badges and strokes overlap the next column
local TILES = {
	{ id = "Inventory", label = "Inventory", pos = Vector2.new(0, 16), icon = S.Img.Inventory },
	{ id = "Shop", label = "Shop", pos = Vector2.new(TILE.X + COL_GAP, 16), icon = S.Img.Shop },
	{ id = "Settings", label = "Settings", pos = Vector2.new(0, 151), icon = S.Img.Settings },
	{ id = "Rewards", label = "Rewards", pos = Vector2.new(TILE.X + COL_GAP, 151), icon = S.Img.Rewards },
}
local DEFAULT_BADGES = { Shop = "!", Rewards = "4" } -- as on the approved template (no server badges yet)
local OFFERS = {
	{ id = "Offer1", section = "Bundles", icon = S.Img.OfferBucks, old = "49", price = "9" },
	{ id = "Offer2", section = "VIP", need = "NEED_ICON_OfferCar", old = "899", price = "399" },
	{ id = "Offer3", section = "Cases", need = "NEED_ICON_OfferChest", timer = "1d 21h" },
}

local function commas(n: number): string
	local s = tostring(math.floor(n))
	return (s:reverse():gsub("(%d%d%d)", "%1,"):reverse():gsub("^,", ""))
end

-- open a React window if it exists yet (other agents add BucksShop / Settings / Rewards), else print
local function openWindow(id: string)
	if Registry[id] then
		WindowStore.open(id)
	else
		print(("[Lobby] %s pressed — window not made yet"):format(id))
	end
end

-- appear: pop in one after another (Back overshoot) when the lobby shows
local function usePop(index: number)
	local a = useAppear(index, { stagger = 0.05, base = 0.05 })
	return a:map(function(v)
		return math.max(0.01, v)
	end)
end

local function Pop(props) -- for plain frames: a UIScale child
	return e("UIScale", { Scale = usePop(props.index or 1) })
end

local function NeedIcon(props)
	return e("Frame", {
		Name = props.name,
		Size = props.size,
		Position = props.position,
		AnchorPoint = props.anchor,
		BackgroundColor3 = Color3.new(1, 1, 1),
		BackgroundTransparency = 0.72,
		ZIndex = props.zIndex or 4,
	}, {
		Corner = e("UICorner", { CornerRadius = UDim.new(0, 16) }),
		Edge = e("UIStroke", { Color = Color3.new(1, 1, 1), Thickness = 2, Transparency = 0.4 }),
	})
end

local function Badge(props)
	return e(Plate, {
		size = UDim2.fromOffset(40, 39),
		position = props.position,
		fill = S.Badge.fill,
		edge = S.Badge.edge,
		thickness = 3,
		corner = 20,
		dots = false,
		zIndex = 8,
	}, {
		T = e(StrokeText, { text = props.text, textSize = 24, thickness = 2, stroke = S.Badge.edge, zIndex = 3 }),
	})
end

local function Tile(props)
	local t = props.tile
	local look = S.Tile[t.id]
	local pop = usePop(props.index)
	return e(Plate, {
		scale = pop,
		name = t.id,
		size = UDim2.fromOffset(TILE.X, TILE.Y),
		position = UDim2.fromOffset(t.pos.X + TILE.X / 2, t.pos.Y + TILE.Y / 2),
		anchor = Vector2.new(0.5, 0.5),
		fill = look.fill,
		edge = look.edge,
		thickness = 4,
		corner = 16,
		dots = 120,
		onActivated = props.onActivated,
	}, {
		Icon = t.icon and e("ImageLabel", {
			Image = t.icon,
			BackgroundTransparency = 1,
			Size = UDim2.fromOffset(109, 108),
			Position = UDim2.fromOffset(8, -12),
			ZIndex = 4,
		}) or e(NeedIcon, {
			name = "NEED_ICON_" .. t.id,
			size = UDim2.fromOffset(78, 70),
			position = UDim2.new(0.5, 0, 0, 10),
			anchor = Vector2.new(0.5, 0),
		}),
		Label = e(StrokeText, {
			text = t.label,
			textSize = 28,
			scaled = true,
			thickness = 3,
			stroke = look.edge:Lerp(Color3.new(), 0.4),
			size = UDim2.fromOffset(117, 31),
			position = UDim2.fromOffset(2, 83),
			zIndex = 5,
		}),
		Badge = props.badge and props.badge ~= "" and e(Badge, { text = props.badge, position = UDim2.fromOffset(97, -16) }) or nil,
	})
end

local function PriceRow(props)
	-- icon + price centred as one group; the strike line crosses the group (not a list item)
	local w = props.icon + 3 + S.TextWidth(props.text, props.textSize) + 6
	return e("Frame", {
		Size = props.size,
		Position = props.position,
		BackgroundTransparency = 1,
		ZIndex = 4,
	}, {
		Group = e("Frame", {
			Size = UDim2.new(0, w, 1, 0),
			Position = UDim2.fromScale(0.5, 0),
			AnchorPoint = Vector2.new(0.5, 0),
			BackgroundTransparency = 1,
			ZIndex = 4,
		}, {
			Robux = e("ImageLabel", {
				Image = S.Img.Robux,
				ImageColor3 = props.green and rgb(120, 255, 110) or Color3.new(1, 1, 1),
				BackgroundTransparency = 1,
				Size = UDim2.fromOffset(props.icon, props.icon),
				Position = UDim2.fromScale(0, 0.5),
				AnchorPoint = Vector2.new(0, 0.5),
				ZIndex = 4,
			}),
			Text = e(StrokeText, {
				text = props.text,
				textSize = props.textSize,
				thickness = 3,
				color = props.green and rgb(130, 255, 120) or Color3.new(1, 1, 1),
				stroke = props.green and rgb(0, 60, 0) or S.Ink,
				gradient = props.green and ColorSequence.new(rgb(150, 255, 150), rgb(66, 214, 66)) or nil,
				xAlign = Enum.TextXAlignment.Left,
				size = UDim2.new(1, -(props.icon + 3), 1, 0),
				position = UDim2.fromOffset(props.icon + 3, 0),
				zIndex = 4,
			}),
			Strike = props.strike and e("Frame", {
				Size = UDim2.new(1, 6, 0, 5),
				Position = UDim2.fromScale(0.5, 0.5),
				AnchorPoint = Vector2.new(0.5, 0.5),
				Rotation = -11,
				BackgroundColor3 = rgb(252, 16, 20),
				BorderSizePixel = 0,
				ZIndex = 6,
			}, {
				Corner = e("UICorner", { CornerRadius = UDim.new(1, 0) }),
				Edge = e("UIStroke", { Color = rgb(80, 0, 0), Thickness = 1.5 }),
			}) or nil,
		}),
	})
end

local function Offer(props)
	local o = props.offer
	local pop = usePop(props.index)
	return e(Plate, {
		scale = pop,
		name = o.id,
		size = UDim2.fromOffset(168, 190),
		position = UDim2.fromOffset(84, props.y + 95),
		anchor = Vector2.new(0.5, 0.5),
		bgT = 1,
		dots = false,
		onActivated = props.onActivated,
	}, {
		Icon = o.icon and e("ImageLabel", {
			Image = o.icon,
			BackgroundTransparency = 1,
			Size = UDim2.fromOffset(132, 107),
			Position = UDim2.fromOffset(16, 34),
			ZIndex = 3,
		}) or e(NeedIcon, {
			name = o.need,
			size = UDim2.fromOffset(120, 84),
			position = UDim2.fromOffset(24, 44),
			zIndex = 3,
		}),
		Old = o.old and e(PriceRow, {
			text = o.old, icon = 40, textSize = 34, strike = true,
			size = UDim2.fromOffset(120, 46), position = UDim2.fromOffset(44, 12),
		}) or nil,
		Price = o.price and e(PriceRow, {
			text = o.price, icon = 44, textSize = 40, green = true,
			size = UDim2.fromOffset(160, 48), position = UDim2.fromOffset(4, 134),
		}) or nil,
		Timer = o.timer and e(StrokeText, {
			text = o.timer,
			textSize = 36,
			thickness = 3,
			gradient = ColorSequence.new(rgb(255, 120, 120), rgb(204, 44, 48)),
			stroke = rgb(60, 0, 0),
			size = UDim2.fromOffset(150, 46),
			position = UDim2.fromOffset(9, 134),
			zIndex = 4,
		}) or nil,
	})
end

-- leaderstats.Bucks (as the old lobby), else PlayerData bucks; account level from player attributes
local function useWallet(pdBucks: number)
	local st, setSt = React.useState({})
	React.useEffect(function()
		local acc, last = 1, ""
		local player = Players.LocalPlayer
		return FxClock.add(function(_, dt)
			acc += dt
			if acc < 0.25 then
				return
			end
			acc = 0
			local bucks
			local ls = player and player:FindFirstChild("leaderstats")
			local c = ls and ls:FindFirstChild("Bucks")
			if c and (c:IsA("IntValue") or c:IsA("NumberValue")) then
				bucks = c.Value
			end
			local lv, xp, need
			if player then
				lv, xp, need = player:GetAttribute("Level"), player:GetAttribute("XP"), player:GetAttribute("XPNeed")
			end
			local badges = {}
			for _, t in TILES do
				local b = player and player:GetAttribute("Badge_" .. t.id)
				if b ~= nil then
					badges[t.id] = tostring(b)
				end
			end
			local key = ("%s|%s|%s|%s|%s"):format(tostring(bucks), tostring(lv), tostring(xp), tostring(need),
				table.concat({ badges.Inventory or "-", badges.Shop or "-", badges.Settings or "-", badges.Rewards or "-" }, ","))
			if key ~= last then
				last = key
				setSt({ bucks = bucks, level = lv, xp = xp, need = need, badges = badges })
			end
		end)
	end, {})
	return {
		bucks = st.bucks or pdBucks,
		level = st.level,
		xp = st.xp,
		need = st.need,
		badges = st.badges or {},
	}
end

local function Arrow()
	local b, set = React.useBinding(0)
	React.useEffect(function()
		return FxClock.add(function(now)
			set(math.abs(math.sin(now * 4)) * -10)
		end)
	end, {})
	return e("Frame", { -- NEED_ICON_PlayArrow: blue arrow down, no art yet (invisible slot, bobs like the old one)
		Name = "NEED_ICON_PlayArrow",
		Size = UDim2.fromOffset(46, 54),
		Position = b:map(function(y)
			return UDim2.fromOffset(103, y)
		end),
		BackgroundTransparency = 1,
	})
end

local function Lobby(props)
	local ctx = React.useContext(HudContext)
	local pd = props.playerData or {}
	local queue = useQueue()
	local w = useWallet(pd.bucks or 0)
	local badges = table.clone(DEFAULT_BADGES)
	for k, v in props.badges or {} do
		badges[k] = v
	end
	for k, v in w.badges do
		badges[k] = v
	end
	local lv = w.level or (props.level and props.level.level) or 15
	local xp = w.xp or (props.level and props.level.xp) or 120
	local need = w.need or (props.level and props.level.need) or 420
	local coinsPop = usePop(5)
	local frac = need > 0 and math.clamp(xp / need, 0, 1) or 0

	local function onTile(id)
		return function()
			if id == "Shop" then
				if ctx.openShop then
					ctx.openShop(nil)
				else
					print("[Lobby] Shop pressed (story)")
				end
			else
				openWindow(id)
			end
		end
	end

	local tiles = {}
	for i, t in TILES do
		tiles[t.id] = e(Tile, { tile = t, index = i, badge = badges[t.id], onActivated = onTile(t.id) })
	end
	local offers = {}
	for i, o in OFFERS do
		offers[o.id] = e(Offer, {
			offer = o,
			y = (i - 1) * 198,
			index = i + 1,
			onActivated = function()
				if ctx.openShop then
					ctx.openShop(o.section)
				else
					print(("[Lobby] %s pressed (story)"):format(o.id))
				end
			end,
		})
	end

	return e("Frame", { Name = "Lobby", Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1 }, {
		Menu = e("Frame", {
			Size = UDim2.fromOffset(TILE.X * 2 + COL_GAP + 20, 270),
			Position = UDim2.new(0.0078, 0, 0, 361),
			BackgroundTransparency = 1,
		}, tiles),
		Offers = e("Frame", {
			Size = UDim2.fromOffset(168, 550),
			Position = UDim2.new(1, -6, 0, 200),
			AnchorPoint = Vector2.new(1, 0),
			BackgroundTransparency = 1,
		}, offers),
		Bucks = e(Plate, {
			name = "Bucks",
			size = UDim2.fromOffset(250, 52),
			position = UDim2.new(0.0083, 0, 0, 893),
			fill = S.Dark.fill,
			bgT = 0.1,
			edge = S.Ink,
			thickness = 3,
			corner = 14,
			dots = 90,
			hover = 1.03,
			scale = coinsPop,
			onActivated = function()
				openWindow("BucksShop")
			end,
		}, {
			Icon = e("ImageLabel", {
				Image = S.Img.Money,
				BackgroundTransparency = 1,
				Size = UDim2.fromOffset(73, 75),
				Position = UDim2.fromOffset(-12, -14),
				ZIndex = 4,
			}),
			Amount = e(StrokeText, {
				text = commas(w.bucks or 0),
				textSize = 40,
				scaled = true,
				thickness = 3,
				gradient = ColorSequence.new(rgb(255, 250, 150), rgb(252, 214, 40)),
				stroke = rgb(80, 50, 0),
				xAlign = Enum.TextXAlignment.Left,
				size = UDim2.fromOffset(170, 46),
				position = UDim2.fromOffset(70, 3),
				zIndex = 4,
			}),
		}),
		Level = e("Frame", {
			Name = "Level",
			Size = UDim2.fromOffset(398, 48),
			Position = UDim2.new(0.0073, 0, 0, 955),
			BackgroundTransparency = 1,
		}, {
			Bar = e(Plate, {
				size = UDim2.fromOffset(372, 45),
				position = UDim2.fromOffset(26, 2),
				fill = S.Dark.fill,
				edge = S.Ink,
				thickness = 3,
				corner = 15,
				dots = false,
				clip = false,
			}, {
				Fill = e("Frame", {
					Size = UDim2.new(frac, -6, 1, -6),
					Position = UDim2.fromOffset(3, 3),
					BackgroundColor3 = Color3.new(1, 1, 1),
					Visible = frac > 0,
					ZIndex = 2,
				}, {
					Corner = e("UICorner", { CornerRadius = UDim.new(1, 0) }),
					Grad = e("UIGradient", { Rotation = 90, Color = ColorSequence.new({
						ColorSequenceKeypoint.new(0, S.LevelBar.fill[1]),
						ColorSequenceKeypoint.new(0.5, S.LevelBar.fill[2]),
						ColorSequenceKeypoint.new(1, S.LevelBar.fill[3]),
					}) }),
				}),
				Text = e(StrokeText, { text = ("%d / %d"):format(xp, need), textSize = 20, thickness = 2, zIndex = 4 }),
			}),
			Star = e("Frame", {
				Name = "LevelStar",
				Size = UDim2.fromOffset(56, 48),
				BackgroundTransparency = 1,
				ZIndex = 3,
			}, {
				Icon = e("ImageLabel", {
					Image = S.Img.Level,
					BackgroundTransparency = 1,
					Size = UDim2.fromOffset(73, 75),
					Position = UDim2.fromScale(0.5, 0.5),
					AnchorPoint = Vector2.new(0.5, 0.5),
					ScaleType = Enum.ScaleType.Fit,
					ZIndex = 3,
				}),
				N = e(StrokeText, { text = tostring(lv), textSize = 39, thickness = 2.5, stroke = S.LevelBar.edge, zIndex = 4 }),
			}),
			Pop = e(Pop, { index = 6 }),
		}),
		Play = e("Frame", {
			Name = "Play",
			Size = UDim2.fromOffset(252, 164),
			Position = UDim2.new(0.5, 0, 0, 818),
			AnchorPoint = Vector2.new(0.5, 0),
			BackgroundTransparency = 1,
		}, {
			Arrow = e(Arrow),
			Button = e(Plate, {
				name = "Button",
				size = UDim2.fromOffset(252, 97),
				position = UDim2.fromOffset(126, 67 + 48.5),
				anchor = Vector2.new(0.5, 0.5),
				fill = S.Green.fill,
				edge = S.Green.edge,
				thickness = 4,
				corner = 20,
				dots = 140,
				shine = true,
				onActivated = queue.toggle, -- coder flow 07.11: queue for the next match / press again = leave
			}, {
				Label = e(StrokeText, {
					text = queue.label, -- "PLAY!" | "IN QUEUE" | "WAITING…" (useQueue)
					textSize = queue.queued and 40 or 58,
					thickness = 4,
					stroke = S.Green.text,
					zIndex = 4,
				}),
			}),
			Pop = e(Pop, { index = 7 }),
		}),
	})
end

return Lobby
