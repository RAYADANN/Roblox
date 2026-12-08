--!strict
-- Snowboard — серверная точка входа (каркас lead). Сервисы подключает coder-systems.
local Net = require(script.Parent.net.NetServer)

Net.RequestRun.On(function(player: Player, data)
	print(`[Snowboard] RequestRun от {player.Name}, участок {data.zone} (заглушка)`)
end)

print("[Snowboard] server ready")
