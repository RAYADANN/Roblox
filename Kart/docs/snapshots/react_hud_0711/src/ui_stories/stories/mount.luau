--!nonstrict
-- Hoarcekat mount. Path: ReplicatedStorage.UI.stories (same place as the starter template).
-- A story returns function(target) → cleanup. Stage 1–2 (now): the UI lives in StarterGui templates — mount.instance
-- clones one into the Hoarcekat frame. Stage 3 (React-Lua): mount.screen(element) / mount.window(id, args, data).
local StarterGui = game:GetService("StarterGui")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local mount = {}

-- the client code folder (StarterPlayerScripts.Client in Edit): views shared with the game scripts
function mount.client(): Instance
	local c = game:GetService("StarterPlayer").StarterPlayerScripts:FindFirstChild("Client")
	assert(c, "[stories] StarterPlayerScripts.Client is missing (is Rojo synced?)")
	return c
end

-- clone StarterGui.<name> into `target`: a ScreenGui does not render inside a Frame, so its children go into a
-- full-size Frame with the ScreenGui's name and attributes (the screen scripts read their knobs from there)
function mount.clone(name: string, target: Instance): Frame
	local src = StarterGui:FindFirstChild(name)
	assert(src, ("[stories] StarterGui.%s is missing"):format(name))
	local copy = src:Clone()
	local holder = Instance.new("Frame")
	holder.Name = name
	holder.BackgroundTransparency = 1
	holder.Size = UDim2.fromScale(1, 1)
	holder.ClipsDescendants = true
	for k, v in copy:GetAttributes() do
		holder:SetAttribute(k, v)
	end
	for _, c in copy:GetChildren() do
		c.Parent = holder
	end
	copy:Destroy()
	holder.Parent = target
	return holder
end

-- story from a StarterGui template: fill(holder, target) → optional cleanup; the clone is destroyed afterwards
function mount.instance(name: string, fill: (Frame, Instance) -> (() -> ())?)
	return function(target: Instance)
		local holder = mount.clone(name, target)
		local done = fill(holder, target)
		return function()
			if done then
				done()
			end
			holder:Destroy()
		end
	end
end

-- story from React (stage 3): same contract as roblox-starter's mount.screen
function mount.screen(element)
	return function(target: Instance)
		local ReactRoblox = require(ReplicatedStorage:WaitForChild("Packages").ReactRoblox)
		local root = ReactRoblox.createRoot(target)
		root:render(element)
		return function()
			root:unmount()
		end
	end
end

-- React window story (ui-react 07.11): App with window `id` open (args) on mock player data — the same components the
-- game mounts in KartUI.client, no network. data = MockData.player (or any PlayerData-shaped table).
function mount.window(id: string, args, data)
	local ui = mount.client():WaitForChild("ui")
	local React = require(ReplicatedStorage:WaitForChild("Packages").React)
	local App = require(ui:WaitForChild("App"))
	local PlayerDataProvider = require(ui.context:WaitForChild("PlayerDataProvider"))
	local inner = mount.screen(React.createElement(PlayerDataProvider, { initial = data }, {
		App = React.createElement(App, { initial = { id = id, args = args } }),
	}))
	return function(target: Instance)
		-- the React UI is laid out for ZIndexBehavior.Sibling (as ScreenGui KartUI); Hoarcekat's widget may be Global
		local lc = target:FindFirstAncestorWhichIsA("LayerCollector")
		local was = lc and lc.ZIndexBehavior
		if lc then
			lc.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
		end
		local stop = inner(target)
		return function()
			stop()
			if lc and was then
				lc.ZIndexBehavior = was
			end
		end
	end
end

return mount
