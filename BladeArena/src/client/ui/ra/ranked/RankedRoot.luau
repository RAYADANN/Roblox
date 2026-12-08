--!strict
-- Корень окна Ranked (ScreenGui RankedUI, монтирует client/RankedBoot). Открыто, пока страница лобби = "Ranked".
-- Данные — RankedClient (Elo, очередь, пасс, квесты, лидерборд), валюта — LoadoutController, фаза матча — MatchClient.
-- Действия: Play (очередь ranked; сервер решает), Cancel, Claim (пасс/квесты), GET PASS (EconomyClient.purchase "rp:N"),
-- подарок (GiftPicker магазина), док/Leave — LobbyClient. События сервера → тосты (EcoData.Toast, EcoToast лобби).

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local React = require(ReplicatedStorage:WaitForChild("Packages").React)

local PageFrame = require(script.Parent.Parent.lobby.parts.PageFrame)
local LobbyConfig = require(script.Parent.Parent.lobby.LobbyConfig)
local Txt = require(script.Parent.Parent.lobby.parts.Txt)
local EcoData = require(script.Parent.Parent.eco.EcoData)
local GiftPicker = require(script.Parent.Parent.eco.GiftPicker)
local Kit = require(script.Parent.Parent.kit)
local RankedData = require(script.Parent.RankedData)
local RankedPage = require(script.Parent.RankedPage)
local e = React.createElement
local TX = RankedData.Text

export type Props = { ranked: any, lobby: any, loadout: any?, match: any? }

local function useSub(src: any?, pick: (any) -> any, def: any): any
	local st, setSt = React.useState(if src then pick(src.getState()) else def)
	React.useEffect(function()
		if not src then
			return nil
		end
		setSt(pick(src.getState()))
		return src.subscribe(function(s: any)
			setSt(pick(s))
		end)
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

local function toast(text: string, color: Color3?)
	EcoData.Toast:Fire({ text = text, color = color })
end

-- Тосты по событиям сервера (работают и при закрытом окне: итог матча, «вас вернули в лобби»).
local function onEvent(kind: string, d: any)
	local T = Kit.Tokens
	if kind == "match" then
		local delta = tonumber(d.delta) or 0
		local sign = if delta >= 0 then "+" else "-"
		local mag = math.abs(delta)
		local num = if mag == math.floor(mag) then tostring(mag) else string.format("%.2f", mag)
		if d.leaver then
			toast(TX.toastLeft, T.C.negative)
		end
		toast(string.format(TX.toastMatch, sign, num, tostring(d.rank or "")), if delta >= 0 then T.C.positive else T.C.negative)
		if d.rankUp then
			toast(string.format(TX.toastUp, tostring(d.rank or "")), T.C.coinText)
			RankedData.sfx("ui_confirm", 1.2)
		elseif d.rankDown then
			toast(string.format(TX.toastDown, tostring(d.rank or "")), T.C.negative)
		end
	elseif kind == "moved" then
		toast(TX.toastMoved, T.C.hint)
	elseif kind == "started" then
		toast(string.format(TX.toastStarted, tonumber(d.count) or 0), T.C.positive)
	elseif kind == "denied" then
		local map = { rankedLive = TX.toastLive, queueLeft = TX.toastQueueLeft, notInLobby = TX.toastNotInLobby }
		local t = map[d.reason]
		if t then
			toast(t, T.C.hint)
		end
	elseif kind == "claimed" then
		RankedData.sfx("ui_claim")
	elseif kind == "questClaimed" then
		RankedData.sfx("ui_claim")
	end
end

local function RankedRoot(props: Props)
	local open = useSub(props.lobby, function(s: any)
		return s.page == "Ranked"
	end, false)
	local money = useSub(props.loadout, function(s: any)
		return { coins = s.coins or 0, gems = s.gems or 0 }
	end, { coins = 0, gems = 0 })
	local st = RankedData.useRanked(props.ranked)
	local board = RankedData.useBoard(props.ranked)
	local match = useMatch(props.match)
	local mounted = PageFrame.usePresence(open, 0.16)
	local tab, setTab = React.useState("Play")
	local gift, setGift = React.useState(false)
	local now = Txt.useNow(0.5) -- perf_ui_v1: «точки» поиска в PlayTab идут с шагом 0,5 с

	React.useEffect(function()
		local c = props.ranked.Event:Connect(onEvent)
		return function()
			c:Disconnect()
		end
	end, {})
	-- открыли окно / таблицу — свежие данные (сервер отдаёт кеш; лимит запросов на сервере)
	React.useEffect(function()
		if open then
			props.ranked.request()
			props.ranked.requestBoard()
		else
			setGift(false)
		end
	end, { open })
	React.useEffect(function()
		if open and tab == "Leaderboard" then
			props.ranked.requestBoard()
		end
	end, { tab })

	if not mounted then
		return nil
	end
	local passReady, questReady = RankedData.badge(st)
	local badges = table.clone(LobbyConfig.StubBadges)
	local total = passReady + questReady
	badges.Ranked = if total > 0 then total else nil
	local offer = st.offer or ("rp:" .. tostring(st.season or 1))
	return e("Frame", { Name = "RankedRoot", Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1 }, {
		Page = e(RankedPage, {
			visible = open,
			st = st,
			board = board,
			match = match,
			now = now,
			coins = money.coins,
			gems = money.gems,
			badges = badges,
			tab = tab,
			setTab = function(id: string)
				if id ~= tab then
					RankedData.sfx("ui_click")
				end
				setTab(id)
			end,
			passReady = passReady,
			questReady = questReady,
			onPlay = function()
				props.ranked.queue()
				RankedData.sfx("ui_click")
			end,
			onCancel = function()
				props.ranked.cancel()
			end,
			onClaim = function(track: string, i: number)
				props.ranked.claim(track, i)
			end,
			onQuest = function(id: string)
				props.ranked.claimQuest(id)
			end,
			onBuy = function()
				local ec = EcoData.economy()
				if ec then
					ec.purchase(offer, nil)
				end
			end,
			onGift = function()
				setGift(true)
			end,
			onClose = props.lobby.closePage,
			onDock = function(id: string)
				props.lobby.openPage(id)
			end,
			onPlus = function()
				EcoData.openShop("Gems")
			end,
			overlay = if gift
				then function(m: any)
					return { Gift = e(GiftPicker, { m = m, offer = offer, onClose = function()
						setGift(false)
					end }) }
				end
				else nil,
		}),
	})
end

return RankedRoot
