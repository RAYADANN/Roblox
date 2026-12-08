--!strict
-- Настройки игрока на сервере (UI v4 этап 4, ui-settings 22.11). Авторитет — профиль ProfileStore (PlayerData.settings).
-- Сеть (net.zap, раздел «-- settings»): SettingsRequest (C→S) → SettingsSync { json } (S→C); SettingsSave { json } (C→S).
-- Всё, что прислал клиент, проходит SettingsSchema.sanitize (неизвестные поля и плохие значения отбрасываются).
-- Друзья: «Who can join me» — игрок, зашедший по Join к другу (Player.FollowUserId), кикается, если настройки друга
-- его не пускают (Nobody / Chosen без галочки). Работает в пределах одного place.

local HttpService = game:GetService("HttpService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local SettingsSchema = require(ReplicatedStorage.shared.settings.SettingsSchema)
local Logger = require(ReplicatedStorage.shared.util.Logger)
local RateLimiter = require(script.Parent.Parent.util.RateLimiter)
local Zap = require(script.Parent.Parent.net.NetServer)

export type Deps = { profileManager: any }

local SettingsServer = {}

local MAX_JSON = 6000
local SAVE_MAX, SAVE_WINDOW = 6, 4 -- до 6 сохранений за 4 с (клиент шлёт с дебаунсом)
local JOIN_WAIT = 15 -- сек: ждём профиль друга, к которому зашли

local deps: Deps? = nil

local function current(player: Player): SettingsSchema.Settings?
	local data = deps and deps.profileManager:get(player)
	if not data then
		return nil
	end
	local s = (data :: any).settings
	if type(s) ~= "table" or s.v ~= SettingsSchema.VERSION then
		s = SettingsSchema.sanitize(s)
		;(data :: any).settings = s
	end
	return s
end

local function sync(player: Player)
	local s = current(player)
	if s then
		Zap.SettingsSync.Fire(player, { json = HttpService:JSONEncode(s) })
	end
end

-- Зашёл по Join к другу: пускает ли его друг.
local function checkFollow(player: Player)
	local followId = player.FollowUserId
	if followId == 0 then
		return
	end
	local host = Players:GetPlayerByUserId(followId)
	if not host then
		return
	end
	local t0 = os.clock()
	local s = current(host)
	while not s and os.clock() - t0 < JOIN_WAIT and host.Parent == Players do
		task.wait(0.5)
		s = current(host)
	end
	if s and not SettingsSchema.canJoin(s, player.UserId) then
		Logger.info("Settings", `{player.Name} не пущен к {host.Name} (join = {s.friends.join})`)
		player:Kick(`{host.DisplayName} doesn't let friends join right now.`)
	end
end

function SettingsServer.get(player: Player): SettingsSchema.Settings?
	return current(player)
end

function SettingsServer.start(d: Deps)
	deps = d
	local limiter = RateLimiter.new(SAVE_MAX, SAVE_WINDOW)

	Zap.SettingsRequest.SetCallback(function(player)
		sync(player)
	end)

	Zap.SettingsSave.SetCallback(function(player, data)
		if not limiter:allow(player) then
			return
		end
		if type(data.json) ~= "string" or #data.json > MAX_JSON then
			return
		end
		local ok, decoded = pcall(HttpService.JSONDecode, HttpService, data.json)
		if not ok then
			return
		end
		local clean = SettingsSchema.sanitize(decoded)
		d.profileManager:mutate(player, function(pd)
			(pd :: any).settings = clean
		end)
	end)

	d.profileManager:onLoaded(function(player)
		sync(player)
	end)

	Players.PlayerAdded:Connect(function(player)
		task.spawn(checkFollow, player)
	end)
	for _, p in Players:GetPlayers() do
		task.spawn(checkFollow, p)
	end
end

return SettingsServer
