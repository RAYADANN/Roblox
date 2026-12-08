--!strict
-- Hoarcekat: ReplicatedStorage.UI.stories.PadSign — Табличка над площадкой дуэли

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local React = require(ReplicatedStorage:WaitForChild("Packages").React)
local mount = require(script.Parent.mount)
local PadSign = require(script.Parent.Parent.world.PadSign)

-- В игре это BillboardGui над площадкой; здесь — две таблички рядом (пустая и с ожидающим).
return mount.screen(React.createElement("Frame", { BackgroundTransparency = 1, Size = UDim2.fromScale(1, 1) }, {
	Empty = React.createElement("Frame", { BackgroundTransparency = 1, Position = UDim2.fromOffset(40, 40), Size = UDim2.fromOffset(170, 80) }, {
		S = React.createElement(PadSign, { mode = "2v2", waiting = 0, capacity = 4 }),
	}),
	Busy = React.createElement("Frame", { BackgroundTransparency = 1, Position = UDim2.fromOffset(240, 40), Size = UDim2.fromOffset(170, 80) }, {
		S = React.createElement(PadSign, { mode = "1v1", waiting = 1, capacity = 2 }),
	}),
}))
