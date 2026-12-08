--!strict
-- Loadout на сервере (ui_loadout_v1): выбор/покупка ножа, скина ножа и Kill FX. Авторитет — профиль (ProfileStore).
-- Атрибуты: Player KnifeId / KnifeSkin / KillFx; персонаж — KnifeId (через CombatServer.setKnifeId) и KnifeSkin.
-- KnifeSkin (skins_system_v1) — имя модельного скина текущего ножа (Assets.KnifeSkins.<KnifeId>.<KnifeSkin>) или "".
-- Эффекты на оружии (KnifeFx) Loadout больше не ставит (Daniil остановил эффекты, 20.11).
-- Сеть: net.zap раздел «-- loadout» (LoadoutSync S→C; LoadoutEquip / LoadoutBuy / LoadoutRequest C→S).

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local LoadoutConfig = require(ReplicatedStorage.shared.config.LoadoutConfig)
local LoadoutLogic = require(ReplicatedStorage.shared.loadout.LoadoutLogic)
local Logger = require(ReplicatedStorage.shared.util.Logger)
local CombatServer = require(script.Parent.Parent.combat.CombatServer)
local RateLimiter = require(script.Parent.Parent.util.RateLimiter)
local Zap = require(script.Parent.Parent.net.NetServer)

export type Deps = {
	profileManager: any, -- ProfileManager (get / mutate / onLoaded)
	syncHud: (player: Player) -> (), -- монеты в HUD шаблона (PlayerDataSync)
}

local LoadoutServer = {}

local OWNS_ALL = LoadoutConfig.StudioOwnsAll and RunService:IsStudio()

-- Тест v7 (только Studio, workspace.BA_VfxV7 = true): ножи и скины с эффектами v7 надеваются без покупки (F9 в Play).
local function v7Free(kind: string, id: string): boolean
	if not RunService:IsStudio() or workspace:GetAttribute("BA_VfxV7") ~= true then
		return false
	end
	local KnifeFxV5 = require(ReplicatedStorage.shared.vfx.KnifeFxV5)
	for key in KnifeFxV5.SKIN_FX_V6 do
		local knife = string.split(key, "@")[1]
		if (kind == "Skin" and key == id) or (kind == "Knife" and knife == id) then
			return true
		end
	end
	return false
end

local function lookup(kind: string, id: string): any
	return LoadoutConfig.get(kind, id)
end

local function ownedList(data: any, kind: string): { string }
	local out = {}
	for _, item in LoadoutConfig.Items[kind] do
		if LoadoutLogic.isOwned(data.loadout, kind, item :: any, OWNS_ALL) then
			table.insert(out, item.id)
		end
	end
	return out
end

local function sync(deps: Deps, player: Player)
	local data = deps.profileManager:get(player)
	if not data then
		return
	end
	local l = data.loadout
	Zap.LoadoutSync.Fire(player, {
		coins = data.coins,
		gems = data.gems or 0,
		knife = l.knife,
		skin = LoadoutLogic.skinFor(l, l.knife), -- id предмета-скина текущего ножа
		killFx = l.killFx,
		ownedKnives = ownedList(data, "Knife"),
		ownedSkins = ownedList(data, "Skin"),
		ownedKillFx = ownedList(data, "KillFx"),
	})
end

local function skinAttr(l: any): string
	return LoadoutLogic.skinName(LoadoutLogic.skinFor(l, l.knife))
end

-- Атрибуты игрока и текущего персонажа (нож и его модельный скин в руках у всех, Kill FX убийцы).
local function apply(player: Player, l: any)
	player:SetAttribute("KnifeId", l.knife)
	player:SetAttribute("KnifeSkin", skinAttr(l))
	player:SetAttribute("KillFx", l.killFx)
	local char = player.Character
	if char then
		CombatServer.setKnifeId(char, l.knife)
		char:SetAttribute("KnifeSkin", skinAttr(l))
	end
end

local savedDeps: Deps? = nil

-- Переслать игроку LoadoutSync (монеты/владение) — после начисления вне Loadout (награда за убийство).
function LoadoutServer.resync(player: Player)
	if savedDeps then
		sync(savedDeps, player)
	end
end

function LoadoutServer.start(deps: Deps)
	savedDeps = deps
	local pm = deps.profileManager
	local limiter = RateLimiter.new(8, 1) -- до 8 запросов в секунду на игрока

	local function allowed(player: Player): boolean
		return limiter:allow(player)
	end
	Players.PlayerRemoving:Connect(function(player)
		limiter:clear(player)
	end)

	pm:onLoaded(function(player: Player, data: any)
		pm:mutate(player, function(d: any)
			d.gems = d.gems or 0
			local grant = LoadoutConfig.StudioGrant
			if RunService:IsStudio() and grant then
				d.coins = math.max(d.coins, grant.coins)
				d.gems = math.max(d.gems, grant.gems)
			end
			LoadoutLogic.sanitize(d.loadout, LoadoutConfig.Defaults, lookup, OWNS_ALL)
		end)
		apply(player, data.loadout)
		sync(deps, player)
	end)

	local function onCharacter(player: Player, char: Model)
		local data = pm:get(player)
		if data then
			-- персонаж регистрируется в бою сам (ActorRegistry читает KnifeId игрока); дублируем на случай порядка событий
			task.defer(function()
				if char.Parent then
					CombatServer.setKnifeId(char, data.loadout.knife)
					char:SetAttribute("KnifeSkin", skinAttr(data.loadout))
				end
			end)
		end
	end
	local function hook(player: Player)
		player.CharacterAdded:Connect(function(char)
			onCharacter(player, char)
		end)
	end
	Players.PlayerAdded:Connect(hook)
	for _, p in Players:GetPlayers() do
		hook(p)
	end

	Zap.LoadoutEquip.SetCallback(function(player: Player, msg)
		if not allowed(player) then
			return
		end
		local item = LoadoutConfig.get(msg.kind, msg.id)
		local ok, why = false, "noProfile" :: string?
		pm:mutate(player, function(d: any)
			ok, why = LoadoutLogic.equip(d.loadout, msg.kind, item :: any, OWNS_ALL or v7Free(msg.kind, msg.id))
		end)
		if ok then
			local data = pm:get(player)
			if data then
				apply(player, data.loadout)
			end
		else
			Logger.debug("Loadout", `equip {msg.kind}/{msg.id} rejected: {why}`)
		end
		sync(deps, player)
	end)

	Zap.LoadoutBuy.SetCallback(function(player: Player, msg)
		if not allowed(player) then
			return
		end
		local item = LoadoutConfig.get(msg.kind, msg.id)
		local ok, why = false, "noProfile" :: string?
		pm:mutate(player, function(d: any)
			local wallet = { coins = d.coins, gems = d.gems or 0 }
			ok, why = LoadoutLogic.buy(d.loadout, wallet, msg.kind, item :: any, msg.gems)
			if ok then
				d.coins = wallet.coins
				d.gems = wallet.gems
			end
		end)
		if ok then
			deps.syncHud(player)
		else
			Logger.debug("Loadout", `buy {msg.kind}/{msg.id} rejected: {why}`)
		end
		sync(deps, player)
	end)

	Zap.LoadoutRequest.SetCallback(function(player: Player)
		sync(deps, player)
	end)
end

return LoadoutServer
