--!nonstrict
-- Hoarcekat mount (Snowboard). Path: ReplicatedStorage.UI.stories. A story returns function(target) → cleanup.
-- The UI lives in StarterPlayerScripts.Client.ui and talks to the game only through ui/Bridge (RunClient / Ride /
-- LocalPlayer). A story therefore works on a CLONE of that folder where Bridge is replaced by stories/MockBridge:
-- the real components, mock data, no game and no network. Every mount makes a fresh clone (fresh module state) and
-- destroys it in cleanup, so reopening a story starts clean.
--   mount.story(kind, setup, make)   kind "pc" (1920×1080) | "phone" (844×390) | "board" (1170×670, leaderboard ×2);
--                                    setup(env) fills the mock; make(env) → React element, or a function(stage) → stop()
--                                    for non-React screens (world/LeaderBoard)
--   env = { React, ReactRoblox, Bridge, Mock, req("hud.RideHud"), spawn(fn), loop(period, fn), destroy() }
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local StarterPlayer = game:GetService("StarterPlayer")

local mount = {}

local SIZES = { pc = Vector2.new(1920, 1080), phone = Vector2.new(844, 390), board = Vector2.new(1170, 670) }

function mount.client(): Instance
	local c = StarterPlayer:FindFirstChild("StarterPlayerScripts") and StarterPlayer.StarterPlayerScripts:FindFirstChild("Client")
	assert(c, "[stories] StarterPlayerScripts.Client is missing (is Rojo synced?)")
	return c
end

local function mockModule(): ModuleScript
	local ui = ReplicatedStorage:WaitForChild("UI")
	local m = script.Parent:FindFirstChild("MockBridge") or ui:WaitForChild("stories"):WaitForChild("MockBridge")
	return m
end

function mount.env()
	local pk = ReplicatedStorage:WaitForChild("Packages")
	local React = require(pk:WaitForChild("React"))
	local ReactRoblox = require(pk:WaitForChild("ReactRoblox"))
	-- the clone lives under ReplicatedStorage.UI (Rojo ignores unknown children there) and is destroyed in cleanup
	local home = ReplicatedStorage:FindFirstChild("UI") or ReplicatedStorage
	local holder = Instance.new("Folder")
	holder.Name = "__StoryUI"
	local ui = mount.client():WaitForChild("ui"):Clone()
	ui.Bridge:Destroy()
	local mock = mockModule():Clone()
	mock.Name = "Bridge"
	mock.Parent = ui
	ui.Parent = holder
	holder.Parent = home

	local Bridge = require(mock)
	local env = { React = React, ReactRoblox = ReactRoblox, Bridge = Bridge, Mock = Bridge.Mock, ui = ui }

	function env.req(path: string)
		local o = ui
		for part in string.gmatch(path, "[^%.]+") do
			o = o:WaitForChild(part)
		end
		return require(o)
	end
	function env.spawn(fn)
		return Bridge.Mock.spawn(fn)
	end
	-- run fn() now and then every `period` s while the story is open
	function env.loop(period: number, fn)
		return Bridge.Mock.spawn(function()
			task.wait(0.5) -- React mounts and connects the signals on the next frames
			while true do
				fn()
				task.wait(period)
			end
		end)
	end
	function env.destroy()
		Bridge.Mock.destroy()
		holder:Destroy()
	end
	return env
end

-- scrollable stage of the fixed design size (the Hoarcekat widget is usually smaller than 1920×1080)
function mount.stage(target: Instance, kind: string)
	local size = SIZES[kind] or SIZES.pc
	local scroll = Instance.new("ScrollingFrame")
	scroll.Name = "StoryScroll"
	scroll.Size = UDim2.fromScale(1, 1)
	scroll.BackgroundColor3 = Color3.fromRGB(24, 28, 40)
	scroll.BorderSizePixel = 0
	scroll.ScrollBarThickness = 8
	scroll.AutomaticCanvasSize = Enum.AutomaticSize.XY
	scroll.CanvasSize = UDim2.new()
	scroll.ScrollingDirection = Enum.ScrollingDirection.XY
	local pad = Instance.new("UIPadding")
	pad.PaddingLeft, pad.PaddingTop, pad.PaddingRight, pad.PaddingBottom = UDim.new(0, 12), UDim.new(0, 12), UDim.new(0, 12), UDim.new(0, 12)
	pad.Parent = scroll
	local stage = Instance.new("Frame")
	stage.Name = "Stage_" .. kind
	stage.Size = UDim2.fromOffset(size.X, size.Y)
	stage.BackgroundColor3 = Color3.fromRGB(150, 188, 222) -- snowy-sky backdrop so HUD text is judged on a light background
	stage.BorderSizePixel = 0
	stage.ClipsDescendants = true
	local g = Instance.new("UIGradient")
	g.Color = ColorSequence.new(Color3.fromRGB(120, 168, 214), Color3.fromRGB(226, 238, 248))
	g.Rotation = 90
	g.Parent = stage
	stage.Parent = scroll
	scroll.Parent = target
	return stage, scroll
end

function mount.story(kind: string, setup, make)
	return function(target: Instance)
		local env = mount.env()
		if setup then
			setup(env)
		end
		local stage, scroll = mount.stage(target, kind)
		-- windows are laid out for ZIndexBehavior.Sibling (as the game's ScreenGui); Hoarcekat's widget may be Global
		local lc = target:FindFirstAncestorWhichIsA("LayerCollector")
		local was = lc and lc.ZIndexBehavior
		if lc then
			lc.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
		end
		local made = make(env)
		local root, stop
		if type(made) == "function" then
			stop = made(stage)
		else
			root = env.ReactRoblox.createRoot(stage)
			root:render(made)
		end
		return function()
			scroll.Visible = false
			if stop then
				stop()
			end
			if root then
				root:unmount()
			end
			if lc and was then
				lc.ZIndexBehavior = was
			end
			-- let React finish removing its instances before the stage and the module clone go away
			task.delay(0.3, function()
				env.destroy()
				scroll:Destroy()
			end)
		end
	end
end

return mount
