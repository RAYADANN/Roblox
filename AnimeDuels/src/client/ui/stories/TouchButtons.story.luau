--!strict
-- Hoarcekat: ReplicatedStorage.UI.stories.TouchButtons — мобильные кнопки боя (вид телефона).
-- Боевой HUD без бейджей клавиш + кнопки справа. Кольцо TECH и заряд BLADE — на моках.

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local React = require(ReplicatedStorage:WaitForChild("Packages").React)
local ReactRoblox = require(ReplicatedStorage:WaitForChild("Packages").ReactRoblox)

local Mocks = require(script.Parent.Mocks)
local Scaled = require(script.Parent.Parent.kit.Scaled)
local CombatHud = require(script.Parent.Parent.hud.CombatHud)
local TouchButtons = require(script.Parent.Parent.hud.TouchButtons)

return function(target: Instance)
	local root = ReactRoblox.createRoot(target)
	root:render(React.createElement(Scaled, { name = "Story" }, {
		Hud = React.createElement(CombatHud, {
			match = Mocks.match("Round"),
			combat = Mocks.combat(),
			feed = Mocks.feed(),
			roundKills = {},
			callout = nil,
			showKeys = false,
			showTech = false,
		}),
	}))
	local noop = function() end
	local frame = TouchButtons.build(target, {
		onShoot = noop,
		onBladeBegin = noop,
		onBladeEnd = noop,
		onTechnique = noop,
		onJump = noop,
		onSwap = noop,
	})
	TouchButtons.setWeapon("Gun", 0.5)
	TouchButtons.setCooldown(0.55, 3.3)
	TouchButtons.setCharge(0.6)
	return function()
		root:unmount()
		frame:Destroy()
	end
end
