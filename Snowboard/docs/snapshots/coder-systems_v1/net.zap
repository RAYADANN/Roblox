-- Zap schema — единственный источник правды для сети Snowboard.
-- Генерация: `zap net.zap` (rokit: red-blox/zap@0.6.29). Сгенерированные NetServer/NetClient руками не править.
-- Владелец: coder-systems. Направление: from: Server = S→C, from: Client = C→S.

opt server_output = "src/server/net/NetServer.luau"
opt client_output = "src/client/net/NetClient.luau"

-- Server → client: снимок сохранённых данных игрока (после загрузки профиля и каждого изменения).
event PlayerDataSync = {
	from: Server,
	type: Reliable,
	call: ManyAsync,
	data: struct {
		cash: u32,
		equippedBoard: string.utf8(..32),
		ownedBoards: string.utf8(..32)[..32],
		unlockedZones: u8,
	},
}

-- Client → server: игрок просит начать заезд на участке.
event RequestRun = {
	from: Client,
	type: Reliable,
	call: ManyAsync,
	data: struct {
		zone: u8,
	},
}
