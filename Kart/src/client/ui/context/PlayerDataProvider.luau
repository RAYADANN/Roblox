--!nonstrict
-- PlayerDataProvider (ui-react 07.11): feeds PlayerDataContext.
--   game:  createElement(PlayerDataProvider, { source = PlayerState, onEquip = function(kind, id, slot) Net.Equip.Fire(...) end })
--   story: createElement(PlayerDataProvider, { initial = MockData.player })   -- equip changes the local copy only
-- EQUIP is optimistic: the local copy changes at once (same rules as the server PlayerData: a skill goes to `slot`,
-- or to the end, or replaces slot 1 when the deck is full; a skill already in the deck swaps), then the server's
-- PlayerDataSync replaces it (a refused Equip snaps back).
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local React = require(ReplicatedStorage:WaitForChild("Packages").React)
local Shared = ReplicatedStorage:WaitForChild("Shared")
local CardConfig = require(Shared:WaitForChild("CardConfig"))
local KillFxConfig = require(Shared:WaitForChild("KillFxConfig"))
local PlayerDataContext = require(script.Parent.PlayerDataContext)

local DECK_MAX = 4

local function normalise(s)
	s = s or {}
	return {
		bucks = s.coins or s.bucks or 0, -- Zap field "coins" (net.zap) = Data.Bucks
		vip = s.vip or false,
		equippedKart = s.equippedKart or "",
		ownedKarts = table.clone(s.ownedKarts or {}),
		ownedCards = table.clone(s.ownedCards or s.ownedSkills or CardConfig.DefaultDeck),
		deck = table.clone(s.deck or CardConfig.DefaultDeck),
		ownedKillFx = table.clone(s.ownedKillFx or { KillFxConfig.Default }),
		equippedKillFx = (s.equippedKillFx ~= nil and s.equippedKillFx ~= "") and s.equippedKillFx or KillFxConfig.Default,
		kills = s.kills or 0,
		matches = s.matches or 0,
	}
end

local function applyEquip(d, kind: string, id: string, slot: number?)
	local n = table.clone(d)
	if kind == "Kart" then
		n.equippedKart = id
	elseif kind == "KillFx" then
		n.equippedKillFx = id
	elseif kind == "Skill" then
		local deck = table.clone(d.deck)
		local at = table.find(deck, id)
		if slot then
			slot = math.clamp(slot, 1, DECK_MAX)
			if at then
				deck[at], deck[slot] = deck[slot], id -- swap (an empty target leaves a hole → compact below)
			else
				deck[slot] = id
			end
			local c = {}
			for i = 1, DECK_MAX do
				if deck[i] then
					table.insert(c, deck[i])
				end
			end
			deck = c
		elseif not at then
			if #deck >= DECK_MAX then
				deck[1] = id
			else
				table.insert(deck, id)
			end
		end
		n.deck = deck
	end
	return n
end

local function PlayerDataProvider(props)
	local source = props.source -- PlayerState { Get(), Changed } (game) or nil (story)
	local data, setData = React.useState(function()
		return normalise(source and source.Get() or props.initial)
	end)

	React.useEffect(function()
		if not source then
			return nil
		end
		setData(normalise(source.Get()))
		local c = source.Changed:Connect(function(v)
			setData(normalise(v))
		end)
		return function()
			c:Disconnect()
		end
	end, { source })

	local equip = React.useCallback(function(kind: string, id: string, slot: number?)
		setData(function(d)
			return applyEquip(d, kind, id, slot)
		end)
		if props.onEquip then
			props.onEquip(kind, id, slot)
		end
	end, { props.onEquip })

	local value = React.useMemo(function()
		return { data = data, equip = equip }
	end, { data, equip })

	return React.createElement(PlayerDataContext.Provider, { value = value }, props.children)
end

return PlayerDataProvider
