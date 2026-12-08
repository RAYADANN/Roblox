--!strict
-- Hoarcekat: ReplicatedStorage.UI.stories.CaseOffer — Кейс: шансы и OPEN (на моке открывается)

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local React = require(ReplicatedStorage:WaitForChild("Packages").React)
local mount = require(script.Parent.mount)
local Mocks = require(script.Parent.Mocks)
local CaseWindow = require(script.Parent.Parent.windows.CaseWindow)

-- Кнопка OPEN работает на моке: через 0.3 с «выпадает» SeriesC_Blade.
return mount.scaled(React.createElement(CaseWindow, {
	profile = Mocks.profile(),
	openCase = function(_caseId, cb) task.delay(0.3, cb, "SeriesC_Blade") end,
	onClose = function() print("close") end,
}))
