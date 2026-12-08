--!strict
-- Экран Loadout на клиенте (ui_loadout_v1): состояние, открытие/закрытие, клавиши, сеть (Zap «-- loadout»),
-- режим меню (курсор свободен, руки и HUD скрыты, фон размыт), превью Kill FX. Отрисовка — ui/loadout/LoadoutScreen.
-- Открыть: клавиша B / геймпад Y, кнопка LOADOUT в таблице (телефон), LoadoutController.open().
-- Закрыть: B / Y ещё раз, кнопка Loadout в нижнем доке.

local Lighting = game:GetService("Lighting")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local UserInputService = game:GetService("UserInputService")
local Workspace = game:GetService("Workspace")

local LoadoutConfig = require(ReplicatedStorage.shared.config.LoadoutConfig)
local Logger = require(ReplicatedStorage.shared.util.Logger)
local KillFxPreview = require(script.Parent.KillFxPreview)

local client = script.Parent.Parent -- loadout → client
local LoadoutState = require(client.ui.loadout.LoadoutState)
local LoadoutTypes = require(client.ui.loadout.LoadoutTypes)
local LoadoutView = require(client.ui.loadout.LoadoutView)

type State = LoadoutTypes.State

local function softRequire(path: { string }): any
	local node: Instance? = client
	for _, name in path do
		node = node and node:FindFirstChild(name)
	end
	if node and node:IsA("ModuleScript") then
		local ok, result = pcall(require, node)
		if ok then
			return result
		end
		warn(`[Loadout] {table.concat(path, ".")}: {result}`)
	end
	return nil
end

local LoadoutController = {}

local player = Players.LocalPlayer
local state: State = LoadoutState.initial()
local listeners: { (State) -> () } = {}
local Zap: any = nil
local Camera: any = nil
local Viewmodel: any = nil
local CombatClient: any = nil
local MatchClient: any = nil
local SoundManager: any = nil
local blur: BlurEffect? = nil
local started = false
local dockHandler: ((name: string) -> ())? = nil

-- UI v4 этап 3 (ui-lobby): экран Loadout в стиле RA (ui/ra/lobby/LoadoutPage) — размытие делает кит (Backdrop),
-- своё размытие контроллера не включаем. Флаг — ui/ra/lobby/LobbyConfig.LoadoutVersion.
local function isV4(): boolean
	local cfg = client.ui:FindFirstChild("ra") and client.ui.ra:FindFirstChild("lobby") and client.ui.ra.lobby:FindFirstChild("LobbyConfig")
	if cfg and cfg:IsA("ModuleScript") then
		local ok, c = pcall(require, cfg)
		return ok and (c :: any).LoadoutVersion == "v4"
	end
	return false
end

local function inLobby(): boolean
	return player:GetAttribute("InLobby") == true
end

local function emit()
	for _, fn in listeners do
		task.spawn(fn, state)
	end
end

-- Новое состояние: копия с изменениями (React видит новую ссылку).
local function update(fn: (State) -> ())
	local n = table.clone(state)
	n.preview = table.clone(state.preview)
	n.filter = table.clone(state.filter)
	n.equipped = table.clone(state.equipped)
	fn(n)
	n.seq = state.seq + 1
	state = n
	emit()
end

local function click()
	if SoundManager then
		SoundManager.play("ui_click")
	end
end

local function syncPreview()
	if not state.open or state.kind ~= "KillFx" then
		KillFxPreview.stop()
		if blur then
			blur.Enabled = state.open and not isV4()
		end
		return
	end
	if blur then
		blur.Enabled = false -- у Kill FX размытие делает DepthOfField (манекен в фокусе)
	end
	local item = LoadoutView.previewItem(state, "KillFx")
	KillFxPreview.setEffect(if item then item.id else "Default")
	KillFxPreview.setZoom(state.zoom)
	KillFxPreview.start()
end

local function gameGui(): ScreenGui?
	local gui = player:FindFirstChildOfClass("PlayerGui")
	local g = gui and gui:FindFirstChild("GameUI")
	return if g and g:IsA("ScreenGui") then g else nil
end

-- Вернуть захват мыши, только если бой его ждёт (жив, идёт матч).
local function wantsMouseLock(): boolean
	local char = player.Character
	local hum = char and char:FindFirstChildOfClass("Humanoid")
	if not hum or hum.Health <= 0 or inLobby() then
		return false -- в лобби курсор всегда свободен
	end
	local st = MatchClient and MatchClient.getState()
	return st == nil or st.phase == "Playing"
end

function LoadoutController.isOpen(): boolean
	return state.open
end

function LoadoutController.getState(): State
	return state
end

function LoadoutController.subscribe(fn: (State) -> ()): () -> ()
	table.insert(listeners, fn)
	return function()
		local i = table.find(listeners, fn)
		if i then
			table.remove(listeners, i)
		end
	end
end

function LoadoutController.open()
	if state.open then
		return
	end
	click()
	player:SetAttribute("LoadoutOpen", true)
	if CombatClient then
		pcall(CombatClient.setTriggerHeld, false)
		pcall(CombatClient.setAiming, false)
	end
	if Camera and Camera.setMouseLocked then
		Camera.setMouseLocked(false)
	end
	if Viewmodel then
		Viewmodel.setVisible(false)
	end
	local g = gameGui()
	if g then
		g.Enabled = false
	end
	if Zap then
		Zap.LoadoutRequest.Fire({ clientTime = Workspace:GetServerTimeNow() })
	end
	update(function(s)
		s.open = true
		s.preview = {}
	end)
	syncPreview()
end

function LoadoutController.close()
	if not state.open then
		return
	end
	click()
	update(function(s)
		s.open = false
	end)
	syncPreview()
	player:SetAttribute("LoadoutOpen", false)
	if not inLobby() then -- в лобби HUD матча и руки остаются скрытыми (client/lobby/LobbyClient)
		local g = gameGui()
		if g then
			g.Enabled = true
		end
		if Viewmodel then
			Viewmodel.setVisible(true)
		end
	end
	if Camera and Camera.setMouseLocked then
		Camera.setMouseLocked(wantsMouseLock())
	end
end

-- Док внутри экрана (Leave, Cases, Tasks…): обработчик ставит лобби (client/lobby/LobbyClient).
function LoadoutController.setDockHandler(fn: ((name: string) -> ())?)
	dockHandler = fn
end

function LoadoutController.toggle()
	if state.open then
		LoadoutController.close()
	else
		LoadoutController.open()
	end
end

local actions: LoadoutTypes.Actions = {
	close = LoadoutController.close,
	setKind = function(kind)
		if kind ~= state.kind then
			click()
			update(function(s)
				s.kind = kind
			end)
			syncPreview()
		end
	end,
	cycleKind = function(dir)
		click()
		update(function(s)
			s.kind = LoadoutState.cycleKind(s.kind, dir)
		end)
		syncPreview()
	end,
	setFilter = function(filter)
		click()
		update(function(s)
			s.filter[s.kind] = filter
		end)
	end,
	select = function(id)
		click()
		local kind = state.kind
		local item = LoadoutConfig.get(kind, id)
		if not item then
			return
		end
		local equip = LoadoutView.isOwned(state, kind, item) and state.equipped[kind] ~= id
		update(function(s)
			s.preview[kind] = id
			if equip then
				s.equipped[kind] = id -- оптимистично; сервер подтвердит LoadoutSync
			end
		end)
		if equip and Zap then
			Zap.LoadoutEquip.Fire({ kind = kind, id = id })
		end
		syncPreview()
	end,
	buy = function(useGems)
		click()
		local item = LoadoutView.previewItem(state, state.kind)
		if item and Zap then
			Zap.LoadoutBuy.Fire({ kind = state.kind, id = item.id, gems = useGems })
		end
	end,
	openCases = function()
		click()
		Logger.info("Loadout", "OPEN CASES — заглушка (кейсов пока нет)")
	end,
	addCurrency = function()
		click()
		Logger.info("Loadout", "+ гемы — заглушка (магазина пока нет)")
	end,
	dock = function(name)
		if dockHandler then
			dockHandler(name)
		elseif name == "Loadout" then
			LoadoutController.close()
		else
			click()
			Logger.info("Loadout", `док {name} — заглушка`)
		end
	end,
	replay = function()
		click()
		KillFxPreview.replay()
	end,
	zoom = function(dir)
		click()
		update(function(s)
			s.zoom = math.clamp(s.zoom + dir * LoadoutConfig.PreviewZoomStep, LoadoutConfig.PreviewZoomMin, LoadoutConfig.PreviewZoomMax)
		end)
		KillFxPreview.setZoom(state.zoom)
	end,
	setPreviewRect = function(pos, size)
		KillFxPreview.setRect(pos, size)
	end,
	-- UI v4 (ui-lobby 22.11): надеть любой купленный предмет; скин чужого ножа — сначала нож (если куплен), потом скин.
	equipItem = function(kind, id)
		local item = LoadoutConfig.get(kind, id)
		if not item or not LoadoutView.isOwned(state, kind, item) or not Zap then
			return
		end
		local knifeFirst: string? = nil
		if kind == "Skin" and item.knife and item.knife ~= state.equipped.Knife then
			local knife = LoadoutConfig.get("Knife", item.knife)
			if not knife or not LoadoutView.isOwned(state, "Knife", knife) then
				return
			end
			knifeFirst = item.knife
		end
		click()
		update(function(s)
			if knifeFirst then
				s.equipped.Knife = knifeFirst
			end
			s.equipped[kind] = id
			s.preview[kind] = id
		end)
		if knifeFirst then
			Zap.LoadoutEquip.Fire({ kind = "Knife", id = knifeFirst })
		end
		Zap.LoadoutEquip.Fire({ kind = kind, id = id })
		syncPreview()
	end,
	-- UI v4: купить конкретный предмет (не только превью текущей вкладки).
	buyItem = function(kind, id, useGems)
		click()
		if Zap and LoadoutConfig.get(kind, id) then
			Zap.LoadoutBuy.Fire({ kind = kind, id = id, gems = useGems })
		end
	end,
	-- UI v4: только превью (без надевания) — Kill FX манекен показывает выбранный эффект.
	preview = function(kind, id)
		update(function(s)
			s.preview[kind] = id
		end)
		syncPreview()
	end,
}
LoadoutController.actions = actions

local function toSet(list: { string }): { [string]: boolean }
	local set = {}
	for _, id in list do
		set[id] = true
	end
	return set
end

function LoadoutController.start()
	if started then
		return
	end
	started = true
	Zap = softRequire({ "net", "NetClient" })
	Camera = softRequire({ "camera", "FirstPersonCamera" })
	Viewmodel = softRequire({ "viewmodel", "Viewmodel" })
	CombatClient = softRequire({ "combat", "CombatClient" })
	MatchClient = softRequire({ "match", "MatchClient" })
	SoundManager = softRequire({ "core", "SoundManager" })
	KillFxPreview.setCombatFx(softRequire({ "vfx", "CombatFx" }))
	KillFxPreview.setReplayEvery(LoadoutConfig.PreviewReplayEvery)

	local b = Instance.new("BlurEffect")
	b.Name = "LoadoutBlur"
	b.Size = 14
	b.Enabled = false
	b.Parent = Lighting
	blur = b
	player:SetAttribute("LoadoutOpen", false)
	-- Studio-only отладка для агентов (loadfix 22.11): модули из command bar грузятся отдельной копией, поэтому команды —
	-- через атрибут игрока BA_DevLoadout = "open|Skin" / "buy|Skin|Kunai@Grave" / "equip|Skin|Kunai@Grave" / "close".
	if game:GetService("RunService"):IsStudio() then
		player:GetAttributeChangedSignal("BA_DevLoadout"):Connect(function()
			local v = player:GetAttribute("BA_DevLoadout")
			if type(v) ~= "string" or v == "" then
				return
			end
			local parts = string.split(v, "|")
			local cmd, kind, id = parts[1], parts[2], parts[3]
			if cmd == "open" then
				LoadoutController.open()
				if kind and kind ~= "" then
					actions.setKind(kind)
				end
			elseif cmd == "buy" and kind and id then
				actions.buyItem(kind, id, false)
			elseif cmd == "equip" and kind and id then
				actions.equipItem(kind, id)
			elseif cmd == "close" then
				LoadoutController.close()
			end
		end)
	end

	if Zap then
		Zap.LoadoutSync.On(function(data)
			update(function(s)
				s.coins = data.coins
				s.gems = data.gems
				s.equipped = { Knife = data.knife, Skin = data.skin, KillFx = data.killFx }
				s.owned = { Knife = toSet(data.ownedKnives), Skin = toSet(data.ownedSkins), KillFx = toSet(data.ownedKillFx) }
			end)
			syncPreview()
		end)
		Zap.LoadoutRequest.Fire({ clientTime = Workspace:GetServerTimeNow() })
	end

	-- Клавиша Loadout — из настроек игрока (client/settings/Keybinds, по умолчанию LoadoutConfig.OpenKey = B)
	local okKb, Keybinds = pcall(require, script.Parent.Parent.settings.Keybinds)
	if not okKb then
		Keybinds = nil
	end
	UserInputService.InputBegan:Connect(function(input, processed)
		if processed then
			return
		end
		local key = input.KeyCode
		if (if Keybinds then Keybinds.matches("Loadout", input) else key == LoadoutConfig.OpenKey) or key == LoadoutConfig.OpenPad then
			LoadoutController.toggle()
		elseif state.open and (key == Enum.KeyCode.Q or key == Enum.KeyCode.ButtonL1) then
			actions.cycleKind(-1)
		elseif state.open and (key == Enum.KeyCode.E or key == Enum.KeyCode.ButtonR1) then
			actions.cycleKind(1)
		elseif state.open and key == Enum.KeyCode.Return then
			local item = LoadoutView.previewItem(state, state.kind)
			if item and item.source.kind == "Case" and not LoadoutView.isOwned(state, state.kind, item) then
				actions.openCases()
			end
		end
	end)
end

return LoadoutController
