local Server = script.Parent
local ServiceLoader = require(Server.Framework.ServiceLoader)

local services = Server:FindFirstChild("Services")
if services then
	ServiceLoader:LoadFrom(services)
end

ServiceLoader:Start()
