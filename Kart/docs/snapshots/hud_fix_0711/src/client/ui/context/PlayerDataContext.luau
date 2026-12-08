--!strict
-- PlayerDataContext (ui-react 07.11): the player's data for every window + the actions that change it.
--   value = { data = PlayerData, equip(kind, id, slot?) }
-- PlayerData = the last PlayerDataSync (client PlayerState, net.zap) normalised by context/PlayerDataProvider:
--   coins, vip, equippedKart, ownedKarts, ownedCards, deck, ownedKillFx, equippedKillFx, kills, matches.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local React = require(ReplicatedStorage:WaitForChild("Packages").React)

return React.createContext({
	data = {
		coins = 0, vip = false, equippedKart = "", ownedKarts = {}, ownedCards = {}, deck = {},
		ownedKillFx = {}, equippedKillFx = "", kills = 0, matches = 0,
	},
	equip = function(_kind: string, _id: string, _slot: number?) end,
})
