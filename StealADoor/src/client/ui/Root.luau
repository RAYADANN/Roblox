--!nonstrict
-- Root (ui v1): the whole screen UI in one React tree.
--   layers (ZIndex): HUD 1 · chase vignette / hints 2 · world banner 3 · windows 5 · skip 6 · announce 7 · toasts 8 ·
--   unpack popup 9. Feed (signals → toasts / windows) renders nothing.
--   Layout context: measured AbsoluteSize of the root → { size, scale = Layout.Hud(size), tier }.
--   Windows context: WindowStore (one window at a time; a closing window stays mounted until its close motion ends).
-- Props: hudGui (game: the HUD goes through a portal into this ScreenGui — CoreUISafeInsets keeps it out of the
-- Roblox top bar and the notch; nil in stories → inline), initial = { id, args } (stories: a window open from the
-- start), noHud (stories), chase / banner / skip (stories: initial state of those overlays).
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Packages = ReplicatedStorage:WaitForChild("Packages")
local React = require(Packages.React)
local ReactRoblox = require(Packages.ReactRoblox)
local ui = script.Parent
local Context = require(ui.Context)
local Layout = require(ui.util.Layout)
local WindowStore = require(ui.WindowStore)
local Registry = require(ui.windows.Registry)
local Hud = require(ui.hud.Hud)
local Toasts = require(ui.overlays.Toasts)
local Announce = require(ui.overlays.Announce)
local UnpackPopup = require(ui.overlays.UnpackPopup)
local ChaseHint = require(ui.overlays.ChaseHint)
local WorldBanner = require(ui.overlays.WorldBanner)
local SkipButton = require(ui.overlays.SkipButton)
local Feed = require(ui.overlays.Feed)

local e = React.createElement

local function layer(z: number, child)
	return e("Frame", { BackgroundTransparency = 1, Size = UDim2.fromScale(1, 1), ZIndex = z }, { Item = child })
end

local function useWindows(initial)
	local cur, setCur = React.useState(function()
		if initial then
			return { id = initial.id, args = initial.args or {}, visible = true, n = 0 }
		end
		return nil
	end)
	React.useEffect(function()
		local c = WindowStore.changed:Connect(function(id, args)
			setCur(function(old)
				if id then
					return { id = id, args = args or {}, visible = true, n = (old and old.n or 0) + 1 }
				end
				return if old then { id = old.id, args = old.args, visible = false, n = old.n } else nil
			end)
		end)
		return function()
			c:Disconnect()
		end
	end, {})
	local ctx = React.useMemo(function()
		return {
			open = WindowStore.open,
			close = function()
				if WindowStore.get() then
					WindowStore.close()
				else -- story window opened by props.initial
					setCur(function(old)
						return if old then { id = old.id, args = old.args, visible = false, n = old.n } else nil
					end)
				end
			end,
			current = if cur and cur.visible then cur.id else nil,
		}
	end, { cur })
	return cur, setCur, ctx
end

local function Root(props)
	local size, setSize = React.useState(Vector2.new(1280, 720))
	local cur, setCur, ctx = useWindows(props.initial)
	local rootRef = React.useRef(nil)
	React.useEffect(function()
		-- AbsoluteSize may already be final before the Change listener exists
		task.defer(function()
			local rbx = rootRef.current
			if rbx and rbx.AbsoluteSize.X > 0 then
				setSize(rbx.AbsoluteSize)
			end
		end)
		return nil
	end, {})
	local layout = React.useMemo(function()
		return { size = size, scale = Layout.Hud(size), tier = Layout.Tier(size) }
	end, { size })

	local win = cur and Registry[cur.id]
	local windowEl = win
		and e(win, {
			key = cur.id .. "_" .. cur.n,
			args = cur.args,
			visible = cur.visible,
			onClose = ctx.close,
			onClosed = function()
				setCur(function(old)
					if old and old.id == cur.id and not old.visible then
						return nil
					end
					return old
				end)
			end,
		})

	local hud = if props.noHud then nil else e(Hud)
	if hud and props.hudGui then
		hud = ReactRoblox.createPortal(e(Context.Layout.Provider, { value = layout }, {
			Windows = e(Context.Windows.Provider, { value = ctx }, { Hud = hud }),
		}), props.hudGui)
	end

	return e(Context.Layout.Provider, { value = layout }, {
		Windows = e(Context.Windows.Provider, { value = ctx }, {
			Root = e("Frame", {
				BackgroundTransparency = 1,
				Size = UDim2.fromScale(1, 1),
				[React.Change.AbsoluteSize] = function(rbx)
					local s = rbx.AbsoluteSize
					if s.X > 0 and s.Y > 0 then
						setSize(s)
					end
				end,
				ref = rootRef,
			}, {
				Hud = layer(1, hud),
				Chase = layer(2, e(ChaseHint, { initial = props.chase })),
				Banner = layer(3, e(WorldBanner, { initial = props.banner })),
				Window = layer(5, windowEl),
				Skip = layer(6, e(SkipButton, { initial = props.skip })),
				Announce = layer(7, e(Announce)),
				Toasts = layer(8, e(Toasts.Component)),
				Unpack = layer(9, e(UnpackPopup)),
				Feed = e(Feed),
			}),
		}),
	})
end

return Root
