--!strict
-- Boot: DI, менеджеры, сеть. Без бизнес-логики.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Logger = require(ReplicatedStorage.shared.util.Logger)
local ProfileManager = require(script.core.ProfileManager)
local EconomyManager = require(script.core.EconomyManager)
local DevCommands = require(script.core.DevCommands)
local GameAnalytics = require(script.core.GameAnalytics)
local VfxBroadcaster = require(script.core.VfxBroadcaster)
local CombatServer = require(script.combat.CombatServer)
local MatchServer = require(script.match.MatchServer)
local LoadoutServer = require(script.loadout.LoadoutServer)
local SettingsServer = require(script.settings.SettingsServer)
local EconomyServer = require(script.economy.EconomyServer)
local PurchaseServer = require(script.economy.PurchaseServer)
local EconomyDev = require(script.economy.EconomyDev)
local BotNavigator = require(script.match.bots.BotNavigator)
local BotParkour = require(script.movement.BotParkour)
local MoveStateServer = require(script.movement.MoveStateServer)
local SpeedGuard = require(script.movement.SpeedGuard)
local Zap = require(script.net.NetServer)
local NetTypes = require(ReplicatedStorage.shared.net.NetTypes)
local buildHudPayload = require(ReplicatedStorage.shared.util.buildHudPayload)

local RunService = game:GetService("RunService")
Logger.applyDevFlag(workspace, RunService:IsStudio()) -- coder-hitreg: debug только при workspace.BA_DevLogs = true

-- perf-v3: стенды агентов не уходят игрокам (см. ShowcaseCuller)
do
	local moved = require(script.core.ShowcaseCuller).run()
	if moved > 0 then
		Logger.info("Perf", `showcases moved out of Workspace: {moved}`)
	end
end

local profileManager = ProfileManager.new({})

local function syncHud(player: Player, payload: NetTypes.HudSyncPayload?)
	local data = profileManager:get(player)
	if not data then
		return
	end
	local hud = if payload then payload else buildHudPayload.fromPlayerData(data)
	Zap.PlayerDataSync.Fire(player, NetTypes.toZapSync(hud))
end

local economyManager = EconomyManager.new({
	profileManager = profileManager,
	syncHud = syncHud,
	notify = function(player, kind, pl)
		Zap.Notify.Fire(player, { kind = kind, payload = pl })
	end,
})

Zap.BuyUpgrade.SetCallback(function(player, upgradeId)
	return economyManager:buyUpgrade(player, upgradeId)
end)

profileManager:onLoaded(function(player, data)
	syncHud(player, buildHudPayload.fromPlayerData(data))
	GameAnalytics.log(player, "session_start", 1)
	if not data.firstSessionComplete then
		profileManager:mutate(player, function(d)
			d.firstSessionComplete = true
		end)
		GameAnalytics.log(player, "first_action", 1)
	end
end)

-- MonetizationManager шаблона (+500 монет за любой продукт) выключен: ProcessReceipt ведёт экономика
-- (server/economy/PurchaseServer, eco_stage5). Модуль core/MonetizationManager оставлен, не запускается.

DevCommands.start({
	mutateCoins = function(player, delta)
		local ok = profileManager:mutate(player, function(d)
			d.coins += delta
		end)
		if ok then
			syncHud(player, nil)
		end
		return ok
	end,
})

-- Loadout (ui_loadout_v1): до profileManager:start(), чтобы поймать onLoaded первого игрока.
LoadoutServer.start({
	profileManager = profileManager,
	syncHud = function(player)
		syncHud(player, nil)
		EconomyServer.sync(player) -- покупка в Loadout меняет монеты/гемы — витрине тоже
	end,
})

-- Экономика (UI v4 этап 5, eco_stage5_backend): кейсы, магазин, гемы/пассы за Robux (ProcessReceipt), подарки.
EconomyServer.start({
	profileManager = profileManager,
	syncHud = function(player)
		syncHud(player, nil)
	end,
	resyncLoadout = LoadoutServer.resync,
})
PurchaseServer.start({ profileManager = profileManager })
EconomyDev.start({ profileManager = profileManager, purchase = PurchaseServer.purchase })

-- Настройки игрока (UI v4 этап 4): профиль settings, Zap SettingsRequest/Sync/Save, вход к друзьям (FollowUserId).
SettingsServer.start({ profileManager = profileManager })

-- Задания и уровни (UI v4 этап 6, docs/reports/ui_v4_stage6.md): Daily/Playtime/Weekly/Monthly, XP, рулетка уровня.
local LevelServer = require(script.quests.LevelServer)
local QuestServer = require(script.quests.QuestServer)
LevelServer.start({ profileManager = profileManager, economy = EconomyServer })
QuestServer.start({
	profileManager = profileManager,
	economy = EconomyServer,
	levels = LevelServer,
	combat = CombatServer,
	matchEnded = MatchServer.Ended,
})
require(script.quests.QuestDev).start(QuestServer, LevelServer) -- только Studio

-- Battle Pass (UI v4 этап 7, docs/reports/ui_v4_stage7.md): Pass XP (матч/победа/задания), тиры, Claim, покупки "bp:…".
local PassServer = require(script.pass.PassServer)
PassServer.start({
	profileManager = profileManager,
	economy = EconomyServer,
	matchEnded = MatchServer.Ended,
	quests = QuestServer, -- XP за задания: QuestServer.Claimed, если появится; иначе событие XP "quest" уровней
	levels = LevelServer,
})
require(script.pass.PassDev).start({ purchase = PurchaseServer.purchase }) -- только Studio

-- Ranked (UI v4 этап 8, docs/reports/ui_v4_stage8.md): Elo, очередь и режим матча (match/MatchMode), лидерборд,
-- Ranked Pass ("rp:<сезон>"), ranked-квесты. До profileManager:start() — ловит onLoaded первого игрока.
local RankedServer = require(script.ranked.RankedServer)
RankedServer.start({ profileManager = profileManager, economy = EconomyServer, matchEnded = MatchServer.Ended })
require(script.ranked.RankedDev).start(RankedServer, require(script.match.MatchMode), require(script.ranked.RankedBoard)) -- только Studio

-- Лобби BladeHub (coder-lb 30.11, docs/reports/lobby_lb_v1.md): глобальные лидерборды (профиль stats + OrderedDataStore,
-- Zap LeaderboardSync), статуи игроков №1 (ReplicatedStorage.BA_LeaderModels), Robux-покупка с витрин ("stand:<SkinKey>").
local LeaderboardServer = require(script.lobbyhub.LeaderboardServer)
LeaderboardServer.start({
	profileManager = profileManager,
	combat = CombatServer,
	matchEnded = MatchServer.Ended,
	rankedBoard = require(script.ranked.RankedBoard),
})
PurchaseServer.onSpent = function(player)
	LeaderboardServer.refresh(player)
end
require(script.lobbyhub.StandOffers).start()
-- ui-freeskin 01.12 (docs/reports/ui_freeskin.md): окно FREE EPIC SKIN — сервер проверяет группу и флаг профиля, выдаёт скин.
require(script.freeskin.FreeSkinServer).start({ profileManager = profileManager, economy = EconomyServer })

profileManager:start()
CombatServer.start()

-- Награда за убийство (MatchConfig.KillCoins): сумму решил бой (KillResolver), она же ушла клиентам в KnifeKill.coins.
-- Баланс в HUD матча обновляет LoadoutSync.
local Players = game:GetService("Players")
CombatServer.Kill:Connect(function(killer: Model?, _victim: Model?, coins: number?)
	if not killer or not coins or coins <= 0 then
		return
	end
	local player = Players:GetPlayerFromCharacter(killer)
	if not player then
		return
	end
	local ok = profileManager:mutate(player, function(d)
		d.coins += coins
	end)
	if ok then
		syncHud(player, nil)
		LoadoutServer.resync(player)
		EconomyServer.sync(player)
	end
end)
-- economy_v1: монеты за место в матче (MatchConfig.PlaceCoins, источник "Win" — 2× Coins удваивает).
MatchServer.Ended:Connect(function(results: { any })
	local MatchConfigEco = require(game:GetService("ReplicatedStorage").shared.config.MatchConfig)
	for _, r in results or {} do
		local amount = r and not r.isBot and MatchConfigEco.PlaceCoins[r.place or 0]
		local player = amount and r.userId and Players:GetPlayerByUserId(r.userId)
		if player then
			EconomyServer.addCoins(player, amount, "Win")
		end
	end
end)
BotNavigator.setTraversalHook(BotParkour.traversalHook) -- паркур ботов (coder-feel) на отрезках пути с прыжком/подъёмом
MoveStateServer.start()
require(script.match.CharacterAnimPack).start() -- пак анимаций тела игроков (BotConfig.AnimPack)
SpeedGuard.start()
MatchServer.start() -- после боя: нужен workspace.Participants и сигналы CombatServer

-- Studio / soft-launch demo: periodically fire networked cast→bolt→impact from VfxLab pads.
if RunService:IsStudio() then
	task.spawn(function()
		while true do
			task.wait(4.5)
			local lab = workspace:FindFirstChild("VfxLab")
			if lab then
				local fromPart = lab:FindFirstChild("ProjectileStart")
				local toPart = lab:FindFirstChild("ProjectileEnd")
				if fromPart and fromPart:IsA("BasePart") and toPart and toPart:IsA("BasePart") then
					VfxBroadcaster.castBoltImpact(fromPart.Position, toPart.Position, 1.1)
				end
			end
		end
	end)
end

Logger.info("server", "boot complete")
