--!nonstrict
-- BladeArena (ui-snowstyle 20.11): copy of Snowboard/src/client/ui/util/SafeArea.luau, unchanged.
-- SafeArea (ui-phone v2, 12.11): the screen rect a window may use — below the Roblox top bar (GuiService.TopbarInset,
-- the row of Roblox buttons, 58 pt on a phone) and inside the device safe insets (notch / rounded corners).
-- Our ScreenGuis use IgnoreGuiInset = true (dim / HUD reach the screen edge), so the window has to keep out of these
-- zones itself. The device insets are read from one empty helper ScreenGui «SnowSafeArea» (ScreenInsets =
-- DeviceSafeInsets) — Roblox gives no direct API for them. Stories / no LocalPlayer: only the top bar.
-- SafeArea.get(): { left, top, right, bottom } insets in screen px (offsets from each screen edge, ≥ 0).
-- SafeArea.changed: fires when any of them may have changed.
local Players = game:GetService("Players")
local GuiService = game:GetService("GuiService")

local SafeArea = {}
local bindable = Instance.new("BindableEvent")
SafeArea.changed = bindable.Event

local frame: Frame? = nil
local function helper(): Frame?
	if frame and frame.Parent then
		return frame
	end
	local lp = Players.LocalPlayer
	local pg = lp and lp:FindFirstChildOfClass("PlayerGui")
	if not pg then
		return nil
	end
	local g = pg:FindFirstChild("SnowSafeArea")
	if not g then
		g = Instance.new("ScreenGui")
		g.Name = "SnowSafeArea"
		g.ResetOnSpawn = false
		g.IgnoreGuiInset = true
		g.ScreenInsets = Enum.ScreenInsets.DeviceSafeInsets
		g.DisplayOrder = -100
		local f = Instance.new("Frame")
		f.Name = "Safe"
		f.Size = UDim2.fromScale(1, 1)
		f.BackgroundTransparency = 1
		f.Parent = g
		g.Parent = pg
		f:GetPropertyChangedSignal("AbsoluteSize"):Connect(function()
			bindable:Fire()
		end)
		f:GetPropertyChangedSignal("AbsolutePosition"):Connect(function()
			bindable:Fire()
		end)
	end
	frame = g:FindFirstChild("Safe")
	return frame
end

GuiService:GetPropertyChangedSignal("TopbarInset"):Connect(function()
	bindable:Fire()
end)

-- screen / origin = AbsoluteSize / AbsolutePosition of a full-screen frame in an IgnoreGuiInset ScreenGui (the window
-- root). NB: Roblox reports AbsolutePosition of IgnoreGuiInset GUIs shifted by −GuiInset (y = −58 at the screen top),
-- so everything is measured relative to that origin.
function SafeArea.get(screen: Vector2, origin: Vector2?)
	local o = origin or Vector2.zero
	local left, top, right, bottom = 0, 0, 0, 0
	local f = helper()
	if f and f.AbsoluteSize.X > 0 then
		local a = f.AbsolutePosition - o
		left = math.max(0, a.X)
		top = math.max(0, a.Y)
		right = math.max(0, screen.X - (a.X + f.AbsoluteSize.X))
		bottom = math.max(0, screen.Y - (a.Y + f.AbsoluteSize.Y))
	end
	local tb = GuiService.TopbarInset
	top = math.max(top, tb.Max.Y) -- the Roblox button row (0 in edit-mode stories)
	return { left = left, top = top, right = right, bottom = bottom }
end

return SafeArea
