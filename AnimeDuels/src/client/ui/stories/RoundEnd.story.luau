--!strict
-- Hoarcekat: ReplicatedStorage.UI.stories.RoundEnd — Экран между раундами: ROUND WON + счёт + кто кого убил

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local React = require(ReplicatedStorage:WaitForChild("Packages").React)
local mount = require(script.Parent.mount)
local Mocks = require(script.Parent.Mocks)
local CombatHud = require(script.Parent.Parent.hud.CombatHud)

-- result = "A" (наш раунд), "B" (их), "Draw".
return mount.scaled(React.createElement(CombatHud, {
	match = Mocks.match("RoundEnd", { result = "A", scoreA = 4, scoreB = 2 }),
	combat = Mocks.combat(),
	feed = Mocks.feed(),
	roundKills = Mocks.feed(),
	callout = nil,
	showKeys = true,
	showTech = true,
}))
