--!strict
-- Hoarcekat mount. Сторис лежат в ReplicatedStorage.UI.stories (Rojo) — открывать оттуда.
-- Каждый экран оборачивается в Scaled (design space 1280×720, один UIScale), как в игре.

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local React = require(ReplicatedStorage:WaitForChild("Packages").React)
local ReactRoblox = require(ReplicatedStorage:WaitForChild("Packages").ReactRoblox)

local ViewportLayout = require(script.Parent.Parent.util.ViewportLayout)
local Scaled = require(script.Parent.Parent.kit.Scaled)

local function mountScreen(element: React.Node): (Instance) -> () -> ()
	return function(target: Instance)
		ViewportLayout.start()
		local root = ReactRoblox.createRoot(target)
		root:render(element)
		return function()
			root:unmount()
		end
	end
end

-- Экран в design space
local function scaled(element: React.Node): (Instance) -> () -> ()
	return mountScreen(React.createElement(Scaled, { name = "Story" }, { Screen = element }))
end

return {
	screen = mountScreen,
	scaled = scaled,
}
