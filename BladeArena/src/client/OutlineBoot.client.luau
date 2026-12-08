--!strict
-- Запуск обводки бойцов (gameplay_v2). Отдельный LocalScript, чтобы не править общий init.client.luau.

local clientRoot = script.Parent
local combatFolder = clientRoot:WaitForChild("combat")
local CombatClient = require(combatFolder:WaitForChild("CombatClient") :: ModuleScript)
local EnemyOutline = require(combatFolder:WaitForChild("EnemyOutline") :: ModuleScript)

EnemyOutline.start(CombatClient)
