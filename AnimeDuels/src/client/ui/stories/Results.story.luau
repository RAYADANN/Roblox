--!strict
-- Hoarcekat: ReplicatedStorage.UI.stories.Results — Итоги матча

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local React = require(ReplicatedStorage:WaitForChild("Packages").React)
local mount = require(script.Parent.mount)
local Mocks = require(script.Parent.Mocks)
local ResultsWindow = require(script.Parent.Parent.windows.ResultsWindow)

-- result = "Win" | "Lose"
return mount.scaled(React.createElement(ResultsWindow, {
	match = Mocks.match("Results", { result = "Win", scoreA = 5, scoreB = 3, endsAt = workspace:GetServerTimeNow() + 15 }),
	reward = Mocks.reward(),
	mvpName = "Daniil",
	level = 8,
	onPlayAgain = function() print("again") end,
	onLobby = function() print("lobby") end,
}))
