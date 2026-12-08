--!strict
-- Мост сеть → UI (только клиент, не для сторис): профиль, состояние матча, уведомления,
-- kill-feed, MVP. Экраны получают из этого хука готовые данные пропсами.

local HttpService = game:GetService("HttpService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local React = require(ReplicatedStorage:WaitForChild("Packages").React)

local CombatConfig = require(ReplicatedStorage.shared.combat.CombatConfig)
local EventData = require(ReplicatedStorage.shared.combat.EventData)
local Zap = require(script.Parent.Parent.Parent.net.NetClient)
local Types = require(script.Parent.Parent.types)

local player = Players.LocalPlayer

local function parseProfile(v: any): Types.Profile
	local ok, extra = pcall(function()
		return HttpService:JSONDecode(v.json)
	end)
	local x = if ok and typeof(extra) == "table" then extra else {}
	local function set(list: any): { [string]: boolean }
		local out = {}
		if typeof(list) == "table" then
			for k, val in list do
				if typeof(val) == "string" then
					out[val] = true
				elseif typeof(k) == "string" and val then
					out[k] = true
				end
			end
		end
		return out
	end
	local eq = if typeof(x.equipped) == "table" then x.equipped else {}
	return {
		gems = v.gems,
		level = v.level,
		xp = v.xp,
		xpToNext = tonumber(x.xpToNext) or 100,
		vip = v.vip,
		ownedTechniques = set(x.ownedTechniques),
		ownedSkins = set(x.ownedSkins),
		equipped = {
			Technique = eq.Technique or CombatConfig.DefaultTechnique,
			BladeSkin = eq.BladeSkin or "BladeBase",
			GunSkin = eq.GunSkin or "GunBase",
		},
	}
end

local EMPTY_PROFILE: Types.Profile = {
	gems = 0,
	level = 1,
	xp = 0,
	xpToNext = 100,
	vip = false,
	ownedTechniques = {},
	ownedSkins = {},
	equipped = { Technique = CombatConfig.DefaultTechnique, BladeSkin = "BladeBase", GunSkin = "GunBase" },
}

local function lobbyView(): Types.MatchView
	local st = player:GetAttribute("MatchState")
	return {
		state = if typeof(st) == "string" then st else "Lobby",
		scoreA = 0,
		scoreB = 0,
		round = 0,
		aliveA = 0,
		aliveB = 0,
		endsAt = 0,
	}
end

-- имя и команда участника события (игрок или бот)
local function who(p: Player?, m: Model?): (string?, string?)
	if p then
		local t = p:GetAttribute("Team")
		return p.DisplayName, if typeof(t) == "string" then t else nil
	elseif m then
		local t = m:GetAttribute("Team")
		return m.Name, if typeof(t) == "string" then t else nil
	end
	return nil, nil
end

export type Net = {
	profile: Types.Profile,
	match: Types.MatchView,
	feed: { Types.FeedEntry },
	roundKills: { Types.FeedEntry },
	reward: Types.Reward?,
	mvpName: string?,
	botOffer: boolean,
	dismissBotOffer: () -> (),
}

local function useNet(onNotify: (kind: string, payload: string) -> ()): Net
	local profile, setProfile = React.useState(EMPTY_PROFILE)
	local match, setMatch = React.useState(lobbyView() :: any)
	local feed, setFeed = React.useState({} :: { Types.FeedEntry })
	local roundKills, setRoundKills = React.useState({} :: { Types.FeedEntry })
	local reward, setReward = React.useState(nil :: any)
	local botOffer, setBotOffer = React.useState(false)
	local kills = React.useRef({} :: { [string]: number })
	local myTeam = React.useRef(nil :: string?)
	local feedId = React.useRef(0)
	local notifyRef = React.useRef(onNotify)
	notifyRef.current = onNotify

	React.useEffect(function()
		local offs = {}
		table.insert(offs, Zap.ProfileSync.On(function(v)
			setProfile(parseProfile(v))
		end))
		table.insert(offs, Zap.MatchState.On(function(v)
			local prevTeam = myTeam.current
			myTeam.current = v.team
			if v.team ~= nil and prevTeam == nil then
				table.clear(kills.current) -- новый матч
				setReward(nil)
			end
			if v.state == "Countdown" then
				setRoundKills({})
			end
			if v.state ~= "Queued" then
				setBotOffer(false)
			elseif v.result == "BotOffer" then
				setBotOffer(true)
			end
			setMatch({
				state = v.state,
				mode = v.mode,
				team = v.team,
				scoreA = v.scoreA,
				scoreB = v.scoreB,
				round = v.round,
				aliveA = v.aliveA,
				aliveB = v.aliveB,
				endsAt = v.endsAt,
				result = v.result,
			})
		end))
		table.insert(offs, Zap.Notify.On(function(v)
			if v.kind == "BotOffer" then
				setBotOffer(true)
			elseif v.kind == "MatchReward" then
				local ok, r = pcall(function()
					return HttpService:JSONDecode(v.payload)
				end)
				if ok and typeof(r) == "table" then
					setReward({
						gems = tonumber(r.gems) or 0,
						xp = tonumber(r.xp) or 0,
						won = r.won == true,
						mvp = r.mvp == true,
						kills = tonumber(r.kills) or 0,
						levelUp = tonumber(r.levelUp) or 0,
						vsBot = r.vsBot == true,
					})
				end
			end
			notifyRef.current(v.kind, v.payload)
		end))
		table.insert(offs, Zap.CombatEvent.On(function(ev)
			if ev.kind ~= "Kill" then
				return
			end
			local d = EventData.decode(ev.data)
			local kName, kTeam = who(ev.actor, ev.actorModel)
			local vName, vTeam = who(ev.target, ev.targetModel)
			local mine = myTeam.current or "A"
			local meKill = ev.actor == player
			local meDie = ev.target == player
			feedId.current += 1
			local entry: Types.FeedEntry = {
				id = feedId.current,
				killer = kName,
				victim = vName or "?",
				cause = d.cause or "Shot",
				killerAlly = meKill or (kTeam ~= nil and kTeam == mine),
				victimAlly = meDie or (vTeam ~= nil and vTeam == mine),
				mine = meKill or meDie,
			}
			if kName then
				kills.current[kName] = (kills.current[kName] or 0) + 1
			end
			setFeed(function(old)
				local n = table.clone(old)
				table.insert(n, entry)
				while #n > 5 do
					table.remove(n, 1)
				end
				return n
			end)
			setRoundKills(function(old)
				local n = table.clone(old)
				table.insert(n, entry)
				return n
			end)
			task.delay(6, function()
				setFeed(function(old)
					local n = {}
					for _, en in old do
						if en.id ~= entry.id then
							table.insert(n, en)
						end
					end
					return n
				end)
			end)
		end))
		return function()
			for _, off in offs do
				off()
			end
		end
	end, {})

	local mvpName: string? = nil
	if reward and reward.mvp then
		mvpName = player.DisplayName
	else
		local best = 0
		for name, n in kills.current do
			if n > best then
				best, mvpName = n, name
			end
		end
	end

	return {
		profile = profile,
		match = match,
		feed = feed,
		roundKills = roundKills,
		reward = reward,
		mvpName = mvpName,
		botOffer = botOffer,
		dismissBotOffer = function()
			setBotOffer(false)
		end,
	}
end

return useNet
