--!strict
-- Hoarcekat: ReplicatedStorage.UI.stories.BotOffer — Предложение бота через 20 с

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local React = require(ReplicatedStorage:WaitForChild("Packages").React)
local mount = require(script.Parent.mount)
local BotOffer = require(script.Parent.Parent.lobby.BotOffer)

return mount.scaled(React.createElement(BotOffer, {
	onAccept = function() print("accept bot") end,
	onDecline = function() print("keep waiting") end,
}))
