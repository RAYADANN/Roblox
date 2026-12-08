--!nonstrict
-- BladeArena (ui-snowstyle 20.11): COPY of Snowboard components/Window + prop `hole` = { pos: Vector2, size: Vector2 }
-- (screen px, AbsolutePosition space): the dim + dots skip that rect, so a scene shown THROUGH the window (Kill FX
-- mannequin in the world) is not darkened. Without `hole` the window is exactly Snowboard's.
-- Window (ui-react 07.11): the frame every window shares — screen dim with big crawling dots, a design canvas scaled
-- to the screen as a whole (UIScale = min(screenW / W, screenH / H) — same as the shop), header (NEED_ICON + title
-- in the window accent), red X, open / close motion of the shop (UiTheme.Motion: open 0.92 → 1 Back + dim fade;
-- close 0.14 s → 0.95 + fade). Provides the window accent (UiTheme.Windows[id]) and `fade` (binding 1 → 0 while
-- closing) to its children through WindowContext (useTheme().accent, useWindows().fade).
-- Scale reference = the big 1295 × 826 canvas for every window (smaller windows stay small on screen).
-- Props: id (key of UiTheme.Windows), title, visible (false → play the close, then onClosed()), onClosed, onClose
-- (X pressed), size (Vector2 design, default accent.Size), headerSize (title px, 54), children (laid out in design px
-- inside the canvas; the header takes the top-left 440 × 112), fit (Vector2, v7: scale reference instead of 1295 × 826),
-- phoneFit (Vector2: the same, only on a phone).
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local React = require(ReplicatedStorage:WaitForChild("Packages").React)
local UiTheme = require(script.Parent.Parent.Theme)
local WindowContext = require(script.Parent.Parent.context.WindowContext)
local useTween = require(script.Parent.Parent.hooks.useTween)
local StrokeText = require(script.Parent.StrokeText)
local Dots = require(script.Parent.Dots)
local CloseButton = require(script.Parent.CloseButton)
local Plate = require(script.Parent.Plate)
local SafeArea = require(script.Parent.Parent.util.SafeArea)

local e = React.createElement
local M = UiTheme.Motion
local REF = Vector2.new(1295, 826) -- design canvas of the big windows (KartShop / Inventory / BucksShop)
-- ui-phone v2 (12.11, Daniil: «всё обрезано, сверху какие-то проблемы»): the window used to be fitted to the WHOLE
-- screen (SnowUI ignores the GUI inset) → on a phone its header / X sat under the Roblox top-bar buttons and the
-- canvas touched the screen edges. Now it is fitted into the safe rect (util/SafeArea: below the top bar, inside the
-- device insets) minus these gaps (screen px) and centred in it. The dim still covers the whole screen.
local GAP_TOP, GAP_SIDE, GAP_BOTTOM = 6, 12, 8
-- ui-phone v3 (Daniil 12.11 19:08: «почему интерфейс не во всё окно? отступ сверху, слева, справа»): the window layers
-- (SnowUI, SnowResults) now use ScreenInsets = None → the dim + dots + edge vignette (the window's backdrop) cover the
-- WHOLE screen edge to edge, no visible rectangle; only the canvas (header, tabs, cards, buttons) stays in the safe
-- rect above. Vignette = InkDeep darker toward the screen edges (a soft frame, no hard border).
local VIGNETTE = NumberSequence.new({
	NumberSequenceKeypoint.new(0, 0.45),
	NumberSequenceKeypoint.new(0.18, 0.85),
	NumberSequenceKeypoint.new(0.5, 1),
	NumberSequenceKeypoint.new(0.82, 0.85),
	NumberSequenceKeypoint.new(1, 0.45),
})

-- dim with a rectangular hole (BladeArena): 4 dim pieces around the hole, each with the dot tile aligned to the screen
local function HoleDim(props)
	local W, H = props.screen.X, props.screen.Y
	local hx, hy = math.clamp(props.hx, 0, W), math.clamp(props.hy, 0, H)
	local hx1, hy1 = math.clamp(props.hx + props.hw, 0, W), math.clamp(props.hy + props.hh, 0, H)
	local tile = props.tile
	local function piece(x, y, w, h)
		return e("Frame", {
			Position = UDim2.fromOffset(x, y),
			Size = UDim2.fromOffset(math.max(0, w), math.max(0, h)),
			BackgroundColor3 = UiTheme.Color.InkDeep,
			BackgroundTransparency = UiTheme.Alpha.Dim,
			BorderSizePixel = 0,
			ClipsDescendants = true,
			ZIndex = 1,
		}, {
			Dots = e("ImageLabel", {
				Image = UiTheme.Assets.Dots,
				ImageTransparency = UiTheme.Alpha.DotsDim + 0.02,
				ScaleType = Enum.ScaleType.Tile,
				TileSize = UDim2.fromOffset(tile, tile),
				Size = UDim2.fromOffset(W, H),
				Position = UDim2.fromOffset(-x, -y),
				BackgroundTransparency = 1,
				Interactable = false,
			}),
		})
	end
	return e(React.Fragment, nil, {
		Top = piece(0, 0, W, hy),
		Bottom = piece(0, hy1, W, H - hy1),
		Left = piece(0, hy, hx, hy1 - hy),
		Right = piece(hx1, hy, W - hx1, hy1 - hy),
	})
end

local function Window(props)
	local parent = React.useContext(WindowContext)
	local accent = UiTheme.Windows[props.id] or UiTheme.Windows.Boards
	local size = props.size or accent.Size
	-- ui-react 07.11 (windows): every window is scaled as if it were the big 1295 × 826 canvas, so a smaller window
	-- (Settings 760 × 560, Rewards 1100 × 700) stays compact on screen instead of being blown up to fill it
	local fitW, fitH = math.max(size.X, REF.X), math.max(size.Y, REF.Y)
	if props.fit then -- v7: own fit reference (shop phone canvas 1180 × 560 → ×0.7 on 844 × 390 instead of ×0.47)
		fitW, fitH = props.fit.X, props.fit.Y
	end
	-- ui-phone-audit (12.11): phoneFit (Vector2) = own fit reference on a phone (Theme.Tier) — small windows (SETTINGS,
	-- REWARDS) were ×0.46 on 749 × 381 (rows 26 pt, text 9 pt) with half the screen empty
	-- → { fit, cx, cy }: scale + centre of the canvas (screen px, root space)
	local function place(a: Vector2, origin: Vector2?)
		local w, h = fitW, fitH
		if props.phoneFit and UiTheme.Tier(a) == "phone" then
			w, h = props.phoneFit.X, props.phoneFit.Y
		end
		local s = SafeArea.get(a, origin)
		local x0, y0 = s.left + GAP_SIDE, s.top + GAP_TOP
		local x1, y1 = a.X - s.right - GAP_SIDE, a.Y - s.bottom - GAP_BOTTOM
		local aw, ah = math.max(1, x1 - x0), math.max(1, y1 - y0)
		-- the canvas itself must fit too (a window may be bigger than its fit reference)
		local k = math.min(aw / math.max(w, size.X), ah / math.max(h, size.Y))
		k = math.min(k, aw / w, ah / h)
		return { fit = k, cx = math.floor((x0 + x1) / 2 + 0.5), cy = math.floor((y0 + y1) / 2 + 0.5) }
	end
	local pl, setPl = React.useState({ fit = 1, cx = 0, cy = 0, sx = 0.5 })
	local fit = pl.fit
	local rootRef = React.useRef(nil)
	local function remeasure()
		local rbx = rootRef.current
		if rbx and rbx.AbsoluteSize.X > 0 then
			local n = place(rbx.AbsoluteSize, rbx.AbsolutePosition)
			setPl(function(old)
				if old.fit == n.fit and old.cx == n.cx and old.cy == n.cy then
					return old
				end
				return n
			end)
		end
	end
	React.useEffect(function()
		local c = SafeArea.changed:Connect(function()
			task.defer(remeasure)
		end)
		return function()
			c:Disconnect()
		end
	end, {})
	local open, animOpen = useTween(M.OpenScaleFrom)
	local fade, animFade = useTween(0)

	React.useEffect(function()
		if props.visible ~= false then
			animOpen(1, M.OpenTime, Enum.EasingStyle.Back, Enum.EasingDirection.Out, M.OpenScaleFrom)
			animFade(1, M.FadeTime, Enum.EasingStyle.Quad, Enum.EasingDirection.Out, 0)
		else
			animOpen(M.CloseScaleTo, M.CloseTime, Enum.EasingStyle.Quad, Enum.EasingDirection.In)
			animFade(0, M.CloseTime, Enum.EasingStyle.Quad, Enum.EasingDirection.In, nil, nil, function()
				if props.onClosed then
					props.onClosed()
				end
			end)
		end
	end, { props.visible })

	local ctx = React.useMemo(function()
		local v = table.clone(parent)
		v.id = props.id
		v.accent = accent
		v.fade = fade
		return v
	end, { parent, props.id })

	local dotTile = math.max(6, 140 * fit)
	-- BladeArena: dim with a hole (props.hole, screen px) — measured against the root frame
	local holeDim = nil
	local root = rootRef.current
	if props.hole and root and root.AbsoluteSize.X > 0 then
		local o = root.AbsolutePosition
		holeDim = e(HoleDim, {
			screen = root.AbsoluteSize,
			hx = props.hole.pos.X - o.X,
			hy = props.hole.pos.Y - o.Y,
			hw = props.hole.size.X,
			hh = props.hole.size.Y,
			tile = dotTile,
		})
	end
	return e(WindowContext.Provider, { value = ctx }, {
		Root = e("Frame", {
			Size = UDim2.fromScale(1, 1),
			BackgroundTransparency = 1,
			[React.Change.AbsoluteSize] = function(rbx)
				rootRef.current = rbx
				remeasure()
			end,
			ref = function(rbx)
				rootRef.current = rbx
				if rbx and rbx.AbsoluteSize.X > 0 then
					task.defer(remeasure)
				end
			end,
		}, {
			Dim = e("CanvasGroup", {
				Size = UDim2.fromScale(1, 1),
				BackgroundColor3 = UiTheme.Color.InkDeep,
				BackgroundTransparency = if holeDim then 1 else UiTheme.Alpha.Dim,
				GroupTransparency = fade:map(function(f)
					return 1 - f
				end),
				ZIndex = 1,
			}, {
				VignetteY = not holeDim and e("Frame", {
					Name = "VignetteY",
					Size = UDim2.fromScale(1, 1),
					BackgroundColor3 = UiTheme.Color.InkDeep,
					BorderSizePixel = 0,
					ZIndex = 0,
				}, { G = e("UIGradient", { Transparency = VIGNETTE, Rotation = 90 }) }) or nil,
				VignetteX = not holeDim and e("Frame", {
					Name = "VignetteX",
					Size = UDim2.fromScale(1, 1),
					BackgroundColor3 = UiTheme.Color.InkDeep,
					BorderSizePixel = 0,
					ZIndex = 0,
				}, { G = e("UIGradient", { Transparency = VIGNETTE, Rotation = 0 }) }) or nil,
				Dots = not holeDim and e(Dots, { tile = dotTile, transparency = UiTheme.Alpha.DotsDim + 0.02, speed = UiTheme.DotsCfg.Speed * fit, animate = true }) or nil,
				Hole = holeDim,
				Block = e("TextButton", { -- swallows clicks on the scene behind the window
					Text = "", Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1, AutoButtonColor = false, ZIndex = 0,
				}),
			}),
			Canvas = e("Frame", {
				Name = "WindowCanvas",
				Size = UDim2.fromOffset(size.X, size.Y),
				Position = if pl.cx > 0 then UDim2.fromOffset(pl.cx, pl.cy) else UDim2.fromScale(0.5, 0.5),
				AnchorPoint = Vector2.new(0.5, 0.5),
				BackgroundTransparency = 1,
				ZIndex = 2,
			}, {
				Scale = e("UIScale", {
					Scale = open:map(function(o)
						return fit * o
					end),
				}),
				-- ui-phone v2 (Daniil 12.11: «WIPEOUT — странный заголовок»): titlePlate = the title on a rounded
				-- accent plate centred at the top of the window (results); default = icon + title top-left
				TitlePlate = props.titlePlate and e("CanvasGroup", {
					Name = "TitlePlate",
					Size = UDim2.fromOffset(480, 88),
					Position = UDim2.new(0.5, 0, 0, 14),
					AnchorPoint = Vector2.new(0.5, 0),
					BackgroundTransparency = 1,
					GroupTransparency = fade:map(function(f)
						return 1 - f
					end),
					ZIndex = 5,
				}, {
					P = e(Plate, {
						size = UDim2.new(1, -8, 1, -8),
						position = UDim2.fromScale(0.5, 0.5),
						anchor = Vector2.new(0.5, 0.5),
						fill = accent.Pill or accent.Panel,
						edge = accent.Edge,
						thickness = 4,
						corner = 26,
						dots = 110,
					}, {
						Title = e(StrokeText, {
							text = props.title or "",
							textSize = props.headerSize or 54,
							scaled = true,
							thickness = 3,
							stroke = accent.Edge,
							size = UDim2.new(1, -40, 1, -14),
							position = UDim2.fromScale(0.5, 0.5),
							anchor = Vector2.new(0.5, 0.5),
							zIndex = 4,
						}),
					}),
				}) or nil,
				Head = not props.titlePlate and e("CanvasGroup", {
					Size = UDim2.fromOffset(440, 112),
					BackgroundTransparency = 1,
					GroupTransparency = fade:map(function(f)
						return 1 - f
					end),
					ZIndex = 5,
				}, {
					Icon = (function()
						local image = props.icon or ({
							Boards = UiTheme.Img.Boards,
							Shop = UiTheme.Img.Shop,
							Settings = UiTheme.Img.Settings,
							Daily = UiTheme.Img.Daily,
							Zones = UiTheme.Img.Star,
							Results = UiTheme.Img.Star,
							Locker = UiTheme.Img.Boards,
						})[props.id]
						if image then
							return e("ImageLabel", {
								Name = "Icon",
								Image = image,
								BackgroundTransparency = 1,
								Size = UDim2.fromOffset(72, 64),
								Position = UDim2.fromOffset(30, 26),
								ScaleType = Enum.ScaleType.Fit,
								ZIndex = 6,
							})
						end
						return e("Frame", { -- NEED_ICON_<id>: header icon, no art yet
							Name = "NEED_ICON_" .. tostring(props.id),
							Size = UDim2.fromOffset(72, 64),
							Position = UDim2.fromOffset(30, 26),
							BackgroundColor3 = accent.Title,
							BackgroundTransparency = 0.55,
						}, {
							Corner = e("UICorner", { CornerRadius = UDim.new(0, 14) }),
							Edge = e("UIStroke", { Color = accent.Edge, Thickness = 2.5 }),
						})
					end)(),
					Title = e(StrokeText, {
						text = props.title or "",
						textSize = props.headerSize or 54,
						color = accent.Title,
						thickness = 2.5,
						xAlign = Enum.TextXAlignment.Left,
						size = UDim2.fromOffset(320, 60),
						position = UDim2.fromOffset(112, 28),
					}),
				}) or nil,
				-- ui-phone v3: rounded-square X (v2 was round), its centre on the title row (y 58), 16 px in from the canvas' right edge
				Close = props.onClose and e(CloseButton, {
					position = UDim2.new(1, -(16 + 34), 0, 58),
					zIndex = 6,
					onActivated = props.onClose,
				}) or nil,
				Content = e("Frame", { Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1, ZIndex = 3 }, props.children),
			}),
		}),
	})
end

return Window
