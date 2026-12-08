--!strict
-- Корень UI (ui-v2, 18.11): лобби-HUD, боевой HUD, окна, итоги, тосты, таблички площадок.
-- Данные — из мостов bridge/useNet (сеть) и bridge/useCombat (бой); экраны — чистые компоненты
-- (их же показывают Hoarcekat-сторис в src/client/ui/stories). Запускается только на клиенте.

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local React = require(ReplicatedStorage:WaitForChild("Packages").React)

local TechniqueConfig = require(ReplicatedStorage.shared.combat.TechniqueConfig)
local SkinCatalog = require(ReplicatedStorage.shared.data.SkinCatalog)
local Zap = require(script.Parent.Parent.net.NetClient)
local MobileButtons = require(script.Parent.Parent.input.MobileButtons)
local useLayout = require(script.Parent.hooks.useLayout)
local useNet = require(script.Parent.bridge.useNet)
local useCombat = require(script.Parent.bridge.useCombat)
local Content = require(script.Parent.content)
local Scaled = require(script.Parent.kit.Scaled)
local Toasts = require(script.Parent.kit.Toasts)
local CombatHud = require(script.Parent.hud.CombatHud)
local LobbyHud = require(script.Parent.lobby.LobbyHud)
local BotOffer = require(script.Parent.lobby.BotOffer)
local PadSigns = require(script.Parent.world.PadSigns)
local ShopWindow = require(script.Parent.windows.ShopWindow)
local InventoryWindow = require(script.Parent.windows.InventoryWindow)
local CaseWindow = require(script.Parent.windows.CaseWindow)
local ResultsWindow = require(script.Parent.windows.ResultsWindow)

local e = React.createElement

local LOBBY_STATES = { Lobby = true, Queued = true }

local function itemName(id: string): string
	local s = SkinCatalog[id]
	if s then
		return s.name
	end
	local t = TechniqueConfig[id]
	return if t then t.name else id
end

local function GameRoot(): React.Node
	local layout = useLayout()
	local toasts, toast = Toasts.useToasts()
	local net = useNet(function(kind, payload)
		if kind == "BotUnavailable" then
			toast("No bot available right now", "info")
		elseif kind == "CaseResult" then
			toast("You got " .. itemName(payload) .. "!", "ok")
		end
	end)
	local combat, callout = useCombat()
	local window, setWindow = React.useState("")

	local m = net.match
	local inLobby = LOBBY_STATES[m.state] == true or (m.state == "Countdown" and m.team == nil)
	local openWindow = if inLobby then window else ""
	local touch = layout.isTouch

	-- мобильные боевые кнопки прячем под окнами и вне боя
	local showButtons = combat.alive and openWindow == "" and m.state ~= "Results" and m.state ~= "RoundEnd" and m.state ~= "Dead"
	React.useEffect(function()
		MobileButtons.setVisible(showButtons)
	end, { showButtons })

	local function closeWindow()
		setWindow("")
	end

	local function equip(slot: string, id: string)
		task.spawn(function()
			local r = Zap.EquipItem.Call(slot, id)
			if r.success then
				toast("Equipped " .. itemName(id), "ok")
			else
				toast(Content.error(r.error), "error")
			end
		end)
	end

	local function buy(id: string)
		task.spawn(function()
			local r = Zap.BuyTechnique.Call(id)
			if r.success then
				toast("Purchase complete: " .. itemName(id), "ok")
			else
				toast(Content.error(r.error), "error")
			end
		end)
	end

	local function openCase(caseId: string, cb: (string?, string?) -> ())
		task.spawn(function()
			local r = Zap.OpenCase.Call(caseId)
			if not r.success then
				toast(Content.error(r.error), "error")
			end
			cb(r.itemId, r.error)
		end)
	end

	local function action(a: "LeavePad" | "PlayAgain" | "ToLobby" | "AcceptBot")
		Zap.MatchAction.Fire({ action = a })
	end

	local windowNode: React.Node = nil
	if openWindow == "Shop" then
		windowNode = e(ShopWindow, { profile = net.profile, onBuy = buy, onEquip = equip, onClose = closeWindow })
	elseif openWindow == "Inventory" then
		windowNode = e(InventoryWindow, { profile = net.profile, onEquip = equip, onClose = closeWindow })
	elseif openWindow == "Cases" then
		windowNode = e(CaseWindow, { profile = net.profile, openCase = openCase, onClose = closeWindow })
	end

	return e(React.Fragment, nil, {
		Signs = e(PadSigns),
		Root = e(Scaled, { name = "UiRoot" }, {
			Combat = e(CombatHud, {
				match = m,
				combat = combat,
				feed = net.feed,
				roundKills = net.roundKills,
				callout = callout,
				showKeys = not touch,
				showTech = not touch,
			}),
			Lobby = if inLobby and openWindow == ""
				then e(LobbyHud, {
					profile = net.profile,
					match = m,
					onOpen = function(id)
						setWindow(id)
					end,
					onAddGems = function()
						toast("Gem packs are coming soon", "info")
					end,
					onLeavePad = function()
						action("LeavePad")
					end,
				})
				else nil,
			Bot = if net.botOffer and m.state == "Queued"
				then e(BotOffer, {
					onAccept = function()
						net.dismissBotOffer()
						action("AcceptBot")
					end,
					onDecline = net.dismissBotOffer,
				})
				else nil,
			Window = windowNode,
			Results = if m.state == "Results"
				then e(ResultsWindow, {
					match = m,
					reward = net.reward,
					mvpName = net.mvpName,
					level = net.profile.level,
					onPlayAgain = function()
						action("PlayAgain")
					end,
					onLobby = function()
						action("ToLobby")
					end,
				})
				else nil,
			Toasts = e(Toasts.Component, { toasts = toasts, top = 64 }),
		}),
	})
end

return GameRoot
