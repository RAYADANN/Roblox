--!nonstrict
-- Hud (ui v1): the always-on HUD (studio-ui §3: minimal, centre free). Every cluster = a design-px frame anchored to a
-- screen edge with ONE UIScale (Layout.Hud): menu 2 × 2 at the left middle (left thumb), Cash + Speed bottom-left,
-- Protect at the right (above the phone jump button), status chips top-centre. In a world (State ≠ Lobby) only Cash /
-- Speed stay — the chase hints own the screen (overlays/ChaseHint).
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local React = require(ReplicatedStorage:WaitForChild("Packages").React)
local ui = script.Parent.Parent
local useLayout = require(ui.hooks.useLayout)
local useData = require(ui.hooks.useData)
local Menu = require(script.Parent.Menu)
local Stats = require(script.Parent.Stats)
local Protect = require(script.Parent.Protect)
local TopChips = require(script.Parent.TopChips)

local e = React.createElement
local EDGE = 16

local function cluster(s: number, size: Vector2, anchor: Vector2, pos: UDim2, child)
	return e("Frame", {
		BackgroundTransparency = 1,
		Size = UDim2.fromOffset(size.X, size.Y),
		AnchorPoint = anchor,
		Position = pos,
	}, {
		Scale = e("UIScale", { Scale = s }),
		Item = child,
	})
end

local function Hud()
	local layout = useLayout()
	local state = useData.state()
	local s = layout.scale
	local m = EDGE * s
	local lobby = state == "Lobby"
	return e("Frame", { BackgroundTransparency = 1, Size = UDim2.fromScale(1, 1) }, {
		-- phone (short screen): the menu goes to the top-left so it never meets the Cash / Speed chips
		Menu = lobby and (if layout.tier == "phone"
			then cluster(s, Vector2.new(240, 264), Vector2.new(0, 0), UDim2.new(0, m, 0, m * 0.5), e(Menu))
			else cluster(s, Vector2.new(240, 264), Vector2.new(0, 0.5), UDim2.new(0, m, 0.45, 0), e(Menu))) or nil,
		Stats = cluster(s, Vector2.new(300, 172), Vector2.new(0, 1), UDim2.new(0, m, 1, -m), e(Stats)),
		Protect = lobby and cluster(s, Vector2.new(300, 92), Vector2.new(1, 0.5), UDim2.new(1, -m, 0.6, 0), e(Protect)) or nil,
		Top = cluster(s, Vector2.new(700, 130), Vector2.new(0.5, 0), UDim2.new(0.5, 0, 0, m * 0.5), e(TopChips)),
	})
end

return Hud
