--!strict
-- Корень лобби UI v4 (этап 3): подписка на LobbyClient (в лобби / страница / голосование), LoadoutController (валюта,
-- открыт ли Loadout), MatchClient (фаза, таймер, карта) и список игроков. Рисует HUD лобби и страницы-заготовки.
-- Сам экран Loadout рисует LoadoutRoot (ui/loadout) — при LobbyConfig.LoadoutVersion = "v4" это ra/lobby/LoadoutPage.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local React = require(ReplicatedStorage:WaitForChild("Packages").React)
local LobbyConfig = require(script.Parent.LobbyConfig)
local LobbyHud = require(script.Parent.LobbyHud)
local PageFrame = require(script.Parent.parts.PageFrame)
local ServerList = require(script.Parent.parts.ServerList)
local Txt = require(script.Parent.parts.Txt)
local QuestData = require(script.Parent.Parent.tasks.QuestData) -- этап 6: задания (панель, Daily Case, бейдж Tasks)
-- этап 5 (ui-shop): окна Cases / Shop, открытие кейса, уведомления экономики
local EcoData = require(script.Parent.Parent.eco.EcoData)
local CasesPage = require(script.Parent.Parent.eco.CasesPage)
local ShopPage = require(script.Parent.Parent.eco.ShopPage)
local CaseOpening = require(script.Parent.Parent.eco.CaseOpening)
local EcoToast = require(script.Parent.Parent.eco.EcoToast)
-- этап 7 (bpass): окно Battle Pass, бейдж дока = наград к Claim
local PassData = require(script.Parent.Parent.pass.PassData)
local PassPage = require(script.Parent.Parent.pass.PassPage)
-- этап 8 (ranked): окно Ranked — свой ScreenGui RankedUI (client/RankedBoot); здесь только бейдж дока
local RankedData = require(script.Parent.Parent.ranked.RankedData)
-- ui-freeskin 01.12: окно FREE EPIC SKIN (подарок в лобби / кнопка сбоку HUD)
local FreeSkinWindow = require(script.Parent.Parent.freeskin.FreeSkinWindow)
local e = React.createElement

export type Props = { lobby: any, loadout: any, match: any? }

local function useSubscribe(src: any): any
	local st, setSt = React.useState(src.getState())
	React.useEffect(function()
		setSt(src.getState())
		return src.subscribe(setSt)
	end, {})
	return st
end

local function useMatch(match: any?): any
	local st, setSt = React.useState(if match then match.getState() else nil)
	React.useEffect(function()
		if not match then
			return nil
		end
		setSt(match.getState())
		local c = match.StateChanged:Connect(setSt)
		return function()
			c:Disconnect()
		end
	end, {})
	return st
end

local function useServer(): { ServerList.Entry }
	local rev, setRev = React.useState(0)
	React.useEffect(function()
		local conns: { RBXScriptConnection } = {}
		local function bump()
			setRev(function(r)
				return r + 1
			end)
		end
		local function watch(p: Player)
			table.insert(conns, p:GetAttributeChangedSignal("Level"):Connect(bump))
			table.insert(conns, p:GetAttributeChangedSignal("Device"):Connect(bump))
		end
		for _, p in Players:GetPlayers() do
			watch(p)
		end
		table.insert(conns, Players.PlayerAdded:Connect(function(p)
			watch(p)
			bump()
		end))
		table.insert(conns, Players.PlayerRemoving:Connect(function()
			task.defer(bump)
		end))
		return function()
			for _, c in conns do
				c:Disconnect()
			end
		end
	end, {})
	local out: { ServerList.Entry } = {}
	local me = Players.LocalPlayer
	for _, p in Players:GetPlayers() do
		local lv = p:GetAttribute("Level")
		table.insert(out, {
			name = p.DisplayName,
			level = if type(lv) == "number" then lv else LobbyConfig.StubLevel,
			me = p == me,
			device = p:GetAttribute("Device") :: string?,
		})
	end
	table.sort(out, function(a, b)
		return a.level > b.level
	end)
	local _ = rev
	return out
end

local function LobbyRoot(props: Props)
	local lobby = useSubscribe(props.lobby)
	local loadout = useSubscribe(props.loadout)
	local match = useMatch(props.match)
	local server = useServer()
	local now = Txt.useNow()
	local eco = EcoData.useEconomy()
	local ecoOn = eco ~= nil and eco.loaded == true
	-- валюта: EconomySync (этап 5), пока он не пришёл — LoadoutSync
	local coins = if ecoOn then eco.coins else loadout.coins
	local gems = if ecoOn then eco.gems else loadout.gems
	local badges = table.clone(LobbyConfig.StubBadges)
	local quests = QuestData.useLobby(now)
	badges.Tasks = if quests.ready > 0 then quests.ready else nil
	if ecoOn then
		local n = EcoData.casesOwned(eco)
		badges.Cases = if n > 0 then n else nil
	end
	local pass = PassData.usePass()
	if pass then -- клиент пасса есть: бейдж только настоящий (заглушка LobbyConfig.StubBadges.Pass снята)
		local n = PassData.claimable(pass)
		badges.Pass = if n > 0 then n else nil
	end
	-- Ranked (этап 8): награды Ranked Pass + ranked-квесты к Claim (заглушка StubBadges.Ranked снята, когда пришёл синк)
	local rankedSt = RankedData.useRanked(RankedData.client())
	if rankedSt and rankedSt.loaded then
		local a, b = RankedData.badge(rankedSt)
		badges.Ranked = if a + b > 0 then a + b else nil
	end
	local opening, setOpening = React.useState(false)
	React.useEffect(function()
		local ec = EcoData.economy()
		if not ec then
			return nil
		end
		local c = ec.CaseOpened:Connect(function()
			setOpening(true)
			task.delay(12, function()
				setOpening(false)
			end)
		end)
		return function()
			c:Disconnect()
		end
	end, {})
	local function toGems()
		EcoData.openShop("Gems")
	end
	-- Studio-проверка этапа 5 без клика: LocalPlayer.BA_EcoTest:Invoke("page", "Cases") / ("open", "Rookie", 1) /
	-- ("buy", "gems:GemStack") / ("buyCase", "Crown", false) / ("shop", "Gems") / ("state") — только в Studio.
	React.useEffect(function()
		if not game:GetService("RunService"):IsStudio() then
			return nil
		end
		local lp = Players.LocalPlayer
		local bf = Instance.new("BindableFunction")
		bf.Name = "BA_EcoTest"
		bf.OnInvoke = function(cmd: string, a: any, b: any): any
			local ec = EcoData.economy()
			if cmd == "page" then
				props.lobby.openPage(a)
			elseif cmd == "open" and ec then
				ec.openCase(a, b or 1)
			elseif cmd == "buy" and ec then
				ec.purchase(a, b)
			elseif cmd == "buyCase" and ec then
				ec.buyCase(a, 1, b == true)
			elseif cmd == "closeOpening" then
				EcoData.CloseOpening:Fire()
			elseif cmd == "shop" then
				EcoData.openShop(a)
			elseif cmd == "state" and ec then
				local st = ec.getState()
				local cs = {}
				for k, v in st.cases do
					table.insert(cs, k .. "=" .. v)
				end
				return string.format("loaded=%s coins=%d gems=%d cases=%s featured=%s limited=%s", tostring(st.loaded), st.coins, st.gems, table.concat(cs, ","), table.concat(st.featured, ","), table.concat(st.limited, ","))
			end
			return "ok"
		end
		bf.Parent = lp
		return function()
			bf:Destroy()
		end
	end, {})

	local hudVisible = lobby.inLobby and lobby.page == nil and not loadout.open
	local hudMounted = PageFrame.usePresence(hudVisible, 0.16)
	local page = lobby.page
	local lastPage = React.useRef(page)
	if page then
		lastPage.current = page
	end
	local pageMounted = PageFrame.usePresence(page ~= nil, 0.16)

	local function onDock(id: string)
		props.lobby.openPage(id)
	end
	local children: { [string]: any } = {}
	if hudMounted then
		children.Hud = e(LobbyHud, {
			visible = hudVisible,
			coins = coins,
			gems = gems,
			badges = badges,
			vote = lobby.vote,
			match = match,
			now = now,
			server = server,
			pending = lobby.pending,
			onPlay = props.lobby.play,
			onDock = onDock,
			onVote = props.lobby.castVote,
			onDailyCase = function()
				props.lobby.openPage("Cases")
			end,
			onTasks = function()
				props.lobby.openPage("Tasks")
			end,
			quests = quests,
			onPlus = toGems,
		})
	end
	-- Settings — настоящее окно (ui/ra/settings, свой ScreenGui SettingsUI, этап 4), не заготовка
	-- Tasks — настоящее окно (ui/ra/tasks, свой ScreenGui TasksUI, этап 6), не заготовка
	if pageMounted and lastPage.current and lastPage.current ~= "Settings" and lastPage.current ~= "Tasks" and lastPage.current ~= "Ranked" then
		local pg = lastPage.current :: string
		local visible = page ~= nil
		local common: any = {
			key = pg,
			page = pg,
			visible = visible,
			coins = coins,
			gems = gems,
			badges = badges,
			onClose = props.lobby.closePage,
			onDock = onDock,
			onPlus = toGems,
		}
		if pg == "Cases" then
			common.subtitle = CasesPage.subtitle(eco)
			common.render = function(m)
				return { Cases = e(CasesPage.Body, { m = m, visible = visible, eco = eco, opening = opening }) }
			end
			common.hidden = EcoData.coverHidden -- perf v2: под затемнением открытия кейса окно не рисуем
			children.Page = e(PageFrame.Frame, common)
		elseif pg == "Pass" then
			common.subtitle = PassPage.subtitle
			common.render = function(m)
				return { Pass = e(PassPage.Body, { m = m, visible = visible, st = pass, now = now }) }
			end
			children.Page = e(PageFrame.Frame, common)
		elseif pg == "Shop" then
			common.noHeader = true
			common.noClose = true
			common.render = function(m)
				return { Shop = e(ShopPage.Body, { m = m, visible = visible, eco = eco, onClose = props.lobby.closePage }) }
			end
			children.Page = e(PageFrame.Frame, common)
		else
			common.render = function()
				return {}
			end
			children.Page = e(PageFrame.Stub, common)
		end
	end
	children.FreeSkin = e(FreeSkinWindow.Root, { inLobby = lobby.inLobby })
	children.Opening = e(CaseOpening, {})
	children.Toast = e(EcoToast, {})
	return e("Frame", { Name = "LobbyRoot", Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1 }, children)
end

return LobbyRoot
