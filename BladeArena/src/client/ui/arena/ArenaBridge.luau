--!strict
-- Связь экранов матча с игрой: сигналы CombatClient / MatchClient / атрибуты → стор; кнопки → API боя,
-- матча и движения. Только клиент (StarterPlayerScripts.client.ui). Логики игры здесь нет.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local StarterGui = game:GetService("StarterGui")
local UserInputService = game:GetService("UserInputService")

local ArenaStore = require(script.Parent.ArenaStore)
local ArenaTypes = require(script.Parent.ArenaTypes)
local LevelLogic = require(script.Parent.LevelLogic)
local Motion = require(script.Parent.Motion)
local UiConfig = require(script.Parent.UiConfig)
local MatchConfig = require(ReplicatedStorage.shared.config.MatchConfig)

local ArenaBridge = {}

local TICK = 0.2
local ROWS_INTERVAL = 0.5

local function softRequire(parent: Instance, path: { string }): any
	local node: Instance? = parent
	for _, name in path do
		node = node and node:FindFirstChild(name)
	end
	if node and node:IsA("ModuleScript") then
		local ok, result = pcall(require, node)
		if ok then
			return result
		end
		warn(`[ui] {table.concat(path, ".")} не загрузился: {result}`)
	end
	return nil
end

local function num(v: any): number
	return if typeof(v) == "number" then v else 0
end

-- Полная таблица: игроки (атрибуты Kills/Deaths/Streak на Player) + боты (модели в workspace.Participants).
local function collectRows(participantsFolder: string): { ArenaTypes.ScoreRow }
	local me = Players.LocalPlayer
	local byKey: { [string]: ArenaTypes.ScoreRow } = {}
	for _, p in Players:GetPlayers() do
		if p:GetAttribute("Kills") ~= nil then
			local key = "p" .. p.UserId
			byKey[key] = {
				key = key,
				name = p.DisplayName,
				userId = p.UserId,
				isBot = false,
				kills = num(p:GetAttribute("Kills")),
				deaths = num(p:GetAttribute("Deaths")),
				streak = num(p:GetAttribute("Streak")),
				place = 0,
				isYou = p == me,
			}
		end
	end
	local folder = workspace:FindFirstChild(participantsFolder)
	if folder then
		for _, model in folder:GetChildren() do
			if model:GetAttribute("IsBot") then
				local key = model:GetAttribute("ParticipantKey")
				local k = if typeof(key) == "string" then key else model.Name
				local kills = num(model:GetAttribute("Kills"))
				local existing = byKey[k]
				if not existing or existing.kills < kills then
					local name = model:GetAttribute("DisplayName")
					byKey[k] = {
						key = k,
						name = if typeof(name) == "string" then name else model.Name,
						userId = 0,
						isBot = true,
						kills = kills,
						deaths = num(model:GetAttribute("Deaths")),
						streak = num(model:GetAttribute("Streak")),
						place = 0,
						isYou = false,
					}
				end
			end
		end
	end
	local rows = {}
	for _, row in byKey do
		table.insert(rows, row)
	end
	table.sort(rows, function(a, b)
		if a.kills ~= b.kills then
			return a.kills > b.kills
		end
		if a.deaths ~= b.deaths then
			return a.deaths < b.deaths
		end
		return a.name < b.name
	end)
	for i, row in rows do
		row.place = i
	end
	return rows
end

function ArenaBridge.start(store: ArenaStore.Store): (ArenaTypes.Actions, () -> ())
	local client = script.Parent.Parent.Parent -- arena → ui → client
	local CombatClient = require(client:WaitForChild("combat"):WaitForChild("CombatClient")) :: any
	local MatchClient = require(client:WaitForChild("match"):WaitForChild("MatchClient")) :: any
	local CombatConfig = require(ReplicatedStorage.shared.config.CombatConfig) :: any
	local Movement = softRequire(client, { "movement", "MovementController" })
	local Camera = softRequire(client, { "camera", "FirstPersonCamera" })
	local SoundManager = softRequire(client, { "core", "SoundManager" })
	local Loadout = softRequire(client, { "loadout", "LoadoutController" })
	local KnifeModel = softRequire(ReplicatedStorage, { "shared", "combat", "KnifeModel" })

	local player = Players.LocalPlayer
	local dispatch = store.dispatch
	local conns: { any } = {}
	-- Числа урона у точки попадания (coder-hs2, RA C6): свой пул, подписка на CombatClient, Settings → HUD → Damage numbers
	local DamageNumbers = softRequire(client, { "ui", "ra", "hud", "DamageNumbers" })
	if DamageNumbers then
		table.insert(conns, { Disconnect = DamageNumbers.start(CombatClient) })
	end
	local function on(signal: any, fn: (...any) -> ())
		table.insert(conns, signal:Connect(fn))
	end
	local function sound(id: string)
		if SoundManager then
			SoundManager.play(id)
		end
	end

	pcall(function()
		StarterGui:SetCoreGuiEnabled(Enum.CoreGuiType.PlayerList, false) -- Tab — своя таблица
		StarterGui:SetCoreGuiEnabled(Enum.CoreGuiType.Health, false) -- одно попадание = смерть
		StarterGui:SetCoreGuiEnabled(Enum.CoreGuiType.Backpack, false)
	end)

	-- Начальное состояние
	local st = MatchClient.getState()
	if st then
		dispatch({ type = "MatchState", phase = st.phase, endsAt = st.endsAt, mode = st.mode, mapName = st.mapName })
	end
	local top, you = MatchClient.getScore()
	dispatch({ type = "Score", top = top, you = you })
	local knives, reloading = CombatClient.getKnives()
	dispatch({ type = "Ammo", knives = knives, reloading = reloading, capacity = CombatConfig.MagazineSize })
	dispatch({ type = "Streak", value = num(player:GetAttribute("Streak")) })

	-- Бой
	on(CombatClient.AmmoChanged, function(n: number, r: boolean)
		dispatch({ type = "Ammo", knives = n, reloading = r })
	end)
	on(CombatClient.AimChanged, function(aiming: boolean)
		dispatch({ type = "Aim", value = aiming })
	end)
	-- coder-hitreg 30.11: хитмаркер только по подтверждению сервера (Hit mine) — «показал попадание» = «убил».
	-- HitPredicted (локальное предсказание) больше не рисует хитмаркер: сервер мог отказать (щит, лаг-компенсация).
	on(CombatClient.Hit, function(_victim: any, _pos: any, mine: boolean)
		if mine then
			dispatch({ type = "Hit", now = os.clock() })
		end
	end)
	local function onKill(killer: Model?, victim: Model?, killerName: string?, victimName: string?, streak: number?, knifeId: string?, coins: number?, headshot: boolean?)
		local char = player.Character
		local killerPlayer = if killer then Players:GetPlayerFromCharacter(killer) else nil
		-- оружие убийцы: нож из события + скин с модели бойца (атрибут KnifeSkin ставит LoadoutServer)
		local knifeKey: string? = nil
		local kid = if typeof(knifeId) == "string" and knifeId ~= "" then knifeId
			elseif killer then killer:GetAttribute("KnifeId") else nil
		if typeof(kid) == "string" and kid ~= "" then
			local skin = if killer then killer:GetAttribute("KnifeSkin") else nil
			knifeKey = if KnifeModel and typeof(skin) == "string" and skin ~= "" then KnifeModel.key(kid, skin) else kid
		end
		dispatch({
			type = "Kill",
			now = os.clock(),
			killerName = if killer and killerName and killerName ~= "" then killerName else nil,
			victimName = victimName or "",
			killerStreak = streak or 0,
			mineKiller = killer ~= nil and killer == char,
			mineVictim = victim ~= nil and victim == char,
			killerUserId = if killerPlayer then killerPlayer.UserId else 0,
			killerIsBot = killerPlayer == nil,
			knifeKey = knifeKey,
			killerKey = if killer and typeof(killer:GetAttribute("ParticipantKey")) == "string" then killer:GetAttribute("ParticipantKey") else nil,
			coins = coins,
			headshot = headshot == true,
			-- доля бонуса хедшота в награде (пасс 2× умножает всю сумму): 15 → 5, 30 → 10
			headshotCoins = if headshot == true and typeof(coins) == "number" and coins > 0
				then math.floor(coins * CombatConfig.HeadshotCoins / (MatchConfig.KillCoins + CombatConfig.HeadshotCoins) + 0.5)
				else 0,
		})
	end
	on(CombatClient.Kill, onKill)

	-- Studio: проверка HUD без боя — LocalPlayer.BA_HudTest:Fire("kill", killer, victim, kName, vName, streak, knifeId)
	-- или :Fire("dispatch", action). Как BA_SimTouch у мобильного ввода; в игре не создаётся.
	if RunService:IsStudio() then
		local ev = player:FindFirstChild("BA_HudTest") or Instance.new("BindableEvent")
		ev.Name = "BA_HudTest"
		ev.Parent = player
		on((ev :: BindableEvent).Event, function(kind: string, ...)
			if kind == "kill" then
				onKill(...)
			elseif kind == "dispatch" then
				local a = ...
				if type(a) == "table" then
					a.now = a.now or os.clock()
					dispatch(a)
				end
			end
		end)
	end
	on(player:GetAttributeChangedSignal("Streak"), function()
		dispatch({ type = "Streak", value = num(player:GetAttribute("Streak")) })
	end)

	-- Надетый нож/скин (слот оружия HUD v4): атрибуты KnifeId / KnifeSkin на Player (LoadoutServer)
	local function syncWeapon()
		local kid = player:GetAttribute("KnifeId")
		local skin = player:GetAttribute("KnifeSkin")
		dispatch({
			type = "Weapon",
			knife = if typeof(kid) == "string" and kid ~= "" then kid else "Kunai",
			skin = if typeof(skin) == "string" and skin ~= "" then skin else nil,
		})
	end
	syncWeapon()
	on(player:GetAttributeChangedSignal("KnifeId"), syncWeapon)
	-- Баланс монет (банк HUD v4): LoadoutController держит последний LoadoutSync
	if Loadout and Loadout.getState and Loadout.subscribe then
		local function syncCoins(ls: any)
			if ls and typeof(ls.coins) == "number" then
				dispatch({ type = "Coins", value = ls.coins })
			end
		end
		syncCoins(Loadout.getState())
		table.insert(conns, { Disconnect = Loadout.subscribe(syncCoins) })
	end
	on(player:GetAttributeChangedSignal("KnifeSkin"), syncWeapon)

	-- Уровень: если сервер ставит атрибуты Level/XP (будущая система уровней) — берём их, иначе заглушка редьюсера
	local function syncLevel()
		local lv, xp = player:GetAttribute("Level"), player:GetAttribute("XP")
		if typeof(lv) == "number" and typeof(xp) == "number" then
			local need = player:GetAttribute("XPNeed")
			dispatch({ type = "LevelSync", level = lv, xp = xp, need = if typeof(need) == "number" then need else LevelLogic.need(lv), now = os.clock() })
		end
	end
	syncLevel()
	on(player:GetAttributeChangedSignal("Level"), syncLevel)
	on(player:GetAttributeChangedSignal("XP"), syncLevel)

	-- Повышение уровня (сервер, этап 6: QuestEvent "levelUp"): рулетка с УЖЕ выданной наградой (tiles/win от сервера).
	-- Несколько повышений подряд — по очереди, по UiConfig.LevelUpTime на каждое.
	local Quests = softRequire(client, { "quests", "QuestClient" })
	if Quests then
		local queue: { any } = {}
		local busy = false
		local seq = 0
		local function nextUp()
			local ev = table.remove(queue, 1)
			if not ev then
				busy = false
				return
			end
			busy = true
			seq += 1
			dispatch({
				type = "LevelUp",
				id = 1000000 + seq,
				level = ev.level,
				case = LevelLogic.KeyOf[ev.case] or "daily",
				tiles = ev.tiles,
				win = ev.win,
				now = os.clock(),
			})
			task.delay(UiConfig.LevelUpTime, nextUp)
		end
		on(Quests.LevelUp, function(ev: any)
			if type(ev) == "table" and type(ev.tiles) == "table" and type(ev.win) == "number" then
				table.insert(queue, ev)
				if not busy then
					nextUp()
				end
			end
		end)
	end

	-- Матч
	on(MatchClient.StateChanged, function(s: any)
		dispatch({ type = "MatchState", phase = s.phase, endsAt = s.endsAt, mode = s.mode, mapName = s.mapName })
	end)
	on(MatchClient.ScoreChanged, function(t: any, y: any)
		dispatch({ type = "Score", top = t, you = y })
	end)
	on(MatchClient.MatchEnded, function(results: any, winnerKey: string?, youKey: string)
		dispatch({ type = "MatchEnded", results = results, winnerKey = winnerKey, youKey = youKey, now = os.clock() })
	end)
	on(MatchClient.VoteStarted, function(options: any, endsAt: number)
		dispatch({ type = "VoteStarted", options = options, endsAt = endsAt, now = os.clock() })
	end)
	on(MatchClient.VoteUpdated, function(counts: any, yourVote: number?, voters: any)
		dispatch({ type = "VoteUpdated", counts = counts, yourVote = yourVote, voters = voters or {} })
	end)
	on(MatchClient.VoteEnded, function(winner: number)
		dispatch({ type = "VoteEnded", winner = winner, now = os.clock() })
	end)
	on(MatchClient.RespawnTimer, function(readyAt: number, autoAt: number?)
		dispatch({ type = "RespawnTimer", readyAt = readyAt, autoAt = autoAt, now = os.clock() })
	end)
	on(player.CharacterAdded, function()
		dispatch({ type = "Respawned" })
	end)

	-- Действия кнопок
	local function canRespawn(): boolean
		local death = store.getState().death
		return death ~= nil and death.readyAt ~= nil and Motion.serverNow() >= death.readyAt
	end
	local actions: ArenaTypes.Actions = {
		respawn = function()
			if canRespawn() then
				sound("ui_click")
				MatchClient.requestRespawn()
			end
		end,
		vote = function(option: number)
			local vote = store.getState().vote
			if vote and vote.winner == nil and option >= 1 and option <= #vote.options then
				sound("ui_click")
				MatchClient.castVote(option)
			end
		end,
		setScoreboard = function(open: boolean)
			dispatch({ type = "Scoreboard", open = open })
		end,
		setEditControls = function(editing: boolean)
			dispatch({ type = "EditControls", value = editing })
		end,
		setTrigger = function(held: boolean)
			CombatClient.setTriggerHeld(held)
		end,
		toggleAim = function()
			CombatClient.setAiming(not CombatClient.isAiming())
		end,
		reload = function()
			CombatClient.reload()
		end,
		setJump = function(down: boolean)
			if Movement then
				Movement.setJump(down)
			end
		end,
		setSlide = function(down: boolean)
			if Movement then
				Movement.setSlide(down)
			end
		end,
		toLobby = function()
			-- Лобби ещё нет (этап 3): кнопка/клавиша L пока только отвечают звуком и шлют локальный сигнал
			-- Player-атрибут LobbyRequested (os.clock) — будущий экран лобби подпишется на него.
			sound("ui_click")
			player:SetAttribute("LobbyRequested", os.clock())
		end,
		openLoadout = if Loadout
			then function()
				dispatch({ type = "Scoreboard", open = false })
				Loadout.open()
			end
			else nil,
	}

	-- Клавиатура / геймпад: Tab (держать) — таблица, Space / A — RESPAWN, 1–3 — голос.
	-- Tab и L — из настроек игрока (client/settings/Keybinds: Scoreboard / Lobby).
	local Keybinds = softRequire(client, { "settings", "Keybinds" })
	local function bound(action: string, input: InputObject, def: Enum.KeyCode, raw: boolean?): boolean
		if Keybinds then
			return Keybinds.matches(action, input, raw)
		end
		return input.KeyCode == def
	end
	local VOTE_KEYS = { [Enum.KeyCode.One] = 1, [Enum.KeyCode.Two] = 2, [Enum.KeyCode.Three] = 3 }
	on(UserInputService.InputBegan, function(input: InputObject, processed: boolean)
		local s = store.getState()
		if bound("Scoreboard", input, Enum.KeyCode.Tab) then
			actions.setScoreboard(true)
		elseif processed then
			return
		elseif (input.KeyCode == Enum.KeyCode.Space or input.KeyCode == Enum.KeyCode.ButtonA) and s.death then
			actions.respawn()
		elseif bound("Lobby", input, Enum.KeyCode.L) and UiConfig.HudVersion == "v4" and actions.toLobby then
			actions.toLobby()
		elseif s.phase == "Voting" and VOTE_KEYS[input.KeyCode] then
			actions.vote(VOTE_KEYS[input.KeyCode])
		end
	end)
	on(UserInputService.InputEnded, function(input: InputObject)
		if bound("Scoreboard", input, Enum.KeyCode.Tab, true) then
			actions.setScoreboard(false)
		end
	end)

	-- Курсор: свободен на итогах, голосовании и экране смерти (FirstPersonCamera.setMouseLocked).
	local mouseFree = false
	local function syncMouse(s: ArenaTypes.State)
		local need = s.phase == "Results" or s.phase == "Voting" or (not s.alive and s.death ~= nil)
		if player:GetAttribute("LoadoutOpen") == true then
			mouseFree = need -- курсором управляет открытый Loadout; при закрытии он вернёт захват сам
			return
		end
		if need ~= mouseFree then
			mouseFree = need
			if Camera and Camera.setMouseLocked then
				Camera.setMouseLocked(not need)
			end
		end
	end
	-- Дебаг (только Studio, coder-ra 27.11): F6 — превью конца матча с подиумом, F7 — сцена A/B
	if RunService:IsStudio() then
		local Preview = softRequire(client, { "dev", "MatchEndPreview" })
		local Stage = softRequire(client, { "match", "VictoryStage" })
		if Preview and Stage then
			local c = Preview.start(store, MatchClient, Stage)
			if c then
				table.insert(conns, c)
			end
		end
	end

	local unsubscribe = store.subscribe(syncMouse)
	syncMouse(store.getState())

	-- Таймеры: чистка лент и строки таблицы, пока она открыта.
	local tickAcc, rowsAcc = 0, ROWS_INTERVAL
	local autoRespawnFor: any = nil
	on(RunService.Heartbeat, function(dt: number)
		-- HUD v4 (RA C12): на нуле отсчёта RESPAWN — возрождение само (сервер принимает с readyAt)
		local d = store.getState().death
		if UiConfig.HudVersion == "v4" and d and d.readyAt and d ~= autoRespawnFor and Motion.serverNow() >= d.readyAt then
			autoRespawnFor = d
			MatchClient.requestRespawn()
		end
		tickAcc += dt
		if tickAcc >= TICK then
			tickAcc = 0
			dispatch({ type = "Tick", now = os.clock() })
		end
		if store.getState().scoreboardOpen then
			rowsAcc += dt
			if rowsAcc >= ROWS_INTERVAL then
				rowsAcc = 0
				dispatch({ type = "ScoreRows", rows = collectRows(CombatConfig.ParticipantsFolder or "Participants") })
			end
		else
			rowsAcc = ROWS_INTERVAL
		end
	end)

	local function stop()
		unsubscribe()
		for _, c in conns do
			c:Disconnect()
		end
		table.clear(conns)
	end
	return actions, stop
end

return ArenaBridge
