--!nonstrict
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

local e = React.createElement
local M = UiTheme.Motion
local REF = Vector2.new(1295, 826) -- design canvas of the big windows (KartShop / Inventory / BucksShop)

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
	local function fitOf(a: Vector2): number
		local w, h = fitW, fitH
		if props.phoneFit and UiTheme.Tier(a) == "phone" then
			w, h = props.phoneFit.X, props.phoneFit.Y
		end
		return math.min(a.X / w, a.Y / h)
	end
	local fit, setFit = React.useState(1)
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
	return e(WindowContext.Provider, { value = ctx }, {
		Root = e("Frame", {
			Size = UDim2.fromScale(1, 1),
			BackgroundTransparency = 1,
			[React.Change.AbsoluteSize] = function(rbx)
				setFit(fitOf(rbx.AbsoluteSize))
			end,
			ref = function(rbx)
				if rbx then
					local a = rbx.AbsoluteSize
					if a.X > 0 then
						task.defer(setFit, fitOf(a))
					end
				end
			end,
		}, {
			Dim = e("CanvasGroup", {
				Size = UDim2.fromScale(1, 1),
				BackgroundColor3 = UiTheme.Color.InkDeep,
				BackgroundTransparency = UiTheme.Alpha.Dim,
				GroupTransparency = fade:map(function(f)
					return 1 - f
				end),
				ZIndex = 1,
			}, {
				Dots = e(Dots, { tile = dotTile, transparency = UiTheme.Alpha.DotsDim + 0.02, speed = UiTheme.DotsCfg.Speed * fit, animate = true }),
				Block = e("TextButton", { -- swallows clicks on the scene behind the window
					Text = "", Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1, AutoButtonColor = false, ZIndex = 0,
				}),
			}),
			Canvas = e("Frame", {
				Size = UDim2.fromOffset(size.X, size.Y),
				Position = UDim2.fromScale(0.5, 0.5),
				AnchorPoint = Vector2.new(0.5, 0.5),
				BackgroundTransparency = 1,
				ZIndex = 2,
			}, {
				Scale = e("UIScale", {
					Scale = open:map(function(o)
						return fit * o
					end),
				}),
				Head = e("CanvasGroup", {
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
				}),
				Close = props.onClose and e(CloseButton, {
					position = UDim2.new(1, -59, 0, 60),
					zIndex = 6,
					onActivated = props.onClose,
				}) or nil,
				Content = e("Frame", { Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1, ZIndex = 3 }, props.children),
			}),
		}),
	})
end

return Window
