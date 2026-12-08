local GameCache = require(script.Parent.GameCache)

local Admins = {}

local lookup: { [number]: boolean } = {}
for _, id in GameCache.Admins or {} do
	if type(id) == "number" then
		lookup[id] = true
	end
end

function Admins.Is(player: Player?): boolean
	return player ~= nil and lookup[player.UserId] == true
end

function Admins.IsId(userId: number?): boolean
	return type(userId) == "number" and lookup[userId] == true
end

return Admins
