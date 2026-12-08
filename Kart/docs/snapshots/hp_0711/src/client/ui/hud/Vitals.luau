--!nonstrict
-- Vitals (ui-hud 07.11; ui-hud2 07.11): bottom-centre HP bar (HpBar: variant HudStyle.HpVariant, A/B/C in stories)
-- with the growth level pill (LV.1 / LV.2 / KING). Daniil 07.11: no money in combat — the match coins counter and its
-- floaters are gone (old version: docs/snapshots/hud_fix_0711/src/client/ui/hud/Vitals.luau).
-- Props: my (useMatch snap.my), variant (stories only).
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local React = require(ReplicatedStorage:WaitForChild("Packages").React)
local HpBar = require(script.Parent.HpBar)

local e = React.createElement

local function Vitals(props)
	local my = props.my
	if not my then
		return nil
	end
	return e(HpBar, {
		hp = my.hp,
		maxHp = my.maxHp,
		shield = my.shield,
		invul = my.invul,
		level = my.growth and my.growth > 0 and my.growth or nil,
		variant = props.variant,
	})
end

return Vitals
