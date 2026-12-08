--!nonstrict
-- Context (ui v1): React contexts shared by every screen.
--   Layout  = { size: Vector2 (screen px of the UI root), scale: number (HUD design → screen), tier }
--   Windows = { open(id, args), close(), current }
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local React = require(ReplicatedStorage:WaitForChild("Packages").React)

return {
	Layout = React.createContext({ size = Vector2.new(1280, 720), scale = 1, tier = "desktop" }),
	Windows = React.createContext({
		open = function(_id: string, _args: any?) end,
		close = function() end,
		current = nil,
	}),
}
