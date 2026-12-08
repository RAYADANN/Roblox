--!nonstrict
-- useMatch (ui-hud 07.11): the match as the HUD sees it — polled from Hud/World (game: workspace attributes,
-- workspace.Karts, LocalPlayer; story: MockData) on the shared FxClock, ~12 times a second. The component re-renders
-- ONLY when something it shows changed (a key string), so a quiet match costs one cheap read per poll.
-- Data sources are exactly the old HUD's: MatchPhase/MatchEndsAt/BossKart/LobbyPreview, player InLobby/Deck,
-- kart Rank/Kills/MatchCoins/DisplayName/Color/HP/MaxHP/Card/CardRolling/GrowthLevel/Invulnerable/Shield/Dead/
-- RespawnAt/KilledBy/Deck, BotFace (bots' avatar id, ui-hud2 07.11).
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local React = require(ReplicatedStorage:WaitForChild("Packages").React)
local Client = script.Parent.Parent.Parent
local World = require(Client:WaitForChild("Hud"):WaitForChild("World"))
local HudTheme = require(Client.Hud:WaitForChild("Theme"))
local FxClock = require(script.Parent.Parent.util.FxClock)

local POLL = 1 / 12

local function attr(k, name, default)
	local v = k:GetAttribute(name)
	if v == nil then
		return default
	end
	return v
end

local function ranked(list)
	table.sort(list, function(a, b)
		local ra, rb = a:GetAttribute("Rank"), b:GetAttribute("Rank")
		if ra and rb and ra ~= rb then
			return ra < rb
		end
		local ka, kb = attr(a, "Kills", 0), attr(b, "Kills", 0)
		if ka ~= kb then
			return ka > kb
		end
		local ca, cb = attr(a, "MatchCoins", 0), attr(b, "MatchCoins", 0)
		if ca ~= cb then
			return ca > cb
		end
		return a.Name < b.Name
	end)
	return list
end

local function snapshot()
	local phase = World.Attr("MatchPhase") or World.Attr("RoundPhase")
	local endsAt = World.Attr("MatchEndsAt") or World.Attr("RoundEndsAt")
	local boss = World.Attr("BossKart")
	local me = World.MeName()
	-- ui-hud2 07.11 (Daniil: in combat ONLY the combat HUD): the lobby layer (tiles / offers / bucks / level / PLAY)
	-- shows when the player is in the lobby — player attribute InLobby = true (coder's match flow), or the dev
	-- LobbyPreview, or MatchPhase "Lobby" while I have no kart. InLobby = false or a kart of mine in a match = combat.
	local inLobby = World.PlayerAttr("InLobby")
	local lobby = inLobby == true or World.Attr("LobbyPreview") == true
		or (phase == "Lobby" and inLobby ~= false and World.Kart(me) == nil)
	local key = { tostring(phase), tostring(endsAt), tostring(boss), tostring(lobby) }
	local karts = {}
	for i, k in ranked(World.Karts()) do
		local col = k:GetAttribute("Color")
		local d = {
			name = k.Name,
			display = tostring(attr(k, "DisplayName", k.Name)),
			kills = attr(k, "Kills", 0),
			coins = attr(k, "MatchCoins", 0),
			color = typeof(col) == "Color3" and col or nil,
			face = k:GetAttribute("BotFace"), -- bots: id of ReplicatedStorage.BotFaces.<id> (BotService/Persona)
			inst = k,
			place = i,
		}
		table.insert(karts, d)
		if i <= 8 then
			table.insert(key, d.name .. ":" .. d.kills .. ":" .. d.display .. ":" .. tostring(d.face))
		end
	end
	local my = nil
	local mk = World.Kart(me)
	if mk then
		local killedBy = mk:GetAttribute("KilledBy")
		local killer = type(killedBy) == "string" and killedBy ~= "" and World.Kart(killedBy) or nil
		my = {
			hp = math.max(0, attr(mk, "HP", 0)),
			maxHp = math.max(1, attr(mk, "MaxHP", 100)),
			coins = attr(mk, "MatchCoins", 0),
			card = attr(mk, "Card", ""),
			rolling = mk:GetAttribute("CardRolling") == true,
			growth = attr(mk, "GrowthLevel", 0),
			invul = mk:GetAttribute("Invulnerable") == true,
			shield = mk:GetAttribute("Shield") == true,
			dead = mk:GetAttribute("Dead") == true,
			respawnAt = attr(mk, "RespawnAt", 0),
			killer = killer and killer ~= mk and killer.Name or nil,
			rank = mk:GetAttribute("Rank"),
			kills = attr(mk, "Kills", 0),
		}
		table.insert(key, ("%s|%d|%d|%d|%s|%s|%d|%s|%s|%s|%s|%s"):format(mk.Name, math.ceil(my.hp), my.maxHp, my.coins,
			my.card, tostring(my.rolling), my.growth, tostring(my.invul), tostring(my.shield), tostring(my.dead),
			tostring(my.respawnAt), tostring(my.killer)))
	end
	local deckSrc = World.PlayerAttr("Deck") or (mk and mk:GetAttribute("Deck"))
	local deck = HudTheme.CardOrder
	if type(deckSrc) == "string" and deckSrc ~= "" then
		deck = string.split(deckSrc, ",")
	end
	table.insert(key, table.concat(deck, ","))
	return {
		phase = phase,
		endsAt = endsAt,
		boss = boss ~= "" and boss or nil,
		lobby = lobby,
		me = me,
		karts = karts,
		my = my,
		deck = deck,
	}, table.concat(key, ";")
end

local function useMatch()
	local state, setState = React.useState(function()
		local s, k = snapshot()
		return { snap = s, key = k }
	end)
	local lastKey = React.useRef(state.key)
	React.useEffect(function()
		local acc = 0
		return FxClock.add(function(_, dt)
			acc += dt
			if acc < POLL then
				return
			end
			acc = 0
			local s, k = snapshot()
			if k ~= lastKey.current then
				lastKey.current = k
				setState({ snap = s, key = k })
			end
		end)
	end, {})
	return state.snap
end

return useMatch
