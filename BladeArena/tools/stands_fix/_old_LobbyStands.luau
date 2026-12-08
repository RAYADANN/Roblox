--!strict
-- Витрины лобби BladeHub (coder-lb 30.11; отчёт docs/reports/lobby_lb_v1.md).
-- Workspace.Lobby…Stands.Stand_<n>: атрибуты SkinKey ("Knife@Skin"), PriceKind (Robux|Coins|Gems|Case, необязателен),
-- часть PromptPart. Клиент вешает локальный ProximityPrompt (если builder не поставил свой) и подписывает табличку
-- витрины ценой из конфигов (StandLogic): TextLabel с именем Name/ItemName, Price/PriceText, Rarity; ImageLabel
-- PriceIcon/CurrencyIcon. По нажатию:
--   куплено → надеть (LoadoutController.actions.equipItem);
--   Coins/Gems → покупка через Loadout (LoadoutBuy), не хватает — тост и Shop → Gems;
--   Robux → ShopPurchase "stand:<SkinKey>" (PurchaseServer → PromptProductPurchase); id продукта 0 → тост «скоро»
--     и Shop → Limited (цены Robux Daniil ещё не утвердил);
--   Case → страница Cases + тост, из какого кейса падает; None (ивент) → тост с подписью источника.

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")

local LoadoutConfig = require(ReplicatedStorage.shared.config.LoadoutConfig)
local MatchConfig = require(ReplicatedStorage.shared.config.MatchConfig)
local LeaderboardFormat = require(ReplicatedStorage.shared.lobbyhub.LeaderboardFormat)
local StandLogic = require(ReplicatedStorage.shared.lobbyhub.StandLogic)
local UI = ReplicatedStorage:WaitForChild("UI")
local Tokens = require(UI.ra.kit.Tokens)

local T = Tokens
local SCAN_EVERY = 1

local LobbyStands = {}

LobbyStands.Text = {
	buy = "Buy",
	equip = "Equip",
	equipped = "Equipped",
	openCase = "Open Cases",
	soon = "Robux price coming soon",
	comingSoon = "Coming soon",
	dropsFrom = "Drops from the %s",
	notEnough = "Not enough %s",
	bought = "Unlocked %s!",
	locked = "Not for sale",
}
local TXT = LobbyStands.Text

type Stand = { model: Instance, key: string, info: StandLogic.Info, prompt: ProximityPrompt, own: boolean, conn: RBXScriptConnection }

local Zap: any = nil
local Loadout: any = nil
local Lobby: any = nil
local EcoData: any = nil
local stands: { [Instance]: Stand } = {}
local inLobby = false
local started = false

local ecoTried = false
local function eco(): any
	if not EcoData and not ecoTried then
		ecoTried = true
		local ok, e = pcall(require, UI.ra.eco.EcoData)
		if ok then
			EcoData = e
		else
			warn("[LobbyStands] EcoData: " .. tostring(e))
		end
	end
	return EcoData
end

local function toast(text: string, color: Color3?)
	if eco() then
		EcoData.Toast:Fire({ text = text, color = color })
		if game:GetService("RunService"):IsStudio() then
			print("[LobbyStands] toast: " .. text)
		end
	end
end

local function owned(info: StandLogic.Info): (boolean, boolean)
	if not Loadout then
		return false, false
	end
	local st = Loadout.getState()
	local set = st.owned and st.owned[info.kind]
	local item = StandLogic.item(info.key)
	local has = (item and item.default == true) or (set ~= nil and set[info.key] == true)
	local eq = st.equipped and st.equipped[info.kind] == info.key
	return has, eq == true
end

local CASE_ICON = { Rookie = T.Icon.case_daily, Crown = T.Icon.case_royal, Nebula = T.Icon.case_holo, Ronin = T.Icon.case_shogun }

-- Текст цены и иконка валюты. Robux: иконка nil — остаётся иконка Robux builder'а на табличке.
local function priceText(info: StandLogic.Info): (string, string?)
	local pk = info.priceKind
	if pk == "Coins" then
		return LeaderboardFormat.comma(info.coins or 0), T.Icon.coin
	elseif pk == "Gems" then
		return LeaderboardFormat.comma(info.gems or 0), T.Icon.gem
	elseif pk == "Robux" then
		if (info.productId or 0) <= 0 then
			return "SOON", eco() and EcoData.Icon.robux or nil
		end
		return LeaderboardFormat.comma(info.robux or 0), eco() and EcoData.Icon.robux or nil
	elseif pk == "Case" then
		if info.kind == "Case" then
			return LeaderboardFormat.comma(info.coins or 0), T.Icon.coin -- витрина кейса: цена из CasesConfig
		end
		return string.upper(info.caseName or "CASE"), info.caseId and CASE_ICON[info.caseId] or T.Icon.case_daily
	end
	return "", nil -- None: только показ, без цены
end

local function setLabel(root: Instance, names: { string }, text: string, color: Color3?)
	for _, n in names do
		for _, d in root:GetDescendants() do
			if d.Name == n and d:IsA("TextLabel") then
				d.Text = text
				if color then
					d.TextColor3 = color
				end
			end
		end
	end
end

local function refreshStand(s: Stand)
	local has, eq = owned(s.info)
	local price, icon = priceText(s.info)
	local p = s.prompt
	p.ObjectText = s.info.name
	if eq then
		p.ActionText = TXT.equipped
	elseif has then
		p.ActionText = TXT.equip
	elseif s.info.kind == "Case" then
		p.ActionText = `{TXT.openCase} · {price}`
	elseif s.info.priceKind == "Case" then
		p.ActionText = TXT.openCase
	elseif s.info.priceKind == "None" then
		p.ActionText = s.info.note or TXT.locked
	elseif price == "SOON" then
		p.ActionText = TXT.comingSoon
	else
		p.ActionText = if s.info.priceKind == "Robux" and price ~= "SOON"
			then `{TXT.buy} · {LeaderboardFormat.ROBUX} {price}`
			else `{TXT.buy} · {price}`
	end
	p.Enabled = not eq
	-- табличка витрины (подписи builder'а)
	-- Табличка builder'а: Sign.Plate — Title (имя), Rarity («MYTHIC SKIN · DRAGON»), PriceRow.Price/PriceIcon.
	local item = StandLogic.item(s.info.key)
	local knife = item and item.knife and LoadoutConfig.get("Knife", item.knife)
	local typeLine = string.upper(s.info.rarity)
		.. (if s.info.kind == "Case" then " CASE" elseif s.info.kind == "Skin" then " SKIN" else " KNIFE")
	if knife and s.info.kind == "Skin" then
		typeLine ..= " · " .. string.upper(knife.name)
	end
	setLabel(s.model, { "Title", "Name", "ItemName" }, string.upper(s.info.name))
	setLabel(s.model, { "Rarity" }, typeLine) -- цвет — builder'а
	setLabel(s.model, { "Price", "PriceText" }, if has then "OWNED" else price)
	for _, d in s.model:GetDescendants() do
		if (d.Name == "PriceIcon" or d.Name == "CurrencyIcon") and d:IsA("ImageLabel") then
			if icon then
				d.Image = icon
				d.ImageColor3 = Color3.new(1, 1, 1) -- стандартный белый глиф кита (без зелёного v5)
			end
			d.Visible = not has and s.info.priceKind ~= "None" and (icon ~= nil or s.info.priceKind == "Robux")
		end
	end
end

local function waitOwned(info: StandLogic.Info)
	task.spawn(function()
		local t0 = os.clock()
		while os.clock() - t0 < 4 do
			task.wait(0.25)
			if owned(info) then
				toast(string.format(TXT.bought, info.name), T.C.positive)
				if Loadout then
					Loadout.actions.equipItem(info.kind, info.key)
				end
				return
			end
		end
	end)
end

local function onTriggered(s: Stand)
	local info = s.info
	local has, eq = owned(info)
	if eq then
		return
	end
	if has then
		Loadout.actions.equipItem(info.kind, info.key)
		return
	end
	local pk = info.priceKind
	if pk == "Coins" or pk == "Gems" then
		local st = Loadout.getState()
		local gems = pk == "Gems"
		local need = if gems then info.gems or 0 else info.coins or 0
		local have = if gems then st.gems or 0 else st.coins or 0
		if have < need then
			toast(string.format(TXT.notEnough, if gems then "gems" else "coins"), T.C.negative)
			if eco() then
				EcoData.openShop("Gems")
			end
			return
		end
		Loadout.actions.buyItem(info.kind, info.key, gems)
		waitOwned(info)
	elseif pk == "Robux" then
		if (info.productId or 0) <= 0 then
			toast(TXT.soon)
			if eco() then
				EcoData.openShop("Limited")
			end
			return
		end
		if Zap then
			Zap.ShopPurchase.Fire({ offer = StandLogic.OfferKind .. ":" .. info.key })
			waitOwned(info)
		end
	elseif pk == "Case" then
		if info.kind == "Case" and eco() and info.caseId then
			EcoData.openCase(info.caseId) -- витрина кейса: страница Cases сразу на этом кейсе
		else
			toast(string.format(TXT.dropsFrom, info.caseName or "cases"))
			if Lobby then
				Lobby.openPage("Cases")
			end
		end
	else
		toast(info.note or TXT.locked)
	end
end

local function addStand(model: Instance)
	local key = model:GetAttribute("SkinKey")
	if type(key) ~= "string" then
		return
	end
	local part = model:FindFirstChild("PromptPart", true)
	if not part or not part:IsA("BasePart") then
		return -- ещё не подгрузилось (StreamingEnabled)
	end
	local info = StandLogic.info(key, model:GetAttribute("PriceKind"), model:GetAttribute("CaseId"))
	if not info then
		warn(`[LobbyStands] {model.Name}: SkinKey {key} нет в LoadoutConfig`)
		stands[model] = nil
		return
	end
	local prompt = part:FindFirstChildWhichIsA("ProximityPrompt")
	local own = false
	if not prompt then
		local np = Instance.new("ProximityPrompt")
		np.Name = "BA_StandPrompt"
		np.HoldDuration = 0
		np.MaxActivationDistance = 10
		np.RequiresLineOfSight = false
		np.KeyboardKeyCode = Enum.KeyCode.E
		np.Parent = part
		prompt = np
		own = true
	end
	local p = prompt :: ProximityPrompt
	local s: Stand = { model = model, key = key, info = info, prompt = p, own = own, conn = nil :: any }
	s.conn = p.Triggered:Connect(function()
		onTriggered(s)
	end)
	stands[model] = s
	refreshStand(s)
end

local function dropStand(s: Stand)
	s.conn:Disconnect()
	if s.own then
		s.prompt:Destroy()
	end
	stands[s.model] = nil
end

local function scan()
	for m, s in stands do
		if not m:IsDescendantOf(Workspace) or not s.prompt:IsDescendantOf(Workspace) then
			dropStand(s)
		end
	end
	local lobby = Workspace:FindFirstChild(MatchConfig.LobbyFolder)
	local folder = lobby and lobby:FindFirstChild("Stands", true)
	if not folder then
		return
	end
	for _, m in folder:GetChildren() do
		if not stands[m] and m.Name:match("^Stand_") then
			addStand(m)
		end
	end
end

local function refreshAll()
	for _, s in stands do
		refreshStand(s)
	end
end

function LobbyStands.start(lobbyClient: any, loadout: any)
	if started then
		return
	end
	started = true
	Lobby, Loadout = lobbyClient, loadout
	local okZ, z = pcall(require, script.Parent.Parent.net.NetClient)
	Zap = if okZ then z else nil
	if Loadout then
		Loadout.subscribe(function()
			refreshAll()
		end)
	end
	if Lobby then
		Lobby.subscribe(function(st)
			inLobby = st.inLobby == true
			for _, s in stands do
				s.prompt.Enabled = inLobby and s.prompt.Enabled
			end
			if inLobby then
				refreshAll()
			end
		end)
		inLobby = Lobby.getState().inLobby == true
	end
	-- Studio-проверка без клавиши E: LocalPlayer.BA_StandTest:Fire("Stand_3") — как нажатие промпта витрины.
	if game:GetService("RunService"):IsStudio() then
		local ev = Instance.new("BindableEvent")
		ev.Name = "BA_StandTest"
		ev.Event:Connect(function(name: string)
			for m, st in stands do
				if m.Name == name then
					onTriggered(st)
				end
			end
		end)
		ev.Parent = game:GetService("Players").LocalPlayer
	end
	task.spawn(function()
		while true do
			task.wait(SCAN_EVERY)
			if inLobby then
				local ok, err = pcall(scan)
				if not ok then
					warn("[LobbyStands] " .. tostring(err))
				end
			end
		end
	end)
end

LobbyStands.scan = scan
LobbyStands.trigger = function(model: Instance)
	local s = stands[model]
	if s then
		onTriggered(s)
	end
end

return LobbyStands
