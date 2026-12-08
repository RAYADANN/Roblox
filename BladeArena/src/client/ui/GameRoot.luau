--!strict
-- Корень UI BladeArena: экраны матча (HUD, убийство, смерть, итоги, голосование, таблица, мобильные кнопки).
-- Прежний корень шаблона (монеты/апгрейды) — docs/snapshots/ui_v1/GameRoot.luau.

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local React = require(ReplicatedStorage:WaitForChild("Packages").React)

local ArenaRoot = require(script.Parent.arena.ArenaRoot)

local function GameRoot(): React.Node
	return React.createElement(ArenaRoot)
end

return GameRoot
