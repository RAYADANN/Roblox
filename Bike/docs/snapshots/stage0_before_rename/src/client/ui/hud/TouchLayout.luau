--!strict
-- TouchLayout (Snowboard ui, tutorial 11.11): where the phone ride buttons sit, in HUD design px (Canvas «hud»).
-- One source for hud/TouchControls (draws them) and hud/TutorialHint (points at them). x/y = centre from the
-- bottom-right corner (buttons) or the bottom-left (stick); size = button diameter (TouchControls LOOK sizes).
local TouchLayout = {
	-- ui-touch v2 (12.11, Daniil «кнопки слишком большие»): 3 buttons only (BRAKE / SWITCH / R gone), sizes ×0.86 on a
	-- phone → JUMP ≈ 69 pt, TUCK/GRAB and BOOST ≈ 55 pt. Arc around JUMP: radius 96 design px, TUCK at 100°, BOOST at
	-- 160° (0° = right, counter-clockwise) — hit zones (+10 px each side) never overlap.
	Jump = { fromRight = 76, fromBottom = 72, size = 80 },
	Tuck = { fromRight = 93, fromBottom = 167, size = 64 }, -- GRAB in the air
	Boost = { fromRight = 166, fromBottom = 105, size = 64 },
	-- ui-phone v2 (12.11): bottom 60 → 48 — the trick column on the left (RideHud columnLayout) touched the ring's top
	Stick = { fromLeft = 150, bottom = 48, size = 190 }, -- resting ring: bottom edge 48 px above the screen bottom
}

-- UDim2 of a button's centre (TouchControls ActionBtn anchor = 0.5, 0.5)
function TouchLayout.Pos(key: string): UDim2
	local b = (TouchLayout :: any)[key]
	return UDim2.new(1, -b.fromRight, 1, -b.fromBottom)
end

-- centre in design px for a canvas dw × dh
function TouchLayout.Centre(key: string, dw: number, dh: number): Vector2
	local b = (TouchLayout :: any)[key]
	if b.fromLeft then
		return Vector2.new(b.fromLeft, dh - b.bottom - b.size / 2)
	end
	return Vector2.new(dw - b.fromRight, dh - b.fromBottom)
end

return TouchLayout
