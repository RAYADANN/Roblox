--!nonstrict
-- Hoarcekat mount (Steal a Door ui v1; pattern of Snowboard). Path: ReplicatedStorage.UI.stories. A story returns
-- function(target) → cleanup. The UI lives in StarterPlayerScripts.Client.ui and talks to the game only through
-- ui/Bridge; a story works on a CLONE of that folder where Bridge is replaced by stories/MockBridge: the real
-- components, mock data, no game, no network. Every mount = fresh clone (fresh module state), destroyed on cleanup.
--   mount.story(kind, setup, make)  kind "pc" (1920×1080) | "phone" (844×390) | "tablet" (1024×768) |
--                                   "small" (1280×720); setup(env) fills the mock; make(env) → React element, or
--                                   function(stage) → stop() for plain-Instance screens (world labels)
--   env = { React, ReactRoblox, Bridge, Mock, req("hud.Hud"), spawn(fn), loop(period, fn), destroy() }
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local StarterPlayer = game:GetService("StarterPlayer")

local mount = {}

mount.SIZES = {
	pc = Vector2.new(1920, 1080),
	phone = Vector2.new(844, 390),
	tablet = Vector2.new(1024, 768),
	small = Vector2.new(1280, 720),
}

function mount.client(): Instance
	local sps = StarterPlayer:FindFirstChild("StarterPlayerScripts")
	local c = sps and sps:FindFirstChild("Client")
	assert(c, "[stories] StarterPlayerScripts.Client is missing (is Rojo synced?)")
	return c
end

function mount.env()
	local pk = ReplicatedStorage:WaitForChild("Packages")
	local React = require(pk:WaitForChild("React"))
	local ReactRoblox = require(pk:WaitForChild("ReactRoblox"))
	local home = ReplicatedStorage:FindFirstChild("UI") or ReplicatedStorage
	local holder = Instance.new("Folder")
	holder.Name = "__StoryUI"
	local ui = mount.client():WaitForChild("ui"):Clone()
	ui.Bridge:Destroy()
	local boot = ui:FindFirstChild("Boot")
	if boot then
		boot:Destroy()
	end
	local mock = script.Parent:WaitForChild("MockBridge"):Clone()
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
	function env.loop(period: number, fn)
		return Bridge.Mock.spawn(function()
			task.wait(0.6) -- React mounts and connects the signals on the next frames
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

-- scrollable stage of the fixed device size; a daylight lobby backdrop (sky → grass) so text is judged on a light,
-- busy background like the game (studio-ui: check on the lightest background)
function mount.stage(target: Instance, kind: string)
	local size = mount.SIZES[kind] or mount.SIZES.pc
	local scroll = Instance.new("ScrollingFrame")
	scroll.Name = "StoryScroll"
	scroll.Size = UDim2.fromScale(1, 1)
	scroll.BackgroundColor3 = Color3.fromRGB(30, 26, 24)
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
	stage.BackgroundColor3 = Color3.new(1, 1, 1)
	stage.BorderSizePixel = 0
	stage.ClipsDescendants = true
	local g = Instance.new("UIGradient")
	g.Rotation = 90
	g.Color = ColorSequence.new({
		ColorSequenceKeypoint.new(0, Color3.fromRGB(120, 190, 255)),
		ColorSequenceKeypoint.new(0.55, Color3.fromRGB(200, 232, 255)),
		ColorSequenceKeypoint.new(0.56, Color3.fromRGB(120, 200, 80)),
		ColorSequenceKeypoint.new(1, Color3.fromRGB(80, 160, 50)),
	})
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
			task.delay(0.3, function()
				env.destroy()
				scroll:Destroy()
			end)
		end
	end
end

return mount
