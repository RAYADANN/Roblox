--!strict
-- Hoarcekat: ReplicatedStorage.UI.stories.CombatHud — Боевой HUD (ПК): счёт, kill-feed, DEFLECT!, слоты оружия и техника

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local React = require(ReplicatedStorage:WaitForChild("Packages").React)
local mount = require(script.Parent.mount)
local Mocks = require(script.Parent.Mocks)
local CombatHud = require(script.Parent.Parent.hud.CombatHud)

-- Поменяйте state ("Countdown" / "Round" / "Dead" / "RoundEnd") и combat-поля, чтобы увидеть состояния.
return mount.scaled(React.createElement(CombatHud, {
	match = Mocks.match("Round"),
	combat = Mocks.combat({ weapon = "Gun", gunCd = 0.4, techCd = 0.55, techLeft = 3.3 }),
	feed = Mocks.feed(),
	roundKills = {},
	callout = { id = 1, text = "DEFLECT!", color = Color3.fromRGB(120, 220, 255) },
	showKeys = true,
	showTech = true,
}))
