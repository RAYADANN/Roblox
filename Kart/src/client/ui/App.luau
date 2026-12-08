--!nonstrict
-- App (ui-react 07.11): root of the React UI (one ReactRoblox root in ScreenGui «KartUI», see KartUI.client.luau).
-- Renders the ONE open window from WindowStore (windows/Registry), keeps it mounted while its close animation plays,
-- hides the lobby / match HUDs while a window is open (game only) and gives WindowContext to everything below.
-- Props: playerGui (game: HUDs to hide), openLegacy(name) (game: open an old StarterGui window, e.g. KartShop),
-- initial = { id, args } (stories: start with a window open without touching WindowStore).
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local React = require(ReplicatedStorage:WaitForChild("Packages").React)
local UiTheme = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("UiTheme"))
local WindowStore = require(script.Parent.WindowStore)
local WindowContext = require(script.Parent.context.WindowContext)
local Registry = require(script.Parent.windows.Registry)

local e = React.createElement
local HUDS = { "KartLobby", "KartHUD", "CombatHud" } -- old ScreenGuis hidden under a window

local function App(props)
	local cur, setCur = React.useState(function()
		if props.initial then
			return { id = props.initial.id, args = props.initial.args or {}, visible = true, n = 0 }
		end
		local id, args = WindowStore.get()
		return id and { id = id, args = args, visible = true, n = 0 } or nil
	end)

	React.useEffect(function()
		local function apply(id, args)
			setCur(function(old)
				if id then
					return { id = id, args = args or {}, visible = true, n = (old and old.n or 0) + 1 }
				end
				return old and { id = old.id, args = old.args, visible = false, n = old.n } or nil
			end)
		end
		-- a window opened between the first render and this connection (daily popup on join)
		local id, args = WindowStore.get()
		if id then
			apply(id, args)
		end
		local c = WindowStore.changed:Connect(apply)
		return function()
			c:Disconnect()
		end
	end, {})

	-- hide the HUDs while a window is mounted (game only)
	local shown = cur ~= nil
	React.useEffect(function()
		local pg = props.playerGui
		if not (shown and pg) then
			return nil
		end
		local hidden = {}
		for _, name in HUDS do
			local g = pg:FindFirstChild(name)
			if g and g:IsA("ScreenGui") and g.Enabled then
				g.Enabled = false
				table.insert(hidden, g)
			end
		end
		return function()
			for _, g in hidden do
				if g.Parent then
					g.Enabled = true
				end
			end
		end
	end, { shown })

	local ctx = React.useMemo(function()
		return {
			open = WindowStore.open,
			close = function(id)
				if WindowStore.isOpen() then
					WindowStore.close(id)
				else -- story: the window was opened by props.initial
					setCur(function(old)
						return old and { id = old.id, args = old.args, visible = false, n = old.n } or nil
					end)
				end
			end,
			current = cur and cur.visible and cur.id or nil,
			args = cur and cur.args,
			accent = UiTheme.Windows.Inventory,
			openLegacy = props.openLegacy,
		}
	end, { cur })

	local win = cur and Registry[cur.id]
	if cur and not win then
		warn(("[UI] window %q is not in ui/windows/Registry"):format(tostring(cur.id)))
	end
	return e(WindowContext.Provider, { value = ctx }, {
		-- key = id + open counter: reopening replays the open motion
		[cur and (cur.id .. "_" .. cur.n) or "None"] = win and e(win, {
			args = cur.args,
			visible = cur.visible,
			onClosed = function()
				setCur(function(old)
					if old and old.id == cur.id and not old.visible then
						return nil
					end
					return old
				end)
			end,
		}) or nil,
	})
end

return App
