--!strict
-- Audio Boot (sound v2): шины → музыка → проигрыватель → 3D хранителя → подписки на сигналы Run и Systems.
-- Свой LocalScript: чужие Boot не трогаем. Run/Systems — те же ModuleScript-таблицы, что и у основного Boot
-- (require кэшируется), поэтому порядок запуска не важен: сигналы создаются при загрузке модуля.
local client = script.Parent.Parent -- StarterPlayerScripts.Client

local Groups = require(script.Parent:WaitForChild("Groups"))
local Music = require(script.Parent:WaitForChild("Music"))
local Sfx = require(script.Parent:WaitForChild("Sfx"))
local Guardian3D = require(script.Parent:WaitForChild("Guardian3D"))
local Events = require(script.Parent:WaitForChild("Events"))

local Systems = require(client:WaitForChild("Systems")) :: any
local Run = require(client:WaitForChild("Run")) :: any

Groups.Start()
Music.Start()
Sfx.Start()
Guardian3D.Start()
Events.Start(Run, Systems)

print("[Audio] ready")
