--!strict
-- Hoarcekat: ReplicatedStorage.UI.stories.CaseReveal — Кейс: выпавший предмет + CLAIM

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local React = require(ReplicatedStorage:WaitForChild("Packages").React)
local mount = require(script.Parent.mount)
local Mocks = require(script.Parent.Mocks)
local CaseWindow = require(script.Parent.Parent.windows.CaseWindow)

return mount.scaled(React.createElement(CaseWindow, {
	profile = Mocks.profile(),
	previewPhase = "reveal",
	previewItem = "SeriesC_Blade",
	openCase = function(_caseId, cb) task.delay(0.3, cb, "SeriesB_Blade") end,
	onClose = function() print("close") end,
}))
