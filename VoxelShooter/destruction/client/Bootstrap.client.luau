local Client = script.Parent
local ControllerLoader = require(Client.Framework.ControllerLoader)

-- replication has to finish before the controllers are counted.
--
-- LoadFrom enumerates the folder ONCE. a LocalScript in StarterPlayerScripts can
-- run before its sibling ModuleScripts have all arrived, and any that are still in
-- flight are simply not seen -- they sit in PlayerScripts looking perfectly
-- installed while never having been started.
--
-- it bites the most recently added controller, which is always the one being
-- worked on, and it presents as that feature doing nothing at all with no error
-- anywhere. found exactly that way: the round over panel never updated, while the
-- same module required and started fine when run by hand.
if not game:IsLoaded() then
	game.Loaded:Wait()
end

local controllers = Client:FindFirstChild("Controllers")
if controllers then
	ControllerLoader:LoadFrom(controllers)
end

ControllerLoader:Start()
